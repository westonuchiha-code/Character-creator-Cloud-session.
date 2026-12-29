import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/src/pattern.dart';
import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

/// What a pattern plays: `beat key velocity`, and `beat -key` for let go.
List<String> play(
  Map<String, double> set, {
  List<int> keys = const [60, 64, 67],
  double beats = 2,
  void Function(int step, Float64List s)? each,
}) {
  final s = Float64List.fromList([for (final p in params) set[p.id] ?? p.def]);
  final beat = Beat(), out = <String>[];
  String at() => (beat.at + 1e-6).toStringAsFixed(2);
  final p = PatternPlayer(
    beat,
    (k, v) => out.add('${at()} $k ${v.toStringAsFixed(2)}'),
    (k) => out.add('${at()} -$k'),
    1,
  );
  for (final k in keys) {
    if (!p.press(s, k, 1)) out.add('straight $k');
  }
  const n = 100;
  for (var i = 0; i < beats * n; i++) {
    each?.call(i, s);
    p.next(s, 0);
    beat.at = (i + 1) / n;
  }
  return out;
}

List<int> keysOf(List<String> x) => [
  for (final l in x)
    if (!l.contains('-')) int.parse(l.split(' ')[1]),
];
double mode(String m) => arpModes.indexOf(m).toDouble();
double long(String l) => lengths.indexOf(l).toDouble();

