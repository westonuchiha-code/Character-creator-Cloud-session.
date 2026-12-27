// People: the small sounds a person makes without words (a laugh, a
// gasp, a sigh), for the emotion poses and the talk, hurt and dodge
// moves. Each comes in five versions with their own source:
//   human    a throat: a glottal pulse through vowel shapes.
//   cartoon  the analog synth sliding and wobbling.
//   mouth    a speech chip.
//   lab      a mouth drawn as a wavetable, through the effects chain.
//   c64      the SID chip's sync voice, which can almost speak.
// The pitch knob makes a higher or lower voice, size a bigger or
// smaller throat (a child, a giant): one recipe serves everyone.
import 'package:chip_synth/chip_synth.dart' show Wavetable;
import 'package:fx_kit/fx_kit.dart' show EffectSpec;

import '../dsp.dart';
import '../sound.dart';
import '../loudness.dart';
import 'common.dart';
import 'creature.dart' show throat;
import 'designs.dart';
import 'lab.dart';
import 'ui_sets.dart';

/// The versions this file and things.dart add to the designs' names.
const versionAbout = <String, String>{
  'human': 'A person\'s own throat: pulses through vowel shapes.',
  'real': 'Like the thing itself.',
  'lab': 'Waves drawn in code, morphing in our wavetable synth, through the effects chain.',
};

typedef _Mouth = List<(Object, double, double)>;

const _Mouth _ah = [
  (730.0, 7, 1),
  (1090.0, 8, 0.7),
  (2440.0, 9, 0.35),
  (3400.0, 9, 0.15),
];
const _Mouth _oh = [(500.0, 6, 1), (850.0, 8, 0.6), (2400.0, 9, 0.15)];
const _Mouth _uh = [(600.0, 6, 1), (1190.0, 8, 0.6), (2390.0, 9, 0.25)];
const _Mouth _ee = [(330.0, 6, 0.6), (2250.0, 7, 1.6), (3000.0, 8, 1.1)];
const _Mouth _mm = [(260.0, 5, 1), (1000.0, 9, 0.12), (2200.0, 9, 0.06)];

/// One breath-shaped piece of voice: up in [rise], then held and gone.
Sig _v(
  Knobs k,
  double sec,
  Curve f0,
  _Mouth mouth, {
  double rise = 0.03,
  double breath = 0.15,
  double rough = 0,
  double g = 0,
}) => db(
  env(throat(k, sec, f0, mouth, breath: breath, rough: rough), [
    0, 0, k.d(rise), 1, k.d(sec * 0.55), 0.75, k.d(sec), 0, //
  ]),
  g,
);

/// Breath through an open mouth: no voice in it.
Sig _air(Knobs k, double sec, double from, double to, {double peakAt = 0.4}) =>
    swell(
      mix([
        bp(
          white(k.d(sec), k.r),
          (double t) => k.f(from + (to - from) * t / k.d(sec)),
          q: 1.6,
        ),
        db(bp(white(k.d(sec), k.r), k.f(from * 2.3), q: 2), -6),
      ]),
      peakAt: peakAt,
      sharp: 1.4,
    );

/// Each take is a slightly different throat, voice and pace, as the
/// same person never laughs the same way twice.
Knobs _take(Knobs k) => Knobs(
  r: k.r,
  variation: k.variation,
  pitch: k.pitch * k.by(const [1.0, 0.86, 1.17]),
  size: k.size * k.by(const [1.0, 1.12, 0.92]),
  length: k.length * k.by(const [1.0, 1.16, 0.86]),
);

typedef _Make = Sig Function(Knobs k);

class _Voice {
  const _Voice(
    this.about,
    this.moves,
    this.human,
    this.cartoon,
    this.word,
    this.sid, {
    this.wordHz = 150,
    this.wordRate = 1.2,
    this.glide = 70,
    this.wobble = 0,
  });
  final String about;

