/// Shapes for the audio gear (audio_objects.dart): closed outlines pushed
/// out from the face they sit on (their bottoms left open: they touch
/// that face, never cut into it), raised rings, lathes (knobs, speaker
/// cones, discs, ball shells), patches raised off a lathe, and tubes
/// (cables, handles, headbands). Everything is built in a piece's own
/// space, facing +z, then placed by a matrix ([agAdd]).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';

typedef AgP = (double, double);

/// Triangles, each turned to face its `out` side.
class AgGeo {
  final tris = <(Vector3, Vector3, Vector3, AgP, AgP, AgP)>[];

  void tri(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    AgP ua,
    AgP ub,
    AgP uc,
    Vector3 out,
  ) {
    final n = (b - a).cross(c - a);
    if (n.length < 1e-12) return;
    if (n.dot(out) < 0) {
      tris.add((a, c, b, ua, uc, ub));
    } else {
      tris.add((a, b, c, ua, ub, uc));
    }
  }

  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    AgP ua,
    AgP ub,
    AgP uc,
    AgP ud,
    Vector3 out,
  ) {
    tri(a, b, c, ua, ub, uc, out);
    tri(a, c, d, ua, uc, ud, out);
  }

  /// The triangles moved by [m], flat shaded.
  Mesh build(Matrix4 m) {
    final b = MeshBuilder();
    for (final (p0, p1, p2, u0, u1, u2) in tris) {
      final a = m.transformed3(p0.clone());
      final c = m.transformed3(p1.clone());
      final d = m.transformed3(p2.clone());
      final n = (c - a).cross(d - a)..normalize();
      final i = b.vertex(a.x, a.y, a.z, n.x, n.y, n.z, u0.$1, u0.$2);
      b.vertex(c.x, c.y, c.z, n.x, n.y, n.z, u1.$1, u1.$2);
      b.vertex(d.x, d.y, d.z, n.x, n.y, n.z, u2.$1, u2.$2);
      b.triangle(i, i + 1, i + 2);
    }
    return b.build();
  }

  /// These triangles moved by [m] (turns and moves only).
  AgGeo moved(Matrix4 m) {
    final g = AgGeo();
    for (final (a, b, c, ua, ub, uc) in tris) {
      g.tris.add((
        m.transformed3(a.clone()),
        m.transformed3(b.clone()),
        m.transformed3(c.clone()),
        ua,
        ub,
        uc,
      ));
    }
    return g;
  }
}

/// A piece: triangles, colour, picture and group.
class AgPiece {
  AgPiece(
    this.geo,
    this.colour,
    this.tex, {
    this.group = 'body',
    this.inside = false,
  });
  final AgGeo geo;
  final int colour;
  final String? tex;
  final String group;

  /// Only in a clear colourway ([ShapeKit.inside]: a disc seen through
  /// a clear shell).
  final bool inside;

  AgPiece moved(Matrix4 m) =>
      AgPiece(geo.moved(m), colour, tex, group: group, inside: inside);
}

/// [ps] into [k], moved by [m].
void agAdd(ShapeKit k, List<AgPiece> ps, Matrix4 m) {
  for (final p in ps) {
    k.mesh(
      p.geo.build(m),
      p.colour,
      group: p.group,
      tex: p.tex,
      map: p.tex == null ? null : const TexMap.mesh(),
      inside: p.inside,
    );
  }
}

Vector3 _v(AgP p, double z) => Vector3(p.$1, p.$2, z);

/// [o] counter-clockwise.
List<AgP> agCcw(List<AgP> o) {
  var a = 0.0;
  for (var i = 0; i < o.length; i++) {
    final p = o[i], q = o[(i + 1) % o.length];
    a += p.$1 * q.$2 - q.$1 * p.$2;
  }
  return a >= 0 ? o : o.reversed.toList();
}

/// [o] (counter-clockwise) moved in by [by].
List<AgP> agInset(List<AgP> o, double by) {
  final n = o.length;
  AgP inward(AgP a, AgP b) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    return l < 1e-12 ? (0, 0) : (-dy / l, dx / l);
  }

  return [
    for (var i = 0; i < n; i++)
      () {
        final n1 = inward(o[(i - 1 + n) % n], o[i]);
        final n2 = inward(o[i], o[(i + 1) % n]);
        var bx = n1.$1 + n2.$1, by2 = n1.$2 + n2.$2;
        final l = math.sqrt(bx * bx + by2 * by2);
        if (l < 1e-9) return o[i];
        bx /= l;
        by2 /= l;
        final cos = bx * n1.$1 + by2 * n1.$2;
        final d = math.min(by / math.max(cos, 0.3), by * 3);
        return (o[i].$1 + bx * d, o[i].$2 + by2 * d);
      }(),
  ];
}

