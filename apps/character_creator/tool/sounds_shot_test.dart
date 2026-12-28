// Screenshots of the Sound effects page: a phone (390×844 dp), the Retroid
// (451×393 dp, with a controller) and a desktop window (1280×800).
//
//   flutter test tool/sounds_shot_test.dart --dart-define=OUT=build/shots
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/sounds/sound_export.dart';
import 'package:character_creator/src/sounds/sound_player.dart';
import 'package:character_creator/src/sounds/sounds_page.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:sfx_kit/sfx_kit.dart' as kit;

const out = String.fromEnvironment('OUT', defaultValue: '.');

class _Quiet extends SoundPlayer {
  @override
  Future<void> play(Uint8List wav, {bool loop = false}) async {}
  @override
  void stop() {}
}

Future<void> _fonts() async {
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    (
      'MaterialIcons',
      [
        '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ],
    ),
    ('Roboto', ['/usr/share/fonts/opentype/inter/Inter-Regular.otf']),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      if (!File(f).existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  for (final (screen, size, ratio, pad) in const [
    ('phone', Size(390, 844), 2.0, null),
    ('retroid', Size(451, 393), 2.75, PadKind.xbox),
    ('retroid_touch', Size(451, 393), 2.75, null),
    ('desktop', Size(1280, 800), 1.0, null),
  ]) {
    testWidgets('sounds shots: $screen', (t) async {
      if (pad != null) {
        FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.alwaysTraditional;
      }
      await t.runAsync(_fonts);
      t.view.physicalSize = size * ratio;
      t.view.devicePixelRatio = ratio;
      addTearDown(t.view.reset);
      final tmp = Directory.systemTemp.createTempSync('sounds_shot');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final services = (await t.runAsync(
        () => ShellServices.create(appConfig, root: tmp),
      ))!;
      await t.pumpWidget(
        RepaintBoundary(
          key: const Key('shot'),
          child: ShellApp(
            services: services,
            home: (_) => Theme(
              data: Cc.theme(),
              child: SoundsPage(pad: pad, player: _Quiet()),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 500));
      final page = t.state<SoundsPageState>(find.byType(SoundsPage));
      Future<void> shot(String name) async {
        for (var i = 0; i < 8; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final b = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('shot')),
        );
        await t.runAsync(() async {
          final img = await b.toImage(pixelRatio: ratio);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory(out).createSync(recursive: true);
          File('$out/sounds_${screen}_$name.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      // A sound with takes and knobs; a loop; what Find finds; exporting.
      page.select(1, 4);
      await shot('battle');
      final loops = [
        for (final s in kit.allSfx)
          if (s.group == 'place') s,
      ];
      page.select(7, loops.indexWhere((s) => s.loop));
      await shot('loop');
      page.setFind('door');
      await shot('find');
      SoundExports.instance
        ..busy = true
        ..progress = 0.4
        ..message = 'Exporting all sounds: 460 of ${kit.allSfx.length} sounds';
      page.select(0, 1);
      await shot('exporting');
      SoundExports.instance
        ..busy = false
        ..message = '';
      if (pad != null) {
        page.setFind('');
        page.select(1, 4);
        page.askExport().ignore();
        await t.pump();
        await shot('export_menu');
      }
    });
  }
}
