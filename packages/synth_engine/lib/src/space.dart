// Ensemble, reverb and the last limiter: the parts of the sound around
// the notes. The rest of the effects are fx_kit's.
import 'dart:math' as math;
import 'dart:typed_data';

import 'effects.dart' show Octave;

/// A delay.
class Line {
  Line(int n) : _b = Float64List(_two(n + 4)) {
    _mask = _b.length - 1;
  }

  static int _two(int n) {
    var s = 1;
    while (s < n) {
      s <<= 1;
    }
    return s;
  }

  final Float64List _b;
  late final int _mask;
  int _w = 0;

  void write(double v) {
    _b[_w] = v;
    _w = (_w + 1) & _mask;
  }

  double tap(int back) => _b[(_w - back) & _mask];

  double read(double back) {
    final i = back.toInt();
    final u = back - i;
    final a = _b[(_w - i + 1) & _mask], b = _b[(_w - i) & _mask];
    final c = _b[(_w - i - 1) & _mask], d = _b[(_w - i - 2) & _mask];
    // A smooth curve through four samples keeps the treble.
    final m = 0.5 * (c - a), q = a - 2.5 * b + 2 * c - 0.5 * d;
    final r = 0.5 * (d - a) + 1.5 * (b - c);
    return ((r * u + q) * u + m) * u + b;
  }
}

/// Overdrive: pushed into a soft ceiling, then a tone control. Worked
/// out from the area under the curve between two samples, which keeps
/// most of what a ceiling adds above hearing from folding back down.
class Dirt {
  double _xl = 0, _xr = 0, _al = math.ln2, _ar = math.ln2, _tl = 0, _tr = 0;
  double _pre = 1, _post = 1, _mix = 0;

  /// A lopsided wave comes out of the ceiling off its middle; this is how
  /// far, and it is taken away again.
  double _offL = 0, _offR = 0;

  /// The area under tanh.
  static double _area(double x) {
    final a = x.abs();
    return a + math.log(1 + math.exp(-2 * a));
  }

  static double _tanh(double x) {
    final e = math.exp(-2 * x.abs());
    return (x < 0 ? -1 : 1) * (1 - e) / (1 + e);
  }

  double _one(double x, double last, double area, double lastArea) {
    final d = x - last;
    return d.abs() > 1e-4 ? (area - lastArea) / d : _tanh(0.5 * (x + last));
  }

  /// [db] of drive (0 is off), [tone] in Hz, on [n] samples at [rate].
  void process(
    Float64List l,
    Float64List r,
    int n,
    double db,
    double tone,
    double rate,
  ) {
    // It comes in over the first 3 dB, so turning it on is not a jump.
    final mix = (db / 3).clamp(0.0, 1.0);
    if (mix <= 0 && _mix <= 0) {
      _xl = _xr = _tl = _tr = _offL = _offR = 0;
      _al = _ar = _area(0);
      return;
    }
    final pre = math.pow(10, db / 20).toDouble();
    final post = math.pow(10, -db * 0.3 / 20).toDouble();
    if (_mix <= 0) {
      _pre = pre;
      _post = post;
    }
    final dp = (pre - _pre) / n, dq = (post - _post) / n, dm = (mix - _mix) / n;
    final a = 1 - math.exp(-2 * math.pi * tone / rate);
    final slow = 2 * math.pi * 3 / rate;
    for (var i = 0; i < n; i++) {
      _pre += dp;
      _post += dq;
      _mix += dm;
      final xl = l[i] * _pre, xr = r[i] * _pre;
      final al = _area(xl), ar = _area(xr);
      _tl += (_one(xl, _xl, al, _al) - _tl) * a;
      _tr += (_one(xr, _xr, ar, _ar) - _tr) * a;
      _xl = xl;
      _xr = xr;
      _al = al;
      _ar = ar;
      final wl = _tl * _post, wr = _tr * _post;
      _offL += (wl - _offL) * slow;
      _offR += (wr - _offR) * slow;
      l[i] += (wl - _offL - l[i]) * _mix;
      r[i] += (wr - _offR - r[i]) * _mix;
    }
    _pre = pre;
    _post = post;
    _mix = mix;
  }
}

/// A point going round a circle a little each sample: a sine and a
/// cosine with no sine worked out.
class Turn {
  double s = 0, c = 1, _ds = 0, _dc = 1;

  void rate(double turns) {
    _ds = math.sin(2 * math.pi * turns);
    _dc = math.cos(2 * math.pi * turns);
    // Rounding lets it creep off the circle; put it back.
    final r = 1 / math.sqrt(s * s + c * c);
    s *= r;
    c *= r;
  }

