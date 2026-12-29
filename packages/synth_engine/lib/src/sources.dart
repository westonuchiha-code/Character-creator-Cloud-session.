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
