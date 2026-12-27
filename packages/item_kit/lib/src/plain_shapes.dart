/// Shapes for the plain items (medicine, tools, key items, scrap): boxes
/// with a picture per side, outlines pushed out into solids (any simple
/// outline, with a hole if asked), things turned round an axis, pipes
/// along a path. Every one is a closed solid wound outwards, each side
/// laid on a place of the page (`plain_paint.dart`).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';

typedef P2 = (double, double);

/// Where a shape's own point goes.
typedef Xf = Vector3 Function(Vector3 p);

Vector3 v3(double x, double y, double z) => Vector3(x, y, z);

/// Turned about X by [rx], then Y by [ry], then Z by [rz] (radians), then
/// moved to [at].
Xf xf({Vector3? at, double rx = 0, double ry = 0, double rz = 0}) {
  final o = at ?? Vector3.zero();
  final cx = math.cos(rx), sx = math.sin(rx);
  final cy = math.cos(ry), sy = math.sin(ry);
  final cz = math.cos(rz), sz = math.sin(rz);
  return (p) {
    var x = p.x, y = p.y, z = p.z;
    final y1 = y * cx - z * sx, z1 = y * sx + z * cx;
    y = y1;
    z = z1;
    final x2 = x * cy + z * sy, z2 = -x * sy + z * cy;
    x = x2;
    z = z2;
    final x3 = x * cz - y * sz, y3 = x * sz + y * cz;
    return Vector3(x3 + o.x, y3 + o.y, z2 + o.z);
  };
}

/// Runs [build] with every point of [f] passed through [t].
void placed(Facets f, Xf t, void Function() build) {
  final was = f.transform;
  f.transform = was == null ? t : (p) => was(t(p));
  build();
  f.transform = was;
}

/// A box from [lo] to [hi], [t] on every side but those given their own
/// place (a picture reads upright on the sides and, on the top, from the
/// front).
void pbox(
  Facets f,
  Vector3 lo,
  Vector3 hi,
  Tex t, {
  Tex? front,
  Tex? back,
  Tex? top,
  Tex? bottom,
  Tex? left,
  Tex? right,
}) {
  final w = hi.x - lo.x, h = hi.y - lo.y, d = hi.z - lo.z;
  final c = (lo + hi) / 2;
  Vector3 v(int x, int y, int z) =>
      Vector3(x == 0 ? lo.x : hi.x, y == 0 ? lo.y : hi.y, z == 0 ? lo.z : hi.z);
  void side(List<Vector3> q, Tex tex, P2 Function(Vector3 p) uv) {
    f.face(q, (p) {
      final (a, b) = uv(p);
      return tex.at(a, b);
    }, inside: c);
  }

  side(
    [v(0, 1, 1), v(1, 1, 1), v(1, 0, 1), v(0, 0, 1)],
    front ?? t,
    (p) => ((p.x - lo.x) / w, (hi.y - p.y) / h),
  );
  side(
    [v(1, 1, 0), v(0, 1, 0), v(0, 0, 0), v(1, 0, 0)],
    back ?? t,
    (p) => ((hi.x - p.x) / w, (hi.y - p.y) / h),
  );
  side(
    [v(1, 1, 1), v(1, 1, 0), v(1, 0, 0), v(1, 0, 1)],
    right ?? t,
    (p) => ((hi.z - p.z) / d, (hi.y - p.y) / h),
  );
  side(
    [v(0, 1, 0), v(0, 1, 1), v(0, 0, 1), v(0, 0, 0)],
    left ?? t,
    (p) => ((p.z - lo.z) / d, (hi.y - p.y) / h),
  );
  side(
    [v(0, 1, 0), v(1, 1, 0), v(1, 1, 1), v(0, 1, 1)],
    top ?? t,
    (p) => ((p.x - lo.x) / w, (p.z - lo.z) / d),
  );
  side(
    [v(0, 0, 1), v(1, 0, 1), v(1, 0, 0), v(0, 0, 0)],
    bottom ?? t,
    (p) => ((p.x - lo.x) / w, (hi.z - p.z) / d),
  );
}

// ------------------------------------------------------------ outlines

