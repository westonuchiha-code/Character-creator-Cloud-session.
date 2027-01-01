// Saves are deleted where they are loaded, in every creator (the manual's
// "My saves: load or delete"): by a finger or the mouse with the bin
// under its picture, by a controller with X; it asks first.
import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/saved_library.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';

import '../../test/name_answer.dart';

void main() {
  for (final (kind, type) in const [
    (SubjectKind.items, ItemHome),
    (SubjectKind.vehicles, VehicleHome),
    (SubjectKind.cars, CarHome),
    (SubjectKind.monsters, MonsterHome),
    (SubjectKind.rides, RideHome),
    (SubjectKind.weapons, WeaponHome),
  ]) {
    testWidgets('${kind.name}: a save is deleted from the Load screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('creator_delete');
      addTearDown(() => dir.deleteSync(recursive: true));
      final services = (await tester.runAsync(
        () => ShellServices.create(appConfig, root: dir),
      ))!;
      final factory = ModelFactory(inline: true);
      final chars = CharacterLibrary(services.storage);
      await tester.runAsync(chars.load);
      await tester.pumpWidget(
        ShellApp(
          services: services,
          home: (_) => CreatorApp(
            factory: factory,
            thumbs: ThumbCache(factory, enabled: false),
            home: CreatorHome(
              sfx: Sfx(enabled: false),
              library: chars,
              startSubject: kind,
            ),
          ),
        ),
      );
      await answerName(tester, '', ask: false);
      final v = tester.state(find.byType(type)) as dynamic;
      final lib = v.s.library as SavedLibrary<Object>;
      await tester.runAsync(() async {
        for (final name in ['Kept', 'Second', 'First']) {
          v.ctl.rename(name);
          await lib.save(v.ctl.design as Object);
        }
      });
      final own = find.textContaining(RegExp(r'^MY \w+ \d$'));
      Future<void> pump([int ms = 300]) async {
        await tester.pump();
        await tester.pump(Duration(milliseconds: ms));
      }

      // The mouse: the bin, "Keep it", the bin again, "Delete".
      unawaited(v.openLoad() as Future<void>);
      await pump();
      await tester.tap(own);
      await pump();
      expect(find.text('Delete'), findsNWidgets(3));
      await tester.tap(find.text('Delete').first);
      await pump();
      expect(find.text('DELETE "First"?'), findsOneWidget);
      await tester.tap(find.text('Keep it'));
      await pump();
      expect(lib.items, hasLength(3));
      await tester.tap(find.text('Delete').first);
      await pump();
      await tester.tap(find.text('Delete').last);
      await settleSave(tester, () => lib.items.length == 2);
      expect([for (final d in lib.items) lib.nameOf(d)], ['Second', 'Kept']);
      expect(tester.widget<Text>(own).data, endsWith(' 2'));
      expect(find.text('First'), findsNothing);
      Navigator.of(tester.element(own)).pop();
      await pump();

      // A controller: X on the first one, down to "Delete", A.
      v.setInputMode(InputMode.pad);
      unawaited(v.openLoad() as Future<void>);
      await pump();
      for (var i = 0; i < 6 && find.text('Second').evaluate().isEmpty; i++) {
        padScopes.last(PadButton.r1);
        await pump();
      }
      padScopes.last(PadButton.west);
      await pump();
      debugPrint('ZZ ${FocusManager.instance.primaryFocus} scopes ${padScopes.length} texts ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList().reversed.take(16)}');      expect(find.textContaining('DELETE "'), findsOneWidget);
      padScopes.last(PadButton.down);
      await pump();
      padScopes.last(PadButton.south);
      await settleSave(tester, () => lib.items.length == 1);
      expect(lib.items, hasLength(1));
      // (It stays deleted: the file has one.)
      final again = await tester.runAsync(
        () => services.storage.readJson(lib.file),
      );
      expect(((again! as Map)[lib.listKey] as List), hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }
}
