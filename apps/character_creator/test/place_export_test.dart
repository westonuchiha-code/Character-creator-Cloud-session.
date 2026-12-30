// Whole places (place_export.dart): a dungeon and the apartment building
// written out for a game, then read back the way a game would: the join
// file, every room it names (design and model), and every door leading
// to a door that exists. In the Game pack too, and from the Room
// Creator's menu.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/place_export.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart' hide glbJson;

/// Reads the place in [dir] back as a game would, from its files alone;
/// how many rooms it has.
Future<int> readBack(Directory dir, {bool models = true}) async {
  final joins = [
    for (final f in dir.listSync().whereType<File>())
      if (f.path.endsWith('.building.json')) f,
  ];
  expect(joins, hasLength(1), reason: 'one join file');
  final j = (jsonDecode(joins.single.readAsStringSync()) as Map)
      .cast<String, Object?>();
  expect(j['kind'], 'building');
  expect(j['version'], 1);
  final rooms = <String, RoomDesign>{};
  final names = <String>{};
  for (final r in (j['rooms']! as List).cast<Map>()) {
    final key = r['key'] as String;
    // Its design: a normal room file, the one the Room Creator opens.
    final file = File('${dir.path}/${r['file']}');
    expect(file.existsSync(), isTrue, reason: '${r['file']}');
    final d = roomFromBytes(file.readAsBytesSync());
    expect(d.name, r['name']);
    rooms[key] = d;
    names.add(d.name);
    // Its model: a .glb engine3d loads, a room's.
    final glb = File('${dir.path}/${r['glb']}');
    expect(glb.existsSync(), isTrue, reason: '$key: ${r['glb']}');
    if (models) {
      final bytes = glb.readAsBytesSync();
      final model = await loadGltfModel(bytes);
      expect(model.node.children, isNotEmpty, reason: key);
      final extras = _glbJson(bytes)['extras'] as Map;
      expect(extras['kind'], 'room', reason: key);
    }
  }
  expect(rooms, isNotEmpty);
  // Every level's rooms are rooms of the file.
  for (final f in (j['floors']! as List).cast<Map>()) {
    for (final k in [...?f['rooms'] as List?, ...?f['units'] as List?]) {
      expect(rooms, contains(k));
    }
  }
  // Every link: both ends are a door or a deck that exists in its room.
  bool there(Map end) {
    final d = rooms[end['room']];
    final thing = end['thing'] as String;
    return d != null && (d.opening(thing) != null || d.deck(thing) != null);
  }

  final links = (j['links']! as List).cast<Map>();
  expect(links, isNotEmpty);
  final ends = <String>{};
  for (final l in links) {
    for (final e in [l['a'] as Map, l['b'] as Map]) {
      expect(there(e), isTrue, reason: 'link end $e');
      // (One way through leads to one place.)
      expect(ends.add('${e['room']}/${e['thing']}'), isTrue, reason: '$e');
    }
  }
  for (final e in ((j['outside'] as List?) ?? const []).cast<Map>()) {
    expect(there(e), isTrue, reason: 'way out $e');
    expect(ends.add('${e['room']}/${e['thing']}'), isTrue, reason: '$e');
  }
  // Every room is reached: joined to another, or a way in from outside.
  for (final k in rooms.keys) {
    expect(ends.any((e) => e.startsWith('$k/')), isTrue, reason: 'room $k');
  }
  // Every exit mark leads to a room of the file (none: out to the world).
  for (final d in rooms.values) {
    for (final m in d.marks) {
      if (m.kind == MarkKind.exit && m.to.isNotEmpty) {
        expect(names, contains(m.to), reason: '${d.name}: exit to ${m.to}');
      }
    }
  }
  return rooms.length;
}

Map<String, Object?> _glbJson(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return (jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map)
      .cast<String, Object?>();
}

