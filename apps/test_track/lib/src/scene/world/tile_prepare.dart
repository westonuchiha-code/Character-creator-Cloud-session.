/// One file of a big world (a tile, its far version, the sky, the
/// backdrop) made ready off the UI thread: read from disk, its ground
/// and walls worked out for the driving ([Area.tile]), its meshes
/// joined for drawing ([prepareModel]) and its colours at the times of
/// day wanted.
///
/// The colours of two times are mixed per vertex while the clock runs,
/// so each joined vertex has to know which entry of the file's colour
/// lists it came from. The file is handed to engine3d's loader with
/// every `COLOR_0` list holding running numbers in place of colours;
/// what comes out as a vertex's "colour" is that number ([_Ids]). A
/// time's colours are then one flat table ([PreparedTile.tables]) and
/// a mesh's colours `table[number]`.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../../exports/glb.dart';
import '../../exports/world_files.dart';
import '../../exports/world_source.dart';
import '../../world/area.dart';
import '../../world/rails.dart';
import '../../world/roads.dart';
import '../../world/tracks.dart';
import '../prepared.dart';

/// The groups a tile's meshes are joined in: always there, there only
/// while the lights are on (glows, halos, lit windows), there only
/// while they are off (the lamps' unlit twins).
const groupAlways = '',
    groupLightsOn = 'lights on',
    groupLightsOff = 'lights off';

/// What to make ready.
class TileJob {
  const TileJob({
    required this.source,
    required this.id,
    required this.file,
    required this.baseKey,
    required this.baseLightsOn,
    required this.files,
    required this.tableKeys,
    required this.fromKey,
    required this.toKey,
    required this.blend,
    this.lightsKey,
    this.collide = false,
    this.roads = const [],
    this.tracks = const [],
    this.skidMarks,
    this.rails,
    this.atX = 0,
    this.atZ = 0,
    this.cell,
    this.apart = const [],
    this.keepOrder = false,
    this.maxVertices,
  });

  final WorldSource source;

  /// For messages: the tile's id, `sky`.
  final String id;

  /// Its file, from the map file's folder.
  final String file;

  /// The time [file] is at and whether its lights are on.
  final String baseKey;
  final bool baseLightsOn;

  /// Its other times' files, by time.
  final Map<String, String> files;

  /// The times to work the colours out for.
  final List<String> tableKeys;

  /// The colours to start with: [blend] (0..1) of the way from
  /// [fromKey]'s to [toKey]'s.
  final String fromKey, toKey;
  final double blend;

  /// A time whose lights are the other way from [file]'s (null: none):
  /// it tells which nodes switch with the lights.
  final String? lightsKey;

  /// Work out the ground and walls too, with the world's [roads]
  /// through the tile and its [skidMarks]; the tile stands at ([atX],
  /// [atZ]).
  final bool collide;
  final List<Json> roads;

  /// The world's race tracks (their barriers are walls).
  final List<Json> tracks;
  final Json? skidMarks;

  /// The world's `railRuns`: what a hit does to each kind.
  final Json? rails;
  final double atX, atZ;

  /// The size of the squares the meshes are joined in, metres.
  final double? cell;

  /// Nodes kept as things of their own, in their own space, by name
  /// (the sun and the moon turn).
  final List<String> apart;
  final bool keepOrder;

  /// The most vertices in one joined mesh (null: no limit).
  final int? maxVertices;
}

/// Which file of a world to make ready, said in a few words: a
/// background worker that has the map itself ([tileJobFor]) needs no
/// more.
class TileRequest {
  const TileRequest({
    this.column = 0,
    this.row = 0,
    this.part,
    this.block,
    this.full = true,
    required this.fromKey,
    required this.toKey,
    required this.blend,
    this.cell = 50,
    this.maxVertices,
  });

  /// The tile's place on the map; or [part]: `sky` or `backdrop`.
  final int column, row;
  final String? part;

  /// Or a far block: its place in the map's `blocks`.
  final int? block;

  /// In full, with its ground and walls (else its far version).
  final bool full;
  final String fromKey, toKey;
  final double blend;
  final double cell;
  final int? maxVertices;
}

