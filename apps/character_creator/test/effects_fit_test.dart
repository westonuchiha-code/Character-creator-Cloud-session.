// Every effect and every Game UI piece fits its screen, with all its tints
// and styles on it: at a phone's size, the Retroid's and a desktop's, by
// touch and with a controller. (A phone cut off the last tints.)
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/game_ui_page.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/saves.dart';
import 'package:character_creator/src/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  for (final (screen, size, pad) in const [
    ('phone', Size(390, 844), null),
    ('Retroid', Size(451, 393), PadKind.xbox),
    ('Retroid by touch', Size(451, 393), null),
    ('desktop', Size(1280, 800), null),
  ]) {
    for (final fx in [true, false]) {
      testWidgets('${fx ? 'Effects' : 'Game UI'} fit: $screen', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final dir = Directory.systemTemp.createTempSync('fx_fit');
        addTearDown(() => dir.deleteSync(recursive: true));
        final services = (await tester.runAsync(() async {
          final font = FontLoader('Barlow');
          for (final w in ['600', '700']) {
            final bytes = File('assets/fonts/Barlow-$w.ttf').readAsBytesSync();
            font.addFont(Future.value(ByteData.sublistView(bytes)));
          }
          await font.load();
          return ShellServices.create(appConfig, root: dir);
        }))!;
        await tester.pumpWidget(
          ShellApp(
            services: services,
            home: (_) => Theme(
              data: Cc.theme(),
              child: fx ? EffectsPage(pad: pad) : GameUiPage(pad: pad),
            ),
          ),
        );
        for (var i = 0; i < 40; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }
        final dynamic page = tester.state(
          find.byType(fx ? EffectsPage : GameUiPage),
        );
        PickFrame frame() => tester.widget(find.byType(PickFrame));
        void press(PadButton b) => tester
            .widgetList<PadScope>(find.byType(PadScope))
            .last
            .onButton!(b);
        for (var g = 0; g < frame().tabs.length; g++) {
          frame().onTab!(g);
          await tester.pump();
          for (var i = 0; i < (page.shown as List).length; i++) {
            if (i > 0) press(PadButton.down);
            await tester.pump(const Duration(milliseconds: 20));
            final e = tester.takeException();
            expect(e, isNull, reason: '${frame().tabs[g]} ${i + 1}');
          }
        }
      });
    }
  }
}
