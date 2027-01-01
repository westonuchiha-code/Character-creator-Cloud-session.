// A building's back and side doors (AreaBuilding.backDoor, leftDoor,
// rightDoor): on every form with every ground floor, whichever way it
// faces, drawn where the export says, level to walk to, their steps down to
// the ground, their collision; none where a wing or stairs stand; nothing
// about a building without them changed.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'building_seams_test.dart' show tJunctions;

const _lot = RoomDesign(
  name: 'Lot',
  width: 120,
  depth: 120,
  floor: 'phGrass',
  outdoor: true,
);

AreaBuilding _all(AreaBuilding b) =>
    b.copyWith(backDoor: true, leftDoor: true, rightDoor: true);

Map _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
}

Map _extras(Map j, String node) =>
    (j['nodes'] as List).cast<Map>().firstWhere(
          (n) => n['name'] == node,
        )['extras']
        as Map;

/// The triangles of the building's own meshes under [root], the doors'
/// leaves left out.
List<List<Vector3>> _tris(Node root) {
  final out = <List<Vector3>>[];
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null || !n.name.startsWith('b_') || n.name.contains('_leaf_')) {
      return;
    }
    if (n.name.endsWith('_shadow')) return;
    final at = [
      for (var i = 0; i < m.positions.length; i += 3)
        world.transformed3(
          Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
        ),
    ];
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      out.add([for (var k = 0; k < 3; k++) at[m.indices[t + k]]]);
    }
  });
  return out;
}

/// How far from [o] along [d] (a unit way) the first of [tris] is.
double _hit(List<List<Vector3>> tris, Vector3 o, Vector3 d) {
  var best = double.infinity;
  for (final [a, b, c] in tris) {
    final e1 = b - a, e2 = c - a, q = d.cross(e2), det = e1.dot(q);
    if (det.abs() < 1e-9) continue;
    final s = o - a, u = s.dot(q) / det;
    if (u < 0 || u > 1) continue;
    final w = s.cross(e1), v = d.dot(w) / det;
    if (v < 0 || u + v > 1) continue;
    final k = e2.dot(w) / det;
    if (k > 0 && k < best) best = k;
  }
  return best;
}