  /// Goes [turns] further at once.
  void jump(double turns) {
    final a = 2 * math.pi * (turns - turns.floorToDouble());
    final p = math.sin(a), q = math.cos(a), n = s * q + c * p;
    c = c * q - s * p;
    s = n;
  }

  void step() {
    final n = s * _dc + c * _ds;
    c = c * _dc - s * _ds;
    s = n;
  }
}

/// Three copies a side, each pushed about by a slow and a quick wander.
class Ensemble {
  Ensemble(this.rate)
    : _l = Line((rate * 0.05).ceil()),
      _r = Line((rate * 0.05).ceil());

  final double rate;
  final Line _l, _r;
  final _slow = Turn(), _quick = Turn();
  double _lp = 0, _rp = 0, _mix = -1;

  // Where each copy is round the two circles: thirds, and the right
  // side 1.9 and 2.3 further on.
  static final Float64List _where = Float64List.fromList([
    for (final off in const [0.0, 1.9, 0.0, 2.3])
      for (var k = 0; k < 3; k++) ...[
        math.cos(2 * math.pi * k / 3 + off),
        math.sin(2 * math.pi * k / 3 + off),
      ],
  ]);

  void process(Float32List b, int n, double mix, double hz, double depth) {
    if (_mix < 0) _mix = mix;
    if (mix <= 0 && _mix <= 0) {
      for (var i = 0; i < n; i++) {
        _l.write(b[i * 2]);
        _r.write(b[i * 2 + 1]);
      }
      return;
    }
    final wide = 0.0032 * rate * depth, small = 0.00028 * rate * depth;
    final base = 0.0085 * rate, w = _where;
    _slow.rate(hz / rate);
    _quick.rate((hz * 6.1 + 2.5) / rate);
    // The mix gets where it is going over a hundredth of a second.
    var m = _mix;
    final k = 1 - math.exp(-100 / rate);
    for (var i = 0; i < n; i++) {
      _slow.step();
      _quick.step();
      m += (mix - m) * k;
      // Close to cos and sin of a quarter turn times the mix.
      final dry = 1 - m * m * (0.3084 - 0.0158 * m * m),
          wet = m * (0.7854 - m * m * (0.0807 - 0.00249 * m * m)) * 0.82;
      final ss = _slow.s, sc = _slow.c, qs = _quick.s, qc = _quick.c;
      _l.write(b[i * 2]);
      _r.write(b[i * 2 + 1]);
      var wl = 0.0, wr = 0.0;
      for (var k = 0; k < 6; k += 2) {
        wl += _l.read(
          base +
              wide * (ss * w[k] + sc * w[k + 1]) +
              small * (qs * w[k + 12] + qc * w[k + 13]),
        );
        wr += _r.read(
          base * 1.13 +
              wide * (ss * w[k + 6] + sc * w[k + 7]) +
              small * (qs * w[k + 18] + qc * w[k + 19]),
        );
      }
      // The copies are a touch duller than the original.
      _lp += (wl * 0.577 - _lp) * 0.75;
      _rp += (wr * 0.577 - _rp) * 0.75;
      b[i * 2] = b[i * 2] * dry + (_lp * 0.85 + _rp * 0.15) * wet;
      b[i * 2 + 1] = b[i * 2 + 1] * dry + (_rp * 0.85 + _lp * 0.15) * wet;
    }
    _mix = (mix - m).abs() < 1e-5 ? mix : m;
  }
}

/// A reverb of eight long delays feeding each other, half of them
/// drifting a little so the tail never rings on one note. It is heard
/// from many places along the delays, which makes it begin at once and
/// thicken quickly.
class Room {
  Room(this.rate) {
    for (final ms in _smear) {
      _diff.add(Line((ms / 1000 * rate * 1.1).ceil()));
    }
    for (final ms in _long) {
      _lines.add(Line((ms / 1000 * rate * 2.1 + 64).ceil()));
    }
  }

  static const _smear = [4.77, 3.6, 12.73, 9.31, 5.12, 3.95, 13.6, 8.7];
  static const _long = [31.7, 37.1, 41.3, 47.9, 53.3, 59.9, 67.3, 73.7];

  // Where left and right listen: which delay, how far along it, which
  // way up. Each side has four delays of its own, heard in two places
  // (two the same way up, two opposed, so the lows come out neither
  // thick nor thin), and a little of two of the other side's,
  // against the way that side hears them, which is what makes it wide.
  static const _earL = [0, 0, 2, 2, 4, 4, 6, 6, 1, 3];
  static const _earR = [1, 1, 3, 3, 5, 5, 7, 7, 0, 2];
  static const _farL = [
    0.31, 0.83, 0.19, 0.62, 0.44, 0.92, 0.12, 0.71, 0.27, 0.16, //
  ];
  static const _farR = [
    0.27, 0.88, 0.16, 0.58, 0.41, 0.95, 0.14, 0.67, 0.31, 0.19, //
  ];
  static const _way = [
    1.0, 1.0, -1.0, -1.0, 1.0, -1.0, -1.0, 1.0, -0.4, 0.4, //
  ];
  static const _ears = 10;

