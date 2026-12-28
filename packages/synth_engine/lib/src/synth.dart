// The instrument: voices played at twice the output rate, brought down
// together, then the effects.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fx_kit/fx_kit.dart';

import 'filter.dart';
import 'motion.dart';
import 'oscillator.dart';
import 'params.dart';
import 'patch.dart';
import 'recording.dart';
import 'space.dart';
import 'wav.dart';

/// Output samples between two looks at the envelopes and controls.
const step = 16;
const _over = step * 2;
const _most = 8; // unison

/// A sound source inside a voice. New kinds (FM, morphing waves, sampled
/// instruments) are added as another of these: everything after it, the
/// filter, envelopes and effects, stays the same.
abstract class Source {
  void start(Voice v);

  /// Adds [_over] samples to [l] and [r] (the same list when the sound
  /// is not stereo).
  void add(Voice v, Float64List l, Float64List r);
}

/// A sound's controls read once, so a voice needn't look them up.
class Settings {
  Settings(Patch p, this.recording)
    : _v = Float64List.fromList([for (final q in params) p[q.id]]);

  final Float64List _v;
  final Recording? recording;
  static final Map<String, int> _place = {
    for (final (i, p) in params.indexed) p.id: i,
  };
  static int at(String id) => _place[id]!;
  double operator [](int i) => _v[i];
}

final _pWave = [for (var i = 1; i < 4; i++) Settings.at('osc$i.wave')];
final _pLevel = [for (var i = 1; i < 4; i++) Settings.at('osc$i.level')];
final _pSemis = [for (var i = 1; i < 4; i++) Settings.at('osc$i.semis')];
final _pCents = [for (var i = 1; i < 4; i++) Settings.at('osc$i.cents')];
final _pWidth = [for (var i = 1; i < 4; i++) Settings.at('osc$i.width')];
final _pPan = [for (var i = 1; i < 4; i++) Settings.at('osc$i.pan')];
final _pSync = Settings.at('osc2.sync');
final _pSub = Settings.at('mix.sub'), _pNoise = Settings.at('mix.noise');
final _pColour = Settings.at('mix.colour'), _pRing = Settings.at('mix.ring');
final _pCross = Settings.at('mix.cross');
final _pUnison = Settings.at('voice.unison');
final _pDetune = Settings.at('voice.detune');
final _pSpread = Settings.at('voice.spread');
final _pGlide = Settings.at('voice.glide'),
    _pDrift = Settings.at('voice.drift');
final _pBend = Settings.at('voice.bend'), _pVel = Settings.at('voice.velocity');
final _pType = Settings.at('filter.type'), _pCut = Settings.at('filter.cutoff');
final _pRes = Settings.at('filter.resonance');
final _pDrive = Settings.at('filter.drive');
final _pFenv = Settings.at('filter.envelope');
final _pFvel = Settings.at('filter.velocity');
final _pKeys = Settings.at('filter.keys');
final _pEnv = [
  for (final e in const ['amp', 'fenv', 'menv']) Settings.at('$e.attack'),
];
final _pMpitch = Settings.at('menv.pitch'), _pMosc2 = Settings.at('menv.osc2');
final _pMcross = Settings.at('menv.cross');
final _pMnoise = Settings.at('menv.noise');
final _pLfo = [Settings.at('lfo1.shape'), Settings.at('lfo2.shape')];
final _pRec = Settings.at('rec.level'), _pRoot = Settings.at('rec.root');
final _pRsemis = Settings.at('rec.semis'), _pRkeys = Settings.at('rec.keys');
final _pCopies = Settings.at('rec.copies'), _pApart = Settings.at('rec.apart');

/// Three oscillators, sub, noise, ring and cross mod, stacked in unison.
class AnalogSource implements Source {
  AnalogSource(this._dice)
    : _osc = [for (var i = 0; i < 3 * _most; i++) Oscillator(_over)],
      _sub = Oscillator(_over),
      _drift = [for (var i = 0; i < 3; i++) Drift(_dice)];

