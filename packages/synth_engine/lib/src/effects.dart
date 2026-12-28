// The synth's own effects. Every control may be moved while it sounds, by
// hand or by a link, so each is drawn from where it was to where it is
// and nothing jumps. One that is off costs nothing.
import 'dart:math' as math;
import 'dart:typed_data';

import 'space.dart';

/// How much of an effect is heard, and coming in without a bang.
class _Mix {
  _Mix(this.rate, [this.fill = 0]);

  final double rate;

  /// Samples it takes to fill its delays: it stays unheard that long when
  /// it is turned on while something sounds.
  final int fill;
  double now = -1, by = 0;
  int _wait = 0;
  double _open = 1;

  /// How much of the sound is let into the delays: it comes up from
  /// nothing, or its sudden start would ring round in them.
  double feed = 1;

  /// Goes towards [mix] over the next [n] samples. False when it is off
  /// and stays off.
  bool go(double mix, int n) {
    if (now < 0) now = mix;
    if (mix <= 0 && now <= 0) {
      _wait = fill;
      if (fill > 0) feed = 0;
      return false;
    }
    if (_wait > 0) {
      _wait -= n;
      _open = 0;
    } else if (_open < 1) {
      _open = math.min(1, _open + n / (rate * 0.025));
    }
    final most = n / (rate * 0.008);
    final d = mix * _open * _open * (3 - 2 * _open) - now;
    by = (d.abs() < most ? d : most * d.sign) / n;
    return true;
  }

  /// The next sample's [feed].
  double let() => feed = math.min(1, feed + 2 / fill);

  /// At the end of the [n].
  void done(double mix, int n) {
    now += by * n;
    if (_open == 1 && (mix - now).abs() < 1e-9) now = mix;
  }
}

/// Fewer steps and fewer samples, as an old console has.
class Crush {
  Crush(double rate) : _rate = rate, _mix = _Mix(rate);

  final double _rate;
  final _Mix _mix;
  double _l = 0, _r = 0, _at = 1;

  void process(Float32List b, int n, double mix, double hz, double bits) {
    if (!_mix.go(mix, n)) return;
    final many = math.pow(2, bits - 1).toDouble(), inc = hz / _rate;
    var m = _mix.now;
    for (var i = 0; i < n * 2; i += 2) {
      _at += inc;
      if (_at >= 1) {
        _at -= _at.floorToDouble();
        _l = (b[i] * many).roundToDouble() / many;
        _r = (b[i + 1] * many).roundToDouble() / many;
      }
      m += _mix.by;
      b[i] += (_l - b[i]) * m;
      b[i + 1] += (_r - b[i + 1]) * m;
    }
    _mix.done(mix, n);
  }
}

/// The resonances of a mouth, from A through E, I and O to U.
class Vowel {
  Vowel(double rate) : _rate = rate, _mix = _Mix(rate);

  final double _rate;
  final _Mix _mix;

  // What a voice's first four resonances are, for each vowel: where, how
  // loud (dB) and how wide.
  static const _hz = [
    [650.0, 1080.0, 2650.0, 2900.0],
    [400.0, 1700.0, 2600.0, 3200.0],
    [290.0, 1870.0, 2800.0, 3250.0],
    [400.0, 800.0, 2600.0, 2800.0],
    [350.0, 600.0, 2700.0, 2900.0],
  ];
  static const _db = [
    [0.0, -5.0, -7.0, -8.0],
    [0.0, -9.0, -11.0, -13.0],
    [0.0, -10.0, -13.0, -15.0],
    [0.0, -8.0, -14.0, -15.0],
    [0.0, -12.0, -18.0, -19.0],
  ];
  static const _wide = [90.0, 110.0, 150.0, 180.0];

  final _a = Float64List(8), _b = Float64List(8);
  final _g = Float64List(4), _loud = Float64List(4), _k = Float64List(4);
  double _place = -1, _size = 0, _place2 = 0, _size2 = 0;

