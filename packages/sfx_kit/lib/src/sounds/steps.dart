// Footsteps by floor, and the sounds a body makes moving. A walking
// step is two contacts, heel then ball of the foot; a running step is
// one harder one. What changes with the floor is what the shoe meets:
// something hard that clicks, hollow that knocks, loose that crunches,
// soft that only rustles.
import 'dart:math' as math;

import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show lean, metalHit, swish, woodHit;
import 'common.dart';
import 'magic.dart' show bubbles;

/// One contact of a shoe with [ground]; [hard] 0..1 is how hard it
/// comes down (a heel 1, the ball of the foot about 0.6).
Sig _contact(Knobs k, String ground, double hard) {
  final r = k.r;
  double j(double v, [double f = 0.12]) => k.f(r.jit(v, f));
  switch (ground) {
    case 'concrete':
      return mix([
        gain(tick(r, hz: j(2600), ms: 2.5, q: 1), hard),
        db(thump(j(150), t60: 0.05, drop: 1.6), -6),
        db(
          decay(bp(white(0.06, r), j(3400), q: 0.8), 0.012, attack: 0.002),
          -6,
        ),
      ]);
    case 'tiles':
      return room(
        mix([
          gain(tick(r, hz: j(3600), ms: 2, q: 1.4), hard),
          db(
            ring(0.05, [Mode(j(1900), 0.03, 1), Mode(j(4300), 0.02, 0.5)], r),
            -6,
          ),
          db(thump(j(170), t60: 0.04, drop: 1.5), -9),
        ]),
        size: 0.25,
        mix: 0.15,
        tail: 0.15,
      );
    case 'wood':
      return lean(
        mix([
          woodHit(k, hz: r.jit(250, 0.15), ringSec: 0.1),
          db(thump(j(110), t60: 0.07), -10 + 4 * hard),
          db(tick(r, hz: j(2400), ms: 2), -6),
        ]),
        -6,
        k.f(200),
      );
    case 'metal':
      return mix([
        db(
          metalHit(k, lo: r.jit(320, 0.15), hi: 4200, t60: 0.22, count: 12),
          -2,
        ),
        db(thump(j(120), t60: 0.06), -6),
      ]);
    case 'carpet':
      return mix([
        db(thump(j(120), t60: 0.06, drop: 1.5), -8),
        db(decay(lp(pink(0.12, r), j(1400)), 0.028, attack: 0.006), 10),
      ]);
    case 'grass':
      return mix([
        decay(bp(white(0.16, r), j(2400), q: 0.6), k.d(0.035), attack: 0.012),
        db(
          scatter(
            0.1,
            7,
            r,
            (r, t) => gain(
              tick(r, hz: k.f(r.range(1800, 5000)), ms: r.range(0.6, 1.6)),
              r.range(0.3, 1),
            ),
          ),
          -4,
        ),
        db(thump(j(110), t60: 0.06), -10),
      ]);
    case 'sand':
      return mix([
        decay(lp(hp(white(0.22, r), j(700)), j(2600)), k.d(0.05), attack: 0.02),
        db(thump(j(90), t60: 0.06), -12),
      ]);
    case 'gravel':
      return mix([
        scatter(
          k.d(0.11),
          14 + r.i(7),
          r,
          (r, t) => gain(
            tick(r, hz: k.f(r.range(900, 5200)), ms: r.range(1, 4), q: 1),
            math.exp(-t * 18) * r.range(0.3, 1),
          ),
        ),
        db(decay(bp(white(0.12, r), j(2200), q: 0.5), 0.03, attack: 0.004), -8),
        db(thump(j(120), t60: 0.05), -8),
      ]);
    case 'snow':
      // Packed snow creaks: a narrow band that slides as the crystals give.
      return mix([
        decay(
          bp(white(0.2, r), slide(j(1500), j(900), 0.14), q: 5),
          k.d(0.05),
          attack: 0.015,
        ),
        db(
          decay(lp(hp(pink(0.2, r), 500), j(3000)), k.d(0.05), attack: 0.02),
          6,
        ),
        db(
          scatter(
            0.12,
            8,
            r,
            (r, t) => tick(r, hz: r.range(1500, 4000), ms: r.range(1, 2.5)),
          ),
          -12,
        ),
      ]);
    case 'mud':
      return mix([
        decay(
          lp(white(0.16, r), slide(j(500), j(2400), 0.1), q: 3),
          k.d(0.04),
          attack: 0.012,
        ),
        db(thump(j(110), t60: 0.07), -6),
        at(
          k.d(0.07),
          db(bubbles(0.06, 2, r, lo: k.f(250), hi: k.f(600), size: 1.2), -6),
        ),
      ]);
    case 'water':
      return mix([
        decay(
          bp(white(0.25, r), glide(j(3800), j(1400), 0.05), q: 0.6),
          k.d(0.06),
          attack: 0.004,
        ),
        db(thump(j(140), t60: 0.05), -9),
        at(
          0.04,
          db(
            bubbles(
              k.d(0.16),
              5 + r.i(4),
              r,
              lo: k.f(500),
              hi: k.f(2200),
              size: 0.8,
            ),
            -5,
          ),
        ),
      ]);
  }
  throw ArgumentError(ground);
}

