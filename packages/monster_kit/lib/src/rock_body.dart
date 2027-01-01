/// Bodies made out of stones: chunks with flat broken faces and hard edges,
/// cut from a solid by planes. A big part is broken into stones that fit
/// each other ([Rubble.broken]); a limb is a stone a bone ([Rubble.chunk],
/// [Rubble.shard]). Every stone goes whole with its joint.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show TexRect;
import 'package:engine3d/engine3d.dart';

import 'mesher.dart';
import 'rock.dart';

/// The pictures of a stone body, in texels of a page twice the monster's.
abstract final class StoneTex {
  /// Weathered outside, a fresh break, and the dark between two stones.
  static const face = TexRect(128, 0, 128, 128);
  static const broken = TexRect(0, 128, 128, 128);
  static const inner = TexRect(128, 128, 128, 128);
}

/// A flat cut: what is past [d] along [n] is gone. [inner]: it lies against
/// another stone.
class Cut {
  Cut(this.n, this.d, {this.inner = false});
  final Vector3 n;
  final double d;
  final bool inner;
}

/// A stone: its faces, each round its edge, and the cut that made it.
class Stone {
  Stone(this.faces, this.cuts);
  final List<(List<Vector3>, Cut)> faces;
  final List<Cut> cuts;

  /// Where a line from [p] along [way] leaves it (null: it misses it).
  double? leaves(Vector3 p, Vector3 way) {
    var from = double.negativeInfinity, to = double.infinity;
    for (final c in cuts) {
      final v = c.n.dot(way), gap = c.d - c.n.dot(p);
      if (v.abs() < 1e-9) {
        if (gap < 0) return null;
      } else if (v > 0) {
        to = math.min(to, gap / v);
      } else {
        from = math.max(from, gap / v);
      }
    }
    return to < from ? null : to;
  }
}

/// The stone left of a block [size] about [at] when all of [cuts] are made.
Stone? cutStone(Vector3 at, double size, List<Cut> cuts) {
  final axes = [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)];
  var faces = <(List<Vector3>, Cut)>[
    for (var i = 0; i < 3; i++)
      for (final w in const [1.0, -1.0])
        () {
          final a = axes[i] * (w * size);
          final b = axes[(i + 1) % 3] * size, c = axes[(i + 2) % 3] * size;
          return (
            [at + a - b - c, at + a + b - c, at + a + b + c, at + a - b + c],
            Cut(axes[i] * w, (at + a).dot(axes[i] * w)),
          );
        }(),
  ];
  final eps = size * 1e-7;
  for (final cut in cuts) {
    final left = <(List<Vector3>, Cut)>[], rim = <Vector3>[];
    var any = false;
    for (final (f, c) in faces) {
      final out = <Vector3>[];
      for (var i = 0; i < f.length; i++) {
        final p = f[i], q = f[(i + 1) % f.length];
        final a = cut.n.dot(p) - cut.d, b = cut.n.dot(q) - cut.d;
        if (a <= eps) out.add(p);
        if (a > eps) any = true;
        if ((a <= eps) != (b <= eps)) {
          final x = p + (q - p) * (a / (a - b));
          out.add(x);
          rim.add(x);
        }
      }
      if (out.length > 2) left.add((out, c));
    }
    if (!any) continue;
    if (left.isEmpty) return null;
    final ends = <Vector3>[];
    for (final p in rim) {
      if (!ends.any((e) => (e - p).length < size * 1e-5)) ends.add(p);
    }
    if (ends.length > 2) {
      final mid = ends.reduce((a, b) => a + b) / ends.length.toDouble();
      final x = (ends.first - mid).normalized(), y = cut.n.cross(x);
      double turn(Vector3 p) => math.atan2((p - mid).dot(y), (p - mid).dot(x));
      ends.sort((a, b) => turn(a).compareTo(turn(b)));
      left.add((ends, cut));
    }
    faces = left;
  }
  return Stone(faces, cuts);
}

