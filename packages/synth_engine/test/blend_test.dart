import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'foundation_test.dart' show corner, db, rms, run;

const _notes = [PlayedNote(57, 0, 0.8), PlayedNote(64, 0.2, 0.6)];

Patch _sound(String file) =>
    Patch.fromText(File('sounds/$file.synth.json').readAsStringSync());

Patch _at(Patch a, Patch b, double place) =>
    a.copyWith(second: b, change: {'blend.place': place});

Audio _hum(double turn) => Audio([
  Float64List.fromList([
    for (var i = 0; i < 88200; i++) 0.5 * math.sin(i * turn),
  ]),
], 44100);

void main() {
  test('at its start it is the first sound, untouched', () {
    for (final (a, b) in const [
      ('warm_pad', 'glass_bell'),
      ('speeding_wobble', 'growl_bass'),
      ('electric_piano', 'moving_choir'),
    ]) {
      final alone = render(_sound(a), notes: _notes);
      final both = render(_at(_sound(a), _sound(b), 0), notes: _notes);
      // The same but for the last digits: it goes another way round.
      final off = [
        for (var i = 0; i < math.min(alone.length, both.length); i++)
          both.channels[0][i] - alone.channels[0][i],
      ];
      expect(db(rms(off) / rms(alone.channels[0])), lessThan(-100), reason: a);
    }
  });

  test('at its end it sounds as the second one does', () {
    for (final (a, b) in const [
      ('warm_pad', 'glass_bell'),
      ('glass_bell', 'round_bass'),
      ('electric_piano', 'moving_choir'),
    ]) {
      final want = Report.of(render(_sound(b), notes: _notes));
      final is_ = Report.of(
        render(_at(_sound(a), _sound(b), 1), notes: _notes),
      );
      expect(is_.loudness, closeTo(want.loudness, 1.5), reason: '$a to $b');
      expect(
        is_.brightness / want.brightness,
        closeTo(1, 0.12),
        reason: '$a to $b',
      );
    }
  });

  test('no hole and no bump on the way, whatever the two are made of', () {
    final saw = clean({'osc1.wave': 2, 'filter.cutoff': 3000});
    final sounds = {
      'another filter': clean({
        'osc1.wave': 2,
        'filter.cutoff': 3000,
        'filter.type': 0,
      }),
      'another wave': clean({'osc1.wave': 3, 'filter.cutoff': 3000}),
      'an octave up': clean({
        'osc1.wave': 2,
        'osc1.semis': 12,
        'filter.cutoff': 3000,
      }),
      'FM': clean({'osc1.level': 0, 'fm.level': 0.8, 'filter.cutoff': 3000}),
      'a morphing wave': clean({
        'osc1.level': 0,
        'morph.level': 0.8,
        'filter.cutoff': 3000,
      }),
    };
    double loud(Patch p) {
      final s = Synth()..use(p);
      s.noteOn(57, 0.8);
      return db(rms(run(s, 1500).sublist(8000)));
    }

    for (final e in sounds.entries) {
      final ends = [loud(saw), loud(e.value)]..sort();
      for (final m in [0.02, 0.25, 0.5, 0.75, 0.98]) {
        final at = loud(_at(saw, e.value, m));
        expect(at, greaterThan(ends[0] - 2.5), reason: '${e.key} $m');
        expect(at, lessThan(ends[1] + 2.5), reason: '${e.key} $m');
      }
    }
  });

  test('continuous controls go half way: a cutoff by its ratio', () {
    final a = clean({'osc1.wave': 2, 'filter.cutoff': 400});
    final b = clean({'osc1.wave': 2, 'filter.cutoff': 6400});
    final half = clean({'osc1.wave': 2, 'filter.cutoff': 1600});
    final x = render(_at(a, b, 0.5), notes: _notes);
    final y = render(half, notes: _notes);
    final off = [
      for (var i = 0; i < x.length; i++) x.channels[0][i] - y.channels[0][i],
    ];
    expect(db(rms(off) / rms(y.channels[0])), lessThan(-90));
  });

  test('swept while a note sounds there is no click, choices and all', () {
    // Pure tones, so that any jump shows.
    Patch p(double level, double type, double semis) => clean({
      'osc1.wave': 0,
      'osc1.level': level,
      'osc1.semis': semis,
      'filter.type': type,
      'filter.cutoff': 6000,
    });
    for (final (name, a, b) in [
      ('filter', p(0.5, 0, 0), p(0.5, 4, 0)),
      ('octave', p(0.5, 4, 0), p(0.5, 4, 12)),
      ('level', p(0.2, 4, 0), p(0.8, 4, 0)),
      (
        'unison',
        p(0.5, 4, 0),
        p(0.5, 4, 0).copyWith(change: {'voice.unison': 3}),
      ),
    ]) {
      double sharp(double from, double to, {bool thrown = false}) {
        final s = Synth()..use(_at(a, b, from));
        s.noteOn(57, 0.8);
        final x = run(s, 2400, (i) {
          if (thrown ? i == 1200 : i >= 600 && i <= 1800) {
            s.use(
              _at(a, b, thrown ? to : from + (to - from) * (i - 600) / 1200),
            );
          }
        });
        return corner(x, 8000, 38000, 220);
      }

      final still = math.max(sharp(0, 0), sharp(1, 1));
      expect(sharp(0, 1), lessThan(still * 1.6 + 0.5), reason: name);
      expect(sharp(1, 0), lessThan(still * 1.6 + 0.5), reason: name);
      expect(
        sharp(0, 1, thrown: true),
        lessThan(still * 1.6 + 0.5),
        reason: '$name, thrown over',
      );
    }
  });

  test('a link moves between them: touch, note by note', () {
    final dark = clean({'osc1.wave': 0});
    final light = clean({'osc1.wave': 0, 'osc1.semis': 24});
    final p = dark.copyWith(
      second: light,
      links: const [Link('velocity', 'blend.place', 1)],
    );
    double bright(double velocity) =>
        Report.of(render(p, notes: [PlayedNote(57, 0, 1, velocity)]))
            .brightness;
    expect(bright(0.02), closeTo(220, 25));
    expect(bright(1), closeTo(880, 60));
    final mid = bright(0.5);
    expect(mid, greaterThan(260));
    expect(mid, lessThan(800));
  });

  test('each sound keeps its own links, as far as it is heard', () {
    const up = [Link('velocity', 'voice.tune', 0.25)];
    final a = clean({'osc1.wave': 0, 'voice.velocity': 0});
    double pitch(Patch p) =>
        Report.of(render(p, notes: const [PlayedNote(57, 0, 1, 1)])).pitch!;
    expect(pitch(_at(a.copyWith(links: up), a, 0)), closeTo(440, 1));
    expect(pitch(_at(a.copyWith(links: up), a, 1)), closeTo(220, 1));
    expect(pitch(_at(a, a.copyWith(links: up), 1)), closeTo(440, 1));
    expect(
      pitch(_at(a, a.copyWith(links: up), 0.5)),
      closeTo(220 * math.sqrt2, 1),
    );
  });

  test('two recordings: each is heard at its end, and in its place', () {
    Patch p(double place) => _at(
      clean({'osc1.level': 0, 'rec.level': 0.8}).copyWith(recording: 'a.wav'),
      clean({'osc1.level': 0, 'rec.level': 0.8}).copyWith(recording: 'b.wav'),
      place,
    );
    double pitch(double place) => Report.of(
      render(
        p(place),
        recording: _hum(0.04),
        second: _hum(0.09),
        notes: const [PlayedNote(60, 0, 1)],
      ),
    ).pitch!;
    expect(pitch(0), closeTo(0.04 * 44100 / 2 / math.pi, 2));
    expect(pitch(1), closeTo(0.09 * 44100 / 2 / math.pi, 2));

    // Turned over after a second, the second one is a second in: here
    // that is where it has fallen silent.
    final short = _hum(0.09);
    short.channels[0].fillRange(22050, 88200, 0);
    final s = Synth()
      ..use(
        p(0),
        recording: Recording.prepare(_hum(0.04), p(0)),
        second: Recording.prepare(short, p(0).second!),
      );
    s.noteOn(60, 0.8);
    run(s, 2400);
    s.use(
      p(1),
      recording: Recording.prepare(_hum(0.04), p(1)),
      second: Recording.prepare(short, p(1).second!),
    );
    final x = run(s, 1000);
    expect(db(rms(x.sublist(12000))), lessThan(-60));
  });

  test('a file with a second sound reads back the same, and says what is '
      'wrong in which', () {
    final p = _at(_sound('touch_pluck'), _sound('moving_choir'), 0.4);
    final q = Patch.fromText(p.toText());
    expect(q.toText(), p.toText());
    expect(q.second!.name, 'Moving choir');
    expect(q.second!.links, _sound('moving_choir').links);
    expect(p.withSecond(null).second, isNull);
    expect(p.withSecond(null).links, p.links);
    expect(
      () => Patch.fromText(
        '{"format": "synth-sound/1", "name": "x", '
        '"second": {"name": "y", "osc1": {"levle": 1}}}',
      ),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'words',
          allOf(contains('second'), contains('levle')),
        ),
      ),
    );
  });
}
