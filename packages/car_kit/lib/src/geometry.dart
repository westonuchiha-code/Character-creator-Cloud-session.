/// Flat-shaded faces for cars: every face its own facet, the light baked
/// into its vertex colours (lamps at full light), its texels on one page.
/// Nothing here lets two faces lie on each other or cut through each
/// other: that is the builders' care (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

/// The gap between two panels (a shut line), metres.
const shutGap = 0.004;

/// The gap left between a part and the surface it sits on (more than the
/// sort slack; docs/MODEL_RULES.md, rule 2).
const flushGap = 0.003;

/// The light baked into a car's facets: from the front, above and a
/// little to its right. Never darker than [carShadeFloor].
double carShade(Vector3 n) {
  final d = n.dot(_bakeLight);
  return d >= 0 ? 0.76 + 0.24 * d : math.max(carShadeFloor, 0.76 + 0.3 * d);
}

const carShadeFloor = 0.58;
final _bakeLight = Vector3(0.42, 0.8, 0.43).normalized();

/// A rectangle of the texture page, in texels of the PS1 page.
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

/// How a face is textured.
sealed class Cover {
  const Cover();
}

/// By a map of its points (the body's paint, laid over the car in world
/// space; a wheel's face).
class Mapped extends Cover {
  const Mapped(this.map);
  final UvMap map;
}

/// A material's tile laid on the face at [density] texels a metre (never
/// past the tile's edges: a bigger face is cut first, see
/// [Facets.quad]'s `slab`, or the tile is stretched over it). [turn]:
/// the tile's rows run up the face, not across.
class Fitted extends Cover {
  const Fitted(this.tex, {this.density = 60, this.turn = false});
  final Tex tex;
  final double density;
  final bool turn;
}

/// Its whole face showing the whole of [tex] (a lamp's lens, a dash's
/// dials): the face's first edge runs along the tile's top, left to
/// right ([flip]: right to left, for the mirrored side).
class Whole extends Cover {
  const Whole(this.tex, {this.flip = false});
  final Tex tex;
  final bool flip;
}

/// Where on the page (texels) the points [pts] of a flat face facing [n]
/// go under the cover [f]: the tile laid on the face from its corner
/// (as [Facets.face] lays it; a face given another tile after it is built
/// is laid again by this).
List<(double, double)> fittedTexels(List<Vector3> pts, Vector3 n, Fitted f) {
  // Across: level along the face; up: the other way in it.
  var across = Vector3(0, 1, 0).cross(n);
  if (across.length < 0.05) across = Vector3(0, 0, 1);
  across.normalize();
  final up = n.cross(across)..normalize();
  final a = f.turn ? up : across, b = f.turn ? across : up;
  var a0 = double.infinity, a1 = -double.infinity;
  var b0 = double.infinity, b1 = -double.infinity;
  for (final q in pts) {
    a0 = math.min(a0, q.dot(a));
    a1 = math.max(a1, q.dot(a));
    b0 = math.min(b0, q.dot(b));
    b1 = math.max(b1, q.dot(b));
  }
  final t = f.tex;
  final k = math.min(
    f.density,
    math.min(
      (t.w - 1) / math.max(a1 - a0, 1e-6),
      (t.h - 1) / math.max(b1 - b0, 1e-6),
    ),
  );
  return [
    for (final q in pts)
      (t.x + 0.5 + (q.dot(a) - a0) * k, t.y + t.h - 0.5 - (q.dot(b) - b0) * k),
  ];
}

/// Builds a mesh face by face.
class Facets {
  Facets({this.page = 256});

  /// The page's size in texels.
  final double page;
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[];

  /// How a face given no cover is mapped, by the way it faces (the body's
  /// paint).
  UvMap Function(Vector3 normal)? byNormal;

  /// Every triangle sorts as if it lay this far from where it is
  /// ([Mesh.sortOffsets]): a skin lying on a bigger panel sorts before
  /// it, not by where the two happen to have their middles. (Triangles
  /// that overlap on screen are still ordered by which is nearer.)
  Vector3? sortBy;

  int get triangleCount => _i.length ~/ 3;

  /// The triangles so far, each its three corners.
  Iterable<List<Vector3>> get triangles sync* {
    Vector3 v(int i) => Vector3(_p[i * 3], _p[i * 3 + 1], _p[i * 3 + 2]);
    for (var t = 0; t + 2 < _i.length; t += 3) {
      yield [v(_i[t]), v(_i[t + 1]), v(_i[t + 2])];
    }
  }

  bool get isEmpty => _i.isEmpty;