/// Whether the lights are on in the file of time [key] of [map].
bool lightsOnAt(WorldMap map, String key) =>
    !key.endsWith(lightsOffSuffix) &&
    (map.look(key.split('.').first)?.lightsOn ?? false);

/// The whole job for [r] in the world of [map].
TileJob tileJobFor(WorldMap map, WorldSource source, TileRequest r) {
  final base = map.time;
  final baseOn = lightsOnAt(map, base);
  final TileEntry? entry;
  final String id, file;
  final Map<String, TimeRef> times;
  if (r.block case final int block) {
    final b = map.blocks[block];
    entry = null;
    id = 'block ${b.id}';
    file = b.part.file;
    times = b.part.times;
  } else if (r.part case final String part) {
    final ref = part == 'sky' ? map.sky : map.backdrop;
    if (ref == null) throw FormatException('the world has no $part');
    entry = null;
    id = part;
    file = ref.file;
    times = ref.times;
  } else {
    entry = map.tileAt(r.column, r.row);
    if (entry == null) {
      throw FormatException('no tile at column ${r.column}, row ${r.row}');
    }
    if (r.full) {
      id = entry.id;
      file = entry.file;
      times = entry.times;
    } else {
      final far = entry.far;
      if (far == null) throw FormatException('${entry.id}: no far version');
      id = '${entry.id} far';
      file = far.file;
      times = far.times;
    }
  }
  // (A file without that time's own version shows as it is.)
  String have(String k) => k == base || times.containsKey(k) ? k : base;
  String? lights;
  for (final k in times.keys) {
    if (lightsOnAt(map, k) != baseOn) {
      lights = k;
      break;
    }
  }
  final tile = r.part == null && r.block == null && r.full;
  return TileJob(
    source: source,
    id: id,
    file: file,
    baseKey: base,
    baseLightsOn: baseOn,
    files: {for (final e in times.entries) e.key: e.value.file},
    // (The sky and the backdrop are small: every time at once.)
    tableKeys: r.part != null
        ? [...times.keys]
        : [have(r.fromKey), have(r.toKey)],
    fromKey: have(r.fromKey),
    toKey: have(r.toKey),
    blend: r.blend,
    lightsKey: lights,
    collide: tile,
    roads: tile ? [for (final s in entry!.streets) ?map.road(s)] : const [],
    tracks: tile ? map.tracks : const [],
    skidMarks: map.skidMarks,
    rails: tile ? map.raw['railRuns'] as Json? : null,
    atX: entry?.atX ?? 0,
    atZ: entry?.atZ ?? 0,
    cell: tile ? r.cell : null,
    apart: r.part == 'sky' ? const ['sky_sun', 'sky_moon'] : const [],
    keepOrder: r.part != null,
    maxVertices: r.maxVertices,
  );
}

/// Where the colours of a file's lists lie in its tables: what a later
/// job needs to read another time's colours ([prepareTimeTable]).
class ColourLayout {
  ColourLayout(this.accessors, this.offsets, this.counts, this.length);

  /// The file's colour lists (accessors), where each starts in a table
  /// and how many colours it has.
  final List<int> accessors, offsets, counts;

  /// A table's length (its last entry is white, for vertices without a
  /// colour).
  final int length;
}

class PreparedTile {
  PreparedTile({
    required this.id,
    required this.area,
    required this.model,
    required this.ids,
    required this.tables,
    required this.layout,
    required this.movers,
    required this.extras,
    required this.readMs,
    required this.areaMs,
    required this.modelMs,
    required this.bytes,
  });

  final String id;

  /// The ground and walls (null: not asked for).
  final Area? area;
  final PreparedModel model;

  /// For each of the model's meshes: each vertex's place in a table
  /// (null: its colours never change).
  final List<Uint32List?> ids;

  /// The colours at each time asked for, ARGB.
  final Map<String, Uint32List> tables;
  final ColourLayout layout;

  /// The nodes kept apart: each one's place (translation 3, rotation 4,
  /// scale 3) at every time read.
  final Map<String, Map<String, Float64List>> movers;

  /// The file's extras (a sky's and a backdrop's only: a tile's are its
  /// [area]'s).
  final Json extras;

