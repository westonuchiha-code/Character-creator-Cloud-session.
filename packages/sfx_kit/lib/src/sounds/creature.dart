// Monsters and animals. A voice is a buzzing throat (its pitch and how
// rough it is) heard through the animal's mouth (its formants): a big
// animal is low and slow, a small one high and quick. Shells click,
// slimes squelch, wings beat the air.
import 'dart:math' as math;

import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show lean, swish;
import 'common.dart';
import 'magic.dart' show bubbles;

/// A voice: [f0] its pitch over time (Hz at size 1), [mouth] the three
/// resonances of its mouth; hz may be a [Curve] for a mouth that moves.
Sig throat(
  Knobs k,
  double sec,
  Curve f0,
  List<(Object, double, double)> mouth, {
  double rough = 0,
  double breath = 0.1,
  double jitter = 0.04,
}) {
  final d = k.d(sec);
  return formants(
    voiceSource(
      d,
      (t) => k.f(f0(t / k.d(1))),
      k.r,
      jitter: jitter,
      breath: breath,
      rough: rough,
    ),
    [
      for (final (hz, q, g) in mouth)
        (
          hz is Curve
              ? ((double t) => hz(t / k.d(1)) * k.sizeF)
              : (hz as double) * k.sizeF,
          q,
          g,
        ),
    ],
  );
}

/// A pitch path through (time, hz) points, straight lines between.
Curve path(List<double> pts) => (t) {
  if (t <= pts[0]) return pts[1];
  for (var i = 2; i < pts.length; i += 2) {
    if (t <= pts[i]) {
      final u = (t - pts[i - 2]) / (pts[i] - pts[i - 2]);
      return pts[i - 1] + (pts[i + 1] - pts[i - 1]) * u;
    }
  }
  return pts[pts.length - 1];
};

/// A squeak: a small animal's whistle-like cry, a pure-ish tone that
/// arcs in pitch, a little rough.
Sig squeak(Knobs k, double sec, Curve hz, {double rough = 0.25}) {
  final d = k.d(sec);
  final w = wander(k.r, 70, sec: d + 1);
  return mix([
    osc(
      d,
      (t) => k.f(hz(t / k.d(1))) * (1 + rough * 0.08 * (w(t) * 2 - 1)),
      wave: Wave.tri,
    ),
    db(osc(d, (t) => k.f(hz(t / k.d(1))) * 2.01, wave: Wave.sine), -9),
    db(
      bp(white(d, k.r), (t) => k.f(hz(t / k.d(1))) * 1.5, q: 3),
      -6 + 12 * rough - 6,
    ),
  ]);
}

/// A hiss: air forced through a small gap.
Sig hiss(
  Knobs k,
  double sec, {
  double hz = 4500,
  double q = 1.4,
  double peakAt = 0.3,
}) => swell(
  mix([
    bp(white(k.d(sec), k.r), math.min(k.f(hz), 11000), q: q),
    db(bp(white(k.d(sec), k.r), math.min(k.f(hz * 1.6), 14000), q: 1), -6),
  ]),
  peakAt: peakAt,
  sharp: 1.3,
);

/// Hard small feet or claws: a run of light ticks.
Sig skitter(
  Knobs k,
  double sec,
  int count, {
  double lo = 2000,
  double hi = 6000,
}) => scatter(
  k.d(sec),
  count,
  k.r,
  (r, t) => gain(
    tick(r, hz: k.f(r.range(lo, hi)), ms: r.range(0.8, 2)),
    r.range(0.4, 1),
  ),
);

/// A shell or claw snapping shut.
Sig snap(Knobs k, double hz) => mix([
  tick(k.r, hz: k.f(hz * 1.8), ms: 1.5, q: 2),
  ring(0.06, [
    Mode(k.f(k.r.jit(hz, 0.06)), 0.035, 1),
    Mode(k.f(k.r.jit(hz * 2.4, 0.06)), 0.02, 0.6),
  ], k.r),
  db(thump(k.f(hz * 0.18), t60: 0.03, drop: 1.3), -6),
]);

/// Jelly: a wet tone that wobbles as it settles.
Sig wobble(
  Knobs k,
  double sec,
  double hz, {
  double rate = 13,
  double depth = 0.35,
}) {
  final d = k.d(sec);
  return decay(
    lp(
      osc(
        d,
        (t) =>
            k.f(hz) *
            (1 +
                depth *
                    math.exp(-t / (d * 0.4)) *
                    math.sin(2 * math.pi * rate * t)),
        wave: Wave.tri,
      ),
      k.f(hz * 5),
    ),
    d * 0.3,
    attack: 0.008,
  );
}