Sig _step(Knobs k0, String ground, {bool run = false}) {
  // Each take is a slightly different foot: higher or lower, and the
  // random parts differ too.
  final k = Knobs(
    r: k0.r,
    variation: k0.variation,
    pitch: k0.pitch * k0.by(const [1.0, 0.88, 1.13, 0.94, 1.07]),
    size: k0.size,
    length: k0.length * k0.by(const [1.0, 1.15, 0.9, 1.08, 0.85]),
  );
  if (run) {
    return mix([
      _contact(k, ground, 1),
      db(decay(bp(pink(0.05, k.r), k.f(1800), q: 0.7), 0.012), -4),
    ]);
  }
  final gap = k.d(k.by(const [0.085, 0.07, 0.1, 0.078, 0.092]));
  return mix([
    _contact(k, ground, 1),
    at(
      gap,
      db(_contact(k, ground, 0.6), k.by(const [-5.0, -7.0, -4.0, -6.0, -3.0])),
    ),
  ]);
}

const _grounds = <String, (String, double)>{
  'concrete': (
    'concrete, asphalt or pavement: a dry click and a little grit',
    0,
  ),
  'tiles': ('hard tiles in a hall: a sharper click that the room answers', 0),
  'wood': ('floorboards: a hollow knock', 0),
  'metal': ('a metal plate, grating or stairs: a short clang', 0),
  'carpet': ('carpet or a rug: only a soft thud', -4),
  'grass': ('grass: blades brushing and a dull foot', -3),
  'sand': ('sand: a soft hush as it gives', -4),
  'gravel': ('gravel: stones crunching together', 0),
  'snow': ('snow: a creaking crunch', -2),
  'mud': ('mud: a squelch and the pull of it letting go', -1),
  'water': ('shallow water: a splash and drops', 0),
};

/// Cloth moving: soft noise with the swing of the limb in it.
Sig _cloth(Knobs k, double sec, {double hz = 1600, double q = 0.6}) => swell(
  bp(pink(k.d(sec), k.r), slide(k.f(hz * 0.7), k.f(hz * 1.3), k.d(sec)), q: q),
  peakAt: 0.4,
  sharp: 1.5,
);

