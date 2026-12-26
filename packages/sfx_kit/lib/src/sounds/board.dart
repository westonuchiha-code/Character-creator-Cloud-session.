// Skateboards and the other small rides. Hard little wheels on the
// ground make a rough roar that the hollow deck carries; the deck
// itself is a springy wooden plank that snaps when its tail hits the
// ground; the metal trucks ring when they grind.
import 'dart:math' as math;

import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show clack, lean, metalHit, woodHit;
import 'common.dart';
import 'magic.dart' show flutter;

const _xf = 0.4;

/// A loop made [_xf] longer than wanted and joined to itself.
Sig _joined(double len, Sig Function(double n) make) =>
    seamless(make(len + _xf), _xf);

/// Adds [g] into loop [x] at [t] seconds, running on round the end.
void _into(Sig x, Sig g, double t) {
  final p = samples(t);
  for (var i = 0; i < g.length; i++) {
    x[(p + i) % x.length] += g[i];
  }
}

/// Wheels rolling: [hz] where the roar sits (hard small wheels high,
/// big soft ones low), [rough] how broken the ground is.
Sig roll(
  Knobs k,
  double n, {
  double hz = 900,
  double rough = 0.5,
  double hiss = -20,
  double deck = -4,
}) => mix([
  flutter(bp(pink(n, k.r), k.f(hz), q: 0.7), k.r, hz: 45, depth: rough),
  db(
    flutter(
      bp(pink(n, k.r), k.f(hz * 0.35), q: 1.5),
      k.r,
      hz: 20,
      depth: rough,
    ),
    deck,
  ),
  db(bp(white(n, k.r), k.f(hz * 5), q: 0.8), hiss),
]);

/// The two wheel pairs going over a crack, one after the other.
Sig crackPair(Knobs k, {double gap = 0.07}) => mix([
  for (final t in [0.0, gap])
    at(
      t,
      mix([
        clack(k, 1500, t60: 0.02),
        db(woodHit(k, hz: 260, ringSec: 0.04), -4),
      ]),
    ),
]);

/// The deck's tail snapped on the ground.
Sig pop(Knobs k, {double hz = 330}) => lean(
  mix([
    woodHit(k, hz: hz, ringSec: 0.11),
    db(decay(bp(pink(0.12, k.r), k.f(hz * 2.6), q: 2), 0.025), 6),
    burst(k.r, 0.02, lo: k.f(1500), hi: k.f(9000), tau: 0.004),
    db(thump(k.f(150), t60: 0.05, drop: 1.5), -4),
  ]),
  -6,
);

Sfx _b(
  String name,
  String about,
  Sig Function(Knobs k) f,
  List<Fit> fits, {
  int takes = 3,
  double level = 0,
  Map<String, Object> tags = const {},
  double? max,
}) => Sfx(
  'board_$name',
  about,
  mono(f),
  variations: takes,
  level: level,
  fits: fits,
  tags: tags,
  maxSeconds: max,
);

Sfx _bl(
  String name,
  String about,
  Sig Function(Knobs k) f,
  List<Fit> fits, {
  double level = 0,
  bool rhythm = false,
}) => Sfx(
  'board_${name}_loop',
  about,
  mono(f),
  variations: 1,
  loop: true,
  level: level,
  fits: fits,
  tags: {if (rhythm) 'rhythm': true},
);

