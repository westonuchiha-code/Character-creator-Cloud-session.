/// A big outdoor area as a world's files (WORLD_FORMAT.md): a map file,
/// its tiles cut from the one built area along the grid's lines
/// (world_cut.dart), every picture once, the backdrop and the sky once,
/// and each other time of day as only what it changes in each file.
///
/// The area is built whole, once a time of day, and its tiles are cut
/// from that: what runs over an edge (land, roads, lines, kerbs, rails,
/// water, bridges, wires) is cut on it, and a thing (an object, a
/// building, a puddle, a mark) is whole in the tile its middle is in.
/// One tile's file is made at a time and handed to [WorldWrite].
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, argbToPng;
import 'package:engine3d/engine3d.dart';

import 'arena_data.dart';
import 'build.dart';
import 'design.dart';
import 'catalogue.dart';
import 'finishes.dart';
import 'glb_export.dart';
import 'mesh_tags.dart';
import 'rail_export.dart';
import 'region.dart';
import 'road_stunts.dart';
import 'rules.dart';
import 'skid_grounds.dart';
import 'street_merge.dart';
import 'time_of_day.dart';
import 'world_cut.dart';
import 'world_far.dart';

part 'world_view.dart';

/// Writes one file of a world: its path in the world's folder
/// (`tiles/2_1.glb`) and its bytes.
typedef WorldWrite = void Function(String path, Uint8List bytes);

/// Reads back a file [WorldWrite] was given.
typedef WorldRead = Uint8List Function(String path);

/// The default side of a tile, metres.
const worldTileSize = 96;

/// The version of the world files written.
const worldVersion = 1;

/// The parts of an area that are in a world's folder once, not in its
/// tiles: the far backdrop, the sky, the open sea past the area's edge,
/// and the loose pieces fences and
/// closed roads throw (hidden; a game copies them).
const _onceFiles = {
  'area_backdrop': 'backdrop',
  'area_sky': 'sky',
  'area_sea': 'sea',
  'area_sea_shore': 'sea',
  'area_sea_foam': 'sea',
  'area_sea_far': 'sea',
  'fence_pieces': 'pieces',
  'closure_pieces': 'pieces',
  'break_pieces': 'pieces',
  'arena_pieces': 'pieces',
  'rail_pieces': 'pieces',
};

