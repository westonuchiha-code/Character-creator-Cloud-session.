import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'foundation_test.dart' show corner, db, rms, run;

Patch _sound(String file) =>
    Patch.fromText(File('sounds/$file.synth.json').readAsStringSync());

/// A pure tone [semis] from the key.
Patch _tone(double semis, [Map<String, double> more = const {}]) => clean({
  'osc1.wave': 0,
  'osc1.semis': semis,
  'filter.cutoff': 20000,
  'voice.volume': -12,
  'voice.velocity': 0,
  ...more,
});

double _pitch(Patch p, int key, [double velocity = 0.8]) =>
    Report.of(render(p, notes: [PlayedNote(key, 0, 1, velocity)])).pitch!;

void main() {
  test('layers add up to the sounds played one by one', () {
    // Quiet enough that the limiter has nothing to do.
    Patch low(String f) => _sound(f).copyWith(change: {'voice.volume': -20});
    final a = low('round_bass'), b = low('glass_bell'), c = low('growl_bass');
    const notes = [PlayedNote(48, 0, 0.8), PlayedNote(55, 0.3, 0.6)];
    // Each layer has its own dice, so only what doesn't throw them is
    // the same to the last digit: compare how loud it is.
    final all = render(a.withLayers([b, c]), notes: notes);
    var power = 0.0;
    for (final p in [a, b, c]) {
      final x = render(p, notes: notes);
      power += math.pow(rms(x.channels[0], 0, 30000), 2);
    }
    expect(
      db(rms(all.channels[0], 0, 30000) / math.sqrt(power)),
      closeTo(0, 1.5),
    );
  });

  test('split: each key is answered by the layer it belongs to', () {
    final p = _tone(0, {'zone.high': 59}).withLayers([
      _tone(12, {'zone.low': 60}),
    ]);
    expect(_pitch(p, 57), closeTo(220, 1));
    expect(_pitch(p, 59), closeTo(246.9, 1));
    expect(_pitch(p, 60), closeTo(523.3, 1));
  });

  test('touch: soft and hard presses choose the layer, none twice', () {
    final p = _tone(0, {'zone.hard': 0.6}).withLayers([
      _tone(12, {'zone.soft': 0.6}),
    ]);
    expect(_pitch(p, 57, 0.59), closeTo(220, 1));
    expect(_pitch(p, 57, 0.6), closeTo(440, 1));
    expect(_pitch(p, 57, 1), closeTo(440, 1));

    // The same key hard and then soft: the first layer's note doesn't stay.
    final s = Synth()..use(p);
    s
      ..noteOn(57, 1)
      ..process(Float32List(step * 200), step * 100)
      ..noteOn(57, 0.2);
    run(s, 3000);
    expect(s.sounding, 1);
    s.noteOff(57);
    run(s, 3000);
    expect(s.sounding, 0);
  });

  test('a layer keeps its own effects, links and second sound', () {
    final dry = _tone(0), wet = _tone(0, {'room.mix': 0.6, 'room.time': 4});
    double after(Patch p) => rms(
      render(p, notes: const [PlayedNote(57, 0, 0.3)], tail: 2).channels[0],
      22050,
      30000,
    );
    final p = _tone(0, {'zone.low': 100}).withLayers([wet]);
    expect(after(p), closeTo(after(wet), after(wet) * 0.2));
    expect(() => after(dry.withLayers([dry])), throwsA(anything));

    final up = _tone(0).copyWith(
      links: const [Link('velocity', 'voice.tune', 0.25)],
      second: _tone(12),
    );
    final quiet = _tone(0, {'zone.low': 100});
    expect(_pitch(quiet.withLayers([up]), 57, 1), closeTo(440, 1));
    expect(
      _pitch(
        quiet.withLayers([
          up.copyWith(change: {'blend.place': 1}),
        ]),
        57,
        1,
      ),
      closeTo(440, 1),
    );
  });

  test('each layer plays its own recordings', () {
    Audio hum(double turn) => Audio([
      Float64List.fromList([
        for (var i = 0; i < 88200; i++) 0.5 * math.sin(i * turn),
      ]),
    ], 44100);
    final r = clean({'osc1.level': 0, 'rec.level': 0.8})
        .copyWith(recording: 'a.wav');
    final p = r.copyWith(change: {'zone.high': 59}).withLayers([
      r.copyWith(change: {'zone.low': 60, 'zone.high': 60}),
      r.copyWith(
        change: {'zone.low': 61, 'blend.place': 1, 'rec.keys': 0},
        second: r.copyWith(change: {'rec.keys': 0}),
      ),
    ]);
    double pitch(int key) => Report.of(
      render(
        p,
        recording: hum(0.03),
        layers: [(hum(0.05), null), (hum(0.03), hum(0.08))],
        notes: [PlayedNote(key, 0, 1)],
      ),
    ).pitch!;
    expect(pitch(60), closeTo(0.05 * 44100 / 2 / math.pi, 2));
    expect(pitch(72), closeTo(0.08 * 44100 / 2 / math.pi, 2));
  });

  test('added, taken away and put back while notes sound: no click', () {
    final a = _tone(0), b = a.withLayers([_tone(7)]);
    double sharp(void Function(Synth s, int i) turn, Patch from) {
      final s = Synth()..use(from);
      s.noteOn(57, 0.8);
      return corner(run(s, 2400, (i) => turn(s, i)), 8000, 38000, 330);
    }

    final still = sharp((_, _) {}, b);
    expect(
      sharp((s, i) {
        if (i == 1000) s.use(a);
        // Still on its way out when it comes back.
        if (i == 1060) s.use(b);
        if (i == 1600) s.use(a);
      }, b),
      lessThan(still * 1.6 + 0.5),
    );
  });

  test('a silent layer sleeps, and an echo still comes back', () {
    final p = _tone(0, {'zone.high': 59}).withLayers([
      _tone(0, {
        'zone.low': 60,
        'echo.mix': 0.5,
        'echo.time': 2,
        'echo.feedback': 0.5,
      }),
    ]);
    final s = Synth()..use(p);
    s.noteOn(69, 0.8);
    run(s, 300);
    s.noteOff(69);
    final x = run(s, 44100 * 7 ~/ step);
    // The echo goes from side to side; this is the left one.
    for (final at in [2, 6]) {
      final from = at * 44100;
      expect(db(rms(x, from, from + 4000)), greaterThan(-60), reason: '$at s');
    }
    run(s, 44100 * 40 ~/ step);
    s.noteOn(69, 0.8);
    expect(db(rms(run(s, 600), 5000, 9000)), greaterThan(-30));
  });

  test('lightened, it lets go of a dying note first, then the oldest', () {
    final s = Synth()
      ..use(
        _tone(0, {'amp.release': 5}).withLayers([
          _tone(12, {'amp.release': 5}),
        ]),
      );
    s
      ..noteOn(50, 0.8)
      ..noteOn(57, 0.8);
    run(s, 300);
    s.noteOff(57);
    run(s, 300);
    expect(s.sounding, 4);
    expect(s.lighten() && s.lighten(), isTrue);
    run(s, 300);
    expect(s.sounding, 2);
    // The one still held is what is left.
    s.noteOff(50);
    expect(s.lighten(), isTrue);
    expect(s.lighten(), isFalse);
    run(s, 300);
    expect(s.sounding, 1);
  });

  test('a file with layers reads back the same, and says what is wrong in '
      'which', () {
    final p = _sound('warm_pad').withLayers([
      _sound('cave_to_sky').copyWith(play: const []),
      _sound('moving_choir')
          .copyWith(play: const [], change: {'zone.low': 60, 'zone.soft': 0.5}),
    ]);
    final q = Patch.fromText(p.toText());
    expect(q.toText(), p.toText());
    expect(q.layers[0].second!.name, 'Sky');
    expect(q.layers[1]['zone.low'], 60);
    expect(q.copyWith(change: {'osc1.level': 0.1}).layers, hasLength(2));
    expect(q.withSecond(null).layers, hasLength(2));
    String wrong(String layers) {
      try {
        Patch.fromText(
          '{"format": "synth-sound/1", "name": "x", "layers": $layers}',
        );
      } on FormatException catch (e) {
        return e.message;
      }
      return '';
    }

    expect(
      wrong('[{"name": "y"}, {"osc1": {"levle": 1}}]'),
      allOf(contains('layer 2'), contains('levle')),
    );
    expect(wrong('[{}, {}, {}, {}]'), contains('at most 3'));
    expect(wrong('[{"layers": []}]'), contains('no layers of its own'));
    expect(wrong('{}'), contains('a list'));
  });
}
