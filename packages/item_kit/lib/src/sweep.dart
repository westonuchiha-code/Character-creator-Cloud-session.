/// Shapes for keys, coins and gems: a flat outline round the origin
/// ([Loop], star-shaped: every ray from the middle crosses it once)
/// swept along Z through rings of a profile, like a lathe with any
/// outline. Rings of one sweep have the same number of points, each on
/// the same ray, so bands between them never cross. A ring of points all
/// at the middle closes an end; a sweep [closed] round goes back to its
/// first ring (a plate with a hole).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';

/// Points round the middle, counter-clockwise (x, y).
typedef Loop = List<(double, double)>;

/// [n] even angles, the first at [phase].
List<double> evenAngles(int n, {double phase = 0}) => [
  for (var k = 0; k < n; k++) phase + 2 * math.pi * k / n,
];

/// [angles] and [extra] together, in order round from the first.
List<double> withAngles(List<double> angles, List<double> extra) {
  final a0 = angles.first;
  double norm(double a) {
    var v = (a - a0) % (2 * math.pi);
    if (v < 0) v += 2 * math.pi;
    return v + a0;
  }

  final all = <double>[...angles.map(norm)];
  for (final e in extra.map(norm)) {
    if (all.every((a) => (a - e).abs() > 1e-6)) all.add(e);
  }
  return all..sort();
}

/// A loop at [angles] of radius [r] (by angle).
Loop polar(List<double> angles, double Function(double a) r) => [
  for (final a in angles) (r(a) * math.cos(a), r(a) * math.sin(a)),
];

/// [l] scaled by [sx] across and [sy] up.
Loop scaled(Loop l, double sx, [double? sy]) => [
  for (final (x, y) in l) (x * sx, y * (sy ?? sx)),
];

/// [l] turned by [a] (radians).
Loop turned(Loop l, double a) {
  final c = math.cos(a), s = math.sin(a);
  return [for (final (x, y) in l) (x * c - y * s, x * s + y * c)];
}

/// [l] moved by ([dx], [dy]).
Loop moved(Loop l, double dx, double dy) => [
  for (final (x, y) in l) (x + dx, y + dy),
];

/// A loop of [n] points all at ([x], [y]) (an end closed to a point).
Loop apex(int n, [double x = 0, double y = 0]) => [
  for (var k = 0; k < n; k++) (x, y),
];

/// A radius by angle sampled from a closed curve round [cx], [cy] (the
/// curve must be star-shaped round it).
double Function(double) polarOf(
  (double, double) Function(double t) curve, {
  double cx = 0,
  double cy = 0,
  int samples = 720,
}) {
  const bins = 360;
  final r = List<double>.filled(bins, 0);
  for (var i = 0; i < samples; i++) {
    final (x, y) = curve(2 * math.pi * i / samples);
    final a = math.atan2(y - cy, x - cx);
    final b = (((a / (2 * math.pi)) % 1) * bins).floor() % bins;
    r[b] = math.max(r[b], math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)));
  }
  // (Fill any empty bins from their neighbours.)
  for (var pass = 0; pass < 4; pass++) {
    for (var b = 0; b < bins; b++) {
      if (r[b] == 0)
        r[b] = math.max(r[(b + 1) % bins], r[(b + bins - 1) % bins]);
    }
  }
  return (a) {
    final f = ((a / (2 * math.pi)) % 1) * bins;
    final i = f.floor() % bins, t = f - f.floor();
    return r[i] + (r[(i + 1) % bins] - r[i]) * t;
  };
}

/// One ring of a sweep: its points at depth [z].
class Ring {
  const Ring(this.pts, this.z);
  final Loop pts;
  final double z;

  /// How far out it is (for which way its bands face).
  double get size {
    var s = 0.0;
    for (final (x, y) in pts) {
      s += math.sqrt(x * x + y * y);
    }
    return s / pts.length;
  }
}

/// Where on the page each face goes, by band ([seg]) and point ([k]).
typedef BandUv = UvMap Function(int seg, int k);