/// [d] (outdoors) as a world's files, each handed to [write]: the tiles
/// ([tileSize] metres a side), the pictures, the backdrop, the sky, each
/// other time of day's files when [d] has a time set ([times]: only
/// those, by their names in the map file, `dusk`, `dawn.lightsoff`;
/// null: all), and last the map file, `<name>.world.json` ([name]: the
/// area's own), which it returns. [read] gives back a file written (a
/// time's file is worked out from its tile's own). [progress]: told what
/// it is doing. [weatherApart] false: a tile's wet films and puddles in
/// the tile's own file, as an area's .glb has them, not in a file of
/// their own beside it. [merge] false: every mesh of a tile on its own
/// node, as an area's .glb has them ([worldTileMerged]).
Map<String, Object?> exportRoomWorld(
  RoomDesign d, {
  required WorldWrite write,
  required WorldRead read,
  int tileSize = worldTileSize,
  FacetLook look = FacetLook.ps1,
  List<String>? times,
  String? name,
  void Function(String doing)? progress,
  Set<String>? only,
  (int, int)? part,
  bool join = false,
  bool weatherApart = true,
  bool merge = true,
}) {
  if (!d.outdoor) throw ArgumentError('a world is an outdoor area');
  // (Its roads' land once, for every tile, time and list alike; the design
  // file is the area as it was given.)
  final given = d;
  d = withRoadLand(d);
  final grid = WorldGrid(d.widthM, d.depthM, tileSize.toDouble());
  final pictures = _Pictures(write);
  final say = progress ?? (_) {};

  final area = _Area(d);
  final big = d.limits.big;
  final tiles = <Map<String, Object?>>[
    for (var i = 0; i < grid.count; i++)
      {
        'id': grid.id(i),
        'column': grid.columnOf(i),
        'row': grid.rowOf(i),
        'at': [grid.at(i).x, 0, grid.at(i).z],
      },
  ];
  var once = <String, Map<String, Object?>>{};
  final materials = <String>{};
  final mapName = name ?? d.name;

  // What is exported in this run: every tile, or the tiles [only] names,
  // or this run's share of them ([part]: one of several runs at once,
  // each with whole far blocks), or none ([join]: only the map, from
  // what the runs before left).
  final blockGrid = farBlockGrid(grid);
  int blockOf(int i) => blockGrid.index(
    grid.columnOf(i) ~/ farBlockTiles,
    grid.rowOf(i) ~/ farBlockTiles,
  );
  if (only != null) {
    final known = {for (var i = 0; i < grid.count; i++) grid.id(i)};
    if (only.difference(known) case final not when not.isNotEmpty) {
      throw ArgumentError('no such tiles: ${not.join(', ')}');
    }
  }
  bool mine(int i) =>
      !join &&
      (only == null || only.contains(grid.id(i))) &&
      (part == null || blockOf(i) % part.$2 == part.$1 - 1);
  final whole = !join && only == null && part == null;

  // What a run leaves beside the world for the runs after it (`work/`,
  // the exporter's own: a game does not need it): each tile's entry of
  // the map with its materials and pictures, what its far version was
  // made from, each far block's entry, the files there are once.
  Object? hadJson(String path) {
    final Uint8List bytes;
    try {
      bytes = read(path);
    } on Object {
      return null;
    }
    return jsonDecode(utf8.decode(bytes));
  }

  void writeJson(String path, Object? v) =>
      write(path, Uint8List.fromList(utf8.encode(jsonEncode(v))));
  Map<String, Object?> infoOf(Iterable<String> names) => {
    for (final n in names.toList()..sort()) n: pictures.all[n],
  };
  final tileMaterials = <int, Set<String>>{};
  final tilePictures = <int, Set<String>>{};
  void keepTile(int i) => writeJson('work/tiles/${grid.id(i)}.json', {
    'tileSize': tileSize,
    'entry': tiles[i],
    'materials': tileMaterials[i]!.toList()..sort(),
    'pictures': infoOf(tilePictures[i]!),
  });
  final timeJson = timeOfDayJson(d);
  // (The other times to write: each one's name, the area at it, and
  // whether its lights are on.)
  final others = <(String, RoomDesign, bool)>[];
  if (timeJson != null) {
    for (final l in (timeJson['looks']! as List).cast<Map<String, Object?>>()) {
      final t = DayTime.values.byName(l['name']! as String);
      for (final (key, on, off) in [
        ('file', t.lightsOn, false),
        ('fileLightsOff', false, true),
      ]) {
        final suffix = l[key];
        if (suffix is! String || suffix.isEmpty) continue;
        final time = off ? '${t.name}.lightsoff' : t.name;
        if (times != null && !times.contains(time)) continue;
        others.add((time, withTimeOfDay(d, t, lightsOn: on), on));
      }
    }
  }

  // A tile's own file, at the time the area is set to.
  void tile(_World w, int i) {
    pictures.used.clear();
    final (built, box) = w.tile(i, pictures, wet: weatherApart ? false : null)!;
    final glb = merge ? worldTileMerged(built) : built;
    final json = glbJson(glb);
    final extras = json['extras']! as Map;
    tileMaterials[i] = {
      for (final m in json['materials']! as List) (m as Map)['name']! as String,
    };
    (tilePictures[i] = {}).addAll(pictures.used);
    final file = 'tiles/${grid.id(i)}.glb';
    write(file, glb);
    final c = grid.columnOf(i), r = grid.rowOf(i);
    tiles[i].addAll({
      'box': box,
      'file': file,
      'bytes': glb.length,
      'triangles': extras['triangles'],
      'pictures': pictures.used.toList(),
      if (_groundOf(grid, i) case final own?) 'ground': own,
      'streets': area.streetsIn(grid, i),
      'neighbours': {
        if (c > 0) 'left': grid.id(grid.index(c - 1, r)),
        if (c < grid.columns - 1) 'right': grid.id(grid.index(c + 1, r)),
        if (r > 0) 'back': grid.id(grid.index(c, r - 1)),
        if (r < grid.rows - 1) 'front': grid.id(grid.index(c, r + 1)),
      },
    });
    if (!weatherApart) return;
    // (Its wet films and puddles: a file of their own beside it, for a
    // game that has rain.)
    pictures.used.clear();
    final wet = w.tile(i, pictures, wet: true)?.$1;
    if (wet == null) return;
    final wetFile = 'tiles/${grid.id(i)}.wet.glb';
    write(wetFile, wet);
    tilePictures[i]!.addAll(pictures.used);
    tiles[i]['weather'] = {
      'wet': {
        'file': wetFile,
        'bytes': wet.length,
        'triangles': _trianglesIn(glbJson(wet)),
        'pictures': pictures.used.toList(),
      },
    };
  }

  // The files there are once, at the time the area is set to.
  final oncePictures = <String>{};
  void onceFiles(_World w) {
    for (final file in {..._onceFiles.values}) {
      pictures.used.clear();
      final glb = w.once(file, pictures);
      if (glb == null) continue;
      write('$file.glb', glb);
      once[file] = {
        'file': '$file.glb',
        'bytes': glb.length,
        'triangles': (glbJson(glb)['extras']! as Map)['triangles'],
        'pictures': pictures.used.toList(),
      };
      oncePictures.addAll(pictures.used);
    }
  }

  // The file at [path] at another time, [full] its whole .glb then: as
  // only what differs from the one written.
  void other(
    String path,
    Map<String, Object?> entry,
    Uint8List full,
    String time,
    bool on, {
    bool block = false,
  }) {
    final base = '$path.glb';
    final has = {...(entry['pictures']! as List).cast<String>()};
    final changes = worldTimeFile(
      read(base),
      full,
      time: time,
      lightsOn: on,
      base: base.split('/').last,
      tile: path.startsWith('tiles/')
          ? path.substring(6).split('.').first
          : null,
    );
    final file = '$path.$time.glb';
    write(file, changes);
    final more = pictures.used.difference(has);
    ((entry['times'] ??= <String, Object?>{}) as Map)[time] = {
      'file': file,
      'bytes': changes.length,
      if (block) 'triangles': (glbJson(full)['extras']! as Map)['triangles'],
      if (more.isNotEmpty || block) 'pictures': more.toList(),
    };
  }

  // A tile's far version, at the time [w] is built at ([time] null: the
  // area's own, the far file itself; else that time's as what differs).
  final bits = <String?, List<FarBits?>>{};
  void farTile(_World w, int i, [String? time, bool on = false]) {
    pictures.used.clear();
    final far = w.far(i);
    (bits[time] ??= List.filled(grid.count, null))[i] = far.bits;
    writeJson('work/bits/${grid.id(i)}.${time ?? 'own'}.json', {
      'tileSize': tileSize,
      ...far.bits.toJson(),
    });
    final glb = w.farGlb(i, far.parts, pictures);
    tilePictures[i]!.addAll(pictures.used);
    final path = 'tiles/${grid.id(i)}.far';
    if (time != null) {
      other(path, tiles[i]['far']! as Map<String, Object?>, glb, time, on);
      return;
    }
    write('$path.glb', glb);
    tiles[i]['far'] = <String, Object?>{
      'file': '$path.glb',
      'bytes': glb.length,
      'triangles': (glbJson(glb)['extras']! as Map)['triangles'],
      'pictures': pictures.used.toList(),
    };
  }

  // The far blocks: each from its tiles' far versions, at every time.
  FarBits bitsOf(String? time, int i) {
    if (bits[time]?[i] case final b?) return b;
    final path = 'work/bits/${grid.id(i)}.${time ?? 'own'}.json';
    final j = hadJson(path);
    if (j is! Map<String, Object?> || j['tileSize'] != tileSize) {
      throw StateError(
        'tile ${grid.id(i)} has not been exported yet ($path): '
        'export the whole world first',
      );
    }
    return (bits[time] ??= List.filled(grid.count, null))[i] = FarBits.fromJson(
      j,
    );
  }

  final blockLights = Map<RoomDesign, List<RoomLight>>.identity();
  void blocks() {
    for (var b = 0; b < blockGrid.count; b++) {
      final c0 = blockGrid.columnOf(b) * farBlockTiles;
      final r0 = blockGrid.rowOf(b) * farBlockTiles;
      final own = [
        for (var r = r0; r < r0 + farBlockTiles && r < grid.rows; r++)
          for (var c = c0; c < c0 + farBlockTiles && c < grid.columns; c++)
            grid.index(c, r),
      ];
      if (!own.any(mine)) continue;
      say('far block ${blockGrid.id(b)}');
      final seen = <String>{};
      final at = blockGrid.at(b);
      final path = 'far/${blockGrid.id(b)}';
      // (The lamps that reach it, as its tiles have them.)
      final (x0, z0, x1, z1) = blockGrid.box(b);
      final spread = farBlockSpread(grid.tileSize);
      List<RoomLight> lightsOf(RoomDesign design) => [
        for (final l in blockLights[design] ??= worldLights(design))
          if (math.max(x0 - l.position.x, l.position.x - x1) <=
                  4 * l.tag.range + spread &&
              math.max(z0 - l.position.z, l.position.z - z1) <=
                  4 * l.tag.range + spread)
            l,
      ];
      Uint8List glbAt(String? time, RoomDesign design) {
        pictures.used.clear();
        return _farBlockGlb(
          design,
          look,
          blockGrid.id(b),
          at,
          [for (final i in own) grid.id(i)],
          lightsOf(design),
          spread,
          buildFarBlock(
            tiles: [for (final i in own) (bitsOf(time, i), grid.at(i) - at)],
            textures: const {},
            step: grid.tileSize / farCells,
            roads: area.farRoads.coarse == null
                ? null
                : cutMesh(area.farRoads.coarse!, blockGrid, only: b)[b],
            decks: area.farDecks.coarse == null ? null : area.farDecks,
            deck: area.farDecks.coarse == null
                ? null
                : cutMesh(area.farDecks.coarse!, blockGrid, only: b)[b],
          ),
          pictures,
        );
      }

      final glb = glbAt(null, d);
      write('$path.glb', glb);
      final entry = <String, Object?>{
        'id': blockGrid.id(b),
        'file': '$path.glb',
        'bytes': glb.length,
        'triangles': (glbJson(glb)['extras']! as Map)['triangles'],
        'at': [at.x, 0, at.z],
        'tiles': [for (final i in own) grid.id(i)],
        'pictures': pictures.used.toList(),
      };
      seen.addAll(pictures.used);
      for (final (time, design, on) in others) {
        other(path, entry, glbAt(time, design), time, on, block: true);
        seen.addAll(pictures.used);
      }
      writeJson('work/blocks/${blockGrid.id(b)}.json', {
        'tileSize': tileSize,
        'entry': entry,
        'pictures': infoOf(seen),
      });
    }
  }

  void otherTile(_World w, int i, String time, bool on) {
    pictures.used.clear();
    final wet = (tiles[i]['weather'] as Map?)?['wet'] as Map<String, Object?>?;
    other(
      'tiles/${grid.id(i)}',
      tiles[i],
      () {
        final built = w.tile(i, pictures, wet: weatherApart ? false : null)!.$1;
        return merge ? worldTileMerged(built) : built;
      }(),
      time,
      on,
    );
    tilePictures[i]!.addAll(pictures.used);
    if (wet == null) return;
    pictures.used.clear();
    other(
      'tiles/${grid.id(i)}.wet',
      wet,
      w.tile(i, pictures, wet: true)!.$1,
      time,
      on,
    );
    tilePictures[i]!.addAll(pictures.used);
  }

  void otherOnce(_World w, String time, bool on) {
    for (final file in {..._onceFiles.values}) {
      pictures.used.clear();
      if (w.once(file, pictures) case final glb?) {
        other(file, once[file]!, glb, time, on);
        oncePictures.addAll(pictures.used);
      }
    }
  }

  // (The files there are once are written with the first tile.)
  void keepOnce(Map<String, Object?> pieces) => writeJson('work/once.json', {
    'once': once,
    'pieces': pieces,
    'pictures': infoOf(oncePictures),
  });

  late final List<Map<String, Object?>> shortcuts;
  final any = [for (var i = 0; i < grid.count; i++) i].any(mine);
  // (The clean look's streets hold only the corners they need, the same
  // ones at every time: street_merge.dart, a tile at a time. A tile's
  // plan is its own: the same whichever tiles a run writes.)
  final lightStreets = look == FacetLook.clean && d.streets.isNotEmpty;
  final weighed = streetPlanDesign(d);
  final weighedIsOwn =
      !lightStreets || jsonEncode(weighed.toJson()) == jsonEncode(d.toJson());
  if (!big) {
    // An area up to 100 m: built whole, once a time of day, and every
    // tile cut from that.
    final plans = <int, StreetPlan>{};
    if (lightStreets && any && !weighedIsOwn) {
      say('weighing the streets');
      final w = _World(weighed, grid, look, area);
      for (var i = 0; i < grid.count; i++) {
        if (mine(i)) plans[i] = w.planStreetTile(i);
      }
    }
    say('building');
    var world = _World(d, grid, look, area);
    if (lightStreets) {
      for (var i = 0; i < grid.count; i++) {
        if (!mine(i)) continue;
        world.lighten(i, plans[i] ??= world.planStreetTile(i));
      }
    }
    for (var i = 0; i < grid.count; i++) {
      if (!mine(i)) continue;
      say('tile ${grid.id(i)}');
      tile(world, i);
      farTile(world, i);
    }
    if (mine(0)) onceFiles(world);
    final pieces = world.pieces;
    shortcuts = shortcutGameData(d, world.model.root);
    for (final (time, at, on) in any ? others : const <Never>[]) {
      say('building $time');
      // (One built area at a time: the last is let go first.)
      world = _World.empty(d, grid, look, area);
      world = _World(at, grid, look, area);
      for (var i = 0; i < grid.count; i++) {
        if (!mine(i)) continue;
        if (plans[i] case final plan?) world.lighten(i, plan);
        otherTile(world, i, time, on);
        farTile(world, i, time, on);
      }
      if (mine(0)) otherOnce(world, time, on);
    }
    for (var i = 0; i < grid.count; i++) {
      if (mine(i)) keepTile(i);
    }
    if (mine(0)) keepOnce(pieces);
  } else {
    // A world: never built whole. Each tile's own square is built
    // (every triangle there as the whole build has it), at each time.
    for (var i = 0; i < grid.count; i++) {
      if (!mine(i)) continue;
      StreetPlan? plan;
      if (lightStreets && !weighedIsOwn) {
        say('tile ${grid.id(i)}: weighing the streets');
        plan = _World(weighed, grid, look, area, only: i).planStreetTile(i);
      }
      say('tile ${grid.id(i)}: building');
      var world = _World(d, grid, look, area, only: i);
      if (lightStreets) world.lighten(i, plan ??= world.planStreetTile(i));
      say('tile ${grid.id(i)}: its file');
      tile(world, i);
      say('tile ${grid.id(i)}: its far file');
      farTile(world, i);
      if (i == 0) onceFiles(world);
      final pieces = world.pieces;
      for (final (time, at, on) in others) {
        say('tile ${grid.id(i)}: $time');
        world = _World.empty(d, grid, look, area);
        world = _World(at, grid, look, area, only: i);
        if (plan != null) world.lighten(i, plan);
        otherTile(world, i, time, on);
        farTile(world, i, time, on);
        if (i == 0) otherOnce(world, time, on);
      }
      keepTile(i);
      if (i == 0) keepOnce(pieces);
    }
    // (A shortcut's data needs the walls that break along it: the
    // ground round each is built for it.)
    shortcuts = [
      for (final path in d.paths)
        if (path.shortcut && path.points.length >= 2)
          ...shortcutGameData(
            d.copyWith(paths: [path]),
            buildRoomModel(
              d,
              look: look,
              allLooks: true,
              region: () {
                final pts = [
                  for (final (x, z) in path.points) d.cellCentre(x, z),
                ];
                final xs = [for (final p in pts) p.$1];
                final zs = [for (final p in pts) p.$2];
                return RoomRegion(
                  xs.reduce(math.min),
                  zs.reduce(math.min),
                  xs.reduce(math.max),
                  zs.reduce(math.max),
                ).grown(path.width * RoomDesign.cell + 8);
              }(),
            ).root,
          ),
    ];
  }

  blocks();
  // (One of several runs at once: the map is the joining run's.)
  if (part != null) return const {};

  // The map: every tile's and block's entry as the run that exported it
  // left it, whichever run that was.
  Never missing(String what, String path) => throw StateError(
    '$what has not been exported yet ($path): export the whole world, '
    'or every part of it, first',
  );
  final allPictures = <String, Object?>{};
  for (var i = 0; i < grid.count; i++) {
    final path = 'work/tiles/${grid.id(i)}.json';
    final j = hadJson(path);
    if (j is! Map || j['tileSize'] != tileSize) {
      missing('tile ${grid.id(i)}', path);
    }
    tiles[i] = (j['entry'] as Map).cast<String, Object?>();
    materials.addAll((j['materials'] as List).cast<String>());
    allPictures.addAll((j['pictures'] as Map).cast<String, Object?>());
  }
  final farBlocks = <Map<String, Object?>>[];
  for (var b = 0; b < blockGrid.count; b++) {
    final path = 'work/blocks/${blockGrid.id(b)}.json';
    final j = hadJson(path);
    if (j is! Map || j['tileSize'] != tileSize) {
      missing('far block ${blockGrid.id(b)}', path);
    }
    farBlocks.add((j['entry'] as Map).cast<String, Object?>());
    allPictures.addAll((j['pictures'] as Map).cast<String, Object?>());
  }
  final Map<String, Object?> pieces;
  {
    final j = hadJson('work/once.json');
    if (j is! Map) missing('tile ${grid.id(0)}', 'work/once.json');
    once = {
      for (final e in (j['once'] as Map).entries)
        e.key as String: (e.value as Map).cast<String, Object?>(),
    };
    pieces = (j['pieces'] as Map).cast<String, Object?>();
    allPictures.addAll((j['pictures'] as Map).cast<String, Object?>());
  }
  if (whole) say('map');

  // The map's own lists, from the whole area as its .glb has them.
  pictures.used.clear();
  final skid = _skidMarks(d, materials, pictures);
  allPictures.addAll(infoOf(pictures.used));
  final roads = d.streets.isEmpty
      ? null
      : linkRoads(area.roads, closureGameData(d), shortcuts);
  final lists = <String, Object?>{
    ...area.lists,
    if (area.lists['fenceRuns'] case final Map f)
      'fenceRuns': {...f, 'pieces': pieces['fence'] ?? const {}},
    if (area.lists['closures'] case final Map c)
      'closures': {...c, 'pieces': pieces['closure'] ?? const {}},
    if (area.lists['arenas'] case final Map a)
      'arenas': {...a, 'pieces': pieces['arena'] ?? const {}},
    if (area.lists['railRuns'] case final Map r)
      'railRuns': {...r, 'pieces': pieces['rail'] ?? const {}},
    if (shortcuts.isNotEmpty) 'shortcuts': shortcuts,
  };

  final map = <String, Object?>{
    'kind': 'world',
    'version': worldVersion,
    'name': d.name,
    'look': look.name,
    if (d.realistic) 'style': d.style.name,
    'units': 'metres',
    'up': '+Y',
    'forward': '+Z',
    'size': [d.widthM, d.depthM],
    'tileSize': tileSize,
    'columns': grid.columns,
    'rows': grid.rows,
    'heights': [d.terrain?.span.$1 ?? 0.0, d.terrain?.span.$2 ?? 0.0],
    if (d.time case final t?) 'time': t.name,
    'timeOfDay': ?timeJson,
    'pictures': {
      for (final n in allPictures.keys.toList()..sort()) n: allPictures[n],
    },
    'tiles': tiles,
    'farBlocks': farBlocks,
    'roads': ?roads,
    'skidMarks': skid,
    // (The lists of what runs on from tile to tile, whole and in the
    // world's metres; each tile has its own part of them too.)
    for (final k in _runLists)
      if (lists[k] != null) k: lists[k],
    'tracks': ?lists['tracks'],
    'arenas': ?lists['arenas'],
    'shortcuts': ?lists['shortcuts'],
    'railRuns': ?lists['railRuns'],
    'backdrop': ?once['backdrop'],
    'sky': ?once['sky'],
    'sea': ?once['sea'],
    'pieces': ?once['pieces'],
    // (The area itself, as the Room Creator opens it.)
    'design': {'file': '$mapName.design.json'},
  };
  write(
    '$mapName.design.json',
    Uint8List.fromList(utf8.encode(jsonEncode(given.toJson()))),
  );
  write(
    '$mapName.world.json',
    Uint8List.fromList(utf8.encode(jsonEncode(map))),
  );
  return map;
}