  /// Moves it goes with (the rest are in the creators' table).
  final List<String> moves;
  final _Make human;
  final List<N> cartoon, sid;
  final String word;
  final double wordHz, wordRate, glide, wobble;
}

final Map<String, _Voice> _voices = {
  'laugh': _Voice(
    'Laughing out loud',
    ['emoLaughter', 'emoAmusement'],
    (k) => mix([
      for (var i = 0; i < 5; i++)
        at(
          k.d(0.17 * i),
          _v(
            k,
            0.15,
            (t) => 215 - 12.0 * i - 180 * t,
            _ah,
            breath: 0.35,
            g: -1.2 * i,
          ),
        ),
    ]),
    const [
      (12, 0, 0.07),
      (9, 0.13, 0.07),
      (11, 0.26, 0.07),
      (7, 0.39, 0.07),
      (4, 0.52, 0.12),
    ],
    'ha ha ha ha',
    const [
      (7, 0, 0.08),
      (5, 0.14, 0.08),
      (4, 0.28, 0.08),
      (2, 0.42, 0.08),
      (0, 0.56, 0.12),
    ],
    wordHz: 170,
    wordRate: 1.5,
  ),
  'giggle': _Voice(
    'A giggle behind a hand',
    ['emoTease', 'emoMischief'],
    (k) => mix([
      for (var i = 0; i < 6; i++)
        at(
          k.d(0.095 * i),
          _v(
            k,
            0.08,
            (t) => 390 + (i.isEven ? 30.0 : -20.0) - 300 * t,
            _ee,
            breath: 0.4,
            g: i == 5 ? -4 : -0.6 * i,
          ),
        ),
    ]),
    const [
      (24, 0, 0.04),
      (27, 0.08, 0.04),
      (24, 0.16, 0.04),
      (28, 0.24, 0.04),
      (31, 0.32, 0.07),
    ],
    'hee hee hee',
    const [
      (19, 0, 0.04),
      (22, 0.08, 0.04),
      (19, 0.16, 0.04),
      (22, 0.24, 0.04),
      (24, 0.32, 0.07),
    ],
    wordHz: 290,
    wordRate: 1.8,
    glide: 15,
  ),
  'cry': _Voice(
    'Crying: a long wavering wail',
    ['emoCrying', 'emoGrief', 'sadKneel'],
    (k) => mix([
      _v(
        k,
        0.75,
        (t) => 330 + 60 * t - 190 * t * t + 14 * (t * 9 % 1 < 0.5 ? 1 : -1),
        _ah,
        rise: 0.12,
        breath: 0.25,
      ),
      at(k.d(0.8), db(_air(k, 0.18, 1500, 2300), -9)),
      at(
        k.d(1.0),
        _v(k, 0.5, (t) => 290 - 150 * t, _uh, rise: 0.06, breath: 0.3, g: -4),
      ),
    ]),
    const [(14, 0, 0.1), (19, 0.1, 0.25), (12, 0.35, 0.35), (7, 0.7, 0.35)],
    'waaah',
    const [(12, 0, 0.2), (15, 0.2, 0.25), (8, 0.45, 0.45)],
    wordHz: 250,
    wordRate: 0.7,
    glide: 160,
    wobble: 90,
  ),
  'sob': _Voice(
    'Sobbing: catches of breath with a little voice in them',
    ['emoBawling', 'emoHollowDread'],
    (k) => mix([
      for (var i = 0; i < 3; i++) ...[
        at(k.d(0.3 * i), db(_air(k, 0.09, 1400, 2400), -7)),
        at(
          k.d(0.3 * i + 0.1),
          _v(
            k,
            0.14,
            (t) => 285 - 22.0 * i - 260 * t,
            _uh,
            breath: 0.45,
            g: -1.5 * i,
          ),
        ),
      ],
    ]),
    const [
      (9, 0, 0.04),
      (4, 0.04, 0.09),
      (8, 0.26, 0.04),
      (3, 0.3, 0.09),
      (6, 0.52, 0.04),
      (0, 0.56, 0.16),
    ],
    'huh huh huh',
    const [(5, 0, 0.1), (3, 0.24, 0.1), (0, 0.48, 0.18)],
    wordHz: 200,
    wordRate: 1.1,
    glide: 50,
    wobble: 60,
  ),
  'gasp': _Voice(
    'A sharp breath in',
    ['startled', 'emoShock', 'emoSurprise'],
    (k) => mix([
      _air(k, 0.32, 900, 2600, peakAt: 0.75),
      db(_v(k, 0.12, (t) => 330 + 900 * t, _uh, rise: 0.05, breath: 0.8), -12),
    ]),
    const [(0, 0, 0.03), (29, 0.03, 0.14)],
    'hhuh',
    const [(5, 0, 0.03), (17, 0.03, 0.03), (29, 0.06, 0.12)],
    wordHz: 260,
    wordRate: 1.9,
    glide: 110,
  ),
  'sigh': _Voice(
    'A long breath out',
    ['emoRelief', 'emoBoredom', 'emoExhaustion'],
    (k) => mix([
      _air(k, 0.95, 1500, 600, peakAt: 0.2),
      db(_v(k, 0.7, (t) => 185 - 95 * t, _uh, rise: 0.08, breath: 0.6), -7),
    ]),
    const [(9, 0, 0.05), (-5, 0.05, 0.55)],
    'haaah',
    const [(4, 0, 0.12), (-1, 0.12, 0.16), (-7, 0.28, 0.35)],
    wordHz: 105,
    wordRate: 0.7,
    glide: 380,
  ),
  'yawn': _Voice(
    'A yawn: the mouth opening wide and shutting',
    ['emoSleepiness', 'dozing', 'getUp'],
    (k) => env(
      throat(k, 1.35, (t) => 165 + 110 * t - 105 * t * t, [
        (
          (double t) =>
              320 + 430 * (1 - (t / 0.6 - 1) * (t / 0.6 - 1)).clamp(0.0, 1.0),
          6,
          1,
        ),
        (
          (double t) =>
              800 + 380 * (1 - (t / 0.6 - 1) * (t / 0.6 - 1)).clamp(0.0, 1.0),
          7,
          0.6,
        ),
        (2400.0, 9, 0.2),
      ], breath: 0.6),
      [0, 0, k.d(0.35), 0.9, k.d(0.8), 0.8, k.d(1.35), 0],
    ),
    const [(-5, 0, 0.05), (9, 0.05, 0.45), (-7, 0.5, 0.55)],
    'aaaoowwn',
    const [(-2, 0, 0.3), (5, 0.3, 0.35), (-5, 0.65, 0.4)],
    wordHz: 115,
    wordRate: 0.6,
    glide: 320,
  ),
  'scream': _Voice(
    'A scream',
    ['emoTerror', 'emoPanic', 'fall'],
    (k) => mix([
      _v(
        k,
        0.95,
        (t) => 620 + 240 * t - 330 * t * t,
        _ah,
        rise: 0.05,
        breath: 0.3,
        rough: 0.35,
      ),
      db(
        _v(
          k,
          0.95,
          (t) => 624 + 240 * t - 330 * t * t,
          _ee,
          rise: 0.08,
          breath: 0.2,
        ),
        -8,
      ),
    ]),
    const [(19, 0, 0.04), (36, 0.04, 0.6)],
    'aaaah',
    const [(24, 0, 0.05), (31, 0.05, 0.6)],
    wordHz: 330,
    wordRate: 0.6,
    glide: 60,
    wobble: 120,
  ),
  'grumble': _Voice(
    'A low angry grumble',
    ['emoAnnoyance', 'emoRage', 'angryFists'],
    (k) => mix([
      _v(
        k,
        0.5,
        (t) => 105 + 12 * (t * 5 % 1),
        _uh,
        rise: 0.06,
        rough: 0.8,
        breath: 0.2,
      ),
      at(
        k.d(0.42),
        _v(k, 0.28, (t) => 125 - 60 * t, _oh, rough: 0.7, breath: 0.25, g: -2),
      ),
    ]),
    const [(-12, 0, 0.16), (-10, 0.16, 0.12), (-14, 0.28, 0.25)],
    'grumble grumble',
    const [(-14, 0, 0.18), (-12, 0.18, 0.12), (-15, 0.3, 0.28)],
    wordHz: 75,
    wordRate: 0.8,
    glide: 60,
    wobble: 150,
  ),
  'hum': _Voice(
    'A pleased little hum',
    ['emoContentment', 'emoJoy', 'emoSerene'],
    (k) => mix([
      _v(k, 0.24, (t) => 220 + 10 * t, _mm, rise: 0.05, breath: 0.05),
      at(
        k.d(0.22),
        _v(k, 0.42, (t) => 277 - 30 * t, _mm, rise: 0.05, breath: 0.05),
      ),
    ]),
    const [(3, 0, 0.16), (7, 0.18, 0.26)],
    'mm mmm',
    const [(3, 0, 0.16), (7, 0.18, 0.28)],
    wordHz: 190,
    wordRate: 1,
    glide: 30,
  ),
  'huh': _Voice(
    'A puzzled "huh?" that goes up at the end',
    ['emoConfusion', 'emoCuriosity', 'emoSuspicious'],
    (k) => mix([
      db(_air(k, 0.07, 1300, 1500), -8),
      at(
        k.d(0.04),
        _v(k, 0.3, (t) => 170 + 1100 * t * t, _uh, rise: 0.03, breath: 0.2),
      ),
    ]),
    const [(2, 0, 0.1), (14, 0.1, 0.12)],
    'huh',
    const [(0, 0, 0.1), (4, 0.1, 0.06), (11, 0.16, 0.12)],
    wordHz: 175,
    wordRate: 1.1,
    glide: 90,
  ),
  'effort': _Voice(
    'A short shout of effort',
    ['attack', 'kick', 'punch', 'swordCut'],
    (k) => mix([
      db(
        burst(k.r, k.d(0.05), lo: k.f(700), hi: k.f(4000), tau: k.d(0.015)),
        -8,
      ),
      at(
        k.d(0.015),
        _v(
          k,
          0.19,
          (t) => 265 - 420 * t,
          _ah,
          rise: 0.012,
          breath: 0.25,
          rough: 0.2,
        ),
      ),
    ]),
    const [(9, 0, 0.03), (16, 0.03, 0.05), (4, 0.08, 0.08)],
    'hah',
    const [(12, 0, 0.05), (7, 0.05, 0.1)],
    wordHz: 165,
    wordRate: 1.9,
    glide: 35,
  ),
  'ugh': _Voice(
    'A grunt of pain',
    ['hit', 'hitHeavy', 'hurt', 'knockedBack'],
    (k) => mix([
      _v(
        k,
        0.24,
        (t) => 200 - 330 * t,
        _uh,
        rise: 0.01,
        rough: 0.5,
        breath: 0.35,
      ),
      at(k.d(0.18), db(_air(k, 0.16, 1100, 700, peakAt: 0.2), -11)),
    ]),
    const [(5, 0, 0.03), (-9, 0.03, 0.18)],
    'oof',
    const [(4, 0, 0.05), (-3, 0.05, 0.06), (-10, 0.11, 0.12)],
    wordHz: 125,
    wordRate: 1.5,
    glide: 80,
    wobble: 60,
  ),
  'shiver': _Voice(
    'Teeth chattering and a shaky breath',
    ['emoFear', 'emoAnxiety', 'emoJitters'],
    (k) => mix([
      db(tremolo(_air(k, 0.7, 1300, 1700, peakAt: 0.4), 13 / k.d(1), 0.7), -7),
      db(
        tremolo(
          _v(k, 0.6, (t) => 235 + 20 * t, _uh, rise: 0.1, breath: 0.4),
          13 / k.d(1),
          0.9,
        ),
        -5,
      ),
      for (var i = 0; i < 9; i++)
        at(
          k.d(0.075 * i + k.r.range(0, 0.012)),
          db(
            ring(0.03, [Mode(k.f(2100), 0.022), Mode(k.f(3300), 0.014, 0.6)]),
            -9,
          ),
        ),
    ]),
    const [
      (14, 0, 0.03),
      (12, 0.07, 0.03),
      (14, 0.14, 0.03),
      (12, 0.21, 0.03),
      (14, 0.28, 0.03),
      (12, 0.35, 0.05),
    ],
    'b b b brrr',
    const [
      (9, 0, 0.03),
      (8, 0.06, 0.03),
      (9, 0.12, 0.03),
      (8, 0.18, 0.03),
      (9, 0.24, 0.03),
      (8, 0.3, 0.08),
    ],
    wordHz: 140,
    wordRate: 1.6,
    glide: 10,
    wobble: 40,
  ),
  'munch': _Voice(
    'Eating: three crunchy bites and a swallow',
    ['emoMunching'],
    (k) => mix([
      for (var i = 0; i < 3; i++)
        at(
          k.d(0.21 * i),
          scatter(
            k.d(0.13),
            12,
            k.r,
            (r, t) => gain(
              bp(
                burst(r, 0.02, lo: k.f(500), hi: k.f(5000), tau: 0.004),
                k.f(r.range(900, 2600)),
                q: 1.2,
              ),
              r.range(0.3, 1),
            ),
            density: (t) => 1 - t / k.d(0.15),
          ),
        ),
      at(
        k.d(0.72),
        decay(
          osc(k.d(0.09), (double t) => k.f(240 + 1500 * t)),
          k.d(0.03),
          attack: 0.01,
        ),
      ),
    ]),
    const [
      (4, 0, 0.03),
      (9, 0.05, 0.03),
      (4, 0.2, 0.03),
      (9, 0.25, 0.03),
      (2, 0.42, 0.03),
      (-6, 0.45, 0.09),
    ],
    'nyum nyum',
    const [
      (0, 0, 0.04),
      (5, 0.05, 0.04),
      (0, 0.2, 0.04),
      (5, 0.25, 0.04),
      (-7, 0.42, 0.1),
    ],
    wordHz: 160,
    wordRate: 1.5,
    glide: 30,
  ),
};

