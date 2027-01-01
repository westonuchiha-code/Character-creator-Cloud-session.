// A street's kerb stands all along its road, and its pavement's outer
// edge down to the land, whatever the widths: also where they come out
// exactly on the half-metre squares it is built in. In the room and in
// its file.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

RoomDesign _street(
  double width,
  double walk, {
  required bool along,
  double kerb = 0.08,
}) => RoomDesign(
  name: 'street',
  width: 80,
  depth: 80,
  floor: 'phGrass',
  outdoor: true,
  streets: [
    RoomStreet(
      id: 's',
      points: along ? const [(10, 40), (70, 40)] : const [(40, 10), (40, 70)],
      width: width,
      walk: walk,
      kerb: kerb,
      centre: StreetLine.none,
    ),
  ],
);

/// The street's meshes in the room and in the file: (what, corners,
/// triangles).
Map<String, List<(List<double>, List<int>)>> _meshes(RoomDesign d) {
  bool take(String n) => n.startsWith('street_') && !n.endsWith('_shine');
  final glb = exportRoomGlb(d);
  final j = glbJson(glb);
  final bin = glbBin(glb);
  return {
    'room': [
      for (final p in buildRoomModel(d).root.all)
        if (take(p.name) && p.mesh != null)
          (p.mesh!.positions, p.mesh!.indices),
    ],
    'file': [
      for (final n in (j['nodes']! as List).cast<Map>())
        if (take('${n['name']}') && n['mesh'] != null)
          for (final p
              in (((j['meshes']! as List)[n['mesh'] as int]
                          as Map)['primitives']
                      as List)
                  .cast<Map>())
            (
              glbFloats(j, bin, (p['attributes'] as Map)['POSITION'] as int),
              glbUshorts(j, bin, p['indices'] as int),
            ),
    ],
  };
}

/// The area of what stands in the plane [off] metres to either side of
/// the street's middle line, between 10 m each way along it.
double _standing(
  List<(List<double>, List<int>)> meshes,
  double middle,
  double off, {
  required bool along,
}) {
  var area = 0.0;
  for (final (p, ix) in meshes) {
    for (var t = 0; t < ix.length; t += 3) {
      final c = [
        for (var k = 0; k < 3; k++)
          (
            along ? p[ix[t + k] * 3] : p[ix[t + k] * 3 + 2],
            p[ix[t + k] * 3 + 1],
            along ? p[ix[t + k] * 3 + 2] : p[ix[t + k] * 3],
          ),
      ];
      if (c.any((v) => ((v.$3 - middle).abs() - off).abs() > 1e-3)) continue;
      if (c.any((v) => v.$1.abs() > 10.01)) continue;
      area +=
          ((c[1].$1 - c[0].$1) * (c[2].$2 - c[0].$2) -
                  (c[2].$1 - c[0].$1) * (c[1].$2 - c[0].$2))
              .abs() /
          2;
    }
  }
  return area;
}

void main() {
  for (final along in [true, false]) {
    test('kerbs and pavements have their faces, '
        '${along ? 'west to east' : 'north to south'}', () {
      for (final (width, walk) in const [
        (4.0, 1.2),
        (4.5, 1.2),
        (4.5, 1.5),
        (5.0, 1.75),
        (5.5, 2.0),
        (6.0, 2.25),
        (6.0, 2.5),
        (6.5, 2.5),
      ]) {
        final d = _street(width, walk, along: along);
        final (x, z) = d.cellCentre(40, 40);
        final middle = along ? z : x;
        _meshes(d).forEach((where, meshes) {
          double high(double off) =>
              _standing(meshes, middle, off, along: along) / 40;
          final what = '$where, road $width, pavement $walk';
          // (From the road, laid 2 cm over the land, up to 8 cm; once.)
          expect(high(width / 2), closeTo(0.06, 1e-3), reason: what);
          // (From 5 cm into the land.)
          expect(high(width / 2 + walk), closeTo(0.13, 1e-3), reason: what);
        });
      }
    });
  }

  test('a road with no pavement frays into the land at any width', () {
    double roadside(double width) {
      var most = 0.0;
      for (final p in buildRoomModel(_street(width, 0, along: true)).root.all) {
        if (!p.name.startsWith('edge_') || p.mesh == null) continue;
        final m = p.mesh!;
        for (var t = 0; t < m.indices.length; t += 3) {
          double at(int k, int c) => m.positions[m.indices[t + k] * 3 + c];
          if (at(0, 0).abs() > 10) continue;
          most +=
              ((at(1, 0) - at(0, 0)) * (at(2, 2) - at(0, 2)) -
                      (at(2, 0) - at(0, 0)) * (at(1, 2) - at(0, 2)))
                  .abs() /
              2;
        }
      }
      return most;
    }

    final usual = roadside(6);
    expect(usual, greaterThan(1));
    for (final width in [4.5, 5.5, 6.5]) {
      expect(roadside(width), greaterThan(usual * 0.6), reason: '$width');
      expect(roadside(width), lessThan(usual * math.sqrt2), reason: '$width');
    }
  });
}
