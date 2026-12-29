// The suite's own tools (Game UI, Sound effects, Fonts, Game pack) are in
// every creator's Start menu and open from every one of them, with a
// controller: a row that is shown does something, whichever creator is
// on screen. B comes back to the creator.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/fonts/fonts_page.dart';
import 'package:character_creator/src/game_pack/game_pack_page.dart';
import 'package:character_creator/src/game_ui_page.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/sounds/sounds_page.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart' show FaceSets;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  for (final subject in SubjectKind.values) {
    testWidgets('${subject.name}: the suite\'s tools open', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('suite_tools_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final services = (await tester.runAsync(
        () => ShellServices.create(appConfig, root: dir),
      ))!;
      services.settings.set(faceSetsSetting, 'small');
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
              rideLibrary: RideLibrary(services.storage)..loaded = true,
              roomLibrary: RoomLibrary(services.storage)..loaded = true,
              startSubject: subject,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      Future<void> idle([int n = 5]) async {
        for (var i = 0; i < n; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 40));
        }
      }

      // (The creator on screen: the last made takes the pad.)
      final home = tester.allStates.whereType<CreatorInput>().last;
      home.setInputMode(InputMode.pad);

      Future<void> press(PadButton b) async {
        // (As the app does: a page that has taken the pad gets it.)
        if (padScopes.isNotEmpty) {
          padScopes.last(b);
        } else {
          home.handlePad(b);
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      }

      String? focusedText() {
        final c = FocusManager.instance.primaryFocus?.context;
        if (c == null) return null;
        String? t;
        void look(Element e) {
          if (t != null) return;
          if (e.widget is Text) t = (e.widget as Text).data;
          e.visitChildren(look);
        }

        (c as Element).visitChildren(look);
        return t;
      }

      for (final (row, page) in [
        ('Game UI', GameUiPage),
        ('Sound effects', SoundsPage),
        ('Fonts', FontsPage),
        ('Game pack', GamePackPage),
      ]) {
        await press(PadButton.start);
        await idle(3);
        expect(find.text('MENU'), findsOneWidget, reason: row);
        for (var i = 0; i < 40 && focusedText() != row; i++) {
          await press(PadButton.down);
        }
        expect(focusedText(), row, reason: '${subject.name}: $row is shown');
        await press(PadButton.south);
        await idle(6);
        expect(tester.takeException(), isNull);
        expect(
          find.byType(page),
          findsOneWidget,
          reason: '${subject.name}: $row opens',
        );
        // (The Save menu's choice of faces goes with it.)
        if (page == GamePackPage) {
          expect(
            tester.widget<GamePackPage>(find.byType(GamePackPage)).faceSets,
            FaceSets.small.toJson(),
          );
        }
        // B: back in the creator.
        await press(PadButton.east);
        // (Its page slides away: longer than a dialog takes.)
        await idle(14);
        expect(find.byType(page), findsNothing, reason: '$row closes with B');
        expect(find.text('MENU'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
