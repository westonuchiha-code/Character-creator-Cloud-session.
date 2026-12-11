import 'dart:async';
import 'dart:io';

import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/render.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'name_answer.dart';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/saves.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('a room goes to the Asset Locker and back as kind room', () {
    final bytes = roomBytes(livingRoomSample);
    expect(isRoomBytes(bytes), isTrue);
    expect(roomFromBytes(bytes), livingRoomSample);
    expect(isRoomBytes('{"kind":"weapon"}'.codeUnits), isFalse);
    expect(
      () => roomFromBytes('{"kind":"ride"}'.codeUnits),
      throwsFormatException,
    );
    final info = AssetInfo(
      id: 'x',
      type: AssetType.preset,
      name: 'Living room',
      extension: 'json',
      app: 'Character Creator',
      created: DateTime(2026),
      extra: const {'kind': RoomDesign.kind},
    );
    expect(isCreation(info), isTrue, reason: 'the Locker picker lists it');
  });

  test('hold, place, pick up, turn and undo', () {
    final c = RoomController();
    final start = c.design;
    c
      ..cursorX = 4
      ..cursorZ = 3
      ..hold('sofa');
    expect(c.cursorSize, (4, 2));
    c.turn(1);
    expect(c.cursorSize, (2, 4));
    expect(c.place(), isTrue);
    expect(c.design.objects.single.turn, 1);
    expect(c.pickUp(), isTrue);
    expect(c.held?.type, 'sofa');
    c.drop();
    expect(c.design.objects, isEmpty);
    c.undo();
    expect(c.design.objects.single.type, 'sofa');
    c.undo();
    expect(c.design, start);
  });

  test('copy what is under the cursor; a wall thing finds its wall', () {
    final c = RoomController(skaterBedroomSample);
    c
      ..cursorX = 3
      ..cursorZ = 3;
    expect(c.under?.type, 'skBeanbag');
    expect(c.duplicate(), isTrue);
    expect(c.held?.type, 'skBeanbag');
    c
      ..cursorX = 0
      ..cursorZ = 6;
    c.moveCursor(1, -1);
    expect(c.place(), isFalse, reason: 'the door needs that space');
    c.drop();
    // A poster put down by the left wall turns to face out from it.
    c
      ..cursorX = 0
      ..cursorZ = 4
      ..hold('skPoster_star');
    expect(c.check?.fits, isFalse, reason: 'the alien sticker hangs there');
    c.moveCursor(0, -4);
    expect(c.check?.fits, isTrue);
    expect(c.place(), isTrue);
    expect(c.design.objects.last.turn, anyOf(0, 1));
  });

  test('a door or window rides the cursor along the walls', () {
    final c = RoomController(
      const RoomDesign(name: 'Doors', width: 10, depth: 8),
    );
    c.holdOpening('porthole');
    c
      ..cursorX = 4
      ..cursorZ = 1;
    c.moveCursor(0, 0);
    expect(c.openingSpot?.wall, RoomWall.back);
    // The room on show has it cut in; the room itself does not yet.
    expect(c.shownDesign.openings.single.style, 'porthole');
    expect(c.design.openings, isEmpty);
    c.turn(1);
    expect(c.heldOpening!.hingeLeft, isFalse);
    expect(c.place(), isTrue);
    final door = c.design.openings.single;
    expect((door.wall, door.at, door.style), (RoomWall.back, 4, 'porthole'));
    // Over by the right wall: a copy goes there.
    c
      ..cursorX = 4
      ..cursorZ = 0;
    expect(c.openingHere?.id, door.id);
    expect(c.duplicate(), isTrue);
    c
      ..cursorX = 9
      ..cursorZ = 3;
    c.moveCursor(0, 0);
    expect(c.place(), isTrue);
    expect(c.design.openings.last.wall, RoomWall.right);
    expect(c.design.openings.last.id, isNot(door.id));
    // Picked up again and moved; put away, it is gone.
    c
      ..cursorX = 4
      ..cursorZ = 0;
    expect(c.pickUp(), isTrue);
    expect(c.design.openings.length, 1);
    c.moveCursor(-2, 0);
    expect(c.place(), isTrue);
    expect(c.design.openings.map((o) => o.at), containsAll([2]));
    // Not on top of another.
    c.holdOpening('shutter');
    c
      ..cursorX = 2
      ..cursorZ = 0;
    c.moveCursor(0, 0);
    expect(c.place(), isFalse);
    c.drop();
    expect(c.heldOpening, isNull);
    // (Undo steps back over the move: picked up, then the copy.)
    c.undo();
    expect(c.design.openings.length, 1);
    c.undo();
    expect(c.design.openings.length, 2);
  });

  test('a refused change says why and changes nothing', () {
    final c = RoomController(livingRoomSample);
    final was = c.design;
    // (The room cannot shrink under its furniture.)
    expect(c.setKeeping(was.copyWith(width: 6), 'No'), isFalse);
    expect(c.problem, 'No');
    expect(c.design, was);
  });
  testWidgets('saving a room asks for a name: not empty, not taken', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('creator_room_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final factory = ModelFactory(inline: true);
    final lib = RoomLibrary(services.storage)..loaded = true;
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            rideLibrary: RideLibrary(services.storage)..loaded = true,
            roomLibrary: lib,
            startSubject: SubjectKind.rooms,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final w = tester.state<RoomHomeState>(find.byType(RoomHome));
    await tester.runAsync(
      () => lib.save(livingRoomSample.copyWith(name: 'Taken')),
    );
    unawaited(w.save());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('askText')), findsOneWidget);
    expect(lib.items.length, 1, reason: 'nothing saved before it is named');
    await answerName(tester, '');
    expect(find.byKey(const Key('askText')), findsOneWidget, reason: 'empty');
    await answerName(tester, 'taken');
    expect(find.byKey(const Key('askText')), findsOneWidget, reason: 'taken');
    await answerName(tester, 'Mine');
    await settleSave(tester, () => lib.items.length == 2);
    expect(lib.items.first.name, 'Mine');
    final id = w.s.savedId!;
    unawaited(w.save());
    await tester.pump(const Duration(milliseconds: 100));
    await answerName(tester, 'Mine');
    await settleSave(tester, () => true);
    expect(lib.items.length, 2);
    expect(w.s.savedId, id);
    unawaited(w.save());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Cancel'));
    await settleSave(tester, () => true);
    expect(lib.items.length, 2);
    expect(tester.takeException(), isNull);
  });
}
