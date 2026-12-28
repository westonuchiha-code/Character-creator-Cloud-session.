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

  test('played far up, nothing in it folds back down', () {
    double level(Audio rec, double semis) {
      final x = render(
        clean({'osc1.level': 0, 'rec.level': 0.8, 'rec.semis': semis}),
        recording: rec,
        notes: [const PlayedNote(60, 0, 1)],
        tail: 0.2,
      ).channels[0];
      return math.sqrt(x.fold(0.0, (s, v) => s + v * v) / x.length);
    }

    // 9 kHz three octaves up is 72 kHz: nobody should hear a thing. The
    // first version played it back at 16 kHz, as loud as the recording.
    final high = tone(9000, 1.5);
    expect(level(high, 36), lessThan(level(high, 0) * 0.003));
    expect(level(high, 19), lessThan(level(high, 0) * 0.003));
    // What can be heard up there still is.
    final low = tone(500, 1.5);
    final up = play(low, {'rec.semis': 24}, sec: 1);
    expect(up.pitch, closeTo(2000, 10));
    expect(up.loudness, closeTo(play(low, {}, sec: 1).loudness, 1));
    // A loop goes round the same at every height.
    for (final semis in [0.0, 14.0, 26.0, 38.0]) {
      final r = play(tone(220, 1), {
        'rec.semis': semis,
        'rec.loop': 1,
        'rec.loopStart': 0.313,
        'rec.loopEnd': 0.777,
      }, sec: 2);
      expect(r.seconds, greaterThan(1.9), reason: '$semis');
      expect(r.pitch, closeTo(220 * math.pow(2, semis / 12), 3 + semis));
    }
  });

  test('a low growl or engine stays clean at any length', () {
    // 28 turns a second: too low for the first version, which left as
    // much roughness as engine at some lengths (-6 dB).
    const rate = 48000;
    final engine = Float64List(rate * 5);
    for (var i = 0; i < engine.length; i++) {
      for (var h = 1; h < 12; h++) {
        engine[i] +=
            0.3 * math.sin(2 * math.pi * 28 * h * i / rate + h * h) / h;
      }
    }
    for (final by in [0.5, 0.7, 1.5, 2.0, 4.0]) {
      final x = stretch([engine], rate, by)[0];
      const size = 65536;
      final m = spectrum(x, x.length ~/ 4, size);
      var good = 0.0, all = 0.0;
      for (var k = 8; k < 2000; k++) {
        final hz = k * rate / size;
        all += m[k];
        if ((hz - (hz / 28).round() * 28).abs() < 4) good += m[k];
      }
      final rough = 10 * math.log((all - good) / all + 1e-12) / math.ln10;
      expect(rough, lessThan(-40), reason: 'x$by');
    }
  });

  test('a knock is not stretched: it comes once, as it was, in its place', () {
    const rate = 48000;
    final rnd = math.Random(3);
    final door = Float64List(rate);
    const knocks = [0.1, 0.45, 0.7];
    for (final at in knocks) {
      final s = (at * rate).round();
      for (var i = 0; i < 6000; i++) {
        door[s + i] +=
            (rnd.nextDouble() * 2 - 1) * math.exp(-i / 500) +
            0.6 * math.sin(2 * math.pi * 180 * i / rate) * math.exp(-i / 1500);
      }
    }
    for (final by in [0.5, 0.8, 2.0, 3.0]) {
      final x = stretch([door], rate, by)[0];
      expect(x.length, closeTo(rate * by, 2));
      for (final at in knocks) {
        // The knock's first 15 ms, found within 12 ms of where an even
        // stretch puts it (made shorter there is not always room for
        // that: then within 50 ms).
        final s = (at * rate).round(), want = (at * by * rate).round();
        const n = 720;
        var best = 0.0;
        final reach = by < 1 ? 2400 : 576;
        for (var lag = -reach; lag <= reach; lag++) {
          var ab = 0.0, aa = 0.0, bb = 0.0;
          for (var i = 0; i < n; i++) {
            final a = door[s + i], b = x[want + lag + i];
            ab += a * b;
            aa += a * a;
            bb += b * b;
          }
          best = math.max(best, ab / math.sqrt(aa * bb + 1e-12));
        }
        expect(best, greaterThan(0.98), reason: 'x$by, the knock at $at s');
      }
      // And no more of them than went in.
      final loud = <double>[];
      for (var s = 0; s + 240 <= x.length; s += 240) {
        loud.add(
          math.sqrt(x.sublist(s, s + 240).fold(0.0, (e, v) => e + v * v) / 240),
        );
      }
      var count = 0;
      for (var i = 2; i < loud.length; i++) {
        if (loud[i] > 0.12 &&
            loud[i] > 2.2 * math.max(loud[i - 1], loud[i - 2])) {
          count++;
        }
      }
      expect(count, 3, reason: 'x$by');
    }
    // Steady noise has none: it is stretched evenly, as loud as before.
    final hiss = Float64List.fromList([
      for (var i = 0; i < rate * 2; i++) rnd.nextDouble() * 2 - 1,
    ]);
    final long = stretch([hiss], rate, 3)[0];
    double power(Float64List v) => v.fold(0.0, (e, q) => e + q * q) / v.length;
    expect(
      10 * math.log(power(long) / power(hiss)) / math.ln10,
      closeTo(0, 1.5),
    );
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
