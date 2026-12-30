// The Japanese school building (BuildingType.school): its front doors
// (GroundFloor.entrance), its clock tower, its roof fence. The doorway,
// its size, the doors open and shut and the collision are in the .glb;
// a character's width goes in through the open doors and not through shut
// ones; any length, the doors anywhere along the front, every facing.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/nature_photos.dart' show buildingFinish;

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

RoomDesign _on(AreaBuilding b) => repairRoom(
  const RoomDesign(
    name: 'Lot',
    width: 120,
    depth: 120,
    floor: 'phGrass',
    outdoor: true,
  ).copyWith(buildings: [b]),
);

AreaBuilding _school([ShutterState doors = ShutterState.closed]) =>
    BuildingType.school.make('school', 20, 30).copyWith(shutter: doors);

/// Whether ([x], [z]) is inside the convex [outline].
bool _in(List<(double, double)> outline, double x, double z) {
  var pos = false, neg = false;
  for (var i = 0; i < outline.length; i++) {
    final (ax, az) = outline[i];
    final (bx, bz) = outline[(i + 1) % outline.length];
    final c = (bx - ax) * (z - az) - (bz - az) * (x - ax);
    if (c > 1e-9) pos = true;
    if (c < -1e-9) neg = true;
  }
  return !(pos && neg);
}

/// What stands in the way at ([x], [z]) between knee and head height.
List<Map> _hit(List<Map> solids, double x, double z) => [
  for (final s in solids)
    if ((s['bottom'] as num) < 1.8 &&
        (s['top'] as num) > 0.3 &&
        _in(
          [
            for (final q in s['outline'] as List)
              (((q as List)[0] as num).toDouble(), (q[1] as num).toDouble()),
          ],
          x,
          z,
        ))
      s,
];