  /// How long reading the files, the ground and the meshes took, and
  /// how many bytes were read.
  final double readMs, areaMs, modelMs;
  final int bytes;

  int get vertices => model.meshes.fold(0, (n, m) => n + m.mesh.vertexCount);
}

/// engine3d's loader's own way from a linear channel to an sRGB byte.
int _srgb(double x) {
  final c = x.clamp(0.0, 1.0);
  final s = c <= 0.0031308 ? c * 12.92 : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
  return (s * 255).round().clamp(0, 255);
}

double _linear(int byte) {
  final x = byte / 255;
  return x <= 0.04045 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4) * 1.0;
}

/// The numbers that stand in for colours, and back.
class _Ids {
  _Ids._();
  static final instance = _Ids._();

  /// A 16-bit linear value's sRGB byte.
  late final Uint8List srgbOf16 = () {
    final out = Uint8List(65536);
    for (var i = 0; i < 65536; i++) {
      out[i] = _srgb(i / 65535);
    }
    return out;
  }();

  /// The 16-bit and the float linear value the loader turns back into
  /// each byte.
  late final Uint16List linear16 = () {
    final out = Uint16List(256);
    for (var b = 0; b < 256; b++) {
      out[b] = (_linear(b) * 65535).round();
      if (srgbOf16[out[b]] != b) {
        throw StateError('colour numbers: byte $b does not come back');
      }
    }
    return out;
  }();
  late final Float32List linearFloat = () {
    final out = Float32List(256);
    for (var b = 0; b < 256; b++) {
      out[b] = _linear(b);
      if (_srgb(out[b]) != b) {
        throw StateError('colour numbers: byte $b does not come back');
      }
    }
    return out;
  }();
}

/// Mixes ARGB [a] toward [b] by [t] 256ths (0: [a] exactly, 256: [b]).
@pragma('vm:prefer-inline')
int mixColour(int a, int b, int t) {
  final s = 256 - t;
  final rb =
      (((a & 0xFF00FF) * s + (b & 0xFF00FF) * t + 0x800080) >> 8) & 0xFF00FF;
  final g = (((a & 0xFF00) * s + (b & 0xFF00) * t + 0x8000) >> 8) & 0xFF00;
  return 0xFF000000 | rb | g;
}

/// Fills [out] with each vertex's colour [t] 256ths of the way from
/// table [from] to table [to]; [ids] are the vertices' places in them.
/// True when any colour changed.
bool fillColours(
  Uint32List out,
  Uint32List ids,
  Uint32List from,
  Uint32List to,
  int t,
) {
  var changed = false;
  final n = ids.length;
  if (t <= 0 || identical(from, to)) {
    for (var i = 0; i < n; i++) {
      final c = from[ids[i]];
      if (out[i] != c) {
        out[i] = c;
        changed = true;
      }
    }
  } else if (t >= 256) {
    for (var i = 0; i < n; i++) {
      final c = to[ids[i]];
      if (out[i] != c) {
        out[i] = c;
        changed = true;
      }
    }
  } else {
    for (var i = 0; i < n; i++) {
      final k = ids[i];
      final c = mixColour(from[k], to[k], t);
      if (out[i] != c) {
        out[i] = c;
        changed = true;
      }
    }
  }
  return changed;
}

Never _bad(String file, String what) => throw FormatException('$file: $what');

bool _hidden(Json node) {
  final e = node['extras'];
  if (e is Map && e['visible'] == false) return true;
  final ext = node['extensions'];
  if (ext is Map) {
    final v = ext['KHR_node_visibility'];
    if (v is Map && v['visible'] == false) return true;
  }
  return false;
}

/// Which nodes show, their parents counted in.
List<bool> _shown(GlbFile glb, Map<int, Json> changed) {
  final out = List.filled(glb.nodes.length, false);
  void visit(int i, bool shown) {
    final s = shown && !_hidden(changed[i] ?? glb.nodes[i]);
    out[i] = s;
    for (final c in glb.childrenOf(i)) {
      visit(c, s);
    }
  }

  for (final r in glb.roots) {
    visit(r, true);
  }
  return out;
}