  /// [place] 0 to 1 is A to U; [size] moves the whole mouth, in
  /// semitones: below 0 a bigger one.
  void process(Float32List b, int n, double mix, double place, double size) {
    if (!_mix.go(mix, n)) {
      _a.fillRange(0, 8, 0);
      _b.fillRange(0, 8, 0);
      _g[0] = 0;
      _place = -1;
      return;
    }
    // A mouth takes a moment to change.
    if (_place < 0) {
      _place = _place2 = place;
      _size = _size2 = size;
    }
    final ease = 1 - math.exp(-n / (_rate * 0.02));
    _place2 += (place - _place2) * ease;
    _place += (_place2 - _place) * ease;
    _size2 += (size - _size2) * ease;
    _size += (_size2 - _size) * ease;
    final at = _place.clamp(0.0, 1.0) * 4, v = math.min(3, at.toInt());
    final u = at - v, scale = math.pow(2, _size / 12).toDouble();
    final fresh = _g[0] == 0;
    final m0 = _mix.now;
    final wl = Float64List(n), wr = Float64List(n);
    for (var f = 0; f < 4; f++) {
      final hz = _hz[v][f] * math.pow(_hz[v + 1][f] / _hz[v][f], u) * scale;
      final g1 = math.tan(math.pi * math.min(hz, _rate * 0.45) / _rate);
      final loud1 =
          math.pow(10, (_db[v][f] + (_db[v + 1][f] - _db[v][f]) * u) / 20) *
          // Turned over in turn, so that neighbours don't cancel out.
          (f.isEven ? 3.2 : -3.2);
      final k1 = 1.05 * _wide[f] * scale / hz;
      var k = fresh ? k1 : _k[f];
      final dk = (k1 - k) / n;
      var g = fresh ? g1 : _g[f], loud = fresh ? loud1 : _loud[f];
      final dg = (g1 - g) / n, dl = (loud1 - loud) / n;
      var a = _a[f], c = _b[f], d = _a[f + 4], e = _b[f + 4];
      for (var i = 0; i < n; i++) {
        g += dg;
        k += dk;
        loud += dl;
        final h = 1 / (1 + g * (g + k));
        final x = h * (a + g * (b[i * 2] - c)), xl = c + g * x;
        a = 2 * x - a;
        c = 2 * xl - c;
        final y = h * (d + g * (b[i * 2 + 1] - e)), yl = e + g * y;
        d = 2 * y - d;
        e = 2 * yl - e;
        wl[i] += k * x * loud;
        wr[i] += k * y * loud;
      }
      // The tiny push keeps the numbers quick to work with.
      _a[f] = a + 1e-20;
      _b[f] = c;
      _a[f + 4] = d + 1e-20;
      _b[f + 4] = e;
      _g[f] = g1;
      _k[f] = k1;
      _loud[f] = loud1.toDouble();
    }
    var m = m0;
    for (var i = 0; i < n; i++) {
      m += _mix.by;
      b[i * 2] += (wl[i] - b[i * 2]) * m;
      b[i * 2 + 1] += (wr[i] - b[i * 2 + 1]) * m;
    }
    _mix.done(mix, n);
  }
}

/// Moves every tone in the sound by the same number of hertz, which
/// breaks up their order: a little swirls, a lot is metal.
class Shift {
  Shift(double rate) : _rate = rate, _mix = _Mix(rate);

  final double _rate;
  final _Mix _mix;
  double _turn = 0, _hz = 0;

  // Two rows of filters that leave the loudness alone and come out a
  // quarter turn apart at every pitch.
  static final _k = Float64List.fromList([
    for (final a in const [
      0.6923878, 0.9360654322959, 0.9882295226860, 0.9987488452737, //
      0.4021921162426, 0.8561710882420, 0.9722909545651, 0.9952884791278,
    ])
      a * a,
  ]);

  // For each side and filter: what went in one and two back, and out.
  final _s = Float64List(2 * 8 * 4);
  final _last = Float64List(2);

  double _row(double x, int at, int from) {
    final s = _s;
    var v = x;
    for (var k = 0; k < 4; k++) {
      final o = at + (from + k) * 4;
      final y = _k[from + k] * (v + s[o + 3]) - s[o + 1];
      s[o + 1] = s[o];
      s[o] = v;
      s[o + 3] = s[o + 2];
      s[o + 2] = y;
      v = y;
    }
    return v;
  }

  void process(Float32List b, int n, double mix, double hz) {
    if (!_mix.go(mix, n)) {
      _s.fillRange(0, _s.length, 0);
      _last.fillRange(0, 2, 0);
      _hz = hz;
      return;
    }
    var m = _mix.now, now = _hz;
    final d = (hz - now) / n;
    for (var i = 0; i < n; i++) {
      now += d;
      m += _mix.by;
      _turn += now / _rate;
      _turn -= _turn.floorToDouble();
      final c = math.cos(2 * math.pi * _turn),
          s = math.sin(2 * math.pi * _turn);
      // As loud half way as at either end.
      final wet = m * (2 - m), dry = 1 - m * m;
      for (var side = 0; side < 2; side++) {
        final x = b[i * 2 + side] + 1e-20;
        final p = _last[side], q = _row(x, side * 32, 4);
        _last[side] = _row(x, side * 32, 0);
        b[i * 2 + side] = x * dry + (p * c + q * s) * wet;
      }
    }
    _hz = hz;
    _mix.done(mix, n);
  }
}

