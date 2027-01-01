// The Character Creator (non-anime)'s Face page: whole faces, skin tone,
// eye shape, eyebrows, nose and lips, stepped and picked from their
// pictures, on both bodies: every button changes the face, a choice only
// looked at is not kept, and the body shown (the file read back) has it.
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/realistic/realistic_face.dart';
import 'package:character_creator/src/realistic/realistic_home.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  Future<RealisticHomeState> open(
    WidgetTester tester,
    RealisticSex sex, {
    PadKind? pad,
  }) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('face_page');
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
              start: sex == RealisticSex.male ? null : mainPerson(sex),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final page = tester.state<RealisticHomeState>(find.byType(RealisticHome));
    page.selectPage(realisticPages.indexOf('Face'));
    await tester.pump();
    return page;
  }

  for (final sex in RealisticSex.values) {
    testWidgets('${sex.label}: every button changes the face', (tester) async {
      final page = await open(tester, sex, pad: PadKind.xbox);
      Future<void> press(PadButton b) async {
        expect(page.onPad(b), isTrue, reason: '$b');
        await tester.pump(const Duration(milliseconds: 20));
      }

      Future<void> to(String label) async {
        for (final b in [PadButton.down, PadButton.up]) {
          for (var i = 0; i < 14; i++) {
            if (page.nav.current?.label == label) return;
            await press(b);
          }
        }
        fail('$label is not reached');
      }

      Uint8List look() =>
          RFacePainter.of(page.design.face, sex).picture(RFaceParts.rest);
      const labels = [
        'Face', 'Skin tone', 'Eye shape', 'Eyebrows', 'Nose', 'Lips', //
      ];
      expect([for (final r in page.nav.rows().take(6)) r.label], labels);
      for (final label in labels) {
        await to(label);
        // Stepped.
        final was = look(), before = page.design.face;
        await press(PadButton.left);
        expect(page.design.face, isNot(before), reason: label);
        expect(look(), isNot(orderedEquals(was)), reason: label);

        // From the pictures: looked at, and left.
        final kept = page.design.face;
        await press(PadButton.south);
        expect(page.nav.layer, isNotNull, reason: label);
        expect(find.byType(FaceTile), findsWidgets);
        await press(PadButton.left);
        expect(page.design.face, kept, reason: label);
        expect(page.seen.face, isNot(kept), reason: label);
        await press(PadButton.east);
        expect(page.nav.layer, isNull);
        expect(page.seen.face, kept, reason: label);

        // And chosen.
        await press(PadButton.south);
        await press(PadButton.left);
        final seen = page.seen.face;
        await press(PadButton.south);
        expect(page.design.face, seen, reason: label);
        expect(page.design.face, isNot(kept), reason: label);
        if (page.nav.layer != null) await press(PadButton.east);
      }

      // The rows below are there still, the creature's eyes by a name of
      // their own.
      final rows = [for (final r in page.nav.rows()) r.label];
      expect(rows, containsAll(['Beard', 'Moustache', 'Creature eyes']));
      expect(rows, isNot(contains('Eyes')));

      // The body shown is the file: it has the face chosen.
      final stage = page.stageKey.currentState!;
      for (var i = 0; i < 900; i++) {
        final g = stage.shownGlb;
        if (!stage.busy &&
            g != null &&
            realisticGlbDesign(g)!.face == page.design.face) {
          break;
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(realisticGlbDesign(stage.shownGlb!)!.face, page.design.face);
    });
  }

  testWidgets('the creator opens on the main man', (tester) async {
    final page = await open(tester, RealisticSex.male);
    expect(page.design.toJson(), mainMan().toJson());
  });
}