/// The tiles of [d] as a world (tiles [tileSize] metres a side) that the
/// rectangle [r] touches, by their ids: what to export again when that
/// part of the area was changed ([exportRoomWorld]'s `only`).
Set<String> worldTilesIn(RoomDesign d, int tileSize, RoomRegion r) {
  final grid = WorldGrid(d.widthM, d.depthM, tileSize.toDouble());
  return {
    for (var c = grid.columnAt(r.x0); c <= grid.columnAt(r.x1); c++)
      for (var row = grid.rowAt(r.z0); row <= grid.rowAt(r.z1); row++)
        grid.id(grid.index(c, row)),
  };
}

/// The lists of an area's extras whose entries run on from tile to tile
/// (a fence run's panels, a lining's spans): whole in the map file, and
/// each tile has the entries with a node in it.
const _runLists = ['fenceRuns', 'linings', 'closures', 'poleWires', 'ramps'];

/// The keys of the lists' entries that are places in the area's metres
/// (`[x, y, z]`, or a list of them): moved into a tile's own metres in
/// the tile's file (but not in `breakables`, whose pieces' places are
/// their node's own). (Every other list of numbers there is a direction, a
/// size or a count: a test holds every key to one or the other.)
const worldPlaceKeys = {'at', 'foot', 'lip', 'from', 'to', 'line', 'centre'};

/// The other keys of the lists' entries that hold lists of numbers: not
/// places in metres, never moved.
const worldOtherKeys = {
  'way',
  'along',
  'front',
  'direction',
  'back',
  'points',
  'speeds',
  'surface',
  'triangles',
};

/// The size of tile [i]'s ground when it is not a whole square: one of
/// the last ones, narrower or wider (null: a whole one).
List<double>? _groundOf(WorldGrid grid, int i) {
  final (x0, z0, x1, z1) = grid.box(i);
  final w = math.min(x1, grid.width / 2) - x0;
  final d = math.min(z1, grid.depth / 2) - z0;
  return (w - grid.tileSize).abs() < 1e-6 && (d - grid.tileSize).abs() < 1e-6
      ? null
      : [round4(w), round4(d)];
}

/// Tile [i]'s own square of the area.
RoomRegion _squareOf(WorldGrid grid, int i) {
  final (x0, z0, x1, z1) = grid.box(i);
  return RoomRegion(x0, z0, x1, z1);
}

/// An area built, and how its parts go into [grid]'s tiles.
class _World {
  /// [only]: only that tile, from its own square of the area built
  /// (a world: an area past 100 m, never built whole).
  _World(
    this.design,
    this.grid,
    this.look,
    this.area, {
    this.only,
    bool allLooks = true,
  }) : model = buildRoomModel(
         design,
         look: look,
         allLooks: allLooks,
         region: only == null ? null : _squareOf(grid, only),
       ) {
    _sort();
  }

  /// Nothing built (what a built one is let go for).
  _World.empty(this.design, this.grid, this.look, this.area)
    : only = null,
      model = RoomModel(design, RoomPart(design.name), const {}, const []);

  final RoomDesign design;
  final WorldGrid grid;
  final FacetLook look;
  final RoomModel model;
  final _Area area;
  final int? only;

  /// Every light of the area that can reach what is built: the model's
  /// own when the area is built whole; a tile's square built alone has
  /// those near the square, and a thing of the tile may stick out of it,
  /// so then every light of the area, as the whole build would have
  /// them.
  late final List<RoomLight> lights = only == null
      ? model.lights
      : worldLights(design);

  /// Each tile's parts, in the area's own order (their place in the
  /// area's list first).
  late final List<List<(int, RoomPart)>> _parts = [
    for (var i = 0; i < grid.count; i++) [],
  ];

  /// Each tile's box on the ground, the world's: its square and every
  /// thing of it that sticks out.
  late final List<List<double>> _reach = [
    for (var i = 0; i < grid.count; i++)
      if (grid.box(i) case (final x0, final z0, final x1, final z1))
        [x0, z0, x1, z1],
  ];

  /// The parts there are once, by their file.
  final _once = <String, List<RoomPart>>{};

  /// The area's lists as its .glb's extras have them, those of them a
  /// tile has its own part of (what breaks: of what is built here).
  late final Map<String, Object?> lists = {
    if ([
          ...area.breakables,
          ...wallBreakables(model.root),
          ...area.closureBreakables,
          ...area.arenaBreakables,
        ]
        case final bs when bs.isNotEmpty)
      'breakables': bs,
    ...area.lists,
  };

  /// The loose pieces' data, by the kind of thing that throws them.
  Map<String, Object?> get pieces => {
    for (final p in model.root.children)
      if (_onceFiles[p.name] == 'pieces')
        p.name.split('_').first: {for (final c in p.children) c.name: c.extras},
  };

  void _sort() {
    final kids = model.root.children;
    final tileOf = <String, int>{};
    final shadows = <(int, RoomPart)>[];
    for (final (order, p) in kids.indexed) {
      if (!p.visible || p.stub) continue;
      if (_onceFiles[p.name] case final file?) {
        (_once[file] ??= []).add(p);
        continue;
      }
      if (_runsOn(p)) {
        if (MeshTags.on(p.mesh) case final tags?) {
          _cutTagged(
            p,
            tags,
          ).forEach((tile, part) => _parts[tile].add((order, part)));
          continue;
        }
        _cut(p).forEach((tile, part) => _parts[tile].add((order, part)));
        continue;
      }
      if (p.mesh == null &&
          p.children.isNotEmpty &&
          p.position.length2 == 0 &&
          _unturned(p) &&
          !_isThing(p) &&
          p.children.every(_runsOn)) {
        // (A group of parts that run on, a track, the wires: each cut,
        // under the group's own node in each tile.)
        final byTile = <int, List<RoomPart>>{};
        for (final c in p.children) {
          if (!c.visible || c.stub) continue;
          final tags = MeshTags.on(c.mesh);
          (tags == null ? _cut(c) : _cutTagged(c, tags)).forEach(
            (tile, part) => (byTile[tile] ??= []).add(part),
          );
        }
        byTile.forEach(
          (tile, parts) => _parts[tile].add((order, _copy(p, kids: parts))),
        );
        continue;
      }
      // (A shadow on the ground goes with what casts it.)
      if (p.extras['shadow'] == true && p.extras['of'] is String) {
        shadows.add((order, p));
        continue;
      }
      final box = _boxOf(p);
      final tile = box == null
          ? grid.tileAt(p.position.x, p.position.z)
          : grid.tileAt((box[0] + box[2]) / 2, (box[1] + box[3]) / 2);
      tileOf[p.name] = tile;
      // (A tile's square built alone has the things round it too.)
      if (only == null || tile == only) _place(order, p, tile, box);
    }
    for (final (order, p) in shadows) {
      final of = p.extras['of']! as String;
      final box = _boxOf(p);
      final tile =
          tileOf[of] ??
          tileOf['building_$of'] ??
          tileOf['obj_$of'] ??
          (box == null
              ? grid.tileAt(p.position.x, p.position.z)
              : grid.tileAt((box[0] + box[2]) / 2, (box[1] + box[3]) / 2));
      if (only == null || tile == only) _place(order, p, tile, box);
    }
    for (final list in _parts) {
      list.sort((a, b) => a.$1.compareTo(b.$1));
    }
  }

  /// What tile [i]'s streets keep (street_merge.dart): this area is
  /// the one they are weighed on ([streetPlanDesign]). The same whether
  /// the area is built whole or only the tile's own square: every light
  /// of the area is weighed either way.
  StreetPlan planStreetTile(int i) => planStreets(
    only == null
        ? model
        : RoomModel(
            design,
            model.root,
            model.textures,
            lights,
            items: model.items,
            region: model.region,
          ),
    [for (final (_, p) in _parts[i]) p],
    at: grid.at(i),
    tile: grid.tileSize,
  );

