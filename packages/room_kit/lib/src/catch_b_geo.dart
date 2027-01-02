/// Shapes for the catching things of batch B (catch_batch_b.dart):
/// faceted stacks round the upright axis ([bLoft], [bRectLoft]), rods,
/// wire hoops, and the short names their moves are written with.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart';
import 'catalogue.dart';
import 'catch_things.dart';

/// A ring of a stack: its height and its outline (x, z), every ring of a
/// stack with as many points, the same way round.
typedef BRing = (double, List<AgP>);

/// A regular [n]-sided outline of radius [r] (to its corners), its first
/// corner at [a0] radians, stretched [sx] by [sz], about ([cx], [cz]).
List<AgP> bPoly(
  int n,
  double r, {
  double a0 = 0,
  double sx = 1,
  double sz = 1,
  double cx = 0,
  double cz = 0,
}) => [
  for (var i = 0; i < n; i++)
    (
      cx + r * sx * math.cos(a0 + 2 * math.pi * i / n),
      cz + r * sz * math.sin(a0 + 2 * math.pi * i / n),
    ),
];

/// A [w] by [d] rectangle about ([cx], [cz]).
List<AgP> bRect(double w, double d, {double cx = 0, double cz = 0}) => [
  (cx + w / 2, cz + d / 2),
  (cx - w / 2, cz + d / 2),
  (cx - w / 2, cz - d / 2),
  (cx + w / 2, cz - d / 2),
];

double _mean(List<AgP> o, AgP c) {
  var s = 0.0;
  for (final p in o) {
    s += math.sqrt(
      (p.$1 - c.$1) * (p.$1 - c.$1) + (p.$2 - c.$2) * (p.$2 - c.$2),
    );
  }
  return s / o.length;
}

/// Rings joined into a skin, bottom to top as its outside goes (a ring
/// after a higher one is an inside wall going down). Capped below and
/// above unless told not to.
AgGeo bStack(
  List<BRing> rings, {
  bool capBottom = true,
  bool capTop = true,
  double rep = 0.05,
}) {
  final g = AgGeo();
  Vector3 v(AgP p, double y) => Vector3(p.$1, y, p.$2);
  for (var j = 0; j + 1 < rings.length; j++) {
    final (y0, o0) = rings[j];
    final (y1, o1) = rings[j + 1];
    final c0 = agCentre(o0), c1 = agCentre(o1);
    final dy = y1 - y0, dr = _mean(o1, c1) - _mean(o0, c0);
    final n = o0.length;
    var s = 0.0;
    for (var i = 0; i < n; i++) {
      final a = o0[i], b = o0[(i + 1) % n];
      final c = o1[(i + 1) % n], d = o1[i];
      final mx = (a.$1 + b.$1 + c.$1 + d.$1) / 4 - (c0.$1 + c1.$1) / 2;
      final mz = (a.$2 + b.$2 + c.$2 + d.$2) / 4 - (c0.$2 + c1.$2) / 2;
      final ml = math.max(1e-9, math.sqrt(mx * mx + mz * mz));
      final out = Vector3(mx / ml * dy, -dr, mz / ml * dy);
      final l = math.sqrt(
        (b.$1 - a.$1) * (b.$1 - a.$1) + (b.$2 - a.$2) * (b.$2 - a.$2),
      );
      g.quad(
        v(a, y0),
        v(b, y0),
        v(c, y1),
        v(d, y1),
        (s / rep, -y0 / rep),
        ((s + l) / rep, -y0 / rep),
        ((s + l) / rep, -y1 / rep),
        (s / rep, -y1 / rep),
        out,
      );
      s += l;
    }
  }
  void cap(BRing r, Vector3 out) {
    final (y, o) = r;
    final c = agCentre(o);
    AgP uv(AgP p) => (p.$1 / rep, p.$2 / rep);
    for (var i = 0; i < o.length; i++) {
      final a = o[i], b = o[(i + 1) % o.length];
      g.tri(v(c, y), v(a, y), v(b, y), uv(c), uv(a), uv(b), out);
    }
  }

  if (capBottom) cap(rings.first, Vector3(0, -1, 0));
  if (capTop) cap(rings.last, Vector3(0, 1, 0));
  return g;
}