final List<Sfx> stepSounds = [
  for (final g in _grounds.entries) ...[
    Sfx(
      'step_${g.key}',
      'A walking step on ${g.value.$1}. Heel, then the ball of the foot.',
      mono((k) => _step(k, g.key)),
      variations: 5,
      level: g.value.$2,
      fits: [
        Fit('ground', g.key),
        const Fit('move', 'walk', 'each foot down'),
        const Fit('move', 'walkBack'),
        const Fit('move', 'strafeLeft'),
        const Fit('effect', 'footstep_dust'),
      ],
    ),
    Sfx(
      'step_${g.key}_run',
      'A running step on ${g.value.$1}. One hard contact.',
      mono((k) => _step(k, g.key, run: true)),
      variations: 4,
      level: g.value.$2 + 2,
      fits: [
        Fit('ground', g.key),
        const Fit('move', 'run', 'each foot down'),
        const Fit('move', 'fleeRun'),
        const Fit('monsterClip', 'run'),
      ],
    ),
  ],
  Sfx(
    'step_ladder',
    'A hand or a foot on a ladder rung: a small metal knock that '
        'travels up the rails.',
    mono(
      (k) => mix([
        db(
          metalHit(
            k,
            lo: k.by(const [520.0, 610.0, 460.0, 560.0]),
            hi: 3600,
            t60: 0.3,
            count: 9,
          ),
          -2,
        ),
        db(thump(k.f(160), t60: 0.05), -6),
      ]),
    ),
    variations: 4,
    fits: [Fit('move', 'ladderClimb'), Fit('move', 'ladderClimbTop')],
  ),
  Sfx(
    'step_scuff',
    'A foot turning or dragging on a hard floor: a short gritty '
        'scrape.',
    mono(
      (k) => decay(
        bp(
          white(0.2, k.r),
          slide(
            k.f(k.by(const [2400.0, 3000.0, 1900.0, 2700.0])),
            k.f(1500),
            0.12,
          ),
          q: 1.1,
        ),
        k.d(k.by(const [0.04, 0.06, 0.035, 0.05])),
        attack: 0.015,
      ),
    ),
    variations: 4,
    level: -3,
    fits: [
      Fit('move', 'turnAround'),
      Fit('move', 'turnLeft'),
      Fit('move', 'stepBack'),
      Fit('move', 'stepForward'),
    ],
  ),
];

