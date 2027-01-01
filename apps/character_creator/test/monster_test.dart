import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/chrome.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:pad_input/pad_input.dart';

Future<CreatorHomeState> _pump(
  WidgetTester tester, {
  int cat = 0,
  int page = 0,
  SubjectKind subject = SubjectKind.monsters,
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_monster_test');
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
          startCategory: cat,
          startSub: page,
          startSubject: subject,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<CreatorHomeState>(find.byType(CreatorHome));
}

int _cat(String id) => monsterCategories.indexWhere((c) => c.id == id);

void main() {
  test('every slot, size and colour of the spider is on a page', () {
    final src = File('lib/src/monsters/monster_tabs.dart').readAsStringSync();
    for (final s in spiderType.slots) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final s in spiderType.sliders) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'size ${s.id}');
    }
    // (The colours page lists every channel of the type.)
    expect(src.contains('c.type.channels'), isTrue);
    final areas = {for (final c in monsterCategories) ...c.areas};
    for (final a in spiderType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
  });

  test('undo, redo, drags as one step, refuses what cannot be built', () {
    final c = MonsterController();
    final start = c.design;
    for (var i = 0; i < 5; i++) {
      c.set(
        c.design.copyWith(
          colors: {...c.design.colors, 'carapace': 0xFF000100 + i},
        ),
        group: 'colour carapace',
      );
    }
    c.undo();
    expect(sameMonster(c.design, start), isTrue);
    c.redo();
    expect(c.design.colors['carapace'], 0xFF000104);
    // (Feelers in front need more than four legs: repaired away.)
    final legs = spiderType.slot('legCount')!;
    final front = spiderType.slot('frontLegs')!;
    c.set(front.setIn(c.design, 'feelers'));
    expect(c.set(legs.setIn(c.design, '4')), isTrue);
    expect(MonsterKit.validate(c.design), isEmpty);
    expect(front.whyNot(c.design, 'feelers'), isNotNull);
    for (var i = 0; i < 20; i++) {
      c.randomise(i.isEven ? null : const ['legs', 'colours']);
      expect(MonsterKit.validate(c.design), isEmpty);
    }
    expect(c.canUndo, isTrue);
  });

  test('every page opens on a shot the monster has', () {
    final m = buildMonsterModel(spiderType.start, FacetLook.ps1);
    final shots = monsterShots(m);
    for (final c in monsterCategories) {
      for (final p in c.pages) {
        expect(shots.containsKey(p.view), isTrue, reason: p.label);
      }
    }
  });

  test('a saved monster reads back; a .glb comes from the job', () {
    final d = spiderType.presets[3];
    expect(sameMonster(monsterFromBytes(monsterBytes(d))!, d), isTrue);
    expect(monsterFromBytes([1, 2, 3]), isNull);
    final glb = monsterGlbJob((d.toJson(), FacetLook.ps1.index));
    expect(MonsterDesign.fromJson(monsterGlbDesign(glb)), MonsterKit.repair(d));
  });

  testWidgets('the Start menu opens the Monster Creator; every page shows', (
    tester,
  ) async {
    final home = await _pump(tester, subject: SubjectKind.character);
    home.setSubject(SubjectKind.monsters);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(MonsterHome), findsOneWidget);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    expect(mon.category.id, 'body');
    for (final (ci, c) in monsterCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    home.setSubject(SubjectKind.character);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(MonsterHome), findsNothing);
  });

  testWidgets('the pad changes parts and moves; X randomises one category', (
    tester,
  ) async {
    await _pump(tester, cat: _cat('legs'));
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    mon.setInputMode(InputMode.pad);
    final legs = spiderType.slot('legCount')!;
    final was = legs.valueIn(mon.ctl.design);
    final rows = mon.panelNav.rows();
    expect(rowKey(rows[mon.panelNav.cursorIn(rows)]), 'part:legCount');
    mon.handlePad(PadButton.right);
    await tester.pump(const Duration(milliseconds: 50));
    expect(legs.valueIn(mon.ctl.design), isNot(was));
    final eyes = mon.ctl.design.parts['eyes'];
    final carapace = mon.ctl.design.colors['carapace'];
    for (var i = 0; i < 5; i++) {
      mon.handlePad(PadButton.west);
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(mon.ctl.design.parts['eyes'], eyes);
    expect(mon.ctl.design.colors['carapace'], carapace);
    // (On Moves, the row plays another move.)
    mon.goCategory(_cat('moves'));
    await tester.pump(const Duration(milliseconds: 30));
    final move = mon.widget.session.move;
    mon.handlePad(PadButton.right);
    await tester.pump(const Duration(milliseconds: 30));
    expect(mon.widget.session.move, isNot(move));
    expect(tester.takeException(), isNull);
  });

  test('every slot, size and colour of the bat is on a page; shots', () {
    final src = File('lib/src/monsters/monster_tabs.dart').readAsStringSync();
    for (final s in batType.slots) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final s in batType.sliders) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'size ${s.id}');
    }
    final areas = {for (final c in batCategories) ...c.areas};
    for (final a in batType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    final shots = monsterShots(buildMonsterModel(batType.start, FacetLook.ps1));
    for (final c in batCategories) {
      for (final p in c.pages) {
        expect(shots.containsKey(p.view), isTrue, reason: p.label);
      }
    }
    expect(monsterCategoriesOf(batType), same(batCategories));
    expect(monsterCategoriesOf(spiderType), same(monsterCategories));
  });

  testWidgets('the Monster row makes a bat: its pages, moves and undo', (
    tester,
  ) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final rows = mon.panelNav.rows();
    expect(rowKey(rows.first), 'kind');
    final kind = rows.first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == 'Bat').pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'bat');
    expect(mon.widget.session.move, batType.showMove);
    for (final (ci, c) in batCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    // Every move plays; X on Moves plays another.
    mon.goCategory(batCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in batType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising a bat keeps it a bat; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'bat');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(mon.category.id, 'body');
    expect(tester.takeException(), isNull);
  });

  test('every slot, size and colour of the rat is on a page; shots', () {
    final src = File('lib/src/monsters/monster_tabs.dart').readAsStringSync();
    for (final s in ratType.slots) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final s in ratType.sliders) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'size ${s.id}');
    }
    final areas = {for (final c in ratCategories) ...c.areas};
    for (final a in ratType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    final shots = monsterShots(buildMonsterModel(ratType.start, FacetLook.ps1));
    for (final c in ratCategories) {
      for (final p in c.pages) {
        expect(shots.containsKey(p.view), isTrue, reason: p.label);
      }
    }
    expect(monsterCategoriesOf(ratType), same(ratCategories));
  });

  testWidgets('the Monster row makes a rat: its pages, moves and undo', (
    tester,
  ) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final rows = mon.panelNav.rows();
    expect(rowKey(rows.first), 'kind');
    final kind = rows.first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == 'Rat').pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'rat');
    expect(mon.widget.session.move, ratType.showMove);
    for (final (ci, c) in ratCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    // Every move plays; X on Moves plays another.
    mon.goCategory(ratCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in ratType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising a rat keeps it a rat; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'rat');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(mon.category.id, 'body');
    expect(tester.takeException(), isNull);
  });

  test('every slot, size and colour of the dog is on a page; shots', () {
    final src = File('lib/src/monsters/monster_tabs.dart').readAsStringSync();
    for (final s in dogType.slots) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final s in dogType.sliders) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'size ${s.id}');
    }
    final areas = {for (final c in dogCategories) ...c.areas};
    for (final a in dogType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    final shots = monsterShots(buildMonsterModel(dogType.start, FacetLook.ps1));
    for (final c in dogCategories) {
      for (final p in c.pages) {
        expect(shots.containsKey(p.view), isTrue, reason: p.label);
      }
    }
    expect(monsterCategoriesOf(dogType), same(dogCategories));
  });

  testWidgets('the Monster row makes a dog: its pages, moves and undo', (
    tester,
  ) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final rows = mon.panelNav.rows();
    expect(rowKey(rows.first), 'kind');
    final kind = rows.first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == 'Dog').pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'dog');
    expect(mon.widget.session.move, dogType.showMove);
    for (final (ci, c) in dogCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    // Every move plays; X on Moves plays another.
    mon.goCategory(dogCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in dogType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising a dog keeps it a dog; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'dog');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(mon.category.id, 'body');
    expect(tester.takeException(), isNull);
  });

  test('every slot, size and colour of the cat is on a page; shots', () {
    final src = File('lib/src/monsters/monster_tabs.dart').readAsStringSync();
    for (final s in catType.slots) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final s in catType.sliders) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'size ${s.id}');
    }
    final areas = {for (final c in catCategories) ...c.areas};
    for (final a in catType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    final shots = monsterShots(buildMonsterModel(catType.start, FacetLook.ps1));
    for (final c in catCategories) {
      for (final p in c.pages) {
        expect(shots.containsKey(p.view), isTrue, reason: p.label);
      }
    }
    expect(monsterCategoriesOf(catType), same(catCategories));
  });

  testWidgets('the Monster row makes a cat: its pages, moves and undo', (
    tester,
  ) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final rows = mon.panelNav.rows();
    expect(rowKey(rows.first), 'kind');
    final kind = rows.first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == 'Cat').pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'cat');
    expect(mon.widget.session.move, catType.showMove);
    for (final (ci, c) in catCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    // Every move plays; X on Moves plays another.
    mon.goCategory(catCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in catType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising a cat keeps it a cat; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'cat');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(mon.category.id, 'body');
    expect(tester.takeException(), isNull);
  });

  testWidgets('every kind: its caption says its size, or nothing', (
    tester,
  ) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    for (final t in MonsterKit.types.values) {
      mon.ctl.load(MonsterKit.repair(t.start));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining(t.label), findsWidgets, reason: t.id);
      expect(find.textContaining('null'), findsNothing, reason: t.id);
      if (t.id != 'bat') {
        expect(find.textContaining('m wings'), findsNothing, reason: t.id);
      }
    }
  });

  testWidgets('a long category name is not cut off on a small screen', (
    tester,
  ) async {
    for (final label in ['Head', 'Legs & tail', 'Body and markings']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: SizedBox(
              width: 390,
              height: 60,
              child: CategoryStrip(
                tabs: [(Icons.pets, label), (Icons.face, 'Face')],
                selected: 0,
                big: false,
                onPick: (_) {},
              ),
            ),
          ),
        ),
      );
      final name = tester.getRect(find.text(label.toUpperCase()));
      final button = tester.getRect(
        find.ancestor(
          of: find.text(label.toUpperCase()),
          matching: find.byType(BevelPanel),
        ),
      );
      expect(name.right, lessThanOrEqualTo(button.right), reason: label);
      expect(name.left, greaterThan(button.left), reason: label);
    }
  });

  test('every kind: no camera stands further off than the stage draws', () {
    for (final t in MonsterKit.types.values) {
      final m = buildMonsterModel(MonsterKit.repair(t.start));
      final (lo, hi) = m.bounds;
      for (final MapEntry(key: name, value: shot) in monsterShots(m).entries) {
        // (Zoomed right out, on a tall narrow screen.)
        final eye = shot.camera(room: 4).position;
        expect(
          (eye - shot.target).length + (hi - lo).length,
          lessThan(monsterDrawDistance),
          reason: '${t.id}: $name',
        );
      }
    }
  });

  testWidgets(
    'the Monster row makes the junkyard bird (a boss): its pages, moves and undo',
    (tester) async {
      await _pump(tester);
      final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
      final rows = mon.panelNav.rows();
      expect(rowKey(rows.first), 'kind');
      final kind = rows.first as ChoiceRow;
      kind.choices.firstWhere((c) => c.label == junkBirdType.label).pick();
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'junkBird');
      expect(mon.widget.session.move, junkBirdType.showMove);
      for (final (ci, c) in junkBirdCategories.indexed) {
        for (var pi = 0; pi < c.pages.length; pi++) {
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump(const Duration(milliseconds: 30));
          expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
          expect(mon.cam.shot, c.pages[pi].view);
          expect(tester.takeException(), isNull);
        }
      }
      // Every move plays; X on Moves plays another.
      mon.goCategory(junkBirdCategories.indexWhere((c) => c.id == 'moves'));
      await tester.pump(const Duration(milliseconds: 30));
      for (final m in junkBirdType.moves) {
        mon.setMove(m.id);
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.takeException(), isNull, reason: m.id);
      }
      // Randomising the bird keeps it the bird; undo brings the spider back.
      mon.goCategory(0);
      for (var i = 0; i < 5; i++) {
        mon.shuffleHere();
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.ctl.design.type, 'junkBird');
        expect(MonsterKit.validate(mon.ctl.design), isEmpty);
      }
      while (mon.ctl.canUndo) {
        mon.ctl.undo();
      }
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'spider');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the Monster row makes the junkyard snake (a boss): its pages, moves and undo',
    (tester) async {
      await _pump(tester);
      final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
      final rows = mon.panelNav.rows();
      expect(rowKey(rows.first), 'kind');
      final kind = rows.first as ChoiceRow;
      kind.choices.firstWhere((c) => c.label == junkSnakeType.label).pick();
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'junkSnake');
      expect(mon.widget.session.move, junkSnakeType.showMove);
      for (final (ci, c) in junkSnakeCategories.indexed) {
        for (var pi = 0; pi < c.pages.length; pi++) {
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump(const Duration(milliseconds: 30));
          expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
          expect(mon.cam.shot, c.pages[pi].view);
          expect(tester.takeException(), isNull);
        }
      }
      // Every move plays; X on Moves plays another.
      mon.goCategory(junkSnakeCategories.indexWhere((c) => c.id == 'moves'));
      await tester.pump(const Duration(milliseconds: 30));
      for (final m in junkSnakeType.moves) {
        mon.setMove(m.id);
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.takeException(), isNull, reason: m.id);
      }
      // Randomising the snake keeps it the snake; undo brings the spider back.
      mon.goCategory(0);
      for (var i = 0; i < 5; i++) {
        mon.shuffleHere();
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.ctl.design.type, 'junkSnake');
        expect(MonsterKit.validate(mon.ctl.design), isEmpty);
      }
      while (mon.ctl.canUndo) {
        mon.ctl.undo();
      }
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'spider');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the Monster row makes the junkyard ape (a boss): its pages, moves and undo',
    (tester) async {
      await _pump(tester);
      final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
      final rows = mon.panelNav.rows();
      expect(rowKey(rows.first), 'kind');
      final kind = rows.first as ChoiceRow;
      kind.choices.firstWhere((c) => c.label == junkApeType.label).pick();
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'junkApe');
      expect(mon.widget.session.move, junkApeType.showMove);
      for (final (ci, c) in junkApeCategories.indexed) {
        for (var pi = 0; pi < c.pages.length; pi++) {
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump(const Duration(milliseconds: 30));
          expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
          expect(mon.cam.shot, c.pages[pi].view);
          expect(tester.takeException(), isNull);
        }
      }
      // Every move plays; X on Moves plays another.
      mon.goCategory(junkApeCategories.indexWhere((c) => c.id == 'moves'));
      await tester.pump(const Duration(milliseconds: 30));
      for (final m in junkApeType.moves) {
        mon.setMove(m.id);
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.takeException(), isNull, reason: m.id);
      }
      // Randomising the ape keeps it the ape; undo brings the spider back.
      mon.goCategory(0);
      for (var i = 0; i < 5; i++) {
        mon.shuffleHere();
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.ctl.design.type, 'junkApe');
        expect(MonsterKit.validate(mon.ctl.design), isEmpty);
      }
      while (mon.ctl.canUndo) {
        mon.ctl.undo();
      }
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'spider');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the Monster row makes the junkyard dog: its pages, moves and undo',
    (tester) async {
      await _pump(tester);
      final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
      final rows = mon.panelNav.rows();
      expect(rowKey(rows.first), 'kind');
      final kind = rows.first as ChoiceRow;
      kind.choices.firstWhere((c) => c.label == junkDogType.label).pick();
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'junkDog');
      expect(mon.widget.session.move, junkDogType.showMove);
      for (final (ci, c) in junkDogCategories.indexed) {
        for (var pi = 0; pi < c.pages.length; pi++) {
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump(const Duration(milliseconds: 30));
          expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
          expect(mon.cam.shot, c.pages[pi].view);
          expect(tester.takeException(), isNull);
        }
      }
      // Every move plays; X on Moves plays another.
      mon.goCategory(junkDogCategories.indexWhere((c) => c.id == 'moves'));
      await tester.pump(const Duration(milliseconds: 30));
      for (final m in junkDogType.moves) {
        mon.setMove(m.id);
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.takeException(), isNull, reason: m.id);
      }
      // Randomising the dog keeps it the dog; undo brings the spider back.
      mon.goCategory(0);
      for (var i = 0; i < 5; i++) {
        mon.shuffleHere();
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.ctl.design.type, 'junkDog');
        expect(MonsterKit.validate(mon.ctl.design), isEmpty);
      }
      while (mon.ctl.canUndo) {
        mon.ctl.undo();
      }
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'spider');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the Monster row makes the junkyard cat: its pages, moves and undo',
    (tester) async {
      await _pump(tester);
      final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
      final rows = mon.panelNav.rows();
      expect(rowKey(rows.first), 'kind');
      final kind = rows.first as ChoiceRow;
      kind.choices.firstWhere((c) => c.label == junkCatType.label).pick();
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'junkCat');
      expect(mon.widget.session.move, junkCatType.showMove);
      for (final (ci, c) in junkCatCategories.indexed) {
        for (var pi = 0; pi < c.pages.length; pi++) {
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump(const Duration(milliseconds: 30));
          expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
          expect(mon.cam.shot, c.pages[pi].view);
          expect(tester.takeException(), isNull);
        }
      }
      // Every move plays; X on Moves plays another.
      mon.goCategory(junkCatCategories.indexWhere((c) => c.id == 'moves'));
      await tester.pump(const Duration(milliseconds: 30));
      for (final m in junkCatType.moves) {
        mon.setMove(m.id);
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.takeException(), isNull, reason: m.id);
      }
      // Randomising the cat keeps it the cat; undo brings the spider back.
      mon.goCategory(0);
      for (var i = 0; i < 5; i++) {
        mon.shuffleHere();
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.ctl.design.type, 'junkCat');
        expect(MonsterKit.validate(mon.ctl.design), isEmpty);
      }
      while (mon.ctl.canUndo) {
        mon.ctl.undo();
      }
      await tester.pump(const Duration(milliseconds: 50));
      expect(mon.ctl.design.type, 'spider');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('every kind: its caption says its size, or nothing', (
    tester,
  ) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    for (final t in MonsterKit.types.values) {
      mon.ctl.load(MonsterKit.repair(t.start));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining(t.label), findsWidgets, reason: t.id);
      expect(find.textContaining('null'), findsNothing, reason: t.id);
      if (t.id != 'bat') {
        expect(find.textContaining('m wings'), findsNothing, reason: t.id);
      }
    }
  });

  test('every kind: no camera stands further off than the stage draws', () {
    for (final t in MonsterKit.types.values) {
      final m = buildMonsterModel(MonsterKit.repair(t.start));
      final (lo, hi) = m.bounds;
      for (final MapEntry(key: name, value: shot) in monsterShots(m).entries) {
        // (Zoomed right out, on a tall narrow screen.)
        final eye = shot.camera(room: 4).position;
        expect(
          (eye - shot.target).length + (hi - lo).length,
          lessThan(monsterDrawDistance),
          reason: '${t.id}: $name',
        );
      }
    }
  });

  test('every slot, size and colour of the slime is on a page; shots', () {
    final src = File('lib/src/monsters/monster_tabs.dart').readAsStringSync();
    for (final s in slimeType.slots) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final s in slimeType.sliders) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'size ${s.id}');
    }
    final areas = {for (final c in slimeCategories) ...c.areas};
    for (final a in slimeType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    final shots = monsterShots(
      buildMonsterModel(slimeType.start, FacetLook.ps1),
    );
    for (final c in slimeCategories) {
      for (final p in c.pages) {
        expect(shots.containsKey(p.view), isTrue, reason: p.label);
      }
    }
    expect(monsterCategoriesOf(slimeType), same(slimeCategories));
  });

  testWidgets('the Monster row makes a slime: its pages, moves and undo', (
    tester,
  ) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final rows = mon.panelNav.rows();
    expect(rowKey(rows.first), 'kind');
    final kind = rows.first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == 'Slime').pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'slime');
    expect(mon.widget.session.move, slimeType.showMove);
    for (final (ci, c) in slimeCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(mon.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    // Every move plays; X on Moves plays another.
    mon.goCategory(slimeCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in slimeType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising a slime keeps it a slime; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'slime');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(mon.category.id, 'body');
    expect(tester.takeException(), isNull);
  });

  test('the scorpion / crab: every area and page has its shot', () {
    final areas = {for (final c in scorpionCrabCategories) ...c.areas};
    for (final a in scorpionCrabType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    expect(monsterCategoriesOf(scorpionCrabType), same(scorpionCrabCategories));
    // On a scorpion, a crab and a hermit crab (no tail, no claws...).
    for (final d in [
      scorpionCrabType.start,
      for (final p in scorpionCrabType.presets)
        if (const [
          'Red Rock Crab',
          'Hermit Crab',
          'Tailless Whip',
        ].contains(p.name))
          p,
    ]) {
      final shots = monsterShots(
        buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1),
      );
      for (final a in scorpionCrabType.areas) {
        expect(shots.containsKey(a.shot), isTrue, reason: 'area ${a.id}');
      }
      for (final c in scorpionCrabCategories) {
        for (final p in c.pages) {
          expect(shots.containsKey(p.view), isTrue, reason: p.label);
        }
      }
      for (final s in shots.values) {
        expect(s.span.isFinite && s.span > 0, isTrue, reason: d.name);
        expect(s.target.x.isFinite && s.target.y.isFinite, isTrue);
      }
    }
  });

  testWidgets('the Monster row makes a scorpion / crab: every slot and size '
      'on a page, its moves and undo', (tester) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final kind = mon.panelNav.rows().first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == scorpionCrabType.label).pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'scorpionCrab');
    // (One with an element: its colours and size are offered only there.)
    final d = mon.ctl.design;
    mon.ctl.set(d.copyWith(parts: {...d.parts, 'elementParts': 'waterAll'}));
    final keys = <String>{};
    for (final (ci, c) in scorpionCrabCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        final rows = mon.panelNav.rows();
        expect(rows, isNotEmpty, reason: c.pages[pi].label);
        keys.addAll([for (final r in rows) rowKey(r)]);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    for (final s in scorpionCrabType.slots) {
      expect(keys, contains('part:${s.id}'), reason: 'slot ${s.id}');
    }
    for (final s in scorpionCrabType.sliders) {
      expect(keys, contains('size:${s.id}'), reason: 'size ${s.id}');
    }
    for (final ch in scorpionCrabType.channels) {
      expect(keys, contains('colour:${ch.id}'), reason: 'colour ${ch.id}');
    }
    // Every move plays.
    mon.goCategory(scorpionCrabCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in scorpionCrabType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising keeps it a scorpion / crab; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'scorpionCrab');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(tester.takeException(), isNull);
  });

  test('the walking mushroom: every area and page has its shot', () {
    final areas = {for (final c in mushroomCategories) ...c.areas};
    for (final a in mushroomType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    expect(monsterCategoriesOf(mushroomType), same(mushroomCategories));
    // On ones with and without arms, a veil, an eye on the cap.
    for (final d in [
      mushroomType.start,
      for (final p in mushroomType.presets)
        if (const [
          'Veiled Lady',
          'Root Crawler',
          'Shag Brute',
        ].contains(p.name))
          p,
    ]) {
      final shots = monsterShots(
        buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1),
      );
      for (final a in mushroomType.areas) {
        expect(shots.containsKey(a.shot), isTrue, reason: 'area ${a.id}');
      }
      for (final c in mushroomCategories) {
        for (final p in c.pages) {
          expect(shots.containsKey(p.view), isTrue, reason: p.label);
        }
      }
      for (final s in shots.values) {
        expect(s.span.isFinite && s.span > 0, isTrue, reason: d.name);
        expect(s.target.x.isFinite && s.target.y.isFinite, isTrue);
      }
    }
  });

  testWidgets('the Monster row makes a walking mushroom: every slot and size '
      'on a page, its moves and undo', (tester) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final kind = mon.panelNav.rows().first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == mushroomType.label).pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'mushroom');
    // (One that glows and has an element: their colours and the element's
    // size are offered only on those.)
    final d = mon.ctl.design;
    mon.ctl.set(
      d.copyWith(
        parts: {...d.parts, 'glow': 'on', 'elementParts': 'poisonAll'},
      ),
    );
    final keys = <String>{};
    for (final (ci, c) in mushroomCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        final rows = mon.panelNav.rows();
        expect(rows, isNotEmpty, reason: c.pages[pi].label);
        keys.addAll([for (final r in rows) rowKey(r)]);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    for (final s in mushroomType.slots) {
      expect(keys, contains('part:${s.id}'), reason: 'slot ${s.id}');
    }
    for (final s in mushroomType.sliders) {
      expect(keys, contains('size:${s.id}'), reason: 'size ${s.id}');
    }
    for (final ch in mushroomType.channels) {
      expect(keys, contains('colour:${ch.id}'), reason: 'colour ${ch.id}');
    }
    // Every move plays.
    mon.goCategory(mushroomCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in mushroomType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising keeps it a walking mushroom; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'mushroom');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(tester.takeException(), isNull);
  });

  test('the fairy: every area and page has its shot', () {
    final areas = {for (final c in fairyCategories) ...c.areas};
    for (final a in fairyType.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
    expect(monsterCategoriesOf(fairyType), same(fairyCategories));
    for (final d in [fairyType.start, ...fairyType.presets]) {
      final shots = monsterShots(
        buildMonsterModel(MonsterKit.repair(d), FacetLook.ps1),
      );
      for (final a in fairyType.areas) {
        expect(shots.containsKey(a.shot), isTrue, reason: 'area ${a.id}');
      }
      for (final c in fairyCategories) {
        for (final p in c.pages) {
          expect(shots.containsKey(p.view), isTrue, reason: p.label);
        }
      }
      for (final s in shots.values) {
        expect(s.span.isFinite && s.span > 0, isTrue, reason: d.name);
        expect(s.target.x.isFinite && s.target.y.isFinite, isTrue);
      }
    }
  });

  testWidgets('the Monster row makes a fairy: every slot and size '
      'on a page, its moves and undo', (tester) async {
    await _pump(tester);
    final mon = tester.state<MonsterHomeState>(find.byType(MonsterHome));
    final kind = mon.panelNav.rows().first as ChoiceRow;
    kind.choices.firstWhere((c) => c.label == fairyType.label).pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'fairy');
    // (One with horns: their size is offered only on those.)
    final d = mon.ctl.design;
    mon.ctl.set(d.copyWith(parts: {...d.parts, 'crown': 'horns'}));
    final keys = <String>{};
    for (final (ci, c) in fairyCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        mon.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        final rows = mon.panelNav.rows();
        expect(rows, isNotEmpty, reason: c.pages[pi].label);
        keys.addAll([for (final r in rows) rowKey(r)]);
        expect(mon.cam.shot, c.pages[pi].view);
        expect(tester.takeException(), isNull);
      }
    }
    for (final s in fairyType.slots) {
      expect(keys, contains('part:${s.id}'), reason: 'slot ${s.id}');
    }
    for (final s in fairyType.sliders) {
      expect(keys, contains('size:${s.id}'), reason: 'size ${s.id}');
    }
    for (final ch in fairyType.channels) {
      expect(keys, contains('colour:${ch.id}'), reason: 'colour ${ch.id}');
    }
    // Every move plays.
    mon.goCategory(fairyCategories.indexWhere((c) => c.id == 'moves'));
    await tester.pump(const Duration(milliseconds: 30));
    for (final m in fairyType.moves) {
      mon.setMove(m.id);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull, reason: m.id);
    }
    // Randomising keeps it a fairy; undo brings the spider back.
    mon.goCategory(0);
    for (var i = 0; i < 5; i++) {
      mon.shuffleHere();
      await tester.pump(const Duration(milliseconds: 30));
      expect(mon.ctl.design.type, 'fairy');
      expect(MonsterKit.validate(mon.ctl.design), isEmpty);
    }
    while (mon.ctl.canUndo) {
      mon.ctl.undo();
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(mon.ctl.design.type, 'spider');
    expect(tester.takeException(), isNull);
  });
}