/// The lab versions: the mouth's table near this pitch, its parts
/// (0 = shut, 0.25 oh, 0.5 uh, 0.75 ah, 1 ee) and its effects.
final Map<String, (double, List<Lab>, List<EffectSpec>)> _lab = {
  'laugh': (
    210,
    const [
      (0, 0.12, 240, 205, 0.45, 0.8, 0),
      (0.16, 0.12, 230, 195, 0.45, 0.8, -1),
      (0.32, 0.12, 215, 185, 0.45, 0.8, -2),
      (0.48, 0.12, 200, 170, 0.45, 0.75, -3),
      (0.64, 0.18, 185, 140, 0.5, 0.7, -4),
    ],
    labWide,
  ),
  'giggle': (
    420,
    const [
      (0, 0.07, 430, 400, 0.8, 1, 0),
      (0.09, 0.07, 470, 430, 0.8, 1, 0),
      (0.18, 0.07, 430, 400, 0.8, 1, -1),
      (0.27, 0.07, 480, 440, 0.8, 1, -1),
      (0.36, 0.12, 530, 420, 0.8, 1, -3),
    ],
    labEcho,
  ),
  'cry': (
    300,
    const [
      (0, 0.3, 290, 390, 0.3, 0.75, 0),
      (0.28, 0.5, 390, 250, 0.75, 0.4, 0),
      (0.85, 0.45, 320, 190, 0.6, 0.2, -4),
    ],
    [...labShake],
  ),
  'sob': (
    260,
    const [
      (0, 0.05, 330, 360, 0.5, 0.6, -8),
      (0.07, 0.15, 290, 220, 0.55, 0.3, 0),
      (0.32, 0.05, 320, 350, 0.5, 0.6, -9),
      (0.39, 0.15, 270, 205, 0.55, 0.3, -1),
      (0.64, 0.24, 250, 160, 0.5, 0.1, -3),
    ],
    labWide,
  ),
  'gasp': (320, const [(0, 0.24, 240, 560, 0.25, 0.8, 0)], labPhase),
  'sigh': (150, const [(0, 0.75, 215, 100, 0.75, 0.05, 0)], labPhase),
  'yawn': (
    170,
    const [(0, 0.5, 130, 215, 0.05, 0.75, 0), (0.48, 0.7, 215, 95, 0.75, 0, 0)],
    labWide,
  ),
  'scream': (
    640,
    const [
      (0, 0.12, 430, 760, 0.5, 0.75, 0),
      (0.11, 0.7, 760, 560, 0.75, 0.9, 0),
    ],
    labDirt,
  ),
  'grumble': (
    90,
    const [
      (0, 0.22, 95, 82, 0.1, 0.4, 0),
      (0.2, 0.2, 100, 86, 0.4, 0.1, 0),
      (0.4, 0.28, 92, 62, 0.2, 0.45, -1),
    ],
    labDirt,
  ),
  'hum': (
    230,
    const [(0, 0.2, 220, 224, 0, 0.06, 0), (0.22, 0.4, 277, 270, 0.06, 0, 0)],
    labWide,
  ),
  'huh': (190, const [(0, 0.28, 165, 310, 0.3, 0.7, 0)], labEcho),
  'effort': (230, const [(0, 0.17, 300, 175, 0.75, 0.55, 0)], labDirt),
  'ugh': (150, const [(0, 0.24, 210, 92, 0.6, 0.2, 0)], labCrush),
  'shiver': (240, const [(0, 0.6, 225, 255, 0.4, 0.6, 0)], labShake),
  'munch': (
    180,
    const [
      (0, 0.09, 150, 210, 0.05, 0.6, 0),
      (0.17, 0.09, 145, 205, 0.05, 0.6, -1),
      (0.34, 0.09, 150, 210, 0.05, 0.6, -2),
      (0.54, 0.14, 210, 95, 0.4, 0, 0),
    ],
    labCrush,
  ),
};

