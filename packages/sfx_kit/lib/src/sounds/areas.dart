// The background of the places the Room Creator makes: a harbour, a
// main road, an office, an arcade, snow falling. Built like the weather
// loops (place.dart): a bed for each ear and single sounds put round it,
// everything wrapping round the end so the join cannot be heard. Some of
// the single sounds come from our own synths: machines beep on old
// chips, a ship's horn is FM, a control room hums on a wavetable.
import 'dart:math' as math;

import '../analysis.dart' show peakOf;
import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show clack, lean, metalHit, woodHit;
import 'common.dart';
import 'creature.dart' show path, throat;
import 'designs.dart' show fmLine;
import 'lab.dart' show buzzTable, metalTable;
import 'magic.dart' show flutter;
import 'place.dart';
import 'ui_sets.dart' show chipLine;
import 'world.dart' show creak;

/// The knobs for one sound inside a loop: the loop's own pitch and
/// size, its own dice.
Knobs _own(Knobs k, Rng r) => Knobs(r: r, pitch: k.pitch, size: k.size);

/// Air and hum: what is there when nothing happens.
List<Sig> _air(
  Knobs k,
  double len, {
  double top = 600,
  double hum = 100,
  double humDb = -16,
}) => bed(
  k,
  len,
  // Well under whatever happens in the place.
  (r) => gain(
    mix([
      lp(pink(len + placeFade, r), k.f(top)),
      db(osc(len + placeFade, k.f(hum)), humDb),
      db(osc(len + placeFade, k.f(hum * 2)), humDb - 8),
      db(osc(len + placeFade, k.f(hum * 3)), humDb - 14),
    ]),
    0.3,
  ),
);

/// Heard through a wall: only the low part, in the building's echo.
List<Sig> _throughWall(List<Sig> x, double len, Knobs k, {double top = 420}) =>
    cavern(
      both(x, (s) => round(s, (y) => lp(y, k.f(top)))),
      len,
      size: 0.5,
      mix: 0.35,
      damp: 0.7,
    );

/// A gull: a few falling cries.
Sig _gull(Rng r, Knobs k) {
  final cries = 2 + r.i(4);
  final f = k.f(r.range(950, 1350));
  var t = 0.0;
  final out = <Sig>[];
  for (var i = 0; i < cries; i++) {
    final d = r.range(0.16, 0.34);
    out.add(
      at(
        t,
        env(
          bp(
            osc(d, (x) => f * (1.35 - 0.5 * x / d), wave: Wave.saw),
            f * 2,
            q: 1.4,
          ),
          [0, 0, d * 0.2, 1, d * 0.7, 0.7, d, 0],
        ),
      ),
    );
    t += d + r.range(0.04, 0.12);
  }
  return gain(mix(out), r.range(0.25, 0.8));
}

/// Water slapping at a wall or a hull.
Sig _slap(Rng r, Knobs k) {
  final d = r.range(0.25, 0.6);
  return gain(
    mix([
      swell(
        lp(pink(d, r), slide(k.f(1500), k.f(400), d)),
        peakAt: 0.2,
        sharp: 1.5,
      ),
      for (var i = 0; i < 3; i++)
        at(r.u() * d * 0.7, db(plink(r, k, lo: 350, hi: 1100), -9)),
    ]),
    r.range(0.3, 1),
  );
}

/// One sound from an arcade cabinet across the hall: a zap, a coin or
/// two notes, never a tune.
Sig _cabinet(Rng r, Knobs k) {
  final own = _own(k, r);
  final n = r.i(22) - 4.0;
  final x = switch (r.i(5)) {
    0 => chipLine(own, 'gb', 'wave', [(n, 0, 0.18)], bend: -14, to: 0.1),
    1 => chipLine(own, 'nes', 'triangle', [
      (n + 7, 0, 0.06),
      (n + 14, 0.06, 0.12),
    ]),
    2 => chipLine(own, 'sid', 'sync', [(n, 0, 0.2)], bend: 12, to: 0),
    3 => chipLine(own, 'gb', 'noise', [(n, 0, 0.16)], to: 0),
    _ => chipLine(own, 'nes', 'triangle', [(n, 0, 0.1)], bend: -9, to: 0),
  };
  return gain(x, r.range(0.12, 0.6) / math.max(0.05, peakOf(x)));
}

