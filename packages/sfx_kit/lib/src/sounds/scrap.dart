// Monsters built from junkyard parts: panels that creak as they move,
// scrap footsteps, an engine for a voice, jaws of metal, parts letting
// go one by one, and the whole machine falling apart. Each comes in
// several versions made in different ways (sheet metal, a real engine's
// firing, FM, wavetables, old chips), not one sound at other pitches.
import 'dart:math' as math;

import '../dsp.dart';
import '../loudness.dart';
import '../sound.dart';
import 'battle.dart' show clack, lean, metalHit;
import 'car.dart' show Eng, engine;
import 'common.dart';
import 'designs.dart' show fmLine;
import 'lab.dart' show buzzTable, labPlay, metalTable;
import 'magic.dart' show flutter;
import 'ui_sets.dart' show chipLine;
import 'world.dart' show creak;

typedef _Make = Sig Function(Knobs k);

/// A big worn-out engine: slow, lumpy, far too deep for a car.
const _beast = Eng(
  'beast',
  4,
  [(58, 0.11, 1), (117, 0.09, 0.9), (290, 0.05, 0.7), (640, 0.03, 0.4)],
  [1, 0.55, 0.9, 0.4],
  rasp: 1.1,
  grit: 0.9,
  top: 4200,
);

/// A small two-stroke off a mower: thin, rasping, all exhaust.
const _mower = Eng(
  'mower',
  1,
  [(190, 0.05, 1), (410, 0.04, 0.9), (980, 0.025, 0.8), (2100, 0.012, 0.5)],
  [1],
  rasp: 1.5,
  grit: 0.9,
  top: 6000,
);

/// A dog-sized engine: between the two, short pipe, quick to bark.
const _hound = Eng(
  'hound',
  2,
  [(118, 0.07, 1), (265, 0.055, 1), (610, 0.035, 0.8), (1350, 0.02, 0.5)],
  [1, 0.7],
  rasp: 1.3,
  grit: 0.9,
  top: 5600,
);

/// Sheet metal struck: many close notes from [lo] to [hi].
Sig _sheet(
  Knobs k,
  double lo,
  double hi,
  double t60, {
  int count = 14,
  double tilt = 0.5,
}) => ring(
  k.d(t60) * 1.1,
  plateModes(k.f(lo), k.f(hi), k.d(t60), k.r, count: count, tilt: tilt),
);

/// Weight coming down, kept short so small speakers still get the rest.
Sig _weight(Knobs k, double hz, double t60) =>
    lean(thump(k.f(hz), t60: k.d(t60), drop: 2.4), -4);

/// Grit and dust off the ground.
Sig _grit(Knobs k, double sec, {double lo = 500, double hi = 5000}) =>
    burst(k.r, k.d(sec), lo: k.f(lo), hi: k.f(hi), tau: k.d(sec * 0.25));

/// A small loose piece: a nut, a bolt, a bracket.
Sig _bit(Knobs k, Rng r, double lo, double hi, [double t60 = 0.12]) {
  final f = k.f(r.range(lo, hi)), d = k.d(t60);
  return mix([
    ring(d * 1.2, [
      Mode(f, d, 1),
      Mode(f * 2.76, d * 0.6, 0.6),
      Mode(f * 5.4, d * 0.3, 0.35),
    ], r),
    db(tick(r, hz: f * 1.8, ms: 1), -4),
  ]);
}

/// Something bouncing to rest: gaps and levels shrink by [keep].
Sig _bounces(
  Knobs k,
  Sig Function(int i) hit, {
  required double gap,
  double keep = 0.62,
  int count = 7,
  double fall = 4,
}) {
  var t = 0.0, g = gap;
  final out = <Sig>[];
  for (var i = 0; i < count; i++) {
    out.add(at(k.d(t), db(hit(i), -fall * i)));
    t += g * k.r.jit(1, 0.05);
    g *= keep;
  }
  return mix(out);
}

/// A dish spinning down on its rim: the rattle runs faster and faster,
/// gets quieter, and stops dead.
Sig _spinDown(
  Knobs k,
  double sec,
  double lo,
  double hi, {
  double first = 0.13,
  double t60 = 0.07,
  int count = 7,
}) {
  final faces = [
    for (var i = 0; i < 4; i++)
      mix([
        ring(k.d(t60) * 1.2, [
          for (final m in plateModes(
            k.f(lo),
            k.f(hi),
            k.d(t60),
            k.r,
            count: count,
          ))
            m,
        ]),
        db(tick(k.r, hz: k.f(hi), ms: 1), -6),
      ]),
  ];
  final out = <Sig>[];
  var t = 0.0;
  for (var i = 0; t < sec; i++) {
    final left = 1 - t / sec;
    out.add(at(k.d(t), gain(faces[i % 4], 0.25 + 0.75 * left)));
    t += first * math.pow(left, 0.8) + 0.011;
  }
  return mix([
    ...out,
    // The tone under the rattle climbs as it sinks.
    db(
      env(
        osc(k.d(sec), (t) => k.f(lo) * (1 + 1.1 * math.pow(t / k.d(sec), 3))),
        [0, 0, k.d(sec * 0.3), 0.5, k.d(sec * 0.9), 1, k.d(sec), 0],
      ),
      -16,
    ),
  ]);
}

/// A handful of loose pieces landing over [sec], thickest at [peak].
Sig _shower(
  Knobs k,
  double sec,
  int count, {
  double lo = 900,
  double hi = 4200,
  double peak = 0.25,
}) => mix([
  for (var i = 0; i < count; i++)
    at(
      k.d(
        sec *
            (k.r.u() < 0.5
                ? peak * k.r.u()
                : peak + (1 - peak) * math.pow(k.r.u(), 1.7)),
      ),
      gain(_bit(k, k.r, lo, hi, k.r.range(0.04, 0.16)), k.r.range(0.08, 0.6)),
    ),
]);

/// Broken glass falling.
Sig _shards(Knobs k, double sec, int count, {double lo = 2600}) => mix([
  for (var i = 0; i < count; i++)
    at(
      k.d(sec * math.pow(k.r.u(), 1.8)),
      gain(
        ring(k.d(0.12), [
          Mode(k.f(k.r.range(lo, lo * 3)), k.d(k.r.range(0.03, 0.1))),
        ], k.r),
        k.r.range(0.1, 0.6),
      ),
    ),
]);

/// An engine as a voice, its revs following [rpm] (over 0..1).
Sig _throatOf(
  Knobs k,
  Eng e,
  double sec,
  double Function(double u) rpm, {
  double throttle = 0.9,
  double rough = 0,
}) {
  final d = k.d(sec);
  final x = engine(k, e, d, (t) => k.f(rpm(t / d)), throttle: throttle);
  return env(rough == 0 ? x : flutter(x, k.r, hz: 24, depth: rough), [
    0,
    0,
    d * 0.08,
    1,
    d * 0.75,
    0.85,
    d,
    0,
  ]);
}

/// A coil spring let go: a wobbling twang that slides as it settles.
Sig _coil(
  Knobs k,
  double hz,
  double sec, {
  double wob = 13,
  double deep = 0.2,
}) {
  final d = k.d(sec);
  double f(double t) =>
      k.f(hz) *
      (1 + deep * math.exp(-3 * t / d) * math.sin(2 * math.pi * wob * t));
  return mix([
    for (final (m, g, tau) in const [
      (1.0, 0.0, 0.3),
      (2.31, -4.0, 0.22),
      (3.93, -8.0, 0.15),
      (6.2, -11.0, 0.1),
    ])
      db(decay(osc(d, (t) => f(t) * m, wave: Wave.tri), d * tau), g),
    db(tick(k.r, hz: k.f(hz * 7), ms: 2), -4),
  ]);
}

/// Links knocking together, [count] of them, [when] (0..1) placing them.
Sig _links(
  Knobs k,
  double sec,
  int count,
  double lo,
  double hi, {
  double Function(double u)? when,
  double t60 = 0.05,
}) => mix([
  for (var i = 0; i < count; i++)
    at(
      k.d(sec * (when == null ? k.r.u() : when((i + k.r.u()) / count))),
      gain(_bit(k, k.r, lo, hi, t60), k.r.range(0.2, 1)),
    ),
]);

