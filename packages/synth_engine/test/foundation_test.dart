import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/src/filter.dart';
import 'package:synth_engine/src/space.dart';
import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show alias, clean;

double rms(List<double> x, [int from = 0, int? to]) {
  to ??= x.length;
  var s = 0.0;
  for (var i = from; i < to; i++) {
    s += x[i] * x[i];
  }
  return math.sqrt(s / math.max(1, to - from));
}

double db(double v) => 20 * math.log(math.max(v, 1e-12)) / math.ln10;

/// The sharpest corner in [x] from [from] to [to], against the sharpest
/// a pure tone of [hz] as loud would have.
double corner(List<double> x, int from, int to, double hz, [int rate = 44100]) {
  var top = 0.0, jump = 0.0;
  for (var i = from; i < to; i++) {
    top = math.max(top, x[i].abs());
    jump = math.max(jump, (x[i + 1] - 2 * x[i] + x[i - 1]).abs());
  }
  return jump / top / math.pow(2 * math.pi * hz / rate, 2);
}

/// Plays [synth] for [steps] and returns the left side.
List<double> run(Synth synth, int steps, [void Function(int)? each]) {
  final b = Float32List(step * 2), x = <double>[];
  for (var i = 0; i < steps; i++) {
    each?.call(i);
    synth.process(b, step);
    for (var k = 0; k < step; k++) {
      x.add(b[k * 2]);
    }
  }
  return x;
}

/// A plain 300 Hz hum on every note, standing in for a kind of source
/// not written yet. Under middle C it also shuts the filter, for its own
/// note only, as a modulation of one note would.
class _Hum extends Source {
  static final _cutoff = Settings.at('filter.cutoff');
  double _turn = 0;

  @override
  void start(Voice v) => _turn = 0;

  @override
  bool wide(Voice v) => false;

  @override
  void add(Voice v, Float64List l, Float64List r) {
    if (v.note < 60) v.now[_cutoff] = 150;
    for (var i = 0; i < Voice.block; i++) {
      _turn += 300 / v.rate;
      final x = 0.5 * math.sin(2 * math.pi * _turn);
      l[i] += x;
      if (!identical(l, r)) r[i] += x;
    }
  }
}

