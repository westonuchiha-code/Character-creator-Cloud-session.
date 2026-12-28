// Cars. An engine is a row of bangs: each cylinder fires in turn into
// the exhaust pipe, which rings at its own notes. Few slow bangs are a
// lumpy idle; many fast ones run together into a roar. Three cylinders
// fire unevenly (the off-beat burble of a small car), four evenly; a
// turbo smooths the bangs and whistles over them; an electric motor
// has no bangs at all, only a whine that climbs.
//
// Engine loops are made at fixed revs and hold a whole number of
// engine turns, so they join exactly. A game plays the loop nearest
// the car's revs, speeds it up or down to match (rate = revs / the
// loop's `rpm`) and fades to the next one as the revs pass it.
import 'dart:math' as math;
import 'dart:typed_data';

import '../analysis.dart' show peakOf;
import '../dsp.dart';
import '../sound.dart';
import 'battle.dart' show clack, lean, metalHit;
import 'common.dart';
import 'magic.dart' show flutter;
import 'place.dart' show round;

const _xf = 0.3;

/// What one kind of engine sounds like.
class Eng {
  const Eng(
    this.id,
    this.cyl,
    this.pipe,
    this.gains, {
    this.rasp = 1,
    this.grit = 0.6,
    this.turbo = false,
    this.top = 7000,
  });

  /// The `soundClass` a car's export gives its engine.
  final String id;
  final int cyl;

  /// The exhaust's notes: (hz, ring seconds, gain).
  final List<(double, double, double)> pipe;

  /// How hard each cylinder is heard: uneven is lumpy.
  final List<double> gains;
  final double rasp, grit, top;
  final bool turbo;
}

const triple = Eng(
  'triple',
  3,
  [(82, 0.08, 1), (172, 0.06, 0.9), (355, 0.04, 0.55), (830, 0.025, 0.3)],
  [1, 0.7, 0.86],
  rasp: 0.9,
  grit: 0.5,
  top: 7000,
);
const tripleTurbo = Eng(
  'tripleTurbo',
  3,
  [(66, 0.09, 1), (136, 0.07, 0.9), (285, 0.04, 0.35), (610, 0.02, 0.12)],
  [1, 0.76, 0.9],
  rasp: 0.6,
  grit: 0.6,
  turbo: true,
  top: 7000,
);
const fourTurbo = Eng(
  'fourTurbo',
  4,
  [(108, 0.06, 1), (236, 0.05, 0.95), (515, 0.035, 0.7), (1240, 0.02, 0.4)],
  [1, 0.9, 0.96, 0.87],
  rasp: 1.3,
  grit: 0.9,
  turbo: true,
  top: 7500,
);

void _stamp(Sig out, Sig g, double t, double gain, bool loop) {
  final n = out.length;
  final p = samples(math.max(0, t));
  for (var i = 0; i < g.length; i++) {
    var j = p + i;
    if (j >= n) {
      if (!loop) break;
      j %= n;
    }
    out[j] += g[i] * gain;
  }
}

/// Seconds of a loop holding a whole number of engine turns near
/// [about] seconds at [rpm].
double engineLoopLength(double rpm, [double about = 1.5]) =>
    (about * rpm / 120).round() * 120 / rpm;

/// A piston engine running for [sec] seconds at [rpm] (revs a minute
/// over time). [throttle] 0..1: how hard it is being driven.
Sig engine(
  Knobs k,
  Eng e,
  double sec,
  Curve rpm, {
  bool loop = false,
  double throttle = 0.6,
}) {
  final n = samples(sec);
  final low = Float64List(n), high = Float64List(n);
  final bang = [
    for (var c = 0; c < e.cyl; c++)
      ring(0.11, [
        for (final m in e.pipe.take(2))
          Mode(k.f(m.$1 * (1 + 0.025 * (c - 1))), m.$2, m.$3),
      ], k.r),
  ];
  final edge = [
    for (var c = 0; c < e.cyl; c++)
      ring(0.06, [
        for (final m in e.pipe.skip(2))
          Mode(k.f(m.$1 * (1 + 0.03 * (c - 1))), m.$2, m.$3),
      ], k.r),
  ];
  final spit = [
    for (var i = 0; i < 6; i++) decay(lp(white(0.02, k.r), k.f(2600)), 0.004),
  ];
  final tap = [
    for (var i = 0; i < 4; i++)
      tick(k.r, hz: k.f(k.r.range(3200, 5200)), ms: 1.2),
  ];
  double u(double t) => (rpm(t) / e.top).clamp(0.0, 1.2);
  var t = 0.0;
  final fixed = loop ? (sec * rpm(0) * e.cyl / 120).round() : -1;
  for (var i = 0; loop ? i < fixed : t < sec; i++) {
    final r = math.max(rpm(t), 150.0);
    final dt = 120 / (r * e.cyl);
    final c = i % e.cyl;
    final g = e.gains[c] * (1 + (k.r.u() - 0.5) * 0.18) / math.sqrt(r / 900);
    final at = t + dt * (k.r.u() - 0.5) * 0.04;
    final hard = 0.6 + 1.4 * u(t) * (0.4 + 0.6 * throttle);
    _stamp(low, bang[c], at, g, loop);
    _stamp(high, edge[c], at, g * hard, loop);
    _stamp(high, spit[k.r.i(6)], at, g * hard * e.rasp * 0.9, loop);
    _stamp(high, tap[k.r.i(4)], at + dt * 0.5, 0.05 * (0.5 + u(t)), loop);
    t += dt;
  }
  final m = sec + (loop ? _xf : 0);
  Sig joined(Sig x) => loop ? seamless(x, _xf) : x;
  final air = joined(
    shape(
      bp(pink(m, k.r), (t) => k.f(320 + 1300 * u(t)), q: 0.7),
      (t) => (0.15 + u(t)) * (0.5 + throttle),
    ),
  );
  final layers = [low, high, db(air, -3)];
  if (e.turbo) {
    final f = loop
        ? ((double _) => (k.f(1500 + rpm(0) * 0.55) * sec).round() / sec)
        : (double t) => k.f(1500 + rpm(t) * 0.55);
    layers.add(
      joined(
        shape(
          mix([db(osc(m, f), -8), bp(white(m, k.r), f, q: 14)]),
          (t) => 0.28 * u(t) * u(t) * (0.4 + throttle),
        ),
      ),
    );
  }
  var x = mix(layers);
  x = gain(x, 1 / math.max(peakOf(x), 1e-6));
  x = drive(x, e.grit);
  Sig tone(Sig s) => shelfLow(s, 260, -11);
  return loop ? round(x, tone) : tone(x);
}

