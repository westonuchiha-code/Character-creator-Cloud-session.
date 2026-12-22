/// Flat-shaded solids for vehicles: every face its own facet, the
/// characters' baked light in its vertex colours (lamps at full light).
/// Every solid here is closed and wound outwards; the builders never let
/// two of them cut through each other (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show facetShade;
import 'package:engine3d/engine3d.dart';

/// The gap left between a part and the surface it sits on (more than the
/// sort slack; docs/MODEL_RULES.md, rule 2).
const flushGap = 0.003;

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

  /// The middle texel (a plain colour swatch).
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

  /// Applied to every point added (a part built upright, then tilted).
  Vector3 Function(Vector3 p)? transform;

  /// How a face given no map is mapped, by the way it faces (the body's
  /// paint).
  UvMap Function(Vector3 normal)? byNormal;

  int get triangleCount => _i.length ~/ 3;
  bool get isEmpty => _i.isEmpty;

  /// The points added so far (for bounds and checks).
  Iterable<Vector3> get points sync* {
    for (var i = 0; i < _p.length; i += 3) {
      yield Vector3(_p[i], _p[i + 1], _p[i + 2]);
    }
  }

  /// A flat face through [p] facing away from [inside]; [lamp]: drawn at
  /// full light (a lit lamp).
  void face(
    List<Vector3> p,
    UvMap? uv, {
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
    if (n.length < 1e-10) return;
    n.normalize();
    mid.scale(1 / pts.length);
    final map = uv ?? byNormal!(n.dot(mid - ins) < 0 ? -n : n);
    final uvs = [for (final q in p) map(q)];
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

  /// A box from [a] to [b]; [skip]: faces left out (hidden ones), by
  /// name: '-x', '+x', '-y', '+y', '-z', '+z'.
  void box(
    Vector3 a,
    Vector3 b,
    UvMap? uv, {
    Set<String> skip = const {},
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
    final c = (lo + hi) / 2;
    Vector3 v(int x, int y, int z) => Vector3(
      x == 0 ? lo.x : hi.x,
      y == 0 ? lo.y : hi.y,
      z == 0 ? lo.z : hi.z,
    );
    void f(String id, List<Vector3> p) {
      if (!skip.contains(id)) face(p, uv, inside: c, lamp: lamp);
    }

    f('+z', [v(0, 1, 1), v(1, 1, 1), v(1, 0, 1), v(0, 0, 1)]);
    f('-z', [v(1, 1, 0), v(0, 1, 0), v(0, 0, 0), v(1, 0, 0)]);
    f('+x', [v(1, 1, 1), v(1, 1, 0), v(1, 0, 0), v(1, 0, 1)]);
    f('-x', [v(0, 1, 0), v(0, 1, 1), v(0, 0, 1), v(0, 0, 0)]);
    f('-y', [v(0, 0, 1), v(1, 0, 1), v(1, 0, 0), v(0, 0, 0)]);
    f('+y', [v(0, 1, 0), v(1, 1, 0), v(1, 1, 1), v(0, 1, 1)]);
  }

  /// A solid through [rings] (each a convex loop, all with the same
  /// number of points, in order), closed at both ends unless [open].
  /// [cap] maps the end faces (else [uv]).
  void loft(
    List<List<Vector3>> rings,
    UvMap? uv, {
    UvMap? cap,
    bool open = false,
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
        // (A point shared by both rings makes a triangle.)
        final pts = <Vector3>[];
        for (final p in q) {
          if (pts.isEmpty || (pts.last - p).length > 1e-7) pts.add(p);
        }
        if ((pts.first - pts.last).length < 1e-7) pts.removeLast();
        if (pts.length >= 3) face(pts, uv, inside: inside, lamp: lamp);
      }
    }
    if (open) return;
    face(rings.first, cap ?? uv, inside: mids[1], lamp: lamp);
    face(rings.last, cap ?? uv, inside: mids[mids.length - 2], lamp: lamp);
  }

  /// A closed tube round a loop: [rings] round [path] (the tube's middle
  /// line), the last joined to the first.
  void tubeLoop(List<List<Vector3>> rings, List<Vector3> path, UvMap? uv) {
    for (var i = 0; i < rings.length; i++) {
      final j = (i + 1) % rings.length;
      final a = rings[i], b = rings[j];
      final inside = (path[i] + path[j]) / 2;
      for (var k = 0; k < a.length; k++) {
        final k1 = (k + 1) % a.length;
        face([a[k], a[k1], b[k1], b[k]], uv, inside: inside);
      }
    }
  }

  /// A cylinder along Z (a wheel, a light lens) from [z0] to [z1] round
  /// ([x], [y]): [sides] faces round, [band] mapping the round side and
  /// [cap] both ends.
  void cylinderZ(
    double x,
    double y,
    double r,
    double z0,
    double z1,
    UvMap band, {
    UvMap? cap,
    int sides = 12,
    bool lamp = false,
  }) => loft(
    [
      for (final z in [z0, z1])
        [
          for (var i = 0; i < sides; i++)
            Vector3(
              x + r * math.cos((i + 0.5) / sides * 2 * math.pi),
              y + r * math.sin((i + 0.5) / sides * 2 * math.pi),
              z,
            ),
        ],
    ],
    band,
    cap: cap,
    lamp: lamp,
  );

  /// A cylinder along X from [x0] to [x1] round ([y], [z]).
  void cylinderX(
    double y,
    double z,
    double r,
    double x0,
    double x1,
    UvMap uv, {
    int sides = 8,
    bool lamp = false,
  }) => loft(
    [
      for (final x in [x0, x1])
        [
          for (var i = 0; i < sides; i++)
            Vector3(
              x,
              y + r * math.cos((i + 0.5) / sides * 2 * math.pi),
              z + r * math.sin((i + 0.5) / sides * 2 * math.pi),
            ),
        ],
    ],
    uv,
    lamp: lamp,
  );

  /// A cylinder along Y from [y0] to [y1] round ([x], [z]).
  void cylinderY(
    double x,
    double z,
    double r,
    double y0,
    double y1,
    UvMap uv, {
    int sides = 8,
  }) => loft([
    for (final y in [y0, y1])
      [
        for (var i = 0; i < sides; i++)
          Vector3(
            x + r * math.cos((i + 0.5) / sides * 2 * math.pi),
            y,
            z + r * math.sin((i + 0.5) / sides * 2 * math.pi),
          ),
      ],
  ], uv);

  /// A straight bar of square section [t] from [a] to [b] (a strut, a
  /// steering column).
  void bar(Vector3 a, Vector3 b, double t, UvMap? uv) {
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
    loft([ring(a), ring(b)], uv);
  }

  Mesh build() => Mesh(
    positions: Float32List.fromList(_p),
    normals: Float32List.fromList(_n),
    uvs: Float32List.fromList(_uv),
    indices: Uint32List.fromList(_i),
    colors: Uint32List.fromList(_c),
  );
}

/// Bakes the light into [mesh]'s colours again, for a piece turned by
/// [turn] since it was built (a rolling wheel keeps its light side up).
void rebake(Mesh mesh, Quaternion turn) {
  final colors = mesh.colors;
  if (colors == null) return;
  final n = mesh.normals;
  for (var v = 0; v < colors.length; v++) {
    final w = turn.rotated(Vector3(n[v * 3], n[v * 3 + 1], n[v * 3 + 2]));
    final s = (facetShade(w).clamp(0.0, 1.0) * 255).round();
    colors[v] = 0xFF000000 | (s << 16) | (s << 8) | s;
  }
}
