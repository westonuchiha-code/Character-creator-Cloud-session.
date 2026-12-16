/// Shapes for baked things (cookie_objects.dart): lofts of outlines
/// stacked up y (a biscuit's scalloped edge, a cookie's rounded rim, a
/// bun's dome), each face sent to a piece by where it is (a chip, a
/// topping, the crust), flat caps cut into triangles by ear clipping (so
/// scalloped and notched outlines stay single layers), and the pieces put
/// into a [ShapeKit] in their colours and pictures.
///
/// Everything stands on y = 0 with its bottom left out (it rests on
/// something: docs/MODEL_RULES.md), unless asked for.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP;
import 'catalogue.dart';

/// Triangles by piece name.
class BkParts {
  final geo = <String, AgGeo>{};
  AgGeo of(String key) => geo.putIfAbsent(key, AgGeo.new);

  /// [other]'s triangles added, moved by [m].
  void addAll(BkParts other, [Matrix4? m]) {
    for (final e in other.geo.entries) {
      of(e.key).tris.addAll((m == null ? e.value : e.value.moved(m)).tris);
    }
  }

  int get triangles => geo.values.fold(0, (s, g) => s + g.tris.length);
}

/// A piece's look: its colour and picture.
typedef BkLook = (int colour, String tex);

/// [parts] into [k], each piece in its [looks] entry, moved by [m].
void bkAdd(ShapeKit k, BkParts parts, Map<String, BkLook> looks, [Matrix4? m]) {
  for (final e in parts.geo.entries) {
    if (e.value.tris.isEmpty) continue;
    final (c, tex) = looks[e.key]!;
    k.mesh(
      e.value.build(m ?? Matrix4.identity()),
      c,
      tex: tex,
      map: const TexMap.mesh(),
    );
  }
}

/// [o] turned to run counter-clockwise in (x, z) (angle increasing from
/// +x toward +z).
List<AgP> bkCcw(List<AgP> o) {
  var a = 0.0;
  for (var i = 0; i < o.length; i++) {
    final p = o[i], q = o[(i + 1) % o.length];
    a += p.$1 * q.$2 - q.$1 * p.$2;
  }
  return a >= 0 ? o : o.reversed.toList();
}

/// A closed outline of [n] points, [r] out at each angle.
List<AgP> bkRing(int n, double Function(double t) r, {double a0 = 0}) => [
  for (var i = 0; i < n; i++)
    () {
      final t = a0 + 2 * math.pi * i / n;
      final d = r(t);
      return (d * math.cos(t), d * math.sin(t));
    }(),
];

/// [o] scaled about the origin by [s] (and [sz] across), moved by
/// ([dx], [dz]).
List<AgP> bkScaled(
  List<AgP> o,
  double s, {
  double? sz,
  double dx = 0,
  double dz = 0,
}) => [for (final (x, z) in o) (x * s + dx, z * (sz ?? s) + dz)];

/// [o] (counter-clockwise) moved out by [by] along each point's
/// bisector (in: negative).
List<AgP> bkOffset(List<AgP> o, double by) {
  final n = o.length;
  AgP outward(AgP a, AgP b) {
    final dx = b.$1 - a.$1, dz = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dz * dz);
    return l < 1e-12 ? (0, 0) : (dz / l, -dx / l);
  }

  return [
    for (var i = 0; i < n; i++)
      () {
        final n1 = outward(o[(i - 1 + n) % n], o[i]);
        final n2 = outward(o[i], o[(i + 1) % n]);
        var bx = n1.$1 + n2.$1, bz = n1.$2 + n2.$2;
        final l = math.sqrt(bx * bx + bz * bz);
        if (l < 1e-9) return o[i];
        bx /= l;
        bz /= l;
        final cos = bx * n1.$1 + bz * n1.$2;
        final d = by / math.max(cos, 0.5);
        return (o[i].$1 + bx * d, o[i].$2 + bz * d);
      }(),
  ];
}

/// The bounds of [o]: (x0, z0, width, depth).
(double, double, double, double) bkBounds(Iterable<AgP> o) {
  var x0 = double.infinity, z0 = double.infinity;
  var x1 = -double.infinity, z1 = -double.infinity;
  for (final (x, z) in o) {
    x0 = math.min(x0, x);
    z0 = math.min(z0, z);
    x1 = math.max(x1, x);
    z1 = math.max(z1, z);
  }
  return (x0, z0, x1 - x0, z1 - z0);
}

