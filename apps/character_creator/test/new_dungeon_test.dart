// The Room Creator's "New cave / ruin / sewer / factory" (Load, the
// Dungeons tab): a number is offered, the dungeon it makes is opened at
// its way in and named with the number; the same number makes the same
// dungeon again; it is offered first under Export whole place, and the
// folder written reads back like a game would read it (the join file,
// every room's design and every room's model). All with a controller.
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
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  testWidgets('a new dungeon from a number, made again, exported whole', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(freshDungeons.clear);
    freshDungeons.clear();
    final dir = Directory.systemTemp.createTempSync('new_dungeon_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final out = Directory('${dir.path}/out')..createSync();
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
            rideLibrary: RideLibrary(services.storage)..loaded = true,
            roomLibrary: RoomLibrary(services.storage)..loaded = true,
            startSubject: SubjectKind.rooms,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final home = tester.state<RoomHomeState>(find.byType(RoomHome));
    home.setInputMode(InputMode.pad);
    home.placePlace = () async =>
        (fs: IoLockerFs(out), parent: '', shown: 'out');
    home.nextDungeonNumber = () => 4821;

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

    /// Load, over to the Dungeons tab, onto [tile], A.
    Future<void> pick(String tile) async {
      home.openLoad();
      await idle(4);
      expect(find.text('LOAD'), findsOneWidget);
      for (var i = 0; i < 6 && find.text(tile).evaluate().isEmpty; i++) {
        await press(PadButton.r1);
        await idle(2);
      }
      expect(find.text(tile), findsOneWidget);
      // (The cursor starts on the room in hand, when it is in the list.)
      for (var i = 0; i < 12 && focusedText() != tile; i++) {
        await press(PadButton.left);
      }
      for (var i = 0; i < 12 && focusedText() != tile; i++) {
        await press(PadButton.up);
      }
      for (var i = 0; i < 12 && focusedText() != tile; i++) {
        await press(PadButton.right);
      }
      expect(focusedText(), tile);
      await press(PadButton.south);
      await idle(4);
    }

    // The four kinds are offered; a new sewer: its number is shown, and
    // Start takes it.
    await pick('New sewer');
    expect(find.text('NEW SEWER: ITS NUMBER'), findsOneWidget);
    expect(find.textContaining('4821'), findsWidgets);
    await press(PadButton.start);
    await idle(6);
    expect(tester.takeException(), isNull);
    final b = freshDungeons.single;
    expect(b.dungeon, 'sewer');
    expect(b.seed, 4821);
    expect(b.name, endsWith(' 4821'));
    expect(dungeonProblems(b), isEmpty);
    final first = b.room(b.outside.single.room)!.design;
    expect(home.ctl.design, first);
    expect(find.textContaining('Number 4821 makes it again'), findsOneWidget);

    // The same number again: the same dungeon, not a second one. Its
    // rooms are in the list now, and the four kinds still are.
    await pick('New sewer');
    await press(PadButton.start);
    await idle(6);
    expect(freshDungeons.single, same(b));
    expect(
      jsonEncode(generateDungeon('sewer', seed: 4821).toJson()),
      jsonEncode(b.toJson()),
    );
    home.openLoad();
    await idle(4);
    for (var i = 0; i < 6 && find.text('New cave').evaluate().isEmpty; i++) {
      await press(PadButton.r1);
      await idle(2);
    }
    for (final k in ['cave', 'ruin', 'sewer', 'factory']) {
      expect(find.text('New $k'), findsOneWidget);
    }
    expect(find.textContaining('${b.name}: '), findsWidgets);
    await press(PadButton.east);
    await idle(3);

    // Exported whole: it is offered first; every file reads back.
    home.exportPlace();
    await idle(5);
    expect(find.text('EXPORT WHOLE PLACE'), findsOneWidget);
    expect(focusedText(), startsWith(b.name));
    await press(PadButton.south);
    final folder = Directory('${out.path}/${b.name}');
    File? join;
    for (var i = 0; i < 600 && join == null; i++) {
      await idle(1);
      if (!folder.existsSync()) continue;
      join = folder
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.building.json'))
          .firstOrNull;
    }
    expect(join, isNotNull);
    await idle(3);
    expect(tester.takeException(), isNull);
    final j = jsonDecode(join!.readAsStringSync()) as Map;
    expect(j['dungeon'], 'sewer');
    expect(j['seed'], 4821);
    final rooms = j['rooms'] as List;
    expect(rooms.length, b.rooms.length);
    final keys = <String>{};
    for (final r in rooms.cast<Map>()) {
      final key = r['key'] as String;
      keys.add(key);
      final made = b.room(key)!;
      final design = roomFromBytes(
        File('${folder.path}/${made.file}').readAsBytesSync(),
      );
      expect(design, made.design, reason: key);
      final glb = File('${folder.path}/${r['glb']}').readAsBytesSync();
      expect(String.fromCharCodes(glb.take(4)), 'glTF', reason: key);
    }
    // (Its links name rooms and ways that are in the files.)
    for (final l in (j['links'] as List).cast<Map>()) {
      for (final e in [l['a'], l['b']].cast<Map>()) {
        expect(keys, contains(e['room']));
        final d = b.room(e['room'] as String)!.design;
        expect(
          d.opening(e['thing'] as String) != null ||
              d.deck(e['thing'] as String) != null,
          isTrue,
        );
      }
    }
  });
}
