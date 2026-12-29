// The instrument: voices played at twice the output rate, brought down
// together, then the effects.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fx_kit/fx_kit.dart';

import 'effects.dart';
import 'drawn.dart';
import 'filter.dart';
import 'grains.dart';
import 'links.dart';
import 'motion.dart';
import 'oscillator.dart';
import 'params.dart';
import 'patch.dart';
import 'pattern.dart';
import 'recording.dart';
import 'scale.dart';
import 'sources.dart';
import 'space.dart';

/// Output samples between two looks at the envelopes and controls.
const step = 16;
const _over = step * 2;
const _most = 8; // unison

/// A sound source inside a voice. New kinds (sampled instruments, say) are added as another of these in [sourceKinds]:
/// everything after it, the filter, envelopes and effects, stays the
/// same. A source reads its controls from [Voice.now], never from the
/// sound itself, so whatever moves a control moves it for every source.
abstract class Source {
  /// A new note begins.
  void start(Voice v);

  /// Whether it needs left and right apart for the sound as it is now.
  bool wide(Voice v);

  /// Adds [Voice.block] samples to [l] and [r] (the same list when no
  /// source is [wide]).
  void add(Voice v, Float64List l, Float64List r);

  /// As long goes by as [add] would take, unheard.
  void skip(Voice v) {}
}

/// Every kind of source a voice has, in the order they are added up.
final List<Source Function(Dice)> sourceKinds = [
  AnalogSource.new,
  (_) => RecordingSource(),
  (_) => FmSource(),
  (_) => MorphSource(),
  (_) => StringSource(),
  (_) => BlowSource(),
  (_) => GrainSource(),
];

/// A sound's controls as numbers in the order of [params], and its
/// recording. [now] slides to where the knobs were put, so a knob moved
/// while a note sounds never clicks. With a [second] sound, what is heard
/// is somewhere between the two lists (see [fill]).
class Settings {
  Settings(Patch p, this.recording, {Recording? recording2, Settings? from})
    : second = p.second == null
          ? null
          : Settings(p.second!, recording2, from: from?.second),
      _to = Float64List.fromList([for (final q in params) p[q.id]]),
      now = Float64List(params.length) {
    now.setAll(0, from == null ? _to : from.now);
    _moving = from != null;
    if (_moving) slide(0);
    // A link that was there slides on from where it was, a new one comes
    // in from nothing and one taken away goes out to it.
    final were = [...?from?._links];
    for (final l in p.links) {
      final i = were.indexWhere((w) => w.same(l));
      final was = i < 0 ? null : were.removeAt(i);
      _links.add(_Moving(l, from == null ? l.by : was?.by ?? 0)..to = l.by);
    }
    for (final w in were) {
      if (w.by != 0) _links.add(_Moving(w.link, w.by)..to = 0);
    }
    _sort();
    _tuned = tunedKeys(p);
    apart = _differs();
  }

  late final Float64List? _tuned;

  /// The pitch of [key] in the sound's tuning.
  double pitch(int key) =>
      _tuned == null || key < 0 || key > 127 ? key.toDouble() : _tuned[key];

  /// The sound this one turns into.
  final Settings? second;

  /// Whether the two differ in a choice (a wave, a filter, a whole
  /// number, a recording) that is heard. That can't be half one and half
  /// the other, so each note plays both ways and fades between them.
  late final bool apart;

  bool _differs() {
    final o = second;
    if (o == null) return false;
    bool on(String id) {
      final i = at(id);
      return [this, o].any(
        (s) =>
            s._to[i] != 0 || s.now[i] != 0 || s._links.any((l) => l.place == i),
      );
    }

    final fm = on('fm.level');
    final heard = {
      'voice': true,
      'filter': true,
      'filter2': on('filter2.type'),
      'amp': true,
      'fenv': true,
      'menv': true,
      'osc1': true,
      'osc2': on('osc2.level') || on('mix.ring'),
      'osc3': on('osc3.level') || on('mix.cross') || on('menv.cross'),
      'fm': fm,
      for (var i = 1; i < 7; i++) 'op$i': fm,
      'morph': on('morph.level'),
      'string': on('string.level'),
      'blow': on('blow.level'),
      'grain': on('grain.level'),
      'rec': on('rec.level') || on('grain.level'),
      for (final l in const ['lfo1', 'lfo2'])
        l:
            const [
              'pitch',
              'filter',
              'width',
              'level',
              'pan',
            ].any((n) => on('$l.$n')) ||
            on(l == 'lfo1' ? 'morph.lfo' : 'fm.lfo') ||
            [this, o].any(
              (s) =>
                  s._links.any((k) => k.link.from == l || k.link.through == l),
            ),
    };
    if (heard['rec']! && !identical(recording, o.recording)) return true;
    for (final (i, p) in params.indexed) {
      if (_way[i] == _Way.either &&
          _to[i] != o._to[i] &&
          (heard[p.section] ?? false) &&
          p.name != 'restart') {
        return true;
      }
    }
    return false;
  }

  /// How each control goes from one sound to the other.
  static final List<_Way> _way = [
    for (final p in params)
      const {'voice.notes', 'voice.bend'}.contains(p.id)
          ? _Way.straight
          : p.whole || p.choices != null
          ? _Way.either
          : p.log
          ? _Way.ratio
          : const {
              'osc1.level', 'osc2.level', 'osc3.level', 'mix.sub', //
              'mix.noise', 'fm.level', 'morph.level', 'rec.level', //
              'string.level', 'blow.level', 'grain.level',
            }.contains(p.id)
          ? _Way.power
          : _Way.straight,
  ];

  /// How far towards the second sound it is, with the links that move
  /// that.
  double between(Float64List felt) {
    if (second == null) return 0;
    var x = now[_pPlace];
    for (final l in _links) {
      if (l.place == _pPlace) x += l.pull(felt);
    }
    return x.clamp(0.0, 1.0);
  }

  /// Writes the controls as they are [m] of the way to the second sound
  /// into [x], with the choices of the one or the other.
  void fill(Float64List x, double m, {bool other = false}) {
    x.setAll(0, now);
    final o = second?.now;
    if (o == null) return;
    for (var i = 0; i < x.length; i++) {
      final a = x[i], b = o[i];
      // The beat stays the first sound's.
      if (a == b || i == _pTempo) continue;
      x[i] = switch (_way[i]) {
        _Way.either => other ? b : a,
        _Way.straight => a + (b - a) * m,
        _Way.ratio => a * math.exp(math.log(b / a) * m),
        // As loud in the middle as at the ends.
        _Way.power => math.sqrt(a * a * (1 - m) + b * b * m),
      };
    }
  }

  final _links = <_Moving>[];

  /// The controls the links turn: for each note by itself, and for all
  /// notes together.
  List<int> _turnedEach = const [], _turnedAll = const [];

  void _sort() {
    final each = {
      for (final l in _links)
        if (!_isShared(l.place) || _isLfo(l.place)) l.place,
    };
    final all = {
      for (final l in _links)
        if (_isShared(l.place)) l.place,
    };
    _turnedEach = [...each];
    _turnedAll = [...all];
    final o = second;
    if (o == null) return;
    _turnedEach = [
      ...{...each, ...o._turnedEach},
    ];
    _turnedAll = [
      ...{...all, ...o._turnedAll},
    ];
  }

  static bool _isLfo(int i) => params[i].section.startsWith('lfo');

  /// Whether control [i] belongs to all notes together: the effects, the
  /// volume, and the wobbles as the effects see them.
  static bool _isShared(int i) =>
      _isLfo(i) ||
      i == _pVolume ||
      const {
        'dirt',
        'eq',
        'ensemble',
        'phaser',
        'echo',
        'room',
        'crush',
        'vowel',
        'shift',
        'flanger',
        'rotor',
        'chop',
        'squeeze',
        'tempo',
        'arp',
        'seq',
      }.contains(params[i].section);

