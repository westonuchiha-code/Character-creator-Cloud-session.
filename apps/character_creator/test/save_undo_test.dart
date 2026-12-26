import 'dart:async';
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
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'name_answer.dart';

/// Loading a saved thing can be undone: what comes back is still the
/// save it was, so saving it never writes over the one that was loaded.
void main() {
  Future<CreatorHomeState> pump(WidgetTester tester, SubjectKind k) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('creator_save_undo');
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
            startSubject: k,
          ),
        ),
      ),
    );
    await answerName(tester, '', ask: false);
    return tester.state<CreatorHomeState>(find.byType(CreatorHome));
  }

  for (final (kind, type) in const [
    (SubjectKind.items, ItemHome),
    (SubjectKind.vehicles, VehicleHome),
    (SubjectKind.cars, CarHome),
    (SubjectKind.monsters, MonsterHome),
    (SubjectKind.rides, RideHome),
    (SubjectKind.weapons, WeaponHome),
  ]) {
    testWidgets('${kind.name}: undo after a load, then save', (tester) async {
      await pump(tester, kind);
      final v = tester.state(find.byType(type)) as dynamic;
      final lib = v.s.library as SavedLibrary<Object>;
      // Mine is saved, then another save is loaded over it.
      final start = v.ctl.design as Object;
      await tester.runAsync(() async {
        await lib.save(start, id: 'other');
      });
      v.ctl.rename('Mine');
      unawaited(v.save() as Future<void>);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await answerName(tester, 'Mine');
      await settleSave(tester, () => lib.items.length == 2);
      expect(lib.items.length, 2);
      final mine = v.s.savedId as String?;
      expect(mine, isNotNull);
      final other = lib.items.firstWhere((d) => lib.idOf(d) == 'other');
      final otherWas = lib.encode(other).toString();

      final load = kind == SubjectKind.weapons || kind == SubjectKind.rides
          ? v.openLoad() as Future<void>
          : v.openLoad(mine: true) as Future<void>;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      if (find.textContaining(RegExp(r'^MY \w+ \d')).evaluate().isNotEmpty) {
        await tester.tap(find.textContaining(RegExp(r'^MY \w+ \d')));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.tap(find.text(lib.nameOf(other)).last);
      await tester.pump(const Duration(milliseconds: 300));
      await load;
      expect(v.s.savedId, 'other');

      // Back to mine: it is mine's save again, and forward the other's.
      v.ctl.undo();
      expect(lib.nameOf(v.ctl.design as Object), 'Mine');
      expect(v.s.savedId, mine);
      v.ctl.redo();
      expect(v.s.savedId, 'other');
      v.ctl.undo();
      unawaited(v.save() as Future<void>);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await answerName(tester, 'Mine');
      await settleSave(tester, () => lib.idOf(lib.items.first) == mine);
      expect(lib.items.length, 2);
      expect(
        lib
            .encode(lib.items.firstWhere((d) => lib.idOf(d) == 'other'))
            .toString(),
        otherWas,
        reason: 'the save that was loaded and left is untouched',
      );
    });

    testWidgets('${kind.name}: undo after Randomise everything', (
      tester,
    ) async {
      await pump(tester, kind);
      final v = tester.state(find.byType(type)) as dynamic;
      v.s.savedId = 'mine';
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pump(const Duration(milliseconds: 50));
      expect(v.s.savedId, isNull, reason: 'a new one');
      v.ctl.undo();
      expect(v.s.savedId, 'mine');
    });
  }

  testWidgets('characters: undo after picking another, then save', (
    tester,
  ) async {
    final home = await pump(tester, SubjectKind.character);
    final lib = home.tabCtx.library!;
    final kit = CharacterDesign.random(5).copyWith(name: 'Kit');
    await tester.runAsync(() => lib.save(kit, id: 'kit'));
    home.ctl.load(junoDesign.copyWith(name: 'Mine'));
    home.savedId = 'mine';
    // (As the Start page's My characters row picks one.)
    home.ctl.set(lib.items.single);
    home.tabCtx.onLoaded!(lib.items.single);
    expect(home.savedId, 'kit');
    home.ctl.undo();
    expect(home.savedId, 'mine');
    unawaited(home.save());
    await settleSave(tester, () => lib.items.length == 2);
    expect(lib.items.map(lib.idOf), ['mine', 'kit']);
    expect(lib.items.last.toJson(), kit.toJson());
  });
}
