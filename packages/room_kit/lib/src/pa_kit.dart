/// Builders shared by the arcade cabinets (arcade_objects.dart) and the
/// pond set (pond_objects.dart): flat-sided prisms from a side profile
/// (a cabinet's outline, a roof's gable), boxes and drums placed in a
/// frame on a slanted face, flat rings lying on water, faceted lofts with
/// a picture a facet, and low-poly rock blobs.
///
/// Every builder here follows docs/MODEL_RULES.md: parts stand off what
/// they lie on (the callers keep 2 mm), never cross, and faces are wound
/// outward (each triangle is turned to face its own normal).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'kg_shapes.dart';

/// A point of a profile: (across, up), metres.
typedef Pt = (double, double);

/// The signed area of [p] (positive: counter-clockwise).
double paArea(List<Pt> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final (x0, y0) = p[i];
    final (x1, y1) = p[(i + 1) % p.length];
    a += x0 * y1 - x1 * y0;
  }
  return a / 2;
}

/// [p] cut into triangles (ear clipping; any simple polygon).
List<(int, int, int)> paTriangulate(List<Pt> p) {
  final ccw = paArea(p) > 0;
  final idx = [for (var i = 0; i < p.length; i++) i];
  if (!ccw) {
    idx.setAll(0, idx.reversed.toList());
  }
  double cross(Pt o, Pt a, Pt b) =>
      (a.$1 - o.$1) * (b.$2 - o.$2) - (a.$2 - o.$2) * (b.$1 - o.$1);
  bool inside(Pt q, Pt a, Pt b, Pt c) =>
      cross(a, b, q) >= -1e-12 &&
      cross(b, c, q) >= -1e-12 &&
      cross(c, a, q) >= -1e-12;
  final out = <(int, int, int)>[];
  var guard = 0;
  while (idx.length > 3 && guard++ < 10000) {
    var cut = false;
    for (var i = 0; i < idx.length; i++) {
      final ia = idx[(i - 1 + idx.length) % idx.length],
          ib = idx[i],
          ic = idx[(i + 1) % idx.length];
      final a = p[ia], b = p[ib], c = p[ic];
      if (cross(a, b, c) <= 1e-12) continue;
      var ear = true;
      for (final j in idx) {
        if (j == ia || j == ib || j == ic) continue;
        if (inside(p[j], a, b, c)) {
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
    if (!cut) break;
  }
  if (idx.length == 3) out.add((idx[0], idx[1], idx[2]));
  return out;
}

/// How a face of a prism looks: its colour, maybe a texture ([map]: how
/// it is laid on; null with a texture: the mesh's own coordinates) and
/// whether it glows with the object.
class PaStyle {
  const PaStyle(this.colour, {this.tex, this.map, this.lit = false});
  final int colour;
  final String? tex;
  final TexMap? map;
  final bool lit;

  String get key =>
      '$colour/$tex/${map?.metresU},${map?.metresV},'
      '${map?.u0},${map?.v0},${map?.mesh}/$lit';
}

/// Collects triangles by look, then adds each look as one part.
class _Faces {
  _Faces(this.group, this.xf);
  final String group;
  final Matrix4? xf;
  final _b = <String, (PaStyle, MeshBuilder)>{};

  /// A triangle facing [n] (wound to face it).
  void tri(
    PaStyle s,
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 n, [
    Pt ua = (0, 0),
    Pt ub = (0, 0),
    Pt uc = (0, 0),
  ]) {
    final (_, mb) = _b[s.key] ??= (s, MeshBuilder());
    if ((b - a).cross(c - a).dot(n) < 0) {
      (b, c) = (c, b);
      (ub, uc) = (uc, ub);
    }
    final i = mb.vertex(a.x, a.y, a.z, n.x, n.y, n.z, ua.$1, ua.$2);
    mb.vertex(b.x, b.y, b.z, n.x, n.y, n.z, ub.$1, ub.$2);
    mb.vertex(c.x, c.y, c.z, n.x, n.y, n.z, uc.$1, uc.$2);
    mb.triangle(i, i + 1, i + 2);
  }

  void addTo(ShapeKit k) {
    for (final (s, mb) in _b.values) {
      k.parts.add(
        ShapePart(
          group,
          mb.build(),
          s.colour,
          xf ?? Matrix4.identity(),
          tex: s.tex,
          map: s.tex == null ? null : s.map ?? const TexMap.mesh(),
          lit: s.lit,
        ),
      );
    }
  }
}

/// A prism: the profile [poly] swept straight from [s0] to [s1]. Along
/// x ([alongZ] false) the profile is (z, y), a side view; along z it is
/// (x, y), a front view. [edge] styles each side face (face i runs from
/// point i to i + 1); [cap0] and [cap1] the ends at [s0] and [s1] (null:
/// left open, where something covers it). Caps take the mesh's
/// coordinates over [uvBox] (a0, b0, a1, b1; default: the profile's
/// box): u from a0 to a1, v down from b1 to b0, so a picture drawn as the
/// profile is seen with a growing to the right lines up with it. Faces
/// longer than half a metre are cut into cells (they sort better).
void paPrism(
  ShapeKit k,
  List<Pt> poly,
  double s0,
  double s1, {
  bool alongZ = false,
  required PaStyle Function(int i) edge,
  PaStyle? cap0,
  PaStyle? cap1,
  (double, double, double, double)? uvBox,
  String group = 'body',
  Matrix4? xf,
}) {
  final f = _Faces(group, xf);
  Vector3 at(double a, double b, double s) =>
      alongZ ? Vector3(a, b, s) : Vector3(s, b, a);
  final sign = paArea(poly) > 0 ? 1.0 : -1.0;
  final ns = math.max(1, ((s1 - s0).abs() / 0.5).ceil());
  for (var i = 0; i < poly.length; i++) {
    final (a0, b0) = poly[i];
    final (a1, b1) = poly[(i + 1) % poly.length];
    final len = math.sqrt(math.pow(a1 - a0, 2) + math.pow(b1 - b0, 2));
    if (len < 1e-9) continue;
    final na = (b1 - b0) / len * sign, nb = -(a1 - a0) / len * sign;
    final n = alongZ ? Vector3(na, nb, 0) : Vector3(0, nb, na);
    final ne = math.max(1, (len / 0.5).ceil());
    final st = edge(i);
    for (var e = 0; e < ne; e++) {
      final t0 = e / ne, t1 = (e + 1) / ne;
      final pa0 = a0 + (a1 - a0) * t0, pb0 = b0 + (b1 - b0) * t0;
      final pa1 = a0 + (a1 - a0) * t1, pb1 = b0 + (b1 - b0) * t1;
      for (var j = 0; j < ns; j++) {
        final q0 = s0 + (s1 - s0) * j / ns, q1 = s0 + (s1 - s0) * (j + 1) / ns;
        final p00 = at(pa0, pb0, q0), p10 = at(pa1, pb1, q0);
        final p01 = at(pa0, pb0, q1), p11 = at(pa1, pb1, q1);
        final u0 = len * t0, u1 = len * t1;
        f.tri(st, p00, p10, p11, n, (u0, q0), (u1, q0), (u1, q1));
        f.tri(st, p00, p11, p01, n, (u0, q0), (u1, q1), (u0, q1));
      }
    }
  }
  final box =
      uvBox ??
      (
        poly.map((p) => p.$1).reduce(math.min),
        poly.map((p) => p.$2).reduce(math.min),
        poly.map((p) => p.$1).reduce(math.max),
        poly.map((p) => p.$2).reduce(math.max),
      );
  Pt uv(Pt p) => (
    (p.$1 - box.$1) / (box.$3 - box.$1),
    (box.$4 - p.$2) / (box.$4 - box.$2),
  );
  final tris = paTriangulate(poly);
  for (final (s, st, dir) in [(s0, cap0, -1.0), (s1, cap1, 1.0)]) {
    if (st == null) continue;
    final n =
        (alongZ ? Vector3(0, 0, 1) : Vector3(1, 0, 0)) *
        (dir * (s1 > s0 ? 1 : -1));
    for (final (a, b, c) in tris) {
      f.tri(
        st,
        at(poly[a].$1, poly[a].$2, s),
        at(poly[b].$1, poly[b].$2, s),
        at(poly[c].$1, poly[c].$2, s),
        n,
        uv(poly[a]),
        uv(poly[b]),
        uv(poly[c]),
      );
    }
  }
  f.addTo(k);
}

/// A frame on the face of a side profile (z, y) from [a] to [b], [t] of
/// the way along it, at [x]: local y runs up the face (a to b), local z
/// out of it (the side [hint] (z, y) points to), local x completes it.
Matrix4 paOnFace(Pt a, Pt b, {double t = 0.5, double x = 0, required Pt hint}) {
  final dz = b.$1 - a.$1, dy = b.$2 - a.$2;
  final len = math.sqrt(dz * dz + dy * dy);
  final y = Vector3(0, dy / len, dz / len);
  var z = Vector3(0, dz / len, -dy / len);
  if (z.z * hint.$1 + z.y * hint.$2 < 0) z = -z;
  final o = Vector3(x, a.$2 + dy * t, a.$1 + dz * t);
  return paFrame(o, y.cross(z), y, z);
}

/// The frame with origin [o] and axes [x], [y], [z].
Matrix4 paFrame(Vector3 o, Vector3 x, Vector3 y, Vector3 z) => Matrix4(
  x.x,
  x.y,
  x.z,
  0, //
  y.x,
  y.y,
  y.z,
  0, //
  z.x,
  z.y,
  z.z,
  0, //
  o.x,
  o.y,
  o.z,
  1,
);

/// A frame at [o] whose local y is [y] (a unit vector with no x: a
/// steering column, a bike's lean axis), local x world x.
Matrix4 paAlong(Vector3 o, Vector3 y) {
  final x = Vector3(1, 0, 0);
  return paFrame(o, x, y, x.cross(y));
}

/// [m] turned [a] radians about local x (a drum built round y now lies
/// along z, out of a face: a = pi / 2).
Matrix4 paTurnX(double a) => Matrix4.compose(
  Vector3.zero(),
  Quaternion.axisAngle(Vector3(1, 0, 0), a),
  Vector3.all(1),
);

Matrix4 paTurnY(double a) => Matrix4.compose(
  Vector3.zero(),
  Quaternion.axisAngle(Vector3(0, 1, 0), a),
  Vector3.all(1),
);

Matrix4 paTurnZ(double a) => Matrix4.compose(
  Vector3.zero(),
  Quaternion.axisAngle(Vector3(0, 0, 1), a),
  Vector3.all(1),
);

/// A box [w]×[h]×[d] in frame [f], its middle at ([x], [y], [z]) there
/// (then turned by [turn]): a box like [ShapeKit.box], so the builder
/// cuts what another box of the same frame covers.
void paBox(
  ShapeKit k,
  Matrix4 f,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String group = 'body',
  String? tex,
  TexMap? map,
  bool lit = false,
  Matrix4? turn,
  Set<String>? inStates,
}) {
  final xf = f * Matrix4.translation(Vector3(x, y, z));
  k.parts.add(
    ShapePart(
      group,
      boxMesh(w, h, d, split: math.max(w, math.max(h, d)) > 0.7 ? 2 : 1),
      c,
      turn == null ? xf : xf * turn,
      half: Vector3(w / 2, h / 2, d / 2),
      tex: tex,
      map: tex == null ? null : map ?? const TexMap(0.5, 0.5),
      lit: lit,
      inStates: inStates,
    ),
  );
}

/// Mesh [m] placed by [xf].
void paMesh(
  ShapeKit k,
  Mesh m,
  int c,
  Matrix4 xf, {
  String group = 'body',
  String? tex,
  TexMap? map,
  bool lit = false,
}) => k.parts.add(
  ShapePart(
    group,
    m,
    c,
    xf,
    tex: tex,
    map: tex == null ? null : map ?? const TexMap.mesh(),
    lit: lit,
  ),
);

/// A drum round local y from [y0] to [y1] (radius [r], [sides] facets),
/// closed at the top ([top]) and the bottom ([bottom]) or open where
/// something covers it.
void paDrum(
  ShapeKit k,
  Matrix4 xf,
  double r,
  double y0,
  double y1,
  int c, {
  int sides = 8,
  double phase = 0,
  bool top = true,
  bool bottom = false,
  String group = 'body',
  bool lit = false,
}) {
  paMesh(
    k,
    kgLoft(
      [KgRing(y0, r, r), KgRing(y1, r, r)],
      sides,
      phase: phase,
      apexY: top ? y1 : null,
    ),
    c,
    xf,
    group: group,
    lit: lit,
  );
  if (bottom) {
    paMesh(
      k,
      kgLoft([KgRing(y0, r, r)], sides, phase: phase, apexY: y0, inward: true),
      c,
      xf,
      group: group,
      lit: lit,
    );
  }
}

/// A low-poly ball of radius [r] round local (0, [y], 0).
void paBall(
  ShapeKit k,
  Matrix4 xf,
  double r,
  double y,
  int c, {
  String group = 'body',
  int sides = 8,
  bool lit = false,
}) {
  final rings = [
    for (final a in [-1.1, -0.45, 0.45, 1.1])
      KgRing(y + r * math.sin(a), r * math.cos(a), r * math.cos(a)),
  ];
  paMesh(
    k,
    kgLoft(rings, sides, apexY: y + r),
    c,
    xf,
    group: group,
    lit: lit,
  );
  paMesh(
    k,
    kgLoft([rings.first], sides, apexY: y - r, inward: true),
    c,
    xf,
    group: group,
    lit: lit,
  );
}

/// A flat ring from radius [r0] to [r1] at height [y] round ([cx], [cz]),
/// facing up (or down: [down]): [sides] sectors, the mesh's u running
/// round it [uRepeat] times, v across it.
Mesh paAnnulus(
  double r0,
  double r1,
  double y,
  int sides, {
  double cx = 0,
  double cz = 0,
  double phase = 0,
  double uRepeat = 1,
  bool down = false,
}) {
  final f = _Faces('body', null);
  const s = PaStyle(0);
  final n = Vector3(0, down ? -1 : 1, 0);
  Vector3 p(double r, double t) =>
      Vector3(cx + r * math.sin(t), y, cz + r * math.cos(t));
  for (var j = 0; j < sides; j++) {
    final t0 = phase + j * 2 * math.pi / sides,
        t1 = phase + (j + 1) * 2 * math.pi / sides;
    final u0 = j / sides * uRepeat, u1 = (j + 1) / sides * uRepeat;
    if (r0 <= 1e-9) {
      f.tri(s, Vector3(cx, y, cz), p(r1, t0), p(r1, t1), n, (u0, 0), (u0, 1), (
        u1,
        1,
      ));
      continue;
    }
    f.tri(s, p(r0, t0), p(r1, t0), p(r1, t1), n, (u0, 0), (u0, 1), (u1, 1));
    f.tri(s, p(r0, t0), p(r1, t1), p(r0, t1), n, (u0, 0), (u1, 1), (u1, 0));
  }
  return f._b.values.first.$2.build();
}

/// Rings ([y], [r]) joined into flat facets round local y ([sides] of
/// them), each facet's texture running once across it (u 0 to 1) and up
/// it [mv] metres a repeat: a lighthouse's planks with a dark edge on
/// every facet.
Mesh paFacets(
  List<(double, double)> rings,
  int sides, {
  double phase = 0,
  double mv = 0.5,
}) {
  final f = _Faces('body', null);
  const s = PaStyle(0);
  var v = 0.0;
  for (var r = 0; r + 1 < rings.length; r++) {
    final (y0, r0) = rings[r];
    final (y1, r1) = rings[r + 1];
    final dv = math.sqrt(math.pow(y1 - y0, 2) + math.pow(r1 - r0, 2)) / mv;
    for (var j = 0; j < sides; j++) {
      final t0 = phase + j * 2 * math.pi / sides,
          t1 = phase + (j + 1) * 2 * math.pi / sides;
      Vector3 p(double y, double rr, double t) =>
          Vector3(rr * math.sin(t), y, rr * math.cos(t));
      final a = p(y0, r0, t0), b = p(y0, r0, t1);
      final c = p(y1, r1, t1), d = p(y1, r1, t0);
      final mid = (t0 + t1) / 2;
      final n = (b - a).cross(d - a)..normalize();
      // (Outward: the facet's middle direction.)
      if (n.dot(Vector3(math.sin(mid), 0, math.cos(mid))) < 0) n.negate();
      // (u runs to the right seen from outside, as t grows.)
      f.tri(s, a, b, c, n, (0, 1 - v), (1, 1 - v), (1, 1 - v - dv));
      f.tri(s, a, c, d, n, (0, 1 - v), (1, 1 - v - dv), (0, 1 - v - dv));
    }
    v += dv;
  }
  return f._b.values.first.$2.build();
}

/// A low-poly rock: an outline (([angle], radius) round ([cx], [cz]),
/// radii times [rx] across and [rz] deep) lofted up through [rings]
/// ((y, scale)), its facets in [shades] picked in turn, its top a flat
/// fan in [topColour] (no bottom: it stands on something).
void paRock(
  ShapeKit k,
  List<double> radii,
  List<(double, double)> rings, {
  required double rx,
  required double rz,
  double cx = 0,
  double cz = 0,
  required List<int> shades,
  required int topColour,
}) {
  final f = _Faces('body', null);
  final n = radii.length;
  Vector3 p(int i, double y, double s) {
    final t = i * 2 * math.pi / n;
    return Vector3(
      cx + math.sin(t) * radii[i % n] * rx * s,
      y,
      cz + math.cos(t) * radii[i % n] * rz * s,
    );
  }

  final centre = Vector3(cx, 0, cz);
  for (var r = 0; r + 1 < rings.length; r++) {
    final (y0, s0) = rings[r];
    final (y1, s1) = rings[r + 1];
    for (var i = 0; i < n; i++) {
      final a = p(i, y0, s0), b = p(i + 1, y0, s0);
      final c = p(i + 1, y1, s1), d = p(i, y1, s1);
      final nn = (b - a).cross(d - a)..normalize();
      final out = (a + b) / 2 - centre
        ..y = 0;
      if (nn.dot(out) < 0) nn.negate();
      final st = PaStyle(shades[(i * 7 + r * 3) % shades.length]);
      f.tri(st, a, b, c, nn);
      f.tri(st, a, c, d, nn);
    }
  }
  final (yt, st) = rings.last;
  final top = PaStyle(topColour);
  final mid = Vector3(cx, yt, cz);
  for (var i = 0; i < n; i++) {
    f.tri(top, mid, p(i, yt, st), p(i + 1, yt, st), Vector3(0, 1, 0));
  }
  f.addTo(k);
}

/// A tube of radius [r] ([sides] round) through [pts], a curve lying in
/// the plane square to [side] (a roll bar's arch, a sagging rope), each
/// ring square to the curve there (between its two segments), both ends
/// closed.
Mesh paTube(List<Vector3> pts, double r, Vector3 side, {int sides = 8}) {
  final f = _Faces('body', null);
  const s = PaStyle(0);
  final rings = <List<Vector3>>[];
  final dirs = <Vector3>[];
  for (var i = 0; i < pts.length; i++) {
    final a = pts[math.max(0, i - 1)], b = pts[math.min(pts.length - 1, i + 1)];
    final t = (b - a)..normalize();
    dirs.add(t);
    final u = side.normalized(), w = t.cross(u)..normalize();
    rings.add([
      for (var j = 0; j < sides; j++)
        pts[i] +
            u * (r * math.cos(j * 2 * math.pi / sides)) +
            w * (r * math.sin(j * 2 * math.pi / sides)),
    ]);
  }
  for (var i = 0; i + 1 < pts.length; i++) {
    for (var j = 0; j < sides; j++) {
      final a = rings[i][j], b = rings[i][(j + 1) % sides];
      final c = rings[i + 1][(j + 1) % sides], d = rings[i + 1][j];
      final mid = (a + b + c + d) / 4 - (pts[i] + pts[i + 1]) / 2;
      final n = mid.normalized();
      f.tri(s, a, b, c, n);
      f.tri(s, a, c, d, n);
    }
  }
  for (final (i, sign) in [(0, -1.0), (pts.length - 1, 1.0)]) {
    final n = dirs[i] * sign;
    for (var j = 0; j < sides; j++) {
      f.tri(s, pts[i], rings[i][j], rings[i][(j + 1) % sides], n);
    }
  }
  return f._b.values.first.$2.build();
}

/// The outline of [paRock] at scale [s], (x, z) points.
List<(double, double)> paRockOutline(
  List<double> radii, {
  required double rx,
  required double rz,
  double cx = 0,
  double cz = 0,
  double s = 1,
}) => [
  for (var i = 0; i < radii.length; i++)
    () {
      final t = i * 2 * math.pi / radii.length;
      return (
        (cx + math.sin(t) * radii[i] * rx * s * 1000).roundToDouble() / 1000,
        (cz + math.cos(t) * radii[i] * rz * s * 1000).roundToDouble() / 1000,
      );
    }(),
];
