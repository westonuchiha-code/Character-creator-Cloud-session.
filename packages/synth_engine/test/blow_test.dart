import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'foundation_test.dart' show db;
import 'string_test.dart' show cents, keyHz, peakNear, playKey, toneAt;

Patch _blow(String kind, [Map<String, double> more = const {}]) => clean({
  'osc1.level': 0,
  'blow.level': 0.6,
  'blow.kind': blowKinds.indexOf(kind).toDouble(),
  'blow.velocity': 0,
  'blow.air': 0,
  ...more,
});

double _loud(Audio a, double from, double to) {
  final x = a.channels[0].sublist(
    (from * a.rate).round(),
    (to * a.rate).round(),
  );
  return math.sqrt(x.fold(0.0, (s, v) => s + v * v) / x.length);
}

/// How much of the sound is above its fifth tone, in dB under the rest.
double _high(Audio a, double f) {
  var low = 0.0, high = 0.0;
  for (var n = 1; n <= 20 && n * f < 16000; n++) {
    final v = toneAt(a, n * f, .5, .9);
    n > 5 ? high += v * v : low += v * v;
  }
  return 10 * math.log(high / low) / math.ln10;
}

void main() {
  for (final kind in blowKinds) {
    test('$kind: speaks in tune and stays, soft or hard, on every key', () {
      final wrong = <String>[];
      for (final key in [31, 43, 55, 67, 79, 91]) {
        for (final more in const [
          <String, double>{},
          {'blow.push': 0.15},
          {'blow.push': 1.0},
          {'blow.place': 0.3},
          {'blow.place': 0.06, 'blow.bright': 0.9},
          {'blow.bright': 0.15},
        ]) {
          final a = playKey(_blow(kind, more), key, 1.6);
          final f = keyHz(key), at = peakNear(a, f, 60, .5);
          final off = cents(at, f), loud = db(_loud(a, .6, 1.5));
          // Nearly all of it is its own tones, not a neighbour's.
          var own = 0.0;
          for (var n = 1; n <= 40 && n * at < 20000; n++) {
            own += math.pow(toneAt(a, n * at, .6, 1.5), 2);
          }
          final all = math.pow(_loud(a, .6, 1.5), 2) / 8;
          if (off.abs() > 12 || loud < -36 || own / all < .35) {
            wrong.add(
              '$key $more: ${off.round()} ct, ${loud.round()} dB, '
              'own ${(own / all).toStringAsFixed(2)}',
            );
          }
        }
      }
      expect(wrong, isEmpty);
    });
  }

  test('pushing makes it louder, and all but the flute brighter', () {
    for (final kind in blowKinds) {
      final soft = playKey(_blow(kind, const {'blow.push': 0.25}), 50);
      final hard = playKey(_blow(kind, const {'blow.push': 0.95}), 50);
      expect(
        db(_loud(hard, .5, 1)),
        greaterThan(db(_loud(soft, .5, 1)) + (kind == 'flute' ? 0.3 : 3)),
        reason: kind,
      );
      if (kind == 'brass') {
        expect(_high(hard, keyHz(50)), greaterThan(_high(soft, keyHz(50)) + 8));
      }
    }
  });

  test('comes up as slowly as it says, with no offset', () {
    for (final kind in blowKinds) {
      final a = playKey(_blow(kind, const {'blow.start': 1.0}), 60, 2);
      expect(_loud(a, .1, .2), lessThan(_loud(a, 1.4, 1.8) * .7), reason: kind);
      final x = a.channels[0].sublist(a.rate, a.rate * 2);
      expect(
        x.fold(0.0, (s, v) => s + v).abs() / x.length,
        lessThan(.003),
        reason: kind,
      );
    }
  });

  test('never runs away, whatever is moved while it sounds', () {
    for (final kind in blowKinds) {
      final p = _blow(kind, const {
        'blow.level': 1,
        'blow.push': 1,
        'blow.bright': 1,
        'blow.air': 1,
        'blow.body': 1,
        'voice.bend': 12,
      });
      final s = Synth()..use(p);
      final block = Float32List(step * 2);
      for (final k in [24, 60, 108]) {
        s.noteOn(k, 1);
      }
      for (var i = 0; i < 44100 * 4 ~/ step; i++) {
        if (i % 500 == 0) {
          s.use(
            p.copyWith(
              change: {
                'blow.place': i % 1000 == 0 ? 0.02 : 0.5,
                'blow.kind': (i ~/ 2000 % 4).toDouble(),
              },
            ),
          );
        }
        s
          ..bend = math.sin(i / 90)
          ..process(block, step);
        for (final v in block) {
          expect(v.isFinite && v.abs() <= 1, isTrue);
        }
      }
    }
  });
}