/// Everything wrong with the back and side doors of [made], alone in [lot].
Future<(int, List<String>)> _faults(
  String name,
  AreaBuilding made, [
  RoomDesign lot = _lot,
]) async {
  final d = repairRoom(lot.copyWith(buildings: [made]));
  final b = d.buildings.single, p = BuildingPlan(b);
  final glb = exportRoomGlb(d), j = _json(glb);
  final extras = _extras(j, 'building_b');
  final base = buildingBase(d, b).$1;
  final views = {
    'room': _tris((await instantiateRoom(buildRoomModel(d))).root),
    '.glb': _tris(await loadGltf(glb)),
  };
  final bad = <String>[];
  final shut = b.shutter == ShutterState.closed;
  for (final o in p.otherDoors) {
    final gate = b.form == BuildingForm.walled;
    void no(String why) => bad.add('$name ${b.facing.name}, ${o.key}: $why');
    final info = (extras['doors'] as List)
        .cast<Map>()
        .where((m) => m['door'] == o.key)
        .firstOrNull;
    if (info == null) {
      no('not in the .glb');
      continue;
    }
    if (info['side'] != o.side.name) no('side ${info['side']}');
    if (_extras(j, 'b_door_${o.key}')['door'] != o.key) no('no point');
    final at = [for (final v in info['position'] as List) (v as num) * 1.0];
    final yaw = (info['facing'] as num) * math.pi / 180;
    final out = Vector3(math.sin(yaw), 0, math.cos(yaw));
    final along = Vector3(out.z, 0, -out.x);
    // (Out of the building, not into it.)
    final outside = Vector3(at[0], 0, at[2]) + out * 1.0;
    if (buildingInside(d, b, outside.x, outside.z) > 0) no('faces in');
    if (!inDoorway(d, outside.x, outside.z)) no('its way out not kept clear');
    // Its face, set back from the wall round it; its width.
    for (final MapEntry(key: view, value: tris) in views.entries) {
      double deep(double a, double y) =>
          _hit(
            tris,
            Vector3(at[0], base + y, at[2]) + along * a + out * 0.62,
            -out,
          ) -
          0.62;
      final h = o.width / 2;
      final set = gate
          ? (shut ? 0.17 : 1.0)
          : o.depth > 0
          ? o.depth
          : p.porchOn(o.side)
          ? 0.25
          : 0.14;
      for (final a in [-h + 0.06, 0.1, h - 0.06]) {
        // (An open gate's leaves stand at its sides.)
        if (gate && !shut && a != 0.1) continue;
        final got = deep(a, 1.3);
        if (gate && !shut ? got < set : (got - set).abs() > 0.03) {
          no('$view: ${got.toStringAsFixed(2)} in at $a, not $set');
        }
      }
      for (final a in [-h - 0.05, h + 0.05]) {
        final got = deep(a, 1.3);
        if (got > 0.03) no('$view: open past its width at $a ($got)');
      }
      // Nothing to trip on, from the step to the door.
      final own = b.form == BuildingForm.containers && o.side == DoorSide.back;
      for (final a in [-h + 0.1, 0.0, h - 0.1]) {
        for (final y in [0.03, 0.09, 0.2]) {
          if (own && o.depth == 0 && y < 0.15) continue;
          if (gate && !shut && a != 0) continue;
          if (deep(a, y) < math.min(set, 0.14) - 0.02)
            no('$view: a sill $y up');
        }
      }
      // Its step: from the floor down to the ground, no rise over 20 cm.
      if (gate && info['step'] == null) continue;
      final step = info['step'] as Map;
      if (!(j['nodes'] as List).any((n) => n['name'] == step['part'])) {
        no('no step node');
      }
      final reach = (step['reach'] as num).toDouble();
      var last = 0.0;
      for (var r = 0.1; r < reach + 0.6; r += 0.05) {
        final q = Vector3(at[0], 0, at[2]) + out * r;
        final top = Vector3(q.x, base + 0.5, q.z);
        final solid = 0.5 - _hit(tris, top, Vector3(0, -1, 0));
        final land = groundHeight(d, q.x, q.z) - base;
        final y = math.max(solid, land);
        if ((y - last).abs() > 0.215) {
          no('$view: ${(y - last).toStringAsFixed(2)} at once, $r m out');
        }
        last = y;
      }
    }
    // Its collision: the way to it free, the wall (or shut door) behind.
    final solids = (extras['solids'] as List).cast<Map>();
    bool stands(double out, double y) {
      final (dx, dz) = o.side.place(0, out);
      return solids.any((s) {
        if ((s['bottom'] as num) > y || (s['top'] as num) < y) return false;
        final q = [
          for (final v in s['outline'] as List)
            ((v as List)[0] as num, v[1] as num),
        ];
        var pos = false, neg = false;
        for (var i = 0; i < q.length; i++) {
          final (ax, az) = q[i];
          final (bx, bz) = q[(i + 1) % q.length];
          final c = (bx - ax) * (o.z + dz - az) - (bz - az) * (o.x + dx - ax);
          if (c > 1e-9) pos = true;
          if (c < -1e-9) neg = true;
        }
        return !(pos && neg);
      });
    }

    for (final r in [0.05, 0.5, 1.0]) {
      if (stands(r, 0.6)) no('collision $r m out');
    }
    if (!gate && !stands(-0.1, 1)) no('no collision at the door');
    if (gate && shut && !stands(-0.1, 1)) no('its gate is not solid');
    if (gate && !shut && stands(-0.1, 1)) no('its gateway is solid');
    if (o.depth > 0) {
      final door = solids.where((s) => s['door'] == o.key);
      if (door.length != 1) no('${door.length} door solids');
      if (stands(-1, 1)) no('its entry is solid');
      for (final side in ['left', 'right']) {
        final leaf = _extras(j, 'b_${o.key}_leaf_$side');
        if (leaf['opens'] != true) no('$side leaf does not open');
      }
    }
  }
  return (p.otherDoors.length, bad);
}