  /// Tile [i]'s streets holding only what [plan] keeps.
  void lighten(int i, StreetPlan plan) {
    final light = applyStreetPlan([for (final (_, p) in _parts[i]) p], plan);
    _parts[i] = [
      for (final (k, (order, _)) in _parts[i].indexed) (order, light[k]),
    ];
  }

  void _place(int order, RoomPart p, int tile, List<double>? box) {
    final at = grid.at(tile);
    _parts[tile].add((
      order,
      _copy(
        p,
        position: Vector3(
          p.position.x - at.x,
          p.position.y,
          p.position.z - at.z,
        ),
        extras: _nodeExtras(p, at, _streetsOf(tile)),
      ),
    ));
    if (box != null) {
      final r = _reach[tile];
      r[0] = math.min(r[0], box[0]);
      r[1] = math.min(r[1], box[1]);
      r[2] = math.max(r[2], box[2]);
      r[3] = math.max(r[3], box[3]);
    }
  }

  static bool _unturned(RoomPart p) => (p.rotation.w.abs() - 1).abs() < 1e-9;

  static bool _isThing(RoomPart p) =>
      p.name.startsWith('obj_') ||
      p.name.startsWith('building_') ||
      p.name.startsWith('mark_') ||
      p.name.startsWith('battle_') ||
      p.extras['shadow'] == true ||
      p.extras.containsKey('puddle') ||
      p.extras.containsKey('object') ||
      p.extras.containsKey('building');

  /// Whether [p] is cut on the tiles' edges: a mesh of its own with
  /// nothing under it, unturned, that is no thing.
  static bool _runsOn(RoomPart p) =>
      p.mesh != null && p.children.isEmpty && _unturned(p) && !_isThing(p);

