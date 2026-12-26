// The Monster Creator's Export 3D with a controller alone (EXPORTS.md, "A
// monster's pictures"): Start, down to it, A, and the .glb and every
// picture are in the exports folder. (Its own file: the page walks of
// test_pad/monster_pad_test.dart end while the same monster's texture is
// still being decoded, and engine3d's texture cache would hand that
// never-finished decode to the export.)
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:pad_input/pad_input.dart';

Future<MonsterHomeState> _pump(
  WidgetTester tester, {
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('monster_export_test');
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
          startSubject: SubjectKind.monsters,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<MonsterHomeState>(find.byType(MonsterHome));
}

void main() {
  for (final (screen, size) in const [
    ('TV', Size(1280, 800)),
    ('Retroid', Size(451, 393)),
  ]) {
    testWidgets('$screen: the pad exports a monster with its pictures', (
      tester,
    ) async {
      final out = Directory.systemTemp.createTempSync('monster_export');
      addTearDown(() => out.deleteSync(recursive: true));
      Exports.folderOverride = out;
      addTearDown(() => Exports.folderOverride = null);
      final mon = await _pump(tester, size: size);
      mon.setInputMode(InputMode.pad);
      Future<void> idle(int n) async {
        for (var i = 0; i < n; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pump(const Duration(milliseconds: 40));
        }
      }

      Future<void> press(PadButton b) async {
        mon.handlePad(b);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      }

      String focused() {
        String? t;
        void look(Element e) {
          if (t != null) return;
          if (e.widget is Text) t = (e.widget as Text).data;
          e.visitChildren(look);
        }

        FocusManager.instance.primaryFocus?.context?.visitChildElements(look);
        return t ?? '';
      }

      // Start, down to Export 3D, A.
      await press(PadButton.start);
      await idle(5);
      for (var i = 0; i < 20 && !focused().startsWith('Export 3D'); i++) {
        await press(PadButton.down);
      }
      expect(focused(), startsWith('Export 3D'));
      await press(PadButton.south);
      final name = Exports.fileName(mon.ctl.design.name, 'monster');
      final files = [
        '$name.glb',
        for (final p in monsterPictureList()) '$name${p['suffix']}',
      ];
      bool written() => files.every((f) => File('${out.path}/$f').existsSync());
      for (var i = 0; i < 1500 && !written(); i++) {
        await idle(1);
      }
      await idle(10);
      expect({
        for (final f in out.listSync()) f.uri.pathSegments.last,
      }, files.toSet());
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(minutes: 4)));
  }
}
