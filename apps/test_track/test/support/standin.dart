// The stand-in world for tests: read from assets/exports/world, written
// there first (tool/standin_world.dart) when it is missing or from an
// older version of the tool. Test files run side by side, so a lock
// file makes only one of them write it.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/roads.dart';
import 'package:test_track/src/world/tiled/tiled_world.dart';

import '../../tool/standin_world.dart';

const standinFolder = 'assets/exports/world';

/// The samples' whole files at every time (a tile's form), written
/// with the stand-in.
const standinFullFolder = 'assets/exports/world_full';

const standinSource = FolderSource(standinFolder);

WorldMap? _map;

/// The stand-in's map file, writing the world first if it is not there.
Future<WorldMap> standinMap() async {
  final ready = _map;
  if (ready != null) return ready;
  final file = File('$standinFolder/$standinName.world.json');
  bool whole() =>
      file.existsSync() &&
      (jsonDecode(file.readAsStringSync()) as Map)['standin'] ==
          standinVersion &&
      Directory(standinFullFolder).existsSync();
  if (!whole()) {
    final lock = File.fromUri(
      Directory.systemTemp.uri.resolve('test_track_standin.lock'),
    ).openSync(mode: FileMode.write);
    try {
      lock.lockSync(FileLock.blockingExclusive);
      if (!whole()) {
        await buildStandinWorld(standinFolder, fullInto: standinFullFolder);
      }
    } finally {
      lock.closeSync();
    }
  }
  return _map = WorldMap.parse(
    file.readAsStringSync(),
    file: '$standinName.world.json',
  );
}

TiledWorld? _ground;

/// The whole stand-in's ground and walls at once (no drawing): every
/// tile read as the game reads it.
Future<TiledWorld> standinGround() async {
  final ready = _ground;
  if (ready != null) return ready;
  final map = await standinMap();
  final world = TiledWorld(map);
  final files = <String, GlbFile>{};
  for (final t in map.tiles) {
    final glb = files[t.file] ??= GlbFile.parse(
      File('$standinFolder/${t.file}').readAsBytesSync(),
    );
    world.add(
      t,
      Area.tile(
        t.id,
        glb,
        worldRoads: readRoads({
          'roads': [for (final s in t.streets) ?map.road(s)],
        }),
        atX: t.atX,
        atZ: t.atZ,
        skidMarks: map.skidMarks,
      ),
    );
  }
  return _ground = world;
}

/// A bigger world made of the stand-in's own files, for tests of size:
/// [columns] by [rows] tiles, the stand-in's tiles repeated (the same
/// files, so nothing new is written but a map file in a temporary
/// folder that links to the stand-in's `tiles/` and `pictures/`). It has
/// no roads. Answers the folder; delete it afterwards.
///
/// [bare]: as a world exported without far tiles and without a time of
/// day (no `far`, `times`, `time` or `timeOfDay`).
Future<Directory> bigWorld(
  int columns,
  int rows, {
  String name = 'big',
  bool bare = false,
}) async {
  final map = await standinMap();
  final raw = map.raw;
  final from = (raw['tiles']! as List).cast<Map<String, Object?>>();
  final size = map.tileSize;
  final wide = columns * size, deep = rows * size;
  final dir = Directory.systemTemp.createTempSync('test_track_big_world');
  final here = Directory(standinFolder).absolute.path;
  for (final sub in const ['tiles', 'pictures', 'far']) {
    Link('${dir.path}/$sub').createSync('$here/$sub');
  }
  for (final f in Directory(here).listSync().whereType<File>()) {
    if (f.path.endsWith('.glb')) {
      Link('${dir.path}/${f.uri.pathSegments.last}').createSync(f.path);
    }
  }
  File('${dir.path}/$name.world.json').writeAsStringSync(
    jsonEncode({
      for (final e in raw.entries)
        if (!bare || (e.key != 'time' && e.key != 'timeOfDay')) e.key: e.value,
      'name': name,
      'size': [wide, deep],
      'columns': columns,
      'rows': rows,
      'roads': <Object?>[],
      // (Every block of 4 x 4 tiles drawn with the stand-in's first
      // block's file: what it shows is beside the point here.)
      'farBlocks': [
        if (!bare && (raw['farBlocks'] as List?)?.isNotEmpty == true)
          for (var r = 0; r * 4 < rows; r++)
            for (var c = 0; c * 4 < columns; c++)
              {
                ...((raw['farBlocks']! as List)[0] as Map<String, Object?>),
                'id': '${c}_$r',
                'at': [
                  (c * 4 + math.min(columns, c * 4 + 4)) / 2 * size - wide / 2,
                  0,
                  (r * 4 + math.min(rows, r * 4 + 4)) / 2 * size - deep / 2,
                ],
                'tiles': [
                  for (var tr = r * 4; tr < math.min(rows, r * 4 + 4); tr++)
                    for (
                      var tc = c * 4;
                      tc < math.min(columns, c * 4 + 4);
                      tc++
                    )
                      '${tc}_$tr',
                ],
              },
      ],
      'tiles': [
        for (var r = 0; r < rows; r++)
          for (var c = 0; c < columns; c++)
            () {
              final t = from[(r % map.rows) * map.columns + c % map.columns];
              final x = (c + 0.5) * size - wide / 2;
              final z = (r + 0.5) * size - deep / 2;
              final box = t['box']! as Map;
              final lo = (box['min']! as List).cast<num>();
              final hi = (box['max']! as List).cast<num>();
              return {
                for (final e in t.entries)
                  if (!bare || (e.key != 'far' && e.key != 'times'))
                    e.key: e.value,
                'id': '${c}_$r',
                'column': c,
                'row': r,
                'at': [x, 0, z],
                'box': {
                  'min': [x - size / 2, lo[1], z - size / 2],
                  'max': [x + size / 2, hi[1], z + size / 2],
                },
                'streets': <Object?>[],
              };
            }(),
      ],
    }),
  );
  return dir;
}