final List<Sfx> bodySounds = [
  Sfx(
    'body_jump',
    'Jumping: the push off the ground and clothes pulled taut.',
    mono(
      (k) => mix([
        decay(
          bp(
            white(0.08, k.r),
            k.f(k.by(const [2200.0, 2700.0, 1800.0])),
            q: 0.8,
          ),
          0.018,
          attack: 0.004,
        ),
        db(thump(k.f(130), t60: 0.05), -6),
        at(
          0.03,
          db(
            swish(
              k,
              k.by(const [0.16, 0.2, 0.14]),
              500,
              1700,
              q: 0.8,
              whistle: 0,
            ),
            2,
          ),
        ),
      ]),
    ),
    variations: 3,
    fits: [
      Fit('move', 'jump'),
      Fit('move', 'jumpBig'),
      Fit('move', 'jumpBigForward'),
      Fit('move', 'joyHop'),
    ],
  ),
  Sfx(
    'body_land',
    'Landing from a jump: both feet, a moment apart, and clothes '
        'settling.',
    mono(
      (k) => lean(
        mix([
          thump(k.f(k.by(const [100.0, 115.0, 90.0])), t60: k.d(0.1), drop: 2),
          decay(bp(white(0.06, k.r), k.f(2300), q: 0.7), 0.014),
          at(
            k.by(const [0.025, 0.04, 0.018]),
            db(
              mix([
                thump(k.f(120), t60: 0.08),
                decay(bp(white(0.05, k.r), k.f(2800), q: 0.7), 0.012),
              ]),
              -3,
            ),
          ),
          at(0.06, db(_cloth(k, 0.15), 2)),
        ]),
        -8,
      ),
    ),
    variations: 3,
    level: 2,
    fits: [Fit('move', 'land'), Fit('effect', 'landing_dust')],
  ),
  Sfx(
    'body_land_heavy',
    'Landing hard from a height: a deep double thud, a grunt of gear '
        'and grit kicked out.',
    mono(
      (k) => lean(
        mix([
          thump(k.f(k.by(const [70.0, 62.0])), t60: k.d(0.2), drop: 2.5),
          burst(k.r, 0.08, lo: k.f(400), hi: k.f(3500), tau: 0.02),
          at(0.03, db(thump(k.f(95), t60: k.d(0.14)), -3)),
          at(
            0.05,
            db(
              decay(
                bp(white(0.25, k.r), k.f(k.by(const [2600.0, 2100.0])), q: 0.6),
                0.06,
                attack: 0.01,
              ),
              -6,
            ),
          ),
          at(0.08, db(_cloth(k, 0.22, hz: 1200), 2)),
        ]),
        -8,
      ),
    ),
    variations: 2,
    level: 5,
    fits: [
      Fit('move', 'land'),
      Fit('move', 'ledgeDrop'),
      Fit('effect', 'landing_dust'),
    ],
  ),
  Sfx(
    'body_roll',
    'Rolling over the ground: shoulder, back and feet in turn, with '
        'clothes dragging.',
    mono((k) {
      final sec = k.d(k.by(const [0.45, 0.55]));
      return lean(
        mix([
          db(_cloth(k, k.by(const [0.45, 0.55]), hz: 1300), 6),
          for (final (i, t) in const [0.0, 0.33, 0.7].indexed)
            at(
              t * sec,
              db(
                mix([
                  thump(k.f(100.0 + 20 * i), t60: 0.08),
                  decay(bp(white(0.05, k.r), k.f(1700), q: 0.7), 0.015),
                ]),
                -2.0 * i,
              ),
            ),
        ]),
        -8,
      );
    }),
    variations: 2,
    fits: [Fit('move', 'dodgeSlide'), Fit('move', 'knockedBack')],
  ),
  Sfx(
    'body_slide',
    'Sliding or skidding to a stop on your feet: a long scrape that '
        'drops as you slow.',
    mono((k) {
      final sec = k.d(k.by(const [0.5, 0.65, 0.4]));
      return env(
        mix([
          bp(
            white(sec, k.r),
            slide(k.f(k.by(const [3200.0, 2700.0, 3600.0])), k.f(1200), sec),
            q: 1.0,
          ),
          db(bp(pink(sec, k.r), k.f(700), q: 0.6), 6),
        ]),
        [0, 0, 0.02, 1, sec * 0.6, 0.6, sec, 0],
      );
    }),
    variations: 3,
    fits: [Fit('move', 'runStop'), Fit('move', 'dodgeSlide')],
  ),
  Sfx(
    'body_cloth',
    'Clothes moving with a gesture: a small rustle.',
    mono(
      (k) => _cloth(
        k,
        k.by(const [0.14, 0.2, 0.11, 0.17, 0.24]),
        hz: k.by(const [1600.0, 1300.0, 2000.0, 1800.0, 1100.0]),
      ),
    ),
    variations: 5,
    level: -5,
    fits: [
      Fit('move', 'wave'),
      Fit('move', 'bow'),
      Fit('move', 'shrug'),
      Fit('move', 'point'),
      Fit('move', 'turnAround'),
    ],
  ),
  Sfx(
    'body_cloth_big',
    'A coat, cape or long skirt thrown round: a heavy flap of cloth.',
    mono(
      (k) => mix([
        _cloth(
          k,
          k.by(const [0.3, 0.38, 0.26]),
          hz: k.by(const [900.0, 750.0, 1050.0]),
          q: 0.5,
        ),
        at(
          k.d(0.12),
          db(decay(lp(pink(0.12, k.r), k.f(1500)), 0.025, attack: 0.004), 8),
        ),
      ]),
    ),
    variations: 3,
    level: -2,
    fits: [
      Fit('move', 'turnAround'),
      Fit('move', 'bowDeep'),
      Fit('move', 'dodgeStep'),
    ],
  ),
  Sfx(
    'body_gear_rattle',
    'Armour, buckles or a full bag shaking with a step: small metal '
        'pieces knocking together.',
    mono(
      (k) => scatter(
        k.d(0.24),
        k.by(const [6, 8, 5, 9]),
        k.r,
        (r, t) => gain(
          ring(0.1, [
            Mode(k.f(r.range(1800, 3200)), r.range(0.06, 0.14), 1),
            Mode(k.f(r.range(3500, 6000)), r.range(0.02, 0.05), 0.7),
            Mode(k.f(r.range(6500, 9000)), 0.02, 0.4),
          ], r),
          r.range(0.3, 1),
        ),
      ),
    ),
    variations: 4,
    level: -5,
    fits: [Fit('move', 'walk'), Fit('move', 'run'), Fit('move', 'battleIdle')],
  ),
  Sfx(
    'body_fall_loop',
    'Falling through the air (loop): wind rushing past the ears.',
    mono((k) {
      const len = 2.0, xf = 0.3;
      final sec = len + xf;
      return seamless(
        mix([
          flutter2(bp(pink(sec, k.r), k.f(900), q: 0.7), k.r),
          db(flutter2(bp(white(sec, k.r), k.f(2600), q: 3), k.r), -6),
        ]),
        xf,
      );
    }),
    variations: 1,
    loop: true,
    level: -2,
    fits: [Fit('move', 'fall')],
  ),
  Sfx(
    'body_grab',
    'Catching hold of a ledge or a bar: palms slapping on and the '
        'weight coming onto them.',
    mono(
      (k) => lean(
        mix([
          decay(
            bp(
              white(0.05, k.r),
              k.f(k.by(const [1900.0, 2300.0, 1600.0])),
              q: 0.9,
            ),
            0.008,
          ),
          at(
            k.by(const [0.03, 0.045, 0.02]),
            decay(bp(white(0.05, k.r), k.f(2100), q: 0.9), 0.008),
          ),
          db(thump(k.f(140), t60: 0.07), -4),
          at(0.05, db(_cloth(k, 0.16, hz: 1200), 4)),
        ]),
        -6,
      ),
    ),
    variations: 3,
    fits: [
      Fit('move', 'ledgeGrab'),
      Fit('move', 'ledgeClimbUp'),
      Fit('move', 'wallClimb'),
      Fit('move', 'ledgeHang'),
    ],
  ),
  Sfx(
    'body_rope',
    'A rope taking weight: fibres creaking as it stretches.',
    mono((k) {
      final sec = k.d(k.by(const [0.4, 0.55, 0.32]));
      final w = wander(k.r, 14, sec: sec + 1);
      return swell(
        mix([
          bp(
            voiceSource(
              sec,
              (t) => k.f(k.by(const [70.0, 58.0, 85.0])) * (0.8 + 0.5 * w(t)),
              k.r,
              jitter: 0.2,
              breath: 0.1,
              rough: 0.8,
            ),
            slide(k.f(900), k.f(1500), sec),
            q: 4,
          ),
          db(bp(pink(sec, k.r), k.f(2500), q: 1), 0),
        ]),
        peakAt: 0.5,
        sharp: 1.2,
      );
    }),
    variations: 3,
    level: -3,
    tags: {'voice': true},
    fits: [Fit('move', 'ropeClimb'), Fit('move', 'pull')],
  ),
  Sfx(
    'body_sit',
    'Sitting down on a chair: clothes, the seat taking the weight '
        'and a small creak of wood.',
    mono(
      (k) => mix([
        db(_cloth(k, 0.2, hz: 1300), 4),
        at(0.12, db(thump(k.f(k.by(const [120.0, 105.0])), t60: 0.09), -4)),
        at(0.14, db(woodHit(k, hz: 210, ringSec: 0.05), -8)),
        at(
          0.2,
          db(
            swell(
              bp(
                voiceSource(
                  0.16,
                  slide(k.f(k.by(const [240.0, 300.0])), k.f(180), 0.16),
                  k.r,
                  jitter: 0.15,
                  rough: 0.7,
                ),
                k.f(1300),
                q: 5,
              ),
              peakAt: 0.4,
            ),
            -6,
          ),
        ),
      ]),
    ),
    variations: 2,
    level: -2,
    tags: {'voice': true},
    fits: [
      Fit('move', 'sitChair'),
      Fit('move', 'sit'),
      Fit('move', 'standFromChair'),
    ],
  ),
  Sfx(
    'body_kneel',
    'Going down on a knee or the floor: a knee, a hand, and clothes '
        'folding.',
    mono(
      (k) => lean(
        mix([
          db(_cloth(k, 0.18, hz: 1400), 4),
          at(
            0.1,
            mix([
              thump(k.f(k.by(const [125.0, 110.0, 140.0])), t60: 0.07),
              decay(bp(white(0.04, k.r), k.f(1500), q: 0.8), 0.01),
            ]),
          ),
          at(
            k.by(const [0.2, 0.25, 0.17]),
            db(
              mix([
                thump(k.f(150), t60: 0.05),
                decay(bp(white(0.04, k.r), k.f(2000), q: 0.8), 0.008),
              ]),
              -5,
            ),
          ),
        ]),
        -8,
      ),
    ),
    variations: 3,
    level: -1,
    fits: [
      Fit('move', 'kneel'),
      Fit('move', 'sadKneel'),
      Fit('move', 'dogeza'),
      Fit('move', 'seizaBow'),
      Fit('move', 'crouch'),
    ],
  ),
  Sfx(
    'body_clap',
    'One hand clap: the smack of palms and its small pop of air.',
    mono(
      (k) => room(
        mix([
          decay(
            bp(
              white(0.05, k.r),
              k.f(k.by(const [1500.0, 1750.0, 1300.0, 1600.0, 1900.0])),
              q: 1.6,
            ),
            k.d(0.009),
          ),
          db(burst(k.r, 0.03, lo: k.f(2500), hi: k.f(8000), tau: 0.004), -5),
          db(thump(k.f(260), t60: 0.03, drop: 1.3), -8),
        ]),
        size: 0.2,
        mix: 0.12,
        tail: 0.12,
      ),
    ),
    variations: 5,
    fits: [
      Fit('move', 'clap'),
      Fit('move', 'victoryClap'),
      Fit('move', 'shrineBow', 'the two claps'),
    ],
  ),
  Sfx(
    'body_snap',
    'A finger snap: a tight click with a hollow pop.',
    mono(
      (k) => mix([
        tick(k.r, hz: k.f(k.by(const [2900.0, 3300.0, 2600.0])), ms: 2, q: 2),
        db(
          ring(0.04, [
            Mode(k.f(k.by(const [1500.0, 1700.0, 1350.0])), 0.025, 1),
          ]),
          -3,
        ),
      ]),
    ),
    variations: 3,
    level: -2,
    fits: [Fit('move', 'point'), Fit('move', 'idleRap')],
  ),
  Sfx(
    'body_pickup',
    'Picking something up off the ground: a reach, a grab and a '
        'small lift.',
    mono(
      (k) => mix([
        db(_cloth(k, 0.14, hz: 1500), 4),
        at(
          0.1,
          mix([
            decay(
              bp(
                white(0.04, k.r),
                k.f(k.by(const [2400.0, 2000.0, 2800.0])),
                q: 1,
              ),
              0.008,
            ),
            db(thump(k.f(190), t60: 0.04), -6),
          ]),
        ),
        at(0.15, db(_cloth(k, 0.1, hz: 1900), 0)),
      ]),
    ),
    variations: 3,
    level: -4,
    fits: [
      Fit('move', 'pickUp'),
      Fit('move', 'giveItem'),
      Fit('move', 'inspect'),
    ],
  ),
  Sfx(
    'body_heartbeat_loop',
    'A heartbeat when nearly beaten (loop): two soft thuds and a '
        'wait.',
    mono((k) {
      const len = 0.9;
      Sig beat(double hz, double g) => gain(
        mix([
          db(thump(k.f(hz), t60: 0.16, drop: 1.6), -6),
          db(
            decay(
              bp(pink(0.12, k.r), k.f(hz * 4.5), q: 1.2),
              0.035,
              attack: 0.006,
            ),
            14,
          ),
        ]),
        g,
      );
      return take(mix([at(0.02, beat(95, 1)), at(0.27, beat(80, 0.7))]), len);
    }),
    variations: 1,
    loop: true,
    tags: {'rhythm': true},
    level: -3.5,
    fits: [Fit('move', 'lowHealth')],
  ),
  Sfx(
    'body_splash',
    'A body going into water: the slap, a column of spray and the '
        'water closing back.',
    mono((k) {
      final sec = k.d(k.by(const [1.0, 1.2]));
      return lean(
        mix([
          thump(k.f(85), t60: 0.15, drop: 2),
          decay(
            bp(white(sec, k.r), glide(k.f(4000), k.f(900), 0.15), q: 0.5),
            k.d(0.2),
            attack: 0.005,
          ),
          db(decay(hp(white(sec, k.r), k.f(4500)), 0.3, attack: 0.05), -14),
          at(
            0.2,
            db(
              bubbles(
                sec - 0.2,
                k.by(const [26, 32]),
                k.r,
                lo: k.f(300),
                hi: k.f(1800),
                size: k.size,
              ),
              -3,
            ),
          ),
        ]),
        -6,
      );
    }),
    variations: 2,
    level: 3,
    fits: [
      Fit('effect', 'splash_small'),
      Fit('ground', 'water'),
      Fit('move', 'land'),
    ],
  ),
];

/// Wind's slow unsteadiness.
Sig flutter2(Sig x, Rng r) {
  final w = wander(r, 3, sec: seconds(x) + 1);
  return shape(x, (t) => 0.55 + 0.45 * w(t));
}
