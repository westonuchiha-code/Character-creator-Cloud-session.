// Writes an outdoor area as a world's folder (WORLD_FORMAT.md):
//   flutter test --no-pub tool/world_export_test.dart \
//     --dart-define=AREA="Town streets" --dart-define=TILE=32 \
//     --dart-define=TIME=day --dart-define=TIMES=dusk \
//     --dart-define=OUT=/path/to/folder
// AREA: a sample's name (roomSamples), or FILE: a design's .json file.
// TIME: the time of day to set it to first (the tiles' own; none: as the
// design is). TIMES: the other times to write, with commas (none: all).
// GRID=5: for measuring, the area laid out 5 by 5 times as one area 5
// times as wide (its streets, buildings and objects again in each
// square; an area of 100 m becomes one of 500 m).
// WORLD=208: the tests' plain world that many metres a side instead (hills,
// streets, buildings, trees, water), for measuring.
// Part of a world again, into a folder that has the whole of it (only
// those tiles, their times' and far files and their far blocks are
// written, and the map): TILES=2_1,3_1, or RECT=x0,z0,x1,z1 (the world's
// metres: every tile it touches).
// Several runs at once, each its share of the tiles: PART=1/3, PART=2/3,
// PART=3/3 into the same folder, then JOIN=1 for the map.
// LOOK=clean: the files as for a game that draws them clean (its streets
// far lighter, no small squares for the PS1 look's snapping); none: ps1.
// The same LOOK for every part of one world.
// MERGE=false: every mesh of a tile on its own node.
// STEPS=true: prints when each step of each tile began, and the memory
// in use then.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/world_area.dart';

/// [d] laid out [k] by [k] times as one area (for measuring: bigger than
/// the Room Creator makes yet).
RoomDesign _grid(RoomDesign d, int k) {
  Map<String, Object?> moved(Map<String, Object?> j, int i, int dx, int dz) => {
    ...j,
    'id': '${j['id']}_$i',
    if (j['x'] is num) 'x': (j['x']! as num) + dx,
    if (j['z'] is num) 'z': (j['z']! as num) + dz,
    if (j['points'] case final List points)
      'points': [
        for (final p in points)
          if (p is List)
            [(p[0] as num) + dx, (p[1] as num) + dz, ...p.skip(2)]
          else
            p,
      ],
  };
  final big = RoomDesign(
    name: '${d.name} x$k',
    width: d.width * k,
    depth: d.depth * k,
    floor: d.floor,
    outdoor: true,
  );
  final streets = <RoomStreet>[], buildings = <AreaBuilding>[];
  final objects = <PlacedObject>[];
  for (var r = 0; r < k; r++) {
    for (var c = 0; c < k; c++) {
      final i = r * k + c, dx = c * d.width, dz = r * d.depth;
      for (final s in d.streets) {
        streets.add(RoomStreet.fromJson(moved(s.toJson(), i, dx, dz))!);
      }
      for (final b in d.buildings) {
        buildings.add(AreaBuilding.fromJson(moved(b.toJson(), i, dx, dz))!);
      }
      for (final o in d.objects) {
        objects.add(PlacedObject.fromJson(moved(o.toJson(), i, dx, dz))!);
      }
    }
  }
  return big.copyWith(
    terrain: () => RoomTerrain.flat(big),
    streets: streets,
    buildings: buildings,
    objects: objects,
    backdrop: d.backdrop,
    sky: d.sky,
  );
}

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
    const grid = int.fromEnvironment('GRID', defaultValue: 1);
    if (grid > 1) d = _grid(d, grid);
    const world = int.fromEnvironment('WORLD');
    if (world > 0) d = worldArea(world * 2, world * 2, block: 128);
    const tilesNamed = String.fromEnvironment('TILES');
    const rect = String.fromEnvironment('RECT');
    const partOf = String.fromEnvironment('PART');
    const join = bool.fromEnvironment('JOIN');
    const steps = bool.fromEnvironment('STEPS');
    const look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
    Set<String>? only;
    if (tilesNamed.isNotEmpty) only = tilesNamed.split(',').toSet();
    if (rect.isNotEmpty) {
      final r = [for (final v in rect.split(',')) double.parse(v)];
      only = worldTilesIn(d, tile, RoomRegion(r[0], r[1], r[2], r[3]));
    }
    final part = partOf.isEmpty
        ? null
        : (int.parse(partOf.split('/')[0]), int.parse(partOf.split('/')[1]));

    if (time.isNotEmpty) d = withTimeOfDay(d, DayTime.values.byName(time));
    final dir = Directory(out);
    var files = 0, bytes = 0;
    final sw = Stopwatch()..start();
    final map = exportRoomWorld(
      d,
      tileSize: tile,
      look: FacetLook.values.byName(look),
      times: times.isEmpty ? null : times.split(','),
      write: (path, data) {
        File('${dir.path}/$path')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(data);
        files++;
        bytes += data.length;
      },
      read: (path) => File('${dir.path}/$path').readAsBytesSync(),
      only: only,
      part: part,
      join: join,
      merge: const bool.fromEnvironment('MERGE', defaultValue: true),
      progress: (doing) {
        if (!doing.contains('/') && !doing.startsWith('tile ')) {
          print('${sw.elapsed.inSeconds}s $doing');
        } else if (steps) {
          print(
            '${sw.elapsedMilliseconds} ms $doing '
            '(${ProcessInfo.currentRss ~/ 1048576} MB)',
          );
        }
      },
    );
    if (part != null) {
      print(
        'part ${part.$1} of ${part.$2}: $files files, '
        '${(bytes / 1048576).toStringAsFixed(1)} MB, '
        '${sw.elapsed.inSeconds}s, peak memory '
        '${ProcessInfo.maxRss ~/ 1048576} MB',
      );
      return;
    }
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
