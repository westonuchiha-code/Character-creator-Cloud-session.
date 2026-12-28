// The Character Creator (non-anime)'s Skin marks page: a mark added,
// chosen, placed, removed and undone with the controller, with fingers
// and with the mouse; on the body shown (the file read back) and kept.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/realistic/realistic_home.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic/realistic_marks.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  Future<RealisticHomeState> open(
    WidgetTester tester,
    Size size, {
    PadKind? pad,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('marks_page');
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
          home: Material(
            child: RealisticHome(
              pad: pad,
              start: RealisticDesign.dressed(sex: RealisticSex.female),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final page = tester.state<RealisticHomeState>(find.byType(RealisticHome));
    page.selectPage(realisticPages.indexOf('Skin marks'));
    await tester.pump();
    return page;
  }

  T row<T extends PageRow>(RealisticHomeState p, String label) =>
      p.marks.rows().whereType<T>().firstWhere((r) => r.label == label);

  testWidgets('with a controller: every row, undo, and the body shown', (
    tester,
  ) async {
    final page = await open(tester, const Size(1280, 720), pad: PadKind.xbox);
    Future<void> press(PadButton b) async {
      expect(page.onPad(b), isTrue, reason: '$b');
      await tester.pump(const Duration(milliseconds: 20));
    }

    Future<void> to(String label) async {
      for (var i = 0; i < 20; i++) {
        if (page.nav.current?.label == label) return;
        await press(PadButton.down);
      }
      for (var i = 0; i < 20; i++) {
        if (page.nav.current?.label == label) return;
        await press(PadButton.up);
      }
      fail('$label is not reached');
    }

    List<SkinMark> marks() => page.design.skinMarks;
    expect(marks(), isEmpty);
    expect(row<ActionRow>(page, 'Undo').enabled, isFalse);
    await to('Add a mark');
    await press(PadButton.south);
    expect(marks(), hasLength(1));

    // Which mark: stepped, and from the grid of pictures (looked at
    // first, on the body, without being chosen).
    await to('Mark');
    final was = marks().single.kind;
    await press(PadButton.right);
    expect(marks().single.kind, isNot(was));
    await press(PadButton.south);
    expect(page.nav.layer, isNotNull);
    expect(find.byType(SkinMarkTile), findsWidgets);
    final before = marks().single.kind;
    await press(PadButton.right);
    expect(marks().single.kind, before);
    expect(page.seen.skinMarks.single.kind, isNot(before));
    await press(PadButton.south);
    expect(marks().single.kind, isNot(before));
    while (page.nav.layer != null) {
      await press(PadButton.east);
    }

    for (final (label, of) in <(String, Object Function(SkinMark))>[
      ('Area', (m) => m.area.id),
      ('Across', (m) => m.x),
      ('Up and down', (m) => m.y),
      ('Size', (m) => m.size),
      ('Turn', (m) => m.turn),
      ('Strength', (m) => m.strength),
      ('Mirrored', (m) => m.mirror),
    ]) {
      await to(label);
      final was = of(marks().single);
      await press(label == 'Strength' ? PadButton.left : PadButton.right);
      expect(of(marks().single), isNot(was), reason: label);
    }

    // A second: the first is still there; between them, and off.
    final first = marks().single;
    await to('Add a mark');
    await press(PadButton.south);
    expect(marks(), hasLength(2));
    expect(marks().first, first);
    expect(page.marks.at, 1);
    await to('Which mark');
    await press(PadButton.left);
    expect(page.marks.at, 0);
    await to('Remove this mark');
    await press(PadButton.south);
    expect(marks(), hasLength(1));
    expect(marks().single, isNot(first));

    // Undone, one after another, back to none.
    await to('Undo');
    await press(PadButton.south);
    expect(marks(), hasLength(2));
    expect(marks().first, first);
    for (var i = 0; i < 40 && page.marks.canUndo; i++) {
      await press(PadButton.south);
    }
    expect(marks(), isEmpty);

    // On the chest: the shirt is off here, and still worn; the file shown
    // has the mark.
    page.set(
      page.design.copyWith(
        skinMarks: [
          SkinMark(SkinMarkKind.wineStain, SkinMarkArea.of('belly')!),
        ],
      ),
    );
    await tester.pump();
    expect(page.seen.wear!.at(PartSlot.top), isNull);
    expect(page.design.wear!.at(PartSlot.top), isNotNull);
    expect(page.marks.rows().whereType<NoteRow>(), hasLength(1));
    final stage = page.stageKey.currentState!;
    for (var i = 0; i < 1500 && stage.busy; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(stage.busy, isFalse);
    expect(
      realisticGlbDesign(stage.shownGlb!)!.skinMarks,
      page.design.skinMarks,
    );
    expect(
      realisticFromBytes(realisticBytes(page.design)).skinMarks,
      page.design.skinMarks,
    );

    // Off the page, all of it is worn again.
    await press(PadButton.r1);
    expect(page.seen.wear!.at(PartSlot.top), isNotNull);
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));

  for (final (name, size, kind) in const [
    ('with fingers on a phone', Size(412, 892), PointerDeviceKind.touch),
    ('with the mouse', Size(1280, 720), PointerDeviceKind.mouse),
  ]) {
    testWidgets(name, (tester) async {
      final page = await open(tester, size);
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f.first);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(f.first, kind: kind);
        await tester.pump(const Duration(milliseconds: 50));
      }

      await tap(find.text('Add a mark'));
      expect(page.design.skinMarks, hasLength(1));

      // Its picture tapped in the grid.
      await tap(
        find.byKey(ValueKey('value:${rowKey(row<ChoiceRow>(page, 'Mark'))}')),
      );
      expect(page.nav.layer, isNotNull);
      await tap(find.text('Wine stain'));
      if (page.design.skinMarks.single.kind != SkinMarkKind.wineStain) {
        await tap(find.text('Wine stain'));
      }
      expect(page.design.skinMarks.single.kind, SkinMarkKind.wineStain);
      page.nav.closeLayers();
      await tester.pump();

      // A slider dragged is one thing to undo.
      final slider = find.descendant(
        of: find.byType(RowPanel),
        matching: find.text('Size'),
      );
      await tester.ensureVisible(slider);
      await tester.pump(const Duration(milliseconds: 50));
      final panel = tester.getRect(find.byType(RowPanel));
      final y = tester.getCenter(slider).dy;
      final g = await tester.startGesture(
        Offset(panel.left + panel.width * 0.6, y),
        kind: kind,
      );
      for (var i = 0; i < 6; i++) {
        await g.moveBy(Offset(panel.width * 0.04, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pump();
      final sized = page.design.skinMarks.single.size;
      expect(sized, isNot(1), reason: 'dragged');
      await tap(find.text('Undo'));
      expect(page.design.skinMarks.single.size, 1);

      await tap(find.text('Remove this mark'));
      expect(page.design.skinMarks, isEmpty);
      await tap(find.text('Undo'));
      expect(page.design.skinMarks, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