/// Cuts stones out of a monster's own measurements.
class Rubble {
  Rubble(this.seed, {this.plain = 0});
  final int seed;

  /// How many cuts fewer each stone gets.
  final int plain;
  late final _r = math.Random(seed);
  double _rnd(double a, double b) => a + (b - a) * _r.nextDouble();

  /// [n] ways spread over a ball, none of them even.
  List<Vector3> _ways(int n, double rough) {
    final spin = _rnd(0, 6.28);
    return [
      for (var i = 0; i < n; i++)
        () {
          final y = 1 - 2 * (i + 0.5) / n, r = math.sqrt(1 - y * y);
          final a = spin + i * 2.39996;
          return (Vector3(r * math.cos(a), y, r * math.sin(a)) +
                  Vector3(
                    _rnd(-rough, rough),
                    _rnd(-rough, rough),
                    _rnd(-rough, rough),
                  ))
              .normalized();
        }(),
    ];
  }

  /// One stone about [at], [x], [y] and [z] from its middle to its sides.
  Stone chunk(
    Vector3 at,
    Vector3 x,
    Vector3 y,
    Vector3 z, {
    int cuts = 11,
    double rough = 0.3,
  }) {
    final lx = x.length2, ly = y.length2, lz = z.length2;
    return cutStone(at, math.sqrt(lx + ly + lz) * 1.6, [
      for (final w in _ways(math.max(6, cuts - plain), rough))
        () {
          final n = x * (w.x / lx) + y * (w.y / ly) + z * (w.z / lz);
          final k = n.length;
          n.scale(1 / k);
          return Cut(n, n.dot(at) + _rnd(0.84, 1.04) / k);
        }(),
    ])!;
  }

  /// One stone for the bone from [a] to [b], [r] thick, reaching [past] (of
  /// its thickness) over both its ends; [flat]: how deep it is along [up]
  /// for its width.
  Stone bone(
    Vector3 a,
    Vector3 b,
    double r, {
    double past = 0.5,
    double flat = 1,
    Vector3? up,
    int cuts = 11,
    double rough = 0.26,
  }) {
    final (d, s, o) = _frame(a, b, up);
    return chunk(
      (a + b) / 2,
      s * (r * _rnd(1.0, 1.16)),
      o * (r * flat * _rnd(1.0, 1.16)),
      d * ((b - a).length / 2 + r * past),
      cuts: cuts,
      rough: rough,
    );
  }

  (Vector3, Vector3, Vector3) _frame(Vector3 a, Vector3 b, Vector3? up) {
    final d = (b - a).normalized();
    var s = (up ?? Vector3(0, 1, 0)).cross(d);
    if (s.length < 0.05) s = Vector3(1, 0, 0) - d * d.x;
    s.normalize();
    return (d, s, d.cross(s));
  }

  /// A splinter [r] thick at [a], split to a point at [b].
  Stone shard(
    Vector3 a,
    Vector3 b,
    double r, {
    double back = 0.5,
    int sides = 5,
    double wide = 1,
    Vector3? up,
  }) {
    final (d, s, o) = _frame(a, b, up);
    final turn = _rnd(0, 6.28), long = (b - a).length;
    final cuts = <Cut>[
      for (var i = 0; i < sides; i++)
        () {
          final t = turn + 2 * math.pi * (i + _rnd(-0.2, 0.2)) / sides;
          final way = s * (math.cos(t) * wide) + o * math.sin(t);
          final k = r * _rnd(0.78, 1.08);
          // (Through the point, and [k] out at its foot.)
          final n = (way.normalized() + d * (k * way.length / long))
            ..normalize();
          return Cut(n, n.dot(b));
        }(),
      Cut(-d, -d.dot(a) + r * back),
      () {
        final n = (-d + s * _rnd(-0.9, 0.9) + o * _rnd(-0.9, 0.9)).normalized();
        return Cut(n, n.dot(a) + r * (back + 0.3));
      }(),
    ];
    return cutStone((a + b) / 2, long + r * 3, cuts)!;
  }

