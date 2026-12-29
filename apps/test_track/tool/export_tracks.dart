// The race tracks' tiled folders (packages/room_kit/WORLD_FORMAT.md), cut
// by the creators' own exporter from their committed designs
// (tool/world_build/designs/<id>.room.json, made by
// tool/world_build/build_test.dart), in the Clean look, each into its own
// folder among the exports, its race beside its map (<id>.track.json: line,
// start, checkpoints). A build tool: the game reads the folders
// through `tiledWorlds` (lib/src/exports/world_source.dart).
import 'dart:convert';
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:room_kit/room_kit.dart';

/// The tracks, by their design's and their folder's name.
const raceTracks = ['switchback', 'ridge_run'];

/// The times of day beside the day's own files (null: all of them).
const List<String>? trackTimes = null;

/// Writes track [id]'s folder into [folder] (`<folder>/<id>/`): its map
/// file is `<id>.world.json`. Answers how many bytes it came to.
int exportTrack(String id, String folder, {void Function(String)? log}) {
  final clock = Stopwatch()..start();
  final design = RoomDesign.fromJson(
    (jsonDecode(
      File('tool/world_build/designs/$id.room.json').readAsStringSync(),
    ) as Map).cast(),
  )!;
  final dir = Directory('$folder/$id')..createSync(recursive: true);
  // (What an older export left; the READMEs stay.)
  for (final f in dir.listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.md')) f.deleteSync();
  }
  File file(String path) => File('${dir.path}/$path');
  var bytes = 0;
  exportRoomWorld(
    withTimeOfDay(design, DayTime.day),
    name: id,
    look: FacetLook.clean,
    times: trackTimes,
    write: (path, data) {
      file(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(data);
      bytes += data.length;
    },
    read: (path) => file(path).readAsBytesSync(),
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