final _tables = <double, Wavetable>{};

/// Every version of every voice: `voice_<what>_<version>`.
final List<Sfx> voiceSounds = [
  for (final e in _voices.entries)
    for (final (version, make) in <(String, _Make)>[
      ('human', (k) => e.value.human(_take(k))),
      (
        'cartoon',
        (k) => poly(
          k,
          zipSynth.copyWith(
            glideMs: e.value.glide,
            vibratoCents: e.value.wobble,
            vibratoRate: 9,
            resonance: 0.65,
            release: 0.06,
          ),
          e.value.cartoon,
          tail: 0.12,
          y: 0.55,
        ),
      ),
      (
        'lab',
        (k) {
          final (hz, parts, chain) = _lab[e.key]!;
          return labPlay(
            k,
            _tables[hz] ??= mouthTable(hz),
            parts,
            chain: chain,
          );
        },
      ),
      (
        'mouth',
        (k) => say(k, e.value.word, hz: e.value.wordHz, rate: e.value.wordRate),
      ),
      (
        'c64',
        (k) => fadeOut(
          chipLine(k, 'sid', 'sync', e.value.sid, root: -8, to: 0.35, bend: -1),
        ),
      ),
    ])
      Sfx(
        'voice_${e.key}_$version',
        '${e.value.about}. ${versionAbout[version] ?? designAbout[version] ?? setAbout[version]}',
        mono(make),
        variations: version == 'human' ? 3 : 1,
        level: voiceLevel[e.key]!,
        maxSeconds: 2.5,
        fits: [for (final m in e.value.moves) Fit('move', m)],
        tags: {
          'set': version,
          'event': e.key,
          'voice': true,
          if (version == 'mouth') 'chip': 'speech',
          if (version == 'c64') 'chip': 'sid',
        },
      ),
];
