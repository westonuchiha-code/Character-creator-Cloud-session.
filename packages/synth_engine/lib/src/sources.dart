// Sources beside the analog oscillators: FM and the morphing waves. Both
// are stacked in unison and drift as the oscillators do.
import 'dart:math' as math;
import 'dart:typed_data';

import 'motion.dart';
import 'params.dart';
import 'synth.dart';
import 'waves.dart';

const _block = Voice.block;
const _most = 8; // unison

final _unison = Settings.at('voice.unison');
final _detune = Settings.at('voice.detune');
final _spread = Settings.at('voice.spread');
final _loose = Settings.at('voice.drift');

/// What stacked copies share: how far apart they are, their dice, and
/// their levels, drawn straight from where they were.
abstract class _Stacked extends Source {
  _Stacked(this._level, this._semis, this._cents, this._pan, this._salt);

  final int _level, _semis, _cents, _pan, _salt;
  Dice _dice = Dice(1);
  late Drift _drift;
  final _off = Float64List(_most);
  final _gl = Float64List(_most), _gr = Float64List(_most);
  final _out = Float64List(_block);
  bool _fresh = true, _was = false;

  /// Copy [u] begins, a part [turn] of a turn in.
  void begin(int u, double turn);

  /// What all copies share this step.
  void ready(Voice v, double key);

  /// Writes copy [u] into [_out], [apart] semitones off.
  void copy(Voice v, int u, double apart);

  @override
  void start(Voice v) {
    // Its own dice, so that the other sources sound as they did.
    _dice = Dice(v.order * 131 + v.note + _salt);
    _drift = Drift(_dice)..start();
    for (var u = 0; u < _most; u++) {
      _off[u] = _dice.both();
      begin(u, v.now[_unison] < 1.5 ? 0 : _dice.unit());
    }
    _fresh = true;
    _was = false;
    _gl.fillRange(0, _most, 0);
    _gr.fillRange(0, _most, 0);
  }

  @override
  bool wide(Voice v) {
    final s = v.now;
    return s[_level] > 0 &&
        (s[_pan] != 0 || (s[_unison] > 1.5 && s[_spread] > 0));
  }

  @override
  void add(Voice v, Float64List l, Float64List r) {
    final s = v.now, level = s[_level];
    if (level <= 0 && !_was) return;
    final n = s[_unison].round(), wander = s[_loose];
    ready(
      v,
      v.key + s[_semis] + s[_cents] / 100 + wander * 0.09 * _drift.next(v.dt),
    );
    final each = level / math.sqrt(n);
    final stereo = !identical(l, r);
    for (var u = 0; u < _most; u++) {
      if (u >= n) {
        _gl[u] = _gr[u] = 0;
        continue;
      }
      final place = n == 1 ? 0.0 : 2 * u / (n - 1) - 1;
      final apart = s[_detune] / 100 * place * (0.55 + 0.45 * place.abs());
      final side = n == 1 ? 0.0 : place * s[_spread] * (u.isEven ? 1 : -1);
      copy(v, u, apart + _off[u] * wander * 0.035);
      final p = stereo ? (s[_pan] + side).clamp(-1.0, 1.0) : 0.0;
      final tl = each * math.sqrt(1 - p), tr = each * math.sqrt(1 + p);
      var gl = _fresh ? tl : _gl[u], gr = _fresh ? tr : _gr[u];
      final dl = (tl - gl) / _block, dr = (tr - gr) / _block;
      final x = _out;
      for (var k = 0; k < _block; k++) {
        gl += dl;
        l[k] += x[k] * gl;
      }
      if (stereo) {
        for (var k = 0; k < _block; k++) {
          gr += dr;
          r[k] += x[k] * gr;
        }
      }
      _gl[u] = tl;
      _gr[u] = tr;
    }
    _fresh = false;
    _was = level > 0;
  }
}

/// One wiring: for each operator the ones that shake it (always later
/// ones), and the ones that are heard.
class FmWiring {
  const FmWiring(this.into, this.heard);

  final List<List<int>> into;
  final List<int> heard;
}