  /// Whether anything goes by drawn curve [n] (0 or 1).
  bool draws(int n) {
    final id = n == 0 ? 'draw1' : 'draw2';
    for (final l in _links) {
      if (l.link.from == id || l.link.through == id) return true;
    }
    return second?.draws(n) ?? false;
  }

  bool get linked => _links.isNotEmpty || (second?.linked ?? false);

  /// Turns the controls in [x] as the links say, with everything that
  /// moves where [felt] has it. [m] of the way to the second sound, its
  /// links do as much and this one's the rest.
  void turn(
    Float64List x,
    Float64List felt, {
    required bool all,
    double m = 0,
  }) {
    final which = all ? _turnedAll : _turnedEach;
    for (final i in which) {
      var turn = 0.0;
      for (final l in _links) {
        if (l.place == i) turn += l.pull(felt);
      }
      final o = second;
      if (o != null) {
        turn *= 1 - m;
        for (final l in o._links) {
          if (l.place == i) turn += l.pull(felt) * m;
        }
      }
      if (turn != 0) x[i] = Link.moved(params[i], x[i], turn);
    }
  }

  final Float64List _to;

  /// The controls as they are this moment.
  final Float64List now;
  final Recording? recording;
  bool _moving = false;

  static final Map<String, int> _place = {
    for (final (i, p) in params.indexed) p.id: i,
  };

  /// Switches and whole numbers jump; the rest slide.
  static final List<bool> _slides = [
    for (final p in params) !p.whole && p.choices == null,
  ];
  static final Float64List _near = Float64List.fromList([
    for (final p in params) (p.max - p.min) * 1e-5,
  ]);

  static int at(String id) => _place[id]!;
  double operator [](int i) => now[i];

  /// Moves [now] a share [k] of the way to the knobs.
  void slide(double k) {
    final o = second;
    if (o != null) {
      final n = o._links.length;
      o.slide(k);
      if (n != o._links.length) _sort();
    }
    var gone = false;
    for (final l in _links) {
      final d = l.to - l.by;
      if (d == 0) continue;
      l.by = d.abs() < 1e-5 ? l.to : l.by + d * k;
      if (l.by == 0 && l.to == 0) gone = true;
    }
    if (gone) {
      _links.removeWhere((l) => l.by == 0 && l.to == 0);
      _sort();
    }
    if (!_moving) return;
    var far = false;
    for (var i = 0; i < now.length; i++) {
      final d = _to[i] - now[i];
      if (d == 0) continue;
      if (!_slides[i] || d.abs() < _near[i]) {
        now[i] = _to[i];
      } else {
        now[i] += d * k;
        far = true;
      }
    }
    _moving = far;
  }
}

enum _Way { straight, ratio, power, either }

/// A [Link] at work, sliding to how far it was set.
class _Moving {
  _Moving(this.link, this.by)
    : place = Settings.at(link.to),
      from = _mover(link.from),
      through = link.through == null ? -1 : _mover(link.through!);

  final Link link;
  final int place, from, through;
  double by, to = 0;

  /// How much it turns its control now.
  double pull(Float64List felt) =>
      by * felt[from] * (through < 0 ? 1 : felt[through]);

  bool same(Link l) =>
      l.from == link.from && l.to == link.to && l.through == link.through;

  static int _mover(String id) => movers.indexWhere((m) => m.id == id);
}

final _pPlace = Settings.at('blend.place');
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
final _pLate = Settings.at('voice.delay');
final _pGlide = Settings.at('voice.glide'),
    _pDrift = Settings.at('voice.drift');
final _pArp = Settings.at('arp.mode');
final _pStrum = Settings.at('chord.strum'), _pWay = Settings.at('chord.way');
final _pTune = Settings.at('voice.tune'), _pWheel = Settings.at('voice.wheel');
final _pBend = Settings.at('voice.bend'), _pVel = Settings.at('voice.velocity');
final _pType = Settings.at('filter.type'), _pCut = Settings.at('filter.cutoff');
final _pRes = Settings.at('filter.resonance');
final _pDrive = Settings.at('filter.drive');
final _pFenv = Settings.at('filter.envelope');
final _pFvel = Settings.at('filter.velocity');
final _pKeys = Settings.at('filter.keys');
final _p2type = Settings.at('filter2.type');
final _p2beside = Settings.at('filter2.route');
final _p2mix = Settings.at('filter2.mix'),
    _p2cut = Settings.at('filter2.cutoff');
final _p2res = Settings.at('filter2.resonance');
final _p2env = Settings.at('filter2.envelope');
final _p2vel = Settings.at('filter2.velocity');
final _p2keys = Settings.at('filter2.keys');
final _pPadX = Settings.at('pad.x'), _pPadY = Settings.at('pad.y');
final _pEnv = [
  for (final e in const ['amp', 'fenv', 'menv']) Settings.at('$e.attack'),
];
final _pMpitch = Settings.at('menv.pitch'), _pMosc2 = Settings.at('menv.osc2');
final _pMcross = Settings.at('menv.cross');
final _pMnoise = Settings.at('menv.noise');
final _pLfo = [Settings.at('lfo1.shape'), Settings.at('lfo2.shape')];
final _pLsync = [Settings.at('lfo1.sync'), Settings.at('lfo2.sync')];
final _pCsync = Settings.at('chop.sync'), _pEsync = Settings.at('echo.sync');
final _pTempo = Settings.at('tempo.bpm');
final _pRec = Settings.at('rec.level'), _pRoot = Settings.at('rec.root');
final _pRsemis = Settings.at('rec.semis'), _pRkeys = Settings.at('rec.keys');
final _pCopies = Settings.at('rec.copies'), _pApart = Settings.at('rec.apart');
final _pDirt = Settings.at('dirt.drive'), _pTone = Settings.at('dirt.tone');
final _pEns = Settings.at('ensemble.mix'), _pRoom = Settings.at('room.mix');
final _pVolume = Settings.at('voice.volume');
final _pCrush = Settings.at('crush.mix'), _pVowel = Settings.at('vowel.mix');
final _pShift = Settings.at('shift.mix');
final _pFlanger = Settings.at('flanger.mix');
final _pRotor = Settings.at('rotor.mix'), _pChop = Settings.at('chop.depth');
final _pSqueeze = Settings.at('squeeze.much');
final _pShimmer = Settings.at('room.shimmer');
const _atPhaser = 4, _atTime = 8; // the phaser's mix, the echo's time
final _pChain = [
  for (final id in const [
    'eq.low', 'eq.mid', 'eq.midFreq', 'eq.high', //
    'phaser.mix', 'phaser.rate', 'phaser.feedback',
    'echo.mix', 'echo.time', 'echo.feedback', 'echo.dark',
  ])
    Settings.at(id),
];

/// Three oscillators, sub, noise, ring and cross mod, stacked in unison.
class AnalogSource extends Source {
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
  final _gl = Float64List(3 * _most), _gr = Float64List(3 * _most);
  final _width = Float64List(3), _tune = Float64List(3), _wide = Float64List(3);
  final _a = Float64List(_over),
      _b = Float64List(_over),
      _c = Float64List(_over);

  /// Where in its turn a wave's lowest tone begins, against a sine's.
  static double _begins(double wave, double width) => switch (wave.round()) {
    1 => -0.25,
    2 => 0.5,
    3 => (0.5 - width) / 2,
    _ => 0,
  };

  /// What makes the lowest tones of oscillator [o]'s two waves run
  /// together when a note plays both sounds': otherwise a saw cancels a
  /// pulse out.
  static double _shift(Voice v, int o) {
    final wave = v.now[_pWave[o]], width = v.now[_pWidth[o]];
    final first = v.first[_pWave[o]];
    return first == wave ? 0 : 1 + _begins(first, width) - _begins(wave, width);
  }