AgP agCentre(List<AgP> o) {
  var x = 0.0, y = 0.0;
  for (final p in o) {
    x += p.$1;
    y += p.$2;
  }
  return (x / o.length, y / o.length);
}

/// (left, bottom, width, height).
typedef AgFit = (double, double, double, double);

AgFit agBounds(List<AgP> o) {
  var x0 = double.infinity, y0 = double.infinity;
  var x1 = -double.infinity, y1 = -double.infinity;
  for (final (x, y) in o) {
    x0 = math.min(x0, x);
    y0 = math.min(y0, y);
    x1 = math.max(x1, x);
    y1 = math.max(y1, y);
  }
  return (x0, y0, x1 - x0, y1 - y0);
}

/// A flat cap over star-shaped outline [o] at [z] facing [out]: its
/// picture once over [fit], or tiled [rep] metres a repeat.
void agCap(
  AgGeo g,
  List<AgP> o,
  double z,
  Vector3 out,
  AgFit? fit,
  double rep,
) {
  AgP uv(AgP p) => fit == null
      ? (p.$1 / rep, -p.$2 / rep)
      : ((p.$1 - fit.$1) / fit.$3, 1 - (p.$2 - fit.$2) / fit.$4);
  final c = agCentre(o);
  for (var i = 0; i < o.length; i++) {
    final a = o[i], b = o[(i + 1) % o.length];
    g.tri(_v(c, z), _v(a, z), _v(b, z), uv(c), uv(a), uv(b), out);
  }
}

/// Outline [o] pushed out from [z0] to [z1], its top edge bevelled
/// [bevel] in; a back cap only if [back]. Pictures tiled [rep] metres a
/// repeat, or once over the top ([fitTop]: the sides take one texel).
AgGeo agPrism(
  List<AgP> o,
  double z0,
  double z1, {
  double bevel = 0,
  bool back = false,
  bool fitTop = false,
  double rep = 0.1,
}) {
  final g = AgGeo();
  o = agCcw(o);
  final n = o.length;
  final zs = z1 - bevel;
  final top = bevel > 0 ? agInset(o, bevel) : o;
  final fit = fitTop ? agBounds(top) : null;
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    final a = o[i], b = o[(i + 1) % n];
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    if (l < 1e-9) continue;
    final out = Vector3(dy / l, -dx / l, 0);
    AgP uv(double along, double z) =>
        fit != null ? (0.04, 0.04) : ((s + along) / rep, (z1 - z) / rep);
    g.quad(
      _v(a, z0),
      _v(b, z0),
      _v(b, zs),
      _v(a, zs),
      uv(0, z0),
      uv(l, z0),
      uv(l, zs),
      uv(0, zs),
      out,
    );
    if (bevel > 0) {
      final ta = top[i], tb = top[(i + 1) % n];
      g.quad(
        _v(a, zs),
        _v(b, zs),
        _v(tb, z1),
        _v(ta, z1),
        uv(0, zs),
        uv(l, zs),
        uv(l, z1),
        uv(0, z1),
        out + Vector3(0, 0, 1),
      );
    }
    s += l;
  }
  agCap(g, top, z1, Vector3(0, 0, 1), fit, rep);
  if (back) agCap(g, o, z0, Vector3(0, 0, -1), fit, rep);
  return g;
}

/// A raised ring between [outer] and [inner] (the same count, point for
/// point) from [z0] to [z1]; its inside wall down to [zIn].
AgGeo agRing(
  List<AgP> outer,
  List<AgP> inner,
  double z0,
  double zIn,
  double z1, {
  double rep = 0.08,
}) {
  final g = AgGeo();
  outer = agCcw(outer);
  inner = agCcw(inner);
  final n = outer.length;
  var s = 0.0;
  for (var i = 0; i < n; i++) {
    final a = outer[i], b = outer[(i + 1) % n];
    final c = inner[i], d = inner[(i + 1) % n];
    final ox = b.$1 - a.$1, oy = b.$2 - a.$2;
    final l = math.sqrt(ox * ox + oy * oy);
    AgP uv(double along, double v) => ((s + along) / rep, v / rep);
    g.quad(
      _v(a, z0),
      _v(b, z0),
      _v(b, z1),
      _v(a, z1),
      uv(0, 0),
      uv(l, 0),
      uv(l, z1 - z0),
      uv(0, z1 - z0),
      Vector3(oy, -ox, 0),
    );
    g.quad(
      _v(a, z1),
      _v(b, z1),
      _v(d, z1),
      _v(c, z1),
      uv(0, 0),
      uv(l, 0),
      uv(l, 0.004),
      uv(0, 0.004),
      Vector3(0, 0, 1),
    );
    final ix = d.$1 - c.$1, iy = d.$2 - c.$2;
    if (z1 - zIn > 1e-6) {
      g.quad(
        _v(c, zIn),
        _v(d, zIn),
        _v(d, z1),
        _v(c, z1),
        uv(0, 0),
        uv(l, 0),
        uv(l, z1 - zIn),
        uv(0, z1 - zIn),
        Vector3(-iy, ix, 0),
      );
    }
    s += l;
  }
  return g;
}

