// Things: what the Room Creator's objects, the item families and the
// extra car parts do that the world sounds do not cover (phones, taps,
// washers, tools, food, paint, sirens), and the ground made of ice.
// Each comes as itself (`real`) and in versions from other sources
// (the wavetable synth, the analog synth, the AdLib chip, a speech chip, old sound chips),
// named as the designs are.
import 'dart:math' as math;
import 'dart:typed_data';

import '../album/drums.dart' as drums;
import '../dsp.dart';
import '../sound.dart';
import 'common.dart';
import 'designs.dart';
import 'lab.dart';
import 'ui_sets.dart';
import 'voice.dart' show versionAbout;

typedef _Make = Sig Function(Knobs k);

class _Thing {
  const _Thing(
    this.about,
    this.fits,
    this.real, {
    this.cartoon,
    this.glide = 40,
    this.adlib,
    this.patch = 'piano',
    this.word,
    this.hz = 140,
    this.rate = 1.2,
    this.chips = const {},
    this.loop = false,
    this.takes = 1,
    this.level = 0,
    this.group = 'thing',
    this.broad = false,
  });
  final String about, group;
  final List<Fit> fits;
  final _Make real;
  final List<N>? cartoon, adlib;
  final String patch;
  final String? word;
  final double glide, hz, rate, level;

  /// Further versions by set name.
  final Map<String, _Make> chips;
  final bool loop, broad;
  final int takes;
}

Fit _o(String id) => Fit('roomObject', id);
Fit _i(String id) => Fit('item', id);

double _sin(double x) => math.sin(2 * math.pi * x);

/// A loop [len] seconds long whose tones keep whole cycles: [make] gets
/// the length to fill and a tuner that rounds a pitch to fit the loop.
Sig _round(
  Knobs k,
  double len,
  Sig Function(double sec, double Function(double hz) tune) make,
) {
  final n = k.d(len);
  const xf = 0.2;
  // Cut to length: a last beat ringing on must not stretch the loop.
  return seamless(
    take(make(n + xf, (hz) => math.max(1, (k.f(hz) * n).round()) / n), n + xf),
    xf,
  );
}

/// Noise that belongs in a loop: steady, so its join cannot be heard.
Sig _bed(Knobs k, double sec, double hz, {double q = 0.8}) =>
    bp(pink(sec, k.r), k.f(hz), q: q);

/// Events on a steady beat in a loop, each made fresh: [per] seconds
/// apart in a loop [sec] long.
Sig _beat(double sec, double per, Sig Function(int i) hit) => mix([
  silence(sec),
  for (var i = 0; i * per < sec - 0.001; i++) at(i * per, hit(i)),
]);

/// A small hard part knocking: metal, plastic or wood by its [q]-like
/// ring time.
Sig _knock(Knobs k, double hz, double t60, {double noise = -6}) => mix([
  ring(k.d(t60 * 1.2), barModes(k.f(hz), k.d(t60), count: 4, bright: 0.5)),
  db(tick(k.r, hz: k.f(hz * 2.6), ms: 2), noise),
]);

/// A dull body: a box, a tyre, a padded thing.
Sig _thud(Knobs k, double hz, {double grit = -6}) => mix([
  thump(k.f(hz), t60: k.d(0.1), drop: 1.7),
  db(
    burst(k.r, k.d(0.07), lo: k.f(hz * 1.5), hi: k.f(hz * 12), tau: k.d(0.014)),
    grit,
  ),
]);

/// A squeak of a dry hinge or a wheel: a stick-slip tone sliding.
Sig _squeak(Knobs k, double sec, double from, double to) => swell(
  bp(
    osc(
      k.d(sec),
      (double t) =>
          k.f(from + (to - from) * t / k.d(sec)) * (1 + 0.012 * _sin(t * 31)),
      wave: Wave.saw,
    ),
    (double t) => k.f((from + (to - from) * t / k.d(sec)) * 2),
    q: 3,
  ),
  peakAt: 0.5,
  sharp: 0.8,
);

/// Water running or poured: many small bubbles over a splashy hiss.
Sig _water(Knobs k, double sec, {double hz = 900, int perSec = 60}) => mix([
  db(bp(white(sec, k.r), k.f(hz * 3.2), q: 0.6), -9),
  scatter(sec, (perSec * sec).round(), k.r, (r, t) {
    final f = hz * r.range(0.5, 2.2);
    return gain(
      decay(osc(0.05, (double x) => k.f(f) * (1 + 7 * x)), 0.008),
      r.range(0.2, 0.9),
    );
  }),
]);

/// A bell with two hammers, as long as [sec].
Sig _ringer(Knobs k, double sec, double hz, double perSec) => mix([
  for (var i = 0; i < sec * perSec; i++)
    at(
      k.d(i / perSec),
      db(
        ring(k.d(0.3), [
          Mode(k.f(i.isEven ? hz : hz * 1.26), k.d(0.28)),
          Mode(k.f((i.isEven ? hz : hz * 1.26) * 2.7), k.d(0.12), 0.4),
        ]),
        i % 3 * -0.7,
      ),
    ),
]);

Sig _hissLoop(Knobs k, double sec, double lo, double hi) =>
    hp(lp(white(sec, k.r), k.f(hi)), k.f(lo));

/// A chip's noise or tone channel holding still, for a chip loop.
_Make _chipLoop(
  String chipId,
  String patch,
  num note, {
  double len = 1.2,
  List<int> arp = const [0],
  double timbre = 0.4,
}) => (k) {
  const xf = 0.2;
  return seamless(
    take(
      chipLine(
        k,
        chipId,
        patch,
        [(note, 0, len + xf + 0.1)],
        from: 0.8,
        to: 0.8,
        arp: arp,
        timbre: timbre,
      ),
      k.d(len) + xf,
    ),
    xf,
  );
};

