import 'dart:math' as math;

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show alias, clean;
import 'foundation_test.dart' show corner, db, rms, run;

double _hz(int key) => 440 * math.pow(2, (key - 69) / 12).toDouble();

Map<String, double> _fm(int wiring, [Map<String, double> more = const {}]) => {
  'osc1.level': 0,
  'fm.level': 1,
  'fm.wiring': wiring.toDouble(),
  ...more,
};

Map<String, double> _morph(
  String wave, [
  Map<String, double> more = const {},
]) => {
  'osc1.level': 0,
  'morph.level': 1,
  'morph.wave': morphWaves.indexOf(wave).toDouble(),
  ...more,
};

void main() {
  test('FM pushed all the way adds no false tones, on any wiring', () {
    for (var w = 0; w < fmWirings.length; w++) {
      for (final key in [36, 72, 96, 105]) {
        final a = render(
          clean(
            _fm(w, {
              'fm.depth': 2,
              'fm.feedback': 1,
              'fm.keys': 0,
              for (final (i, r) in const [1, 1, 2, 3, 5, 7].indexed) ...{
                'op${i + 1}.level': 1,
                'op${i + 1}.ratio': r.toDouble(),
              },
            }),
          ),
          notes: [PlayedNote(key, 0, 1.2)],
        );
        expect(
          alias(a, _hz(key)),
          lessThan(-57),
          reason: '${fmWirings[w]} key $key',
        );
      }
    }
  });

  test('no morphing wave aliases, anywhere in its set', () {
    for (final wave in morphWaves) {
      for (final (key, place) in [
        (48, 0.4),
        (84, 1.0),
        (96, 0.6),
        (105, 1.0),
      ]) {
        final a = render(
          clean(_morph(wave, {'morph.place': place})),
          notes: [PlayedNote(key, 0, 1.2)],
        );
        expect(
          alias(a, _hz(key)),
          lessThan(-57),
          reason: '$wave key $key at $place',
        );
      }
    }
  });

  test('both are in tune', () {
    for (final v in [
      _fm(0),
      for (final w in morphWaves) _morph(w, {'morph.place': 0.3}),
    ]) {
      final r = Report.of(
        render(clean(v), notes: [const PlayedNote(57, 0, 1)]),
      );
      expect(1200 * math.log(r.pitch! / 220) / math.ln2, closeTo(0, 4));
    }
  });

  test('every set changes across its length and stays as loud', () {
    for (final wave in morphWaves) {
      final x = [
        for (final p in const [0.0, 0.25, 0.5, 0.75, 1.0])
          MorphWaves.shape(morphWaves.indexOf(wave), p, 512),
      ];
      for (var i = 0; i < 4; i++) {
        final d = [for (var k = 0; k < 512; k++) x[i][k] - x[i + 1][k]];
        expect(rms(d) / rms(x[i]), greaterThan(0.1), reason: '$wave $i');
      }
      for (final f in x) {
        expect(db(rms(f) / 0.5), inInclusiveRange(-9, 0.5), reason: wave);
      }
    }
  });

  test('their knobs are slopes, not clicks', () {
    final fm = _fm(0, {'filter.type': 0, 'op2.level': 0.3});
    final morph = _morph('organ', {'filter.type': 0});
    for (final (base, id, a, b) in [
      (fm, 'fm.level', 1.0, 0.2),
      (fm, 'fm.depth', 0.2, 1.0),
      (fm, 'fm.pan', 0.0, 0.9),
      (fm, 'op1.level', 1.0, 0.4),
      (fm, 'op2.level', 0.0, 0.5),
      (morph, 'morph.level', 1.0, 0.2),
      (morph, 'morph.place', 0.0, 0.25),
    ]) {
      final s = Synth()..use(clean({...base, id: a}));
      s.noteOn(57, 0.8);
      final x = run(s, 2000, (i) {
        if (i == 1000) s.use(clean({...base, id: b}));
      });
      final before = corner(x, 8000, 15000, 220);
      final after = corner(x, 24000, 30000, 220);
      expect(
        corner(x, 15500, 20000, 220),
        lessThan(math.max(before, after) * 1.6 + 0.5),
        reason: id,
      );
    }
  });

  test('unheard, they change nothing in a sound', () {
    const notes = [PlayedNote(50, 0, 0.4)];
    final v = {'voice.unison': 3.0, 'voice.drift': 0.5, 'mix.noise': 0.1};
    final a = render(clean(v), notes: notes);
    final b = render(
      clean({...v, 'op3.level': 1, 'fm.wiring': 4, 'morph.wave': 5}),
      notes: notes,
    );
    expect(b.channels, a.channels);
  });
}
