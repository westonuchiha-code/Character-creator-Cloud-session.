import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

/// Loudness of [from] to [to] seconds near [hz].
double _at(Audio a, double hz, double from, double to) {
  final x = a.channels[0];
  var c = 0.0, s = 0.0;
  final i0 = (from * a.rate).round(), i1 = (to * a.rate).round();
  for (var i = i0; i < i1; i++) {
    final w = 2 * math.pi * hz * i / a.rate;
    final fade = math.sin(math.pi * (i - i0) / (i1 - i0));
    c += x[i] * math.cos(w) * fade;
    s += x[i] * math.sin(w) * fade;
  }
  return math.sqrt(c * c + s * s) / (i1 - i0);
}

double _hz(int key) => 440 * math.pow(2, (key - 69) / 12).toDouble();

Patch _tone(Map<String, double> more, List<Link> links) => Patch(
  name: 'Tone',
  values: {
    'osc1.wave': 0,
    'voice.drift': 0,
    'voice.velocity': 0,
    'filter.cutoff': 20000,
    ...more,
  },
  links: links,
);

void main() {
  const up = Link('finger', 'voice.tune', 0.25); // 12 semitones

  test('a finger moves its own note and no other', () {
    final a = render(
      _tone(const {}, const [up]),
      notes: const [PlayedNote(60, 0, 1), PlayedNote(67, 0, 1)],
      gestures: Gesture.read('C4@0.3=1'),
    );
    expect(_at(a, _hz(72), 0.5, 0.9), greaterThan(0.02));
    expect(_at(a, _hz(60), 0.5, 0.9), lessThan(0.002));
    expect(_at(a, _hz(67), 0.5, 0.9), greaterThan(0.02));
    expect(_at(a, _hz(79), 0.5, 0.9), lessThan(0.002));
    expect(_at(a, _hz(60), 0.05, 0.25), greaterThan(0.02));
  });

  test('the next press of the key begins at rest; one line takes it along '
      'with each key', () {
    final again = render(
      _tone(const {}, const [up]),
      notes: const [PlayedNote(60, 0, 0.4), PlayedNote(60, 0.6, 0.5)],
      gestures: Gesture.read('C4@0.1=1'),
    );
    expect(_at(again, _hz(60), 0.7, 1), greaterThan(0.02));
    expect(_at(again, _hz(72), 0.7, 1), lessThan(0.002));
    final line = render(
      _tone(const {'voice.notes': 1}, const [up]),
      notes: const [PlayedNote(60, 0, 1.5), PlayedNote(64, 0.5, 0.5)],
      gestures: Gesture.read('C4@0.1=1'),
    );
    expect(_at(line, _hz(72), 0.2, 0.45), greaterThan(0.02));
    expect(_at(line, _hz(64), 0.6, 0.95), greaterThan(0.02));
    expect(_at(line, _hz(72), 1.1, 1.45), greaterThan(0.02));
  });

  test('a pattern\'s notes all follow it', () {
    final a = render(
      _tone(
        {
          'arp.mode': arpModes.indexOf('together').toDouble(),
          'arp.length': lengths.indexOf('1/8').toDouble(),
          'arp.gate': 1,
        },
        const [up],
      ),
      notes: const [PlayedNote(60, 0, 2)],
      gestures: Gesture.read('C4@0.9=1'),
    );
    expect(_at(a, _hz(72), 1.2, 1.9), greaterThan(0.02));
    expect(_at(a, _hz(60), 1.2, 1.9), lessThan(0.004));
  });

  test('sliding never clicks, on what notes share either', () {
    double worst(Audio a, double from, double to) {
      final x = a.channels[0];
      var most = 0.0;
      for (var i = (from * a.rate).round(); i < (to * a.rate).round(); i++) {
        most = math.max(most, (x[i + 1] - 2 * x[i] + x[i - 1]).abs());
      }
      return most;
    }

    for (final to in ['osc1.level', 'voice.volume', 'echo.mix', 'osc1.pan']) {
      final a = render(
        _tone(const {'osc1.level': 0.4}, [Link('finger', to, 0.3)]),
        notes: const [PlayedNote(57, 0, 1)],
        gestures: Gesture.read('A3@0.5=1'),
      );
      final still = math.max(worst(a, 0.2, 0.4), worst(a, 0.8, 0.95));
      expect(worst(a, 0.48, 0.6), lessThan(still * 1.6), reason: to);
    }
  });

  test('moves are read, drawn out between two times, and mistakes told', () {
    final all = Gesture.read('wheel@1=0.5 wheel@2:3=1 bend@0.5=-1 F#4@0=0.2');
    expect(all.first.value, 0.5);
    expect(all.where((g) => g.what == Hand.wheel).last.value, 1);
    expect(
      all.where((g) => g.at > 2.4 && g.at < 2.6).first.value,
      inInclusiveRange(0.7, 0.8),
    );
    expect(all.last.key, 66);
    expect(all.last.what, Hand.finger);
    expect(() => Gesture.read('whel@1=1'), throwsFormatException);
    expect(() => Gesture.read('wheel=1'), throwsFormatException);
  });

  test('without a link a finger changes nothing at all', () {
    Float64List play(String moves) =>
        render(
              Patch(name: 'x'),
              notes: const [PlayedNote(60, 0, 0.5)],
              gestures: moves.isEmpty ? const [] : Gesture.read(moves),
            ).channels[0]
            as Float64List;
    expect(play('C4@0.1=1'), play(''));
  });
}
