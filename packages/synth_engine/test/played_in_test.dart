import 'dart:convert';
import 'dart:io';

import 'package:synth_engine/synth_engine.dart';
import 'package:test/test.dart';

import 'engine_test.dart' show clean;
import 'string_test.dart' show toneAt;

void main() {
  final bell = clean({'osc1.wave': 0})
      .copyWith(name: 'Bell', play: const [PlayedNote(69, 0, 2)]);
  final p = clean({'osc1.level': 0, 'rec.level': 0.8, 'rec.root': 69})
      .copyWith(made: bell, play: const [PlayedNote(69, 0, 1)]);

  test('a sound played into another is heard on every key, up and down', () {
    for (final (key, hz) in [(69, 440.0), (81, 880.0), (57, 220.0)]) {
      final a = render(p, notes: [PlayedNote(key, 0, 1)]);
      expect(toneAt(a, hz, .2, .8), greaterThan(.05), reason: '$key');
      expect(
        toneAt(a, hz, .2, .8),
        greaterThan(toneAt(a, hz * 1.3, .2, .8) * 30),
        reason: '$key',
      );
    }
    // The same as if it had been a WAV.
    final b = render(p.copyWith(recording: 'x'), recording: render(bell));
    expect(b.channels[0], render(p).channels[0]);
  });

  test('in the file and back, in a layer and a second sound too', () {
    final again = Patch.fromText(p.toText());
    expect(again.made!.name, 'Bell');
    expect(again.recording, isNull);
    expect(again.toText(), p.toText());
    expect(render(again).channels[0], render(p).channels[0]);

    final both = clean({'osc1.level': 0, 'blend.place': 1})
        .copyWith(second: p, play: p.play)
        .withLayers([p]);
    final read = Patch.fromText(both.toText());
    expect(read.second!.made!.name, 'Bell');
    expect(read.layers.single.made!.name, 'Bell');
    expect(toneAt(render(read), 440, .2, .8), greaterThan(.05));
    expect(
      toneAt(render(read.withLayers(const [])), 440, .2, .8),
      greaterThan(.05),
    );
  });

  test('a file or a sound, never both, and none inside another', () {
    expect(p.copyWith(recording: 'a.wav').made, isNull);
    expect(p.copyWith(recording: 'a.wav').copyWith(made: bell).recording, null);
    expect(p.records, isTrue);
    expect(bell.records, isFalse);
    final j = jsonDecode(p.toText()) as Map<String, Object?>;
    void bad(Object? recording, String says) => expect(
      () => Patch.fromText(jsonEncode({...j, 'recording': recording})),
      throwsA(
        isA<FormatException>().having((e) => e.message, 'it', contains(says)),
      ),
    );
    final inside = j['recording']! as Map;
    bad({...inside, 'recording': 'a.wav'}, 'no recording of its own');
    bad({...inside, 'recording': inside}, 'no recording of its own');
    bad({...inside}..remove('play'), 'needs notes');
    bad(3, 'path or a sound');
    bad({
      ...inside,
      'osc1': {'wave': 'x'},
    }, 'recording: osc1.wave');
  });

  test('the command plays it with nothing beside it', () {
    final dir = Directory.systemTemp.createTempSync('played_in');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/x.synth.json').writeAsStringSync(p.toText());
    final r = Process.runSync(Platform.resolvedExecutable, [
      'run',
      'synth_engine:synth',
      '${dir.path}/x.synth.json',
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final wav = readWav(File('${dir.path}/x.wav').readAsBytesSync());
    expect(toneAt(wav, 440, .2, .8), greaterThan(.05));
  });
}
