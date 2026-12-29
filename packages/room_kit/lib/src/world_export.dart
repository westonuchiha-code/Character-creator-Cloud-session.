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

import 'build.dart';
import 'design.dart';
import 'glb_export.dart';
import 'mesh_tags.dart';
import 'rail_export.dart';
import 'road_stunts.dart';
import 'skid_grounds.dart';
import 'street_merge.dart';
import 'time_of_day.dart';
import 'world_cut.dart';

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
/// tiles: the far backdrop, the sky, and the loose pieces fences and
/// closed roads throw (hidden; a game copies them).
const _onceFiles = {
  'area_backdrop': 'backdrop',
  'area_sky': 'sky',
  'fence_pieces': 'pieces',
  'closure_pieces': 'pieces',
  'rail_pieces': 'pieces',
};

/// [d] (outdoors) as a world's files, each handed to [write]: the tiles
/// ([tileSize] metres a side), the pictures, the backdrop, the sky, each
/// other time of day's files when [d] has a time set ([times]: only
/// those, by their names in the map file, `dusk`, `dawn.lightsoff`;
/// null: all), and last the map file, `<name>.world.json` ([name]: the
/// area's own), which it returns. [read] gives back a file written (a
/// time's file is worked out from its tile's own). [progress]: told what
/// it is doing.
Map<String, Object?> exportRoomWorld(
  RoomDesign d, {
  required WorldWrite write,
  required WorldRead read,
  int tileSize = worldTileSize,
  FacetLook look = FacetLook.ps1,
  List<String>? times,
  String? name,
  void Function(String doing)? progress,
}) {
  if (!d.outdoor) throw ArgumentError('a world is an outdoor area');
  final grid = WorldGrid(d.widthM, d.depthM, tileSize.toDouble());
  final pictures = _Pictures(write);
  final say = progress ?? (_) {};

  // (The clean look's streets hold only the corners they need, the same
  // ones at every time: street_merge.dart, a tile at a time.)
  say('building');
  var world = _World(d, grid, look);
  final plans = <StreetPlan>[];
  if (look == FacetLook.clean && d.streets.isNotEmpty) {
    final weighed = streetPlanDesign(d);
    if (jsonEncode(weighed.toJson()) == jsonEncode(d.toJson())) {
      plans.addAll(world.planStreetTiles());
    } else {
      // (One built area at a time.)
      say('weighing the streets');
      world = _World.empty(d, grid, look);
      plans.addAll(_World(weighed, grid, look).planStreetTiles());
      world = _World(d, grid, look);
    }
    world.lighten(plans);
  }
  final tiles = <Map<String, Object?>>[
    for (var i = 0; i < grid.count; i++)
      {
        'id': grid.id(i),
        'column': grid.columnOf(i),
        'row': grid.rowOf(i),
        'at': [grid.at(i).x, 0, grid.at(i).z],
      },
  ];
  final once = <String, Map<String, Object?>>{};
  final materials = <String>{};

  // (Every file of the world at this time: each tile, then the files
  // there are once.)
  Iterable<(String, Map<String, Object?>, Uint8List)> files(_World w) sync* {
    for (var i = 0; i < grid.count; i++) {
      final (glb, _) = w.tile(i, pictures);
      yield ('tiles/${grid.id(i)}', tiles[i], glb);
    }
    for (final file in {..._onceFiles.values}) {
      if (w.once(file, pictures) case final glb?) {
        yield (file, once[file] ??= {}, glb);
      }
    }
  }

  for (var i = 0; i < grid.count; i++) {
    say('tile ${grid.id(i)}');
    pictures.used.clear();
    final (glb, box) = world.tile(i, pictures);
    final json = glbJson(glb);
    final extras = json['extras']! as Map;
    materials.addAll([
      for (final m in json['materials']! as List) (m as Map)['name']! as String,
    ]);
    final file = 'tiles/${grid.id(i)}.glb';
    write(file, glb);
    final c = grid.columnOf(i), r = grid.rowOf(i);
    tiles[i].addAll({
      'box': box,
      'file': file,
      'bytes': glb.length,
      'triangles': extras['triangles'],
      'pictures': pictures.used.toList(),
      'streets': world.streetsIn(i),
      'neighbours': {
        if (c > 0) 'left': grid.id(grid.index(c - 1, r)),
        if (c < grid.columns - 1) 'right': grid.id(grid.index(c + 1, r)),
        if (r > 0) 'back': grid.id(grid.index(c, r - 1)),
        if (r < grid.rows - 1) 'front': grid.id(grid.index(c, r + 1)),
      },
    });
  }
  for (final file in {..._onceFiles.values}) {
    pictures.used.clear();
    final glb = world.once(file, pictures);
    if (glb == null) continue;
    write('$file.glb', glb);
    once[file] = {
      'file': '$file.glb',
      'bytes': glb.length,
      'triangles': (glbJson(glb)['extras']! as Map)['triangles'],
      'pictures': pictures.used.toList(),
    };
  }

  // The map's own lists, from the whole area as its .glb has them.
  final skid = _skidMarks(d, materials, pictures);
  final roads = d.streets.isEmpty
      ? null
      : linkRoads(
          streetGameData(d),
          closureGameData(d),
          shortcutGameData(d, world.model.root),
        );
  final lists = world.lists;
  final timeJson = timeOfDayJson(d);
  final mapName = name ?? d.name;

  // Each other time: the same area built at it, cut the same way, and
  // each file as only what differs from the one written.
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
        say('building $time');
        // (One built area at a time: the last is let go first.)
        world = _World.empty(d, grid, look);
        world = _World(withTimeOfDay(d, t, lightsOn: on), grid, look)
          ..lighten(plans);
        pictures.used.clear();
        for (final (path, entry, full) in files(world)) {
          say('$path $time');
          final base = '$path.glb';
          final has = {...(entry['pictures']! as List).cast<String>()};
          final changes = worldTimeFile(
            read(base),
            full,
            time: time,
            lightsOn: on,
            base: base.split('/').last,
            tile: path.startsWith('tiles/') ? path.substring(6) : null,
          );
          final file = '$path.$time.glb';
          write(file, changes);
          final more = pictures.used.difference(has);
          pictures.used.clear();
          ((entry['times'] ??= <String, Object?>{}) as Map)[time] = {
            'file': file,
            'bytes': changes.length,
            if (more.isNotEmpty) 'pictures': more.toList(),
          };
        }
      }
    }
  }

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
    'pictures': pictures.all,
    'tiles': tiles,
    'roads': ?roads,
    'skidMarks': skid,
    // (The lists of what runs on from tile to tile, whole and in the
    // world's metres; each tile has its own part of them too.)
    for (final k in _runLists)
      if (lists[k] != null) k: lists[k],
    'tracks': ?lists['tracks'],
    'shortcuts': ?lists['shortcuts'],
    'railRuns': ?lists['railRuns'],
    'backdrop': ?once['backdrop'],
    'sky': ?once['sky'],
    'pieces': ?once['pieces'],
    // (The area itself, as the Room Creator opens it.)
    'design': {'file': '$mapName.design.json'},
  };
  write(
    '$mapName.design.json',
    Uint8List.fromList(utf8.encode(jsonEncode(d.toJson()))),
  );
  write(
    '$mapName.world.json',
    Uint8List.fromList(utf8.encode(jsonEncode(map))),
  );
  return map;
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

