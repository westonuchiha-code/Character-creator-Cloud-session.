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

  /// How far [p] is outside it (less than nothing: inside).
  double out(Vector3 p) => faces.fold(
    double.negativeInfinity,
    (d, f) => math.max(d, f.$2.n.dot(p) - f.$2.d),
  );

  /// Whether [p] is in it or on it ([out] is nothing or less).
  bool holds(Vector3 p) {
    final x = p.x, y = p.y, z = p.z;
    for (final (_, c) in faces) {
      final n = c.n;
      if (n.z * z + n.y * y + n.x * x - c.d > 0) return false;
    }
    return true;
  }

  /// It, carried by [m] (a turn and a shift).
  Stone moved(Matrix4 m) {
    final shift = m.getTranslation();
    final to = <Cut, Cut>{};
    Cut turn(Cut c) => to[c] ??= () {
      final n = m.transformed3(c.n) - shift;
      return Cut(n, c.d + n.dot(shift), inner: c.inner);
    }();
    return Stone([
      for (final (f, c) in faces)
        ([for (final p in f) m.transformed3(p)], turn(c)),
    ], const []);
  }

  /// Its corners.
  Iterable<Vector3> get corners => faces.expand((f) => f.$1);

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

/// The places over a stone's faces, joined up as its surface is.
class StoneSkin {
  StoneSkin(Stone s, {int deep = 2}) {
    final at = <(int, int, int), int>{};
    int id(Vector3 p) => at.putIfAbsent(
      ((p.x * 2e5).round(), (p.y * 2e5).round(), (p.z * 2e5).round()),
      () {
        places.add(p);
        next.add({});
        area.add(0);
        return places.length - 1;
      },
    );
    void tri(Vector3 a, Vector3 b, Vector3 c, int deep) {
      if (deep > 0) {
        final x = (a + b) / 2, y = (b + c) / 2, z = (c + a) / 2;
        tri(a, x, z, deep - 1);
        tri(x, b, y, deep - 1);
        tri(z, y, c, deep - 1);
        tri(x, y, z, deep - 1);
        return;
      }
      final i = id(a), j = id(b), k = id(c);
      next[i].addAll([j, k]);
      next[j].addAll([i, k]);
      next[k].addAll([i, j]);
      final part = (b - a).cross(c - a).length / 6;
      for (final q in [i, j, k]) {
        area[q] += part;
      }
    }

    for (final (f, _) in s.faces) {
      for (var k = 1; k + 1 < f.length; k++) {
        tri(f[0], f[k], f[k + 1], deep);
      }
    }
    for (final (i, n) in next.indexed) {
      n.remove(i);
    }
    all = area.fold(0, (a, b) => a + b);
  }
  final places = <Vector3>[];
  final next = <Set<int>>[];

  /// How much of the surface each place stands for, and all of it.
  final area = <double>[];
  late final double all;

  /// The bits of it that show, the biggest first, where [out] says how far
  /// each place is outside everything else: (how much, its places).
  List<(double, List<int>)> bits(List<double> out) {
    final seen = List.filled(places.length, false);
    final found = <(double, List<int>)>[];
    for (var i = 0; i < places.length; i++) {
      if (seen[i] || out[i] <= 0) continue;
      final bit = [i];
      seen[i] = true;
      var size = 0.0;
      for (var k = 0; k < bit.length; k++) {
        size += area[bit[k]];
        for (final q in next[bit[k]]) {
          if (!seen[q] && out[q] > 0) {
            seen[q] = true;
            bit.add(q);
          }
        }
      }
      found.add((size, bit));
    }
    return found..sort((a, b) => b.$1.compareTo(a.$1));
  }
}