  /// A flat face through [p], facing [toward]'s side. [lamp]: drawn at
  /// full light.
  void face(
    List<Vector3> p,
    Cover? cover, {
    required Vector3 toward,
    bool lamp = false,
  }) {
    // (Points given twice make a triangle of a quad.)
    final pts = <Vector3>[];
    for (final q in p) {
      if (pts.isEmpty || (pts.last - q).length > 1e-6) pts.add(q);
    }
    if (pts.length > 1 && (pts.first - pts.last).length < 1e-6) {
      pts.removeLast();
    }
    if (pts.length < 3) return;
    final n = Vector3.zero();
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      n.x += (a.y - b.y) * (a.z + b.z);
      n.y += (a.z - b.z) * (a.x + b.x);
      n.z += (a.x - b.x) * (a.y + b.y);
    }
    if (n.length < 1e-10) return;
    n.normalize();
    var order = [for (var i = 0; i < pts.length; i++) i];
    if (n.dot(toward) < 0) {
      n.negate();
      order = order.reversed.toList();
    }
    final uvs = switch (cover) {
      null => [for (final q in pts) byNormal!(n)(q)],
      Mapped(:final map) => [for (final q in pts) map(q)],
      Fitted() => _fitted(pts, n, cover),
      Whole() => _whole(pts, cover),
    };
    final first = _p.length ~/ 3;
    final s = lamp ? 255 : (carShade(n).clamp(0.0, 1.0) * 255).round();
    for (final i in order) {
      _p.addAll([pts[i].x, pts[i].y, pts[i].z]);
      _n.addAll([n.x, n.y, n.z]);
      _uv.addAll([uvs[i].$1 / page, uvs[i].$2 / page]);
      _c.add(0xFF000000 | (s << 16) | (s << 8) | s);
    }
    for (var k = 1; k + 1 < pts.length; k++) {
      _i.addAll([first, first + k, first + k + 1]);
    }
  }

  List<(double, double)> _fitted(List<Vector3> pts, Vector3 n, Fitted f) =>
      fittedTexels(pts, n, f);

  List<(double, double)> _whole(List<Vector3> pts, Whole w) {
    assert(pts.length == 4);
    const corners = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)];
    return [for (final (u, v) in corners) w.tex.at(w.flip ? 1 - u : u, v)];
  }

  /// The quad a b c d, cut into pieces no longer than [slab] (each
  /// skinned by itself: a [Fitted] tile repeats).
  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    Cover? cover, {
    required Vector3 toward,
    double slab = 0.62,
    bool lamp = false,
  }) {
    final nu = math.max(
      1,
      (math.max((b - a).length, (c - d).length) / slab).ceil(),
    );
    final nv = math.max(
      1,
      (math.max((d - a).length, (c - b).length) / slab).ceil(),
    );
    if (nu == 1 && nv == 1) {
      face([a, b, c, d], cover, toward: toward, lamp: lamp);
      return;
    }
    Vector3 at(int i, int j) {
      final u = i / nu, v = j / nv;
      final bottom = a + (b - a) * u, top = d + (c - d) * u;
      return bottom + (top - bottom) * v;
    }

    for (var j = 0; j < nv; j++) {
      for (var i = 0; i < nu; i++) {
        face(
          [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)],
          cover,
          toward: toward,
          lamp: lamp,
        );
      }
    }
  }

  /// The quad a b c d as two triangles (one that is not flat: each
  /// triangle is its own facet). [toward] is asked of each.
  void bent(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    Cover? cover, {
    required Vector3 toward,
  }) {
    face([a, b, c], cover, toward: toward);
    face([a, c, d], cover, toward: toward);
  }

  /// A box from [a] to [b]; [skip]: faces left out (hidden ones), by
  /// name: '-x', '+x', '-y', '+y', '-z', '+z'. [covers]: a face's own
  /// cover by name (else [cover]).
  void box(
    Vector3 a,
    Vector3 b,
    Cover? cover, {
    Set<String> skip = const {},
    Map<String, Cover> covers = const {},
    bool lamp = false,
  }) {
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
    Vector3 v(int x, int y, int z) => Vector3(
      x == 0 ? lo.x : hi.x,
      y == 0 ? lo.y : hi.y,
      z == 0 ? lo.z : hi.z,
    );
    void f(String id, List<Vector3> p, Vector3 out) {
      if (skip.contains(id)) return;
      face(p, covers[id] ?? cover, toward: out, lamp: lamp);
    }

    // (Each face's first edge is its top, left to right seen from
    // outside: a [Whole] cover reads upright.)
    f('+z', [v(0, 1, 1), v(1, 1, 1), v(1, 0, 1), v(0, 0, 1)], Vector3(0, 0, 1));
    f('-z', [
      v(1, 1, 0),
      v(0, 1, 0),
      v(0, 0, 0),
      v(1, 0, 0),
    ], Vector3(0, 0, -1));
    f('+x', [v(1, 1, 1), v(1, 1, 0), v(1, 0, 0), v(1, 0, 1)], Vector3(1, 0, 0));
    f('-x', [
      v(0, 1, 0),
      v(0, 1, 1),
      v(0, 0, 1),
      v(0, 0, 0),
    ], Vector3(-1, 0, 0));
    f('-y', [
      v(0, 0, 1),
      v(1, 0, 1),
      v(1, 0, 0),
      v(0, 0, 0),
    ], Vector3(0, -1, 0));
    f('+y', [v(0, 1, 0), v(1, 1, 0), v(1, 1, 1), v(0, 1, 1)], Vector3(0, 1, 0));
  }

  /// A solid through [rings] (each a convex loop, all with the same
  /// number of points, in order), closed at the ends unless [open]
  /// ('first', 'last' or 'both' left open).
  void loft(
    List<List<Vector3>> rings,
    Cover? cover, {
    Cover? cap,
    String open = '',
    bool lamp = false,
  }) {
    Vector3 centre(List<Vector3> r) =>
        r.fold(Vector3.zero(), (a, b) => a + b) / r.length.toDouble();
    final mids = [for (final r in rings) centre(r)];
    for (var i = 0; i + 1 < rings.length; i++) {
      final a = rings[i], b = rings[i + 1];
      final inside = (mids[i] + mids[i + 1]) / 2;
      for (var k = 0; k < a.length; k++) {
        final k1 = (k + 1) % a.length;
        final q = [a[k], a[k1], b[k1], b[k]];
        final m = q.fold(Vector3.zero(), (s, v) => s + v) / 4.0;
        face(q, cover, toward: m - inside, lamp: lamp);
      }
    }
    if (open != 'first' && open != 'both') {
      face(rings.first, cap ?? cover, toward: mids.first - mids[1], lamp: lamp);
    }
    if (open != 'last' && open != 'both') {
      face(
        rings.last,
        cap ?? cover,
        toward: mids.last - mids[mids.length - 2],
        lamp: lamp,
      );
    }
  }

  /// A straight bar of square section [t] from [a] to [b].
  void bar(Vector3 a, Vector3 b, double t, Cover? cover, {String open = ''}) {
    final d = (b - a).normalized();
    final side =
        (d.cross(Vector3(0, 1, 0)).length < 0.2
                ? d.cross(Vector3(1, 0, 0))
                : d.cross(Vector3(0, 1, 0)))
            .normalized();
    final up = side.cross(d).normalized();
    List<Vector3> ring(Vector3 c) => [
      c + (side + up) * (t / 2),
      c + (up - side) * (t / 2),
      c - (side + up) * (t / 2),
      c + (side - up) * (t / 2),
    ];
    loft([ring(a), ring(b)], cover, open: open);
  }

  Mesh build() => Mesh(
    positions: Float32List.fromList(_p),
    normals: Float32List.fromList(_n),
    uvs: Float32List.fromList(_uv),
    indices: Uint32List.fromList(_i),
    colors: Uint32List.fromList(_c),
    sortOffsets: sortBy == null
        ? null
        : Float32List.fromList([
            for (var t = 0; t < _i.length; t += 3) ...[
              sortBy!.x,
              sortBy!.y,
              sortBy!.z,
            ],
          ]),
  );
}