final Map<String, _Thing> _things = {
  // ------------------------------------------------ ringing and beeping
  'phone_ring': _Thing(
    'A telephone ringing: a bell with two hammers',
    [_o('ctSlimPhone'), _o('ctCordless')],
    (k) => _ringer(k, 0.9, 1450, 21),
    cartoon: const [
      (24, 0, 0.05),
      (28, 0.06, 0.05),
      (24, 0.12, 0.05),
      (28, 0.18, 0.05),
      (24, 0.24, 0.05),
      (28, 0.3, 0.05),
      (24, 0.36, 0.05),
      (28, 0.42, 0.1),
    ],
    glide: 0,
    adlib: const [
      (9, 0, 0.05),
      (13, 0.06, 0.05),
      (9, 0.12, 0.05),
      (13, 0.18, 0.05),
      (9, 0.24, 0.05),
      (13, 0.3, 0.05),
      (9, 0.36, 0.05),
      (13, 0.42, 0.2),
    ],
    patch: 'bell',
    word: 'brring brring',
    hz: 280,
    rate: 1.4,
  ),
  'pager': _Thing(
    'A pager going off: three thin beeps, twice',
    [_o('ctPager')],
    (k) => mix([
      for (final t in const [0.0, 0.12, 0.24, 0.55, 0.67, 0.79])
        at(
          k.d(t),
          db(
            env(osc(k.d(0.07), k.f(2730), wave: Wave.square), [
              0,
              0,
              0.003,
              1,
              k.d(0.062),
              1,
              k.d(0.07),
              0,
            ]),
            -8,
          ),
        ),
    ]),
    chips: {
      'gameboy': (k) => fadeOut(
        chipLine(k, 'gb', 'pulse', const [
          (31, 0, 0.06),
          (31, 0.11, 0.06),
          (36, 0.22, 0.1),
        ], to: 1),
      ),
    },
    word: 'beep beep beep',
    hz: 320,
    rate: 1.7,
  ),
  'camera': _Thing(
    'A camera: the shutter, then the film winding on',
    [_o('ctCompact'), _o('ctDisposable')],
    (k) => mix([
      tick(k.r, hz: k.f(3600), ms: 3),
      at(k.d(0.045), db(_knock(k, 1900, 0.03), -2)),
      at(
        k.d(0.13),
        db(
          swell(
            mix([
              bp(
                osc(k.d(0.45), (double t) => k.f(410 + 90 * t), wave: Wave.saw),
                k.f(2300),
                q: 1.5,
              ),
              scatter(
                k.d(0.45),
                28,
                k.r,
                (r, t) => tick(r, hz: k.f(4200), ms: 1.5),
              ),
            ]),
            peakAt: 0.3,
            sharp: 0.6,
          ),
          -5,
        ),
      ),
    ]),
    cartoon: const [
      (33, 0, 0.02),
      (21, 0.05, 0.02),
      (9, 0.12, 0.05),
      (16, 0.17, 0.2),
    ],
    word: 'click whirr',
    hz: 170,
    rate: 1.7,
  ),
  'computer_start': _Thing(
    'An old computer waking up: a beep, the fan and the drive chattering',
    [_o('sgComputer'), _o('ctAllInOne'), _o('apComputer')],
    (k) => mix([
      db(
        env(osc(k.d(0.14), k.f(1000), wave: Wave.square), [
          0,
          0,
          0.003,
          1,
          k.d(0.13),
          1,
          k.d(0.14),
          0,
        ]),
        -10,
      ),
      db(
        env(
          bp(
            pink(k.d(1.6), k.r),
            (double t) => k.f(260 + 260 * (t / k.d(1.6))),
            q: 0.7,
          ),
          [0, 0, k.d(0.9), 1, k.d(1.3), 0.9, k.d(1.6), 0],
        ),
        -2,
      ),
      at(
        k.d(0.3),
        db(
          scatter(
            k.d(1.1),
            34,
            k.r,
            (r, t) => mix([
              tick(r, hz: k.f(r.range(700, 1500)), ms: 4, q: 3),
              db(thump(k.f(150), t60: 0.03), -5),
            ]),
            density: (t) => (t * 3.1 % 1) < 0.55 ? 1 : 0.08,
          ),
          -3,
        ),
      ),
    ]),
    adlib: const [(3, 0, 0.12), (10, 0.12, 0.12), (15, 0.24, 0.5)],
    patch: 'organ',
    word: 'bee doop',
    hz: 150,
    rate: 1,
  ),
  'keyboard': _Thing(
    'Typing on a keyboard',
    [_o('apKeyBoard'), _o('ctWordPro')],
    (k) => mix([
      for (var i = 0; i < 6; i++)
        at(
          k.d(0.1 * i + k.r.range(0, 0.035)),
          db(
            mix([
              tick(k.r, hz: k.f(k.r.range(2100, 3300)), ms: 3),
              db(ring(0.04, [Mode(k.f(k.r.range(420, 640)), 0.03)]), -5),
              at(0.035, db(tick(k.r, hz: k.f(3800), ms: 2), -9)),
            ]),
            k.r.range(-4, 0),
          ),
        ),
    ]),
    takes: 3,
    word: 'tika tika tak',
    hz: 130,
    rate: 2,
  ),
  'copier': _Thing(
    'A copier: the lamp bar sweeping across and a sheet sliding out',
    [_o('ofCopier')],
    (k) => mix([
      env(
        mix([
          bp(
            osc(
              k.d(0.95),
              (double t) => k.f(180 + 140 * _sin(t / k.d(3.8))),
              wave: Wave.saw,
            ),
            k.f(760),
            q: 1,
          ),
          db(_bed(k, k.d(0.95), 2400), 2),
        ]),
        [0, 0, k.d(0.12), 0.8, k.d(0.8), 0.8, k.d(0.95), 0],
      ),
      at(
        k.d(0.9),
        db(
          swell(bp(white(k.d(0.35), k.r), k.f(3900), q: 0.8), peakAt: 0.4),
          -4,
        ),
      ),
      at(k.d(1.22), db(_thud(k, 210), -5)),
    ]),
    cartoon: const [
      (-12, 0, 0.05),
      (2, 0.05, 0.4),
      (-10, 0.45, 0.3),
      (14, 0.8, 0.04),
    ],
    glide: 350,
    word: 'vvvrrr chunk',
    hz: 90,
    rate: 0.9,
  ),
  'floppy': _Thing(
    'A disk drive reading: the head stepping over the tracks',
    [_o('sgDrive525'), _o('sgFloppy35'), _o('sgDataRecorder')],
    (k) => mix([
      db(_bed(k, k.d(0.95), 420), -10),
      for (final (i, t) in const [
        0.0,
        0.06,
        0.12,
        0.18,
        0.34,
        0.4,
        0.58,
        0.62,
        0.66,
        0.7,
        0.74,
        0.88,
      ].indexed)
        at(
          k.d(t),
          mix([
            ring(0.05, [
              Mode(k.f(i.isEven ? 330.0 : 392.0), 0.045),
              Mode(k.f(1170), 0.02, 0.5),
            ]),
            db(tick(k.r, hz: k.f(2200), ms: 2), -6),
          ]),
        ),
    ]),
    chips: {
      'c64': (k) => fadeOut(
        chipLine(k, 'sid', 'pwm', const [
          (-19, 0, 0.05),
          (-17, 0.06, 0.05),
          (-19, 0.12, 0.05),
          (-14, 0.3, 0.05),
          (-14, 0.36, 0.05),
          (-19, 0.54, 0.1),
        ], to: 0.4),
      ),
    },
    word: 'grunk ka grunk',
    hz: 85,
    rate: 1.4,
  ),
  'radio_tune': _Thing(
    'Turning a radio\'s dial: whistles and hiss between stations',
    [_o('vtValveRadio'), _o('vtTransistor'), _o('vtClockRadio')],
    (k) => mix([
      env(
        bp(
          white(k.d(1.1), k.r),
          (double t) => k.f(1500 + 900 * _sin(t / k.d(0.7))),
          q: 0.8,
        ),
        [
          0,
          0,
          k.d(0.05),
          0.7,
          k.d(0.4),
          0.3,
          k.d(0.6),
          0.9,
          k.d(0.95),
          0.5,
          k.d(1.1),
          0,
        ],
      ),
      db(
        env(
          osc(
            k.d(1.1),
            (double t) => k.f(700 + 1900 * (t / k.d(1.1) * 2 - 1).abs()),
          ),
          [0, 0, k.d(0.2), 0.6, k.d(0.55), 1, k.d(0.8), 0.3, k.d(1.1), 0],
        ),
        -8,
      ),
    ]),
    cartoon: const [
      (31, 0, 0.04),
      (7, 0.04, 0.3),
      (28, 0.34, 0.3),
      (12, 0.64, 0.2),
    ],
    glide: 260,
    word: 'sshhh wee ooh shhh',
    hz: 260,
    rate: 1.1,
  ),
  'meter': _Thing(
    'A test bench instrument switched on: a relay and a tone settling',
    [_o('vtScope'), _o('vtMeter'), _o('vtScopeBench')],
    (k) => mix([
      _knock(k, 900, 0.04),
      at(
        k.d(0.07),
        db(
          env(
            osc(
              k.d(0.6),
              (double t) => k.f(1800 - 800 * (1 - math.exp(-t / k.d(0.12)))),
            ),
            [0, 0, k.d(0.04), 1, k.d(0.35), 0.6, k.d(0.6), 0],
          ),
          -8,
        ),
      ),
    ]),
    chips: {
      'gameboy': (k) => fadeOut(
        chipLine(
          k,
          'gb',
          'wave',
          const [(36, 0, 0.03), (24, 0.03, 0.5)],
          to: 0.4,
          bend: -5,
        ),
      ),
    },
    adlib: const [(12, 0, 0.04), (0, 0.04, 0.5)],
    patch: 'lead',
  ),
  'needle_drop': _Thing(
    'A needle set down on a record: a thump and the crackle of the groove',
    [_o('vrTurntable'), _o('vrAcrylicDeck'), _o('vrRecord')],
    (k) => mix([
      _thud(k, 120, grit: -3),
      at(k.d(0.06), db(_bed(k, k.d(0.95), 2600, q: 0.5), -20)),
      at(
        k.d(0.06),
        env(
          scatter(
            k.d(0.95),
            30,
            k.r,
            (r, t) => gain(
              tick(r, hz: k.f(r.range(1500, 5000)), ms: 1),
              r.range(0.15, 0.7),
            ),
          ),
          [0, 1, k.d(0.7), 1, k.d(0.95), 0.05],
        ),
      ),
    ]),
    chips: {'turntable': (k) => speed(Sig.fromList(drums.shaker()), k.f(0.6))},
    word: 'pff kshh',
    hz: 120,
    rate: 1.3,
  ),
  'clock_tick_loop': _Thing(
    'A wall clock ticking',
    [_o('hmWallClock')],
    (k) => _round(
      k,
      2,
      (sec, tune) => _beat(
        sec,
        k.d(0.5),
        (i) => mix([
          ring(0.06, [
            Mode(k.f(i.isEven ? 1900.0 : 1500.0), 0.05),
            Mode(k.f(i.isEven ? 4300.0 : 3700.0), 0.03, 0.5),
          ]),
          db(tick(k.r, hz: k.f(5000), ms: 1), -6),
        ]),
      ),
    ),
    loop: true,
    level: -8,
    chips: {
      'nes': (k) => _round(
        k,
        2,
        (sec, tune) => _beat(
          sec,
          k.d(0.5),
          (i) => chipLine(k, 'nes', 'noise', [
            (i.isEven ? 20 : 12, 0, 0.03),
          ], to: 0),
        ),
      ),
    },
  ),
  'shrine_bell': _Thing(
    'A small bell at a shrine, struck once',
    [_o('frShrine')],
    (k) => ring(k.d(2.2), [
      Mode(k.f(620), k.d(2.1)),
      Mode(k.f(623), k.d(1.9), 0.7),
      Mode(k.f(1490), k.d(1.2), 0.5),
      Mode(k.f(2610), k.d(0.6), 0.35),
      Mode(k.f(4020), k.d(0.25), 0.2), //
    ]),
    adlib: const [(-3, 0, 1.1)],
    patch: 'bell',
    cartoon: const [(12, 0, 0.5)],
    glide: 0,
    word: 'bong',
    hz: 170,
    rate: 0.7,
  ),

  // ------------------------------------------- doors, chests and books
  'shut': _Thing(
    'A big heavy door shut: the slam and the echo of the hall',
    [Fit('roomObject', 'arch'), Fit('roomObject', 'entry')],
    (k) => mix([
      db(_squeak(k, 0.3, 300, 210), -9),
      at(
        k.d(0.28),
        mix([
          _thud(k, 85, grit: 2),
          _knock(k, 260, 0.12, noise: 0),
          db(
            burst(k.r, k.d(0.8), lo: k.f(120), hi: k.f(1500), tau: k.d(0.16)),
            -8,
          ),
        ]),
      ),
      at(k.d(0.36), db(_knock(k, 900, 0.04), -8)),
    ]),
    cartoon: const [(12, 0, 0.03), (-5, 0.03, 0.12), (-17, 0.18, 0.08)],
    glide: 120,
    adlib: const [(-20, 0, 0.12), (-26, 0.12, 0.3)],
    patch: 'bass',
    word: 'eeerk boom',
    hz: 95,
    rate: 1.5,
    chips: {
      'nes': (k) => fadeOut(
        chipLine(k, 'nes', 'noise', const [
          (4, 0, 0.05),
          (-6, 0.05, 0.3),
        ], to: 0),
      ),
    },
  ),
  'locked': _Thing(
    'A lock that will not give: the handle tried and a chain rattling',
    [Fit('roomObject', 'arch'), _i('trunk'), _i('coffer')],
    (k) => mix([
      for (final t in const [0.0, 0.13])
        at(
          k.d(t),
          mix([_knock(k, 700, 0.05, noise: 0), db(_thud(k, 190), -5)]),
        ),
      at(
        k.d(0.05),
        db(
          scatter(
            k.d(0.4),
            24,
            k.r,
            (r, t) => ring(0.05, [
              Mode(k.f(r.range(2200, 3600)), 0.04),
              Mode(k.f(r.range(4200, 6000)), 0.02, 0.5),
            ]),
            density: (t) => 1 - t / k.d(0.45),
          ),
          -7,
        ),
      ),
    ]),
    takes: 2,
    cartoon: const [(-3, 0, 0.05), (-9, 0.09, 0.09)],
    glide: 0,
    adlib: const [(-9, 0, 0.05), (-9, 0.1, 0.05), (-15, 0.2, 0.14)],
    patch: 'brass',
    word: 'nuh uh',
    hz: 120,
    rate: 1.5,
    chips: {
      'gameboy': (k) => fadeOut(
        chipLine(k, 'gb', 'pulse', const [
          (-5, 0, 0.05),
          (-5, 0.09, 0.05),
          (-11, 0.18, 0.12),
        ], to: 0.3),
      ),
    },
  ),
  'unlock': _Thing(
    'An old heavy lock: the key turned, the tumblers and the bolt drawn',
    [Fit('roomObject', 'arch'), _i('crown'), _i('ring')],
    (k) => mix([
      tick(k.r, hz: k.f(2600), ms: 4),
      at(k.d(0.09), db(_knock(k, 1500, 0.03), -6)),
      at(k.d(0.16), db(_knock(k, 1350, 0.03), -5)),
      at(k.d(0.24), _knock(k, 1100, 0.05)),
      at(
        k.d(0.3),
        db(swell(bp(pink(k.d(0.16), k.r), k.f(1100), q: 1.2), peakAt: 0.6), -8),
      ),
      at(
        k.d(0.45),
        mix([_knock(k, 520, 0.09, noise: 0), db(_thud(k, 170), -4)]),
      ),
    ]),
    cartoon: const [(7, 0, 0.03), (12, 0.08, 0.03), (19, 0.16, 0.1)],
    glide: 8,
    adlib: const [(0, 0, 0.04), (7, 0.08, 0.04), (12, 0.16, 0.25)],
    patch: 'bell',
    word: 'click clunk',
    hz: 150,
    rate: 1.6,
    chips: {
      'gameboy': (k) => fadeOut(
        chipLine(k, 'gb', 'pulse', const [
          (12, 0, 0.04),
          (19, 0.06, 0.04),
          (24, 0.12, 0.14),
        ], to: 0.3),
      ),
    },
  ),
  'knock': _Thing(
    'An iron ring knocked on a big door',
    [Fit('roomObject', 'arch'), Fit('roomObject', 'entry')],
    (k) => mix([
      for (final t in const [0.0, 0.27, 0.54])
        at(
          k.d(t),
          mix([
            _knock(k, 780, 0.07, noise: 0),
            db(_thud(k, 120), 0),
            db(
              ring(
                k.d(0.2),
                barModes(k.f(210), k.d(0.16), count: 3, bright: 0.4),
              ),
              -3,
            ),
          ]),
        ),
    ]),
    cartoon: const [
      (-3, 0, 0.04),
      (4, 0.04, 0.03),
      (-3, 0.19, 0.04),
      (4, 0.23, 0.03),
      (-3, 0.38, 0.04),
      (9, 0.42, 0.06),
    ],
    glide: 0,
    adlib: const [(-14, 0, 0.06), (-14, 0.18, 0.06), (-14, 0.36, 0.1)],
    word: 'knock knock',
    hz: 130,
    rate: 1.7,
    chips: {
      'nes': (k) => fadeOut(
        chipLine(k, 'nes', 'noise', const [
          (2, 0, 0.04),
          (2, 0.18, 0.04),
          (2, 0.36, 0.06),
        ], to: 0),
      ),
    },
  ),
  'lid': _Thing(
    'A chest\'s heavy lid let fall and its hasp clapping over',
    [_i('treasure'), _i('trunk'), _i('coffer')],
    (k) => mix([
      _thud(k, 140, grit: 1),
      _knock(k, 380, 0.08, noise: -2),
      at(k.d(0.06), db(_thud(k, 170), -8)),
      at(k.d(0.19), db(_knock(k, 1900, 0.06), -4)),
      at(k.d(0.24), db(_knock(k, 2100, 0.04), -9)),
    ]),
    cartoon: const [(9, 0, 0.03), (-8, 0.03, 0.1), (14, 0.2, 0.03)],
    glide: 70,
    adlib: const [(-17, 0, 0.08), (2, 0.16, 0.14)],
    patch: 'bass',
    word: 'thump tik',
    hz: 100,
    rate: 1.7,
    chips: {
      'gameboy': (k) => fadeOut(
        chipLine(k, 'gb', 'pulse', const [
          (7, 0, 0.04),
          (0, 0.06, 0.04),
          (-9, 0.12, 0.1),
        ], to: 0.2),
      ),
    },
  ),
  'page': _Thing(
    'A thick old page turned over',
    [_i('tome'), _i('paperback'), _i('comic')],
    (k) => mix([
      env(
        bp(
          pink(k.d(0.38), k.r),
          (double t) => k.f(1300 + 2600 * t / k.d(0.38)),
          q: 0.6,
        ),
        [0, 0, k.d(0.08), 0.5, k.d(0.2), 0.35, k.d(0.27), 1, k.d(0.38), 0],
      ),
      db(
        scatter(
          k.d(0.34),
          26,
          k.r,
          (r, t) => ring(0.01, [Mode(k.f(r.range(2500, 6000)), 0.008)]),
        ),
        -9,
      ),
      at(k.d(0.3), db(_thud(k, 260, grit: 0), -9)),
    ]),
    takes: 3,
    cartoon: const [(0, 0, 0.02), (17, 0.02, 0.09)],
    glide: 110,
    word: 'fwip',
    hz: 190,
    rate: 1.6,
    chips: {
      'snes': (k) => fadeOut(
        chipLine(
          k,
          'snes',
          'noise',
          const [(18, 0, 0.04), (27, 0.06, 0.1)],
          from: 0.3,
          to: 0.6,
        ),
      ),
    },
  ),
  // --------------------------------------------------- kitchen and bath
  'microwave': _Thing(
    'A microwave finishing: the hum stops and a bell dings',
    [_o('hmMicrowave')],
    (k) => mix([
      db(
        env(
          mix([
            osc(k.d(0.75), k.f(120), wave: Wave.saw),
            db(_bed(k, k.d(0.75), 700), 2),
          ]),
          [0, 0, k.d(0.05), 0.6, k.d(0.68), 0.6, k.d(0.75), 0],
        ),
        -9,
      ),
      at(
        k.d(0.74),
        ring(k.d(1), [
          Mode(k.f(2093), k.d(0.95)),
          Mode(k.f(5630), k.d(0.3), 0.4),
        ]),
      ),
    ]),
    adlib: const [(3, 0, 0.6)],
    patch: 'bell',
    word: 'mmmm ding',
    hz: 200,
    rate: 1,
  ),
  'kettle': _Thing(
    'A kettle coming to the boil and whistling',
    [_o('ktKettle')],
    (k) => mix([
      env(_water(k, k.d(1.7), hz: 420, perSec: 45), [
        0,
        0.2,
        k.d(1),
        1,
        k.d(1.7),
        0,
      ]),
      at(
        k.d(0.5),
        db(
          env(
            mix([
              osc(
                k.d(1.2),
                (double t) => k.f(
                  1650 +
                      480 * (1 - math.exp(-t / k.d(0.3))) +
                      14 * _sin(t * 17),
                ),
              ),
              db(bp(white(k.d(1.2), k.r), k.f(2150), q: 5), -4),
            ]),
            [0, 0, k.d(0.5), 1, k.d(1), 0.9, k.d(1.2), 0],
          ),
          -4,
        ),
      ),
    ]),
    cartoon: const [(12, 0, 0.05), (31, 0.05, 0.7)],
    glide: 420,
    word: 'wheeee',
    hz: 330,
    rate: 0.7,
  ),
  'tap_loop': _Thing(
    'A tap running into a basin',
    [_o('ktSink'), _o('apBasin'), _o('hmBathtub')],
    (k) => _round(k, 2, (sec, tune) => _water(k, sec, hz: 850, perSec: 150)),
    loop: true,
    chips: {'snes': _chipLoop('snes', 'noise', 14)},
  ),
  'shower_loop': _Thing(
    'A shower running',
    [_o('apShower')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        _hissLoop(k, sec, 900, 7500),
        db(_water(k, sec, hz: 1400, perSec: 180), -2),
      ]),
    ),
    loop: true,
    chips: {'gameboy': _chipLoop('gb', 'noise', 24)},
  ),
  'toilet': _Thing(
    'A toilet flushing: the rush, the gurgle and the tank refilling',
    [_o('apToilet')],
    (k) => mix([
      _knock(k, 700, 0.05),
      at(
        k.d(0.08),
        env(
          bp(
            pink(k.d(1.9), k.r),
            (double t) => k.f(1500 - 950 * (t / k.d(1.9))),
            q: 0.6,
          ),
          [0, 0, k.d(0.2), 1, k.d(0.9), 0.7, k.d(1.9), 0],
        ),
      ),
      at(
        k.d(0.9),
        scatter(
          k.d(0.8),
          26,
          k.r,
          (r, t) => gain(
            decay(
              osc(0.09, (double x) => k.f(r.range(170, 330)) * (1 + 8 * x)),
              0.018,
            ),
            0.9,
          ),
        ),
      ),
    ]),
    cartoon: const [
      (19, 0, 0.05),
      (-8, 0.05, 0.6),
      (0, 0.65, 0.04),
      (-9, 0.7, 0.15),
    ],
    glide: 480,
    word: 'fwoosh glug glug',
    hz: 105,
    rate: 1,
  ),
  'washer_loop': _Thing(
    'A washing machine turning: the motor, the drum and the clothes falling round',
    [_o('apWasher'), _o('apDryer')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        db(osc(sec, tune(98), wave: Wave.tri), -8),
        db(osc(sec, tune(196), wave: Wave.saw), -20),
        db(_bed(k, sec, 600), -4),
        _beat(
          sec,
          k.d(0.5),
          (i) => db(
            mix([_thud(k, 150, grit: 0), db(_water(k, k.d(0.2), hz: 500), -6)]),
            i.isOdd ? -3 : 0,
          ),
        ),
      ]),
    ),
    loop: true,
    chips: {
      'c64': _chipLoop('sid', 'pwm', -20, arp: const [0, 0, 1, 1]),
    },
  ),
  'fan_loop': _Thing(
    'A desk fan',
    [_o('hmFanPedestal'), _o('hmFanBox')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        tremolo(_bed(k, sec, 520, q: 0.6), tune(23), 0.45),
        db(osc(sec, tune(118), wave: Wave.tri), -14),
      ]),
    ),
    loop: true,
    level: -5,
    chips: {'nes': _chipLoop('nes', 'noise', 2)},
  ),
  'water_cooler': _Thing(
    'A water cooler: a cup filled and a big bubble going up the bottle',
    [_o('ofWaterCooler')],
    (k) => mix([
      env(_water(k, k.d(0.7), hz: 1000, perSec: 70), [
        0,
        0,
        k.d(0.05),
        0.8,
        k.d(0.6),
        0.8,
        k.d(0.7),
        0,
      ]),
      for (final (t, hz) in const [(0.7, 190.0), (0.84, 240.0), (0.96, 215.0)])
        at(
          k.d(t),
          decay(
            osc(k.d(0.16), (double x) => k.f(hz) * (1 + 5 * x / k.d(1))),
            k.d(0.035),
            attack: 0.008,
          ),
        ),
    ]),
    cartoon: const [
      (-9, 0, 0.03),
      (0, 0.03, 0.08),
      (-7, 0.16, 0.03),
      (3, 0.19, 0.08),
      (-8, 0.32, 0.03),
      (1, 0.35, 0.1),
    ],
    word: 'glug glug glug',
    hz: 95,
    rate: 1.4,
  ),
  'frying': _Thing(
    'Food hitting a hot pan and sizzling',
    [_o('ktRange'), _o('fdPan')],
    (k) => env(
      mix([
        _hissLoop(k, k.d(1.5), 2600, 9000),
        scatter(
          k.d(1.5),
          70,
          k.r,
          (r, t) => gain(
            tick(r, hz: k.f(r.range(2000, 6000)), ms: 2),
            r.range(0.4, 2),
          ),
        ),
      ]),
      [0, 0, k.d(0.03), 1, k.d(0.5), 0.6, k.d(1.5), 0],
    ),
    chips: {
      'snes': (k) =>
          fadeOut(chipLine(k, 'snes', 'noise', const [(26, 0, 0.9)], to: 0.1)),
    },
    word: 'tsssss',
    hz: 150,
    rate: 0.8,
    broad: true,
  ),

  // --------------------------------------------------------- small things
  'can_open': _Thing(
    'A can opened: the crack of the tab and the fizz',
    [_o('sdCan'), _i('can12'), _i('can16')],
    (k) => mix([
      _knock(k, 2300, 0.04, noise: 0),
      burst(k.r, k.d(0.1), lo: k.f(1500), hi: k.f(9000), tau: k.d(0.02)),
      at(
        k.d(0.09),
        db(
          env(_hissLoop(k, k.d(0.75), 3500, 11000), [
            0,
            0,
            k.d(0.03),
            1,
            k.d(0.2),
            0.5,
            k.d(0.75),
            0,
          ]),
          -8,
        ),
      ),
    ]),
    adlib: const [(12, 0, 0.03), (0, 0.05, 0.1)],
    patch: 'bell',
    chips: {
      'nes': (k) => fadeOut(
        chipLine(k, 'nes', 'noise', const [
          (12, 0, 0.03),
          (30, 0.06, 0.4),
        ], to: 0.1),
      ),
    },
    word: 'tik psshh',
    hz: 190,
    rate: 1.5,
  ),
  'cork': _Thing(
    'A cork pulled out of a bottle',
    [_i('flask'), _i('vial'), _i('longneck')],
    (k) => mix([
      db(_squeak(k, 0.12, 640, 900), -14),
      at(
        k.d(0.1),
        mix([
          decay(osc(k.d(0.12), (double t) => k.f(520 + 1500 * t)), k.d(0.02)),
          db(
            burst(k.r, k.d(0.03), lo: k.f(400), hi: k.f(3500), tau: k.d(0.006)),
            -5,
          ),
        ]),
      ),
    ]),
    takes: 2,
    cartoon: const [(2, 0, 0.02), (19, 0.02, 0.04)],
    glide: 25,
    word: 'pop',
    hz: 190,
    rate: 1.9,
  ),
  'pour': _Thing(
    'A drink poured into a glass: the note rises as it fills',
    [_o('sdGlass'), _o('fdDrink'), _i('jug')],
    (k) => mix([
      env(_water(k, k.d(1.3), hz: 760, perSec: 80), [
        0,
        0,
        k.d(0.08),
        0.8,
        k.d(1.15),
        0.8,
        k.d(1.3),
        0,
      ]),
      db(
        env(
          bp(
            pink(k.d(1.3), k.r),
            (double t) => k.f(420 + 900 * t / k.d(1.3)),
            q: 7,
          ),
          [0, 0, k.d(0.1), 1, k.d(1.2), 1, k.d(1.3), 0],
        ),
        4,
      ),
    ]),
    cartoon: const [(-5, 0, 0.05), (19, 0.05, 0.7)],
    glide: 500,
    word: 'glub glub glub',
    hz: 125,
    rate: 1.5,
  ),
  'bite': _Thing(
    'A bite out of something crisp',
    [_o('bkCroissant'), _o('fdToast'), _o('ckSandwich')],
    (k) => mix([
      scatter(
        k.d(0.16),
        20,
        k.r,
        (r, t) => gain(
          burst(r, 0.02, lo: k.f(700), hi: k.f(6500), tau: 0.004),
          r.range(0.3, 1),
        ),
        density: (t) => 1 - t / k.d(0.2),
      ),
      db(_thud(k, 260), -8),
    ]),
    takes: 3,
    chips: {
      'gameboy': (k) => fadeOut(
        chipLine(k, 'gb', 'noise', const [
          (10, 0, 0.04),
          (3, 0.05, 0.07),
        ], to: 0.1),
      ),
    },
    word: 'chomp',
    hz: 115,
    rate: 1.7,
  ),
  'wrapper': _Thing(
    'A wrapper or a packet crinkled',
    [_o('cnBar'), _o('tbSoftPack'), _i('pouch')],
    (k) => scatter(
      k.d(0.55),
      46,
      k.r,
      (r, t) => gain(
        ring(0.012, [
          Mode(k.f(r.range(2600, 7500)), 0.01),
          Mode(k.f(r.range(1400, 3000)), 0.008, 0.5),
        ]),
        r.range(0.15, 1),
      ),
      density: (t) => 0.35 + 0.65 * (_sin(t * 3.3)).abs(),
    ),
    takes: 3,
    chips: {
      'snes': (k) => fadeOut(
        chipLine(k, 'snes', 'noise', const [
          (28, 0, 0.03),
          (33, 0.05, 0.03),
          (26, 0.1, 0.04),
          (31, 0.2, 0.05),
        ], to: 0.2),
      ),
    },
    word: 'krinkle krinkle',
    hz: 210,
    rate: 1.9,
  ),
  'lighter': _Thing(
    'A lighter: the wheel, the spark and the flame catching',
    [_o('ltDisposable'), _o('ltFlip'), _o('ltTrench')],
    (k) => mix([
      scatter(
        k.d(0.07),
        14,
        k.r,
        (r, t) => tick(r, hz: k.f(r.range(3000, 5200)), ms: 1.5),
      ),
      at(
        k.d(0.07),
        env(bp(pink(k.d(0.35), k.r), k.f(800), q: 0.7), [
          0,
          0,
          k.d(0.03),
          1,
          k.d(0.12),
          0.35,
          k.d(0.35),
          0,
        ]),
      ),
    ]),
    takes: 2,
    chips: {
      'c64': (k) => fadeOut(
        chipLine(k, 'sid', 'noise', const [
          (33, 0, 0.03),
          (4, 0.05, 0.22),
        ], to: 0),
      ),
    },
    word: 'chik fff',
    hz: 150,
    rate: 1.7,
  ),
  'bounce': _Thing(
    'A rubber ball bouncing to a stop',
    [_i('bouncy'), _i('sensory'), _i('toy')],
    (k) => mix([
      for (final (t, g) in const [
        (0.0, 0.0),
        (0.3, -3.0),
        (0.53, -6.0),
        (0.7, -9.0),
        (0.82, -12.0),
        (0.9, -15.0),
      ])
        at(
          k.d(t),
          db(
            mix([
              decay(
                osc(
                  k.d(0.09),
                  (double x) => k.f(330) * (1 + 2.5 * math.exp(-x / 0.008)),
                ),
                k.d(0.018),
              ),
              db(tick(k.r, hz: k.f(1500), ms: 3), -6),
            ]),
            g,
          ),
        ),
    ]),
    cartoon: const [
      (0, 0, 0.02),
      (16, 0.02, 0.06),
      (0, 0.25, 0.02),
      (14, 0.27, 0.05),
      (0, 0.44, 0.02),
      (12, 0.46, 0.05),
    ],
    glide: 45,
    word: 'boing',
    hz: 150,
    rate: 1.2,
  ),
  'marble': _Thing(
    'A glass marble dropped and rolling away',
    [_i('marble'), _i('shooter')],
    (k) => mix([
      for (final (t, g) in const [
        (0.0, 0.0),
        (0.14, -5.0),
        (0.22, -9.0),
        (0.27, -12.0),
      ])
        at(
          k.d(t),
          db(
            ring(0.05, [Mode(k.f(3900), 0.045), Mode(k.f(6200), 0.025, 0.6)]),
            g,
          ),
        ),
      at(
        k.d(0.29),
        db(
          env(
            scatter(
              k.d(0.6),
              70,
              k.r,
              (r, t) => gain(
                ring(0.012, [Mode(k.f(r.range(2600, 3400)), 0.01)]),
                r.range(0.3, 1),
              ),
            ),
            [0, 0.7, k.d(0.6), 0],
          ),
          -11,
        ),
      ),
    ]),
    adlib: const [
      (6, 0, 0.05),
      (6, 0.12, 0.04),
      (6, 0.2, 0.04),
      (6, 0.26, 0.12),
    ],
    patch: 'bell',
    word: 'tik tik tikka',
    hz: 290,
    rate: 1.9,
  ),
  'orb_glow': _Thing(
    'A magic orb waking up: a soft shimmer',
    [_i('xp'), _i('crystal')],
    (k) => mix([
      for (final (i, h) in const [1.0, 1.5, 2.01, 3.02].indexed)
        at(
          k.d(0.07 * i),
          db(
            swell(
              osc(
                k.d(0.9),
                (double t) => k.f(440 * h) * (1 + 0.004 * _sin(t * 6 + i / 3)),
              ),
              peakAt: 0.3,
            ),
            -3.0 * i,
          ),
        ),
      db(sparkle(k.d(0.9), k.r, count: 14, lo: k.f(3000), hi: k.f(7000)), -10),
    ]),
    chips: {
      'snes': (k) => fadeOut(
        chipLine(
          k,
          'snes',
          'strings',
          const [(3, 0, 0.8), (10, 0.12, 0.68), (15, 0.24, 0.56)],
          from: 0.5,
          to: 0.3,
        ),
      ),
      'gameboy': (k) => fadeOut(
        chipLine(
          k,
          'gb',
          'wave',
          const [(12, 0, 0.6)],
          arp: const [0, 4, 7, 12],
          from: 0.5,
          to: 0.3,
        ),
      ),
    },
  ),
  'mushroom': _Thing(
    'A mushroom picked: a rubbery squeak and a soft pop',
    [_i('mushroom')],
    (k) => mix([
      db(_squeak(k, 0.1, 420, 760), -5),
      at(
        k.d(0.1),
        mix([
          decay(osc(k.d(0.09), (double t) => k.f(300 + 2100 * t)), k.d(0.022)),
          db(_thud(k, 190), -7),
        ]),
      ),
    ]),
    cartoon: const [(0, 0, 0.03), (7, 0.03, 0.06), (19, 0.09, 0.06)],
    glide: 40,
    word: 'boip',
    hz: 200,
    rate: 1.7,
  ),

  // -------------------------------------------------------------- windows
  'window_open': _Thing(
    'A sash window pushed up',
    [Fit('roomObject', 'slider')],
    (k) => mix([
      _knock(k, 520, 0.05),
      at(
        k.d(0.08),
        env(
          mix([
            bp(
              pink(k.d(0.5), k.r),
              (double t) => k.f(700 + 700 * t / k.d(0.5)),
              q: 1,
            ),
            db(
              scatter(
                k.d(0.5),
                30,
                k.r,
                (r, t) => tick(r, hz: k.f(1500), ms: 2),
              ),
              -5,
            ),
          ]),
          [0, 0, k.d(0.1), 1, k.d(0.42), 0.8, k.d(0.5), 0],
        ),
      ),
      at(k.d(0.56), _thud(k, 230)),
    ]),
    cartoon: const [(0, 0, 0.04), (17, 0.04, 0.3)],
    glide: 220,
    word: 'shhhunk',
    hz: 110,
    rate: 1.1,
  ),
  'window_close': _Thing(
    'A window pulled shut and latched',
    [Fit('roomObject', 'slider')],
    (k) => mix([
      env(
        bp(
          pink(k.d(0.3), k.r),
          (double t) => k.f(1300 - 700 * t / k.d(0.3)),
          q: 1,
        ),
        [0, 0, k.d(0.06), 0.8, k.d(0.27), 1, k.d(0.3), 0],
      ),
      at(k.d(0.29), _thud(k, 200, grit: -2)),
      at(k.d(0.42), db(_knock(k, 1600, 0.04), -4)),
    ]),
    cartoon: const [(17, 0, 0.04), (0, 0.04, 0.18), (-12, 0.24, 0.05)],
    glide: 150,
    word: 'shunk tik',
    hz: 120,
    rate: 1.6,
  ),
  'curtain': _Thing(
    'Curtains drawn along a rail',
    [_o('hmCurtainsOpen'), _o('hmCurtainsShut')],
    (k) => mix([
      swell(bp(pink(k.d(0.5), k.r), k.f(1500), q: 0.6), peakAt: 0.4),
      db(
        scatter(
          k.d(0.45),
          22,
          k.r,
          (r, t) => ring(0.03, [Mode(k.f(r.range(3000, 4600)), 0.025)]),
        ),
        -9,
      ),
    ]),
    takes: 2,
    chips: {
      'snes': (k) => fadeOut(
        chipLine(k, 'snes', 'noise', const [(16, 0, 0.3)], from: 0.4, to: 0.8),
      ),
    },
    word: 'swish',
    hz: 150,
    rate: 1.3,
  ),

  // ------------------------------------------------- workshop and machines
  'hammer': _Thing(
    'A hammer on a nail',
    [_o('gtHammer'), _o('grWorkbench')],
    (k) => mix([
      _knock(k, k.by(const [1250, 1400, 1150]), 0.09, noise: -2),
      db(_thud(k, 240), -3),
    ]),
    takes: 3,
    adlib: const [(-2, 0, 0.09)],
    patch: 'bell',
    word: 'bonk',
    hz: 150,
    rate: 1.8,
  ),
  'ratchet': _Thing(
    'A ratchet turning a bolt',
    [_o('gtRatchet'), _o('gtSocketCase'), _o('gtWrench')],
    (k) => mix([
      for (var i = 0; i < 9; i++)
        at(
          k.d(0.042 * i),
          db(_knock(k, 2500 + 90.0 * (i % 3), 0.02), -0.3 * i),
        ),
    ]),
    takes: 2,
    chips: {
      'nes': (k) => chipLine(k, 'nes', 'noise', [
        for (var i = 0; i < 9; i++) (24, 0.045 * i, 0.017),
      ], to: 0),
    },
    word: 'trrrrk',
    hz: 130,
    rate: 1.4,
  ),
  'impact_wrench': _Thing(
    'An impact wrench doing up a wheel nut',
    [_o('gtTyreChanger'), _o('gtCompressor')],
    (k) => mix([
      for (var i = 0; i < 17; i++)
        at(
          k.d(0.037 * i),
          mix([_knock(k, 1050, 0.03, noise: 0), db(_thud(k, 180), -4)]),
        ),
      db(
        env(_hissLoop(k, k.d(0.75), 1200, 7000), [
          0,
          0,
          k.d(0.03),
          1,
          k.d(0.62),
          1,
          k.d(0.75),
          0,
        ]),
        -7,
      ),
    ]),
    chips: {
      'c64': (k) => fadeOut(
        chipLine(k, 'sid', 'noise', [
          for (var i = 0; i < 14; i++) (i.isEven ? 12 : 0, 0.04 * i, 0.03),
        ], to: 0.4),
      ),
    },
    word: 'dugga dugga dugga',
    hz: 90,
    rate: 2,
  ),
  'compressor_loop': _Thing(
    'An air compressor chugging',
    [_o('gtCompressor')],
    (k) => _round(
      k,
      1.5,
      (sec, tune) => mix([
        _beat(
          sec,
          k.d(0.125),
          (i) => db(_thud(k, 130, grit: -1), i.isOdd ? -4 : 0),
        ),
        db(osc(sec, tune(100), wave: Wave.saw), -22),
        db(_bed(k, sec, 900), -8),
      ]),
    ),
    loop: true,
    chips: {'fm': _chipLoop('sms', 'noise', -8)},
  ),
  'press': _Thing(
    'A hydraulic press: the pump, the squeeze and the slam',
    [_o('dgPress'), _o('gtLift'), _o('gtHoist')],
    (k) => mix([
      env(
        mix([
          bp(
            osc(
              k.d(0.8),
              (double t) => k.f(150 + 130 * t / k.d(0.8)),
              wave: Wave.saw,
            ),
            k.f(850),
            q: 1.2,
          ),
          db(_bed(k, k.d(0.8), 2500), -2),
        ]),
        [0, 0, k.d(0.15), 0.6, k.d(0.75), 0.8, k.d(0.8), 0],
      ),
      at(
        k.d(0.8),
        mix([
          _thud(k, 160, grit: 0),
          ring(
            k.d(0.6),
            plateModes(k.f(240), k.f(2600), k.d(0.5), k.r, count: 10),
          ),
          db(
            burst(k.r, k.d(0.5), lo: k.f(1500), hi: k.f(8000), tau: k.d(0.1)),
            -10,
          ),
        ]),
      ),
    ]),
    adlib: const [(-17, 0, 0.4), (-24, 0.45, 0.3)],
    patch: 'brass',
    word: 'hhhhmm kunk',
    hz: 75,
    rate: 1,
  ),
  'conveyor_loop': _Thing(
    'A conveyor belt: rollers and a droning motor',
    [_o('dgConveyor')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        db(osc(sec, tune(110), wave: Wave.saw), -18),
        db(_bed(k, sec, 700), -3),
        _beat(
          sec,
          k.d(0.25),
          (i) => db(_knock(k, i.isEven ? 620 : 540, 0.05), -5),
        ),
      ]),
    ),
    loop: true,
    chips: {'fm': _chipLoop('sms', 'noise', -14)},
  ),
  'valve': _Thing(
    'A stiff valve wheel turned and steam let go',
    [_o('dgValve'), _o('dgPipes'), _o('inPipeRun')],
    (k) => mix([
      _squeak(k, 0.3, 520, 640),
      at(k.d(0.34), _squeak(k, 0.26, 560, 700)),
      at(
        k.d(0.6),
        db(
          env(_hissLoop(k, k.d(0.8), 1800, 8500), [
            0,
            0,
            k.d(0.05),
            1,
            k.d(0.3),
            0.5,
            k.d(0.8),
            0,
          ]),
          -3,
        ),
      ),
    ]),
    cartoon: const [
      (16, 0, 0.12),
      (19, 0.12, 0.1),
      (17, 0.3, 0.12),
      (21, 0.42, 0.1),
    ],
    word: 'eek eek pssh',
    hz: 280,
    rate: 1.4,
  ),
  'steam_loop': _Thing(
    'Steam escaping under pressure',
    [Fit('effect', 'car_steam_heavy'), Fit('effect', 'car_steam_stream')],
    (k) => _round(
      k,
      2,
      (sec, tune) =>
          mix([_hissLoop(k, sec, 1400, 8000), db(_bed(k, sec, 700), -6)]),
    ),
    loop: true,
    chips: {'gameboy': _chipLoop('gb', 'noise', 34)},
  ),
  'arc_loop': _Thing(
    'Electricity arcing: a buzz that spits',
    [Fit('effect', 'fire_part_arcs'), Fit('effect', 'fire_electrical_medium')],
    (k) => _round(
      k,
      1.5,
      (sec, tune) => mix([
        db(
          drive(bp(osc(sec, tune(100), wave: Wave.saw), k.f(2300), q: 0.8), 3),
          -8,
        ),
        scatter(
          sec,
          60,
          k.r,
          (r, t) => gain(
            burst(r, 0.02, lo: k.f(1200), hi: k.f(9000), tau: 0.003),
            r.range(0.2, 1),
          ),
        ),
      ]),
    ),
    loop: true,
    chips: {
      'c64': _chipLoop('sid', 'sync', -12, arp: const [0, 7, 1, 12]),
    },
  ),
  'crane_loop': _Thing(
    'A heavy electric motor under load: a crane, a winch or a big shutter',
    [_o('inCrane'), Fit('car', 'winch')],
    (k) => _round(
      k,
      1.5,
      (sec, tune) => mix([
        db(bp(osc(sec, tune(142), wave: Wave.saw), k.f(900), q: 0.8), 0),
        db(osc(sec, tune(570)), -14),
        tremolo(db(_bed(k, sec, 1400), -4), tune(12), 0.6),
      ]),
    ),
    loop: true,
    chips: {'c64': _chipLoop('sid', 'pwm', -14)},
  ),

  // ------------------------------------------------- the arcade and rides
  'puck': _Thing(
    'An air hockey puck hit and coming off the rail',
    [_o('twAirHockey')],
    (k) => mix([
      _knock(k, 1700, 0.05, noise: 0),
      at(k.d(0.05), db(_hissLoop(k, k.d(0.18), 3000, 8000), -24)),
      at(k.d(0.21), db(_knock(k, 1250, 0.05), -4)),
    ]),
    takes: 2,
    cartoon: const [(26, 0, 0.03), (14, 0.16, 0.04)],
    glide: 0,
    word: 'tak tok',
    hz: 200,
    rate: 2,
  ),
  'capsule': _Thing(
    'A capsule machine: the crank, then a capsule dropping',
    [_o('twCapsule'), _o('acTrayBin')],
    (k) => mix([
      for (var i = 0; i < 6; i++)
        at(k.d(0.07 * i), db(_knock(k, 900 + 60.0 * (i % 2), 0.03), -3)),
      at(k.d(0.55), _knock(k, 640, 0.05, noise: -2)),
      at(k.d(0.66), db(_knock(k, 760, 0.04), -5)),
      at(k.d(0.73), db(_knock(k, 820, 0.03), -9)),
    ]),
    adlib: const [
      (0, 0, 0.05),
      (0, 0.1, 0.05),
      (0, 0.2, 0.05),
      (12, 0.36, 0.05),
      (19, 0.42, 0.2),
    ],
    word: 'crick crick plonk',
    hz: 170,
    rate: 1.7,
  ),
  'bumper_hit': _Thing(
    'Bumper cars knocking together: rubber, a rattle and the frame',
    [_o('rdKartCream'), _o('rdRinkWall')],
    (k) => mix([
      _thud(k, 135, grit: -2),
      db(
        ring(
          k.d(0.3),
          plateModes(k.f(300), k.f(1800), k.d(0.22), k.r, count: 7),
        ),
        -6,
      ),
      at(k.d(0.07), db(_knock(k, 900, 0.04), -8)),
    ]),
    takes: 2,
    cartoon: const [(7, 0, 0.02), (-7, 0.02, 0.14)],
    glide: 90,
    word: 'bump',
    hz: 90,
    rate: 1.7,
  ),
  'bumper_loop': _Thing(
    'A bumper car driving: the motor and the pole buzzing on the ceiling',
    [_o('rdKartCream'), _o('rdKartMint')],
    (k) => _round(
      k,
      1.5,
      (sec, tune) => mix([
        db(bp(osc(sec, tune(112), wave: Wave.saw), k.f(620), q: 0.9), 0),
        db(bp(osc(sec, tune(224), wave: Wave.square), k.f(2600), q: 2), -12),
        db(_bed(k, sec, 380), 0),
        scatter(
          sec,
          16,
          k.r,
          (r, t) => gain(tick(r, hz: k.f(4000), ms: 2), 0.5),
        ),
      ]),
    ),
    loop: true,
    chips: {'c64': _chipLoop('sid', 'bass', -8)},
  ),
  'ride_loop': _Thing(
    'A small fairground ride turning: gears, a hum and a rattle',
    [_o('rdCarousel'), _o('rdBiplanes'), _o('acKiddieLilac')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        db(osc(sec, tune(88), wave: Wave.tri), -6),
        db(_bed(k, sec, 560), -2),
        _beat(
          sec,
          k.d(0.25),
          (i) => db(_knock(k, 700.0 + 80 * (i % 4), 0.04), -8 - i % 2 * 3.0),
        ),
      ]),
    ),
    loop: true,
    chips: {
      'nes': _chipLoop('nes', 'tribass', 0, arp: const [0, 0, 7, 7]),
    },
  ),
  'track_loop': _Thing(
    'Little train cars running over track joints',
    [_o('rdTrack'), _o('rdEngine'), _o('rdSemi')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        db(_bed(k, sec, 420), 0),
        _beat(
          sec,
          k.d(0.5),
          (i) => mix([
            _knock(k, 480, 0.06),
            at(k.d(0.11), db(_knock(k, 430, 0.06), -2)),
          ]),
        ),
      ]),
    ),
    loop: true,
    chips: {
      'gameboy': (k) => _round(
        k,
        1,
        (sec, tune) => _beat(
          sec,
          k.d(0.25),
          (i) => chipLine(k, 'gb', 'noise', [
            (i.isEven ? 6 : 0, 0, 0.05),
          ], to: 0.1),
        ),
      ),
    },
  ),

  // ------------------------------------------------------ street and yard
  'bin_lid': _Thing(
    'A metal bin and its lid',
    [_o('sfBinSlat'), _o('sfBinSquare'), _o('twMallBin')],
    (k) => mix([
      ring(k.d(0.5), plateModes(k.f(330), k.f(4200), k.d(0.4), k.r, count: 12)),
      db(_thud(k, 190), -4),
      at(
        k.d(0.13),
        db(
          ring(
            k.d(0.3),
            plateModes(k.f(420), k.f(4200), k.d(0.2), k.r, count: 9),
          ),
          -6,
        ),
      ),
    ]),
    takes: 2,
    adlib: const [(-8, 0, 0.1), (-3, 0.11, 0.25)],
    patch: 'bell',
    word: 'clang lang',
    hz: 170,
    rate: 1.4,
  ),
  'clang': _Thing(
    'A metal post, fence or barrier hit',
    [_o('fcMetal'), _o('fcChain'), _o('tkMarkerPost')],
    (k) => mix([
      ring(
        k.d(0.8),
        barModes(
          k.f(k.by(const [410, 350, 470])),
          k.d(0.7),
          count: 6,
          bright: 0.75,
        ),
      ),
      db(_thud(k, 170), -2),
      at(
        k.d(0.06),
        db(
          scatter(
            k.d(0.3),
            18,
            k.r,
            (r, t) => ring(0.04, [Mode(k.f(r.range(1800, 4200)), 0.03)]),
            density: (t) => 1 - t / k.d(0.32),
          ),
          -9,
        ),
      ),
    ]),
    takes: 3,
    adlib: const [(-12, 0, 0.5)],
    patch: 'bell',
    word: 'klang',
    hz: 150,
    rate: 1.1,
  ),
  'cone': _Thing(
    'A traffic cone knocked flying: hollow plastic tumbling',
    [_o('sfCone'), _o('sfBarricade')],
    (k) => mix([
      for (final (t, hz, g) in const [
        (0.0, 300.0, 0.0),
        (0.16, 360.0, -5.0),
        (0.28, 330.0, -7.0),
        (0.36, 380.0, -11.0),
      ])
        at(
          k.d(t),
          db(
            mix([
              ring(k.d(0.08), [
                Mode(k.f(hz), k.d(0.07)),
                Mode(k.f(hz * 2.3), k.d(0.04), 0.6),
              ]),
              db(burst(k.r, 0.03, lo: k.f(500), hi: k.f(3500), tau: 0.006), -6),
            ]),
            g,
          ),
        ),
    ]),
    takes: 2,
    cartoon: const [
      (9, 0, 0.04),
      (14, 0.14, 0.03),
      (11, 0.24, 0.03),
      (16, 0.31, 0.03),
    ],
    glide: 12,
    word: 'donk donk',
    hz: 135,
    rate: 1.8,
  ),
  'tyre_thud': _Thing(
    'A stack of tyres hit: a deep rubber thud and a wobble',
    [_o('tkTyreWall'), _o('gtTyreChanger')],
    (k) => mix([
      _thud(k, 105, grit: 1),
      at(k.d(0.12), db(_thud(k, 140, grit: 0), -5)),
      db(burst(k.r, k.d(0.12), lo: k.f(250), hi: k.f(1400), tau: k.d(0.03)), 2),
    ]),
    takes: 2,
    cartoon: const [(-7, 0, 0.03), (-2, 0.03, 0.06), (-9, 0.12, 0.12)],
    word: 'womp',
    hz: 70,
    rate: 1.4,
  ),
  'wood_smash': _Thing(
    'Planks smashed through: the crack, splinters and boards falling',
    [_o('fcPicket'), _o('fcFarm'), _o('cbHoarding')],
    (k) => mix([
      burst(k.r, k.d(0.09), lo: k.f(500), hi: k.f(8000), tau: k.d(0.014)),
      _knock(k, 420, 0.07, noise: 0),
      db(_thud(k, 170), -2),
      at(
        k.d(0.03),
        scatter(
          k.d(0.7),
          22,
          k.r,
          (r, t) => gain(
            ring(
              0.08,
              barModes(k.f(r.range(380, 1100)), 0.06, count: 3, bright: 0.5),
            ),
            r.range(0.15, 0.8),
          ),
          density: (t) => 1 - t / k.d(0.75),
        ),
      ),
    ]),
    takes: 3,
    chips: {
      'snes': (k) => fadeOut(
        chipLine(k, 'snes', 'noise', const [
          (12, 0, 0.05),
          (4, 0.05, 0.09),
          (-4, 0.15, 0.3),
        ], to: 0.1),
      ),
    },
    word: 'krack kasha',
    hz: 130,
    rate: 1.7,
  ),
  'leaves': _Thing(
    'Pushing through leaves or tall grass',
    [_o('ntBushRound'), _o('ntGrassTall'), _o('ntHedge')],
    (k) => mix([
      swell(
        scatter(
          k.d(0.6),
          130,
          k.r,
          (r, t) => gain(
            bp(
              burst(r, 0.02, lo: 800, hi: 9000, tau: 0.005),
              k.f(r.range(1800, 5500)),
              q: 1,
            ),
            r.range(0.2, 1),
          ),
        ),
        peakAt: k.by(const [0.4, 0.6, 0.25]),
        sharp: 1,
      ),
    ]),
    takes: 3,
    chips: {
      'gameboy': (k) => fadeOut(
        chipLine(
          k,
          'gb',
          'noise',
          const [(30, 0, 0.05), (26, 0.08, 0.06), (32, 0.17, 0.08)],
          from: 0.4,
          to: 0.6,
        ),
      ),
    },
    word: 'shush shush',
    hz: 150,
    rate: 1.7,
  ),
  'crystal': _Thing(
    'Crystals touched: clear, long and a little out of tune',
    [_o('dgCrystals'), _i('crystal'), _i('cluster')],
    (k) => mix([
      for (final (t, hz) in const [
        (0.0, 1320.0),
        (0.08, 1977.0),
        (0.19, 2640.0),
      ])
        at(k.d(t), db(glass(k.f(hz), k.r, t60: k.d(1)), -1.5 * t * 10)),
    ]),
    adlib: const [(0, 0, 0.1), (7, 0.1, 0.1), (12, 0.2, 0.6)],
    patch: 'bell',
    chips: {
      'snes': (k) => fadeOut(
        chipLine(k, 'snes', 'pluck', const [
          (24, 0, 0.1),
          (31, 0.1, 0.1),
          (36, 0.2, 0.5),
        ], to: 0.2),
      ),
    },
  ),
  'fountain_loop': _Thing(
    'A fountain playing into its pool',
    [_o('pdFountain'), _o('pdLighthouse')],
    (k) => _round(
      k,
      2.5,
      (sec, tune) => mix([
        db(_hissLoop(k, sec, 1200, 7000), -5),
        _water(k, sec, hz: 620, perSec: 200),
      ]),
    ),
    loop: true,
    chips: {'snes': _chipLoop('snes', 'noise', 20)},
  ),
  'flag_loop': _Thing(
    'A flag or an awning flapping in the wind',
    [Fit('car', 'flags'), Fit('weapon', 'raceFlag')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        db(_bed(k, sec, 500), -9),
        _beat(
          sec,
          k.d(0.2),
          (i) => at(
            k.r.range(0, 0.05),
            db(
              burst(
                k.r,
                k.d(0.13),
                lo: k.f(180),
                hi: k.f(2200),
                tau: k.d(0.03),
                attack: 0.008,
              ),
              k.r.range(-7, 0),
            ),
          ),
        ),
      ]),
    ),
    loop: true,
    level: -3,
    chips: {
      'nes': (k) => _round(
        k,
        1.2,
        (sec, tune) => _beat(
          sec,
          k.d(0.2),
          (i) => chipLine(
            k,
            'nes',
            'noise',
            [(i % 3 * 4 - 2, 0, 0.08)],
            from: 0.6,
            to: 0,
          ),
        ),
      ),
    },
  ),

  // --------------------------------------------------------- paintbrushes
  'brush_stroke': _Thing(
    'A wet brush drawn across paper',
    [
      Fit('weapon', 'flatBrush'),
      Fit('weapon', 'inkBrush'),
      Fit('move', 'brushStroke'),
    ],
    (k) => mix([
      swell(
        bp(
          pink(k.d(0.4), k.r),
          (double t) => k.f(1100 + 1500 * t / k.d(0.4)),
          q: 0.8,
        ),
        peakAt: 0.35,
        sharp: 0.8,
      ),
      db(
        scatter(
          k.d(0.35),
          40,
          k.r,
          (r, t) => ring(0.01, [Mode(k.f(r.range(1800, 4500)), 0.008)]),
        ),
        -7,
      ),
    ]),
    takes: 3,
    cartoon: const [(-3, 0, 0.03), (12, 0.03, 0.16)],
    glide: 130,
    adlib: const [(3, 0, 0.05), (10, 0.05, 0.05), (15, 0.1, 0.16)],
    word: 'swoosh',
    hz: 170,
    rate: 1.4,
  ),
  'brush_flick': _Thing(
    'Paint flicked off a brush: the whip of it and drops landing',
    [Fit('move', 'brushFlick'), Fit('move', 'brushDab')],
    (k) => mix([
      whoosh(k.d(0.12), k.r, from: k.f(900), to: k.f(3400), peakAt: 0.7),
      at(
        k.d(0.13),
        scatter(
          k.d(0.3),
          11,
          k.r,
          (r, t) => gain(
            mix([
              decay(
                osc(0.04, (double x) => k.f(r.range(500, 1100)) * (1 + 9 * x)),
                0.007,
              ),
              db(tick(r, hz: k.f(2500), ms: 3), -5),
            ]),
            r.range(0.3, 1),
          ),
          density: (t) => 1 - t / k.d(0.35),
        ),
      ),
    ]),
    takes: 3,
    cartoon: const [
      (5, 0, 0.02),
      (24, 0.02, 0.05),
      (17, 0.14, 0.02),
      (21, 0.2, 0.02),
    ],
    glide: 40,
    word: 'flick splat',
    hz: 190,
    rate: 1.9,
  ),
  'brush_slam': _Thing(
    'A huge loaded brush slammed down: a wet slap and paint going everywhere',
    [Fit('move', 'brushStaffSlam'), Fit('weapon', 'giantBrush')],
    (k) => mix([
      _thud(k, 125, grit: 2),
      burst(k.r, k.d(0.3), lo: k.f(400), hi: k.f(5000), tau: k.d(0.05)),
      at(
        k.d(0.05),
        scatter(
          k.d(0.6),
          34,
          k.r,
          (r, t) => gain(
            decay(
              osc(0.06, (double x) => k.f(r.range(280, 800)) * (1 + 8 * x)),
              0.012,
            ),
            r.range(0.3, 1),
          ),
          density: (t) => 1 - t / k.d(0.65),
        ),
      ),
    ]),
    takes: 2,
    cartoon: const [
      (12, 0, 0.03),
      (-12, 0.03, 0.12),
      (4, 0.18, 0.03),
      (8, 0.25, 0.03),
    ],
    glide: 70,
    adlib: const [(-19, 0, 0.15), (-7, 0.16, 0.05), (-2, 0.23, 0.12)],
    patch: 'bass',
    word: 'splat',
    hz: 100,
    rate: 1.5,
  ),

  // -------------------------------------------------------------- the car
  'siren_loop': _Thing(
    'A patrol or ambulance siren, up and down',
    [Fit('car', 'patrolBar'), Fit('car', 'patrolVee')],
    (k) => _round(k, 2, (sec, tune) {
      final n = sec - 0.2;
      return bp(
        osc(
          sec,
          (double t) => k.f(850 + 350 * _sin(t / n - 0.25)),
          wave: Wave.square,
        ),
        k.f(1500),
        q: 0.8,
      );
    }),
    loop: true,
    chips: {
      'nes': (k) => _round(
        k,
        1,
        (sec, tune) => take(
          chipLine(
            k,
            'nes',
            'pulse',
            const [(12, 0, 0.5), (7, 0.5, 0.5), (12, 1, 0.5)],
            from: 0.8,
            to: 0.8,
          ),
          sec,
        ),
      ),
    },
  ),
  'air_horn': _Thing(
    'Air horns on the roof: a chord of brass trumpets',
    [Fit('car', 'airHorns'), Fit('car', 'hornRack')],
    (k) => env(
      mix([
        for (final hz in const [311.0, 370.0, 466.0])
          mix([
            bp(osc(k.d(0.85), k.f(hz), wave: Wave.saw), k.f(hz * 3.2), q: 0.7),
            db(osc(k.d(0.85), k.f(hz * 1.004), wave: Wave.pulse), -8),
          ]),
      ]),
      [0, 0, k.d(0.03), 1, k.d(0.7), 0.95, k.d(0.85), 0],
    ),
    adlib: const [(-6, 0, 0.6), (-3, 0, 0.6), (1, 0, 0.6)],
    patch: 'brass',
    word: 'paaarp',
    hz: 190,
    rate: 0.8,
  ),
  'small_motor': _Thing(
    'A small electric motor moving something and stopping: a window, a pop-up lamp, a mirror',
    [Fit('car', 'popUp'), Fit('car', 'popTop')],
    (k) => mix([
      env(
        mix([
          bp(
            osc(
              k.d(0.55),
              (double t) => k.f(300 + 60 * (1 - math.exp(-t / 0.05))),
              wave: Wave.saw,
            ),
            k.f(1500),
            q: 1,
          ),
          db(_bed(k, k.d(0.55), 2600), -6),
        ]),
        [0, 0, k.d(0.04), 1, k.d(0.5), 0.9, k.d(0.55), 0],
      ),
      at(k.d(0.54), _knock(k, 800, 0.05)),
    ]),
    cartoon: const [(2, 0, 0.03), (7, 0.03, 0.35), (-5, 0.4, 0.04)],
    glide: 60,
    word: 'zzzt tik',
    hz: 170,
    rate: 1.1,
  ),
  'fabric_top': _Thing(
    'A folding roof or a tarp unfastened and thrown back',
    [Fit('car', 'canopy'), Fit('car', 'tarp')],
    (k) => mix([
      _knock(k, 1300, 0.04),
      at(k.d(0.12), _knock(k, 1200, 0.04)),
      at(
        k.d(0.25),
        swell(
          bp(
            pink(k.d(0.6), k.r),
            (double t) => k.f(500 + 800 * t / k.d(0.6)),
            q: 0.6,
          ),
          peakAt: 0.5,
        ),
      ),
      at(k.d(0.72), db(_thud(k, 150, grit: 0), -1)),
    ]),
    word: 'fwap',
    hz: 110,
    rate: 1.2,
    cartoon: const [(-2, 0.0, 0.03), (12, 0.03, 0.2), (-10, 0.28, 0.06)],
    glide: 170,
  ),
  'spray_loop': _Thing(
    'Water thrown up by tyres',
    [Fit('effect', 'spray_water'), Fit('effect', 'splash_shallows')],
    (k) => _round(
      k,
      2,
      (sec, tune) => mix([
        _hissLoop(k, sec, 700, 6500),
        db(_bed(k, sec, 420), 0),
        db(_water(k, sec, hz: 700, perSec: 120), -5),
      ]),
    ),
    loop: true,
    chips: {'snes': _chipLoop('snes', 'noise', 16)},
  ),

  // ---------------------------------------------------------------- steps
  'ice': _Thing(
    'A step on ice: a hard tap, a skid and a tiny crack',
    [Fit('ground', 'snowIce'), Fit('ground', 'snowIcyBrick')],
    (k) => mix([
      ring(0.06, [
        Mode(k.f(k.r.range(1500, 1900)), 0.05),
        Mode(k.f(k.r.range(3300, 3900)), 0.03, 0.5),
      ]),
      db(tick(k.r, hz: k.f(2600), ms: 3), -2),
      at(
        k.d(0.03),
        db(
          whoosh(
            k.d(k.r.range(0.07, 0.13)),
            k.r,
            from: k.f(3600),
            to: k.f(2400),
            peakAt: 0.2,
          ),
          -7,
        ),
      ),
      at(
        k.d(k.r.range(0.05, 0.1)),
        db(ring(0.03, [Mode(k.f(k.r.range(4200, 5600)), 0.025)]), -8),
      ),
    ]),
    group: 'step',
    takes: 5,
    chips: {
      'gameboy': (k) => mix([
        chipLine(k, 'gb', 'noise', const [(34, 0, 0.02)], to: 0),
        at(
          k.d(0.02),
          db(chipLine(k, 'gb', 'pulse', const [(40, 0, 0.02)], to: 0), -10),
        ),
      ]),
    },
  ),
  'slush': _Thing(
    'A step in slush: wet, with a crunch under it',
    [Fit('ground', 'snowSlush')],
    (k) => mix([
      burst(
        k.r,
        k.d(0.12),
        lo: k.f(300),
        hi: k.f(k.r.range(2200, 3200)),
        tau: k.d(0.03),
        attack: 0.004,
      ),
      at(
        k.d(0.02),
        scatter(
          k.d(0.16),
          14,
          k.r,
          (r, t) => gain(
            decay(
              osc(0.04, (double x) => k.f(r.range(350, 900)) * (1 + 9 * x)),
              0.008,
            ),
            r.range(0.2, 0.8),
          ),
        ),
      ),
      at(
        k.d(0.05),
        db(
          scatter(
            k.d(0.12),
            20,
            k.r,
            (r, t) => ring(0.01, [Mode(k.f(r.range(1800, 4200)), 0.008)]),
          ),
          -4,
        ),
      ),
    ]),
    group: 'step',
    takes: 5,
    word: 'squish',
    hz: 130,
    rate: 2,
  ),
};

