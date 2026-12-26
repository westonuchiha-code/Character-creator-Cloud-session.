// A room's files in a Game pack are the ones the Room Creator's "Export
// 3D model" writes: its .glb, its grounds' skid marks, its other times
// of day and each car standing in it, the same bytes, each listed in
// pack.json. A whole place writes the same ones. A room with none of
// them lists none.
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
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:room_kit/room_kit.dart';

/// A grass yard at dusk with a wrecked car standing in it.
RoomDesign yardAtDusk() {
  const area = RoomDesign(
    name: 'Scrap Yard',
    floor: 'phGrass',
    outdoor: true,
    width: 40,
    depth: 40,
  );
  final json = sceneryCar(CarKit.presets.first, stage: DamageStage.wrecked);
  final type = carTypeFor(json)!;
  final yard = placeObject(
    area,
    type,
    10,
    12,
    1,
    from: PlacedObject(id: '', type: type, x: 10, z: 12, car: json),
  ).$1!;
  return withTimeOfDay(repairRoom(yard), DayTime.dusk);
}

/// The files in [dir], by name.
Map<String, Uint8List> filesIn(Directory dir) => {
  for (final f in dir.listSync().whereType<File>())
    f.uri.pathSegments.last: f.readAsBytesSync(),
};

/// A .glb or a PNG that reads.
void expectReads(String name, Uint8List bytes) {
  if (name.endsWith('.png')) {
    expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    return;
  }
  expect(name, endsWith('.glb'));
  expect(ByteData.sublistView(bytes).getUint32(8, Endian.little), bytes.length);
  final j = glbJson(bytes);
  expect((j['asset'] as Map)['version'], '2.0', reason: name);
  expect(j['meshes'], isNotEmpty, reason: name);
}

void main() {
  testWidgets('a pack, a whole place and Export 3D model write the same files '
      'for a room', (tester) async {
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
    // Export 3D model, as the menu does it.
    home.ctl.load(yardAtDusk());
    await tester.pump(const Duration(milliseconds: 40));
    final yard = home.ctl.design;
    final carId = roomCars(yard).single.id;
    await tester.runAsync(home.exportGlb);
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.takeException(), isNull);
    final single = filesIn(Exports.folderOverride!);
    // (It has all three kinds beside it.)
    expect(single.keys, contains('Scrap Yard${roomCarSuffix(carId)}'));
    expect(single.keys, contains('Scrap Yard${skidSuffix('turf')}'));
    expect(
      single.keys,
      containsAll([
        'Scrap Yard.glb',
        'Scrap Yard.dawn.glb',
        'Scrap Yard.day.glb',
        'Scrap Yard.night.glb',
      ]),
    );
    single.forEach(expectReads);

    await tester.runAsync(() async {
      final packs = Directory('${dir.path}/packs')..createSync();
      final r = await writeGamePack(
        IoLockerFs(packs),
        parent: '',
        name: 'Yards',
        things: [
          (
            name: 'Scrap Yard',
            kind: 'room',
            design: Uint8List.fromList(roomBytes(yard)),
          ),
        ],
        look: home.s.look,
        build: (j) async => packThingJob(j),
      );
      expect(r.failed, isEmpty);
      final root = '${packs.path}/${r.folder}';
      final packed = filesIn(Directory('$root/rooms'));
      expect(packed.keys.toSet(), single.keys.toSet());
      for (final e in single.entries) {
        expect(packed[e.key]!.length, e.value.length, reason: e.key);
        expect(listEquals(packed[e.key], e.value), isTrue, reason: e.key);
      }

      // pack.json lists every one of them, under its kind.
      final list =
          jsonDecode(File('$root/pack.json').readAsStringSync()) as Map;
      final t = (list['things'] as List).cast<Map>().single;
      expect(t['file'], 'rooms/Scrap Yard.glb');
      expect(t['bytes'], single['Scrap Yard.glb']!.length);
      final listed = <String>{'Scrap Yard.glb'};
      for (final (key, suffix) in [
        ('skidMarks', (String slot) => skidSuffix(slot)),
        ('timesOfDay', (String slot) => '.$slot.glb'),
        ('cars', (String slot) => roomCarSuffix(slot)),
      ]) {
        final files = (t[key] as List).cast<Map>();
        expect(files, isNotEmpty, reason: key);
        for (final f in files) {
          final name = 'Scrap Yard${suffix(f['slot'] as String)}';
          expect(f['file'], 'rooms/$name', reason: key);
          expect(f['bytes'], single[name]!.length, reason: name);
          expect(listed.add(name), isTrue, reason: name);
        }
      }
      expect(listed, single.keys.toSet());
      // (The times it lists are the ones the room's own file names.)
      final tod =
          (glbJson(single['Scrap Yard.glb']!)['extras'] as Map)['timeOfDay']
              as Map;
      expect(
        {for (final f in (t['timesOfDay'] as List).cast<Map>()) f['slot']},
        {
          for (final l in (tod['looks'] as List).cast<Map>())
            for (final s in [l['file'], l['fileLightsOff']])
              if (s is String && s.isNotEmpty) s.substring(1, s.length - 4),
        },
      );

      // A whole place writes the same ones.
      final place = placeRoomJob((yard.toJson(), home.s.look.index));
      expect(
        {'.glb', ...place.companions.keys},
        {for (final n in single.keys) n.substring('Scrap Yard'.length)},
      );
      for (final e in {'.glb': place.glb, ...place.companions}.entries) {
        expect(
          listEquals(e.value, single['Scrap Yard${e.key}']),
          isTrue,
          reason: e.key,
        );
      }
    });
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a room with none of them lists none', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_plain_room');
    addTearDown(() => tmp.delete(recursive: true));
    // (Carpet: a tyre leaves nothing on it.)
    const plain = RoomDesign(
      name: 'Plain',
      width: 6,
      depth: 6,
      floor: 'pkCarpet',
    );
    final want = placeRoomJob((plain.toJson(), FacetLook.ps1.index));
    expect(want.companions, isEmpty);
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Plain',
      things: [
        (
          name: 'Plain',
          kind: 'room',
          design: Uint8List.fromList(roomBytes(plain)),
        ),
      ],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/${r.folder}';
    expect(filesIn(Directory('$root/rooms')).keys, ['Plain.glb']);
    final list = jsonDecode(File('$root/pack.json').readAsStringSync()) as Map;
    final t = (list['things'] as List).cast<Map>().single;
    for (final key in ['skidMarks', 'timesOfDay', 'cars']) {
      expect(t.containsKey(key), isFalse, reason: key);
    }
  });
}
