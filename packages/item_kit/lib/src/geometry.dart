/// Flat-shaded solids for items: every face its own facet, the
/// characters' baked light in its vertex colours. Bottles, cans and caps
/// are lathed: a half outline (radius, height) turned round the Y axis
/// through a [Section] (round, polygon, squared or flat). Every solid is
/// closed and wound outwards; the builders never let two cut through each
/// other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show facetShade;
import 'package:engine3d/engine3d.dart';

/// A rectangle of the texture page, in texels.
class Tex {
  const Tex(this.x, this.y, this.w, this.h);
  final double x, y, w, h;

  /// The texel at ([u], [v]) (0..1 across and down; kept a little inside
  /// so filtering never reaches the neighbours).
  (double, double) at(double u, double v) => (
    x + 0.3 + u.clamp(0.0, 1.0) * (w - 0.6),
    y + 0.3 + v.clamp(0.0, 1.0) * (h - 0.6),
  );

  (double, double) get mid => (x + w / 2, y + h / 2);
}

/// Where on the page a point of a face goes.
typedef UvMap = (double, double) Function(Vector3 p);

/// Every point on [t]'s middle (a plain colour).
UvMap flat(Tex t) {
  final m = t.mid;
  return (_) => m;
}

/// Builds a mesh face by face (texels of a [page] texels square page).
class Facets {
  Facets(this.page);
  final double page;
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[];

  /// Applied to every point added (a fish bottle built upright, then laid
  /// down).
  Vector3 Function(Vector3 p)? transform;

  int get triangleCount => _i.length ~/ 3;
  bool get isEmpty => _i.isEmpty;

  Iterable<Vector3> get points sync* {
    for (var i = 0; i < _p.length; i += 3) {
      yield Vector3(_p[i], _p[i + 1], _p[i + 2]);
    }
  }

