// The Sound effects page with a controller alone, on a TV and on the
// Retroid: opened from the Start menu, LB/RB reach every group, the d-pad
// every sound (in sight in the list), left/right every take, Y the knobs,
// Select finds with the on-screen keyboard, X exports what is picked in
// its menu, and B gets back out of each, to the creator in the end.
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/sounds/sound_export.dart';
import 'package:character_creator/src/sounds/sound_player.dart';
import 'package:character_creator/src/sounds/sounds_page.dart';
import 'package:character_creator/src/text_entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:sfx_kit/sfx_kit.dart' as kit;

class _Heard extends SoundPlayer {
  int played = 0;
  @override
  Future<void> play(Uint8List wav, {bool loop = false}) async => played++;
  @override
  void stop() {}
}

void main() {
  for (final (screen, size) in [
    ('TV', const Size(1280, 720)),
    ('Retroid', const Size(451, 393)),
  ]) {
    testWidgets('$screen: Sound effects opens from the menu, B closes it', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('sounds_pad');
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
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));
      Future<void> press(PadButton b) async {
        home.handlePad(b);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      }

      String? focused() {
        String? t;
        void look(Element e) {
          if (t == null && e.widget is Text) t = (e.widget as Text).data;
          e.visitChildren(look);
        }

        final c = FocusManager.instance.primaryFocus?.context;
        if (c != null) (c as Element).visitChildren(look);
        return t;
      }

      await press(PadButton.start);
      await tester.pump(const Duration(milliseconds: 400));
      for (var i = 0; i < 40 && focused() != 'Sound effects'; i++) {
        await press(PadButton.down);
      }
      expect(focused(), 'Sound effects');
      await press(PadButton.south);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SoundsPage), findsOneWidget);
      await press(PadButton.down);
      expect(tester.state<SoundsPageState>(find.byType(SoundsPage)).at, 1);
      await press(PadButton.east);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SoundsPage), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$screen: the pad drives the Sound effects page', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('sounds_pad');
      addTearDown(() => dir.deleteSync(recursive: true));
      final services = (await tester.runAsync(
        () => ShellServices.create(appConfig, root: dir),
      ))!;
      final heard = _Heard();
      await tester.pumpWidget(
        ShellApp(
          services: services,
          home: (_) => SoundsPage(
            pad: PadKind.xbox,
            player: heard,
            place: () async =>
                (fs: IoLockerFs(dir), parent: '', shown: 'the test'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final page = tester.state<SoundsPageState>(find.byType(SoundsPage));
      Future<void> press(PadButton b, [int ms = 16]) async {
        padScopes.last(b);
        await tester.pump();
        for (var t = 0; t < ms; t += 50) {
          await tester.pump(Duration(milliseconds: ms < 50 ? ms : 50));
        }
      }

      Future<void> until(bool Function() done) async {
        for (var i = 0; i < 1500 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(done(), isTrue);
      }

      // Every group, every sound of it, in sight.
      final seen = <String>{};
      for (var g = 0; g < soundGroupNames.length; g++) {
        expect(page.tab, g);
        for (var i = 0; i < page.shown.length; i++) {
          expect(page.at, i);
          seen.add(page.selected!.name);
          expect(
            find.byKey(ValueKey('sound ${page.selected!.name}')).hitTestable(),
            findsOneWidget,
          );
          await press(PadButton.down);
        }
        expect(page.at, page.shown.length - 1, reason: 'down stops at the end');
        await press(PadButton.r1);
      }
      expect(seen, {for (final s in kit.allSfx) s.name});
      expect(page.tab, 0, reason: 'RB goes round');
      await press(PadButton.l1);
      expect(page.tab, soundGroupNames.length - 1, reason: 'and LB');
      await press(PadButton.r1);

      // A plays; right: every take, round again.
      await press(PadButton.south);
      await until(() => heard.played == 1);
      final takes = page.selected!.variations;
      expect(takes, greaterThan(1));
      for (var t = 1; t <= takes; t++) {
        await press(PadButton.right);
        expect(page.take, t % takes);
      }

      // Y: the knobs, each turned; B: the list again.
      await press(PadButton.north);
      for (var k = 0; k < 3; k++) {
        expect(page.knobAt, k);
        await press(PadButton.right);
        expect(page.turned[k], 1.1);
        await press(PadButton.left);
        await press(PadButton.left);
        expect(page.turned[k], 0.9);
        await press(PadButton.down);
      }
      await press(PadButton.east);
      expect(page.knobAt, isNull);
      expect(find.byType(SoundsPage), findsOneWidget);

      // X: the export menu; B closes it; A on the first exports it.
      await press(PadButton.west, 400);
      expect(find.byKey(const ValueKey('soundExport0')), findsOneWidget);
      await press(PadButton.east, 400);
      expect(find.byKey(const ValueKey('soundExport0')), findsNothing);
      await press(PadButton.west, 400);
      await press(PadButton.south, 400);
      await until(() => !SoundExports.instance.busy);
      expect(SoundExports.instance.message, startsWith('Saved Move (3 files)'));
      expect(
        File(
          '${dir.path}/$soundsFolder/ui/'
          'ui_move_p90_s90_l90_03.wav',
        ).existsSync(),
        isTrue,
      );

      // Select: the on-screen keyboard; Start is done.
      await press(PadButton.select, 400);
      final keys = tester.state<PadKeyboardState>(find.byType(PadKeyboard));
      'coin'.split('').forEach(keys.type);
      await press(PadButton.start, 400);
      expect(page.query.toLowerCase(), 'coin');
      expect(page.shown.length, greaterThan(3));
      await press(PadButton.down);
      expect(page.at, 1);
      page.stop();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }
}
