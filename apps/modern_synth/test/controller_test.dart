import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modern_synth/src/controller.dart';
import 'package:modern_synth/src/output.dart';
import 'package:synth_engine/synth_engine.dart';

import 'support.dart' show smallInstrument;

class Heard implements SynthOutput {
  final on = <int>[], off = <int>[];
  Patch? last;
  final made = <Recording?>[];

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
  void finger(int key, double v) {}
  @override
  void patch(Patch p) => last = p;
  @override
  void recordings(List<(Recording?, Recording?)> all) => made.add(all.first.$1);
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
    expect(out.made.last, isNotNull);
    await c.keepNow();
    final again = SynthController(output: Heard(), storage: c.storage);
    await again.init();
    expect(again['rec.stretch'], closeTo(2, 1e-4));
    expect(again.recording!.audio.length, c.recording!.audio.length);
    again.dispose();
  });

  test('records itself, and another sound, without a file', () async {
    await c.init();
    c.turnMany('x', {'osc1.level': 0.6, 'filter.cutoff': 700});
    final before = c.patch;
    await c.recordItself();
    await ready();
    expect(out.made.last, isNotNull);
    expect(c.recording!.played, isTrue);
    expect(c.patch.made!['filter.cutoff'], 700);
    expect((c['osc1.level'], c['rec.level']), (0, 0.8));
    // Its text is the whole of it: here, after a restart and in the Locker.
    await c.keepNow();
    final again = SynthController(output: Heard(), storage: c.storage);
    await again.init();
    expect(again.recording!.audio.length, c.recording!.audio.length);
    again.dispose();
    final locker = AssetLocker.atDirectory(
      'modern_synth',
      Directory('${dir.path}/locker'),
    );
    final info = await c.saveSound(locker, c.patch);
    expect(await locker.list(type: AssetType.recording), isEmpty);
    final p = Patch.fromText(utf8.decode((await locker.read(info))!));
    expect(p.made!['filter.cutoff'], 700);
    final (wav, _) = await c.toWav(const [PlayedNote(60, 0, 1)]);
    expect(
      readWav(wav).channels[0].length,
      render(p, notes: const [PlayedNote(60, 0, 1)]).length,
    );

    // A second time round it has a recording itself, so a WAV is kept.
    await c.recordItself();
    expect(c.patch.recording, isNotNull);
    expect(c.recording!.bytes, isNotEmpty);
    c.undo();
    expect(c.patch.made, isNotNull);
    expect(c.recording!.played, isTrue);
    c.undo();
    expect(c.patch, same(before));
    expect(c.recording, isNull);

    // Another sound leaves the rest alone.
    await c.use(
      Patch(name: 'Low', play: const [PlayedNote(36, 0, 1)]),
      Use.recording,
    );
    expect(c['osc1.level'], 0.6);
    expect((c['rec.root'], c['rec.level']), (36, 0.8));
    expect(c.recording!.name, 'Low');
    // As a layer and a second sound it brings its recording along.
    final made = c.patch;
    await c.addLayer(made);
    expect(c.recording!.played, isTrue);
    await c.setSecond(made);
    c.setSide(1);
    expect(c.recording!.played, isTrue);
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
    await c.keepNow();
    again.dispose();
  });

  test('an instrument is saved with the sound, its maker and licence inside, '
      'and plays the same from the files and after a restart', () async {
    await c.init();
    final locker = AssetLocker.atDirectory(
      'modern_synth',
      Directory('${dir.path}/locker'),
    );
    await c.setRecording(await smallInstrument());
    c.setAll(plainInstrument);
    const notes = [PlayedNote(62, 0, 0.3), PlayedNote(70, 0.4, 0.3)];
    final info = await c.saveSound(
      locker,
      c.patch.copyWith(name: 'Harp', play: notes),
    );
    final (wav, _) = await c.toWav(notes);
    final file = File('${dir.path}/locker/${info.dataPath}');
    final p = Patch.fromText(file.readAsStringSync());
    final a = readWav(
      File('${file.parent.path}/${p.recording}').readAsBytesSync(),
    );
    expect(a.map!.maker, 'A maker');
    expect(a.map!.licence, 'Use it for anything.');
    expect(writeWav(render(p, recording: a)), wav);

    await c.keepNow();
    final again = SynthController(output: Heard(), storage: c.storage);
    await again.init();
    final (same, _) = await again.toWav(notes);
    expect(same, wav);
    again.dispose();
  });

  test('closed while a recording is still being made ready', () async {
    final other = SynthController(
      output: Heard(),
      storage: AppStorage(Directory('${dir.path}/other')),
    );
    await other.init();
    await other.setRecording(await SynthController.read('a.wav', tone()));
    // Past the wait, into the work beside the screen.
    for (var i = 0; i < 400 && !other.preparing; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    await Future<void>.delayed(const Duration(milliseconds: 122));
    other.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 600));
  });

  test('what was played last is kept, and a pause starts a new one', () {
    var now = DateTime(2026);
    void wait(int ms) => now = now.add(Duration(milliseconds: ms));
    final c = SynthController(
      output: Heard(),
      storage: AppStorage(Directory('${dir.path}/take')),
      now: () => now,
    );
    expect(c.played, isEmpty);
    c.press(60, 0.5);
    wait(500);
    c.press(64);
    wait(250);
    c
      ..release(60)
      ..release(64);
    String said() =>
        c.played.map((n) => '${n.key} ${n.at} ${n.length}').join(', ');
    expect(said(), '60 0.0 0.75, 64 0.5 0.25');
    expect(c.played.first.velocity, 0.5);
    // Held keys go on until they are let go.
    wait(3000);
    c
      ..setHold(true)
      ..press(67);
    wait(100);
    c.release(67);
    wait(900);
    c.silence();
    expect(said(), endsWith('67 3.75 1.0'));
    wait(4100);
    c.press(50);
    wait(200);
    expect(said(), '50 0.0 0.2');
    c.dispose();
  });

  test('the wheel and fingers are kept with what was played, and heard in '
      'the file', () async {
    var now = DateTime(2026);
    void wait(int ms) => now = now.add(Duration(milliseconds: ms));
    final c = SynthController(
      output: Heard(),
      storage: AppStorage(Directory('${dir.path}/moves')),
      now: () => now,
    );
    await c.open(
      Patch(
        name: 'x',
        values: {'osc1.wave': 0, 'voice.drift': 0, 'voice.wheel': 0},
        links: const [
          Link('finger', 'voice.tune', 0.25),
          Link('wheel', 'voice.tune', -0.25),
        ],
      ),
    );
    c
      ..setWheel(1)
      ..slide(60, 1) // not down: nothing
      ..press(60);
    wait(500);
    c.slide(60, 1);
    wait(500);
    c.release(60);
    expect(
      [for (final g in c.playedMoves) (g.at, g.what, g.value, g.key)],
      [(0.0, Hand.wheel, 1.0, 0), (0.5, Hand.finger, 1.0, 60)],
    );
    final (wav, _) = await c.toWav(c.played, gestures: c.playedMoves);
    expect(
      wav,
      writeWav(render(c.patch, notes: c.played, gestures: c.playedMoves)),
    );
    final (plain, _) = await c.toWav(c.played);
    expect(wav, isNot(plain));
    c.dispose();
  });

  test(
    'the pad: heard, one step to undo, kept, and in what was played',
    () async {
      var now = DateTime(2026);
      void wait(int ms) => now = now.add(Duration(milliseconds: ms));
      final c = SynthController(
        output: Heard(),
        storage: AppStorage(Directory('${dir.path}/pad')),
        now: () => now,
      );
      await c.init();
      await c.open(
        Patch(
          name: 'x',
          values: {'osc1.wave': 0, 'voice.drift': 0},
          links: const [Link('padx', 'voice.tune', 0.25)],
        ),
      );
      c.press(60);
      wait(500);
      c
        ..movePad(0.5, 0)
        ..movePad(1, 0.5)
        ..letGo();
      wait(500);
      c.release(60);
      expect(
        [for (final g in c.playedMoves) (g.at, g.what, g.value)],
        containsAll([
          (0.0, Hand.padX, 0.0),
          (0.5, Hand.padX, 1.0),
          (0.5, Hand.padY, 0.5),
        ]),
      );
      // It is left at the end, but the file starts where the playing did.
      final (wav, _) = await c.toWav(c.played, gestures: c.playedMoves);
      expect(
        wav,
        writeWav(
          render(
            c.patch.copyWith(change: {'pad.x': 0, 'pad.y': 0}),
            notes: c.played,
            gestures: Gesture.read('padx@0.5=1 pady@0.5=0.5'),
          ),
        ),
      );
      expect(Patch.fromText(c.patch.toText())['pad.x'], 1);
      c.undo();
      expect((c.patch['pad.x'], c.patch['pad.y']), (0, 0));

      c.setPad('padx', 'filter.cutoff');
      expect(c.patch.links.single, const Link('padx', 'filter.cutoff', 0.25));
      c.setPad('pady', 'room.mix');
      expect(c.patch.links.last, const Link('pady', 'room.mix', 0.3));
      c.undo();
      expect(c.patch.links.length, 1);
      c.dispose();
    },
  );

  test('stars are there the next time', () async {
    SynthController made() => SynthController(
      output: Heard(),
      storage: AppStorage(Directory('${dir.path}/stars')),
    );
    final c = made();
    await c.init();
    expect(c.starred, isEmpty);
    await c.star('coin_up');
    await c.star('boom_drop');
    await c.star('coin_up');
    c.dispose();
    final again = made();
    await again.init();
    expect(again.starred, {'boom_drop'});
    again.dispose();
  });

  test('a loop is as long as its bars, as the command makes it', () async {
    await c.init();
    await c.open(
      Patch(
        name: 'x',
        values: {
          'tempo.bpm': 150,
          'arp.mode': arpModes.indexOf('up').toDouble(),
        },
      ),
    );
    final notes = [
      for (final k in [57, 60, 64]) PlayedNote(k, 0, 1),
    ];
    final (wav, _) = await c.toWav(notes, loop: barSeconds(c.patch, 1));
    expect(readWav(wav).seconds, closeTo(1.6, 1e-4));
    expect(
      wav,
      writeWav(renderLoop(c.patch, keys: const [57, 60, 64], seconds: 1.6)),
    );
  });

  test('a set over the keyboard: a file for each key, at its pitch', () async {
    await c.init();
    await c.open(
      Patch(
        name: 'Tone',
        values: {'osc1.wave': 0, 'voice.drift': 0, 'amp.release': 0.01},
      ),
    );
    final locker = AssetLocker.atDirectory(
      'modern_synth',
      Directory('${dir.path}/locker'),
    );
    final told = <(int, int)>[];
    final got = await c.saveWavs(
      locker,
      const [PlayedNote(60, 0, 0.4)],
      across: const [48, 61, 72],
      made: (done, of) => told.add((done, of)),
    );
    expect(got.keys, ['Tone C3', 'Tone Cs4', 'Tone C5']);
    expect(told, [(0, 3), (1, 3), (2, 3)]);
    for (final a in await locker.list()) {
      final key = a.extra['key'];
      if (key is! int) continue;
      final r = Report.of(readWav((await locker.read(a))!)).toJson();
      expect(
        r['pitch_hz'],
        closeTo(440 * math.pow(2, (key - 69) / 12), 3),
        reason: a.name,
      );
    }
  });

  test('layers: the knobs turn the chosen one, and all are kept, saved and '
      'heard with their recordings', () async {
    await c.init();
    final locker = AssetLocker.atDirectory(
      'modern_synth',
      Directory('${dir.path}/locker'),
    );
    await c.setRecording(await SynthController.read('a.wav', tone(220)));
    expect(
      await c.addLayer(Patch(name: 'High', values: const {'zone.low': 60})),
      0,
    );
    expect(c.layer, 1);
    expect(c.recording, isNull);
    await c.setRecording(await SynthController.read('b.wav', tone(330)));
    await c.setSecond(
      Patch(name: 'Other', values: const {'rec.level': 0.8}),
      recording: await SynthController.read('c.wav', tone(550)),
    );
    c
      ..turn('blend.place', 0.5)
      ..turn('filter.cutoff', 900)
      ..turnIn(0, {'zone.high': 59, 'voice.volume': -9})
      ..letGo();
    expect(c.patch['blend.place'], 0);
    expect(c.patch['zone.high'], 59);
    expect(c.patch['filter.cutoff'], isNot(900));
    expect(c.patch.layers.single['filter.cutoff'], 900);
    expect(c.patch.layers.single['voice.volume'], isNot(-9));
    c.choose(1, 1);
    c.turn('filter.cutoff', 1100);
    expect(c.patch.layers.single.second!['filter.cutoff'], 1100);
    expect(c.recording!.name, 'c.wav');

    // The files, as another program would read them.
    const notes = [PlayedNote(50, 0, 0.4), PlayedNote(70, 0.5, 0.4)];
    final info = await c.saveSound(
      locker,
      c.patch.copyWith(name: 'Split', play: notes),
    );
    final (wav, _) = await c.toWav(notes);
    final file = File('${dir.path}/locker/${info.dataPath}');
    final p = Patch.fromText(file.readAsStringSync());
    Audio at(Patch p) =>
        readWav(File('${file.parent.path}/${p.recording}').readAsBytesSync());
    final l = p.layers.single;
    expect(
      writeWav(render(p, recording: at(p), layers: [(at(l), at(l.second!))])),
      wav,
    );
    expect(writeWav(render(p, recording: at(p))), isNot(wav));

    // After a restart, and from the Locker.
    await c.keepNow();
    final again = SynthController(output: Heard(), storage: c.storage);
    await again.init();
    final (same, _) = await again.toWav(notes);
    expect(same, wav);
    again.dispose();
    await c.open(Patch(name: 'x'));
    expect(c.layers, 0);
    expect(await c.openFrom(locker, info), isEmpty);
    expect((await c.toWav(notes)).$1, wav);

    // Added to another sound, as far as there is room.
    await c.open(Patch(name: 'y'));
    expect(await c.openFrom(locker, info, as: Use.layer), isEmpty);
    expect(c.layers, 2);
    expect(await c.openFrom(locker, info, as: Use.layer), [
      contains('did not fit'),
    ]);
    expect(c.layers, 3);
    c.choose(2);
    expect(c.recording!.asset, isNotNull);
    c.removeLayer(1);
    expect(c.layer, 1);
    expect(c.shown.name, 'High');
    expect(c.recording!.audio.length, greaterThan(100));
    c
      ..removeLayer(2)
      ..removeLayer(1);
    expect(c.layer, 0);
    expect(c.patch.layers, isEmpty);
    c.undo();
    expect(c.layers, 1);
    c.choose(1, 1);
    expect(c.recording, isNotNull);
    // What is kept for next time is what was brought back.
    await c.keepNow();
    final last = SynthController(output: Heard(), storage: c.storage);
    await last.init();
    expect((await last.toWav(notes)).$1, (await c.toWav(notes)).$1);
    last.dispose();
  });

  test(
    'a device that can\'t keep up lets go of notes, one that can doesn\'t',
    () {
      const chunk = 192 / 48000;
      // One slow moment among quick ones is no reason.
      final well = Load();
      for (var i = 0; i < 1000; i++) {
        expect(well.took(chunk * (i % 50 == 49 ? 3 : 0.5), chunk), isFalse);
      }
      // Every note costs a tenth: it stops once they fit.
      final busy = Load();
      var notes = 14;
      for (var i = 0; i < 1000; i++) {
        if (busy.took(chunk * notes * 0.1, chunk)) notes--;
      }
      expect(notes, inInclusiveRange(6, 8));
    },
  );

  test('something that is not a WAV is refused in words', () async {
    await expectLater(
      SynthController.read('x', Uint8List.fromList(utf8.encode('hello' * 40))),
      throwsFormatException,
    );
  });
}