  /// A flat face through [p] facing away from [inside]; [lamp]: drawn at
  /// full light (a glowing liquid).
  void face(
    List<Vector3> p,
    UvMap uv, {
    required Vector3 inside,
    bool lamp = false,
  }) {
    final t = transform;
    final pts = t == null ? p : [for (final q in p) t(q)];
    final ins = t == null ? inside : t(inside);
    final n = Vector3.zero(), mid = Vector3.zero();
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      n.x += (a.y - b.y) * (a.z + b.z);
      n.y += (a.z - b.z) * (a.x + b.x);
      n.z += (a.x - b.x) * (a.y + b.y);
      mid.add(a);
    }
    if (n.length < 1e-12) return;
    n.normalize();
    mid.scale(1 / pts.length);
    final uvs = [for (final q in p) uv(q)];
    var order = [for (var i = 0; i < pts.length; i++) i];
    if (n.dot(mid - ins) < 0) {
      n.negate();
      order = order.reversed.toList();
    }
    final first = _p.length ~/ 3;
    final shade = lamp ? 255 : (facetShade(n).clamp(0.0, 1.0) * 255).round();
    for (final i in order) {
      _p.addAll([pts[i].x, pts[i].y, pts[i].z]);
      _n.addAll([n.x, n.y, n.z]);
      _uv.addAll([uvs[i].$1 / page, uvs[i].$2 / page]);
      _c.add(0xFF000000 | (shade << 16) | (shade << 8) | shade);
    }
    for (var k = 1; k + 1 < pts.length; k++) {
      _i.addAll([first, first + k, first + k + 1]);
    }
  }

  /// A box from [a] to [b].
  void box(Vector3 a, Vector3 b, UvMap uv, {bool lamp = false}) {
    final lo = Vector3(
      math.min(a.x, b.x),
      math.min(a.y, b.y),
      math.min(a.z, b.z),
    );
    final hi = Vector3(
      math.max(a.x, b.x),
      math.max(a.y, b.y),
      math.max(a.z, b.z),
    );
    final c = (lo + hi) / 2;
    Vector3 v(int x, int y, int z) => Vector3(
      x == 0 ? lo.x : hi.x,
      y == 0 ? lo.y : hi.y,
      z == 0 ? lo.z : hi.z,
    );
    for (final q in [
      [v(0, 1, 1), v(1, 1, 1), v(1, 0, 1), v(0, 0, 1)],
      [v(1, 1, 0), v(0, 1, 0), v(0, 0, 0), v(1, 0, 0)],
      [v(1, 1, 1), v(1, 1, 0), v(1, 0, 0), v(1, 0, 1)],
      [v(0, 1, 0), v(0, 1, 1), v(0, 0, 1), v(0, 0, 0)],
      [v(0, 0, 1), v(1, 0, 1), v(1, 0, 0), v(0, 0, 0)],
      [v(0, 1, 0), v(1, 1, 0), v(1, 1, 1), v(0, 1, 1)],
    ]) {
      face(q, uv, inside: c, lamp: lamp);
    }
  }

  /// A solid through [rings] (convex loops of equal length), closed at
  /// both ends.
  void loft(List<List<Vector3>> rings, UvMap uv, {bool lamp = false}) {
    Vector3 centre(List<Vector3> r) =>
        r.fold(Vector3.zero(), (a, b) => a + b) / r.length.toDouble();
    final mids = [for (final r in rings) centre(r)];
    for (var i = 0; i + 1 < rings.length; i++) {
      final a = rings[i], b = rings[i + 1];
      final inside = (mids[i] + mids[i + 1]) / 2;
      for (var k = 0; k < a.length; k++) {
        final k1 = (k + 1) % a.length;
        final pts = _dedupe([a[k], a[k1], b[k1], b[k]]);
        if (pts.length >= 3) face(pts, uv, inside: inside, lamp: lamp);
      }
    }
    face(rings.first, uv, inside: mids[1], lamp: lamp);
    face(rings.last, uv, inside: mids[mids.length - 2], lamp: lamp);
  }

  /// A straight bar of square section [t] from [a] to [b] (a handle, a
  /// straw's bend, a tag's string).
  void bar(Vector3 a, Vector3 b, double t, UvMap uv, {int sides = 4}) {
    final d = (b - a).normalized();
    final side =
        (d.cross(Vector3(0, 1, 0)).length < 0.2
                ? d.cross(Vector3(1, 0, 0))
                : d.cross(Vector3(0, 1, 0)))
            .normalized();
    final up = side.cross(d).normalized();
    List<Vector3> ring(Vector3 c) => [
      for (var i = 0; i < sides; i++)
        c +
            side * (t / 2 * math.cos((i + 0.5) / sides * 2 * math.pi)) +
            up * (t / 2 * math.sin((i + 0.5) / sides * 2 * math.pi)),
    ];
    loft([ring(a), ring(b)], uv);
  }

  /// A bent tube of width [t] along [path] (in a plane with normal
  /// [plane]: a jug's handle, a bendy straw).
  void tube(
    List<Vector3> path,
    double t,
    UvMap uv, {
    int sides = 6,
    Vector3? plane,
  }) {
    final ref = plane ?? Vector3(0, 0, 1);
    final rings = <List<Vector3>>[];
    for (var i = 0; i < path.length; i++) {
      final a = path[math.max(0, i - 1)],
          b = path[math.min(path.length - 1, i + 1)];
      final d = (b - a).normalized();
      final side = d.cross(ref).normalized();
      final up = side.cross(d).normalized();
      rings.add([
        for (var k = 0; k < sides; k++)
          path[i] +
              side * (t / 2 * math.cos((k + 0.5) / sides * 2 * math.pi)) +
              up * (t / 2 * math.sin((k + 0.5) / sides * 2 * math.pi)),
      ]);
    }
    loft(rings, uv);
  }

  /// A low ball of radius [r] round [c] ([bands] rings of [sides]).
  void ball(
    Vector3 c,
    double r,
    UvMap uv, {
    int sides = 6,
    int bands = 4,
    bool lamp = false,
  }) {
    Vector3 at(int band, int k) {
      final lat = -math.pi / 2 + math.pi * band / bands;
      final lon = 2 * math.pi * (k + (band.isOdd ? 0.5 : 0)) / sides;
      return Vector3(
        c.x + r * math.cos(lat) * math.cos(lon),
        c.y + r * math.sin(lat),
        c.z + r * math.cos(lat) * math.sin(lon),
      );
    }

    for (var b = 0; b < bands; b++) {
      for (var k = 0; k < sides; k++) {
        final pts = _dedupe([
          at(b, k),
          at(b, k + 1),
          at(b + 1, k + 1),
          at(b + 1, k),
        ]);
        if (pts.length >= 3) face(pts, uv, inside: c, lamp: lamp);
      }
    }
  }

  /// The volume it closes (m³; for a closed solid).
  double get volume {
    var v = 0.0;
    for (var t = 0; t < _i.length; t += 3) {
      final a = _i[t] * 3, b = _i[t + 1] * 3, c = _i[t + 2] * 3;
      final ax = _p[a], ay = _p[a + 1], az = _p[a + 2];
      final bx = _p[b], by = _p[b + 1], bz = _p[b + 2];
      final cx = _p[c], cy = _p[c + 1], cz = _p[c + 2];
      v +=
          ax * (by * cz - bz * cy) -
          ay * (bx * cz - bz * cx) +
          az * (bx * cy - by * cx);
    }
    return v.abs() / 6;
  }

  Mesh build() => Mesh(
    positions: Float32List.fromList(_p),
    normals: Float32List.fromList(_n),
    uvs: Float32List.fromList(_uv),
    indices: Uint32List.fromList(_i),
    colors: Uint32List.fromList(_c),
  );
}