/// In the order of [fmWirings]; operators count from 0 here.
const fmWiring = [
  FmWiring(
    [
      [1],
      [],
      [3],
      [],
      [5],
      [],
    ],
    [0, 2, 4],
  ),
  FmWiring(
    [
      [1],
      [2],
      [],
      [4],
      [5],
      [],
    ],
    [0, 3],
  ),
  FmWiring(
    [
      [1],
      [2],
      [3],
      [4],
      [5],
      [],
    ],
    [0],
  ),
  FmWiring(
    [
      [1],
      [2],
      [3],
      [],
      [5],
      [],
    ],
    [0, 4],
  ),
  FmWiring(
    [
      [1, 2, 3],
      [],
      [],
      [],
      [5],
      [],
    ],
    [0, 4],
  ),
  FmWiring(
    [
      [1, 2, 3, 4, 5],
      [],
      [],
      [],
      [],
      [],
    ],
    [0],
  ),
  FmWiring(
    [
      [3],
      [3],
      [3],
      [4],
      [5],
      [],
    ],
    [0, 1, 2],
  ),
  FmWiring(
    [
      [1],
      [2, 3],
      [],
      [],
      [5],
      [],
    ],
    [0, 4],
  ),
  FmWiring(
    [
      [1],
      [],
      [],
      [],
      [],
      [],
    ],
    [0, 2, 3, 4, 5],
  ),
  FmWiring([[], [], [], [], [], []], [0, 1, 2, 3, 4, 5]),
];

final _sine = () {
  final t = Float64List(4097);
  for (var i = 0; i < t.length; i++) {
    t[i] = math.sin(2 * math.pi * i / 4096);
  }
  return t;
}();

/// Six operators, each a sine with its own envelope.
class FmSource extends _Stacked {
  FmSource()
    : super(
        Settings.at('fm.level'),
        Settings.at('fm.semis'),
        Settings.at('fm.cents'),
        Settings.at('fm.pan'),
        40503,
      );

  static final _wiring = Settings.at('fm.wiring');
  static final _depth = Settings.at('fm.depth');
  static final _back = Settings.at('fm.feedback');
  static final _keys = Settings.at('fm.keys');
  static final _lfo = Settings.at('fm.lfo');
  static final _op = [for (var i = 1; i < 7; i++) Settings.at('op$i.level')];
  // Their places after the operator's level.
  static const _ratio = 1, _fine = 2, _off100 = 3, _fixed = 4, _touch = 5;
  static const _times = 6;

  static const _count = 6;

  // One set for all voices: they play one after another.
  static final _wave = [for (var i = 0; i < _count; i++) Float64List(_block)];
  static final _shake = Float64List(_block);

  final _env = [for (var i = 0; i < _count; i++) Envelope()];
  final _phase = Float64List(_count * _most);
  final _last = Float64List(_count * _most);
  final _a = Float64List(_count), _b = Float64List(_count);
  final _raw = Float64List(_count), _hz = Float64List(_count);
  final _wideHz = Float64List(_count);
  final _y1 = Float64List(_most), _y2 = Float64List(_most);
  double _fb0 = 0, _fb = 0;
  int _wired = 0;

  @override
  void start(Voice v) {
    super.start(v);
    for (final e in _env) {
      e
        ..cut()
        ..start();
    }
    _a.fillRange(0, _count, 0);
    _b.fillRange(0, _count, 0);
    _y1.fillRange(0, _most, 0);
    _y2.fillRange(0, _most, 0);
    _wired = v.now[_wiring].round();
    _fb = _fb0 = v.now[_back];
  }

  @override
  void begin(int u, double turn) {
    for (var i = 0; i < _count; i++) {
      _phase[i * _most + u] = turn;
      _last[i * _most + u] = 0;
    }
  }

  @override
  void skip(Voice v) {
    if (v.now[_level] > 0) ready(v, v.key);
    _was = false;
  }

