import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;

/// A plain tone standing in for a recording.
Audio tone(double hz, double sec, {int rate = 48000}) => Audio([
  Float64List.fromList([
    for (var i = 0; i < sec * rate; i++)
      0.5 * math.sin(2 * math.pi * hz * i / rate),
  ]),
], rate);

Report play(Audio a, Map<String, double> v, {int key = 60, double sec = 3}) =>
    Report.of(
      render(
        clean({'osc1.level': 0, 'rec.level': 0.8, ...v}),
        recording: a,
        notes: [PlayedNote(key, 0, sec)],
      ),
    );

void main() {
  final a = tone(330, 1);

  test('a recording plays at its own pitch and length, and up the keys', () {
    final r = play(a, {});
    expect(r.pitch, closeTo(330, 1));
    expect(r.seconds, closeTo(1, 0.05));
    final up = play(a, {}, key: 72);
    expect(up.pitch, closeTo(660, 2));
    expect(up.seconds, closeTo(0.5, 0.05));
  });

  test('its length changes without its pitch', () {
    for (final by in [0.5, 2.0, 3.0]) {
      final r = play(a, {'rec.stretch': by}, sec: 4);
      expect(r.pitch, closeTo(330, 2), reason: '$by');
      expect(r.seconds, closeTo(by, 0.08), reason: '$by');
    }
  });

  test('trimmed, backwards and looped', () {
    expect(
      play(a, {'rec.start': 0.25, 'rec.end': 0.75}).seconds,
      closeTo(0.5, 0.05),
    );
    // Loud at the front only: backwards it is loud at the end.
    final x = tone(330, 1);
    for (var i = 12000; i < 48000; i++) {
      x.channels[0][i] = 0;
    }
    final back = render(
      clean({'osc1.level': 0, 'rec.level': 0.8, 'rec.reverse': 1}),
      recording: x,
      notes: [const PlayedNote(60, 0, 2)],
    ).channels[0];
    double e(int from, int to) =>
        back.sublist(from, to).fold(0.0, (s, v) => s + v * v);
    expect(e(0, 20000), lessThan(e(back.length - 11000, back.length) * 0.01));
    for (final loop in [1.0, 2.0]) {
      final r = play(a, {
        'rec.loop': loop,
        'rec.loopStart': 0.313,
        'rec.loopEnd': 0.777,
      });
      expect(r.seconds, greaterThan(2.9), reason: 'loop $loop');
    }
  });

  test('a loop has no click in it', () {
    final out = render(
      clean({
        'osc1.level': 0,
        'rec.level': 0.8,
        'rec.loop': 1,
        'rec.loopStart': 0.313,
        'rec.loopEnd': 0.777,
        'rec.loopFade': 0.3,
      }),
      recording: a,
      notes: [const PlayedNote(60, 0, 3)],
    ).channels[0];
    var top = 0.0, jump = 0.0;
    for (var i = 2000; i < 120000; i++) {
      top = math.max(top, out[i].abs());
      jump = math.max(jump, (out[i + 1] - 2 * out[i] + out[i - 1]).abs());
    }
    // A pure tone bends by (2 pi f / rate)^2 a sample, no more.
    final bend = math.pow(2 * math.pi * 330 / 44100, 2);
    expect(jump / top, lessThan(bend * 3));
  });

  test('every kind of WAV is read, and what is written reads back', () {
    final s = Audio([
      Float64List.fromList([0, 0.5, -0.5, 0.999, -1]),
      Float64List.fromList([0.25, -0.25, 0, 1, -0.125]),
    ], 48000);
    for (final bits in [16, 24]) {
      final r = readWav(writeWav(s, bits: bits));
      expect(r.rate, 48000);
      for (var c = 0; c < 2; c++) {
        for (var i = 0; i < 5; i++) {
          expect(r.channels[c][i], closeTo(s.channels[c][i], 1e-4));
        }
      }
    }
    expect(() => readWav(Uint8List(100)), throwsFormatException);
  });

  test('a sound file reads back the same, and says what is wrong', () {
    final files = Directory('sounds').listSync().whereType<File>();
    expect(files, isNotEmpty);
    for (final f in files.where((f) => f.path.endsWith('.json'))) {
      final p = Patch.fromText(f.readAsStringSync());
      final q = Patch.fromText(p.toText());
      expect(jsonEncode(q.toJson()), jsonEncode(p.toJson()));
      for (final c in params) {
        expect(q[c.id], closeTo(p[c.id], 1e-4), reason: '${f.path} ${c.id}');
      }
      final r = Report.of(render(p));
      expect(r.clipped, 0, reason: f.path);
      expect(r.click, lessThan(0.01), reason: f.path);
      expect(r.peak, lessThan(0), reason: f.path);
    }
    const bad =
        '{"format":"synth-sound/1","filter":{"cutof":3},"osc1":{"wave":"saww"}}';
    expect(() => Patch.fromText(bad), throwsFormatException);
    final said = <String>[];
    Patch.fromText(bad, problem: said.add);
    expect(said.length, 2);
    expect(said.first, contains('cutoff'));
  });
}
