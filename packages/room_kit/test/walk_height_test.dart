// The land drawn is the land a game walks on: everywhere on the terrain
// mesh (not only at its 1 m points) its height is the room's ground
// height (groundHeight), however close and however different the
// building pads, streets and paved patches it is graded to.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Every drawn land triangle's worst gap between its own height and
/// [groundHeight] (at its middle, its sides' middles and in between),
/// with where it is.
(double, double, double, int) worstGap(RoomDesign d) {
  final m = buildRoomModel(d);
  var worst = 0.0, wx = 0.0, wz = 0.0;
  var tris = 0;
  for (final p in m.root.all) {
    if (!(p.name == 'floor' || p.name.startsWith('terrain_')) ||
        p.name == 'terrain_edge') {
      continue;
    }
    final mesh = p.mesh;
    if (mesh == null) continue;
    final v = mesh.positions, ix = mesh.indices;
    for (var k = 0; k < ix.length; k += 3) {
      tris++;
      final a = ix[k] * 3, b = ix[k + 1] * 3, c = ix[k + 2] * 3;
      for (final (u, w) in const [
        (1 / 3, 1 / 3),
        (0.5, 0.0),
        (0.0, 0.5),
        (0.5, 0.5),
        (0.25, 0.25),
        (0.5, 0.25),
        (0.25, 0.5),
      ]) {
        final t = 1 - u - w;
        double at(int o) => v[a + o] * t + v[b + o] * u + v[c + o] * w;
        final x = at(0), z = at(2);
        final g = groundHeight(d, x, z);
        final e = (at(1) - g).abs();
        if (e > worst) {
          worst = e;
          wx = x;
          wz = z;
        }
      }
    }
  }
  return (worst, wx, wz, tris);
}

RoomTerrain slope(RoomDesign d, double Function(int i, int j) f) {
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  final h = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      h[j * nx + i] = f(i, j);
    }
  }
  return RoomTerrain(nx: nx, nz: nz, heights: h);
}

void main() {
  const base = RoomDesign(
    name: 'Walk',
    width: 80,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
  );

  test('close houses at very different heights, a terraced row', () {
    // (Houses half a metre apart across a 1 in 3 slope, a terraced row
    // down it, and a street of other types behind.)
    final t = BuildingType.values.first;
    final w = t.make('x', 0, 0).width;
    final out = <AreaBuilding>[
      for (var k = 0; k < 4; k++) t.make('h$k', 2 + k * (w + 1), 2),
      t.make('row', 2, 30).copyWith(units: 3, facing: BuildingFacing.left),
    ];
    var x = 2;
    for (final o in BuildingType.values.skip(1).take(4)) {
      final b = o.make(o.name, x, 52);
      if (x + b.width > 78) break;
      out.add(b);
      x += b.width + 1;
    }
    final d0 = base.copyWith(buildings: out);
    final d = d0.copyWith(
      terrain: () => slope(
        d0,
        (i, j) => 20 + i * 0.33 - j * 0.2 + math.sin(j * 0.5) * 0.6,
      ),
    );
    final r = repairRoom(d);
    expect(r.buildings.length, d.buildings.length, reason: 'all fit');
    final (e, ex, ez, n) = worstGap(r);
    // ignore: avoid_print
    print('worst $e at ($ex, $ez), $n triangles');
    expect(e, lessThan(0.005), reason: 'at ($ex, $ez)');
  });
}
