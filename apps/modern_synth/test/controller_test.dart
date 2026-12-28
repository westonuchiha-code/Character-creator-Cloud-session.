import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modern_synth/src/controller.dart';
import 'package:modern_synth/src/output.dart';
import 'package:synth_engine/synth_engine.dart';

class Heard implements SynthOutput {
  final on = <int>[], off = <int>[];
  Patch? last;
  final recordings = <Recording?>[];

  @override
  Future<void> init() async {}
  @override
  void noteOn(int key, double velocity) => on.add(key);
  @override
  void noteOff(int key) => off.add(key);
  @override
  void allOff() {}
  @override
  void bend(double v) {}
  @override
  void wheel(double v) {}
  @override
  void patch(Patch p) => last = p;
  @override
  void recording(Recording? r, Recording? second) => recordings.add(r);
  @override
  Future<void> dispose() async {}
}

/// A plain tone, standing in for a recording.
Uint8List tone([double hz = 220, double sec = 0.6]) => writeWav(
  Audio([
    Float64List.fromList([
      for (var i = 0; i < sec * 44100; i++)
        0.6 * math.sin(2 * math.pi * hz * i / 44100),
    ]),
  ], 44100),
);

void main() {
  late Directory dir;
  late Heard out;
  late SynthController c;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('modern_synth');
    out = Heard();
    c = SynthController(
      output: out,
      storage: AppStorage(Directory('${dir.path}/app')),
    );
  });
  tearDown(() {
    c.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<void> ready() async {
    for (var i = 0; i < 100 && (i == 0 || c.preparing); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(c.preparing, isFalse);
  }

  test('one drag of a knob is one step to undo', () async {
    await c.init();
    final was = c['filter.cutoff'];
    for (final v in [900.0, 800.0, 700.0]) {
      c.turn('filter.cutoff', v);
    }
    c.letGo();
    c.turn('filter.cutoff', 300);
    c.letGo();
    expect(out.last!['filter.cutoff'], 300);
    c.undo();
    expect(c['filter.cutoff'], 700);
    c.undo();
    expect(c['filter.cutoff'], was);
    expect(c.canUndo, isFalse);
  });

  test('hold keeps a chord until the next one', () async {
    await c.init();
    c.setHold(true);
    c
      ..press(60)
      ..press(64)
      ..release(60)
      ..release(64);
    expect(out.off, isEmpty);
    expect(c.isDown(60), isTrue);
    c.press(67);
    expect(out.off, containsAll([60, 64]));
    c.release(67);
    c.setHold(false);
    expect(out.off, contains(67));
  });

  test('a sound and its recording are there after a restart', () async {
    await c.init();
    await c.setRecording(await SynthController.read('door.wav', tone()));
    c.turn('rec.stretch', 2);
    await ready();
    expect(out.recordings.last, isNotNull);
    await c.keepNow();
    final again = SynthController(output: Heard(), storage: c.storage);
    await again.init();
    expect(again['rec.stretch'], closeTo(2, 1e-4));
    expect(again.recording!.audio.length, c.recording!.audio.length);
    again.dispose();
  });

  test('saved to the Locker, a sound opens the same and its files are '
      'readable without the app', () async {
    await c.init();
    final locker = AssetLocker.atDirectory(
      'modern_synth',
      Directory('${dir.path}/locker'),
    );
    await c.setRecording(await SynthController.read('door.wav', tone()));
    c.setAll({'osc1.level': 0, 'filter.cutoff': 2500, 'room.mix': 0.2});
    final plain = await c.toWav(const [PlayedNote(60, 0, 0.5)]);
    c.addLink(const Link('velocity', 'echo.mix', 0.5));
    const notes = [PlayedNote(60, 0, 0.5)];
    final info = await c.saveSound(
      locker,
      c.patch.copyWith(name: 'Heavy door', play: notes),
    );
    final (wav, says) = await c.toWav(notes);

    // As any other program would: the sound file, then the WAV it names.
    final file = File('${dir.path}/locker/${info.dataPath}');
    final p = Patch.fromText(file.readAsStringSync());
    final rec = File('${file.parent.path}/${p.recording}');
    expect(rec.existsSync(), isTrue);
    final same = render(p, recording: readWav(rec.readAsBytesSync()));
    expect(writeWav(same), wav);
    // What moves what is in both files.
    expect(p.links, c.links);
    expect(wav, isNot(plain.$1));
    expect(says['clipped_samples'], 0);
    expect(says['peak_db']! as double, lessThan(0));
    expect((says['seconds']! as double), greaterThan(0.4));

    // And back in the app.
    c.setAll({'filter.cutoff': 100});
    expect(await c.openFrom(locker, info), isEmpty);
    expect(c['filter.cutoff'], 2500);
    expect(c.patch.name, 'Heavy door');
    expect(c.links, const [Link('velocity', 'echo.mix', 0.5)]);
    expect(c.recording!.asset, isNotNull);
    // Saving again doesn't store the recording twice.
    await c.saveSound(locker, c.patch);
    expect(await locker.list(type: AssetType.recording), hasLength(1));
  });

  test('a second sound: the knobs turn the one or the other, both are kept '
      'and saved with their recordings', () async {
    await c.init();
    final locker = AssetLocker.atDirectory(
      'modern_synth',
      Directory('${dir.path}/locker'),
    );
    c.turn('filter.cutoff', 2500);
    await c.setSecond(
      Patch(name: 'Other', values: const {'filter.cutoff': 300}),
      recording: await SynthController.read('gate.wav', tone()),
    );
    expect(c['filter.cutoff'], 2500);
    c.setSide(1);
    expect(c['filter.cutoff'], 300);
    expect(c.recording!.name, 'gate.wav');
    c
      ..turn('filter.cutoff', 700)
      ..turn('rec.level', 0.7)
      ..addLink(const Link('wheel', 'filter.cutoff', 0.2))
      ..turn('blend.place', 0.6);
    expect(c.patch['filter.cutoff'], 2500);
    expect(c.patch.links, isEmpty);
    expect(c.patch['blend.place'], 0.6);
    expect(c.second!['filter.cutoff'], 700);
    c.setSide(0);
    expect(c['filter.cutoff'], 2500);
    expect(c.links, isEmpty);

    // The files, as another program would read them.
    const notes = [PlayedNote(60, 0, 0.5)];
    final info = await c.saveSound(
      locker,
      c.patch.copyWith(name: 'Both', play: notes),
    );
    final (wav, _) = await c.toWav(notes);
    final file = File('${dir.path}/locker/${info.dataPath}');
    final p = Patch.fromText(file.readAsStringSync());
    final rec = File('${file.parent.path}/${p.second!.recording}');
    expect(writeWav(render(p, second: readWav(rec.readAsBytesSync()))), wav);
    // It is in it: without it the sound is another.
    expect(writeWav(render(p)), isNot(wav));

    // After a restart, and from the Locker.
    await c.keepNow();
    final again = SynthController(output: Heard(), storage: c.storage);
    await again.init();
    expect(again.second!['filter.cutoff'], 700);
    again.setSide(1);
    expect(again.recording!.audio.length, greaterThan(100));
    await c.open(Patch(name: 'x'));
    expect(c.second, isNull);
    expect(await c.openFrom(locker, info), isEmpty);
    expect(c.second!.links, const [Link('wheel', 'filter.cutoff', 0.2)]);
    c.setSide(1);
    expect(c.recording!.asset, isNotNull);

    // Taken away, and brought back.
    c.removeSecond();
    expect(c.second, isNull);
    expect(c.side, 0);
    expect(c['blend.place'], 0);
    c.undo();
    expect(c.second!.name, 'Other');
    c.setSide(1);
    expect(c.recording, isNotNull);
    again.dispose();
  });

  test('something that is not a WAV is refused in words', () async {
    await expectLater(
      SynthController.read('x', Uint8List.fromList(utf8.encode('hello' * 40))),
      throwsFormatException,
    );
  });
}
