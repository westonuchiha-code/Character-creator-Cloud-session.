// Weather and the sound of a place. These are loops in stereo: a bed
// that never stops (rain's hiss, the wind, a city's rumble) made
// separately for each ear, and single events (a drop, a cricket, a car
// going by) each put somewhere between left and right. Everything in a
// loop wraps round its end, so the join cannot be heard.
import 'dart:math' as math;
import 'dart:typed_data';

import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show lean;
import 'common.dart';
import 'creature.dart' show path, throat;
import 'magic.dart' show flutter;

const placeFade = 0.6;

/// Slow random drift between 0 and 1 that comes back to where it began
/// after [len] seconds, so a loop's gusts and swells join up.
Curve drift(Rng r, double len, int points) {
  final p = [for (var i = 0; i < points; i++) r.u()];
  return (t) {
    final x = t / len * points;
    final i = x.floor();
    final f = x - i;
    final s = f * f * (3 - 2 * f);
    return p[i % points] * (1 - s) + p[(i + 1) % points] * s;
  };
}

/// A bed for each ear: [make] is called twice with fresh noise, and a
/// little of each side is let into the other so it is wide, not split.
List<Sig> bed(Knobs k, double len, Sig Function(Rng r) make) {
  final a = seamless(make(k.r), placeFade), b = seamless(make(k.r), placeFade);
  return [
    mix([a, gain(b, 0.35)]),
    mix([b, gain(a, 0.35)]),
  ];
}

/// Single sounds sprinkled round a loop of [len] seconds, each at its
/// own place between the ears; one that runs past the end carries on
/// from the start.
List<Sig> sprinkle(
  double len,
  int count,
  Rng r,
  Sig Function(Rng r, double t) grain, {
  Curve? density,
  double spread = 0.9,
}) {
  final n = samples(len);
  final l = Float64List(n), rr = Float64List(n);
  var placed = 0, tries = 0;
  while (placed < count && tries < count * 40) {
    tries++;
    final t = r.u() * len;
    if (density != null && r.u() > density(t)) continue;
    _put(l, rr, grain(r, t), t, 0.5 + (r.u() - 0.5) * spread);
    placed++;
  }
  return [l, rr];
}

void _put(Sig l, Sig r, Sig g, double t, double pan) {
  final n = l.length;
  final p = samples(t);
  final gl = math.cos(pan * math.pi / 2), gr = math.sin(pan * math.pi / 2);
  for (var i = 0; i < g.length; i++) {
    l[(p + i) % n] += g[i] * gl;
    r[(p + i) % n] += g[i] * gr;
  }
}

/// Folds what runs past [len] back onto the start (an echo's tail).
Sig wrap(Sig x, double len) {
  final n = samples(len);
  final out = Float64List(n);
  for (var i = 0; i < x.length; i++) {
    out[i % n] += x[i];
  }
  return out;
}

/// Adds the two sides of several stereo layers.
List<Sig> layers(List<List<Sig>> xs) => [
  mix([for (final x in xs) x[0]]),
  mix([for (final x in xs) x[1]]),
];

/// Runs a filter round a loop twice and keeps the second time round,
/// so the filter's own start cannot be heard at the join.
Sig round(Sig x, Sig Function(Sig s) f) {
  final twice = Float64List(x.length * 2)
    ..setRange(0, x.length, x)
    ..setRange(x.length, x.length * 2, x);
  return Float64List.sublistView(f(twice), x.length);
}

List<Sig> both(List<Sig> x, Sig Function(Sig s) f) => [f(x[0]), f(x[1])];

/// The echo of a big hard space on a stereo loop, its tail wrapped.
List<Sig> cavern(
  List<Sig> x,
  double len, {
  double size = 0.8,
  double mix = 0.4,
  double damp = 0.4,
}) {
  final st = fxStereo(x[0], x[1], [
    reverbSpec(size: size, damp: damp, mix: mix),
  ], tail: 3);
  return [wrap(st[0], len), wrap(st[1], len)];
}

/// One raindrop landing close by.
Sig drop(Rng r, Knobs k, {double lo = 2500, double hi = 7000}) => gain(
  tick(r, hz: k.f(r.range(lo, hi)), ms: r.range(1, 3.5), q: 1),
  r.range(0.15, 1),
);

/// A drop falling into still water: a short tone that rises as the
/// bubble it makes closes.
Sig plink(Rng r, Knobs k, {double lo = 700, double hi = 1900}) {
  final f = k.f(r.range(lo, hi));
  final d = r.range(0.05, 0.11);
  return mix([
    decay(osc(d, slide(f, f * r.range(1.5, 2.1), d)), d * 0.3, attack: 0.003),
    db(tick(r, hz: f * 3, ms: 1.5), -10),
  ]);
}

/// One note of birdsong: a whistle that sweeps and warbles.
Sig birdNote(Rng r, Knobs k, {double lo = 2400, double hi = 5200}) {
  final f = k.f(r.range(lo, hi));
  final to = f * r.range(0.7, 1.5);
  final d = r.range(0.05, 0.16);
  final wob = r.range(0, 0.08), rate = r.range(25, 60);
  return env(
    osc(
      d,
      (t) =>
          (f + (to - f) * t / d) * (1 + wob * math.sin(2 * math.pi * rate * t)),
    ),
    [0, 0, d * 0.2, 1, d * 0.7, 0.8, d, 0],
  );
}