/// The sound against itself a few thousandths of a second late, moving.
class Flanger {
  Flanger(double rate)
    : _rate = rate,
      _mix = _Mix(rate, (rate * 0.012).ceil()),
      _l = Line((rate * 0.013).ceil()),
      _r = Line((rate * 0.013).ceil());

  final double _rate;
  final _Mix _mix;
  final Line _l, _r;
  final _turn = Turn();
  double _depth = -1, _back = 0;

  /// How far it would have turned while it was off.
  double _missed = 0;

  void process(
    Float32List b,
    int n,
    double mix,
    double hz,
    double depth,
    double back,
  ) {
    if (!_mix.go(mix, n)) {
      _depth = depth;
      _back = back;
      _missed += n * hz / _rate;
      return;
    }
    if (_depth < 0) {
      _depth = depth;
      _back = back;
    }
    if (_missed > 0) {
      _turn.jump(_missed);
      _missed = 0;
    }
    _turn.rate(hz / _rate);
    var m = _mix.now;
    final dd = (depth - _depth) / n, df = (back - _back) / n;
    for (var i = 0; i < n; i++) {
      _turn.step();
      _depth += dd;
      _back += df;
      m += _mix.by;
      // Squared, so that it lingers where the sweep is deepest.
      final a = 0.5 + 0.5 * _turn.s, c = 0.5 + 0.5 * _turn.c;
      final far = 0.0075 * _rate * _depth, near = 0.0006 * _rate;
      final x = b[i * 2] * 1.0, y = b[i * 2 + 1] * 1.0;
      final p = _l.read(near + far * a * a + 2);
      final q = _r.read(near + far * c * c + 2);
      final f = _mix.let(), ease = f * f * (3 - 2 * f);
      _l.write(x * ease + p * _back + 1e-20);
      _r.write(y * ease + q * _back + 1e-20);
      final keep = 1 - 0.32 * m, wet = 0.68 * m;
      b[i * 2] = x * keep + p * wet;
      b[i * 2 + 1] = y * keep + q * wet;
    }
    _depth = depth;
    _back = back;
    _mix.done(mix, n);
  }
}

/// A speaker cabinet whose horn and drum turn round: nearer and further,
/// louder and softer, side to side. It takes a moment to change speed, as
/// anything heavy does.
class Rotor {
  Rotor(double rate)
    : _rate = rate,
      _mix = _Mix(rate, (rate * 0.006).ceil()),
      _hi = Line((rate * 0.008).ceil()),
      _lo = Line((rate * 0.008).ceil());

  final double _rate;
  final _Mix _mix;
  final Line _hi, _lo;
  final _horn = Turn(), _drum = Turn();
  double _missed = 0;
  double _speed = -1, _slow = 0, _low = 0, _low2 = 0, _depth = 0;

  void process(Float32List b, int n, double mix, double hz, double depth) {
    if (_speed < 0) _speed = _slow = hz;
    if (!_mix.go(mix, n)) {
      _speed = _slow = hz;
      _depth = depth;
      _missed += n / _rate;
      return;
    }
    if (_missed > 0) {
      _horn.jump(_missed * _speed);
      _drum.jump(_missed * _slow * 0.86);
      _missed = 0;
    }
    // The light horn is up to speed long before the drum.
    _speed += (hz - _speed) * (1 - math.exp(-n / (_rate * 0.35)));
    _slow += (hz - _slow) * (1 - math.exp(-n / (_rate * 1.4)));
    _horn.rate(_speed / _rate);
    _drum.rate(_slow * 0.86 / _rate);
    var m = _mix.now;
    final cut = 1 - math.exp(-2 * math.pi * 800 / _rate);
    final dd = (depth - _depth) / n;
    final far = 0.0009 * _rate, some = 0.0003 * _rate, base = 0.002 * _rate;
    for (var i = 0; i < n; i++) {
      _horn.step();
      _drum.step();
      _depth += dd;
      m += _mix.by;
      final x = b[i * 2] * 1.0, y = b[i * 2 + 1] * 1.0;
      final mono = 0.5 * (x + y);
      _low += (mono - _low) * cut + 1e-20;
      _low2 += (_low - _low2) * cut;
      final f = _mix.let(), ease = f * f * (3 - 2 * f);
      _lo.write(_low2 * ease);
      _hi.write((mono - _low2) * ease);
      final s = _horn.s * _depth, c = _horn.c * _depth;
      final t = _drum.s * _depth, u = _drum.c * _depth;
      // Heard by two microphones, a quarter turn apart.
      final l =
          _hi.read(base + far * s) * (1 - 0.45 * s) +
          _lo.read(base + some * t) * (1 - 0.25 * t);
      final r =
          _hi.read(base + far * c) * (1 - 0.45 * c) +
          _lo.read(base + some * u) * (1 - 0.25 * u);
      b[i * 2] = x + (l * 1.05 - x) * m;
      b[i * 2 + 1] = y + (r * 1.05 - y) * m;
    }
    _depth = depth;
    _mix.done(mix, n);
  }
}