void main() {
  test('each way of going through the keys', () {
    List<int> go(String m, [double octaves = 1]) =>
        keysOf(play({'arp.mode': mode(m), 'arp.octaves': octaves}));
    expect(go('up'), [60, 64, 67, 60, 64, 67, 60, 64]);
    expect(go('down'), [67, 64, 60, 67, 64, 60, 67, 64]);
    expect(go('up_down'), [60, 64, 67, 64, 60, 64, 67, 64]);
    expect(go('up', 2), [60, 64, 67, 72, 76, 79, 60, 64]);
    expect(
      keysOf(play({'arp.mode': mode('as_played')}, keys: [67, 60, 64])).take(4),
      [67, 60, 64, 67],
    );
    expect(go('together').take(6), [60, 64, 67, 60, 64, 67]);
    final any = go('random');
    expect(any, hasLength(8));
    expect(any.toSet().difference({60, 64, 67}), isEmpty);
    expect(go('random'), any);
    expect(play({'arp.mode': mode('up_down')}, keys: [60]), hasLength(16));
    expect(play({}), ['straight 60', 'straight 64', 'straight 67']);
    expect(play({'arp.mode': mode('held')}), hasLength(3));
  });

  test('steps: length, how long held, swing, rests, touch, shift', () {
    final base = {'arp.mode': mode('up'), 'arp.length': long('1/8')};
    expect(play({...base, 'arp.gate': 0.5}, keys: [60], beats: 1), [
      '0.00 60 1.00', '0.25 -60', '0.50 60 1.00', '0.75 -60', //
    ]);
    // A full shuffle: long, short.
    expect(
      play(
        {...base, 'arp.swing': 2 / 3, 'arp.gate': 0.5},
        keys: [60],
      ).where((l) => !l.contains('-')).map((l) => l.split(' ').first),
      ['0.00', '0.67', '1.00', '1.67'],
    );
    expect(
      play(
        {
          ...base,
          'arp.steps': 3,
          'seq.touch2': 0,
          'seq.touch3': 0.5,
          'seq.shift3': -12,
          'arp.gate': 0.5,
        },
        keys: [60],
        beats: 2.5,
      ).where((l) => !l.contains('-')),
      ['0.00 60 1.00', '1.00 48 0.50', '1.50 60 1.00'],
    );
  });

  test('a tie runs into the next step, and the same note goes on', () {
    final base = {
      'arp.mode': mode('together'),
      'arp.length': long('1/4'),
      'arp.steps': 2.0,
      'arp.gate': 0.5,
      'seq.tie1': 1.0,
    };
    // The next one starts before this one is let go.
    expect(play({...base, 'seq.shift2': 5}, keys: [60]), [
      '0.00 60 1.00', '1.00 65 1.00', '1.00 -60', '1.50 -65', //
    ]);
    expect(play(base, keys: [60]), ['0.00 60 1.00', '1.50 -60']);
  });

  test('the moving row: in jumps and smoothly', () {
    double at(double slide, double beat) {
      final s = Float64List.fromList([for (final p in params) p.def]);
      void set(String id, double v) =>
          s[params.indexWhere((p) => p.id == id)] = v;
      set('arp.mode', mode('held'));
      set('arp.length', long('1/4'));
      set('arp.steps', 2);
      set('arp.slide', slide);
      set('seq.turn1', 1);
      set('seq.turn2', -1);
      final b = Beat()..at = beat;
      final p = PatternPlayer(b, (_, _) {}, (_) {}, 1)..next(s, 0);
      return p.turn;
    }

    expect(at(0, 0.5), 1);
    expect(at(0, 1.01), -1);
    expect(at(1, 1.5), closeTo(0, 1e-6));
    expect(at(0.5, 1.5), closeTo(-1, 1e-6));
  });

  test('turned on and off while keys are held', () {
    final m = params.indexWhere((p) => p.id == 'arp.mode');
    final out = play(
      {},
      keys: [60, 64],
      beats: 1.5,
      each: (i, s) => s[m] = i >= 50 && i < 100 ? mode('up') : 0,
    );
    expect(out, [
      'straight 60', 'straight 64', '0.50 -60', '0.50 -64', //
      '0.50 60 1.00', '0.65 -60', '0.75 64 1.00', '0.90 -64', //
      '1.00 60 1.00', '1.00 64 1.00',
    ]);
  });

  /// Where a sound comes up out of silence, in seconds.
  List<double> starts(Audio a) {
    final out = <double>[];
    const w = 64;
    var quiet = true;
    for (var i = 0; i + w < a.length; i += w) {
      var top = 0.0;
      for (var k = i; k < i + w; k++) {
        top = math.max(top, a.channels[0][k].abs());
      }
      if (quiet && top > 0.02) out.add(i / a.rate);
      if (top > 0.02) quiet = false;
      if (top < 0.004) quiet = true;
    }
    return out;
  }

  Patch ticks(Map<String, double> more) => Patch(
    name: 'Ticks',
    values: {
      'filter.cutoff': 18000,
      'amp.release': 0.02,
      'tempo.bpm': 150,
      'arp.mode': mode('up'),
      'arp.gate': 0.3,
      ...more,
    },
  );

  test('heard in time, at the tempo, and over when the keys are up', () {
    final p = ticks({});
    final a = render(
      p,
      notes: const [PlayedNote(60, 0, 1), PlayedNote(67, 0, 1)],
    );
    final at = starts(a);
    expect(at, hasLength(10));
    for (final (i, t) in at.indexed) {
      expect(t, closeTo(i * 0.1, 0.004), reason: 'step $i');
    }
    expect(a.seconds, lessThan(1.2));
    // The same whatever size it is asked for in.
    final s = Synth()..use(p);
    s.noteOn(60, 0.8);
    final one = Float32List(9600 * 2);
    s.process(one, 9600);
    final t = Synth()..use(p);
    t.noteOn(60, 0.8);
    final b = Float32List(960 * 2);
    for (var i = 0; i < 10; i++) {
      t.process(b, 960);
      for (var k = 0; k < b.length; k += 97) {
        expect(b[k], closeTo(one[i * 1920 + k], 1e-3));
      }
    }
  });

  test('layers keep together, by the first sound\'s tempo', () {
    final p = ticks({'zone.high': 60}).withLayers([
      ticks({'zone.low': 61, 'tempo.bpm': 47}),
    ]);
    final both = render(
      p,
      notes: const [PlayedNote(60, 0, 1), PlayedNote(72, 0.33, 0.67)],
    );
    // The second one comes in on a step, not between two.
    expect(starts(both), hasLength(10));
  });

  test('echo, wobble and chop in time with the tempo', () {
    Audio go(Map<String, double> v) => render(
      Patch(name: 'x', values: {'filter.cutoff': 9000, ...v}),
      notes: const [PlayedNote(57, 0, 1.2)],
    );
    void same(Map<String, double> free, Map<String, double> sync) {
      final a = go(free), b = go({...sync, 'tempo.bpm': 100});
      expect(b.length, closeTo(a.length, 64));
      for (var i = 0; i < 50000; i += 91) {
        expect(b.channels[0][i], closeTo(a.channels[0][i], 1e-4));
      }
    }

    double sync(String l) => long(l) + 1;
    same(
      {'echo.mix': 0.5, 'echo.time': 0.45},
      {'echo.mix': 0.5, 'echo.sync': sync('1/8d')},
    );
    same(
      {'lfo1.filter': 3, 'lfo1.rate': 100 / 60, 'lfo1.restart': 1},
      {'lfo1.filter': 3, 'lfo1.sync': sync('1/4'), 'lfo1.restart': 1},
    );
    same(
      {'chop.depth': 1, 'chop.rate': 5},
      {'chop.depth': 1, 'chop.sync': sync('1/8t')},
    );
  });

  test('its moving row turns what it is connected to', () {
    Audio go(double by) => render(
      ticks({
        'arp.mode': mode('held'),
        'arp.length': long('1/4'),
        'arp.steps': 2,
        'filter.cutoff': 800,
        'seq.turn2': 1,
      }).copyWith(links: [Link('steps', 'filter.cutoff', by)]),
      notes: const [PlayedNote(45, 0, 0.8)],
    );
    double bright(Audio a, double from) {
      var s = 0.0;
      final x = a.channels[0], i0 = (from * a.rate).round();
      for (var i = i0; i < i0 + 8000; i++) {
        s += math.pow(x[i + 1] - x[i], 2);
      }
      return s;
    }

    final a = go(0.5);
    expect(bright(a, 0.5), greaterThan(bright(a, 0.1) * 2));
  });

  test('a loop: as long as its bars, and round without a seam', () {
    void round(Patch p, String what) {
      final a = renderLoop(p, keys: const [57, 64], seconds: barSeconds(p, 1));
      expect(a.length, (240 / p['tempo.bpm'] * 44100).round(), reason: what);
      final x = a.channels[0], n = x.length;
      // From the end into the start it moves no more than it does elsewhere.
      var most = 0.0;
      for (var i = 1; i < n; i++) {
        most = math.max(most, (x[i] - x[i - 1]).abs());
      }
      expect((x[0] - x[n - 1]).abs(), lessThan(most * 1.01), reason: what);
      double loud(int from, int long) {
        var s = 0.0;
        for (var i = from; i < from + long; i++) {
          s += x[i % n] * x[i % n];
        }
        return math.sqrt(s / long);
      }

      expect(most, greaterThan(0.001), reason: what);
      if (what == 'pad') {
        // No dip and no bump over the join.
        final all = loud(0, n);
        for (var i = 0; i < 12; i++) {
          expect(
            loud(n - 14000 + i * 2000, 6000) / all,
            inInclusiveRange(0.6, 1.5),
            reason: 'at $i',
          );
        }
      }
    }

    round(ticks({'echo.mix': 0.4, 'room.mix': 0.3}), 'pattern');
    round(
      Patch(
        name: 'Pad',
        values: {
          'amp.attack': 1.5,
          'voice.unison': 5,
          'voice.detune': 18,
          'voice.spread': 1,
          'ensemble.mix': 0.5,
          'filter.cutoff': 1500,
        },
      ),
      'pad',
    );
  });

  test('written as rows, read back the same, and wrong ones refused', () {
    final p = ticks({'seq.touch3': 0, 'seq.shift5': 7, 'seq.tie2': 1});
    final text = p.toText();
    expect((p.toJson()['seq']! as Map)['touch'], [1, 1, 0]);
    expect((p.toJson()['seq']! as Map)['shift'], [0, 0, 0, 0, 7]);
    expect(Patch.fromText(text).toText(), text);
    Patch read(String seq) =>
        Patch.fromText('{"format": "synth-sound/1", "seq": {$seq}}');
    expect(read('"turn": [0, -0.5]')['seq.turn2'], -0.5);
    for (final bad in [
      '"touch": [${List.filled(17, 1).join(',')}]',
      '"touch": [3]',
      '"loud": [1]',
      '"shift": ["C"]',
    ]) {
      expect(() => read(bad), throwsFormatException, reason: bad);
    }
  });
}