/// Simple polygon [o] (counter-clockwise in (x, z)) cut into triangles
/// (index triples), by ear clipping.
List<(int, int, int)> bkTriangulate(List<AgP> o) {
  final idx = [for (var i = 0; i < o.length; i++) i];
  final out = <(int, int, int)>[];
  double cross(AgP a, AgP b, AgP c) =>
      (b.$1 - a.$1) * (c.$2 - b.$2) - (b.$2 - a.$2) * (c.$1 - b.$1);
  bool inside(AgP p, AgP a, AgP b, AgP c) =>
      cross(a, b, p) > 1e-14 &&
      cross(b, c, p) > 1e-14 &&
      cross(c, a, p) > 1e-14;
  var guard = 0;
  while (idx.length > 3 && guard++ < 10000) {
    var cut = false;
    for (var i = 0; i < idx.length; i++) {
      final ia = idx[(i - 1 + idx.length) % idx.length];
      final ib = idx[i], ic = idx[(i + 1) % idx.length];
      final a = o[ia], b = o[ib], c = o[ic];
      if (cross(a, b, c) <= 1e-14) continue;
      var ear = true;
      for (final j in idx) {
        if (j == ia || j == ib || j == ic) continue;
        if (inside(o[j], a, b, c)) {
          ear = false;
          break;
        }
      }
      if (!ear) continue;
      out.add((ia, ib, ic));
      idx.removeAt(i);
      cut = true;
      break;
    }
    if (!cut) {
      // (A sliver left: drop its middle point.)
      idx.removeAt(0);
    }
  }
  if (idx.length == 3) out.add((idx[0], idx[1], idx[2]));
  return out;
}

/// Where a face goes: its middle and its normal (out).
typedef BkPick = String Function(Vector3 mid, Vector3 normal);

/// Rings of outlines (every one the same point count, counter-clockwise,
/// point i above point i) stacked up y and joined by walls, the last one
/// capped flat ([top]; a ring shrunk to a point needs none) and the
/// first one capped facing down if [bottom]. Faces go to [pick]'s piece
/// (else [key]). Pictures: walls tiled [rep] metres a repeat (u round,
/// v down); rings from [planarFrom] on and the caps take the picture
/// once over [fit] (x0, z0, width, depth) seen from above.
void bkLoft(
  BkParts out,
  List<(List<AgP>, double)> rings, {
  String key = 'body',
  BkPick? pick,
  bool top = true,
  bool bottom = false,
  double rep = 0.03,
  int planarFrom = 1 << 30,
  (double, double, double, double)? fit,
}) => bkLoft3(
  out,
  [
    for (final (o, y) in rings) [for (final (x, z) in o) Vector3(x, y, z)],
  ],
  key: key,
  pick: pick,
  top: top,
  bottom: bottom,
  rep: rep,
  planarFrom: planarFrom,
  fit: fit,
);