  @override
  void ready(Voice v, double key) {
    final s = v.now;
    if (!v.down) {
      for (final e in _env) {
        e.stop();
      }
    }
    // Rewired while it sounds: what was heard fades in from nothing.
    final w = s[_wiring].round();
    if (w != _wired) {
      _wired = w;
      _a.fillRange(0, _count, 0);
      _b.fillRange(0, _count, 0);
    }
    final wiring = fmWiring[w];
    final depth =
        s[_depth] *
        math.max(0, 1 + s[_lfo] * v.moves[Moves.lfo2]) *
        math.pow(2, -s[_keys] * (key - 60) / 14);
    final f0 = hz(key);
    final part = 1 / math.sqrt(wiring.heard.length);
    _a.setAll(0, _b);
    for (var i = 0; i < _count; i++) {
      final p = _op[i];
      final e = _env[i]
        ..attack = s[p + _times]
        ..decay = s[p + _times + 1]
        ..sustain = s[p + _times + 2]
        ..release = s[p + _times + 3];
      final loud =
          e.next(v.dt) *
          (1 - s[p + _touch] * (1 - v.moves[Moves.velocity])) *
          s[p];
      final ratio = (s[p + _ratio] < 0.5 ? 0.5 : s[p + _ratio]) + s[p + _fine];
      _hz[i] = s[p + _fixed] > 0.5
          ? ratio * 100
          : f0 * ratio * math.pow(2, s[p + _off100] / 1200);
      // Heard: its loudness. Shaking: how many turns it pushes.
      _raw[i] = wiring.heard.contains(i)
          ? loud * part
          : math.min(loud * s[p] * depth * 1.9, 4.0);
    }
    // Where an operator's shaking would reach so high that it folded back
    // into hearing, it is shaken less.
    final limit = v.rate * 0.68;
    _fb0 = _fb;
    _fb = s[_back];
    for (var i = _count - 1; i >= 0; i--) {
      final f = _hz[i];
      var wide = f;
      if (i == _count - 1 && _fb > 0) {
        // Fed back it is a buzz: some twenty harmonics that count.
        final most = ((limit * 0.8 / f) - 1) / 20;
        _fb = math.min(_fb, math.max(0, most));
        wide = f * (1 + 20 * _fb);
      }
      var push = 0.0, over = 0.0;
      for (final m in wiring.into[i]) {
        if (_raw[m] <= 0) continue;
        push += _raw[m] * 2 * math.pi * _wideHz[m];
        over = math.max(over, 2 * _wideHz[m]);
      }
      if (push > 0) {
        final fit = _fits(f, push, over / 2, v.rate * 0.77);
        for (final m in wiring.into[i]) {
          // One that shakes several keeps to the strictest of them.
          _raw[m] *= fit;
        }
        wide = f + push * fit + over;
      }
      _wideHz[i] = wide;
    }
    for (var i = 0; i < _count; i++) {
      // Above hearing it would only fold.
      _b[i] = _hz[i] > v.rate * 0.45 ? 0 : _raw[i];
    }
  }

  /// How much of a [push] (its width in Hz) by something as high as [by]
  /// a tone of [f] can take before what is left past [limit] counts: its
  /// overtones reach the push and then some, the more the harder it is.
  static double _fits(double f, double push, double by, double limit) {
    bool over(double k) =>
        f + push * k + by * (1 + 3.2 * math.pow(push * k / by, 1 / 3)) > limit;
    if (!over(1)) return 1;
    var low = 0.0, high = 1.0;
    for (var i = 0; i < 9; i++) {
      final mid = (low + high) / 2;
      over(mid) ? high = mid : low = mid;
    }
    return low;
  }