/// A rounded rectangle, counter-clockwise, [seg] steps a corner.
List<AgP> agRR(
  double cx,
  double cy,
  double w,
  double h,
  double r, {
  int seg = 3,
}) {
  final x = w / 2 - r, y = h / 2 - r;
  return [
    for (final (ox, oy, a0) in [
      (x, -y, -90.0),
      (x, y, 0.0),
      (-x, y, 90.0),
      (-x, -y, 180.0),
    ])
      for (var k = 0; k <= seg; k++)
        () {
          final a = (a0 + 90 * k / seg) * math.pi / 180;
          return (cx + ox + r * math.cos(a), cy + oy + r * math.sin(a));
        }(),
  ];
}

/// An ellipse [rx] by [ry] (a circle if they match), [seg] points, the
/// first at angle [a0].
List<AgP> agEllipse(
  double cx,
  double cy,
  double rx,
  double ry, {
  int seg = 16,
  double a0 = 0,
}) => [
  for (var k = 0; k < seg; k++)
    (
      cx + rx * math.cos(a0 + 2 * math.pi * k / seg),
      cy + ry * math.sin(a0 + 2 * math.pi * k / seg),
    ),
];

List<AgP> agCircle(double cx, double cy, double r, {int seg = 12}) =>
    agEllipse(cx, cy, r, r, seg: seg);

/// A pill [w] long and [h] across (along x).
List<AgP> agPill(double cx, double cy, double w, double h, {int seg = 3}) {
  final r = h / 2, x = w / 2 - r;
  return [
    for (var k = 0; k <= seg; k++)
      () {
        final a = (-90 + 180 * k / seg) * math.pi / 180;
        return (cx + x + r * math.cos(a), cy + r * math.sin(a));
      }(),
    for (var k = 0; k <= seg; k++)
      () {
        final a = (90 + 180 * k / seg) * math.pi / 180;
        return (cx - x + r * math.cos(a), cy + r * math.sin(a));
      }(),
  ];
}

/// A lathe round the z axis: [profile] of (z, r) points from the back
/// out to the front, [seg] steps round. Its outside faces away from the
/// profile's left (a wall going forward faces out, a step in faces
/// front). Pictures: once over the front ([fitR]: the radius the
/// picture spans) or tiled round ([rep]).
AgGeo agLathe(
  List<AgP> profile, {
  int seg = 12,
  double? fitR,
  double rep = 0.08,
  double a0 = 0,
}) {
  final g = AgGeo();
  AgP uvAt(Vector3 v, double along) => fitR != null
      ? ((v.x / fitR + 1) / 2, 1 - (v.y / fitR + 1) / 2)
      : (along, 0);
  for (var i = 0; i + 1 < profile.length; i++) {
    final (z0, r0) = profile[i];
    final (z1, r1) = profile[i + 1];
    final dz = z1 - z0, dr = r1 - r0;
    for (var k = 0; k < seg; k++) {
      final t0 = a0 + 2 * math.pi * k / seg;
      final t1 = a0 + 2 * math.pi * (k + 1) / seg;
      Vector3 p(double r, double z, double t) =>
          Vector3(r * math.cos(t), r * math.sin(t), z);
      final a = p(r0, z0, t0), b = p(r0, z0, t1);
      final c = p(r1, z1, t1), d = p(r1, z1, t0);
      final tm = (t0 + t1) / 2;
      final out = Vector3(dz * math.cos(tm), dz * math.sin(tm), -dr);
      AgP uv(Vector3 v, double t, double z) =>
          fitR != null ? uvAt(v, 0) : (t / (2 * math.pi) * 4, z / rep);
      g.quad(
        a,
        b,
        c,
        d,
        uv(a, t0, z0),
        uv(b, t1, z0),
        uv(c, t1, z1),
        uv(d, t0, z1),
        out,
      );
    }
  }
  return g;
}

