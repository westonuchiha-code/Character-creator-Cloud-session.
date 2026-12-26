import 'dart:math' as math;
import 'dart:typed_data';

import 'package:chip_synth/chip_synth.dart';
import 'package:test/test.dart';

const _sr = 48000.0;

/// How loud [hz] is in [x] (a windowed single-frequency probe).
double _at(List<double> x, double hz) {
  var re = 0.0, im = 0.0;
  for (var i = 0; i < x.length; i++) {
    final w = 0.5 - 0.5 * math.cos(2 * math.pi * i / x.length);
    re += x[i] * w * math.cos(2 * math.pi * hz * i / _sr);
    im += x[i] * w * math.sin(2 * math.pi * hz * i / _sr);
  }
  return math.sqrt(re * re + im * im) / x.length;
}

double _db(double a, double b) => 20 * math.log(a / b) / math.ln10;

void main() {
  test('a high wavetable note keeps every overtone that fits', () {
    final saw = Wavetable.fromCycles([
      [for (var i = 0; i < 2048; i++) 1 - 2 * i / 2048],
    ]);
    // Both sides of the octave edges (3000, 6000, 12000 Hz at 48 kHz).
    for (final hz in [1600.0, 2990.0, 3100.0, 5500.0, 6100.0, 7900.0]) {
      final x = [
        for (var i = 0; i < 9600; i++)
          saw.sample((i * hz / _sr) % 1, 0, hz / _sr),
      ];
      final base = _at(x, hz);
      for (var h = 2; h * hz < _sr / 2; h++) {
        expect(
          _db(_at(x, h * hz), base),
          closeTo(-20 * math.log(h) / math.ln10, 1.5),
          reason: '$hz Hz, overtone $h',
        );
      }
      // And nothing folds back down.
      expect(_db(_at(x, hz * 0.53) + 1e-9, base), lessThan(-50));
    }
  });

  test('the AdLib chime is heard at the note asked for', () {
    final chip = chipById('opl2');
    for (final hz in [220.0, 440.0, 880.0, 1760.0]) {
      final v = chip.create('chime', _sr);
      final x = <double>[];
      for (var i = 0; i < 24000; i++) {
        if (i % 685 == 0) v.latch(hz, 1, 0.5);
        final y = v.next();
        if (i > 2400) x.add(y);
      }
      final base = _at(x, hz);
      for (var h = 2; h < 16 && h * hz < 20000; h++) {
        expect(
          _db(_at(x, h * hz) + 1e-9, base),
          lessThan(-6),
          reason: '$hz Hz, partial $h',
        );
      }
    }
  });

  test('the speech chip clock moves a whisper, voice size and pace', () {
    Float32List say(double clock, {double pitch = 110}) => renderSpeech(
      textToSpeech('haaah'),
      SpeechSettings(whisper: true, clock: clock, pitch: pitch),
      rate: _sr,
    );
    double peak(Float32List x) {
      var best = 0.0, at = 0.0;
      for (var hz = 200.0; hz < 1600; hz *= 1.02) {
        // Smoothed over a third of an octave: a whisper is noise.
        var e = 0.0;
        for (var k = -6; k <= 6; k++) {
          final v = _at(x, hz * math.pow(2, k / 36));
          e += v * v;
        }
        if (e > best) (best, at) = (e, hz);
      }
      return at;
    }

    final low = say(0.8), mid = say(1), high = say(1.25);
    expect(peak(low), lessThan(peak(mid)));
    expect(peak(mid), lessThan(peak(high)));
    expect(low.length, greaterThan(high.length));
    // As on the chip, the pitch setting leaves a whisper alone.
    expect(say(1, pitch: 220), mid);
  });

  test('the clock is saved only when it was turned', () {
    expect(const SpeechSettings().toJson().containsKey('clock'), isFalse);
    final j = const SpeechSettings(clock: 1.3).toJson();
    expect(SpeechSettings.fromJson(j).clock, 1.3);
    expect(SpeechSettings.fromJson(const {'clock': 9}).clock, 2);
  });
}