  final Dice _dice;
  final List<Oscillator> _osc;
  final Oscillator _sub;
  final List<Drift> _drift;
  final _off = Float64List(3 * _most);
  final _last = Float64List(3 * _most + 1);
  final _width = Float64List(3);
  final _a = Float64List(_over),
      _b = Float64List(_over),
      _c = Float64List(_over);
  double _dark = 0, _dark2 = 0, _noise = -1, _ring = -1;
  bool _fresh = true;

  @override
  void start(Voice v) {
    for (final o in _osc) {
      o.reset(_dice.unit());
    }
    _sub.reset(_dice.unit());
    for (final d in _drift) {
      d.start();
    }
    for (var i = 0; i < _off.length; i++) {
      _off[i] = _dice.both();
    }
    _fresh = true;
    _dark = _dark2 = 0;
    _noise = _ring = -1;
  }

  @override
  void add(Voice v, Float64List l, Float64List r) {
    final s = v.set;
    final stereo = !identical(l, r);
    final n = s[_pUnison].round();
    final wander = s[_pDrift];
    final ring = s[_pRing];
    final cross = (s[_pCross] + s[_pMcross] * v.third).clamp(0.0, 1.0);
    final on = [
      s[_pLevel[0]] > 0 || ring > 0,
      s[_pLevel[1]] > 0 || ring > 0,
      s[_pLevel[2]] > 0 || cross > 0,
    ];
    final sync = s[_pSync] > 0.5 && on[1];
    final tune = Float64List(3), wide = Float64List(3);
    for (var o = 0; o < 3; o++) {
      tune[o] =
          v.key +
          s[_pSemis[o]] +
          s[_pCents[o]] / 100 +
          (o == 1 ? s[_pMosc2] * v.third : 0) +
          wander * 0.09 * _drift[o].next(v.dt);
      wide[o] = (s[_pWidth[o]] + v.width).clamp(0.03, 0.97);
      if (_fresh) _width[o] = wide[o];
    }
    final each = 1 / math.sqrt(n);
    for (var u = 0; u < n; u++) {
      final place = n == 1 ? 0.0 : 2 * u / (n - 1) - 1;
      // Closer together in the middle, as a player would tune them.
      final apart = s[_pDetune] / 100 * place * (0.55 + 0.45 * place.abs());
      final side = n == 1 ? 0.0 : place * s[_pSpread] * (u.isEven ? 1 : -1);
      double inc(int o) {
        final i = o * _most + u;
        return hz(tune[o] + apart + _off[i] * wander * 0.035) / v.rate;
      }

      // 3 first (it shakes 1), then 1 (it restarts 2), then 2.
      for (final o in const [2, 0, 1]) {
        if (!on[o] && !(o == 0 && sync)) continue;
        final i = o * _most + u;
        final to = inc(o), from = _fresh || _last[i] == 0 ? to : _last[i];
        _last[i] = to;
        final out = o == 0
            ? _a
            : o == 1
            ? _b
            : _c;
        _osc[i].render(
          out,
          _over,
          s[_pWave[o]].round(),
          from,
          to,
          _width[o],
          wide[o],
          shake: o == 0 && cross > 0 ? _c : null,
          shakeBy: cross * cross * 6,
          master: o == 1 && sync ? _osc[u] : null,
        );
        final level = s[_pLevel[o]] * each;
        if (level <= 0) continue;
        if (stereo) {
          final p = (s[_pPan[o]] + side).clamp(-1.0, 1.0);
          final gl = level * math.sqrt(1 - p), gr = level * math.sqrt(1 + p);
          for (var k = 0; k < _over; k++) {
            l[k] += out[k] * gl;
            r[k] += out[k] * gr;
          }
        } else {
          for (var k = 0; k < _over; k++) {
            l[k] += out[k] * level;
          }
        }
      }
      if (ring > 0 || _ring > 0) {
        final from = _ring < 0 ? ring : _ring;
        for (var k = 0; k < _over; k++) {
          final x = _a[k] * _b[k] * (from + (ring - from) * k / _over) * each;
          l[k] += x;
          if (stereo) r[k] += x;
        }
      }
    }
    _ring = ring;
    _width.setAll(0, wide);
    final sub = s[_pSub];
    if (sub > 0) {
      final to = hz(tune[0] - 12) / v.rate;
      final from = _fresh ? to : _last[3 * _most];
      _last[3 * _most] = to;
      _sub.render(_a, _over, 3, from, to, 0.5, 0.5);
      for (var k = 0; k < _over; k++) {
        l[k] += _a[k] * sub;
        if (stereo) r[k] += _a[k] * sub;
      }
    }
    final noise = (s[_pNoise] + s[_pMnoise] * v.third).clamp(0.0, 1.0);
    if (noise > 0 || _noise > 0) {
      final from = _noise < 0 ? noise : _noise;
      final c = s[_pColour];
      final k1 = 1 - math.exp(-2 * math.pi * 90 * math.pow(222, c) / v.rate);
      // Dark noise is brought up so the knob changes colour, not level.
      final up = 0.9 / math.sqrt(k1 / (2 - k1) + 0.02);
      for (var k = 0; k < _over; k++) {
        final g = (from + (noise - from) * k / _over) * up;
        _dark += (_dice.both() - _dark) * k1;
        l[k] += _dark * g;
        if (stereo) {
          _dark2 += (_dice.both() - _dark2) * k1;
          r[k] += _dark2 * g;
        }
      }
    }
    _noise = noise;
    _fresh = false;
  }
}

