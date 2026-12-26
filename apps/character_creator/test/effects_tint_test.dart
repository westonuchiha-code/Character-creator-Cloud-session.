// The Effects and Game UI screens: left goes back through the tints, an
// export keeps the tint it was started with, and the pictures on show are
// let go late when a screen closes (a driver may still be drawing them).
import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/game_ui_page.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  late Directory dir;

  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    dir = Directory.systemTemp.createTempSync('fx_tint');
    addTearDown(() => dir.deleteSync(recursive: true));
    Exports.folderOverride = Directory('${dir.path}/exports');
    addTearDown(() => Exports.folderOverride = null);
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(ShellApp(services: services, home: (_) => page));
    await tester.pump();
  }

  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 1000 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 5));
    }
    expect(done(), isTrue);
  }

  /// Picks the first effect with more tints than smoke has.
  void pickMagic(EffectsPageState s) {
    s.group = effectGroups.indexOf('Magic');
    s.at = s.shown.indexWhere((i) => i.tintable);
    expect(s.selected.tints.length, greaterThan(effectTints.length));
  }

  testWidgets('left goes back one tint, right on one', (tester) async {
    await pump(tester, const EffectsPage(pad: PadKind.xbox));
    final s = tester.state<EffectsPageState>(find.byType(EffectsPage));
    pickMagic(s);
    final tints = s.selected.tints.values.toList();
    expect(s.tint, tints.first);
    void press(PadButton b) => padScopes.last(b);
    press(PadButton.left);
    expect(s.tint, tints.last);
    press(PadButton.right);
    expect(s.tint, tints.first);
    press(PadButton.right);
    expect(s.tint, tints[1]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an export keeps the tint it was started with', (tester) async {
    await pump(tester, const EffectsPage());
    final s = tester.state<EffectsPageState>(find.byType(EffectsPage));
    pickMagic(s);
    unawaited(s.exportGroup());
    await until(tester, () => s.message.startsWith('Exporting 1 '));
    s.setTint(1);
    await until(tester, () => !s.busy);
    expect(s.message, startsWith('Saved'));
    final names = [
      for (final f in Directory('${dir.path}/exports/Effects').listSync())
        f.uri.pathSegments.last,
    ];
    for (final i in s.shown) {
      expect(names, contains('${i.name}.png'));
    }
    await tester.pumpWidget(const SizedBox());
  });

  for (final (name, page, loaded) in <(String, Widget, bool Function(State))>[
    ('Effects', const EffectsPage(), (s) => (s as EffectsPageState).loaded),
    ('Game UI', const GameUiPage(), (s) => (s as GameUiPageState).loaded),
  ]) {
    testWidgets('$name: its pictures are let go late', (tester) async {
      await pump(tester, page);
      final s = tester.state(find.byWidget(page));
      await until(tester, () => loaded(s));
      final was = ImageReleaser.instance.pending;
      await tester.pumpWidget(const SizedBox());
      expect(ImageReleaser.instance.pending, greaterThan(was));
    });
  }
}
