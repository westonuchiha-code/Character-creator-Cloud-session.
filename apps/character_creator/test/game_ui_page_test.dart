// The Game UI screen: opens from the Start menu by controller, every
// group and every piece reachable with the d-pad, themes change, and the
// picked piece exports (files and the Asset Locker). On a desktop window
// and a Retroid-sized one. GAME_UI_SHOT=<dir> writes pictures of it.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/game_ui_page.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  for (final (label, size, ratio) in [
    ('desktop', const Size(1280, 800), 1.0),
    ('retroid', const Size(1240, 1080), 2.75),
    ('phone', const Size(1080, 2340), 2.75),
  ]) {
    testWidgets('Game UI ($label): Start menu, every piece, export', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = ratio;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('ui_page');
      addTearDown(() => dir.deleteSync(recursive: true));
      Exports.folderOverride = Directory('${dir.path}/exports');
      addTearDown(() => Exports.folderOverride = null);
      final services = (await tester.runAsync(
        () => ShellServices.create(appConfig, root: dir),
      ))!;
      final factory = ModelFactory(inline: true);
      await tester.pumpWidget(
        ShellApp(
          services: services,
          home: (_) => CreatorApp(
            factory: factory,
            thumbs: ThumbCache(factory, enabled: false),
            home: CreatorHome(
              sfx: Sfx(enabled: false),
              library: CharacterLibrary(services.storage)..loaded = true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));

      Future<void> press(PadButton b) async {
        home.handlePad(b);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
      }

      Future<void> real([int ms = 200]) async {
        await tester.runAsync(
          () => Future<void>.delayed(Duration(milliseconds: ms)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }

      // Start, down to Game UI, A.
      await press(PadButton.start);
      for (var i = 0; i < 40; i++) {
        final c = FocusManager.instance.primaryFocus?.context;
        String? t;
        void look(Element e) {
          if (t == null && e.widget is Text) t = (e.widget as Text).data;
          e.visitChildren(look);
        }

        (c as Element?)?.visitChildren(look);
        if (t == 'Game UI') {
          await press(PadButton.south);
          break;
        }
        await press(PadButton.down);
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(GameUiPage), findsOneWidget);
      final page = tester.state<GameUiPageState>(find.byType(GameUiPage));
      expect(tester.takeException(), isNull);

      Future<void> shot(String name) async {
        final out = Platform.environment['GAME_UI_SHOT'];
        if (out == null) return;
        for (var i = 0; i < 10 && !page.loaded; i++) {
          await real(100);
        }
        page.freezeAt(0.3);
        await tester.pump(const Duration(milliseconds: 50));
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        await tester.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 1);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/page_${label}_$name.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      // Every group (RB), every piece in it (down), reachable by pad.
      final seen = <String>{};
      for (var g = 0; g < uiGroups.length; g++) {
        expect(page.group, g);
        final n = page.shown.length;
        expect(n, greaterThan(0), reason: uiGroups[g]);
        for (var i = 0; i < n; i++) {
          expect(page.at, i);
          seen.add(page.selected.id);
          if (i < n - 1) await press(PadButton.down);
        }
        // Down at the end stays on the last.
        await press(PadButton.down);
        expect(page.at, n - 1);
        await press(PadButton.r1);
      }
      expect(page.group, 0, reason: 'RB wraps round');
      expect(seen, {for (final p in page.items) p.id});
      expect(tester.takeException(), isNull);

      // Right changes the theme, the same piece stays picked.
      final id = page.selected.id;
      await press(PadButton.right);
      expect(page.theme.id, uiThemes[1].id);
      expect(page.selected.id, id);
      expect(page.selected.theme, uiThemes[1]);
      await press(PadButton.left);
      expect(page.theme.id, uiThemes[0].id);

      // LB from the first group wraps to the last three: the map
      // markers, the screens and the item kinds, a picture of each.
      await press(PadButton.l1);
      expect(uiGroups[page.group], markerGroup);
      await shot('markers');
      await press(PadButton.l1);
      expect(uiGroups[page.group], screenGroup);
      await shot('screens');
      await press(PadButton.l1);
      expect(uiGroups[page.group], itemKindGroup);
      await shot('item_kinds');
      await press(PadButton.r1);
      await press(PadButton.r1);
      await press(PadButton.r1);
      expect(page.group, 0);

      // A picture of a window, an animation and the icons.
      final windows = uiGroups.indexOf('Windows');
      final back = windows - uiGroups.indexOf('Icons');
      for (var i = 0; i < windows; i++) {
        await press(PadButton.r1);
      }
      expect(uiGroups[page.group], 'Windows');
      await shot('windows');
      for (var i = 0; i < back; i++) {
        await press(PadButton.l1);
      }
      expect(uiGroups[page.group], 'Icons');
      await shot('icons');

      // Export the one picked: PNG + ui.json + Pixel Forge, and the Locker.
      final name = page.selected.name;
      await tester.runAsync(page.exportSelected);
      final out = Directory('${dir.path}/exports/Game UI');
      expect(File('${out.path}/$name.png').lengthSync(), greaterThan(50));
      final j = jsonDecode(
        File('${out.path}/$name.ui.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(j['format'], 'ui-piece/1');
      expect(j['name'], name);
      expect(File('${out.path}/$name.pixelforge.json').existsSync(), isTrue);
      final kept = (await tester.runAsync(
        () => services.locker.list(type: AssetType.sprite),
      ))!;
      expect(kept.map((a) => a.name), [name]);
      expect(kept.single.tags, contains('game ui'));
      expect(page.lockerSaved, 1);

      // The group goes out in the theme picked (files only).
      for (var i = 0; i < back; i++) {
        await press(PadButton.r1);
      }
      expect(uiGroups[page.group], 'Windows');
      await tester.runAsync(page.exportGroup);
      await tester.pump();
      for (final p in page.shown) {
        expect(File('${out.path}/${p.name}.png').existsSync(), isTrue);
      }
      expect(find.textContaining('Saved'), findsWidgets);

      // The Racing HUD: right goes through all ten styles (the Retro
      // Pixel one in each of its themes on the way), each style's own
      // pieces shown.
      while (uiGroups[page.group] != racingGroup) {
        await press(PadButton.r1);
      }
      expect(page.style, isA<RetroStyle>());
      expect(page.themes, racingThemes);
      final styles = <String>{};
      final retroThemes = <String>{};
      for (var k = 0; k < racingStyles.length + racingThemes.length; k++) {
        final st = page.style;
        styles.add(st.id);
        if (st is RetroStyle) {
          retroThemes.add(page.theme.id);
        } else {
          expect(page.shown.map((p) => p.id), [
            for (final p in st.pieces()) p.id,
          ], reason: st.id);
        }
        await press(PadButton.right);
      }
      expect(styles, {for (final s in racingStyles) s.id});
      expect(retroThemes, {for (final t in racingThemes) t.id});
      expect(page.style, isA<RetroStyle>(), reason: 'right wraps round');
      expect(tester.takeException(), isNull);

      // A smooth style: tap its name (or step to it), every piece in it
      // reachable with the d-pad, the gauge shown, the style exported.
      final neon = racingStyles.indexWhere((s) => s.id == 'neon');
      final chip = find.byKey(const ValueKey('style neon')).hitTestable();
      if (chip.evaluate().isNotEmpty) {
        await tester.tap(chip);
        await tester.pump();
      } else {
        while (page.styleAt != neon) {
          await press(PadButton.right);
        }
      }
      expect(page.style.id, 'neon');
      final n = page.shown.length;
      expect(n, page.style.pieces().length);
      while (page.at > 0) {
        await press(PadButton.up);
      }
      final reached = <String>{page.selected.id};
      for (var i = 0; i < n - 1; i++) {
        await press(PadButton.down);
        reached.add(page.selected.id);
      }
      expect(reached, {for (final p in page.style.pieces()) p.id});
      while (page.selected.id != 'neon_speedo') {
        await press(PadButton.up);
      }
      await shot('racing_neon');
      expect(tester.takeException(), isNull);
      await tester.runAsync(page.exportGroup);
      await tester.pump();
      for (final p in page.shown) {
        expect(File('${out.path}/${p.name}.png').lengthSync(), greaterThan(50));
        expect(File('${out.path}/${p.name}.ui.json').existsSync(), isTrue);
        // Smooth pieces: no Pixel Forge sprite.
        expect(
          File('${out.path}/${p.name}.pixelforge.json').existsSync(),
          isFalse,
        );
      }
      final speedo = jsonDecode(
        File('${out.path}/neon_speedo.ui.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(speedo['format'], 'ui-piece/1');
      expect((speedo['hud'] as Map)['style'], 'neon');
      expect((speedo['hud'] as Map)['designHeight'], 720);
      final index = jsonDecode(
        File('${out.path}/racing_hud.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final styleList = (index['styles'] as List).cast<Map>();
      expect(styleList.map((s) => s['id']), [
        for (final s in racingStyles) s.id,
      ]);
      final neonJson = styleList.firstWhere((s) => s['id'] == 'neon');
      expect(neonJson['designHeight'], 720);
      expect((neonJson['pieces'] as Map)['speedo']['id'], 'neon_speedo');
      // Every piece the style's layout places is in the export.
      for (final line in (neonJson['layout'] as List).cast<Map>()) {
        expect(File('${out.path}/${line['id']}.png').existsSync(), isTrue);
      }

      await press(PadButton.east);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(GameUiPage), findsNothing);
    });
  }
}
