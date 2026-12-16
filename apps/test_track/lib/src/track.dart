/// The circuit as plain data: a closed centre line through a few corner
/// points, smoothed and laid out in even steps, and a road [width] wide
/// round it. Flat, at y = 0. World space: metres, +Y up (x, z on the
/// ground).
library;

import 'dart:math' as math;

/// Where a point is on the track: the nearest step of the centre line
/// ([index]), how far along the lap that is ([distance], metres from the
/// start line) and how far to the side of the centre line ([offset]:
/// right of the driving direction is positive).
class TrackSpot {
  const TrackSpot(this.index, this.distance, this.offset);
  final int index;
  final double distance, offset;
}

class Track {
  Track._(this.xs, this.zs, this.distances, this.length, this.width);

  /// The centre line through [corners] (x, z pairs, in driving order),
  /// smoothed into a closed loop and laid out every [step] metres. The
  /// first corner is where the start line is.
  factory Track.through(
    List<(double, double)> corners, {
    double width = 12,
    double step = 2,
  }) {
    // Catmull-Rom through the corners, finely.
    final fine = <(double, double)>[];
    final n = corners.length;
    for (var i = 0; i < n; i++) {
      final p0 = corners[(i - 1 + n) % n], p1 = corners[i];
      final p2 = corners[(i + 1) % n], p3 = corners[(i + 2) % n];
      for (var k = 0; k < 40; k++) {
        final t = k / 40, t2 = t * t, t3 = t2 * t;
        double cr(double a, double b, double c, double d) =>
            0.5 *
            (2 * b +
                (-a + c) * t +
                (2 * a - 5 * b + 4 * c - d) * t2 +
                (-a + 3 * b - 3 * c + d) * t3);
        fine.add((
          cr(p0.$1, p1.$1, p2.$1, p3.$1),
          cr(p0.$2, p1.$2, p2.$2, p3.$2),
        ));
      }
    }
    // Its length, then even steps along it.
    final run = <double>[0];
    for (var i = 1; i <= fine.length; i++) {
      final a = fine[i - 1], b = fine[i % fine.length];
      run.add(run.last + _dist(a.$1, a.$2, b.$1, b.$2));
    }
    final total = run.last;
    final count = math.max(8, (total / step).round());
    final xs = <double>[], zs = <double>[], ds = <double>[];
    var j = 0;
    for (var i = 0; i < count; i++) {
      final s = total * i / count;
      while (run[j + 1] < s) {
        j++;
      }
      final a = fine[j], b = fine[(j + 1) % fine.length];
      final f = (s - run[j]) / math.max(1e-9, run[j + 1] - run[j]);
      xs.add(a.$1 + (b.$1 - a.$1) * f);
      zs.add(a.$2 + (b.$2 - a.$2) * f);
      ds.add(s);
    }
    return Track._(xs, zs, ds, total, width);
  }

  /// The test circuit: a long straight to the start line, a fast sweep,
  /// a tight hairpin, an S and a long bend back onto the straight.
  /// About 800 m a lap.
  static Track circuit() => Track.through(const [
    (0.0, 60.0),
    (60.0, 60.0),
    (120.0, 60.0),
    (170.0, 30.0),
    (165.0, -25.0),
    (138.0, -40.0),
    (105.0, -20.0),
    (82.0, -16.0),
    (52.0, -36.0),
    (15.0, -70.0),
    (-50.0, -75.0),
    (-110.0, -60.0),
    (-150.0, -20.0),
    (-140.0, 35.0),
    (-100.0, 60.0),
    (-55.0, 60.0),
  ]);

  /// The centre line, one point every step: x and z.
  final List<double> xs, zs;

  /// How far along the lap each point is.
  final List<double> distances;

  /// One lap, metres.
  final double length;

  /// The road's width, metres.
  final double width;

  int get points => xs.length;

  /// The driving direction at point [i] (a unit x, z).
  (double, double) direction(int i) {
    final a = (i - 1 + points) % points, b = (i + 1) % points;
    final dx = xs[b] - xs[a], dz = zs[b] - zs[a];
    final l = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
    return (dx / l, dz / l);
  }

  /// The heading (radians, as the car's: 0 drives along +X, turning
  /// left, toward -Z, is positive) of the road at point [i].
  double heading(int i) {
    final (dx, dz) = direction(i);
    return math.atan2(-dz, dx);
  }

  /// Where ([x], [z]) is on the track. [near] (the last answer's index)
  /// keeps the search short; without it every point is tried.
  TrackSpot locate(double x, double z, {int? near}) {
    var best = 0;
    var bestD = double.infinity;
    void check(int i) {
      final d = _dist2(x, z, xs[i], zs[i]);
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }

    if (near != null) {
      for (var k = -20; k <= 20; k++) {
        check((near + k + points) % points);
      }
    }
    // A long way from the line (off the road, or no hint): every point.
    if (near == null || bestD > width * width * 4) {
      for (var i = 0; i < points; i++) {
        check(i);
      }
    }
    // Along and across the step it is on.
    final (dx, dz) = direction(best);
    final rx = x - xs[best], rz = z - zs[best];
    final along = rx * dx + rz * dz;
    final side = rx * -dz + rz * dx;
    var s = distances[best] + along;
    if (s < 0) s += length;
    if (s >= length) s -= length;
    return TrackSpot(best, s, side);
  }

  /// Whether a point [offset] metres off the centre line is on the road
  /// (its edge lines and kerbs, [verge] wide, count).
  bool onRoad(double offset) => offset.abs() <= width / 2 + verge;

  /// The kerbs' and edge lines' room beside the road, metres.
  static const verge = 1.2;

  /// The point [distance] metres along the lap, [offset] to the right.
  (double, double) at(double distance, {double offset = 0}) {
    var s = distance % length;
    if (s < 0) s += length;
    final step = length / points;
    final i = (s / step).floor() % points;
    final f = (s - distances[i]) / step;
    final j = (i + 1) % points;
    final x = xs[i] + (xs[j] - xs[i]) * f, z = zs[i] + (zs[j] - zs[i]) * f;
    final (dx, dz) = direction(i);
    return (x - dz * offset, z + dx * offset);
  }

  /// The smallest box round the centre line: (minX, minZ, maxX, maxZ).
  (double, double, double, double) get bounds {
    var a = double.infinity, b = double.infinity;
    var c = -double.infinity, d = -double.infinity;
    for (var i = 0; i < points; i++) {
      a = math.min(a, xs[i]);
      b = math.min(b, zs[i]);
      c = math.max(c, xs[i]);
      d = math.max(d, zs[i]);
    }
    return (a, b, c, d);
  }

  /// How sharply the road turns at point [i]: radians per metre (left
  /// positive).
  double curvature(int i) {
    final a = heading((i - 2 + points) % points);
    final b = heading((i + 2) % points);
    var d = b - a;
    while (d > math.pi) {
      d -= 2 * math.pi;
    }
    while (d < -math.pi) {
      d += 2 * math.pi;
    }
    return d / (4 * length / points);
  }
}

double _dist2(double ax, double az, double bx, double bz) =>
    (ax - bx) * (ax - bx) + (az - bz) * (az - bz);

double _dist(double ax, double az, double bx, double bz) =>
    math.sqrt(_dist2(ax, az, bx, bz));
