// The school's pieces (school_props.dart): each is in the catalogue
// inside its footprint with its colourways and pictures; each look and
// colourway of each goes into the room's .glb and is read back; the
// bookcases meet side by side and the ladder leans on their rail; people
// walk between the desks and over a spell ring; and a ring's light,
// sparks and colours, a ladder's rungs, a seat and a drawer are in the
// file for a game.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Iterable<Node> _under(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _under(c);
  }
}

/// A hall with [things] (type, cell x, z, turn).
RoomDesign _hall(List<(String, int, int, int)> things) {
  var d = const RoomDesign(name: 'School', width: 24, depth: 20, height: 3.6);
  for (final (i, (type, x, z, turn)) in things.indexed) {
    final (n, why) = placeObject(d, type, x, z, turn, id: 'o$i');
    expect(why, isNull, reason: type);
    d = n!;
  }
  return d;
}

RoomDesign _one(RoomObjectType t) =>
    _hall([(t.id, 6, t.mount == RoomMount.wall ? 0 : 5, 0)]);

Map<String, Object?> _extras(RoomDesign d, String id) {
  final j = glbJson(exportRoomGlb(d));
  final n = [
    for (final n in (j['nodes']! as List).cast<Map<String, Object?>>())
      if (n['name'] == 'obj_$id') n,
  ].last;
  return (n['extras']! as Map).cast<String, Object?>();
}