/// [stones] that lie in one another and in what goes round them, with no
/// corner of one that comes out again through its neighbour: each is broken
/// off down inside it. [around]: the other stones near them (in the same
/// space), and how they are carried, at every moment that counts. A stone that shows on two sides
/// ([side] of all its surface) keeps both, if [both].
List<Stone> trimmed(
  List<Stone> stones, {
  List<List<(Matrix4, List<Stone>)>> around = const [],
  double side = 0.08,
  bool both = true,
}) {
  final out = [...stones];
  final middles = <Stone, (Vector3, double)>{};
  (Vector3, double) ball(Stone s) => middles[s] ??= () {
    final c = s.corners.toList();
    final m = c.reduce((a, b) => a + b) / c.length.toDouble();
    return (m, c.fold(0.0, (r, p) => math.max(r, (p - m).length)));
  }();
  bool near(Stone a, Stone b) {
    final (p, r) = ball(a);
    final (q, t) = ball(b);
    return (p - q).length < r + t;
  }

  // (What goes round them, where each moment carries it.)
  final carried = [
    for (final now in around)
      [
        for (final (m, l) in now)
          for (final o in l) o.moved(m),
      ],
  ];

  // (Twice over: what is broken off one may have hidden a bit of another.)
  final touched = {for (var i = 0; i < out.length; i++) i};
  for (var k = 0; k < out.length * 2; k++) {
    final i = k % out.length;
    if (k == out.length && touched.isEmpty) break;
    if (k >= out.length && !touched.any((j) => near(out[i], out[j]))) continue;
    if (k < out.length) touched.remove(i);
    for (var round = 0; round < 24; round++) {
      final me = out[i], skin = StoneSkin(me);
      // (1 where a place shows, 0 where one of [others] holds it.)
      List<double> past(List<Stone> others, List<double> from) => [
        for (final (k, p) in skin.places.indexed)
          from[k] > 0 && !others.any((o) => o.holds(p)) ? 1.0 : 0.0,
      ];
      final still = past([
        for (final o in out)
          if (!identical(o, me) && near(o, me)) o,
      ], List.filled(skin.places.length, 1.0));
      final cuts = <Cut>[];
      final (mid, reach) = ball(me);
      for (final now in [const <Stone>[], ...carried]) {
        final beside = [
          for (final o in now)
            if (near(o, me)) o,
        ];
        if (beside.isEmpty && now.isNotEmpty) continue;
        final bits = skin.bits(past(beside, still));
        for (final (size, bit) in bits.skip(1)) {
          if (both && size > side * skin.all) continue;
          // (Square to the way from the rest of it to this corner.)
          Vector3 middle(List<int> bit) =>
              bit.fold(Vector3.zero(), (s, k) => s + skin.places[k]) /
              bit.length.toDouble();
          final n = (middle(bit) - middle(bits.first.$2)).normalized();
          final d = bit.fold(
            double.infinity,
            (d, k) => math.min(d, n.dot(skin.places[k])),
          );
          cuts.add(Cut(n, d - 0.01 * math.sqrt(skin.all), inner: true));
        }
        if (cuts.isNotEmpty) break;
      }
      if (cuts.isEmpty) break;
      final made = cutStone(mid, reach * 2, [
        for (final (_, c) in me.faces) c,
        ...cuts,
      ]);
      if (made == null) break;
      out[i] = made;
      touched.add(i);
    }
  }
  return out;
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
  late math.Random _r = math.Random(seed);
  double _rnd(double a, double b) => a + (b - a) * _r.nextDouble();

  /// [n] ways spread over a ball, none of them even.
  List<Vector3> ways(int n, double rough) {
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
    List<Cut> more = const [],
  }) {
    final lx = x.length2, ly = y.length2, lz = z.length2;
    return cutStone(at, math.sqrt(lx + ly + lz) * 1.6, [
      ...more,
      for (final w in ways(math.max(6, cuts - plain), rough))
        () {
          final n = x * (w.x / lx) + y * (w.y / ly) + z * (w.z / lz);
          final k = n.length;
          n.scale(1 / k);
          return Cut(n, n.dot(at) + _rnd(0.84, 1.04) / k);
        }(),
    ])!;
  }

  /// The stone with a flat face square to each of [ways], that just holds
  /// every one of [balls] (its middle, how thick).
  Stone holding(List<(Vector3, double)> balls, List<Vector3> ways) {
    final mid =
        balls.fold(Vector3.zero(), (s, b) => s + b.$1) /
        balls.length.toDouble();
    final size = balls.fold(
      0.0,
      (s, b) => math.max(s, (b.$1 - mid).length + b.$2),
    );
    return cutStone(mid, size * 3, [
      for (final n in ways)
        Cut(
          n,
          balls.fold(
            double.negativeInfinity,
            (d, b) => math.max(d, n.dot(b.$1) + b.$2),
          ),
        ),
    ])!;
  }

  /// The stone a joint turns on: a worn lump at [at], nowhere thinner than
  /// [r].
  Stone knob(Vector3 at, double r, {int cuts = 10}) =>
      holding([(at, r)], ways(math.max(8, cuts - plain), 0.16));

  /// A long stone from [a] to [b], cut for the joints at its ends to turn:
  /// round [a] it is worn to a knob nowhere thinner than [ra] (whatever it
  /// turns in stays shut), [thick] in the middle, and its far end is broken
  /// back until every corner of it lies within [socket] of [b]: inside the
  /// knob of the stone that turns there, however that is turned. No corner
  /// can come out through it, and the two never part.
  Stone link(
    Vector3 a,
    double ra,
    double thick,
    Vector3 b,
    double socket, {
    double at = 0.45,
    double flat = 1,
    Vector3? up,
    int sides = 5,
  }) {
    final (d, s, o) = _frame(a, b, up);
    final turn = _rnd(0, 6.28);
    // (A ring of ways round it, leaning [lean] on toward [b].)
    List<Vector3> ring(int n, double lean, double from, double rough) => [
      for (var i = 0; i < n; i++)
        () {
          final t = from + 2 * math.pi * (i + _rnd(-0.16, 0.16)) / n;
          final l = lean + _rnd(-rough, rough);
          return (s * math.cos(t) + o * math.sin(t)) * math.cos(l) +
              d * math.sin(l);
        }(),
    ];
    final ends = plain > 1 ? 3 : 4;
    final ways = [
      (-d + s * _rnd(-0.2, 0.2) + o * _rnd(-0.2, 0.2)).normalized(),
      ...ring(ends, -0.82, turn + 0.5, 0.12),
      ...ring(math.max(plain > 5 ? 3 : 4, sides - plain ~/ 2), 0, turn, 0.1),
      ...ring(ends, 0.8, turn + 0.9, 0.1),
      d,
    ];
    final long = (b - a).length;
    final m = a + d * (long * (at + _rnd(-0.06, 0.06)));
    // (Uneven: a lump on one side of it.)
    final w = _rnd(0, 6.28);
    final off =
        (s * math.cos(w) + o * math.sin(w)) * (thick * _rnd(0.04, 0.14));
    final heart = [
      (m + off, thick * 0.94),
      if (flat != 1) (m - s * (thick * (1 - flat)), thick * flat),
      if (flat != 1) (m + s * (thick * (1 - flat)), thick * flat),
    ];
    if (flat != 1) heart.removeAt(0);
    for (var e = socket * 0.8; ; e *= 0.94) {
      final made = holding([
        (a, ra),
        ...heart,
        (b + d * (socket * 0.12), e),
      ], ways);
      final fits = made.corners.every(
        (c) =>
            (c - b).dot(d) < -socket * 0.35 || (c - b).length < socket * 0.95,
      );
      if (fits || e < socket * 0.2) return made;
    }
  }

  /// A long stone worn to a knob round [a], nowhere thinner than [r] there,
  /// running out to a point at [b].
  Stone fang(
    Vector3 a,
    Vector3 b,
    double r, {
    int sides = 5,
    double wide = 1,
    Vector3? up,
  }) {
    final (d, s, o) = _frame(a, b, up);
    if (plain > 4) sides = math.max(4, sides - 1);
    final belly = plain > 4 ? 3 : 4;
    final turn = _rnd(0, 6.28), long = (b - a).length;
    final balls = [
      (a, r),
      if (wide > 1) (a + s * (r * (wide - 1)), r),
      if (wide > 1) (a - s * (r * (wide - 1)), r),
      // (A little belly, so it is no cone.)
      (
        a + d * (long * 0.3) + o * (r * _rnd(-0.1, 0.25)),
        r * (1 - r / long) * _rnd(0.86, 0.94),
      ),
      (b, 0.0),
    ];
    final lean = math.asin((r / long).clamp(0.0, 0.9));
    Vector3 way(double t, double l) =>
        (s * math.cos(t) + o * math.sin(t)) * math.cos(l) + d * math.sin(l);
    return holding(balls, [
      for (var i = 0; i < sides; i++)
        way(
          turn + 2 * math.pi * (i + _rnd(-0.16, 0.16)) / sides,
          lean + _rnd(0.0, 0.05),
        ),
      for (var i = 0; i < belly; i++)
        way(
          turn + 0.6 + 2 * math.pi * (i + _rnd(-0.15, 0.15)) / belly,
          -0.82 + _rnd(-0.1, 0.1),
        ),
      (-d + s * _rnd(-0.2, 0.2) + o * _rnd(-0.2, 0.2)).normalized(),
    ]);
  }

  /// What [make] cuts for a foot [r] thick, made smaller until every corner
  /// of its foot is inside one of [on].
  Stone seated(
    List<Stone> on,
    double r,
    Stone Function(double r) make,
    bool Function(Vector3 c, double r) foot,
  ) {
    final now = _r.nextInt(1 << 30);
    for (var k = r; ; k *= 0.92) {
      _r = math.Random(now);
      final made = make(k);
      if (k < r * 0.3 ||
          made.corners.every(
            (c) => !foot(c, k) || on.any((o) => o.out(c) < -r * 0.02),
          )) {
        return made;
      }
    }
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
    double deep, {
    List<Cut> more = const [],
  }) {
    final out = <Stone>[];
    for (final (i, p) in sites.indexed) {
      final proud = _rnd(-0.35, 1) * deep;
      final away = (p - middle)
        ..y *= 1.4
        ..normalize();
      final cuts = <Cut>[
        ...more,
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
  /// stone, little). [hidden]: whether a face can never be seen, and is
  /// left out. [touching]: how close up against another stone a place
  /// is (1: on it or in it), and so how dark.
  void lay(
    Mesher m,
    Stone s, {
    double unit = 0.3,
    bool Function(List<Vector3> face)? hidden,
    double Function(Vector3 p)? touching,
    double Function(Vector3 p)? worn,
  }) {
    // (Each its own shade of the same rock.)
    final tone = _rnd(0.84, 1.0);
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
      if (hidden?.call(f) ?? false) continue;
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
      final t = _r.nextDouble() < 0.36 ? StoneTex.broken : StoneTex.face;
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
                (1 - 0.55 * (touching?.call(p) ?? 0)) *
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