  @override
  void copy(Voice v, int u, double apart) {
    final wiring = fmWiring[_wired];
    final bent = math.pow(2, apart / 12) / v.rate;
    final sine = _sine, out = _out..fillRange(0, _block, 0);
    for (var i = _count - 1; i >= 0; i--) {
      final at = i * _most + u;
      final to = math.min(_hz[i] * bent, 0.5);
      final from = _last[at] == 0 ? to : _last[at];
      _last[at] = to;
      final x = _wave[i];
      var phase = _phase[at];
      final a = _a[i], b = _b[i];
      if (a == 0 && b == 0) {
        phase += _block * (from + to) / 2;
        _phase[at] = phase - phase.floorToDouble();
        x.fillRange(0, _block, 0);
        continue;
      }
      final df = (to - from) / _block, da = (b - a) / _block;
      var inc = from, g = a;
      final into = wiring.into[i];
      if (i == _count - 1 && (_fb > 0 || _fb0 > 0)) {
        var y1 = _y1[u], y2 = _y2[u], fb = _fb0 * 0.13;
        final dfb = (_fb - _fb0) * 0.13 / _block;
        for (var k = 0; k < _block; k++) {
          inc += df;
          g += da;
          fb += dfb;
          phase += inc;
          final t = (phase + 64 + fb * (y1 + y2)) * 4096;
          final j = t.toInt(), q = j & 4095;
          y2 = y1;
          y1 = sine[q] + (sine[q + 1] - sine[q]) * (t - j);
          x[k] = y1 * g;
        }
        _y1[u] = y1;
        _y2[u] = y2;
      } else if (into.isEmpty) {
        for (var k = 0; k < _block; k++) {
          inc += df;
          g += da;
          phase += inc;
          final t = phase * 4096;
          final j = t.toInt(), q = j & 4095;
          x[k] = (sine[q] + (sine[q + 1] - sine[q]) * (t - j)) * g;
        }
      } else {
        var by = _wave[into[0]];
        if (into.length > 1) {
          _shake.setAll(0, by);
          by = _shake;
          for (var m = 1; m < into.length; m++) {
            final w = _wave[into[m]];
            for (var k = 0; k < _block; k++) {
              by[k] += w[k];
            }
          }
        }
        for (var k = 0; k < _block; k++) {
          inc += df;
          g += da;
          phase += inc;
          final t = (phase + 64 + by[k]) * 4096;
          final j = t.toInt(), q = j & 4095;
          x[k] = (sine[q] + (sine[q + 1] - sine[q]) * (t - j)) * g;
        }
      }
      _phase[at] = phase - phase.floorToDouble();
    }
    for (final i in wiring.heard) {
      final x = _wave[i];
      for (var k = 0; k < _block; k++) {
        out[k] += x[k];
      }
    }
  }
}

/// A wave that melts from one shape into another.
class MorphSource extends _Stacked {
  MorphSource()
    : super(
        Settings.at('morph.level'),
        Settings.at('morph.semis'),
        Settings.at('morph.cents'),
        Settings.at('morph.pan'),
        90001,
      );

  static final _set = Settings.at('morph.wave');
  static final _place = Settings.at('morph.place');
  static final _menv = Settings.at('morph.menv');
  static final _lfo = Settings.at('morph.lfo');
  static final _touch = Settings.at('morph.velocity');

  final _phase = Float64List(_most), _last = Float64List(_most);
  late MorphWaves _waves;
  double _from = 0, _to = 0, _key = 60;

  @override
  void begin(int u, double turn) {
    _phase[u] = turn;
    _last[u] = 0;
  }

  @override
  void ready(Voice v, double key) {
    final s = v.now;
    _waves = MorphWaves.of(s[_set].round());
    _key = key;
    _from = _to;
    _to =
        (s[_place] +
                s[_menv] * v.third +
                s[_lfo] * v.moves[Moves.lfo1] +
                s[_touch] * v.moves[Moves.velocity])
            .clamp(0.0, 1.0);
    if (_fresh) _from = _to;
  }

  @override
  void copy(Voice v, int u, double apart) {
    final to = math.min(hz(_key + apart) / v.rate, 0.45);
    final from = _last[u] == 0 ? to : _last[u];
    _last[u] = to;
    _phase[u] = _waves.render(_out, _phase[u], from, to, _from, _to);
  }
}

/// A string worked out as it moves: a push runs along it, turns at the ends
/// and comes back a little weaker and duller each time. Beside it, the box
/// it is mounted on.
class StringSource extends _Stacked {
  StringSource()
    : super(
        Settings.at('string.level'),
        Settings.at('string.semis'),
        Settings.at('string.cents'),
        Settings.at('string.pan'),
        120011,
      );