/// The file's colour lists, in the order its meshes name them.
ColourLayout _layoutOf(GlbFile glb, String file) {
  final accessors = <int>[], offsets = <int>[], counts = <int>[];
  final seen = <int>{};
  var at = 0;
  for (final m in ((glb.json['meshes'] as List?) ?? const []).cast<Json>()) {
    for (final p in ((m['primitives'] as List?) ?? const []).cast<Json>()) {
      final a = (p['attributes'] as Json?)?['COLOR_0'];
      if (a is! int || !seen.add(a)) continue;
      final info = glb.accessorInfo(a);
      final type = info['componentType'];
      final ok = (type == 5123 && info['normalized'] == true) || type == 5126;
      if (!ok || (info['type'] != 'VEC3' && info['type'] != 'VEC4')) {
        _bad(
          file,
          'COLOR_0 list $a is ${info['type']} of $type: only 16-bit '
          'normalized or float colours are read',
        );
      }
      accessors.add(a);
      offsets.add(at);
      final count = info['count']! as int;
      counts.add(count);
      at += count;
    }
  }
  if (at >= 0xFFFFFF) _bad(file, '$at coloured vertices: too many for a tile');
  return ColourLayout(accessors, offsets, counts, at + 1);
}

/// Reads the colours in [bytes] (a list as [info] says) into [out] from
/// [at].
void _readColours(Uint8List bytes, Json info, Uint32List out, int at) {
  final parts = info['type'] == 'VEC4' ? 4 : 3;
  final count = info['count']! as int;
  final d = ByteData.sublistView(bytes);
  if (info['componentType'] == 5123) {
    final lut = _Ids.instance.srgbOf16;
    for (var i = 0; i < count; i++) {
      final o = i * parts * 2;
      out[at + i] =
          0xFF000000 |
          lut[d.getUint16(o, Endian.little)] << 16 |
          lut[d.getUint16(o + 2, Endian.little)] << 8 |
          lut[d.getUint16(o + 4, Endian.little)];
    }
  } else {
    for (var i = 0; i < count; i++) {
      final o = i * parts * 4;
      out[at + i] =
          0xFF000000 |
          _srgb(d.getFloat32(o, Endian.little)) << 16 |
          _srgb(d.getFloat32(o + 4, Endian.little)) << 8 |
          _srgb(d.getFloat32(o + 8, Endian.little));
    }
  }
}

/// A copy of the file's [bytes] with running numbers in its colour
/// lists.
Uint8List _numbered(GlbFile glb, Uint8List bytes, ColourLayout layout) {
  final out = Uint8List.fromList(bytes);
  // (Where the binary chunk's data starts in the file.)
  final binAt =
      20 + ByteData.sublistView(bytes).getUint32(12, Endian.little) + 8;
  final d = ByteData.sublistView(out);
  final ids = _Ids.instance;
  for (final (k, a) in layout.accessors.indexed) {
    final info = glb.accessorInfo(a);
    final (offset, _) = glb.accessorRange(a);
    final parts = info['type'] == 'VEC4' ? 4 : 3;
    final wide = info['componentType'] == 5126;
    final first = layout.offsets[k];
    for (var i = 0; i < layout.counts[k]; i++) {
      final id = first + i;
      final r = (id >> 16) & 255, g = (id >> 8) & 255, b = id & 255;
      if (wide) {
        final o = binAt + offset + i * parts * 4;
        d
          ..setFloat32(o, ids.linearFloat[r], Endian.little)
          ..setFloat32(o + 4, ids.linearFloat[g], Endian.little)
          ..setFloat32(o + 8, ids.linearFloat[b], Endian.little);
        if (parts == 4) d.setFloat32(o + 12, 1, Endian.little);
      } else {
        final o = binAt + offset + i * parts * 2;
        d
          ..setUint16(o, ids.linear16[r], Endian.little)
          ..setUint16(o + 2, ids.linear16[g], Endian.little)
          ..setUint16(o + 4, ids.linear16[b], Endian.little);
        if (parts == 4) d.setUint16(o + 6, 65535, Endian.little);
      }
    }
  }
  return out;
}