/// The owner's recording, up to four layers of it.
class RecordingSource implements Source {
  final _play = [for (var i = 0; i < 4; i++) Player()];
  final _last = Float64List(4);

  @override
  void start(Voice v) {
    final r = v.set.recording;
    for (var i = 0; i < 4; i++) {
      _play[i].stop();
      _last[i] = 0;
      if (r != null && i < v.set[_pCopies].round()) {
        _play[i].start(r, i * 0.0093);
      }
    }
  }

  @override
  void add(Voice v, Float64List l, Float64List r) {
    final s = v.set, rec = s.recording;
    final level = s[_pRec];
    if (rec == null || level <= 0) return;
    final n = s[_pCopies].round();
    final each = level * 1.6 / math.sqrt(n);
    for (var i = 0; i < n; i++) {
      final semis =
          (v.key - s[_pRoot]) * s[_pRkeys] +
          v.moved * (1 - s[_pRkeys]) +
          s[_pRsemis] -
          s[_pApart] * i;
      final to = math
          .min(rec.rate / v.rate * math.pow(2, semis / 12), 8.0)
          .toDouble();
      final from = _last[i] == 0 ? to : _last[i];
      _last[i] = to;
      final p = n == 1 ? 0.0 : (2 * i / (n - 1) - 1) * s[_pSpread];
      _play[i].add(
        l,
        r,
        _over,
        from,
        to,
        each * math.sqrt(1 - p),
        each * math.sqrt(1 + p),
      );
    }
  }
}

double hz(double key) => 440 * math.pow(2, (key - 69) / 12).toDouble();

/// One note sounding.
class Voice {
  Voice(this.rate, int seed) : _dice = Dice(seed) {
    sources = [AnalogSource(_dice), RecordingSource()];
    _lfo = [Lfo(_dice), Lfo(_dice)];
    _wander = Drift(_dice);
  }

  /// The rate voices run at: twice the output's.
  final double rate;
  final Dice _dice;
  late final List<Source> sources;
  late final List<Lfo> _lfo;
  late final Drift _wander;
  final amp = Envelope(), _filterEnv = Envelope(), _third = Envelope();
  final _ladder = [Ladder(), Ladder()], _smooth = [Smooth(), Smooth()];
  final _l = Float64List(_over), _r = Float64List(_over);
  late Settings set;

  double get dt => step * 2 / rate;

  int note = -1;
  bool held = false;
  int age = 0;

  /// Which note this was, counting from the start.
  int order = 0;

  /// The key as it is now, with glide, bend and vibrato; what of that is
  /// movement; the third envelope; the pulse width's movement.
  double key = 60, moved = 0, third = 0, width = 0;
  double _slide = 60,
      _vel = 1,
      _cut = 0,
      _gl = 0,
      _gr = 0,
      _fast = 1,
      _loose = 0;
  double _lastDrive = -1;

  bool get idle => amp.done;

