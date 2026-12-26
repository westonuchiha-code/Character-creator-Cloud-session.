/// The shapes of damage: a piece's mesh cut finer and bent by a field
/// (dents, creases, a crumpled corner, a bumper hanging off), its light
/// baked again for the faces' new ways; cracks laid over glass and the
/// jagged teeth of glass left in a frame. Pure: no Flutter.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh, Vector3;

import '../geometry.dart' show carShade;

/// A seeded random sequence (the same every time for the same seed).
class DamageRng {
  DamageRng(int seed) : _s = (seed & 0x7FFFFFFF) == 0 ? 0x2545F491 : seed;
  int _s;

  /// 0..1.
  double next() {
    var x = _s;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _s = x & 0xFFFFFFFF;
    return (_s & 0xFFFFFF) / 0x1000000;
  }

  double range(double a, double b) => a + (b - a) * next();

  /// -1 or 1.
  double sign() => next() < 0.5 ? -1 : 1;
}

/// A stable hash of [s] (FNV-1a), for seeds.
int damageHash(String s) {
  var h = 0x811C9DC5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

double _fade(double t) => t * t * (3 - 2 * t);

/// Smooth value noise in -1..1 at [x], [y], [z] (a unit a lattice step).
double damageNoise(double x, double y, double z, int seed) {
  final xi = x.floor(), yi = y.floor(), zi = z.floor();
  final fx = _fade(x - xi), fy = _fade(y - yi), fz = _fade(z - zi);
  double h(int a, int b, int c) {
    var n =
        (a * 374761393 + b * 668265263 + c * 1274126177 + seed * 69069) &
        0xFFFFFFFF;
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF;
    return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1;
  }

  double lerp(double a, double b, double t) => a + (b - a) * t;
  return lerp(
    lerp(
      lerp(h(xi, yi, zi), h(xi + 1, yi, zi), fx),
      lerp(h(xi, yi + 1, zi), h(xi + 1, yi + 1, zi), fx),
      fy,
    ),
    lerp(
      lerp(h(xi, yi, zi + 1), h(xi + 1, yi, zi + 1), fx),
      lerp(h(xi, yi + 1, zi + 1), h(xi + 1, yi + 1, zi + 1), fx),
      fy,
    ),
    fz,
  );
}

/// One corner of a triangle being cut and bent: where it is (the mesh's
/// own space), its texel, the colour it was built with and the way its
/// face looked as built.
class _Corner {
  _Corner(this.p, this.u, this.v, this.color, this.n);
  final Vector3 p;
  final double u, v;
  final int color;
  final Vector3 n;

  _Corner mid(_Corner o) => _Corner(
    (p + o.p) * 0.5,
    (u + o.u) / 2,
    (v + o.v) / 2,
    _mixColor(color, o.color),
    (n + o.n)..normalize(),
  );
}

int _mixColor(int a, int b) {
  int ch(int s) => (((a >> s) & 255) + ((b >> s) & 255) + 1) >> 1;
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

List<List<_Corner>> _triangles(Mesh m) {
  final out = <List<_Corner>>[];
  final pos = m.positions, nor = m.normals, uv = m.uvs, col = m.colors;
  _Corner c(int i) => _Corner(
    Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]),
    uv[i * 2],
    uv[i * 2 + 1],
    col == null ? 0xFFFFFFFF : col[i],
    Vector3(nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2]),
  );
  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    out.add([c(m.indices[t]), c(m.indices[t + 1]), c(m.indices[t + 2])]);
  }
  return out;
}

