// Oscillators that don't alias: every corner of a wave (the jump of a
// saw, the bend of a triangle, a hard sync) is replaced by the same
// corner with nothing above the limit of hearing in it.
import 'dart:math' as math;
import 'dart:typed_data';

/// How many samples a corner reaches either side of itself.
const reach = 8;
const _res = 128;

double _bessel0(double x) {
  var s = 1.0, t = 1.0;
  for (var k = 1; k < 30; k++) {
    t *= (x / (2 * k)) * (x / (2 * k));
    s += t;
  }
  return s;
}

/// A windowed sinc: [x] in samples, cut at [cut] of the sample rate's
/// half, [half] samples each way.
double windowedSinc(double x, double half, {double cut = 1, double beta = 9}) {
  if (x.abs() >= half) return 0;
  final s = x == 0 ? cut : math.sin(math.pi * x * cut) / (math.pi * x);
  final u = x / half;
  return s * _bessel0(beta * math.sqrt(1 - u * u)) / _bessel0(beta);
}

/// The smooth step, and its running sum (the smooth bend).
final (Float64List, Float64List) _tables = () {
  const n = 2 * reach * _res;
  const fine = 8;
  final step = Float64List(n + 2), bend = Float64List(n + 2);
  var a = 0.0;
  for (var i = 0; i <= n; i++) {
    step[i] = a;
    for (var j = 0; j < fine; j++) {
      final x = -reach + (i + (j + 0.5) / fine) / _res;
      a += windowedSinc(x, reach.toDouble(), cut: 0.82) / (_res * fine);
    }
  }
  for (var i = 0; i <= n; i++) {
    step[i] /= a;
  }
  step[n + 1] = 1;
  var b = 0.0;
  for (var i = 0; i <= n; i++) {
    bend[i] = b;
    b += (step[i] + step[i + 1]) / (2 * _res);
  }
  // It must end exactly on the straight line it replaces.
  final off = (bend[n] - reach) / n;
  for (var i = 0; i <= n; i++) {
    bend[i] -= off * i;
  }
  bend[n + 1] = bend[n];
  return (step, bend);
}();

/// One oscillator. It writes [reach] samples late, so that corners can
/// begin before they happen.
class Oscillator {
  Oscillator(int maxBlock) : _buf = Float64List(maxBlock + 2 * reach);

  final Float64List _buf;
  double phase = 0;
  bool _high = true;

  /// Where this one wrapped in the last block, for hard sync: the
  /// sample, and how long before it (0 to 1).
  final Int32List wrapAt = Int32List(256);
  final Float64List wrapFrac = Float64List(256);
  int wraps = 0;

  void reset(double p) {
    phase = p;
    _high = true;
    _buf.fillRange(0, _buf.length, 0);
    wraps = 0;
  }

  void _step(int n, double f, double height) {
    final step = _tables.$1;
    final x0 = f * _res;
    final i0 = x0.toInt(), u = x0 - i0;
    for (var k = 0; k < 2 * reach; k++) {
      final i = k * _res + i0;
      final v = step[i] + (step[i + 1] - step[i]) * u;
      _buf[n + k] += height * (k >= reach ? v - 1 : v);
    }
  }

  void _bend(int n, double f, double slope) {
    final bend = _tables.$2;
    final x0 = f * _res;
    final i0 = x0.toInt(), u = x0 - i0;
    for (var k = 0; k < 2 * reach; k++) {
      final i = k * _res + i0;
      final v = bend[i] + (bend[i + 1] - bend[i]) * u;
      _buf[n + k] += slope * (k >= reach ? v - (k - reach + f) : v);
    }
  }

  double _value(int wave, double p, double w) => switch (wave) {
    0 => math.sin(2 * math.pi * p),
    1 => p < 0.5 ? 4 * p - 1 : 3 - 4 * p,
    2 => 2 * p - 1,
    _ => (p < w ? 1 : -1) - (2 * w - 1),
  };