double _area(List<P2> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final (x0, y0) = p[i];
    final (x1, y1) = p[(i + 1) % p.length];
    a += x0 * y1 - x1 * y0;
  }
  return a / 2;
}

/// [p] going anticlockwise.
List<P2> _ccw(List<P2> p) => _area(p) < 0 ? p.reversed.toList() : p;

/// A rectangle [w] by [h] round the origin, its corners rounded by [r]
/// in [n] steps (1: cut off), starting at the middle of its bottom edge.
List<P2> roundRect(double w, double h, double r, {int n = 2}) {
  final out = <P2>[];
  final rr = math.min(r, math.min(w, h) / 2 - 1e-6);
  void corner(double cx, double cy, double a0) {
    if (rr <= 0) {
      out.add((cx, cy));
      return;
    }
    for (var i = 0; i <= n; i++) {
      final a = a0 + math.pi / 2 * i / n;
      out.add((cx + rr * math.cos(a), cy + rr * math.sin(a)));
    }
  }

  out.add((0, -h / 2));
  corner(w / 2 - rr, -h / 2 + rr, -math.pi / 2);
  corner(w / 2 - rr, h / 2 - rr, 0);
  corner(-w / 2 + rr, h / 2 - rr, math.pi / 2);
  corner(-w / 2 + rr, -h / 2 + rr, math.pi);
  return out;
}

/// A circle of [n] points (an oval [rx] by [ry]), starting at the bottom.
List<P2> circle(double rx, int n, {double? ry, double turn = 0}) => [
  for (var i = 0; i < n; i++)
    () {
      final a = -math.pi / 2 + turn + 2 * math.pi * i / n;
      return (rx * math.cos(a), (ry ?? rx) * math.sin(a));
    }(),
];

/// A gear's outline: [teeth] teeth from [root] out to [tip] (two points
/// on each tooth's top, two in each gap).
List<P2> gearOutline(double root, double tip, int teeth, {double land = 0.5}) {
  final out = <P2>[];
  final step = 2 * math.pi / teeth;
  for (var i = 0; i < teeth; i++) {
    final a = i * step;
    final t = step * land / 2, g = step * (1 - land) / 2;
    for (final (da, r) in [
      (-t * 0.62, tip),
      (t * 0.62, tip),
      (t + g * 0.25, root),
      (t + g * 1.75, root),
    ]) {
      out.add((r * math.cos(a + da), r * math.sin(a + da)));
    }
  }
  return out;
}

/// Triangles (indices) filling the simple outline [p] (anticlockwise).
List<(int, int, int)> triangulate(List<P2> p) {
  final idx = [for (var i = 0; i < p.length; i++) i];
  final out = <(int, int, int)>[];
  double cross(P2 a, P2 b, P2 c) =>
      (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);
  var guard = 0;
  while (idx.length > 3 && guard++ < 10000) {
    var cut = false;
    for (var i = 0; i < idx.length; i++) {
      final ia = idx[(i + idx.length - 1) % idx.length];
      final ib = idx[i], ic = idx[(i + 1) % idx.length];
      final a = p[ia], b = p[ib], c = p[ic];
      if (cross(a, b, c) <= 1e-14) continue;
      var clear = true;
      for (final k in idx) {
        if (k == ia || k == ib || k == ic) continue;
        final q = p[k];
        if (cross(a, b, q) >= -1e-14 &&
            cross(b, c, q) >= -1e-14 &&
            cross(c, a, q) >= -1e-14) {
          clear = false;
          break;
        }
      }
      if (!clear) continue;
      out.add((ia, ib, ic));
      idx.removeAt(i);
      cut = true;
      break;
    }
    if (!cut) idx.removeAt(0);
  }
  if (idx.length == 3) out.add((idx[0], idx[1], idx[2]));
  return out;
}

/// Where an outline's point (a, b) at depth c goes. [up]: the outline
/// seen from above (b away from the front), pushed up; [fwd]: seen from
/// the front, pushed toward the front; [side]: seen from the right (+X),
/// pushed toward it.
typedef Frame = Vector3 Function(double a, double b, double c);