/// The lab versions: drawn waves morphing in the wavetable synth,
/// through the effects chain.
final Map<String, _Make> _lab = {
  'phone_ring': (k) => labPlay(
    k,
    metalTable,
    [
      for (var i = 0; i < 10; i++)
        (
          0.05 * i,
          0.09,
          i.isEven ? 1180.0 : 1480.0,
          i.isEven ? 1180.0 : 1480.0,
          0.5,
          0.2,
          0,
        ),
    ],
    ring: true,
    chain: labEcho,
  ),
  'pager': (k) => labPlay(k, metalTable, const [
    (0, 0.07, 1900, 1900, 0.5, 0.5, 0),
    (0.11, 0.07, 2400, 2400, 0.5, 0.5, 0),
    (0.22, 0.14, 1900, 1900, 0.5, 0.3, 0),
  ], chain: labCrush),
  'computer_start': (k) => labPlay(k, buzzTable, const [
    (0, 0.12, 440, 440, 0, 0, 0),
    (0.14, 0.5, 80, 330, 0.3, 0.9, -3),
    (0.6, 0.3, 660, 660, 0, 0.1, -2),
  ], chain: labWide),
  'copier': (k) => labPlay(k, buzzTable, const [
    (0, 0.8, 95, 190, 0.4, 0.9, 0),
    (0.8, 0.25, 190, 110, 0.9, 0.4, -2),
  ], chain: labPhase),
  'floppy': (k) => labPlay(k, buzzTable, const [
    (0, 0.05, 165, 165, 0.6, 0.9, 0),
    (0.07, 0.05, 147, 147, 0.6, 0.9, 0),
    (0.14, 0.05, 165, 165, 0.6, 0.9, 0),
    (0.32, 0.05, 196, 196, 0.6, 0.9, 0),
    (0.39, 0.05, 196, 196, 0.6, 0.9, 0),
    (0.56, 0.12, 130, 130, 0.6, 0.9, 0),
  ], chain: labCrush),
  'radio_tune': (k) => labPlay(k, buzzTable, const [
    (0, 0.35, 1500, 260, 0, 0.8, 0),
    (0.33, 0.3, 260, 1900, 0.8, 0.1, -1),
    (0.62, 0.35, 1900, 500, 0.1, 0.6, -2),
  ], chain: labRobot),
  'meter': (k) => labPlay(k, buzzTable, const [
    (0, 0.04, 900, 900, 0.9, 0.9, 0),
    (0.06, 0.5, 1300, 760, 0.2, 0, 0),
  ], chain: labPhase),
  'needle_drop': (k) => labPlay(k, buzzTable, const [
    (0, 0.09, 110, 60, 0.3, 0, 0),
    (0.12, 0.35, 70, 220, 0.9, 0.3, -6),
  ], chain: labCrush),
  'shrine_bell': (k) => labPlay(
    k,
    metalTable,
    const [(0, 1.7, 590, 588, 0.75, 0, 0), (0.002, 1.4, 594, 594, 0.5, 0, -4)],
    ring: true,
    chain: labWide,
  ),
  'microwave': (k) => labPlay(
    k,
    metalTable,
    const [(0, 0.8, 1760, 1760, 0.45, 0, 0)],
    ring: true,
    chain: labEcho,
  ),
  'kettle': (k) => labPlay(k, buzzTable, const [
    (0, 0.45, 500, 1350, 0.6, 0.1, -6),
    (0.42, 0.7, 1350, 1700, 0.1, 0, 0),
  ], chain: labShake),
  'camera': (k) => labPlay(k, buzzTable, const [
    (0, 0.03, 1600, 700, 0.9, 0.9, 0),
    (0.12, 0.4, 300, 520, 0.8, 1, -4),
  ], chain: labCrush),
  'cork': (k) => labPlay(
    k,
    metalTable,
    const [(0, 0.1, 300, 980, 0.1, 0, 0)],
    ring: true,
    chain: labEcho,
  ),
  'bounce': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.16, 260, 640, 0.2, 0, 0),
      (0.24, 0.14, 280, 660, 0.2, 0, -3),
      (0.44, 0.12, 300, 680, 0.2, 0, -6),
      (0.59, 0.1, 320, 700, 0.2, 0, -9),
    ],
    ring: true,
    chain: labEcho,
  ),
  'marble': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.07, 2600, 2600, 0.6, 0.2, 0),
      (0.13, 0.06, 2700, 2700, 0.6, 0.2, -4),
      (0.21, 0.05, 2750, 2750, 0.6, 0.2, -7),
      (0.27, 0.05, 2800, 2800, 0.6, 0.2, -9),
      (0.31, 0.05, 2850, 2850, 0.6, 0.2, -11),
    ],
    ring: true,
    chain: labWide,
  ),
  'orb_glow': (k) => labPlay(k, metalTable, const [
    (0, 1, 440, 440, 0, 0.5, 0),
    (0.08, 0.95, 660, 662, 0, 0.45, -4),
    (0.16, 0.9, 990, 993, 0, 0.3, -8),
  ], chain: labPhase),
  'mushroom': (k) => labPlay(k, buzzTable, const [
    (0, 0.08, 260, 420, 0.3, 0, 0),
    (0.09, 0.09, 420, 900, 0, 0, 0),
  ], chain: labWide),
  'crystal': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.8, 1320, 1320, 0.5, 0, 0),
      (0.09, 0.8, 1980, 1980, 0.5, 0, -2),
      (0.2, 0.9, 2640, 2640, 0.4, 0, -4),
    ],
    ring: true,
    chain: labWide,
  ),
  'shut': (k) => labPlay(
    k,
    buzzTable,
    const [(0, 0.22, 150, 70, 0.3, 0, 0), (0.02, 0.05, 420, 200, 1, 0.6, -5)],
    ring: true,
    chain: [...labDirt, reverbSpec(size: 0.5, mix: 0.25)],
    tail: 0.6,
  ),
  'locked': (k) => labPlay(
    k,
    metalTable,
    const [(0, 0.09, 240, 220, 1, 0.6, 0), (0.12, 0.13, 180, 165, 1, 0.5, 0)],
    ring: true,
    chain: labDirt,
  ),
  'unlock': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.06, 620, 620, 0.9, 0.5, -3),
      (0.09, 0.06, 740, 740, 0.9, 0.5, -2),
      (0.19, 0.35, 930, 930, 0.7, 0, 0),
    ],
    ring: true,
    chain: labWide,
  ),
  'knock': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.12, 210, 180, 0.8, 0.1, 0),
      (0.2, 0.12, 210, 180, 0.8, 0.1, 0),
      (0.4, 0.14, 210, 180, 0.8, 0.1, 0),
    ],
    ring: true,
    chain: labWide,
  ),
  'page': (k) => labPlay(k, buzzTable, const [
    (0, 0.16, 500, 1900, 1, 0.8, 0),
  ], chain: labPhase),
  'hammer': (k) => labPlay(
    k,
    metalTable,
    const [(0, 0.2, 760, 740, 1, 0.3, 0)],
    ring: true,
    chain: labDirt,
  ),
  'press': (k) => labPlay(k, buzzTable, const [
    (0, 0.55, 70, 150, 0.3, 0.9, -3),
    (0.55, 0.35, 95, 45, 0.6, 0, 0),
  ], chain: labDirt),
  'valve': (k) => labPlay(k, buzzTable, const [
    (0, 0.22, 480, 610, 0.2, 0.6, 0),
    (0.27, 0.22, 520, 680, 0.2, 0.6, 0),
    (0.52, 0.4, 2300, 3100, 1, 1, -8),
  ], chain: labPhase),
  'capsule': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.06, 500, 500, 0.8, 0.4, 0),
      (0.09, 0.06, 560, 560, 0.8, 0.4, 0),
      (0.18, 0.06, 500, 500, 0.8, 0.4, 0),
      (0.34, 0.1, 880, 440, 0.4, 0, 0),
      (0.45, 0.1, 990, 495, 0.4, 0, -4),
    ],
    ring: true,
    chain: labEcho,
  ),
  'puck': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.07, 1500, 1300, 0.7, 0.2, 0),
      (0.17, 0.07, 1150, 1000, 0.7, 0.2, -4),
    ],
    ring: true,
    chain: labEcho,
  ),
  'clang': (k) => labPlay(
    k,
    metalTable,
    const [(0, 0.8, 233, 231, 1, 0.3, 0), (0.001, 0.6, 349, 346, 0.8, 0.3, -4)],
    ring: true,
    chain: labDirt,
  ),
  'air_horn': (k) => labPlay(k, buzzTable, const [
    (0, 0.7, 300, 311, 0.5, 0.6, 0),
    (0, 0.7, 360, 370, 0.5, 0.6, -1),
    (0, 0.7, 452, 466, 0.5, 0.6, -2),
  ], chain: labWide),
  'small_motor': (k) => labPlay(k, buzzTable, const [
    (0, 0.45, 190, 235, 0.6, 1, 0),
    (0.45, 0.06, 140, 90, 0.5, 0, 0),
  ], chain: labPhase),
  'brush_stroke': (k) => labPlay(k, buzzTable, const [
    (0, 0.3, 300, 1100, 1, 0.1, 0),
  ], chain: labPhase),
  'brush_flick': (k) => labPlay(
    k,
    metalTable,
    const [
      (0, 0.09, 500, 1700, 0.4, 0, 0),
      (0.12, 0.05, 900, 1400, 0.2, 0, -2),
      (0.18, 0.05, 700, 1200, 0.2, 0, -4),
      (0.23, 0.05, 1000, 1500, 0.2, 0, -5),
    ],
    ring: true,
    chain: labEcho,
  ),
  'brush_slam': (k) => labPlay(k, buzzTable, const [
    (0, 0.3, 190, 48, 0.9, 0, 0),
    (0.09, 0.07, 500, 900, 0, 0, -6),
    (0.16, 0.07, 420, 800, 0, 0, -7),
    (0.24, 0.07, 600, 1000, 0, 0, -9),
  ], chain: labDirt),
  'siren_loop': (k) => _round(k, 2, (sec, tune) {
    final n = sec - 0.2;
    final x = Float64List(samples(sec));
    var ph = 0.0;
    for (var i = 0; i < x.length; i++) {
      final u = (i / sampleRate / n) % 0.5 * 2;
      final inc = k.f(620 * math.pow(2, u).toDouble()) / sampleRate;
      ph = (ph + inc) % 1;
      x[i] = buzzTable.sample(ph, 0.2 + 0.3 * u, inc);
    }
    return fx(x, labDirt);
  }),
  'arc_loop': (k) => _round(k, 1.5, (sec, tune) {
    final jitter = wander(k.r, 30, sec: sec + 1);
    return fx(
      labHold(sec, buzzTable, tune(100), (t) => 0.6 + 0.4 * jitter(t)),
      labDirt,
    );
  }),
  'crane_loop': (k) => _round(
    k,
    1.5,
    (sec, tune) => fx(
      mix([
        labHold(sec, buzzTable, tune(110), (t) => 0.6),
        db(labHold(sec, buzzTable, tune(222), (t) => 0.9), -6),
      ]),
      labDirt,
    ),
  ),
  'track_loop': (k) => _round(
    k,
    2,
    (sec, tune) => _beat(
      sec,
      k.d(0.5),
      (i) => labPlay(k, metalTable, const [
        (0, 0.12, 190, 180, 0.8, 0.2, 0),
        (0.11, 0.12, 170, 160, 0.8, 0.2, -2),
      ], ring: true),
    ),
  ),
};