/// [tris] cut until no edge is longer than [maxEdge] (metres). Each edge
/// is cut or not by its own length alone, so faces that share an edge
/// cut it alike: the mesh stays closed wherever it was.
List<List<_Corner>> _cut(
  List<List<_Corner>> tris,
  double maxEdge,
  bool Function(Vector3 a, Vector3 b) where,
) {
  bool cut(_Corner a, _Corner b) =>
      (a.p - b.p).length > maxEdge && where(a.p, b.p);
  var now = tris;
  for (var round = 0; round < 5; round++) {
    final next = <List<_Corner>>[];
    var changed = false;
    for (final t in now) {
      final a = t[0], b = t[1], c = t[2];
      final ab = cut(a, b);
      final bc = cut(b, c);
      final ca = cut(c, a);
      final n = (ab ? 1 : 0) + (bc ? 1 : 0) + (ca ? 1 : 0);
      if (n == 0) {
        next.add(t);
        continue;
      }
      changed = true;
      if (n == 3) {
        final mab = a.mid(b), mbc = b.mid(c), mca = c.mid(a);
        next
          ..add([a, mab, mca])
          ..add([mab, b, mbc])
          ..add([mca, mbc, c])
          ..add([mab, mbc, mca]);
        continue;
      }
      // (Turned so the edges cut come first: one cut is a-b, two are
      // a-b and b-c; the winding kept.)
      var p = [a, b, c];
      final flags = [ab, bc, ca];
      if (n == 1) {
        final k = flags.indexOf(true);
        p = [p[k], p[(k + 1) % 3], p[(k + 2) % 3]];
        final m = p[0].mid(p[1]);
        next
          ..add([p[0], m, p[2]])
          ..add([m, p[1], p[2]]);
      } else {
        final k = (flags.indexOf(false) + 1) % 3;
        p = [p[k], p[(k + 1) % 3], p[(k + 2) % 3]];
        final m1 = p[0].mid(p[1]), m2 = p[1].mid(p[2]);
        next
          ..add([m1, p[1], m2])
          ..add([p[0], m1, m2])
          ..add([p[0], m2, p[2]]);
      }
    }
    now = next;
    if (!changed) break;
  }
  return now;
}

/// How a piece is bent: the move of each point (car space) to its new
/// place (car space).
typedef DamageField = Vector3 Function(Vector3 p);

/// [m] (placed at [at] in the car) cut finer than [maxEdge] where [bends]
/// says the field bends it (an edge with either end or its middle there;
/// null: not cut), and bent by [field], each face's light baked again for
/// the way it faces now; [darken]: its colours that much darker (a
/// smashed lamp). [bendsEdge]: instead of [bends], whether the edge from
/// one point to another (car space) is bent anywhere along it (a fold
/// between two points far apart).
Mesh bentMesh(
  Mesh m,
  Vector3 at,
  DamageField field, {
  double? maxEdge,
  bool Function(Vector3 p)? bends,
  bool Function(Vector3 p, Vector3 q)? bendsEdge,
  double darken = 1,
}) {
  var tris = _triangles(m);
  if (maxEdge != null) {
    final b = bends ?? (_) => true;
    tris = _cut(
      tris,
      maxEdge,
      bendsEdge != null
          ? (p, q) => bendsEdge(p + at, q + at)
          : (p, q) => b(p + at) || b(q + at) || b((p + q) * 0.5 + at),
    );
  }
  final n = tris.length * 3;
  final pos = Float32List(n * 3), nor = Float32List(n * 3);
  final uvs = Float32List(n * 2);
  final cols = Uint32List(n);
  final idx = Uint32List(n);
  final moved = <(int, int, int), Vector3>{};
  Vector3 bend(Vector3 p) {
    // (A point shared by faces moves once, so they stay joined.)
    final key = ((p.x * 1e5).round(), (p.y * 1e5).round(), (p.z * 1e5).round());
    return moved[key] ??= field(p + at) - at;
  }

  var v = 0;
  for (final t in tris) {
    final q = [for (final c in t) bend(c.p)];
    var fn = (q[1] - q[0]).cross(q[2] - q[0]);
    final was = t[0].n + t[1].n + t[2].n;
    if (fn.length < 1e-12) {
      fn = was.length < 1e-9 ? Vector3(0, 1, 0) : (was..normalize());
    } else {
      fn.normalize();
      // (Faces wound either way: the normal keeps its side.)
      if (was.length > 1e-9 && fn.dot(was) < 0) fn.negate();
    }
    for (var k = 0; k < 3; k++) {
      final c = t[k];
      pos[v * 3] = q[k].x;
      pos[v * 3 + 1] = q[k].y;
      pos[v * 3 + 2] = q[k].z;
      nor[v * 3] = fn.x;
      nor[v * 3 + 1] = fn.y;
      nor[v * 3 + 2] = fn.z;
      uvs[v * 2] = c.u;
      uvs[v * 2 + 1] = c.v;
      cols[v] = _relight(c.color, c.n, fn, darken);
      idx[v] = v;
      v++;
    }
  }
  return Mesh(
    positions: pos,
    normals: nor,
    uvs: uvs,
    indices: idx,
    colors: cols,
  );
}