/// A stand-in for a room's model where the models are not what is
/// checked (a whole building's take minutes).
Future<PlaceRoomFiles> _stub((Map<String, Object?>, int) job) async => (
  glb: Uint8List.fromList([1, 2, 3]),
  companions: const <String, Uint8List>{},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the ready places: Sunny Court and the four dungeons', () {
    expect([for (final b in readyPlaces) b.name], hasLength(5));
    expect({for (final b in readyPlaces) placeFileName(b)}, hasLength(5));
    expect(placeFileName(apartmentBuilding), 'sunny_court.building.json');
    expect(placeFileName(dungeonOf('cave')), 'echo_cave.building.json');
  });

  test('a dungeon exported whole reads back as a game reads it', () async {
    final tmp = await Directory.systemTemp.createTemp('place');
    addTearDown(() => tmp.delete(recursive: true));
    final cave = dungeonOf('cave');
    final seen = <(int, int)>[];
    final folder = await exportPlace(
      IoLockerFs(tmp),
      '',
      cave,
      look: FacetLook.ps1,
      build: (job) async => placeRoomJob(job),
      onProgress: (d, n) => seen.add((d, n)),
    );
    expect(folder, 'Echo Cave');
    expect(seen.last, (cave.rooms.length, cave.rooms.length));
    final dir = Directory('${tmp.path}/$folder');
    expect(await readBack(dir), cave.rooms.length);
    // The join file is the samples' (the same format), each room also
    // naming its model.
    final j = jsonDecode(
      File('${dir.path}/echo_cave.building.json').readAsStringSync(),
    );
    expect(jsonEncode(j), jsonEncode(cave.toJson(glb: true)));
    for (final r in (j['rooms'] as List).cast<Map>()) {
      expect(r['glb'], '${r['key']}.glb');
      r.remove('glb');
    }
    expect(jsonEncode(j), jsonEncode(cave.toJson()));
    // Each room's model is the Room Creator's own export of it.
    final mouth = cave.rooms.first;
    expect(
      File('${dir.path}/${mouth.glbFile}').readAsBytesSync(),
      roomGlbJob((mouth.design.toJson(), FacetLook.ps1.index)),
    );
    // A second export does not write into the first.
    final again = await exportPlace(
      IoLockerFs(tmp),
      '',
      cave,
      look: FacetLook.ps1,
      build: _stub,
    );
    expect(again, 'Echo Cave 2');
  });

  test('every ready place: joins, rooms and doors hold', () async {
    for (final b in readyPlaces) {
      final tmp = await Directory.systemTemp.createTemp('place');
      addTearDown(() => tmp.delete(recursive: true));
      await writePlace(
        IoLockerFs(tmp),
        'p',
        b,
        look: FacetLook.ps1,
        build: _stub,
      );
      expect(
        await readBack(Directory('${tmp.path}/p'), models: false),
        b.rooms.length,
        reason: b.name,
      );
    }
  });

  test('a room changed in the creator goes out in its place', () {
    final cave = dungeonOf('cave');
    final r = cave.rooms.first;
    // Changed, its doors kept: it replaces the place's own.
    final taller = r.design.copyWith(height: r.design.height + 0.5);
    final b = cave.withRoom(taller);
    expect(b.room(r.key)!.design, taller);
    expect(b.rooms.length, cave.rooms.length);
    expect(b.links, cave.links);
    // A door the place goes through taken out: the place's own stays.
    final cut = r.design.copyWith(openings: const []);
    expect(cave.withRoom(cut).room(r.key)!.design, r.design);
    // Not a room of it: unchanged.
    expect(identical(cave.withRoom(startRoom), cave), isTrue);
  });

  test('a place in a game pack: listed, every file there', () async {
    final tmp = await Directory.systemTemp.createTemp('place_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final ruin = dungeonOf('ruin');
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Places',
      things: const [],
      places: [ruin, ruin],
      look: FacetLook.ps1,
      buildRoom: _stub,
    );
    expect(r.failed, isEmpty);
    expect(r.packed, 2);
    final root = Directory('${tmp.path}/${r.folder}');
    final list = jsonDecode(File('${root.path}/pack.json').readAsStringSync());
    final things = (list['things'] as List).cast<Map>();
    expect(things, hasLength(2));
    final t = things.first;
    expect(t['kind'], 'building');
    expect(t['dungeon'], 'ruin');
    expect(t['name'], ruin.name);
    expect(t['file'], 'places/Moss Ruin/moss_ruin.building.json');
    expect(things.last['file'], 'places/Moss Ruin 2/moss_ruin.building.json');
    // The list names every file of the place, with its size.
    final files = (t['files'] as Map).cast<String, int>();
    final onDisk = {
      for (final f in Directory(
        '${root.path}/places/Moss Ruin',
      ).listSync().whereType<File>())
        'places/Moss Ruin/${f.uri.pathSegments.last}': f.lengthSync(),
    };
    expect(files, onDisk);
    expect(files.length, ruin.rooms.length * 2 + 1);
    for (final room in (t['rooms'] as List).cast<Map>()) {
      expect(files, contains(room['room']));
      expect(files, contains(room['file']));
    }
    // And it reads back from the pack as it does on its own.
    expect(
      await readBack(Directory('${root.path}/places/Moss Ruin'), models: false),
      ruin.rooms.length,
    );
  });

  testWidgets('the Room Creator exports a whole place, controller only', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('place_menu_test');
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
    // In a room of the cave, changed a little: the cave is offered first
    // and this room goes out as it is now.
    final cave = dungeonOf('cave');
    final mouth = cave.rooms.first.design;
    home.ctl.load(mouth.copyWith(height: mouth.height + 0.4));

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

    // Start, the Save page, down to Export whole place, A.
    await press(PadButton.start);
    await idle(5);
    expect(find.text('MENU'), findsOneWidget);
    for (
      var p = 0;
      p < 6 && find.text('Export whole place').evaluate().isEmpty;
      p++
    ) {
      await press(PadButton.r1);
      await idle(2);
    }
    expect(find.text('Export whole place'), findsOneWidget);
    for (var i = 0; i < 30 && focusedText() != 'Export whole place'; i++) {
      await press(PadButton.down);
    }
    expect(focusedText(), 'Export whole place');
    await press(PadButton.south);
    await idle(5);
    expect(find.text('EXPORT WHOLE PLACE'), findsOneWidget);
    expect(find.textContaining('Sunny Court'), findsOneWidget);
    expect(focusedText(), startsWith('Echo Cave'));
    await press(PadButton.south);
    final join = File('${out.path}/Echo Cave/echo_cave.building.json');
    // The export takes as long as the machine needs: it is over when the
    // creator says so, and stuck only if no new file comes for minutes.
    Finder says(String t) => find.textContaining('$t ${cave.name}');
    final still = Stopwatch()..start();
    for (
      var files = 0;
      says('Saved').evaluate().isEmpty &&
          says('Could not export').evaluate().isEmpty &&
          still.elapsed < const Duration(minutes: 3);
    ) {
      await idle(1);
      final now = out.listSync(recursive: true).length;
      if (now != files) still.reset();
      files = now;
    }
    expect(says('Could not export'), findsNothing);
    expect(says('Saved'), findsOneWidget);
    expect(join.existsSync(), isTrue);
    expect(tester.takeException(), isNull);
    final made = Directory('${out.path}/Echo Cave');
    expect(await tester.runAsync(() => readBack(made)), cave.rooms.length);
    // The room in hand went out as changed.
    final written = roomFromBytes(
      File('${made.path}/${cave.rooms.first.file}').readAsBytesSync(),
    );
    expect(written.height, closeTo(mouth.height + 0.4, 1e-9));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