/// Loose pieces in a can shaken [perSec] times a second; [can] is the
/// note of the can itself (0: no can).
Sig _rattle(
  Knobs k,
  double sec,
  double perSec,
  double lo,
  double hi, {
  required double can,
}) {
  final n = (sec * perSec).round();
  return mix([
    for (var i = 0; i < n; i++)
      at(
        k.d(i / perSec + k.r.range(0, 0.25 / perSec)),
        gain(
          mix([
            for (var j = 0; j < 3; j++)
              at(
                k.r.range(0, k.d(0.35 / perSec)),
                gain(_bit(k, k.r, lo, hi, 0.035), k.r.range(0.3, 0.9)),
              ),
            if (can > 0)
              db(
                ring(k.d(0.08), [
                  Mode(k.f(k.r.jit(can, 0.02)), k.d(0.06), 1),
                  Mode(k.f(can * 1.83), k.d(0.04), 0.5),
                ], k.r),
                -3,
              ),
          ]),
          // It swells up and dies off, as a shaken wrist does.
          0.35 + 0.65 * math.sin(math.pi * (i + 0.5) / n),
        ),
      ),
  ]);
}

/// Something long pulled along in [pushes] even pushes, joined into a
/// loop of [sec].
Sig _dragged(
  Knobs k,
  double sec,
  int pushes,
  Sig Function(double n, double Function(double t) push) make,
) {
  const join = 0.25;
  final len = k.d(sec);
  double push(double t) =>
      0.35 + 0.65 * math.pow(math.sin(math.pi * t * pushes / len), 2);
  return seamless(take(make(len + join, push), len + join), join);
}

Sig _air(Sig x, {double size = 0.35, double mix = 0.14}) =>
    room(x, size: size, mix: mix, tail: 0.35);

/// What each moment is, which clips of a monster it goes with, and its
/// versions: what makes that one different, how it is made, its takes.
const _about = <String, String>{
  'creak': 'Metal panels creaking and flexing as a scrap monster moves',
  'step_big': 'A heavy scrap monster\'s footstep (an ape of car parts)',
  'step_small': 'A light scrap monster\'s footstep (a dog of car parts)',
  'growl': 'A machine monster growling low',
  'roar': 'A machine monster roaring',
  'engine_dies': 'A machine monster\'s engine coughing and dying',
  'jaw': 'A jaw of metal snapping shut',
  'panel_hit': 'A body panel hit',
  'bolt': 'A bolt letting go',
  'door_drop': 'A car door dropping off',
  'bumper_drop': 'A bumper falling off and clattering',
  'tyre_drop': 'A tyre coming off, bouncing and rolling to a stop',
  'hubcap': 'A hubcap spinning down on the ground',
  'lamp_break': 'A glass lamp breaking',
  'spring': 'A spring letting go',
  'chain': 'A chain rattling',
  'dog_bark': 'The junkyard dog barking',
  'dog_growl': 'The junkyard dog growling low',
  'dog_howl': 'The junkyard dog howling',
  'dog_run': 'The junkyard dog\'s paw at a run on concrete',
  'snake_hiss': 'The scrap snake hissing',
  'snake_rattle': 'The scrap snake shaking its rattle',
  'snake_strike': 'The scrap snake striking',
  'snake_slither': 'The scrap snake sliding along (loop)',
  'collapse_small': 'A small scrap monster falling to pieces',
  'collapse_middle': 'A middle-sized scrap monster falling to pieces',
  'collapse_big': 'A huge scrap monster falling to pieces',
};

const _clips = <String, List<String>>{
  'creak': ['walk', 'idle', 'battleIdle'],
  'step_big': ['walk', 'run'],
  'step_small': ['walk', 'run'],
  'growl': ['battleIdle', 'guard'],
  'roar': ['attack', 'victory'],
  'engine_dies': ['ko'],
  'jaw': ['attack'],
  'panel_hit': ['hit', 'guard'],
  'dog_bark': ['attack', 'battleIdle'],
  'dog_growl': ['guard', 'battleIdle'],
  'dog_howl': ['victory', 'castMagic'],
  'dog_run': ['run'],
  'snake_hiss': ['battleIdle', 'guard'],
  'snake_rattle': ['battleIdle', 'guard'],
  'snake_strike': ['attack'],
  'snake_slither': ['walk', 'run'],
};