/// [c], baked for a face facing [was], baked again for [now] (as
/// geometry.dart's `rebake`: what is at full light stays so, a paint
/// finish's change is kept).
int _relight(int c, Vector3 was, Vector3 now, double darken) {
  int out;
  if (c == 0xFFFFFFFF) {
    out = c;
  } else {
    // (The change made three times as strong as the car's soft light
    // would: a dent and a crease must read at a game's distance.)
    final k = math
        .pow(carShade(now).clamp(0.0, 1.0) / carShade(was).clamp(0.01, 1.0), 3)
        .clamp(0.4, 1.3);
    int ch(int s) => (((c >> s) & 255) * k).round().clamp(0, 255);
    out = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }
  if (darken == 1) return out;
  int ch(int s) => (((out >> s) & 255) * darken).round().clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A dent: points within [radius] of [centre] (stretched by [stretch]
/// along each axis: a long crease) pushed along [dir] by up to [depth],
/// fading to nothing at its edge.
class Dent {
  Dent(this.centre, this.radius, this.depth, this.dir, {Vector3? stretch})
    : stretch = stretch ?? Vector3(1, 1, 1);
  final Vector3 centre, dir, stretch;
  final double radius, depth;

  /// How far in [p] is pushed (0..1 of [depth]).
  double weight(Vector3 p) {
    final d = p - centre;
    final t2 =
        (d.x * d.x / (stretch.x * stretch.x) +
            d.y * d.y / (stretch.y * stretch.y) +
            d.z * d.z / (stretch.z * stretch.z)) /
        (radius * radius);
    if (t2 >= 1) return 0;
    final f = 1 - t2;
    return f * f;
  }

  Vector3 move(Vector3 p) => dir * (depth * weight(p));
}

/// A box something stands in, for keeping a field's moves away from it
/// (a lamp set in a panel, a wheel in its arch, glass in a frame).
class Keep {
  Keep(this.min, this.max, this.reach);
  final Vector3 min, max;
  final double reach;

  /// 0 inside the box (grown by a little), rising to 1 [reach] away.
  double factor(Vector3 p) {
    double out(double v, double lo, double hi) =>
        v < lo ? lo - v : (v > hi ? v - hi : 0.0);
    final d = math.sqrt(
      math.pow(out(p.x, min.x, max.x), 2) +
          math.pow(out(p.y, min.y, max.y), 2) +
          math.pow(out(p.z, min.z, max.z), 2),
    );
    final t = ((d - 0.01) / reach).clamp(0.0, 1.0);
    return _fade(t);
  }
}

/// A part's 2D outline seen face on: its triangles laid flat on the plane
/// through [origin] spanned by [ax], [ay] (normal [n]), each with its
/// corners in 3D (car space) to lift points back onto the glass.
class FlatGlass {
  FlatGlass._(this.origin, this.ax, this.ay, this.n, this.tris, this.flat);

  /// [meshes] (each placed at its offset in the car) seen face on.
  factory FlatGlass.of(List<(Mesh, Vector3)> meshes) {
    final tris = <List<Vector3>>[];
    final n = Vector3.zero();
    for (final (m, at) in meshes) {
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        Vector3 v(int i) => Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        )..add(at);
        final tri = [v(m.indices[t]), v(m.indices[t + 1]), v(m.indices[t + 2])];
        tris.add(tri);
        final i = m.indices[t];
        // (The way it faces as built: the outside, by its normals.)
        n.add(
          Vector3(m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]),
        );
      }
    }
    if (n.length < 1e-9) n.setValues(0, 1, 0);
    n.normalize();
    var ax = Vector3(0, 1, 0).cross(n);
    if (ax.length < 0.2) ax = Vector3(1, 0, 0).cross(n);
    ax.normalize();
    final ay = n.cross(ax)..normalize();
    final origin = Vector3.zero();
    for (final t in tris) {
      origin.add((t[0] + t[1] + t[2]) / 3);
    }
    if (tris.isNotEmpty) origin.scale(1 / tris.length);
    final flat = [
      for (final t in tris)
        [for (final q in t) ((q - origin).dot(ax), (q - origin).dot(ay))],
    ];
    return FlatGlass._(origin, ax, ay, n, tris, flat);
  }

  final Vector3 origin, ax, ay, n;
  final List<List<Vector3>> tris;
  final List<List<(double, double)>> flat;

  bool get isEmpty => tris.isEmpty;

  /// The glass at the flat point ([x], [y]), off its face by [off]
  /// (outside: above 0) and the way its face looks there (null: off the
  /// glass).
  (Vector3, Vector3)? lift(double x, double y, [double off = 0]) {
    for (final (i, f) in flat.indexed) {
      final (x0, y0) = f[0];
      final (x1, y1) = f[1];
      final (x2, y2) = f[2];
      final d = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2);
      if (d.abs() < 1e-12) continue;
      final a = ((y1 - y2) * (x - x2) + (x2 - x1) * (y - y2)) / d;
      final b = ((y2 - y0) * (x - x2) + (x0 - x2) * (y - y2)) / d;
      final c = 1 - a - b;
      if (a < -1e-6 || b < -1e-6 || c < -1e-6) continue;
      final t = tris[i];
      var fn = (t[1] - t[0]).cross(t[2] - t[0]);
      if (fn.length < 1e-12) fn = n.clone();
      fn.normalize();
      if (fn.dot(n) < 0) fn.negate();
      final p = t[0] * a + t[1] * b + t[2] * c + fn * off;
      return (p, fn);
    }
    return null;
  }

  /// The flat box round the glass: (minX, minY, maxX, maxY).
  (double, double, double, double) get box {
    var x0 = double.infinity, y0 = double.infinity;
    var x1 = -double.infinity, y1 = -double.infinity;
    for (final f in flat) {
      for (final (x, y) in f) {
        x0 = math.min(x0, x);
        y0 = math.min(y0, y);
        x1 = math.max(x1, x);
        y1 = math.max(y1, y);
      }
    }
    return (x0, y0, x1, y1);
  }

  /// The edges of the glass's outline (used by one face only), flat.
  List<((double, double), (double, double))> get outline {
    final count = <String, int>{};
    final edges = <String, ((double, double), (double, double))>{};
    String key((double, double) a) =>
        '${(a.$1 * 1e4).round()},${(a.$2 * 1e4).round()}';
    for (final f in flat) {
      for (var k = 0; k < 3; k++) {
        final a = f[k], b = f[(k + 1) % 3];
        final ka = key(a), kb = key(b);
        final id = ka.compareTo(kb) < 0 ? '$ka|$kb' : '$kb|$ka';
        count[id] = (count[id] ?? 0) + 1;
        edges[id] = (a, b);
      }
    }
    return [
      for (final e in edges.entries)
        if (count[e.key] == 1) e.value,
    ];
  }
}