/// A bird's phrase: a few notes in a row.
Sig birdPhrase(Rng r, Knobs k, {double lo = 2400, double hi = 5200}) {
  final count = 2 + r.i(5);
  final centre = r.range(lo, hi);
  var t = 0.0;
  final parts = <Sig>[];
  for (var i = 0; i < count; i++) {
    parts.add(at(t, birdNote(r, k, lo: centre * 0.85, hi: centre * 1.2)));
    t += r.range(0.07, 0.2);
  }
  return gain(mix(parts), r.range(0.3, 1));
}

/// A car going by in the distance: tyre wash that rises and falls.
Sig carPass(Rng r, Knobs k, double sec) => swell(
  mix([
    lp(
      pink(sec, r),
      slide(k.f(500), k.f(r.range(1200, 2200)), sec * 0.5),
      q: 0.7,
    ),
    db(lp(brown(sec, r), k.f(180)), 4),
  ]),
  peakAt: r.range(0.4, 0.6),
  sharp: 2.5,
);

Sfx placeLoop(
  String name,
  String about,
  List<Sig> Function(Knobs k) f,
  List<Fit> fits, {
  double level = 0,
  bool rhythm = false,
  double low = 0,
}) => Sfx(
  'place_${name}_loop',
  about,
  // Small speakers lose what is under 250 Hz: [low] takes the weight
  // down so the rest of the place is heard.
  low == 0
      ? f
      : (k) =>
            both(f(k), (s) => round(s, (y) => hp(shelfLow(y, 260, low), 35))),
  variations: 1,
  loop: true,
  stereo: true,
  level: level,
  fits: fits,
  tags: {'ambience': true, if (rhythm) 'rhythm': true},
);

List<Sig> rainBed(
  Knobs k,
  double len, {
  required double hiss,
  required int drops,
  required double roar,
  double top = 9000,
}) {
  final gust = drift(k.r, len, 5);
  return layers([
    bed(
      k,
      len,
      (r) => shape(
        mix([
          db(lp(hp(white(len + placeFade, r), k.f(900)), k.f(top)), hiss),
          db(bp(pink(len + placeFade, r), k.f(450), q: 0.6), roar + 10),
        ]),
        (t) => 0.8 + 0.2 * gust(t),
      ),
    ),
    sprinkle(len, drops, k.r, (r, t) => drop(r, k)),
    sprinkle(
      len,
      drops ~/ 4,
      k.r,
      (r, t) => gain(
        decay(lp(pink(0.03, r), k.f(r.range(500, 1100))), 0.006),
        r.range(0.3, 1.2),
      ),
    ),
  ]);
}

List<Sig> windBed(
  Knobs k,
  double len, {
  required double centre,
  required double q,
  double whistle = -60,
  double low = -60,
  int gusts = 5,
}) {
  final gust = drift(k.r, len, gusts), tone = drift(k.r, len, gusts + 2);
  final wh = drift(k.r, len, gusts + 1);
  return bed(k, len, (r) {
    final n = len + placeFade;
    return shape(
      mix([
        bp(pink(n, r), (t) => k.f(centre) * (0.6 + 0.9 * tone(t)), q: q),
        db(lp(pink(n, r), k.f(centre * 0.5)), -3),
        db(
          bp(white(n, r), (t) => k.f(centre * 2.6) * (0.8 + 0.6 * wh(t)), q: 9),
          whistle,
        ),
        db(lp(brown(n, r), k.f(140)), low),
      ]),
      (t) => 0.25 + 0.75 * gust(t) * gust(t),
    );
  });
}

