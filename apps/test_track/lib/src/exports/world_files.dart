/// A big world's files as the Room Creator exports them (WORLD_FORMAT.md):
/// the map file listing the tiles, and another time's small file laid
/// over a tile. Pure Dart. A file that is not what this reads (another
/// version, a member missing or of the wrong kind) is refused with a
/// [FormatException] saying which file and what is wrong.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'glb.dart';

/// The map file's `version` this reads.
const worldFormatVersion = 1;

/// The lights-off twin of a time whose lamps are the game's choice
/// (`dawn.lightsoff`).
const lightsOffSuffix = '.lightsoff';

Never _bad(String where, String what) => throw FormatException('$where: $what');

T _need<T>(Json j, String key, String where) {
  final v = j[key];
  if (v is T) return v;
  _bad(
    where,
    v == null ? '"$key" is missing' : '"$key" should be a $T, found $v',
  );
}

double _number(Object? v, String where, String what) =>
    v is num ? v.toDouble() : _bad(where, '$what should be a number, found $v');

List<double> _numbers(Object? v, int count, String where, String what) {
  if (v is List && v.length >= count && v.every((e) => e is num)) {
    return [for (final e in v) (e as num).toDouble()];
  }
  _bad(where, '$what should be $count numbers, found $v');
}

List<String> _strings(Object? v, String where, String what) {
  if (v == null) return const [];
  if (v is List && v.every((e) => e is String)) return v.cast<String>();
  _bad(where, '$what should be a list of names, found $v');
}

/// `#RRGGBB` as ARGB (null when [v] is not one).
int? hexColour(Object? v) => v is String && v.length == 7 && v.startsWith('#')
    ? (int.tryParse(v.substring(1), radix: 16) ?? 0) | 0xFF000000
    : null;

/// One file of a tile for another time, or its far version's.
class TimeRef {
  const TimeRef(this.file, this.bytes, this.pictures);
  final String file;
  final int bytes;

  /// Pictures it uses that the tile's own list lacks.
  final List<String> pictures;
}

/// A file with its other times: a tile's far version, the sky, the
/// backdrop.
class PartRef {
  PartRef._(Json j, String where)
    : file = _need<String>(j, 'file', where),
      bytes = (j['bytes'] as num?)?.toInt() ?? 0,
      triangles = (j['triangles'] as num?)?.toInt() ?? 0,
      pictures = _strings(j['pictures'], where, 'pictures'),
      times = _times(j['times'], where);

  final String file;
  final int bytes, triangles;
  final List<String> pictures;
  final Map<String, TimeRef> times;
}

Map<String, TimeRef> _times(Object? v, String where) {
  if (v == null) return const {};
  if (v is! Json) _bad(where, '"times" should be an object, found $v');
  return {
    for (final e in v.entries)
      e.key: () {
        final t = e.value;
        final at = '$where, time ${e.key}';
        if (t is! Json) _bad(at, 'should be an object, found $t');
        return TimeRef(
          _need<String>(t, 'file', at),
          (t['bytes'] as num?)?.toInt() ?? 0,
          _strings(t['pictures'], at, 'pictures'),
        );
      }(),
  };
}

/// A tile's entry in the map file.
class TileEntry {
  TileEntry._(Json j, String where)
    : id = _need<String>(j, 'id', where),
      column = _need<num>(j, 'column', where).toInt(),
      row = _need<num>(j, 'row', where).toInt(),
      file = _need<String>(j, 'file', where),
      bytes = (j['bytes'] as num?)?.toInt() ?? 0,
      triangles = (j['triangles'] as num?)?.toInt() ?? 0,
      pictures = _strings(j['pictures'], where, 'pictures'),
      streets = _strings(j['streets'], where, 'streets'),
      times = _times(j['times'], where),
      far = j['far'] == null
          ? null
          : PartRef._(_need<Json>(j, 'far', where), '$where, far') {
    final at = _numbers(j['at'], 3, where, '"at"');
    atX = at[0];
    atY = at[1];
    atZ = at[2];
    final box = _need<Json>(j, 'box', where);
    boxMin = _numbers(box['min'], 3, where, 'box.min');
    boxMax = _numbers(box['max'], 3, where, 'box.max');
  }

  /// `<column>_<row>`.
  final String id;
  final int column, row;

  /// Where its own zero stands in the world.
  late final double atX, atY, atZ;

  /// The box round everything in it, world metres (things may stick out
  /// over its edge).
  late final List<double> boxMin, boxMax;
  final String file;
  final int bytes, triangles;

