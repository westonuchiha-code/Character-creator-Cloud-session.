// The race tracks' tiled folders (packages/room_kit/WORLD_FORMAT.md), cut
// by the creators' own exporter from their committed designs
// (tool/world_build/designs/<id>.room.json, made by
// tool/world_build/build_test.dart), in the Clean look, each into its own
// folder among the exports, its race beside its map (<id>.track.json: line,
// start, checkpoints). A build tool: the game reads the folders
// through `tiledWorlds` (lib/src/exports/world_source.dart).
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:room_kit/room_kit.dart';

/// The tracks, by their design's and their folder's name.
const raceTracks = [
  'switchback',
  'ridge_run',
  'west_pass',
  'east_pass',
  'rally',
];

/// The times of day beside the day's own files ([exportTrack] told null
/// writes all of them). The demo's clock shows the dusk's again in the
/// morning (`WorldMap.hours`).
const List<String> trackTimes = ['dusk', 'night'];

/// Writes track [id]'s folder into [folder] (`<folder>/<id>/`): its map
/// file is `<id>.world.json`. Answers how many bytes it came to. In parts:
/// ([part]) 1 of n first, which empties the folder, then the others, then
/// [join] for the map. [times]: only those times beside the day's.
/// [only]: those tiles again (`2_1`), into a folder that has them all.
/// The wet films and puddles (`*.wet.*`) are left out, and the map does
/// not name them: the game has no rain.
int exportTrack(
  String id,
  String folder, {
  void Function(String)? log,
  (int, int)? part,
  bool join = false,
  Set<String>? only,
  List<String>? times = trackTimes,
}) {
  final clock = Stopwatch()..start();
  final design = RoomDesign.fromJson(
    (jsonDecode(
      File('tool/world_build/designs/$id.room.json').readAsStringSync(),
    ) as Map).cast(),
  )!;
  final dir = Directory('$folder/$id')..createSync(recursive: true);
  // (What an older export left; the READMEs stay.)
  if (!join && only == null && (part == null || part.$1 == 1)) {
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.md')) f.deleteSync();
    }
  }
  File file(String path) => File('${dir.path}/$path');
  // (The exporter asks for a wet file back to write its other times.)
  final wet = <String, Uint8List>{};
  var bytes = 0;
  exportRoomWorld(
    withTimeOfDay(design, DayTime.day),
    name: id,
    look: FacetLook.clean,
    times: times,
    part: part,
    join: join,
    only: only,
    write: (path, data) {
      if (path.contains('.wet.')) {
        wet[path] = data;
        return;
      }
      if (path == '$id.world.json') data = _dry(data);
      file(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(data);
      bytes += data.length;
    },
    read: (path) => wet[path] ?? file(path).readAsBytesSync(),
  );
  // Its race, for the game (tool/world_build/race_data.dart).
  final race = File('tool/world_build/designs/$id.track.json')
      .readAsBytesSync();
  file('$id.track.json').writeAsBytesSync(race);
  bytes += race.length;
  log?.call(
    '$id: ${(bytes / 1048576).round()} MB, '
    '${(clock.elapsedMilliseconds / 1000).round()} s',
  );
  return bytes;
}

/// [exportTrack] in an isolate of its own, so several run side by side.
Future<int> exportTrackApart(String id, String folder) =>
    Isolate.run(() => exportTrack(id, folder, log: print));

/// A map file without its tiles' wet weather files.
Uint8List _dry(Uint8List map) {
  final j = jsonDecode(utf8.decode(map)) as Map<String, Object?>;
  for (final t in (j['tiles']! as List).cast<Map<String, Object?>>()) {
    t.remove('weather');
  }
  return utf8.encode(jsonEncode(j));
}