void main() {
  test('every form and ground floor: drawn, exported, level, solid', () async {
    final bad = <String>[];
    var seen = 0, k = 0;
    for (final form in BuildingForm.values) {
      for (final ground in GroundFloor.values) {
        for (final shutter in [ShutterState.open, ShutterState.closed]) {
          final b = _all(
            BuildingType.house
                .make('b', 40, 40)
                .copyWith(
                  form: form,
                  ground: ground,
                  shutter: shutter,
                  width: 34,
                  depth: 24,
                  arches: k.isOdd,
                  facing: BuildingFacing.values[k ~/ 2 % 4],
                ),
          );
          k++;
          final (n, wrong) = await _faults(
            '${form.name} ${ground.name} ${shutter.name}',
            b,
          );
          if (n != 3) bad.add('${form.name} ${ground.name}: $n doors');
          seen += n;
          bad.addAll(wrong);
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
    expect(seen, greaterThan(400));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('every type, every way it faces; a deck', () async {
    final bad = <String>[];
    for (final t in BuildingType.values) {
      final made = _all(t.make('b', 40, 40));
      if (made.wings.isNotEmpty || made.units > 1) continue;
      for (final f in BuildingFacing.values) {
        bad.addAll((await _faults(t.name, made.copyWith(facing: f))).$2);
      }
    }
    for (final form in [
      BuildingForm.box,
      BuildingForm.rounded,
      BuildingForm.containers,
    ]) {
      final b = _all(
        BuildingType.house.make('b', 40, 40).copyWith(form: form, deck: true),
      );
      expect(doorStep(BuildingPlan(b).lift).rises, 4);
      bad.addAll((await _faults('${form.name} deck', b)).$2);
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('on a hill', () async {
    final (nx, nz) = RoomTerrain.pointsFor(_lot.width, _lot.depth);
    final h = Float32List(nx * nz);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        h[j * nx + i] = i * 0.18 + j * 0.12;
      }
    }
    final hill = _lot.copyWith(
      terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
    );
    final bad = <String>[];
    for (final form in BuildingForm.values) {
      for (final f in BuildingFacing.values) {
        final b = _all(
          BuildingType.house
              .make('b', 40, 40)
              .copyWith(form: form, width: 24, depth: 20, facing: f),
        );
        bad.addAll((await _faults('${form.name} hill', b, hill)).$2);
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('no open seams', () {
    for (final form in BuildingForm.values) {
      for (final ground in [GroundFloor.house, GroundFloor.entrance]) {
        final d = repairRoom(
          _lot.copyWith(
            buildings: [
              _all(
                BuildingType.house
                    .make('b', 40, 40)
                    .copyWith(form: form, ground: ground, width: 30, depth: 24),
              ),
            ],
          ),
        );
        final root = buildRoomModel(d).root.all
            .firstWhere((p) => p.name == 'building_b');
        final (where, n) = tJunctions([
          for (final p in root.children)
            if (p.mesh case final m? when p.extras['ground'] != true) m,
        ]);
        expect(n, 0, reason: '${form.name} ${ground.name}: $where');
      }
    }
  });

  test('kept in a saved building; without them nothing is written', () {
    final plain = BuildingType.house.make('b', 40, 40);
    for (final k in ['backDoor', 'leftDoor', 'rightDoor']) {
      expect(plain.toJson().containsKey(k), isFalse);
    }
    expect(buildingDoorKeys(plain), ['door']);
    final all = _all(plain);
    expect(AreaBuilding.fromJson(all.toJson()), all);
    expect(all == plain, isFalse);
    expect(buildingDoorKeys(all), [
      'door',
      'back_door',
      'left_door',
      'right_door',
    ]);
    final linked = all.copyWith(rooms: {'back_door': 'Kitchen'});
    final d = repairRoom(_lot.copyWith(buildings: [linked]));
    final door = _extras(_json(exportRoomGlb(d)), 'b_door_back_door');
    expect(door['room'], 'Kitchen');
  });

  test('none where a wing or a neighbour stands; marked', () {
    const part = AreaBuilding(id: '', x: 0, z: 0, width: 8, depth: 8);
    for (final f in BuildingFacing.values) {
      final b = _all(BuildingType.house.make('b', 40, 40)).copyWith(
        facing: f,
        wings: [
          const BuildingWing(side: WingSide.back, part: part),
          BuildingWing(side: WingSide.left, part: _all(part)),
        ],
      );
      expect(buildingDoorKeys(b), [
        'door',
        'right_door',
        'w1_door',
        'w2_door',
        'w2_back_door',
        'w2_left_door',
      ], reason: f.name);
      expect(missingDoors(b), [
        ('', DoorSide.back),
        ('', DoorSide.left),
        ('w2_', DoorSide.right),
      ]);
      final d = repairRoom(_lot.copyWith(buildings: [b]));
      // (The whole building's node: its main piece has its name too.)
      final extras = (_json(exportRoomGlb(d))['nodes'] as List)
          .cast<Map>()
          .map((n) => n['extras'])
          .whereType<Map>()
          .firstWhere((e) => e['pieces'] != null);
      expect(
        [for (final m in extras['doorMarks'] as List) (m as Map)['door']],
        ['back_door', 'left_door', 'w2_right_door'],
      );
    }
    // A terraced row: a back door each, side doors at its ends.
    final row = _all(BuildingType.terrace.make('b', 20, 40));
    final keys = buildingDoorKeys(row), n = row.units;
    expect(keys.where((k) => k.endsWith('back_door')), hasLength(n));
    expect(keys.where((k) => k.endsWith('left_door')), ['u1_left_door']);
    expect(keys.where((k) => k.endsWith('right_door')), ['u${n}_right_door']);
    expect(missingDoors(row), isEmpty);
  });
}
