import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/saved_library.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart' show CharacterDesign, junoDesign;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;

import 'name_answer.dart';

/// "Load from Asset Locker" lists what that kind of creator saved there,
/// and nothing it can't load; a broken one says so.
void main() {
  for (final (kind, type) in const [
    (SubjectKind.items, ItemHome),
    (SubjectKind.vehicles, VehicleHome),
    (SubjectKind.cars, CarHome),
    (SubjectKind.monsters, MonsterHome),
  ]) {
    testWidgets('${kind.name}: load from the Asset Locker', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('creator_locker');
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
              startSubject: kind,
            ),
          ),
        ),
      );
      await answerName(tester, '', ask: false);
      final dynamic v = tester.state(find.byType(type));
      final lib = v.s.library as SavedLibrary<Object>;
      final design = lib.encode(v.ctl.design as Object);
      Future<void> put(String name, Map<String, Object?> json) =>
          services.locker.save(
            type: AssetType.preset,
            name: name,
            bytes: utf8.encode(jsonEncode(json)),
            extension: 'json',
            tags: const ['character creator'],
            extra: {'kind': json['kind']},
          );
      await tester.runAsync(() async {
        await put('Juno', junoDesign.toJson());
        await put('Mine', {...design, 'name': 'Mine'});
        await put('Broken', {'kind': design['kind'], 'name': 7, 'type': 7});
      });
      expect(junoDesign.toJson()['kind'], CharacterDesign.kind);

      Future<void> pick(String name) async {
        final load = v.loadFromLocker() as Future<void>;
        for (var i = 0; i < 40 && find.text(name).evaluate().isEmpty; i++) {
          await answerName(tester, '', ask: false);
        }
        expect(find.text(name), findsOneWidget);
        expect(find.text('Juno'), findsNothing, reason: 'it is no $kind');
        await tester.tap(find.text(name));
        await answerName(tester, '', ask: false);
        await load;
        await tester.pump();
      }

      await pick('Mine');
      expect(lib.nameOf(v.ctl.design as Object), 'Mine');
      await pick('Broken');
      expect(lib.nameOf(v.ctl.design as Object), 'Mine');
      expect(find.textContaining('"Broken" is not a'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