void main() {
  test('every piece is in the catalogue, in its footprint', () {
    expect(schoolObjects, hasLength(18));
    for (final t in schoolObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.group, 'School');
      expect(colourwaysOf(t), hasLength(5), reason: t.id);
      final slots = colourSlotsOf(t);
      expect(slots, isNotEmpty, reason: t.id);
      final colours = {for (final p in t.shape().parts) p.colour};
      for (final s in slots) {
        expect(
          colours.intersection(s.colours.toSet()),
          isNotEmpty,
          reason: '${t.id} ${s.name}',
        );
      }
      for (final p in t.shape().parts) {
        for (final x in [p.tex, p.altTex, ...?p.lookTex]) {
          expect(x == null || roomTexture(x) != null, isTrue, reason: x);
        }
        final m = p.mesh.positions;
        for (var i = 0; i < m.length; i += 3) {
          final v = p.transform.transform3(Vector3(m[i], m[i + 1], m[i + 2]));
          expect(v.x.abs(), lessThanOrEqualTo(t.w * 0.25 + 1e-4), reason: t.id);
          expect(v.y, inInclusiveRange(-1e-6, t.height + 0.01), reason: t.id);
          if (t.mount == RoomMount.wall) {
            expect(v.z, inInclusiveRange(0.009, 0.5), reason: t.id);
          } else {
            expect(
              v.z.abs(),
              // (The ladder's hooks reach over the bookcase's rail.)
              lessThanOrEqualTo(
                t.d * 0.25 + (t.id == 'scLadder' ? 0.045 : 1e-4),
              ),
              reason: t.id,
            );
          }
        }
      }
    }
  });

  test(
    'every look and colourway of each is in the .glb, each its own',
    () async {
      for (final t in schoolObjects) {
        final d = _one(t);
        Future<int> print(PlacedObject Function(PlacedObject o) as) async {
          final root = (await loadGltfModel(
            exportRoomGlb(d.withObject(as(d.object('o0')!))),
          )).node;
          final o = _under(root).firstWhere((n) => n.name == 'obj_o0');
          var h = 17, faces = 0;
          for (final n in _under(o)) {
            final m = n.mesh;
            if (m == null) continue;
            faces += m.triangleCount;
            h = Object.hash(
              h,
              Object.hashAll(m.positions),
              Object.hashAll(m.uvs),
              Object.hashAll(m.colors ?? const []),
              n.material?.color,
            );
          }
          expect(faces, greaterThan(20), reason: t.id);
          return h;
        }

        final ways = {
          for (final w in colourwaysOf(t))
            await print(
              (o) => o.copyWith(colourway: () => w.isOriginal ? null : w.id),
            ),
        };
        expect(ways, hasLength(5), reason: '${t.id} colourways');
      }
    },
  );

  test('a changed picture is another picture in the file', () {
    for (final t in schoolObjects) {
      final looks = [t.tags.swap, ...?t.tags.looks].nonNulls.length;
      if (looks == 0) continue;
      final d = _one(t);
      final files = <int>{
        for (var i = 0; i <= looks; i++)
          Object.hashAll(
            exportRoomGlb(
              d.withObject(
                d
                    .object('o0')!
                    .copyWith(
                      state: {
                        ...d.object('o0')!.state,
                        'alt': i == 1,
                        if (i > 1) 'look': i - 1,
                      },
                    ),
              ),
            ),
          ),
      };
      expect(files, hasLength(looks + 1), reason: t.id);
    }
  });

  test('bookcases meet side by side, the ladder on their rail', () {
    final t = roomObjectType('scBookcase')!;
    var lo = 9.0, hi = -9.0;
    for (final p in t.shape().parts) {
      final m = p.mesh.positions;
      for (var i = 0; i < m.length; i += 3) {
        final x = p.transform.transform3(Vector3(m[i], m[i + 1], m[i + 2])).x;
        lo = math.min(lo, x);
        hi = math.max(hi, x);
      }
    }
    expect(lo, closeTo(-0.5, 1e-6));
    expect(hi, closeTo(0.5, 1e-6));
    // (Its cells in front of theirs, against the wall.)
    final d = _hall([
      ('scBookcase', 6, 0, 0),
      ('scBookcase', 8, 0, 0),
      ('scLadder', 7, 1, 0),
    ]);
    expect(d.objects, hasLength(3));
    final l = (_extras(d, 'o2')['logic']! as Map)['ladder']! as Map;
    expect(l['rungs'], 7);
    expect(l['rolls'], 'x');
    // The rail is 0.225 m out from the case's middle, the ladder's middle
    // 0.75 m: where its rails are at the rail's height is within 8 cm.
    final foot = (l['foot']! as List).cast<num>();
    final top = (l['top']! as List).cast<num>();
    final at = foot[2] + (top[2] - foot[2]) * (2.13 - 0.15) / (top[1] - 0.15);
    expect(0.75 + at - 0.225, inInclusiveRange(0.0, 0.17));
  });

  test('people walk between the desks and over a ring, not through', () {
    final m = WalkMap(
      _hall([
        ('scPupilDesk', 4, 6, 2),
        ('scPupilDesk2', 8, 6, 2),
        ('scRingL', 10, 11, 0),
      ]),
    );
    (double, double, double) go(double x, double z, double dx, double dz) {
      var p = (x, z, 0.0);
      for (var i = 0; i < 60; i++) {
        p = m.move(p.$1, p.$2, p.$3, dx, dz);
      }
      return p;
    }

    // (The room's middle is 0, 0: the gap between the desks is x -3 to
    // -2, the ring's middle x 1, z 1.5... walked right across.)
    final (_, between, _) = go(-2.5, 0.2, 0, -0.05);
    expect(between, lessThan(-2.5));
    final (_, stopped, _) = go(-3.5, 0.2, 0, -0.05);
    expect(stopped, greaterThan(-1.1));
    final (across, _, y) = go(-1.0, 2.5, 0.05, 0);
    expect(across, greaterThan(1.9));
    expect(y, closeTo(0, 1e-6));
  });

  test('a cauldron bubbles and steams while it is on, unless it is empty', () {
    for (final (id, y) in const [
      ('scCauldron', 0.71),
      ('scCauldronFire', 1.11),
    ]) {
      final t = roomObjectType(id)!;
      final e = _extras(_one(t), 'o0');
      expect(e['state'], 'on');
      expect(e['states'], unorderedEquals(['on', 'off']));
      final fx = ((e['logic']! as Map)['effects']! as List).cast<Map>();
      for (var look = 0; look < 4; look++) {
        final here = [
          for (final f in fx)
            if ((f['looks']! as List).contains(look)) f['effect'],
        ];
        expect(here, look == 1 ? isEmpty : ['poison_bubbles', 'food_steam']);
      }
      for (final f in fx) {
        expect(((f['spots']! as List).single as Map)['at'], [0, y, 0]);
      }
    }
  });

  test('rings, seats and the drawer are data a game can use', () {
    for (final (id, metres) in const [
      ('scRingS', 1.5),
      ('scRingM', 2.5),
      ('scRingL', 4.0),
      ('scRingXL', 6.0),
    ]) {
      final e = _extras(_one(roomObjectType(id)!), 'o0');
      expect(e['states'], containsAll(['off', 'on']));
      final logic = e['logic']! as Map;
      expect(logic['light'], isNotNull);
      final fx = (logic['effects']! as List).single as Map;
      expect(fx['effect'], 'cast_circle_rise');
      expect(fx['while'], 'on');
      final spots = (fx['spots']! as List).cast<Map>();
      expect(spots.length, greaterThanOrEqualTo(6));
      for (final s in spots) {
        final at = (s['at']! as List).cast<num>();
        expect(
          math.sqrt(at[0] * at[0] + at[2] * at[2]),
          closeTo(metres / 2 - 0.05, 0.001),
        );
        expect(s['frame'], inInclusiveRange(0, 11));
      }
    }
    expect(
      roomSeats(_one(roomObjectType('scPupilDesk2')!)).map((s) => s.$2.y),
      everyElement(closeTo(0.445, 1e-6)),
    );
    expect(roomSeats(_one(roomObjectType('scPupilDesk2')!)), hasLength(2));
    final desk = _extras(_one(roomObjectType('scTeacherDesk')!), 'o0');
    expect((desk['logic']! as Map)['container'], isNotNull);
    // (A thing already in the suite stands on it.)
    final (d, why) = placeObject(
      _one(roomObjectType('scTeacherDesk')!),
      'tvBottles',
      7,
      5,
      0,
    );
    expect(why, isNull);
    expect(d!.objects.last.on, 'o0');
  });
}