/// An electric motor: a pure whine that follows the revs, its gears
/// singing above it.
Sig eMotor(
  Knobs k,
  double sec,
  Curve rpm, {
  bool loop = false,
  double throttle = 0.6,
}) {
  final m = sec + (loop ? _xf : 0);
  Curve f(double per) => loop
      ? ((_) => (k.f(rpm(0) / 60 * per) * sec).round() / sec)
      : (t) => k.f(rpm(t) / 60 * per);
  double u(double t) => (rpm(t) / 9000).clamp(0.0, 1.2);
  final tones = shape(
    mix([
      osc(sec, f(8), wave: Wave.tri),
      db(osc(sec, f(16.03)), -8),
      db(osc(sec, f(24)), -14),
    ]),
    (t) => 0.5 + 0.5 * throttle,
  );
  final gears = shape(
    mix([osc(sec, f(31)), db(osc(sec, f(62.2)), -10)]),
    (t) => 0.1 + 0.5 * u(t),
  );
  final hum = seamlessIf(
    loop,
    shape(
      bp(pink(m, k.r), (t) => k.f(500 + 1500 * u(t)), q: 0.7),
      (t) => 0.5 + 2.0 * u(t),
    ),
  );
  final inverter = db(
    osc(sec, loop ? (7800 * sec).round() / sec : 7800.0),
    -32,
  );
  return mix([tones, db(gears, -6), db(hum, -4), inverter]);
}

Sig seamlessIf(bool loop, Sig x) => loop ? seamless(x, _xf) : x;

Sfx _engineLoop(Eng e, int rpm, {double level = 0, double throttle = 0.6}) =>
    Sfx(
      'car_engine_${_snake(e.id)}_${rpm}_loop',
      '${_engineName[e.id]} at $rpm rpm (loop).',
      mono(
        (k) => engine(
          k,
          e,
          engineLoopLength(rpm.toDouble()),
          (_) => rpm.toDouble(),
          loop: true,
          throttle: throttle,
        ),
      ),
      variations: 1,
      loop: true,
      level: level,
      tags: {'engine': e.id, 'rpm': rpm, 'rhythm': true},
      fits: [Fit('car', e.id), Fit('car', 'engine')],
    );

Sfx _motorLoop(int rpm, {double level = 0}) => Sfx(
  'car_engine_electric_${rpm}_loop',
  'An electric motor at $rpm rpm (loop).',
  mono((k) => eMotor(k, 1.5, (_) => rpm.toDouble(), loop: true)),
  variations: 1,
  loop: true,
  level: level,
  tags: {'engine': 'electric', 'rpm': rpm},
  fits: [Fit('car', 'electric'), Fit('car', 'engine')],
);

String _snake(String s) =>
    s.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
const _engineName = {
  'triple': 'A small three-cylinder engine',
  'tripleTurbo': 'A turbocharged three-cylinder engine',
  'fourTurbo': 'A turbocharged four-cylinder engine',
};

Sfx _c(
  String name,
  String about,
  Sig Function(Knobs k) f,
  List<Fit> fits, {
  int takes = 3,
  double level = 0,
  Map<String, Object> tags = const {},
  double? max,
}) => Sfx(
  'car_$name',
  about,
  mono(f),
  variations: takes,
  level: level,
  fits: fits,
  tags: tags,
  maxSeconds: max,
);

Sfx _cl(
  String name,
  String about,
  Sig Function(Knobs k) f,
  List<Fit> fits, {
  double level = 0,
  bool rhythm = false,
}) => Sfx(
  'car_${name}_loop',
  about,
  mono(f),
  variations: 1,
  loop: true,
  level: level,
  fits: fits,
  tags: {if (rhythm) 'rhythm': true},
);

Sig _joined(double len, Sig Function(double n) make) =>
    seamless(make(len + _xf), _xf);

