import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

import 'widget_test.dart' show cursorAt, goToRow;

Future<void> _pumpCreator(
  WidgetTester tester, {
  int cat = 0,
  int sub = 0,
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_test');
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
          startSub: sub,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  CreatorHomeState home(WidgetTester t) =>
      t.state<CreatorHomeState>(find.byType(CreatorHome));
  final face = categories.indexWhere((c) => c.id == 'face');

  testWidgets('the NPC note is by the size sliders of a small or '
      'far-stretched body only', (t) async {
    final body = categories.indexWhere((c) => c.id == 'body');
    for (final (design, shown) in [
      (keiDesign, false),
      (facetBaseDesigns.firstWhere((d) => d.body == 'kid'), true),
      (
        keiDesign.copyWith(
          proportions: const Proportions(
            height: Proportions.max,
            legs: Proportions.max,
          ),
        ),
        true,
      ),
    ]) {
      for (final sub in [0, 1]) {
        await _pumpCreator(t, cat: body, sub: sub, size: const Size(451, 393));
        home(t).ctl.set(design);
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull);
        expect(
          find.text(npcBodyNote, skipOffstage: false),
          shown ? findsOneWidget : findsNothing,
          reason: '${design.name} $sub',
        );
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('every face row steps both ways, with no errors', (t) async {
    for (var sub = 0; sub < faceSubTabs.length; sub++) {
      await _pumpCreator(t, cat: face, sub: sub, size: const Size(451, 393));
      final h = home(t);
      for (var i = 0; i < 40; i++) {
        h.handlePad(PadButton.right);
        h.handlePad(PadButton.left);
        await t.pump();
        expect(t.takeException(), isNull, reason: '$sub ${cursorAt(h).$2}');
        final before = cursorAt(h);
        h.handlePad(PadButton.down);
        await t.pump();
        if (cursorAt(h) == before) break;
      }
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Position: arrows, the pad and Reset place the eyes', (t) async {
    await _pumpCreator(t, cat: face, sub: 1);
    final h = home(t);
    final rest = h.ctl.design.face;
    await goToRow(t, h, 'place-eyeTilt');

    // Touch: an arrow beside the bar is one small step, 48 dp wide.
    final right = find.byKey(const ValueKey('next:place-eyeTilt'));
    expect(t.getSize(right).width, 48);
    await t.ensureVisible(right);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(right);
    await t.pump();
    expect(
      h.ctl.design.face.eyeTilt,
      closeTo(2 / placeSteps, 1e-9),
      reason: 'one step right',
    );

    // A controller: left nudges it back.
    h.handlePad(PadButton.left);
    await t.pump();
    h.handlePad(PadButton.left);
    await t.pump();
    expect(
      h.ctl.design.face.eyeTilt,
      closeTo(-2 / placeSteps, 1e-9),
      reason: 'two steps left',
    );

    // The ends hold.
    for (var i = 0; i < 60; i++) {
      h.handlePad(PadButton.left);
      await t.pump();
    }
    expect(h.ctl.design.face.eyeTilt, -1);
    expect(cursorAt(h).$2, 'place-eyeTilt');

    final reset = find.byKey(const ValueKey('reset-eyes'));
    await t.ensureVisible(reset);
    await t.pump();
    await t.tap(reset);
    await t.pump();
    expect(h.ctl.design.face.eyeTilt, 0);
    expect(h.ctl.design.face.eyeY, const FaceDesign().eyeY);
    expect(h.ctl.design.face.eyes, rest.eyes);
  });

  testWidgets('a piercing is put on, given a material, and taken off', (
    t,
  ) async {
    await _pumpCreator(t, cat: face, sub: 2);
    final h = home(t);
    final plain = h.ctl.design.face.browStyle;
    await goToRow(t, h, 'piercing-browStyle');
    h.handlePad(PadButton.right);
    await t.pump();
    expect(browPiercing(h.ctl.design.face.browStyle), isNotNull);
    // The jewel's row comes in under it.
    await goToRow(t, h, 'jewel-browJewel');
    for (var i = 0; i < JewelMaterial.values.length; i++) {
      if (h.ctl.design.face.browJewel?.material == JewelMaterial.gold) break;
      h.handlePad(PadButton.right);
      await t.pump();
    }
    expect(h.ctl.design.face.browJewel?.material, JewelMaterial.gold);
    await goToRow(t, h, 'piercing-browStyle');
    h.handlePad(PadButton.left);
    await t.pump();
    expect(browPiercing(h.ctl.design.face.browStyle), isNull);
    expect(h.ctl.design.face.browStyle, plain);
  });

  testWidgets('trying piercings leaves the brow as it was; one that needs '
      'its own brow gives the old one back when it comes off', (t) async {
    await _pumpCreator(t, cat: face, sub: 2);
    final h = home(t);
    h.ctl.load(
      h.ctl.design.copyWith(
        face: FaceDesign.fromJson({
          ...h.ctl.design.face.toJson(),
          'browStyle': 'bushy',
        }),
      ),
    );
    await t.pump();
    final start = h.ctl.design.toJson();
    await goToRow(t, h, 'piercing-browStyle');

    // Browsed in the grid and left: nothing changed.
    h.handlePad(PadButton.south);
    await t.pump();
    for (var i = 0; i < 6; i++) {
      h.handlePad(PadButton.right);
      await t.pump();
    }
    h.handlePad(PadButton.east);
    await t.pump();
    expect(h.ctl.design.toJson(), start);

    // Stepped through every piercing (some come on a brow of their own)
    // and back to None: the bushy brows again.
    final n = browStyles.where((f) => f.piercing != null).length;
    final seen = <String?>{};
    for (var i = 0; i < n; i++) {
      h.handlePad(PadButton.right);
      await t.pump();
      seen.add(h.ctl.design.face.browStyle);
    }
    expect(seen, contains('thick+browBarbell'));
    expect(seen, contains('bushy+browRing'));
    for (var i = 0; i < n; i++) {
      h.handlePad(PadButton.left);
      await t.pump();
    }
    expect(h.ctl.design.face.browStyle, 'bushy');
    expect(h.ctl.design.kept, isEmpty);
  });

  testWidgets('eyes, brows, nose and mouth each turn off (None first), '
      'and a piercing waits for its part to come back', (t) async {
    for (final (sub, row, key) in [
      (1, 'Eye shape', 'eyes'),
      (2, 'Brow style', 'browStyle'),
      (3, 'Nose', 'noseStyle'),
      (4, 'Mouth', 'mouthStyle'),
    ]) {
      await _pumpCreator(t, cat: face, sub: sub);
      final h = home(t);
      final r = h.panelNav.rows().whereType<ChoiceRow>().firstWhere(
        (x) => x.label == row,
      );
      expect(r.choices.first.label, 'None', reason: row);
      r.choices.first.pick();
      await t.pump();
      expect(t.takeException(), isNull, reason: row);
      expect(h.ctl.design.face.toJson()[key], 'none', reason: row);
      // (Saved and loaded: the same.)
      final j = h.ctl.design.toJson();
      expect(CharacterDesign.fromJson(j).toJson(), j, reason: row);
      expect(CharacterDesign.fromJson(j).validate(), isEmpty, reason: row);
      await t.pumpWidget(const SizedBox());
    }

    // A brow piercing is put aside with the brows, and back with them.
    await _pumpCreator(t, cat: face, sub: 2);
    final h = home(t);
    h.ctl.load(
      h.ctl.design.copyWith(
        face: FaceDesign.fromJson({
          ...h.ctl.design.face.toJson(),
          'browStyle': 'bushy+browRing',
        }),
      ),
    );
    await t.pump();
    ChoiceRow brows() => h.panelNav.rows().whereType<ChoiceRow>().firstWhere(
      (x) => x.label == 'Brow style',
    );
    brows().choices.first.pick();
    await t.pump();
    expect(h.ctl.design.face.browStyle, 'none');
    expect(
      h.panelNav.rows().any((r) => rowKey(r) == 'piercing-browStyle'),
      isFalse,
    );
    brows().choices.firstWhere((c) => c.label == 'Bushy').pick();
    await t.pump();
    expect(h.ctl.design.face.browStyle, 'bushy+browRing');
    expect(h.ctl.design.kept, isEmpty);
  });

  testWidgets('a whole face is one pick, and keeps the colours', (t) async {
    await _pumpCreator(t, cat: face);
    final h = home(t);
    final before = h.ctl.design;
    expect(cursorAt(h).$2, 'Whole face');
    h.handlePad(PadButton.south);
    await t.pump();
    final f = find.text('Sharp').first;
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await t.pump();
    expect(h.ctl.design.face.eyeTilt, 0.6);
    expect(h.ctl.design.colors, before.colors);
    expect(h.ctl.design.face.marks, before.face.marks);
    expect(h.nav.layer, isNull);
  });
  testWidgets('eye layouts: One hides spacing, Three brings its own rows', (
    t,
  ) async {
    await _pumpCreator(t, cat: face, sub: 1);
    final h = home(t);
    bool has(String id) => h.panelNav.rows().any((r) => rowKey(r) == id);
    expect(h.ctl.design.face.eyeLayout, EyeLayout.two);
    expect(has('thirdEye'), isFalse);
    await goToRow(t, h, 'eyeLayout');
    h.handlePad(PadButton.right);
    await t.pump();
    expect(h.ctl.design.face.eyeLayout, EyeLayout.one);
    expect(has('place-eyeGap'), isFalse);
    expect(has('place-eyeTilt'), isFalse);
    h.handlePad(PadButton.right);
    await t.pump();
    expect(h.ctl.design.face.eyeLayout, EyeLayout.three);
    expect(has('place-eyeGap'), isTrue);
    expect(has('thirdEye'), isTrue);
    expect(has('colour-thirdEyeColor'), isTrue);
    await goToRow(t, h, 'thirdEye');
    h.handlePad(PadButton.right);
    await t.pump();
    expect(h.ctl.design.face.thirdEye, isNotNull);
    expect(h.ctl.design.validate(), isEmpty);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());

    // Brows over one eye: a row of their own, for that layout alone.
    await _pumpCreator(t, cat: face, sub: 2);
    final b = home(t);
    bool bHas(String id) => b.panelNav.rows().any((r) => rowKey(r) == id);
    expect(bHas('monoBrow'), isFalse);
    b.ctl.load(
      b.ctl.design.copyWith(
        face: FaceDesign.fromJson({
          ...b.ctl.design.face.toJson(),
          'eyeLayout': 'one',
        }),
      ),
    );
    await t.pump();
    expect(bHas('monoBrow'), isTrue);
    await goToRow(t, b, 'monoBrow');
    b.handlePad(PadButton.right);
    await t.pump();
    expect(b.ctl.design.face.monoBrow, MonoBrow.meeting);
  });
}