/// Builds thin strips and teeth over a glass (car space), each face with
/// its light baked, textured from one texel.
class GlassMarks {
  GlassMarks(this.glass, this.uv, this.color);
  final FlatGlass glass;

  /// The texel every face shows (0..1) and the colour it is lit in.
  final (double, double) uv;
  final int color;

  final _p = <double>[], _n = <double>[], _c = <int>[];

  bool get isEmpty => _p.isEmpty;

  void _tri(Vector3 a, Vector3 b, Vector3 c, Vector3 facing) {
    var fn = (b - a).cross(c - a);
    if (fn.length < 1e-12) return;
    fn.normalize();
    var order = [a, b, c];
    if (fn.dot(facing) < 0) {
      fn.negate();
      order = [a, c, b];
    }
    final s = carShade(fn).clamp(0.0, 1.0);
    int ch(int sh) => (((color >> sh) & 255) * s).round().clamp(0, 255);
    final col = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    for (final q in order) {
      _p.addAll([q.x, q.y, q.z]);
      _n.addAll([fn.x, fn.y, fn.z]);
      _c.add(col);
    }
  }

  /// A crack along the flat line [a]-[b], [width] wide, laid on both
  /// faces of the glass (a little off each); left out where it runs off
  /// the glass.
  void line((double, double) a, (double, double) b, double width) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-4) return;
    final steps = math.max(1, (len / 0.12).ceil());
    final px = -dy / len * width / 2, py = dx / len * width / 2;
    for (final side in [1.0, -1.0]) {
      const off = 0.004;
      for (var i = 0; i < steps; i++) {
        final t0 = i / steps, t1 = (i + 1) / steps;
        final x0 = a.$1 + dx * t0, y0 = a.$2 + dy * t0;
        final x1 = a.$1 + dx * t1, y1 = a.$2 + dy * t1;
        final q = [
          glass.lift(x0 + px, y0 + py, off * side),
          glass.lift(x0 - px, y0 - py, off * side),
          glass.lift(x1 - px, y1 - py, off * side),
          glass.lift(x1 + px, y1 + py, off * side),
        ];
        if (q.any((e) => e == null)) continue;
        final facing = q[0]!.$2 * side;
        _tri(q[0]!.$1, q[1]!.$1, q[2]!.$1, facing);
        _tri(q[0]!.$1, q[2]!.$1, q[3]!.$1, facing);
      }
    }
  }

  /// A flat triangle of glass on the glass itself (a tooth left in the
  /// frame), both ways.
  void tooth((double, double) a, (double, double) b, (double, double) c) {
    final q = [glass.lift(a.$1, a.$2), glass.lift(b.$1, b.$2)];
    final r = glass.lift(c.$1, c.$2);
    if (q.any((e) => e == null) || r == null) return;
    _tri(q[0]!.$1, q[1]!.$1, r.$1, q[0]!.$2);
    _tri(q[0]!.$1, q[1]!.$1, r.$1, -q[0]!.$2);
  }

  Mesh mesh() {
    final n = _p.length ~/ 3;
    final uvs = Float32List(n * 2);
    for (var i = 0; i < n; i++) {
      uvs[i * 2] = uv.$1;
      uvs[i * 2 + 1] = uv.$2;
    }
    return Mesh(
      positions: Float32List.fromList(_p),
      normals: Float32List.fromList(_n),
      uvs: uvs,
      indices: Uint32List.fromList([for (var i = 0; i < n; i++) i]),
      colors: Uint32List.fromList(_c),
    );
  }
}