/// A tube of [r] (an ellipse [r] by [r2] across) along [path], [sides]
/// round, its ends capped. Its across-axis [up] (kept as the path turns:
/// a flat band stays flat).
AgGeo agTube(
  List<Vector3> path,
  double r, {
  double? r2,
  int sides = 6,
  Vector3? up,
  bool caps = true,
  bool capStart = true,
  double rep = 0.05,
}) {
  final g = AgGeo();
  final n = path.length;
  final rings = <List<Vector3>>[];
  var ref = up ?? Vector3(0, 1, 0);
  for (var i = 0; i < n; i++) {
    final t =
        (i == 0
              ? path[1] - path[0]
              : i == n - 1
              ? path[n - 1] - path[n - 2]
              : (path[i + 1] - path[i - 1]))
          ..normalize();
    var side = t.cross(ref);
    if (side.length < 1e-6) side = t.cross(Vector3(1, 0, 0));
    side.normalize();
    final u = side.cross(t)..normalize();
    ref = u;
    rings.add([
      for (var k = 0; k < sides; k++)
        () {
          final a = 2 * math.pi * (k + 0.5) / sides;
          return path[i] +
              side * (r * math.cos(a)) +
              u * ((r2 ?? r) * math.sin(a));
        }(),
    ]);
  }
  var s = 0.0;
  for (var i = 0; i + 1 < n; i++) {
    final l = (path[i + 1] - path[i]).length;
    for (var k = 0; k < sides; k++) {
      final a = rings[i][k], b = rings[i][(k + 1) % sides];
      final c = rings[i + 1][(k + 1) % sides], d = rings[i + 1][k];
      final mid = (path[i] + path[i + 1]) * 0.5;
      final out = (a + b + c + d) * 0.25 - mid;
      g.quad(
        a,
        b,
        c,
        d,
        (k / sides, s / rep),
        ((k + 1) / sides, s / rep),
        ((k + 1) / sides, (s + l) / rep),
        (k / sides, (s + l) / rep),
        out,
      );
    }
    s += l;
  }
  if (caps) {
    for (final (i, dir) in [
      if (capStart) (0, path[0] - path[1]),
      (n - 1, path[n - 1] - path[n - 2]),
    ]) {
      for (var k = 0; k < sides; k++) {
        g.tri(
          path[i],
          rings[i][k],
          rings[i][(k + 1) % sides],
          (0.5, 0.5),
          (0.5, 0.5),
          (0.5, 0.5),
          dir,
        );
      }
    }
  }
  return g;
}

/// Lying on a surface: a piece built facing +z turned face up, its
/// lowest point [lo] (its back) on y = 0, turned [yaw].
Matrix4 agFaceUp(double lo, {double yaw = 0, double x = 0, double z = 0}) =>
    Matrix4.translation(Vector3(x, -lo, z)) *
    Matrix4.rotationY(yaw) *
    Matrix4.rotationX(-math.pi / 2);

/// On a top face at height [y]: local x right, local y toward the back,
/// local z up.
Matrix4 agOnTop(double y, {double x = 0, double z = 0}) =>
    Matrix4.translation(Vector3(x, y, z)) * Matrix4.rotationX(-math.pi / 2);

/// On a front face at depth [z].
Matrix4 agOnFront(double z, {double x = 0, double y = 0}) =>
    Matrix4.translation(Vector3(x, y, z));

/// The lowest and highest z of [ps].
(double, double) agZRange(List<AgPiece> ps) {
  var lo = double.infinity, hi = -double.infinity;
  for (final p in ps) {
    for (final (a, b, c, _, _, _) in p.geo.tris) {
      for (final v in [a, b, c]) {
        lo = math.min(lo, v.z);
        hi = math.max(hi, v.z);
      }
    }
  }
  return (lo, hi);
}

/// The highest point of [shape] (an object's height), to the mm.
double agTop(void Function(ShapeKit k) shape) {
  final k = ShapeKit();
  shape(k);
  var top = 0.0;
  for (final p in k.parts) {
    final b = p.mesh.bounds;
    final m = p.transform;
    for (final x in [b[0], b[3]]) {
      for (final y in [b[1], b[4]]) {
        for (final z in [b[2], b[5]]) {
          top = math.max(top, m.transformed3(Vector3(x, y, z)).y);
        }
      }
    }
  }
  return (top * 1000).ceil() / 1000;
}