  /// The pictures it draws with (names in the map's `pictures`).
  final List<String> pictures;

  /// The streets of the world's network that run through it.
  final List<String> streets;

  /// Its other times' small files, by time (`dusk`, `dawn.lightsoff`).
  final Map<String, TimeRef> times;

  /// Its light version (null: it has none).
  final PartRef? far;
}

/// A far block's entry in the map file: one light file for a block of
/// tiles (4 x 4), shown in their place while all of them are far off.
class BlockEntry {
  BlockEntry._(
    Json j,
    String where,
    TileEntry? Function(String id) tile,
    double size,
  ) : id = _need<String>(j, 'id', where),
      part = PartRef._(j, where),
      tiles = _strings(j['tiles'], where, 'tiles') {
    if (tiles.isEmpty) _bad(where, 'covers no tiles');
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = double.negativeInfinity, z1 = double.negativeInfinity;
    for (final id in tiles) {
      final t = tile(id);
      if (t == null) _bad(where, 'covers tile $id, which the map lacks');
      entries.add(t);
      if (t.atX - size / 2 < x0) x0 = t.atX - size / 2;
      if (t.atZ - size / 2 < z0) z0 = t.atZ - size / 2;
      if (t.atX + size / 2 > x1) x1 = t.atX + size / 2;
      if (t.atZ + size / 2 > z1) z1 = t.atZ + size / 2;
    }
    minX = x0;
    minZ = z0;
    maxX = x1;
    maxZ = z1;
    final at = j['at'] == null
        ? [(x0 + x1) / 2, 0.0, (z0 + z1) / 2]
        : _numbers(j['at'], 3, where, '"at"');
    atX = at[0];
    atY = at[1];
    atZ = at[2];
  }

  /// `<column>_<row>` of the block.
  final String id;

  /// Its file, its other times' and its pictures.
  final PartRef part;

  /// The tiles it stands in for.
  final List<String> tiles;
  final List<TileEntry> entries = [];

  /// Where its own zero stands in the world (its middle, unless said).
  late final double atX, atY, atZ;

  /// The square its tiles cover, world metres.
  late final double minX, minZ, maxX, maxZ;
}

/// One time of day as the map's `timeOfDay.looks` gives it (EXPORTS.md,
/// timeOfDay).
class DayLook {
  DayLook._(Json raw, String where)
    : this._at(raw, where, _need<num>(raw, 'hour', where).toDouble());

  DayLook._at(this.raw, String where, this.hour, {this.standsIn = false})
    : name = _need<String>(raw, 'name', where),
      lightsOn = raw['lightsOn'] == true,
      lightsEitherWay = raw['lightsEitherWay'] == true,
      night = (raw['night'] as num?)?.toDouble() ?? 0;

  final Json raw;

  /// `dawn`, `day`, `dusk`, `night`.
  final String name;

  /// The hour it is at (0..24).
  final double hour;

  /// It is shown again at another hour, for a time the world's files leave
  /// out ([WorldMap.hours]).
  final bool standsIn;

  /// Lamps, lights and lit windows are on in its file.
  final bool lightsOn;

  /// It comes both ways: `<name>` with the lights on and
  /// `<name>.lightsoff` without.
  final bool lightsEitherWay;

  /// How much night (0..1).
  final double night;

  int get sky => hexColour(raw['sky']) ?? 0xFF8CC0EC;
  int get horizon => hexColour(raw['horizon']) ?? sky;
  int get fog => hexColour(raw['fog']) ?? horizon;

  /// What to multiply an added thing's colours by (a car, a person).
  int get onThings {
    final o = raw['onThings'];
    return (o is Json ? hexColour(o['multiply']) : null) ?? 0xFFFFFFFF;
  }
}

/// The map file of a world.
class WorldMap {
  WorldMap._({
    required this.raw,
    required this.name,
    required this.width,
    required this.depth,
    required this.tileSize,
    required this.columns,
    required this.rows,
    required this.lowest,
    required this.highest,
    required this.time,
    required this.looks,
    required this.pictures,
    required this.tiles,
    required this.roads,
    required this.skidMarks,
    required this.backdrop,
    required this.sky,
    required this.blocks,
  }) : _byCell = {for (final t in tiles) t.row * columns + t.column: t},
       _blockOf = {
         for (final b in blocks)
           for (final t in b.entries) t.row * columns + t.column: b,
       },
       _roadById = {
         for (final r in roads)
           if (r['id'] is String) r['id']! as String: r,
       };