/// Sheet metal folding: a hard hit, then crumpling.
Sig crumple(Knobs k, double sec, int count, {double lo = 300}) => mix([
  metalHit(k, lo: lo, hi: 6000, t60: 0.3, count: 14),
  scatter(
    k.d(sec),
    count,
    k.r,
    (r, t) => gain(
      mix([
        burst(r, 0.02, lo: k.f(r.range(500, 1500)), hi: k.f(7000), tau: 0.005),
        db(ring(0.08, [Mode(k.f(r.range(400, 1800)), 0.05, 1)], r), -4),
      ]),
      math.exp(-t / (k.d(sec) * 0.4)) * r.range(0.3, 1),
    ),
  ),
]);

/// Bits of glass falling.
Sig tinkle(Knobs k, double sec, int count) =>
    scatter(k.d(sec), count, k.r, (r, t) {
      final f = k.f(r.range(2500, 8000));
      return gain(
        ring(0.12, [
          Mode(f, r.range(0.03, 0.1), 1),
          Mode(f * 1.47, 0.04, 0.6),
          Mode(f * 2.3, 0.03, 0.4),
        ], r),
        math.exp(-t / (k.d(sec) * 0.5)) * r.range(0.2, 1),
      );
    });

/// A horn: reeds buzzing into a metal trumpet.
Sig horn(Knobs k, double sec, List<double> notes, {double bright = 2200}) {
  final d = k.d(sec);
  return env(
    mix([
      bp(
        mix([
          for (final n in notes)
            osc(d, k.f(k.r.jit(n, 0.004)), wave: Wave.pulse),
        ]),
        k.f(bright),
        q: 1.2,
      ),
      db(
        lp(
          mix([for (final n in notes) osc(d, k.f(n), wave: Wave.saw)]),
          k.f(bright * 1.5),
        ),
        -6,
      ),
    ]),
    [0, 0, 0.012, 1, d - 0.03, 1, d, 0],
  );
}

