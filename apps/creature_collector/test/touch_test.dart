// The touch controls: never over a choice, on any shape of screen; and on
// one with no room beside them, the fingers work the boxes themselves.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:creature_collector/main.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/hud.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/game/touch.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

/// The handheld, a phone upright (its whole screen) and held sideways.
const screens = [
  (Size(451, 393), 2.75),
  (Size(412, 915), 2.625),
  (Size(915, 412), 2.625),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no choice is under a control', () async {
    final hud = await Hud.load(exported);
    final touch = await TouchControls.load(exported);
    final boxes = <String, Box>{
      for (final n in [2, 4, 7])
        '$n choices': Choosing('What do you want to do?', [
          for (var i = 0; i < n; i++) 'Choice $i',
        ], (_) {}),
      'spelling': Spelling('What is your name?', (_) {}),
    };
    for (final (size, ratio) in screens) {
      final picture = Size(
        size.width,
        size.height - TouchControls.bandOf(size),
      );
      final dot = Hud.dotOn(picture, ratio);
      touch
        ..shown = true
        ..begin(size, ratio, dot)
        ..shown = true;
      touch.clearOn(picture, dot);
      touch.aside = true;
      final area = touch.clearOn(picture, dot);
      for (final MapEntry(key: name, value: box) in boxes.entries) {
        final canvas = Canvas(ui.PictureRecorder());
        hud.paint(canvas, area.size, ratio, box, 0);
        var found = 0;
        for (var x = 0.0; x < size.width; x += 3) {
          for (var y = 0.0; y < picture.height; y += 3) {
            final at = Offset(x, y);
            if (hud.choiceAt(at - area.topLeft) == null) continue;
            found++;
            if (!touch.shown) continue;
            for (final c in TouchControl.values) {
              expect(
                (at - touch.centreOf(c)).distance,
                greaterThan(touch.radiusOf(c)),
                reason: '$name, $size, $c',
              );
            }
          }
        }
        expect(found, greaterThan(0), reason: '$name, $size');
      }
      touch.aside = false;
      expect(touch.shown, true);
    }
  }, skip: haveExports ? false : noExports);

  testWidgets('the handheld by touch alone: names, words, clock, a fight', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1240, 1080)
      ..devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    // (No phone here, so nobody plugs a controller in.)
    const pad = EventChannel('creature_collector/pad');
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      pad,
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    final dir = Directory.systemTemp.createTempSync('creature_touch_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => const PlayPage(file: exported, android: true),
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
    final s = page.session!, w = s.world, touch = page.touch!;
    Future<void> rest(double seconds) async {
      for (var i = 0; i < seconds * 30; i++) {
        await tester.pump(
          const Duration(microseconds: 33333),
          EnginePhase.layout,
        );
      }
      // (Drawn, so that the choices are where they are seen.)
      await tester.pump(const Duration(milliseconds: 33));
    }

    Future<void> tap(Offset at) async {
      final g = await tester.startGesture(at);
      await rest(0.1);
      await g.up();
      await rest(0.5);
    }

    Offset place(int choice) {
      for (var y = 0.0; y < 393; y += 4) {
        for (var x = 450.0; x > 0; x -= 4) {
          if (page.hud.choiceAt(Offset(x, y)) == choice) {
            return Offset(x - 4, y + 4);
          }
        }
      }
      fail('choice $choice is nowhere');
    }

    await rest(1);
    // A name picked with one tap; words gone on from with taps.
    Future<void> heard() async {
      for (var i = 0; i < 60 && w.box is Saying; i++) {
        await tap(const Offset(60, 60));
      }
    }

    await heard();
    expect((w.box! as Choosing).question, askYou);
    await tap(place(2));
    expect(w.story.you, readyNames[1]);
    await heard();
    await tap(place(2));
    expect(w.story.rival, readyRivals[1]);
    await heard();
    await rest(4);
    expect((w.box, touch.shown), (null, true));
    w.box = SettingClock(8, 0, (_, _) {});
    await rest(0.2);
    expect(touch.shown, false);
    // The clock, by dragging; then the controls are there to walk with.
    final clock = w.box! as SettingClock, was = clock.hour;
    final g = await tester.startGesture(const Offset(200, 200));
    await g.moveBy(const Offset(0, -60));
    await rest(0.1);
    await g.up();
    await rest(0.3);
    expect(clock.hour, isNot(was));
    for (var i = 0; i < 40 && w.box != null; i++) {
      w.box is Choosing ? await tap(place(0)) : await tap(const Offset(60, 60));
    }
    expect(touch.shown, true);
    // (Places are read beside the game: that takes real time, and the
    // picture is dark until the one you are in is there.)
    Future<void> light() async {
      for (var i = 0; i < 20000 && (w.black > 0 || s.view.busy); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(const Duration(milliseconds: 33));
      }
      expect(w.black, 0);
    }

    Future<void> into(String place, String at) async {
      w.goTo(place, at);
      await light();
      expect(w.place.id, place);
    }

    await light();
    // The menu by its button; out of it with a tap beside it.
    await tap(touch.centreOf(TouchControl.top));
    expect((w.box! as Choosing).choices, contains('Save'));
    expect(touch.shown, false);
    await tap(const Offset(60, 60));
    expect((w.box, touch.shown), (null, true));
    // A fight: out of the moves with a tap beside them, then away.
    await into('lab_inside', 'start_0');
    w
      ..picked('fireCat')
      ..box = null;
    w.story.won = true;
    await into('town', 'lab_door_out');
    w.fight = (
      mine: w.team.first!,
      theirs: Monster('waterCrab', 2),
      wild: true,
      warden: null,
      others: const [],
    );
    // (Who comes out is read first.)
    for (var i = 0; i < 100 && s.battle == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await rest(0.1);
    }
    BattlePlay b() => s.battle!;
    for (var i = 0; i < 40 && !b().choosing; i++) {
      await tap(const Offset(200, 120));
    }
    expect(b().picking, Picking.what);
    expect(touch.shown, false);
    await tap(place(0));
    expect(b().picking, Picking.move);
    await tap(const Offset(200, 120));
    expect(b().picking, Picking.what);
  }, skip: !haveExports);
}
