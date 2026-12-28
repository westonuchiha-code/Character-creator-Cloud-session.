// The Sound effects page: every sound of the library is on it and can be
// found and played, by touch, keys and a controller; what its Export
// buttons write is read back (each WAV's format, length and level, and the
// data file naming every sound in the folder); it fits every screen.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/sounds/sound_export.dart';
import 'package:character_creator/src/sounds/sound_player.dart';
import 'package:character_creator/src/sounds/sounds_page.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:sfx_kit/sfx_kit.dart' as kit;

/// Keeps what it was given to play.
class _Heard extends SoundPlayer {
  final played = <(Uint8List, bool)>[];
  int stops = 0;

  @override
  Future<void> play(Uint8List wav, {bool loop = false}) async =>
      played.add((wav, loop));

  @override
  void stop() => stops++;
}

/// A disk that is full after [room] files.
class _Full extends IoLockerFs {
  _Full(super.root, this.room);
  int room;

  @override
  Future<void> write(String path, List<int> bytes) {
    if (path.endsWith('.wav') && room-- <= 0) {
      throw const FileSystemException('No space left');
    }
    return super.write(path, bytes);
  }
}

Future<(SoundsPageState, _Heard)> _open(
  WidgetTester tester, {
  Size size = const Size(1280, 800),
  PadKind? pad,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('sounds_page');
  addTearDown(() => dir.deleteSync(recursive: true));
  Exports.folderOverride = Directory('${dir.path}/exports');
  addTearDown(() => Exports.folderOverride = null);
  final services = (await tester.runAsync(() async {
    final font = FontLoader('Barlow');
    for (final w in ['600', '700']) {
      final bytes = File('assets/fonts/Barlow-$w.ttf').readAsBytesSync();
      font.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await font.load();
    return ShellServices.create(appConfig, root: dir);
  }))!;
  final heard = _Heard();
  await tester.pumpWidget(
    ShellApp(
      services: services,
      home: (_) => Theme(
        data: Cc.theme(),
        child: SoundsPage(pad: pad, player: heard),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return (tester.state<SoundsPageState>(find.byType(SoundsPage)), heard);
}

/// Lets background work and timers go on until [done].
Future<void> _until(
  WidgetTester tester,
  bool Function() done, {
  int seconds = 60,
}) async {
  final sw = Stopwatch()..start();
  while (!done() && sw.elapsed.inSeconds < seconds) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
  expect(done(), isTrue, reason: 'done within $seconds s');
}

/// Reads the exported folder back: every sound of the data file, and every
/// WAV in the folder. Returns the data file's sounds by name.
Map<String, Map<String, Object?>> readBack(Directory dir) {
  final data =
      jsonDecode(File('${dir.path}/sfx.json').readAsStringSync()) as Map;
  expect(data['format'], 'sfx-library/1');
  final table = jsonDecode(
    File('${dir.path}/creator_sounds.json').readAsStringSync(),
  ) as Map;
  expect(table['format'], 'sfx-for-creators/1');
  final sounds = {
    for (final s in (data['sounds'] as List).cast<Map<String, Object?>>())
      s['name']! as String: s,
  };
  final named = <String>{};
  for (final s in sounds.values) {
    final sfx = kit.sfxByName((s['of'] ?? s['name'])! as String)!;
    final takes = (s['variations']! as List).cast<Map<String, Object?>>();
    expect(takes.length, sfx.variations, reason: sfx.name);
    for (final t in takes) {
      final file = t['file']! as String;
      expect(named.add(file), isTrue, reason: '$file is named twice');
      final bytes = File('${dir.path}/$file').readAsBytesSync();
      expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF', reason: file);
      final w = kit.decodeWav(bytes);
      expect((w.rate, w.bits), (44100, 16), reason: file);
      expect(w.channels.length, sfx.stereo ? 2 : 1, reason: file);
      expect(w.loop, sfx.loop, reason: file);
      expect(w.channels[0].length, t['samples'], reason: file);
      expect(w.channels[0].length, greaterThan(400), reason: file);
      for (final c in w.channels) {
        final peak = kit.peakOf(c);
        expect(peak, lessThan(0.9), reason: '$file is clipped');
        expect(peak, greaterThan(0.02), reason: '$file is silent');
      }
    }
  }
  final there = {
    for (final f in dir.listSync(recursive: true))
      if (f is File && !f.path.endsWith('.json'))
        f.path.substring(dir.path.length + 1).replaceAll(r'\', '/'),
  };
  expect(there, named, reason: 'the data file names every file there');
  return sounds;
}

void main() {
  test('every sound is on the page, in a named group', () {
    expect(soundGroupNames.keys.toSet(), kit.groupAbout.keys.toSet());
    for (final s in kit.allSfx) {
      expect(soundGroupNames, contains(s.group), reason: s.name);
      expect(soundMatches(s, soundLabel(s)), isTrue, reason: s.name);
      expect(soundMatches(s, s.name), isTrue, reason: s.name);
    }
  });

  testWidgets('tapped, played, stopped, its takes and knobs', (tester) async {
    final (page, heard) = await _open(tester);
    expect(heard.played, isEmpty, reason: 'nothing plays by itself');
    await tester.tap(find.byKey(const ValueKey('sound ui_confirm')));
    await _until(tester, () => heard.played.length == 1);
    expect(page.selected!.name, 'ui_confirm');
    final plain = heard.played.last.$1;
    // (What is heard is the very file that is exported.)
    expect(
      plain,
      kit.exportSound(kit.sfxByName('ui_confirm')!).files.values.single,
    );
    // It is over by itself.
    await _until(tester, () => !page.playing);
    // A knob: another sound.
    await tester.ensureVisible(find.byKey(const ValueKey('knob0+')));
    await tester.tap(find.byKey(const ValueKey('knob0+')));
    await _until(tester, () => heard.played.length == 2);
    expect(page.knobs.pitch, 1.1);
    expect(heard.played.last.$1, isNot(plain));
    // Another sound picked: as made again. A take: it plays.
    await tester.tap(find.byKey(const ValueKey('sound ui_move')));
    await _until(tester, () => heard.played.length == 3);
    expect(page.knobs, plainKnobs);
    await tester.tap(find.byKey(const ValueKey('take2')));
    await _until(tester, () => heard.played.length == 4);
    expect(page.take, 2);
    expect(heard.played[3].$1, isNot(heard.played[2].$1));
    // A loop goes on until it is stopped, and has no knobs.
    page.setFind('rain');
    final i = page.shown.indexWhere((s) => s.loop);
    page.select(0, i);
    await tester.pump();
    expect(find.byKey(const ValueKey('knob0+')), findsNothing);
    unawaited(page.play());
    await _until(tester, () => heard.played.length == 5);
    expect(heard.played.last.$2, isTrue);
    await tester.pump(const Duration(seconds: 60));
    expect(page.playing, isTrue);
    await tester.tap(find.byKey(const Key('soundPlay')));
    await tester.pump();
    expect(page.playing, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('found by a word, over every group', (tester) async {
    final (page, _) = await _open(tester);
    await tester.tap(find.byKey(const Key('soundFind')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('askText')), 'door');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(page.query, 'door');
    expect(page.shown.length, greaterThan(5));
    expect({for (final s in page.shown) s.group}.length, greaterThan(1));
    expect(page.shown.every((s) => soundMatches(s, 'door')), isTrue);
    // Back to all: in the group of the one that was picked.
    page.select(0, 3);
    await tester.pumpAndSettle();
    final was = page.selected;
    await tester.tap(find.byKey(const Key('soundFindOff')));
    await tester.pumpAndSettle();
    expect(page.query, '');
    expect(page.selected, was);
    // Nothing found: said so, and nothing breaks.
    page.setFind('zzzz');
    await tester.pumpAndSettle();
    expect(page.selected, isNull);
    expect(find.text('No sound has "zzzz"'), findsOneWidget);
    await page.play();
    await page.exportSelected();
    await page.exportGroup();
    expect(tester.takeException(), isNull);
  });

  testWidgets('with a keyboard', (tester) async {
    final (page, heard) = await _open(tester);
    Future<void> key(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pump(const Duration(milliseconds: 20));
    }

    await key(LogicalKeyboardKey.arrowDown);
    await key(LogicalKeyboardKey.arrowDown);
    expect(page.at, 2);
    await key(LogicalKeyboardKey.enter);
    await _until(tester, () => heard.played.length == 1);
    await key(LogicalKeyboardKey.pageDown);
    expect((page.tab, page.at), (1, 0));
    await key(LogicalKeyboardKey.arrowRight);
    expect(page.take, 1);
    await key(LogicalKeyboardKey.keyE);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('soundExport2')), findsOneWidget);
    await key(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('soundExport2')), findsNothing);
    page.stop();
  });

  testWidgets('exports one, one changed and a group, read back', (
    tester,
  ) async {
    final (page, _) = await _open(tester);
    final dir = Directory('${Exports.folderOverride!.path}/$soundsFolder');
    Future<void> press(String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
      expect(SoundExports.instance.busy, isTrue);
      await _until(tester, () => !SoundExports.instance.busy);
      expect(SoundExports.instance.message, startsWith('Saved '));
    }

    await press('exportOne');
    expect(readBack(dir).keys, ['ui_move']);
    // Changed: beside the plain one, which stays.
    page
      ..turn(0, 2)
      ..turn(2, -1);
    await tester.pump(const Duration(milliseconds: 400));
    await press('exportOne');
    var sounds = readBack(dir);
    expect(sounds.keys, ['ui_move', 'ui_move_p125_l90']);
    expect(sounds['ui_move_p125_l90']!['of'], 'ui_move');
    expect(sounds['ui_move_p125_l90']!['knobs'], {
      'pitch': 1.25,
      'size': 1,
      'length': 0.9,
    });
    // A group, by the menu a controller has.
    page.select(4, 0);
    await tester.pump();
    expect(page.selected!.group, 'body');
    unawaited(page.askExport());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('soundExport1')));
    await tester.pump();
    await _until(tester, () => SoundExports.instance.busy);
    await _until(tester, () => !SoundExports.instance.busy);
    sounds = readBack(dir);
    expect(sounds.keys, [
      'ui_move',
      'ui_move_p125_l90',
      for (final s in kit.allSfx)
        if (s.group == 'body') s.name,
    ]);
    expect(find.textContaining('Saved Body'), findsOneWidget);
    page.stop();
    await tester.pump(const Duration(seconds: 1));
  });

  test('exports everything, read back', () async {
    final dir = Directory.systemTemp.createTempSync('sounds_all');
    addTearDown(() => dir.deleteSync(recursive: true));
    final seen = <int>[];
    final sw = Stopwatch()..start();
    final n = await exportSounds(
      (fs: IoLockerFs(dir), parent: '', shown: ''),
      kit.allSfx,
      onProgress: (d, of) => seen.add(d),
    );
    final took = sw.elapsed;
    final sounds = readBack(Directory('${dir.path}/$soundsFolder'));
    expect(sounds.keys, [for (final s in kit.allSfx) s.name]);
    expect(n, kit.allSfx.fold<int>(0, (n, s) => n + s.variations));
    expect(seen, [...seen]..sort());
    expect(seen.last, kit.allSfx.length);
    var bytes = 0;
    for (final f in dir.listSync(recursive: true)) {
      if (f is File) bytes += f.lengthSync();
    }
    // ignore: avoid_print
    print('everything: $n files, ${bytes ~/ 1000000} MB in $took');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a full disk: said so, and what was written is named', () async {
    final dir = Directory.systemTemp.createTempSync('sounds_full');
    addTearDown(() => dir.deleteSync(recursive: true));
    final place = (fs: _Full(dir, 50), parent: '', shown: '');
    final exports = SoundExports.instance;
    await exports.run(() async => place, kit.allSfx.take(60).toList(), 'some');
    expect(exports.busy, isFalse);
    expect(exports.message, startsWith('Could not export: '));
    readBack(Directory('${dir.path}/$soundsFolder'));
  });

  for (final (screen, size, pad) in const [
    ('phone', Size(390, 844), null),
    ('Retroid', Size(451, 393), PadKind.xbox),
    ('Retroid by touch', Size(451, 393), null),
    ('desktop', Size(1280, 800), null),
  ]) {
    testWidgets('every sound fits: $screen', (tester) async {
      final (page, _) = await _open(tester, size: size, pad: pad);
      for (var g = 0; g < soundGroupNames.length; g++) {
        page.select(g, 0);
        await tester.pump();
        for (var i = 0; i < page.shown.length; i++) {
          if (i > 0) page.select(g, i);
          await tester.pump(const Duration(milliseconds: 20));
          // (The list has moved to it.)
          await tester.pump();
          expect(tester.takeException(), isNull, reason: page.selected!.name);
          expect(
            find.byKey(ValueKey('sound ${page.selected!.name}')).hitTestable(),
            findsOneWidget,
            reason: '${page.selected!.name} is in sight in the list',
          );
        }
      }
      expect(padScopes, isNotEmpty);
    });
  }
}