/// Each take is hit a little harder or softer and on another spot: a
/// slightly different pitch and pace.
Knobs _take(Knobs k) => Knobs(
  r: k.r,
  variation: k.variation,
  pitch: k.pitch * k.by(const [1.0, 0.92, 1.08]),
  size: k.size,
  length: k.length * k.by(const [1.0, 1.1, 0.92]),
);

/// Every version of every thing: `<group>_<what>_<version>`; a loop's
/// name still ends in `_loop`.
final List<Sfx> thingSounds = [
  for (final e in _things.entries)
    for (final (version, make) in <(String, _Make)>[
      ('real', (k) => e.value.real(_take(k))),
      if (_lab[e.key] case final m?) ('lab', m),
      if (e.value.cartoon case final n?)
        (
          'cartoon',
          (k) => poly(
            k,
            zipSynth.copyWith(glideMs: e.value.glide, release: 0.07),
            n,
            tail: 0.15,
            y: 0.6,
          ),
        ),
      if (e.value.adlib case final n?)
        ('adlib', (k) => fadeOut(fmLine(k, e.value.patch, n, to: 0.1))),
      if (e.value.word case final w?)
        ('mouth', (k) => say(k, w, hz: e.value.hz, rate: e.value.rate)),
      for (final c in e.value.chips.entries) (c.key, c.value),
    ])
      Sfx(
        e.value.loop
            ? '${e.value.group}_${e.key.replaceAll('_loop', '')}_${version}_loop'
            : '${e.value.group}_${e.key}_$version',
        '${e.value.about}${e.value.loop ? ' (loop)' : ''}. '
        '${versionAbout[version] ?? designAbout[version] ?? setAbout[version]}',
        mono(make),
        variations: version == 'real' ? e.value.takes : 1,
        loop: e.value.loop,
        level: e.value.level,
        maxSeconds: 2.6,
        fits: e.value.fits,
        tags: {
          'set': version,
          'event': e.key,
          if (e.value.loop) 'rhythm': true,
          if (version == 'real' && e.value.broad) 'broadband': true,
          if (version == 'adlib') 'chip': 'opl2',
          if (version == 'mouth') 'chip': 'speech',
          if (e.value.chips.containsKey(version)) 'chip': version,
        },
      ),
];