/// Keys being typed a few desks away.
Sig _typing(Rng r, Knobs k) {
  final n = 5 + r.i(12);
  var t = 0.0;
  final out = <Sig>[];
  for (var i = 0; i < n; i++) {
    out.add(
      at(
        t,
        gain(tick(r, hz: k.f(r.range(1600, 3600)), ms: 2), r.range(0.3, 1)),
      ),
    );
    t += r.range(0.07, 0.2);
  }
  return gain(mix(out), r.range(0.3, 0.9));
}

/// A step, a chair or a door somewhere else in the building.
Sig _thud(Rng r, Knobs k) => gain(
  mix([
    thump(k.f(r.range(65, 120)), t60: r.range(0.1, 0.25)),
    db(burst(r, 0.05, lo: k.f(150), hi: k.f(900), tau: 0.012), -8),
  ]),
  r.range(0.3, 1),
);

/// Someone calling out over a crowd outdoors: a whoop or a laugh, no
/// words.
Sig _whoop(Rng r, Knobs k) {
  final d = r.range(0.25, 0.7), hz = r.range(260, 520);
  return gain(
    env(
      throat(
        _own(k, r),
        d,
        path([0, hz, d * 0.4, hz * r.range(1.2, 1.7), d, hz * 0.9]),
        [(700.0, 4.0, 1.0), (1300.0, 5.0, 0.7), (2900.0, 5.0, 0.3)],
        breath: 0.15,
      ),
      [0, 0, 0.05, 1, d * 0.7, 0.7, d, 0],
    ),
    r.range(0.15, 0.6),
  );
}

/// A racing car going round far off: its engine rising, passing and
/// dropping in pitch as it goes away.
Sig _raceCar(Rng r, Knobs k) {
  final d = r.range(2.2, 3.4), hz = k.f(r.range(95, 150));
  double f(double t) => hz * (1.12 - 0.24 / (1 + math.exp(-(t - d / 2) * 7)));
  return gain(
    swell(
      mix([
        lp(
          mix([
            osc(d, f, wave: Wave.saw),
            db(osc(d, (t) => f(t) * 1.5, wave: Wave.saw), -5),
          ]),
          slide(k.f(500), k.f(2800), d * 0.5),
        ),
        db(bp(pink(d, r), k.f(900), q: 0.7), -2),
      ]),
      peakAt: 0.5,
      sharp: 2.2,
    ),
    r.range(0.4, 1),
  );
}

