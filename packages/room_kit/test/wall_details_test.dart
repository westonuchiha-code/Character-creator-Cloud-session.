// An indoor room's wall details (WallTrim, wall_trim_build.dart): the
// lower band, one wall different, skirting, rail and cornice, in every
// kind of room; saved, in the .glb; none of it: the room as it was.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../tool/wall_details_sheet_test.dart' show trimmed, wallSheet;
import 'flush_subjects.dart';

Iterable<RoomPart> _parts(RoomPart p) sync* {
  yield p;
  for (final c in p.children) {
    yield* _parts(c);
  }
}

double _area(Mesh m) {
  Vector3 at(int k) {
    final i = m.indices[k] * 3;
    return Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]);
  }

  var a = 0.0;
  for (var t = 0; t < m.indices.length; t += 3) {
    a += (at(t + 1) - at(t)).cross(at(t + 2) - at(t)).length / 2;
  }
  return a;
}

(double, double) _heights(Mesh m) {
  var lo = 99.0, hi = -99.0;
  for (var i = 1; i < m.positions.length; i += 3) {
    lo = math.min(lo, m.positions[i]);
    hi = math.max(hi, m.positions[i]);
  }
  return (lo, hi);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the band cuts every wall in two, nothing lost, round its holes', () {
    final plain = buildRoomModel(trimmed(WallTrim.none));
    for (final h in [0.4, 1.0, 1.7, 2.0]) {
      final d = trimmed(WallTrim(band: 'oak', bandHeight: h, rail: false));
      final m = buildRoomModel(d);
      for (final run in d.wallRuns) {
        final was = _parts(plain.root)
            .firstWhere((p) => p.name == '${run.name}_inside')
            .mesh!;
        final up = _parts(m.root)
            .firstWhere((p) => p.name == '${run.name}_inside');
        final low = _parts(m.root)
            .firstWhere((p) => p.name == '${run.name}_inside_band');
        expect(low.material, ledgeMaterial('oak'));
        expect(up.material, 'walls');
        expect(_area(up.mesh!) + _area(low.mesh!), closeTo(_area(was), 1e-3));
        expect(_heights(low.mesh!).$2, closeTo(h, 1e-6));
        expect(_heights(up.mesh!).$1, closeTo(h, 1e-6));
      }
      expect(m.textures.containsKey(ledgeMaterial('oak')), isTrue);
    }
  });

  test('one wall different: every run that way, its band and rest kept', () {
    for (final side in RoomWall.values) {
      final d = trimmed(WallTrim(wall: side, wallFinish: 'brick'));
      final m = buildRoomModel(d);
      for (final run in d.wallRuns) {
        final p = _parts(m.root)
            .firstWhere((p) => p.name == '${run.name}_inside');
        expect(p.material, run.side == side ? ledgeMaterial('brick') : 'walls');
      }
    }
  });

  test('mouldings: every style in every kind of room, clear of the way', () {
    for (final (_, kind, _) in wallSheet) {
      for (var i = 0; i < 3; i++) {
        final d = kind.copyWith(
          trim: WallTrim(
            band: 'oak',
            skirting: WallTrim.skirtingStyles[i].$1,
            cornice: WallTrim.corniceStyles[i].$1,
          ),
        );
        final m = buildRoomModel(d);
        for (final run in d.wallRuns) {
          final wall = _parts(m.root).firstWhere((p) => p.name == run.name);
          final trims = [
            for (final p in _parts(wall))
              if (p.name.startsWith('${run.name}_trim')) p.mesh!,
          ];
          expect(trims, isNotEmpty, reason: '${d.name} ${run.name}');
          for (final t in trims) {
            final (lo, hi) = _heights(t);
            expect(lo, greaterThan(-1e-6));
            expect(hi, lessThan(d.height + 1e-6));
            if (d.rough) continue;
            for (var k = 0; k < t.positions.length; k += 3) {
              final u = t.positions[k], y = t.positions[k + 1];
              // (Off the wall, a hand's width at most.)
              expect(t.positions[k + 2], inInclusiveRange(-1e-6, 0.121));
              // (Never over a door or a window.)
              for (final o in d.openings) {
                if (d.runOf(o) != run) continue;
                final hole = openingHole(d, o.id)!;
                final mid = run.side == RoomWall.back
                    ? (o.at + o.width / 2 - run.from) * RoomDesign.cell
                    : null;
                if (mid == null) continue;
                expect(
                  (u - mid).abs() < hole.width / 2 - 0.001 &&
                      y > hole.bottom &&
                      y < hole.top,
                  isFalse,
                );
              }
            }
          }
        }
      }
    }
  });

  test('a flat thing on the wall breaks the rail', () {
    final flat = roomObjects.firstWhere(
      (t) =>
          t.mount == RoomMount.wall &&
          () {
            var out = 0.0, lo = 9.0, hi = 0.0;
            for (final p in t.shape().parts) {
              for (var i = 0; i < p.mesh.positions.length; i += 3) {
                final v = p.transform.transformed3(
                  Vector3(
                    p.mesh.positions[i],
                    p.mesh.positions[i + 1],
                    p.mesh.positions[i + 2],
                  ),
                );
                out = math.max(out, v.z);
                lo = math.min(lo, v.y);
                hi = math.max(hi, v.y);
              }
            }
            return out < 0.05 && lo < 1.3 && hi > 1.5;
          }(),
    );
    RoomDesign room(List<PlacedObject> o) => repairRoom(
      RoomDesign(
        name: 'Rail',
        width: 14,
        trim: const WallTrim(band: 'oak', bandHeight: 1.4),
        objects: o,
      ),
    );
    double rail(RoomDesign d) => [
      for (final p in _parts(buildRoomModel(d).root))
        if (p.name.startsWith('wall_back_trim')) _area(p.mesh!),
    ].fold(0, (a, b) => a + b);
    final d = room([PlacedObject(id: 'o', type: flat.id, x: 5, z: 0)]);
    expect(d.objects, hasLength(1));
    expect(rail(d), lessThan(rail(room(const [])) * 0.99));
  });

  test('they draw in order', () async {
    final bad = <String>[];
    for (final (name, d, _) in wallSheet) {
      final base = await roomSubject('plain', d.copyWith(trim: WallTrim.none));
      final s = await roomSubject('room:$name', d);
      final b = checkSubject(base), r = checkSubject(s);
      base.dispose?.call();
      s.dispose?.call();
      // ignore: avoid_print
      print('$r (plain ${b.per10k.toStringAsFixed(1)})');
      if (r.per10k > b.per10k + 8 || r.coplanar * 1e4 > 0.5) bad.add('$r');
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('saved, and in the .glb; a plain room says none of it', () {
    const t = WallTrim(
      wall: RoomWall.left,
      wallFinish: 'brick',
      band: 'oak',
      bandHeight: 1.2,
      rail: false,
      skirting: 'stone',
      cornice: 'cove',
      colour: 0xFF3CA8A0,
    );
    final d = trimmed(t);
    expect(d.trim, t);
    expect(RoomDesign.fromJson(d.toJson()), d);
    final j = glbJson(exportRoomGlb(d));
    final scene =
        ((j['nodes']! as List).cast<Map>())
                .map((n) => n['extras'])
                .followedBy([
                  (j['scenes'] as List?)?.first['extras'],
                  j['extras'],
                ])
                .whereType<Map>()
                .firstWhere((e) => e['wallTrim'] != null)['wallTrim']
            as Map;
    expect(scene, t.toJson());
    final names = {for (final m in j['materials']! as List) (m as Map)['name']};
    expect(names, containsAll([ledgeMaterial('oak'), ledgeMaterial('brick')]));
    final nodes = {for (final n in j['nodes']! as List) (n as Map)['name']};
    expect(nodes, contains('wall_right_inside_band'));
    expect(nodes.any((n) => '$n'.startsWith('wall_right_trim')), isTrue);
    expect(trimmed(WallTrim.none).toJson().containsKey('wallTrim'), isFalse);
    // (Outdoors has no walls to dress.)
    expect(
      repairRoom(RoomDesign(name: 'Out', outdoor: true, fence: 1, trim: t))
          .trim,
      WallTrim.none,
    );
  });
}