final Map<String, List<(String, String, int, _Make)>> _scrap = {
  'creak': [
    (
      'hinge',
      'a dry door hinge turning',
      3,
      (k) => creak(
        k,
        k.by(const [0.55, 0.75, 0.4]),
        from: k.by(const [70.0, 95.0, 130.0]),
        to: k.by(const [150.0, 70.0, 180.0]),
        body: 1500,
        q: 8,
      ),
    ),
    (
      'sheet',
      'a big thin panel bending: its note bows down and back',
      2,
      (k) {
        final d = k.d(0.8), f = k.by(const [190.0, 260.0]);
        double bow(double t) => 1 + 0.5 * math.sin(math.pi * t / d * 1.5);
        return swell(
          mix([
            for (final (m, g) in const [
              (1.0, 0.0),
              (1.58, -3.0),
              (2.36, -5.0),
              (3.71, -8.0),
              (5.2, -11.0),
            ])
              db(osc(d, (t) => k.f(f * m) * bow(t)), g),
            db(bp(pink(d, k.r), (t) => k.f(2100) * bow(t), q: 3), -3),
          ]),
          peakAt: 0.35,
          sharp: 1.4,
        );
      },
    ),
    (
      'groan',
      'a rusted frame taking the weight: a long low groan',
      2,
      (k) {
        final d = k.d(k.by(const [1.1, 0.8]));
        return swell(
          drive(
            comb(
              flutter(
                bp(brown(d, k.r), k.f(340), q: 0.8),
                k.r,
                hz: 38,
                depth: 0.95,
              ),
              k.f(k.by(const [88.0, 118.0])),
              feedback: 0.96,
              damp: 0.12,
            ),
            0.7,
          ),
          peakAt: 0.4,
          sharp: 1,
        );
      },
    ),
    (
      'ticking',
      'panels clicking past each other, tin popping in and out',
      3,
      (k) => mix([
        for (var i = 0; i < 9; i++)
          at(
            k.d(i * 0.055 + k.r.range(0, 0.03)),
            gain(
              mix([
                clack(k, k.r.range(700, 1900), t60: k.d(0.03)),
                db(_sheet(k, 420, 2600, 0.07, count: 6), -6),
              ]),
              k.r.range(0.25, 1),
            ),
          ),
      ]),
    ),
    (
      'bowed',
      'a wavetable of metal overtones sliding, like a bowed saw blade',
      1,
      (k) => labPlay(k, metalTable, const [
        (0, 0.6, 210, 330, 0.5, 0.9, 0),
        (0.15, 0.55, 316, 240, 0.7, 0.3, -4),
      ]),
    ),
  ],
  'step_big': [
    (
      'plate',
      'steel plate slapped down flat',
      3,
      (k) => _air(
        mix([
          _weight(k, 62, 0.22),
          _sheet(k, 170, 2600, 0.28),
          db(_grit(k, 0.16), -3),
          at(k.d(0.07), db(_sheet(k, 600, 3600, 0.1, count: 7), -10)),
        ]),
      ),
    ),
    (
      'engine_block',
      'solid cast iron: a dead heavy knock and loose parts shaking on it',
      3,
      (k) => mix([
        _weight(k, 74, 0.3),
        ring(k.d(0.09), barModes(k.f(235), k.d(0.07), count: 4, r: k.r), k.r),
        db(_grit(k, 0.22, lo: 200, hi: 1800), 1),
        at(k.d(0.05), db(_shower(k, 0.28, 9, lo: 1500, hi: 4200), -5)),
      ]),
    ),
    (
      'tyre',
      'a foot shod in tyres: rubber thud, gravel, a squeak of tread',
      3,
      (k) => mix([
        _weight(k, 92, 0.16),
        decay(bp(pink(k.d(0.2), k.r), k.f(380), q: 1.2), k.d(0.05)),
        db(
          _grit(
            k,
            k.by(const [0.3, 0.18, 0.45]),
            lo: k.by(const [1400.0, 900.0, 2100.0]),
            hi: 7000,
          ),
          -2,
        ),
        at(
          k.d(0.09),
          db(
            env(
              osc(
                k.d(0.09),
                (double t) => k.f(k.by(const [620, 900, 460]) + 1500 * t),
                wave: Wave.saw,
              ),
              [0, 0, k.d(0.02), 1, k.d(0.09), 0],
            ),
            -21,
          ),
        ),
      ]),
    ),
    (
      'girder',
      'a long steel beam set down: it rings right up the leg',
      2,
      (k) => _air(
        mix([
          _weight(k, 66, 0.2),
          ring(
            k.d(0.9),
            barModes(
              k.f(k.by(const [148.0, 172.0])),
              k.d(0.75),
              count: 7,
              bright: 0.8,
              r: k.r,
            ),
            k.r,
          ),
          db(tick(k.r, hz: k.f(3600), ms: 2), -3),
        ]),
        size: 0.5,
      ),
    ),
  ],
  'step_small': [
    (
      'tin',
      'tin cans for paws: a light hollow tap',
      4,
      (k) => mix([
        ring(k.d(0.1), [
          Mode(k.f(k.r.jit(840, 0.12)), k.d(0.06), 1),
          Mode(k.f(k.r.jit(1490, 0.1)), k.d(0.05), 0.7),
          Mode(k.f(k.r.jit(2650, 0.1)), k.d(0.03), 0.5),
        ], k.r),
        db(_grit(k, 0.04, lo: 1500, hi: 7000), -4),
      ]),
    ),
    (
      'spring',
      'spring legs: a tap and a small twang as it lifts',
      3,
      (k) => mix([
        clack(k, 1300),
        at(
          k.d(0.03),
          db(_coil(k, k.by(const [390.0, 460.0, 340.0]), 0.2, wob: 31), -5),
        ),
      ]),
    ),
    (
      'claws',
      'bolt-ends for claws: three quick clicks and a scratch',
      3,
      (k) => mix([
        for (var i = 0; i < 3; i++)
          at(
            k.d(i * k.r.range(0.018, 0.032)),
            db(_bit(k, k.r, 2300, 4100, 0.03), -2.0 * i),
          ),
        at(
          k.d(0.05),
          db(
            swell(bp(white(k.d(0.09), k.r), k.f(4300), q: 1.4), peakAt: 0.3),
            -9,
          ),
        ),
      ]),
    ),
    (
      'hubcap',
      'hubcaps for feet: a dish set down with a quick wobble',
      3,
      (k) => _bounces(
        k,
        (i) => _sheet(k, 520, 3300, i == 0 ? 0.14 : 0.06, count: 8),
        gap: 0.055,
        keep: 0.7,
        count: 4,
        fall: 5,
      ),
    ),
  ],
  'growl': [
    (
      'idle',
      'a big worn engine idling rough, then leaning on it',
      2,
      (k) => _throatOf(
        k,
        _beast,
        k.by(const [1.5, 1.1]),
        (u) => 620 + 620 * math.sin(math.pi * u),
        rough: 0.3,
      ),
    ),
    (
      'gearbox',
      'dry gears grinding against each other',
      2,
      (k) {
        final d = k.d(k.by(const [1.1, 0.8]));
        double teeth(double t) => k.f(46 + 34 * math.sin(math.pi * t / d));
        return swell(
          drive(
            mix([
              bp(
                voiceSource(d, teeth, k.r, jitter: 0.3, rough: 0.8),
                k.f(760),
                q: 2.4,
              ),
              db(
                bp(
                  voiceSource(d, (t) => teeth(t) * 1.51, k.r, jitter: 0.35),
                  k.f(2300),
                  q: 3,
                ),
                -3,
              ),
            ]),
            0.8,
          ),
          peakAt: 0.45,
          sharp: 0.8,
        );
      },
    ),
    (
      'fm',
      'AdLib brass held far too low, so it snarls',
      1,
      (k) => fadeOut(
        flutter(
          drive(
            fmLine(k, 'brass', const [(-27, 0, 0.9)], to: 0.2, bend: -3),
            0.6,
          ),
          k.r,
          hz: 27,
          depth: 0.6,
        ),
      ),
    ),
    (
      'motor',
      'a wavetable motor straining in its casing',
      1,
      (k) => labPlay(k, buzzTable, const [
        (0, 1.1, 62, 92, 0.4, 1, 0),
        (0.05, 1.0, 93.5, 137, 1, 0.5, -5),
      ]),
    ),
  ],
  'roar': [
    (
      'revs',
      'the engine flung wide open, metal shaking with it',
      2,
      (k) => _air(
        mix([
          _throatOf(
            k,
            _beast,
            k.by(const [1.6, 1.25]),
            (u) =>
                800 +
                2900.0 * math.pow(math.max(0, math.sin(math.pi * u)), 0.7),
          ),
          db(_links(k, 1.2, 60, 700, 2600, t60: 0.05), -19),
        ]),
        size: 0.55,
      ),
    ),
    (
      'horns',
      'car horns jammed on, bending down, with the engine under them',
      1,
      (k) {
        final d = k.d(1.3);
        return _air(
          mix([
            for (final (f, g) in const [
              (311.0, 0.0),
              (392.0, -1.0),
              (466.0, -4.0),
            ])
              db(
                env(
                  bp(
                    osc(
                      d,
                      (t) => k.f(f) * (1 - 0.28 * math.pow(t / d, 3)),
                      wave: Wave.saw,
                    ),
                    k.f(1400),
                    q: 0.7,
                  ),
                  [0, 0, 0.03, 1, d * 0.8, 0.8, d, 0],
                ),
                g,
              ),
            db(_throatOf(k, _beast, 1.3, (u) => 1500 - 700 * u), -3),
          ]),
          size: 0.6,
        );
      },
    ),
    (
      'mower',
      'a small two-stroke screaming: the little one\'s roar',
      2,
      (k) => _throatOf(
        k,
        _mower,
        k.by(const [1.0, 0.75]),
        (u) => 2600 + 5200 * math.sin(math.pi * math.pow(u, 0.7)),
      ),
    ),
    (
      'steel',
      'sheet steel torn open: a shriek over a deep body',
      1,
      (k) {
        final d = k.d(1.2);
        double f(double t) => k.f(520) * (1 + 0.9 * math.sin(math.pi * t / d));
        return _air(
          swell(
            mix([
              drive(
                comb(
                  flutter(bp(white(d, k.r), f, q: 2), k.r, hz: 60, depth: 0.8),
                  k.f(173),
                  feedback: 0.9,
                  damp: 0.1,
                ),
                0.9,
              ),
              db(bp(white(d, k.r), (t) => f(t) * 4.3, q: 9), 3),
            ]),
            peakAt: 0.3,
            sharp: 0.8,
          ),
          size: 0.6,
        );
      },
    ),
    (
      'c64',
      'a Commodore 64 sync roar',
      1,
      (k) => fadeOut(
        chipLine(
          k,
          'sid',
          'sync',
          const [(-20, 0, 0.9)],
          bend: 11,
          to: 0.1,
          timbre: 0.3,
          timbreTo: 1,
        ),
      ),
    ),
  ],
  'engine_dies': [
    (
      'cough',
      'it catches, coughs three times, and shudders still',
      2,
      (k) {
        final gaps = k.by(const [
          [0.0, 0.62, 0.98, 1.4],
          [0.0, 0.45, 0.95, 1.2],
        ]);
        return mix([
          for (final (i, t) in gaps.indexed)
            at(
              k.d(t),
              db(
                mix([
                  _throatOf(
                    k,
                    _beast,
                    i == 0 ? 0.5 : 0.26 + 0.05 * i,
                    (u) => (1300 - 220 * i) * (1 - 0.6 * u),
                  ),
                  db(_grit(k, 0.12, lo: 150, hi: 1600), 2),
                ]),
                -2.5 * i,
              ),
            ),
          at(k.d(1.8), db(_bit(k, k.r, 500, 900, 0.2), -12)),
        ]);
      },
    ),
    (
      'backfire',
      'it races, backfires twice and drops dead',
      1,
      (k) => _air(
        mix([
          _throatOf(k, _mower, 0.7, (u) => 5200 - 3600 * u),
          for (final (t, g) in const [(0.68, 0.0), (1.02, -3.0)])
            at(
              k.d(t),
              db(
                mix([
                  _weight(k, 95, 0.14),
                  burst(
                    k.r,
                    k.d(0.18),
                    lo: k.f(200),
                    hi: k.f(6500),
                    tau: k.d(0.03),
                  ),
                ]),
                g,
              ),
            ),
          at(k.d(1.35), db(_shower(k, 0.4, 5), -9)),
        ]),
      ),
    ),
    (
      'steam',
      'the pressure goes: a hiss sinking under a slowing knock',
      1,
      (k) {
        final d = k.d(2.0);
        return mix([
          env(bp(white(d, k.r), (t) => k.f(5200 - 3900 * t / d), q: 0.8), [
            0,
            0,
            0.03,
            0.8,
            d * 0.5,
            0.35,
            d,
            0,
          ]),
          for (final (i, t) in const [
            0.05,
            0.2,
            0.37,
            0.57,
            0.82,
            1.13,
            1.55,
          ].indexed)
            at(
              k.d(t),
              db(
                mix([clack(k, 480, t60: k.d(0.06)), _weight(k, 110, 0.07)]),
                1.0 - 1.6 * i,
              ),
            ),
        ]);
      },
    ),
    (
      'power_down',
      'a wavetable motor running down until it can\'t turn',
      1,
      (k) => labPlay(k, buzzTable, const [
        (0, 0.35, 190, 160, 0.9, 0.7, 0),
        (0.4, 0.22, 150, 105, 0.8, 0.5, -1),
        (0.7, 0.9, 118, 27, 0.7, 0, -2),
      ]),
    ),
  ],
  'jaw': [
    (
      'bonnet',
      'a bonnet slammed on its catch',
      2,
      (k) => mix([
        db(whoosh(k.d(0.09), k.r, from: k.f(700), to: k.f(1900)), -9),
        at(
          k.d(0.08),
          mix([
            _weight(k, 98, 0.12),
            _sheet(k, 230, 3300, 0.2),
            at(k.d(0.025), db(clack(k, 1700), -1)),
          ]),
        ),
      ]),
    ),
    (
      'trap',
      'a spring trap: the twang, then teeth meeting',
      2,
      (k) => mix([
        db(_coil(k, 310, 0.16, wob: 40, deep: 0.35), -4),
        at(
          k.d(0.055),
          mix([
            for (var i = 0; i < 5; i++)
              at(
                k.d(i * 0.006),
                gain(_bit(k, k.r, 1100, 2600, 0.14), k.r.range(0.5, 1)),
              ),
            db(tick(k.r, hz: k.f(5200), ms: 2), 0),
          ]),
        ),
      ]),
    ),
    (
      'press',
      'a crusher\'s jaw: air, a crunch of tin and a dead stop',
      2,
      (k) => mix([
        db(swell(bp(white(k.d(0.16), k.r), k.f(3400), q: 1), peakAt: 0.8), -9),
        at(k.d(0.14), _weight(k, 80, 0.2)),
        for (var i = 0; i < 6; i++)
          at(
            k.d(0.13 + i * 0.022),
            gain(
              drive(_sheet(k, 330, 2300, 0.05, count: 6), 0.6),
              k.r.range(0.3, 0.8),
            ),
          ),
      ]),
    ),
    (
      'shears',
      'two blades scissoring shut: a rising scrape and a snick',
      2,
      (k) => mix([
        swell(
          mix([
            bp(
              white(k.d(0.15), k.r),
              slide(k.f(2400), k.f(6800), k.d(0.15)),
              q: 5,
            ),
            db(osc(k.d(0.15), slide(k.f(1900), k.f(3700), k.d(0.15))), -14),
          ]),
          peakAt: 0.85,
          sharp: 1.6,
        ),
        at(
          k.d(0.14),
          mix([
            _bit(k, k.r, 2500, 3300, 0.3),
            db(_bit(k, k.r, 3600, 4400, 0.22), -3),
          ]),
        ),
      ]),
    ),
  ],
  'panel_hit': [
    (
      'door',
      'a car door punched: a dull boom with the window rattling in it',
      3,
      (k) => mix([
        _weight(k, 118, 0.13),
        _sheet(k, 160, 1500, 0.22, count: 10, tilt: 0.8),
        for (var i = 0; i < 4; i++)
          at(
            k.d(0.03 + i * 0.027),
            db(tick(k.r, hz: k.f(k.r.range(2600, 3600)), ms: 3), -8.0 - 2 * i),
          ),
      ]),
    ),
    (
      'bonnet',
      'a wide thin panel: it booms, buckles and pops back',
      3,
      (k) => mix([
        _sheet(k, 120, 2900, 0.6, count: 20),
        at(
          k.d(k.by(const [0.16, 0.22, 0.12])),
          db(
            mix([_sheet(k, 300, 1800, 0.12, count: 8), _weight(k, 190, 0.05)]),
            -4,
          ),
        ),
      ]),
    ),
    (
      'barrel',
      'an oil drum: hollow and round',
      3,
      (k) => _air(
        mix([
          ring(k.d(0.7), [
            Mode(k.f(k.r.jit(205, 0.06)), k.d(0.5), 1),
            Mode(k.f(k.r.jit(318, 0.05)), k.d(0.42), 0.8),
            Mode(k.f(k.r.jit(502, 0.05)), k.d(0.3), 0.55),
            Mode(k.f(k.r.jit(811, 0.05)), k.d(0.2), 0.4),
          ], k.r),
          db(_grit(k, 0.03, lo: 700, hi: 3600), -4),
        ]),
        size: 0.25,
        mix: 0.22,
      ),
    ),
    (
      'dent',
      'a soft crunch: the panel gives and stays bent',
      3,
      (k) => mix([
        for (var i = 0; i < 7; i++)
          at(
            k.d(i * 0.014 + k.r.range(0, 0.008)),
            gain(
              drive(_sheet(k, 480, 3300, 0.035, count: 6), 0.8),
              k.r.range(0.4, 1) * (1 - i * 0.1),
            ),
          ),
        db(_weight(k, 135, 0.08), -2),
      ]),
    ),
  ],
  'bolt': [
    (
      'ping',
      'it shears with a ping that hangs in the air',
      3,
      (k) => _air(
        mix([
          tick(k.r, hz: k.f(6000), ms: 1.5),
          _bit(k, k.r, 2300, 3100, 0.55),
        ]),
      ),
    ),
    (
      'skitter',
      'it drops and skips away across the ground',
      3,
      (k) => _bounces(
        k,
        (i) => _bit(k, k.r, 1700, 2900, 0.05),
        gap: 0.17,
        keep: 0.72,
        count: 9,
        fall: 2.6,
      ),
    ),
    (
      'ricochet',
      'it flies off past your ear, whining down',
      2,
      (k) {
        final d = k.d(0.55);
        double f(double t) => k.f(3300) * math.exp(-1.3 * t / d);
        return mix([
          _bit(k, k.r, 2600, 3500, 0.08),
          at(
            0.01,
            env(
              mix([
                tremolo(osc(d, f, wave: Wave.tri), 34, 0.7),
                db(bp(white(d, k.r), f, q: 8), -2),
              ]),
              [0, 0, 0.01, 0.7, d, 0],
            ),
          ),
        ]);
      },
    ),
    (
      'rivets',
      'a row of rivets popping one after another',
      2,
      (k) => mix([
        for (var i = 0; i < 6; i++)
          at(
            k.d(i * 0.062 + k.r.range(0, 0.02)),
            mix([
              db(clack(k, 950 + 130.0 * i, t60: k.d(0.05)), -1),
              db(_grit(k, 0.02, lo: 2500, hi: 9000), -4),
            ]),
          ),
      ]),
    ),
  ],
  'door_drop': [
    (
      'flat',
      'it lands flat: one great slap and the handle rattling',
      2,
      (k) => _air(
        mix([
          _weight(k, 88, 0.2),
          _sheet(k, 150, 2700, 0.4, count: 18),
          db(_grit(k, 0.2), -2),
          at(k.d(0.12), db(_links(k, 0.25, 7, 1300, 2300), -9)),
        ]),
      ),
    ),
    (
      'corner',
      'it lands on a corner, stands a moment and falls over',
      2,
      (k) => mix([
        _bit(k, k.r, 420, 640, 0.25),
        db(_weight(k, 125, 0.1), -3),
        at(k.d(0.2), creak(k, 0.45, from: 90, to: 200, body: 1700)),
        at(
          k.d(0.68),
          mix([
            _weight(k, 84, 0.2),
            _sheet(k, 180, 2300, 0.32, count: 15),
            at(k.d(0.14), db(_sheet(k, 220, 2500, 0.12, count: 9), -8)),
          ]),
        ),
      ]),
    ),
    (
      'window',
      'it lands and its window goes',
      2,
      (k) => mix([
        _weight(k, 96, 0.16),
        _sheet(k, 190, 1700, 0.2, count: 10),
        at(
          k.d(0.05),
          mix([
            burst(
              k.r,
              k.d(0.14),
              lo: k.f(2500),
              hi: k.f(12000),
              tau: k.d(0.03),
            ),
            _shards(k, 0.8, 46),
          ]),
        ),
      ]),
    ),
  ],
  'bumper_drop': [
    (
      'chrome',
      'an old steel one: it rings end to end as each end lands',
      2,
      (k) => _air(
        _bounces(
          k,
          (i) => ring(
            k.d(0.6),
            barModes(
              k.f(i.isEven ? 330 : 415),
              k.d(i == 0 ? 0.5 : 0.25),
              count: 6,
              bright: 0.8,
              r: k.r,
            ),
            k.r,
          ),
          gap: 0.24,
          keep: 0.66,
          count: 6,
          fall: 3.5,
        ),
      ),
    ),
    (
      'plastic',
      'a plastic one: dull slaps, flapping flat',
      2,
      (k) => _bounces(
        k,
        (i) => mix([
          decay(bp(pink(k.d(0.09), k.r), k.f(620), q: 1.4), k.d(0.018)),
          db(clack(k, 540, t60: k.d(0.035)), -1),
          db(_grit(k, 0.03, lo: 1800, hi: 6000), -8),
        ]),
        gap: 0.2,
        keep: 0.7,
        count: 7,
        fall: 3,
      ),
    ),
    (
      'dragged',
      'one end still on, it scrapes along and lets go',
      1,
      (k) {
        final d = k.d(0.75);
        return mix([
          env(
            comb(
              flutter(
                bp(white(d, k.r), k.f(2700), q: 0.9),
                k.r,
                hz: 45,
                depth: 0.8,
              ),
              k.f(262),
              feedback: 0.86,
              damp: 0.2,
            ),
            [0, 0, 0.05, 0.6, d * 0.8, 0.9, d, 0],
          ),
          at(
            k.d(0.76),
            _bounces(
              k,
              (i) => metalHit(k, lo: 300, hi: 4200, t60: 0.22, count: 10),
              gap: 0.16,
              count: 4,
              fall: 5,
            ),
          ),
        ]);
      },
    ),
  ],
  'tyre_drop': [
    (
      'bounce',
      'bouncing high, then rolling off and flopping over',
      2,
      (k) {
        final roll = k.d(0.9);
        return mix([
          _bounces(
            k,
            (i) => mix([
              _weight(k, k.by(const [112.0, 138.0]), 0.12),
              decay(
                bp(
                  pink(k.d(0.14), k.r),
                  k.f(k.by(const [430.0, 640.0])),
                  q: 1.6,
                ),
                k.d(0.03),
              ),
              db(
                ring(k.d(0.12), [
                  Mode(k.f(k.by(const [236.0, 305.0])), k.d(0.1)),
                ]),
                -8,
              ),
            ]),
            gap: k.by(const [0.4, 0.29]),
            keep: 0.64,
            count: 5,
            fall: 3,
          ),
          at(
            k.d(0.95),
            db(
              env(
                tremolo(
                  bp(pink(roll, k.r), k.f(520), q: 0.8),
                  (t) => 9 - 5 * t / roll,
                  0.7,
                ),
                [0, 0, roll * 0.2, 1, roll, 0],
              ),
              -7,
            ),
          ),
          at(k.d(1.8), db(_weight(k, 100, 0.1), -7)),
        ]);
      },
    ),
    (
      'wheel',
      'a whole wheel with its steel rim: heavy, ringing, few bounces',
      2,
      (k) => mix([
        _bounces(
          k,
          (i) => mix([
            _weight(k, 82, 0.18),
            db(_sheet(k, k.by(const [390.0, 560.0]), 2400, 0.35, count: 9), -4),
            db(_grit(k, 0.1), -5),
          ]),
          gap: k.by(const [0.34, 0.24]),
          keep: 0.55,
          count: 4,
          fall: 5,
        ),
        at(
          k.d(0.7),
          db(
            _spinDown(
              k,
              k.by(const [0.9, 0.65]),
              k.by(const [240.0, 330.0]),
              1300,
              first: 0.2,
            ),
            -5,
          ),
        ),
      ]),
    ),
    (
      'wobble',
      'a bare tyre wobbling round on its side until it lies flat',
      1,
      (k) {
        final out = <Sig>[];
        var t = 0.0, g = 0.21;
        for (var i = 0; i < 13; i++) {
          out.add(
            at(
              k.d(t),
              db(
                mix([
                  decay(
                    bp(pink(k.d(0.1), k.r), k.f(i.isEven ? 330 : 470), q: 2),
                    k.d(0.025),
                  ),
                  db(_weight(k, 135, 0.05), -5),
                ]),
                -1.1 * i,
              ),
            ),
          );
          t += g;
          g *= 0.87;
        }
        return mix(out);
      },
    ),
  ],
  'hubcap': [
    (
      'chrome',
      'a bright steel one, faster and faster, then still',
      2,
      (k) => _air(_spinDown(k, k.by(const [1.9, 1.5]), 680, 4300, t60: 0.11)),
    ),
    (
      'tin',
      'a thin cheap one: tinny and quick',
      2,
      (k) => _spinDown(
        k,
        k.by(const [1.0, 0.75]),
        1250,
        6200,
        first: 0.075,
        t60: 0.035,
        count: 5,
      ),
    ),
    (
      'heavy',
      'a lorry\'s: slow, deep, a long time settling',
      1,
      (k) => _air(
        _spinDown(k, 2.0, 230, 1900, first: 0.23, t60: 0.2, count: 9),
        size: 0.45,
      ),
    ),
    (
      'rolling',
      'it rolls away on its edge first, hits a stone and falls',
      1,
      (k) {
        final d = k.d(0.8);
        return mix([
          env(
            mix([
              bp(white(d, k.r), k.f(3100), q: 6),
              db(osc(d, k.f(1210)), -13),
            ]),
            [0, 0, 0.04, 0.3, d * 0.9, 0.5, d, 0],
          ),
          at(k.d(0.8), _bit(k, k.r, 900, 1200, 0.2)),
          at(k.d(0.92), _spinDown(k, 0.8, 820, 4400, first: 0.1)),
        ]);
      },
    ),
  ],
  'lamp_break': [
    (
      'headlamp',
      'thick glass: a crack, a pop and heavy pieces',
      2,
      (k) => mix([
        tick(k.r, hz: k.f(3300), ms: 4),
        burst(k.r, k.d(0.12), lo: k.f(1500), hi: k.f(9000), tau: k.d(0.02)),
        db(_weight(k, 260, 0.05), -4),
        _shards(k, 0.6, 22, lo: 1700),
      ]),
    ),
    (
      'bulb',
      'a bulb: a tiny vacuum pop and thin dust of glass',
      2,
      (k) => mix([
        decay(osc(k.d(0.05), glide(k.f(1900), k.f(420), k.d(0.01))), k.d(0.01)),
        burst(k.r, k.d(0.05), lo: k.f(5000), hi: 15000, tau: k.d(0.01)),
        db(_shards(k, 0.35, 34, lo: 5200), -3),
      ]),
    ),
    (
      'spark',
      'it breaks still lit: glass, then the wires spitting',
      2,
      (k) => mix([
        burst(k.r, k.d(0.1), lo: k.f(2600), hi: k.f(11000), tau: k.d(0.02)),
        _shards(k, 0.4, 16, lo: 2600),
        for (var i = 0; i < 4; i++)
          at(
            k.d(0.14 + i * 0.13 + k.r.range(0, 0.05)),
            db(
              flutter(
                bp(osc(k.d(0.06), k.f(100), wave: Wave.saw), k.f(2700), q: 0.7),
                k.r,
                hz: 90,
                depth: 0.95,
              ),
              9.0 - 2 * i,
            ),
          ),
      ]),
    ),
  ],
  'spring': [
    (
      'coil',
      'a suspension coil: a deep wobbling boing',
      2,
      (k) => _coil(
        k,
        k.by(const [132.0, 168.0]),
        k.by(const [1.0, 0.8]),
        wob: k.by(const [11.0, 15.0]),
      ),
    ),
    (
      'seat',
      'a seat spring: small, bright, jittering',
      2,
      (k) => _coil(
        k,
        k.by(const [520.0, 640.0]),
        0.5,
        wob: k.by(const [27.0, 21.0]),
        deep: 0.22,
      ),
    ),
    (
      'reverb',
      'a long thin spring shaken: the zap runs up and down it',
      1,
      (k) {
        final d = k.d(0.16);
        return mix([
          for (var i = 0; i < 6; i++)
            at(
              k.d(i * 0.115),
              db(
                decay(
                  osc(
                    d,
                    (t) => k.f(520 + 3600 * math.exp(-t / d * (5 - i * 0.5))),
                  ),
                  d * 0.4,
                ),
                -3.5 * i,
              ),
            ),
        ]);
      },
    ),
    (
      'cartoon',
      'a chip\'s boing, silly on purpose',
      1,
      (k) => fadeOut(
        chipLine(
          k,
          'nes',
          'triangle',
          const [
            (-12, 0, 0.09),
            (2, 0.09, 0.08),
            (-9, 0.17, 0.08),
            (0, 0.25, 0.08),
            (-7, 0.33, 0.08),
            (-3, 0.41, 0.14),
          ],
          bend: 9,
          to: 0.5,
        ),
      ),
    ),
  ],
  'chain': [
    (
      'shaken',
      'shaken hard: a quick bright jangle',
      3,
      (k) => _links(k, 0.45, 34, 1500, 4300),
    ),
    (
      'dropped',
      'running out over an edge and piling up',
      2,
      (k) => mix([
        _links(k, 0.9, 52, 900, 3000, when: (u) => math.pow(u, 0.6) as double),
        at(k.d(0.85), db(_weight(k, 150, 0.08), 0)),
      ]),
    ),
    (
      'heavy',
      'a tow chain swinging: big slow links and its hook knocking',
      2,
      (k) => mix([
        for (var i = 0; i < 4; i++)
          at(
            k.d(i * 0.24),
            db(
              mix([
                _links(k, 0.13, 6, 430, 1150, t60: 0.13),
                if (i.isOdd) _bit(k, k.r, 260, 380, 0.3),
              ]),
              i.isEven ? 0 : -3,
            ),
          ),
      ]),
    ),
  ],
  // --- The dog: an engine, spring legs, a tyre collar, an exhaust tail.
  // Its bite is any `jaw`, its walk any `step_small`.
  'dog_bark': [
    (
      'cough',
      'its engine coughing once, hard',
      3,
      (k) => mix([
        _throatOf(
          k,
          _hound,
          k.by(const [0.24, 0.19, 0.3]),
          (u) => 3400 - 2300 * u,
        ),
        db(_grit(k, 0.09, lo: 260, hi: 2600), 1),
        db(_weight(k, 150, 0.06), -4),
      ]),
    ),
    (
      'horn',
      'a small car horn cut short: "bap!"',
      3,
      (k) {
        final d = k.d(k.by(const [0.2, 0.15, 0.26]));
        return mix([
          for (final (f, g) in const [(415.0, 0.0), (523.0, -2.0)])
            db(
              env(
                bp(
                  osc(
                    d,
                    (double t) =>
                        k.f(f * k.by(const [1.0, 1.13, 0.9])) *
                        (1 - 0.3 * math.pow(t / d, 2)),
                    wave: Wave.saw,
                  ),
                  slide(k.f(900), k.f(2100), d * 0.5),
                  q: 1.1,
                ),
                [0, 0, 0.008, 1, d * 0.6, 0.8, d, 0],
              ),
              g,
            ),
          db(_grit(k, 0.04, lo: 500, hi: 4000), -6),
        ]);
      },
    ),
    (
      'backfire',
      'a bang out of its exhaust tail, ringing down the pipe',
      2,
      (k) => mix([
        _weight(k, 125, 0.09),
        comb(
          burst(k.r, k.d(0.3), lo: k.f(250), hi: k.f(5000), tau: k.d(0.018)),
          k.f(k.by(const [196.0, 247.0])),
          feedback: 0.82,
          damp: 0.35,
        ),
      ]),
    ),
    (
      'yap',
      'two quick high yaps off a mower\'s engine',
      2,
      (k) => mix([
        for (final (i, t) in k.by(const [
          [0.0, 0.19],
          [0.0, 0.14, 0.29],
        ]).indexed)
          at(
            k.d(t),
            db(
              _throatOf(k, _mower, 0.12, (u) => 6800 + 700 * i - 3600 * u),
              i.isEven ? 0 : -2,
            ),
          ),
      ]),
    ),
    (
      'c64',
      'a Commodore 64 woof',
      1,
      (k) => fadeOut(
        chipLine(
          k,
          'sid',
          'sync',
          const [(-14, 0, 0.17)],
          bend: -9,
          to: 0.1,
          timbre: 0.8,
          timbreTo: 0.2,
        ),
      ),
    ),
  ],
  'dog_growl': [
    (
      'idle',
      'a small engine idling so rough it nearly stalls',
      2,
      (k) => _throatOf(
        k,
        _hound,
        k.by(const [1.3, 0.95]),
        (u) => 980 + 330 * math.sin(2 * math.pi * (u * 1.5)),
        throttle: 0.7,
        rough: 0.55,
      ),
    ),
    (
      'exhaust',
      'a loose exhaust pipe buzzing against its bracket',
      2,
      (k) {
        final d = k.d(k.by(const [1.0, 1.3]));
        final hz = k.f(k.by(const [82.0, 98.0]));
        return swell(
          mix([
            comb(
              flutter(
                bp(pink(d, k.r), k.f(520), q: 0.8),
                k.r,
                hz: 31,
                depth: 0.95,
              ),
              hz,
              feedback: 0.93,
              damp: 0.25,
            ),
            db(
              bp(
                tremolo(white(d, k.r), hz / 2, 0.95, wave: Wave.square),
                k.f(2500),
                q: 3,
              ),
              -11,
            ),
          ]),
          peakAt: 0.55,
          sharp: 0.9,
        );
      },
    ),
  ],
  'dog_howl': [
    (
      'revs',
      'its engine wound up and held, then let fall',
      2,
      (k) => _air(
        _throatOf(
          k,
          _hound,
          k.by(const [1.9, 1.5]),
          (u) =>
              1300 +
              (k.by(const [5600.0, 4300.0])) *
                  math.pow(math.max(0, math.sin(math.pi * u)), 0.6),
        ),
        size: 0.6,
        mix: 0.22,
      ),
    ),
    (
      'siren',
      'an old hand-cranked siren winding up and running down',
      2,
      (k) {
        final d = k.d(k.by(const [2.3, 1.8]));
        double f(double t) {
          final u = t / d;
          final wind = u < 0.4
              ? 1 - math.pow(1 - u / 0.4, 2.2)
              : 1 - 0.75 * math.pow((u - 0.4) / 0.6, 1.6);
          return k.f(170 + 430.0 * wind);
        }

        return _air(
          env(
            mix([
              bp(osc(d, f, wave: Wave.saw), (t) => f(t) * 2, q: 0.8),
              db(osc(d, (double t) => f(t) * 1.2, wave: Wave.tri), -5),
              db(bp(white(d, k.r), (t) => f(t) * 3, q: 3), -8),
            ]),
            [0, 0, d * 0.25, 0.9, d * 0.6, 1, d, 0],
          ),
          size: 0.7,
          mix: 0.25,
        );
      },
    ),
    (
      'pipe',
      'wind drawn through its exhaust tail: hollow and lonely',
      1,
      (k) {
        final d = k.d(1.9);
        double f(double t) =>
            k.f(330) *
            (1 +
                0.42 * math.sin(math.pi * math.pow(t / d, 0.7)) +
                0.012 * math.sin(2 * math.pi * 5.2 * t));
        return _air(
          swell(
            mix([
              osc(d, f, wave: Wave.tri),
              db(osc(d, (double t) => f(t) * 3), -13),
              bp(pink(d, k.r), f, q: 14),
              db(bp(white(d, k.r), (t) => f(t) * 5, q: 2), -14),
            ]),
            peakAt: 0.4,
            sharp: 0.8,
          ),
          size: 0.7,
          mix: 0.28,
        );
      },
    ),
    (
      'saw',
      'a wavetable of metal overtones bending up and away',
      1,
      (k) => labPlay(k, metalTable, const [
        (0, 0.55, 220, 440, 0.3, 0.6, -3),
        (0.5, 0.75, 440, 415, 0.6, 0.5, 0),
        (1.2, 0.5, 415, 262, 0.5, 0.1, -2),
      ]),
    ),
  ],
  'dog_run': [
    (
      'spring',
      'spring legs landing hard and throwing it on',
      4,
      (k) => mix([
        clack(k, k.by(const [900.0, 760.0, 1050.0, 840.0]), low: 0.9),
        db(_grit(k, 0.06, lo: 1200, hi: 7000), -4),
        at(
          k.d(0.02),
          db(
            _coil(
              k,
              k.by(const [265.0, 330.0, 215.0, 400.0]),
              k.by(const [0.16, 0.12, 0.2, 0.14]),
              wob: 38,
            ),
            -4,
          ),
        ),
      ]),
    ),
    (
      'claws',
      'bolt-ends digging in and flicking grit',
      4,
      (k) => mix([
        _weight(k, 170, 0.05),
        for (var i = 0; i < 3; i++)
          at(k.d(i * k.r.range(0.005, 0.012)), _bit(k, k.r, 1700, 3300, 0.03)),
        at(
          k.d(0.035),
          db(
            swell(bp(white(k.d(0.07), k.r), k.f(3300), q: 1), peakAt: 0.2),
            -5,
          ),
        ),
      ]),
    ),
    (
      'tyre',
      'pads cut from tyre: a quick thud and a scuff',
      4,
      (k) => mix([
        _weight(k, k.r.jit(150, 0.1), 0.07),
        decay(
          bp(pink(k.d(0.12), k.r), k.f(k.r.jit(640, 0.2)), q: 1.3),
          k.d(0.025),
        ),
        at(k.d(0.03), db(_grit(k, 0.08, lo: 1800, hi: 6500), -5)),
      ]),
    ),
  ],
  // --- The snake: tyres on a chain, a can of nuts for a rattle.
  'snake_hiss': [
    (
      'valve',
      'air let out of a tyre by its valve: a thin hard jet',
      2,
      (k) {
        final d = k.d(k.by(const [1.0, 0.65]));
        return env(
          mix([
            bp(white(d, k.r), (t) => k.f(6400 - 1500 * t / d), q: 1.6),
            db(bp(white(d, k.r), k.f(3300), q: 7), -5),
          ]),
          [0, 0, 0.012, 1, d * 0.55, 0.6, d, 0],
        );
      },
    ),
    (
      'puncture',
      'a slit in the rubber: it flaps as the air rushes out',
      2,
      (k) {
        final d = k.d(k.by(const [1.1, 0.8]));
        return env(
          tremolo(
            mix([
              bp(white(d, k.r), k.f(2300), q: 0.8),
              db(bp(pink(d, k.r), k.f(760), q: 2), -3),
            ]),
            (t) => k.f(62 - 34 * t / d),
            0.8,
          ),
          [0, 0, 0.02, 1, d * 0.5, 0.7, d, 0],
        );
      },
    ),
    (
      'brakes',
      'a lorry\'s air brakes: a burst, then a long spit',
      2,
      (k) {
        final d = k.d(k.by(const [0.9, 1.2]));
        return mix([
          burst(k.r, k.d(0.14), lo: k.f(700), hi: k.f(9000), tau: k.d(0.03)),
          at(
            k.d(0.07),
            env(bp(white(d, k.r), slide(k.f(2600), k.f(5200), d), q: 0.7), [
              0,
              0,
              0.03,
              0.55,
              d * 0.3,
              0.35,
              d,
              0,
            ]),
          ),
          at(k.d(0.02), db(_bit(k, k.r, 1100, 1500, 0.08), -8)),
        ]);
      },
    ),
    (
      'nes',
      'an NES noise hiss',
      1,
      (k) => fadeOut(
        chipLine(k, 'nes', 'noise', const [(38, 0, 0.6)], bend: -7, to: 0.1),
      ),
    ),
  ],
  'snake_rattle': [
    (
      'can',
      'nuts shaken in a tin can',
      2,
      (k) => _rattle(k, k.by(const [0.9, 0.6]), 19, 1100, 2700, can: 930),
    ),
    (
      'spray',
      'the ball in a spray can: one hard bead, side to side',
      2,
      (k) => mix([
        for (var i = 0; i < k.by(const [8, 5]); i++)
          at(
            k.d(i * 0.085 + k.r.range(0, 0.012)),
            db(
              mix([
                _bit(k, k.r, i.isEven ? 1750 : 2050, i.isEven ? 1850 : 2150),
                db(ring(k.d(0.06), [Mode(k.f(690), k.d(0.05))], k.r), -5),
              ]),
              i.isEven ? 0 : -2,
            ),
          ),
      ]),
    ),
    (
      'bolts',
      'big bolts in an oil can: slower, deeper',
      2,
      (k) => _rattle(k, k.by(const [1.0, 0.7]), 11, 520, 1300, can: 340),
    ),
    (
      'keys',
      'loose washers on a rod, fast as a real rattlesnake',
      2,
      (k) => _rattle(k, k.by(const [1.1, 0.75]), 42, 3300, 6200, can: 0),
    ),
  ],
  'snake_strike': [
    (
      'whip',
      'the body whips out and tin jaws clap shut',
      2,
      (k) => mix([
        whoosh(k.d(0.15), k.r, from: k.f(500), to: k.f(2600)),
        at(
          k.d(0.13),
          mix([
            _sheet(k, 480, 4200, 0.13),
            db(_weight(k, 145, 0.07), -2),
            db(clack(k, 1900), 0),
          ]),
        ),
      ]),
    ),
    (
      'chain',
      'its chain pulled dead tight, then the bite',
      2,
      (k) => mix([
        _links(
          k,
          0.2,
          15,
          900,
          2900,
          when: (u) => math.pow(u, 0.55).toDouble(),
          t60: 0.035,
        ),
        at(
          k.d(0.2),
          mix([_bit(k, k.r, 620, 860, 0.24), db(_weight(k, 120, 0.09), -1)]),
        ),
      ]),
    ),
    (
      'air',
      'a shot of air throws it, rubber slaps home',
      2,
      (k) => mix([
        db(
          env(bp(white(k.d(0.17), k.r), k.f(3300), q: 1.6), [
            0,
            0,
            0.006,
            0.8,
            k.d(0.17),
            0,
          ]),
          -5,
        ),
        at(
          k.d(0.11),
          mix([
            db(
              decay(bp(pink(k.d(0.14), k.r), k.f(720), q: 1.2), k.d(0.022)),
              5,
            ),
            db(_weight(k, 230, 0.06), -5),
          ]),
        ),
      ]),
    ),
    (
      'spring',
      'a coil lets go and fangs of bolt meet',
      2,
      (k) => mix([
        db(_coil(k, 190, 0.3, wob: 24, deep: 0.35), -3),
        at(k.d(0.12), _bit(k, k.r, 2100, 2700, 0.12)),
        at(k.d(0.132), db(_bit(k, k.r, 2900, 3700, 0.1), -2)),
      ]),
    ),
  ],
  'snake_slither': [
    (
      'rubber',
      'tyre after tyre dragged over concrete',
      1,
      (k) => _dragged(
        k,
        2.4,
        3,
        (n, push) => mix([
          shape(bp(pink(n, k.r), k.f(620), q: 0.9), push),
          db(shape(bp(white(n, k.r), k.f(2400), q: 0.8), push), -9),
        ]),
      ),
    ),
    (
      'chain',
      'the chain through its middle, link by link over the ground',
      1,
      (k) => _dragged(
        k,
        2.6,
        2,
        (n, push) => mix([
          db(shape(bp(pink(n, k.r), k.f(1300), q: 0.7), push), -4),
          for (var t = 0.0; t < n - 0.1; t += k.d(k.r.range(0.02, 0.06)))
            at(
              t,
              gain(
                _bit(k, k.r, 1300, 3600, 0.05),
                0.12 + 0.5 * push(t) * k.r.u(),
              ),
            ),
        ]),
      ),
    ),
    (
      'plates',
      'belly plates of number-plate tin ticking down one after another',
      1,
      (k) => _dragged(
        k,
        2,
        2,
        (n, push) => mix([
          db(shape(bp(white(n, k.r), k.f(3400), q: 1), push), -13),
          for (var t = 0.0; t < n - 0.1; t += k.d(0.07))
            at(
              t + k.r.range(0, 0.006),
              gain(
                mix([
                  clack(k, 1250, t60: k.d(0.025)),
                  db(_sheet(k, 700, 3100, 0.05, count: 5), -5),
                ]),
                0.15 + 0.6 * push(t),
              ),
            ),
        ]),
      ),
    ),
  ],
  // The whole machine: the blow that does it, the parts going one after
  // another, the last one coming to rest.
  'collapse_small': [
    (
      'dog',
      'light tin parts: a clatter, a spring and a hubcap spinning down',
      2,
      (k) => _air(
        mix([
          _bit(k, k.r, 900, 1500, 0.2),
          db(_sheet(k, 420, 3800, 0.22), -1),
          at(k.d(0.08), _links(k, 0.4, 16, 700, 3000, t60: 0.07)),
          at(k.d(0.24), db(_coil(k, 340, 0.5, wob: 19), -5)),
          at(k.d(0.42), db(_sheet(k, 300, 2600, 0.2, count: 9), -4)),
          at(k.d(0.6), db(_shower(k, 0.8, 14), -4)),
          at(k.d(0.9), db(_spinDown(k, 1.05, 900, 4800, first: 0.1), -4)),
        ]),
      ),
    ),
  ],
  'collapse_middle': [
    (
      'machine',
      'the engine coughs out, a door and a bumper go, a wheel rolls away',
      2,
      (k) => _air(
        mix([
          _throatOf(
            k,
            _mower,
            0.45,
            (u) => k.by(const [4200, 3000]) - 1800 * u,
          ),
          at(
            k.d(0.38),
            mix([_weight(k, 86, 0.2), _sheet(k, 180, 2800, 0.35, count: 18)]),
          ),
          at(k.d(0.5), db(_links(k, 0.5, 18, 600, 2500, t60: 0.08), -4)),
          at(
            k.d(0.85),
            db(
              _bounces(
                k,
                (i) => metalHit(
                  k,
                  lo: k.by(const [280.0, 410.0]),
                  hi: 3900,
                  t60: 0.28,
                  count: 11,
                ),
                gap: k.by(const [0.2, 0.28]),
                count: 4,
                fall: 4,
              ),
              -3,
            ),
          ),
          at(k.d(1.15), db(_shards(k, 0.5, 20), -7)),
          at(k.d(0.9), db(_shower(k, 1.2, 16, lo: 700, hi: 3300), -5)),
          at(
            k.d(1.5),
            db(
              _bounces(
                k,
                (i) => mix([
                  _weight(k, 108, 0.1),
                  decay(bp(pink(k.d(0.12), k.r), k.f(440), q: 1.6), k.d(0.03)),
                ]),
                gap: 0.3,
                count: 5,
                fall: 4,
              ),
              -3,
            ),
          ),
        ]),
        size: 0.45,
      ),
    ),
  ],
  'collapse_big': [
    (
      'giant',
      'a groan through the whole frame, then tons of it coming down in waves',
      2,
      (k) => _air(
        mix([
          swell(
            drive(
              comb(
                flutter(
                  bp(brown(k.d(0.8), k.r), k.f(360), q: 0.8),
                  k.r,
                  hz: 34,
                  depth: 0.9,
                ),
                k.f(74),
                feedback: 0.95,
                damp: 0.12,
              ),
              0.8,
            ),
            peakAt: 0.75,
            sharp: 1,
          ),
          for (final (t, g, lo) in const [
            (0.62, 0.0, 95.0),
            (0.98, -2.0, 130.0),
            (1.42, -5.0, 110.0),
          ])
            at(
              k.d(t),
              db(
                mix([
                  _weight(k, 54, 0.38),
                  _sheet(k, lo, 2600, 0.55, count: 24),
                  _grit(k, 0.5, lo: 160, hi: 3600),
                ]),
                g,
              ),
            ),
          at(k.d(0.7), db(_links(k, 1.0, 40, 330, 1900, t60: 0.12), -7)),
          at(
            k.d(1.2),
            db(
              ring(
                k.d(0.9),
                barModes(k.f(163), k.d(0.8), count: 7, r: k.r),
                k.r,
              ),
              -7,
            ),
          ),
          at(k.d(1.5), db(_shards(k, 0.6, 26, lo: 2100), -11)),
          at(k.d(1.5), db(_shower(k, 1.1, 22, lo: 420, hi: 2600), -7)),
        ]),
        size: 0.65,
        mix: 0.2,
      ),
    ),
  ],
};

const _loops = {'snake_slither'};

/// Every version of every scrap sound: `scrap_<what>_<version>`.
final List<Sfx> scrapSounds = [
  for (final e in _scrap.entries)
    for (final (version, how, takes, make) in e.value)
      Sfx(
        'scrap_${e.key}_$version${_loops.contains(e.key) ? '_loop' : ''}',

        '${_about[e.key]}: $how.',
        mono(make),
        variations: takes,
        level: scrapLevel[e.key]!,
        loop: _loops.contains(e.key),
        maxSeconds: 3.4,
        fits: [
          for (final c
              in _clips[e.key] ??
                  (e.key.startsWith('collapse')
                      ? const ['ko']
                      : const ['hit', 'ko']))
            Fit('monsterClip', c),
        ],
        tags: {
          'event': e.key,
          'version': version,
          if (_loops.contains(e.key)) 'rhythm': true,
          if (e.key.startsWith('dog_')) 'animal': 'dog',
          if (e.key.startsWith('snake_')) 'animal': 'snake',
          if (version == 'c64') 'chip': 'sid',
          if (version == 'fm') 'chip': 'opl2',
          if (version == 'cartoon' || version == 'nes') 'chip': 'nes',
        },
      ),
];