  /// The solid inside [hull] broken into a stone about each of [sites], all
  /// of them fitting; each breaks its own way outside, and stands out more or
  /// less of [deep].
  List<Stone> broken(
    List<Cut> hull,
    List<Vector3> sites,
    Vector3 middle,
    double size,
    double deep,
  ) {
    final out = <Stone>[];
    for (final (i, p) in sites.indexed) {
      final proud = _rnd(-0.35, 1) * deep;
      final away = (p - middle)
        ..y *= 1.4
        ..normalize();
      final cuts = <Cut>[
        for (final (j, q) in sites.indexed)
          if (i != j)
            () {
              // (A little over the middle, so no crack goes right through;
              // the crack not square to the two, the same for both.)
              final n = (q - p).normalized();
              final tilt = Vector3(
                math.sin(7.0 * (i + j) + 1),
                math.sin(5.0 * (i + j) + 2),
                math.sin(3.0 * (i + j) + 3),
              );
              final m = (n + tilt * (j > i ? 0.16 : -0.16)).normalized();
              return Cut(m, m.dot((p + q) / 2) + deep * 0.12, inner: true);
            }(),
        for (final c in hull)
          Cut(c.n, c.d + proud * math.max(0.0, c.n.dot(away))),
        // (Corners knocked off it, outside.)
        for (var k = plain ~/ 2; k < 3; k++)
          () {
            final n =
                (away +
                        Vector3(
                          _rnd(-0.85, 0.85),
                          _rnd(-0.6, 0.6),
                          _rnd(-0.85, 0.85),
                        ))
                    .normalized();
            var far = double.infinity;
            for (final c in hull) {
              final v = c.n.dot(n);
              if (v > 1e-6) far = math.min(far, (c.d - c.n.dot(p)) / v);
            }
            return Cut(n, n.dot(p) + far * _rnd(0.82, 1.0) + proud);
          }(),
      ];
      final s = cutStone(middle, size, cuts);
      if (s != null) out.add(s);
    }
    return out;
  }

  /// [s] on [m]: every face flat, a piece of the photo on it, as big on a
  /// pebble as the page's texels allow.
  /// [worn]: how much light gets to a place on it (where it meets another
  /// stone, little).
  void lay(
    Mesher m,
    Stone s, {
    double unit = 0.3,
    double Function(Vector3 p)? worn,
  }) {
    // (Each its own shade of the same rock.)
    final tone = _rnd(0.84, 1.0);
    // (Where it lies against another: the corners of those faces.)
    final touching = [
      for (final (f, c) in s.faces)
        if (c.inner) ...f,
    ];
    final inside = Vector3.zero();
    var n = 0, big = 0.0;
    for (final (f, _) in s.faces) {
      for (final p in f) {
        inside.add(p);
        n++;
      }
    }
    inside.scale(1 / n);
    for (final (f, _) in s.faces) {
      for (final p in f) {
        big = math.max(big, (p - inside).length);
      }
    }
    // (Texels a metre: small stones have finer grain, not none.)
    final k = 92 / (unit * math.pow(2 * big / unit, 0.55));
    for (final (f, c) in s.faces) {
      var x = Vector3(0, 1, 0).cross(c.n);
      if (x.length < 0.15) x = Vector3(1, 0, 0) - c.n * c.n.x;
      x.normalize();
      final y = c.n.cross(x);
      var x0 = double.infinity, y0 = double.infinity;
      var x1 = -double.infinity, y1 = -double.infinity;
      for (final p in f) {
        final a = p.dot(x), b = p.dot(y);
        x0 = math.min(x0, a);
        x1 = math.max(x1, a);
        y0 = math.min(y0, b);
        y1 = math.max(y1, b);
      }
      final g = math.min(k, 126 / math.max(1e-9, math.max(x1 - x0, y1 - y0)));
      final ox = _rnd(1, 127 - (x1 - x0) * g),
          oy = _rnd(1, 127 - (y1 - y0) * g);
      final t = c.inner
          ? StoneTex.inner
          : _r.nextDouble() < 0.36
          ? StoneTex.broken
          : StoneTex.face;
      m.face(
        f,
        [
          for (final p in f)
            (
              t.x + (ox + (p.dot(x) - x0) * g).clamp(0.5, 127.5),
              t.y + (oy + (y1 - p.dot(y)) * g).clamp(0.5, 127.5),
            ),
        ],
        inside: inside,
        light: [
          for (final p in f)
            tone *
                _sun(c.n) *
                (c.inner || touching.any((q) => (q - p).length < big * 1e-3)
                    ? 0.5
                    : 1) *
                (worn?.call(p) ?? 1),
        ],
      );
    }
  }