  /// Reads a map file's [text]; [file] is its name, for the messages.
  factory WorldMap.parse(String text, {String file = 'world'}) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      _bad(file, 'not JSON (${e.message})');
    }
    if (decoded is! Json) _bad(file, 'not a JSON object');
    final j = decoded;
    if (j['kind'] != 'world') {
      _bad(file, 'not a world map (kind ${j['kind']})');
    }
    final version = j['version'];
    if (version != worldFormatVersion) {
      _bad(
        file,
        'version $version, and this game reads version '
        '$worldFormatVersion: export the world again, or update the game',
      );
    }
    final size = _numbers(j['size'], 2, file, '"size"');
    final tileSize = _number(j['tileSize'], file, '"tileSize"');
    if (tileSize <= 0) _bad(file, 'tileSize $tileSize');
    final columns = _need<num>(j, 'columns', file).toInt();
    final rows = _need<num>(j, 'rows', file).toInt();
    if (columns < 1 || rows < 1) _bad(file, '$columns columns, $rows rows');
    final heights = _numbers(j['heights'], 2, file, '"heights"');

    final pictures = <String, int>{};
    final p = j['pictures'];
    if (p is! Json?) _bad(file, '"pictures" should be an object');
    for (final e in (p ?? const <String, Object?>{}).entries) {
      final v = e.value;
      pictures[e.key] = v is Json ? ((v['bytes'] as num?)?.toInt() ?? 0) : 0;
    }

    final tiles = <TileEntry>[];
    final seen = <int>{};
    for (final (i, t) in _need<List>(j, 'tiles', file).indexed) {
      if (t is! Json) _bad(file, 'tile $i is not an object');
      final tile = TileEntry._(t, '$file, tile ${t['id'] ?? i}');
      final where = '$file, tile ${tile.id}';
      if (tile.column < 0 ||
          tile.column >= columns ||
          tile.row < 0 ||
          tile.row >= rows) {
        _bad(where, 'column ${tile.column}, row ${tile.row} is off the map');
      }
      if (!seen.add(tile.row * columns + tile.column)) {
        _bad(where, 'a second tile at column ${tile.column}, row ${tile.row}');
      }
      for (final n in tile.pictures) {
        if (!pictures.containsKey(n)) {
          _bad(where, 'picture $n is not in the map\'s pictures');
        }
      }
      tiles.add(tile);
    }

    final looks = <DayLook>[];
    final times = j['timeOfDay'];
    if (times is Json) {
      for (final l in (times['looks'] as List?) ?? const []) {
        if (l is Json) looks.add(DayLook._(l, '$file, timeOfDay'));
      }
    }
    looks.sort((a, b) => a.hour.compareTo(b.hour));
    // (A world whose design has no time set has neither `time` nor
    // `timeOfDay`: its files are simply as they are, called `day` here.)
    final time =
        (j['time'] as String?) ??
        (times is Json ? times['now'] as String? : null) ??
        'day';

    PartRef? part(String key) => j[key] is Json
        ? ((j[key]! as Json)['file'] == null
              ? null
              : PartRef._(j[key]! as Json, '$file, $key'))
        : null;

    final byId = {for (final t in tiles) t.id: t};
    final blocks = [
      for (final (i, b) in ((j['farBlocks'] as List?) ?? const []).indexed)
        if (b is Json)
          BlockEntry._(
            b,
            '$file, far block ${b['id'] ?? i}',
            (id) => byId[id],
            tileSize,
          )
        else
          _bad(file, 'far block $i is not an object'),
    ];

    return WorldMap._(
      raw: j,
      name: (j['name'] as String?) ?? file,
      width: size[0],
      depth: size[1],
      tileSize: tileSize,
      columns: columns,
      rows: rows,
      lowest: heights[0],
      highest: heights[1],
      time: time,
      looks: looks,
      pictures: pictures,
      tiles: tiles,
      roads: [
        for (final r in (j['roads'] as List?) ?? const [])
          if (r is Json) r,
      ],
      skidMarks: j['skidMarks'] as Json?,
      backdrop: part('backdrop'),
      sky: part('sky'),
      blocks: blocks,
    );
  }

  final Json raw;
  final String name;

  /// Metres across (along X) and deep (along Z); its middle is at 0, 0.
  final double width, depth;
  final double tileSize;
  final int columns, rows;

  /// The lowest and highest ground, metres.
  final double lowest, highest;

  /// The time the tiles' own files are at (`day`).
  final String time;

  /// Every time of day, in order of its hour.
  final List<DayLook> looks;

  /// The times the clock goes through: those of [looks] the world has
  /// files for. A world exported without a dawn has its dusk again at
  /// the dawn's hour: the night goes into the day through the same half
  /// light it came out of the last one by.
  late final List<DayLook> hours = () {
    bool has(String name) =>
        name == time ||
        (sky?.times.containsKey(name) ?? false) ||
        tiles.any((t) => t.times.containsKey(name));
    final dusk = looks.where((l) => l.name == 'dusk' && has('dusk'));
    return [
      for (final l in looks)
        if (has(l.name))
          l
        else if (l.name == 'dawn' && dusk.isNotEmpty)
          DayLook._at(dusk.first.raw, name, l.hour, standsIn: true),
    ];
  }();

  /// Every picture's file name in `pictures/`, and its size in bytes.
  final Map<String, int> pictures;
  final List<TileEntry> tiles;

  /// The one road network, world metres, each street shaped as an
  /// area's `extras.roads` entry.
  final List<Json> roads;

  /// As an area's `extras.skidMarks`, each set's picture a `file` in
  /// `pictures/`.
  final Json? skidMarks;
  final PartRef? backdrop, sky;

  /// The race tracks, whole and in world metres, each shaped as an
  /// area's `extras.tracks` entry.
  List<Json> get tracks => list('tracks');

  /// A member of the map file that is a list of things for the whole
  /// world, in world metres, as an area's extras have it: `fenceRuns`,
  /// `linings`, `closures`, `poleWires`, `ramps`, `tracks`,
  /// `shortcuts` (empty when the map has none).
  List<Json> list(String key) => [
    for (final v in (raw[key] as List?) ?? const [])
      if (v is Json) v,
  ];

  /// The loose fence and closure pieces to copy (`pieces: {file}`) and
  /// the whole design (`design: {file}`), when the map names them.
  String? get piecesFile => _fileOf('pieces');
  String? get designFile => _fileOf('design');
  String? _fileOf(String key) =>
      raw[key] is Json ? (raw[key]! as Json)['file'] as String? : null;

  /// Whether any tile has a light version.
  late final bool hasFarTiles = tiles.any((t) => t.far != null);

  /// The far blocks (`farBlocks`; empty: the world has none).
  final List<BlockEntry> blocks;
  final Map<int, BlockEntry> _blockOf;

  /// The far block that stands in for the tile at [column], [row]
  /// (null: none does).
  BlockEntry? blockAt(int column, int row) =>
      column < 0 || column >= columns || row < 0 || row >= rows
      ? null
      : _blockOf[row * columns + column];

  /// The widest a block is, metres, and the narrowest in tiles.
  late final double blockSpan = blocks.fold(
    0.0,
    (m, b) =>
        [m, b.maxX - b.minX, b.maxZ - b.minZ].reduce((a, c) => a > c ? a : c),
  );
  late final int blockStride = blocks.isEmpty
      ? 1
      : blocks
            .map(
              (b) => [
                (b.maxX - b.minX) / tileSize,
                (b.maxZ - b.minZ) / tileSize,
              ].reduce((a, c) => a < c ? a : c).round(),
            )
            .reduce((a, c) => a < c ? a : c)
            .clamp(1, 1 << 20);

  /// How far a tile's `box` counts beyond what it says when the squares
  /// it reaches are worked out: a car's length, the most anything asks
  /// round a point ([overCell]), metres.
  static const reachMargin = 5.0;

  /// The most any tile sticks out over its own square, metres, and how
  /// many tiles over that (with [reachMargin]) can touch. (Worked out
  /// from every tile's `box` as the world opens: a long bridge or a big
  /// building may reach more than one tile over.)
  late final double overhang = tiles.fold(0.0, (m, e) {
    final (x0, z0, x1, z1) = reachOf(e);
    final h = tileSize / 2;
    return [
      m,
      e.atX - h - x0,
      e.atZ - h - z0,
      x1 - e.atX - h,
      z1 - e.atZ - h,
    ].reduce(math.max);
  });
  late final int tilesOver = ((overhang + reachMargin) / tileSize).ceil();

  /// The tiles that reach to within [reachMargin] of each square, its
  /// own first; squares off the map's sides count too ([tilesOver] of
  /// them all round).
  late final Map<int, List<TileEntry>> _over = () {
    final out = <int, List<TileEntry>>{};
    for (final t in tiles) {
      (out[_overKey(t.column, t.row)] ??= []).add(t);
    }
    const by = reachMargin;
    for (final t in tiles) {
      final (x0, z0, x1, z1) = reachOf(t);
      for (var r = rowOf(z0 - by); r <= rowOf(z1 + by); r++) {
        for (var c = columnOf(x0 - by); c <= columnOf(x1 + by); c++) {
          if (c == t.column && r == t.row) continue;
          (out[_overKey(c, r)] ??= []).add(t);
        }
      }
    }
    return out;
  }();
  int _overKey(int c, int r) =>
      (r + tilesOver + 1) * (columns + 2 * tilesOver + 2) + c + tilesOver + 1;

  /// The tiles whose reach comes within [reachMargin] of the square at
  /// [column], [row]: its own first, then the others, however far off
  /// their own squares are.
  List<TileEntry> overCell(int column, int row) =>
      column < -tilesOver ||
          column >= columns + tilesOver ||
          row < -tilesOver ||
          row >= rows + tilesOver
      ? const []
      : _over[_overKey(column, row)] ?? const [];

  final Map<int, TileEntry> _byCell;
  final Map<String, Json> _roadById;

  /// How far tile [e] reaches along X and Z, world metres: its square,
  /// and its box where things in it stick out over the square's edge (a
  /// building whose middle is in it is whole in it, with the ground
  /// under it, though it stands partly on the next tile's square).
  /// (minX, minZ, maxX, maxZ.)
  (double, double, double, double) reachOf(TileEntry e) {
    final half = tileSize / 2;
    return (
      math.min(e.atX - half, e.boxMin[0]),
      math.min(e.atZ - half, e.boxMin[2]),
      math.max(e.atX + half, e.boxMax[0]),
      math.max(e.atZ + half, e.boxMax[2]),
    );
  }

  /// The tile at [column], [row] (null: none there, or off the map).
  TileEntry? tileAt(int column, int row) =>
      column < 0 || column >= columns || row < 0 || row >= rows
      ? null
      : _byCell[row * columns + column];

  /// The column and the row the world point ([x], [z]) is in (they may
  /// be off the map).
  int columnOf(double x) => ((x + width / 2) / tileSize).floor();
  int rowOf(double z) => ((z + depth / 2) / tileSize).floor();

  Json? road(String id) => _roadById[id];

  DayLook? look(String name) {
    for (final l in looks) {
      if (l.name == name) return l;
    }
    return null;
  }
}