/// Wet squelch: noise through a filter that opens or shuts quickly.
Sig squelch(
  Knobs k,
  double sec, {
  double from = 400,
  double to = 2200,
  double q = 3,
}) => decay(
  lp(white(k.d(sec) * 3, k.r), slide(k.f(from), k.f(to), k.d(sec)), q: q),
  k.d(sec) * 0.5,
  attack: 0.012,
);

const _growlMouth = <(Object, double, double)>[
  (480.0, 3.0, 1.0),
  (1150.0, 4.0, 0.7),
  (2500.0, 4.0, 0.35),
];
const _voice = {'voice': true};

Sfx _m(
  String name,
  String about,
  Sig Function(Knobs k) f,
  List<Fit> fits, {
  int takes = 3,
  double level = 0,
  double? max,
}) => Sfx(
  'creature_$name',
  about,
  mono(f),
  variations: takes,
  level: level,
  fits: fits,
  tags: _voice,
  maxSeconds: max,
);

final List<Sfx> creatureSounds = [
  // --- Spider ------------------------------------------------------------------------
  _m(
    'spider_attack',
    'A spider striking: a dry hiss and its jaws clicking together.',
    (k) => mix([
      hiss(
        k,
        k.by(const [0.3, 0.38, 0.25]),
        hz: k.by(const [4200.0, 3700.0, 4800.0]),
        q: 2,
      ),
      at(
        k.d(0.05),
        db(skitter(k, 0.14, k.by(const [5, 7, 4]), lo: 2500, hi: 5500), 2),
      ),
      at(k.d(0.18), db(snap(k, 2600), 0)),
    ]),
    [Fit('monster', 'spider'), Fit('monsterClip', 'attack')],
  ),
  _m(
    'spider_walk',
    'A spider moving: eight hard feet pattering.',
    (k) => skitter(
      k,
      k.by(const [0.3, 0.4, 0.24, 0.35]),
      k.by(const [9, 12, 8, 11]),
      lo: k.by(const [2200.0, 2600.0, 1900.0, 2400.0]),
      hi: 5500,
    ),
    [
      Fit('monster', 'spider'),
      Fit('monsterClip', 'walk'),
      Fit('monsterClip', 'run'),
    ],
    takes: 4,
    level: -5,
  ),
  _m(
    'spider_hurt',
    'A spider hit: a thin chittering shriek.',
    (k) => mix([
      tremolo(
        squeak(
          k,
          k.by(const [0.22, 0.28, 0.18]),
          path([
            0,
            k.by(const [3600.0, 3100.0, 4100.0]),
            0.08,
            4600,
            0.3,
            2600,
          ]),
          rough: 0.8,
        ),
        k.by(const [42.0, 36.0, 50.0]),
        0.9,
        wave: Wave.square,
      ),
      db(hiss(k, 0.2, hz: 5500), -8),
    ]),
    [Fit('monster', 'spider'), Fit('monsterClip', 'hit')],
    level: -1,
  ),
  _m(
    'spider_die',
    'A spider beaten: the hiss running out and its legs curling in, ticking.',
    (k) => mix([
      swell(
        bp(
          white(k.d(0.7), k.r),
          slide(k.f(k.by(const [5500.0, 4800.0])), k.f(1500), k.d(0.7)),
          q: 2,
        ),
        peakAt: 0.15,
        sharp: 1.5,
      ),
      db(skitter(k, 0.6, k.by(const [12, 15]), lo: 1800, hi: 4500), -2),
      at(k.d(0.5), db(thump(k.f(160), t60: 0.08), -6)),
    ]),
    [Fit('monster', 'spider'), Fit('monsterClip', 'ko')],
    takes: 2,
  ),
  // --- Bat ---------------------------------------------------------------------------
  _m(
    'bat_screech',
    "A bat's screech: a string of piercing chirps sliding down.",
    (k) => mix([
      for (var i = 0; i < k.by(const [4, 5, 3]); i++)
        at(
          i * k.d(k.by(const [0.07, 0.055, 0.09])),
          env(
            squeak(
              k,
              0.06,
              path([
                0,
                k.by(const [6200.0, 7000.0, 5400.0]) - 300.0 * i,
                0.06,
                4200,
              ]),
              rough: 0.5,
            ),
            [0, 0, 0.005, 1, 0.045, 0.7, 0.06, 0],
          ),
        ),
    ]),
    [
      Fit('monster', 'bat'),
      Fit('monsterClip', 'castMagic'),
      Fit('monsterClip', 'hover'),
    ],
    level: -1,
  ),
  _m(
    'bat_flap',
    'Bat wings beating: leathery puffs of air.',
    (k) => mix([
      for (var i = 0; i < k.by(const [3, 4, 3, 5]); i++)
        at(
          i * k.d(k.by(const [0.11, 0.09, 0.13, 0.08])),
          mix([
            decay(
              lp(pink(0.1, k.r), k.f(k.r.jit(1300, 0.15))),
              0.02,
              attack: 0.012,
            ),
            db(decay(bp(white(0.06, k.r), k.f(2600), q: 1), 0.008), -6),
          ]),
        ),
    ]),
    [
      Fit('monster', 'bat'),
      Fit('monsterClip', 'fly'),
      Fit('monsterClip', 'glide'),
      Fit('monsterClip', 'dodge'),
    ],
    takes: 4,
    level: -5,
  ),
  _m(
    'bat_bite',
    'A bat biting: a quick squeak and its teeth snapping.',
    (k) => mix([
      env(
        squeak(
          k,
          0.1,
          path([
            0,
            k.by(const [4300.0, 5000.0, 3800.0]),
            0.05,
            5800,
            0.1,
            4100,
          ]),
          rough: 0.6,
        ),
        [0, 0, 0.005, 1, 0.08, 0.6, 0.1, 0],
      ),
      at(k.d(0.09), snap(k, k.by(const [3200.0, 3600.0, 2900.0]))),
    ]),
    [Fit('monster', 'bat'), Fit('monsterClip', 'attack')],
  ),
  _m(
    'bat_hurt',
    'A bat hit: a sharp shriek that breaks.',
    (k) => tremolo(
      env(
        squeak(
          k,
          k.by(const [0.25, 0.32, 0.2]),
          path([
            0,
            k.by(const [4200.0, 4900.0, 3700.0]),
            0.06,
            6000,
            0.3,
            3200,
          ]),
          rough: 0.9,
        ),
        [0, 0, 0.006, 1, 0.2, 0.5, 0.32, 0],
      ),
      k.by(const [55.0, 46.0, 64.0]),
      0.6,
    ),
    [
      Fit('monster', 'bat'),
      Fit('monsterClip', 'hit'),
      Fit('monsterClip', 'ko'),
    ],
  ),
  // --- Rat ---------------------------------------------------------------------------
  _m(
    'rat_squeak',
    'A rat squeaking: short, sharp, a little rough.',
    (k) => env(
      squeak(
        k,
        k.by(const [0.09, 0.12, 0.07, 0.14]),
        path([
          0,
          k.by(const [2600.0, 3000.0, 2300.0, 2800.0]),
          0.04,
          k.by(const [3800.0, 4300.0, 3400.0, 3600.0]),
          0.14,
          2400,
        ]),
        rough: 0.5,
      ),
      [
        0,
        0,
        0.006,
        1,
        k.d(0.06),
        0.7,
        k.d(k.by(const [0.09, 0.12, 0.07, 0.14])),
        0,
      ],
    ),
    [
      Fit('monster', 'rat'),
      Fit('monsterClip', 'idle'),
      Fit('monsterClip', 'battleIdle'),
      Fit('monsterClip', 'victory'),
    ],
    takes: 4,
    level: -3,
  ),
  _m(
    'rat_attack',
    'A rat going for a bite: a hissing squeal and the snap of teeth.',
    (k) => mix([
      env(
        squeak(
          k,
          0.18,
          path([
            0,
            k.by(const [2200.0, 2500.0, 1900.0]),
            0.12,
            4200,
            0.18,
            3300,
          ]),
          rough: 0.9,
        ),
        [0, 0, 0.01, 1, 0.14, 0.8, 0.18, 0],
      ),
      db(hiss(k, 0.18, hz: 4800), -6),
      at(k.d(0.17), snap(k, k.by(const [2700.0, 3000.0, 2400.0]))),
    ]),
    [Fit('monster', 'rat'), Fit('monsterClip', 'attack')],
  ),
  _m(
    'rat_hurt',
    'A rat hit: a long falling squeal.',
    (k) => env(
      squeak(
        k,
        k.by(const [0.3, 0.38, 0.24]),
        path([
          0,
          k.by(const [4200.0, 4700.0, 3800.0]),
          0.05,
          4900,
          0.38,
          2000,
        ]),
        rough: 0.7,
      ),
      [
        0,
        0,
        0.006,
        1,
        k.d(0.2),
        0.6,
        k.d(k.by(const [0.3, 0.38, 0.24])),
        0,
      ],
    ),
    [
      Fit('monster', 'rat'),
      Fit('monsterClip', 'hit'),
      Fit('monsterClip', 'ko'),
    ],
  ),
  _m(
    'rat_scurry',
    'A rat running: claws ticking fast on the floor.',
    (k) => skitter(
      k,
      k.by(const [0.3, 0.38, 0.25]),
      k.by(const [10, 13, 8]),
      lo: 2800,
      hi: k.by(const [7000.0, 6000.0, 8000.0]),
    ),
    [
      Fit('monster', 'rat'),
      Fit('monsterClip', 'run'),
      Fit('monsterClip', 'walk'),
    ],
    level: -6,
  ),
  // --- Slime -------------------------------------------------------------------------
  _m(
    'slime_move',
    'A slime moving: a wet squelch and a wobble as it settles.',
    (k) => mix([
      squelch(
        k,
        k.by(const [0.12, 0.15, 0.1, 0.14]),
        from: k.by(const [350.0, 300.0, 420.0, 330.0]),
        to: 1800,
      ),
      at(
        k.d(0.08),
        db(wobble(k, 0.3, k.by(const [190.0, 160.0, 220.0, 175.0])), -3),
      ),
      at(
        k.d(0.1),
        db(
          bubbles(k.d(0.15), 2, k.r, lo: k.f(300), hi: k.f(700), size: k.size),
          -8,
        ),
      ),
    ]),
    [
      Fit('monster', 'slime'),
      Fit('monsterClip', 'walk'),
      Fit('monsterClip', 'idle'),
    ],
    takes: 4,
    level: -3,
  ),
  _m(
    'slime_attack',
    'A slime lunging: it stretches with a slurp and lands with a splat.',
    (k) => mix([
      swell(
        lp(
          white(k.d(0.2), k.r),
          slide(k.f(500), k.f(k.by(const [2600.0, 2200.0, 3000.0])), k.d(0.2)),
          q: 4,
        ),
        peakAt: 0.8,
      ),
      at(
        k.d(0.2),
        lean(
          mix([
            squelch(k, 0.08, from: 3500, to: 400, q: 2.5),
            thump(k.f(k.by(const [120.0, 105.0, 135.0])), t60: 0.1),
            db(wobble(k, 0.25, 230), -4),
          ]),
          -6,
        ),
      ),
    ]),
    [Fit('monster', 'slime'), Fit('monsterClip', 'attack')],
    level: 1,
  ),
  _m(
    'slime_hurt',
    'A slime hit: a slap into jelly and a springy shudder.',
    (k) => mix([
      squelch(k, 0.05, from: 3000, to: 500, q: 2.5),
      wobble(
        k,
        k.by(const [0.4, 0.5, 0.34]),
        k.by(const [260.0, 220.0, 300.0]),
        rate: k.by(const [15.0, 12.0, 18.0]),
        depth: 0.5,
      ),
    ]),
    [
      Fit('monster', 'slime'),
      Fit('monsterClip', 'hit'),
      Fit('monsterClip', 'guard'),
    ],
  ),
  _m(
    'slime_die',
    'A slime beaten: it bursts and runs away in bubbles.',
    (k) => mix([
      squelch(k, 0.1, from: 4000, to: 350, q: 2),
      db(thump(k.f(110), t60: 0.1), -4),
      at(
        0.05,
        bubbles(
          k.d(k.by(const [0.6, 0.75])),
          k.by(const [18, 24]),
          k.r,
          lo: k.f(220),
          hi: k.f(1200),
          size: k.size * 1.2,
        ),
      ),
      at(
        0.05,
        db(
          decay(lp(pink(k.d(0.6), k.r), k.f(1500)), k.d(0.2), attack: 0.03),
          4,
        ),
      ),
    ]),
    [Fit('monster', 'slime'), Fit('monsterClip', 'ko')],
    takes: 2,
    level: 1,
  ),
  // --- Scorpion / crab ---------------------------------------------------------------
  _m(
    'shell_click',
    'A scorpion or crab clacking its claws: two or three hard snaps.',
    (k) => mix([
      for (final (i, t) in k.by(const [
        [0.0, 0.12],
        [0.0, 0.09, 0.2],
        [0.0, 0.15],
        [0.0, 0.07, 0.14],
      ]).indexed)
        at(
          k.d(t),
          db(
            snap(k, k.by(const [1800.0, 2100.0, 1600.0, 1950.0]) + 150.0 * i),
            -1.0 * i,
          ),
        ),
    ]),
    [
      Fit('monster', 'scorpionCrab'),
      Fit('monsterClip', 'battleIdle'),
      Fit('monsterClip', 'victory'),
      Fit('monsterClip', 'guard'),
    ],
    takes: 4,
    level: -2,
  ),
  _m(
    'shell_attack',
    'A scorpion stinging or a crab pinching: the strike through the air, a hiss and the snap.',
    (k) => mix([
      swish(k, 0.12, 900, k.by(const [4200.0, 3600.0, 4800.0]), q: 2),
      db(hiss(k, 0.2, hz: 3800, q: 1.2), -6),
      at(
        k.d(0.11),
        mix([
          snap(k, k.by(const [1700.0, 1500.0, 1900.0])),
          db(thump(k.f(130), t60: 0.06), -4),
        ]),
      ),
    ]),
    [
      Fit('monster', 'scorpionCrab'),
      Fit('monsterClip', 'attack'),
      Fit('monsterClip', 'sting'),
    ],
  ),
  _m(
    'shell_hurt',
    'A shelled monster hit: the shell cracking and a rasping hiss.',
    (k) => mix([
      burst(k.r, 0.03, lo: k.f(1200), hi: k.f(8000), tau: 0.006),
      ring(0.1, [
        Mode(k.f(k.by(const [900.0, 1050.0, 780.0])), 0.06, 1),
        Mode(k.f(2300), 0.04, 0.6),
      ], k.r),
      at(
        0.03,
        tremolo(
          hiss(k, k.by(const [0.3, 0.36, 0.25]), hz: 3200, q: 1.5),
          38,
          0.7,
        ),
      ),
    ]),
    [
      Fit('monster', 'scorpionCrab'),
      Fit('monsterClip', 'hit'),
      Fit('monsterClip', 'ko'),
    ],
  ),
  _m(
    'shell_walk',
    'A scorpion or crab walking: hard pointed feet knocking in quick pairs.',
    (k) => scatter(
      k.d(k.by(const [0.32, 0.4, 0.27])),
      k.by(const [7, 9, 6]),
      k.r,
      (r, t) => gain(
        mix([
          tick(r, hz: k.f(r.range(1500, 3200)), ms: 2, q: 2),
          db(thump(k.f(r.range(180, 260)), t60: 0.02), -8),
        ]),
        r.range(0.4, 1),
      ),
    ),
    [
      Fit('monster', 'scorpionCrab'),
      Fit('monsterClip', 'walk'),
      Fit('monsterClip', 'run'),
    ],
    level: -4,
  ),
  // --- Mushroom ----------------------------------------------------------------------
  _m(
    'mushroom_hop',
    'A walking mushroom hopping: a soft rubbery bounce.',
    (k) => mix([
      wobble(
        k,
        k.by(const [0.16, 0.2, 0.13, 0.18]),
        k.by(const [300.0, 260.0, 350.0, 280.0]),
        rate: 20,
        depth: 0.25,
      ),
      db(decay(lp(pink(0.08, k.r), k.f(1600)), 0.02, attack: 0.005), 8),
    ]),
    [
      Fit('monster', 'mushroom'),
      Fit('monsterClip', 'walk'),
      Fit('monsterClip', 'run'),
    ],
    takes: 4,
    level: -4,
  ),
  _m(
    'mushroom_spores',
    'A mushroom puffing out spores: a soft cough of air and dust hissing out.',
    (k) => mix([
      decay(
        bp(
          pink(0.3, k.r),
          glide(k.f(k.by(const [1600.0, 1300.0, 1900.0])), k.f(500), 0.06),
          q: 0.8,
        ),
        k.d(0.05),
        attack: 0.01,
      ),
      db(thump(k.f(170), t60: 0.06), -8),
      at(
        0.04,
        db(
          swell(
            bp(
              white(k.d(k.by(const [0.5, 0.65, 0.4])), k.r),
              k.f(4200),
              q: 0.7,
            ),
            peakAt: 0.15,
            sharp: 1.5,
          ),
          -4,
        ),
      ),
    ]),
    [
      Fit('monster', 'mushroom'),
      Fit('monsterClip', 'castMagic'),
      Fit('monsterClip', 'spores'),
    ],
  ),
  _m(
    'mushroom_attack',
    'A mushroom butting with its cap: a little grunt of effort and a soft bonk.',
    (k) => mix([
      env(
        throat(
          k,
          0.12,
          path([
            0,
            k.by(const [330.0, 290.0, 380.0]),
            0.12,
            480,
          ]),
          const [(650.0, 4.0, 1.0), (1500.0, 5.0, 0.5), (2900.0, 5.0, 0.2)],
          rough: 0.2,
        ),
        [0, 0, 0.01, 1, 0.09, 0.8, 0.12, 0],
      ),
      at(
        k.d(0.13),
        mix([
          thump(k.f(k.by(const [150.0, 135.0, 170.0])), t60: 0.08),
          db(wobble(k, 0.2, 340, rate: 22, depth: 0.3), -2),
          db(decay(bp(white(0.04, k.r), k.f(1400), q: 0.8), 0.008), -4),
        ]),
      ),
    ]),
    [Fit('monster', 'mushroom'), Fit('monsterClip', 'attack')],
  ),
  _m(
    'mushroom_hurt',
    'A mushroom hit: a squeaky rubbery yelp.',
    (k) => env(
      mix([
        squeak(
          k,
          k.by(const [0.2, 0.25, 0.16]),
          path([
            0,
            k.by(const [900.0, 800.0, 1050.0]),
            0.05,
            1500,
            0.25,
            700,
          ]),
          rough: 0.3,
        ),
        db(wobble(k, 0.2, 400, rate: 25, depth: 0.4), -8),
      ]),
      [
        0,
        0,
        0.006,
        1,
        k.d(0.12),
        0.7,
        k.d(k.by(const [0.2, 0.25, 0.16])),
        0,
      ],
    ),
    [Fit('monster', 'mushroom'), Fit('monsterClip', 'hit')],
  ),
  _m(
    'mushroom_die',
    'A mushroom beaten: it lets its air go in a long sagging wheeze.',
    (k) => mix([
      env(
        squeak(
          k,
          k.by(const [0.7, 0.85]),
          path([
            0,
            k.by(const [1100.0, 950.0]),
            0.1,
            1300,
            0.85,
            350,
          ]),
          rough: 0.6,
        ),
        [
          0,
          0,
          0.01,
          1,
          k.d(0.5),
          0.5,
          k.d(k.by(const [0.7, 0.85])),
          0,
        ],
      ),
      db(
        swell(
          bp(pink(k.d(0.7), k.r), slide(k.f(2500), k.f(600), k.d(0.7)), q: 1),
          peakAt: 0.2,
        ),
        4,
      ),
    ]),
    [Fit('monster', 'mushroom'), Fit('monsterClip', 'ko')],
    takes: 2,
  ),
  // --- Beasts in general -------------------------------------------------------------
  _m(
    'growl',
    'A beast growling low in its throat: a warning.',
    (k) {
      final sec = k.by(const [0.8, 1.0, 0.65]);
      final hz = k.by(const [82.0, 70.0, 95.0]);
      return tremolo(
        swell(
          throat(
            k,
            sec,
            path([0, hz, sec * 0.5, hz * 1.15, sec, hz * 0.85]),
            _growlMouth,
            rough: 0.8,
            breath: 0.2,
            jitter: 0.1,
          ),
          peakAt: 0.5,
          sharp: 0.8,
        ),
        k.by(const [24.0, 20.0, 28.0]),
        0.4,
      );
    },
    [
      Fit('monsterClip', 'battleIdle'),
      Fit('monsterClip', 'guard'),
      Fit('monsterClip', 'idle'),
    ],
    level: -1,
  ),
  _m(
    'snarl',
    'A beast snarling as it attacks: the growl ripping upward and snapping shut.',
    (k) {
      final sec = k.by(const [0.4, 0.5, 0.33]);
      final hz = k.by(const [110.0, 95.0, 128.0]);
      return crunch(
        mix([
          drive(
            swell(
              throat(
                k,
                sec,
                path([0, hz, sec * 0.7, hz * 1.9, sec, hz * 1.3]),
                const [
                  (600.0, 3.0, 1.0),
                  (1400.0, 4.0, 0.8),
                  (2900.0, 4.0, 0.5),
                ],
                rough: 0.9,
                breath: 0.3,
                jitter: 0.12,
              ),
              peakAt: 0.7,
              sharp: 1.2,
            ),
            1.2,
          ),
          at(k.d(sec), db(snap(k, 2000), -3)),
        ]),
        0.3,
      );
    },
    [Fit('monsterClip', 'attack')],
    level: 2,
  ),
  _m(
    'roar',
    'A big monster roaring: a deep rough bellow that swells and rolls away.',
    (k) {
      final sec = k.by(const [1.3, 1.6]);
      final hz = k.by(const [95.0, 78.0]);
      return crunch(
        room(
          drive(
            env(
              mix([
                throat(
                  k,
                  sec,
                  path([
                    0,
                    hz * 0.8,
                    sec * 0.25,
                    hz * 1.5,
                    sec * 0.6,
                    hz * 1.25,
                    sec,
                    hz * 0.7,
                  ]),
                  const [
                    (420.0, 2.5, 1.0),
                    (950.0, 3.0, 0.8),
                    (2300.0, 3.5, 0.5),
                  ],
                  rough: 0.85,
                  breath: 0.35,
                  jitter: 0.12,
                ),
                db(bp(pink(k.d(sec), k.r), k.f(1500) * k.sizeF, q: 0.6), 6),
              ]),
              [0, 0, k.d(0.12), 1, k.d(sec * 0.6), 0.85, k.d(sec), 0],
            ),
            1.5,
          ),
          size: 0.5,
          mix: 0.15,
          tail: 0.5,
        ),
        0.3,
      );
    },
    [
      Fit('monsterClip', 'castMagic'),
      Fit('monsterClip', 'victory'),
      Fit('monsterClip', 'battleIdle'),
    ],
    takes: 2,
    level: 5,
    max: 3,
  ),
  _m(
    'pain',
    'A beast hurt: a short hoarse yelp.',
    (k) {
      final sec = k.by(const [0.3, 0.38, 0.25]);
      final hz = k.by(const [210.0, 180.0, 250.0]);
      return env(
        throat(
          k,
          sec,
          path([0, hz * 1.5, 0.06, hz * 1.9, sec, hz]),
          const [(700.0, 3.0, 1.0), (1500.0, 4.0, 0.7), (2800.0, 4.0, 0.4)],
          rough: 0.6,
          breath: 0.25,
          jitter: 0.1,
        ),
        [0, 0, 0.008, 1, k.d(sec * 0.5), 0.7, k.d(sec), 0],
      );
    },
    [Fit('monsterClip', 'hit')],
    level: 1,
  ),
  _m(
    'death',
    'A beast beaten: a groan that sinks and runs out of breath.',
    (k) {
      final sec = k.by(const [1.0, 1.25]);
      final hz = k.by(const [150.0, 125.0]);
      return env(
        mix([
          throat(
            k,
            sec,
            path([0, hz * 1.3, 0.1, hz * 1.5, sec, hz * 0.55]),
            _growlMouth,
            rough: 0.7,
            breath: 0.3,
            jitter: 0.1,
          ),
          db(bp(pink(k.d(sec), k.r), k.f(1100) * k.sizeF, q: 0.7), 4),
        ]),
        [0, 0, 0.02, 1, k.d(sec * 0.4), 0.7, k.d(sec), 0],
      );
    },
    [Fit('monsterClip', 'ko')],
    takes: 2,
    level: 1,
  ),
  Sfx(
    'creature_step_big',
    'A huge monster putting a foot down: the ground taking it, and '
        'grit jumping.',
    mono(
      (k) => lean(
        mix([
          thump(k.f(k.by(const [52.0, 46.0, 58.0])), t60: k.d(0.35), drop: 2),
          burst(k.r, 0.1, lo: k.f(300), hi: k.f(2500), tau: 0.025),
          at(
            0.05,
            db(
              scatter(
                k.d(0.3),
                10,
                k.r,
                (r, t) => gain(
                  tick(r, hz: k.f(r.range(900, 3500)), ms: r.range(1.5, 4)),
                  math.exp(-t * 8) * r.range(0.3, 1),
                ),
              ),
              -4,
            ),
          ),
        ]),
        -8,
      ),
    ),
    variations: 3,
    level: 4,
    fits: [Fit('monsterClip', 'walk'), Fit('monsterClip', 'run')],
  ),
  // --- Dogs and cats -----------------------------------------------------------------
  _m(
    'dog_bark',
    'A dog barking: one sharp woof.',
    (k) {
      final hz = k.by(const [300.0, 260.0, 340.0, 280.0]);
      final sec = k.by(const [0.16, 0.19, 0.14, 0.17]);
      return crunch(
        drive(
          mix([
            env(
              throat(
                k,
                sec,
                path([0, hz, 0.03, hz * 1.6, sec, hz * 0.8]),
                [
                  (path([0, 500, 0.05, 950, sec, 600]), 3.0, 1.0),
                  (path([0, 1000, 0.05, 1700, sec, 1200]), 4.0, 0.8),
                  (2900.0, 4.0, 0.4),
                ],
                rough: 0.5,
                breath: 0.25,
                jitter: 0.08,
              ),
              [0, 0, 0.008, 1, k.d(sec * 0.6), 0.8, k.d(sec), 0],
            ),
            db(
              burst(
                k.r,
                0.03,
                lo: k.f(800) * k.sizeF,
                hi: k.f(5000),
                tau: 0.006,
              ),
              -6,
            ),
          ]),
          1.0,
        ),
        0.2,
      );
    },
    [Fit('monsterClip', 'attack'), Fit('monsterClip', 'battleIdle')],
    takes: 4,
    level: 2,
  ),
  _m(
    'dog_bark_small',
    'A small dog yapping: two quick high barks.',
    (k) {
      final hz = k.by(const [620.0, 700.0, 560.0]);
      Sig yap() => env(
        throat(
          k,
          0.09,
          path([0, hz, 0.02, hz * 1.5, 0.09, hz * 0.9]),
          const [(950.0, 3.0, 1.0), (2100.0, 4.0, 0.8), (3600.0, 4.0, 0.4)],
          rough: 0.4,
          breath: 0.2,
        ),
        [0, 0, 0.006, 1, k.d(0.06), 0.7, k.d(0.09), 0],
      );
      return drive(
        mix([
          yap(),
          at(k.d(k.by(const [0.16, 0.13, 0.19])), yap()),
        ]),
        0.8,
      );
    },
    [Fit('monsterClip', 'attack'), Fit('monsterClip', 'battleIdle')],
    level: 1,
  ),
  _m(
    'dog_growl',
    'A dog growling: low, steady, teeth showing.',
    (k) {
      final sec = k.by(const [0.9, 1.1]);
      final hz = k.by(const [105.0, 90.0]);
      return tremolo(
        swell(
          throat(
            k,
            sec,
            path([0, hz, sec * 0.6, hz * 1.2, sec, hz]),
            const [(550.0, 3.0, 1.0), (1300.0, 4.0, 0.7), (2700.0, 4.0, 0.4)],
            rough: 0.75,
            breath: 0.2,
            jitter: 0.1,
          ),
          peakAt: 0.6,
          sharp: 0.7,
        ),
        k.by(const [28.0, 23.0]),
        0.45,
      );
    },
    [Fit('monsterClip', 'guard'), Fit('monsterClip', 'battleIdle')],
    takes: 2,
    level: -1,
  ),
  _m(
    'dog_whine',
    'A dog whining: a thin rising and falling cry through the nose.',
    (k) {
      final sec = k.by(const [0.5, 0.65, 0.4]);
      final hz = k.by(const [700.0, 620.0, 800.0]);
      return env(
        mix([
          squeak(
            k,
            sec,
            path([0, hz, sec * 0.4, hz * 1.35, sec, hz * 0.85]),
            rough: 0.15,
          ),
          db(
            throat(
              k,
              sec,
              path([0, hz / 2, sec * 0.4, hz * 0.68, sec, hz * 0.42]),
              const [(900.0, 5.0, 1.0), (2200.0, 6.0, 0.5), (3400.0, 6.0, 0.2)],
              breath: 0.1,
            ),
            -6,
          ),
        ]),
        [0, 0, 0.04, 1, k.d(sec * 0.7), 0.8, k.d(sec), 0],
      );
    },
    [Fit('monsterClip', 'hit'), Fit('monsterClip', 'ko')],
    level: -3,
  ),
  _m(
    'cat_meow',
    'A cat meowing: the mouth opening from "mee" to "ow".',
    (k) {
      final sec = k.by(const [0.55, 0.7, 0.45, 0.6]);
      final hz = k.by(const [520.0, 460.0, 600.0, 490.0]);
      return env(
        throat(
          k,
          sec,
          path([
            0,
            hz * 0.85,
            sec * 0.3,
            hz * 1.3,
            sec * 0.6,
            hz * 1.15,
            sec,
            hz * 0.75,
          ]),
          [
            (path([0, 400, sec * 0.35, 950, sec, 650]), 4.0, 1.0),
            (path([0, 2500, sec * 0.35, 1700, sec, 1200]), 5.0, 0.8),
            (3600.0, 5.0, 0.35),
          ],
          rough: 0.15,
          breath: 0.12,
          jitter: 0.03,
        ),
        [0, 0, 0.05, 1, k.d(sec * 0.6), 0.8, k.d(sec), 0],
      );
    },
    [Fit('monsterClip', 'idle'), Fit('monsterClip', 'victory')],
    takes: 4,
  ),
  _m(
    'cat_hiss',
    'A cat hissing: a long breathy spit.',
    (k) => mix([
      hiss(
        k,
        k.by(const [0.6, 0.75, 0.5]),
        hz: k.by(const [3600.0, 3200.0, 4100.0]),
        q: 1.2,
        peakAt: 0.2,
      ),
      db(
        decay(burst(k.r, 0.03, lo: k.f(2000), hi: k.f(9000), tau: 0.006), 0.01),
        -4,
      ),
    ]),
    [Fit('monsterClip', 'guard'), Fit('monsterClip', 'attack')],
    level: -1,
  ),
  Sfx(
    'creature_cat_purr_loop',
    'A cat purring (loop): a soft slow rattle, in on the breath and '
        'out.',
    mono((k) {
      const len = 1.6;
      // 40 pulses in the loop: 25 a second, which is what a purr is.
      const rate = 25.0;
      final n = samples(len);
      final src = silence(len);
      for (var i = 0; i < len * rate; i++) {
        final p = (i / rate * sampleRate).round();
        final g = 0.6 + 0.4 * math.sin(2 * math.pi * i / (len * rate) * 2);
        final b = decay(lp(white(0.03, k.r), k.f(700)), 0.006);
        for (var j = 0; j < b.length; j++) {
          src[(p + j) % n] += b[j] * g;
        }
      }
      return mix([
        formants(src, [
          (k.f(250) * k.sizeF, 2.0, 1.0),
          (k.f(900) * k.sizeF, 3.0, 0.5),
        ]),
        db(src, -8),
      ]);
    }),
    variations: 1,
    loop: true,
    level: -4,
    tags: {'voice': true, 'rhythm': true},
    fits: [Fit('monsterClip', 'idle')],
  ),
];
