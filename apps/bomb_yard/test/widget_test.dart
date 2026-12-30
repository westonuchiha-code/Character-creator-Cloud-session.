import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:bomb_yard/main.dart';
import 'package:bomb_yard/src/game/play_page.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  testWidgets('level 1 opens; keys walk, bomb and pause', (t) async {
    final dir = Directory.systemTemp.createTempSync('bomb_yard_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    await t.runAsync(() async {
      final services = await ShellServices.create(appConfig, root: dir);
      await t.pumpWidget(
        ShellApp(
          services: services,
          home: (_) => const PlayPage(file: exported, android: false, seed: 3),
        ),
      );
      for (var i = 0; i < 300; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await t.pump();
        if (find.byType(Viewport3D).evaluate().isNotEmpty) break;
      }
    });
    expect(find.byType(Viewport3D), findsOneWidget);
    final page = t.state<PlayPageState>(find.byType(PlayPage));
    Future<void> frames(int n) async {
      for (var i = 0; i < n; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
    }

    Future<void> tap(LogicalKeyboardKey k) async {
      await t.sendKeyDownEvent(k);
      await frames(2);
      await t.sendKeyUpEvent(k);
      await frames(2);
    }

    await frames(3);
    expect(page.panel!.choices, ['Start']);
    await tap(LogicalKeyboardKey.space);
    expect(page.panel, isNull);
    expect(page.game.bombs, isEmpty);
    final p = page.game.player;
    final (x, z) = (p.x, p.z);
    await t.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await frames(20);
    await t.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(p.x, greaterThan(x + 0.4));
    expect(p.z, z);
    await tap(LogicalKeyboardKey.space);
    expect(page.game.bombs, hasLength(1));
    await tap(LogicalKeyboardKey.escape);
    expect(page.panel!.title, 'Paused');
    final left = page.game.bombs.single.left;
    await frames(20);
    expect(page.game.bombs.single.left, left);
    await tap(LogicalKeyboardKey.escape);
    expect(page.panel, isNull);
    await frames(10);
    expect(page.game.bombs.single.left, lessThan(left));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }, skip: !haveExports);
}
