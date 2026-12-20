// The dungeon dressing (dungeon_objects.dart) and rough rock rooms
// (RoomDesign.rough, rough_build.dart): in the catalogue, game-light, on
// the ground, drawing in order; a rough room's walls bulge in but stay
// joined, its ceiling hangs but keeps the headroom, people still fit,
// and the export says it is rough.
import 'dart:convert';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'flush_subjects.dart';

int _triangles(Node n) {
  var t = n.mesh?.triangleCount ?? 0;
  for (final c in n.children) {
    t += _triangles(c);
  }
  return t;
}

List<RoomPart> _all(RoomPart p) => [p, for (final c in p.children) ..._all(c)];

void main() {
  test('the dressing is in the catalogue, light, on the ground', () {
    expect(roomObjects.toSet().containsAll(dungeonObjects), isTrue);
    expect(
      {for (final t in dungeonObjects) t.id}.length,
      dungeonObjects.length,
    );
    for (final t in dungeonObjects) {
      expect(t.id, startsWith('dg'));
      expect(t.group, 'Dungeon');
      final k = t.shape();
      var lo = double.infinity, hi = -double.infinity;
      for (final p in k.parts) {
        final b = p.mesh.bounds;
        // (Its place: a wall thing's own transform is in the part.)
        final m = p.transform;
        for (final (x, y, z) in [(b[0], b[1], b[2]), (b[3], b[4], b[5])]) {
          final w = m.transform3(Vector3(x, y, z));
          lo = math.min(lo, w.y);
          hi = math.max(hi, w.y);
        }
        if (p.tex != null) {
          expect(roomTexture(p.tex!), isNotNull, reason: '${t.id} ${p.tex}');
        }
      }
      expect(_triangles(objectNode(t)), lessThanOrEqualTo(450), reason: t.id);
      if (t.mount == RoomMount.floor) {
        expect(lo, greaterThan(-0.06), reason: t.id);
        expect(lo, lessThan(0.06), reason: t.id);
      }
      expect(hi, lessThan(t.height + 0.15), reason: t.id);
    }
  });

  test('the dressing draws in order', () {
    final ids = {for (final t in dungeonObjects) t.id};
    final bad = <String>[];
    for (final s in objectSubjects()) {
      final id = s.name.substring(4).split(RegExp('[:@]')).first;
      if (!ids.contains(id)) continue;
      final r = checkSubject(s);
      if (r.per10k > 5 || r.coplanar * 1e4 > 0.5) bad.add('$r');
      s.dispose?.call();
    }
    expect(bad, isEmpty);
  });

  final cave = dungeonOf('cave');

  test('rough is saved, read back and kept off outdoor places', () {
    final d = cave.rooms.first.design;
    expect(d.rough, isTrue);
    final j = d.toJson();
    expect(j['rough'], isTrue);
    expect(RoomDesign.fromJson(jsonDecode(jsonEncode(j))), d);
    expect(d.copyWith(rough: false).toJson().containsKey('rough'), isFalse);
    expect(repairRoom(d), d);
    final out = repairRoom(d.copyWith(outdoor: true));
    expect(out.rough, isFalse);
  });

  test('a rough room: walls in, joined, ceiling over the headroom', () {
    for (final r in cave.rooms) {
      final d = r.design;
      final plain = buildRoomModel(d.copyWith(rough: false));
      final rough = buildRoomModel(d);
      int tris(RoomModel m) =>
          _all(m.root).fold(0, (a, p) => a + (p.mesh?.triangleCount ?? 0));
      // (Half-metre facets: more triangles, still a game's room.)
      expect(tris(rough), lessThan(tris(plain) * 4 + 4000), reason: d.name);
      expect(tris(rough), lessThan(30000), reason: d.name);

      // The walls: every inside point within the bulge of where it was,
      // and the runs' meeting points (the corners) where both runs put
      // them: the same field moves both.
      final pts = <Vector3>[];
      for (final p in _all(rough.root)) {
        if (!p.name.startsWith('wall_')) continue;
        final m = Matrix4.compose(p.position, p.rotation, Vector3.all(1));
        for (final c in p.children) {
          if (!c.name.endsWith('_inside')) continue;
          final pos = c.mesh!.positions;
          for (var i = 0; i < pos.length; i += 3) {
            pts.add(m.transform3(Vector3(pos[i], pos[i + 1], pos[i + 2])));
          }
        }
      }
      expect(pts, isNotEmpty, reason: d.name);
      for (final q in pts) {
        expect(q.y, inInclusiveRange(-1e-3, d.height + 1e-3));
      }
      // (A corner point of one run has a twin from the run it meets:
      // look for each wall-top corner's nearest other point.)
      var open = 0;
      final tops = pts.where((q) => (q.y - d.height).abs() < 1e-3).toList();
      for (final q in tops) {
        var twin = false;
        for (final o in tops) {
          if (identical(o, q)) continue;
          if ((o - q).length < 1e-3) {
            twin = true;
            break;
          }
        }
        if (!twin) open++;
      }
      // (Faceted: each corner is in several triangles, so a lone point
      // is a gap.)
      expect(open, 0, reason: d.name);

      // The ceiling hangs, but 2 m (and the headroom) stay clear.
      final ceil = _all(rough.root).firstWhere((p) => p.name == 'ceiling');
      final cp = ceil.mesh!.positions;
      var low = double.infinity;
      for (var i = 1; i < cp.length; i += 3) {
        low = math.min(low, cp[i] + ceil.position.y);
      }
      expect(low, lessThan(d.height - 0.05), reason: d.name);
      expect(low, greaterThanOrEqualTo(2.29), reason: d.name);
    }
  });

  test("people fit a rough room's marks and ways in", () {
    for (final r in cave.rooms) {
      final d = r.design;
      final map = WalkMap(d);
      // (A mark stands on the floor or on a ledge: whichever is there.)
      final levels = [0.0, for (final k in d.decks) k.height];
      for (final m in d.marks) {
        expect(
          levels.any((y) {
            final at = map.standAt(m.x, m.z, y);
            return at != null && map.fits(m.x, m.z, at);
          }),
          isTrue,
          reason: '${d.name} ${m.kind}',
        );
      }
    }
  });

  final ruin = dungeonOf('ruin');

  test('crumbled: saved, read back, open to the sky, tops broken', () {
    final crumbled = [
      for (final r in ruin.rooms)
        if (r.design.crumbled) r.design,
    ];
    expect(crumbled, isNotEmpty);
    for (final d in crumbled) {
      final j = d.toJson();
      expect(j['crumbled'], isTrue);
      expect(RoomDesign.fromJson(jsonDecode(jsonEncode(j))), d);
      expect(repairRoom(d), d);
      expect(repairRoom(d.copyWith(outdoor: true)).crumbled, isFalse);
      final m = buildRoomModel(d);
      expect(_all(m.root).where((p) => p.name == 'ceiling'), isEmpty);
      var lowest = double.infinity, broken = 0;
      for (final p in _all(m.root)) {
        if (!p.name.startsWith('wall_') ||
            !p.children.any((c) => c.name.endsWith('_inside'))) {
          continue;
        }
        final inside = p.children.firstWhere((c) => c.name.endsWith('_inside'));
        final edge = p.children.firstWhere((c) => c.name.endsWith('_edge'));
        // (The top of each column of its inside and of its cap: one
        // line, so the broken top is closed.)
        Map<int, double> tops(Mesh mesh) {
          final out = <int, double>{};
          final q = mesh.positions;
          for (var i = 0; i < q.length; i += 3) {
            if (q[i + 2].abs() > 1e-3) continue;
            final k = (q[i] * 1000).round();
            out[k] = math.max(out[k] ?? -1, q[i + 1]);
          }
          return out;
        }

        final a = tops(inside.mesh!), b = tops(edge.mesh!);
        for (final e in b.entries) {
          if (!a.containsKey(e.key)) continue;
          expect(
            a[e.key],
            closeTo(e.value, 1e-3),
            reason: '${d.name} ${p.name}',
          );
          // (A broken top is whole courses down; other points along a
          // top line are a door's or arch's own.)
          final courses = (d.height - e.value) / 0.25;
          if (courses > 0.5 && (courses - courses.round()).abs() < 1e-3) {
            lowest = math.min(lowest, e.value);
            broken++;
          }
        }
      }
      expect(broken, greaterThan(0), reason: d.name);
      expect(lowest, greaterThanOrEqualTo(2.2 - 1e-3), reason: d.name);
    }
  });

  test('the export says a room is rough', () {
    final d = cave.rooms[1].design;
    final glb = exportRoomGlb(d);
    final s = latin1.decode(glb, allowInvalid: true);
    expect(s.contains('"rough":true'), isTrue);
  });

  final sewer = dungeonOf('sewer');
  RoomDesign room(RoomBuilding b, String key) =>
      b.rooms.firstWhere((r) => r.key == key).design;

  test('vaulted: saved, read back, arched, kept off outdoor places', () {
    final d = room(sewer, 'tunnel');
    expect(d.vaulted, isTrue);
    expect(d.toJson()['vaulted'], isTrue);
    expect(RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson()))), d);
    expect(repairRoom(d), d);
    expect(repairRoom(d.copyWith(outdoor: true)).vaulted, isFalse);
    final (alongX, rise) = vaultRise(d);
    expect(alongX, isTrue);
    expect(rise, greaterThan(1.0));
    // (The ceiling: from where it springs to the crown, and over every
    // walkway the headroom kept.)
    final ceiling = _all(buildRoomModel(d).root)
        .firstWhere((p) => p.name == 'ceiling')
        .mesh!;
    var lo = double.infinity, hi = -double.infinity;
    for (var i = 1; i < ceiling.positions.length; i += 3) {
      lo = math.min(lo, ceiling.positions[i]);
      hi = math.max(hi, ceiling.positions[i]);
    }
    expect(lo, closeTo(d.height - rise, 1e-3));
    expect(hi, closeTo(d.height, 0.05));
    for (final k in d.decks) {
      expect(lo - k.height, greaterThanOrEqualTo(RoomDeck.headroom));
    }
    // (A wall thing on a long wall stays under the spring; on an end
    // wall, the arch is not in its way.)
    final low = RoomDesign(
      name: 'v',
      width: 16,
      depth: 8,
      height: 3.0,
      vaulted: true,
    );
    final spring = low.height - vaultRise(low).$2;
    expect(spring, closeTo(2.3, 1e-9));
    for (final t in roomObjects) {
      if (t.mount != RoomMount.wall) continue;
      final flat = checkPlace(low.copyWith(vaulted: false), t.id, 6, 0, 0);
      if (!flat.fits) continue;
      expect(
        checkPlace(low, t.id, 6, 0, 0).fits,
        t.height <= spring + 1e-6,
        reason: t.id,
      );
    }
    // (The export: the arch's run, rise and spring.)
    final s = latin1.decode(exportRoomGlb(d), allowInvalid: true);
    expect(s.contains('"vaulted":true'), isTrue);
    expect(s.contains('"vault":{"along":"x"'), isTrue);
  });

  test("a ledge's own finish and low lip: saved, exported, repaired", () {
    final d = room(sewer, 'tunnel');
    final k = d.decks.first;
    expect(k.solid, isTrue);
    expect(k.finish, 'dgRuinCourses');
    expect(k.lip, 0.25);
    expect(k.parapetHeight, 0.25);
    expect(RoomDeck.fromJson(jsonDecode(jsonEncode(k.toJson()))), k);
    // (Not solid, or a finish walls do not take: dropped.)
    final built = repairRoom(
      d.copyWith(
        decks: [
          k.copyWith(solid: false),
          d.decks[1].copyWith(finish: () => 'nope'),
        ],
      ),
    );
    expect(built.decks[0].finish, isNull);
    expect(built.decks[0].lip, isNull);
    expect(built.decks[1].finish, isNull);
    final m = buildRoomModel(d);
    expect(m.textures.containsKey(ledgeMaterial('dgRuinCourses')), isTrue);
    final rock = _all(m.root).firstWhere((p) => p.name == 'deck_walkway_rock');
    expect(rock.material, ledgeMaterial('dgRuinCourses'));
    // (Its lip: in the rock's mesh, 0.25 m over the top.)
    var top = 0.0;
    for (var i = 1; i < rock.mesh!.positions.length; i += 3) {
      top = math.max(top, rock.mesh!.positions[i]);
    }
    expect(top, closeTo(k.height + 0.25, 1e-3));
    final s = latin1.decode(exportRoomGlb(d), allowInvalid: true);
    expect(s.contains('"ledge:dgRuinCourses"'), isTrue);
    expect(s.contains('"lip":0.25'), isTrue);
  });
}