Frame frameUp([Vector3? o]) {
  final q = o ?? Vector3.zero();
  return (a, b, c) => Vector3(q.x + a, q.y + c, q.z - b);
}

Frame frameFwd([Vector3? o]) {
  final q = o ?? Vector3.zero();
  return (a, b, c) => Vector3(q.x + a, q.y + b, q.z + c);
}

Frame frameSide([Vector3? o]) {
  final q = o ?? Vector3.zero();
  return (a, b, c) => Vector3(q.x + c, q.y + b, q.z - a);
}

/// The outline [shape] pushed from the first of [levels] to the last
/// (each a depth and how big the outline is there, round [about]): a
/// closed solid. [side] goes round it (from the outline's first point)
/// and from the last level down to the first; [cap0] and [cap1] are its
/// ends (the outline's box on the whole place). [hole]: an outline cut
/// through it (as many points as [shape], lined up with them).
void extrude(
  Facets f,
  List<P2> shape,
  List<(double, double)> levels,
  Frame to, {
  required Tex side,
  Tex? cap0,
  Tex? cap1,
  P2 about = (0, 0),
  List<P2>? hole,
  Tex? holeSide,
  List<Tex>? sides,
  bool across = false,
}) {
  final flip = _area(shape) < 0;
  final o = _ccw(shape);
  final hl = hole == null ? null : (flip ? hole.reversed.toList() : hole);
  final n = o.length;
  P2 at(P2 p, double s) =>
      (about.$1 + (p.$1 - about.$1) * s, about.$2 + (p.$2 - about.$2) * s);
  var x0 = double.infinity, x1 = -double.infinity;
  var y0 = double.infinity, y1 = -double.infinity;
  for (final (x, y) in o) {
    x0 = math.min(x0, x);
    x1 = math.max(x1, x);
    y0 = math.min(y0, y);
    y1 = math.max(y1, y);
  }
  final per = <double>[0];
  for (var i = 0; i < n; i++) {
    final (ax, ay) = o[i];
    final (bx, by) = o[(i + 1) % n];
    per.add(
      per.last + math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay)),
    );
  }
  final c0 = levels.first.$1, c1 = levels.last.$1;
  const eps = 1e-4;
  void wall(List<P2> ring, Tex tex, {required bool outward, List<Tex>? each}) {
    for (var l = 0; l + 1 < levels.length; l++) {
      final (ca, sa) = levels[l];
      final (cb, sb) = levels[l + 1];
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        final pa = at(ring[i], sa), pb = at(ring[j], sa);
        final qa = at(ring[i], sb), qb = at(ring[j], sb);
        final pts = <Vector3>[], uvs = <P2>[];
        final tx = each == null ? tex : each[i % each.length];
        final ua = each == null ? per[i] / per.last : 0.0;
        final ub = each == null ? per[i + 1] / per.last : 1.0;
        final va = 1 - (ca - c0) / (c1 - c0), vb = 1 - (cb - c0) / (c1 - c0);
        void add(P2 p, double c, double u, double v) {
          final q = to(p.$1, p.$2, c);
          if (pts.any((e) => (e - q).length < 1e-8)) return;
          pts.add(q);
          // ([across]: the picture's width runs along the push, its
          // height along the outline.)
          uvs.add(across ? tx.at(1 - v, u) : tx.at(u, v));
        }

        add(pa, ca, ua, va);
        add(pb, ca, ub, va);
        add(qb, cb, ub, vb);
        add(qa, cb, ua, vb);
        if (pts.length < 3) continue;
        // (Outward across the edge, in the outline's own plane.)
        final (ex, ey) = (ring[j].$1 - ring[i].$1, ring[j].$2 - ring[i].$2);
        final el = math.sqrt(ex * ex + ey * ey);
        if (el < 1e-12) continue;
        var nx = ey / el, ny = -ex / el;
        if (!outward) {
          nx = -nx;
          ny = -ny;
        }
        final mx = (pa.$1 + pb.$1 + qa.$1 + qb.$1) / 4;
        final my = (pa.$2 + pb.$2 + qa.$2 + qb.$2) / 4;
        final inside = to(mx - nx * eps, my - ny * eps, (ca + cb) / 2);
        f.face(pts, (p) => uvs[pts.indexOf(p)], inside: inside);
      }
    }
  }

  wall(o, side, outward: true, each: sides);
  if (hl != null) wall(hl, holeSide ?? side, outward: false);
  void cap(double c, double s, Tex tex, bool last) {
    if (s <= 1e-9) return;
    P2 uv(P2 p) {
      final u = (p.$1 - x0) / (x1 - x0), v = 1 - (p.$2 - y0) / (y1 - y0);
      return tex.at(last ? u : 1 - u, v);
    }

    final inC = c + (last ? -eps : eps);
    if (hl == null) {
      for (final (a, b, d) in triangulate(o)) {
        final ps = [at(o[a], s), at(o[b], s), at(o[d], s)];
        final pts = [for (final p in ps) to(p.$1, p.$2, c)];
        final uvs = [
          for (final p in [o[a], o[b], o[d]]) uv(p),
        ];
        final mx = (ps[0].$1 + ps[1].$1 + ps[2].$1) / 3;
        final my = (ps[0].$2 + ps[1].$2 + ps[2].$2) / 3;
        f.face(pts, (p) => uvs[pts.indexOf(p)], inside: to(mx, my, inC));
      }
    } else {
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        final raw = [o[i], o[j], hl[j], hl[i]];
        final ps = [for (final p in raw) at(p, s)];
        final pts = [for (final p in ps) to(p.$1, p.$2, c)];
        final uvs = [for (final p in raw) uv(p)];
        final mx = ps.fold(0.0, (a, p) => a + p.$1) / 4;
        final my = ps.fold(0.0, (a, p) => a + p.$2) / 4;
        f.face(pts, (p) => uvs[pts.indexOf(p)], inside: to(mx, my, inC));
      }
    }
  }

  cap(levels.first.$1, levels.first.$2, cap0 ?? side, false);
  cap(levels.last.$1, levels.last.$2, cap1 ?? side, true);
}