  void start(
    Settings s,
    int n,
    double velocity, {
    double? from,
    bool legato = false,
  }) {
    set = s;
    note = n;
    held = true;
    _vel = velocity;
    if (legato) return;
    _slide = from ?? n.toDouble();
    _fast = 1;
    _loose = _dice.both();
    amp.cut();
    _filterEnv.cut();
    _third.cut();
    amp.start();
    _filterEnv.start();
    _third.start();
    for (final (i, l) in _lfo.indexed) {
      l.start(restart: s[_pLfo[i] + 3] > 0.5);
    }
    _wander.start();
    for (final f in _ladder) {
      f.reset();
    }
    for (final f in _smooth) {
      f.reset();
    }
    _cut = 0;
    _gl = _gr = 0;
    _lastDrive = -1;
    for (final x in sources) {
      x.start(this);
    }
  }

  void stop() {
    held = false;
    amp.stop();
    _filterEnv.stop();
    _third.stop();
  }

  /// Gone within a few milliseconds, to make way for another note.
  void hush() {
    stop();
    _fast = 0;
  }

  /// Adds [_over] samples to the two buses.
  void add(Float64List outL, Float64List outR, double bend, double wheel) {
    final s = set, d = dt;
    final loose = 1 + 0.06 * s[_pDrift] * _loose;
    for (final (i, e) in [amp, _filterEnv, _third].indexed) {
      final p = _pEnv[i];
      e
        ..attack = s[p] * loose
        ..decay = s[p + 1] * loose
        ..sustain = s[p + 2]
        ..release = _fast == 0 ? 0.008 : s[p + 3] * loose;
    }
    final loud = amp.next(d), open = _filterEnv.next(d);
    third = _third.next(d);
    var pitch = 0.0, filter = 0.0, level = 1.0, pan = 0.0;
    width = 0;
    for (var i = 0; i < 2; i++) {
      final p = _pLfo[i];
      final x = _lfo[i].next(d, s[p].round(), s[p + 1], s[p + 2]);
      pitch += x * s[p + 4];
      filter += x * s[p + 5];
      width += x * s[p + 6];
      level *= 1 - s[p + 7] * (0.5 - 0.5 * x);
      pan += x * s[p + 8];
    }
    pitch += wheel * 0.35 * math.sin(age * d * 2 * math.pi * 5.4);
    age++;
    final glide = s[_pGlide];
    _slide = glide <= 0
        ? note.toDouble()
        : _slide + (note - _slide) * (1 - math.exp(-d * 4 / glide));
    moved = pitch + bend * s[_pBend] + s[_pMpitch] * third;
    key = _slide + moved;

    _l.fillRange(0, _over, 0);
    final two =
        (s[_pUnison] > 1 && s[_pSpread] > 0) ||
        s[_pPan[0]] != 0 ||
        s[_pPan[1]] != 0 ||
        s[_pPan[2]] != 0 ||
        s[_pNoise] > 0 ||
        s[_pMnoise] > 0 ||
        (s.recording != null &&
            s[_pRec] > 0 &&
            (s.recording!.stereo || s[_pCopies] > 1));
    final r = two ? _r : _l;
    if (two) _r.fillRange(0, _over, 0);
    for (final x in sources) {
      x.add(this, _l, r);
    }

    // The filter.
    final oct =
        s[_pFenv] * open +
        filter +
        s[_pFvel] * (_vel - 1) * 1 +
        s[_pKeys] * (_slide - 60) / 12 +
        0.12 * s[_pDrift] * _wander.next(d);
    final f = (s[_pCut] * math.pow(2, oct)).clamp(16.0, rate * 0.235);
    final g = math.tan(math.pi * f / rate);
    final g0 = _cut == 0 ? g : _cut;
    _cut = g;
    final type = s[_pType].round(), res = s[_pRes], drive = s[_pDrive];
    final push = 0.22 * math.pow(28, drive);
    final from = _lastDrive < 0 ? push : _lastDrive;
    _lastDrive = push.toDouble();
    final back = 1 / (0.22 * math.pow(28, drive * 0.72));
    for (var c = 0; c < (two ? 2 : 1); c++) {
      final x = c == 0 ? _l : _r;
      for (var i = 0; i < _over; i++) {
        x[i] *= from + (push - from) * i / _over;
      }
      if (type < 4) {
        _ladder[c].run(x, _over, type, g0, g, 4.25 * res);
      } else {
        _smooth[c].run(
          x,
          _over,
          type - 4,
          g0,
          g,
          2 * math.pow(1 - res, 1.6) + 0.012,
        );
      }
    }

    final v = 1 - s[_pVel] * (1 - _vel * _vel);
    final gain = loud * level * v * back * 0.5;
    final p = pan.clamp(-1.0, 1.0);
    final toL = gain * math.sqrt(1 - p), toR = gain * math.sqrt(1 + p);
    final dl = (toL - _gl) / _over, dr = (toR - _gr) / _over;
    var a = _gl, b = _gr;
    for (var i = 0; i < _over; i++) {
      a += dl;
      b += dr;
      outL[i] += _l[i] * a;
      outR[i] += r[i] * b;
    }
    _gl = toL;
    _gr = toR;
  }
}