/// A time's colours: the tile's own ([base]) with the lists [time]
/// replaces.
Uint32List _tableOf(
  Uint32List base,
  GlbFile glb,
  ColourLayout layout,
  TimeFile time,
  String file,
) {
  final out = Uint32List.fromList(base);
  final replaced = time.replaced;
  for (final (k, a) in layout.accessors.indexed) {
    final w = replaced[a];
    if (w == null) continue;
    time.checkReplace(glb, a, w, file);
    _readColours(
      time.glb.accessorBytes(w),
      time.glb.accessorInfo(w),
      out,
      layout.offsets[k],
    );
  }
  return out;
}

Float64List _trs(Json node) {
  double at(Object? list, int i, double otherwise) =>
      list is List ? (list[i] as num).toDouble() : otherwise;
  final t = node['translation'], r = node['rotation'], s = node['scale'];
  return Float64List(10)
    ..[0] = at(t, 0, 0)
    ..[1] = at(t, 1, 0)
    ..[2] = at(t, 2, 0)
    ..[3] = at(r, 0, 0)
    ..[4] = at(r, 1, 0)
    ..[5] = at(r, 2, 0)
    ..[6] = at(r, 3, 1)
    ..[7] = at(s, 0, 1)
    ..[8] = at(s, 1, 1)
    ..[9] = at(s, 2, 1);
}

/// Makes [job]'s file ready (a background job).
Future<PreparedTile> prepareTile(TileJob job) async {
  final clock = Stopwatch()..start();
  final Uint8List bytes;
  try {
    bytes = await job.source.read(job.file);
  } on Object catch (e) {
    _bad(job.file, 'cannot be read ($e)');
  }
  var read = bytes.length;
  final GlbFile glb;
  try {
    glb = GlbFile.parse(bytes);
  } on FormatException catch (e) {
    _bad(job.file, e.message);
  } on RangeError {
    _bad(job.file, 'cut short');
  }
  final wanted = {...job.tableKeys, job.fromKey, job.toKey, ?job.lightsKey}
    ..remove(job.baseKey);
  final times = <String, TimeFile>{};
  for (final key in wanted) {
    final file = job.files[key];
    if (file == null) _bad(job.file, 'has no file for the time "$key"');
    final Uint8List b;
    try {
      b = await job.source.read(file);
    } on Object catch (e) {
      _bad(file, 'cannot be read ($e)');
    }
    read += b.length;
    times[key] = TimeFile.parse(b, file: file);
  }
  final readMs = clock.elapsedMicroseconds / 1000;

  // The ground and the walls.
  clock.reset();
  Area? area;
  if (job.collide) {
    area = Area.tile(
      job.id,
      glb,
      worldRoads: readRoads({'roads': job.roads}),
      worldTracks: readTracks({'tracks': job.tracks}),
      atX: job.atX,
      atZ: job.atZ,
      skidMarks: job.skidMarks,
      worldRails: job.rails,
    );
  }
  final areaMs = clock.elapsedMicroseconds / 1000;

  // The colours.
  clock.reset();
  final layout = _layoutOf(glb, job.file);
  final base = Uint32List(layout.length);
  for (final (k, a) in layout.accessors.indexed) {
    _readColours(
      glb.accessorBytes(a),
      glb.accessorInfo(a),
      base,
      layout.offsets[k],
    );
  }
  base[layout.length - 1] = 0xFFFFFFFF;
  final tables = <String, Uint32List>{job.baseKey: base};
  Uint32List table(String key) =>
      tables[key] ??= _tableOf(base, glb, layout, times[key]!, job.files[key]!);
  for (final key in {...job.tableKeys, job.fromKey, job.toKey}) {
    table(key);
  }

  // Which nodes come and go with the lights.
  final shown = _shown(glb, const {});
  final lights = job.lightsKey == null ? null : times[job.lightsKey!]!;
  final other = lights == null
      ? shown
      : _shown(
          glb,
          lights.changedNodes(glb.nodes, file: job.files[job.lightsKey!]!),
        );
  final apart = <int, String>{};
  final movers = <String, Map<String, Float64List>>{};
  for (final name in job.apart) {
    final top = glb.nodeNamed(name);
    if (top == null) continue;
    void under(int i) {
      apart[i] = name;
      glb.childrenOf(i).forEach(under);
    }

    under(top);
    movers[name] = {
      job.baseKey: _trs(glb.nodes[top]),
      for (final e in times.entries)
        e.key: _trs(
          e.value.changedNodes(glb.nodes, file: job.files[e.key]!)[top] ??
              glb.nodes[top],
        ),
    };
  }

  final rails = job.collide ? railNodesOf(glb.extras) : const <String>{};
  final model = await prepareModel(
    glb,
    _numbered(glb, bytes, layout),
    cell: job.cell,
    keepOrder: job.keepOrder,
    maxVertices: job.maxVertices,
    entire: rails.isEmpty ? null : (node) => rails.contains(glb.nameOf(node)),
    place: (node, _) {
      final a = shown[node], b = other[node];
      if (!a && !b) return null;
      if (apart[node] case final String name) {
        return (group: name, origin: glb.nodeNamed(name));
      }
      if (a && b) return (group: groupAlways, origin: null);
      // (Shown in one only: whichever has its lights on.)
      return (
        group: a == job.baseLightsOn ? groupLightsOn : groupLightsOff,
        origin: null,
      );
    },
  );

  // Each mesh: the numbers out, the colours in.
  final from = table(job.fromKey), to = table(job.toKey);
  final t = (job.blend.clamp(0.0, 1.0) * 256).round();
  final white = layout.length - 1;
  final ids = <Uint32List?>[];
  for (final m in model.meshes) {
    final colours = m.mesh.colors;
    if (colours == null) {
      ids.add(null);
      continue;
    }
    final own = Uint32List(colours.length);
    var any = false;
    for (var i = 0; i < own.length; i++) {
      final id = colours[i] & 0xFFFFFF;
      if (id >= white) {
        own[i] = white;
      } else {
        own[i] = id;
        any = true;
      }
    }
    if (!any) {
      colours.fillRange(0, colours.length, 0xFFFFFFFF);
      ids.add(null);
      continue;
    }
    fillColours(colours, own, from, to, t);
    ids.add(own);
  }
  // (Only the tables asked for go back: the lights' file was read for
  // its nodes.)
  final keep = {...job.tableKeys, job.fromKey, job.toKey, job.baseKey};
  tables.removeWhere((k, _) => !keep.contains(k));
  return PreparedTile(
    id: job.id,
    area: area,
    model: model,
    ids: ids,
    tables: tables,
    layout: layout,
    movers: movers,
    extras: job.keepOrder ? glb.extras : const {},
    readMs: readMs,
    areaMs: areaMs,
    modelMs: clock.elapsedMicroseconds / 1000,
    bytes: read,
  );
}