List<Vector3> _dedupe(List<Vector3> q) {
  final pts = <Vector3>[];
  for (final p in q) {
    if (pts.isEmpty || (pts.last - p).length > 1e-8) pts.add(p);
  }
  if (pts.length > 1 && (pts.first - pts.last).length < 1e-8) {
    pts.removeLast();
  }
  return pts;
}

// ------------------------------------------------------------ lathe

/// The shape a lathed solid has across: [sides] points round, stretched
/// by [sx] (left-right) and [sz] (front-back), squared by [power] (2:
/// round, more: a rounded box), [lobes] petals where an outline point
/// asks for them (a PET bottle's feet). [sides] of 8 or fewer at power
/// 2: a flat-sided polygon (faceted bottles).
class Section {
  const Section({
    this.sides = 16,
    this.sx = 1,
    this.sz = 1,
    this.power = 2,
    this.lobes = 5,
  });
  final int sides;
  final double sx, sz, power;
  final int lobes;

  bool get polygon => sides <= 8 && power == 2;

  /// How far out an offset has to go so its faces stand that far off.
  double get offK => polygon ? 1 / math.cos(math.pi / sides) : 1;

  /// The angle of point [k] (0 at the back: the seam; half way round at
  /// the front, +Z).
  double angle(int k) => 2 * math.pi * k / sides + math.pi;

  /// Point [k] of the unit shape (x, z).
  (double, double) unit(int k) {
    final a = angle(k);
    final s = math.sin(a), c = math.cos(a);
    if (power == 2) return (s, c);
    final e = 2 / power;
    return (
      s.sign * math.pow(s.abs(), e).toDouble(),
      c.sign * math.pow(c.abs(), e).toDouble(),
    );
  }

  /// The radius of the biggest circle inside a ring of profile radius
  /// [r] offset by [off] (where round things inside may go).
  double inscribed(double r, double off) {
    final m = r * math.min(sx, sz) + off * offK;
    return polygon ? m * math.cos(math.pi / sides) : m;
  }
}

/// A point of a lathe outline: profile radius [r] (stretched by the
/// section), [off] added on every side (an inset or a layer's gap),
/// height [y], and how much of a petal dip ([lobe], 0..1) its ring has.
class Pt {
  const Pt(this.r, this.y, {this.off = 0, this.lobe = 0});
  final double r, y, off, lobe;
}

/// The ring an outline point makes.
List<Vector3> ringOf(Pt p, Section s) => [
  for (var k = 0; k < s.sides; k++)
    () {
      final (ux, uz) = s.unit(k);
      final dip = p.lobe == 0
          ? 1.0
          : 1 - p.lobe * (0.5 - 0.5 * math.cos(s.lobes * s.angle(k)));
      final ax = math.max(0.0, p.r * s.sx * dip + p.off * s.offK);
      final az = math.max(0.0, p.r * s.sz * dip + p.off * s.offK);
      return Vector3(ux * ax, p.y, uz * az);
    }(),
];