/// A solid turned round an axis: [prof] (radius, height along [axis])
/// from its foot [o] up, closed flat at each end that has a radius.
/// [side] goes round it (its seam at the back; under it if [axis] lies
/// flat) and from the top down; [cap0], [cap1]: its ends.
void turned(
  Facets f,
  Vector3 o,
  List<P2> prof,
  Tex side, {
  Vector3? axis,
  int sides = 10,
  Tex? cap0,
  Tex? cap1,
  double sx = 1,
  double sz = 1,
  List<Tex>? bands,
  bool end0 = true,
  bool end1 = true,
  double phase = 0,
  int kFrom = 0,
  int? kTo,
  bool along = false,
}) {
  final k1 = kTo ?? sides;
  final d = (axis ?? Vector3(0, 1, 0)).normalized();
  // (Across and "front": for an upright axis X and Z; lying, Z or X and up.)
  final Vector3 e1, e2;
  if (d.y.abs() > 0.9) {
    // (Square to the axis, however little it leans.)
    e1 = (Vector3(1, 0, 0) - d * d.x).normalized();
    e2 = e1.cross(d);
  } else {
    e2 = (Vector3(0, 1, 0) - d * d.y).normalized();
    e1 = e2.cross(d).normalized();
  }
  Vector3 at(int k, P2 p) {
    final a = 2 * math.pi * (k + phase) / sides + math.pi;
    return o +
        d * p.$2 +
        e1 * (math.sin(a) * p.$1 * sx) +
        e2 * (math.cos(a) * p.$1 * sz);
  }

  final len = <double>[0];
  for (var i = 0; i + 1 < prof.length; i++) {
    final dr = prof[i + 1].$1 - prof[i].$1, dh = prof[i + 1].$2 - prof[i].$2;
    len.add(len.last + math.sqrt(dr * dr + dh * dh));
  }
  final total = math.max(len.last, 1e-9);
  for (var i = 0; i + 1 < prof.length; i++) {
    final a = prof[i], b = prof[i + 1];
    var nr = b.$2 - a.$2, nh = -(b.$1 - a.$1);
    final l = math.sqrt(nr * nr + nh * nh);
    if (l < 1e-12) continue;
    nr /= l;
    nh /= l;
    final tex = bands == null ? side : bands[i % bands.length];
    final va = bands == null ? 1 - len[i] / total : 1.0;
    final vb = bands == null ? 1 - len[i + 1] / total : 0.0;
    for (var k = kFrom; k < k1; k++) {
      final q = [at(k, a), at(k + 1, a), at(k + 1, b), at(k, b)];
      final u0 = (k - kFrom) / (k1 - kFrom);
      final u1 = (k + 1 - kFrom) / (k1 - kFrom);
      final us = [(u0, va), (u1, va), (u1, vb), (u0, vb)];
      final pts = <Vector3>[], uvs = <P2>[];
      for (var c = 0; c < 4; c++) {
        if (pts.any((e) => (e - q[c]).length < 1e-8)) continue;
        pts.add(q[c]);
        // ([along]: the picture's width runs along the axis, from its
        // foot, and its height goes round.)
        uvs.add(
          along ? tex.at(1 - us[c].$2, us[c].$1) : tex.at(us[c].$1, us[c].$2),
        );
      }
      if (pts.length < 3) continue;
      final mid =
          pts.fold(Vector3.zero(), (s, p) => s + p) / pts.length.toDouble();
      final rel = mid - o;
      final rad = rel - d * rel.dot(d);
      final radial = rad.length < 1e-12 ? Vector3.zero() : rad.normalized();
      final out = radial * nr + d * nh;
      f.face(pts, (p) => uvs[pts.indexOf(p)], inside: mid - out * 1e-4);
    }
  }
  void cap(P2 p, Tex tex, bool top) {
    if (p.$1 <= 1e-9) return;
    final pts = [for (var k = 0; k < sides; k++) at(k, p)];
    final uvs = [
      for (var k = 0; k < sides; k++)
        () {
          final a = 2 * math.pi * (k + phase) / sides + math.pi;
          final u = 0.5 + 0.5 * math.sin(a) * (top ? 1 : -1);
          return tex.at(u, 0.5 + 0.5 * math.cos(a));
        }(),
    ];
    f.face(
      pts,
      (q) => uvs[pts.indexOf(q)],
      inside: o + d * (p.$2 + (top ? -1e-4 : 1e-4)),
    );
  }

  if (end0) cap(prof.first, cap0 ?? side, false);
  if (end1) cap(prof.last, cap1 ?? side, true);
}

