// Magic: a cast and an impact for each element, healing and support,
// status effects, smoke, summons and energy attacks. Each element is
// built from the real thing it stands for (flame roar, ice cracking,
// a spark gap, water, moving air, rock) with a touch of the unreal on
// top.
import 'dart:math' as math;

import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show lean, swish;
import 'common.dart';

/// The unsteady level of something turbulent (a flame, a gust).
Sig flutter(Sig x, Rng r, {double hz = 30, double depth = 0.7}) {
  final w = wander(r, hz, sec: seconds(x) + 1);
  return shape(x, (t) => 1 - depth * w(t));
}

/// Bubbles: short sine blips that rise in pitch as each one closes.
Sig bubbles(
  double sec,
  int count,
  Rng r, {
  double lo = 300,
  double hi = 1400,
  double size = 1,
}) => scatter(sec, count, r, (r, t) {
  final f = r.range(lo, hi) / size;
  final d = r.range(0.025, 0.07) * size;
  return gain(
    decay(osc(d, slide(f, f * r.range(1.4, 2.2), d)), d * 0.35, attack: 0.004),
    r.range(0.3, 1),
  );
});

/// Dry snaps: embers, sparks, ice ticking.
Sig crackle(
  double sec,
  int count,
  Rng r, {
  double lo = 1500,
  double hi = 8000,
  Curve? density,
}) => scatter(
  sec,
  count,
  r,
  (r, t) => gain(
    tick(r, hz: r.range(lo, hi), ms: r.range(0.6, 2.5)),
    r.range(0.2, 1),
  ),
  density: density,
);

/// A held chord of detuned saws through a filter: the unreal part of
/// a spell.
Sig pad(
  Knobs k,
  double sec,
  List<num> notes, {
  Object cutoff = 2500.0,
  double detune = 0.006,
}) => lp(
  mix([
    for (final n in notes)
      for (final d in [-detune, 0.0, detune])
        osc(sec, k.f(note(n)) * (1 + d), wave: Wave.saw, phase: k.r.u()),
  ]),
  cutoff,
  q: 1.1,
);

/// Voices holding "aah": a throat source through three formants.
Sig choir(Knobs k, double sec, List<num> notes) => mix([
  for (final n in notes)
    formants(voiceSource(sec, k.f(note(n)), k.r, jitter: 0.012, breath: 0.04), [
      (800.0 * k.sizeF, 5.0, 1.0),
      (1150.0 * k.sizeF, 6.0, 0.6),
      (2900.0 * k.sizeF, 7.0, 0.3),
    ]),
]);

Sfx _cast(
  String element,
  String about,
  Sig Function(Knobs k) f,
  List<Fit> fits, {
  double level = 0,
  double? max,
}) => Sfx(
  'magic_${element}_cast',
  about,
  mono(f),
  variations: 2,
  level: level,
  fits: fits,
  maxSeconds: max,
);

Sfx _hit(
  String element,
  String about,
  Sig Function(Knobs k) f,
  List<Fit> fits, {
  double level = 2,
  double? max,
  Map<String, Object> tags = const {},
}) => Sfx(
  'magic_${element}_hit',
  about,
  mono(f),
  variations: 2,
  level: level,
  fits: fits,
  maxSeconds: max,
  tags: tags,
);

