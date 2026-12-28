/// A board to paint a picture on one face of a car: shapes, strokes and
/// blobs in metres on the car, laid one over the other and kept at the
/// page's own texels, so painted art is as coarse and as crisp as the
/// rest of the car's paint. The paint jobs (paint_jobs.dart) are drawn
/// on it.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'livery.dart';

/// A point on a face, in metres: along it and up it (the top's: back
/// from the nose and out from the middle).
typedef P = (double, double);

/// A dab of paint: which of the livery's colours it comes from (1 to 3)
/// and its shade.
typedef Dab = (int, int);

/// One face's board. Along: a side's and the top's metres back from the
/// nose, an end's metres out from the middle. Up: the height, the top's
/// metres out from the middle.
class Easel {
  Easel(this.face, LiveryFrame f)
    : w = LiveryFrame.region(face).w.toInt(),
      h = LiveryFrame.region(face).h.toInt(),
      p0 = _end(face) ? -f.w2 : 0,
      p1 = _end(face) ? f.w2 : f.length,
      q0 = face == PanelFace.top ? -f.w2 : f.frame.y0,
      q1 = switch (face) {
        PanelFace.top => f.w2,
        PanelFace.front => f.frame.frontY1,
        _ => f.frame.y1,
      } {
    _shade = Uint32List(w * h);
    _from = Uint8List(w * h);
  }

  static bool _end(PanelFace f) => f == PanelFace.front || f == PanelFace.back;

  final PanelFace face;
  final int w, h;
  final double p0, p1, q0, q1;
  late final Uint32List _shade;
  late final Uint8List _from;

  /// A texel's size on the car, along and up.
  double get tx => (p1 - p0) / w;
  double get ty => (q1 - q0) / h;

  /// The thinnest line that never breaks up.
  double get fine => math.max(tx, ty) * 1.05;

  double pAt(int i) => p0 + (i + 0.5) * tx;
  double qAt(int j) => q1 - (j + 0.5) * ty;
  int _i(double p) => ((p - p0) / tx).floor();
  int _j(double q) => ((q1 - q) / ty).floor();

  /// The paint at ([p], [q]) (null: none).
  Dab? at(double p, double q) {
    final k = _j(q).clamp(0, h - 1) * w + _i(p).clamp(0, w - 1);
    return _from[k] == 0 ? null : (_from[k], _shade[k]);
  }

  void _put(int i, int j, Dab d) {
    _shade[j * w + i] = d.$2;
    _from[j * w + i] = d.$1;
  }

  /// Paints every texel for which [f] gives a dab.
  void all(Dab? Function(double p, double q, int i, int j) f) =>
      box(p0, q0, p1, q1, f);

  /// Paints the texels of a box for which [f] gives a dab.
  void box(
    double a0,
    double b0,
    double a1,
    double b1,
    Dab? Function(double p, double q, int i, int j) f,
  ) {
    final i0 = math.max(0, _i(math.min(a0, a1)));
    final i1 = math.min(w - 1, _i(math.max(a0, a1)));
    final j0 = math.max(0, _j(math.max(b0, b1)));
    final j1 = math.min(h - 1, _j(math.min(b0, b1)));
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        final d = f(pAt(i), qAt(j), i, j);
        if (d != null) _put(i, j, d);
      }
    }
  }

  /// Fills [pts]; [f] is given how far in from the edge each texel is.
  void shape(
    List<P> pts,
    Dab? Function(double p, double q, double edge, int i, int j) f,
  ) {
    var a0 = double.infinity, a1 = -a0, b0 = a0, b1 = -a0;
    for (final (p, q) in pts) {
      a0 = math.min(a0, p);
      a1 = math.max(a1, p);
      b0 = math.min(b0, q);
      b1 = math.max(b1, q);
    }
    box(
      a0,
      b0,
      a1,
      b1,
      (p, q, i, j) =>
          insidePoly(p, q, pts) ? f(p, q, edgeOf(p, q, pts), i, j) : null,
    );
  }

  /// Fills [pts] in [d], lined with [ink] ([line] wide, outside it).
  void fill(List<P> pts, Dab d, {Dab? ink, double line = 0}) {
    if (ink != null) stroke([...pts, pts.first], line * 2, ink);
    shape(pts, (_, _, _, _, _) => d);
  }

  /// A stroke along [pts], [wide] at its start and [to] at its end
  /// (none given: as wide all along). Never thinner than a texel unless
  /// it runs out to a point ([to] is 0).
  void stroke(List<P> pts, double wide, Dab d, {double? to}) {
    var total = 0.0;
    for (var k = 0; k + 1 < pts.length; k++) {
      total += _len(pts[k], pts[k + 1]);
    }
    if (total <= 0) return;
    var run = 0.0;
    final least = fine / 2;
    for (var k = 0; k + 1 < pts.length; k++) {
      final (ax, ay) = pts[k];
      final (bx, by) = pts[k + 1];
      final n = _len(pts[k], pts[k + 1]);
      if (n <= 0) continue;
      double half(double t) {
        final u = (run + n * t) / total;
        return math.max(least, (wide + ((to ?? wide) - wide) * u) / 2);
      }

      final r = math.max(half(0), half(1));
      box(
        math.min(ax, bx) - r,
        math.min(ay, by) - r,
        math.max(ax, bx) + r,
        math.max(ay, by) + r,
        (p, q, _, _) {
          final t = (((p - ax) * (bx - ax) + (q - ay) * (by - ay)) / (n * n))
              .clamp(0.0, 1.0);
          final dx = p - ax - (bx - ax) * t, dy = q - ay - (by - ay) * t;
          final lim = half(t);
          return dx * dx + dy * dy <= lim * lim ? d : null;
        },
      );
      run += n;
    }
  }

  /// An ellipse ([turn]: radians), lined with [ink] if given.
  void oval(
    double cp,
    double cq,
    double rp,
    double rq,
    Dab d, {
    double turn = 0,
    Dab? ink,
    double line = 0,
  }) {
    final c = math.cos(turn), s = math.sin(turn);
    void one(double a, double b, Dab d) {
      final r = math.max(a, b);
      box(cp - r, cq - r, cp + r, cq + r, (p, q, _, _) {
        final x = p - cp, y = q - cq;
        final u = (x * c + y * s) / a, v = (-x * s + y * c) / b;
        return u * u + v * v <= 1 ? d : null;
      });
    }

    if (ink != null) one(rp + line, rq + line, ink);
    one(rp, rq, d);
  }

  /// Lays the painted half (out from the middle to the right) over the
  /// other, so an end's or the top's two halves match.
  void mirror() {
    final top = face == PanelFace.top;
    // (The painted half: the top's upper rows, an end's right columns.)
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        if (top ? j < h ~/ 2 : i >= w ~/ 2) continue;
        final other = j * w + i;
        final from = top ? (h - 1 - j) * w + i : j * w + (w - 1 - i);
        _shade[other] = _shade[from];
        _from[other] = _from[from];
      }
    }
  }
}

