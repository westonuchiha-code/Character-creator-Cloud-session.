// A whole place for a game (the Room Creator's "Export whole place", and
// the Game pack's "Whole places"): a building or a dungeon of room_kit
// written into one folder as its join file (`<name>.building.json`: which
// room joins which), every room's design (`<key>.room.json`) and every
// room's model as the Room Creator's own export writes it (`<key>.glb`,
// with its skid marks and its other times of day beside it). EXPORTS.md,
// "Whole places".
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:room_kit/room_kit.dart';

import '../exports.dart';
import '../rooms/room_controller.dart'
    show roomCarsJob, roomGlbJob, roomTimesJob;

/// The places the creator has ready: Sunny Court and each dungeon.
List<RoomBuilding> get readyPlaces => roomBuildings;

/// The join file's name of [b] (`sunny_court.building.json`).
String placeFileName(RoomBuilding b) {
  final stem = b.name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return '${stem.isEmpty ? 'place' : stem}.building.json';
}

/// One room's model files: its .glb and what goes beside it, by the
/// suffix that replaces `.glb` (its grounds' skid marks, its other
/// times of day).
typedef PlaceRoomFiles = ({Uint8List glb, Map<String, Uint8List> companions});

/// Builds one room's model files as the Room Creator's "Export 3D
/// model" does (run in the background): the design and the look's index.
PlaceRoomFiles placeRoomJob((Map<String, Object?>, int) job) {
  final glb = roomGlbJob(job);
  return (
    glb: glb,
    companions: {
      ...roomSkidCompanions(glb),
      ...roomTimesJob(job),
      ...roomCarsJob(job),
    },
  );
}

Future<PlaceRoomFiles> placeRoomInBackground((Map<String, Object?>, int) job) =>
    runInBackground(placeRoomJob, job);

/// What [writePlace] wrote: the join file's path, and every file's size
/// in bytes by its path (both under the folder given), and each room's
/// files.
typedef PlaceWritten = ({
  String file,
  Map<String, int> files,
  List<Map<String, Object?>> rooms,
});

/// Writes [b] into [folder] of [fs] (made if need be): the join file
/// (each room naming its `.room.json` and its `.glb`), every room's
/// design and every room's model in [look]. [onProgress] hears each
/// room as it starts (done, of all).
Future<PlaceWritten> writePlace(
  LockerFs fs,
  String folder,
  RoomBuilding b, {
  required FacetLook look,
  Future<PlaceRoomFiles> Function((Map<String, Object?>, int) job) build =
      placeRoomInBackground,
  void Function(int done, int of)? onProgress,
}) async {
  const enc = JsonEncoder.withIndent(' ');
  final files = <String, int>{};
  Future<void> put(String name, List<int> bytes) async {
    await fs.write('$folder/$name', bytes);
    files[name] = bytes.length;
  }

  final rooms = <Map<String, Object?>>[];
  for (final (i, r) in b.rooms.indexed) {
    onProgress?.call(i, b.rooms.length);
    final json = r.design.toJson();
    await put(r.file, utf8.encode(enc.convert(json)));
    final made = await build((json, look.index));
    await put(r.glbFile, made.glb);
    final skids = <Map<String, Object?>>[], times = <Map<String, Object?>>[];
    final cars = <Map<String, Object?>>[];
    for (final e in made.companions.entries) {
      final name = '${r.key}${e.key}';
      await put(name, e.value);
      // (`.skid_<set>.png`, `.car_<object id>.glb`, else `.<time>.glb`.)
      final skid = e.key.startsWith('.skid_');
      final car = e.key.startsWith('.car_');
      (skid
              ? skids
              : car
              ? cars
              : times)
          .add({
            'slot': skid
                ? e.key.substring(6, e.key.length - 4)
                : car
                ? e.key.substring(5, e.key.length - 4)
                : e.key.substring(1, e.key.length - 4),
            'file': name,
            'bytes': e.value.length,
          });
    }
    rooms.add({
      'key': r.key,
      'name': r.design.name,
      'floor': r.floor,
      'role': r.role,
      'room': r.file,
      'file': r.glbFile,
      'bytes': made.glb.length,
      if (skids.isNotEmpty) 'skidMarks': skids,
      if (times.isNotEmpty) 'timesOfDay': times,
      if (cars.isNotEmpty) 'cars': cars,
    });
  }
  onProgress?.call(b.rooms.length, b.rooms.length);
  // (The join file last: a folder that has it is whole.)
  final join = placeFileName(b);
  await put(join, utf8.encode(enc.convert(b.toJson(glb: true))));
  return (file: join, files: files, rooms: rooms);
}

/// A folder name under [parent] not used yet: [name], else `[name] 2`...
Future<String> freePlaceFolder(LockerFs fs, String parent, String name) async {
  final taken = {for (final e in await fs.list(parent)) e.name.toLowerCase()};
  var n = name;
  for (var i = 2; taken.contains(n.toLowerCase()); i++) {
    n = '$name $i';
  }
  return parent.isEmpty ? n : '$parent/$n';
}

/// Exports [b] as a folder of its own named after it under [parent] of
/// [fs] (a number added rather than writing into another); the folder.
Future<String> exportPlace(
  LockerFs fs,
  String parent,
  RoomBuilding b, {
  required FacetLook look,
  Future<PlaceRoomFiles> Function((Map<String, Object?>, int) job) build =
      placeRoomInBackground,
  void Function(int done, int of)? onProgress,
}) async {
  final folder = await freePlaceFolder(
    fs,
    parent,
    Exports.fileName(b.name, 'Place'),
  );
  await writePlace(
    fs,
    folder,
    b,
    look: look,
    build: build,
    onProgress: onProgress,
  );
  return folder;
}