void main() {
  test('a knob turned while a note sounds is a slope, not a click', () {
    const base = {
      'osc1.wave': 0.0,
      'filter.type': 0.0,
      'voice.spread': 0.0,
      // The note's own start comes back before the knob is turned.
      'echo.time': 0.3,
    };
    for (final (id, a, b) in [
      ('osc1.level', 0.8, 0.3),
      ('filter.cutoff', 400.0, 3000.0),
      ('filter.resonance', 0.1, 0.8),
      ('filter.drive', 0.0, 0.7),
      ('voice.volume', -6.0, -20.0),
      ('osc1.pan', 0.0, 0.8),
      ('dirt.drive', 0.0, 4.0),
      ('room.mix', 0.0, 0.6),
      ('ensemble.mix', 0.0, 0.7),
      ('eq.low', 0.0, 9.0),
      ('eq.mid', 0.0, -12.0),
      ('eq.high', 9.0, 0.0),
      ('phaser.mix', 0.0, 0.8),
      ('phaser.mix', 0.8, 0.0),
      ('echo.mix', 0.0, 0.7),
      ('echo.mix', 0.7, 0.0),
      for (final id in const [
        'vowel.mix', 'shift.mix', 'flanger.mix', 'rotor.mix', //
        'chop.depth', 'squeeze.much',
      ]) ...[(id, 0.0, 0.7), (id, 0.7, 0.0)],
    ]) {
      final s = Synth()..use(clean({...base, id: a}));
      s.noteOn(57, 0.8);
      final x = run(s, 2000, (i) {
        if (i == 1000) s.use(clean({...base, id: b}));
      });
      // The first version jumped by 12 to 460 times a pure tone's bend.
      final sharp = corner(x, 15000, 20000, 220);
      expect(sharp, lessThan(3), reason: '$id: $sharp');
      // And it gets there.
      final end = run(s, 600);
      final t = Synth()..use(clean({...base, id: b}));
      t.noteOn(57, 0.8);
      final want = run(t, 2600);
      expect(
        db(rms(end, 6000) / rms(want, 38000)),
        // (The ensemble's copies, the reverb's delays and the phaser are
        // somewhere else in their wander.)
        closeTo(0, RegExp('ensemble|room|phaser').hasMatch(id) ? 3 : 0.5),
        reason: id,
      );
    }
  });

  test('switches jump and a new sound with nothing sounding starts there', () {
    final s = Synth()..use(clean({'filter.cutoff': 300}));
    s.use(clean({'filter.cutoff': 5000}));
    s.noteOn(60, 1);
    final t = Synth()..use(clean({'filter.cutoff': 5000}));
    t.noteOn(60, 1);
    expect(run(s, 50), run(t, 50));
  });

  test('hard drive rounds off: it does not fold or run away', () {
    double folded(Map<String, double> v, int key) => alias(
      render(clean({'osc1.wave': 2, ...v}), notes: [PlayedNote(key, 0, 1.2)]),
      440 * math.pow(2, (key - 69) / 12).toDouble(),
    );
    // The first version: -32, -54 and -35 dB.
    expect(folded({'filter.type': 0, 'filter.drive': 1}, 84), lessThan(-41));
    expect(folded({'filter.type': 4, 'filter.drive': 1}, 84), lessThan(-58));
    expect(folded({'dirt.drive': 24, 'dirt.tone': 18000}, 84), lessThan(-58));

    // Every stage of the ladder has a ceiling, however hard it is pushed.
    final g = math.tan(math.pi * 2000 / 88200);
    for (final push in [3.0, 30.0, 3000.0]) {
      final x = Float64List.fromList([
        for (var i = 0; i < 8820; i++) i % 400 < 200 ? push : -push,
      ]);
      Ladder().run(x, x.length, 0, g, g, 0);
      // (Pushed by 3000 the first version came out at 3000.)
      expect(
        x.map((v) => v.abs()).reduce(math.max),
        inInclusiveRange(0.9, 3.7),
      );
    }
    final soft = Float64List.fromList([
      for (var i = 0; i < 8820; i++) 40 * math.sin(i * 0.05),
    ]);
    Ceiling().run(soft, soft.length, 1.5);
    expect(
      soft.map((v) => v.abs()).reduce(math.max),
      inInclusiveRange(1.4, 1.5),
    );
    // A quiet sound goes through it as it is.
    final quiet = Float64List.fromList([
      for (var i = 0; i < 8820; i++) 0.05 * math.sin(i * 0.05),
    ]);
    final was = rms(quiet);
    Ceiling().run(quiet, quiet.length, 1.5);
    expect(db(rms(quiet) / was), closeTo(0, 0.02));
  });

  test('drive is as loud on every filter', () {
    for (final type in [0.0, 4.0]) {
      final levels = [
        for (final d in [0.0, 0.5, 1.0])
          db(
            rms(
              render(
                clean({
                  'filter.type': type,
                  'filter.cutoff': 900,
                  'filter.drive': d,
                  'osc1.wave': 2,
                }),
                notes: [const PlayedNote(45, 0, 1.5)],
              ).channels[0],
              20000,
              60000,
            ),
          ),
      ];
      // The smooth filter used to come out 8 dB louder at full drive.
      expect(levels[1] - levels[0], inInclusiveRange(0, 5), reason: '$type');
      expect(levels[2] - levels[0], inInclusiveRange(-2, 3), reason: '$type');
    }
  });

  test('a full chord over a full chord cuts nothing off short', () {
    final s = Synth()
      ..use(
        clean({
          'osc1.wave': 0,
          'voice.notes': 16,
          'amp.release': 3,
          'filter.type': 0,
        }),
      );
    final x = run(s, 1200, (i) {
      if (i == 0) {
        for (var k = 0; k < 16; k++) {
          s.noteOn(40 + k, 0.8);
        }
      }
      if (i == 400) s.allOff();
      if (i == 500) {
        for (var k = 0; k < 16; k++) {
          s.noteOn(41 + k, 0.8);
        }
      }
    });
    // 16 sines up to 330 Hz: nothing sharper than their own bends added up.
    expect(corner(x, 7000, 12000, 330), lessThan(6));
  });

  test('a new kind of source plugs in, and a control can move for one '
      'note alone', () {
    sourceKinds.add((_) => _Hum());
    addTearDown(sourceKinds.removeLast);
    // The hum goes through the same filter, envelopes and effects.
    final hum = Report.of(
      render(
        clean({'osc1.level': 0, 'filter.cutoff': 20000}),
        notes: [const PlayedNote(72, 0, 1)],
      ),
    );
    expect(hum.pitch, closeTo(300, 2));
    final shut = render(
      clean({'osc1.level': 0, 'filter.cutoff': 30}),
      notes: [const PlayedNote(72, 0, 1)],
    );
    expect(
      db(
        rms(shut.channels[0]) /
            rms(
              render(
                clean({'osc1.level': 0, 'filter.cutoff': 20000}),
                notes: [const PlayedNote(72, 0, 1)],
              ).channels[0],
            ),
      ),
      lessThan(-20),
    );
    // Under middle C the hum shuts its own note's filter; the other
    // notes of the same sound are left alone.
    double bright(int key) => Report.of(
      render(clean({'osc1.wave': 2}), notes: [PlayedNote(key, 0, 1)]),
    ).brightness;
    expect(bright(57), lessThan(300));
    expect(bright(64), greaterThan(550));
  });

  group('reverb', () {
    Float64List ring(
      double size,
      double time, {
      int seconds = 6,
      double dark = 0.45,
    }) {
      final room = Room(44100);
      final n = 44100 * seconds;
      final b = Float32List(n * 2)
        ..[0] = 1
        ..[1] = 1;
      for (var at = 0; at < n; at += 441) {
        room.process(
          Float32List.sublistView(b, at * 2, (at + 441) * 2),
          441,
          mix: 1,
          time: time,
          size: size,
          dark: dark,
          wait: 0,
        );
      }
      return Float64List.fromList([for (var i = 0; i < n; i++) b[i * 2]]);
    }

    /// How like noise it is round [ms]: 1 is as thick as noise.
    double thick(Float64List x, int ms) {
      final c = ms * 44, sd = rms(x, c - 441, c + 441);
      var k = 0;
      for (var i = c - 441; i < c + 441; i++) {
        if (x[i].abs() > sd) k++;
      }
      return k / 882 / 0.3173;
    }

    test('begins at once and thickens quickly, even in the biggest room', () {
      for (final (size, time) in [(0.2, 0.6), (0.6, 2.2), (0.95, 4.2)]) {
        final x = ring(size, time);
        // The first version was silent for up to 60 ms and reached 0.4 to
        // 0.84 at 80 ms.
        expect(rms(x, 0, 1323), greaterThan(1e-3), reason: '$size');
        expect(thick(x, 40), greaterThan(0.4), reason: '$size');
        expect(thick(x, 80), greaterThan(0.7), reason: '$size');
      }
    });

    test('dies away in the time asked and goes quiet', () {
      final x = ring(0.6, 2.2, seconds: 8, dark: 0);
      final early = rms(x, 4410, 8820),
          late = rms(x, 44100 + 4410, 44100 + 8820);
      // One second on it is down by 60 dB * 1 / 2.2.
      expect(db(late / early), closeTo(-60 / 2.2, 4));
      expect(rms(x, 44100 * 7, 44100 * 8), lessThan(1e-6));
      expect(x.every((v) => v.isFinite), isTrue);
    });
  });
}
