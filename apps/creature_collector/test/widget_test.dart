import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:creature_collector/main.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:flutter/widgets.dart' show UniqueKey;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  testWidgets('starts and loads without a fault', (tester) async {
    final dir = Directory.systemTemp.createTempSync('creature_collector_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    Future<PlayPageState> start() async {
      await tester.pumpWidget(
        ShellApp(
          key: UniqueKey(),
          services: services,
          home: (_) => const PlayPage(file: exported, android: false),
        ),
      );
      final page = tester.state<PlayPageState>(find.byType(PlayPage));
      // (Loading goes on by one picture at a time in a test.)
      for (var i = 0; i < 20000 && page.session == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(find.textContaining('rror'), findsNothing);
      expect(page.session, isNotNull);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      return page;
    }

    final s = (await start()).session!, w = s.world;
    Future<void> on(Asked a) async {
      s
        ..advance(1 / 30, a)
        ..advance(1 / 30, const Asked());
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        s.advance(1 / 30, const Asked());
      }
    }

    // No save yet: straight to the names. Then saved with the buttons.
    for (final asked in [askYou, askRival]) {
      while (w.box is Saying) {
        await on(const Asked(use: true));
      }
      expect((w.box! as Choosing).question, asked);
      await on(const Asked(use: true));
    }
    while (w.box is Saying) {
      await on(const Asked(use: true));
    }
    // (The place you are in is read beside the game, in real time: dark
    // until it is there, and no menu in the dark.)
    for (var i = 0; i < 20000 && (w.black > 0 || s.view.busy); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(w.black, 0);
    final you = w.story.you;
    await on(const Asked(menu: true));
    final menu = w.box! as Choosing;
    while (menu.choices[menu.chosen] != World.saves) {
      await on(const Asked(z: 1));
    }
    await on(const Asked(use: true));
    await on(const Asked(use: true));
    expect((w.box! as Saying).page, gameSaved.single.replaceAll('{you}', you));
    // Opened anew: on with it.
    final n = (await start()).session!;
    expect((n.world.box! as Choosing).choices.first, 'Continue');
    expect((n.world.box! as Choosing).question, startsWith(you));
    n
      ..advance(1 / 30, const Asked())
      ..advance(1 / 30, const Asked(use: true));
    expect((n.world.box, n.world.story.you), (null, you));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  }, skip: !haveExports);
}
