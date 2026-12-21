// Walk mode with a controller only: Start, down to Walk around, A; who
// walks picked with A; the left stick walks (and the wall stops them);
// A opens the door in reach, A sits on the chair, B stands up, B goes
// back to editing with the room as it was but for the door's state. The
// saved characters are only read.
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _room() {
  var d = const RoomDesign(
    name: 'Walk test',
    width: 10,
    depth: 8,
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 3,
      ),
    ],
  );
  for (final (type, x, z) in const [('chair', 6, 2), ('floorLamp', 8, 6)]) {
    d = placeObject(d, type, x, z, 0).$1!;
  }
  return d;
}

void main() {
  testWidgets('walk mode, controller only', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('creator_walk_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final factory = ModelFactory(inline: true);
    final characters = CharacterLibrary(services.storage)..loaded = true;
    // (An owner's character: walk mode only reads it.)
    await tester.runAsync(
      () => characters.save(keiDesign.copyWith(name: 'Owner made')),
    );
    String savedNow() =>
        jsonEncode([for (final c in characters.items) c.toJson()]);
    final before = savedNow();
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: characters,
            rideLibrary: RideLibrary(services.storage)..loaded = true,
            roomLibrary: RoomLibrary(services.storage)..loaded = true,
            startSubject: SubjectKind.rooms,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final home = tester.state<RoomHomeState>(find.byType(RoomHome));
    home.ctl.load(_room());
    final start = home.ctl.design;

    Future<void> idle([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    Future<void> press(PadButton b) async {
      home.handlePad(b);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
    }

    /// [seconds] of frames.
    Future<void> frames(double seconds) async {
      for (var i = 0; i < seconds * 25; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    String? focusedText() {
      final c = FocusManager.instance.primaryFocus?.context;
      if (c == null) return null;
      String? t;
      void look(Element e) {
        if (t != null) return;
        if (e.widget is Text) t = (e.widget as Text).data;
        e.visitChildren(look);
      }

      (c as Element).visitChildren(look);
      return t;
    }

    // Start, down to Walk around, A.
    await press(PadButton.start);
    await idle(5);
    expect(find.text('MENU'), findsOneWidget);
    for (var i = 0; i < 30 && focusedText() != 'Walk around'; i++) {
      await press(PadButton.down);
    }
    expect(focusedText(), 'Walk around');
    await press(PadButton.south);
    await idle(5);
    // Who walks: the ready-made ones first; RB shows My characters.
    expect(find.text('WHO WALKS?'), findsOneWidget);
    await press(PadButton.r1);
    await idle(2);
    expect(find.text('Owner made'), findsWidgets);
    await press(PadButton.l1);
    await idle(2);
    await press(PadButton.south);
    for (var i = 0; i < 300 && !(home.walk?.ready ?? false); i++) {
      await idle(1);
    }
    final w = home.walk!;
    expect(w.ready, isTrue);
    expect(w.who.name, 'Juno');
    expect(find.byType(RoomWalkStage), findsOneWidget);
    expect(find.text('WALK · Juno · Walk test'), findsOneWidget);

    // The left stick walks; the left wall stops them.
    final x0 = w.x, z0 = w.z;
    w.cameraBehind();
    home.walkStick = (mx: 0, my: 1, run: false);
    await frames(1);
    expect((w.x - x0).abs() + (w.z - z0).abs(), greaterThan(0.5));
    home.walkStick = (mx: 0, my: 0, run: false);
    w
      ..facing = -1.5708
      ..cameraBehind();
    // (Across the room, clear of the chair.)
    w
      ..x = 1.5
      ..z = 0.6;
    home.walkStick = (mx: 0, my: 1, run: true);
    await frames(3);
    home.walkStick = (mx: 0, my: 0, run: false);
    await frames(0.2);
    final wall = -start.widthM / 2;
    expect(w.x, greaterThanOrEqualTo(wall + WalkMap.radius - 1e-6));
    expect(w.x, lessThan(wall + 0.5), reason: 'walked up to the wall');

    // At the door: A opens it.
    final (dx, dz) = start.cellCentre(0, 4);
    w
      ..x = dx + 0.1
      ..z = dz - 0.25
      ..facing = -1.5708;
    await frames(0.2);
    expect(w.focus, 'door1');
    expect(find.text('Open the door'), findsWidgets, reason: 'the prompt');
    await press(PadButton.south);
    await frames(0.6);
    expect(valueOf(w.design, 'door1'), 'open');
    expect(find.text('Close the door'), findsWidgets);

    // At the chair: A sits, B stands up.
    final chair = start.objects.firstWhere((o) => o.type == 'chair');
    final (cx, cz) = start.cellCentre(chair.x, chair.z);
    w
      ..x = cx
      ..z = cz + 0.6
      ..facing = 3.1416;
    await frames(0.2);
    expect(w.focus, chair.id);
    expect(find.text('Sit on the chair'), findsWidgets);
    await press(PadButton.south);
    await frames(2.6);
    expect(w.pose, WalkPose.seated);
    expect(w.seat, (chair.id, 0));
    expect(w.facing, closeTo(0, 1e-6), reason: "the chair's way");
    expect(find.text('Stand up'), findsWidgets);
    await press(PadButton.east);
    await frames(2);
    expect(w.pose, WalkPose.standing);
    expect(WalkMap(start).fits(w.x, w.z, w.y), isTrue, reason: 'off the chair');

    // B: back to editing, the room as it was but for the door.
    await press(PadButton.east);
    await idle(3);
    expect(home.walk, isNull);
    expect(find.byType(RoomWalkStage), findsNothing);
    final after = home.ctl.design;
    expect(valueOf(after, 'door1'), 'open');
    expect(withValue(after, 'door1', 'closed'), start);
    expect(home.ctl.canUndo, isTrue);
    expect(padScopes, isEmpty);
    expect(savedNow(), before, reason: 'the saved characters untouched');
    expect(characters.items.single.name, 'Owner made');
    expect(tester.takeException(), isNull);
  });
}
