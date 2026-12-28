import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

/// Two tracks at 96 to the quarter: a pickup, then two bars of four.
Uint8List _midi() {
  List<int> track(List<int> b) => [
    ...'MTrk'.codeUnits, 0, 0, 0, b.length, ...b, //
  ];
  return Uint8List.fromList([
    ...'MThd'.codeUnits, 0, 0, 0, 6, 0, 1, 0, 2, 0, 96, //
    // 150 a minute, 4/4, then 75 a minute after 5 quarters.
    ...track([
      0, 0xFF, 0x51, 3, 0x06, 0x1A, 0x80, //
      0, 0xFF, 0x58, 4, 4, 2, 24, 8, //
      0x83, 0x60, 0xFF, 0x51, 3, 0x0C, 0x35, 0x00, 0, 0xFF, 0x2F, 0,
    ]),
    // Note offs as notes of no force, without repeating the status.
    ...track([
      0, 0xFF, 3, 4, ...'Tune'.codeUnits, //
      0, 0x90, 67, 80, 96, 67, 0, //
      0, 72, 100, 0, 48, 90, 0x81, 0x40, 72, 0, 0, 74, 80, 0x81, 0x40, 74, 0, //
      0, 48, 0, 0, 76, 80, 0x83, 0x00, 76, 0, 0, 0xFF, 0x2F, 0,
    ]),
  ]);
}

Score _read() => Score.fromMidi(
  _midi(),
  name: 'A test',
  source: 'made here',
  free: 'ours',
  pickup: 1,
);

Tune _tune(String parts, [String more = '"bpm": 120']) => Tune.fromText(
  '{"format": "synth-tune/1", "name": "t", "score": "s", "human": 0, '
  '$more, "parts": [$parts]}',
);