  static final _ring = Settings.at('string.ring');
  static final _bright = Settings.at('string.bright');
  static final _hard = Settings.at('string.hard');
  static final _touch = Settings.at('string.velocity');
  static final _where = Settings.at('string.place');
  static final _stiff = Settings.at('string.stiff');
  static final _scratch = Settings.at('string.scratch');
  static final _air = Settings.at('string.air');
  static final _body = Settings.at('string.body');
  static final _size = Settings.at('string.size');

  final _strings = List<_String?>.filled(_most, null);
  double _key = 60;

  @override
  void begin(int u, double turn) => _strings[u]?.fresh = true;

  @override
  void ready(Voice v, double key) => _key = key;

  @override
  void copy(Voice v, int u, double apart) {
    final s = v.now, key = _key + apart;
    (_strings[u] ??= _String()).run(
      _out,
      rate: v.rate,
      f: hz(key),
      // Long strings ring longer: twice as long two octaves down.
      ring: s[_ring] * math.pow(2, (60 - key) / 24),
      bright: s[_bright],
      hard: (s[_hard] + s[_touch] * (v.touch - 1)).clamp(0.0, 1.0),
      place: s[_where],
      stiff: s[_stiff],
      scratch: s[_scratch],
      air: s[_air],
      body: s[_body],
      size: s[_size],
      dice: _dice,
    );
  }
}

class _String {
  static const _bends = 4;

  bool fresh = true;

  /// What is on the string, and the push that comes back from its near end.
  final _line = Float64List(_long), _back = Float64List(_long);
  final _ax = Float64List(_bends), _ay = Float64List(_bends);
  final _box = _Box();
  int _at = 0, _age = 0;

  /// Samples since it last moved enough to matter.
  int _still = 0;
  double _way = 0, _lost = 0, _p1 = 0, _p2 = 0;

