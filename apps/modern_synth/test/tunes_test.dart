import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modern_synth/src/tunes.dart';
import 'package:synth_engine/synth_engine.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late QuietSpeaker speaker;
  late TuneController t;
  late AssetLocker locker;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('modern_synth_tunes');
    speaker = QuietSpeaker();
    t = TuneController(speaker: speaker);
    locker = (await ShellServices.create(tuneConfig, root: dir)).locker;
    if (!locker.ready) await locker.connect();
  });
  tearDown(() {
    t.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<Audio> wav(AssetInfo a) async => readWav((await locker.read(a))!);

  test('all six tunes open, each with where it is from', () async {
    expect(readyTunes, hasLength(6));
    final there = Directory('../../packages/synth_engine/music/tunes')
        .listSync()
        .map((f) => f.uri.pathSegments.last.split('.').first);
    expect(readyTunes.keys.toSet(), there.toSet());
    for (final id in readyTunes.keys) {
      await t.openReady(id);
      expect(t.file!.score.source, isNotEmpty, reason: id);
      expect(t.file!.score.free, isNotEmpty, reason: id);
      expect(t.seconds, inInclusiveRange(40, 90), reason: id);
      expect(t.changed, isFalse);
    }
  });

  test('played, changed while it plays, and stopped', () async {
    await t.openText(smallTune());
    await t.play();
    expect(speaker.playing, isTrue);
    expect(t.ready, isTrue);
    final before = speaker.loaded.last;

    // Only what changed is made again: levels need no new render.
    speaker.position = 0.7;
    t.setLevel(1, -20);
    expect(t.changed, isTrue);
    while (speaker.loaded.length < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(speaker.loaded.last, isNot(before));
    expect(speaker.from, closeTo(0.7, 0.01));

    // At half the speed it goes on at the same place in the music.
    final long = t.seconds;
    speaker.position = 0.5;
    t.setSpeed(0.5);
    while (speaker.loaded.length < 3 || !speaker.playing) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(speaker.from, closeTo(1, 0.01));
    // The notes take twice as long; how the last ones ring stays.
    expect(t.seconds, inInclusiveRange(long + 1, long + 1.6));

    await t.pause();
    expect(speaker.playing, isFalse);

    // The last instrument stays on.
    t.setOn(0, false);
    t.setOn(1, false);
    expect(t.all, 1);
  });

  test(
    'another tune chosen while one is worked out: only that one is heard',
    () async {
      await t.openText(smallTune());
      final first = t.play();
      await t.openText(smallTune().replaceFirst('"Small tune"', '"Other"'));
      await first;
      expect(speaker.playing, isFalse);
      await t.play();
      expect(speaker.playing, isTrue);
      expect(t.tune!.name, 'Other');
    },
  );

  test('saved: the WAV, each instrument, and the tune, which opens the same '
      'and gives the same WAV', () async {
    await t.openText(smallTune());
    t
      ..setLevel(1, 2)
      ..setSpeed(0.8)
      ..rename('Mine');
    final report = await t.saveWav(locker);
    expect(report['clipped_samples'], 0);
    expect(await t.saveParts(locker), 2);
    await t.saveTune(locker);
    expect(t.changed, isFalse);

    final all = await locker.list(type: AssetType.sample);
    final whole = await wav(all.singleWhere((a) => a.name == 'Mine'));
    final parts = [
      for (final n in ['Mine - Up', 'Mine - Down'])
        await wav(all.singleWhere((a) => a.name == n)),
    ];
    expect(whole.seconds, closeTo((report['seconds']! as num), 0.01));
    var off = 0.0;
    for (var i = 0; i < whole.length; i++) {
      for (var c = 0; c < 2; c++) {
        final sum = parts[0].channels[c][i] + parts[1].channels[c][i];
        off = math.max(off, (sum - whole.channels[c][i]).abs());
      }
    }
    expect(off, lessThan(3 / 32768));

    // Read back as the file it is, by the app and by the engine alone.
    final saved = (await TuneController.saved(locker)).single;
    final text = utf8.decode((await locker.read(saved))!);
    expect(TuneFile.needs(text), isEmpty);
    final file = TuneFile.fromText(text);
    expect(file.score.source, 'made here');
    final notes = playedNotes(file.tune, file.score);
    final alone = Mix(
      file.tune,
      (i) => renderPart(file.tune.parts[i], file.sounds[i], notes[i]),
    ).whole;
    expect(alone.length, whole.length);
    var other = 0.0;
    for (var i = 0; i < whole.length; i++) {
      other = math.max(
        other,
        (alone.channels[0][i] - whole.channels[0][i]).abs(),
      );
    }
    expect(other, lessThan(2 / 32768));

    final again = TuneController(speaker: QuietSpeaker());
    addTearDown(again.dispose);
    await again.openFrom(locker, saved);
    expect(again.tune!.name, 'Mine');
    expect(again.tune!.speed, 0.8);
    expect(again.tune!.parts[1].level, 2);
  });

  test('each of the six is played and saved, and the WAV reads back', () async {
    for (final id in readyTunes.keys) {
      await t.openReady(id);
      await t.play();
      expect(speaker.playing, isTrue, reason: id);
      expect(t.wrong, isNull, reason: id);
      await t.saveWav(locker);
      final a = (await locker.list(type: AssetType.sample))
          .singleWhere((a) => a.name == t.tune!.name);
      final read = await wav(a), r = Report.of(read);
      expect(read.rate, 44100, reason: id);
      expect(read.channels, hasLength(2), reason: id);
      expect(read.seconds, closeTo(t.seconds, 0.01), reason: id);
      expect(r.loudness, closeTo(t.tune!.loudness, 1.5), reason: id);
      expect(r.clipped, 0, reason: id);
      final keep = Platform.environment['OUT'];
      if (keep != null) File('$keep/$id.wav').writeAsBytesSync(writeWav(read));
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('a file that is not a tune is refused, the open one stays', () async {
    await t.openText(smallTune());
    for (final bad in ['x', '{}', '{"format": "synth-tune/1"}']) {
      await expectLater(t.openText(bad), throwsFormatException);
    }
    expect(t.tune!.name, 'Small tune');
  });
}