/// A pipe [r] thick along [path] ([loop]: joined end to end), [tex]
/// round it and along it. [radii]: its thickness at each point of the
/// path instead (a horn, a fang).
void pipe(
  Facets f,
  List<Vector3> path,
  double r,
  Tex tex, {
  int sides = 6,
  bool loop = false,
  Vector3? normal,
  double flat = 1,
  List<double>? radii,
}) {
  final n = path.length;
  Vector3 tangent(int i) {
    if (loop) return (path[(i + 1) % n] - path[(i - 1 + n) % n]).normalized();
    final a = path[math.max(0, i - 1)], b = path[math.min(n - 1, i + 1)];
    return (b - a).normalized();
  }

  Vector3 perp(Vector3 t) =>
      (t.cross(Vector3(0, 1, 0)).length < 0.2
              ? t.cross(Vector3(1, 0, 0))
              : t.cross(Vector3(0, 1, 0)))
          .normalized();
  final rings = <List<Vector3>>[];
  var nrm = normal ?? perp(tangent(0));
  for (var i = 0; i < n; i++) {
    final t = tangent(i);
    nrm = (nrm - t * nrm.dot(t)).normalized();
    final bi = t.cross(nrm);
    rings.add([
      for (var k = 0; k < sides; k++)
        () {
          final a = 2 * math.pi * (k + 0.5) / sides;
          return path[i] +
              nrm * (math.cos(a) * (radii?[i] ?? r) * flat) +
              bi * (math.sin(a) * (radii?[i] ?? r));
        }(),
    ]);
  }
  final segs = loop ? n : n - 1;
  for (var i = 0; i < segs; i++) {
    final j = (i + 1) % n;
    final mid = (path[i] + path[j]) / 2;
    for (var k = 0; k < sides; k++) {
      final k1 = (k + 1) % sides;
      final pts = [rings[i][k], rings[i][k1], rings[j][k1], rings[j][k]];
      final uvs = [
        tex.at(k / sides, i / segs),
        tex.at((k + 1) / sides, i / segs),
        tex.at((k + 1) / sides, (i + 1) / segs),
        tex.at(k / sides, (i + 1) / segs),
      ];
      f.face(pts, (p) => uvs[pts.indexOf(p)], inside: mid);
    }
  }
  if (!loop) {
    final m = tex.mid;
    f.face(rings.first, (_) => m, inside: path[1]);
    f.face(rings.last, (_) => m, inside: path[n - 2]);
  }
}