final List<Sfx> placeSounds = [
  // --- Rain --------------------------------------------------------------------------
  placeLoop(
    'rain_light',
    'Light rain: a soft hiss with single drops pattering near by.',
    (k) => rainBed(k, k.d(8), hiss: -22, drops: 260, roar: -40, top: 7000),
    [Fit('look', 'rain'), Fit('look', 'overcast')],
    level: -2,
  ),
  placeLoop(
    'rain',
    'Steady rain: the wash of it on the ground and drops close to.',
    (k) => rainBed(k, k.d(8), hiss: -14, drops: 700, roar: -30),
    [Fit('look', 'rain')],
  ),
  placeLoop(
    'rain_heavy',
    'A downpour: a roar of water with splatter over it.',
    (k) => rainBed(k, k.d(8), hiss: -9, drops: 1500, roar: -20, top: 11000),
    [Fit('look', 'storm'), Fit('look', 'rain')],
    level: 2,
  ),
  placeLoop(
    'rain_roof',
    'Rain on a tin roof, heard from under it: every drop pinging on the metal.',
    (k) {
      final len = k.d(8);
      return layers([
        bed(
          k,
          len,
          (r) => db(lp(hp(pink(len + placeFade, r), k.f(300)), k.f(2500)), 2),
        ),
        sprinkle(len, 520, k.r, (r, t) {
          final f = k.f(r.range(700, 2600));
          return gain(
            ring(0.09, [
              Mode(f, r.range(0.03, 0.07), 1),
              Mode(f * 2.3, 0.03, 0.5),
              Mode(f * 3.9, 0.02, 0.3),
            ], r),
            r.range(0.1, 0.8),
          );
        }),
      ]);
    },
    [Fit('look', 'rain'), Fit('place', 'factory')],
  ),
  placeLoop(
    low: -8,
    'rain_window',
    'Rain heard from indoors: muffled outside, with drops tapping on the glass.',
    (k) {
      final len = k.d(8);
      return layers([
        bed(k, len, (r) => lp(pink(len + placeFade, r), k.f(900))),
        sprinkle(
          len,
          90,
          k.r,
          (r, t) => gain(
            mix([
              tick(r, hz: k.f(r.range(2200, 4200)), ms: 1.5, q: 2.5),
              db(thump(k.f(r.range(250, 400)), t60: 0.02, drop: 1.2), -8),
            ]),
            r.range(0.1, 0.5),
          ),
        ),
      ]);
    },
    [Fit('look', 'rain'), Fit('look', 'cosyLamp')],
    level: -2,
  ),
  // --- Wind --------------------------------------------------------------------------
  placeLoop(
    low: -6,
    'wind',
    'A light wind: air moving, rising and dropping.',
    (k) => windBed(k, k.d(10), centre: 420, q: 0.9),
    [Fit('look', 'overcast'), Fit('look', 'clearDay')],
    level: -2,
  ),
  placeLoop(
    low: -20,
    'wind_strong',
    'A hard wind: gusts that howl round corners, with weight under them.',
    (k) => windBed(
      k,
      k.d(10),
      centre: 520,
      q: 1.6,
      whistle: -10,
      low: 2,
      gusts: 6,
    ),
    [Fit('look', 'storm'), Fit('look', 'snowDay')],
    level: 2,
  ),
  placeLoop(
    'wind_desert',
    'Desert wind: a dry wind with sand hissing along the ground in the gusts.',
    (k) {
      final len = k.d(10);
      final sand = drift(k.r, len, 7);
      return layers([
        windBed(k, len, centre: 360, q: 0.8),
        bed(
          k,
          len,
          (r) => shape(
            db(bp(white(len + placeFade, r), k.f(5200), q: 0.8), -14),
            (t) => math.pow(sand(t), 3).toDouble(),
          ),
        ),
      ]);
    },
    [Fit('look', 'desertHeat'), Fit('look', 'harshNoon')],
  ),
  placeLoop(
    'wind_high',
    'Wind high up, on a roof or a mountain: thin, steady and whistling.',
    (k) => windBed(k, k.d(10), centre: 900, q: 1.2, whistle: -6, gusts: 4),
    [Fit('look', 'blueHour'), Fit('look', 'snowDay')],
  ),
  // --- Living things -----------------------------------------------------------------
  placeLoop(
    'crickets',
    'Crickets at night: several, each chirping at its own pace.',
    (k) {
      final len = k.d(8);
      final n = samples(len);
      final l = Float64List(n), rr = Float64List(n);
      for (var c = 0; c < 6; c++) {
        final f = k.f(k.r.range(3900, 5200));
        final pulses = 2 + k.r.i(3);
        final reps = (len / k.r.range(0.45, 1.1)).round();
        final pan = k.r.u(), g = k.r.range(0.25, 1), off = k.r.u();
        for (var i = 0; i < reps; i++) {
          final chirp = mix([
            for (var p = 0; p < pulses; p++)
              at(
                p * 0.034,
                env(osc(0.022, f * (1 + 0.01 * p), wave: Wave.tri), [
                  0,
                  0,
                  0.006,
                  1,
                  0.014,
                  0.8,
                  0.022,
                  0,
                ]),
              ),
          ]);
          _put(l, rr, gain(chirp, g), (i + off) * len / reps, pan);
        }
      }
      return layers([
        [l, rr],
        bed(
          k,
          len,
          (r) => db(
            tremolo(bp(white(len + placeFade, r), k.f(6200), q: 12), 38, 0.8),
            -14,
          ),
        ),
        bed(k, len, (r) => db(lp(pink(len + placeFade, r), k.f(500)), -16)),
      ]);
    },
    [
      Fit('look', 'moonlight'),
      Fit('look', 'campfire'),
      Fit('look', 'blueHour'),
    ],
    level: -2,
  ),
  placeLoop(
    'cicadas',
    'Cicadas on a hot day: a hard buzz that swells and sinks from tree to tree.',
    (k) {
      final len = k.d(9);
      return layers([
        for (var c = 0; c < 3; c++)
          () {
            final sw = drift(k.r, len, 3 + c);
            final f = k.f(k.r.range(4800, 6800)), rate = k.r.range(90, 140);
            final pan = 0.15 + 0.35 * c;
            final x = seamless(
              shape(
                tremolo(
                  bp(white(len + placeFade, k.r), f, q: 7),
                  rate,
                  0.9,
                  wave: Wave.square,
                ),
                (t) => math.pow(sw(t), 2).toDouble(),
              ),
              placeFade,
            );
            return [
              gain(x, math.cos(pan * math.pi / 2)),
              gain(x, math.sin(pan * math.pi / 2)),
            ];
          }(),
        bed(k, len, (r) => db(lp(pink(len + placeFade, r), k.f(700)), -14)),
      ]);
    },
    [
      Fit('look', 'harshNoon'),
      Fit('look', 'desertHeat'),
      Fit('look', 'clearDay'),
    ],
    level: -3,
  ),
  placeLoop(
    'frogs',
    'Frogs at a pond at night: low croaks answering each other and small peepers.',
    (k) {
      final len = k.d(8);
      return layers([
        sprinkle(len, 16, k.r, (r, t) {
          final hz = r.range(70, 110);
          final d = r.range(0.18, 0.32);
          return gain(
            env(
              throat(
                Knobs(r: r, pitch: k.pitch, size: k.size),
                d,
                (t) => hz,
                [
                  (r.range(600, 800), 4.0, 1.0),
                  (r.range(1400, 1900), 5.0, 0.6),
                  (2600.0, 5.0, 0.2),
                ],
                rough: 0.5,
                breath: 0.05,
              ),
              [0, 0, 0.02, 1, d * 0.7, 0.9, d, 0],
            ),
            r.range(0.4, 1),
          );
        }),
        sprinkle(len, 36, k.r, (r, t) {
          final f = k.f(r.range(2500, 3100));
          return gain(
            env(osc(0.09, slide(f, f * 1.12, 0.09)), [
              0,
              0,
              0.015,
              1,
              0.06,
              0.8,
              0.09,
              0,
            ]),
            r.range(0.05, 0.3),
          );
        }),
        bed(k, len, (r) => db(lp(pink(len + placeFade, r), k.f(600)), -12)),
      ]);
    },
    [
      Fit('look', 'moonlight'),
      Fit('look', 'spookyGreen'),
      Fit('look', 'dawnMist'),
    ],
    level: -2,
  ),
  placeLoop(
    'birds',
    'Morning birdsong: a handful of small birds calling back and forth.',
    (k) {
      final len = k.d(10);
      return layers([
        sprinkle(len, 26, k.r, (r, t) => birdPhrase(r, k)),
        sprinkle(
          len,
          8,
          k.r,
          (r, t) => gain(birdPhrase(r, k, lo: 1500, hi: 2400), 0.6),
        ),
        bed(
          k,
          len,
          (r) => db(lp(hp(pink(len + placeFade, r), k.f(300)), k.f(3000)), -8),
        ),
      ]);
    },
    [
      Fit('look', 'clearDay'),
      Fit('look', 'dawnMist'),
      Fit('look', 'goldenHour'),
      Fit('place', 'park'),
    ],
    level: -2,
  ),
  placeLoop(
    'forest',
    'In the woods: leaves moving in the wind and a bird now and then.',
    (k) {
      final len = k.d(10);
      final gust = drift(k.r, len, 4);
      return layers([
        bed(
          k,
          len,
          (r) => shape(
            mix([
              flutter(
                bp(white(len + placeFade, r), k.f(3800), q: 0.6),
                r,
                hz: 14,
                depth: 0.5,
              ),
              db(lp(pink(len + placeFade, r), k.f(600)), 4),
            ]),
            (t) => 0.3 + 0.7 * gust(t),
          ),
        ),
        both(
          sprinkle(len, 7, k.r, (r, t) => birdPhrase(r, k)),
          (s) => db(s, -4),
        ),
      ]);
    },
    [
      Fit('look', 'clearDay'),
      Fit('look', 'overcast'),
      Fit('look', 'goldenHour'),
    ],
    level: -1,
  ),
  // --- Town --------------------------------------------------------------------------
  placeLoop(
    low: -14,
    'city',
    'A city by day: the steady rumble of traffic and cars going by a street away.',
    (k) {
      final len = k.d(10);
      final sw = drift(k.r, len, 5);
      return layers([
        bed(
          k,
          len,
          (r) => shape(
            mix([
              lp(brown(len + placeFade, r), k.f(220)),
              db(bp(pink(len + placeFade, r), k.f(700), q: 0.5), 8),
              db(osc(len + placeFade, k.f(98), wave: Wave.saw), -34),
            ]),
            (t) => 0.75 + 0.25 * sw(t),
          ),
        ),
        both(
          sprinkle(
            len,
            6,
            k.r,
            (r, t) => gain(carPass(r, k, r.range(2.2, 3.6)), r.range(0.5, 1)),
          ),
          (s) => db(s, 4),
        ),
      ]);
    },
    [Fit('place', 'street'), Fit('look', 'clearDay'), Fit('look', 'overcast')],
  ),
  placeLoop(
    low: -18,
    'city_night',
    'A city at night: a far-off hum, a sign buzzing and one car now and then.',
    (k) {
      final len = k.d(10);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            lp(brown(len + placeFade, r), k.f(160)),
            db(bp(pink(len + placeFade, r), k.f(500), q: 0.5), 2),
          ]),
        ),
        bed(
          k,
          len,
          (r) => db(
            flutter(
              bp(
                osc(len + placeFade, k.f(100), wave: Wave.saw),
                k.f(3400),
                q: 1.2,
              ),
              r,
              hz: 3,
              depth: 0.2,
            ),
            -30,
          ),
        ),
        both(
          sprinkle(len, 2, k.r, (r, t) => carPass(r, k, r.range(3, 4))),
          (s) => db(s, 2),
        ),
      ]);
    },
    [
      Fit('place', 'street'),
      Fit('look', 'neonNight'),
      Fit('look', 'moonlight'),
    ],
    level: -3,
  ),
  placeLoop(
    'crowd',
    'People in a busy place (a mall, a market, an arcade): many voices, no words.',
    (k) {
      final len = k.d(9);
      final dry = sprinkle(len, 150, k.r, (r, t) {
        final hz = r.range(105, 260);
        final d = r.range(0.1, 0.3);
        final a = r.range(350, 800), b = r.range(1000, 2200);
        return gain(
          env(
            throat(
              Knobs(r: r, pitch: k.pitch, size: k.size),
              d,
              path([0, hz, d, hz * r.range(0.8, 1.25)]),
              [(a, 4.0, 1.0), (b, 5.0, 0.7), (2800.0, 5.0, 0.25)],
              breath: 0.15,
            ),
            [0, 0, 0.03, 1, d * 0.7, 0.8, d, 0],
          ),
          r.range(0.2, 1),
        );
      });
      return layers([
        cavern(
          both(dry, (s) => lp(s, k.f(3200))),
          len,
          size: 0.6,
          mix: 0.45,
          damp: 0.6,
        ),
        bed(
          k,
          len,
          (r) => db(bp(pink(len + placeFade, r), k.f(500), q: 0.5), -2),
        ),
      ]);
    },
    [
      Fit('place', 'arcade'),
      Fit('look', 'arcadeGlow'),
      Fit('look', 'clubLights'),
    ],
    level: -1,
  ),
  placeLoop(
    low: -16,
    'room_tone',
    'A quiet room indoors: the air, and the low hum of something electric.',
    (k) {
      final len = k.d(8);
      return bed(
        k,
        len,
        (r) => mix([
          lp(pink(len + placeFade, r), k.f(700)),
          db(osc(len + placeFade, k.f(100)), -14),
          db(osc(len + placeFade, k.f(200)), -22),
          db(osc(len + placeFade, k.f(300)), -28),
        ]),
      );
    },
    [
      Fit('look', 'fluorescent'),
      Fit('look', 'cosyLamp'),
      Fit('look', 'tvRoom'),
    ],
    level: -3,
  ),
  placeLoop(
    low: -10,
    'neon',
    'A neon sign or a bad strip light: a thin electric buzz that stutters.',
    (k) {
      final len = k.d(6);
      final fl = drift(k.r, len, 110);
      return bed(
        k,
        len,
        (r) => shape(
          mix([
            bp(
              osc(len + placeFade, k.f(100), wave: Wave.saw),
              k.f(4200),
              q: 0.8,
            ),
            db(osc(len + placeFade, k.f(100), wave: Wave.tri), -22),
            db(hp(white(len + placeFade, r), k.f(6000)), -30),
          ]),
          (t) => fl(t) < 0.22 ? 0.3 : 1,
        ),
      );
    },
    [
      Fit('light', 'neonSign'),
      Fit('look', 'neonNight'),
      Fit('look', 'brokenTube'),
    ],
    level: -6,
  ),
  placeLoop(
    low: -18,
    'machine_room',
    'A factory floor or engine room: a big motor droning, a slow thump and air hissing.',
    (k) {
      final len = k.d(8);
      final n = samples(len);
      final l = Float64List(n), rr = Float64List(n);
      const beats = 12;
      for (var i = 0; i < beats; i++) {
        _put(
          l,
          rr,
          lean(
            mix([
              thump(k.f(70), t60: 0.18, drop: 1.5),
              db(burst(k.r, 0.06, lo: k.f(400), hi: k.f(2500), tau: 0.02), -8),
            ]),
            -6,
          ),
          i * len / beats,
          0.35,
        );
      }
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            lp(osc(len + placeFade, k.f(55), wave: Wave.saw), k.f(420)),
            db(osc(len + placeFade, k.f(110.4), wave: Wave.tri), -8),
            db(
              flutter(
                bp(white(len + placeFade, r), k.f(5000), q: 0.7),
                r,
                hz: 6,
                depth: 0.3,
              ),
              -22,
            ),
            db(lp(pink(len + placeFade, r), k.f(900)), -4),
          ]),
        ),
        both([l, rr], (s) => db(s, -6)),
      ]);
    },
    [
      Fit('place', 'factory'),
      Fit('look', 'forgeGlow'),
      Fit('look', 'redAlert'),
    ],
    rhythm: true,
  ),
  // --- Under ground ------------------------------------------------------------------
  placeLoop(
    low: -16,
    'dungeon_drips',
    'A dungeon: water dripping into pools, each drop echoing off stone.',
    (k) {
      final len = k.d(9);
      return layers([
        cavern(
          sprinkle(len, 11, k.r, (r, t) => gain(plink(r, k), r.range(0.3, 1))),
          len,
          size: 0.85,
          mix: 0.5,
        ),
        bed(k, len, (r) => db(lp(brown(len + placeFade, r), k.f(200)), -6)),
      ]);
    },
    [
      Fit('place', 'cave'),
      Fit('place', 'sewer'),
      Fit('place', 'crypt'),
      Fit('look', 'torchlight'),
    ],
    level: -4,
    rhythm: true,
  ),
  placeLoop(
    low: -20,
    'cave',
    'Deep in a cave: slow heavy air and a low moan in the rock.',
    (k) {
      final len = k.d(10);
      final tone = drift(k.r, len, 4), sw = drift(k.r, len, 3);
      return bed(
        k,
        len,
        (r) => shape(
          mix([
            lp(brown(len + placeFade, r), k.f(160)),
            db(
              bp(
                pink(len + placeFade, r),
                (t) => k.f(190) * (0.7 + 0.6 * tone(t)),
                q: 6,
              ),
              4,
            ),
            db(bp(pink(len + placeFade, r), k.f(1400), q: 0.6), -8),
          ]),
          (t) => 0.6 + 0.4 * sw(t),
        ),
      );
    },
    [Fit('place', 'cave'), Fit('place', 'crypt')],
    level: -2,
  ),
  placeLoop(
    'sewer',
    'A sewer: water running along the channel, drips, and the tunnel ringing.',
    (k) {
      final len = k.d(9);
      return layers([
        cavern(
          layers([
            bed(
              k,
              len,
              (r) => flutter(
                bp(pink(len + placeFade, r), k.f(1100), q: 0.6),
                r,
                hz: 9,
                depth: 0.4,
              ),
            ),
            both(
              sprinkle(
                len,
                90,
                k.r,
                (r, t) =>
                    gain(plink(r, k, lo: 500, hi: 1500), r.range(0.05, 0.3)),
              ),
              (s) => db(s, -4),
            ),
            both(sprinkle(len, 5, k.r, (r, t) => plink(r, k)), (s) => db(s, 2)),
          ]),
          len,
          size: 0.7,
          mix: 0.35,
        ),
        bed(k, len, (r) => db(lp(brown(len + placeFade, r), k.f(180)), -8)),
      ]);
    },
    [Fit('place', 'sewer')],
    level: -2,
  ),
  placeLoop(
    low: -20,
    'lava',
    'Lava: thick slow bubbles bursting over a deep rumble and a hiss of heat.',
    (k) {
      final len = k.d(9);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            flutter(
              lp(brown(len + placeFade, r), k.f(140)),
              r,
              hz: 5,
              depth: 0.4,
            ),
            db(
              flutter(
                bp(white(len + placeFade, r), k.f(3600), q: 0.6),
                r,
                hz: 8,
                depth: 0.5,
              ),
              -26,
            ),
          ]),
        ),
        sprinkle(len, 22, k.r, (r, t) {
          final f = k.f(r.range(70, 190));
          final d = r.range(0.12, 0.3);
          return gain(
            mix([
              decay(
                osc(d, slide(f, f * r.range(1.5, 2.2), d), wave: Wave.tri),
                d * 0.4,
                attack: 0.02,
              ),
              at(
                d * 0.8,
                db(decay(lp(pink(0.12, r), k.f(1500)), 0.03, attack: 0.004), 6),
              ),
            ]),
            r.range(0.4, 1),
          );
        }),
      ]);
    },
    [Fit('look', 'lava'), Fit('look', 'forgeGlow')],
  ),
  // --- Water and fire ----------------------------------------------------------------
  placeLoop(
    'river',
    'A stream running over stones: a bright babble that never repeats.',
    (k) {
      final len = k.d(8);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            flutter(
              bp(pink(len + placeFade, r), k.f(1500), q: 0.5),
              r,
              hz: 11,
              depth: 0.4,
            ),
            db(lp(pink(len + placeFade, r), k.f(400)), -2),
          ]),
        ),
        both(
          sprinkle(
            len,
            420,
            k.r,
            (r, t) => gain(plink(r, k, lo: 500, hi: 2600), r.range(0.05, 0.5)),
          ),
          (s) => db(s, -6),
        ),
      ]);
    },
    [Fit('place', 'park'), Fit('look', 'clearDay')],
  ),
  placeLoop(
    low: -8,
    'waterfall',
    'A waterfall or a big fountain: a full steady roar of falling water.',
    (k) {
      final len = k.d(8);
      return bed(
        k,
        len,
        (r) => mix([
          flutter(
            lp(hp(white(len + placeFade, r), k.f(400)), k.f(7000)),
            r,
            hz: 16,
            depth: 0.2,
          ),
          db(
            flutter(
              lp(brown(len + placeFade, r), k.f(250)),
              r,
              hz: 7,
              depth: 0.3,
            ),
            6,
          ),
        ]),
      );
    },
    [Fit('place', 'park'), Fit('place', 'cave')],
    level: 2,
  ),
  placeLoop(
    low: -9,
    'waves',
    'The sea on a beach: each wave rolling in, breaking and drawing back through the sand.',
    (k) {
      final len = k.d(12);
      const count = 2;
      return bed(k, len, (r) {
        final n = len + placeFade;
        final per = len / count;
        double ph(double t) => (t % per) / per;
        // Gone by the time the next wave starts, so nothing is cut off.
        double ebb(double u) => 1 - math.pow(u, 6).toDouble();
        // The wave gathers (low), breaks (full) and runs back (thin).
        double amp(double t) {
          final u = ph(t);
          return u < 0.35
              ? 0.15 + 0.85 * math.pow(u / 0.35, 2.5)
              : 0.15 + 0.85 * math.exp(-(u - 0.35) * 4.5) * ebb(u);
        }

        return mix([
          shape(lp(pink(n, r), (t) => k.f(500 + 4500 * amp(t)), q: 0.6), amp),
          db(
            shape(hp(white(n, r), k.f(3500)), (t) {
              final u = ph(t);
              return u > 0.4
                  ? math.exp(-(u - 0.4) * 5) *
                        (1 - math.exp(-(u - 0.4) * 30)) *
                        ebb(u)
                  : 0;
            }),
            -8,
          ),
          db(lp(brown(n, r), k.f(150)), -4),
        ]);
      });
    },
    [Fit('place', 'beach')],
    rhythm: true,
  ),
  placeLoop(
    low: -18,
    'underwater',
    'Under water: everything dulled, a slow pressure in the ears and bubbles going up.',
    (k) {
      final len = k.d(9);
      final sw = drift(k.r, len, 4);
      return layers([
        bed(
          k,
          len,
          (r) => shape(
            mix([
              lp(
                brown(len + placeFade, r),
                (t) => k.f(260) * (0.7 + 0.6 * sw(t)),
                q: 1.5,
              ),
              db(bp(pink(len + placeFade, r), k.f(600), q: 2), -6),
            ]),
            (t) => 0.7 + 0.3 * sw(t + 2),
          ),
        ),
        both(
          sprinkle(
            len,
            40,
            k.r,
            (r, t) => gain(plink(r, k, lo: 300, hi: 900), r.range(0.1, 0.6)),
          ),
          (s) => db(lp(s, k.f(1500)), -8),
        ),
      ]);
    },
    [Fit('look', 'underwater')],
    level: -2,
  ),
  placeLoop(
    low: -16,
    'fire',
    'A campfire or a hearth: the low flutter of flames, with wood cracking and popping.',
    (k) {
      final len = k.d(8);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            flutter(
              lp(brown(len + placeFade, r), k.f(380)),
              r,
              hz: 12,
              depth: 0.6,
            ),
            db(
              flutter(
                bp(pink(len + placeFade, r), k.f(1300), q: 0.5),
                r,
                hz: 18,
                depth: 0.6,
              ),
              0,
            ),
          ]),
        ),
        sprinkle(
          len,
          150,
          k.r,
          (r, t) => gain(
            tick(r, hz: k.f(r.range(1500, 6500)), ms: r.range(0.6, 2.5)),
            r.range(0.1, 0.8),
          ),
          spread: 0.5,
        ),
        sprinkle(
          len,
          9,
          k.r,
          (r, t) => mix([
            burst(r, 0.03, lo: k.f(700), hi: k.f(5000), tau: 0.006),
            db(thump(k.f(r.range(180, 320)), t60: 0.03, drop: 1.3), -4),
          ]),
          spread: 0.4,
        ),
      ]);
    },
    [
      Fit('light', 'campfire'),
      Fit('light', 'fireplace'),
      Fit('look', 'campfire'),
    ],
    level: -2,
  ),
  placeLoop(
    low: -16,
    'torch',
    'A burning torch close by: a small flame fluttering and spitting.',
    (k) {
      final len = k.d(6);
      return layers([
        bed(
          k,
          len,
          (r) => mix([
            flutter(
              lp(brown(len + placeFade, r), k.f(600)),
              r,
              hz: 22,
              depth: 0.7,
            ),
            db(
              flutter(
                bp(pink(len + placeFade, r), k.f(2200), q: 0.6),
                r,
                hz: 30,
                depth: 0.7,
              ),
              -2,
            ),
          ]),
        ),
        sprinkle(
          len,
          40,
          k.r,
          (r, t) => gain(
            tick(r, hz: k.f(r.range(2500, 7000)), ms: r.range(0.6, 1.5)),
            r.range(0.1, 0.5),
          ),
          spread: 0.3,
        ),
      ]);
    },
    [Fit('light', 'torch'), Fit('look', 'torchlight')],
    level: -3,
  ),
  // --- Single sounds of the weather and the wild ------------------------------------
  Sfx(
    'place_thunder_near',
    'Thunder overhead: the sky splitting with a crack, then the long '
        'roll after it.',
    mono((k) {
      final roll = wander(k.r, k.by(const [7.0, 9.0, 6.0]), sec: 6);
      final sec = k.d(k.by(const [3.6, 4.2, 3.2]));
      return lean(
        mix([
          burst(k.r, 0.25, lo: k.f(500), hi: k.f(9000), tau: 0.05),
          at(
            0.02,
            db(
              scatter(
                0.35,
                6,
                k.r,
                (r, t) =>
                    burst(r, 0.08, lo: k.f(300), hi: k.f(5000), tau: 0.02),
              ),
              -2,
            ),
          ),
          db(
            decay(
              shape(
                lp(brown(sec, k.r), slide(k.f(900), k.f(120), sec), q: 0.7),
                (t) => 0.35 + 0.65 * roll(t),
              ),
              sec * 0.3,
              attack: 0.02,
            ),
            10,
          ),
          db(thump(k.f(55), t60: 0.8, drop: 1.5), 0),
        ]),
        -14,
      );
    }),
    variations: 3,
    level: 6,
    maxSeconds: 5,
    fits: [Fit('look', 'storm'), Fit('effect', 'lightning_strike')],
  ),
  Sfx(
    'place_thunder_far',
    'Thunder a long way off: no crack, only a low roll that comes and '
        'goes.',
    mono((k) {
      final roll = wander(k.r, k.by(const [4.0, 5.0, 3.5]), sec: 6);
      final sec = k.d(k.by(const [4.0, 4.6, 3.5]));
      return lean(
        swell(
          shape(
            mix([
              lp(
                brown(sec, k.r),
                k.f(k.by(const [260.0, 220.0, 300.0])),
                q: 0.8,
              ),
              db(bp(pink(sec, k.r), k.f(420), q: 0.6), 4),
            ]),
            (t) => 0.2 + 0.8 * roll(t),
          ),
          peakAt: 0.25,
          sharp: 1.5,
        ),
        -8,
        120,
      );
    }),
    variations: 3,
    maxSeconds: 5,
    fits: [Fit('look', 'storm'), Fit('look', 'rain')],
  ),
  Sfx(
    'place_wind_gust',
    'One gust of wind coming through: it rises, whistles a little and '
        'drops.',
    mono((k) {
      final sec = k.d(k.by(const [1.6, 2.0, 1.3]));
      final c = k.by(const [500.0, 420.0, 600.0]);
      return swell(
        mix([
          bp(
            pink(sec, k.r),
            (t) => k.f(c) * (0.6 + 1.2 * math.sin(math.pi * t / sec)),
            q: 1.4,
          ),
          db(
            bp(
              white(sec, k.r),
              (t) => k.f(c * 2.8) * (0.8 + 0.5 * math.sin(math.pi * t / sec)),
              q: 8,
            ),
            -12,
          ),
        ]),
        peakAt: 0.45,
        sharp: 1.6,
      );
    }),
    variations: 3,
    level: 6,
    fits: [Fit('look', 'storm'), Fit('look', 'desertHeat')],
  ),
  Sfx(
    'place_drip',
    'One drop of water falling into a pool in an echoing place.',
    mono(
      (k) => room(
        mix([
          plink(
            k.r,
            k,
            lo: k.by(const [900.0, 1200.0, 750.0, 1050.0]),
            hi: k.by(const [1000.0, 1300.0, 850.0, 1150.0]),
          ),
          db(thump(k.f(300), t60: 0.02, drop: 1.2), -14),
        ]),
        size: 0.8,
        mix: 0.4,
        tail: 0.9,
      ),
    ),
    variations: 4,
    level: 6,
    fits: [Fit('place', 'cave'), Fit('place', 'sewer')],
  ),
  Sfx(
    'place_bird_call',
    'One bird calling: a short phrase of whistles.',
    mono(
      (k) => mix([
        for (final (i, f) in k.by(const [
          [3200.0, 3900.0, 3000.0],
          [4400.0, 4400.0, 3500.0, 3500.0],
          [2600.0, 3400.0],
          [3800.0, 3000.0, 3800.0, 4600.0],
        ]).indexed)
          at(
            i * k.d(k.by(const [0.13, 0.1, 0.2, 0.11])),
            env(
              osc(
                k.d(0.09),
                (t) =>
                    k.f(f) *
                    (1 + 0.25 * t / 0.09) *
                    (1 + 0.03 * math.sin(2 * math.pi * 45 * t)),
              ),
              [0, 0, 0.015, 1, k.d(0.06), 0.8, k.d(0.09), 0],
            ),
          ),
      ]),
    ),
    variations: 4,
    level: 6,
    fits: [Fit('look', 'clearDay'), Fit('look', 'dawnMist')],
  ),
  Sfx(
    'place_owl',
    'An owl at night: soft hollow hoots.',
    mono((k) {
      final hz = k.by(const [370.0, 330.0, 410.0]);
      Sig hoot(double d) => env(
        mix([
          osc(
            k.d(d),
            (t) => k.f(hz) * (1 + 0.04 * math.sin(math.pi * t / k.d(d))),
          ),
          db(osc(k.d(d), k.f(hz * 2)), -18),
          db(bp(pink(k.d(d), k.r), k.f(hz * 2), q: 2), -6),
        ]),
        [0, 0, k.d(d) * 0.25, 1, k.d(d) * 0.7, 0.8, k.d(d), 0],
      );
      final t = k.by(const [
        [0.0, 0.3, 0.55, 1.0],
        [0.0, 0.5, 0.75],
        [0.0, 0.28, 0.9],
      ]);
      return room(
        mix([
          for (final (i, s) in t.indexed)
            at(k.d(s), hoot(i == t.length - 1 ? 0.5 : 0.2)),
        ]),
        size: 0.6,
        mix: 0.2,
        tail: 0.6,
      );
    }),
    variations: 3,
    level: 4,
    tags: {'voice': true},
    fits: [Fit('look', 'moonlight'), Fit('look', 'spookyGreen')],
  ),
  Sfx(
    'place_crow',
    'A crow: two or three hoarse caws.',
    mono((k) {
      final hz = k.by(const [520.0, 460.0, 580.0]);
      Sig caw() => env(
        throat(
          k,
          0.22,
          path([0, hz, 0.05, hz * 1.2, 0.22, hz * 0.85]),
          const [(1200.0, 3.0, 1.0), (2300.0, 4.0, 0.9), (3400.0, 4.0, 0.4)],
          rough: 0.9,
          breath: 0.3,
          jitter: 0.1,
        ),
        [0, 0, 0.015, 1, k.d(0.15), 0.8, k.d(0.22), 0],
      );
      return mix([
        for (var i = 0; i < k.by(const [2, 3, 2]); i++)
          at(i * k.d(k.by(const [0.34, 0.3, 0.4])), caw()),
      ]);
    }),
    variations: 3,
    level: 6,
    tags: {'voice': true},
    fits: [Fit('look', 'overcast'), Fit('look', 'bloodMoon')],
  ),
  Sfx(
    'place_wolf_howl',
    'A wolf howling far away: the note climbing, holding and falling.',
    mono((k) {
      final hz = k.by(const [400.0, 350.0, 450.0]);
      final sec = k.by(const [2.0, 2.3, 1.8]);
      return room(
        env(
          throat(
            k,
            sec,
            path([
              0,
              hz * 0.7,
              sec * 0.25,
              hz,
              sec * 0.75,
              hz * 1.04,
              sec,
              hz * 0.75,
            ]),
            const [(600.0, 4.0, 1.0), (1100.0, 5.0, 0.6), (2400.0, 5.0, 0.15)],
            breath: 0.06,
            jitter: 0.015,
          ),
          [0, 0, k.d(0.25), 1, k.d(sec * 0.75), 0.9, k.d(sec), 0],
        ),
        size: 0.8,
        mix: 0.35,
        tail: 0.8,
      );
    }),
    variations: 3,
    level: 4,
    maxSeconds: 3.6,
    tags: {'voice': true},
    fits: [Fit('look', 'moonlight'), Fit('look', 'bloodMoon')],
  ),
];