final List<Sfx> areaSounds = [
  // --- Weather -----------------------------------------------------------------------
  placeLoop(
    low: -12,
    'storm',
    'A storm: hard rain, wind howling through it and thunder rolling far off.',
    (k) {
      final len = k.d(12);
      return layers([
        both(
          rainBed(k, len, hiss: -10, drops: 1500, roar: -22, top: 10000),
          (s) => db(s, -5),
        ),
        both(
          windBed(k, len, centre: 480, q: 1.5, whistle: -8, low: 0, gusts: 5),
          (s) => db(s, 1),
        ),
        both(
          sprinkle(len, 2, k.r, (r, t) {
            final d = r.range(3, 4.5);
            return swell(
              flutter(lp(brown(d, r), k.f(420)), r, hz: 6, depth: 0.7),
              peakAt: 0.2,
              sharp: 1.6,
            );
          }),
          (s) => db(s, 15),
        ),
      ]);
    },
    [Fit('look', 'storm')],
    level: 2,
  ),
  placeLoop(
    'rain_leaves',
    'Rain among trees: it lands on the leaves first, then drips off them in big slow drops.',
    (k) {
      final len = k.d(9);
      return layers([
        both(
          rainBed(k, len, hiss: -20, drops: 420, roar: -34, top: 5200),
          (s) => round(s, (y) => lp(y, k.f(5200))),
        ),
        sprinkle(
          len,
          70,
          k.r,
          (r, t) => gain(
            mix([
              tick(r, hz: k.f(r.range(900, 1900)), ms: 4, q: 1.2),
              db(thump(k.f(r.range(180, 320)), t60: 0.03, drop: 1.3), -6),
            ]),
            r.range(0.3, 1.3),
          ),
        ),
      ]);
    },
    [Fit('look', 'rain')],
    level: -1,
  ),
  placeLoop(
    low: -6,
    'snow',
    'Snow falling: everything hushed, soft air and flakes just touching down.',
    (k) {
      final len = k.d(10);
      final sw = drift(k.r, len, 4);
      return layers([
        bed(
          k,
          len,
          (r) => shape(
            mix([
              lp(pink(len + placeFade, r), k.f(480)),
              db(bp(pink(len + placeFade, r), k.f(1500), q: 0.5), -2),
            ]),
            (t) => 0.7 + 0.3 * sw(t),
          ),
        ),
        both(
          sprinkle(
            len,
            500,
            k.r,
            (r, t) => gain(
              tick(r, hz: k.f(r.range(5000, 9000)), ms: 1.2, q: 1),
              r.range(0.05, 0.4),
            ),
          ),
          (s) => db(s, -6),
        ),
      ]);
    },
    [Fit('look', 'snowDay')],
    level: -4,
  ),
  placeLoop(
    low: -10,
    'blizzard',
    'A blizzard: a hard cold wind that never lets go, hissing with driven snow.',
    (k) {
      final len = k.d(11);
      final sw = drift(k.r, len, 6);
      return layers([
        windBed(k, len, centre: 760, q: 1.8, whistle: -4, low: -4, gusts: 6),
        bed(
          k,
          len,
          (r) => shape(
            db(bp(white(len + placeFade, r), k.f(6800), q: 0.6), -13),
            (t) => 0.35 + 0.65 * sw(t),
          ),
        ),
      ]);
    },
    [Fit('look', 'snowDay')],
    level: 1,
  ),
  placeLoop(
    low: -6,
    'mist',
    'Fog or mist: thick still air, water dripping off things and a far-off bird, all dulled.',
    (k) {
      final len = k.d(11);
      return layers([
        bed(k, len, (r) => lp(pink(len + placeFade, r), k.f(420))),
        cavern(
          both(
            sprinkle(
              len,
              16,
              k.r,
              (r, t) => gain(plink(r, k, lo: 420, hi: 900), r.range(0.1, 0.5)),
            ),
            (s) => db(s, -4),
          ),
          len,
          size: 0.7,
          mix: 0.4,
          damp: 0.8,
        ),
        both(
          sprinkle(len, 2, k.r, (r, t) => birdPhrase(r, k, lo: 1200, hi: 1900)),
          (s) => db(s, -17),
        ),
      ]);
    },
    [Fit('look', 'fog'), Fit('look', 'dawnMist')],
    level: -4,
    rhythm: true,
  ),
  placeLoop(
    low: -8,
    'sandstorm',
    'A sandstorm: a roaring dry wind and sand rattling against everything.',
    (k) {
      final len = k.d(10);
      final sw = drift(k.r, len, 7);
      return layers([
        windBed(k, len, centre: 430, q: 0.8, whistle: -16, low: 0, gusts: 6),
        bed(
          k,
          len,
          (r) => shape(
            db(bp(white(len + placeFade, r), k.f(4200), q: 0.5), -10),
            (t) => 0.3 + 0.7 * sw(t),
          ),
        ),
        both(
          sprinkle(
            len,
            1400,
            k.r,
            (r, t) => gain(
              tick(r, hz: k.f(r.range(3000, 6500)), ms: 0.8, q: 1.6),
              r.range(0.05, 0.6),
            ),
            density: sw,
          ),
          (s) => db(s, -6),
        ),
      ]);
    },
    [Fit('look', 'desertHeat')],
    level: 1,
  ),
  placeLoop(
    low: -8,
    'bubbles',
    'Bubbles going up past you under water, some small, some fat.',
    (k) {
      final len = k.d(8);
      return layers([
        bed(k, len, (r) => db(lp(pink(len + placeFade, r), k.f(600)), -8)),
        both(
          sprinkle(len, 26, k.r, (r, t) {
            final n = 3 + r.i(9);
            final f = r.range(260, 900);
            return gain(
              mix([
                for (var i = 0; i < n; i++)
                  at(
                    i * r.range(0.03, 0.07),
                    plink(
                      r,
                      k,
                      lo: f * (1 + i * 0.05),
                      hi: f * (1.3 + i * 0.05),
                    ),
                  ),
              ]),
              r.range(0.2, 0.8),
            );
          }),
          (s) => round(s, (y) => lp(y, k.f(1700))),
        ),
      ]);
    },
    [Fit('look', 'underwater')],
    level: -2,
  ),
  // --- Outdoors ----------------------------------------------------------------------
  placeLoop(
    low: -10,
    'harbour',
    'A harbour: water slapping at the wall, gulls, a rope creaking and a ship\'s horn far out.',
    (k) {
      final len = k.d(14);
      return layers([
        bed(
          k,
          len,
          (r) => db(bp(pink(len + placeFade, r), k.f(420), q: 0.5), -11),
        ),
        sprinkle(len, 26, k.r, _slapFor(k)),
        both(sprinkle(len, 5, k.r, (r, t) => _gull(r, k)), (s) => db(s, -5)),
        both(
          sprinkle(
            len,
            3,
            k.r,
            (r, t) => creak(_own(k, r), 0.6, from: 45, to: 70, body: 700),
          ),
          (s) => db(s, -8),
        ),
        cavern(
          both(
            sprinkle(
              len,
              1,
              k.r,
              (r, t) => swell(
                lp(
                  fmLine(_own(k, r), 'brass', const [(-31, 0, 1.9)], to: 0.9),
                  k.f(500),
                ),
                peakAt: 0.3,
                sharp: 0.7,
              ),
            ),
            (s) => db(s, -7),
          ),
          len,
          size: 0.9,
          mix: 0.6,
          damp: 0.6,
        ),
      ]);
    },
    [Fit('look', 'overcast'), Fit('look', 'fog')],
  ),
  placeLoop(
    low: -4,
    'lapping',
    'Still water by a bank: small waves lapping and something plopping in.',
    (k) {
      final len = k.d(10);
      return layers([
        bed(k, len, (r) => db(lp(pink(len + placeFade, r), k.f(700)), -10)),
        both(sprinkle(len, 34, k.r, _slapFor(k)), (s) => db(s, -2)),
        both(
          sprinkle(
            len,
            2,
            k.r,
            (r, t) => mix([
              thump(k.f(210), t60: 0.09, drop: 1.8),
              at(0.04, plink(r, k, lo: 300, hi: 520)),
            ]),
          ),
          (s) => db(s, -3),
        ),
      ]);
    },
    [Fit('place', 'park')],
    level: -3,
  ),
  placeLoop(
    low: -10,
    'highway',
    'A main road close by: car after car going past, near and far, and a lorry now and then.',
    (k) {
      final len = k.d(12);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            lp(brown(len + placeFade, r), k.f(200)),
            db(bp(pink(len + placeFade, r), k.f(900), q: 0.5), 4),
          ]),
        ),
        both(
          sprinkle(
            len,
            14,
            k.r,
            (r, t) => gain(carPass(r, k, r.range(1.2, 2.4)), r.range(0.4, 1.4)),
          ),
          (s) => db(s, 8),
        ),
        both(
          sprinkle(len, 2, k.r, (r, t) {
            final d = r.range(2.5, 3.5);
            return swell(
              mix([
                lp(osc(d, k.f(r.range(48, 62)), wave: Wave.saw), k.f(600)),
                db(bp(pink(d, r), k.f(700), q: 0.6), 2),
              ]),
              peakAt: 0.5,
            );
          }),
          (s) => db(s, 1),
        ),
      ]);
    },
    [Fit('place', 'street')],
    level: 1,
  ),
  placeLoop(
    low: -4,
    'garden',
    'A garden on a warm day: leaves stirring, a few birds and a bee going past.',
    (k) {
      final len = k.d(12);
      final sw = drift(k.r, len, 6);
      return layers([
        bed(
          k,
          len,
          (r) => shape(
            db(bp(pink(len + placeFade, r), k.f(2600), q: 0.5), -8),
            (t) => 0.3 + 0.7 * sw(t),
          ),
        ),
        both(
          sprinkle(len, 6, k.r, (r, t) => birdPhrase(r, k)),
          (s) => db(s, -12),
        ),
        both(
          sprinkle(len, 2, k.r, (r, t) {
            final d = r.range(1.6, 2.6), f = k.f(r.range(170, 220));
            return swell(
              lp(
                osc(
                  d,
                  (x) => f * (1.1 - 0.18 * x / d + 0.03 * math.sin(x * 19)),
                  wave: Wave.saw,
                ),
                k.f(1800),
              ),
            );
          }),
          (s) => db(s, -16),
        ),
      ]);
    },
    [Fit('place', 'park'), Fit('look', 'clearDay')],
    level: -3,
  ),
  placeLoop(
    low: -10,
    'fairground',
    'A fun park in the open air: people everywhere, whoops from the rides and their wheels clacking.',
    (k) {
      final len = k.d(12);
      return layers([
        both(
          sprinkle(len, 120, k.r, (r, t) => gain(_whoop(r, k), 0.4)),
          (s) => round(s, (y) => lp(y, k.f(2400))),
        ),
        both(sprinkle(len, 12, k.r, (r, t) => _whoop(r, k)), (s) => db(s, 1)),
        bed(
          k,
          len,
          (r) => mix([
            db(bp(pink(len + placeFade, r), k.f(600), q: 0.5), -4),
            db(
              lp(osc(len + placeFade, k.f(62), wave: Wave.saw), k.f(500)),
              -20,
            ),
          ]),
        ),
        both(
          sprinkle(len, 3, k.r, (r, t) {
            final n = 14 + r.i(10);
            return mix([
              for (var i = 0; i < n; i++)
                at(
                  i * 0.085,
                  gain(
                    clack(_own(k, r), k.f(620)),
                    math.sin((i + 1) / (n + 1) * math.pi) * 0.7,
                  ),
                ),
            ]);
          }),
          (s) => db(s, -7),
        ),
      ]);
    },
    [Fit('light', 'neonSign')],
  ),
  placeLoop(
    low: -10,
    'race_day',
    'A race track between the races: engines going round far off and people waiting.',
    (k) {
      final len = k.d(13);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            db(bp(pink(len + placeFade, r), k.f(700), q: 0.5), -2),
            db(lp(brown(len + placeFade, r), k.f(200)), -4),
          ]),
        ),
        both(sprinkle(len, 6, k.r, (r, t) => _raceCar(r, k)), (s) => db(s, 4)),
        both(
          sprinkle(len, 60, k.r, (r, t) => _whoop(r, k)),
          (s) => round(s, (y) => db(lp(y, k.f(1500)), -9)),
        ),
      ]);
    },
    [Fit('place', 'street')],
  ),
  placeLoop(
    low: -12,
    'yard',
    'A works yard: a crane\'s motor, metal set down far away, and air let go.',
    (k) {
      final len = k.d(12);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            lp(brown(len + placeFade, r), k.f(220)),
            db(bp(pink(len + placeFade, r), k.f(800), q: 0.5), 2),
            db(
              lp(osc(len + placeFade, k.f(73), wave: Wave.saw), k.f(700)),
              -20,
            ),
          ]),
        ),
        cavern(
          both(
            sprinkle(
              len,
              7,
              k.r,
              (r, t) => gain(
                metalHit(_own(k, r), lo: r.range(240, 480), hi: 4200),
                r.range(0.15, 0.6),
              ),
            ),
            (s) => db(s, 3),
          ),
          len,
          size: 0.8,
          mix: 0.5,
          damp: 0.5,
        ),
        both(
          sprinkle(len, 2, k.r, (r, t) {
            final d = r.range(0.5, 1.1);
            return decay(hp(white(d, r), k.f(2400)), d * 0.35, attack: 0.02);
          }),
          (s) => db(s, -9),
        ),
      ]);
    },
    [Fit('place', 'factory')],
  ),
  // --- Indoors -----------------------------------------------------------------------
  placeLoop(
    low: -10,
    'arcade',
    'An arcade: machines zapping and blipping all round the hall over its hum. No tune.',
    (k) {
      final len = k.d(12);
      return layers([
        _air(k, len, top: 900, humDb: -12),
        cavern(
          both(
            sprinkle(len, 52, k.r, (r, t) => _cabinet(r, k)),
            (s) => round(s, (y) => lp(y, k.f(4200))),
          ),
          len,
          size: 0.55,
          mix: 0.35,
          damp: 0.5,
        ),
        both(
          sprinkle(
            len,
            6,
            k.r,
            (r, t) =>
                gain(coin(k.f(r.range(2200, 3600)), r), r.range(0.1, 0.4)),
          ),
          (s) => db(s, -6),
        ),
      ]);
    },
    [Fit('place', 'arcade'), Fit('look', 'arcadeGlow')],
  ),
  placeLoop(
    low: -12,
    'office',
    'An office: the air conditioning, keys being typed and a phone two rooms off.',
    (k) {
      final len = k.d(12);
      return layers([
        _air(k, len, top: 1100, humDb: -18),
        both(sprinkle(len, 9, k.r, (r, t) => _typing(r, k)), (s) => db(s, -7)),
        _throughWall(
          both(
            sprinkle(
              len,
              1,
              k.r,
              (r, t) => mix([
                for (final b in const [0.0, 1.1])
                  at(
                    b,
                    fmLine(_own(k, r), 'chime', [
                      for (var i = 0; i < 8; i++)
                        (i.isEven ? 7 : 11, i * 0.05, 0.05),
                    ], to: 0.8),
                  ),
              ]),
            ),
            (s) => db(s, -5),
          ),
          len,
          k,
          top: 1500,
        ),
        both(sprinkle(len, 2, k.r, (r, t) => _thud(r, k)), (s) => db(s, -12)),
      ]);
    },
    [Fit('look', 'fluorescent')],
    level: -2,
    rhythm: true,
  ),
  placeLoop(
    low: -12,
    'home',
    'At home by day: the street outside the window, a pipe, and someone moving about upstairs.',
    (k) {
      final len = k.d(13);
      return layers([
        bed(k, len, (r) => lp(pink(len + placeFade, r), k.f(380), q: 0.7)),
        _throughWall(
          layers([
            both(
              sprinkle(len, 3, k.r, (r, t) => carPass(r, k, r.range(2.5, 4))),
              (s) => db(s, 4),
            ),
            both(sprinkle(len, 9, k.r, (r, t) => _thud(r, k)), (s) => db(s, 1)),
          ]),
          len,
          k,
        ),
        both(
          sprinkle(len, 3, k.r, (r, t) {
            final f = k.f(r.range(900, 1500));
            return gain(
              ring(0.12, [Mode(f, 0.06, 1), Mode(f * 2.7, 0.03, 0.4)], r),
              r.range(0.2, 0.6),
            );
          }),
          (s) => db(s, -12),
        ),
      ]);
    },
    [Fit('look', 'cosyLamp')],
    level: -4,
    rhythm: true,
  ),
  placeLoop(
    low: -14,
    'home_night',
    'At home at night: the fridge humming, a clock in the next room and the house creaking.',
    (k) {
      final len = k.d(12);
      return layers([
        _air(k, len, top: 700, humDb: -10),
        _throughWall(
          both(
            sprinkleEven(
              len,
              24,
              k.r,
              (r, i) => gain(
                tick(r, hz: k.f(i.isEven ? 1700 : 1300), ms: 4, q: 3),
                1.2,
              ),
              pan: 0.7,
            ),
            (s) => db(s, 6),
          ),
          len,
          k,
          top: 2200,
        ),
        both(
          sprinkle(
            len,
            2,
            k.r,
            (r, t) => creak(_own(k, r), 0.5, from: 38, to: 60, body: 520),
          ),
          (s) => db(s, -5),
        ),
      ]);
    },
    [Fit('look', 'moonlight'), Fit('look', 'cosyLamp')],
    level: -4,
    rhythm: true,
  ),
  placeLoop(
    low: -12,
    'hallway',
    'A long hall or a stairwell: bare walls ringing with a door and steps on another floor.',
    (k) {
      final len = k.d(13);
      return layers([
        _air(k, len, top: 420, humDb: -18),
        cavern(
          layers([
            both(
              sprinkle(len, 2, k.r, (r, t) {
                final n = 4 + r.i(4);
                return mix([
                  for (var i = 0; i < n; i++)
                    at(
                      i * 0.52,
                      gain(woodHit(_own(k, r), hz: 150), 0.15 + 0.05 * i),
                    ),
                ]);
              }),
              (s) => db(s, -4),
            ),
            both(sprinkle(len, 2, k.r, (r, t) => _thud(r, k)), (s) => db(s, 0)),
          ]),
          len,
          size: 0.9,
          mix: 0.6,
          damp: 0.45,
        ),
      ]);
    },
    [Fit('look', 'fluorescent')],
    level: -4,
    rhythm: true,
  ),
  placeLoop(
    low: -10,
    'shop',
    'A small shop: the coolers humming, the till beeping and a trolley or a box being moved.',
    (k) {
      final len = k.d(12);
      return layers([
        _air(k, len, top: 1300, humDb: -10),
        both(
          sprinkle(
            len,
            5,
            k.r,
            (r, t) => gain(
              env(osc(0.09, k.f(1980), wave: Wave.tri), [
                0,
                0,
                0.004,
                1,
                0.08,
                0.9,
                0.09,
                0,
              ]),
              r.range(0.15, 0.4),
            ),
          ),
          (s) => db(s, -9),
        ),
        both(
          sprinkle(len, 4, k.r, (r, t) {
            final d = r.range(0.4, 0.9);
            return gain(
              mix([
                swell(bp(pink(d, r), k.f(700), q: 0.8)),
                at(d * 0.8, db(_thud(r, k), -4)),
              ]),
              r.range(0.3, 0.8),
            );
          }),
          (s) => db(s, -8),
        ),
      ]);
    },
    [Fit('look', 'fluorescent')],
    level: -2,
  ),
  placeLoop(
    low: -8,
    'tin_shed',
    'Inside a tin garage: the roof ticking and booming in the wind, a strip light and a drip.',
    (k) {
      final len = k.d(12);
      return layers([
        both(windBed(k, len, centre: 300, q: 1.1, gusts: 5), (s) => db(s, -2)),
        cavern(
          both(
            sprinkle(len, 9, k.r, (r, t) {
              final f = k.f(r.range(160, 420));
              return gain(
                ring(0.3, [
                  Mode(f, 0.22, 1),
                  Mode(f * 1.61, 0.15, 0.6),
                  Mode(f * 2.83, 0.09, 0.4),
                ], r),
                r.range(0.1, 0.5),
              );
            }),
            (s) => db(s, 0),
          ),
          len,
          size: 0.5,
          mix: 0.35,
        ),
        bed(
          k,
          len,
          (r) => db(
            bp(osc(len + placeFade, k.f(100), wave: Wave.saw), k.f(3000), q: 1),
            -26,
          ),
        ),
        both(
          sprinkle(len, 4, k.r, (r, t) => gain(plink(r, k), 0.4)),
          (s) => db(s, -7),
        ),
      ]);
    },
    [Fit('look', 'brokenTube')],
    level: -2,
    rhythm: true,
  ),
  placeLoop(
    low: -12,
    'computers',
    'A room full of computers: fans, a hard disk chattering and a modem\'s relay.',
    (k) {
      final len = k.d(11);
      return layers([
        bed(
          k,
          len,
          (r) => db(
            mix([
              bp(pink(len + placeFade, r), k.f(900), q: 0.6),
              db(osc(len + placeFade, k.f(232), wave: Wave.tri), -20),
              db(osc(len + placeFade, k.f(349)), -24),
            ]),
            -13,
          ),
        ),
        both(
          sprinkle(len, 9, k.r, (r, t) {
            final n = 4 + r.i(14);
            var at0 = 0.0;
            return gain(
              mix([
                for (var i = 0; i < n; i++)
                  at(
                    at0 += r.range(0.016, 0.06),
                    mix([
                      tick(r, hz: k.f(r.range(700, 1500)), ms: 3, q: 3),
                      db(thump(k.f(170), t60: 0.02, drop: 1.2), -8),
                    ]),
                  ),
              ]),
              r.range(0.3, 0.9),
            );
          }),
          (s) => db(s, 0),
        ),
      ]);
    },
    [Fit('look', 'fluorescent'), Fit('look', 'tvRoom')],
    level: -3,
  ),
  placeLoop(
    low: -14,
    'control_room',
    'A control room or a ship\'s deck: a wide electric hum that slowly turns, with soft pings.',
    (k) {
      final len = k.d(12);
      final cycles = (k.f(65) * len).round() / len;
      final sw = drift(k.r, len, 4);
      Sig hum(double hz, double morph) {
        final n = samples(len);
        final inc = hz / sampleRate;
        return Sig.fromList([
          for (var i = 0; i < n; i++)
            buzzTable.sample((i * inc) % 1, morph * sw(i / sampleRate), inc),
        ]);
      }

      final up = (cycles * len + 1) / len;
      return layers([
        [
          for (final hz in [cycles, up])
            db(round(hum(hz, 0.45), (s) => lp(s, k.f(700))), -9),
        ],
        both(_air(k, len, top: 1200, humDb: -40), (s) => db(s, -6)),
        cavern(
          both(
            sprinkle(len, 5, k.r, (r, t) {
              final hz = k.f(r.pick(const [880.0, 1174.0, 1318.0]));
              return gain(
                decay(
                  Sig.fromList([
                    for (var i = 0; i < samples(0.4); i++)
                      metalTable.sample(
                        (i * hz / sampleRate) % 1,
                        0.15,
                        hz / sampleRate,
                      ),
                  ]),
                  0.09,
                  attack: 0.004,
                ),
                r.range(0.2, 0.6),
              );
            }),
            (s) => db(s, -9),
          ),
          len,
          size: 0.7,
          mix: 0.5,
        ),
      ]);
    },
    [Fit('look', 'sciFiBlue'), Fit('look', 'redAlert')],
    level: -2,
  ),
  placeLoop(
    low: -10,
    'ruins',
    'Old ruins: wind through gaps in the stone, grit trickling down and a stone settling.',
    (k) {
      final len = k.d(13);
      return layers([
        windBed(k, len, centre: 980, q: 4, whistle: -8, gusts: 4),
        cavern(
          both(
            sprinkle(len, 5, k.r, (r, t) {
              final n = 6 + r.i(14);
              return gain(
                mix([
                  for (var i = 0; i < n; i++)
                    at(
                      math.pow(r.u(), 1.6) * 0.9,
                      gain(
                        tick(r, hz: k.f(r.range(1200, 3600)), ms: 2, q: 2),
                        r.range(0.1, 0.8),
                      ),
                    ),
                  if (r.u() < 0.5) lean(db(_thud(r, k), -3)),
                ]),
                r.range(0.2, 0.7),
              );
            }),
            (s) => db(s, -5),
          ),
          len,
          size: 0.75,
          mix: 0.45,
        ),
      ]);
    },
    [Fit('place', 'ruin'), Fit('place', 'crypt')],
    level: -2,
  ),
];

Sig Function(Rng r, double t) _slapFor(Knobs k) =>
    (r, t) => _slap(r, k);

/// Sounds at even steps round a loop (a clock's tick), all from one
/// place.
List<Sig> sprinkleEven(
  double len,
  int count,
  Rng r,
  Sig Function(Rng r, int i) grain, {
  double pan = 0.5,
}) {
  final n = samples(len);
  final x = wrap(
    mix([for (var i = 0; i < count; i++) at(i * len / count, grain(r, i))]),
    len,
  );
  final m = take(x, n / sampleRate);
  return [
    gain(m, math.cos(pan * math.pi / 2)),
    gain(m, math.sin(pan * math.pi / 2)),
  ];
}
