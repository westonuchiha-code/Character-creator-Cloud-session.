// Ensemble, reverb and the last limiter: the parts of the sound around
// the notes. The rest of the effects are fx_kit's.
import 'dart:math' as math;
import 'dart:typed_data';

class _Line {
  _Line(int n) : _b = Float64List(_two(n + 4)) {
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

/// Three copies a side, each pushed about by a slow and a quick wander.
class Ensemble {
  Ensemble(this.rate)
    : _l = _Line((rate * 0.05).ceil()),
      _r = _Line((rate * 0.05).ceil());

  final double rate;
  final _Line _l, _r;
  double _slow = 0, _quick = 0, _lp = 0, _rp = 0;

  void process(Float32List b, int n, double mix, double hz, double depth) {
    if (mix <= 0) {
      for (var i = 0; i < n; i++) {
        _l.write(b[i * 2]);
        _r.write(b[i * 2 + 1]);
      }
      return;
    }
    final wide = 0.0032 * rate * depth, small = 0.00028 * rate * depth;
    final base = 0.0085 * rate;
    final dry = math.cos(mix * math.pi / 4),
        wet = math.sin(mix * math.pi / 4) * 0.82;
    for (var i = 0; i < n; i++) {
      _slow = (_slow + hz / rate) % 1;
      _quick = (_quick + (hz * 6.1 + 2.5) / rate) % 1;
      _l.write(b[i * 2]);
      _r.write(b[i * 2 + 1]);
      var wl = 0.0, wr = 0.0;
      for (var k = 0; k < 3; k++) {
        final a = 2 * math.pi * (_slow + k / 3),
            q = 2 * math.pi * (_quick + k / 3);
        wl += _l.read(base + wide * math.sin(a) + small * math.sin(q));
        wr += _r.read(
          base * 1.13 + wide * math.sin(a + 1.9) + small * math.sin(q + 2.3),
        );
      }
      // The copies are a touch duller than the original.
      _lp += (wl * 0.577 - _lp) * 0.75;
      _rp += (wr * 0.577 - _rp) * 0.75;
      b[i * 2] = b[i * 2] * dry + (_lp * 0.85 + _rp * 0.15) * wet;
      b[i * 2 + 1] = b[i * 2 + 1] * dry + (_rp * 0.85 + _lp * 0.15) * wet;
    }
  }
}

/// A reverb of eight long delays feeding each other, each drifting a
/// little so the tail never rings on one note.
class Room {
  Room(this.rate) {
    for (final ms in _smear) {
      _diff.add(_Line((ms / 1000 * rate * 1.1).ceil()));
    }
    for (final ms in _long) {
      _lines.add(_Line((ms / 1000 * rate * 2.1 + 64).ceil()));
    }
  }

  static const _smear = [4.77, 3.6, 12.73, 9.31, 5.12, 3.95, 13.6, 8.7];
  static const _long = [31.7, 37.1, 41.3, 47.9, 53.3, 59.9, 67.3, 73.7];

  final double rate;
  late final _Line _wait = _Line((rate * 0.26).ceil());
  late final _Line _waitR = _Line((rate * 0.26).ceil());
  final _diff = <_Line>[];
  final _lines = <_Line>[];
  final _dull = Float64List(8), _thin = Float64List(8), _y = Float64List(8);
  double _turn = 0, _grow = -1;

  double _smooth(_Line l, double x, double back, double g) {
    final d = l.tap(back.toInt());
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
  }) {
    if (mix <= 0 && _quiet > rate * 0.1) return;
    final want = 0.45 + 1.55 * size;
    if (_grow < 0) _grow = want;
    final back = math.max(1, (wait * rate).round());
    final dull = 1 - 0.78 * dark;
    final dry = math.cos(mix * math.pi / 2), wet = math.sin(mix * math.pi / 2);
    final keep = Float64List(8);
    for (var k = 0; k < 8; k++) {
      keep[k] = math.pow(10, -3 * _long[k] / 1000 * want / time).toDouble();
    }
    final y = _y;
    for (var i = 0; i < n; i++) {
      _grow += (want - _grow) * 0.00005;
      _turn = (_turn + 0.55 / rate) % 1;
      final il = b[i * 2] * 1.0, ir = b[i * 2 + 1] * 1.0;
      _wait.write(mix > 0 ? il : 0);
      _waitR.write(mix > 0 ? ir : 0);
      var l = _wait.tap(back), r = _waitR.tap(back);
      for (var k = 0; k < 4; k++) {
        final g = k < 2 ? 0.7 : 0.6;
        l = _smooth(_diff[k], l, _smear[k] / 1000 * rate, g);
        r = _smooth(_diff[k + 4], r, _smear[k + 4] / 1000 * rate, g);
      }
      for (var k = 0; k < 8; k++) {
        final sway = k.isEven
            ? 5.5 * math.sin(2 * math.pi * (_turn + k / 8))
            : 0.0;
        final v = _lines[k].read(_long[k] / 1000 * rate * _grow + sway + 8);
        _dull[k] += (v - _dull[k]) * dull;
        _thin[k] += (_dull[k] - _thin[k]) * 0.004;
        y[k] = (_dull[k] - _thin[k] * 0.35) * keep[k];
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
      for (var k = 0; k < 8; k++) {
        _lines[k].write(y[k] * 0.35355339 + (k.isEven ? l : r) * 0.5);
      }
      final wl =
          _dull[0] - _dull[2] + _dull[4] + _dull[6] * 0.8 - _dull[1] * 0.4;
      final wr =
          _dull[1] - _dull[3] + _dull[5] + _dull[7] * 0.8 - _dull[0] * 0.4;
      _quiet = (il.abs() + ir.abs() + wl.abs() + wr.abs()) > 1e-5
          ? 0
          : _quiet + 1;
      b[i * 2] = il * dry + wl * wet * 0.62;
      b[i * 2 + 1] = ir * dry + wr * wet * 0.62;
    }
  }

  double _quiet = 1e9;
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

  void process(Float32List b, int n) {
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
