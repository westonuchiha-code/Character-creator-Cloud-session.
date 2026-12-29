import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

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

final _a2 = 110.0;

/// A saw on A2 with the first filter open.
Patch _saw(
  Map<String, double> more, {
  Map<String, String> kinds = const {},
  List<Link> links = const [],
}) => Patch(
  name: 'Saw',
  values: {
    'voice.drift': 0,
    'voice.velocity': 0,
    'filter.type': filterTypes.indexOf('smooth_low').toDouble(),
    'filter.cutoff': 18000,
    'filter.resonance': 0,
    'filter.drive': 0,
    'filter.keys': 0,
    'filter2.keys': 0,
    for (final k in kinds.entries)
      k.key: paramById[k.key]!.choices!.indexOf(k.value).toDouble(),
    ...more,
  },
  links: links,
);

Audio _play(Patch p, [String moves = '']) => render(
  p,
  notes: const [PlayedNote(45, 0, 1.2)],
  gestures: moves.isEmpty ? const [] : Gesture.read(moves),
);

double _db(double a, double b) => 20 * math.log(a / b) / math.ln10;

void main() {
  test('after the first it takes away what the first let through', () {
    final open = _play(_saw(const {}));
    final cut = _play(
      _saw(
        const {'filter2.cutoff': 400},
        kinds: {'filter2.type': 'ladder_low24'},
      ),
    );
    expect(
      _db(_at(cut, _a2, .3, 1), _at(open, _a2, .3, 1)),
      inInclusiveRange(-4, 3),
    );
    expect(
      _db(_at(cut, _a2 * 20, .3, 1), _at(open, _a2 * 20, .3, 1)),
      lessThan(-35),
    );
  });

  test('beside the first, both peaks are heard', () {
    Audio two(double mix) => _play(
      _saw(
        {
          'filter.cutoff': 440,
          'filter.resonance': 0.75,
          'filter2.cutoff': 2200,
          'filter2.resonance': 0.75,
          'filter2.mix': mix,
        },
        kinds: {
          'filter.type': 'smooth_band',
          'filter2.type': 'smooth_band',
          'filter2.route': 'beside',
        },
      ),
    );
    final one = two(0), both = two(1);
    expect(_db(_at(both, 440, .3, 1), _at(one, 440, .3, 1)).abs(), lessThan(3));
    expect(_db(_at(both, 2200, .3, 1), _at(one, 2200, .3, 1)), greaterThan(15));
  });

  test('switched on and off, and turned, while a note sounds: no click', () {
    double worst(List<double> x, int from, int to) {
      var most = 0.0;
      for (var i = from; i < to; i++) {
        most = math.max(most, (x[i + 1] - 2 * x[i] + x[i - 1]).abs());
      }
      return most;
    }

    final off = _saw(const {'osc1.wave': 0, 'filter2.cutoff': 300});
    final on = off.copyWith(change: {'filter2.type': 1});
    final s = Synth()..use(off);
    final out = <double>[];
    final block = Float32List(step * 2);
    s.noteOn(57, 0.8);
    for (var n = 0; n * step < 44100 * 2; n++) {
      if (n == 22050 ~/ step) s.use(on);
      if (n == 44100 ~/ step) s.use(off);
      s.process(block, step);
      for (var i = 0; i < step; i++) {
        out.add(block[i * 2]);
      }
    }
    final still = worst(out, 10000, 20000);
    expect(worst(out, 21500, 30000), lessThan(still * 1.7));
    expect(worst(out, 43500, 52000), lessThan(still * 1.7));
  });

  group('the touch pad', () {
    const across = Link('padx', 'voice.tune', 0.25); // 12 semitones
    test('moves what is connected, from where it was left', () {
      final p = _saw(const {'osc1.wave': 0}, links: const [across]);
      final a = _play(p, 'padx@0.5=1');
      expect(_at(a, 110, .1, .45), greaterThan(.02));
      expect(_at(a, 220, .7, 1.1), greaterThan(.02));
      expect(_at(a, 110, .7, 1.1), lessThan(.002));
      final left = p.copyWith(change: {'pad.x': 1});
      expect(_at(_play(left), 220, .2, 1), greaterThan(.02));
      // It is in the file, so a saved sound has it.
      expect(Patch.fromText(left.toText())['pad.x'], 1);
    });

    test('starting somewhere is as if it had been left there', () {
      final p = _saw(const {'osc1.wave': 0}, links: const [across]);
      final a = _play(p, 'padx@0=1');
      final b = _play(p.copyWith(change: {'pad.x': 1}));
      expect(a.channels[0], b.channels[0]);
    });

    test('is one for all layers, and moves the effects too', () {
      final p = _saw(const {'osc1.level': 0}).withLayers([
        _saw(const {'osc1.wave': 0}, links: const [across]),
      ]);
      expect(
        _at(_play(p.copyWith(change: {'pad.x': 1})), 220, .2, 1),
        greaterThan(.02),
      );
      final e = _saw(
        const {'osc1.wave': 0, 'voice.volume': -30},
        links: const [Link('pady', 'voice.volume', 0.3)],
      );
      final up = _play(e.copyWith(change: {'pad.y': 1}));
      expect(
        _db(_at(up, 110, .3, 1), _at(_play(e), 110, .3, 1)),
        closeTo(15.6, 1),
      );
    });

    test('nothing can move the pad itself', () {
      expect(
        () => Patch.fromText(
          '{"format": "synth-sound/1", "name": "x", '
          '"links": [{"from": "lfo1", "to": "pad.x", "by": 1}]}',
        ),
        throwsFormatException,
      );
    });
  });
}