  /// Hard light from above and in front: a stone's faces tell apart.
  static double _sun(Vector3 n) =>
      0.64 + 0.36 * n.dot(Vector3(-0.3, 0.78, 0.55)).clamp(-0.9, 1.0);
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Cuts that hold all of [pts], one for each of [ways].
List<Cut> hullOf(Iterable<Vector3> pts, Iterable<Vector3> ways) => [
  for (final w in ways)
    Cut(w, pts.fold(-double.infinity, (d, p) => math.max(d, p.dot(w)))),
];

/// The page of a stone body: [px] ([size] square) in its corner, stone of
/// [stone]'s colour in the rest, from our own photo tiles.
Uint32List paintStoneBody(Uint32List px, int size, int scale, int stone) {
  final out = widenPage(px, size);
  int mix(int a, int b, double t) {
    int c(int s) =>
        (((a >> s) & 255) * (1 - t) + ((b >> s) & 255) * t).round() << s;
    return 0xFF000000 | c(16) | c(8) | c(0);
  }

  int lift(int c, double k) => k < 0
      ? mix(c, 0xFF000000, (-k).clamp(0.0, 1.0))
      : mix(c, 0xFFFFFFFF, k.clamp(0.0, 1.0));
  void fill(TexRect r, int Function(double x, double y) f) {
    final w = (r.w * scale).round();
    for (var j = 0; j < w; j++) {
      for (var i = 0; i < w; i++) {
        out[((r.y * scale).round() + j) * size * 2 +
            (r.x * scale).round() +
            i] = f(
          i / scale,
          j / scale,
        );
      }
    }
  }

  // (A hairline crack where a slow grain crosses nothing.)
  double crack(double x, double y) {
    final v = rockGrain('caveRock', x * 0.33 + 9, y * 0.33 + 4);
    return 1 - _smooth(0.015, 0.07, v.abs());
  }

  fill(StoneTex.face, (x, y) {
    var c = lift(
      stone,
      0.3 * rockGrain('caveRock', x * 0.8, y * 0.8) +
          0.14 * rockGrain('rock', x * 0.5, y * 0.5) +
          0.36 * rockGrain('asphalt', x * 1.5, y * 1.5),
    );
    final stain = rockGrain('caveDirt', x * 0.3, y * 0.3);
    c = mix(c, 0xFF5E4028, 0.3 * _smooth(0.1, 0.6, stain));
    c = mix(c, 0xFF8C8A66, 0.22 * _smooth(0.15, 0.6, -stain));
    return mix(c, 0xFF0C0A09, 0.14 * crack(x, y));
  });
  fill(StoneTex.broken, (x, y) {
    final c = lift(
      mix(stone, 0xFFB8AFA0, 0.3),
      0.26 * rockGrain('rock', x * 0.8, y * 0.8) +
          0.24 * rockGrain('shingle', x * 0.5, y * 0.5) +
          0.14 * rockGrain('asphalt', x, y),
    );
    return mix(c, 0xFF14100E, 0.1 * crack(x + 40, y));
  });
  fill(
    StoneTex.inner,
    (x, y) => lift(
      mix(stone, 0xFF0E0C0B, 0.7),
      0.5 * rockGrain('caveRock', x, y) + 0.2 * rockGrain('caveDirt', x, y),
    ),
  );
  return out;
}