  final double rate;
  late final Line _wait = Line((rate * 0.26).ceil());
  late final Line _waitR = Line((rate * 0.26).ceil());
  final _diff = <Line>[], _lines = <Line>[];
  final _dull = Float64List(8), _thin = Float64List(8), _y = Float64List(8);
  final _keep = Float64List(8);
  final _tapL = Int32List(_ears), _tapR = Int32List(_ears);
  final _turn = Turn();
  double _grow = -1, _mix = -1, _back = -1, _outL = 0, _outR = 0;
  double _quiet = 1e9, _feed = -1;

  double _smooth(Line l, double x, int back, double g) {
    final d = l.tap(back);
    final v = x - g * d;
    l.write(v);
    return d + g * v;
  }

  void process(
    Float32List b,
    int n, {
    required double mix,
    required double time,
    required double size,
    required double dark,
    required double wait,
    double shimmer = 0,
  }) {
    if (_feed < 0) _feed = mix > 0 ? 1 : 0;
    if (_mix < 0) _mix = mix;
    if (_quiet > rate * 0.1) {
      // Nothing in it and nothing coming: leave it be.
      if (mix <= 0 && _mix <= 0) return;
      var top = 0.0;
      for (var i = 0; i < n * 2; i++) {
        final v = b[i].abs();
        if (v > top) top = v;
      }
      if (top < 1e-6) {
        _mix = mix;
        return;
      }
    }
    final want = 0.45 + 1.55 * size;
    if (_grow < 0) _grow = want;
    final back = math.max(1.0, wait * rate);
    if (_back < 0) _back = back;
    final db = (back - _back) / n;
    final dull = 1 - 0.78 * dark;
    var m = _mix;
    final glide = 1 - math.exp(-100 / rate);
    for (var k = 0; k < 8; k++) {
      _keep[k] = math.pow(10, -3 * _long[k] / 1000 * want / time).toDouble();
    }
    _turn.rate(0.55 / rate);
    // What goes in comes up gently when the reverb is turned on, or a
    // held note would enter it with a bang.
    final y = _y, feed = mix > 0 ? 1.0 : 0.0;
    final smear = [for (final ms in _smear) (ms / 1000 * rate).toInt()];
    if (shimmer > 0 && _up == null) _up = [Octave(rate), Octave(rate)];
    // A long reverb builds up more of it.
    final shine = shimmer * 0.9 / math.sqrt(1 + time / 3);
    final ds = (shine - _shine) / n;
    // A delay that is neither swaying nor changing size is read whole.
    final still = (want - _grow).abs() < 1e-7;
    for (var i = 0; i < n; i++) {
      _grow += (want - _grow) * 0.00005;
      _turn.step();
      _back += db;
      m += (mix - m) * glide;
      final il = b[i * 2] * 1.0, ir = b[i * 2 + 1] * 1.0;
      _feed += (feed - _feed) * 0.002;
      _wait.write(il * _feed);
      _waitR.write(ir * _feed);
      double l, r;
      if (db == 0) {
        l = _wait.tap(_back.round());
        r = _waitR.tap(_back.round());
      } else {
        l = _wait.read(_back + 1);
        r = _waitR.read(_back + 1);
      }
      for (var k = 0; k < 4; k++) {
        final g = k < 2 ? 0.7 : 0.6;
        l = _smooth(_diff[k], l, smear[k], g);
        r = _smooth(_diff[k + 4], r, smear[k + 4], g);
      }
      if (_up case [final up, final side] when shine > 0 || _shine > 0) {
        _shine = math.max(0, _shine + ds);
        // Rounded off, so that it can never run away.
        final a = up.next(_outL) * _shine, c = side.next(_outR) * _shine;
        l += a / (1 + a.abs());
        r += c / (1 + c.abs());
      }
      final scale = rate * _grow / 1000;
      for (var k = 0; k < 8; k++) {
        // Every other delay sways, each at its own place in the turn.
        final double v;
        if (k.isEven) {
          final sway =
              5.5 * (_turn.s * _swayC[k >> 1] + _turn.c * _swayS[k >> 1]);
          v = _lines[k].read(_long[k] * scale + sway + 8);
        } else if (still) {
          v = _lines[k].tap((_long[k] * scale).round() + 8);
        } else {
          v = _lines[k].read(_long[k] * scale + 8);
        }
        _dull[k] += (v - _dull[k]) * dull;
        _thin[k] += (_dull[k] - _thin[k]) * 0.004;
        y[k] = (_dull[k] - _thin[k] * 0.35) * _keep[k];
      }
      // Every line feeds every other, none louder than the rest.
      for (var s = 1; s < 8; s <<= 1) {
        for (var k = 0; k < 8; k++) {
          if (k & s != 0) continue;
          final p = y[k], q = y[k | s];
          y[k] = p + q;
          y[k | s] = p - q;
        }
      }
      if (i & 15 == 0) {
        for (var k = 0; k < _ears; k++) {
          _tapL[k] = (_long[_earL[k]] * scale * _farL[k]).toInt() + 1;
          _tapR[k] = (_long[_earR[k]] * scale * _farR[k]).toInt() + 1;
        }
      }
      var wl = 0.0, wr = 0.0;
      for (var k = 0; k < _ears; k++) {
        wl += _lines[_earL[k]].tap(_tapL[k]) * _way[k];
        wr += _lines[_earR[k]].tap(_tapR[k]) * _way[k];
      }
      // The tiny push keeps the numbers from going too small to work
      // with quickly.
      for (var k = 0; k < 8; k++) {
        _lines[k].write(y[k] * 0.35355339 + (k.isEven ? l : r) * 0.5 + 1e-18);
      }
      _outL += (wl - _outL) * dull;
      _outR += (wr - _outR) * dull;
      _quiet = (il.abs() + ir.abs() + _outL.abs() + _outR.abs()) > 1e-5
          ? 0
          : _quiet + 1;
      // Close to cos and sin of half a turn's quarter times the mix.
      final h = m * 1.5707963, hh = h * h;
      final dry = 1 - hh * (0.5 - hh * (0.0416667 - hh * 0.0013889)),
          wet = h * (1 - hh * (0.1666667 - hh * (0.0083333 - hh * 0.000198)));
      b[i * 2] = il * dry + _outL * wet * _level;
      b[i * 2 + 1] = ir * dry + _outR * wet * _level;
    }
    _back = back;
    _shine = shine;
    _mix = (mix - m).abs() < 1e-5 ? mix : m;
  }

