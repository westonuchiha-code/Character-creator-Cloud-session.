import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Everything solid from above in [m]: its land, roads and their sides,
/// as triangles by 2 m squares; the highest and the lowest over a point.
(double, double)? Function(double x, double z) _solid(RoomModel m) {
  final near = <(int, int), List<List<double>>>{};
  void walk(RoomPart p, double ox, double oy, double oz) {
    final at = p.position;
    final x = ox + at.x, y = oy + at.y, z = oz + at.z;
    final mesh = p.mesh;
    if (mesh != null && p.visible && p.layer < 0 && !p.name.startsWith('sky')) {
      final q = mesh.positions;
      for (var t = 0; t < mesh.indices.length; t += 3) {
        final v = <double>[
          for (var k = 0; k < 3; k++) ...[
            q[mesh.indices[t + k] * 3] + x,
            q[mesh.indices[t + k] * 3 + 1] + y,
            q[mesh.indices[t + k] * 3 + 2] + z,
          ],
        ];
        final x0 = math.min(v[0], math.min(v[3], v[6]));
        final x1 = math.max(v[0], math.max(v[3], v[6]));
        final z0 = math.min(v[2], math.min(v[5], v[8]));
        final z1 = math.max(v[2], math.max(v[5], v[8]));
        for (var i = (x0 / 2).floor(); i <= (x1 / 2).floor(); i++) {
          for (var j = (z0 / 2).floor(); j <= (z1 / 2).floor(); j++) {
            (near[(i, j)] ??= []).add(v);
          }
        }
      }
    }
    for (final c in p.children) {
      walk(c, x, y, z);
    }
  }

  walk(m.root, 0, 0, 0);
  return (x, z) {
    double? hi, lo;
    for (final v in near[((x / 2).floor(), (z / 2).floor())] ?? const []) {
      final e1x = v[3] - v[0], e1z = v[5] - v[2];
      final e2x = v[6] - v[0], e2z = v[8] - v[2];
      final det = e1x * e2z - e2x * e1z;
      if (det.abs() < 1e-10) continue;
      final a = ((x - v[0]) * e2z - e2x * (z - v[2])) / det;
      final b = (e1x * (z - v[2]) - (x - v[0]) * e1z) / det;
      if (a < -1e-5 || b < -1e-5 || a + b > 1 + 1e-5) continue;
      final y = v[1] + (v[4] - v[1]) * a + (v[7] - v[1]) * b;
      hi = hi == null ? y : math.max(hi, y);
      lo = lo == null ? y : math.min(lo, y);
    }
    return hi == null ? null : (hi, lo!);
  };
}

RoomStreet _road(RoomDesign d, String id, double x, double z, int heading) =>
    RoomStreet(
      id: id,
      points: [
        (
          ((x + d.widthM / 2) / RoomDesign.cell).round(),
          ((z + d.depthM / 2) / RoomDesign.cell).round(),
        ),
      ],
      heading: heading,
      walk: 0,
      kerb: 0.12,
      style: StreetStyle.plain,
      edges: true,
      crossings: false,
      rails: StreetRails.both,
      pieces: const [],
    ).withLanes(forward: 1, backward: 1, lane: 3.5);

/// High, steep land in an area past 100 m a side: solid from the top of
/// a drop to its foot, and where a road is cut in it.
void main() {
  RoomDesign land(double Function(double x, double z) h) {
    final d = RoomDesign(
      name: 'Steep',
      width: 768,
      depth: 576,
      floor: 'phGrass',
      outdoor: true,
    );
    return d.copyWith(terrain: () => terrainFrom(d, h, (x, z) => 'phGrass'));
  }

  double ease(double t) {
    final v = t.clamp(0.0, 1.0);
    return v * v * (3 - 2 * v);
  }

  // [off]: how far (metres) the road drawn may be from where a thing
  // stands on it.
  void check(RoomDesign d, {required double drop, double off = 0.2}) {
    final (lo, hi) = d.terrain!.span;
    expect(hi - lo, greaterThan(drop));
    final top = _solid(buildRoomModel(d));
    final net = streetNetOf(d);
    var holes = 0, steps = 0, points = 0;
    final where = <String>[];
    for (var z = -d.depthM / 2 + 1.13; z < d.depthM / 2 - 1; z += 0.71) {
      for (var x = -d.widthM / 2 + 1.07; x < d.widthM / 2 - 1; x += 0.37) {
        points++;
        final v = top(x, z);
        if (v == null) {
          holes++;
          where.add('hole ${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)}');
          continue;
        }
        // (Beside a road, inside and out: what is drawn is where a thing
        // stands, so no edge of the land hangs over or under it.)
        final o = net.outer(x, z);
        if (o.abs() < 1.5 && (v.$1 - groundHeight(d, x, z)).abs() > off) {
          steps++;
          where.add(
            'step ${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)}: '
            '${v.$1.toStringAsFixed(2)} drawn, '
            '${groundHeight(d, x, z).toStringAsFixed(2)} stood on, '
            '${o.toStringAsFixed(2)} out',
          );
        }
      }
    }
    expect(points, greaterThan(200000));
    expect((holes, steps), (0, 0), reason: where.take(12).join('\n'));
  }

  test('a ledge road between two cliffs of over 100 m', () {
    // (240 m, down to a ledge at 125, down to 5: each in eight metres.)
    final d = land(
      (x, z) =>
          5 +
          120 * ease((20 + 6 * math.sin(z / 30) - x) / 8) +
          115 * ease((-14 + 6 * math.sin(z / 30) - x) / 8),
    );
    final road = _road(d, 'r', 1, -140, 0).copyWith(
      pieces: [for (var i = 0; i < 5; i++) const RoadPiece(length: 55)],
    );
    check(d.copyWith(streets: [road]), drop: 230);
  });

  test('a road winding across the face of a 250 m mountain', () {
    final d = land((x, z) => 249 * ease((180 - x) / 330));
    RoadPiece turn(double a) =>
        RoadPiece(kind: RoadPieceKind.curve, radius: 14, angle: a);
    final road = _road(d, 'r', 110, -120, 0).copyWith(
      pieces: [
        // (Up on an embankment, down into a cutting ten metres deep.)
        for (final r in [5.0, 0.0, -5.0]) RoadPiece(length: 60, rise: r),
        turn(165),
        for (final r in [-5.0, -5.0, 0.0]) RoadPiece(length: 60, rise: r),
        turn(-165),
        for (var i = 0; i < 3; i++) const RoadPiece(length: 60),
      ],
    );
    // (Its hairpins climb the bare 45° slope: a road follows the land.)
    check(d.copyWith(streets: [road]), drop: 240, off: 0.3);
  });
}