  /// [p], some of it in groups ([MeshTags]) that each go whole to the tile
  /// they stand in, the rest cut: its piece in each tile, the groups'
  /// triangles last, their tags with them.
  Map<int, RoomPart> _cutTagged(RoomPart p, MeshTags tags) {
    final m = p.mesh!, ix = m.indices;
    // (The rest by itself, over the same corners.)
    final rest = <int>[];
    final byTile = <int, List<int>>{};
    for (var t = 0; t < tags.of.length; t++) {
      final k = tags.of[t];
      if (k < 0) {
        rest.addAll([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]]);
        continue;
      }
      final (x, z) = tags.at[MeshTags.groupOf(k)]!;
      final tile = grid.tileAt(x, z);
      if (only == null || tile == only) (byTile[tile] ??= []).add(t);
    }
    final cut = rest.isEmpty
        ? const <int, Mesh>{}
        : cutMesh(
            Mesh(
              positions: m.positions,
              normals: m.normals,
              uvs: m.uvs,
              indices: Uint32List.fromList(rest),
              colors: m.colors,
            ),
            grid,
            dx: p.position.x,
            dz: p.position.z,
            only: only,
          );
    final out = <int, RoomPart>{};
    for (final tile in {...cut.keys, ...byTile.keys}.toList()..sort()) {
      final at = grid.at(tile), was = cut[tile];
      final mine = byTile[tile] ?? const <int>[];
      final pos = <double>[...?was?.positions];
      final nor = <double>[...?was?.normals];
      final uv = <double>[...?was?.uvs];
      final col = <int>[...?was?.colors];
      final ii = <int>[...?was?.indices];
      final placed = <int, int>{};
      final r = _reach[tile];
      for (final t in mine) {
        for (var c = 0; c < 3; c++) {
          final v = ix[t * 3 + c];
          ii.add(
            placed[v] ??= () {
              final x = m.positions[v * 3] + p.position.x;
              final z = m.positions[v * 3 + 2] + p.position.z;
              r[0] = math.min(r[0], x);
              r[1] = math.min(r[1], z);
              r[2] = math.max(r[2], x);
              r[3] = math.max(r[3], z);
              pos.addAll([x - at.x, m.positions[v * 3 + 1], z - at.z]);
              nor.addAll(m.normals.sublist(v * 3, v * 3 + 3));
              uv.addAll(m.uvs.sublist(v * 2, v * 2 + 2));
              if (m.colors case final cc?) col.add(cc[v]);
              return pos.length ~/ 3 - 1;
            }(),
          );
        }
      }
      final mesh = Mesh(
        positions: Float32List.fromList(pos),
        normals: Float32List.fromList(nor),
        uvs: Float32List.fromList(uv),
        indices: Uint32List.fromList(ii),
        colors: m.colors == null ? null : Uint32List.fromList(col),
      );
      MeshTags.put(
        mesh,
        MeshTags(
          Int32List.fromList([
            for (var t = 0; t < (was?.triangleCount ?? 0); t++) -1,
            for (final t in mine) tags.of[t],
          ]),
          tags.at,
        ),
      );
      out[tile] = _copy(
        p,
        mesh: mesh,
        position: Vector3(0, p.position.y, 0),
        extras: _nodeExtras(p, at, _streetsOf(tile)),
      );
    }
    return out;
  }

  /// [p] cut: its piece in each tile.
  Map<int, RoomPart> _cut(RoomPart p) => {
    for (final e in cutMesh(
      p.mesh!,
      grid,
      dx: p.position.x,
      dz: p.position.z,
      only: only,
    ).entries)
      e.key: _copy(
        p,
        mesh: e.value,
        position: Vector3(0, p.position.y, 0),
        extras: _nodeExtras(p, grid.at(e.key), _streetsOf(e.key)),
      ),
  };

  static RoomPart _copy(
    RoomPart p, {
    Mesh? mesh,
    Vector3? position,
    List<RoomPart>? kids,
    Map<String, Object?>? extras,
  }) => RoomPart(
    p.name,
    mesh: mesh ?? p.mesh,
    material: p.material,
    position: position ?? p.position,
    rotation: p.rotation,
    children: kids ?? p.children,
    extras: extras ?? p.extras,
    layer: p.layer,
    visible: p.visible,
    wall: p.wall,
    run: p.run,
    stub: p.stub,
  );

  /// The streets with any of their road in each tile, by id.
  Set<String> _streetsOf(int tile) =>
      _streets[tile] ??= area.streetsIn(grid, tile).toSet();
  final _streets = <int, Set<String>>{};

  /// The places in a part's own extras that are the area's metres, in a
  /// tile's own (the tile's middle at [at]): a puddle's `centre`, a
  /// path's `points` and its mouths, a street's `line`, a water's
  /// `outline`, a building's doors. Of the area's streets only the
  /// tile's own ([streets]).
  static Map<String, Object?> _nodeExtras(
    RoomPart p,
    Vector3 at,
    Set<String> streets,
  ) {
    final e = p.extras;
    List<Object?> moved(Object? list) => [
      for (final v in list! as List)
        if (v is List && v.isNotEmpty && v.first is List)
          moved(v)
        else
          _moved(v! as List, at),
    ];
    return {
      ...e,
      if (e.containsKey('puddle') && e['centre'] is List)
        'centre': _moved(e['centre']! as List, at),
      if (e.containsKey('path') && e['points'] is List)
        'points': moved(e['points']),
      if (e['mouths'] is List) 'mouths': moved(e['mouths']),
      if (e.containsKey('water') && e['outline'] is List)
        'outline': moved(e['outline']),
      if (e['streets'] case final List all)
        'streets': [
          for (final s in all.cast<Map>())
            if (streets.contains(s['id']))
              {...s, if (s['line'] is List) 'line': moved(s['line'])},
        ],
      if (e.containsKey('building'))
        if (e['doors'] case final List doors)
          'doors': [
            for (final o in doors)
              if (o is Map && o['position'] is List)
                {...o, 'position': _moved(o['position']! as List, at)}
              else
                o,
          ],
    };
  }

  /// A place `[x, z]` or `[x, y, z]` of the area in a tile's own metres.
  static List<Object?> _moved(List p, Vector3 at) => [
    round4((p.first as num) - at.x),
    if (p.length == 3) p[1],
    round4((p.last as num) - at.z),
  ];

  /// [p]'s box on the ground (min x, min z, max x, max z), the world's,
  /// everything under it counted; null: nothing in it has a mesh.
  static List<double>? _boxOf(RoomPart p) {
    List<double>? box;
    void walk(RoomPart q, Matrix4 parent) {
      final m = parent.multiplied(
        Matrix4.compose(q.position, q.rotation, Vector3.all(1)),
      );
      if (q.mesh case final mesh? when mesh.indices.isNotEmpty) {
        final b = mesh.bounds;
        for (var k = 0; k < 8; k++) {
          final v = m.transformed3(
            Vector3(
              b[k & 1 == 0 ? 0 : 3],
              b[k & 2 == 0 ? 1 : 4],
              b[k & 4 == 0 ? 2 : 5],
            ),
          );
          box ??= [v.x, v.z, v.x, v.z];
          box![0] = math.min(box![0], v.x);
          box![1] = math.min(box![1], v.z);
          box![2] = math.max(box![2], v.x);
          box![3] = math.max(box![3], v.z);
        }
      }
      for (final c in q.children) {
        if (c.visible && !c.stub) walk(c, m);
      }
    }

    walk(p, Matrix4.identity());
    return box;
  }

  /// The lights that can reach tile [i]: every one within four times
  /// its range of the tile's box (the baked light counts none farther).
  List<RoomLight> _lightsFor(int i) {
    final r = _reach[i];
    return [
      for (final l in lights)
        if (() {
          final dx = math.max(
            0.0,
            math.max(r[0] - l.position.x, l.position.x - r[2]),
          );
          final dz = math.max(
            0.0,
            math.max(r[1] - l.position.z, l.position.z - r[3]),
          );
          final far = 4 * l.tag.range + 0.01;
          return dx * dx + dz * dz <= far * far;
        }())
          l,
    ];
  }

  /// Whether [p] is of the wet weather alone: a street's wet film, a
  /// puddle (with its mirror).
  static bool _isWet(RoomPart p) =>
      p.extras['wetShine'] == true || p.extras.containsKey('puddle');

  /// [parts] without the wet weather's own ([wet] false), or only those
  /// ([wet] true), each still under the parts it is under.
  static List<RoomPart> _weatherOf(List<RoomPart> parts, bool wet) {
    final out = <RoomPart>[];
    for (final p in parts) {
      if (_isWet(p)) {
        if (wet) out.add(p);
        continue;
      }
      if (!p.all.any(_isWet)) {
        if (!wet) out.add(p);
        continue;
      }
      final kids = _weatherOf(p.children, wet);
      if (!wet) {
        out.add(_copy(p, kids: kids));
      } else if (kids.isNotEmpty) {
        // (Only the nodes over them, with nothing of their own.)
        out.add(
          RoomPart(
            p.name,
            position: p.position,
            rotation: p.rotation,
            children: kids,
            layer: p.layer,
            visible: p.visible,
          ),
        );
      }
    }
    return out;
  }

  /// Tile [i]'s .glb and its box in the world. [wet] false: without its
  /// wet films and puddles; true: only those, the wet weather's own file
  /// (null when it has none); null: all in one.
  (Uint8List, Map<String, Object?>)? tile(
    int i,
    _Pictures pictures, {
    bool? wet,
  }) {
    final at = grid.at(i);
    final all = [for (final (_, p) in _parts[i]) p];
    final parts = wet == null ? all : _weatherOf(all, wet);
    if (wet == true && parts.isEmpty) return null;
    final names = <String>{
      for (final p in all)
        for (final q in p.all) q.name,
    };
    final rootExtras = {...model.root.extras};
    final weather = _tileWeather(names);
    if (weather != null) rootExtras['weather'] = weather;
    late Map<String, Object?> box;
    final glb = exportRoomModelGlb(
      RoomModel(
        design,
        RoomPart(design.name, extras: rootExtras, children: parts),
        model.textures,
        _lightsFor(i),
        items: model.items,
      ),
      look: look,
      tile: GlbTile(
        at: at,
        picture: (name, px, w, h) => '../pictures/${pictures.name(px, w, h)}',
        extras: (counted) {
          box = counted['bounds']! as Map<String, Object?>;
          return {
            'room': design.name,
            'kind': wet == true ? 'worldTileWeather' : 'worldTile',
            if (wet == true) ...{'weather': 'wet', 'base': '${grid.id(i)}.glb'},
            'tile': {
              'id': grid.id(i),
              'column': grid.columnOf(i),
              'row': grid.rowOf(i),
            },
            'look': look.name,
            if (design.realistic) 'style': design.style.name,
            'units': 'metres',
            'up': '+Y',
            'forward': '+Z',
            'tileSize': grid.tileSize,
            'at': [at.x, 0, at.z],
            ...counted,
            if (counted['bounds'] case {
              'min': final List lo,
              'max': final List hi,
            })
              'bounds': {
                'min': [round4(lo[0] - at.x), lo[1], round4(lo[2] - at.z)],
                'max': [round4(hi[0] - at.x), hi[1], round4(hi[2] - at.z)],
              },
            if (design.time case final t?) 'time': t.name,
            'light': ?model.root.extras['light'],
            if (wet == true)
              'wet': weather
            else ...{
              ...?_tileTerrain(i),
              if (weather != null)
                'weather': {
                  ...weather,
                  if (wet == false &&
                      ((weather['puddles']! as List).isNotEmpty ||
                          (weather['shine']! as List).isNotEmpty))
                    'file': '${grid.id(i)}.wet.glb',
                },
              for (final e in _tileLists(names, at).entries) e.key: e.value,
              'railRuns': ?_tileRails(parts, at),
            },
          };
        },
      ),
    );
    return (glb, box);
  }

  /// Tile [i]'s far version: its parts and what they are made from.
  FarTile far(int i) {
    final at = grid.at(i);
    final h = grid.tileSize / 2;
    return buildFarTile(
      parts: [for (final (_, p) in _parts[i]) p],
      textures: model.textures,
      box: [
        -h,
        -h,
        math.min(grid.box(i).$3, grid.width / 2) - at.x,
        math.min(grid.box(i).$4, grid.depth / 2) - at.z,
      ],
      step: grid.tileSize / farCells,
      heightAt: (x, z) => groundHeight(design, x + at.x, z + at.z),
      roads: area.farRoads.fine == null
          ? null
          : cutMesh(area.farRoads.fine!, grid, only: i)[i],
      design: design,
      decks: area.farDecks.fine == null ? null : area.farDecks,
      deck: area.farDecks.fine == null
          ? null
          : cutMesh(area.farDecks.fine!, grid, only: i)[i],
    );
  }

  /// Tile [i]'s far version ([parts]) as a .glb.
  Uint8List farGlb(int i, List<RoomPart> parts, _Pictures pictures) {
    final at = grid.at(i);
    return exportRoomModelGlb(
      RoomModel(
        design,
        RoomPart(design.name, children: parts),
        model.textures,
        _lightsFor(i),
        items: model.items,
      ),
      look: look,
      tile: GlbTile(
        at: at,
        picture: (name, px, w, h) => '../pictures/${pictures.name(px, w, h)}',
        extras: (counted) => {
          'room': design.name,
          'kind': 'worldFarTile',
          'tile': {
            'id': grid.id(i),
            'column': grid.columnOf(i),
            'row': grid.rowOf(i),
          },
          'look': look.name,
          'units': 'metres',
          'up': '+Y',
          'forward': '+Z',
          'tileSize': grid.tileSize,
          'at': [at.x, 0, at.z],
          ...counted,
          if (counted['bounds'] case {
            'min': final List lo,
            'max': final List hi,
          })
            'bounds': {
              'min': [round4(lo[0] - at.x), lo[1], round4(lo[2] - at.z)],
              'max': [round4(hi[0] - at.x), hi[1], round4(hi[2] - at.z)],
            },
          if (design.time case final t?) 'time': t.name,
          'light': ?model.root.extras['light'],
        },
      ),
    );
  }

  /// The file there is once for the world, [file] (`backdrop`, `sky`,
  /// `sea`,
  /// `pieces`), or null when the area has nothing for it.
  Uint8List? once(String file, _Pictures pictures) {
    final parts = _once[file];
    if (parts == null) return null;
    return exportRoomModelGlb(
      RoomModel(
        design,
        RoomPart(design.name, children: parts),
        model.textures,
        file == 'pieces' || only != null ? const [] : model.lights,
        items: model.items,
      ),
      look: look,
      tile: GlbTile(
        at: Vector3.zero(),
        picture: (name, px, w, h) => 'pictures/${pictures.name(px, w, h)}',
        extras: (counted) => {
          'room': design.name,
          'kind': 'world${file[0].toUpperCase()}${file.substring(1)}',
          'look': look.name,
          'units': 'metres',
          'up': '+Y',
          'forward': '+Z',
          ...counted,
          if (design.time case final t?) 'time': t.name,
          'light': ?model.root.extras['light'],
          if (file == 'sky') 'skyThings': _skyThings(),
          if (file == 'sea') 'sea': ?seaGameData(design, model.root),
          if (file == 'backdrop')
            'backdrop': {'kind': design.backdrop.name, 'node': 'area_backdrop'},
          if (file == 'pieces')
            'pieces': {
              for (final p in parts)
                for (final c in p.children) c.name: c.extras,
            },
        },
      ),
    );
  }

  Map<String, Object?> _skyThings() => {
    'node': skyNode,
    'radius': round4(skyRadius(design)),
    'parts': ['sky_stars', 'sky_sun', 'sky_moon', 'sky_clouds'],
    'now': SkyLook.of(design).toJson(),
    'times': {for (final t in DayTime.values) t.name: SkyLook.at(t).toJson()},
  };

  /// The area's lists for a tile holding the nodes [names], its middle
  /// at [at]: each entry that names a node of the tile, its places in
  /// the tile's own metres.
  Map<String, Object?> _tileLists(Set<String> names, Vector3 at) {
    final out = <String, Object?>{};
    for (final k in const ['breakables', 'ramps', 'linings', 'waters']) {
      if (lists[k] case final List all) {
        // (What breaks: its pieces' places are its node's own, not the
        // area's.)
        final mine = [
          for (final e in all)
            ?worldListEntry(e, names, k == 'breakables' ? Vector3.zero() : at),
        ];
        if (mine.isNotEmpty) out[k] = mine;
      }
    }
    for (final (k, inner) in const [
      ('fenceRuns', 'runs'),
      ('closures', 'closures'),
    ]) {
      if (lists[k] case final Map all) {
        final mine = [
          for (final e in all[inner]! as List) ?worldListEntry(e, names, at),
        ];
        // (The loose pieces they throw are the world's: pieces.glb.)
        if (mine.isNotEmpty) out[k] = {inner: mine};
      }
    }
    if (lists['poleWires'] case final Map all
        when names.contains('pole_wires')) {
      out['poleWires'] = {
        ...all,
        'links': [
          for (final l in all['links']! as List)
            if ((l as List).any(names.contains)) l,
        ],
      };
    }
    if (lists['marks'] case final Map all) {
      final mine = {
        for (final e in all.entries)
          if ([
                for (final n in e.value as List)
                  if (names.contains(n)) n,
              ]
              case final some when some.isNotEmpty)
            e.key as String: some,
      };
      if (mine.isNotEmpty) out['marks'] = mine;
    }
    return out;
  }

  /// The rails' and parapets' sections among a tile's own [parts], its
  /// middle at [at] (their kinds and pieces are the world's, in the map).
  Map<String, Object?>? _tileRails(List<RoomPart> parts, Vector3 at) {
    final rails = railGameData(design, parts, at: at);
    return rails == null ? null : {'runs': rails['runs']};
  }

  Map<String, Object?>? _tileWeather(Set<String> names) {
    final w = model.root.extras['weather'];
    if (w is! Map) return null;
    return {
      ...w.cast<String, Object?>(),
      'puddles': [
        for (final n in w['puddles']! as List)
          if (names.contains(n)) n,
      ],
      'shine': [
        for (final n in w['shine']! as List)
          if (names.contains(n)) n,
      ],
    };
  }

  /// Tile [i]'s part of the terrain: its own squares of the grid of
  /// heights (`from`: its first point in the world's grid) and of the
  /// skid marks' grounds.
  Map<String, Object?>? _tileTerrain(int i) {
    final d = design, t = d.terrain;
    if (t == null) return null;
    final sx = d.widthM / (t.nx - 1), sz = d.depthM / (t.nz - 1);
    final (x0, z0, x1, z1) = grid.box(i);
    final at = grid.at(i);
    // (Every point in the tile or on its edges.)
    final i0 = ((x0 + d.widthM / 2) / sx - 1e-9).ceil().clamp(0, t.nx - 1);
    final i1 = ((x1 + d.widthM / 2) / sx + 1e-9).floor().clamp(0, t.nx - 1);
    final j0 = ((z0 + d.depthM / 2) / sz - 1e-9).ceil().clamp(0, t.nz - 1);
    final j1 = ((z1 + d.depthM / 2) / sz + 1e-9).floor().clamp(0, t.nz - 1);
    final skid = area.skidTerrain;
    return {
      'terrain': {
        'grid': [i1 - i0 + 1, j1 - j0 + 1],
        'from': [i0, j0],
        'spacing': [sx, sz],
        'origin': [
          round4(-d.widthM / 2 + i0 * sx - at.x),
          round4(-d.depthM / 2 + j0 * sz - at.z),
        ],
        'lowest': t.span.$1,
        'highest': t.span.$2,
        'grounds': [d.floor, ...t.grounds],
        'triangles':
            'each square split from its back left corner '
            '(-x, -z) to its front right',
        'bentOverHills': ?bentOverHillsData(
          d,
          inTile: (i, j) => i >= i0 && i <= i1 && j >= j0 && j <= j1,
          at: at,
        ),
      },
      if (skid != null)
        'skidTerrain': {
          'grounds': skid['grounds'],
          'sets': skid['sets'],
          'grid': [
            for (var j = j0; j <= j1; j++)
              ((skid['grid']! as List)[j] as String).substring(i0, i1 + 1),
          ],
        },
    };
  }
}