/// What [prepareTimeTable] reads.
typedef TimeTableJob = ({WorldSource source, String file, ColourLayout layout});

/// Another time's colours for a tile already loaded (a background
/// job): each list of the tile that time replaces, as (where it starts
/// in a table, its colours). The rest of that time's table is the
/// tile's own.
Future<List<(int, Uint32List)>> prepareTimeTable(TimeTableJob job) async {
  final Uint8List bytes;
  try {
    bytes = await job.source.read(job.file);
  } on Object catch (e) {
    _bad(job.file, 'cannot be read ($e)');
  }
  final time = TimeFile.parse(bytes, file: job.file);
  final replaced = time.replaced;
  final out = <(int, Uint32List)>[];
  for (final (k, a) in job.layout.accessors.indexed) {
    final w = replaced[a];
    if (w == null) continue;
    final info = time.glb.accessorInfo(w);
    if (info['count'] != job.layout.counts[k]) {
      _bad(
        job.file,
        'accessor $w has ${info['count']} colours for the tile\'s '
        '${job.layout.counts[k]}',
      );
    }
    final colours = Uint32List(job.layout.counts[k]);
    _readColours(time.glb.accessorBytes(w), info, colours, 0);
    out.add((job.layout.offsets[k], colours));
  }
  return out;
}

/// Pictures' bytes, read in one background job.
Future<List<Uint8List>> readWorldFiles(
  (WorldSource source, List<String> files) job,
) async => [for (final f in job.$2) await job.$1.read(f)];
