import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/game_ui_page.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';
import 'package:material_ui/material_ui.dart';
void main() {
  for (final (sn, size) in [('phone', const Size(390, 844)), ('retroid', const Size(451, 393)), ('desk', const Size(1280, 800))])
  for (final which in ['effects', 'gameui'])
  testWidgets('$which $sn', (tester) async {
    tester.view.physicalSize = size; tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = (await tester.runAsync(() async {
      const root = '/opt/flutter/bin/cache/artifacts/material_fonts';
      for (final (fam, files) in [('PixelifySans', ['assets/fonts/PixelifySans.ttf']), ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']), ('MaterialIcons', ['$root/MaterialIcons-Regular.otf']), ('Roboto', ['$root/Roboto-Regular.ttf'])]) {
        final l = FontLoader(fam);
        for (final f in files) l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
        await l.load();
      }
      return ShellServices.create(appConfig, root: Directory.systemTemp.createTempSync('fx'));
    }))!;
    await tester.pumpWidget(RepaintBoundary(key: const Key('s'), child: ShellApp(services: services, home: (_) => Theme(data: Cc.theme(), child: which == 'effects' ? const EffectsPage(pad: PadKind.xbox) : const GameUiPage(pad: PadKind.xbox)))));
    for (var i = 0; i < 60; i++) { await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15))); await tester.pump(const Duration(milliseconds: 20)); }
    for (final e in find.byType(RichText).evaluate()) {
      final r = e.renderObject; if (r is RenderParagraph && r.attached && r.didExceedMaxLines) debugPrint('CUT $which $sn "${r.text.toPlainText()}"');
    }
    final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('s')));
    await tester.runAsync(() async {
      final img = await b.toImage(); final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/claude-0/s/106461917821/scratchpad/walk/fx_${which}_$sn.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
