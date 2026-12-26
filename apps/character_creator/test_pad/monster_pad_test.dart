// The Monster Creator with a controller alone: every page of every
// category, at the TV's size and the Retroid's. Up and down reach every
// row in order; left and right change each row (or, where every other
// choice is blocked, show why); A opens each grid, right reaches every
// cell, and A on every cell picks it (a blocked one says why and leaves
// the monster as it was); B backs out of everything.
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:pad_input/pad_input.dart';

Future<MonsterHomeState> _pump(
  WidgetTester tester, {
  required int cat,
  required int page,
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('monster_pad_test');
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
          startSubject: SubjectKind.monsters,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<MonsterHomeState>(find.byType(MonsterHome));
}

String _value(PageRow r) => switch (r) {
  ChoiceRow() => '${r.value} ${r.position}',
  ColourRow() => '${r.value}',
  NumberRow() => r.text,
  SwitchRow() => '${r.value}',
  ActionRow() => '${r.value}',
  _ => '',
};

class _Walk {
  _Walk(this.tester, this.car, this.where);
  final WidgetTester tester;
  final MonsterHomeState car;
  final String where;

  PanelNav get nav => car.panelNav;
  List<PageRow> get rows => nav.rows();
  String state() => '${jsonEncode(car.ctl.design.toJson())} ${car.s.move}';

  String get cursor {
    final r = rows;
    final i = nav.cursorIn(r);
    return i < 0 ? '' : rowKey(r[i]);
  }

  PageRow? get row {
    final r = rows;
    final i = nav.cursorIn(r);
    return i < 0 ? null : r[i];
  }

  bool get _canPop => Navigator.of(car.context).canPop();

  PageRow? rowAt(String key) => rows.where((r) => rowKey(r) == key).firstOrNull;

  Future<void> press(PadButton b, [int frames = 1]) async {
    car.handlePad(b);
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> backOut() async {
    for (var i = 0; i < 6; i++) {
      if (!car.mounted) return;
      final open = nav.layer != null || padScopes.isNotEmpty || _canPop;
      if (!open) return;
      await press(PadButton.east, 6);
    }
  }

  Future<void> reach() async {
    final all = [
      for (final r in rows)
        if (r.selectable) rowKey(r),
    ];
    expect(all, isNotEmpty, reason: where);
    for (var i = 0; i < all.length + 2; i++) {
      await press(PadButton.up);
    }
    expect(cursor, all.first, reason: '$where: up stops at the top');
    final seen = [cursor];
    for (var i = 0; i < all.length + 2; i++) {
      await press(PadButton.down);
      if (cursor != seen.last) seen.add(cursor);
    }
    expect(seen, all, reason: '$where: down reaches every row in order');
    for (var i = 0; i < all.length + 2; i++) {
      await press(PadButton.up);
    }
  }

  Future<void> everyRow() async {
    final done = <String>{};
    for (var guard = 0; guard < 60; guard++) {
      final r = row;
      if (r == null) break;
      final key = cursor;
      // (The Monster row turns it into another kind, with other pages:
      // monster_test.dart checks it.)
      if (done.add(key) && key != 'kind') await _check(r, key);
      await backOut();
      final was = cursor;
      await press(PadButton.down);
      if (cursor == was) break;
    }
  }

  Future<void> _check(PageRow r, String key) async {
    final why = '$where › $key';
    if (r.steps) {
      final before = '${state()} ${_value(r)}';
      await press(PadButton.right, 2);
      final now = rowAt(key);
      final after = '${state()} ${now == null ? '' : _value(now)}';
      if (r is ChoiceRow &&
          r.choices.where((c) => !c.selected).every((c) => c.note != null)) {
        // (Every other choice is blocked: it stays, and each says why.)
        expect(after, before, reason: '$why: blocked choices stepped over');
      } else {
        expect(after, isNot(before), reason: '$why: left/right change it');
        await press(PadButton.left, 2);
      }
      expect(cursor, key, reason: '$why: the cursor stays on the row');
    }
    if ((r is ChoiceRow && r.opensGrid) || r is ColourRow) {
      await _grid(key, why);
    }
    if (r is ActionRow && r.enabled) {
      // (The keyboard opens; B backs out of it.)
      await press(PadButton.south, 8);
      expect(
        padScopes.isNotEmpty || _canPop,
        isTrue,
        reason: '$why: A opens the keyboard',
      );
      await backOut();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(nav.layer, isNull, reason: why);
    }
    expect(tester.takeException(), isNull, reason: why);
  }

  Future<void> _grid(String key, String why) async {
    final before = state();
    await press(PadButton.south, 2);
    expect(nav.layer, isA<GridLayer>(), reason: '$why: A opens the grid');
    final grid = nav.layer! as GridLayer;
    final n = PanelNav.cellCount(nav.rowOf(rows, grid)!);
    for (var i = 0; i < n + 1; i++) {
      await press(PadButton.left, 0);
      await press(PadButton.up, 0);
    }
    await tester.pump();
    expect(grid.at, 0, reason: '$why: up and left reach the first cell');
    final seen = {grid.at};
    for (var i = 0; i < n + 1; i++) {
      await press(PadButton.right, 0);
      seen.add(grid.at);
    }
    await tester.pump();
    expect(seen.length, n, reason: '$why: right reaches every cell');
    await press(PadButton.east, 2);
    expect(nav.layer, isNull, reason: '$why: B closes the grid');
    expect(state(), before, reason: '$why: B leaves the monster as it was');
    // A on every cell.
    for (var cell = 0; cell < n; cell++) {
      final r = rowAt(key);
      if (r == null) break;
      final was = state();
      await press(PadButton.south, 2);
      if (nav.layer is! GridLayer) break;
      nav.setCell(cell);
      await tester.pump();
      final blocked = r is ChoiceRow && r.choices[cell].note != null;
      await press(PadButton.south, 2);
      if (nav.layer is PickerLayer) {
        // (The custom colour's mixer, driven with the d-pad down to "Use
        // this colour".)
        for (final b in const [
          PadButton.right,
          PadButton.right,
          PadButton.down,
          PadButton.right,
          PadButton.down,
          PadButton.left,
          PadButton.down,
        ]) {
          await press(b);
        }
        await press(PadButton.south, 2);
      }
      if (blocked) {
        expect(nav.layer, isA<GridLayer>(), reason: '$why: $cell stays');
        expect(state(), was, reason: '$why: blocked cell $cell');
      } else {
        expect(nav.layer, isNull, reason: '$why: A on cell $cell picks it');
        if (r is ChoiceRow) {
          final now = rowAt(key);
          if (now is ChoiceRow && now.choices.length == r.choices.length) {
            expect(
              now.choices[cell].selected || state() != was,
              isTrue,
              reason: '$why: A on cell $cell',
            );
          }
        }
      }
      await backOut();
      expect(tester.takeException(), isNull, reason: '$why: cell $cell');
    }
  }
}

/// A spider with plenty on, so the pages' rows have something to change.
final _tuned = MonsterKit.repair(
  spiderType.presets.firstWhere((d) => d.name == 'Golden Weaver'),
);

/// A bat with plenty on.
final _tunedBat = MonsterKit.repair(
  batType.presets.firstWhere((d) => d.name == 'Leaf-nosed Bat'),
);

/// A rat with plenty on.
final _tunedRat = MonsterKit.repair(
  ratType.presets.firstWhere((d) => d.name == 'Coypu'),
);

/// A dog with plenty on (a long coat, a plumed tail, a collar).
final _tunedDog = MonsterKit.repair(
  dogType.presets.firstWhere((d) => d.name == 'Golden Dog'),
);

/// A cat with plenty on (a long coat, a plumed tail, a collar).
final _tunedCat = MonsterKit.repair(
  catType.presets.firstWhere((d) => d.name == 'Brown Tabby'),
);

/// A slime with plenty on.
final _tunedSlime = MonsterKit.repair(
  slimeType.presets.firstWhere((d) => d.name == 'Sludge Horror'),
);

/// A scorpion / crab with plenty on (claws, a tail, stalks, feelers).
final _tunedScorpionCrab = MonsterKit.repair(
  scorpionCrabType.presets.firstWhere((d) => d.name == 'Crabpion'),
);

/// A walking mushroom with plenty on (arms, sprouts, a skirt).
final _tunedMushroom = MonsterKit.repair(
  mushroomType.presets.firstWhere((d) => d.name == 'Sprout Mother'),
);

void main() {
  for (final (screen, size) in [
    ('TV', const Size(1280, 720)),
    ('Retroid', const Size(451, 393)),
  ]) {
    for (final (ci, c) in scorpionCrabCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets(
          '$screen: the pad drives scorpion / crab ${c.label} › ${p.label}',
          (tester) async {
            final mon = await _pump(tester, cat: ci, page: pi, size: size);
            mon.setInputMode(InputMode.pad);
            mon.ctl.load(_tunedScorpionCrab);
            await tester.pump();
            mon.goCategory(ci, pageIndex: pi);
            await tester.pump();
            final w = _Walk(
              tester,
              mon,
              '$screen scorpion / crab ${c.label} › ${p.label}',
            );
            await w.reach();
            await w.everyRow();
            await w.backOut();
            expect(mon.category.id, c.id, reason: 'the page never left');
            expect(mon.page.label, p.label, reason: 'the page never left');
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 4)),
        );
      }
    }
    for (final (ci, c) in mushroomCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets(
          '$screen: the pad drives walking mushroom ${c.label} › ${p.label}',
          (tester) async {
            final mon = await _pump(tester, cat: ci, page: pi, size: size);
            mon.setInputMode(InputMode.pad);
            mon.ctl.load(_tunedMushroom);
            await tester.pump();
            mon.goCategory(ci, pageIndex: pi);
            await tester.pump();
            final w = _Walk(
              tester,
              mon,
              '$screen walking mushroom ${c.label} › ${p.label}',
            );
            await w.reach();
            await w.everyRow();
            await w.backOut();
            expect(mon.category.id, c.id, reason: 'the page never left');
            expect(mon.page.label, p.label, reason: 'the page never left');
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 4)),
        );
      }
    }
    for (final (ci, c) in batCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives bat ${c.label} › ${p.label}', (
          tester,
        ) async {
          final mon = await _pump(tester, cat: ci, page: pi, size: size);
          mon.setInputMode(InputMode.pad);
          mon.ctl.load(_tunedBat);
          await tester.pump();
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump();
          final w = _Walk(tester, mon, '$screen bat ${c.label} › ${p.label}');
          await w.reach();
          await w.everyRow();
          await w.backOut();
          expect(mon.category.id, c.id, reason: 'the page never left');
          expect(mon.page.label, p.label, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        }, timeout: const Timeout(Duration(minutes: 4)));
      }
    }
    for (final (ci, c) in ratCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives rat ${c.label} › ${p.label}', (
          tester,
        ) async {
          final mon = await _pump(tester, cat: ci, page: pi, size: size);
          mon.setInputMode(InputMode.pad);
          mon.ctl.load(_tunedRat);
          await tester.pump();
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump();
          final w = _Walk(tester, mon, '$screen rat ${c.label} › ${p.label}');
          await w.reach();
          await w.everyRow();
          await w.backOut();
          expect(mon.category.id, c.id, reason: 'the page never left');
          expect(mon.page.label, p.label, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        }, timeout: const Timeout(Duration(minutes: 4)));
      }
    }
    for (final (ci, c) in dogCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives dog ${c.label} › ${p.label}', (
          tester,
        ) async {
          final mon = await _pump(tester, cat: ci, page: pi, size: size);
          mon.setInputMode(InputMode.pad);
          mon.ctl.load(_tunedDog);
          await tester.pump();
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump();
          final w = _Walk(tester, mon, '$screen dog ${c.label} › ${p.label}');
          await w.reach();
          await w.everyRow();
          await w.backOut();
          expect(mon.category.id, c.id, reason: 'the page never left');
          expect(mon.page.label, p.label, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        }, timeout: const Timeout(Duration(minutes: 4)));
      }
    }
    for (final (ci, c) in dogCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives cat ${c.label} › ${p.label}', (
          tester,
        ) async {
          final mon = await _pump(tester, cat: ci, page: pi, size: size);
          mon.setInputMode(InputMode.pad);
          mon.ctl.load(_tunedCat);
          await tester.pump();
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump();
          final w = _Walk(tester, mon, '$screen cat ${c.label} › ${p.label}');
          await w.reach();
          await w.everyRow();
          await w.backOut();
          expect(mon.category.id, c.id, reason: 'the page never left');
          expect(mon.page.label, p.label, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        }, timeout: const Timeout(Duration(minutes: 4)));
      }
    }
    for (final (ci, c) in slimeCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives slime ${c.label} › ${p.label}', (
          tester,
        ) async {
          final mon = await _pump(tester, cat: ci, page: pi, size: size);
          mon.setInputMode(InputMode.pad);
          mon.ctl.load(_tunedSlime);
          await tester.pump();
          mon.goCategory(ci, pageIndex: pi);
          await tester.pump();
          final w = _Walk(tester, mon, '$screen slime ${c.label} › ${p.label}');
          await w.reach();
          await w.everyRow();
          await w.backOut();
          expect(mon.category.id, c.id, reason: 'the page never left');
          expect(mon.page.label, p.label, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        }, timeout: const Timeout(Duration(minutes: 4)));
      }
    }
    for (final (ci, c) in monsterCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives monster ${c.label} › ${p.label}', (
          tester,
        ) async {
          final mon = await _pump(tester, cat: ci, page: pi, size: size);
          mon.setInputMode(InputMode.pad);
          mon.ctl.load(_tuned);
          await tester.pump();
          final w = _Walk(
            tester,
            mon,
            '$screen monster ${c.label} › ${p.label}',
          );
          await w.reach();
          await w.everyRow();
          await w.backOut();
          expect(mon.category.id, c.id, reason: 'the page never left');
          expect(mon.page.label, p.label, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        }, timeout: const Timeout(Duration(minutes: 4)));
      }
    }
  }
}
