import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/game_ui_page.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/saves.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';
import 'package:material_ui/material_ui.dart';
void main() {
  for (final (sn, size) in [('phone', const Size(390, 844)), ('retroid', const Size(451, 393)), ('desk', const Size(1280, 800))])
  for (final which in ['effects', 'gameui'])
  testWidgets('all $which $sn', (tester) async {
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
    await tester.pumpWidget(RepaintBoundary(key: const Key('s'), child: ShellApp(services: services, home: (_) => Theme(data: Cc.theme(), child: which == 'effects' ? const EffectsPage() : const GameUiPage()))));
    for (var i = 0; i < 60; i++) { await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15))); await tester.pump(const Duration(milliseconds: 20)); }
    final dynamic st = tester.state(find.byType(which == 'effects' ? EffectsPage : GameUiPage));
    final seen = <String>{};
    final n = tester.widget<PickFrame>(find.byType(PickFrame)).tabs.length;
    for (var g = 0; g < n; g++) {
      tester.widget<PickFrame>(find.byType(PickFrame)).onTab!(g);
      await tester.pump();
      final count = (st.shown as List).length;
      for (var i = 0; i < count; i++) {
        final scope = tester.widget<PadScope>(find.byWidgetPredicate((w) => w is PadScope && w.onButton != null).last);
        if (i > 0) scope.onButton!(PadButton.down);
        if (i % 4 == 1) scope.onButton!(PadButton.left);
        await tester.pump(const Duration(milliseconds: 20));
        for (var x = tester.takeException(); x != null; x = tester.takeException()) {
          if (seen.add('$g ${'$x'.split('\n').first}')) debugPrint('CUT $which $sn group $g item $i: ${'$x'.split('\n').first}');
        }
      }
    }
  });
}