  void run(
    Float64List out, {
    required double rate,
    required double f,
    required double ring,
    required double bright,
    required double hard,
    required double place,
    required double stiff,
    required double scratch,
    required double air,
    required double body,
    required double size,
    required Dice dice,
  }) {
    if (fresh) {
      _line.fillRange(0, _long, 0);
      _back.fillRange(0, _long, 0);
      _ax.fillRange(0, _bends, 0);
      _ay.fillRange(0, _bends, 0);
      _box.clear();
      _at = _age = _still = 0;
      _way = _lost = _p1 = _p2 = 0;
    }
    final round = (rate / f).clamp(12.0, _long - 16.0);
    // One that has died away is left alone until it is blown.
    if (air <= 0 && _still > round + _block) {
      out.fillRange(0, _block, 0);
      return;
    }
    final w = 2 * math.pi / round;

    // How much is left after one time there and back: of the lowest tone,
    // and of one high up.
    double left(double seconds) =>
        math.pow(10, -3 * round / (rate * seconds)).toDouble();
    final all = left(ring);
    final high = math.min(math.max(5000.0, 4 * rate / round), rate * 0.3);
    final h = (left(ring * math.pow(10, -3 * (1 - bright))) / all).clamp(
      0.02,
      0.99999,
    );
    double dulls(double g, double w) {
      final b = (1 - g * g * math.cos(w)) / (1 - g * g);
      return b - math.sqrt(math.max(b * b - 1, 0));
    }

    // Never so dull that the lowest tone could not last as long as it should.
    final a = math.min(dulls(h, 2 * math.pi * high / rate), dulls(all, w));
    // What that takes from the lowest tone itself is given back.
    final own = (1 - a) / math.sqrt(1 + a * a - 2 * a * math.cos(w));
    final keep = math.min(all / own, 0.99999) * (1 - a);

    // A stiff string is quicker for high tones than for low ones: all-pass
    // filters hold the low ones up. They are part of the way round.
    final slow = math.max(0.5 * stiff * round / _bends, 1.0);
    final c = (1 - slow) / (1 + slow);
    final bent = stiff <= 0
        ? 0.0
        : _bends *
              (1 - 2 * math.atan(c * math.sin(w) / (1 + c * math.cos(w))) / w);
    final dull = math.atan2(a * math.sin(w), 1 - a * math.cos(w)) / w;
    final to = math.max(round - bent - dull, 4.0);
    var way = _way == 0 ? to : _way;
    final dw = (to - way) / _block;
    _way = to;
    final near = math.max(1, (round * place).round());

    // The push: a thump as sharp as what hits it is hard, as loud whatever
    // its sharpness; then breath, if there is any.
    final tones = math.min(
      math.pow(2, 0.6 + hard * 6.4).toDouble(),
      math.max(12000 * round / rate, 1.5),
    );
    final k = 1 - math.exp(-w * tones), q2 = (1 - k) * (1 - k);
    final power = k * k * k * k * (1 + q2) / math.pow(1 - q2, 3);
    final hit = 0.8 * math.sqrt(round / power) * math.pow(tones, -0.2);
    final breath = air <= 0
        ? 0.0
        : air * 1.6 * math.sqrt(1 - all * all) / math.sqrt(k + 1e-4);
    final fades = math.exp(-1 / (rate * 0.004));
    var rough = scratch <= 0 || _age > rate * 0.06
        ? 0.0
        : scratch * 0.4 * math.pow(fades, _age);

    if (body > 0) _box.tune(size, rate);
    var top = 0.0;
    for (var n = 0; n < _block; n++) {
      var push = fresh && n == 0 ? hit : 0.0;
      if (breath > 0) push += breath * dice.both();
      _p1 += k * (push - _p1);
      _p2 += k * (_p1 - _p2);
      var x = _p2;
      if (rough > 1e-6) {
        x += rough * dice.both();
        rough *= fades;
      }
      _back[(_at + near) & _mask] -= x;
      x += _back[_at];
      _back[_at] = 0;

      way += dw;
      var y = _ago(_line, _at, way);
      _lost = keep * y + a * _lost;
      y = _lost;
      if (stiff > 0) {
        for (var i = 0; i < _bends; i++) {
          final z = c * (y - _ay[i]) + _ax[i];
          _ax[i] = y;
          _ay[i] = z;
          y = z;
        }
      }
      y += x;
      _line[_at] = y;
      if (y > top || -y > top) top = y.abs();
      _at = (_at + 1) & _mask;

      if (body > 0) y = y * (1 - 0.6 * body) + _box.answer(y) * body;
      out[n] = y;
    }
    _still = top < 1e-9 ? _still + _block : 0;
    // Nothing so small that the processor slows down over it.
    if (_p1.abs() < 1e-20) _p1 = 0;
    if (_p2.abs() < 1e-20) _p2 = 0;
    _age += _block;
    fresh = false;
  }
}

const _long = 8192, _mask = _long - 1;

/// What was written on [line] [way] samples ago, between them too, when
/// the next goes to [at].
double _ago(Float64List line, int at, double way) {
  final whole = way.floor();
  final t = way - whole;
  final y0 = line[(at - whole + 1) & _mask];
  final y1 = line[(at - whole) & _mask];
  final y2 = line[(at - whole - 1) & _mask];
  final y3 = line[(at - whole - 2) & _mask];
  return y0 * (-t * (t - 1) * (t - 2) / 6) +
      y1 * ((t + 1) * (t - 1) * (t - 2) / 2) +
      y2 * (-(t + 1) * t * (t - 2) / 2) +
      y3 * ((t + 1) * t * (t - 1) / 6);
}

/// The wooden box an instrument is built on.
class _Box {
  /// The box: where it answers, how sharply and how much.
  static const _tones = [
    (102.0, 9.0, 1.0),
    (204.0, 11.0, 0.9),
    (395.0, 8.0, 0.55),
    (760.0, 6.0, 0.4),
    (1750.0, 4.0, 0.3),
    (3100.0, 3.0, 0.22),
  ];

