import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

Patch _tone(Map<String, double> more, {String wave = 'sine'}) => Patch(
  name: 'Tone',
  values: {
    'osc1.wave': waves.indexOf(wave).toDouble(),
    'voice.drift': 0,
    'filter.cutoff': 20000,
    'amp.attack': 0.002,
    'amp.decay': 0.05,
    'amp.sustain': 1,
    'amp.release': 0.02,
    ...more,
  },
);

/// How loud it is around [at] seconds.
double _loud(Audio a, double at) {
  final x = a.channels[0], i0 = ((at - 0.01) * a.rate).round();
  var s = 0.0;
  for (var i = i0; i < i0 + a.rate ~/ 50; i++) {
    if (i >= 0 && i < x.length) s += x[i] * x[i];
  }
  return math.sqrt(s / (a.rate / 50));
}

Audio _play(Patch p, {double long = 1}) =>
    render(p, notes: [PlayedNote(69, 0, long)]);

void main() {
  test('delay waits, and a key let go before that makes nothing', () {
    final p = _tone(const {'amp.delay': 0.4});
    final a = _play(p);
    expect(_loud(a, 0.36), lessThan(1e-5));
    expect(_loud(a, 0.45), greaterThan(0.05));
    expect(_loud(_play(p, long: 0.2), 0.5), lessThan(1e-5));
  });

  test('hold stays at the top before it falls', () {
    final a = _play(
      _tone(const {'amp.hold': 0.4, 'amp.decay': 0.1, 'amp.sustain': 0}),
    );
    expect(_loud(a, 0.38) / _loud(a, 0.05), closeTo(1, 0.02));
    expect(_loud(a, 0.6) / _loud(a, 0.05), lessThan(0.02));
  });

  test('rise bends the way up, and it still takes as long', () {
    double middle(double rise) {
      final a = _play(_tone({'amp.attack': 0.6, 'amp.rise': rise}));
      expect(_loud(a, 0.64) / _loud(a, 0.9), closeTo(1, 0.02), reason: '$rise');
      expect(_loud(a, 0.52) / _loud(a, 0.9), lessThan(0.999), reason: '$rise');
      return _loud(a, 0.3) / _loud(a, 0.9);
    }

    final slow = middle(0.8), even = middle(0), fast = middle(-0.8);
    expect(slow, lessThan(even * 0.5));
    expect(fast, greaterThan(even * 1.2));
  });

  test('loop goes round while the key is down, then lets go', () {
    final a = _play(
      _tone(const {
        'amp.loop': 1,
        'amp.attack': 0.05,
        'amp.decay': 0.15,
        'amp.sustain': 0,
      }),
      long: 2,
    );
    var rounds = 0;
    for (var t = 0.03; t < 2; t += 0.01) {
      if (_loud(a, t) > 0.05 &&
          _loud(a, t) >= _loud(a, t - 0.01) &&
          _loud(a, t) > _loud(a, t + 0.01)) {
        rounds++;
      }
    }
    expect(rounds, inInclusiveRange(9, 11));
    expect(_loud(a, 2.2), lessThan(1e-4));
  });

  test('a late start is the same note, whole, later', () {
    // Plucks, let go long before they are heard; one with a second sound of
    // another kind, which plays beside it.
    final saw = _tone(const {
      'amp.sustain': 0.3,
      'menv.pitch': 12,
      'filter.cutoff': 900,
      'filter.envelope': 3,
    }, wave: 'saw');
    final fm = _tone(const {
      'osc1.level': 0,
      'fm.level': 0.8,
      'op1.decay': 1,
      'op1.sustain': 0.5,
      'op2.level': 0.5,
      'op2.release': 0.4,
      'amp.release': 0.5,
    });
    for (final (what, p) in [
      ('saw', saw),
      ('fm', fm),
      ('both', saw.copyWith(second: fm, change: {'blend.place': 0.5})),
    ]) {
      final now = _play(p, long: 0.1);
      final late = _play(
        p.copyWith(
          change: const {'voice.delay': 0.5},
          second: p.second?.copyWith(change: const {'voice.delay': 0.5}),
        ),
        long: 0.1,
      );
      // Everything is a whole number of steps later.
      const steps = 0.5 * 44100 ~/ step;
      var best = double.infinity;
      for (var n = steps - 2; n <= steps + 2; n++) {
        var e = 0.0, all = 0.0;
        // The file fades its very end out, and in at its start.
        for (var i = 400; i < now.length - 3000; i++) {
          final x = now.channels[0][i];
          final j = i + n * step;
          final d = x - (j < late.length ? late.channels[0][j] : 0);
          e += d * d;
          all += x * x;
        }
        best = math.min(best, e / all);
      }
      expect(best, lessThan(1e-3), reason: what);
      expect(_loud(late, 0.45), lessThan(1e-5), reason: what);
    }
  });

  test('late notes one after another are all heard, and none hangs', () {
    final p = _tone(const {'voice.delay': 0.5, 'voice.notes': 8});
    final a = render(
      p,
      notes: [for (var i = 0; i < 4; i++) PlayedNote(69, i * 0.12, 0.05)],
    );
    for (var i = 0; i < 4; i++) {
      expect(_loud(a, 0.525 + i * 0.12), greaterThan(0.03), reason: '$i');
      expect(_loud(a, 0.605 + i * 0.12), lessThan(0.01), reason: '$i');
    }
    final s = Synth()..use(p);
    s
      ..noteOn(60, 1)
      ..allOff();
    final block = Float32List(step * 2);
    for (var i = 0; i < 44100 / step; i++) {
      s.process(block, step);
    }
    expect(s.sounding, 0);
  });
}
