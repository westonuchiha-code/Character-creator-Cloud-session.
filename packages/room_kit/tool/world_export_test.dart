// Writes an outdoor area as a world's folder (WORLD_FORMAT.md):
//   flutter test --no-pub tool/world_export_test.dart \
//     --dart-define=AREA="Town streets" --dart-define=TILE=32 \
//     --dart-define=TIME=day --dart-define=TIMES=dusk \
//     --dart-define=OUT=/path/to/folder
// AREA: a sample's name (roomSamples), or FILE: a design's .json file.
// TIME: the time of day to set it to first (the tiles' own; none: as the
// design is). TIMES: the other times to write, with commas (none: all).
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('writes a world', () {
    const area = String.fromEnvironment('AREA', defaultValue: 'Town streets');
    const file = String.fromEnvironment('FILE');
    const out = String.fromEnvironment('OUT');
    const time = String.fromEnvironment('TIME');
    const times = String.fromEnvironment('TIMES');
    const tile = int.fromEnvironment('TILE', defaultValue: worldTileSize);
    if (out.isEmpty) fail('OUT=<folder> is needed');
    var d = file.isNotEmpty
        ? RoomDesign.fromJson(
            jsonDecode(File(file).readAsStringSync()) as Map<String, Object?>,
          )!
        : roomSamples.firstWhere((s) => s.name == area);
    if (time.isNotEmpty) d = withTimeOfDay(d, DayTime.values.byName(time));
    final dir = Directory(out);
    var files = 0, bytes = 0;
    final sw = Stopwatch()..start();
    final map = exportRoomWorld(
      d,
      tileSize: tile,
      times: times.isEmpty ? null : times.split(','),
      write: (path, data) {
        File('${dir.path}/$path')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(data);
        files++;
        bytes += data.length;
      },
      read: (path) => File('${dir.path}/$path').readAsBytesSync(),
      progress: (doing) {
        if (!doing.contains('/') && !doing.startsWith('tile ')) {
          print('${sw.elapsed.inSeconds}s $doing');
        }
      },
    );
    final tiles = (map['tiles']! as List).cast<Map>();
    final tris = [for (final t in tiles) t['triangles'] as int]..sort();
    print(
      '${d.name}: ${map['columns']} x ${map['rows']} tiles of ${map['tileSize']} m, '
      '$files files, ${(bytes / 1048576).toStringAsFixed(1)} MB, '
      '${(map['pictures']! as Map).length} pictures, '
      'triangles a tile ${tris.first}..${tris.last}, '
      '${sw.elapsed.inSeconds}s, peak memory ${ProcessInfo.maxRss ~/ 1048576} MB',
    );
  }, timeout: Timeout.none);
}