/// From twice the rate to the rate, with nothing above hearing folding
/// back down.
class _Halve {
  _Halve() {
    const half = _n ~/ 2;
    var sum = 0.0;
    for (var i = 0; i < _n; i++) {
      _h[i] = windowedSinc((i - half) * 1.0, half + 1.0, cut: 0.485, beta: 8.5);
      sum += _h[i];
    }
    for (var i = 0; i < _n; i++) {
      _h[i] /= sum;
    }
  }

  static const _n = 79;
  final _h = Float64List(_n);
  final _x = Float64List(_n - 1 + _over);

  void run(Float64List x, Float32List out, int at, int channel) {
    _x.setRange(_n - 1, _n - 1 + _over, x);
    for (var i = 0; i < step; i++) {
      var s = 0.0;
      final o = i * 2;
      for (var k = 0; k < _n; k++) {
        s += _x[o + k] * _h[k];
      }
      out[(at + i) * 2 + channel] = s;
    }
    _x.setRange(0, _n - 1, _x, _over);
  }
}

class Synth {
  Synth({this.rate = 44100, int seed = 1})
    : _voices = [
        for (var i = 0; i < 20; i++) Voice(rate * 2.0, seed * 131 + i * 7919),
      ],
      _ensemble = Ensemble(rate.toDouble()),
      _room = Room(rate.toDouble()),
      _limiter = Limiter(rate.toDouble()),
      _chain = FxChain(rate.toDouble());

  final int rate;
  final List<Voice> _voices;
  final Ensemble _ensemble;
  final Room _room;
  final Limiter _limiter;
  final FxChain _chain;
  final _halve = [_Halve(), _Halve()];
  final _l = Float64List(_over), _r = Float64List(_over);

  Patch _patch = Patch(name: 'Init');
  Audio? _audio;
  Recording? _recording;
  late Settings _set = Settings(_patch, null);
  final _held = <int>[];
  double _lastKey = -1, _volume = -1;
  int _count = 0;

  /// The pitch bender (-1 to 1) and the modulation wheel (0 to 1).
  double bend = 0, wheel = 0;
  double _bendNow = 0;

  Patch get patch => _patch;
  int get sounding => _voices.where((v) => !v.idle).length;

  /// How far the limiter had to pull down since the start (1: not once).
  double get limited => _limiter.lowest;