final List<Sfx> carSounds = [
  // --- Engines: loops at fixed revs --------------------------------------------------
  _engineLoop(triple, 900, level: -4, throttle: 0.2),
  _engineLoop(triple, 2500, level: -1),
  _engineLoop(triple, 4500, level: 1, throttle: 0.8),
  _engineLoop(triple, 6500, level: 2, throttle: 1),
  _engineLoop(tripleTurbo, 900, level: -4, throttle: 0.2),
  _engineLoop(tripleTurbo, 2500, level: -1),
  _engineLoop(tripleTurbo, 4500, level: 1, throttle: 0.8),
  _engineLoop(tripleTurbo, 6500, level: 2, throttle: 1),
  _engineLoop(fourTurbo, 850, level: -4, throttle: 0.2),
  _engineLoop(fourTurbo, 2500, level: -1),
  _engineLoop(fourTurbo, 4500, level: 1, throttle: 0.8),
  _engineLoop(fourTurbo, 7000, level: 2, throttle: 1),
  _motorLoop(1000, level: -6),
  _motorLoop(3000, level: -3),
  _motorLoop(6000, level: -1),
  _motorLoop(9000),
  // --- Engines: single sounds --------------------------------------------------------
  _c(
    'engine_start',
    'Starting a petrol engine: the starter turning it over, the catch, and it settling to idle.',
    (k) {
      final e = k.by(const [triple, fourTurbo, tripleTurbo]);
      final crank = k.d(k.by(const [0.6, 0.45, 0.75]));
      final run = k.d(1.1);
      return mix([
        env(
          tremolo(
            mix([
              bp(osc(crank, k.f(150), wave: Wave.saw), k.f(900), q: 1.5),
              db(bp(white(crank, k.r), k.f(2400), q: 2), -10),
            ]),
            k.by(const [7.5, 9.0, 6.5]),
            0.7,
          ),
          [0, 0, 0.03, 1, crank - 0.05, 1, crank, 0],
        ),
        at(
          crank - 0.08,
          env(
            engine(
              k,
              e,
              run,
              (t) => t < 0.25
                  ? 500 + 5200 * t
                  : 1800 - 900 * math.min(1, (t - 0.25) / 0.5),
              throttle: 0.5,
            ),
            [0, 0, 0.06, 1, run - 0.3, 0.8, run, 0],
          ),
        ),
      ]);
    },
    [
      Fit('car', 'engine'),
      Fit('car', 'triple'),
      Fit('car', 'fourTurbo'),
      Fit('car', 'tripleTurbo'),
    ],
    level: 1,
  ),
  _c(
    'engine_start_electric',
    'Switching on an electric car: a relay, and the electronics humming up, ready.',
    (k) => mix([
      clack(k, 1400, t60: 0.02),
      at(
        0.06,
        env(
          mix([
            osc(
              k.d(0.7),
              slide(k.f(k.by(const [300.0, 260.0])), k.f(900), k.d(0.7)),
            ),
            db(osc(k.d(0.7), slide(k.f(1200), k.f(3600), k.d(0.7))), -12),
          ]),
          [0, 0, 0.05, 1, k.d(0.5), 0.7, k.d(0.7), 0],
        ),
      ),
    ]),
    [Fit('car', 'electric')],
    takes: 2,
    level: -3,
  ),
  _c(
    'engine_stop',
    'Switching a petrol engine off: it stumbles through its last turns and shudders still.',
    (k) {
      final e = k.by(const [triple, fourTurbo]);
      final sec = k.d(k.by(const [0.8, 0.7]));
      return env(
        engine(k, e, sec, (t) => 900 - 700 * (t / sec), throttle: 0.1),
        [0, 0.8, 0.05, 1, sec * 0.7, 0.7, sec, 0],
      );
    },
    [Fit('car', 'engine')],
    takes: 2,
    level: -2,
  ),
  _c(
    'rev_triple',
    'A three-cylinder engine revved: one blip of the throttle.',
    (k) {
      final sec = k.d(k.by(const [1.1, 1.3, 0.9]));
      final top = k.by(const [5200.0, 6200.0, 4200.0]);
      return env(
        engine(
          k,
          triple,
          sec,
          (t) =>
              1000 +
              (top - 1000) *
                  math.pow(math.sin(math.pi * math.min(1, t / sec)), 1.4),
          throttle: 0.9,
        ),
        [0, 0, 0.04, 1, sec - 0.15, 0.8, sec, 0],
      );
    },
    [Fit('car', 'triple')],
    level: 2,
  ),
  _c(
    'rev_triple_turbo',
    'A turbo three-cylinder revved: the blip, with the turbo whistling up after it.',
    (k) {
      final sec = k.d(k.by(const [1.1, 1.3, 0.9]));
      final top = k.by(const [5400.0, 6400.0, 4400.0]);
      return env(
        engine(
          k,
          tripleTurbo,
          sec,
          (t) =>
              1000 +
              (top - 1000) *
                  math.pow(math.sin(math.pi * math.min(1, t / sec)), 1.4),
          throttle: 0.9,
        ),
        [0, 0, 0.04, 1, sec - 0.15, 0.8, sec, 0],
      );
    },
    [Fit('car', 'tripleTurbo')],
    level: 2,
  ),
  _c(
    'rev_four_turbo',
    'A turbo four-cylinder revved hard: a rasping bark.',
    (k) {
      final sec = k.d(k.by(const [1.1, 1.3, 0.9]));
      final top = k.by(const [6000.0, 7000.0, 5000.0]);
      return env(
        engine(
          k,
          fourTurbo,
          sec,
          (t) =>
              1000 +
              (top - 1000) *
                  math.pow(math.sin(math.pi * math.min(1, t / sec)), 1.4),
          throttle: 1,
        ),
        [0, 0, 0.04, 1, sec - 0.15, 0.8, sec, 0],
      );
    },
    [Fit('car', 'fourTurbo')],
    level: 3,
  ),
  // --- Turbo, boost, exhaust ---------------------------------------------------------
  _c(
    'turbo_spool',
    'A turbo spinning up: a whistle climbing as the boost builds.',
    (k) {
      final sec = k.d(k.by(const [1.0, 1.3, 0.8]));
      final f = slide(
        k.f(k.by(const [2200.0, 1900.0, 2600.0])),
        k.f(7200),
        sec,
      );
      return swell(
        mix([
          db(osc(sec, f), -6),
          bp(white(sec, k.r), f, q: 10),
          db(bp(pink(sec, k.r), k.f(1200), q: 0.6), 0),
        ]),
        peakAt: 0.85,
        sharp: 1.5,
      );
    },
    [Fit('car', 'turbo'), Fit('car', 'intercooler')],
    level: -2,
  ),
  _c(
    'blow_off',
    'A turbo letting its pressure go when the throttle shuts: a sharp fluttering "pssh".',
    (k) {
      final sec = k.d(k.by(const [0.4, 0.5, 0.32]));
      return decay(
        tremolo(
          mix([
            bp(
              white(sec, k.r),
              k.f(k.by(const [3600.0, 3100.0, 4200.0])),
              q: 0.7,
            ),
            db(bp(pink(sec, k.r), k.f(1100), q: 0.8), 6),
          ]),
          slide(k.by(const [38.0, 30.0, 46.0]), 16, sec),
          0.75,
          wave: Wave.saw,
        ),
        sec * 0.3,
        attack: 0.004,
      );
    },
    [Fit('car', 'turbo'), Fit('car', 'tripleTurbo'), Fit('car', 'fourTurbo')],
  ),
  _c(
    'boost',
    'A shot of boost: the valve snapping open, gas rushing and the engine surging on it.',
    (k) {
      final sec = k.d(k.by(const [1.3, 1.6]));
      return mix([
        clack(k, 2200, t60: 0.02),
        swell(
          bp(white(sec, k.r), slide(k.f(2500), k.f(6500), sec), q: 0.8),
          peakAt: 0.15,
          sharp: 1.2,
        ),
        db(
          swell(
            lean(
              engine(
                k,
                fourTurbo,
                sec,
                (t) => 4000 + 3000 * (t / sec),
                throttle: 1,
              ),
              -4,
            ),
            peakAt: 0.5,
            sharp: 1.2,
          ),
          2,
        ),
        db(
          swell(
            bp(pink(sec, k.r), slide(k.f(300), k.f(1400), sec), q: 0.8),
            peakAt: 0.6,
          ),
          8,
        ),
      ]);
    },
    [Fit('car', 'turbo'), Fit('car', 'exhaust')],
    takes: 2,
    level: 3,
  ),
  _c(
    'backfire',
    'The exhaust backfiring: one or more flat bangs out of the tailpipe.',
    (k) {
      Sig bang(double g) => gain(
        lean(
          mix([
            burst(k.r, 0.16, lo: k.f(400), hi: k.f(7000), tau: 0.03),
            thump(k.f(k.r.jit(120, 0.1)), t60: 0.14, drop: 1.8),
            db(
              ring(0.12, [
                Mode(k.f(k.r.jit(330, 0.08)), 0.2, 1),
                Mode(k.f(k.r.jit(780, 0.08)), 0.12, 0.6),
              ], k.r),
              -4,
            ),
          ]),
          -5,
        ),
        g,
      );
      final t = k.by(const [
        [0.0],
        [0.0, 0.09, 0.2],
        [0.0, 0.13],
        [0.0, 0.06, 0.11, 0.19, 0.3],
      ]);
      return crunch(
        mix([
          for (final (i, s) in t.indexed)
            at(k.d(s), bang(i == 0 ? 1 : k.r.range(0.4, 0.8))),
        ]),
        0.3,
      );
    },
    [Fit('car', 'exhaust')],
    takes: 4,
    level: 4,
  ),
  // --- Gears and controls ------------------------------------------------------------
  _c(
    'gear_shift',
    'Changing gear: the lever knocking out of one gear and into the next.',
    (k) => mix([
      clack(k, k.by(const [900.0, 800.0, 1000.0]), t60: 0.025, low: 0.5),
      at(
        k.d(k.by(const [0.11, 0.14, 0.09])),
        mix([
          clack(k, 700, t60: 0.03, low: 0.8),
          db(decay(bp(pink(0.05, k.r), k.f(1800), q: 1), 0.012), -4),
        ]),
      ),
    ]),
    [Fit('car', 'gear')],
  ),
  _c('gear_grind', 'A missed gear: the teeth grating before they catch.', (k) {
    final sec = k.d(k.by(const [0.35, 0.45, 0.28]));
    return mix([
      env(
        tremolo(
          mix([
            bp(white(sec, k.r), k.f(1900), q: 2),
            db(
              osc(sec, k.f(k.by(const [410.0, 360.0, 470.0])), wave: Wave.saw),
              -6,
            ),
          ]),
          k.by(const [85.0, 70.0, 100.0]),
          0.9,
          wave: Wave.square,
        ),
        [0, 0, 0.01, 1, sec - 0.03, 0.9, sec, 0],
      ),
      at(sec, clack(k, 700, t60: 0.03, low: 0.8)),
    ]);
  }, [Fit('car', 'gear')]),
  _c(
    'handbrake',
    'Pulling the handbrake: the ratchet clicking up.',
    (k) => mix([
      for (var i = 0; i < k.by(const [5, 6, 4]); i++)
        at(
          k.d(i * k.by(const [0.045, 0.038, 0.055]) * (1 + 0.08 * i)),
          gain(clack(k, 1700 + 60.0 * i, t60: 0.015), 0.7 + 0.06 * i),
        ),
    ]),
    [Fit('car', 'brake')],
    level: -2,
  ),
  _cl(
    'indicator',
    'The indicator (loop): the relay going tick, tock.',
    (k) {
      const len = 0.72;
      final x = silence(len);
      _stamp(x, clack(k, 2100, t60: 0.012), 0, 1, true);
      _stamp(x, clack(k, 1500, t60: 0.014), len / 2, 0.85, true);
      return x;
    },
    [Fit('car', 'indicator')],
    level: -13.5,
    rhythm: true,
  ),
  _cl(
    'reverse_beep',
    'A van or truck backing up (loop): the warning beeper.',
    (k) {
      const len = 0.9;
      final f = (k.f(1250) * 0.45).round() / 0.45;
      return join([
        env(mix([osc(0.45, f, wave: Wave.square), db(osc(0.45, f * 2), -6)]), [
          0,
          0,
          0.004,
          1,
          0.44,
          1,
          0.45,
          0,
        ]),
        silence(len - 0.45),
      ]);
    },
    [Fit('car', 'reverse')],
    level: -3,
    rhythm: true,
  ),
  _c(
    'lock',
    'Locking the car with the key fob: two chirps and the locks dropping.',
    (k) => mix([
      for (final t in k.by(const [
        [0.0, 0.13],
        [0.0],
      ]))
        at(
          t,
          env(osc(0.06, k.f(k.by(const [2400.0, 2100.0])), wave: Wave.square), [
            0,
            0,
            0.003,
            0.5,
            0.05,
            0.5,
            0.06,
            0,
          ]),
        ),
      at(0.05, clack(k, 600, t60: 0.03, low: 1)),
    ]),
    [Fit('car', 'door')],
    takes: 2,
    level: -3,
  ),
  // --- Horns -------------------------------------------------------------------------
  _c(
    'horn',
    'A car horn: two notes together, flat and loud.',
    (k) {
      final t = k.by(const [
        [0.0, 0.45],
        [0.0, 0.16, 0.22, 0.4],
        [0.0, 0.9],
      ]);
      return mix([
        for (var i = 0; i < t.length; i += 2)
          at(
            k.d(t[i]),
            horn(k, t[i + 1] - t[i] - (i + 2 < t.length ? 0.06 : 0), const [
              415,
              510,
            ]),
          ),
      ]);
    },
    [
      Fit('car', 'hotHatch'),
      Fit('car', 'retroCoupe'),
      Fit('car', 'roadster'),
      Fit('car', 'gullwingCoupe'),
      Fit('car', 'tallWagon'),
    ],
    level: 2,
    tags: {'fixedPitch': true},
  ),
  _c(
    'horn_small',
    'A small car or scooter horn: one thin high "meep".',
    (k) => horn(k, k.by(const [0.3, 0.45, 0.2]), [
      k.by(const [640.0, 600.0, 690.0]),
    ], bright: 3000),
    [
      Fit('car', 'keiTruck'),
      Fit('car', 'keiVan'),
      Fit('car', 'microVan'),
      Fit('ride', 'scooter'),
    ],
    tags: {'fixedPitch': true},
  ),
  _c(
    'horn_truck',
    'A truck horn: two low notes with a lot of air behind them.',
    (k) => mix([
      horn(k, k.by(const [0.9, 1.3]), const [155, 196], bright: 900),
      db(
        env(bp(pink(k.d(k.by(const [0.9, 1.3])), k.r), k.f(1200), q: 0.6), [
          0,
          0,
          0.05,
          1,
          k.d(0.8),
          1,
          k.d(0.9),
          0,
        ]),
        -4,
      ),
    ]),
    [Fit('car', 'keiTruck'), Fit('car', 'tallWagon')],
    takes: 2,
    level: 3,
    tags: {'fixedPitch': true},
  ),
  // --- Tyres and the road ------------------------------------------------------------
  _cl(
    'tyre_squeal',
    'Tyres sliding on tarmac (loop): a long howling squeal.',
    (k) {
      final len = k.d(1.8);
      return _joined(len, (n) {
        final w = wander(k.r, 6, sec: n + 1);
        double f(double t) => k.f(1250) * (0.9 + 0.25 * w(t));
        return mix([
          flutter(bp(white(n, k.r), f, q: 9), k.r, hz: 50, depth: 0.4),
          db(osc(n, f, wave: Wave.saw), -14),
          db(bp(pink(n, k.r), k.f(700), q: 0.6), 0),
        ]);
      });
    },
    [Fit('car', 'tyres'), Fit('car', 'skid')],
    level: 1,
  ),
  _c(
    'tyre_chirp',
    'Tyres biting for a moment: a short chirp, at a gear change or a hard launch.',
    (k) {
      final sec = k.d(k.by(const [0.22, 0.3, 0.16]));
      final hz = k.by(const [1400.0, 1250.0, 1600.0]);
      return swell(
        mix([
          bp(white(sec, k.r), slide(k.f(hz), k.f(hz * 0.8), sec), q: 8),
          db(bp(pink(sec, k.r), k.f(800), q: 0.7), 0),
        ]),
        peakAt: 0.2,
        sharp: 1,
      );
    },
    [Fit('car', 'tyres')],
  ),
  _cl(
    'skid_gravel',
    'Sliding on gravel (loop): stones spraying and rattling under the car.',
    (k) {
      final len = k.d(1.8);
      final x = _joined(
        len,
        (n) => mix([
          flutter(
            bp(white(n, k.r), k.f(2600), q: 0.5),
            k.r,
            hz: 40,
            depth: 0.5,
          ),
          db(lp(pink(n, k.r), k.f(700)), 4),
        ]),
      );
      for (var i = 0; i < 90; i++) {
        _stamp(
          x,
          tick(k.r, hz: k.f(k.r.range(1200, 5000)), ms: k.r.range(1, 3)),
          k.r.u() * len,
          k.r.range(0.1, 0.6),
          true,
        );
      }
      return x;
    },
    [Fit('ground', 'gravel'), Fit('car', 'skid')],
  ),
  _cl(
    'skid_dirt',
    'Sliding on dirt, sand or mud (loop): a soft heavy tearing with earth thrown up.',
    (k) => _joined(
      k.d(1.8),
      (n) => mix([
        flutter(bp(pink(n, k.r), k.f(900), q: 0.6), k.r, hz: 25, depth: 0.5),
        db(
          flutter(
            bp(white(n, k.r), k.f(3000), q: 0.5),
            k.r,
            hz: 35,
            depth: 0.6,
          ),
          -10,
        ),
        db(lp(pink(n, k.r), k.f(350)), 2),
      ]),
    ),
    [Fit('ground', 'mud'), Fit('ground', 'sand'), Fit('car', 'skid')],
  ),
  _cl(
    'road',
    'Driving at speed (loop): the tyres roaring on the road and the air going past.',
    (k) => _joined(
      k.d(2.4),
      (n) => mix([
        flutter(bp(pink(n, k.r), k.f(650), q: 0.6), k.r, hz: 20, depth: 0.2),
        db(lp(pink(n, k.r), k.f(300)), 2),
        db(
          flutter(bp(white(n, k.r), k.f(2800), q: 0.5), k.r, hz: 5, depth: 0.3),
          -16,
        ),
      ]),
    ),
    [Fit('car', 'tyres')],
    level: -3,
  ),
  _cl(
    'rumble_strip',
    'Running over a rumble strip or kerb (loop): a fast hard drumming through the car.',
    (k) {
      final len = 24 / 36;
      final x = silence(len);
      for (var i = 0; i < 24; i++) {
        _stamp(
          x,
          lean(
            mix([
              thump(k.f(k.r.jit(110, 0.05)), t60: 0.03, drop: 1.4),
              db(
                burst(k.r, 0.015, lo: k.f(500), hi: k.f(3000), tau: 0.004),
                -2,
              ),
            ]),
            -6,
          ),
          i * len / 24,
          k.r.range(0.8, 1),
          true,
        );
      }
      return x;
    },
    [Fit('car', 'tyres')],
    rhythm: true,
  ),
  _c(
    'brake_squeal',
    'Brakes squealing as the car stops hard.',
    (k) {
      final sec = k.d(k.by(const [0.7, 0.9, 0.55]));
      final hz = k.by(const [1900.0, 1650.0, 2200.0]);
      final w = wander(k.r, 25, sec: sec + 1);
      return env(
        mix([
          bp(
            osc(
              sec,
              (t) => k.f(hz) * (1 - 0.06 * t / sec) * (1 + 0.01 * (w(t) - 0.5)),
              wave: Wave.saw,
            ),
            k.f(hz * 2),
            q: 1,
          ),
          db(bp(pink(sec, k.r), k.f(600), q: 0.7), 2),
        ]),
        [0, 0, 0.05, 1, sec * 0.75, 0.8, sec, 0],
      );
    },
    [Fit('car', 'brake')],
    level: -2,
  ),
  _c(
    'splash',
    'Driving through a puddle: water thrown out in a sheet.',
    (k) {
      final sec = k.d(k.by(const [0.7, 0.9, 0.55]));
      return swell(
        mix([
          bp(
            white(sec, k.r),
            slide(k.f(k.by(const [1500.0, 1300.0, 1800.0])), k.f(4500), sec),
            q: 0.5,
          ),
          db(lp(pink(sec, k.r), k.f(800)), 6),
        ]),
        peakAt: 0.12,
        sharp: 1.2,
      );
    },
    [Fit('car', 'tyres')],
    tags: {'broadband': true},
  ),
  _c(
    'pass_by',
    'Another car going past fast: its note rising, then dropping as it goes away.',
    (k) {
      final sec = k.d(k.by(const [1.2, 0.9, 1.5]));
      final hz = k.by(const [240.0, 280.0, 200.0]);
      double f(double t) =>
          k.f(hz) * (1 - 0.14 * _tanh((t - sec * 0.5) / (sec * 0.08)));
      return swell(
        mix([
          lp(osc(sec, f, wave: Wave.saw), (t) => f(t) * 6),
          db(osc(sec, (t) => f(t) * 0.5, wave: Wave.pulse), -6),
          db(bp(pink(sec, k.r), (t) => f(t) * 4, q: 0.6), 8),
        ]),
        peakAt: 0.5,
        sharp: 3,
      );
    },
    [Fit('car', 'engine')],
    level: 1,
  ),
  // --- Knocks and crashes ------------------------------------------------------------
  _c(
    'bump',
    'A light knock: a bumper touching a wall or another car.',
    (k) => lean(
      mix([
        thump(k.f(k.by(const [140.0, 120.0, 160.0])), t60: 0.08, drop: 1.5),
        db(
          ring(0.12, [
            Mode(k.f(k.r.jit(420, 0.08)), 0.14, 1),
            Mode(k.f(k.r.jit(950, 0.08)), 0.1, 0.6),
          ], k.r),
          -2,
        ),
        db(burst(k.r, 0.03, lo: k.f(600), hi: k.f(4000), tau: 0.008), -2),
      ]),
      -6,
    ),
    [Fit('car', 'damage')],
  ),
  _c(
    'crash',
    'A crash: metal folding, and bits of light and trim scattering.',
    (k) => lean(
      mix([
        thump(k.f(k.by(const [90.0, 80.0, 100.0])), t60: 0.15, drop: 1.8),
        crumple(k, k.by(const [0.5, 0.6, 0.4]), k.by(const [14, 18, 11])),
        at(0.05, db(tinkle(k, 0.5, 10), -8)),
      ]),
      -6,
    ),
    [Fit('car', 'damage')],
    level: 4,
  ),
  _c(
    'crash_big',
    'A heavy crash: a deep impact, the body crumpling, glass going and wreckage settling.',
    (k) => lean(
      mix([
        thump(k.f(k.by(const [62.0, 55.0])), t60: 0.3, drop: 2),
        burst(k.r, 0.12, lo: k.f(200), hi: k.f(6000), tau: 0.03),
        crumple(k, k.by(const [1.0, 1.2]), k.by(const [30, 36]), lo: 220),
        at(0.08, db(tinkle(k, 1.0, 26), -6)),
        at(
          k.d(0.9),
          db(metalHit(k, lo: 500, hi: 5000, t60: 0.25, count: 8), -10),
        ),
      ]),
      -7,
    ),
    [Fit('car', 'damage')],
    takes: 2,
    level: 6,
    max: 3,
  ),
  _c(
    'glass',
    'A window or a lamp breaking: the crack and the pieces falling.',
    (k) => mix([
      burst(k.r, 0.03, lo: k.f(1500), hi: k.f(10000), tau: 0.006),
      tinkle(k, k.by(const [0.6, 0.75, 0.45]), k.by(const [22, 28, 16])),
    ]),
    [Fit('car', 'window'), Fit('car', 'headlight'), Fit('car', 'damage')],
    level: 1,
  ),
  _cl(
    'scrape',
    'Scraping along a wall or barrier (loop): metal dragging, grating and shrieking.',
    (k) => _joined(
      k.d(1.6),
      (n) => mix([
        flutter(bp(white(n, k.r), k.f(2300), q: 2), k.r, hz: 55, depth: 0.6),
        db(
          flutter(bp(white(n, k.r), k.f(900), q: 4), k.r, hz: 30, depth: 0.5),
          2,
        ),
        db(
          flutter(bp(pink(n, k.r), k.f(350), q: 1), k.r, hz: 18, depth: 0.5),
          4,
        ),
        db(
          flutter(bp(white(n, k.r), k.f(5200), q: 5), k.r, hz: 70, depth: 0.7),
          -8,
        ),
      ]),
    ),
    [Fit('car', 'damage')],
    level: 2,
  ),
  _c(
    'land',
    'The car landing after a jump: the suspension bottoming, the body thumping and the tyres chirping.',
    (k) => lean(
      mix([
        thump(k.f(k.by(const [75.0, 66.0, 85.0])), t60: 0.16, drop: 1.7),
        db(metalHit(k, lo: 300, hi: 3000, t60: 0.15, count: 8), -8),
        db(decay(bp(pink(0.2, k.r), k.f(900), q: 0.7), 0.05, attack: 0.005), 6),
        at(
          0.03,
          db(
            decay(bp(white(0.15, k.r), k.f(1400), q: 8), 0.04, attack: 0.01),
            0,
          ),
        ),
      ]),
      -7,
    ),
    [Fit('car', 'tyres'), Fit('car', 'damage')],
    level: 3,
  ),
  // --- Doors and lids ----------------------------------------------------------------
  _c(
    'door_open',
    'Opening a car door: the handle and latch letting go.',
    (k) => mix([
      clack(k, k.by(const [1100.0, 980.0, 1250.0]), t60: 0.02),
      at(k.d(0.05), clack(k, 520, t60: 0.035, low: 0.6)),
      at(
        k.d(0.08),
        db(decay(lp(pink(0.2, k.r), k.f(900)), 0.05, attack: 0.03), 2),
      ),
    ]),
    [Fit('car', 'door')],
    level: -3,
  ),
  _c(
    'door_close',
    'Shutting a car door: a solid hollow thud and the latch.',
    (k) => lean(
      mix([
        thump(k.f(k.by(const [100.0, 88.0, 115.0])), t60: 0.1, drop: 1.5),
        db(
          ring(0.15, [
            Mode(k.f(k.r.jit(260, 0.06)), 0.16, 1),
            Mode(k.f(k.r.jit(610, 0.06)), 0.11, 0.6),
            Mode(k.f(k.r.jit(1350, 0.06)), 0.06, 0.3),
          ], k.r),
          -2,
        ),
        clack(k, 900, t60: 0.02),
        db(decay(lp(pink(0.08, k.r), k.f(1200)), 0.015), 2),
      ]),
      -6,
    ),
    [Fit('car', 'door')],
    level: 1,
  ),
  _c(
    'lid_open',
    'Opening the bonnet or the boot: the catch popping and the struts lifting it.',
    (k) => mix([
      clack(k, k.by(const [800.0, 700.0, 900.0]), t60: 0.03, low: 0.6),
      at(
        k.d(0.1),
        db(
          swell(
            bp(
              white(k.d(0.5), k.r),
              slide(k.f(1800), k.f(2600), k.d(0.5)),
              q: 2,
            ),
            peakAt: 0.3,
          ),
          -10,
        ),
      ),
      at(
        k.d(0.12),
        db(swell(lp(pink(k.d(0.45), k.r), k.f(700)), peakAt: 0.4), 0),
      ),
    ]),
    [Fit('car', 'bonnet'), Fit('car', 'boot')],
    level: -3,
  ),
  _c(
    'lid_close',
    'Dropping the bonnet or the boot shut: a tinny slam.',
    (k) => lean(
      mix([
        thump(k.f(k.by(const [120.0, 105.0, 135.0])), t60: 0.08, drop: 1.5),
        db(
          metalHit(
            k,
            lo: k.by(const [330.0, 290.0, 380.0]),
            hi: 3500,
            t60: 0.22,
            count: 10,
          ),
          -4,
        ),
        clack(k, 1000, t60: 0.02),
      ]),
      -6,
    ),
    [Fit('car', 'bonnet'), Fit('car', 'boot')],
    level: 1,
  ),
  // --- Racing ------------------------------------------------------------------------
  _c(
    'race_beep',
    'A start light coming on: one count of the countdown.',
    (k) => env(
      mix([
        osc(k.d(0.22), k.f(660), wave: Wave.square),
        db(osc(k.d(0.22), k.f(1320)), -8),
      ]),
      [0, 0, 0.004, 0.6, k.d(0.2), 0.6, k.d(0.22), 0],
    ),
    [Fit('ui', 'countdown')],
    takes: 1,
    level: -3,
    tags: {'fixedPitch': true},
  ),
  _c(
    'race_go',
    'The lights going out: go! A longer, higher tone.',
    (k) => env(
      mix([
        osc(k.d(0.7), k.f(1320), wave: Wave.square),
        db(osc(k.d(0.7), k.f(1980)), -8),
        db(osc(k.d(0.7), k.f(660), wave: Wave.tri), -6),
      ]),
      [0, 0, 0.004, 0.6, k.d(0.55), 0.6, k.d(0.7), 0],
    ),
    [Fit('ui', 'countdown')],
    takes: 1,
    level: -2,
    tags: {'fixedPitch': true},
  ),
];

double _tanh(double x) {
  final a = math.exp(x), b = math.exp(-x);
  return (a - b) / (a + b);
}
