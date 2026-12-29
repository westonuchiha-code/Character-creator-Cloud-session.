import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'recording_test.dart' show tone;
import 'string_test.dart' show toneAt;

/// Two halves: a low tone, then a high one.
Audio _halves() {
  final a = tone(300, 2), b = tone(900, 2);
  a.channels[0].setRange(48000, 96000, b.channels[0].skip(48000));
  return a;
}

Patch _grains([Map<String, double> more = const {}]) =>
    clean({'osc1.level': 0, 'grain.level': 0.7, 'grain.wide': 0, ...more});

Audio _play(
  Audio rec, [
  Map<String, double> more = const {},
  int key = 60,
  double long = 3,
]) => render(_grains(more), recording: rec, notes: [PlayedNote(key, 0, long)]);

double _loud(Audio a, double from, double to, [int channel = 0]) {
  final x = a.channels[channel];
  var s = 0.0;
  final i0 = (from * a.rate).round(), i1 = (to * a.rate).round();
  for (var i = i0; i < i1; i++) {
    s += x[i] * x[i];
  }
  return math.sqrt(s / (i1 - i0));
}

void main() {
  test('held still it goes on from one place for as long as the key', () {
    // One second of sound, held for six.
    final low = _play(_halves(), {'grain.place': 0.2}, 60, 6);
    final high = _play(_halves(), {'grain.place': 0.8}, 60, 6);
    for (final t in [0.5, 2.5, 5.0]) {
      expect(_loud(low, t, t + .5), greaterThan(.03));
      expect(
        toneAt(low, 300, t, t + .5),
        greaterThan(toneAt(low, 900, t, t + .5) * 20),
      );
      expect(
        toneAt(high, 900, t, t + .5),
        greaterThan(toneAt(high, 300, t, t + .5) * 20),
      );
    }
  });

  test('sprayed over the start it turns back, not to the silent end', () {
    final knock = tone(300, 2);
    knock.channels[0].fillRange(48000, 96000, 0);
    double much(double place) => _loud(
      _play(knock, {'grain.place': place, 'grain.spray': 0.2, 'grain.many': 9}),
      .5,
      2.5,
    );
    expect(much(0), closeTo(much(0.22), much(0.22) * .25));
  });

  test('travels through it at the speed it is told, both ways', () {
    for (final (travel, place) in [(0.5, 0.0), (1.0, 0.0), (-1.0, 0.99)]) {
      final a = _play(_halves(), {
        'grain.travel': travel,
        'grain.place': place,
        'grain.spray': 0,
        'grain.size': 0.05,
      });
      // Half way through is where the tone changes.
      final turn = 1 / travel.abs(), first = travel > 0 ? 300.0 : 900.0;
      final second = 1200 - first;
      expect(
        toneAt(a, first, turn - .4, turn - .1),
        greaterThan(toneAt(a, second, turn - .4, turn - .1) * 5),
        reason: '$travel',
      );
      expect(
        toneAt(a, second, turn + .1, turn + .4),
        greaterThan(toneAt(a, first, turn + .1, turn + .4) * 5),
        reason: '$travel',
      );
    }
  });

  test('keys tune it without changing where it is, notes make a chord', () {
    final rec = tone(300, 2);
    final up = _play(rec, const {}, 72);
    expect(toneAt(up, 600, 1, 2), greaterThan(toneAt(up, 300, 1, 2) * 20));
    final fixed = _play(rec, const {'grain.keys': 0}, 72);
    expect(toneAt(fixed, 300, 1, 2), greaterThan(toneAt(fixed, 600, 1, 2) * 9));
    final chord = _play(
      rec,
      {
        'grain.notes': grainNotes.indexOf('major').toDouble(),
        'grain.many': 12,
        'grain.size': 0.2,
      },
      60,
      6,
    );
    final none = toneAt(chord, 330, .5, 5.5);
    for (final st in [0, 4, 7, 12]) {
      expect(
        toneAt(chord, 300 * math.pow(2, st / 12).toDouble(), .5, 5.5),
        greaterThan(none * 3),
        reason: '$st',
      );
    }
  });

  test('played high it folds nothing back down', () {
    // Only tones near the top: two octaves up all of it is out of hearing.
    final a = _play(tone(9000, 2), const {
      'grain.semis': 24,
      'grain.size': 0.2,
    });
    final heard = _play(tone(9000, 2), const {'grain.size': 0.2});
    expect(_loud(a, .5, 2), lessThan(_loud(heard, .5, 2) * .01));
  });

  test('about as loud however many there are, wide only when asked', () {
    final dice = math.Random(4);
    final noise = Audio([
      Float64List.fromList([
        for (var i = 0; i < 96000; i++) dice.nextDouble() - .5,
      ]),
    ], 48000);
    final all = [
      for (final many in [1.0, 4.0, 12.0, 24.0])
        _loud(
          _play(noise, {'grain.many': many, 'grain.spray': .5}, 60, 4),
          .5,
          3.5,
        ),
    ];
    expect(all.reduce(math.max) / all.reduce(math.min), lessThan(2));
    double apart(double wide) {
      final a = _play(noise, {'grain.wide': wide, 'grain.spray': .5});
      var d = 0.0;
      for (var i = 30000; i < 90000; i++) {
        d += (a.channels[0][i] - a.channels[1][i]).abs();
      }
      return d / 60000;
    }

    expect(apart(0), lessThan(1e-6));
    expect(apart(1), greaterThan(.01));
  });

  test('never clicks, runs away or stops, whatever is moved', () {
    final s = Synth();
    final p = _grains(const {
      'grain.many': 24,
      'grain.size': 0.5,
      'grain.wide': 1,
      'grain.back': .5,
      'grain.scatter': 24,
      'voice.bend': 24,
    });
    final rec = Recording.prepare(tone(330, 0.02), p);
    s.use(p, recording: rec);
    for (final k in [24, 60, 108]) {
      s.noteOn(k, 1);
    }
    final block = Float32List(step * 2);
    var heard = 0.0;
    for (var i = 0; i < 44100 * 3 ~/ step; i++) {
      if (i % 400 == 0) {
        s.use(
          p.copyWith(
            change: {
              'grain.size': i % 800 == 0 ? .004 : .6,
              'grain.place': (i % 7) / 6,
              'grain.travel': (i % 5) - 2.0,
              'grain.many': i % 1200 == 0 ? .3 : 24,
            },
          ),
          recording: rec,
        );
      }
      s
        ..bend = math.sin(i / 90)
        ..process(block, step);
      for (final v in block) {
        expect(v.isFinite && v.abs() <= 1, isTrue);
        if (i > 44100 * 2 ~/ step) heard = math.max(heard, v.abs());
      }
    }
    expect(heard, greaterThan(.01));

    // A steady tone in grains with soft edges has no jumps in it.
    final x = _play(tone(200, 2), const {'grain.many': 6}).channels[0];
    var jump = 0.0;
    for (var i = 1; i < x.length; i++) {
      jump = math.max(jump, (x[i] - x[i - 1]).abs());
    }
    expect(jump, lessThan(.06));
  });
}
