// The floor runs level through every building's doors: nothing stands up
// across a doorway at the ground, in front of it, in it or on the floor
// behind an open one (the concrete band round a building's foot stops at
// each door). In the room, in the .glb and in its collision; every form
// and ground floor, the shutters open and shut.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// The highest thing at most knee high over ([x], [z]) under [root], over
/// the floor at [floor] (0: nothing on it). The doors' own leaves are left
/// out: they turn.
double _step(List<List<double>> tris, double x, double z, double floor) {
  var high = 0.0;
  for (final t in tris) {
    final d = (t[5] - t[8]) * (t[0] - t[6]) + (t[6] - t[3]) * (t[2] - t[8]);
    if (d.abs() < 1e-9) continue;
    final a = ((t[5] - t[8]) * (x - t[6]) + (t[6] - t[3]) * (z - t[8])) / d;
    final b = ((t[8] - t[2]) * (x - t[6]) + (t[0] - t[6]) * (z - t[8])) / d;
    final c = 1 - a - b;
    if (a < 0 || b < 0 || c < 0) continue;
    final y = a * t[1] + b * t[4] + c * t[7] - floor;
    if (y > high && y < 0.6) high = y;
  }
  return high;
}

/// The lowest height, up to 0.3 m over [floor], at which something stands
/// in the way from ([ax], [az]) to ([bx], [bz]) (null: nothing does).
double? _wall(
  List<List<double>> tris,
  (double, double) from,
  (double, double) to,
  double floor,
) {
  final d = Vector3(to.$1 - from.$1, 0, to.$2 - from.$2);
  for (final h in const [0.03, 0.08, 0.13, 0.2, 0.28]) {
    final o = Vector3(from.$1, floor + h, from.$2);
    for (final t in tris) {
      final a = Vector3(t[0], t[1], t[2]);
      final e1 = Vector3(t[3], t[4], t[5]) - a;
      final e2 = Vector3(t[6], t[7], t[8]) - a;
      final q = d.cross(e2), det = e1.dot(q);
      if (det.abs() < 1e-9) continue;
      final s = o - a, u = s.dot(q) / det;
      if (u < 0 || u > 1) continue;
      final w = s.cross(e1), v = d.dot(w) / det;
      if (v < 0 || u + v > 1) continue;
      final k = e2.dot(w) / det;
      if (k >= 0 && k <= 1) return h;
    }
  }
  return null;
}

/// The triangles under [root] near the ground, in its space.
List<List<double>> _low(Node root, String id, double floor) {
  final out = <List<double>>[];
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null || !n.name.startsWith(id) || n.name.contains('_leaf_')) {
      return;
    }
    final at = [
      for (var i = 0; i < m.positions.length; i += 3)
        world.transformed3(
          Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
        ),
    ];
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      final c = [for (var k = 0; k < 3; k++) at[m.indices[t + k]]];
      if (c.every((v) => v.y > floor + 0.6)) continue;
      out.add([
        for (final v in c) ...[v.x, v.y, v.z],
      ]);
    }
  });
  return out;
}

Map _extras(Uint8List glb, String node) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  return (j['nodes'] as List).cast<Map>().firstWhere(
        (n) => n['name'] == node,
      )['extras']
      as Map;
}

bool _in(List outline, double x, double z) {
  var pos = false, neg = false;
  for (var i = 0; i < outline.length; i++) {
    final a = (outline[i] as List).cast<num>();
    final b = (outline[(i + 1) % outline.length] as List).cast<num>();
    final c = (b[0] - a[0]) * (z - a[1]) - (b[1] - a[1]) * (x - a[0]);
    if (c > 1e-9) pos = true;
    if (c < -1e-9) neg = true;
  }
  return !(pos && neg);
}

