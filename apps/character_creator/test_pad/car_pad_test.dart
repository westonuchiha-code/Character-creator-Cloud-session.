// The Car Creator with a controller alone (Car Creator step 11): every
// page of every category, at the TV's size and the Retroid's. Up and down
// reach every row in order; left and right change each row (or, where
// every other choice is blocked, show why); A opens each grid, right
// reaches every cell, and A on every cell picks it (a blocked one says
// why and leaves the car as it was); the words open the keyboard and B
// backs out of everything.
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

Future<CarHomeState> _pump(
  WidgetTester tester, {
  required int cat,
  required int page,
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('car_pad_test');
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
          startSubject: SubjectKind.cars,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<CarHomeState>(find.byType(CarHome));
}

String _value(PageRow r) => switch (r) {
  ChoiceRow() => '${r.value} ${r.position}',
  ColourRow() => '${r.value}',
  SwitchRow() => '${r.value}',
  ActionRow() => '${r.value}',
  _ => '',
};

class _Walk {
  _Walk(this.tester, this.car, this.where);
  final WidgetTester tester;
  final CarHomeState car;
  final String where;

  PanelNav get nav => car.panelNav;
  List<PageRow> get rows => nav.rows();
  String state() => '${jsonEncode(car.ctl.design.toJson())} ${car.s.night}';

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
      if (done.add(key)) await _check(r, key);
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
      // (An armour set goes on the car; else the keyboard opens, and B
      // backs out of it.)
      final before = state();
      await press(PadButton.south, 8);
      if (key.contains('armour:set:')) {
        expect(state(), isNot(before), reason: '$why: A changes the car');
      } else {
        expect(
          padScopes.isNotEmpty || _canPop,
          isTrue,
          reason: '$why: A opens the keyboard',
        );
      }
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
    expect(state(), before, reason: '$why: B leaves the car as it was');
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

/// A car with plenty on, so the pages' rows have something to change.
final _tuned = CarKit.repair(
  const CarDesign(
    name: 'Pad Test',
    parts: {
      'body': 'hotHatch',
      'livery': 'twinStripes',
      'number': 'roundel',
      'banner': 'text',
      'underglow': 'sides',
    },
  ),
);

void main() {
  for (final (screen, size) in [
    ('TV', const Size(1280, 720)),
    ('Retroid', const Size(451, 393)),
  ]) {
    for (final (ci, c) in carCategories.indexed) {
      for (final (pi, p) in c.pages.indexed) {
        testWidgets('$screen: the pad drives car ${c.label} › ${p.label}', (
          tester,
        ) async {
          final car = await _pump(tester, cat: ci, page: pi, size: size);
          car.setInputMode(InputMode.pad);
          // (Armour's materials are rows only with armour on.)
          car.ctl.load(
            c.label == 'Armour' && p.label == 'Materials'
                ? armourSets.first.applyTo(_tuned)
                : _tuned,
          );
          await tester.pump();
          final w = _Walk(tester, car, '$screen car ${c.label} › ${p.label}');
          await w.reach();
          await w.everyRow();
          await w.backOut();
          expect(car.category.id, c.id, reason: 'the page never left');
          expect(car.page.label, p.label, reason: 'the page never left');
          expect(tester.takeException(), isNull);
        }, timeout: const Timeout(Duration(minutes: 4)));
      }
    }
  }
}