  /// Writes [n] samples to [out]. [inc0] to [inc1] is the pitch in turns
  /// a sample, [w0] to [w1] the pulse width; [shake] (cross mod) scales
  /// the pitch each sample; [master] restarts this one when it wraps.
  void render(
    Float64List out,
    int n,
    int wave,
    double inc0,
    double inc1,
    double w0,
    double w1, {
    Float64List? shake,
    double shakeBy = 0,
    Oscillator? master,
  }) {
    var p = phase, inc = inc0, w = w0;
    final di = (inc1 - inc0) / n, dw = (w1 - w0) / n;
    wraps = 0;
    if (shake == null && master == null && (wave == 2 || wave == 3)) {
      // The two most played waves with nothing done to them, written
      // out plainly: the same sums as below, in less time.
      final buf = _buf;
      for (var i = 0; i < n; i++) {
        var step = inc;
        if (step < 1e-7) step = 1e-7;
        if (step > 0.4) step = 0.4;
        p += step;
        if (wave == 2) {
          if (p >= 1) {
            p -= 1;
            final f = _c(p / step);
            if (wraps < 256) {
              wrapAt[wraps] = i;
              wrapFrac[wraps++] = f;
            }
            _step(i, f, -2);
          }
          buf[i + reach] += 2 * p - 1;
        } else {
          if (_high && p >= w) {
            _step(i, _c((p - w) / step), -2);
            _high = false;
          }
          if (p >= 1) {
            p -= 1;
            final f = _c(p / step);
            if (wraps < 256) {
              wrapAt[wraps] = i;
              wrapFrac[wraps++] = f;
            }
            _step(i, f, 2);
            _high = true;
            if (p >= w) {
              _step(i, _c((p - w) / step), -2);
              _high = false;
            }
          }
          buf[i + reach] += (p < w ? 1 : -1) - (2 * w - 1);
        }
        inc += di;
        w += dw;
      }
      phase = p;
      out.setRange(0, n, _buf);
      _buf.setRange(0, 2 * reach, _buf, n);
      _buf.fillRange(2 * reach, _buf.length, 0);
      return;
    }
    var s = 0;
    for (var i = 0; i < n; i++) {
      var step = inc;
      if (shake != null) step *= 1 + shakeBy * shake[i];
      if (step < 1e-7) step = 1e-7;
      if (step > 0.4) step = 0.4;
      var from = p;
      var left = step;
      // The master's restart falls inside this sample.
      while (master != null && s < master.wraps && master.wrapAt[s] == i) {
        final f = master.wrapFrac[s++];
        final before = step * (1 - f) - (step - left);
        final q = _move(i, from, math.max(before, 0), step, wave, w, f);
        final jump = _value(wave, 0, w) - _value(wave, q, w);
        _step(i, f, jump);
        if (wave == 1 && q >= 0.5) _bend(i, f, 8 * step);
        _high = true;
        from = 0;
        left = step * f;
      }
      p = _move(i, from, left, step, wave, w, 0);
      _buf[i + reach] += _value(wave, p, w);
      inc += di;
      w += dw;
    }
    phase = p;
    out.setRange(0, n, _buf);
    _buf.setRange(0, 2 * reach, _buf, n);
    _buf.fillRange(2 * reach, _buf.length, 0);
  }

  /// Moves on by [by], putting in the corners passed. [late] is how long
  /// before sample [i] the move ends.
  double _move(
    int i,
    double from,
    double by,
    double step,
    int wave,
    double w,
    double late,
  ) {
    var p = from + by;
    if (wave == 3 && _high && p >= w) {
      _step(i, _c(late + (p - w) / step), -2);
      _high = false;
    }
    if (wave == 1 && from < 0.5 && p >= 0.5) {
      _bend(i, _c(late + (p - 0.5) / step), -8 * step);
    }
    if (p >= 1) {
      p -= 1;
      final f = _c(late + p / step);
      if (wraps < 256) {
        wrapAt[wraps] = i;
        wrapFrac[wraps++] = f;
      }
      if (wave == 2) _step(i, f, -2);
      if (wave == 1) _bend(i, f, 8 * step);
      if (wave == 3) {
        _step(i, f, 2);
        _high = true;
        if (p >= w) {
          _step(i, _c(late + (p - w) / step), -2);
          _high = false;
        }
      }
    }
    return p;
  }

  static double _c(double f) => f < 0
      ? 0
      : f > 0.999999
      ? 0.999999
      : f;
}
