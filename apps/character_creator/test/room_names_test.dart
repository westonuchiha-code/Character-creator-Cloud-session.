// The Room page's names are read whole: none ends in "..." on a phone
// (upright or on its side), the Retroid or a desktop.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

import 'name_answer.dart';

void main() {
  setUpAll(() async {
    for (final (name, files) in const [
      ('PixelifySans', ['PixelifySans.ttf']),
      ('Barlow', ['Barlow-600.ttf', 'Barlow-700.ttf']),
    ]) {
      final l = FontLoader(name);
      for (final f in files) {
        final b = File('assets/fonts/$f').readAsBytesSync();
        l.addFont(Future.value(ByteData.sublistView(b)));
      }
      await l.load();
    }
  });

  for (final (what, size, dpr) in const [
    ('phone', Size(390, 844), 2.0),
    ('phone on its side', Size(844, 390), 2.0),
    ('Retroid', Size(451, 393), 2.75),
    ('desktop', Size(1280, 800), 1.0),
  ]) {
    testWidgets('$what: the wall styles\' names are whole', (tester) async {
      tester.view.physicalSize = size * dpr;
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('room_names');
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
              startSubject: SubjectKind.rooms,
              startCategory: 0,
              roomController: RoomController(garageSample),
              roomLibrary: RoomLibrary(services.storage)..loaded = true,
            ),
          ),
        ),
      );
      await answerName(tester, '', ask: false);
      final r = tester.state<RoomHomeState>(find.byType(RoomHome));
      final rows = uniqueRows(roomCategories.first.rows(r.roomCtx));
      for (final id in const ['rough', 'crumbled', 'vaulted']) {
        final label = rows.firstWhere((x) => x.id == id).label;
        final name = find.text(label, skipOffstage: false);
        for (var i = 0; i < 40 && name.evaluate().isEmpty; i++) {
          final list = find
              .byType(Scrollable)
              .evaluate()
              .map((e) => (e as StatefulElement).state as ScrollableState);
          for (final s in list) {
            if (s.position.axis == Axis.vertical) {
              s.position.jumpTo(
                (s.position.pixels + 200).clamp(0, s.position.maxScrollExtent),
              );
            }
          }
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(name, findsOneWidget, reason: label);
        final p = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: name,
            matching: find.byType(RichText, skipOffstage: false),
            skipOffstage: false,
          ),
        );
        expect(p.didExceedMaxLines, isFalse, reason: '"$label" at $size');
      }
    });
  }
}