/// A faceted stack round the upright axis: [profile] of (height, radius)
/// points, [n] sides.
AgGeo bLoft(
  List<AgP> profile, {
  int n = 8,
  double? a0,
  double sx = 1,
  double sz = 1,
  bool capBottom = true,
  bool capTop = true,
}) => bStack(
  [
    for (final (y, r) in profile)
      (y, bPoly(n, r, a0: a0 ?? math.pi / n, sx: sx, sz: sz)),
  ],
  capBottom: capBottom,
  capTop: capTop,
);

/// A stack of rectangles: (height, width, depth) from the bottom up.
AgGeo bRectLoft(
  List<(double, double, double)> steps, {
  bool capBottom = true,
  bool capTop = true,
}) => bStack(
  [for (final (y, w, d) in steps) (y, bRect(w, d))],
  capBottom: capBottom,
  capTop: capTop,
);

/// A rod from [a] to [b], [r] thick.
AgGeo bRod(Vector3 a, Vector3 b, double r, {int sides = 4}) =>
    agTube([a, b], r, sides: sides);

/// A wire through [path].
AgGeo bWire(List<Vector3> path, double r, {int sides = 4}) =>
    agTube(path, r, sides: sides);

/// A closed hoop through [path] (its last point joins its first).
AgGeo bHoop(List<Vector3> path, double r, {int sides = 4}) {
  final g = AgGeo();
  final n = path.length;
  final c = path.reduce((a, b) => a + b) / n.toDouble();
  final normal = Vector3.zero();
  for (var i = 0; i < n; i++) {
    normal.add((path[i] - c).cross(path[(i + 1) % n] - c));
  }
  normal.normalize();
  final rings = [
    for (var i = 0; i < n; i++)
      () {
        final away = (path[i] - c)..normalize();
        return [
          for (var k = 0; k < sides; k++)
            () {
              final a = 2 * math.pi * (k + 0.5) / sides;
              return path[i] +
                  away * (r * math.cos(a)) +
                  normal * (r * math.sin(a));
            }(),
        ];
      }(),
  ];
  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n;
    final mid = (path[i] + path[j]) * 0.5;
    for (var k = 0; k < sides; k++) {
      final a = rings[i][k], b = rings[i][(k + 1) % sides];
      final cc = rings[j][(k + 1) % sides], d = rings[j][k];
      g.quad(
        a,
        b,
        cc,
        d,
        (0, 0),
        (1, 0),
        (1, 1),
        (0, 1),
        (a + b + cc + d) * 0.25 - mid,
      );
    }
  }
  return g;
}

/// A flat hoop of [n] corners and radius [r] about [c], lying level
/// ([upright] false) or standing in the plane facing +z.
List<Vector3> bCircle(
  Vector3 c,
  double r, {
  int n = 8,
  bool upright = false,
  double sx = 1,
  double sz = 1,
}) => [
  for (var i = 0; i < n; i++)
    () {
      final a = 2 * math.pi * (i + 0.5) / n;
      return upright
          ? c + Vector3(r * sx * math.cos(a), r * sz * math.sin(a), 0)
          : c + Vector3(r * sx * math.cos(a), 0, r * sz * math.sin(a));
    }(),
];

/// [g] into [k]: coloured [c], of photo tile [tex], in [group]; [clear]:
/// see-through in its own look (glass), [inside]: only in a clear
/// colourway. Moved by [m].
void bPut(
  ShapeKit k,
  AgGeo g,
  int c, {
  String group = 'body',
  String? tex,
  bool clear = false,
  bool inside = false,
  Matrix4? m,
}) {
  final mesh = g.build(m ?? Matrix4.identity());
  if (clear) {
    if (group == 'body') {
      k.mesh(mesh, c, group: 'clear');
    } else {
      k.parts.add(ShapePart(group, mesh, c, Matrix4.identity(), clear: true));
    }
    return;
  }
  k.mesh(
    mesh,
    c,
    group: group,
    tex: tex,
    map: tex == null ? null : const TexMap.mesh(),
    inside: inside,
  );
}

/// A key of a move, written short.
CatchKey bK(
  double t, {
  double? o,
  List<double>? at,
  List<double>? turn,
  bool e = false,
}) => CatchKey(t, open: o, at: at, turn: turn, ease: e);
