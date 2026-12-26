// Battle: swings, hits, guards, guns and explosions. Punchy and a bit
// crunchy: a hard first instant, a short full body, little tail.
import 'dart:math' as math;

import '../dsp.dart';
import '../sound.dart';
import 'common.dart';

/// A blade or limb cutting air: noise whose pitch rises as it comes
/// past and falls as it goes, with a thin whistle on top for an edge.
Sig swish(
  Knobs k,
  double sec,
  double low,
  double top, {
  double q = 1.6,
  double whistle = 0.4,
  double peakAt = 0.55,
}) {
  final d = k.d(sec);
  double hz(double t) {
    final u = (t / d).clamp(0.0, 1.0);
    final s = u < peakAt ? u / peakAt : 1 - (u - peakAt) / (1 - peakAt) * 0.7;
    return k.f(low) * math.pow(top / low, s);
  }

  return swell(
    mix([
      bp(pink(d, k.r), hz, q: q),
      gain(bp(white(d, k.r), (t) => hz(t) * 1.9, q: 7), whistle * 0.5),
    ]),
    peakAt: peakAt,
    sharp: 2.4,
  );
}

/// A blow landing on a body: a low thud, a mid smack and a wet edge.
Sig fleshHit(Knobs k, {double weight = 1, double wet = 0.6}) => mix([
  db(
    thump(
      k.f(k.r.jit(135, 0.1)) / math.sqrt(weight),
      t60: k.d(0.13) * weight,
      drop: 2.2,
    ),
    -5,
  ),
  decay(
    bp(white(0.12, k.r), k.f(k.r.jit(560, 0.15)) / math.sqrt(weight), q: 0.8),
    0.02 * weight,
  ),
  db(
    burst(
      k.r,
      0.08,
      lo: 700,
      hi: k.f(k.r.jit(3400, 0.15)),
      tau: 0.014 * weight,
    ),
    -1,
  ),
  gain(
    decay(lp(white(0.1, k.r), glide(k.f(4500), k.f(350), 0.025), q: 2.2), 0.03),
    wet,
  ),
]);

/// Takes weight out of the deep bass so the hit still speaks on small
/// speakers (the thud stays, it just stops hiding the rest).
Sig lean(Sig x, [double cut = -9, double hz = 230]) => shelfLow(x, hz, cut);

Recipe leanMono(Sig Function(Knobs k) f) =>
    (k) => [lean(f(k), -9, k.f(230))];

Recipe leanerMono(Sig Function(Knobs k) f) =>
    (k) => [lean(f(k), -17, k.f(230))];

/// Struck wood: a few short low modes and a crack.
Sig woodHit(Knobs k, {double hz = 190, double ringSec = 0.09}) => mix([
  ring(0.25, [
    Mode(k.f(k.r.jit(hz, 0.06)), k.d(ringSec), 1),
    Mode(k.f(k.r.jit(hz * 2.2, 0.06)), k.d(ringSec * 0.8), 0.7),
    Mode(k.f(k.r.jit(hz * 4.1, 0.06)), k.d(ringSec * 0.55), 0.5),
    Mode(k.f(k.r.jit(hz * 6.7, 0.06)), k.d(ringSec * 0.4), 0.35),
    Mode(k.f(k.r.jit(hz * 11, 0.06)), k.d(ringSec * 0.25), 0.2),
  ], k.r),
  db(burst(k.r, 0.03, lo: 900, hi: k.f(6000), tau: 0.005), -3),
]);

/// Sheet or plate metal struck: many out-of-tune modes and a hard tick.
Sig metalHit(
  Knobs k, {
  double lo = 480,
  double hi = 7500,
  double t60 = 0.55,
  int count = 18,
}) => mix([
  ring(
    k.d(t60) * 1.1,
    plateModes(k.f(lo), k.f(hi), k.d(t60), k.r, count: count),
  ),
  db(tick(k.r, hz: k.f(6500), ms: 1.2), -2),
  db(burst(k.r, 0.02, lo: 2000, hi: 12000, tau: 0.004), -6),
]);

/// Two blades meeting: bright bars that beat against each other.
Sig bladeClang(Knobs k, {double hz = 1900, double t60 = 0.8}) => mix([
  ring(k.d(t60) * 1.1, [
    ...barModes(
      k.f(k.r.jit(hz, 0.05)),
      k.d(t60),
      count: 6,
      bright: 0.8,
      r: k.r,
    ),
    ...barModes(
      k.f(k.r.jit(hz * 1.41, 0.05)),
      k.d(t60 * 0.8),
      count: 5,
      bright: 0.75,
      r: k.r,
    ),
  ], k.r),
  tick(k.r, hz: k.f(7500), ms: 1),
  db(burst(k.r, 0.012, lo: 3000, hi: 14000, tau: 0.003), -4),
]);