/// Louder and softer or side to side, from a gentle sway to a hard gate.
/// It begins again with the first key pressed, so it can keep time.
class Chop {
  Chop(this._rate);

  final double _rate;
  double _turn = 0, _l = 1, _r = 1;

  void restart() => _turn = 0;

  void process(
    Float32List b,
    int n,
    double depth,
    double hz,
    double hard,
    double sides,
  ) {
    if (depth <= 0 && _l > 0.99999 && _r > 0.99999) {
      _l = _r = 1;
      _turn += n * hz / _rate;
      _turn -= _turn.floorToDouble();
      return;
    }
    // Hard edges are still two thousandths of a second long.
    final k = 1 - math.exp(-1 / (_rate * 0.0012));
    final push = 1 + 30 * hard * hard;
    double open(double turn) {
      // Open at the start of its turn.
      final x = math.cos(2 * math.pi * turn) * push;
      return 0.5 +
          0.5 *
              x /
              math.sqrt(1 + (push > 1 ? x * x : 0)) *
              (push > 1 ? math.sqrt(1 + 1 / (push * push)) : 1);
    }

    for (var i = 0; i < n; i++) {
      final a = open(_turn);
      final c = sides <= 0 ? a : a + (1 - 2 * a) * sides;
      _turn += hz / _rate;
      if (_turn >= 1) _turn -= 1;
      _l += (1 - depth * (1 - a) - _l) * k;
      _r += (1 - depth * (1 - c) - _r) * k;
      b[i * 2] *= _l;
      b[i * 2 + 1] *= _r;
    }
  }
}

/// Holds the loud parts down and brings the quiet ones up.
class Squeeze {
  Squeeze(this._rate);

  final double _rate;
  double _down = 0, _level = 0, _much = -1;

  void process(
    Float32List b,
    int n,
    double much,
    double attack,
    double release,
  ) {
    if (_much < 0) _much = much;
    if (much <= 0 && _much <= 0) {
      _down = _level = 0;
      return;
    }
    final hit = 1 - math.exp(-1 / (_rate * attack));
    final let = 1 - math.exp(-1 / (_rate * release));
    final fall = 1 - math.exp(-1 / (_rate * 0.012));
    final d = (much - _much) / n;
    for (var i = 0; i < n; i += 4) {
      final to = math.min(n, i + 4);
      for (var j = i; j < to; j++) {
        final top = math.max(b[j * 2].abs(), b[j * 2 + 1].abs());
        _level = top > _level ? top : _level + (top - _level) * fall;
      }
      _much += d * (to - i);
      // The threshold comes down as it is turned up, with a round knee.
      final line = -10 - 24 * _much, ratio = 0.35 + 0.5 * _much;
      final over = 20 * math.log(math.max(_level, 1e-6)) / math.ln10 - line;
      final want =
          ratio *
          _much.clamp(0.0, 0.1) *
          10 *
          (over <= -6
              ? 0
              : over < 6
              ? (over + 6) * (over + 6) / 24
              : over);
      final k = want > _down ? hit : let;
      _down += (want - _down) * (k * (to - i)).clamp(0.0, 1.0);
      // A usual loud part ends up about where it was.
      final up = 0.95 * ratio * 24 * _much;
      final g = math.pow(10, (up - _down) / 20).toDouble();
      final was = _g < 0 ? g : _g, dg = (g - was) / (to - i);
      var at = was;
      for (var j = i; j < to; j++) {
        at += dg;
        b[j * 2] *= at;
        b[j * 2 + 1] *= at;
      }
      _g = g;
    }
    _much = much;
  }

  double _g = 1;
}

/// The sound an octave higher, for the reverb to feed on: read out of a
/// delay twice as fast, in two places that take over from each other.
class Octave {
  Octave(double rate) : _span = rate * 0.09, _line = Line((rate * 0.1).ceil());

  final double _span;
  final Line _line;
  double _at = 0, _a = 0, _b = 0;

  double next(double x) {
    // What would fold back down is taken off first.
    _a += (x - _a) * 0.55;
    _b += (_a - _b) * 0.55;
    _line.write(_b + 1e-20);
    _at += 1 / _span;
    if (_at >= 1) _at -= 1;
    final other = _at < 0.5 ? _at + 0.5 : _at - 0.5;
    final u = _at < 0.5 ? 2 * _at : 2 - 2 * _at;
    final w = u * u * (3 - 2 * u);
    return _line.read((1 - _at) * _span + 3) * w +
        _line.read((1 - other) * _span + 3) * (1 - w);
  }
}