void main() {
  final kinds = <(String, AreaBuilding)>[
    for (final t in BuildingType.values) (t.name, t.make('b', 20, 20)),
    for (final form in BuildingForm.values)
      for (final g in GroundFloor.values)
        (
          '${form.name} ${g.name}',
          BuildingType.house
              .make('b', 20, 20)
              .copyWith(form: form, ground: g, width: 32, depth: 20),
        ),
    // (Deeper than wide: the ground round a dome's foot reaches furthest
    // out in front.)
    for (final form in [
      BuildingForm.dome,
      BuildingForm.halfDome,
      BuildingForm.cone,
    ])
      (
        'deep ${form.name}',
        BuildingType.house
            .make('b', 20, 20)
            .copyWith(form: form, width: 16, depth: 32),
      ),
    ('timbered', BuildingType.house.make('b', 20, 20).copyWith(timbered: true)),
    (
      'school, no tower',
      BuildingType.school.make('b', 20, 20).copyWith(clockTower: false),
    ),
  ];
  for (final shutter in [ShutterState.open, ShutterState.closed]) {
    test('level through every door, shutters ${shutter.name}', () async {
      final bad = <String>[];
      for (final (name, made) in kinds) {
        final b = made.copyWith(shutter: shutter);
        final d = repairRoom(
          const RoomDesign(
            name: 'Lot',
            width: 120,
            depth: 100,
            floor: 'phGrass',
            outdoor: true,
          ).copyWith(buildings: [b]),
        );
        final own = d.buildings.first;
        final doors = [
          for (final piece in buildingPieces(own))
            if (!piece.onTop)
              for (final o in buildingDoors(piece.body))
                // (A stall's is its counter.)
                if (o.floor == 0 && piece.body.ground != GroundFloor.stall)
                  (piece.body, BuildingPlan(piece.body), o),
        ];
        if (doors.isEmpty) continue;
        final base = buildingBase(d, own).$1;
        final glb = exportRoomGlb(d);
        final views = {
          'room': (await instantiateRoom(buildRoomModel(d))).root,
          '.glb': await loadGltf(glb),
        };
        final solids =
            ((_extras(glb, 'building_b')['solids'] as List?) ?? const [])
                .cast<Map>();
        for (final (body, p, o) in doors) {
          // (How far in it is open floor: an entry's and an open bay's
          // room; any other, as far as the door set back in the wall.)
          final open = shutter == ShutterState.open;
          final deep = p.entrance
              ? p.entryDepth - 0.1
              : o.key.startsWith('bay') && open
              ? 4.0
              : 0.1;
          // (An arch hut's door is 1 m wide in any front but glass.)
          final wide = body.form == BuildingForm.arch ? 1.0 : o.width;
          final spots = [
            for (var k = 1; k < 8; k++)
              for (var z = o.z + 0.3; z > o.z - deep; z -= 0.02)
                (o.x + (k / 8 - 0.5) * wide, z),
          ];
          for (final e in views.entries) {
            final tris = _low(e.value, 'b_', base);
            var high = 0.0;
            for (var k = 1; k < 8; k++) {
              // (A shop's shutter, shut, is across its door.)
              if (!open && body.ground == GroundFloor.shop) break;
              final x = o.x + (k / 8 - 0.5) * wide;
              (double, double) at(double z) {
                final (rx, _, rz) = buildingToRoom(d, body, base, x, 0, z);
                return (rx, rz);
              }

              final h = _wall(tris, at(o.z + 0.3), at(o.z - deep), base);
              if (h != null && h > high) high = h;
            }
            for (final (x, z) in spots) {
              final (rx, _, rz) = buildingToRoom(d, body, base, x, 0, z);
              final h = _step(tris, rx, rz, base);
              if (h > high) high = h;
            }
            // (Outside walkways: a kerb of paving along the front. A
            // container's bottom rail: under a door of its own steel.)
            final own0 = p.walkways
                ? 0.12
                : body.form == BuildingForm.containers &&
                      !p.entrance &&
                      !o.key.startsWith('bay')
                ? 0.14
                : 0.0;
            if (high > own0 + 0.02) {
              bad.add(
                '$name, ${o.key}, ${e.key}: ${(high * 100).round()} cm up',
              );
            }
          }
          for (final s in solids) {
            if (s['door'] != null || s['steps'] == true) continue;
            final top = (s['top'] as num) - 0.02;
            if (top <= 0 || (s['bottom'] as num) > 0.6 || top > 0.6) continue;
            final (cx, _, cz) = buildingToRoom(d, body, 0, 0, 0, 0);
            final (ox, _, oz) = buildingToRoom(d, own, 0, 0, 0, 0);
            if (spots.any(
              (q) => _in(s['outline'] as List, q.$1 + cx - ox, q.$2 + cz - oz),
            )) {
              bad.add('$name, ${o.key}, collision: $top m up');
            }
          }
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });
  }
}
