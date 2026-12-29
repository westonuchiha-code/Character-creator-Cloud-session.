import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'foundation_test.dart' show corner, db, rms, run;

Patch _with(List<Link> links, [Map<String, double> v = const {}]) =>
    clean({'osc1.wave': 0, 'osc1.level': 0.5, ...v}).copyWith(links: links);

/// The pitch of [x] from [from] to [to], counted by its turns.
double _pitch(List<double> x, int from, int to) {
  double? first, last;
  var turns = -1;
  for (var i = from; i < to; i++) {
    if (x[i] >= 0 || x[i + 1] < 0) continue;
    last = i - x[i] / (x[i + 1] - x[i]);
    first ??= last;
    turns++;
  }
  return turns * 44100 / (last! - first!);
}

void main() {
  test('every mover reaches a control, by as much as it says', () {
    // The tune knob's whole travel is 48 semitones, so 0.25 is an octave.
    List<double> play(
      Link l, {
      int key = 60,
      double velocity = 1,
      double wheel = 0,
      double bend = 0,
      Map<String, double> v = const {},
      bool held = true,
    }) {
      final s = Synth()
        ..use(_with([l], {'voice.wheel': 0, 'voice.bend': 0, ...v}))
        ..wheel = wheel
        ..bend = bend;
      run(s, 200);
      s.noteOn(key, velocity);
      return run(s, 1600);
    }

    double semis(List<double> x, [int key = 60]) =>
        12 *
        math.log(
          _pitch(x, 16000, 25000) / (440 * math.pow(2, (key - 69) / 12)),
        ) /
        math.ln2;

    Link tune(String from) => Link(from, 'voice.tune', 0.25);
    expect(semis(play(tune('velocity'))), closeTo(12, 0.05));
    expect(semis(play(tune('velocity'), velocity: 0.5)), closeTo(6, 0.05));
    expect(semis(play(tune('wheel'), wheel: 1)), closeTo(12, 0.05));
    expect(semis(play(tune('wheel'))), closeTo(0, 0.05));
    expect(semis(play(tune('bend'), bend: -1)), closeTo(-12, 0.05));
    expect(semis(play(tune('keys'), key: 84), 84), closeTo(6, 0.05));
    expect(semis(play(tune('keys'), key: 48), 48), closeTo(-3, 0.05));
    const full = {'amp.sustain': 1.0, 'fenv.sustain': 0.5, 'menv.sustain': 1.0};
    const quick = {'fenv.decay': 0.02, 'menv.decay': 0.02};
    expect(semis(play(tune('amp'), v: full)), closeTo(12, 0.05));
    expect(semis(play(tune('fenv'), v: {...full, ...quick})), closeTo(6, 0.05));
    expect(
      semis(play(tune('menv'), v: {...full, ...quick})),
      closeTo(12, 0.05),
    );
    const square = {'lfo1.shape': 4.0, 'lfo1.rate': 0.1, 'lfo1.restart': 1.0};
    expect(semis(play(tune('lfo1'), v: square)), closeTo(12, 0.05));
    const square2 = {'lfo2.shape': 4.0, 'lfo2.rate': 0.1, 'lfo2.restart': 1.0};
    expect(semis(play(tune('lfo2'), v: square2)), closeTo(12, 0.05));
    expect(semis(play(tune('chance'))).abs(), greaterThan(0.05));
    expect(semis(play(tune('wander'))).abs(), greaterThan(0.05));
    // Two together, and one that lets the other through.
    const through = Link('velocity', 'voice.tune', 0.25, through: 'wheel');
    expect(semis(play(through, wheel: 0.5)), closeTo(6, 0.05));
    expect(semis(play(through)), closeTo(0, 0.05));
  });

  test('chance is another on every note, and stays while it sounds', () {
    final s = Synth()..use(_with([const Link('chance', 'voice.tune', 0.5)]));
    final at = <double>{};
    for (var i = 0; i < 5; i++) {
      s.noteOn(60, 0.8);
      final x = run(s, 1200);
      final a = _pitch(x, 4000, 9000), b = _pitch(x, 12000, 18000);
      expect(b / a, closeTo(1, 0.002));
      at.add(a.roundToDouble());
      s.noteOff(60);
      run(s, 2000);
    }
    expect(at.length, greaterThan(3));
  });

  test('every control that can be moved changes the sound', () {
    // A sound that uses everything, each control with room to move.
    final all =
        clean({
          'voice.detune': 20, 'voice.unison': 2, 'voice.glide': 0.1, //
          'voice.drift': 0.5, 'voice.spread': 0.5, 'voice.velocity': 0.5,
          'osc1.wave': 3, 'osc2.wave': 3, 'osc3.wave': 3,
          'osc1.level': 0.4, 'osc2.level': 0.4, 'osc3.level': 0.4,
          'mix.sub': 0.3, 'mix.noise': 0.3, 'mix.ring': 0.3, 'mix.cross': 0.2,
          'fm.level': 0.4, 'fm.feedback': 0.3, 'fm.lfo': 0.3, 'fm.wiring': 0,
          'morph.level': 0.4, 'morph.wave': 1, 'morph.place': 0.3,
          'string.level': 0.4, 'string.air': 0.3, 'string.body': 0.4, //
          'blow.level': 0.4, 'blow.air': 0.3, 'blow.body': 0.4, //
          'string.stiff': 0.4, 'string.velocity': 0.4,
          'morph.menv': 0.3, 'morph.lfo': 0.3, 'morph.velocity': 0.3,
          for (var i = 1; i < 7; i++) ...{
            'op$i.level': 0.5, 'op$i.ratio': 2, 'op$i.velocity': 0.4, //
            'op$i.attack': 0.05, 'op$i.decay': 0.1, 'op$i.sustain': 0.5,
          },
          'filter.cutoff': 2000, 'filter.envelope': 1, 'filter.velocity': 1,
          'filter.keys': 0.5, 'filter.resonance': 0.4, 'filter.drive': 0.4,
          'filter2.type': 1, 'filter2.mix': 0.5, 'filter2.keys': 0.5, //
          'filter2.envelope': 1, 'filter2.velocity': 1,
          for (final e in ['amp', 'fenv', 'menv']) ...{
            '$e.attack': 0.05, '$e.decay': 0.1, '$e.sustain': 0.5, //
            '$e.release': 0.1,
          },
          'menv.pitch': 1, 'menv.osc2': 1, 'menv.cross': 0.2, 'menv.noise': 0.2,
          for (final l in ['lfo1', 'lfo2']) ...{
            '$l.rate': 5, '$l.fade': 0.1, '$l.pitch': 0.5, '$l.filter': 0.5, //
            '$l.width': 0.2, '$l.level': 0.3, '$l.pan': 0.3,
          },
          'rec.level': 0.4, 'rec.copies': 2, //
          'grain.level': 0.4, 'grain.back': 0.4, 'grain.scatter': 2,
          'dirt.drive': 6, 'eq.low': 3, 'eq.mid': 3, 'eq.high': 3,
          'ensemble.mix': 0.3, 'phaser.mix': 0.3, 'echo.mix': 0.3,
          'echo.time': 0.05, 'room.mix': 0.3, 'room.time': 0.5,
          'crush.mix': 0.3, 'vowel.mix': 0.3, 'shift.mix': 0.3, //
          'flanger.mix': 0.3, 'rotor.mix': 0.3, 'chop.depth': 0.3,
          'room.shimmer': 0.3, 'squeeze.much': 0.3,
        }).copyWith(
          recording: 'x.wav',
          // For the control that goes from one sound to another.
          second: clean({'filter.cutoff': 500}),
        );
    final hum = Float64List.fromList([
      for (var i = 0; i < 44100; i++) 0.5 * math.sin(i * 0.06),
    ]);
    final rec = Recording.prepare(Audio([hum], 44100), all);
    List<double> play(Patch p) {
      final s = Synth()..use(p, recording: rec, second: rec);
      s
        ..bend = 0.5
        ..wheel = 0.5;
      run(s, 60);
      s.noteOn(55, 0.6);
      final x = run(s, 500);
      s.noteOff(55);
      s.noteOn(62, 0.6);
      return [...x, ...run(s, 500)];
    }

    final plain = play(all);
    // The pattern's own are heard where one plays and its row turns
    // something.
    const row = Link('steps', 'filter.cutoff', 0.4);
    final arp = all.copyWith(
      links: [row],
      change: {
        'tempo.bpm': 270, 'arp.mode': 2, 'arp.gate': 0.5, 'arp.swing': 0.4, //
        'arp.chance': 0.8, 'arp.slide': 0.5, 'arp.steps': 2, 'seq.turn2': 1,
      },
    );
    final plainArp = play(arp);
    final can = [
      for (final p in params)
        if (Link.canMove(p)) p.id,
    ];
    expect(can.length, greaterThan(150));
    for (final id in can) {
      final own = const {'arp', 'tempo'}.contains(paramById[id]!.section);
      final (from, was) = own ? (arp, plainArp) : (all, plain);
      List<double> by(double by) =>
          play(from.copyWith(links: [...from.links, Link('velocity', id, by)]));
      final x = by(-0.3), y = by(0.3);
      final a = rms([for (var i = 0; i < x.length; i++) x[i] - was[i]]);
      final b = rms([for (var i = 0; i < x.length; i++) y[i] - was[i]]);
      expect(math.max(a, b), greaterThan(1e-5), reason: id);
      expect(x.every((v) => v.isFinite) && y.every((v) => v.isFinite), isTrue);
    }
  });

  test('touch moves the echo and the reverb, which belong to all notes', () {
    double tail(double velocity, String id) {
      final s = Synth()
        ..use(
          _with(
            [Link('velocity', id, 0.8)],
            {'voice.velocity': 0, 'amp.release': 0.02},
          ),
        );
      run(s, 100);
      s.noteOn(60, velocity);
      final x = run(s, 400);
      s.noteOff(60);
      final after = run(s, 1500);
      return db(rms(after.sublist(9000)) / rms(x.sublist(2000)));
    }

    for (final id in ['echo.mix', 'room.mix']) {
      expect(tail(1, id), greaterThan(tail(0.1, id) + 10), reason: id);
    }
  });

  test('a wobble goes on moving an effect after the last note', () {
    final p = _with(
      const [Link('lfo1', 'voice.volume', 0.3)],
      {'lfo1.rate': 4, 'room.mix': 1, 'room.time': 20, 'voice.volume': -14},
    );
    final s = Synth()..use(p);
    s.noteOn(60, 1);
    run(s, 600);
    s.noteOff(60);
    run(s, 2000);
    expect(s.sounding, 0);
    final x = run(s, 2000);
    final loud = [
      for (var i = 0; i + 1000 < x.length; i += 1000)
        db(rms(x.sublist(i, i + 1000))),
    ];
    expect(loud.reduce(math.max) - loud.reduce(math.min), greaterThan(12));
  });

  test('what jumps is drawn out: no link clicks', () {
    const square = {'lfo1.shape': 4.0, 'lfo1.rate': 7.0};
    for (final (id, base, by) in [
      ('osc1.level', <String, double>{}, 0.4),
      ('osc1.pan', <String, double>{}, 0.4),
      ('filter.cutoff', {'filter.cutoff': 900.0}, 0.2),
      ('filter.resonance', {'filter.cutoff': 900.0}, 0.3),
      ('voice.volume', <String, double>{'voice.volume': -10}, 0.2),
      ('eq.high', <String, double>{}, 0.4),
      ('eq.low', <String, double>{}, 0.3),
      ('phaser.mix', {'phaser.mix': 0.5}, 0.4),
      (
        'echo.mix',
        {'echo.mix': 0.5, 'echo.time': 0.05, 'echo.feedback': 0.0},
        0.4,
      ),
      ('room.mix', {'room.mix': 0.5}, 0.4),
      ('ensemble.mix', {'ensemble.mix': 0.5}, 0.4),
      ('vowel.mix', {'vowel.mix': 0.5}, 0.4),
      ('vowel.place', {'vowel.mix': 1.0}, 0.3),
      ('vowel.size', {'vowel.mix': 1.0}, 0.3),
      ('shift.mix', {'shift.mix': 0.5, 'shift.by': 40.0}, 0.4),
      ('shift.by', {'shift.mix': 1.0, 'shift.by': 40.0}, 0.05),
      ('flanger.mix', {'flanger.mix': 0.5, 'flanger.feedback': 0.0}, 0.4),
      ('flanger.feedback', {'flanger.mix': 0.5}, 0.3),
      ('rotor.mix', {'rotor.mix': 0.5}, 0.4),
      ('rotor.rate', {'rotor.mix': 1.0}, 0.4),
      ('chop.depth', {'chop.depth': 0.5}, 0.4),
      ('squeeze.much', {'squeeze.much': 0.5}, 0.4),
      ('room.shimmer', {'room.mix': 0.5, 'room.shimmer': 0.4}, 0.4),
    ]) {
      double sharp(List<Link> links) {
        final s = Synth()..use(_with(links, {...square, ...base}));
        s.noteOn(57, 0.8);
        return corner(run(s, 2000), 8000, 31000, 220);
      }

      expect(
        sharp([Link('lfo1', id, by)]),
        lessThan(sharp([]) * 1.6 + 0.5),
        reason: id,
      );
    }
    // The wheel thrown up, a link made and taken away while a note sounds.
    for (final what in ['wheel', 'made', 'gone', 'turned']) {
      const l = Link('wheel', 'osc1.level', 0.5);
      final s = Synth()
        ..use(_with(what == 'made' ? [] : [l], {'voice.wheel': 0}))
        ..wheel = what == 'wheel' ? 0 : 1;
      s.noteOn(57, 0.8);
      final x = run(s, 2000, (i) {
        if (i != 1000) return;
        s.wheel = 1;
        s.use(
          _with(
            switch (what) {
              'gone' => [],
              'turned' => [l.copyWith(by: -0.3)],
              _ => [l],
            },
            {'voice.wheel': 0},
          ),
        );
      });
      expect(corner(x, 8000, 31000, 220), lessThan(2.1), reason: what);
      final a = rms(x.sublist(12000, 15500)), b = rms(x.sublist(28000));
      expect(db(b / a).abs(), greaterThan(3), reason: what);
    }
  });

  test('links at nothing change nothing', () {
    const notes = [PlayedNote(50, 0, 0.4), PlayedNote(57, 0.2, 0.4)];
    final v = {
      'voice.unison': 3.0, 'voice.drift': 0.5, 'mix.noise': 0.1, //
      'room.mix': 0.3, 'eq.low': 3.0, 'lfo1.pitch': 0.3,
    };
    final a = render(clean(v), notes: notes);
    final b = render(
      clean(v).copyWith(
        links: const [
          Link('lfo1', 'filter.cutoff', 0),
          Link('wheel', 'room.mix', 1),
          Link('wheel', 'osc1.level', 1),
        ],
      ),
      notes: notes,
    );
    expect(b.channels, a.channels);
  });

  test('a file with links reads back the same, and says what is wrong', () {
    final p = _with(const [
      Link('velocity', 'echo.mix', 0.4),
      Link('lfo1', 'filter.cutoff', -0.25, through: 'wheel'),
    ]);
    expect(Patch.fromText(p.toText()).links, p.links);
    expect(p.copyWith(change: {'osc1.level': 0.1}).links, p.links);
    for (final (bad, words) in [
      ('{"from": "lfo9", "to": "echo.mix", "by": 1}', 'lfo9'),
      ('{"from": "lfo1", "to": "echo.wet", "by": 1}', 'echo.wet'),
      ('{"from": "lfo1", "to": "osc1.wave", "by": 1}', 'can\'t be moved'),
      ('{"from": "lfo1", "to": "echo.mix", "by": 3}', '-1 to 1'),
      ('{"from": "lfo1", "to": "echo.mix", "by": 1, "via": 1}', 'via'),
      ('7', 'link'),
    ]) {
      final text = '{"format": "synth-sound/1", "name": "x", "links": [$bad]}';
      expect(
        () => Patch.fromText(text),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'words',
            contains(words),
          ),
        ),
      );
      final said = <String>[];
      expect(Patch.fromText(text, problem: said.add).links, isEmpty);
      expect(said, hasLength(1));
    }
  });
}