/// A far block's .glb: [parts] in its own metres, its zero at [at].
Uint8List _farBlockGlb(
  RoomDesign design,
  FacetLook look,
  String id,
  Vector3 at,
  List<String> tiles,
  List<RoomLight> lights,
  double spread,
  List<RoomPart> parts,
  _Pictures pictures,
) => exportRoomModelGlb(
  RoomModel(design, RoomPart(design.name, children: parts), const {}, lights),
  look: look,
  tile: GlbTile(
    at: at,
    spread: spread,
    picture: (name, px, w, h) => '../pictures/${pictures.name(px, w, h)}',
    extras: (counted) => {
      'room': design.name,
      'kind': 'worldFarBlock',
      'block': {'id': id, 'tiles': tiles},
      'look': look.name,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'at': [at.x, 0, at.z],
      // (Its lamps are its tiles', none of them in this file.)
      for (final e in counted.entries)
        if (e.key != 'lightPools') e.key: e.value,
      if (counted['bounds'] case {'min': final List lo, 'max': final List hi})
        'bounds': {
          'min': [round4(lo[0] - at.x), lo[1], round4(lo[2] - at.z)],
          'max': [round4(hi[0] - at.x), hi[1], round4(hi[2] - at.z)],
        },
      if (design.time case final t?) 'time': t.name,
    },
  ),
);

/// What of an area is the same in every tile and at every time: its
/// lists as the design alone gives them, worked out once.
class _Area {
  _Area(this.d);
  final RoomDesign d;

  late final List<Map<String, Object?>> roads = d.streets.isEmpty
      ? const []
      : streetGameData(d);
  late final List<Map<String, Object?>> breakables = [..._breakables(d)];
  late final List<Map<String, Object?>> closureBreakables = [
    ..._closureBreakables(d),
  ];
  late final List<Map<String, Object?>> arenaBreakables = [
    ..._arenaBreakables(d),
  ];
  late final Map? skidTerrain = roomSkidMarks(d, const [])['terrain'] as Map?;

  /// The roads as ribbons, for the far versions.
  late final FarRoads farRoads = FarRoads(d, roads);

  /// Its tracks, for the far versions.
  late final FarDecks farDecks = FarDecks(d);

  /// The lists of its .glb's extras that need nothing built (the loose
  /// pieces of `fenceRuns`, `closures` and `arenas` are the built area's).
  late final Map<String, Object?> lists = () {
    final closures = closureGameData(d);
    final wires = d.wires
        ? poleWireLinks(d)
        : const <((String, String), List<List<Vector3>>)>[];
    return <String, Object?>{
      if (fenceLayout(d).isNotEmpty) 'fenceRuns': {'runs': fenceGameData(d)},
      if (wires.isNotEmpty)
        'poleWires': {
          'node': 'pole_wires',
          'links': [
            for (final ((a, b), _) in wires) ['obj_$a', 'obj_$b'],
          ],
        },
      if (liningGameData(d) case final ls when ls.isNotEmpty) 'linings': ls,
      if (rampGameData(d) case final rs when rs.isNotEmpty) 'ramps': rs,
      if (closures.isNotEmpty) 'closures': {'closures': closures},
      if (arenaGameData(d) case final all when all.isNotEmpty)
        'arenas': {'arenas': all},
      // (Each run whole, without its sections: a tile's file has its own.)
      'railRuns': ?railGameData(d, null),
      if (trackLinesOf(d).isNotEmpty)
        'tracks': [
          for (final l in trackLinesOf(d))
            if (l.track.pieces.isNotEmpty)
              trackGameData(l, skidSet: roomGroundSkidSet(d, l.track.surface)),
        ],
      if (d.marks.isNotEmpty)
        'marks': {
          for (final k in MarkKind.values)
            if (d.marks.any((m) => m.kind == k))
              k.name: [
                for (final (i, n) in markNames(d.marks).indexed)
                  if (d.marks[i].kind == k) 'mark_$n',
              ],
        },
      if (waterShapesOf(d).isNotEmpty)
        'waters': [
          for (final w in waterShapesOf(d))
            {
              'node': 'water_${w.water.id}',
              'kind': w.water.kind.name,
              'surface': [for (final l in w.levels) (l * 1000).round() / 1000],
            },
        ],
    };
  }();

  /// The streets with any of their road in tile [i] of [grid], by id.
  List<String> streetsIn(WorldGrid grid, int i) {
    final (x0, z0, x1, z1) = grid.box(i);
    final out = <String>[];
    for (final r in roads) {
      final half =
          ((r['width'] as num?) ?? 0) + ((r['walk'] as num?) ?? 0) + 2.0;
      final points =
          ((r['centreLine'] as Map?)?['points'] as List?) ?? const [];
      for (final p in points.cast<List>()) {
        final x = p[0] as num, z = p[2] as num;
        if (x >= x0 - half &&
            x <= x1 + half &&
            z >= z0 - half &&
            z <= z1 + half) {
          out.add(r['id']! as String);
          break;
        }
      }
    }
    return out;
  }
}

List<Map<String, Object?>> _breakables(RoomDesign d) => breakables(d);
List<Map<String, Object?>> _closureBreakables(RoomDesign d) =>
    closureBreakables(d);
List<Map<String, Object?>> _arenaBreakables(RoomDesign d) => arenaBreakables(d);

/// Every light of [d], where the built area has it ([RoomModel.lights]),
/// from the design alone.
List<RoomLight> worldLights(RoomDesign d) {
  d = withStartStates(d);
  final out = <RoomLight>[];
  for (final o in d.objects) {
    final l = roomObjectType(o.type)?.tags.light;
    if (l == null) continue;
    final (x, y, z, a) = objectPlacement(d, o);
    out.add(
      RoomLight(
        o.id,
        Matrix4.compose(
          Vector3(x, y, z),
          Quaternion.axisAngle(Vector3(0, 1, 0), a),
          Vector3.all(1),
        ).transformed3(Vector3(l.x, l.y, l.z)),
        l.inRoom(d.lamps),
        on: o.flag('on'),
      ),
    );
  }
  return out..addAll(viaductRoomLights(d));
}

/// One entry [e] of an area's list for a tile holding the nodes
/// [names], its middle at [at]: null when it names no node of the tile;
/// else the entry, the parts of it that name other tiles' nodes left
/// out, and its places ([worldPlaceKeys]) in the tile's own metres.
Object? worldListEntry(Object? e, Set<String> names, Vector3 at) {
  var named = 0;
  Object? walk(Object? v, String key) {
    if (v is Map) {
      if (v['node'] case final String n) {
        // (What a thing breaks into is in the world's own pieces file.)
        if (!n.startsWith('breakpiece_')) {
          if (!names.contains(n)) return null;
          named++;
        }
      }
      final out = <String, Object?>{};
      for (final f in v.entries) {
        final k = f.key as String;
        if (f.value is List && k == 'nodes') {
          out[k] = [
            for (final n in f.value as List)
              if (names.contains(n)) n,
          ];
          continue;
        }
        final w = walk(f.value, k);
        if (w == null && f.value != null) continue;
        out[k] = w;
      }
      return out;
    }
    if (v is List) {
      if (v.isNotEmpty && v.every((x) => x is num)) {
        return worldPlaceKeys.contains(key) && v.length == 3
            ? [round4((v[0] as num) - at.x), v[1], round4((v[2] as num) - at.z)]
            : v;
      }
      return [for (final x in v) ?walk(x, key)];
    }
    return v;
  }

  final out = walk(e, '');
  return named == 0 ? null : out;
}

/// The area's skid marks for the map file: as its .glb's extras have
/// them for [materials], without the terrain's grid (each tile has its
/// own squares of it), each set's picture in the pictures by its name.
Map<String, Object?> _skidMarks(
  RoomDesign d,
  Iterable<String> materials,
  _Pictures pictures,
) {
  // (Not `floor`: each tile's own floor finish decides its marks.)
  final all = roomSkidMarks(d, materials.where((m) => m != 'floor'))
    ..remove('terrain');
  final sets = (all['sets']! as Map).cast<String, Map<String, Object?>>();
  all['sets'] = {
    for (final e in sets.entries)
      e.key: {
        for (final f in e.value.entries)
          if (f.key == 'suffix')
            'file': pictures.png(skidAtlasPng(e.key))
          else if (f.key == 'blood')
            'blood': {
              for (final g in (f.value! as Map).entries)
                if (g.key == 'suffix')
                  'file': pictures.png(skidBloodAtlasPng(e.key))
                else
                  g.key as String: g.value,
            }
          else
            f.key: f.value,
      },
  };
  return all;
}

/// The pictures of a world: each written once, named by the hash of
/// its PNG's bytes.
class _Pictures {
  _Pictures(this.write);
  final WorldWrite write;

  /// Every picture written: its size and bytes, by its file's name.
  final all = <String, Object?>{};

  /// The names given out since it was last cleared (one file's).
  final used = <String>{};

  // (No picture's pixels are kept: a world has thousands. A list seen
  // before is known while it lives; another with the same pixels, by
  // their hash.)
  final _byList = Expando<String>();
  final _byPixels = <String, String>{};

  /// The name of the picture [px] ([w] by [h], ARGB).
  String name(Uint32List px, int w, int h) {
    if (_byList[px] case final had?) {
      used.add(had);
      return had;
    }
    final key = '$w $h ${sha256Hex(Uint8List.sublistView(px))}';
    final had = _byPixels[key];
    if (had != null) {
      used.add(had);
      return _byList[px] = had;
    }
    return _byList[px] = _byPixels[key] = png(argbToPng(px, w, h));
  }

  /// The name of the picture whose PNG file is [bytes].
  String png(Uint8List bytes) {
    final n = '${sha256Hex(bytes).substring(0, 20)}.png';
    used.add(n);
    if (!all.containsKey(n)) {
      final b = ByteData.sublistView(bytes);
      all[n] = {
        'size': [b.getUint32(16), b.getUint32(20)],
        'bytes': bytes.length,
      };
      write('pictures/$n', bytes);
    }
    return n;
  }
}

/// The triangles in a .glb's meshes, shown or not.
int _trianglesIn(Map<String, Object?> json) {
  final accessors = (json['accessors'] as List?) ?? const [];
  var n = 0;
  for (final m in (json['meshes'] as List?) ?? const []) {
    for (final p in (m as Map)['primitives']! as List) {
      if ((p as Map)['indices'] case final int i) {
        n += ((accessors[i] as Map)['count']! as int) ~/ 3;
      }
    }
  }
  return n;
}

/// The two chunks of a .glb: its JSON and its buffer.
(Map<String, Object?>, Uint8List) worldGlbParts(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)),
  ) as Map<String, Object?>;
  final at = 20 + len;
  if (at + 8 > glb.length) return (json, Uint8List(0));
  final binLen = bd.getUint32(at, Endian.little);
  return (json, Uint8List.sublistView(glb, at + 8, at + 8 + binLen));
}

