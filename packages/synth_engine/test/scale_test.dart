import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/src/scale.dart';
import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'string_test.dart' show toneAt;

Patch _with(Map<String, Object> v) => clean({
  'osc1.wave': 0,
  'voice.drift': 0,
  for (final e in v.entries)
    e.key: e.value is String
        ? paramById[e.key]!.choices!.indexOf(e.value as String).toDouble()
        : (e.value as num).toDouble(),
});

Float64List _now(Patch p) => Settings(p, null).now;

List<int> _chord(Map<String, Object> v, int key) =>
    chordOf(_now(_with(v)), key);

/// The keys heard while [key] is down, by listening.
List<int> _heard(Audio a, double from, double to) {
  final all = [
    for (var k = 36; k < 97; k++) (k, toneAt(a, hz(k.toDouble()), from, to)),
  ];
  final top = all.map((x) => x.$2).reduce(math.max);
  return [
    for (final (k, v) in all)
      if (v > top * .3) k,
  ];
}

void main() {
  test('every tuning goes up the keys, and comes round where it should', () {
    expect(tunedKeys(_with({})), isNull);
    for (final t in tunings.skip(1)) {
      for (final root in [0, 7, 11]) {
        final k = tunedKeys(_with({'scale.tuning': t, 'scale.root': root}))!;
        for (var i = 1; i < 128; i++) {
          expect(k[i], greaterThan(k[i - 1] - 1e-9), reason: '$t $i');
        }
        final round = switch (t) {
          'nineteen' => 19,
          'quarter_tones' => 24,
          _ => 12,
        };
        expect(k[60 + round] - k[60], closeTo(12, 1e-9), reason: t);
        // The root itself is where a piano has it.
        final low = 60 + (root > 6 ? root - 12 : root);
        expect(k[low], closeTo(low, 1e-9), reason: t);
      }
    }
  });

  test('heard: a pure third, an own key, a lower concert pitch', () {
    double pitch(Map<String, Object> v, int key) =>
        Report.of(render(_with(v), notes: [PlayedNote(key, 0, 2)])).pitch!;
    expect(
      pitch({'scale.tuning': 'pure', 'scale.root': 'A'}, 73),
      closeTo(550, .4),
    );
    expect(
      pitch({'scale.tuning': 'own', 'scale.root': 'A', 'scale.own1': -50}, 69),
      closeTo(440 * math.pow(2, -.5 / 12), .4),
    );
    expect(pitch({'scale.a4': 415}, 69), closeTo(415, .4));
    // The sound beside it that another turns into is tuned along.
    final p = _with({'scale.a4': 415, 'blend.place': 1})
        .copyWith(second: _with({}), play: const [PlayedNote(69, 0, 2)]);
    expect(Report.of(render(p)).pitch, closeTo(415, .4));
  });

  test('no key is wrong in a scale', () {
    for (final e in scales.entries.skip(1)) {
      final s = _now(_with({'scale.keep': e.key, 'scale.root': 'D'}));
      for (var k = 0; k < 128; k++) {
        final to = kept(s, k);
        expect(e.value, contains((to - 2) % 12), reason: '${e.key} $k');
        expect((to - k).abs(), lessThan(3));
        if (e.value.contains((k - 2) % 12)) expect(to, k);
      }
    }
  });

  test('chords: by name, in the key, turned, opened, with a bass, own', () {
    expect(_chord({}, 61), [61]);
    expect(_chord({'chord.kind': 'minor_seven'}, 60), [60, 63, 67, 70]);
    // The chords of C major, one after another.
    for (final (key, notes) in [
      (60, [60, 64, 67]),
      (62, [62, 65, 69]),
      (65, [65, 69, 72]),
      (71, [71, 74, 77]),
      (59, [59, 62, 65]),
    ]) {
      expect(_chord({'chord.kind': 'in_key'}, key), notes);
      expect(
        _chord({
          'chord.kind': 'in_key',
          'scale.root': 'D',
          'scale.keep': 'major',
        }, key + 2),
        [for (final n in notes) n + 2],
      );
    }
    expect(_chord({'chord.kind': 'major', 'chord.turn': 1}, 60), [64, 67, 72]);
    expect(_chord({'chord.kind': 'major', 'chord.open': 1}, 60), [60, 67, 76]);
    expect(_chord({'chord.kind': 'major', 'chord.bass': 1}, 60), [
      48,
      60,
      64,
      67,
    ]);
    expect(
      _chord({'chord.kind': 'own', 'chord.own1': 7, 'chord.own3': -12}, 60),
      [48, 60, 67],
    );
    for (final k in chords.keys) {
      for (final key in [0, 60, 127]) {
        final c = _chord({
          'chord.kind': k,
          'chord.bass': 1,
          'chord.turn': 3,
          'chord.open': 1,
        }, key);
        expect(c, isNotEmpty);
        expect(c.every((n) => n >= 0 && n < 128), isTrue);
        expect(c.length, lessThanOrEqualTo(mostInChord));
      }
    }
  });

  test('one key is heard as its chord and is gone when it is let go', () {
    final a = render(
      _with({'chord.kind': 'minor', 'amp.release': .02}),
      notes: const [PlayedNote(60, 0, 1)],
    );
    expect(_heard(a, .3, .9), [60, 63, 67]);
    expect(a.length / a.rate, lessThan(1.3));
  });

  test('a strum comes note by note, up, down, and stops with the key', () {
    List<double> starts(String way, double long) {
      final a = render(
        _with({
          'chord.kind': 'major',
          'chord.strum': .3,
          'chord.way': way,
          'amp.release': .02,
        }),
        notes: [PlayedNote(60, 0, long)],
      );
      return [
        for (final k in [60, 64, 67])
          [
            for (var t = 0.0; t < 1.2; t += .05)
              if (toneAt(a, hz(k.toDouble()), t + .02, t + .14) > .03) t,
            9.0,
          ].first,
      ];
    }

    final up = starts('up', 1.4), down = starts('down', 1.4);
    for (var i = 0; i < 3; i++) {
      expect(up[i], closeTo(.3 * i, .11));
      expect(down[2 - i], closeTo(.3 * i, .11));
    }
    // Let go before the third.
    expect(starts('up', .4).last, 9);
  });

  test('a note two keys share goes on until both are up', () {
    final a = render(
      _with({'chord.kind': 'major', 'amp.release': .02, 'voice.notes': 16}),
      // C E G and E G# B: they share the E.
      notes: const [PlayedNote(60, 0, 1), PlayedNote(64, .2, 1.8)],
    );
    expect(_heard(a, 1.2, 1.9), [64, 68, 71]);
  });

  test('a pattern plays the notes of the chord one by one', () {
    final a = render(
      _with({
        'chord.kind': 'major',
        'arp.mode': 'up',
        'arp.length': '1/4',
        'arp.gate': .9,
        'amp.release': .02,
      }),
      notes: const [PlayedNote(60, 0, 1.9)],
    );
    for (final (i, k) in [60, 64, 67].indexed) {
      expect(_heard(a, .5 * i + .1, .5 * i + .4), [k]);
    }
  });

  test('nothing stays on, whatever is changed under the fingers', () {
    final s = Synth(), dice = math.Random(3);
    final block = Float32List(step * 2);
    final down = <int>{};
    for (var i = 0; i < 3000; i++) {
      if (i % 40 == 0) {
        s.use(
          _with({
            'chord.kind': dice.nextInt(chords.length).toDouble(),
            'chord.strum': dice.nextBool() ? 0 : .1,
            'scale.keep': dice.nextInt(scales.length).toDouble(),
            'scale.tuning': dice.nextInt(tunings.length).toDouble(),
            'arp.mode': dice.nextInt(4) == 0 ? 'up' : 'off',
            'voice.notes': dice.nextInt(3) == 0 ? 1 : 12,
            'amp.release': .01,
          }),
        );
      }
      final k = 50 + dice.nextInt(12);
      if (i % 5 == 0) {
        if (down.remove(k)) {
          s.noteOff(k);
        } else {
          down.add(k);
          s.noteOn(k, .8);
        }
      }
      if (i % 90 == 0) s.finger(k, .5);
      s.process(block, step);
      expect(block.every((v) => v.isFinite && v.abs() <= 1), isTrue);
    }
    down.forEach(s.noteOff);
    for (var i = 0; i < 3000; i++) {
      s.process(block, step);
    }
    expect(s.sounding, 0);
  });

  test('nothing stays on when the pattern or one line at a time is switched '
      'while keys are down', () {
    for (final id in ['arp.mode', 'voice.notes']) {
      for (var seed = 0; seed < 20; seed++) {
        final s = Synth(), dice = math.Random(seed), down = <int>{};
        final block = Float32List(step * 2);
        for (var i = 0; i < 400; i++) {
          if (i % 23 == 0) {
            final on = dice.nextInt(3) == 0;
            s.use(
              clean({
                'amp.release': .01,
                id: id == 'arp.mode' ? (on ? 2 : 0) : (on ? 1 : 12),
              }),
            );
          }
          final k = 50 + dice.nextInt(12);
          if (i % 5 == 0) {
            if (down.remove(k)) {
              s.noteOff(k);
            } else {
              down.add(k);
              s.noteOn(k, .8);
            }
          }
          s.process(block, step);
        }
        down.forEach(s.noteOff);
        for (var i = 0; i < 900; i++) {
          s.process(block, step);
        }
        expect(s.sounding, 0, reason: '$id $seed');
      }
    }
  });
}