/// One gunshot: the crack, the body, the low punch and the room.
Sig gunshot(
  Knobs k, {
  double body = 0.045,
  double lowHz = 75,
  double bright = 5000,
  double tail = 0.12,
  double punch = 1,
}) => drive(
  mix([
    burst(k.r, 0.02, lo: 1500, hi: 16000, tau: 0.003),
    drive(
      decay(
        lp(
          white(k.d(body) * 6, k.r),
          glide(k.f(bright), k.f(450), k.d(body)),
          q: 1.1,
        ),
        k.d(body),
      ),
      2,
    ),
    gain(thump(k.f(lowHz), t60: k.d(0.2), drop: 3, dropTau: 0.012), punch),
    db(
      room(
        decay(bp(pink(0.5, k.r), k.f(900), q: 0.6), k.d(tail)),
        size: 0.55,
        mix: 0.5,
        tail: 0.4,
      ),
      -9,
    ),
  ]),
  1.0,
);

/// A small hard mechanical click: two metal parts meeting.
Sig clack(Knobs k, double hz, {double t60 = 0.04, double low = 0}) => mix([
  ring(t60 * 1.5, [
    Mode(k.f(k.r.jit(hz, 0.05)), t60, 1),
    Mode(k.f(k.r.jit(hz * 1.7, 0.05)), t60 * 0.8, 0.7),
    Mode(k.f(k.r.jit(hz * 2.9, 0.05)), t60 * 0.6, 0.5),
  ], k.r),
  tick(k.r, hz: k.f(hz * 2.2), ms: 1.2),
  if (low > 0) gain(thump(k.f(180), t60: 0.04), low),
]);

Sig explosion(Knobs k, double scale) {
  final s = scale;
  return drive(
    mix([
      burst(k.r, 0.04, lo: 500, hi: 12000, tau: 0.006),
      decay(osc(1.2 * s, glide(k.f(115), k.f(40), 0.09 * s)), k.d(0.3) * s),
      drive(
        decay(
          lp(
            mix([brown(1.5 * s, k.r), db(white(1.5 * s, k.r), -8)]),
            glide(k.f(3500), k.f(220), k.d(0.22) * s),
            q: 0.9,
          ),
          k.d(0.35) * s,
        ),
        2,
      ),
      db(
        decay(lp(brown(2.2 * s, k.r), k.f(260)), k.d(0.7) * s, attack: 0.04),
        -3,
      ),
      db(
        scatter(
          1.3 * s,
          (16 * s).round(),
          k.r,
          (r, t) => gain(
            r.u() < 0.5
                ? tick(r, hz: r.range(900, 5000), ms: r.range(1, 4))
                : thump(r.range(120, 300), t60: 0.05),
            (1 - t / (1.3 * s)) * r.range(0.3, 1),
          ),
          density: (t) => t < 0.12 ? 0 : 1,
        ),
        -12,
      ),
    ]),
    0.5,
  );
}

const _slashFx = [Fit('effect', 'sword_slash'), Fit('effect', 'hit_spark')];

