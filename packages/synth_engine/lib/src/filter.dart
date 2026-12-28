// The filters. Both are solved without the usual one-sample delay in
// their feedback, so cutoff and resonance stay true while they move, and
// both saturate inside, where a circuit would.
import 'dart:math' as math;
import 'dart:typed_data';

/// tanh(x) / x: how much a stage gives way as it is pushed. The curve
/// reaches 1 at 3.65 and would go on rising; from there it is held at 1,
/// so however hard a stage is pushed it has a ceiling.
double _give(double x) {
  final a = x * x;
  if (a > 13.2987) return 1 / math.sqrt(a);
  return ((a + 105) * a + 945) / ((15 * a + 420) * a + 945);
}

/// A soft ceiling before a filter. It is worked out from the area under
/// its curve between two samples, which keeps most of what a ceiling
/// adds above hearing from folding back down.
class Ceiling {
  double _x = 0, _area = 0;
  bool _fresh = true;

  void reset() => _fresh = true;

  void take(Ceiling o) {
    _x = o._x;
    _area = o._area;
    _fresh = o._fresh;
  }

  /// Nothing in [x] comes out over [top].
  void run(Float64List x, int n, double top) {
    final back = 1 / (top * top), up = top * top;
    var last = _x, area = _area;
    if (_fresh) {
      last = 0;
      area = up;
      _fresh = false;
    }
    for (var i = 0; i < n; i++) {
      final v = x[i];
      final a = up * math.sqrt(1 + v * v * back);
      final d = v - last;
      if (d > 1e-5 || d < -1e-5) {
        x[i] = (a - area) / d;
      } else {
        final m = 0.5 * (v + last);
        x[i] = m / math.sqrt(1 + m * m * back);
      }
      last = v;
      area = a;
    }
    _x = last;
    _area = area;
  }
}

/// Four poles in a row with feedback round them, each one saturating.
class Ladder {
  double _in = 0, _a = 0, _b = 0, _c = 0, _d = 0;

  void reset() => _in = _a = _b = _c = _d = 0;

  /// Carries on from where [o] is.
  void take(Ladder o) {
    _in = o._in;
    _a = o._a;
    _b = o._b;
    _c = o._c;
    _d = o._d;
  }

  /// [mode]: 0 low 24 dB, 1 low 12 dB, 2 band, 3 high. [g0] to [g1] is
  /// tan(pi * cutoff / rate), [from] to [to] the resonance (4 whistles).
  void run(
    Float64List x,
    int n,
    int mode,
    double g0,
    double g1,
    double to, {
    double? from,
  }) {
    var f = g0, r = from ?? to;
    final df = (g1 - g0) / n, dr = (to - r) / n;
    var a = _a, b = _b, c = _c, d = _d, last = _in;
    for (var i = 0; i < n; i++) {
      // Feedback thins the lows; put some of them back.
      final now = x[i] * (1 + 0.45 * r);
      final mid = 0.5 * (now + last);
      last = now;
      final t0 = _give(mid - r * d);
      final t1 = _give(a), t2 = _give(b), t3 = _give(c), t4 = _give(d);
      final h1 = 1 / (1 + f * t1), h2 = 1 / (1 + f * t2);
      final h3 = 1 / (1 + f * t3), h4 = 1 / (1 + f * t4);
      final f3 = f * t3 * h4;
      final f2 = f * t2 * h3 * f3;
      final f1 = f * t1 * h2 * f2;
      final f0 = f * t0 * h1 * f1;
      final out =
          (d * h4 + f3 * h3 * c + f2 * h2 * b + f1 * h1 * a + f0 * now) /
          (1 + r * f0);
      final e = t0 * (now - r * out);
      final y1 = t1 * h1 * (a + f * e);
      final y2 = t2 * h2 * (b + f * y1);
      final y3 = t3 * h3 * (c + f * y2);
      final y4 = t4 * out;
      a += 2 * f * (e - y1);
      b += 2 * f * (y1 - y2);
      c += 2 * f * (y2 - y3);
      d += 2 * f * (y3 - y4);
      x[i] = switch (mode) {
        0 => out,
        1 => y2,
        2 => 2 * (y2 - y3) + 2 * (y3 - y4),
        _ => e - 4 * y1 + 6 * y2 - 4 * y3 + y4,
      };
      f += df;
      r += dr;
    }
    _a = _clean(a);
    _b = _clean(b);
    _c = _clean(c);
    _d = _clean(d);
    _in = _clean(last);
  }
}

/// Two poles, open and even: low, band, high or notch.
class Smooth {
  double _a = 0, _b = 0;

  void reset() => _a = _b = 0;

  /// Carries on from where [o] is.
  void take(Smooth o) {
    _a = o._a;
    _b = o._b;
  }

  /// [from] to [to] is the damping: 2 is none of a peak, close to 0 it
  /// rings.
  void run(
    Float64List x,
    int n,
    int mode,
    double g0,
    double g1,
    double to, {
    double? from,
  }) {
    var g = g0, a = _a, b = _b, k = from ?? to;
    final dg = (g1 - g0) / n, dk = (to - k) / n;
    for (var i = 0; i < n; i++) {
      // The ringing part saturates, so a high peak stays musical.
      final kk = k + 0.12 * a * a;
      final h = 1 / (1 + g * (g + kk));
      final band = h * (a + g * (x[i] - b));
      final low = b + g * band;
      a = 2 * band - a;
      b = 2 * low - b;
      x[i] = switch (mode) {
        0 => low,
        1 => band * (0.5 + 0.5 * k),
        2 => x[i] - kk * band - low,
        _ => x[i] - kk * band,
      };
      g += dg;
      k += dk;
    }
    _a = _clean(a);
    _b = _clean(b);
  }
}

double _clean(double v) =>
    v.isFinite && v.abs() > 1e-15 && v.abs() < 1e6 ? v : 0;