final List<Sfx> boardSounds = [
  // --- Skateboard: rolling -----------------------------------------------------------
  _bl(
    'roll',
    'A skateboard rolling on smooth concrete (loop): the hard roar of the wheels and the bearings hissing.',
    (k) => _joined(k.d(2.4), (n) => roll(k, n, hz: 950, rough: 0.35)),
    [
      Fit('ride', 'skateboard'),
      Fit('move', 'rideCruise'),
      Fit('move', 'rideStand'),
    ],
  ),
  _bl(
    'roll_rough',
    'A skateboard on rough tarmac (loop): a loud gritty rattle.',
    (k) => _joined(
      k.d(2.4),
      (n) => mix([
        roll(k, n, hz: 700, rough: 0.8, hiss: -8, deck: 0),
        db(
          scatter(
            n,
            60,
            k.r,
            (r, t) => gain(
              tick(r, hz: k.f(r.range(1200, 4000)), ms: r.range(1, 3)),
              r.range(0.2, 1),
            ),
          ),
          -4,
        ),
      ]),
    ),
    [Fit('ride', 'skateboard'), Fit('move', 'rideCruise')],
    level: 2,
  ),
  _bl(
    'roll_pavement',
    'A skateboard along a pavement (loop): rolling, with the wheels clacking over each gap between the slabs.',
    (k) {
      final len = k.d(2.4);
      final x = _joined(len, (n) => roll(k, n, hz: 900, rough: 0.4));
      for (var i = 0; i < 3; i++) {
        _into(x, db(crackPair(k), -15), (i + 0.2) * len / 3);
      }
      return x;
    },
    [Fit('ride', 'skateboard'), Fit('move', 'rideCruise')],
    rhythm: true,
  ),
  _bl(
    'roll_wood',
    'A skateboard on a wooden ramp (loop): a hollow boomy roll.',
    (k) => _joined(
      k.d(2.4),
      (n) => mix([
        roll(k, n, hz: 600, rough: 0.4, hiss: -20, deck: 4),
        db(
          flutter(bp(pink(n, k.r), k.f(180), q: 3), k.r, hz: 12, depth: 0.5),
          4,
        ),
      ]),
    ),
    [Fit('ride', 'skateboard'), Fit('move', 'rideCruise')],
  ),
  _bl(
    'roll_soft',
    'A longboard cruising (loop): big soft wheels, a low smooth hum.',
    (k) => _joined(
      k.d(2.4),
      (n) => roll(k, n, hz: 420, rough: 0.25, hiss: -24, deck: 2),
    ),
    [Fit('ride', 'longboard'), Fit('move', 'rideCruise')],
    level: -2,
  ),
  // --- Skateboard: moves -------------------------------------------------------------
  _b(
    'push',
    'A push: the shoe scuffing the ground and the wheels picking up speed.',
    (k) => mix([
      env(
        bp(
          pink(k.d(0.22), k.r),
          k.f(k.by(const [1500.0, 1300.0, 1750.0])),
          q: 0.8,
        ),
        [0, 0, 0.03, 1, k.d(0.12), 0.6, k.d(0.22), 0],
      ),
      db(thump(k.f(120), t60: 0.05), -8),
      at(
        k.d(0.1),
        db(
          swell(
            bp(
              pink(k.d(0.45), k.r),
              slide(k.f(600), k.f(1000), k.d(0.45)),
              q: 0.7,
            ),
            peakAt: 0.35,
            sharp: 1.2,
          ),
          -5,
        ),
      ),
    ]),
    [
      Fit('move', 'ridePush'),
      Fit('ride', 'skateboard'),
      Fit('ride', 'longboard'),
    ],
    level: -2,
  ),
  _b(
    'ollie',
    'An ollie: the tail cracking off the ground.',
    (k) => pop(k, hz: k.by(const [330.0, 300.0, 365.0, 345.0])),
    [Fit('move', 'rideOllie'), Fit('ride', 'skateboard')],
    takes: 4,
    level: 2,
  ),
  _b(
    'land',
    'Landing a trick: all four wheels hitting at once and the deck taking the weight.',
    (k) => lean(
      mix([
        clack(k, k.by(const [1300.0, 1150.0, 1450.0]), t60: 0.025),
        woodHit(k, hz: k.by(const [210.0, 190.0, 235.0]), ringSec: 0.08),
        thump(k.f(95), t60: 0.1, drop: 1.6),
        at(
          0.02,
          db(
            decay(bp(pink(0.25, k.r), k.f(900), q: 0.7), 0.07, attack: 0.01),
            4,
          ),
        ),
      ]),
      -7,
    ),
    [Fit('move', 'rideOllie'), Fit('ride', 'skateboard')],
    level: 3,
  ),
  _b(
    'flip',
    'A flip trick: the pop, the board spinning in the air and the feet catching it.',
    (k) => mix([
      pop(k),
      for (var i = 0; i < k.by(const [3, 4, 3]); i++)
        at(
          k.d(0.08 + i * k.by(const [0.07, 0.055, 0.08])),
          db(
            decay(
              bp(pink(0.07, k.r), k.f(1800 + 300.0 * i), q: 1.2),
              0.018,
              attack: 0.012,
            ),
            6,
          ),
        ),
      at(
        k.d(k.by(const [0.32, 0.33, 0.36])),
        db(
          mix([
            woodHit(k, hz: 240, ringSec: 0.04),
            decay(lp(pink(0.05, k.r), k.f(1800)), 0.012),
          ]),
          -3,
        ),
      ),
    ]),
    [Fit('move', 'rideOllie'), Fit('ride', 'skateboard')],
  ),
  _b(
    'grind_on',
    'Trucks landing on a rail: metal clanking onto metal.',
    (k) => mix([
      metalHit(
        k,
        lo: k.by(const [700.0, 620.0, 800.0]),
        hi: 6500,
        t60: 0.3,
        count: 12,
      ),
      db(woodHit(k, hz: 220, ringSec: 0.05), -4),
      db(thump(k.f(110), t60: 0.05), -6),
    ]),
    [Fit('ride', 'skateboard')],
    level: 2,
  ),
  _bl(
    'grind',
    'Grinding a metal rail (loop): the trucks scraping along it, ringing.',
    (k) => _joined(
      k.d(1.8),
      (n) => mix([
        flutter(bp(white(n, k.r), k.f(3400), q: 2.5), k.r, hz: 60, depth: 0.6),
        db(
          flutter(bp(white(n, k.r), k.f(1450), q: 6), k.r, hz: 35, depth: 0.5),
          2,
        ),
        db(
          flutter(bp(pink(n, k.r), k.f(6200), q: 3), k.r, hz: 80, depth: 0.6),
          -4,
        ),
      ]),
    ),
    [Fit('ride', 'skateboard')],
    level: 1,
  ),
  _bl(
    'slide',
    'Sliding the deck along a ledge or rail (loop): waxed wood rubbing on stone.',
    (k) => _joined(
      k.d(1.8),
      (n) => mix([
        flutter(bp(pink(n, k.r), k.f(1300), q: 0.9), k.r, hz: 40, depth: 0.5),
        db(
          flutter(bp(pink(n, k.r), k.f(320), q: 2.5), k.r, hz: 18, depth: 0.5),
          0,
        ),
      ]),
    ),
    [Fit('ride', 'skateboard'), Fit('ride', 'snowboard')],
  ),
  _b(
    'powerslide',
    'A powerslide: the wheels skidding sideways with a rubbery screech.',
    (k) {
      final sec = k.d(k.by(const [0.5, 0.65, 0.4]));
      final hz = k.by(const [1900.0, 1650.0, 2200.0]);
      return swell(
        mix([
          flutter(
            bp(white(sec, k.r), slide(k.f(hz), k.f(hz * 0.7), sec), q: 5),
            k.r,
            hz: 70,
            depth: 0.5,
          ),
          db(bp(pink(sec, k.r), k.f(700), q: 0.7), 4),
        ]),
        peakAt: 0.2,
        sharp: 1.2,
      );
    },
    [Fit('ride', 'skateboard'), Fit('ride', 'longboard')],
    level: 1,
  ),
  _b(
    'bail',
    'Falling off: the board shooting away, flipping and clattering to a stop.',
    (k) {
      final hits = k.by(const [
        [0.0, 0.16, 0.29, 0.38, 0.44],
        [0.0, 0.2, 0.34, 0.43],
        [0.0, 0.13, 0.25, 0.34, 0.41, 0.46],
      ]);
      return lean(
        mix([
          for (final (i, t) in hits.indexed)
            at(
              k.d(t),
              db(
                mix([
                  woodHit(k, hz: 230 + 40.0 * (i % 3), ringSec: 0.06),
                  clack(k, 1300 + 200.0 * (i % 2), t60: 0.02),
                ]),
                -2.5 * i,
              ),
            ),
          at(
            k.d(hits.last),
            db(decay(roll(k, 0.5, hz: 800), 0.15, attack: 0.02), -6),
          ),
        ]),
        -5,
      );
    },
    [Fit('ride', 'skateboard'), Fit('ride', 'longboard')],
    level: 2,
  ),
  _b(
    'set_down',
    'Putting the board down: four wheels clacking onto the ground.',
    (k) => mix([
      clack(k, k.by(const [1400.0, 1250.0, 1550.0]), t60: 0.02),
      at(k.d(k.by(const [0.035, 0.05, 0.025])), clack(k, 1500, t60: 0.02)),
      db(woodHit(k, hz: 250, ringSec: 0.04), -6),
    ]),
    [
      Fit('ride', 'rideOn'),
      Fit('ride', 'skateboard'),
      Fit('ride', 'longboard'),
    ],
    level: -2,
  ),
  _b(
    'pick_up',
    'Kicking the board up into the hand: the tail tapped, a spin and a slap on the palm.',
    (k) => mix([
      db(pop(k, hz: 300), -6),
      at(
        k.d(k.by(const [0.2, 0.24, 0.17])),
        mix([
          decay(lp(pink(0.05, k.r), k.f(2200)), 0.012),
          db(
            woodHit(k, hz: k.by(const [260.0, 240.0, 285.0]), ringSec: 0.04),
            -4,
          ),
        ]),
      ),
    ]),
    [Fit('ride', 'skateboard'), Fit('ride', 'longboard')],
    level: -1,
  ),
  // --- Snowboard ---------------------------------------------------------------------
  _bl(
    'snow',
    'A snowboard running on snow (loop): a steady soft hiss with the edge biting now and then.',
    (k) {
      final len = k.d(3);
      final edge = wander(k.r, 3, sec: len + 2);
      return _joined(
        len,
        (n) => mix([
          shape(
            bp(white(n, k.r), k.f(3200), q: 0.5),
            (t) => 0.6 + 0.4 * edge(t),
          ),
          db(lp(pink(n, k.r), k.f(700)), 2),
        ]),
      );
    },
    [
      Fit('ride', 'snowboard'),
      Fit('move', 'rideCruise'),
      Fit('ground', 'snow'),
    ],
  ),
  _b(
    'snow_turn',
    'A hard snowboard turn: the edge cutting in and throwing up a spray of snow.',
    (k) {
      final sec = k.d(k.by(const [0.7, 0.9, 0.55]));
      return swell(
        mix([
          bp(
            white(sec, k.r),
            slide(k.f(k.by(const [2200.0, 1900.0, 2600.0])), k.f(4800), sec),
            q: 0.6,
          ),
          db(lp(pink(sec, k.r), k.f(900)), 4),
        ]),
        peakAt: 0.3,
        sharp: 1.3,
      );
    },
    [Fit('ride', 'snowboard'), Fit('ground', 'snow')],
  ),
  _b(
    'snow_land',
    'A snowboard landing a jump: a soft heavy whump and snow flying.',
    (k) => lean(
      mix([
        thump(k.f(k.by(const [85.0, 75.0, 95.0])), t60: 0.14, drop: 1.6),
        decay(lp(pink(0.3, k.r), k.f(1400)), 0.05, attack: 0.004),
        at(
          0.03,
          db(
            decay(bp(white(0.4, k.r), k.f(3200), q: 0.7), 0.1, attack: 0.03),
            -20,
          ),
        ),
      ]),
      -8,
    ),
    [Fit('ride', 'snowboard'), Fit('ground', 'snow')],
    level: 2,
  ),
  // --- Scooter and bike --------------------------------------------------------------
  _bl(
    'scooter',
    'A kick scooter rolling (loop): small hard wheels buzzing and the frame rattling.',
    (k) => _joined(
      k.d(2.2),
      (n) => mix([
        roll(k, n, hz: 1150, rough: 0.5, hiss: -20, deck: -12),
        db(
          scatter(
            n,
            26,
            k.r,
            (r, t) => gain(
              clack(
                Knobs(r: r, pitch: k.pitch, size: k.size),
                r.range(1800, 2600),
                t60: 0.015,
              ),
              r.range(0.2, 0.8),
            ),
          ),
          -8,
        ),
      ]),
    ),
    [Fit('ride', 'scooter'), Fit('move', 'rideCruise')],
  ),
  _bl(
    'bike_coast',
    'A bike coasting (loop): the freewheel ticking and the tyres humming.',
    (k) {
      final len = k.d(2);
      final x = _joined(
        len,
        (n) => mix([
          db(bp(pink(n, k.r), k.f(500), q: 0.8), 2),
          db(bp(white(n, k.r), k.f(2600), q: 0.6), -18),
        ]),
      );
      const ticks = 36;
      for (var i = 0; i < ticks; i++) {
        _into(
          x,
          db(
            mix([
              tick(k.r, hz: k.f(k.r.jit(3600, 0.04)), ms: 1.5, q: 3),
              db(tick(k.r, hz: k.f(1500), ms: 2), -6),
            ]),
            -6,
          ),
          i * len / ticks,
        );
      }
      return x;
    },
    [Fit('ride', 'bike'), Fit('move', 'rideCruise')],
    level: -2,
  ),
  _bl(
    'bike_pedal',
    'A bike being pedalled (loop): the chain running over the teeth, pulsing with each push.',
    (k) {
      final len = k.d(2);
      return _joined(
        len,
        (n) => mix([
          shape(
            mix([
              tremolo(
                bp(white(n, k.r), k.f(2100), q: 2),
                46,
                0.8,
                wave: Wave.square,
              ),
              db(bp(pink(n, k.r), k.f(600), q: 1), 2),
            ]),
            (t) => 0.55 + 0.45 * math.sin(2 * math.pi * t / (len / 4)).abs(),
          ),
        ]),
      );
    },
    [Fit('ride', 'bike'), Fit('move', 'ridePush')],
    level: -2,
    rhythm: true,
  ),
  _b(
    'bike_bell',
    'A bike bell: two bright rings.',
    (k) {
      final f = k.f(k.by(const [2350.0, 2100.0, 2600.0]));
      Sig ding() => mix([
        ring(k.d(0.8), [
          Mode(f, k.d(0.7), 1),
          Mode(f * 2.71, k.d(0.4), 0.5),
          Mode(f * 1.006, k.d(0.7), 0.6),
          Mode(f * 4.9, k.d(0.2), 0.25),
        ], k.r),
        tick(k.r, hz: f * 2, ms: 1.5),
      ]);
      return mix([
        ding(),
        at(k.d(k.by(const [0.16, 0.2, 0.13])), ding()),
      ]);
    },
    [Fit('ride', 'bike')],
    level: -2,
  ),
  _b(
    'bike_brake',
    'Bike brakes: the pads squealing on the rim as it slows.',
    (k) {
      final sec = k.d(k.by(const [0.6, 0.8, 0.5]));
      final hz = k.by(const [2500.0, 2200.0, 2850.0]);
      final w = wander(k.r, 30, sec: sec + 1);
      return env(
        mix([
          osc(
            sec,
            (t) => k.f(hz) * (1 - 0.1 * t / sec) * (1 + 0.012 * (w(t) - 0.5)),
            wave: Wave.saw,
          ),
          db(bp(pink(sec, k.r), k.f(900), q: 0.8), -4),
        ]),
        [0, 0, 0.04, 1, sec * 0.7, 0.8, sec, 0],
      );
    },
    [Fit('ride', 'bike'), Fit('ride', 'scooter')],
    level: -3,
  ),
  _b(
    'wheel_spin',
    'A wheel spun by hand: the bearings whirring down to a stop.',
    (k) {
      final sec = k.d(k.by(const [1.0, 1.3, 0.8]));
      return decay(
        mix([
          bp(
            white(sec, k.r),
            slide(k.f(k.by(const [5200.0, 4600.0, 5800.0])), k.f(2000), sec),
            q: 2.5,
          ),
          db(
            tremolo(
              bp(pink(sec, k.r), k.f(1100), q: 1),
              slide(60, 14, sec),
              0.6,
            ),
            2,
          ),
        ]),
        sec * 0.3,
        attack: 0.02,
      );
    },
    [Fit('ride', 'skateboard'), Fit('ride', 'longboard'), Fit('ride', 'bike')],
    level: -4,
  ),
];