Uint8List _packGlb(Map<String, Object?> json, Uint8List bin) {
  final text = utf8.encode(jsonEncode(json));
  final jsonLen = text.length + (4 - text.length % 4) % 4;
  final binLen = bin.length + (4 - bin.length % 4) % 4;
  final total = 12 + 8 + jsonLen + (binLen > 0 ? 8 + binLen : 0);
  final out = Uint8List(total);
  final bd = ByteData.sublistView(out);
  bd.setUint32(0, 0x46546C67, Endian.little);
  bd.setUint32(4, 2, Endian.little);
  bd.setUint32(8, total, Endian.little);
  bd.setUint32(12, jsonLen, Endian.little);
  bd.setUint32(16, 0x4E4F534A, Endian.little);
  out.fillRange(20, 20 + jsonLen, 0x20);
  out.setRange(20, 20 + text.length, text);
  if (binLen > 0) {
    final o = 20 + jsonLen;
    bd.setUint32(o, binLen, Endian.little);
    bd.setUint32(o + 4, 0x004E4942, Endian.little);
    out.setRange(o + 8, o + 8 + bin.length, bin);
  }
  return out;
}

/// The bytes of accessor [i] of a .glb's [json] in its buffer [bin].
Uint8List _accessorBytes(Map<String, Object?> json, Uint8List bin, int i) {
  final a = (json['accessors']! as List)[i] as Map;
  final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
  final from = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
  final size =
      const {
        5120: 1,
        5121: 1,
        5122: 2,
        5123: 2,
        5125: 4,
        5126: 4,
      }[a['componentType']]! *
      const {
        'SCALAR': 1,
        'VEC2': 2,
        'VEC3': 3,
        'VEC4': 4,
        'MAT4': 16,
      }[a['type']]! *
      (a['count'] as int);
  return Uint8List.sublistView(bin, from, from + size);
}

bool _same(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || !_same(a[k], b[k])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_same(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

String _pointerKey(String k) => k.replaceAll('~', '~0').replaceAll('/', '~1');

/// Another time's file of a tile (WORLD_FORMAT.md, "Another time's
/// file"): what [full], the tile's whole .glb at that time, changes in
/// [own], the tile's own .glb: the lists that differ (`replace`) and
/// the JSON that differs (`set`). [base]: the own file's name; [tile]:
/// the tile's id (null: a file there is once, the backdrop or the sky).
/// Throws when the two files do not have the same lists (their meshes
/// are not the same, corner for corner).
Uint8List worldTimeFile(
  Uint8List own,
  Uint8List full, {
  required String time,
  required bool lightsOn,
  required String base,
  String? tile,
}) {
  final (a, abin) = worldGlbParts(own);
  final (b, bbin) = worldGlbParts(full);
  for (final k in const ['accessors', 'bufferViews', 'buffers']) {
    if (!_same(a[k], b[k])) {
      throw StateError(
        '$base at $time: its $k are not its own file\'s '
        '(the two do not have the same meshes)',
      );
    }
  }
  final data = BytesBuilder(copy: false);
  final views = <Map<String, Object?>>[];
  final accessors = <Map<String, Object?>>[];
  final replace = <Map<String, Object?>>[];
  final count = (a['accessors']! as List).length;
  var length = 0;
  for (var i = 0; i < count; i++) {
    final x = _accessorBytes(a, abin, i), y = _accessorBytes(b, bbin, i);
    var k = 0;
    while (k < x.length && x[k] == y[k]) {
      k++;
    }
    if (k == x.length) continue;
    final acc = (a['accessors']! as List)[i] as Map;
    replace.add({'accessor': i, 'with': accessors.length});
    accessors.add({
      'bufferView': views.length,
      'componentType': acc['componentType'],
      'count': acc['count'],
      'type': acc['type'],
      if (acc['normalized'] == true) 'normalized': true,
    });
    views.add({'buffer': 0, 'byteOffset': length, 'byteLength': y.length});
    data.add(y);
    length += y.length;
    final pad = (4 - length % 4) % 4;
    if (pad > 0) {
      data.add(Uint8List(pad));
      length += pad;
    }
  }
  final set = <List<Object?>>[];
  void diff(Object? x, Object? y, String path) {
    if (x is Map && y is Map) {
      for (final k in x.keys) {
        final at = '$path/${_pointerKey(k as String)}';
        if (!y.containsKey(k)) {
          set.add([at, null]);
        } else {
          diff(x[k], y[k], at);
        }
      }
      for (final k in y.keys) {
        if (x.containsKey(k)) continue;
        if (y[k] == null) {
          throw StateError('$base at $time: $path/$k is null');
        }
        set.add(['$path/${_pointerKey(k as String)}', y[k]]);
      }
    } else if (x is List && y is List && y.length >= x.length) {
      for (var i = 0; i < x.length; i++) {
        diff(x[i], y[i], '$path/$i');
      }
      for (var i = x.length; i < y.length; i++) {
        set.add(['$path/$i', y[i]]);
      }
    } else if (!_same(x, y)) {
      if (y == null) throw StateError('$base at $time: $path is null');
      set.add([path, y]);
    }
  }

  for (final k in {...a.keys, ...b.keys}) {
    if (k == 'accessors' || k == 'bufferViews' || k == 'buffers') continue;
    if (!a.containsKey(k) || !b.containsKey(k)) {
      set.add(['/${_pointerKey(k)}', b[k]]);
    } else {
      diff(a[k], b[k], '/${_pointerKey(k)}');
    }
  }
  return _packGlb({
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps room_kit (world file, another time)',
    },
    'extras': {
      'tile': ?tile,
      'time': time,
      'base': base,
      'lightsOn': lightsOn,
      'replace': replace,
      'set': set,
    },
    if (accessors.isNotEmpty) ...{
      'accessors': accessors,
      'bufferViews': views,
      'buffers': [
        {'byteLength': length},
      ],
    },
  }, data.toBytes());
}

/// A tile's whole .glb at another time: its own file [own] with that
/// time's file [changes] ([worldTimeFile]) put on it, as a game does it:
/// each `replace` list copied over its accessor's bytes, each `set`
/// made in its JSON.
Uint8List worldTileAt(Uint8List own, Uint8List changes) {
  final (json, bin0) = worldGlbParts(own);
  final (c, cbin) = worldGlbParts(changes);
  final bin = Uint8List.fromList(bin0);
  final extras = c['extras']! as Map;
  for (final r in (extras['replace']! as List).cast<Map>()) {
    final to = _accessorBytes(json, bin, r['accessor'] as int);
    final from = _accessorBytes(c, cbin, r['with'] as int);
    if (to.length != from.length) {
      throw StateError('accessor ${r['accessor']}: not the same size');
    }
    to.setRange(0, to.length, from);
  }
  for (final s in (extras['set']! as List).cast<List>()) {
    final path = [
      for (final k in (s[0] as String).split('/').skip(1))
        k.replaceAll('~1', '/').replaceAll('~0', '~'),
    ];
    Object? at = json;
    for (final k in path.take(path.length - 1)) {
      at = at is List ? at[int.parse(k)] : (at! as Map)[k];
    }
    final last = path.last;
    if (at is List) {
      final i = int.parse(last);
      if (i == at.length) {
        at.add(s[1]);
      } else {
        at[i] = s[1];
      }
    } else if (s[1] == null) {
      (at! as Map).remove(last);
    } else {
      (at! as Map)[last] = s[1];
    }
  }
  return _packGlb(json, bin);
}

/// The SHA-256 of [bytes], in hex.
String sha256Hex(Uint8List bytes) {
  const k = [
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];
  final h = [
    0x6a09e667,
    0xbb67ae85,
    0x3c6ef372,
    0xa54ff53a,
    0x510e527f,
    0x9b05688c,
    0x1f83d9ab,
    0x5be0cd19,
  ];
  final padded = Uint8List(((bytes.length + 9 + 63) ~/ 64) * 64)
    ..setRange(0, bytes.length, bytes)
    ..[bytes.length] = 0x80;
  final view = ByteData.sublistView(padded)
    ..setUint64(padded.length - 8, bytes.length * 8);
  int rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & 0xFFFFFFFF;
  final w = Uint32List(64);
  for (var o = 0; o < padded.length; o += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = view.getUint32(o + i * 4);
    }
    for (var i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
    }
    var a = h[0], b = h[1], c = h[2], d = h[3];
    var e = h[4], f = h[5], g = h[6], hh = h[7];
    for (var i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ (~e & 0xFFFFFFFF & g);
      final t1 = (hh + s1 + ch + k[i] + w[i]) & 0xFFFFFFFF;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final t2 = (s0 + ((a & b) ^ (a & c) ^ (b & c))) & 0xFFFFFFFF;
      hh = g;
      g = f;
      f = e;
      e = (d + t1) & 0xFFFFFFFF;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & 0xFFFFFFFF;
    }
    final v = [a, b, c, d, e, f, g, hh];
    for (var i = 0; i < 8; i++) {
      h[i] = (h[i] + v[i]) & 0xFFFFFFFF;
    }
  }
  return [for (final x in h) x.toRadixString(16).padLeft(8, '0')].join();
}

