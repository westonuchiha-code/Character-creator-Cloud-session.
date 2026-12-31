// Every ground-floor door is one width: the door drawn, the width the
// .glb gives a game, and the door's own collision where it has one (a
// service bay, a school entrance, a compound's gate). Every form with
// every ground floor, and every type.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map _extras(Uint8List glb, String node) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  return (j['nodes'] as List).cast<Map>().firstWhere(
        (n) => n['name'] == node,
      )['extras']
      as Map;
}

/// The triangles of building b's own faces that cross height [y], in the
/// space of [root].
List<List<Vector3>> _at(Node root, double y) {
  final out = <List<Vector3>>[];
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null ||
        !n.name.startsWith('b_') ||
        !n.name.contains('_building')) {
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
      if (c.every((v) => v.y > y) || c.every((v) => v.y < y)) continue;
      out.add(c);
    }
  });
  return out;
}

/// How far out in front (z) the building stands at ([x], [y]).
double _front(List<List<Vector3>> tris, double x, double y) {
  var best = double.negativeInfinity;
  for (final [a, b, c] in tris) {
    final d = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
    if (d.abs() < 1e-9) continue;
    final u = ((b.y - c.y) * (x - c.x) + (c.x - b.x) * (y - c.y)) / d;
    final v = ((c.y - a.y) * (x - c.x) + (a.x - c.x) * (y - c.y)) / d;
    if (u < 0 || v < 0 || u + v > 1) continue;
    final z = u * a.z + v * b.z + (1 - u - v) * c.z;
    if (z > best) best = z;
  }
  return best;
}

void main() {
  final base = BuildingType.house.make('b', 20, 20);
  final kinds = <(String, AreaBuilding)>[
    for (final t in BuildingType.values) (t.name, t.make('b', 20, 20)),
    // (Wide enough for each: service bays need 6.3 m of flat front, which a
    // short rounded building has not.)
    for (final form in BuildingForm.values)
      for (final g in GroundFloor.values)
        for (final (size, w, arches) in [
          ('', 32, false),
          (' arched', 34, true),
        ])
          (
            '${form.name} ${g.name}$size',
            base.copyWith(
              form: form,
              ground: g,
              width: w,
              depth: 20,
              arches: arches,
            ),
          ),
  ];
  test('drawn, exported and collision: one width', () async {
    final bad = <String>[];
    var seen = 0, solid = 0;
    for (final (name, made) in kinds) {
      // (A shop's shutter would cover its door; shut, a gate, a bay and an
      // entrance have their door's collision across the whole way.)
      final d = repairRoom(
        const RoomDesign(
          name: 'Lot',
          width: 120,
          depth: 100,
          floor: 'phGrass',
          outdoor: true,
        ).copyWith(
          buildings: [
            made.copyWith(
              shutter: made.ground == GroundFloor.shop
                  ? ShutterState.none
                  : ShutterState.closed,
            ),
          ],
        ),
      );
      final own = d.buildings.first;
      final glb = exportRoomGlb(d);
      final extras = _extras(glb, 'building_b');
      final given = (extras['doors'] as List? ?? const []).cast<Map>();
      final floor = buildingBase(d, own).$1;
      final views = {
        'room': _at(
          (await instantiateRoom(buildRoomModel(d))).root,
          floor + 0.7,
        ),
        '.glb': _at(await loadGltf(glb), floor + 0.7),
      };
      for (final piece in buildingPieces(own)) {
        final b = piece.body;
        if (piece.onTop) continue;
        final solids = (_extras(glb, 'building_${b.id}')['solids'] as List)
            .cast<Map>();
        for (final o in buildingDoors(b)) {
          // (A boxy stall's is its counter, over 0.95 m up.)
          if (o.floor > 0) continue;
          if (b.form.fronted && b.ground == GroundFloor.stall) continue;
          final key = '${piece.prefix}${o.key}';
          final info = given.where((m) => m['door'] == key).firstOrNull;
          if (info == null) {
            bad.add('$name, $key: not in the .glb');
            continue;
          }
          seen++;
          final width = (info['width'] as num).toDouble();
          final (cx, _, cz) = buildingToRoom(d, b, 0, o.x, 0, o.z);
          for (final e in views.entries) {
            // Out from its middle to where the wall stands again.
            double edge(int side) {
              var r = 0.0;
              while (r < 9 &&
                  _front(e.value, cx + side * (r + 0.01), floor + 0.7) <
                      cz - 0.08) {
                r += 0.01;
              }
              return r;
            }

            final drawn = edge(1) + edge(-1);
            // (An arch hut's shop or lobby front is glass from side to
            // side, its door a part of that.)
            final glass =
                b.form == BuildingForm.arch &&
                (b.ground == GroundFloor.shop || b.ground == GroundFloor.lobby);
            if (glass ? drawn < width : (drawn - width).abs() > 0.08) {
              bad.add(
                '$name, $key, ${e.key}: drawn ${drawn.toStringAsFixed(2)}, '
                'exported $width',
              );
            }
          }
          for (final s in solids.where((s) => s['door'] == key)) {
            solid++;
            final xs = [
              for (final q in s['outline'] as List) ((q as List)[0] as num),
            ]..sort();
            if ((xs.last - xs.first - width).abs() > 0.02) {
              bad.add('$name, $key: collision ${xs.last - xs.first}');
            }
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
    expect(seen, greaterThan(100));
    expect(solid, greaterThan(20));
  });
}