final List<Sfx> magicSounds = [
  Sfx(
    'magic_charge_loop',
    'Gathering power before a spell (loop): a low hum that throbs, '
        'with air and sparks drawn in.',
    mono((k) {
      const len = 2.0, xf = 0.25;
      final sec = len + xf;
      return seamless(
        mix([
          tremolo(pad(k, sec, const [-24, -17, -12], cutoff: 900.0), 4, 0.5),
          db(tremolo(bp(pink(sec, k.r), k.f(2400), q: 3), 4, 0.8), -8),
          db(crackle(sec, 26, k.r, lo: 3000, hi: 9000), -14),
        ]),
        xf,
      );
    }),
    variations: 1,
    loop: true,
    level: -4,
    fits: [
      Fit('move', 'castChant'),
      Fit('effect', 'cast_circle'),
      Fit('effect', 'magic_ring'),
    ],
  ),
  Sfx(
    'magic_cast',
    'A plain spell let go (no element): the gathered hum snapping '
        'upward into a bright release.',
    mono(
      (k) => room(
        mix([
          swell(
            pad(k, 0.3, const [-12, -5, 0], cutoff: slide(600, 6000, 0.3)),
            peakAt: 0.9,
          ),
          db(
            whoosh(
              0.32,
              k.r,
              from: 500,
              to: k.by(const [7000.0, 5500.0]),
              peakAt: 0.9,
              sharp: 3,
            ),
            -3,
          ),
          at(
            0.3,
            mix([
              fmBell(k.f(note(k.by(const [12, 14]))), t60: k.d(0.6), index: 3),
              db(sparkle(k.d(0.5), k.r, count: 16), -10),
              db(thump(k.f(110), t60: 0.12), -6),
            ]),
          ),
        ]),
        size: 0.4,
        mix: 0.15,
        tail: 0.4,
      ),
    ),
    variations: 2,
    fits: [
      Fit('move', 'castMagic'),
      Fit('monsterClip', 'castMagic'),
      Fit('effect', 'cast_circle'),
    ],
  ),
  // --- The nine elements -----------------------------------------------------
  _cast(
    'fire',
    'Fire thrown: a flame catching and roaring forward.',
    (k) {
      final sec = k.d(k.by(const [0.7, 0.85]));
      return mix([
        swell(
          flutter(
            lp(
              mix([db(brown(sec, k.r), -16), db(pink(sec, k.r), 8)]),
              slide(k.f(400), k.f(k.by(const [3200.0, 2600.0])), sec * 0.5),
              q: 0.8,
            ),
            k.r,
            hz: 45,
          ),
          peakAt: 0.35,
          sharp: 1.6,
        ),
        db(crackle(sec, 22, k.r, lo: 1200, hi: 6000), -9),
        db(thump(k.f(95), t60: 0.15), -5),
      ]);
    },
    [
      Fit('effect', 'vape_fire_cast'),
      Fit('effect', 'fire_stream'),
      Fit('move', 'castMagic'),
    ],
  ),
  _hit(
    'fire',
    'Fire landing: a whoomph as it catches, then it burns off crackling.',
    (k) {
      final sec = k.d(k.by(const [0.9, 1.1]));
      return lean(
        mix([
          thump(k.f(k.by(const [70.0, 60.0])), t60: k.d(0.25), drop: 2.5),
          decay(
            flutter(
              lp(
                mix([brown(sec, k.r), pink(sec, k.r)]),
                glide(k.f(5000), k.f(500), 0.15),
                q: 0.8,
              ),
              k.r,
              hz: 50,
            ),
            k.d(0.22),
            attack: 0.01,
          ),
          db(
            crackle(
              sec,
              34,
              k.r,
              lo: 1000,
              hi: 7000,
              density: (t) => 1 - t / sec,
            ),
            -7,
          ),
        ]),
        -6,
      );
    },
    [
      Fit('effect', 'vape_fire'),
      Fit('effect', 'burn_hit'),
      Fit('effect', 'fire_ring'),
    ],
  ),
  _cast(
    'ice',
    'Ice thrown: cold air hissing as crystals ring into shape.',
    (k) {
      final sec = k.d(0.6);
      return room(
        mix([
          swell(
            db(
              bp(white(sec, k.r), slide(k.f(2200), k.f(5000), sec), q: 0.8),
              -8,
            ),
            peakAt: 0.7,
            sharp: 2,
          ),
          for (var i = 0; i < 7; i++)
            at(
              i * sec / 8 * k.r.range(0.8, 1.1),
              db(
                glass(
                  k.f(k.r.range(1700, 5200)) * k.by(const [1.0, 0.85]),
                  k.r,
                  t60: 0.25,
                  bright: 0.9,
                ),
                -6 + i * 0.5,
              ),
            ),
          db(crackle(sec, 14, k.r, lo: 3500, hi: 9000), -12),
        ]),
        size: 0.3,
        mix: 0.12,
        tail: 0.3,
      );
    },
    [
      Fit('effect', 'vape_ice_cast'),
      Fit('effect', 'frost_bolt'),
      Fit('move', 'castMagic'),
    ],
  ),
  _hit(
    'ice',
    'Ice landing: a hard crack and the splinters of it ringing as they scatter.',
    (k) {
      return mix([
        burst(k.r, 0.03, lo: 1500, hi: 13000, tau: 0.005),
        db(thump(k.f(150), t60: 0.08), -6),
        scatter(
          k.d(k.by(const [0.5, 0.65])),
          k.by(const [26, 34]),
          k.r,
          (r, t) => gain(
            ring(0.12, [
              Mode(k.f(r.range(2500, 9500)), r.range(0.03, 0.1), 1),
              Mode(k.f(r.range(4000, 12000)), r.range(0.02, 0.06), 0.6),
            ]),
            math.exp(-t * 6) * r.range(0.3, 1),
          ),
        ),
      ]);
    },
    [
      Fit('effect', 'vape_ice'),
      Fit('effect', 'freeze_hit'),
      Fit('effect', 'ice_slash'),
      Fit('effect', 'spike_burst'),
    ],
  ),
  _cast(
    'lightning',
    'Lightning called: the air buzzing and snapping as the charge builds.',
    (k) {
      final sec = k.d(0.55);
      final gate = wander(k.r, 28, sec: sec + 1);
      return crunch(
        mix([
          shape(
            lp(
              mix([
                osc(sec, k.f(k.by(const [220.0, 165.0])), wave: Wave.saw),
                osc(sec, k.f(k.by(const [447.0, 331.0])), wave: Wave.square),
              ]),
              slide(1200, 6000, sec),
              q: 2,
            ),
            (t) => gate(t) > 0.45 ? t / sec : 0.1 * t / sec,
          ),
          db(
            crackle(sec, 40, k.r, lo: 3000, hi: 12000, density: (t) => t / sec),
            4,
          ),
        ]),
        0.6,
      );
    },
    [
      Fit('effect', 'vape_lightning_cast'),
      Fit('effect', 'lightning_dome'),
      Fit('move', 'castMagic'),
    ],
  ),
  _hit(
    'lightning',
    'Lightning striking: a tearing crack right overhead and a short roll of thunder after it.',
    (k) {
      final roll = k.d(k.by(const [0.9, 1.2]));
      return lean(
        crunch(
          mix([
            burst(k.r, 0.05, lo: k.f(800), hi: k.f(9000), tau: 0.008),
            decay(
              fm(
                0.2,
                slide(k.f(k.by(const [3500.0, 2800.0])), k.f(300), 0.12),
                ratio: 1.37,
                index: 8,
              ),
              0.04,
            ),
            db(
              crackle(
                0.25,
                24,
                k.r,
                lo: k.f(2000),
                hi: k.f(9000),
                density: (t) => 1 - t / 0.25,
              ),
              -4,
            ),
            at(
              0.03,
              decay(
                flutter(
                  lp(brown(roll, k.r), glide(k.f(1800), k.f(250), 0.2)),
                  k.r,
                  hz: 12,
                  depth: 0.6,
                ),
                roll * 0.3,
                attack: 0.01,
              ),
            ),
          ]),
          0.5,
        ),
        -5,
      );
    },
    [
      Fit('effect', 'vape_lightning'),
      Fit('effect', 'lightning_strike'),
      Fit('effect', 'vape_lightning_big'),
      Fit('effect', 'vape_thunderstorm'),
    ],
    level: 4,
    tags: {'broadband': true},
  ),
  _cast('water', 'Water called up: a rising rush full of bubbles.', (k) {
    final sec = k.d(0.65);
    return mix([
      swell(
        bp(
          pink(sec, k.r),
          slide(k.f(500), k.f(k.by(const [2600.0, 2100.0])), sec),
          q: 0.9,
        ),
        peakAt: 0.75,
      ),
      db(
        bubbles(sec, k.by(const [22, 28]), k.r, lo: k.f(350), hi: k.f(1600)),
        -3,
      ),
    ]);
  }, [Fit('effect', 'vape_water_cast'), Fit('move', 'castMagic')]),
  _hit(
    'water',
    'Water crashing down: the slap of the splash, spray, then drops falling back.',
    (k) {
      final sec = k.d(k.by(const [0.8, 0.95]));
      return mix([
        db(thump(k.f(120), t60: 0.1), -6),
        decay(
          bp(white(sec, k.r), glide(k.f(4500), k.f(1200), 0.12), q: 0.6),
          k.d(0.16),
          attack: 0.004,
        ),
        db(decay(hp(white(sec, k.r), 5000), k.d(0.25), attack: 0.03), -9),
        at(
          0.15,
          db(
            bubbles(
              sec - 0.15,
              20,
              k.r,
              lo: k.f(500),
              hi: k.f(2500),
              size: 0.7,
            ),
            -6,
          ),
        ),
      ]);
    },
    [
      Fit('effect', 'vape_water'),
      Fit('effect', 'splash_small'),
      Fit('effect', 'racing_rig_tyre_shallows'),
    ],
  ),
  _cast('wind', 'Wind called: a gust building with a whistle in it.', (k) {
    final sec = k.d(0.7);
    return mix([
      swell(
        bp(pink(sec, k.r), slide(k.f(400), k.f(1800), sec), q: 0.8),
        peakAt: 0.7,
      ),
      db(
        swell(
          bp(
            white(sec, k.r),
            slide(
              k.f(k.by(const [900.0, 1200.0])),
              k.f(k.by(const [2600.0, 3300.0])),
              sec,
            ),
            q: 14,
          ),
          peakAt: 0.75,
        ),
        2,
      ),
    ]);
  }, [Fit('effect', 'vape_wind_cast'), Fit('move', 'castMagic')]),
  _hit(
    'wind',
    'Wind cutting: three fast blades of air one after another.',
    (k) => mix([
      for (final (i, t) in k.by(const [
        [0.0, 0.11, 0.2],
        [0.0, 0.08, 0.21],
      ]).indexed)
        at(t, swish(k, 0.13, 800, 4200.0 + 600 * i, q: 2.4, whistle: 0.6)),
      db(swell(bp(pink(0.4, k.r), 700, q: 0.7), peakAt: 0.3), -8),
    ]),
    [Fit('effect', 'vape_wind'), Fit('effect', 'energy_slash')],
    level: 0,
  ),
  _cast(
    'earth',
    'Earth called: the ground grumbling and stones grinding as they lift.',
    (k) {
      final sec = k.d(0.8);
      return lean(
        mix([
          swell(
            lp(brown(sec, k.r), slide(k.f(180), k.f(700), sec)),
            peakAt: 0.8,
            sharp: 1.5,
          ),
          scatter(
            sec,
            k.by(const [14, 18]),
            k.r,
            (r, t) => gain(
              mix([
                thump(k.f(r.range(110, 260)), t60: 0.06),
                tick(r, hz: r.range(900, 3000), ms: 3),
              ]),
              (0.3 + 0.7 * t / sec) * r.range(0.4, 1),
            ),
          ),
          db(swell(bp(pink(sec, k.r), k.f(1400), q: 1), peakAt: 0.8), -10),
        ]),
        -6,
      );
    },
    [Fit('effect', 'vape_earth_cast'), Fit('move', 'castMagic')],
  ),
  _hit(
    'earth',
    'Rock coming down: a heavy crash and rubble rolling off.',
    (k) {
      final sec = k.d(k.by(const [0.8, 1.0]));
      return lean(
        drive(
          mix([
            thump(k.f(58), t60: k.d(0.3), drop: 2.5),
            burst(k.r, 0.12, lo: 500, hi: k.f(6000), tau: 0.03),
            scatter(
              sec,
              26,
              k.r,
              (r, t) => gain(
                mix([
                  thump(k.f(r.range(100, 300)), t60: 0.05),
                  tick(r, hz: r.range(800, 4500), ms: r.range(1.5, 4)),
                ]),
                math.exp(-t * 3.5) * r.range(0.3, 1),
              ),
            ),
          ]),
          0.8,
        ),
        -8,
      );
    },
    [
      Fit('effect', 'vape_earth'),
      Fit('effect', 'spike_burst'),
      Fit('effect', 'debris_sparks'),
    ],
    level: 3,
  ),
  _cast('holy', 'Holy light called: voices rising with a glitter of bells.', (
    k,
  ) {
    final sec = k.d(0.9);
    final chord = k.by(const [
      [0, 4, 7],
      [-2, 3, 7],
    ]);
    return fx(
      mix([
        swell(choir(k, sec, chord), peakAt: 0.75, sharp: 1.5),
        db(
          swell(
            pad(k, sec, [
              for (final n in chord) n + 12,
            ], cutoff: slide(1500, 7000, sec)),
            peakAt: 0.8,
          ),
          -10,
        ),
        db(sparkle(sec, k.r, count: 22, lo: 4000, hi: 10000, fade: 0), -9),
      ]),
      [chorusSpec(mix: 0.4), reverbSpec(size: 0.55, mix: 0.2)],
      tail: 0.6,
    );
  }, [Fit('effect', 'vape_holy_cast'), Fit('move', 'castMagic')]),
  _hit(
    'holy',
    'Holy light landing: a burst of bells and a bright breath of voices fading up and away.',
    (k) {
      final chord = k.by(const [
        [12, 16, 19, 24],
        [10, 15, 19, 22],
      ]);
      return fx(
        mix([
          for (final (i, n) in chord.indexed)
            at(
              i * 0.01,
              db(
                glass(k.f(note(n)), k.r, t60: k.d(1.0), bright: 0.8),
                -1.5 * i,
              ),
            ),
          db(
            decay(
              choir(k, 0.9, [chord[0] - 12, chord[2] - 12]),
              k.d(0.25),
              attack: 0.02,
            ),
            -6,
          ),
          db(burst(k.r, 0.05, lo: 3000, hi: 14000, tau: 0.01), -8),
          db(thump(k.f(130), t60: 0.12), -8),
          db(sparkle(k.d(0.8), k.r, count: 26, lo: 4000, hi: 11000), -10),
        ]),
        [reverbSpec(size: 0.55, mix: 0.22)],
        tail: 0.6,
      );
    },
    [Fit('effect', 'vape_holy'), Fit('effect', 'energy_pillar')],
  ),
  _cast(
    'dark',
    'Darkness called: a low sour drone sinking, with the air sucked backwards.',
    (k) {
      final sec = k.d(0.85);
      final chord = k.by(const [
        [-24, -18, -13],
        [-26, -20, -14],
      ]);
      return room(
        mix([
          swell(
            shape(
              pad(k, sec, chord, cutoff: slide(2600, 500, sec), detune: 0.02),
              (t) => 1.0,
            ),
            peakAt: 0.7,
            sharp: 1.4,
          ),
          db(
            reverse(decay(bp(white(sec, k.r), k.f(1300), q: 2), sec * 0.25)),
            -6,
          ),
          db(
            mul(
              osc(sec, slide(k.f(160), k.f(70), sec), wave: Wave.saw),
              osc(sec, k.f(47)),
            ),
            3,
          ),
        ]),
        size: 0.5,
        mix: 0.18,
        tail: 0.4,
      );
    },
    [Fit('effect', 'vape_dark_cast'), Fit('move', 'castMagic')],
  ),
  _hit(
    'dark',
    'Darkness landing: a hollow slam that drops away under itself, with a sour ring left behind.',
    (k) {
      return lean(
        room(
          mix([
            decay(
              osc(
                k.d(0.6),
                glide(k.f(k.by(const [220.0, 180.0])), k.f(38), 0.12),
              ),
              k.d(0.16),
            ),
            db(burst(k.r, 0.08, lo: 300, hi: 5000, tau: 0.02), -3),
            db(
              ring(k.d(0.9), [
                for (final (m, g) in const [
                  (1.0, 1.0),
                  (1.47, 0.8),
                  (2.09, 0.6),
                  (2.56, 0.5),
                  (3.3, 0.3),
                ])
                  Mode(k.f(k.by(const [330.0, 290.0])) * m, k.d(0.8) / m, g),
              ], k.r),
              -6,
            ),
            db(reverse(decay(hp(pink(0.5, k.r), 2000), 0.12)), -12),
          ]),
          size: 0.5,
          mix: 0.18,
          tail: 0.5,
        ),
        -6,
      );
    },
    [Fit('effect', 'vape_dark'), Fit('effect', 'summon_portal')],
    level: 3,
  ),
  _cast('poison', 'Poison brewed: thick slow bubbles and a hiss of gas.', (k) {
    final sec = k.d(0.7);
    return mix([
      bubbles(
        sec,
        k.by(const [16, 20]),
        k.r,
        lo: k.f(140),
        hi: k.f(520),
        size: 1.6,
      ),
      db(swell(hp(pink(sec, k.r), k.f(2500)), peakAt: 0.8), -9),
      db(swell(lp(brown(sec, k.r), k.f(500)), peakAt: 0.6), -8),
    ]);
  }, [Fit('effect', 'vape_poison_cast'), Fit('move', 'castMagic')]),
  _hit(
    'poison',
    'Poison landing: a wet splat that fizzes as it eats in.',
    (k) {
      final sec = k.d(k.by(const [0.7, 0.85]));
      return mix([
        decay(
          lp(white(0.3, k.r), glide(k.f(3800), k.f(400), 0.04), q: 2.5),
          k.d(0.045),
        ),
        db(thump(k.f(140), t60: 0.08), -5),
        db(
          decay(
            hp(white(sec, k.r), slide(k.f(3500), k.f(6500), sec)),
            sec * 0.3,
            attack: 0.03,
          ),
          -16,
        ),
        db(bubbles(sec, 18, k.r, lo: k.f(500), hi: k.f(2200), size: 0.6), -8),
      ]);
    },
    [Fit('effect', 'vape_poison'), Fit('effect', 'poison_hit')],
    level: 0,
  ),
  // --- Healing and support -----------------------------------------------------
  Sfx(
    'magic_heal',
    'Healing: soft bells stepping up through a warm breath of air, '
        'ending in sparkle.',
    mono(
      (k) => fx(
        mix([
          for (final (i, n) in k.by(const [
            [0, 4, 7, 12],
            [2, 5, 9, 14],
          ]).indexed)
            at(
              i * k.d(0.085),
              fmBell(k.f(note(n)), t60: k.d(0.7), ratio: 2, index: 1.3),
            ),
          db(
            swell(
              bp(pink(k.d(0.7), k.r), slide(k.f(700), k.f(3000), 0.7), q: 0.8),
              peakAt: 0.6,
            ),
            -10,
          ),
          at(0.2, db(sparkle(k.d(0.7), k.r, count: 18), -10)),
        ]),
        [chorusSpec(mix: 0.3), reverbSpec(size: 0.45, mix: 0.2)],
        tail: 0.5,
      ),
    ),
    variations: 2,
    fits: [
      Fit('move', 'heal'),
      Fit('effect', 'heal_sparkles'),
      Fit('effect', 'vape_heal'),
      Fit('effect', 'vape_heal_cast'),
      Fit('move', 'vapeHeal'),
    ],
  ),
  Sfx(
    'magic_heal_big',
    'A great healing (the whole party, a full cure): voices and bells '
        'rising into a held bright chord.',
    mono(
      (k) => fx(
        mix([
          swell(choir(k, k.d(1.0), const [0, 7]), peakAt: 0.6, sharp: 1.4),
          for (final (i, n) in const [0, 4, 7, 12, 16, 19].indexed)
            at(
              i * k.d(0.07),
              fmBell(k.f(note(n)), t60: k.d(1.0), ratio: 2, index: 1.4),
            ),
          at(
            k.d(0.42),
            mix([
              for (final n in const [12, 16, 19, 24])
                db(glass(k.f(note(n)), k.r, t60: k.d(1.3)), -4),
            ]),
          ),
          at(0.3, db(sparkle(k.d(1.2), k.r, count: 34), -10)),
        ]),
        [chorusSpec(mix: 0.3), reverbSpec(size: 0.55, mix: 0.22)],
        tail: 0.7,
      ),
    ),
    variations: 1,
    level: 2,
    maxSeconds: 3.2,
    fits: [
      Fit('move', 'heal'),
      Fit('effect', 'elixir_burst'),
      Fit('effect', 'heal_sparkles'),
    ],
  ),
  Sfx(
    'magic_barrier',
    'A barrier going up: a glassy sweep that closes into a humming '
        'shell.',
    mono(
      (k) => room(
        mix([
          swell(
            bp(pink(0.3, k.r), slide(k.f(400), k.f(5000), 0.3), q: 4),
            peakAt: 0.85,
          ),
          at(
            0.26,
            mix([
              fmBell(
                k.f(note(k.by(const [-5, -3]))),
                t60: k.d(0.9),
                ratio: 1.5,
                index: 2.5,
              ),
              db(
                tremolo(
                  ring(k.d(0.9), [
                    Mode(k.f(note(k.by(const [7, 9]))), k.d(0.9), 1),
                    Mode(k.f(note(k.by(const [14, 16]))), k.d(0.7), 0.6),
                  ], k.r),
                  11,
                  0.6,
                ),
                -4,
              ),
              db(tick(k.r, hz: 5000, ms: 1.5), -6),
            ]),
          ),
        ]),
        size: 0.4,
        mix: 0.15,
        tail: 0.4,
      ),
    ),
    variations: 2,
    fits: [
      Fit('effect', 'vape_barrier'),
      Fit('effect', 'vape_barrier_cast'),
      Fit('move', 'defendMagic'),
      Fit('effect', 'guard_up'),
    ],
  ),
  Sfx(
    'magic_revive',
    'Brought back to life: a long swell of light rising, a heartbeat '
        'under it, and a chord opening at the top.',
    mono(
      (k) => fx(
        mix([
          swell(choir(k, k.d(1.1), const [-5, 2]), peakAt: 0.8, sharp: 1.8),
          db(
            whoosh(
              k.d(1.1),
              k.r,
              from: 400,
              to: 8000,
              peakAt: 0.92,
              sharp: 2.5,
            ),
            -8,
          ),
          db(thump(k.f(75), t60: 0.15), -4),
          at(0.28, db(thump(k.f(75), t60: 0.15), -6)),
          at(
            k.d(1.05),
            mix([
              for (final (i, n) in const [7, 11, 14, 19].indexed)
                db(
                  glass(k.f(note(n)), k.r, t60: k.d(1.3), bright: 0.8),
                  -2.0 * i,
                ),
              db(fmBell(k.f(note(-5)), t60: k.d(1.0), index: 2), -6),
              db(sparkle(k.d(1.0), k.r, count: 30), -10),
            ]),
          ),
        ]),
        [reverbSpec(size: 0.55, mix: 0.2)],
        tail: 0.7,
      ),
    ),
    variations: 1,
    level: 2,
    maxSeconds: 3.6,
    fits: [
      Fit('move', 'revive'),
      Fit('effect', 'revive_beam'),
      Fit('effect', 'phoenix_down_rise'),
      Fit('effect', 'vape_revive'),
    ],
  ),
  Sfx(
    'magic_buff',
    'Made stronger: three quick steps up, bright and tight.',
    mono(
      (k) => room(
        mix([
          for (final (i, n) in k.by(const [
            [0, 5, 12],
            [2, 7, 14],
          ]).indexed)
            at(
              i * 0.07,
              mix([
                pluck(k.f(note(n)), t60: 0.25, open: 12),
                db(glass(k.f(note(n + 12)), k.r, t60: 0.3), -6),
              ]),
            ),
          db(whoosh(0.25, k.r, from: 800, to: 6000, peakAt: 0.8), -10),
          at(0.16, db(sparkle(0.35, k.r, count: 10), -12)),
        ]),
        size: 0.3,
        mix: 0.12,
        tail: 0.3,
      ),
    ),
    variations: 2,
    fits: [Fit('effect', 'buff_up'), Fit('move', 'castMagic')],
  ),
  Sfx(
    'magic_debuff',
    'Made weaker: three steps down, sagging out of tune.',
    mono(
      (k) => room(
        lp(
          mix([
            for (final (i, n) in k.by(const [
              [7, 1, -6],
              [5, -1, -8],
            ]).indexed)
              at(
                i * 0.08,
                decay(
                  osc(
                    0.3,
                    glide(k.f(note(n)) * 1.03, k.f(note(n)) * 0.94, 0.12),
                    wave: Wave.saw,
                  ),
                  0.07,
                ),
              ),
            db(whoosh(0.3, k.r, from: 3000, to: 400, peakAt: 0.3), -8),
          ]),
          slide(5000, 900, 0.4),
          q: 1.5,
        ),
        size: 0.3,
        mix: 0.12,
        tail: 0.3,
      ),
    ),
    variations: 2,
    fits: [Fit('effect', 'debuff_down'), Fit('move', 'castMagic')],
  ),
  Sfx(
    'magic_cure',
    'A status washed away: one clean ping and a rinse of sparkle.',
    mono(
      (k) => room(
        mix([
          glass(
            k.f(note(k.by(const [19, 21]))),
            k.r,
            t60: k.d(0.7),
            bright: 0.6,
          ),
          db(
            decay(
              hp(white(0.4, k.r), slide(k.f(8000), k.f(3000), 0.4)),
              0.12,
              attack: 0.02,
            ),
            -10,
          ),
          db(sparkle(k.d(0.5), k.r, count: 14), -10),
        ]),
        size: 0.35,
        mix: 0.15,
        tail: 0.4,
      ),
    ),
    variations: 2,
    fits: [
      Fit('move', 'useItem'),
      Fit('effect', 'elixir_burst'),
      Fit('effect', 'heal_sparkles'),
    ],
  ),
  // --- Status effects ----------------------------------------------------------
  Sfx(
    'magic_status_poison',
    'Poison taking its bite each turn: a few thick bubbles popping.',
    mono(
      (k) => mix([
        bubbles(
          k.d(0.35),
          k.by(const [5, 7, 4]),
          k.r,
          lo: k.f(180),
          hi: k.f(600),
          size: 1.4,
        ),
        db(decay(hp(pink(0.2, k.r), 3000), 0.05, attack: 0.02), -12),
      ]),
    ),
    variations: 3,
    level: -3,
    fits: [Fit('effect', 'poison_bubbles'), Fit('move', 'poisoned')],
  ),
  Sfx(
    'magic_status_sleep',
    'Falling asleep: two soft notes sinking, like a slow breath out.',
    mono(
      (k) => room(
        mix([
          decay(
            osc(
              0.5,
              glide(
                k.f(note(k.by(const [7, 5]))),
                k.f(note(k.by(const [5, 3]))),
                0.2,
              ),
              wave: Wave.tri,
            ),
            0.14,
            attack: 0.03,
          ),
          at(
            0.3,
            decay(
              osc(
                0.6,
                glide(
                  k.f(note(k.by(const [2, 0]))),
                  k.f(note(k.by(const [0, -2]))),
                  0.25,
                ),
                wave: Wave.tri,
              ),
              0.17,
              attack: 0.03,
            ),
          ),
          db(swell(lp(pink(0.8, k.r), 1200), peakAt: 0.6), -14),
        ]),
        size: 0.35,
        mix: 0.15,
        tail: 0.3,
      ),
    ),
    variations: 2,
    level: -3,
    fits: [
      Fit('effect', 'sleep_zzz'),
      Fit('effect', 'sleep_hit'),
      Fit('move', 'dozing'),
    ],
  ),
  Sfx(
    'magic_status_stun',
    'Stunned: a knock on the head and a dizzy warble going round.',
    mono((k) {
      final sec = k.d(0.7);
      return mix([
        db(thump(k.f(160), t60: 0.06), -3),
        tick(k.r, hz: 2500, ms: 2),
        at(
          0.04,
          decay(
            fm(
              sec,
              (t) =>
                  k.f(k.by(const [1250.0, 1050.0])) *
                  (1 + 0.12 * math.sin(2 * math.pi * 7 * t)),
              ratio: 2,
              index: 1.2,
            ),
            sec * 0.3,
            attack: 0.02,
          ),
        ),
      ]);
    }),
    variations: 2,
    level: -2,
    fits: [
      Fit('effect', 'stun_stars'),
      Fit('effect', 'stun_hit'),
      Fit('move', 'stunned'),
    ],
  ),
  Sfx(
    'magic_status_confuse',
    'Confused: a tone wandering up and down in a spiral, unsure '
        'where to settle.',
    mono((k) {
      final sec = k.d(0.8);
      final rate = k.by(const [5.0, 8.0]);
      return fx(
        swell(
          osc(
            sec,
            (t) =>
                k.f(k.by(const [700.0, 980.0])) *
                math.pow(
                  2,
                  0.5 * math.sin(2 * math.pi * rate * t * (1 + t)) +
                      0.3 * t / sec,
                ),
            wave: Wave.tri,
          ),
          peakAt: 0.3,
          sharp: 1.2,
        ),
        [echoSpec(ms: 110, feedback: 0.35, mix: 0.3)],
        tail: 0.3,
      );
    }),
    variations: 2,
    level: -3,
    fits: [
      Fit('effect', 'confuse_swirl'),
      Fit('effect', 'confuse_hit'),
      Fit('move', 'confused'),
    ],
  ),
  Sfx(
    'magic_status_burn',
    'Burning each turn: a short lick of flame and embers snapping.',
    mono((k) {
      final sec = k.d(k.by(const [0.4, 0.5, 0.35]));
      return mix([
        swell(
          flutter(
            lp(pink(sec, k.r), k.f(k.by(const [2200.0, 1800.0, 2600.0]))),
            k.r,
            hz: 40,
          ),
          peakAt: 0.25,
          sharp: 1.5,
        ),
        db(crackle(sec, 14, k.r, lo: 1500, hi: 7000), -5),
      ]);
    }),
    variations: 3,
    level: -3,
    fits: [Fit('effect', 'burn_embers'), Fit('effect', 'burn_hit')],
  ),
  Sfx(
    'magic_status_freeze',
    'Frozen solid: ice creeping over with small cracks, and a last '
        'hard ping as it locks.',
    mono((k) {
      final sec = k.d(0.5);
      return mix([
        crackle(
          sec,
          k.by(const [22, 28]),
          k.r,
          lo: 3500,
          hi: 11000,
          density: (t) => 0.3 + 0.7 * t / sec,
        ),
        db(swell(hp(white(sec, k.r), 6000), peakAt: 0.9), -12),
        at(
          sec,
          mix([
            glass(k.f(k.by(const [3100.0, 3600.0])), k.r, t60: 0.5, bright: 1),
            db(burst(k.r, 0.02, lo: 2000, hi: 12000, tau: 0.004), -4),
          ]),
        ),
      ]);
    }),
    variations: 2,
    level: -1,
    fits: [Fit('effect', 'freeze_frost'), Fit('effect', 'freeze_hit')],
  ),
  Sfx(
    'magic_status_stone',
    'Turned to stone: grinding rock slowing to a stop, and a dull '
        'final knock.',
    mono((k) {
      final sec = k.d(0.7);
      return lean(
        mix([
          shape(
            bp(brown(sec, k.r), slide(k.f(900), k.f(250), sec), q: 1.2),
            (t) => 1 - 0.6 * t / sec,
          ),
          scatter(
            sec,
            k.by(const [16, 20]),
            k.r,
            (r, t) => gain(
              tick(r, hz: r.range(700, 2600), ms: r.range(2, 5)),
              r.range(0.3, 1),
            ),
            density: (t) => 1 - 0.8 * t / sec,
          ),
          at(
            sec,
            mix([
              thump(k.f(90), t60: 0.12),
              db(burst(k.r, 0.04, lo: 500, hi: 3500, tau: 0.01), -3),
            ]),
          ),
        ]),
        -6,
      );
    }),
    variations: 2,
    fits: [Fit('move', 'petrified')],
  ),
  Sfx(
    'magic_status_berserk',
    'Going berserk: a growl of rage winding up fast.',
    mono((k) {
      final sec = k.d(0.6);
      return crunch(
        drive(
          swell(
            mix([
              formants(
                voiceSource(
                  sec,
                  slide(k.f(k.by(const [75.0, 62.0])), k.f(150), sec),
                  k.r,
                  jitter: 0.08,
                  breath: 0.2,
                  rough: 0.6,
                ),
                [
                  (550.0 * k.sizeF, 3.0, 1.0),
                  (1100.0 * k.sizeF, 4.0, 0.7),
                  (2500.0 * k.sizeF, 4.0, 0.4),
                ],
              ),
              db(osc(sec, slide(k.f(75), k.f(150), sec), wave: Wave.saw), -10),
            ]),
            peakAt: 0.85,
            sharp: 1.5,
          ),
          2,
        ),
        0.5,
      );
    }),
    variations: 2,
    tags: {'voice': true},
    fits: [Fit('move', 'berserk')],
  ),
  // --- Smoke (vape magic) --------------------------------------------------------
  Sfx(
    'magic_smoke_draw',
    'Drawing on a vape wand: air pulled through with the coil '
        'sizzling.',
    mono((k) {
      final sec = k.d(k.by(const [0.9, 1.1]));
      return mix([
        db(
          env(bp(pink(sec, k.r), slide(k.f(1200), k.f(2600), sec), q: 1.2), [
            0,
            0,
            0.12,
            1,
            sec - 0.08,
            0.9,
            sec,
            0,
          ]),
          14,
        ),
        db(
          env(crackle(sec, (sec * 60).round(), k.r, lo: 2500, hi: 9000), [
            0,
            0,
            0.15,
            1,
            sec - 0.05,
            1,
            sec,
            0,
          ]),
          -8,
        ),
        db(
          env(hp(white(sec, k.r), 5000), [
            0,
            0,
            0.2,
            1,
            sec - 0.05,
            0.8,
            sec,
            0,
          ]),
          -14,
        ),
      ]);
    }),
    variations: 2,
    level: -5,
    fits: [
      Fit('move', 'vapeCast'),
      Fit('move', 'vapeCastBig'),
      Fit('effect', 'vape_french_inhale'),
    ],
  ),
  Sfx(
    'magic_smoke_jet',
    'Smoke blown out in a stream: a long breath, falling away.',
    mono((k) {
      final sec = k.d(k.by(const [0.75, 0.9, 0.65]));
      return env(
        mix([
          bp(
            pink(sec, k.r),
            slide(k.f(k.by(const [2400.0, 2000.0, 2800.0])), k.f(700), sec),
            q: 0.8,
          ),
          db(hp(white(sec, k.r), 4000), -26),
        ]),
        [0, 0, 0.05, 1, sec * 0.5, 0.6, sec, 0],
      );
    }),
    variations: 3,
    level: -4,
    fits: [
      Fit('effect', 'smoke_jet'),
      Fit('effect', 'smoke_trick'),
      Fit('effect', 'smoke_rings'),
      Fit('move', 'vapeCast'),
    ],
  ),
  Sfx(
    'magic_smoke_puff',
    'A puff of smoke: one soft short breath.',
    mono(
      (k) => decay(
        bp(
          pink(0.3, k.r),
          glide(k.f(k.by(const [1800.0, 1400.0, 2200.0])), k.f(500), 0.08),
          q: 0.7,
        ),
        k.d(k.by(const [0.06, 0.08, 0.05])),
        attack: 0.012,
      ),
    ),
    variations: 3,
    level: -6,
    fits: [
      Fit('effect', 'smoke_puff'),
      Fit('effect', 'smoke_burst_hand'),
      Fit('effect', 'smoke_wisps'),
      Fit('move', 'vapePuffLean'),
    ],
  ),
  Sfx(
    'magic_smoke_cloud',
    'A huge cloud blown up and round (the big spell): a deep long '
        'breath that billows and hangs.',
    mono((k) {
      final sec = k.d(1.5);
      return room(
        mix([
          env(
            flutter(
              bp(pink(sec, k.r), slide(k.f(1700), k.f(450), sec), q: 0.6),
              k.r,
              hz: 6,
              depth: 0.4,
            ),
            [0, 0, 0.1, 1, sec * 0.4, 0.7, sec, 0],
          ),
          db(
            env(lp(brown(sec, k.r), k.f(k.by(const [500.0, 400.0]))), [
              0,
              0,
              0.3,
              1,
              sec,
              0,
            ]),
            -22,
          ),
        ]),
        size: 0.5,
        mix: 0.18,
        tail: 0.5,
      );
    }),
    variations: 2,
    level: -2,
    maxSeconds: 3,
    fits: [
      Fit('effect', 'smoke_cloud_big'),
      Fit('effect', 'smoke_haze'),
      Fit('move', 'vapeCastBig'),
    ],
  ),
  // --- Summons, teleports, energy ------------------------------------------------
  Sfx(
    'magic_summon_gather',
    'A summoning gathering: smoke and air swirling in to one spot, '
        'faster and tighter.',
    mono((k) {
      final sec = k.d(1.2);
      return room(
        mix([
          shape(
            bp(pink(sec, k.r), slide(k.f(400), k.f(2600), sec), q: 2),
            (t) =>
                (t / sec) *
                (0.6 + 0.4 * math.sin(2 * math.pi * (2 + 6 * t / sec) * t)),
          ),
          db(
            swell(
              pad(
                k,
                sec,
                k.by(const [
                  [-17, -10],
                  [-19, -12],
                ]),
                cutoff: slide(500, 3000, sec),
              ),
              peakAt: 0.9,
            ),
            -8,
          ),
          db(sparkle(sec, k.r, count: 20, fade: -1), -14),
        ]),
        size: 0.5,
        mix: 0.18,
        tail: 0.3,
      );
    }),
    variations: 2,
    maxSeconds: 3,
    fits: [
      Fit('effect', 'summon_gather'),
      Fit('effect', 'summon_swirl'),
      Fit('effect', 'summon_fog'),
      Fit('move', 'summon'),
      Fit('move', 'vapeSummon'),
    ],
  ),
  Sfx(
    'magic_summon_appear',
    'The summoned thing arrives: a deep slam, a rush of air out from '
        'it, and a dark shimmer.',
    mono(
      (k) => lean(
        room(
          mix([
            thump(k.f(k.by(const [55.0, 48.0])), t60: k.d(0.4), drop: 3),
            burst(k.r, 0.1, lo: k.f(400), hi: k.f(7000), tau: 0.025),
            db(
              whoosh(0.5, k.r, from: k.f(3000), to: k.f(400), peakAt: 0.1),
              -4,
            ),
            db(
              ring(k.d(1.0), [
                for (final m in const [1.0, 1.5, 2.02, 2.7, 3.4])
                  Mode(
                    k.f(k.by(const [196.0, 174.0])) * m,
                    k.d(0.9) / m,
                    1 / m,
                  ),
              ], k.r),
              -6,
            ),
            at(
              0.05,
              db(
                sparkle(0.6, k.r, count: 16, lo: k.f(2000), hi: k.f(7000)),
                -12,
              ),
            ),
          ]),
          size: 0.55,
          mix: 0.18,
          tail: 0.5,
        ),
        -7,
      ),
    ),
    variations: 2,
    level: 3,
    fits: [
      Fit('effect', 'summon_materialise'),
      Fit('effect', 'summon_rise'),
      Fit('effect', 'summon_portal'),
      Fit('move', 'summon'),
    ],
  ),
  Sfx(
    'magic_teleport_out',
    'Vanishing: a tone zipping up out of hearing with sparkle left '
        'behind.',
    mono(
      (k) => room(
        mix([
          decay(
            osc(
              0.3,
              slide(k.f(k.by(const [300.0, 380.0])), k.f(9000), k.d(0.22)),
              wave: Wave.tri,
            ),
            0.12,
            attack: 0.01,
          ),
          db(whoosh(0.25, k.r, from: 600, to: 9000, peakAt: 0.8), -6),
          at(0.18, db(sparkle(0.4, k.r, count: 12), -10)),
        ]),
        size: 0.35,
        mix: 0.15,
        tail: 0.3,
      ),
    ),
    variations: 2,
    level: -1,
    fits: [Fit('effect', 'teleport_out')],
  ),
  Sfx(
    'magic_teleport_in',
    'Appearing: the tone dropping in from above and a soft thump as '
        'feet meet the ground.',
    mono(
      (k) => room(
        mix([
          swell(
            osc(
              k.d(0.25),
              slide(k.f(8000), k.f(k.by(const [320.0, 400.0])), k.d(0.22)),
              wave: Wave.tri,
            ),
            peakAt: 0.7,
          ),
          db(
            whoosh(k.d(0.25), k.r, from: k.f(8000), to: k.f(500), peakAt: 0.6),
            -6,
          ),
          at(
            k.d(0.23),
            mix([
              db(thump(k.f(130), t60: 0.1), -2),
              db(sparkle(0.3, k.r, count: 8), -12),
            ]),
          ),
        ]),
        size: 0.35,
        mix: 0.15,
        tail: 0.3,
      ),
    ),
    variations: 2,
    level: -1,
    fits: [Fit('effect', 'teleport_in')],
  ),
  Sfx(
    'magic_energy_charge',
    'An energy attack charging: a whine climbing and tightening '
        'until it is ready to burst.',
    mono((k) {
      final sec = k.d(k.by(const [1.0, 1.3]));
      return crunch(
        mix([
          shape(
            fm(
              sec,
              slide(k.f(140), k.f(900), sec),
              ratio: 2.01,
              index: line(1, 5, sec),
            ),
            (t) => math.pow(t / sec, 1.5).toDouble(),
          ),
          db(
            shape(
              bp(white(sec, k.r), slide(k.f(800), k.f(7000), sec), q: 5),
              (t) => t / sec,
            ),
            -6,
          ),
          db(
            crackle(sec, 30, k.r, lo: 3000, hi: 10000, density: (t) => t / sec),
            -9,
          ),
        ]),
        0.4,
      );
    }),
    variations: 2,
    maxSeconds: 3,
    fits: [Fit('move', 'castChant'), Fit('effect', 'energy_pillar')],
  ),
  Sfx(
    'magic_energy_blast',
    'An energy attack let go: a roar of power tearing forward and '
        'falling away.',
    mono((k) {
      final sec = k.d(k.by(const [0.9, 1.1]));
      return lean(
        crunch(
          drive(
            mix([
              burst(k.r, 0.04, lo: 800, hi: 12000, tau: 0.008),
              decay(
                fm(
                  sec,
                  glide(k.f(700), k.f(110), 0.25),
                  ratio: 1.5,
                  index: glide(7, 2, 0.3),
                ),
                sec * 0.3,
              ),
              decay(
                flutter(
                  bp(white(sec, k.r), glide(k.f(5000), k.f(900), 0.3), q: 0.7),
                  k.r,
                  hz: 60,
                  depth: 0.5,
                ),
                sec * 0.28,
              ),
              db(thump(k.f(60), t60: 0.3, drop: 3), 0),
            ]),
            1.2,
          ),
          0.4,
        ),
        -5,
      );
    }),
    variations: 2,
    level: 4,
    fits: [
      Fit('effect', 'spiral_beam'),
      Fit('effect', 'energy_pillar'),
      Fit('effect', 'energy_slash'),
      Fit('move', 'special'),
    ],
  ),
  Sfx(
    'magic_energy_beam_loop',
    'A beam held on its target (loop): a steady fierce roar with a '
        'buzz in its core.',
    mono((k) {
      const len = 1.5, xf = 0.2;
      final sec = len + xf;
      // Whole numbers of cycles in the loop, so the buzz joins itself.
      final hz = (k.f(120) * len).round() / len;
      return crunch(
        seamless(
          drive(
            mix([
              fm(sec, hz, ratio: 2, index: 4),
              db(osc(sec, hz * 2.5, wave: Wave.saw), -8),
              flutter(
                bp(white(sec, k.r), k.f(2600), q: 0.6),
                k.r,
                hz: 50,
                depth: 0.4,
              ),
            ]),
            1,
          ),
          xf,
        ),
        0.4,
      );
    }),
    variations: 1,
    loop: true,
    level: 2,
    fits: [Fit('effect', 'spiral_beam'), Fit('effect', 'fire_stream')],
  ),
  Sfx(
    'magic_limit_start',
    'A limit break begins: everything drawn in, then a great chord '
        'slams open over a deep hit.',
    mono(
      (k) => lean(
        room(
          mix([
            db(
              reverse(
                decay(pad(k, 0.5, const [-12, -5, 0], cutoff: 4000.0), 0.15),
              ),
              -3,
            ),
            whoosh(0.5, k.r, from: 300, to: 9000, peakAt: 0.95, sharp: 3),
            at(
              0.5,
              mix([
                thump(k.f(50), t60: k.d(0.45), drop: 3),
                burst(k.r, 0.06, lo: 1000, hi: 12000, tau: 0.012),
                decay(
                  pad(k, 1.2, const [
                    -12,
                    -5,
                    0,
                    7,
                    12,
                  ], cutoff: glide(9000, 1500, 0.4)),
                  k.d(0.35),
                ),
                for (final n in const [12, 19, 24])
                  db(glass(k.f(note(n)), k.r, t60: k.d(1.2), bright: 0.9), -6),
              ]),
            ),
          ]),
          size: 0.55,
          mix: 0.18,
          tail: 0.6,
        ),
        -5,
      ),
    ),
    variations: 1,
    level: 5,
    maxSeconds: 3,
    fits: [
      Fit('move', 'limitOverdrive'),
      Fit('move', 'limitSteelRush'),
      Fit('move', 'limitStarfall'),
      Fit('move', 'limitWildWings'),
    ],
  ),
];