/// An area built, and how its parts go into [grid]'s tiles.
class _World {
  _World(this.design, this.grid, this.look)
    : model = buildRoomModel(design, look: look, allLooks: true) {
    _sort();
  }

  /// Nothing built (what a built one is let go for).
  _World.empty(this.design, this.grid, this.look)
    : model = RoomModel(design, RoomPart(design.name), const {}, const []);

  final RoomDesign design;
  final WorldGrid grid;
  final FacetLook look;
  final RoomModel model;

  /// Each tile's parts, in the area's own order (their place in the
  /// area's list first).
  late final List<List<(int, RoomPart)>> _parts = [
    for (var i = 0; i < grid.count; i++) [],
  ];

  /// Each tile's box on the ground, the world's: its square and every
  /// thing of it that sticks out.
  late final List<List<double>> _reach = [
    for (var i = 0; i < grid.count; i++)
      [
        grid.lineX(grid.columnOf(i)),
        grid.lineZ(grid.rowOf(i)),
        grid.lineX(grid.columnOf(i)) + grid.tileSize,
        grid.lineZ(grid.rowOf(i)) + grid.tileSize,
      ],
  ];

  /// The parts there are once, by their file.
  final _once = <String, List<RoomPart>>{};

  /// The area's lists as its .glb's extras have them.
  late final Map<String, Object?> lists = _areaLists();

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
      _place(order, p, tile, box);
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
      _place(order, p, tile, box);
    }
    for (final list in _parts) {
      list.sort((a, b) => a.$1.compareTo(b.$1));
    }
  }

  /// What each tile's streets keep.
  List<StreetPlan> planStreetTiles() => [
    for (var i = 0; i < grid.count; i++)
      planStreets(
        model,
        [for (final (_, p) in _parts[i]) p],
        at: grid.at(i),
        tile: grid.tileSize,
      ),
  ];

  /// Each tile's streets holding only what [plans] keep (none: as built).
  void lighten(List<StreetPlan> plans) {
    for (final (i, plan) in plans.indexed) {
      final light = applyStreetPlan([for (final (_, p) in _parts[i]) p], plan);
      _parts[i] = [
        for (final (k, (order, _)) in _parts[i].indexed) (order, light[k]),
      ];
    }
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
        extras: _nodeExtras(p, at),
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
      (byTile[grid.tileAt(x, z)] ??= []).add(t);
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
        extras: _nodeExtras(p, at),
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
    ).entries)
      e.key: _copy(
        p,
        mesh: e.value,
        position: Vector3(0, p.position.y, 0),
        extras: _nodeExtras(p, grid.at(e.key)),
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

  /// The places in a part's own extras that are the area's metres, in a
  /// tile's own (the tile's middle at [at]): a puddle's `centre`, a
  /// path's `points` and its mouths, a street's `line`, a water's
  /// `outline`, a building's doors.
  static Map<String, Object?> _nodeExtras(RoomPart p, Vector3 at) {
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
      if (e['streets'] case final List streets)
        'streets': [
          for (final s in streets)
            if (s is Map && s['line'] is List)
              {...s, 'line': moved(s['line'])}
            else
              s,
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
      for (final l in model.lights)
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

  /// Tile [i]'s .glb and its box in the world.
  (Uint8List, Map<String, Object?>) tile(int i, _Pictures pictures) {
    final at = grid.at(i);
    final parts = [for (final (_, p) in _parts[i]) p];
    final names = <String>{
      for (final p in parts)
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
            'kind': 'worldTile',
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
            ...?_tileTerrain(i),
            'weather': ?weather,
            for (final e in _tileLists(names, at).entries) e.key: e.value,
            'railRuns': ?_tileRails(parts, at),
          };
        },
      ),
    );
    return (glb, box);
  }

  /// The file there is once for the world, [file] (`backdrop`, `sky`,
  /// `pieces`), or null when the area has nothing for it.
  Uint8List? once(String file, _Pictures pictures) {
    final parts = _once[file];
    if (parts == null) return null;
    return exportRoomModelGlb(
      RoomModel(
        design,
        RoomPart(design.name, children: parts),
        model.textures,
        file == 'pieces' ? const [] : model.lights,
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

  Map<String, Object?> _areaLists() {
    final d = design, root = model.root;
    final closures = closureGameData(d);
    final shortcuts = shortcutGameData(d, root);
    final wires = d.wires ? poleWireLinks(d) : const [];
    final rails = railGameData(d, root.children);
    return {
      if ([...breakables(d), ...wallBreakables(root), ...closureBreakables(d)]
          case final bs when bs.isNotEmpty)
        'breakables': bs,
      if (fenceLayout(d).isNotEmpty)
        'fenceRuns': {
          'runs': fenceGameData(d),
          'pieces': {
            for (final p in root.children)
              if (p.name == 'fence_pieces')
                for (final c in p.children) c.name: c.extras,
          },
        },
      // (Each run whole, without its sections: a tile's file has its own.)
      if (rails != null)
        'railRuns': {
          ...rails,
          'runs': [
            for (final r in rails['runs']! as List)
              {
                for (final e in (r as Map<String, Object?>).entries)
                  if (e.key != 'sections') e.key: e.value,
              },
          ],
          'pieces': railPieceList(root),
        },
      if (wires.isNotEmpty)
        'poleWires': {
          'node': 'pole_wires',
          'links': [
            for (final ((a, b), _) in wires) ['obj_$a', 'obj_$b'],
          ],
        },
      if (liningGameData(d) case final ls when ls.isNotEmpty) 'linings': ls,
      if (rampGameData(d) case final rs when rs.isNotEmpty) 'ramps': rs,
      if (closures.isNotEmpty)
        'closures': {
          'closures': closures,
          'pieces': {
            for (final p in root.children)
              if (p.name == 'closure_pieces')
                for (final c in p.children) c.name: c.extras,
          },
        },
      if (shortcuts.isNotEmpty) 'shortcuts': shortcuts,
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
  }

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
    final x0 = grid.lineX(grid.columnOf(i)), z0 = grid.lineZ(grid.rowOf(i));
    final at = grid.at(i);
    // (Every point in the tile or on its edges.)
    final i0 = ((x0 + d.widthM / 2) / sx - 1e-9).ceil().clamp(0, t.nx - 1);
    final i1 = ((x0 + grid.tileSize + d.widthM / 2) / sx + 1e-9).floor().clamp(
      0,
      t.nx - 1,
    );
    final j0 = ((z0 + d.depthM / 2) / sz - 1e-9).ceil().clamp(0, t.nz - 1);
    final j1 = ((z0 + grid.tileSize + d.depthM / 2) / sz + 1e-9).floor().clamp(
      0,
      t.nz - 1,
    );
    final skid = _skidTerrain ??= roomSkidMarks(d, const [])['terrain'] as Map?;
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

  Map? _skidTerrain;

  /// The streets with any of their road in tile [i], by id.
  List<String> streetsIn(int i) {
    final roads = _roads ??= design.streets.isEmpty
        ? const []
        : streetGameData(design);
    final x0 = grid.lineX(grid.columnOf(i)), z0 = grid.lineZ(grid.rowOf(i));
    final out = <String>[];
    for (final r in roads) {
      final half =
          ((r['width'] as num?) ?? 0) + ((r['walk'] as num?) ?? 0) + 2.0;
      final points =
          ((r['centreLine'] as Map?)?['points'] as List?) ?? const [];
      for (final p in points.cast<List>()) {
        final x = p[0] as num, z = p[2] as num;
        if (x >= x0 - half &&
            x <= x0 + grid.tileSize + half &&
            z >= z0 - half &&
            z <= z0 + grid.tileSize + half) {
          out.add(r['id']! as String);
          break;
        }
      }
    }
    return out;
  }

  List<Map<String, Object?>>? _roads;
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
        if (!names.contains(n)) return null;
        named++;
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
  final all = roomSkidMarks(d, materials)..remove('terrain');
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

  final _byList = Map<Uint32List, String>.identity();
  final _byPixels = <(int, int, int, int), List<(Uint32List, String)>>{};

  /// The name of the picture [px] ([w] by [h], ARGB).
  String name(Uint32List px, int w, int h) {
    if (_byList[px] case final had?) {
      used.add(had);
      return had;
    }
    var hash = 0;
    for (final c in px) {
      hash = (hash * 31 + c) & 0xFFFFFFFFFFFF;
    }
    final alike = _byPixels[(w, h, px.length, hash)] ??= [];
    for (final (other, had) in alike) {
      var k = 0;
      while (k < px.length && other[k] == px[k]) {
        k++;
      }
      if (k == px.length) {
        used.add(had);
        return _byList[px] = had;
      }
    }
    final n = png(argbToPng(px, w, h));
    alike.add((px, n));
    return _byList[px] = n;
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