/// Another time's small file for a tile: which lists of the tile take
/// new data and which members of its JSON change.
class TimeFile {
  TimeFile._(this.glb, this.tile, this.time, this.base, this.lightsOn);

  /// Reads [bytes]; [file] is its name, for the messages.
  factory TimeFile.parse(Uint8List bytes, {String file = 'time file'}) {
    final GlbFile glb;
    try {
      glb = GlbFile.parse(bytes);
    } on FormatException catch (e) {
      _bad(file, e.message);
    } on RangeError {
      _bad(file, 'cut short');
    }
    final x = glb.extras;
    final time = x['time'];
    if (time is! String) _bad(file, 'not a time\'s file (no extras.time)');
    final t = TimeFile._(
      glb,
      switch (x['tile']) {
        final Json j => j['id'] as String?,
        final String s => s,
        _ => null,
      },
      time,
      x['base'] as String?,
      x['lightsOn'] == true,
    );
    for (final r in t._replace) {
      if (r is! Json || r['accessor'] is! int || r['with'] is! int) {
        _bad(file, 'replace entry $r should be {accessor, with}');
      }
      if ((r['with']! as int) >= glb.accessorCount) {
        _bad(file, 'replace names its accessor ${r['with']}, which it lacks');
      }
    }
    for (final s in t._set) {
      if (s is! List || s.length != 2 || s[0] is! String) {
        _bad(file, 'set entry $s should be [pointer, value]');
      }
    }
    return t;
  }