  /// The octave above, once there was any shimmer.
  List<Octave>? _up;
  double _shine = 0;

  static const _level = 0.42;
  static final _swayC = [
    for (var k = 0; k < 8; k += 2) math.cos(math.pi * k / 4),
  ];
  static final _swayS = [
    for (var k = 0; k < 8; k += 2) math.sin(math.pi * k / 4),
  ];
}

/// Nothing leaves over the ceiling: it sees a peak coming and is already
/// down when it arrives.
class Limiter {
  Limiter(this.rate);

  final double rate;
  static const ahead = 96;
  static const ceiling = 0.94;
  final _l = Float64List(ahead), _r = Float64List(ahead);
  final _need = Float64List(ahead)..fillRange(0, ahead, 1);
  final _box = Float64List(ahead)..fillRange(0, ahead, 1);
  double _sum = ahead.toDouble(), _hold = 1;
  int _i = 0;

  /// How far down it had to go (1 is not at all).
  double lowest = 1;

  /// [gains], if given, is told what each sample was turned to.
  void process(Float32List b, int n, [Float32List? gains]) {
    final up = 1 - math.exp(-1 / (0.12 * rate));
    for (var i = 0; i < n; i++) {
      final l = b[i * 2] * 1.0, r = b[i * 2 + 1] * 1.0;
      final top = math.max(l.abs(), r.abs());
      _need[_i] = top > ceiling ? ceiling / top : 1;
      var low = 1.0;
      if (_hold < 1 || _need[_i] < 1 || _lowNear > 0) {
        for (var k = 0; k < ahead; k++) {
          if (_need[k] < low) low = _need[k];
        }
        _lowNear = low < 1 ? ahead : 0;
      }
      _hold = low < _hold ? low : math.min(low, _hold + (1 - _hold) * up);
      if (_hold > 0.99999) _hold = 1;
      _sum += _hold - _box[_i];
      _box[_i] = _hold;
      final g = _sum / ahead;
      if (g < lowest) lowest = g;
      if (gains != null) gains[i] = g;
      final ol = _l[_i], or = _r[_i];
      _l[_i] = l;
      _r[_i] = r;
      _i = (_i + 1) % ahead;
      b[i * 2] = ol * g;
      b[i * 2 + 1] = or * g;
    }
  }

  int _lowNear = 0;
}
