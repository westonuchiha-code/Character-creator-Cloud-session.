// The Room Creator's Place page with fingers only: a tap on the floor moves
// what is in hand, and the page's rows put it down, pick it up, turn it,
// copy it and put it away.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('Retroid', const Size(451, 393)),
  ]) {
    testWidgets('things are placed with fingers only on a $name', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('room_touch');
      addTearDown(() => dir.deleteSync(recursive: true));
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
              startSubject: SubjectKind.rooms,
            ),
          ),
        ),
      );
      Future<void> frames([int n = 6]) async {
        for (var i = 0; i < n; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
      }

      await frames();
      final room = tester.state<RoomHomeState>(find.byType(RoomHome));
      room.setInputMode(InputMode.touch);
      room.goCategory(roomCategories.indexWhere((c) => c.id == 'place'));
      await frames();
      final c = room.ctl;
      Future<void> press(String label) async {
        final row = find.text(label);
        expect(row, findsOneWidget, reason: label);
        await tester.ensureVisible(row);
        await frames(2);
        await tester.tap(row);
        await frames();
      }

      final before = c.design.objects.length;
      c.hold('chair');
      await frames();
      expect(c.held, isNotNull);

      // Taps over the floor move it, until it stands where it fits.
      final stage = tester.getRect(find.byType(RoomStage));
      final seen = <(int, int)>{};
      Offset? free;
      for (final (dx, dy) in const [
        (0.5, 0.5),
        (0.4, 0.55),
        (0.6, 0.55),
        (0.5, 0.62),
        (0.45, 0.45),
        (0.55, 0.4),
      ]) {
        final at = stage.topLeft + Offset(stage.width * dx, stage.height * dy);
        await tester.tapAt(at);
        await frames(2);
        seen.add((c.cursorX, c.cursorZ));
        if (c.check!.fits) free = at;
      }
      expect(seen.length, greaterThan(2), reason: 'taps move it');
      expect(free, isNotNull);
      await tester.tapAt(free!);
      await frames();
      final turn = c.held!.turn;
      await press('Turn');
      expect(c.held!.turn, isNot(turn));
      await tester.tapAt(free);
      await frames();
      await press('Put down');
      expect(c.held, isNull);
      expect(c.design.objects.length, before + 1);

      // What stands there: copied, the copy put away, then picked up.
      await tester.tapAt(free);
      await frames();
      expect(c.under?.type, 'chair');
      await press('Copy');
      expect(c.held, isNotNull);
      await press('Put away');
      expect(c.held, isNull);
      expect(c.design.objects.length, before + 1);
      await press('Pick up');
      expect(c.held, isNotNull);
      expect(c.design.objects.length, before);
      expect(tester.takeException(), isNull);
    });
  }
}