  final GlbFile glb;

  /// The tile it is for (its id; null: not said), its time, the time of
  /// the file it is laid over, and whether the lights are on at it.
  final String? tile;
  final String time;
  final String? base;
  final bool lightsOn;

  List get _replace => (glb.extras['replace'] as List?) ?? const [];
  List get _set => (glb.extras['set'] as List?) ?? const [];

  /// Each `(the tile's accessor, this file's accessor with its data)`.
  Iterable<(int, int)> get replace sync* {
    for (final r in _replace) {
      yield ((r as Json)['accessor']! as int, r['with']! as int);
    }
  }

  /// Each `(JSON Pointer into the tile's glTF JSON, its new value)`.
  Iterable<(String, Object?)> get set sync* {
    for (final s in _set) {
      yield ((s as List)[0] as String, s[1]);
    }
  }

  /// The tile's accessors that take new data, each with this file's.
  Map<int, int> get replaced => {for (final (a, w) in replace) a: w};

  /// Checks that this file's accessor [w] can stand in for [tile]'s
  /// accessor [a]: the same count and kind.
  void checkReplace(GlbFile tile, int a, int w, String file) {
    if (a < 0 || a >= tile.accessorCount) {
      _bad(
        file,
        'replace names accessor $a, and the tile has only '
        '${tile.accessorCount}',
      );
    }
    final ta = tile.accessorInfo(a), wa = glb.accessorInfo(w);
    if (ta['count'] != wa['count'] ||
        ta['type'] != wa['type'] ||
        ta['componentType'] != wa['componentType']) {
      _bad(
        file,
        'accessor $w (${wa['count']} ${wa['type']} of '
        '${wa['componentType']}) cannot replace the tile\'s $a '
        '(${ta['count']} ${ta['type']} of ${ta['componentType']})',
      );
    }
  }

