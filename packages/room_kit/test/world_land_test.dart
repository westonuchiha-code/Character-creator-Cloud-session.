import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';

typedef _P = (double, double, double);

/// The land's triangles in [m] (its grounds and blended chunks), each
/// three corners.
List<List<_P>> _land(RoomModel m) => [
  for (final p in m.root.all)
    if (p.mesh != null &&
        p.layer == -2 &&
        (p.name == 'floor' ||
            p.name.startsWith('ground_') ||
            p.name.startsWith(RegExp(r'terrain_\d'))))
      for (var t = 0; t < p.mesh!.indices.length; t += 3)
        [
          for (var k = 0; k < 3; k++)
            () {
              final i = p.mesh!.indices[t + k] * 3, q = p.mesh!.positions;
              return (q[i], q[i + 1], q[i + 2]);
            }(),
        ],
];

/// The height of [tris] over ([x], [z]) (null: none there), by 4 m
/// squares.
double? Function(double x, double z) _heights(List<List<_P>> tris) {
  final near = <(int, int), List<List<_P>>>{};
  for (final t in tris) {
    int lo(double Function(_P) f) =>
        (t.map(f).reduce(math.min) / 4 - 1e-6).floor();
    int hi(double Function(_P) f) =>
        (t.map(f).reduce(math.max) / 4 + 1e-6).floor();
    for (var i = lo((p) => p.$1); i <= hi((p) => p.$1); i++) {
      for (var j = lo((p) => p.$3); j <= hi((p) => p.$3); j++) {
        (near[(i, j)] ??= []).add(t);
      }
    }
  }
  return (x, z) {
    for (final t in near[((x / 4).floor(), (z / 4).floor())] ?? const []) {
      final [a, b, c] = t as List<_P>;
      final e1x = b.$1 - a.$1, e1z = b.$3 - a.$3;
      final e2x = c.$1 - a.$1, e2z = c.$3 - a.$3;
      final det = e1x * e2z - e2x * e1z;
      if (det.abs() < 1e-9) continue;
      final u = ((x - a.$1) * e2z - e2x * (z - a.$3)) / det;
      final v = (e1x * (z - a.$3) - (x - a.$1) * e1z) / det;
      if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
      return a.$2 + (b.$2 - a.$2) * u + (c.$2 - a.$2) * v;
    }
    return null;
  };
}

/// The land of an area past 100 m a side: big triangles where its shape
/// lets them be, the 1 m squares where it does not (FineLand.size).
void main() {
  final d = worldArea(
    768,
    576,
  ).copyWith(buildings: const [], objects: const []);
  final whole = buildRoomModel(d);
  final tris = _land(whole);

  test('few triangles, and the land as it was to a few centimetres', () {
    // ignore: avoid_print
    print('land: ${tris.length} triangles over ${d.widthM * d.depthM} m²');
    // (As it was: two a square metre.)
    final whole1m = d.widthM * d.depthM * 2;
    expect(tris.length, lessThan(whole1m * 0.75));
    final height = _heights(tris);
    final rnd = math.Random(2);
    var found = 0;
    for (var n = 0; n < 8000; n++) {
      final x = (rnd.nextDouble() - 0.5) * (d.widthM - 1);
      final z = (rnd.nextDouble() - 0.5) * (d.depthM - 1);
      final y = height(x, z);
      // (None drawn: a road, a building or deep water covers it.)
      if (y == null) continue;
      found++;
      // (What stands there stands on the land as drawn.)
      expect(fineLandOf(d).heightAt(x, z), closeTo(y, 2e-3));
      // (At the land's own points, on their squares: the tolerance.)
      final px = (x + d.widthM / 2).roundToDouble();
      final pz = (z + d.depthM / 2).roundToDouble();
      final at = height(px - d.widthM / 2, pz - d.depthM / 2);
      if (at != null) {
        expect(
          at,
          closeTo(
            soilAtGrid(d, px / RoomDesign.cell, pz / RoomDesign.cell),
            FineLand.coarseTolerance * 1.5,
          ),
        );
      }
    }
    expect(found, greaterThan(6000));
  });

  test('close to a road and water: every metre', () {
    final land = fineLandOf(d), net = streetNetOf(d);
    var big = 0;
    for (var j = 0; j < land.nz - 1; j++) {
      for (var i = 0; i < land.nx - 1; i++) {
        final n = land.size(i, j);
        if (n == 1) continue;
        big++;
        final x = i + 0.5 - d.widthM / 2, z = j + 0.5 - d.depthM / 2;
        expect(net.paved(x, z), greaterThan(5));
        if (waterEdge(d, x, z).$1 case final o when o.isFinite) {
          expect(o, greaterThan(2));
        }
      }
    }
    expect(big, greaterThan(20000));
  });

  test('no crack: every side of a triangle is its neighbour\'s too', () {
    // (Sides on 1 m points only: where a road's edge cuts the land the
    // finer cut there closes on the road.)
    final sides = <(int, int, int, int), int>{};
    for (final t in tris) {
      for (var k = 0; k < 3; k++) {
        final (ax, _, az) = t[k];
        final (bx, _, bz) = t[(k + 1) % 3];
        int q(double v) => (v * 100).round();
        final a = (q(ax), q(az)), b = (q(bx), q(bz));
        final first = a.$1 < b.$1 || (a.$1 == b.$1 && a.$2 < b.$2);
        final key = first ? (a.$1, a.$2, b.$1, b.$2) : (b.$1, b.$2, a.$1, a.$2);
        sides[key] = (sides[key] ?? 0) + 1;
      }
    }
    final net = streetNetOf(d);
    var checked = 0;
    for (final MapEntry(key: (ax, az, bx, bz), value: n) in sides.entries) {
      final x = (ax + bx) / 200, z = (az + bz) / 200;
      if (x.abs() > d.widthM / 2 - 0.5 || z.abs() > d.depthM / 2 - 0.5) {
        continue;
      }
      if (net.paved(x, z) < 3) continue;
      if (buildingsNear(d, x, z).isNotEmpty) continue;
      if (waterEdge(d, x, z).$1 < 3) continue;
      checked++;
      expect(n, 2, reason: 'the side from $ax, $az to $bx, $bz (cm)');
    }
    expect(checked, greaterThan(20000));
  });
}