/// A ball [r] round [c] (squashed by [sy] up and down), [tex] round it.
void orb(
  Facets f,
  Vector3 c,
  double r,
  Tex tex, {
  int sides = 8,
  int bands = 5,
  double sy = 1,
}) {
  turned(
    f,
    Vector3(c.x, c.y - r * sy, c.z),
    [
      for (var i = 0; i <= bands; i++)
        () {
          final a = math.pi * i / bands;
          return (r * math.sin(a), r * sy * (1 - math.cos(a)));
        }(),
    ],
    tex,
    sides: sides,
  );
}

/// The lump left when a block is cut by [planes] (each a direction out of
/// it and how far from [middle] it lies): a closed solid of big flat
/// broken faces, as rock breaks. [paint] gives each face its place on the
/// page: asked for one [w] by [h] texels, told where each texel lies on
/// the lump, so what is drawn runs on from face to face.
void cutLump(
  Facets f,
  Vector3 middle,
  List<(Vector3, double)> planes, {
  required double texel,
  required Tex Function(int w, int h, Vector3 Function(double u, double v) at)
  paint,
}) {
  final ps = [for (final (n, d) in planes) (n.normalized(), d)];
  for (var i = 0; i < ps.length; i++) {
    final (n, d) = ps[i];
    final a = (n.y.abs() > 0.9 ? v3(1, 0, 0) : v3(0, 1, 0))
        .cross(n)
        .normalized();
    final b = n.cross(a);
    const far = 10.0;
    var poly = [
      n * d - a * far - b * far,
      n * d + a * far - b * far,
      n * d + a * far + b * far,
      n * d - a * far + b * far,
    ];
    for (var j = 0; j < ps.length && poly.length > 2; j++) {
      if (j == i) continue;
      final (m, e) = ps[j];
      final out = <Vector3>[];
      for (var k = 0; k < poly.length; k++) {
        final p = poly[k], q = poly[(k + 1) % poly.length];
        final sp = p.dot(m) - e, sq = q.dot(m) - e;
        if (sp <= 0) out.add(p);
        if ((sp < 0 && sq > 0) || (sp > 0 && sq < 0)) {
          out.add(p + (q - p) * (sp / (sp - sq)));
        }
      }
      poly = out;
    }
    if (poly.length < 3) continue;
    var u0 = double.infinity, u1 = -double.infinity;
    var w0 = double.infinity, w1 = -double.infinity;
    for (final p in poly) {
      u0 = math.min(u0, p.dot(a));
      u1 = math.max(u1, p.dot(a));
      w0 = math.min(w0, p.dot(b));
      w1 = math.max(w1, p.dot(b));
    }
    if (u1 - u0 < 1e-5 || w1 - w0 < 1e-5) continue;
    final tex = paint(
      ((u1 - u0) / texel).ceil().clamp(4, 64),
      ((w1 - w0) / texel).ceil().clamp(4, 64),
      (u, v) =>
          middle + n * d + a * (u0 + (u1 - u0) * u) + b * (w0 + (w1 - w0) * v),
    );
    f.face([for (final p in poly) middle + p], (p) {
      final q = p - middle;
      return tex.at((q.dot(a) - u0) / (u1 - u0), (q.dot(b) - w0) / (w1 - w0));
    }, inside: middle);
  }
}