/// Bakes the light into [mesh]'s colours again, for a piece turned by
/// [turn] since it was built (a rolling wheel, an open door). [built]:
/// its colours as it was built; what was at full light (a lamp) stays so.
/// A colour a paint finish changed (a metallic's flop, a pearl's shift)
/// keeps the change: it is scaled by the new light over the light it was
/// built with.
void rebake(Mesh mesh, Uint32List built, Quaternion turn) {
  final colors = mesh.colors;
  if (colors == null) return;
  final n = mesh.normals;
  for (var v = 0; v < colors.length; v++) {
    final b = built[v];
    if (b == 0xFFFFFFFF) continue;
    final normal = Vector3(n[v * 3], n[v * 3 + 1], n[v * 3 + 2]);
    final light = carShade(turn.rotated(normal)).clamp(0.0, 1.0);
    final r = b >> 16 & 255, g = b >> 8 & 255, bl = b & 255;
    final was = carShade(normal).clamp(0.01, 1.0);
    if (r == g && g == bl && r == (was * 255).round()) {
      final s = (light * 255).round();
      colors[v] = 0xFF000000 | (s << 16) | (s << 8) | s;
      continue;
    }
    final k = light / was;
    int ch(int c) => (c * k).round().clamp(0, 255);
    colors[v] = 0xFF000000 | ch(r) << 16 | ch(g) << 8 | ch(bl);
  }
}