/// Turns [outline] (a closed half outline, in order round the solid's
/// cut; its ends on the axis or joined by a straight line) round Y.
/// [uv] maps a face's corner by how far round it is (0..1, the seam at
/// the back) and its height. [open]: the outline is a strip (a label),
/// not closed back to its start.
void lathe(
  Facets f,
  List<Pt> outline,
  Section s,
  (double, double) Function(double u, Pt p) uv, {
  bool lamp = false,
  bool open = false,
  bool flip = false,
  int? from,
  int? to,
}) {
  // Which way round the outline goes (its signed area). (An open strip
  // goes up: it faces away from the axis, or toward it when [flip].)
  var area = 0.0;
  for (var i = 0; i < outline.length; i++) {
    final a = outline[i], b = outline[(i + 1) % outline.length];
    area += (a.r + a.off) * b.y - (b.r + b.off) * a.y;
  }
  final ccw = (open || area >= 0) != flip;
  final rings = [for (final p in outline) ringOf(p, s)];
  final n = s.sides;
  final segs = open ? outline.length - 1 : outline.length;
  for (var i = 0; i < segs; i++) {
    final j = (i + 1) % outline.length;
    final pa = outline[i], pb = outline[j];
    final dr = (pb.r + pb.off) - (pa.r + pa.off), dy = pb.y - pa.y;
    // Outward in the (radius, height) plane.
    var nr = ccw ? dy : -dy, ny = ccw ? -dr : dr;
    final l = math.sqrt(nr * nr + ny * ny);
    if (l < 1e-12) continue;
    nr /= l;
    ny /= l;
    for (var k = from ?? 0; k < (to ?? n); k++) {
      final k1 = (k + 1) % n;
      final q = [rings[i][k], rings[i][k1], rings[j][k1], rings[j][k]];
      final us = [k / n, (k + 1) / n, (k + 1) / n, k / n];
      final ps = [pa, pa, pb, pb];
      final pts = <Vector3>[], uvs = <(double, double)>[];
      for (var c = 0; c < 4; c++) {
        if (pts.isNotEmpty && (pts.last - q[c]).length < 1e-8) continue;
        pts.add(q[c]);
        uvs.add(uv(us[c], ps[c]));
      }
      if (pts.length > 1 && (pts.first - pts.last).length < 1e-8) {
        pts.removeLast();
        uvs.removeLast();
      }
      if (pts.length < 3) continue;
      final mid =
          pts.fold(Vector3.zero(), (a, b) => a + b) / pts.length.toDouble();
      final rad = Vector3(mid.x, 0, mid.z);
      final radial = rad.length < 1e-9 ? Vector3.zero() : rad.normalized();
      final out = radial * nr + Vector3(0, ny, 0);
      f.face(
        pts,
        (p) => uvs[pts.indexOf(p)],
        inside: mid - out * 1e-4,
        lamp: lamp,
      );
    }
  }
}

// ------------------------------------------------------------ profiles

/// An outline's outside as knots from the bottom up: (height, radius).
typedef Knot = (double y, double r);

/// The radius of [knots] at [y]: the least of the segments there
/// ([most]: the greatest), null outside them.
double? radiusAt(List<Knot> knots, double y, {bool most = false}) {
  double? out;
  for (var i = 0; i + 1 < knots.length; i++) {
    final (y0, r0) = knots[i];
    final (y1, r1) = knots[i + 1];
    final lo = math.min(y0, y1), hi = math.max(y0, y1);
    if (y < lo - 1e-9 || y > hi + 1e-9) continue;
    final r = (hi - lo) < 1e-9
        ? (most ? math.max(r0, r1) : math.min(r0, r1))
        : r0 + (r1 - r0) * (y - y0) / (y1 - y0);
    out = out == null ? r : (most ? math.max(out, r) : math.min(out, r));
  }
  return out;
}

/// The radius at [y] a layer [g] inside (or, [most], outside) [knots]
/// keeps to: the least (greatest) radius within [g] up or down, so a
/// sloping wall keeps its distance too.
double clearRadius(List<Knot> knots, double y, double g, {bool most = false}) {
  double? best;
  for (var i = -4; i <= 4; i++) {
    final r = radiusAt(knots, y + g * i / 4, most: most);
    if (r == null) continue;
    best = best == null ? r : (most ? math.max(best, r) : math.min(best, r));
  }
  return best ?? 0;
}

/// The heights to put rings at between [lo] and [hi]: the knots' own and
/// the ends, and none closer than [minGap].
List<double> ringHeights(
  List<Knot> knots,
  double lo,
  double hi, {
  double minGap = 0.0004,
  int extra = 0,
}) {
  final ys = <double>{lo, hi};
  for (final (y, _) in knots) {
    if (y > lo && y < hi) ys.add(y);
  }
  for (var i = 1; i <= extra; i++) {
    ys.add(lo + (hi - lo) * i / (extra + 1));
  }
  final sorted = ys.toList()..sort();
  final out = <double>[];
  for (final y in sorted) {
    if (out.isEmpty || y - out.last >= minGap || y == hi) {
      if (out.isNotEmpty && y == hi && y - out.last < minGap) {
        out.removeLast();
      }
      out.add(y);
    }
  }
  return out;
}

/// A curve from ([y0], [r0]) to ([y1], [r1]) in [steps]: [round] 0
/// straight, 1 a quarter circle bulging out (a rounded shoulder).
List<Knot> curve(
  double y0,
  double r0,
  double y1,
  double r1,
  double round, {
  int steps = 4,
}) => [
  for (var i = 1; i <= steps; i++)
    () {
      final t = i / steps;
      final lin = 1 - t, arc = math.sqrt(math.max(0, 1 - t * t));
      final k = (1 - round) * lin + round * arc;
      return (y0 + (y1 - y0) * t, r1 + (r0 - r1) * k);
    }(),
];