  final _b1 = Float64List(_tones.length), _b2 = Float64List(_tones.length);
  final _c1 = Float64List(_tones.length), _c2 = Float64List(_tones.length);
  final _cg = Float64List(_tones.length);
  double _size = -1;

  void clear() {
    _b1.fillRange(0, _tones.length, 0);
    _b2.fillRange(0, _tones.length, 0);
  }

  void tune(double size, double rate) {
    if (_size == size) return;
    _size = size;
    for (final (i, (at, q, much)) in _tones.indexed) {
      final x = 2 * math.pi * math.min(at / size, rate * 0.2) / rate;
      final r = math.exp(-x / (2 * q));
      _c1[i] = 2 * r * math.cos(x);
      _c2[i] = -r * r;
      _cg[i] = much * (1 - r * r) * 2.2;
    }
  }

  double answer(double y) {
    var o = 0.0;
    for (var i = 0; i < _tones.length; i++) {
      final z = y + _c1[i] * _b1[i] + _c2[i] * _b2[i];
      o += _cg[i] * (z - _b2[i]);
      _b2[i] = _b1[i];
      _b1[i] = z;
    }
    return o;
  }
}

/// A bowed string or a blown pipe, worked out as it sounds: what the
/// player puts in meets what comes back from the far end, so it speaks,
/// leans in and roughens as those do.
class BlowSource extends _Stacked {
  BlowSource()
    : super(
        Settings.at('blow.level'),
        Settings.at('blow.semis'),
        Settings.at('blow.cents'),
        Settings.at('blow.pan'),
        150001,
      );

  static final _kind = Settings.at('blow.kind');
  static final _push = Settings.at('blow.push');
  static final _touch = Settings.at('blow.velocity');
  static final _start = Settings.at('blow.start');
  static final _where = Settings.at('blow.place');
  static final _bright = Settings.at('blow.bright');
  static final _air = Settings.at('blow.air');
  static final _body = Settings.at('blow.body');
  static final _size = Settings.at('blow.size');

  final _pipes = List<_Pipe?>.filled(_most, null);
  double _key = 60;

  @override
  void begin(int u, double turn) => _pipes[u]?.fresh = true;

  @override
  void ready(Voice v, double key) => _key = key;

  @override
  void copy(Voice v, int u, double apart) {
    final s = v.now;
    (_pipes[u] ??= _Pipe()).run(
      _out,
      kind: s[_kind].round(),
      rate: v.rate,
      f: hz(_key + apart),
      push: (s[_push] + s[_touch] * (v.touch - 1)).clamp(0.0, 1.0),
      start: s[_start],
      place: s[_where],
      bright: s[_bright],
      air: s[_air],
      body: s[_body],
      size: s[_size],
      dice: _dice,
    );
  }
}

class _Pipe {
  bool fresh = true;

  /// The two ways the wave runs, and what comes out at the end.
  final _far = Float64List(_long), _near = Float64List(_long);
  final _open = Float64List(_long);
  final _box = _Box();
  int _at = 0;
  double _way = 0, _split = 0, _push = 0, _up = 0;
  double _lost = 0, _mid = 0, _out = 0, _hiss = 0, _last = 0, _bias = 0;