/// [bkLoft] with each point at its own height (a ring lying on a dome).
void bkLoft3(
  BkParts out,
  List<List<Vector3>> rings, {
  String key = 'body',
  BkPick? pick,
  bool top = true,
  bool bottom = false,
  double rep = 0.03,
  int planarFrom = 1 << 30,
  (double, double, double, double)? fit,
}) {
  List<Vector3> ccw(List<Vector3> o) {
    var a = 0.0;
    for (var i = 0; i < o.length; i++) {
      final p = o[i], q = o[(i + 1) % o.length];
      a += p.x * q.z - q.x * p.z;
    }
    return a >= 0 ? o : o.reversed.toList();
  }

  final rs = [for (final o in rings) ccw(o)];
  final f =
      fit ??
      bkBounds([
        for (final r in rs)
          for (final v in r) (v.x, v.z),
      ]);
  AgP planar(Vector3 v) => ((v.x - f.$1) / f.$3, (v.z - f.$2) / f.$4);
  String to(Vector3 mid, Vector3 n) => pick == null ? key : pick(mid, n);
  for (var i = 0; i + 1 < rs.length; i++) {
    final o0 = rs[i], o1 = rs[i + 1];
    final n = o0.length;
    var s0 = 0.0, s1 = 0.0;
    for (var k = 0; k < n; k++) {
      final a = o0[k], b = o0[(k + 1) % n];
      final c = o1[(k + 1) % n], d = o1[k];
      final l0 = (b - a).length, l1 = (c - d).length;
      final pl = i >= planarFrom;
      AgP uv(Vector3 v, double s) => pl ? planar(v) : (s / rep, -v.y / rep);
      final ua = uv(a, s0), ub = uv(b, s0 + l0);
      final uc = uv(c, s1 + l1), ud = uv(d, s1);
      // (Across the diagonals: right even where a ring is a point.)
      final nrm = (d - b).cross(c - a);
      final mid = (a + b + c + d) * 0.25;
      out.of(to(mid, nrm)).quad(a, b, c, d, ua, ub, uc, ud, nrm);
      s0 += l0;
      s1 += l1;
    }
  }
  void cap(List<Vector3> o, double dir) {
    final flat = [for (final v in o) (v.x, v.z)];
    final (_, _, w, d) = bkBounds(flat);
    if (w < 1e-6 || d < 1e-6) return;
    final up = Vector3(0, dir, 0);
    for (final (ia, ib, ic) in bkTriangulate(flat)) {
      final a = o[ia], b = o[ib], c = o[ic];
      out
          .of(to((a + b + c) / 3, up))
          .tri(a, b, c, planar(a), planar(b), planar(c), up);
    }
  }

  if (top) cap(rs.last, 1);
  if (bottom) cap(rs.first, -1);
}

/// A box [w] × [h] × [d] standing on y = 0 at the origin, its bottom
/// left out, every face in [key], pictures tiled [rep] metres a repeat.
void bkBlock(
  BkParts out,
  double w,
  double h,
  double d, {
  String key = 'body',
  double rep = 0.02,
  Matrix4? m,
}) {
  final g = AgGeo();
  final x = w / 2, z = d / 2;
  Vector3 p(double a, double b, double c) => Vector3(a, b, c);
  AgP uv(double u, double v) => (u / rep, v / rep);
  g.quad(
    p(-x, h, -z),
    p(x, h, -z),
    p(x, h, z),
    p(-x, h, z),
    uv(0, 0),
    uv(w, 0),
    uv(w, d),
    uv(0, d),
    Vector3(0, 1, 0),
  );
  for (final (ax, az, bx, bz, n) in [
    (-x, z, x, z, Vector3(0, 0, 1)),
    (x, z, x, -z, Vector3(1, 0, 0)),
    (x, -z, -x, -z, Vector3(0, 0, -1)),
    (-x, -z, -x, z, Vector3(-1, 0, 0)),
  ]) {
    final l = (bx - ax).abs() + (bz - az).abs();
    g.quad(
      p(ax, 0, az),
      p(bx, 0, bz),
      p(bx, h, bz),
      p(ax, h, az),
      uv(0, h),
      uv(l, h),
      uv(l, 0),
      uv(0, 0),
      n,
    );
  }
  out.of(key).tris.addAll((m == null ? g : g.moved(m)).tris);
}

/// A small whole-number hash of ([a], [b]) and [seed], 0..0x7FFFFFFF.
int bkHash(int a, int b, int seed) {
  var h = (a * 374761393 + b * 668265263 + seed * 1442695041) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// [bkHash] as 0..1.
double bkRand(int a, int b, int seed) => (bkHash(a, b, seed) % 10000) / 10000;

/// The highest point of [g]'s triangles over ([x], [z]) (0: none).
double bkHeightAt(AgGeo g, double x, double z) {
  var best = 0.0;
  for (final (a, b, c, _, _, _) in g.tris) {
    final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
    if (d.abs() < 1e-14) continue;
    final l1 = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
    final l2 = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
    final l3 = 1 - l1 - l2;
    if (l1 < -1e-9 || l2 < -1e-9 || l3 < -1e-9) continue;
    best = math.max(best, l1 * a.y + l2 * b.y + l3 * c.y);
  }
  return best;
}