/// The quad [p] (its first edge the tile's top, left to right, as a
/// [Whole] cover reads) showing the whole of [w]'s tile, cut across at
/// the tile's columns [cuts] (texels from its left), part [i] given to
/// [to] (i) (the dials of a dash face: a lamp of their own).
void wholeParts(
  List<Vector3> p,
  Whole w,
  List<double> cuts,
  Facets Function(int part) to, {
  required Vector3 toward,
}) {
  final t = w.tex;
  final us = [0.0, for (final c in cuts) c / t.w, 1.0];
  for (var i = 0; i + 1 < us.length; i++) {
    final u0 = us[i], u1 = us[i + 1];
    final (s0, s1) = w.flip ? (1 - u1, 1 - u0) : (u0, u1);
    Vector3 at(Vector3 a, Vector3 b, double s) => a + (b - a) * s;
    to(i).face(
      [
        at(p[0], p[1], s0),
        at(p[0], p[1], s1),
        at(p[3], p[2], s1),
        at(p[3], p[2], s0),
      ],
      Whole(Tex(t.x + u0 * t.w, t.y, (u1 - u0) * t.w, t.h), flip: w.flip),
      toward: toward,
    );
  }
}

/// Where a dash face's dials are on its tile (both pages' dash tiles):
/// columns 39 to 59 of 64. They are cut out as a lamp of their own.
const dashDials = [39.0, 60.0];

/// A barred guard over a four-cornered window [g] (its foot's two ends,
/// then its top's: round the window, the second end over the foot's
/// second), [n] out of it: a frame standing [far] proud on a skirt, and
/// a grid of bars in it, upright ones whole and the cross bars cut
/// between them (nothing lies on anything else).
void windowMesh(
  Facets f,
  List<Vector3> g,
  Vector3 n,
  Cover cover, {
  double far = 0.03,
  double rail = 0.024,
  double bar = 0.011,
  double pitch = 0.085,
}) {
  Vector3 p(double u, double v, double off) {
    final l = g[0] + (g[3] - g[0]) * v, r = g[1] + (g[2] - g[1]) * v;
    return l + (r - l) * u + n * off;
  }

  final width = ((g[1] - g[0]).length + (g[2] - g[3]).length) / 2;
  final height = ((g[3] - g[0]).length + (g[2] - g[1]).length) / 2;
  if (width < 0.12 || height < 0.08) return;
  final ru = rail / width, rv = rail / height;
  const near = 0.004;
  // The frame, and its skirt back to the glass.
  final outer = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)];
  final inner = [(ru, rv), (1 - ru, rv), (1 - ru, 1 - rv), (ru, 1 - rv)];
  final middle = p(0.5, 0.5, 0);
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    final a = outer[i], b = outer[j], c = inner[j], d = inner[i];
    f.face(
      [
        p(a.$1, a.$2, far),
        p(b.$1, b.$2, far),
        p(c.$1, c.$2, far),
        p(d.$1, d.$2, far),
      ],
      cover,
      toward: n,
    );
    final edge = (p(a.$1, a.$2, 0) + p(b.$1, b.$2, 0)) / 2.0;
    f.face(
      [
        p(a.$1, a.$2, near),
        p(b.$1, b.$2, near),
        p(b.$1, b.$2, far),
        p(a.$1, a.$2, far),
      ],
      cover,
      toward: edge - middle,
    );
  }
  // The bars.
  final cols = math.max(1, ((width - 2 * rail) / pitch).round() - 1);
  final rows = math.max(1, ((height - 2 * rail) / pitch).round() - 1);
  final bu = bar / width / 2, bv = bar / height / 2;
  final us = [
    for (var i = 1; i <= cols; i++) ru + (1 - 2 * ru) * i / (cols + 1),
  ];
  for (final u in us) {
    f.face(
      [
        p(u - bu, rv, far),
        p(u + bu, rv, far),
        p(u + bu, 1 - rv, far),
        p(u - bu, 1 - rv, far),
      ],
      cover,
      toward: n,
    );
  }
  final stops = [
    ru,
    for (final u in us) ...[u - bu, u + bu],
    1 - ru,
  ];
  for (var k = 1; k <= rows; k++) {
    final v = rv + (1 - 2 * rv) * k / (rows + 1);
    for (var i = 0; i + 1 < stops.length; i += 2) {
      f.face(
        [
          p(stops[i], v - bv, far),
          p(stops[i + 1], v - bv, far),
          p(stops[i + 1], v + bv, far),
          p(stops[i], v + bv, far),
        ],
        cover,
        toward: n,
      );
    }
  }
}
