// Screenshots of every part of the controller screen at 1920x1080:
//   flutter test tool/screens_test.dart --dart-define=OUT=<dir>
//     [--dart-define=RECIPE=<recipe.json>]
// Needs the Locker and the Clips folder of the PC it runs on.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:clip_studio/src/ui/home.dart';
import 'package:clip_studio/src/ui/library.dart';
import 'package:clip_studio/src/ui/preview.dart';
import 'package:clip_studio/src/ui/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:path/path.dart' as p;

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _recipe = String.fromEnvironment('RECIPE');

Future<void> _fonts() async {
  final flutter = p.join(
    Platform.environment['FLUTTER_ROOT'] ?? '',
    'bin',
    'cache',
  );
  for (final (family, files) in [
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    (
      'MaterialIcons',
      [
        p.join(
          flutter,
          'artifacts',
          'material_fonts',
          'MaterialIcons-Regular.otf',
        ),
      ],
    ),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      if (!File(f).existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  testWidgets('screens', (tester) async {
    tester.view
      ..physicalSize = const Size(1920, 1080)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Directory(_out).createSync(recursive: true);
    await tester.runAsync(_fonts);
    final file = _recipe.isNotEmpty
        ? _recipe
        : p.join(clipsDir, 'lucy_and_yaba.json');
    final recipe = {
      ...(jsonDecode(File(file).readAsStringSync()) as Map)
          .cast<String, Object?>(),
      'name': p.basenameWithoutExtension(file),
    };
    final preview = Preview(auto: false);
    final key = GlobalKey<ClipStudioHomeState>();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: Cs.theme(),
        home: RepaintBoundary(
          key: const Key('shot'),
          child: ClipStudioHome(
            key: key,
            recipe: recipe,
            preview: preview,
            onQuit: () {},
            onFullscreen: () {},
          ),
        ),
      ),
    );
    final state = key.currentState!;
    // (The screen's own copy of the recipe, with whole paths.)
    final source = file;
    state.loadRecipe(source);
    await tester.runAsync(() => preview.rebuild(state.r));
    // The people's pictures, read before they are shown.
    final ctx = key.currentContext!;
    for (final c in Library().people()) {
      final t = c.thumb;
      if (t == null) continue;
      await tester.runAsync(() => precacheImage(FileImage(File(t)), ctx));
    }

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    Future<void> shot(String name) async {
      await settle();
      final b = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('shot')),
      );
      await tester.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(_out, '$name.png'))
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    // The toast from loading would cover the bottom: wait it out.
    await tester.pump(const Duration(seconds: 5));
    for (final (i, t) in StudioTab.values.indexed) {
      while (state.tab != t) {
        state.press(PadButton.r1);
        await tester.pump();
      }
      if (t == StudioTab.cast) state.press(PadButton.down);
      await shot('${i + 1}_${t.name}');
    }
    // The pickers, the keyboard and the menu.
    while (state.tab != StudioTab.cast) {
      state.press(PadButton.l1);
      await tester.pump();
    }
    state.openPeoplePicker(1);
    await shot('8_pick_person');
    state.press(PadButton.east);
    state.openDancePicker(0);
    await shot('9_pick_dance');
    state.press(PadButton.east);
    state.openSongPicker();
    await shot('10_pick_song');
    state.press(PadButton.east);
    state.openKeyboard('Caption', 'Lucy is back', (_) {});
    await shot('11_keyboard');
    state.press(PadButton.east);
    state.openMenu();
    await shot('12_menu');
    state.press(PadButton.east);
    await tester.pumpWidget(const SizedBox());
    preview.dispose();
  });
}