  double _dark = 0, _dark2 = 0, _noise = -1, _ring = -1, _subLevel = 0;
  bool _fresh = true;

  @override
  void start(Voice v) {
    for (final (i, o) in _osc.indexed) {
      o.reset((_dice.unit() + _shift(v, i ~/ _most)) % 1);
    }
    _sub.reset(_dice.unit());
    for (final d in _drift) {
      d.start();
    }
    for (var i = 0; i < _off.length; i++) {
      _off[i] = _dice.both();
    }
    _fresh = true;
    _gl.fillRange(0, _gl.length, 0);
    _gr.fillRange(0, _gr.length, 0);
    _dark = _dark2 = 0;
    _noise = _ring = -1;
  }

  @override
  bool wide(Voice v) {
    final s = v.now;
    return (s[_pUnison] > 1 && s[_pSpread] > 0) ||
        s[_pPan[0]] != 0 ||
        s[_pPan[1]] != 0 ||
        s[_pPan[2]] != 0 ||
        s[_pNoise] > 0 ||
        s[_pMnoise] > 0;
  }

  @override
  void add(Voice v, Float64List l, Float64List r) {
    final s = v.now;
    final stereo = !identical(l, r);
    final n = s[_pUnison].round();
    final wander = s[_pDrift];
    final ring = s[_pRing];
    final cross = (s[_pCross] + s[_pMcross] * v.third).clamp(0.0, 1.0);
    final on0 = s[_pLevel[0]] > 0 || ring > 0 || _ring > 0;
    final on1 = s[_pLevel[1]] > 0 || ring > 0 || _ring > 0;
    final on2 = s[_pLevel[2]] > 0 || cross > 0;
    final sync = s[_pSync] > 0.5 && on1;
    final tune = _tune, wide = _wide;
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
      // 3 first (it shakes 1), then 1 (it restarts 2), then 2.
      for (var turn = 0; turn < 3; turn++) {
        final o = turn == 0 ? 2 : turn - 1;
        final i = o * _most + u;
        final level = s[_pLevel[o]] * each;
        final heard = level > 0 || _gl[i] > 0 || _gr[i] > 0;
        final wanted = o == 0
            ? on0 || sync
            : o == 1
            ? on1
            : on2;
        if (!wanted && !heard) continue;
        final to = hz(tune[o] + apart + _off[i] * wander * 0.035) / v.rate;
        final from = _fresh || _last[i] == 0 ? to : _last[i];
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
        if (!heard) continue;
        // Levels are drawn straight from where they were, so a moved
        // knob is a slope, not a stair.
        if (stereo) {
          final p = (s[_pPan[o]] + side).clamp(-1.0, 1.0);
          final tl = level * math.sqrt(1 - p), tr = level * math.sqrt(1 + p);
          var gl = _fresh ? tl : _gl[i], gr = _fresh ? tr : _gr[i];
          final dl = (tl - gl) / _over, dr = (tr - gr) / _over;
          if (dl == 0 && dr == 0) {
            for (var k = 0; k < _over; k++) {
              l[k] += out[k] * gl;
              r[k] += out[k] * gr;
            }
          } else {
            for (var k = 0; k < _over; k++) {
              gl += dl;
              gr += dr;
              l[k] += out[k] * gl;
              r[k] += out[k] * gr;
            }
          }
          _gl[i] = tl;
          _gr[i] = tr;
        } else {
          var g = _fresh ? level : _gl[i];
          final dg = (level - g) / _over;
          if (dg == 0) {
            for (var k = 0; k < _over; k++) {
              l[k] += out[k] * g;
            }
          } else {
            for (var k = 0; k < _over; k++) {
              g += dg;
              l[k] += out[k] * g;
            }
          }
          _gl[i] = _gr[i] = level;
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
    // Copies no longer in the stack start from nothing if they come back.
    for (var u = n; u < _most; u++) {
      for (var o = 0; o < 3; o++) {
        _gl[o * _most + u] = _gr[o * _most + u] = 0;
      }
    }
    _ring = ring;
    _width.setAll(0, wide);
    final sub = s[_pSub];
    if (_fresh) _subLevel = sub;
    if (sub > 0 || _subLevel > 0) {
      final to = hz(tune[0] - 12) / v.rate;
      final from = _fresh || _last[3 * _most] == 0 ? to : _last[3 * _most];
      _last[3 * _most] = to;
      _sub.render(_a, _over, 3, from, to, 0.5, 0.5);
      var g = _subLevel;
      final dg = (sub - g) / _over;
      for (var k = 0; k < _over; k++) {
        g += dg;
        final x = _a[k] * g;
        l[k] += x;
        if (stereo) r[k] += x;
      }
    } else {
      _last[3 * _most] = 0;
    }
    _subLevel = sub;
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
class RecordingSource extends Source {
  final _play = [for (var i = 0; i < 4; i++) Player()];
  Recording? _of;
  final _last = Float64List(4), _gl = Float64List(4), _gr = Float64List(4);

  @override
  void start(Voice v) {
    final r = _of = v.recording?.pick(v.note, v.touch);
    for (var i = 0; i < 4; i++) {
      _play[i].stop();
      _last[i] = 0;
      _gl[i] = _gr[i] = -1;
      if (r != null && i < v.now[_pCopies].round()) {
        _play[i].start(r, i * 0.0093);
      }
    }
  }

  @override
  void skip(Voice v) {
    // Played into nothing, so that it is in its place when it is heard.
    final s = v.now;
    final level = s[_pRec];
    s[_pRec] = 0;
    _gl.fillRange(0, 4, 1e-9);
    add(v, _none, _none);
    _gl.fillRange(0, 4, 0);
    _gr.fillRange(0, 4, 0);
    s[_pRec] = level;
  }

  static final _none = Float64List(_over);

  @override
  bool wide(Voice v) {
    final r = v.recording;
    return r != null && v.now[_pRec] > 0 && (r.stereo || v.now[_pCopies] > 1);
  }

  @override
  void add(Voice v, Float64List l, Float64List r) {
    final s = v.now, rec = _of;
    final level = s[_pRec];
    if (rec == null || v.recording == null || (level <= 0 && _gl[0] <= 0)) {
      return;
    }
    final n = s[_pCopies].round();
    final each = level * 1.6 / math.sqrt(n);
    // An instrument's note knows its own key.
    final zone = rec.zone;
    final root = zone?.root ?? s[_pRoot];
    final keys = zone?.follows ?? true ? s[_pRkeys] : 0.0;
    for (var i = 0; i < n; i++) {
      final semis =
          (v.key - root) * keys +
          v.moved * (1 - keys) +
          s[_pRsemis] -
          s[_pApart] * i;
      final to = math
          .min(rec.rate / v.rate * math.pow(2, semis / 12), 8.0)
          .toDouble();
      final from = _last[i] == 0 ? to : _last[i];
      _last[i] = to;
      final p = n == 1 ? 0.0 : (2 * i / (n - 1) - 1) * s[_pSpread];
      final tl = each * math.sqrt(1 - p), tr = each * math.sqrt(1 + p);
      _play[i].add(
        l,
        r,
        _over,
        from,
        to,
        _gl[i] < 0 ? tl : _gl[i],
        _gr[i] < 0 ? tr : _gr[i],
        tl,
        tr,
      );
      _gl[i] = tl;
      _gr[i] = tr;
    }
  }
}

double hz(double key) => 440 * math.pow(2, (key - 69) / 12).toDouble();

/// What moves inside a voice, by its place in [Voice.moves], in the order
/// of [movers]. The fixed routes below read these, and so do the links.
abstract final class Moves {
  static const amp = 0, filter = 1, third = 2, lfo1 = 3, lfo2 = 4;
  static const velocity = 5, keys = 6, wheel = 7, bend = 8, wander = 9;
  static const chance = 10, steps = 11, finger = 12;
  static const padX = 13, padY = 14, draw1 = 15, draw2 = 16, count = 17;

  /// Writes what the links feel of [m] into [felt]: the same, except that
  /// what jumps eases away and in again, by way of [half], [k] a step, so
  /// that nothing it moves clicks.
  static void feel(
    Float64List m,
    Float64List half,
    Float64List felt,
    double k, {
    required bool jumps1,
    required bool jumps2,
  }) {
    for (var i = 0; i < count; i++) {
      final x = i == keys ? (m[i] / 4).clamp(-1.0, 1.0) : m[i];
      final jumps = switch (i) {
        lfo1 => jumps1,
        lfo2 => jumps2,
        velocity || wheel || bend || keys || chance || steps => true,
        finger || draw1 || draw2 => true,
        _ => false,
      };
      half[i] = jumps ? half[i] + (x - half[i]) * k : x;
      felt[i] = jumps ? felt[i] + (half[i] - felt[i]) * k : x;
    }
  }

  /// Whether a wobble of this shape has steps in it.
  static bool jumps(double shape) => shape > 1.5 && shape < 5.5;
}

/// One note sounding.
class Voice {
  Voice(this.rate, int seed, this.beat, {bool twin = true})
    : _dice = Dice(seed) {
    if (twin) {
      _twin = Voice(rate, seed + 77003, beat, twin: false).._other = true;
    }
    sources = [for (final make in sourceKinds) make(_dice)];
    _lfo = [Lfo(_dice), Lfo(_dice)];
    _wander = Drift(_dice);
  }

  /// Samples a source adds at a time.
  static const block = _over;

  /// The rate voices run at: twice the output's.
  final double rate;
  final Dice _dice;
  late final List<Source> sources;
  late final List<Lfo> _lfo;
  late final Drift _wander;
  final _drawn = [Drawn(1), Drawn(2)];
  final amp = Envelope(), _filterEnv = Envelope(), _third = Envelope();
  final _ladder = [Ladder(), Ladder()], _smooth = [Smooth(), Smooth()];
  final _ceil = [Ceiling(), Ceiling()];

  // The second filter: its kind (kept while it fades out), how much of it
  // there is now and where it was a step ago.
  final _ladder2 = [Ladder(), Ladder()], _smooth2 = [Smooth(), Smooth()];
  final _x2 = Float64List(_over);
  int _kind2 = 0;
  double _come2 = 0, _much2 = -1, _cut2 = 0, _res2 = -1;
  final _l = Float64List(_over), _r = Float64List(_over);

  /// The sound this voice plays.
  late Settings set;

  /// The same note with the second sound's choices, when the two differ
  /// in one (see [Settings.apart]).
  Voice? _twin;
  bool _twinOn = false;
  bool _other = false;
  double _between = 0;

  /// Where the dice were as the note began, and the wobbles that began
  /// again with it.
  int _threw = 0;
  final _again = [false, false];

  /// The first sound's controls as they are set; its choices are what the
  /// note's other half has to fit.
  Float64List get first => _other ? set.now : now;

  /// The recording this voice plays, if the sound has one.
  Recording? get recording => _other ? set.second?.recording : set.recording;

  /// This voice's own copy of the controls, made afresh every step from
  /// [Settings.now]. Whatever is to move a control for one note alone
  /// adds to it here, before the sources and the filter read it.
  final now = Float64List(params.length);

  /// What moves in this voice, as of the last step (see [Moves]).
  final moves = Float64List(Moves.count);
  final _half = Float64List(Moves.count), _felt = Float64List(Moves.count);

  double get dt => step * 2 / rate;

  /// What it keeps time with, and where the pattern's moving row is.
  final Beat beat;
  double steps = 0;

  /// How far the finger has slid up (or, below 0, down) its key.
  double finger = 0;

  int note = -1;
  bool held = false;
  int age = 0;

  /// Which note this was, counting from the start.
  int order = 0;

  /// The key as it is now, with glide, bend and vibrato; what of that is
  /// movement; the pulse width's movement.
  double key = 60, moved = 0, width = 0;

  /// The third envelope.
  double get third => moves[Moves.third];

  double _slide = 60, _vel = 1, _cut = 0, _gl = 0, _gr = 0, _fast = 1;
  double _lastDrive = -1, _lastRes = -1;
  bool _two = false;

  // How much later than its key it is heard, how long ago that was pressed,
  // and when it is to be let go.
  double _late = 0, _clock = 0, _let = double.infinity;

  bool get idle => amp.done;

  /// Whether the key is down for what is heard, which may be later than
  /// [held].
  bool get down => held || (_late > 0 && _clock < _let);

  /// How hard its key was pressed.
  double get touch => _vel;

  void start(
    Settings s,
    int n,
    double velocity, {
    double? from,
    double bend = 0,
    double wheel = 0,
    bool legato = false,
  }) {
    set = s;
    note = n;
    held = true;
    _vel = velocity;
    if (legato) return;
    _twinOn = false;
    _threw = _dice.place;
    s.fill(now, _between = 0, other: _other);
    _slide = from ?? s.pitch(n);
    _fast = 1;
    moves.fillRange(0, Moves.count, 0);
    moves[Moves.chance] = _dice.both();
    amp.cut();
    _filterEnv.cut();
    _third.cut();
    amp.start();
    _filterEnv.start();
    _third.start();
    for (final (i, l) in _lfo.indexed) {
      if (!_other) _again[i] = now[_pLfo[i] + 3] > 0.5;
      l.start(restart: _again[i]);
    }
    _wander.start();
    for (final d in _drawn) {
      d.start();
    }
    if (s.linked || s.second != null) {
      // Everything that moves is where it starts, so that the note begins
      // as it means to go on.
      final m = moves;
      m[Moves.velocity] = velocity;
      m[Moves.wheel] = wheel;
      m[Moves.bend] = bend;
      m[Moves.steps] = steps;
      m[Moves.finger] = finger;
      m[Moves.padX] = s.now[_pPadX];
      m[Moves.padY] = s.now[_pPadY];
      m[Moves.keys] = ((now[_pGlide] > 0 ? _slide : n) - 60) / 12;
      m[Moves.wander] = _wander.now;
      for (final (i, d) in _drawn.indexed) {
        m[Moves.draw1 + i] = d.value(now);
      }
      for (var i = 0; i < 2; i++) {
        final p = _pLfo[i];
        m[Moves.lfo1 + i] = _lfo[i].value(now[p].round(), now[p + 2]);
      }
      Moves.feel(m, _half, _felt, 1, jumps1: true, jumps2: true);
      s.fill(now, _between = s.between(_felt), other: _other);
      s.turn(now, _felt, all: false, m: _between);
    }
    for (final f in _ladder) {
      f.reset();
    }
    for (final f in _smooth) {
      f.reset();
    }
    for (final f in _ceil) {
      f.reset();
    }
    _cut = 0;
    _gl = _gr = 0;
    _lastDrive = _lastRes = -1;
    _much2 = -1;
    _two = false;
    for (final x in sources) {
      x.start(this);
    }
    _late = now[_pLate];
    _clock = 0;
    _let = double.infinity;
  }

  /// The same note as [v] has, from where it is.
  void _join(Voice v) {
    // With the same dice, so that the waves the two have in common run
    // side by side and don't cancel out.
    _dice.place = v._threw;
    _again.setAll(0, v._again);
    start(v.set, v.note, v._vel);
    _late = 0;
    amp.take(v.amp);
    _filterEnv.take(v._filterEnv);
    _third.take(v._third);
    _lfo[0].take(v._lfo[0]);
    _lfo[1].take(v._lfo[1]);
    _wander.take(v._wander);
    for (final (i, d) in _drawn.indexed) {
      d.take(v._drawn[i]);
    }
    _slide = v._slide;
    age = v.age;
    finger = v.finger;
    moves.setAll(0, v.moves);
    _half.setAll(0, v._half);
    _felt.setAll(0, v._felt);
  }

  void stop() {
    held = false;
    if (_late > 0) {
      if (_let.isInfinite) _let = _clock + _late;
    } else {
      _letGo();
    }
  }

  void _letGo() {
    if (_twinOn) _twin!.stop();
    for (final d in _drawn) {
      d.letGo();
    }
    amp.stop();
    _filterEnv.stop();
    _third.stop();
  }

  /// Gone within a few milliseconds, to make way for another note.
  void hush() {
    held = false;
    _letGo();
    if (_clock < _late) amp.cut();
    _fast = 0;
  }

  void _times(Envelope e, int p, double loose) {
    final s = now;
    e
      ..attack = s[p] * loose
      ..decay = s[p + 1] * loose
      ..sustain = s[p + 2]
      ..release = _fast == 0 ? 0.008 : s[p + 3] * loose
      ..delay = s[p + 4]
      ..hold = s[p + 5]
      ..rise = s[p + 6]
      ..loop = s[p + 7] > 0.5;
  }

  /// Adds [block] samples to the two buses.
  void add(Float64List outL, Float64List outR, double bend, double wheel) {
    if (_late > 0) {
      _clock += dt;
      if (_clock >= _let) _letGo();
      if (_clock < _late) return;
    }
    final twin = _twin;
    if (!set.apart || twin == null) {
      _twinOn = false;
      _add(outL, outR, bend, wheel, 1);
      return;
    }
    if (!_twinOn) {
      twin
        ..order = order
        .._join(this);
      _twinOn = true;
    }
    twin
      ..set = set
      ..note = note
      ..held = down
      ..steps = steps
      ..finger = finger
      .._vel = _vel
      .._fast = _fast;
    // Between what adds up when the two are alike and when they aren't.
    double share(double x) =>
        x >= 1 ? 0 : math.pow(math.cos(x * math.pi / 2), 1.5).toDouble();
    _add(outL, outR, bend, wheel, share(_between));
    twin._add(outL, outR, bend, wheel, share(1 - _between));
  }

  void _add(
    Float64List outL,
    Float64List outR,
    double bend,
    double wheel,
    double share,
  ) {
    final s = now;
    if (set.second == null) s.setAll(0, set.now);
    final d = dt, m = moves;
    if (set.linked || set.second != null) {
      if (age > 0) {
        Moves.feel(
          m,
          _half,
          _felt,
          0.18,
          jumps1: Moves.jumps(s[_pLfo[0]]),
          jumps2: Moves.jumps(s[_pLfo[1]]),
        );
      }
      if (set.second != null) {
        _between = set.between(_felt);
        set.fill(s, _between, other: _other);
      }
      set.turn(s, _felt, all: false, m: _between);
    }
    final loose = 1 + 0.06 * s[_pDrift] * m[Moves.chance];
    _times(amp, _pEnv[0], loose);
    _times(_filterEnv, _pEnv[1], loose);
    _times(_third, _pEnv[2], loose);
    final loud = m[Moves.amp] = amp.next(d);
    final open = m[Moves.filter] = _filterEnv.next(d);
    m[Moves.third] = _third.next(d);
    m[Moves.velocity] = _vel;
    m[Moves.wheel] = wheel;
    m[Moves.bend] = bend;
    m[Moves.steps] = steps;
    m[Moves.finger] = finger;
    m[Moves.padX] = set.now[_pPadX];
    m[Moves.padY] = set.now[_pPadY];
    for (var i = 0; i < 2; i++) {
      if (set.draws(i)) m[Moves.draw1 + i] = _drawn[i].next(s, d, beat);
    }
    var pitch = 0.0, filter = 0.0, level = 1.0, pan = 0.0;
    width = 0;
    for (var i = 0; i < 2; i++) {
      final p = _pLfo[i];
      final x = _lfo[i].next(
        d,
        s[p].round(),
        beat.rate(s[_pLsync[i]], s[p + 1]),
        s[p + 2],
      );
      m[Moves.lfo1 + i] = x;
      pitch += x * s[p + 4];
      filter += x * s[p + 5];
      width += x * s[p + 6];
      level *= 1 - s[p + 7] * (0.5 - 0.5 * x);
      pan += x * s[p + 8];
    }
    pitch += wheel * s[_pWheel] * math.sin(age * d * 2 * math.pi * 5.4);
    age++;
    final glide = s[_pGlide];
    final to = set.pitch(note);
    _slide = glide <= 0
        ? to
        : _slide + (to - _slide) * (1 - math.exp(-d * 4 / glide));
    moved = pitch + bend * s[_pBend] + s[_pMpitch] * third + s[_pTune];
    key = _slide + moved;
    m[Moves.keys] = (_slide - 60) / 12;

    if (share == 0 && _gl == 0 && _gr == 0) {
      for (final x in sources) {
        x.skip(this);
      }
      m[Moves.wander] = _wander.next(d);
      return;
    }

    _l.fillRange(0, _over, 0);
    // Once apart, left and right stay apart: a pan or width that is moved
    // through the middle would cut one of them short.
    var two = _two;
    for (final x in sources) {
      if (x.wide(this)) two = true;
    }
    final r = two ? _r : _l;
    if (two) {
      _r.fillRange(0, _over, 0);
      // The right side's filter carries on from where the one for both
      // was.
      if (!_two && age > 1) {
        _ceil[1].take(_ceil[0]);
        _ladder[1].take(_ladder[0]);
        _smooth[1].take(_smooth[0]);
        _ladder2[1].take(_ladder2[0]);
        _smooth2[1].take(_smooth2[0]);
      }
    }
    _two = two;
    for (final x in sources) {
      x.add(this, _l, r);
    }
    m[Moves.wander] = _wander.next(d);

    // The filter.
    final oct =
        s[_pFenv] * open +
        filter +
        s[_pFvel] * (_vel - 1) * 1 +
        s[_pKeys] * m[Moves.keys] +
        0.12 * s[_pDrift] * m[Moves.wander];
    final f = (s[_pCut] * math.pow(2, oct)).clamp(16.0, rate * 0.235);
    final g = math.tan(math.pi * f / rate);
    final g0 = _cut == 0 ? g : _cut;
    _cut = g;
    final type = s[_pType].round(), drive = s[_pDrive];
    final res = _peak(type, s[_pRes]);
    final res0 = _lastRes < 0 ? res : _lastRes;
    _lastRes = res;
    final push = 0.22 * math.pow(28, drive);
    final from = _lastDrive < 0 ? push : _lastDrive;
    _lastDrive = push.toDouble();
    final back = 1 / (0.22 * math.pow(28, drive * 0.72));
    // The second one comes and goes over 20 ms.
    final on = s[_p2type] > 0.5;
    _come2 = _much2 < 0
        ? (on ? 1 : 0)
        : (_come2 + (on ? d : -d) / 0.02).clamp(0.0, 1.0);
    final much2 = _come2 * _come2 * (3 - 2 * _come2) * s[_p2mix];
    final was2 = _much2 < 0 ? much2 : _much2;
    final on2 = was2 > 0 || much2 > 0;
    final beside = s[_p2beside] > 0.5;
    if (on2 && (_much2 <= 0)) {
      for (var c = 0; c < 2; c++) {
        _ladder2[c].reset();
        _smooth2[c].reset();
      }
      _cut2 = 0;
      _res2 = -1;
    }
    _much2 = much2;
    if (on) _kind2 = s[_p2type].round() - 1;
    var from2 = 0.0, to2 = 0.0, r0 = 0.0, r1 = 0.0;
    if (on2) {
      final oct2 =
          s[_p2env] * open +
          s[_p2vel] * (_vel - 1) +
          s[_p2keys] * m[Moves.keys] +
          0.12 * s[_pDrift] * m[Moves.wander];
      to2 = math.tan(
        math.pi *
            (s[_p2cut] * math.pow(2, oct2)).clamp(16.0, rate * 0.235) /
            rate,
      );
      from2 = _cut2 == 0 ? to2 : _cut2;
      _cut2 = to2;
      r1 = _peak(_kind2, s[_p2res]);
      r0 = _res2 < 0 ? r1 : _res2;
      _res2 = r1;
    }
    for (var c = 0; c < (two ? 2 : 1); c++) {
      final x = c == 0 ? _l : _r;
      final dp = (push - from) / _over;
      var by = from;
      for (var i = 0; i < _over; i++) {
        by += dp;
        x[i] *= by;
      }
      // A soft ceiling first, so that a hard push is rounded before the
      // filter and not folded. The ladder goes on to saturate inside; the
      // smooth filter gets all its drive here.
      if (type < 4) {
        _ceil[c].run(x, _over, 3);
        if (on2 && beside) _x2.setAll(0, x);
        _ladder[c].run(x, _over, type, g0, g, res, from: res0);
      } else {
        _ceil[c].run(x, _over, 1.5);
        if (on2 && beside) _x2.setAll(0, x);
        _smooth[c].run(x, _over, type - 4, g0, g, res, from: res0);
      }
      if (!on2) continue;
      if (!beside) _x2.setAll(0, x);
      _kind2 < 4
          ? _ladder2[c].run(_x2, _over, _kind2, from2, to2, r1, from: r0)
          : _smooth2[c].run(_x2, _over, _kind2 - 4, from2, to2, r1, from: r0);
      final dm = (much2 - was2) / _over;
      var a = was2;
      for (var i = 0; i < _over; i++) {
        a += dm;
        x[i] += a * (beside ? _x2[i] : _x2[i] - x[i]);
      }
    }

    final v = 1 - s[_pVel] * (1 - _vel * _vel);
    final gain = loud * level * v * back * 0.5 * share;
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

/// What a filter of this kind makes of a resonance from 0 to 1.
double _peak(int type, double x) =>
    type < 4 ? 4.25 * x : 2 * math.pow(1 - x, 1.6) + 0.012;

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
      // The same either side of its middle: each pair is weighed once.
      final o = i * 2, end = o + _n - 1;
      var s = _x[o + _n ~/ 2] * _h[_n ~/ 2];
      for (var k = 0; k < _n ~/ 2; k++) {
        s += (_x[o + k] + _x[end - k]) * _h[k];
      }
      out[(at + i) * 2 + channel] = s;
    }
    _x.setRange(0, _n - 1, _x, _over);
  }
}

/// The instrument: a sound and its layers, each a [_Part] with its own
/// notes and effects, mixed under one limiter.
class Synth {
  Synth({this.rate = 44100, this.seed = 1})
    : _limiter = Limiter(rate.toDouble()) {
    _parts.add(_Part(rate: rate, seed: seed, beat: _beat));
  }

  final int rate, seed;
  final _parts = <_Part>[];
  final _beat = Beat();

  /// How many of [_parts] the sound has now; those after are fading out.
  int _many = 1;
  final Limiter _limiter;
  Patch _patch = Patch(name: 'Init');
  Float32List _mix = Float32List(0);
  double _bend = 0, _wheel = 0;

  Patch get patch => _patch;

  /// The pitch bender (-1 to 1) and the modulation wheel (0 to 1).
  double get bend => _bend;
  set bend(double v) {
    _bend = v;
    for (final p in _parts) {
      p.bend = v;
    }
  }

  double get wheel => _wheel;
  set wheel(double v) {
    _wheel = v;
    for (final p in _parts) {
      p.wheel = v;
    }
  }

  int get sounding => _parts.fold(0, (n, p) => n + p.sounding);

  /// How far the limiter had to pull down since the start (1: not once).
  double get limited => _limiter.lowest;

  /// Changes the sound; notes already sounding change with it.
  /// [recording] is the one it plays, made ready with
  /// [Recording.prepare] (do that off the audio thread: it takes a
  /// moment), [second] the one its second sound plays, and [layers] the
  /// same two for each layer.
  void use(
    Patch p, {
    Recording? recording,
    Recording? second,
    List<(Recording?, Recording?)> layers = const [],
  }) {
    _patch = p;
    final sounds = p.sounds;
    final pad = {'pad.x': p['pad.x'], 'pad.y': p['pad.y']};
    for (final (i, own) in sounds.indexed) {
      // There is one pad for all of them.
      final s = i == 0 || pad.entries.every((e) => own[e.key] == e.value)
          ? own
          : own.copyWith(change: pad);
      if (i == _parts.length) {
        _parts.add(
          _Part(rate: rate, seed: seed + i * 6007, beat: _beat)
            ..bend = _bend
            ..wheel = _wheel,
        );
      }
      final (a, b) = i == 0
          ? (recording, second)
          : layers.elementAtOrNull(i - 1) ?? (null, null);
      _parts[i].use(s, recording: a, second: b);
    }
    _many = sounds.length;
  }

  void noteOn(int key, double velocity) {
    if (_parts.every((p) => p._pattern.down.isEmpty)) _beat.at = 0;
    for (var i = 0; i < _many; i++) {
      final p = _parts[i];
      // A key already down is pressed again: the last press may have been
      // for another layer.
      p.patch.answers(key, velocity) ? p.noteOn(key, velocity) : p.noteOff(key);
    }
  }

  void noteOff(int key) {
    for (final p in _parts) {
      p.noteOff(key);
    }
  }

  /// The finger on [key] has slid up (to 1) or down (to -1) since it was
  /// pressed. Only that key's note feels it; a pattern's notes all do.
  void finger(int key, double v) {
    for (final p in _parts) {
      p.finger(key, v);
    }
  }

  void allOff() {
    for (final p in _parts) {
      p.allOff();
    }
  }

  /// Lets go of the note that is missed least, for a device that can't
  /// keep up: the quietest of those dying away, or else the oldest one
  /// held. False when there is only one left.
  bool lighten() {
    Voice? least;
    var many = 0;
    for (final p in _parts) {
      for (final v in p._voices) {
        // One already being hushed is on its way out.
        if (v.idle || v._fast == 0) continue;
        many++;
        final l = least;
        if (l == null ||
            (v.held != l.held
                ? !v.held
                : v.held
                ? v.order < l.order
                : v.amp.value < l.amp.value)) {
          least = v;
        }
      }
    }
    if (many < 2) return false;
    least!.hush();
    return true;
  }

  /// Fills [out] (left, right, left...) with [frames] samples, a multiple
  /// of [step].
  void process(Float32List out, int frames) {
    assert(frames % step == 0);
    _beat.hz = _parts[0]._shared[_pTempo] / 60;
    _parts[0].process(out, frames);
    if (_parts.length > 1) {
      if (_mix.length < frames * 2) _mix = Float32List(frames * 2);
      for (var i = _parts.length - 1; i > 0; i--) {
        final p = _parts[i], going = i >= _many;
        if (p.asleep) {
          if (going) _parts.removeAt(i);
          continue;
        }
        p.process(_mix, frames);
        if (p.fade(_mix, frames, out: going)) _parts.removeAt(i);
        for (var k = 0; k < frames * 2; k++) {
          out[k] += _mix[k];
        }
      }
    }
    _beat.at += frames / rate * _beat.hz;
    _limiter.process(out, frames);
  }
}

/// One sound with its notes and effects.
class _Part {
  _Part({required this.rate, required int seed, required this.beat})
    : _voices = [
        // Sixteen notes, and as many again dying away under them when a
        // full chord takes over from a full chord.
        for (var i = 0; i < 32; i++)
          Voice(rate * 2.0, seed * 131 + i * 7919, beat),
      ],
      _ensemble = Ensemble(rate.toDouble()),
      _room = Room(rate.toDouble()),
      _chain = FxChain(rate.toDouble()),
      _glide = 1 - math.exp(-step / (rate * 0.02)) {
    _pattern = PatternPlayer(beat, _on, _off, seed + 811);
  }

  final Beat beat;
  late final PatternPlayer _pattern;

  final int rate;
  final List<Voice> _voices;
  final Ensemble _ensemble;
  final Room _room;
  final FxChain _chain;
  final _dirt = Dirt();
  late final _crush = Crush(rate.toDouble());
  late final _vowel = Vowel(rate.toDouble());
  late final _shift = Shift(rate.toDouble());
  late final _flanger = Flanger(rate.toDouble());
  late final _rotor = Rotor(rate.toDouble());
  late final _chop = Chop(rate.toDouble());
  late final _squeeze = Squeeze(rate.toDouble());
  final _tuned = Float64List(_pChain.length)..fillRange(0, _pChain.length, -1);
  final _bit = Float32List(step * 2);

  /// How far the controls slide each step: most of the way in 20 ms.
  final double _glide;
  final _halve = [_Halve(), _Halve()];
  final _l = Float64List(_over), _r = Float64List(_over);

  Patch _patch = Patch(name: 'Init');
  Recording? _recording;
  late Settings _set = Settings(_patch, null);

  /// What the links do to what all notes share: the controls as they turn
  /// them, and what moves them. The wobbles run on by themselves here, so
  /// that an echo or a reverb goes on moving after the last note.
  final _all = Float64List(params.length);
  final _moves = Float64List(Moves.count);
  final _half = Float64List(Moves.count), _felt = Float64List(Moves.count);
  final _own = Dice(4099);
  late final _lfo = [
    Lfo(_own)..start(restart: true),
    Lfo(_own)..start(restart: true),
  ];
  Voice? _newest;
  final _held = <int>[];
  double _lastKey = -1, _volume = -1;
  int _count = 0;

  /// The pitch bender (-1 to 1) and the modulation wheel (0 to 1).
  double bend = 0, wheel = 0;
  double _bendNow = 0;

  Patch get patch => _patch;
  int get sounding => _voices.where((v) => !v.idle).length;

  /// Whether it is silent and will be until its next note. An echo may
  /// come back after a while, so it waits longer than the longest one.
  bool get asleep => _still > rate * 4 && _pattern.down.isEmpty;
  int _still = 1 << 40;

  double _leaving = 1;

  /// Takes [x] down to nothing in 60 ms when it goes [out] (a layer that
  /// was taken away), and up again if it is put back meanwhile. True once
  /// it is gone.
  bool fade(Float32List x, int frames, {required bool out}) {
    if (!out && _leaving == 1) return false;
    final d = (out ? -1 : 1) / (rate * 0.06);
    for (var i = 0; i < frames; i++) {
      _leaving = (_leaving + d).clamp(0.0, 1.0);
      final g = _leaving * _leaving * (3 - 2 * _leaving);
      x[i * 2] *= g;
      x[i * 2 + 1] *= g;
    }
    return out && _leaving == 0;
  }

  void use(Patch p, {Recording? recording, Recording? second}) {
    _recording = recording;
    _patch = p;
    // With nothing sounding there is nothing to slide from.
    _set = Settings(
      p,
      _recording,
      recording2: second,
      from: sounding == 0 ? null : _set,
    );
    for (final v in _voices) {
      if (!v.idle) v.set = _set;
    }
    _tune();
  }

  /// Sets tone, phaser and echo to where their controls are now. One that
  /// does nothing is left out, and starts empty when it comes back.
  void _tune() {
    final s = _shared;
    var same = true;
    for (var i = 0; i < _pChain.length; i++) {
      var to = s[_pChain[i]];
      if (i == _atTime && s[_pEsync] > 0.5) {
        to = (1 / beat.rate(s[_pEsync], 0)).clamp(0.01, 2.0);
      }
      if (_tuned[i] == to) continue;
      _tuned[i] = to;
      same = false;
    }
    if (same) return;
    if (_tuned[_atPhaser] > 0 && _chain.effect(2) == null && sounding > 0) {
      // It comes in from nothing, not already at its first step.
      _chain.configure([
        ..._chain.specs,
        EffectSpec(EffectKind.phaser, id: 2, values: {'mix': 0}),
      ]);
    }
    final [
      low,
      mid,
      midFreq,
      high,
      pMix,
      pRate,
      pBack,
      eMix,
      time,
      eBack,
      dark,
    ] = _tuned;
    _chain.configure([
      if (low != 0 || mid != 0 || high != 0)
        EffectSpec(
          EffectKind.eq,
          id: 1,
          values: {'low': low, 'mid': mid, 'midFreq': midFreq, 'high': high},
        ),
      if (pMix > 0)
        EffectSpec(
          EffectKind.phaser,
          id: 2,
          values: {'rate': pRate, 'depth': 0.8, 'feedback': pBack, 'mix': pMix},
        ),
      if (eMix > 0)
        EffectSpec(
          EffectKind.echo,
          id: 3,
          values: {
            'time': time * 1000,
            'feedback': eBack,
            'damp': dark,
            'pingpong': 1,
            'mix': eMix,
          },
        ),
    ]);
  }

  /// The controls that all notes share, as they are this step.
  Float64List get _shared => !_sharedMoves || !_turned ? _set.now : _all;
  bool get _sharedMoves => _set._turnedAll.isNotEmpty || _set.second != null;
  bool _turned = false;

  /// Moves what all notes share, as the last note played has it.
  void _turnShared() {
    if (!_sharedMoves) {
      _turned = false;
      return;
    }
    final m = _moves, s = _set.now, was = _turned ? _all : s;
    final last = _newest;
    if (last != null) {
      final x = last.moves;
      for (final i in const [
        Moves.amp, Moves.filter, Moves.third, Moves.velocity, //
        Moves.keys, Moves.wander, Moves.chance, Moves.finger, //
        Moves.draw1, Moves.draw2,
      ]) {
        m[i] = x[i];
      }
      if (last.idle) m[Moves.amp] = m[Moves.filter] = m[Moves.third] = 0;
    }
    m[Moves.wheel] = wheel;
    m[Moves.bend] = _bendNow;
    m[Moves.steps] = _pattern.turn;
    m[Moves.padX] = _set.now[_pPadX];
    m[Moves.padY] = _set.now[_pPadY];
    for (var i = 0; i < 2; i++) {
      final p = _pLfo[i];
      m[Moves.lfo1 + i] = _lfo[i].next(
        step / rate,
        was[p].round(),
        beat.rate(was[_pLsync[i]], was[p + 1]),
        was[p + 2],
      );
    }
    // The next note's envelopes and touch begin somewhere else, so all of
    // it is drawn out here; from silence there is nothing to draw it from.
    final k = _quiet ? 1.0 : 1 - math.exp(-step / (rate * 0.005));
    for (var i = 0; i < Moves.count; i++) {
      final x = i == Moves.keys ? (m[i] / 4).clamp(-1.0, 1.0) : m[i];
      _half[i] += (x - _half[i]) * k;
      _felt[i] += (_half[i] - _felt[i]) * k;
    }
    _quiet = false;
    final between = _set.between(_felt);
    _set
      ..fill(_all, between, other: between > 0.5)
      ..turn(_all, _felt, all: true, m: between);
    _turned = true;
  }

  bool _quiet = true;

  /// How many keys sound together: that of the sound it is nearer to.
  int get _keys =>
      (_set.between(_felt) > 0.5 ? _patch.second! : _patch)['voice.notes']
          .round();

  /// Where the finger on each key down is, if it has moved.
  final _fingers = <int, double>{};
  double _finger = 0;

  /// Whether the notes heard are the pattern's and not the keys'.
  bool get _plays => _shared[_pArp] > 1;

  void finger(int key, double v) {
    final notes = _chords[key];
    if (notes == null) return;
    _finger = v;
    for (final n in notes) {
      _fingers[n] = v;
    }
    for (final x in _voices) {
      if (x.held && (_plays || notes.contains(x.note))) x.finger = v;
    }
  }

  /// The notes each key that is down plays, and those of them that a strum
  /// has yet to reach: in how many samples, which, how hard and whose.
  final _chords = <int, List<int>>{};
  final _coming = <(int, int, double, int)>[];
  bool _upNext = true;

  void noteOn(int key, double velocity) {
    final s = _shared, notes = chordOf(_set.now, key);
    // Pressed again while it is down: what it no longer plays is let go.
    final had = _chords[key];
    _chords[key] = notes;
    if (had != null) {
      _coming.removeWhere((c) => c.$4 == key);
      for (final n in had) {
        if (!_chords.values.any((c) => c.contains(n))) _release(n);
      }
    }
    final apart = notes.length < 2 ? 0.0 : s[_pStrum];
    final way = strumWays[s[_pWay].round()];
    final up = way == 'by_turns' ? _upNext : way == 'up';
    _upNext = !_upNext;
    for (final (i, n) in (up ? notes : notes.reversed).indexed) {
      final late = (i * apart * rate).round();
      late == 0 ? _press(n, velocity) : _coming.add((late, n, velocity, key));
    }
  }

  void noteOff(int key) {
    _coming.removeWhere((c) => c.$4 == key);
    // A note that another key plays as well goes on.
    for (final n in _chords.remove(key) ?? const <int>[]) {
      if (!_chords.values.any((c) => c.contains(n))) _release(n);
    }
  }

  /// The strums' next notes, [step] samples on.
  void _strum() {
    for (var i = 0; i < _coming.length; i++) {
      final (late, n, velocity, key) = _coming[i];
      if (late > step) {
        _coming[i] = (late - step, n, velocity, key);
      } else {
        _coming.removeAt(i--);
        _press(n, velocity);
      }
    }
  }

  void _press(int key, double velocity) {
    _fingers.remove(key);
    if (_fingers.isEmpty) _finger = 0;
    _still = 0;
    if (_pattern.down.isEmpty) _chop.restart();
    if (!_pattern.press(_shared, key, velocity)) _on(key, velocity);
  }

  void _release(int key) {
    _fingers.remove(key);
    if (!_pattern.release(key)) _off(key);
  }

  void _on(int key, double velocity) {
    _held
      ..remove(key)
      ..add(key);
    final most = _keys;
    final from =
        (_patch['voice.glide'] > 0 || _set.linked || _set.second != null) &&
            _lastKey >= 0
        ? _lastKey
        : null;
    _lastKey = _set.pitch(key);
    if (most == 1) {
      for (final v in _voices) {
        if (!v.idle && v.held) {
          v
            ..finger = _plays ? _finger : _fingers[key] ?? 0
            ..start(_set, key, velocity, legato: true);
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
      ..steps = _pattern.turn
      ..finger = _plays ? _finger : _fingers[key] ?? 0
      ..start(_set, key, velocity, from: from, bend: _bendNow, wheel: wheel)
      ..order = _count++;
    _newest = free;
    for (var i = 0; i < 2; i++) {
      if (_set.now[_pLfo[i] + 3] > 0.5) _lfo[i].start(restart: true);
      _lfo[i].fadeAgain();
    }
  }

  void _off(int key) {
    _held.remove(key);
    if (_keys == 1 && _held.isNotEmpty) {
      // One line: it goes back to the key still down, unless that is heard
      // already (the sound may have had more notes a moment ago).
      final last = _held.last;
      final back = _voices.where((v) => v.held && v.note == key).firstOrNull;
      if (back != null && !_voices.any((v) => v.held && v.note == last)) {
        back
          ..note = last
          ..finger = _fingers[last] ?? 0;
        _lastKey = _set.pitch(last);
      }
    }
    for (final v in _voices) {
      if (v.held && v.note == key) v.stop();
    }
  }

  void allOff() {
    _chords.clear();
    _coming.clear();
    _held.clear();
    _pattern.clear();
    for (final v in _voices) {
      if (v.held) v.stop();
    }
  }

  void process(Float32List out, int frames) {
    for (var at = 0; at < frames; at += step) {
      if (_coming.isNotEmpty) _strum();
      _l.fillRange(0, _over, 0);
      _r.fillRange(0, _over, 0);
      _set.slide(_glide);
      _bendNow += (bend - _bendNow) * 0.12;
      _pattern.next(_shared, at / rate * beat.hz);
      for (final v in _voices) {
        if (v.idle) continue;
        v
          ..steps = _pattern.turn
          ..add(_l, _r, _bendNow, wheel);
      }
      _turnShared();
      final s = _shared;
      // Overdrive while still at twice the rate, where what it adds
      // above hearing can be taken off again.
      _dirt.process(_l, _r, _over, s[_pDirt], s[_pTone], rate * 2.0);
      _halve[0].run(_l, out, at, 0);
      _halve[1].run(_r, out, at, 1);
      _bit.setRange(0, step * 2, out, at * 2);
      _crush.process(_bit, step, s[_pCrush], s[_pCrush + 1], s[_pCrush + 2]);
      _vowel.process(_bit, step, s[_pVowel], s[_pVowel + 1], s[_pVowel + 2]);
      _shift.process(_bit, step, s[_pShift], s[_pShift + 1]);
      _flanger.process(
        _bit,
        step,
        s[_pFlanger],
        s[_pFlanger + 1],
        s[_pFlanger + 2],
        s[_pFlanger + 3],
      );
      _tune();
      if (_chain.specs.isNotEmpty) _chain.process(_bit, step);
      out.setRange(at * 2, (at + step) * 2, _bit);
    }
    final s = _shared;
    _ensemble.process(out, frames, s[_pEns], s[_pEns + 1], s[_pEns + 2]);
    _rotor.process(out, frames, s[_pRotor], s[_pRotor + 1], s[_pRotor + 2]);
    _room.process(
      out,
      frames,
      mix: s[_pRoom],
      time: s[_pRoom + 1],
      size: s[_pRoom + 2],
      dark: s[_pRoom + 3],
      wait: s[_pRoom + 4],
      shimmer: s[_pShimmer],
    );
    _chop.process(
      out,
      frames,
      s[_pChop],
      beat.rate(s[_pCsync], s[_pChop + 1]),
      s[_pChop + 2],
      s[_pChop + 3],
    );
    _squeeze.process(
      out,
      frames,
      s[_pSqueeze],
      s[_pSqueeze + 1],
      s[_pSqueeze + 2],
    );
    final want = math.pow(10, s[_pVolume] / 20).toDouble();
    if (_volume < 0) _volume = want;
    for (var i = 0; i < frames; i++) {
      _volume += (want - _volume) * 0.002;
      out[i * 2] *= _volume;
      out[i * 2 + 1] *= _volume;
    }
    var top = 0.0;
    for (var i = 0; i < frames * 2; i++) {
      final x = out[i].abs();
      if (x > top) top = x;
    }
    _still = top > 1e-5 || sounding > 0 ? 0 : _still + frames;
  }
}