  /// Changes the sound; notes already sounding change with it. [audio]
  /// is the recording it uses.
  void use(Patch p, {Audio? audio}) {
    final again =
        !identical(audio, _audio) ||
        Recording.controls.any((c) => p[c] != _patch[c]);
    if (again) {
      _recording = audio == null ? null : Recording.prepare(audio, p);
    }
    _audio = audio;
    _patch = p;
    _set = Settings(p, _recording);
    for (final v in _voices) {
      if (!v.idle) v.set = _set;
    }
    var i = 0;
    EffectSpec fx(EffectKind k, bool on, Map<String, double> v) =>
        EffectSpec(k, values: v, on: on, id: ++i);
    _chain.configure([
      fx(EffectKind.drive, p['dirt.drive'] > 0, {
        'drive': p['dirt.drive'],
        'tone': p['dirt.tone'],
        'level': -p['dirt.drive'] * 0.3,
        'mix': 1,
      }),
      fx(
        EffectKind.eq,
        p['eq.low'] != 0 || p['eq.mid'] != 0 || p['eq.high'] != 0,
        {
          'low': p['eq.low'],
          'mid': p['eq.mid'],
          'midFreq': p['eq.midFreq'],
          'high': p['eq.high'],
        },
      ),
      fx(EffectKind.phaser, p['phaser.mix'] > 0, {
        'rate': p['phaser.rate'],
        'depth': 0.8,
        'feedback': p['phaser.feedback'],
        'mix': p['phaser.mix'],
      }),
      fx(EffectKind.echo, p['echo.mix'] > 0, {
        'time': p['echo.time'] * 1000,
        'feedback': p['echo.feedback'],
        'damp': p['echo.dark'],
        'pingpong': 1,
        'mix': p['echo.mix'],
      }),
    ]);
  }

  void noteOn(int key, double velocity) {
    _held
      ..remove(key)
      ..add(key);
    final most = _patch['voice.notes'].round();
    final from = _patch['voice.glide'] > 0 && _lastKey >= 0 ? _lastKey : null;
    _lastKey = key.toDouble();
    if (most == 1) {
      for (final v in _voices) {
        if (!v.idle && v.held) {
          v.start(_set, key, velocity, legato: true);
          return;
        }
      }
    }
    final live = [
      for (final v in _voices)
        if (!v.idle && v._fast != 0) v,
    ];
    for (final v in live) {
      if (v.note == key) v.stop();
    }
    if (live.length >= most) {
      live.sort((a, b) {
        if (a.held != b.held) return a.held ? 1 : -1;
        return a.order.compareTo(b.order);
      });
      for (var i = 0; i <= live.length - most; i++) {
        live[i].hush();
      }
    }
    var free = _voices.where((v) => v.idle).firstOrNull;
    free ??= (List.of(
      _voices,
    )..sort((a, b) => a.amp.value.compareTo(b.amp.value))).first;
    free
      ..start(_set, key, velocity, from: from)
      ..order = _count++;
  }

  void noteOff(int key) {
    _held.remove(key);
    if (_patch['voice.notes'].round() == 1 && _held.isNotEmpty) {
      for (final v in _voices) {
        if (v.held && v.note == key) {
          v.note = _held.last;
          _lastKey = v.note.toDouble();
          return;
        }
      }
    }
    for (final v in _voices) {
      if (v.held && v.note == key) v.stop();
    }
  }

  void allOff() {
    _held.clear();
    for (final v in _voices) {
      if (v.held) v.stop();
    }
  }

  /// Fills [out] (left, right, left...) with [frames] samples, a multiple
  /// of [step].
  void process(Float32List out, int frames) {
    assert(frames % step == 0);
    for (var at = 0; at < frames; at += step) {
      _l.fillRange(0, _over, 0);
      _r.fillRange(0, _over, 0);
      _bendNow += (bend - _bendNow) * 0.12;
      for (final v in _voices) {
        if (!v.idle) v.add(_l, _r, _bendNow, wheel);
      }
      _halve[0].run(_l, out, at, 0);
      _halve[1].run(_r, out, at, 1);
    }
    _chain.process(out, frames);
    final p = _patch;
    _ensemble.process(
      out,
      frames,
      p['ensemble.mix'],
      p['ensemble.rate'],
      p['ensemble.depth'],
    );
    _room.process(
      out,
      frames,
      mix: p['room.mix'],
      time: p['room.time'],
      size: p['room.size'],
      dark: p['room.dark'],
      wait: p['room.wait'],
    );
    final want = math.pow(10, p['voice.volume'] / 20).toDouble();
    if (_volume < 0) _volume = want;
    for (var i = 0; i < frames; i++) {
      _volume += (want - _volume) * 0.002;
      out[i * 2] *= _volume;
      out[i * 2 + 1] *= _volume;
    }
    _limiter.process(out, frames);
  }
}