  /// The tile's nodes whose own entry this time changes, each as it is
  /// then (a copy; [nodes] is the tile's list).
  Map<int, Json> changedNodes(List<Json> nodes, {String file = 'time file'}) {
    final out = <int, Json>{};
    for (final (pointer, value) in set) {
      if (!pointer.startsWith('/nodes/')) continue;
      final parts = pointer.split('/');
      final i = int.tryParse(parts[2]);
      if (i == null || i < 0 || i >= nodes.length) {
        _bad(file, 'set $pointer: the tile has no such node');
      }
      final node = out[i] ??= _copy(nodes[i]) as Json;
      if (parts.length == 3) {
        if (value is! Json) _bad(file, 'set $pointer: a node must stay one');
        out[i] = _copy(value) as Json;
      } else {
        setPointer(node, '/${parts.sublist(3).join('/')}', value, file);
      }
    }
    return out;
  }
}

Object? _copy(Object? v) => switch (v) {
  final Map m => <String, Object?>{
    for (final e in m.entries) e.key as String: _copy(e.value),
  },
  final List l => [for (final e in l) _copy(e)],
  _ => v,
};

/// Sets the member of [root] that the JSON Pointer [pointer] names to
/// [value] (null: removes it). A list's index one past its end adds.
void setPointer(Object? root, String pointer, Object? value, String file) {
  if (pointer.isEmpty || !pointer.startsWith('/')) {
    _bad(file, 'set "$pointer": not a JSON Pointer');
  }
  final parts = [
    for (final p in pointer.substring(1).split('/'))
      p.replaceAll('~1', '/').replaceAll('~0', '~'),
  ];
  var at = root;
  for (final (i, p) in parts.indexed) {
    final last = i == parts.length - 1;
    if (at is Map) {
      if (last) {
        if (value == null) {
          at.remove(p);
        } else {
          at[p] = _copy(value);
        }
        return;
      }
      if (!at.containsKey(p)) _bad(file, 'set $pointer: no "$p" there');
      at = at[p];
    } else if (at is List) {
      final k = int.tryParse(p);
      if (k == null || k < 0 || k > at.length || (!last && k == at.length)) {
        _bad(file, 'set $pointer: no place $p in a list of ${at.length}');
      }
      if (last) {
        if (k == at.length) {
          at.add(_copy(value));
        } else {
          at[k] = _copy(value);
        }
        return;
      }
      at = at[k];
    } else {
      _bad(file, 'set $pointer: "$p" is inside a plain value');
    }
  }
}

/// A tile's file with another time's small file laid over it: that
/// time's whole file ([tile] and [time] are the two files' bytes).
Uint8List applyTimeFile(
  Uint8List tile,
  Uint8List time, {
  String file = 'time file',
}) {
  final base = GlbFile.parse(tile);
  final t = TimeFile.parse(time, file: file);
  final bin = Uint8List.fromList(base.bin);
  for (final (a, w) in t.replace) {
    t.checkReplace(base, a, w, file);
    final (offset, length) = base.accessorRange(a);
    bin.setRange(offset, offset + length, t.glb.accessorBytes(w));
  }
  for (final (pointer, value) in t.set) {
    setPointer(base.json, pointer, value, file);
  }
  return GlbFile.encode(base.json, bin);
}