  void run(
    Float64List out, {
    required int kind,
    required double rate,
    required double f,
    required double push,
    required double start,
    required double place,
    required double bright,
    required double air,
    required double body,
    required double size,
    required Dice dice,
  }) {
    if (fresh) {
      for (final l in [_far, _near, _open]) {
        l.fillRange(0, _long, 0);
      }
      _box.clear();
      _at = 0;
      _way = _up = _lost = _mid = _out = _hiss = _last = _bias = 0;
      _push = push;
      fresh = false;
    }
    final round = (rate / f).clamp(16.0, _long / 2), w = 2 * math.pi / round;
    // Brass played softly is dark.
    final shine = kind == 3 ? bright * (0.1 + 0.9 * push) : bright;
    final top = math.min(
      math.max(1200 * math.pow(8, shine), f * (3 + 5 * shine)),
      rate * 0.4,
    );
    final a = math.exp(-2 * math.pi * top / rate);
    final dull = math.atan2(a * math.sin(w), 1 - a * math.cos(w)) / w;

    // Where it is bowed or blown, as far as each still sounds there. The
    // flute's is how far the air has to jump, which also bends it: that
    // is taken back out.
    final where = ((place - 0.02) / 0.48).clamp(0.0, 1.0);
    final split = kind == 2
        ? 0.475 + 0.15 * where
        : math.max(
            const [0.02, 0.1, 0, 0.16][kind] +
                const [0.48, 0.4, 0, 0.3][kind] * where,
            // Too few samples on the short side and it won't catch.
            math.min(14 / round, 0.4),
          );
    // The flute's middle is held still, which hurries its lowest notes.
    final to = kind == 2
        ? (round - dull) * math.pow(2, (0.5 - split) * 880 / 1200) +
              0.6 +
              0.2 * dull +
              0.27 * math.atan(70 / (rate * w)) / w
        : round - dull;
    var way = _way == 0 ? to : _way, cut = _way == 0 ? split : _split;
    final dw = (to - way) / _block, dc = (split - cut) / _block;
    _way = to;
    _split = split;
    final dp = (push - _push) / _block;
    final rise = 1 / (rate * math.max(start, 0.002));
    final slow = 70 / rate, soft = 1 - math.exp(-2 * math.pi * 6000 / rate);
    // Nothing under the note itself is let out, or its start would thump.
    final under = w * 0.25;
    final steep = kind == 3 ? round * 0.16 : 0.0;
    final gain = const [1.5, 1.2, 0.62, 1.2][kind];
    if (body > 0) _box.tune(size, rate);

    for (var n = 0; n < _block; n++) {
      way += dw;
      cut += dc;
      _push += dp;
      if (_up < 1) _up = math.min(1, _up + rise);
      final up = _up * _up * (3 - 2 * _up);
      if (air > 0) _hiss += soft * (dice.both() - _hiss);
      final rough = 1 + air * 1.1 * _hiss;
      var y = 0.0;
      switch (kind) {
        case 2:
          _lost = (1 - a) * _ago(_far, _at, way) + a * _lost;
          _mid += (_lost - _mid) * slow;
          final back = _lost - _mid;
          _near[(_at - 1) & _mask] =
              (0.9 + 0.35 * _push) * up * rough - 0.5 * back;
          final jet = _ago(_near, _at, math.max(way * cut, 2));
          y = (jet * (jet * jet - 1)).clamp(-1.0, 1.0) + 0.5 * back;
          _far[_at] = y;
        default:
          _lost = (1 - a) * _ago(_far, _at, math.max(cut * way, 2)) + a * _lost;
          final bridge = -0.985 * _lost;
          final nut = -_ago(_near, _at, math.max((1 - cut) * way, 2));
          final apart = (0.05 + 0.3 * _push) * up * rough - bridge - nut;
          final d = (apart * (5 - 4 * _push)).abs() + 0.75, d2 = d * d;
          final grip = apart * (1 / (d2 * d2)).clamp(0.01, 0.98);
          _near[_at] = bridge + grip;
          _far[_at] = nut + grip;
          // A string is heard at its bridge, a pipe at its mouth.
          y = kind == 0 ? nut + grip : bridge + nut + grip;
      }
      // Off its middle again.
      _out += (y - _out) * under;
      y -= _out;
      if (steep > 0) {
        // A loud wave in a long tube overtakes itself: its fronts get
        // steep, and that is the blare.
        _open[_at] = y;
        y = _ago(
          _open,
          _at,
          (steep * (1.3 - 2.4 * _push * _last)).clamp(2.0, _long / 2),
        );
        _last = y.clamp(-0.5, 0.5);
        _bias += (y - _bias) * under;
        y -= _bias;
      }
      _at = (_at + 1) & _mask;
      if (body > 0) y = y * (1 - 0.6 * body) + _box.answer(y) * body;
      out[n] = y * gain;
    }
    _push = push;
  }
}
