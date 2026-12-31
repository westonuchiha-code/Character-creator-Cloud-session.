import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/main.dart';
import 'package:wizard_school/src/game/play_page.dart';

import 'support/files.dart';

void main() {
  testWidgets('the yard opens; keys run and jump, Escape pauses', (t) async {
    final dir = Directory.systemTemp.createTempSync('wizard_school_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final (services, loaded) = (await t.runAsync(
      () async => (
        await ShellServices.create(appConfig, root: dir),
        await loadFromDisk(),
      ),
    ))!;
    await t.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PlayPage(load: () async => loaded, android: false),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(Viewport3D), findsOneWidget);
    final h = loaded.$1.hero;
    final z = h.z;
    await t.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(h.z, lessThan(z - 1));
    await t.sendKeyDownEvent(LogicalKeyboardKey.space);
    await t.pump(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 16));
    expect(h.jumps, 1);
    await t.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await t.pump(const Duration(milliseconds: 16));
    final at = h.y;
    await t.pump(const Duration(milliseconds: 100));
    expect(h.y, at);
    await t.sendKeyUpEvent(LogicalKeyboardKey.escape);
    // Down to "Start again", and it does; the clock is full.
    await t.sendKeyUpEvent(LogicalKeyboardKey.space);
    await t.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    for (final k in [LogicalKeyboardKey.keyS, LogicalKeyboardKey.space]) {
      await t.pump(const Duration(milliseconds: 16));
      await t.sendKeyDownEvent(k);
      await t.pump(const Duration(milliseconds: 16));
      await t.sendKeyUpEvent(k);
    }
    await t.pump(const Duration(milliseconds: 16));
    expect(loaded.$1.run.left, 120);
    expect(h.z, closeTo(loaded.$1.place.data.startZ, 0.01));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }, skip: !haveExports);
}
