import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/src/filter.dart';
import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

Patch clean(Map<String, double> v) => Patch(
  name: 't',
  values: {
    'voice.drift': 0,
    'filter.cutoff': 20000,
    'filter.resonance': 0,
    'filter.drive': 0,
    'filter.keys': 0,
    'filter.type': 4,
    'amp.sustain': 1,
    ...v,
  },
);

double level(Float64List x) =>
    math.sqrt(x.fold(0.0, (s, v) => s + v * v) / x.length);

/// The loudest thing that is not one of [f]'s overtones, in dB under the
/// loudest that is.
double alias(Audio a, double f) {
  const size = 32768;
  final m = spectrum(a.channels[0], a.rate ~/ 4, size);
  var top = 0.0, wrong = 0.0;
  for (var k = 40; k < m.length; k++) {
    final hz = k * a.rate / size;
    if (hz > 18000) break;
    final h = (hz / f).round();
    if (h > 0 && (hz - h * f).abs() < 12) {
      top = math.max(top, m[k]);
    } else {
      wrong = math.max(wrong, m[k]);
    }
  }
  return 10 * math.log(wrong / top) / math.ln10;
}

void main() {
  test('no wave aliases, even near the top of the keyboard', () {
    for (final wave in [1.0, 2.0, 3.0]) {
      for (final key in [60, 84, 96, 103]) {
        final a = render(
          clean({'osc1.wave': wave, 'osc1.width': 0.3}),
          notes: [PlayedNote(key, 0, 1.2)],
        );
        final got = alias(a, 440 * math.pow(2, (key - 69) / 12).toDouble());
        printOnFailure('wave $wave key $key: $got');
        expect(got, lessThan(-60), reason: 'wave $wave key $key');
      }
    }
  });

  test('notes are in tune', () {
    for (final key in [36, 57, 69, 81]) {
      final r = Report.of(render(clean({}), notes: [PlayedNote(key, 0, 1)]));
      final want = 440 * math.pow(2, (key - 69) / 12);
      expect(1200 * math.log(r.pitch! / want) / math.ln2, closeTo(0, 4));
    }
  });

  test('the filters cut where they say and stay steady when pushed', () {
    const rate = 88200.0;
    double at(double hz, void Function(Float64List) run) {
      final x = Float64List(44100);
      for (var i = 0; i < x.length; i++) {
        x[i] = 0.02 * math.sin(2 * math.pi * hz * i / rate);
      }
      run(x);
      return 20 *
          math.log(level(x.sublist(22050)) / (0.02 / math.sqrt2)) /
          math.ln10;
    }

    final g = math.tan(math.pi * 1000 / rate);
    void ladder(Float64List x) => Ladder().run(x, x.length, 0, g, g, 0);
    void smooth(Float64List x) => Smooth().run(x, x.length, 0, g, g, 1.414);
    expect(at(1000, ladder), closeTo(-12, 0.5));
    expect(at(8000, ladder), lessThan(-60));
    expect(at(1000, smooth), closeTo(-3, 0.5));
    expect(at(8000, smooth), closeTo(-36, 2));
    for (var mode = 0; mode < 4; mode++) {
      final x = Float64List(88200);
      for (var i = 0; i < x.length; i++) {
        x[i] = i % 200 < 100 ? 8 : -8;
      }
      final y = Float64List.fromList(x);
      Ladder().run(x, x.length, mode, 0.001, 0.9, 4.25);
      Smooth().run(y, y.length, mode, 0.001, 0.9, 0.012);
      for (final v in [...x, ...y]) {
        expect(v.abs(), lessThan(200));
      }
    }
  });

  test('resonance whistles at the cutoff', () {
    final r = Report.of(
      render(
        clean({
          'osc1.level': 0,
          'mix.noise': 0.02,
          'filter.type': 0,
          'filter.cutoff': 700,
          'filter.resonance': 1,
        }),
        notes: [const PlayedNote(60, 0, 2)],
      ),
    );
    expect(r.pitch, closeTo(700, 25));
  });
}