double _len(P a, P b) {
  final x = b.$1 - a.$1, y = b.$2 - a.$2;
  return math.sqrt(x * x + y * y);
}

/// Whether ([p], [q]) is in the outline [pts].
bool insidePoly(double p, double q, List<P> pts) {
  var inside = false;
  for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    final (xi, yi) = pts[i];
    final (xj, yj) = pts[j];
    if ((yi > q) != (yj > q) && p < (xj - xi) * (q - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

/// How far ([p], [q]) is from the outline [pts].
double edgeOf(double p, double q, List<P> pts) {
  var best = double.infinity;
  for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    final (ax, ay) = pts[j];
    final (bx, by) = pts[i];
    final dx = bx - ax, dy = by - ay;
    final l = dx * dx + dy * dy;
    final t = l < 1e-12
        ? 0.0
        : (((p - ax) * dx + (q - ay) * dy) / l).clamp(0.0, 1.0);
    final x = ax + dx * t - p, y = ay + dy * t - q;
    best = math.min(best, x * x + y * y);
  }
  return math.sqrt(best);
}

/// A smooth line through [pts] ([closed]: back to its start).
List<P> curve(List<P> pts, {bool closed = false, int steps = 6}) {
  final n = pts.length;
  P at(int k) => closed ? pts[(k % n + n) % n] : pts[k.clamp(0, n - 1)];
  double ease(double a, double b, double c, double d, double t) =>
      0.5 *
      (2 * b +
          (c - a) * t +
          (2 * a - 5 * b + 4 * c - d) * t * t +
          (3 * b - a - 3 * c + d) * t * t * t);
  return [
    for (var k = 0; k < (closed ? n : n - 1); k++)
      for (var i = 0; i < steps; i++)
        (
          ease(at(k - 1).$1, at(k).$1, at(k + 1).$1, at(k + 2).$1, i / steps),
          ease(at(k - 1).$2, at(k).$2, at(k + 1).$2, at(k + 2).$2, i / steps),
        ),
    if (!closed) pts.last,
  ];
}

/// A lattice point's own number, the same every time (0..1).
double hash01(int x, int y, [int seed = 0]) {
  var h = (x * 374761393 + y * 668265263 + seed * 362437) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h ^= h >> 16;
  return (h & 0xFFFF) / 65536;
}

/// Smooth noise through space (lattice of one), 0..1: the same on two
/// faces where they meet.
double cloud(double x, double y, double z, [int seed = 0]) {
  double ease(double t) => t * t * (3 - 2 * t);
  final xi = x.floor(), yi = y.floor(), zi = z.floor();
  final fx = ease(x - xi), fy = ease(y - yi), fz = ease(z - zi);
  double at(int a, int b, int c) =>
      hash01(xi + a, yi + b, seed * 131 + (zi + c) * 57 + 9000);
  double row(int b, int c) => at(0, b, c) + (at(1, b, c) - at(0, b, c)) * fx;
  double sheet(int c) => row(0, c) + (row(1, c) - row(0, c)) * fy;
  final a = sheet(0);
  return a + (sheet(1) - a) * fz;
}
