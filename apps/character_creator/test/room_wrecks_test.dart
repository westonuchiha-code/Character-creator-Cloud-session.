// Wrecked cars as scenery in the Room Creator (Objects, "Wrecked
// cars"): a Car Creator car is picked, is in hand in Place and is put
// down with the controller; the area's exported model has the car's
// file beside it; a game pack lists it under the room; a whole place
// lists it under its room. Each file read back is the car, wrecked.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/place_export.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:room_kit/room_kit.dart' hide glbJson;

Map<String, Object?> glbJson(Uint8List glb) {
  final b = ByteData.sublistView(glb);
  expect(b.getUint32(0, Endian.little), 0x46546C67);
  final len = b.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The file is a Car Creator car with every part's wrecked stage shown.
void expectWreck(Uint8List glb) {
  final j = glbJson(glb);
  final extras = j['extras'] as Map;
  expect(extras['kind'], 'car');
  final parts = ((extras['damage'] as Map)['parts'] as Map).cast<String, Map>();
  expect(parts, isNotEmpty);
  for (final p in parts.values) {
    expect(p['stage'], 'wrecked');
  }
}

RoomDesign scrapYard() {
  const area = RoomDesign(
    name: 'Scrap Yard',
    outdoor: true,
    width: 40,
    depth: 40,
  );
  final json = sceneryCar(CarKit.presets.first, stage: DamageStage.wrecked);
  final type = carTypeFor(json)!;
  return placeObject(
    area,
    type,
    10,
    12,
    1,
    from: PlacedObject(id: '', type: type, x: 10, z: 12, car: json),
  ).$1!;
}

void main() {
  testWidgets('a wrecked car picked, put down and exported, controller only', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('room_wrecks_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    Exports.folderOverride = Directory('${dir.path}/exports');
    Exports.directOverride = true;
    addTearDown(() {
      Exports.folderOverride = null;
      Exports.directOverride = null;
    });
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

    Future<void> idle([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    home.ctl.load(
      const RoomDesign(name: 'Scrap Yard', outdoor: true, width: 40, depth: 40),
    );
    await idle();

    // Objects: every ready-made car is offered as a wreck.
    final objects = roomCategories.firstWhere((c) => c.id == 'objects');
    final row = objects
        .rows(home.roomCtx)
        .whereType<ChoiceRow>()
        .firstWhere((r) => r.id == 'wrecks');
    expect(row.label, 'Wrecked cars');
    expect(row.selectable, isTrue);
    expect(
      [for (final c in row.choices) c.label],
      [for (final c in CarKit.presets) c.name],
    );
    final car = CarKit.presets[1];
    row.choices[1].pick();
    await idle();
    // It is in hand, in Place.
    expect(home.ctl.held?.car?['name'], car.name);
    expect(isCarType(home.ctl.held!.type), isTrue);
    expect(home.ctl.check?.fits, isTrue);
    // A puts it down.
    home.handlePad(PadButton.south);
    await idle(10);
    expect(tester.takeException(), isNull);
    final d = home.ctl.design;
    final placed = roomCars(d).single;
    expect(roomCarDesign(placed.car)!.damage.values.toSet(), {'wrecked'});
    expect(roomCarDesign(placed.car)!.body, CarKit.repair(car).body);
    // (Place names it when the cursor is on it.)
    final place = roomCategories.firstWhere((c) => c.id == 'place');
    home.ctl
      ..cursorX = placed.x
      ..cursorZ = placed.z;
    expect(
      [for (final r in place.rows(home.roomCtx)) r.label]
          .any((l) => l.contains('Wrecked ${car.name}')),
      isTrue,
    );

    // Export 3D model: the car's file beside the area's.
    await tester.runAsync(home.exportGlb);
    await idle(3);
    expect(tester.takeException(), isNull);
    final out = Exports.folderOverride!;
    final glb = File('${out.path}/Scrap Yard.glb').readAsBytesSync();
    final node = (glbJson(glb)['nodes'] as List).cast<Map>().firstWhere(
      (n) => n['name'] == 'obj_${placed.id}',
    );
    final said = (node['extras'] as Map)['car'] as Map;
    final file = File('${out.path}/Scrap Yard${said['suffix']}');
    expect(file.existsSync(), isTrue);
    expectWreck(file.readAsBytesSync());
  });

  test('in a game pack: listed under its room, the file there', () async {
    final tmp = await Directory.systemTemp.createTemp('wreck_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final yard = scrapYard();
    final id = roomCars(yard).single.id;
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Wrecks',
      things: [
        (
          name: 'Scrap Yard',
          kind: 'room',
          design: Uint8List.fromList(roomBytes(yard)),
        ),
        (
          name: 'Hall',
          kind: 'room',
          design: Uint8List.fromList(roomBytes(startRoom)),
        ),
      ],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/${r.folder}';
    final list = jsonDecode(File('$root/pack.json').readAsStringSync()) as Map;
    final things = (list['things'] as List).cast<Map>();
    final t = things.firstWhere((t) => t['name'] == 'Scrap Yard');
    final cars = (t['cars'] as List).cast<Map>();
    expect(cars, hasLength(1));
    expect(cars.single['slot'], id);
    final glbPath = t['file'] as String;
    expect(
      cars.single['file'],
      '${glbPath.substring(0, glbPath.length - 4)}${roomCarSuffix(id)}',
    );
    final f = File('$root/${cars.single['file']}');
    expect(f.lengthSync(), cars.single['bytes']);
    expectWreck(f.readAsBytesSync());
    // (A room with no car: as before.)
    final hall = things.firstWhere((t) => t['name'] == 'Hall');
    expect(hall.containsKey('cars'), isFalse);
  });

  test('in a whole place: listed under its room, the file there', () async {
    final tmp = await Directory.systemTemp.createTemp('wreck_place');
    addTearDown(() => tmp.delete(recursive: true));
    final yard = scrapYard();
    final id = roomCars(yard).single.id;
    final b = RoomBuilding(
      name: 'Scrap Yard',
      seed: 1,
      links: const [],
      rooms: [
        BuildingRoom(
          key: 'yard',
          floor: 0,
          role: 'yard',
          design: yard,
          x: 0,
          z: 0,
        ),
      ],
    );
    final w = await writePlace(
      IoLockerFs(tmp),
      'place',
      b,
      look: FacetLook.ps1,
      build: (j) async => placeRoomJob(j),
    );
    final room = w.rooms.single;
    final cars = (room['cars'] as List).cast<Map>();
    expect(cars.single['slot'], id);
    expect(cars.single['file'], 'yard${roomCarSuffix(id)}');
    expect(w.files[cars.single['file']], cars.single['bytes']);
    expectWreck(File('${tmp.path}/place/yard.car_$id.glb').readAsBytesSync());
    // (The room's design in the place has the car in it.)
    final read = roomFromBytes(
      File('${tmp.path}/place/yard.room.json').readAsBytesSync(),
    );
    expect(read, yard);
  });

  test('a place in a game pack: every file its rooms list is there', () async {
    final tmp = await Directory.systemTemp.createTemp('wreck_place_pack');
    addTearDown(() => tmp.delete(recursive: true));
    // (With skid marks and other times of day too: all three lists.)
    final yard = withTimeOfDay(
      scrapYard().copyWith(floor: 'phGrass'),
      DayTime.dusk,
    );
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Places',
      things: const [],
      places: [
        RoomBuilding(
          name: 'Yard',
          seed: 1,
          links: const [],
          rooms: [
            BuildingRoom(
              key: 'yard',
              floor: 0,
              role: 'yard',
              design: yard,
              x: 0,
              z: 0,
            ),
          ],
        ),
      ],
      look: FacetLook.ps1,
      buildRoom: (j) async => placeRoomJob(j),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/${r.folder}';
    final list = jsonDecode(File('$root/pack.json').readAsStringSync()) as Map;
    final place = (list['things'] as List).cast<Map>().single;
    final room = (place['rooms'] as List).cast<Map>().single;
    for (final k in ['room', 'file']) {
      expect(File('$root/${room[k]}').existsSync(), isTrue, reason: k);
    }
    for (final k in ['skidMarks', 'timesOfDay', 'cars']) {
      final files = (room[k] as List).cast<Map>();
      expect(files, isNotEmpty, reason: k);
      for (final f in files) {
        final on = File('$root/${f['file']}');
        expect(on.existsSync(), isTrue, reason: '$k: ${f['file']}');
        expect(on.lengthSync(), f['bytes']);
      }
    }
  });
}