void main() {
  test('a MIDI file is read as it is printed', () {
    final s = _read();
    expect(s.parts.keys, ['Tune']);
    expect(s.bars, [0, 1, 5, 9]);
    expect(
      [for (final n in s.parts['Tune']!) (n.key, n.at, n.length)],
      [(67, 0, 1), (48, 1, 4), (72, 1, 2), (74, 3, 2), (76, 5, 4)],
    );
    expect(s.tempos.map((t) => t.$2.round()), [150, 75]);
    final again = Score.fromText(s.toText());
    expect(again.toText(), s.toText());
    expect((again.source, again.free), ('made here', 'ours'));
  });

  test('the score keeps its own time, bars are put in another order', () {
    final s = _read();
    const part = '{"name": "a", "sound": "x", "from": "Tune", "take": "top"}';
    var n = playedNotes(_tune(part, '"speed": 1'), s).single;
    expect([for (final x in n) x.key], [67, 72, 74, 76]);
    expect(n[1].at, closeTo(0.4, 0.001));
    expect(n[3].at, closeTo(2, 0.02));
    expect(n[3].length, closeTo(3.2, 0.02));
    n = playedNotes(_tune(part, '"bpm": 60, "play": [3, [2, 3]]'), s).single;
    expect([for (final x in n) x.key], [76, 72, 74, 76]);
    expect(n[1].at, closeTo(4, 0.001));
    expect(
      () => playedNotes(_tune(part, '"play": [4]'), s),
      throwsFormatException,
    );
  });

  test('the bottom line does not climb over a held note', () {
    final s = _read();
    List<int> take(String t) => [
      for (final n in playedNotes(
        _tune('{"name": "a", "sound": "x", "from": "Tune", "take": "$t"}'),
        s,
      ).single)
        n.key,
    ];
    expect(take('bottom'), [67, 48, 76]);
    expect(take('rest'), [48]);
  });

  test('patterns come round in their bars', () {
    final n = playedNotes(
      _tune(
        '{"name": "a", "sound": "x", "patterns": [{"bars": [[2, 3]], '
            '"every": 2, "notes": "C2@0:0.5:0.9 D2@1.5"}]}',
        '"bpm": 60',
      ),
      _read(),
    ).single;
    expect(
      [for (final x in n) x.at.toStringAsFixed(2)],
      [
        '1.00', '2.50', '3.00', '4.50', '5.00', '6.50', '7.00', '8.50', //
      ],
    );
  });

  test('mistakes are said in plain words', () {
    void says(void Function() f, String what) => expect(
      f,
      throwsA(
        isA<FormatException>().having((e) => e.message, '', contains(what)),
      ),
    );
    says(() => _tune('{"name": "a", "sound": "x", "lvel": 2}'), 'lvel');
    says(
      () => playedNotes(
        _tune('{"name": "a", "sound": "x", "from": "Horn"}'),
        _read(),
      ),
      'Horn',
    );
    says(() => Score.fromText('{}'), 'synth-score/1');
    says(() => Score.fromMidi(Uint8List(30), name: ''), 'MIDI');
  });

  test('the parts together are the whole', () {
    final t = _tune(
      '{"name": "a", "sound": "x", "from": "Tune", "take": "top"}, '
          '{"name": "b", "sound": "x", "from": "Tune", "take": "bottom", '
          '"level": -6, "pan": 0.5}',
      // Loud enough for the limiter to work.
      '"bpm": 240, "loudness": -6',
    );
    final sound = Patch.fromText(
      File('music/sounds/whistle.synth.json').readAsStringSync(),
    );
    final notes = playedNotes(t, _read());
    final done = [
      for (final (i, p) in t.parts.indexed) renderPart(p, sound, notes[i]),
    ];
    final all = Mix(t, (i) => done[i]), whole = all.whole;
    final a = all.only(0), b = all.only(1);
    var off = 0.0;
    for (var i = 0; i < whole.length; i++) {
      for (var c = 0; c < 2; c++) {
        final sum = a.channels[c][i] + b.channels[c][i];
        off = math.max(off, (whole.channels[c][i] - sum).abs());
      }
    }
    expect(off, lessThan(1e-4));
    expect(Report.of(whole).peak, inInclusiveRange(-0.7, -0.4));
  });

  test('a tune as one file is the same tune, and changes stay in it', () {
    final f = File('music/tunes/lowlands.tune.json');
    final text = f.readAsStringSync();
    final read = TuneFile.fromText(text, {
      for (final p in TuneFile.needs(text))
        p: File.fromUri(f.parent.uri.resolve(p)).readAsStringSync(),
    });
    final again = TuneFile.fromText(read.toText());
    expect(TuneFile.needs(read.toText()), isEmpty);
    String notes(TuneFile t) => playedNotes(t.tune, t.score)
        .map((p) => p.map((n) => '${n.key} ${n.at} ${n.length} ${n.velocity}'))
        .join();
    expect(notes(again), notes(read));
    expect(again.toText(), read.toText());
    expect(
      [for (final p in again.sounds) p.toText()],
      [for (final p in read.sounds) p.toText()],
    );
    expect(again.score.source, contains('1921'));

    final slow = TuneFile.fromText(
      read
          .change(name: 'Slower', speed: 0.5, level: {1: -9}, off: {2: true})
          .toText(),
    );
    expect(slow.tune.name, 'Slower');
    expect(slow.tune.parts[1].level, -9);
    expect(slow.tune.parts[2].off, isTrue);
    expect(slow.tune.parts[3].off, isFalse);
    double end(TuneFile t) => playedNotes(t.tune, t.score)[0].last.at;
    expect(end(slow), closeTo(end(read) * 2, 0.05));
    expect(() => TuneFile.fromText(text), throwsFormatException);
  });

  test('every tune in the library can be played and says where it is from', () {
    final tunes = Directory('music/tunes').listSync().whereType<File>();
    expect(tunes, isNotEmpty);
    for (final f in tunes) {
      String there(String p) =>
          File.fromUri(f.parent.uri.resolve(p)).readAsStringSync();
      final t = Tune.fromText(f.readAsStringSync());
      final s = Score.fromText(there(t.score));
      expect(s.source, isNotEmpty, reason: t.score);
      expect(s.free, isNotEmpty, reason: t.score);
      expect(s.toText(), there(t.score), reason: t.score);
      final notes = playedNotes(t, s);
      for (final (i, p) in t.parts.indexed) {
        expect(notes[i], isNotEmpty, reason: '${t.name}: ${p.name}');
        final sound = Patch.fromText(there(p.sound));
        // The first notes are enough to know that the part sounds.
        final a = renderPart(p, sound, [
          for (final n in notes[i].take(2))
            PlayedNote(n.key, n.at - notes[i].first.at, 0.2, n.velocity),
        ]);
        expect(Report.of(a).loudness, greaterThan(-50), reason: p.name);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
