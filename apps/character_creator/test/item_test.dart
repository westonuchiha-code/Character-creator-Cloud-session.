// The Item Creator (potions and drinks first): its pages cover the kit,
// undo and repair, the export jobs, the pages by the pad, save and load.
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/items/item_tabs.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:pad_input/pad_input.dart';

Future<CreatorHomeState> _pump(
  WidgetTester tester, {
  int cat = 0,
  int page = 0,
  SubjectKind subject = SubjectKind.items,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_item_test');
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

void main() {
  test('every slot, colour and slider of the kit is on a page', () {
    final src =
        File('lib/src/items/item_tabs.dart').readAsStringSync() +
        File('lib/src/items/family_tabs.dart').readAsStringSync();
    for (final s in ItemKit.slots) {
      // (Each family's main slot is the Type page's row.)
      if (itemFamilies.any((f) => f.main == s.id)) continue;
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final c in ItemKit.channels) {
      expect(src.contains("'${c.id}'"), isTrue, reason: 'colour ${c.id}');
    }
    for (final s in itemSliders) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slider ${s.id}');
    }
  });

  test('undo, redo, drags as one step, repairs', () {
    final c = ItemController();
    final start = c.design;
    for (var i = 0; i < 5; i++) {
      c.set(c.design.withSlider('height', i / 10), group: 'slider height');
    }
    c.undo();
    expect(sameItem(c.design, start), isTrue);
    c.redo();
    expect(c.design.slider('height'), closeTo(0.4, 1e-9));
    // A cap the container cannot take is repaired to one it can.
    expect(
      c.set(c.design.withPart('container', 'can12').withPart('cap', 'cork')),
      isTrue,
    );
    expect(c.design.part('cap'), 'tab');
    for (var i = 0; i < 20; i++) {
      c.randomise(i.isEven ? null : 'liquid');
      expect(ItemKit.validate(c.design), isEmpty);
    }
  });

  test('the export jobs make a .glb and its sidecar', () {
    final d = gameItemPresets.firstWhere((d) => d.name == 'Boba Milk Tea');
    final glb = itemGlbJob((d.toJson(), 0));
    expect(glb.sublist(0, 4), [0x67, 0x6C, 0x54, 0x46]);
    final side = jsonDecode(itemSidecarJob((d.toJson(), 0))) as Map;
    expect(side['kind'], 'item.game');
    expect((side['floaties'] as List).first['kind'], 'boba');
    expect(side['spout'], hasLength(3));
  });

  testWidgets('the Item Creator opens on the type; every page shows', (
    tester,
  ) async {
    final home = await _pump(tester);
    expect(find.byType(ItemHome), findsOneWidget);
    final v = tester.state<ItemHomeState>(find.byType(ItemHome));
    expect(v.category.id, 'type');
    final first = v.panelNav.rows();
    expect(first.whereType<ChoiceRow>().first.value, 'Potions & drinks');
    for (final (ci, c) in itemCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        v.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(v.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(tester.takeException(), isNull);
      }
    }
    home.setSubject(SubjectKind.character);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(ItemHome), findsNothing);
    home.setSubject(SubjectKind.items);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(ItemHome), findsOneWidget);
  });

  testWidgets('the Type page picks keys, coins and gems; their pages show', (
    tester,
  ) async {
    await _pump(tester);
    final v = tester.state<ItemHomeState>(find.byType(ItemHome));
    for (final fam in ['key', 'coin', 'gem']) {
      v.goCategory(0);
      await tester.pump();
      final row = v.panelNav.rows().whereType<ChoiceRow>().first;
      final label = familyOf(fam).label;
      row.choices.firstWhere((c) => c.label == label).pick();
      await tester.pump(const Duration(milliseconds: 30));
      expect(v.ctl.design.family, fam);
      expect(v.panelNav.rows().whereType<ChoiceRow>().first.value, label);
      // The main row (bow, shape, cut) steps through its options.
      final main = v.panelNav.rows().whereType<ChoiceRow>().last;
      final was = jsonEncode(v.ctl.design.toJson());
      main.choices.firstWhere((c) => !c.selected).pick();
      await tester.pump(const Duration(milliseconds: 30));
      expect(jsonEncode(v.ctl.design.toJson()), isNot(was));
      final cats = itemCategoriesFor(fam);
      for (final (ci, c) in cats.indexed) {
        for (var pi = 0; pi < c.pages.length; pi++) {
          v.goCategory(ci, pageIndex: pi);
          await tester.pump(const Duration(milliseconds: 30));
          expect(
            v.panelNav.rows(),
            isNotEmpty,
            reason: '$fam ${c.pages[pi].label}',
          );
          expect(tester.takeException(), isNull);
        }
        v.handlePad(PadButton.west);
        await tester.pump(const Duration(milliseconds: 30));
        expect(v.ctl.design.family, fam, reason: 'randomise keeps the family');
        expect(ItemKit.validate(v.ctl.design), isEmpty);
      }
    }
    // Saved and loaded back as itself.
    expect(itemFromBytes(itemBytes(v.ctl.design)).family, 'gem');
  });

  test('the export jobs make a key, coin and gem with their data', () {
    for (final name in ['Castle Key', 'Skull POG', 'Diamond Stone']) {
      final d = gameItemPresets.firstWhere((d) => d.name == name);
      final glb = itemGlbJob((d.toJson(), 0));
      expect(glb.sublist(0, 4), [0x67, 0x6C, 0x54, 0x46]);
      final side = jsonDecode(itemSidecarJob((d.toJson(), 0))) as Map;
      expect(side['family'], d.family);
      expect(side['design'], isA<Map>());
    }
  });

  testWidgets('the pad picks a container and moves a slider', (tester) async {
    await _pump(tester);
    final v = tester.state<ItemHomeState>(find.byType(ItemHome));
    v.setInputMode(InputMode.pad);
    // Type page: down to the container row; right steps it.
    final was = v.ctl.design.container;
    for (var i = 0; i < 3; i++) {
      v.handlePad(PadButton.down);
      await tester.pump();
    }
    v.handlePad(PadButton.right);
    await tester.pump(const Duration(milliseconds: 50));
    expect(v.ctl.design.container, isNot(was));
    // Shape › Size: the height slider.
    v.ctl.load(gameItemPresets.firstWhere((d) => d.name == 'Cola Longneck'));
    v.goCategory(1);
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      v.handlePad(PadButton.up);
      await tester.pump();
    }
    final h = v.ctl.design.slider('height');
    v.handlePad(PadButton.right);
    await tester.pump(const Duration(milliseconds: 50));
    expect(v.ctl.design.slider('height'), greaterThan(h));
    // Randomise (X) on the liquid page leaves the container.
    v.goCategory(3);
    await tester.pump();
    final container = v.ctl.design.container;
    for (var i = 0; i < 5; i++) {
      v.handlePad(PadButton.west);
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(v.ctl.design.container, container);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved item is in the library and loads back', (tester) async {
    await _pump(tester);
    final v = tester.state<ItemHomeState>(find.byType(ItemHome));
    final lib = v.s.library!;
    await tester.runAsync(() async {
      await lib.load();
      await lib.save(gameItemPresets[2], id: 'abc');
    });
    expect(lib.items.single.name, gameItemPresets[2].name);
    v.ctl.load(lib.items.single);
    expect(v.ctl.design.container, gameItemPresets[2].container);
    expect(isItemBytes(itemBytes(v.ctl.design)), isTrue);
    expect(itemFromBytes(itemBytes(v.ctl.design)).name, v.ctl.design.name);
  });
}