void main() {
  test('three pairs of doors in the middle, true to a character\'s size', () {
    final b = _school(), p = BuildingPlan(b);
    final doors = buildingDoors(b);
    expect([for (final o in doors) o.key], ['door', 'door_left', 'door_right']);
    expect(doors.first.x, closeTo(0, 1e-9));
    for (final o in doors) {
      expect(o.width, 1.8);
      expect(o.z, p.entryFront);
    }
    expect(p.entryHeight, greaterThanOrEqualTo(2.2));
    // (Two steps up to them, each one a step high.)
    expect(p.lift, 0.3);
  });

  test('saved and read back; a plain building\'s file has none of it', () {
    final b = _school().copyWith(doorsAlong: -6);
    final j = jsonDecode(jsonEncode(b.toJson()));
    expect(AreaBuilding.fromJson(j), b);
    final plain = BuildingType.house.make('h', 0, 0).toJson();
    for (final k in ['clockTower', 'roofFence', 'doorsAlong']) {
      expect(plain.containsKey(k), isFalse);
    }
  });

  for (final doors in [ShutterState.closed, ShutterState.open]) {
    test('in the .glb, its doors ${doors.name}', () async {
      final open = doors == ShutterState.open;
      final glb = exportRoomGlb(_on(_school(doors)));
      await loadGltf(glb);
      final nodes = (_json(glb)['nodes']! as List).cast<Map>();
      Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
      final building = node('building_school')['extras'] as Map;

      // The doorways: where, how wide, how high, open or shut.
      final list = (building['doors'] as List).cast<Map>();
      expect(list, hasLength(3));
      for (final info in list) {
        expect(info['kind'], 'doubleDoor');
        expect(info['width'], 1.8);
        expect(info['height'], 2.3);
        expect(info['depth'], 3);
        expect(info['open'], open);
        expect(info['position'], hasLength(3));
        final point = node('school_door_${info['door']}')['extras'] as Map;
        expect(point['leaves'], info['leaves']);
        // Its two leaves: nodes at their hinges, turned as they stand.
        final leaves = (info['leaves'] as List).cast<String>();
        expect(leaves, hasLength(2));
        final ends = <Vector3>[];
        for (final (i, name) in leaves.indexed) {
          final leaf = node(name), ex = leaf['extras'] as Map;
          expect(ex['door'], info['door']);
          expect(ex['axis'], 'Y');
          expect(ex['open'], open);
          final angle = (ex['openAngle'] as num).toDouble();
          expect(angle.abs(), closeTo(1.5, 1e-6));
          final r = [
            for (final v in (leaf['rotation'] as List?) ?? const [0, 0, 0, 1])
              (v as num).toDouble(),
          ];
          expect(2 * math.atan2(r[1], r[3]), closeTo(open ? angle : 0, 1e-4));
          expect(leaf['children'], hasLength(4));
          // (Turned by openAngle its free end goes in, not out over the
          // porch; shut, the two meet in the middle.)
          final w = (ex['width'] as num).toDouble() * (i == 0 ? 1 : -1);
          expect(-math.sin(angle) * w, lessThan(-0.8));
          final at = [
            for (final v in leaf['translation'] as List) (v as num).toDouble(),
          ];
          ends.add(Vector3(at[0] + w, at[1], at[2]));
        }
        expect((ends[1].x - ends[0].x).abs(), lessThan(0.04));
      }

      // The collision: up the middle a way in through each open pair, 0.3 m
      // either side of a runner; a shut one's door stops them.
      final solids = (building['solids'] as List).cast<Map>();
      final p = BuildingPlan(_school(doors));
      for (final (key, x) in p.entryPairs) {
        for (var z = p.dz / 2 + 1; z > p.entryFront - 2.8; z -= 0.1) {
          for (final dx in [-0.3, 0.0, 0.3]) {
            for (final s in _hit(solids, x + dx, z)) {
              expect(s['door'], key, reason: '$key at $z');
            }
          }
        }
        expect(_hit(solids, x, p.entryFront - 0.1), hasLength(1));
        expect(_hit(solids, x, p.entryFront - 3.2), isNotEmpty);
      }
      // (The walls beside them stop anyone.)
      expect(_hit(solids, p.tower.$1 + 0.3, p.entryFront - 0.3), isNotEmpty);
      expect(_hit(solids, -p.w / 2 + 1, p.front - 0.3), isNotEmpty);

      // The clock's hands, to turn.
      final clock = building['clock'] as Map;
      for (final hand in ['hour', 'minute']) {
        final n = node(clock[hand] as String);
        expect((n['extras'] as Map)['axis'], 'Z');
        expect((n['extras'] as Map)['clock'], hand);
      }
      // The entry behind the doors, by day and lit.
      expect((node('school_entry')['extras'] as Map)['litWhen'], isFalse);
      expect((node('school_entry_lit')['extras'] as Map)['litWhen'], isTrue);
    });
  }

  test('its walls and clock face are even, their marks faint', () {
    Iterable<int> seen(String name, int colour) =>
        buildingFinish(name, colour).pixels().toSet();
    int light(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
    final wall = BuildingType.school.make('s', 0, 0);
    expect(wall.wall, WallFinish.plaster);
    expect(seen('plaster', wall.colour), hasLength(1));
    expect(seen('paint', 0xFFFFFFFF), hasLength(1));
    // (The marks end in the wall's own colour, never far from it.)
    final clean = seen('plaster', wall.colour).single;
    final marks = seen('plasterWear', wall.colour);
    expect(marks, contains(clean));
    for (final c in marks) {
      expect(light(c), greaterThan(light(clean) * 0.85));
    }
    final m = buildRoomModel(_on(_school()));
    final names = {for (final p in m.root.all) p.material};
    expect(names, contains('building:plaster_FBF4E2'));
    expect(names, contains('building:plasterWear_FBF4E2'));
    expect(names.where((n) => n.contains('stucco')), isEmpty);
    // (The doors' sill is the porch's concrete, not painted wall; the
    // porch's front stands clear of the ground's skirt behind it.)
    final p = BuildingPlan(_school());
    final z1 = p.entryFront + BuildingPlan.porchDepth;
    for (final q in m.root.all) {
      final mesh = q.mesh;
      if (mesh == null || !q.name.startsWith('school_')) continue;
      final at = mesh.positions, ix = mesh.indices;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        double c(int k, int axis) => at[ix[t + k] * 3 + axis];
        final flat = [0, 1, 2].every((k) => c(k, 1).abs() < 1e-3);
        if (flat && q.material.contains('plaster')) {
          fail('a painted face on the floor in ${q.name}');
        }
        if (!q.name.endsWith('_ground') && !q.name.contains('_door')) {
          expect(
            [0, 1, 2].every((k) => (c(k, 2) - z1).abs() < 0.005),
            isFalse,
            reason: '${q.name} in the plane of the ground\'s skirt',
          );
        }
      }
    }
    // (Another building keeps its own walls.)
    final h = buildRoomModel(_on(BuildingType.house.make('h', 20, 20)));
    expect(h.root.all.where((p) => p.material.contains('plaster')), isEmpty);
  });

  test('any length, the doors anywhere along it', () {
    for (final width in [14, 20, 24, 40, 56, 80]) {
      for (final along in [-60, -8, -2, 0, 5, 60]) {
        for (final tower in [true, false]) {
          final b = _school().copyWith(
            width: width,
            depth: 18,
            doorsAlong: along,
            clockTower: tower,
          );
          final p = BuildingPlan(b), why = '$width $along $tower';
          final (x0, x1, _, _) = p.body(0);
          final (e0, e1) = p.entrySpan;
          expect(e0, greaterThan(x0), reason: why);
          expect(e1, lessThan(x1), reason: why);
          if (p.clockTower) {
            expect(p.tower.$1, lessThan(e0), reason: why);
            expect(p.tower.$2, greaterThan(e1), reason: why);
            expect(p.tower.$1, greaterThan(x0), reason: why);
            expect(p.tower.$2, lessThan(x1), reason: why);
          }
        }
      }
    }
    // The size asked for a 28 x 9 m plot, the doors 1 m to the left.
    final b = _school().copyWith(width: 56, depth: 18, doorsAlong: -2);
    expect(buildingDoors(b).first.x, closeTo(-1, 1e-9));
  });

  test('on every facing the way up to the doors is kept clear', () {
    for (final f in BuildingFacing.values) {
      final d = _on(_school().copyWith(facing: f));
      final b = d.buildings.single, p = BuildingPlan(b);
      final (x, _, z) = buildingToRoom(d, b, 0, 0, 0, p.dz / 2 + 0.6);
      expect(inDoorway(d, x, z), isTrue, reason: f.name);
    }
  });
}