final List<Sfx> battleSounds = [
  Sfx(
    'battle_swing_light',
    'A light blade or a quick strike through the air (a dagger, a '
        'short sword, a wand flick): thin and fast.',
    mono(
      (k) => swish(
        k,
        k.by(const [0.11, 0.13, 0.1, 0.14]),
        1300,
        k.by(const [5200.0, 4600.0, 6000.0, 4200.0]),
        q: 2.2,
      ),
    ),
    variations: 4,
    level: -4,
    fits: [
      Fit('move', 'attack'),
      Fit('move', 'swordCut'),
      Fit('effect', 'miss_whiff'),
    ],
  ),
  Sfx(
    'battle_swing_medium',
    'A sword swung: a fuller rush with the faint ring of the blade.',
    mono((k) {
      final sec = k.by(const [0.18, 0.21, 0.16, 0.2]);
      return mix([
        swish(
          k,
          sec,
          700,
          k.by(const [3200.0, 2800.0, 3600.0, 2500.0]),
          q: 1.7,
        ),
        db(
          swell(
            ring(k.d(sec), [
              Mode(k.f(k.r.jit(6200, 0.08)), 0.3, 1),
              Mode(k.f(k.r.jit(8900, 0.08)), 0.2, 0.6),
            ]),
            peakAt: 0.5,
          ),
          -16,
        ),
      ]);
    }),
    variations: 4,
    level: -3,
    fits: [
      Fit('move', 'attack'),
      Fit('move', 'special'),
      Fit('move', 'swordCut'),
      Fit('effect', 'sword_slash'),
    ],
  ),
  Sfx(
    'battle_swing_heavy',
    'A great sword, an axe or a club swung with the whole body: slow, '
        'low and wide.',
    mono((k) {
      final sec = k.by(const [0.3, 0.34, 0.27, 0.36]);
      return mix([
        swish(
          k,
          sec,
          260,
          k.by(const [1500.0, 1250.0, 1800.0, 1100.0]),
          q: 1.2,
          whistle: 0.2,
        ),
        db(
          swell(hp(lp(brown(k.d(sec), k.r), k.f(420)), 90), peakAt: 0.55),
          -16,
        ),
      ]);
    }),
    variations: 4,
    level: -1,
    fits: [
      Fit('move', 'special'),
      Fit('effect', 'heavy_slash'),
      Fit('move', 'limitSteelRush'),
    ],
  ),
  Sfx(
    'battle_swing_double',
    'Two blades one after the other, or a fast double cut.',
    mono(
      (k) => mix([
        swish(k, 0.11, 1100, k.by(const [4500.0, 5200.0, 4000.0]), q: 2),
        at(
          k.d(k.by(const [0.13, 0.1, 0.16])),
          swish(k, 0.13, 900, k.by(const [3800.0, 3200.0, 4600.0]), q: 2),
        ),
      ]),
    ),
    variations: 3,
    level: -3,
    fits: [
      Fit('move', 'attack'),
      Fit('move', 'limitOverdrive'),
      Fit('effect', 'sword_slash'),
    ],
  ),
  Sfx(
    'battle_swing_fist',
    'A punch or a kick through the air: a short blunt puff, no edge.',
    mono(
      (k) => swish(
        k,
        k.by(const [0.1, 0.12, 0.14]),
        350,
        k.by(const [1400.0, 1100.0, 900.0]),
        q: 1.1,
        whistle: 0,
      ),
    ),
    variations: 3,
    level: -5,
    fits: [Fit('move', 'punch'), Fit('move', 'kick')],
  ),
  Sfx(
    'battle_hit_flesh',
    'A weapon landing on a body: a thud, a smack and a wet edge.',
    leanMono(
      (k) => crunch(
        drive(
          fleshHit(k, weight: k.by(const [1.0, 0.85, 1.15, 0.95, 1.05])),
          0.8,
        ),
        0.3,
      ),
    ),
    variations: 5,
    fits: [
      Fit('move', 'hit'),
      Fit('monsterClip', 'hit'),
      Fit('effect', 'hit_spark'),
    ],
  ),
  Sfx(
    'battle_hit_flesh_heavy',
    'A heavy blow on a body: deeper and longer, with a crack in it.',
    leanMono(
      (k) => crunch(
        drive(
          mix([
            fleshHit(k, weight: k.by(const [1.7, 1.5, 1.9]), wet: 0.8),
            db(burst(k.r, 0.03, lo: 1200, hi: 9000, tau: 0.006), -3),
            db(thump(k.f(55), t60: k.d(0.25), drop: 2.5), -2),
          ]),
          1.2,
        ),
        0.3,
      ),
    ),
    variations: 3,
    level: 2,
    fits: [
      Fit('move', 'hitHeavy'),
      Fit('move', 'knockedBack'),
      Fit('effect', 'heavy_slash'),
    ],
  ),
  Sfx(
    'battle_slash_flesh',
    'A blade cutting in: a sharp bright slice over a soft thud.',
    mono(
      (k) => mix([
        decay(
          lp4(
            hp(
              white(0.12, k.r),
              slide(
                k.f(k.by(const [1800.0, 2400.0, 1500.0, 2100.0])),
                k.f(3800),
                0.05,
              ),
            ),
            7500,
          ),
          k.d(0.03),
          attack: 0.004,
        ),
        db(fleshHit(k, weight: 0.8, wet: 0.9), -4),
        db(ring(0.15, [Mode(k.f(k.r.jit(5200, 0.1)), 0.1, 1)]), -18),
      ]),
    ),
    variations: 4,
    fits: [..._slashFx, Fit('move', 'hit'), Fit('monsterClip', 'hit')],
  ),
  Sfx(
    'battle_pierce',
    'A stab or a thrust going in: a tight click, a short tear and a '
        'small deep thud.',
    leanerMono(
      (k) => mix([
        tick(k.r, hz: k.f(4200), ms: 1.5),
        decay(
          bp(
            white(0.07, k.r),
            slide(k.f(k.by(const [5000.0, 4200.0, 5800.0])), k.f(1500), 0.04),
            q: 1.5,
          ),
          0.016,
        ),
        at(
          0.012,
          db(thump(k.f(k.r.jit(130, 0.1)), t60: k.d(0.09), drop: 1.8), -1),
        ),
      ]),
    ),
    variations: 3,
    fits: [Fit('effect', 'pierce'), Fit('move', 'hit')],
  ),
  Sfx(
    'battle_hit_blunt',
    'A club, a staff or a shield edge on a body: a dull heavy knock, '
        'no cut.',
    leanerMono(
      (k) => drive(
        mix([
          thump(k.f(k.by(const [85.0, 75.0, 95.0])), t60: k.d(0.18), drop: 2.5),
          db(woodHit(k, hz: 240, ringSec: 0.05), -5),
          db(burst(k.r, 0.06, lo: 250, hi: 2200, tau: 0.02), -3),
        ]),
        0.9,
      ),
    ),
    variations: 3,
    level: 1,
    fits: [
      Fit('effect', 'blunt_hit'),
      Fit('move', 'hit'),
      Fit('move', 'hitHeavy'),
    ],
  ),
  Sfx(
    'battle_punch_hit',
    'A fist landing: a tight slap over a short thud.',
    leanerMono(
      (k) => drive(
        mix([
          thump(
            k.f(k.by(const [125.0, 110.0, 140.0, 118.0])),
            t60: k.d(0.09),
            drop: 2,
          ),
          decay(bp(white(0.05, k.r), k.f(k.r.jit(1700, 0.2)), q: 0.9), 0.009),
          db(burst(k.r, 0.03, lo: 2500, hi: 7000, tau: 0.004), -8),
        ]),
        0.7,
      ),
    ),
    variations: 4,
    level: -1,
    fits: [
      Fit('effect', 'punch_impact'),
      Fit('move', 'punch'),
      Fit('move', 'hit'),
    ],
  ),
  Sfx(
    'battle_kick_hit',
    'A kick landing: a heavier thud with the slap of cloth.',
    leanerMono(
      (k) => drive(
        mix([
          thump(k.f(k.by(const [88.0, 78.0, 98.0])), t60: k.d(0.15), drop: 2.4),
          decay(bp(white(0.07, k.r), k.f(k.r.jit(1100, 0.2)), q: 0.8), 0.014),
          db(decay(hp(pink(0.1, k.r), 1800), 0.03, attack: 0.004), -9),
        ]),
        0.8,
      ),
    ),
    variations: 3,
    fits: [
      Fit('effect', 'kick_impact'),
      Fit('move', 'kick'),
      Fit('move', 'hit'),
    ],
  ),
  Sfx(
    'battle_hit_metal',
    'A weapon on armour or a metal monster: a clang of plate that '
        'rings off.',
    mono(
      (k) => mix([
        metalHit(
          k,
          lo: k.by(const [480.0, 620.0, 390.0, 540.0]),
          t60: k.by(const [0.55, 0.4, 0.7, 0.5]),
        ),
        db(thump(k.f(110), t60: 0.08), -6),
      ]),
    ),
    variations: 4,
    fits: [
      Fit('effect', 'hit_spark'),
      Fit('effect', 'debris_sparks'),
      Fit('move', 'hit'),
    ],
  ),
  Sfx(
    'battle_hit_wood',
    'A weapon on wood (a wooden shield, a crate, a tree monster): a '
        'knock and a crack.',
    leanMono(
      (k) => mix([
        woodHit(k, hz: k.by(const [190.0, 230.0, 160.0, 210.0]), ringSec: 0.1),
        db(thump(k.f(95), t60: 0.07), -5),
      ]),
    ),
    variations: 4,
    fits: [Fit('effect', 'blunt_hit'), Fit('move', 'hit')],
  ),
  Sfx(
    'battle_hit_stone',
    'A weapon on stone (a golem, a wall): a hard dry crack and bits '
        'crumbling off.',
    leanMono(
      (k) => mix([
        tick(k.r, hz: k.f(4000), ms: 1.5),
        burst(
          k.r,
          0.06,
          lo: 900,
          hi: k.f(k.by(const [7000.0, 5500.0, 8500.0])),
          tau: 0.011,
        ),
        db(thump(k.f(72), t60: k.d(0.12)), -3),
        db(
          scatter(
            k.d(0.28),
            k.by(const [12, 16, 9]),
            k.r,
            (r, t) => gain(
              tick(r, hz: r.range(1200, 5200), ms: r.range(1, 3)),
              (1 - t / 0.3) * r.range(0.3, 1),
            ),
          ),
          -9,
        ),
      ]),
    ),
    variations: 3,
    fits: [
      Fit('effect', 'debris_sparks'),
      Fit('effect', 'vape_earth'),
      Fit('move', 'hit'),
    ],
  ),
  Sfx(
    'battle_block_shield',
    'A blow caught on a shield: wood taking the knock and its metal '
        'rim ringing.',
    leanMono(
      (k) => mix([
        woodHit(k, hz: k.by(const [150.0, 175.0, 130.0]), ringSec: 0.13),
        db(
          metalHit(
            k,
            lo: 900,
            hi: 6000,
            t60: k.by(const [0.3, 0.22, 0.38]),
            count: 10,
          ),
          -7,
        ),
        db(thump(k.f(85), t60: 0.1), -3),
      ]),
    ),
    variations: 3,
    level: 1,
    fits: [
      Fit('effect', 'shield_block'),
      Fit('effect', 'block_spark_big'),
      Fit('move', 'guard'),
      Fit('monsterClip', 'guard'),
    ],
  ),
  Sfx(
    'battle_parry',
    'Blade against blade: a bright clang, the two steels beating as '
        'they ring.',
    mono(
      (k) => room(
        bladeClang(
          k,
          hz: k.by(const [1900.0, 2250.0, 1650.0, 2050.0]),
          t60: k.by(const [0.8, 0.6, 0.9, 0.7]),
        ),
        size: 0.2,
        mix: 0.08,
        tail: 0.2,
      ),
    ),
    variations: 4,
    level: 1,
    fits: [
      Fit('effect', 'parry_clang'),
      Fit('effect', 'counter_flash'),
      Fit('move', 'guard'),
    ],
  ),
  Sfx(
    'battle_critical',
    'A critical hit: the swing, then a slam with a crack and steel '
        'ringing over a deep punch.',
    mono(
      (k) => room(
        crunch(
          drive(
            mix([
              db(swish(k, 0.09, 900, 5000, q: 2), -6),
              at(
                k.d(0.08),
                mix([
                  fleshHit(k, weight: 1.6, wet: 0.9),
                  thump(k.f(52), t60: k.d(0.3), drop: 3),
                  burst(k.r, 0.04, lo: 1500, hi: 12000, tau: 0.007),
                  db(
                    bladeClang(k, hz: k.by(const [2400.0, 2100.0]), t60: 0.7),
                    -8,
                  ),
                ]),
              ),
            ]),
            1.4,
          ),
          0.4,
        ),
        size: 0.35,
        mix: 0.12,
        tail: 0.3,
      ),
    ),
    variations: 2,
    level: 4,
    fits: [
      Fit('effect', 'crit_star_burst'),
      Fit('effect', 'critical_flash'),
      Fit('move', 'hitHeavy'),
    ],
  ),
  Sfx(
    'battle_miss',
    'A swing that meets nothing: the rush alone, sagging away.',
    mono(
      (k) => swish(
        k,
        k.by(const [0.2, 0.24, 0.17]),
        500,
        k.by(const [2200.0, 1800.0, 2600.0]),
        q: 1.3,
        whistle: 0.15,
        peakAt: 0.35,
      ),
    ),
    variations: 3,
    level: -6,
    fits: [Fit('effect', 'miss_whiff'), Fit('move', 'dodgeStep')],
  ),
  Sfx(
    'battle_dodge',
    'Dodging: clothes snapping through the air and a foot scuffing '
        'the ground.',
    mono(
      (k) => mix([
        swish(k, k.by(const [0.14, 0.17, 0.12]), 450, 1900, q: 0.9, whistle: 0),
        at(
          k.d(0.1),
          db(
            decay(
              bp(
                pink(0.12, k.r),
                k.f(k.by(const [1500.0, 1100.0, 1900.0])),
                q: 0.8,
              ),
              0.03,
              attack: 0.01,
            ),
            -4,
          ),
        ),
      ]),
    ),
    variations: 3,
    level: -5,
    fits: [
      Fit('move', 'dodgeStep'),
      Fit('move', 'dodgeSlide'),
      Fit('monsterClip', 'dodge'),
    ],
  ),
  Sfx(
    'battle_guard_up',
    'Raising a guard: gear shifting, a strap creak and a small rattle '
        'of metal.',
    mono(
      (k) => mix([
        db(swish(k, 0.12, 500, 1600, q: 0.8, whistle: 0), -2),
        at(
          0.06,
          db(clack(k, k.by(const [1500.0, 1250.0]), t60: 0.05, low: 0.5), -2),
        ),
        at(0.11, db(clack(k, k.by(const [2300.0, 2700.0]), t60: 0.035), -7)),
      ]),
    ),
    variations: 2,
    level: -4,
    fits: [
      Fit('effect', 'guard_up'),
      Fit('move', 'guard'),
      Fit('move', 'defendMagic'),
    ],
  ),
  Sfx(
    'battle_sword_draw',
    'A sword drawn from its sheath: steel sliding up into a ring.',
    mono((k) {
      final sec = k.d(k.by(const [0.32, 0.26]));
      return mix([
        swell(
          bp(
            white(sec, k.r),
            slide(k.f(1800), k.f(k.by(const [6500.0, 7500.0])), sec),
            q: 5,
          ),
          peakAt: 0.8,
          sharp: 1.5,
        ),
        db(swell(hp(pink(sec, k.r), 2500), peakAt: 0.7), -10),
        at(
          sec * 0.85,
          db(
            ring(
              0.7,
              barModes(
                k.f(k.by(const [2600.0, 3000.0])),
                k.d(0.6),
                count: 5,
                bright: 0.8,
                r: k.r,
              ),
            ),
            -5,
          ),
        ),
      ]);
    }),
    variations: 2,
    level: -2,
    fits: [
      Fit('move', 'battleEnter'),
      Fit('move', 'swordStance'),
      Fit('move', 'gearStance'),
    ],
  ),
  Sfx(
    'battle_sword_sheathe',
    'A sword slid home: steel running down and the guard clicking on '
        'the sheath.',
    mono((k) {
      final sec = k.d(k.by(const [0.28, 0.34]));
      return mix([
        swell(
          bp(
            white(sec, k.r),
            slide(k.f(k.by(const [5500.0, 4800.0])), k.f(1500), sec),
            q: 4,
          ),
          peakAt: 0.3,
          sharp: 1.5,
        ),
        at(sec, clack(k, 1700, t60: 0.05, low: 0.6)),
      ]);
    }),
    variations: 2,
    level: -3,
    fits: [Fit('move', 'victory'), Fit('move', 'victoryDanceSword')],
  ),
  Sfx(
    'battle_fall',
    'A fighter going down: knees, then the body, then gear settling.',
    leanerMono(
      (k) => mix([
        db(thump(k.f(120), t60: 0.08), -4),
        db(burst(k.r, 0.05, lo: 300, hi: 2000, tau: 0.015), -8),
        at(
          k.d(k.by(const [0.22, 0.28, 0.18])),
          mix([
            thump(
              k.f(k.by(const [70.0, 62.0, 80.0])),
              t60: k.d(0.2),
              drop: 2.2,
            ),
            db(burst(k.r, 0.1, lo: 250, hi: 2600, tau: 0.03), -4),
            db(decay(hp(pink(0.2, k.r), 1500), 0.05, attack: 0.01), -10),
          ]),
        ),
        at(k.d(0.42), db(clack(k, 1400, t60: 0.04), -12)),
      ]),
    ),
    variations: 3,
    fits: [
      Fit('move', 'ko'),
      Fit('effect', 'ko_spiral'),
      Fit('monsterClip', 'ko'),
    ],
  ),
  Sfx(
    'battle_enemy_gone',
    'A beaten monster fading out of the world: a hiss dissolving '
        'downward with a soft low drop.',
    mono(
      (k) => room(
        mix([
          decay(
            bp(
              white(k.d(0.7), k.r),
              slide(k.f(k.by(const [6000.0, 4500.0])), k.f(500), k.d(0.6)),
              q: 1.2,
            ),
            k.d(0.2),
            attack: 0.02,
          ),
          db(
            decay(
              osc(
                k.d(0.5),
                glide(k.f(k.by(const [320.0, 260.0])), k.f(70), 0.15),
              ),
              k.d(0.12),
            ),
            -2,
          ),
          db(sparkle(k.d(0.5), k.r, count: 10, lo: 2000, hi: 6000), -14),
        ]),
        size: 0.4,
        mix: 0.15,
        tail: 0.4,
      ),
    ),
    variations: 2,
    level: -1,
    fits: [
      Fit('monsterClip', 'ko'),
      Fit('effect', 'ko_spiral'),
      Fit('effect', 'teleport_out'),
    ],
  ),
  Sfx(
    'battle_knockback',
    'Thrown back by a blow: a rush of air, then tumbling to the '
        'ground.',
    leanMono(
      (k) => mix([
        swish(k, 0.22, 300, 1600, q: 0.9, whistle: 0, peakAt: 0.3),
        at(k.d(k.by(const [0.25, 0.3])), fleshHit(k, weight: 1.3, wet: 0.2)),
        at(
          k.d(k.by(const [0.42, 0.5])),
          db(fleshHit(k, weight: 1.0, wet: 0.1), -6),
        ),
        at(
          k.d(0.45),
          db(decay(bp(pink(0.25, k.r), 1300, q: 0.7), 0.07, attack: 0.02), -8),
        ),
      ]),
    ),
    variations: 2,
    fits: [Fit('move', 'knockedBack')],
  ),
  Sfx(
    'battle_throw',
    'Something thrown: the arm, then the thing turning over in the '
        'air as it flies off.',
    mono((k) {
      final sec = k.d(k.by(const [0.4, 0.33, 0.47]));
      return mix([
        swish(k, 0.12, 500, 2400, q: 1.2, whistle: 0.1),
        at(
          0.08,
          db(
            tremolo(
              swell(
                bp(pink(sec, k.r), slide(k.f(1600), k.f(700), sec), q: 1.5),
                peakAt: 0.15,
              ),
              k.by(const [14.0, 17.0, 11.0]),
              0.8,
            ),
            -5,
          ),
        ),
      ]);
    }),
    variations: 3,
    level: -4,
    fits: [Fit('move', 'throwItem'), Fit('effect', 'bomb_throw_explosion')],
  ),
  Sfx(
    'battle_potion_drink',
    'Drinking a potion: the cork, three gulps and a breath of glass.',
    mono((k) {
      final n = k.by(const [3, 4, 3]);
      return mix([
        thump(k.f(520), t60: 0.05, drop: 0.6),
        db(tick(k.r, hz: 2500, ms: 2), -6),
        for (var i = 0; i < n; i++)
          at(
            0.16 + i * k.d(k.by(const [0.15, 0.12, 0.17])),
            mix([
              decay(
                osc(
                  0.09,
                  slide(k.f(k.r.jit(260, 0.1)), k.f(k.r.jit(620, 0.15)), 0.07),
                ),
                0.03,
                attack: 0.008,
              ),
              db(decay(lp(pink(0.08, k.r), 900), 0.025, attack: 0.01), -6),
            ]),
          ),
        at(
          0.16 + n * k.d(0.15),
          db(glass(k.f(k.r.jit(2900, 0.05)), k.r, t60: 0.25), -12),
        ),
      ]);
    }),
    variations: 3,
    level: -3,
    fits: [
      Fit('move', 'drinkPotion'),
      Fit('move', 'useItem'),
      Fit('effect', 'elixir_burst'),
      Fit('item', 'potion'),
    ],
  ),
  Sfx(
    'battle_gun_pistol',
    'A pistol shot: crack, a short bark and its slap off the walls.',
    mono(
      (k) => crunch(
        gunshot(
          k,
          body: k.by(const [0.04, 0.035, 0.046, 0.038]),
          lowHz: k.by(const [85.0, 95.0, 78.0, 90.0]),
          bright: k.by(const [5500.0, 6500.0, 4800.0, 6000.0]),
        ),
        0.4,
      ),
    ),
    variations: 4,
    level: 3,
    fits: [Fit('effect', 'hit_spark'), Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_gun_rifle',
    'A rifle shot: a harder crack, more weight and a longer roll '
        'after it.',
    mono(
      (k) => crunch(
        gunshot(
          k,
          body: k.by(const [0.06, 0.07, 0.055]),
          lowHz: k.by(const [62.0, 56.0, 68.0]),
          bright: k.by(const [7000.0, 5800.0, 8200.0]),
          tail: k.by(const [0.22, 0.3, 0.16]),
          punch: 1.3,
        ),
        0.4,
      ),
    ),
    variations: 3,
    level: 4,
    fits: [Fit('effect', 'hit_spark'), Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_gun_shotgun',
    'A shotgun blast: a wide boom with grit in it.',
    mono(
      (k) => crunch(
        mix([
          gunshot(
            k,
            body: k.by(const [0.09, 0.105, 0.08]),
            lowHz: k.by(const [52.0, 47.0, 58.0]),
            bright: k.by(const [3800.0, 3000.0, 4600.0]),
            tail: k.by(const [0.25, 0.34, 0.19]),
            punch: 1.6,
          ),
          db(decay(bp(white(0.2, k.r), k.f(2200), q: 0.5), 0.04), -8),
        ]),
        0.5,
      ),
    ),
    variations: 3,
    level: 4,
    fits: [Fit('effect', 'hit_spark'), Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_gun_auto',
    'One round of an automatic: short and dry, made to be played in '
        'a fast row with the takes mixed.',
    mono(
      (k) => crunch(
        gunshot(
          k,
          body: k.by(const [0.026, 0.03, 0.023, 0.028, 0.025]),
          lowHz: k.by(const [100.0, 110.0, 92.0, 105.0, 97.0]),
          bright: k.by(const [6000.0, 5200.0, 6800.0, 5600.0, 6400.0]),
          tail: 0.05,
        ),
        0.5,
      ),
    ),
    variations: 5,
    level: 2,
    fits: [Fit('effect', 'hit_spark'), Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_gun_energy',
    'An energy weapon firing: a hot zap falling in pitch with a '
        'crackle on it.',
    mono((k) {
      final top = k.f(k.by(const [2600.0, 3200.0, 2100.0]));
      return crunch(
        mix([
          decay(
            fm(
              k.d(0.3),
              slide(top, top / 9, k.d(0.2)),
              ratio: 1.41,
              index: glide(6, 0.5, 0.08),
            ),
            k.d(0.07),
          ),
          db(burst(k.r, 0.03, lo: 2000, hi: 12000, tau: 0.004), -4),
          db(
            decay(
              osc(0.2, glide(k.f(300), k.f(80), 0.05), wave: Wave.saw),
              0.05,
            ),
            -6,
          ),
        ]),
        0.6,
      );
    }),
    variations: 3,
    level: 1,
    fits: [
      Fit('effect', 'energy_slash'),
      Fit('effect', 'spiral_beam'),
      Fit('effect', 'energy_pillar'),
    ],
  ),
  Sfx(
    'battle_gun_empty',
    'Pulling the trigger on an empty gun: a dry click.',
    mono(
      (k) => mix([
        clack(k, k.by(const [2100.0, 2500.0]), t60: 0.03, low: 0.4),
        at(0.018, db(clack(k, k.by(const [3400.0, 3000.0]), t60: 0.02), -6)),
      ]),
    ),
    variations: 2,
    level: -6,
    fits: [Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_reload',
    'Reloading a pistol or rifle: the magazine out, the new one home, '
        'the slide pulled and let go.',
    mono(
      (k) => mix([
        clack(k, 1900, t60: 0.03),
        at(
          0.05,
          db(
            decay(
              bp(white(0.09, k.r), slide(k.f(3000), k.f(1700), 0.08), q: 2),
              0.03,
              attack: 0.01,
            ),
            -8,
          ),
        ),
        at(k.d(k.by(const [0.42, 0.36])), clack(k, 1200, t60: 0.06, low: 1)),
        at(
          k.d(k.by(const [0.72, 0.62])),
          db(
            decay(
              bp(white(0.07, k.r), slide(k.f(3500), k.f(1800), 0.06), q: 2.5),
              0.025,
              attack: 0.008,
            ),
            -4,
          ),
        ),
        at(k.d(k.by(const [0.8, 0.7])), clack(k, 2300, t60: 0.03)),
        at(
          k.d(k.by(const [0.9, 0.79])),
          mix([
            clack(k, 1500, t60: 0.07, low: 1),
            db(metalHit(k, lo: 900, hi: 6000, t60: 0.1, count: 8), -8),
          ]),
        ),
      ]),
    ),
    variations: 2,
    level: -2,
    fits: [Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_reload_pump',
    'Working a pump or a lever: back with a shell rattling out, '
        'forward and shut.',
    mono(
      (k) => mix([
        decay(
          bp(white(0.1, k.r), slide(k.f(2500), k.f(1200), 0.09), q: 2),
          0.035,
          attack: 0.01,
        ),
        at(0.09, clack(k, k.by(const [1100.0, 950.0]), t60: 0.06, low: 1)),
        at(
          k.d(0.27),
          db(
            decay(
              bp(white(0.09, k.r), slide(k.f(1300), k.f(2800), 0.08), q: 2),
              0.03,
              attack: 0.01,
            ),
            -1,
          ),
        ),
        at(
          k.d(0.35),
          mix([
            clack(k, k.by(const [1500.0, 1700.0]), t60: 0.07, low: 1.2),
            db(metalHit(k, lo: 800, hi: 5000, t60: 0.12, count: 8), -8),
          ]),
        ),
      ]),
    ),
    variations: 2,
    level: -1,
    fits: [Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_shell_drop',
    'A spent brass case bouncing on a hard floor.',
    mono((k) {
      final hz = k.f(k.by(const [3600.0, 4100.0, 3200.0, 3900.0]));
      var t = 0.0, gap = k.by(const [0.11, 0.09, 0.13, 0.1]), g = 1.0;
      final hits = <Sig>[];
      for (var i = 0; i < 5; i++) {
        hits.add(
          at(
            t,
            gain(
              mix([
                ring(0.2, [
                  Mode(hz * k.r.range(0.97, 1.03), k.d(0.14), 1),
                  Mode(hz * 1.62, k.d(0.1), 0.7),
                  Mode(hz * 2.55, k.d(0.07), 0.5),
                ], k.r),
                db(tick(k.r, hz: 7000, ms: 1), -4),
              ]),
              g,
            ),
          ),
        );
        t += gap;
        gap *= 0.62;
        g *= 0.6;
      }
      return mix(hits);
    }),
    variations: 4,
    level: -8,
    fits: [Fit('weapon', 'grip_R')],
  ),
  Sfx(
    'battle_explosion_small',
    'A small blast (a thrown bomb, a barrel going up): a crack and a '
        'short hard boom.',
    leanMono((k) => crunch(explosion(k, k.by(const [0.5, 0.42, 0.58])), 0.3)),
    variations: 3,
    level: 2,
    fits: [
      Fit('effect', 'bomb_throw_explosion'),
      Fit('roomObject', 'tkBarrel'),
    ],
  ),
  Sfx(
    'battle_explosion',
    'An explosion: crack, boom and a rolling rumble with debris '
        'coming down.',
    leanMono((k) => crunch(explosion(k, k.by(const [0.9, 1.0, 0.8])), 0.3)),
    variations: 3,
    level: 3,
    maxSeconds: 3,
    fits: [
      Fit('effect', 'bomb_throw_explosion'),
      Fit('effect', 'wreck_flash'),
      Fit('effect', 'fire_ring'),
    ],
  ),
  Sfx(
    'battle_explosion_big',
    'A very big explosion (a boss, a building, a car wreck): the boom '
        'hangs and rolls away.',
    leanMono(
      (k) => crunch(
        room(
          explosion(k, k.by(const [1.5, 1.35])),
          size: 0.6,
          mix: 0.12,
          tail: 0.6,
        ),
        0.3,
      ),
    ),
    variations: 2,
    level: 4,
    maxSeconds: 4.5,
    fits: [
      Fit('effect', 'racing_rig_wreck_explosion'),
      Fit('effect', 'wreck_flash'),
    ],
  ),
];