/// Sweeps [rings] along Z into [f]. [split]: every band face as two
/// triangles of their own (cut facets). [lamp]: faces at full light.
void sweep(
  Facets f,
  List<Ring> rings,
  BandUv uv, {
  bool closed = false,
  bool split = false,
  bool lamp = false,
}) {
  final n = rings.first.pts.length;
  final sizes = [for (final r in rings) r.size];
  var area = 0.0;
  for (var i = 0; i < rings.length; i++) {
    final j = (i + 1) % rings.length;
    area += sizes[i] * rings[j].z - sizes[j] * rings[i].z;
  }
  final ccw = area >= 0;
  final segs = closed ? rings.length : rings.length - 1;
  for (var i = 0; i < segs; i++) {
    final j = (i + 1) % rings.length;
    final a = rings[i], b = rings[j];
    final dr = sizes[j] - sizes[i], dz = b.z - a.z;
    var nr = ccw ? dz : -dz, nz = ccw ? -dr : dr;
    final l = math.sqrt(nr * nr + nz * nz);
    if (l < 1e-12) continue;
    nr /= l;
    nz /= l;
    for (var k = 0; k < n; k++) {
      final k1 = (k + 1) % n;
      // The outline's outward side here (from whichever ring has size).
      var ex = 0.0, ey = 0.0;
      for (final r in [a, b]) {
        final (x0, y0) = r.pts[k];
        final (x1, y1) = r.pts[k1];
        ex += x1 - x0;
        ey += y1 - y0;
      }
      final el = math.sqrt(ex * ex + ey * ey);
      final ox = el < 1e-12 ? 0.0 : ey / el, oy = el < 1e-12 ? 0.0 : -ex / el;
      final out = Vector3(ox * nr, oy * nr, nz);
      Vector3 v(Ring r, int idx) => Vector3(r.pts[idx].$1, r.pts[idx].$2, r.z);
      final q = [v(a, k), v(a, k1), v(b, k1), v(b, k)];
      final map = uv(i, k);
      if (split) {
        for (final tri in [
          [q[0], q[1], q[2]],
          [q[0], q[2], q[3]],
        ]) {
          final t = _dedupe(tri);
          if (t.length < 3) continue;
          final mid = (t[0] + t[1] + t[2]) / 3;
          f.face(t, map, inside: mid - out * 1e-4, lamp: lamp);
        }
        continue;
      }
      final pts = _dedupe(q);
      if (pts.length < 3) continue;
      final mid =
          pts.fold(Vector3.zero(), (s, p) => s + p) / pts.length.toDouble();
      f.face(pts, map, inside: mid - out * 1e-4, lamp: lamp);
    }
  }
}

List<Vector3> _dedupe(List<Vector3> q) {
  final pts = <Vector3>[];
  for (final p in q) {
    if (pts.isEmpty || (pts.last - p).length > 1e-9) pts.add(p);
  }
  if (pts.length > 1 && (pts.first - pts.last).length < 1e-9) pts.removeLast();
  return pts;
}

/// A straight prism of the convex outline [poly] (x, y) from [z0] to
/// [z1] (a bit's flag, a tooth).
void prism(
  Facets f,
  Loop poly,
  double z0,
  double z1,
  UvMap uv, {
  bool lamp = false,
}) {
  f.loft(
    [
      [for (final (x, y) in poly) Vector3(x, y, z0)],
      [for (final (x, y) in poly) Vector3(x, y, z1)],
    ],
    uv,
    lamp: lamp,
  );
}

/// A closed tube of radius [r] round [path] (a loop: a key ring, twisted
/// wire), [sides] round; [up] keeps its rings from twisting (not along
/// the path anywhere).
void ringTube(
  Facets f,
  List<Vector3> path,
  double r,
  UvMap uv, {
  int sides = 6,
  Vector3? up,
  bool lamp = false,
}) {
  final n = path.length;
  final ref = up ?? Vector3(0, 0, 1);
  final rings = <List<Vector3>>[];
  for (var i = 0; i < n; i++) {
    final d = (path[(i + 1) % n] - path[(i + n - 1) % n]).normalized();
    final side = d.cross(ref).normalized();
    final w = side.cross(d).normalized();
    rings.add([
      for (var k = 0; k < sides; k++)
        path[i] +
            side * (r * math.cos((k + 0.5) / sides * 2 * math.pi)) +
            w * (r * math.sin((k + 0.5) / sides * 2 * math.pi)),
    ]);
  }
  for (var i = 0; i < n; i++) {
    final a = rings[i], b = rings[(i + 1) % n];
    final c = (path[i] + path[(i + 1) % n]) / 2;
    for (var k = 0; k < sides; k++) {
      final k1 = (k + 1) % sides;
      f.face([a[k], a[k1], b[k1], b[k]], uv, inside: c, lamp: lamp);
    }
  }
}