/// A tile's .glb with its plain meshes that share a material as one
/// mesh each (fewer draws for the same triangles): node `merged_<n>`
/// under the root, its corners in the tile's own metres, their colours
/// the very ones they had. A node whose mesh went into one keeps its
/// name, place and children, and names it (`extras.mergedInto`).
///
/// Left as they are, for a game to find, switch, move or draw in their
/// order: any mesh whose node has data of its own (extras: a ground
/// layer, a street's dry and wet looks, a lit twin, a glow part and its
/// dark copy, a shadow, a halo, a state of a building, a door) or is
/// hidden or under such a node; everything under a node one of the
/// tile's lists names (what breaks, a rail, a ramp, a lining, a mark) or under
/// an object with states, a switch or logic of its own (a lamp, a tree
/// with two looks); a mesh in a see-through material; a material's only
/// mesh.
Uint8List worldTileMerged(Uint8List glb) {
  final (json, bin) = worldGlbParts(glb);
  final nodes = ((json['nodes'] as List?) ?? const [])
      .cast<Map<String, Object?>>();
  final meshes = ((json['meshes'] as List?) ?? const [])
      .cast<Map<String, Object?>>();
  final materials = ((json['materials'] as List?) ?? const []).cast<Map>();
  final accessors = ((json['accessors'] as List?) ?? const [])
      .cast<Map<String, Object?>>();
  final views = ((json['bufferViews'] as List?) ?? const [])
      .cast<Map<String, Object?>>();
  if (nodes.isEmpty || meshes.isEmpty) return glb;
  final root =
      (((json['scenes']! as List)[json['scene']! as int] as Map)['nodes']!
                  as List)
              .first
          as int;

  // (The nodes the tile's lists name.)
  final names = {for (final n in nodes) n['name']};
  final named = <Object?>{};
  void scan(Object? v) {
    if (v is String) {
      if (names.contains(v)) named.add(v);
    } else if (v is Map) {
      v.keys.forEach(scan);
      for (final e in v.entries) {
        // (What stands behind a rail is only named, not worked.)
        if (e.key != 'behind') scan(e.value);
      }
    } else if (v is List) {
      v.forEach(scan);
    }
  }

  // (Not the lists of what a time of day lights: a tile is merged the
  // same at every time, or a time's file could not be laid on it.)
  scan({
    for (final e in (json['extras']! as Map).entries)
      if (!const {'lightPools', 'light', 'time'}.contains(e.key))
        e.key: e.value,
  });

  bool plain(Map<String, Object?> n) =>
      (n['extras'] == null || (n['extras']! as Map).isEmpty) &&
      n['extensions'] == null;
  bool fits(int accessor, int component, String type) {
    final a = accessors[accessor];
    return a['componentType'] == component &&
        a['type'] == type &&
        a['sparse'] == null;
  }

  // (Each material's plain meshes, in the nodes' order: the node and
  // its place in the tile.)
  final groups = <int, List<(int, Matrix4)>>{};
  void walk(int i, Matrix4 parent, bool free, int depth) {
    final n = nodes[i];
    var at = parent, open = free;
    if (i != root) {
      if (n['matrix'] != null || n['scale'] != null) open = false;
      final t = (n['translation'] as List?)?.cast<num>();
      final r = (n['rotation'] as List?)?.cast<num>();
      at =
          parent *
          Matrix4.compose(
            t == null
                ? Vector3.zero()
                : Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
            r == null
                ? Quaternion.identity()
                : Quaternion(
                    r[0].toDouble(),
                    r[1].toDouble(),
                    r[2].toDouble(),
                    r[3].toDouble(),
                  ),
            Vector3.all(1),
          );
      if (named.contains(n['name'])) open = false;
      final e = n['extras'] as Map?;
      if (e?['visible'] == false || n['extensions'] != null) open = false;
      // (An object with states, a switch or logic of its own: a lamp, a
      // door, a machine. A game works it as a whole.)
      bool some(Object? v) =>
          v != null && !(v is Map && v.isEmpty) && !(v is List && v.isEmpty);
      if (e != null &&
          e.containsKey('object') &&
          (some(e['logic']) ||
              some(e['switch']) ||
              some(e['flags']) ||
              some(e['states']))) {
        open = false;
      }
      // (A thing's own node has its data; a node inside it with data
      // of its own is a part a game may switch.)
      // (But a building's wing: a building in it.)
      if (depth > 1 && !plain(n) && e?.containsKey('building') != true) {
        open = false;
      }
    }
    if (n['mesh'] case final int m when open && plain(n) && n['skin'] == null) {
      final ps = (meshes[m]['primitives']! as List).cast<Map>();
      if (ps.length == 1) {
        final p = ps.single;
        final a = (p['attributes']! as Map).cast<String, int>();
        final material = p['material'];
        if ((p['mode'] ?? 4) == 4 &&
            p['targets'] == null &&
            p['indices'] is int &&
            material is int &&
            materials[material]['alphaMode'] == null &&
            materials[material]['extras'] == null &&
            a.length == 4 &&
            a.containsKey('POSITION') &&
            a.containsKey('NORMAL') &&
            a.containsKey('TEXCOORD_0') &&
            a.containsKey('COLOR_0') &&
            fits(a['POSITION']!, 5126, 'VEC3') &&
            fits(a['NORMAL']!, 5126, 'VEC3') &&
            fits(a['TEXCOORD_0']!, 5126, 'VEC2') &&
            fits(a['COLOR_0']!, 5123, 'VEC4') &&
            (fits(p['indices'] as int, 5123, 'SCALAR') ||
                fits(p['indices'] as int, 5125, 'SCALAR'))) {
          (groups[material] ??= []).add((i, at));
        }
      }
    }
    for (final c in ((n['children'] as List?) ?? const []).cast<int>()) {
      walk(c, at, open, depth + 1);
    }
  }

  walk(root, Matrix4.identity(), true, 0);
  groups.removeWhere((_, list) => list.length < 2);
  if (groups.isEmpty) return glb;

  // The merged meshes' lists.
  final added = <(Map<String, Object?>, Uint8List, int)>[];
  int accessor(
    Uint8List bytes,
    int component,
    String type,
    int count,
    int target, [
    Map<String, Object?> more = const {},
  ]) {
    added.add((
      {'componentType': component, 'count': count, 'type': type, ...more},
      bytes,
      target,
    ));
    return accessors.length + added.length - 1;
  }

  final rootKids = (nodes[root]['children']! as List).cast<int>().toList();
  final mergedNames = <String>[];
  var k = 0;
  for (final e in groups.entries) {
    final pos = <double>[], nrm = <double>[], uv = <double>[];
    final col = BytesBuilder(copy: false);
    final idx = <int>[];
    final name = 'merged_${k++}';
    for (final (i, at) in e.value) {
      final p =
          ((meshes[nodes[i]['mesh']! as int]['primitives']! as List).single
              as Map);
      final a = (p['attributes']! as Map).cast<String, int>();
      // (Copies: a list may not start on its numbers' boundary.)
      Float32List floats(int acc) => Float32List.sublistView(
        Uint8List.fromList(_accessorBytes(json, bin, acc)),
      );
      final ps = floats(a['POSITION']!), ns = floats(a['NORMAL']!);
      final base = pos.length ~/ 3;
      final still = at.isIdentity();
      final turn = at.getRotation();
      for (var v = 0; v + 2 < ps.length; v += 3) {
        if (still) {
          pos.addAll([ps[v], ps[v + 1], ps[v + 2]]);
          nrm.addAll([ns[v], ns[v + 1], ns[v + 2]]);
          continue;
        }
        final w = at.transformed3(Vector3(ps[v], ps[v + 1], ps[v + 2]));
        final d = turn.transformed(Vector3(ns[v], ns[v + 1], ns[v + 2]));
        pos.addAll([w.x, w.y, w.z]);
        nrm.addAll([d.x, d.y, d.z]);
      }
      uv.addAll(floats(a['TEXCOORD_0']!));
      col.add(_accessorBytes(json, bin, a['COLOR_0']!));
      final ia = p['indices']! as int;
      final ib = Uint8List.fromList(_accessorBytes(json, bin, ia));
      final own = accessors[ia]['componentType'] == 5125
          ? Uint32List.sublistView(ib)
          : Uint16List.sublistView(ib);
      for (final v in own) {
        idx.add(base + v);
      }
      nodes[i]
        ..remove('mesh')
        ..['extras'] = {'mergedInto': name};
    }
    final n = pos.length ~/ 3;
    final positions = Float32List.fromList(pos);
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var v = 0; v < positions.length; v++) {
      lo[v % 3] = math.min(lo[v % 3], positions[v]);
      hi[v % 3] = math.max(hi[v % 3], positions[v]);
    }
    Uint8List bytes(TypedData d) => Uint8List.sublistView(d);
    final wide = n > 65535;
    meshes.add({
      'name': name,
      'primitives': [
        {
          'attributes': {
            'POSITION': accessor(bytes(positions), 5126, 'VEC3', n, 34962, {
              'min': lo,
              'max': hi,
            }),
            'NORMAL': accessor(
              bytes(Float32List.fromList(nrm)),
              5126,
              'VEC3',
              n,
              34962,
            ),
            'TEXCOORD_0': accessor(
              bytes(Float32List.fromList(uv)),
              5126,
              'VEC2',
              n,
              34962,
            ),
            'COLOR_0': accessor(col.toBytes(), 5123, 'VEC4', n, 34962, {
              'normalized': true,
            }),
          },
          'indices': accessor(
            bytes(wide ? Uint32List.fromList(idx) : Uint16List.fromList(idx)),
            wide ? 5125 : 5123,
            'SCALAR',
            idx.length,
            34963,
          ),
          'material': e.key,
        },
      ],
    });
    nodes.add({
      'name': name,
      'mesh': meshes.length - 1,
      'extras': {
        'merged': true,
        'material': materials[e.key]['name'],
        'nodes': e.value.length,
      },
    });
    rootKids.add(nodes.length - 1);
    mergedNames.add(name);
  }
  nodes[root]['children'] = rootKids;

  // The file again with only the lists still used: the meshes a node
  // has, their lists, the views those and the pictures are in.
  final meshAt = <int, int>{};
  for (final n in nodes) {
    if (n['mesh'] case final int m) n['mesh'] = meshAt[m] ??= meshAt.length;
  }
  final keptMeshes = List<Map<String, Object?>>.filled(meshAt.length, const {});
  meshAt.forEach((from, to) => keptMeshes[to] = meshes[from]);
  final accAt = <int, int>{};
  for (final m in keptMeshes) {
    for (final p in (m['primitives']! as List).cast<Map>()) {
      final a = p['attributes']! as Map;
      for (final key in a.keys.toList()) {
        a[key] = accAt[a[key] as int] ??= accAt.length;
      }
      if (p['indices'] case final int i) {
        p['indices'] = accAt[i] ??= accAt.length;
      }
    }
  }
  final out = BytesBuilder(copy: false);
  final newViews = <Map<String, Object?>>[];
  int view(Uint8List bytes, Map<String, Object?> more) {
    if (out.length % 4 != 0) out.add(Uint8List(4 - out.length % 4));
    newViews.add({
      'buffer': 0,
      'byteOffset': out.length,
      'byteLength': bytes.length,
      ...more,
    });
    out.add(bytes);
    return newViews.length - 1;
  }

  final viewAt = <int, int>{};
  int oldView(int v) => viewAt[v] ??= () {
    final old = views[v];
    final from = old['byteOffset'] as int? ?? 0;
    return view(
      Uint8List.sublistView(bin, from, from + (old['byteLength']! as int)),
      {...old}
        ..remove('buffer')
        ..remove('byteOffset')
        ..remove('byteLength'),
    );
  }();
  final newAccessors = List<Map<String, Object?>>.filled(
    accAt.length,
    const {},
  );
  for (final e
      in accAt.entries.toList()..sort((a, b) => a.value.compareTo(b.value))) {
    if (e.key < accessors.length) {
      final a = {...accessors[e.key]};
      if (a['bufferView'] case final int v) a['bufferView'] = oldView(v);
      newAccessors[e.value] = a;
    } else {
      final (a, bytes, target) = added[e.key - accessors.length];
      newAccessors[e.value] = {
        'bufferView': view(bytes, {'target': target}),
        ...a,
      };
    }
  }
  for (final i in ((json['images'] as List?) ?? const []).cast<Map>()) {
    if (i['bufferView'] case final int v) i['bufferView'] = oldView(v);
  }
  json['meshes'] = keptMeshes;
  json['accessors'] = newAccessors;
  json['bufferViews'] = newViews;
  final bytes = out.toBytes();
  json['buffers'] = [
    {'byteLength': bytes.length},
  ];
  (json['extras']! as Map)['merged'] = mergedNames;
  return _packGlb(json, bytes);
}