/// A star of cracks round the flat point [c] on [g]: [arms] lines out to
/// about [reach] (each bent a little), and [rings] rings joining them.
void crackStar(
  GlassMarks g,
  (double, double) c,
  DamageRng r, {
  required int arms,
  required double reach,
  int rings = 0,
  double width = 0.012,
}) {
  final ends = <List<(double, double)>>[];
  final start = r.range(0, math.pi * 2);
  for (var i = 0; i < arms; i++) {
    final a = start + i * math.pi * 2 / arms + r.range(-0.25, 0.25);
    final len = reach * r.range(0.55, 1.0);
    // (Each arm in three bent steps.)
    final pts = <(double, double)>[c];
    var dir = a;
    for (var k = 1; k <= 3; k++) {
      dir += r.range(-0.3, 0.3);
      final prev = pts.last;
      pts.add((
        prev.$1 + math.cos(dir) * len / 3,
        prev.$2 + math.sin(dir) * len / 3,
      ));
    }
    for (var k = 0; k + 1 < pts.length; k++) {
      g.line(pts[k], pts[k + 1], width * (1 - k * 0.2));
    }
    ends.add(pts);
  }
  for (var ring = 1; ring <= rings; ring++) {
    final k = ring.clamp(1, 3);
    for (var i = 0; i < ends.length; i++) {
      final a = ends[i], b = ends[(i + 1) % ends.length];
      if (k >= a.length || k >= b.length) continue;
      if (r.next() < 0.25) continue;
      g.line(a[k], b[k], width * 0.7);
    }
  }
}

/// The glass of [g] gone but for jagged teeth round its frame: each edge
/// of its outline cut into teeth up to [deepest] into the opening.
void glassTeeth(GlassMarks g, DamageRng r, {double deepest = 0.09}) {
  final (bx0, by0, bx1, by1) = g.glass.box;
  final mx = (bx0 + bx1) / 2, my = (by0 + by1) / 2;
  for (final (a, b) in g.glass.outline) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 0.01) continue;
    // In: towards the middle of the glass.
    var nx = -dy / len, ny = dx / len;
    final ex = (a.$1 + b.$1) / 2, ey = (a.$2 + b.$2) / 2;
    if (nx * (mx - ex) + ny * (my - ey) < 0) {
      nx = -nx;
      ny = -ny;
    }
    final teeth = math.max(1, (len / 0.11).round());
    for (var i = 0; i < teeth; i++) {
      if (r.next() < 0.3) continue;
      final t0 = i / teeth, t1 = (i + 1) / teeth;
      final tm = r.range(t0 + 0.2 * (t1 - t0), t1 - 0.2 * (t1 - t0));
      final depth = r.range(0.25, 1.0) * deepest;
      // (Pulled in a hair from the edge so the lift finds the glass.)
      const inset = 0.002;
      g.tooth(
        (a.$1 + dx * t0 + nx * inset, a.$2 + dy * t0 + ny * inset),
        (a.$1 + dx * t1 + nx * inset, a.$2 + dy * t1 + ny * inset),
        (a.$1 + dx * tm + nx * depth, a.$2 + dy * tm + ny * depth),
      );
    }
  }
}
