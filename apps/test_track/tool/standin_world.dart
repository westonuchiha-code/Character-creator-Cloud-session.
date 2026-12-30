// A STAND-IN world, until the Room Creator exports real ones: three of
// its sample areas (Town streets, Interchange, The works: each 100 m)
// laid side by side as tiles in the big world's file format
// (WORLD_FORMAT.md), with shared pictures, a small file a time of day,
// a crude far version of each tile and one road network.
//
// Temporary, and kept apart from everything else on purpose: the game
// only reads the files this writes. When real worlds exist, the game
// points at one (`tiledWorlds` in lib/src/exports/world_source.dart)
// and this file and its test can go. Nothing here cares how it looks.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:room_kit/room_kit.dart';
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/sim/ground.dart';

/// The stand-in's name: its map file is `<name>.world.json`.
const standinName = 'standin';

/// What the stand-in's files hold: written again when this changes.
const standinVersion = 5;

/// Which sample stands where: a letter a tile, rows from the back (-Z)
/// to the front, columns from the left (-X). T: Town streets, I:
/// Interchange (its highway runs back to front, its `cross` road joins
/// the neighbours' streets), W: The works (its works road joins the
/// town's; its dock road ends at the next tile's edge unless that is
/// The works too).
///
/// To keep the stand-in small on disk (about 110 MB instead of 600),
/// the tiles of one sample all name the same files (`tiles/T.glb`,
/// `tiles/T.night.glb`...): the map file allows it, since every entry
/// names its own files. A real world has a file a tile.
const standinLayout = ['WWITT', 'TTITT', 'WWITT', 'TTITT'];

const _tile = 100.0;
const _look = FacetLook.clean;

RoomDesign _sample(String letter) => switch (letter) {
  'T' => townStreetsSample,
  'I' => interchangeSample,
  'W' => industrialSample,
  _ => throw ArgumentError(letter),
};

/// One sample at one time, as its creator exports it ('' is the day's
/// own file; the others' keys are `dawn`, `dawn.lightsoff`, ...). Run
/// in a background isolate: the samples are built there.
Map<String, Uint8List> _export((String letter, bool others) job) {
  final day = withTimeOfDay(_sample(job.$1), DayTime.day);
  if (!job.$2) return {'': exportRoomGlb(day, look: _look)};
  return {
    for (final e in roomTimeOfDayFiles(day, look: _look).entries)
      e.key.substring(1, e.key.length - '.glb'.length): e.value,
  };
}

class _Doc {
  _Doc(this.json, this.bin);
  final Json json;
  final Uint8List bin;
  Json get extras => json['extras']! as Json;
  Uint8List encode() => GlbFile.encode(json, bin);
}

String _hash(Uint8List bytes) {
  var h = 0xcbf29ce484222325;
  for (final b in bytes) {
    h = (h ^ b) * 0x100000001b3;
  }
  return h.toUnsigned(64).toRadixString(16).padLeft(16, '0');
}

/// [bytes] (an area's .glb) in a tile's form: its pictures taken out
/// into [pictures] (by their file names), its lists laid out afresh
/// with no colour list shared between two meshes, and only the nodes
/// wanted: all but those named in [drop], or only the one named [only].
_Doc _tileForm(
  Uint8List bytes,
  Map<String, Uint8List> pictures, {
  Set<String> drop = const {},
  String? only,
}) {
  final g = GlbFile.parse(bytes);
  final j = g.json;
  for (final k in const ['skins', 'animations']) {
    if (((j[k] as List?) ?? const []).isNotEmpty) {
      throw UnsupportedError('a tile with $k');
    }
  }
  final nodes = g.nodes;
  final roots = only == null ? g.roots : [g.nodeNamed(only)!];
  final newNode = <int, int>{};
  void keep(int i) {
    if (drop.contains(g.nameOf(i))) return;
    newNode[i] = 0;
    g.childrenOf(i).forEach(keep);
  }

  roots.forEach(keep);
  final kept = newNode.keys.toList()..sort();
  for (final (n, i) in kept.indexed) {
    newNode[i] = n;
  }

  final meshes = ((j['meshes'] as List?) ?? const []).cast<Json>();
  final newMesh = <int, int>{};
  final outMeshes = <Json>[];
  final accessors = <Json>[];
  final views = <Json>[];
  final data = BytesBuilder(copy: false);
  final shared = <int, int>{};
  final oldViews = ((j['bufferViews'] as List?) ?? const []).cast<Json>();

  int accessor(int old, {bool share = true}) {
    if (share && shared.containsKey(old)) return shared[old]!;
    final a = Map<String, Object?>.of(g.accessorInfo(old));
    final bytes = g.accessorBytes(old);
    final target = oldViews[a['bufferView']! as int]['target'];
    views.add({
      'buffer': 0,
      'byteOffset': data.length,
      'byteLength': bytes.length,
      'target': ?target,
    });
    data.add(Uint8List.fromList(bytes));
    if (data.length % 4 != 0) data.add(Uint8List(4 - data.length % 4));
    a
      ..['bufferView'] = views.length - 1
      ..remove('byteOffset');
    accessors.add(a);
    if (share) shared[old] = accessors.length - 1;
    return accessors.length - 1;
  }

  final outNodes = <Json>[];
  for (final i in kept) {
    final n = Map<String, Object?>.of(nodes[i]);
    if (n['children'] != null) {
      final c = [
        for (final k in g.childrenOf(i))
          if (newNode.containsKey(k)) newNode[k]!,
      ];
      if (c.isEmpty) {
        n.remove('children');
      } else {
        n['children'] = c;
      }
    }
    final m = n['mesh'];
    if (m is int) {
      n['mesh'] = newMesh[m] ??= () {
        final mesh = Map<String, Object?>.of(meshes[m]);
        mesh['primitives'] = [
          for (final p in (mesh['primitives']! as List).cast<Json>())
            () {
              if (p['targets'] != null) throw UnsupportedError('morph targets');
              return <String, Object?>{
                ...p,
                'attributes': {
                  for (final e in (p['attributes']! as Json).entries)
                    e.key: accessor(e.value! as int, share: e.key != 'COLOR_0'),
                },
                if (p['indices'] is int)
                  'indices': accessor(p['indices']! as int),
              };
            }(),
        ];
        outMeshes.add(mesh);
        return outMeshes.length - 1;
      }();
    }
    outNodes.add(n);
  }

  final images = ((j['images'] as List?) ?? const []).cast<Json>();
  final outImages = <Json>[];
  for (final (i, image) in images.indexed) {
    final png = g.imageBytes(i);
    final name = '${_hash(png)}.png';
    pictures[name] = png;
    outImages.add({
      for (final e in image.entries)
        if (e.key != 'bufferView') e.key: e.value,
      'uri': '../pictures/$name',
    });
  }

  final bin = data.toBytes();
  final extras = Map<String, Object?>.of(g.extras);
  final skid = extras['skidMarks'];
  // (Once for the world, or of no use to a game.)
  // (Its tiles are the same few samples over and over: a rail broken in one
  // would be broken in all. Rails that break need a real world.)
  for (final k in const ['roads', 'skidMarks', 'design', 'railRuns']) {
    extras.remove(k);
  }
  if (skid is Json && skid['terrain'] != null) {
    extras['skidTerrain'] = skid['terrain'];
  }
  final out = <String, Object?>{
    ...j,
    'extras': extras,
    'scene': 0,
    'scenes': [
      {
        'nodes': [
          for (final r in roots)
            if (newNode.containsKey(r)) newNode[r]!,
        ],
      },
    ],
    'nodes': outNodes,
    'meshes': outMeshes,
    'accessors': accessors,
    'bufferViews': views,
    'buffers': [
      {'byteLength': bin.length},
    ],
    'images': outImages,
  };
  return _Doc(out, bin);
}

bool _sameBytes(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// What turns [a] into [b], as `set` entries under [at].
void _diff(Object? a, Object? b, String at, List<List<Object?>> out) {
  if (a is Map && b is Map) {
    for (final k in {...a.keys, ...b.keys}) {
      final p =
          '$at/${(k as String).replaceAll('~', '~0').replaceAll('/', '~1')}';
      if (!b.containsKey(k)) {
        out.add([p, null]);
      } else if (!a.containsKey(k)) {
        if (b[k] == null) throw UnsupportedError('$p: null cannot be set');
        out.add([p, b[k]]);
      } else {
        _diff(a[k], b[k], p, out);
      }
    }
  } else if (a is List && b is List && a.length == b.length) {
    for (var i = 0; i < a.length; i++) {
      _diff(a[i], b[i], '$at/$i', out);
    }
  } else if (jsonEncode(a) != jsonEncode(b)) {
    if (b == null) throw UnsupportedError('$at: null cannot be set');
    out.add([at, b]);
  }
}

/// The small file that turns [base] into [other]: the lists that differ
/// and the JSON members that do. (`tile` is filled in a tile.)
_Doc _timeFile(_Doc base, _Doc other, String time, bool lightsOn) {
  final a = GlbFile.parse(base.encode()), b = GlbFile.parse(other.encode());
  if (a.accessorCount != b.accessorCount) {
    throw StateError('$time: ${b.accessorCount} lists for ${a.accessorCount}');
  }
  final data = BytesBuilder(copy: false);
  final views = <Json>[], accessors = <Json>[], replace = <Json>[];
  for (var i = 0; i < a.accessorCount; i++) {
    final x = a.accessorBytes(i), y = b.accessorBytes(i);
    if (_sameBytes(x, y)) continue;
    final info = b.accessorInfo(i);
    if (x.length != y.length) throw StateError('$time: list $i changes size');
    views.add({'buffer': 0, 'byteOffset': data.length, 'byteLength': y.length});
    data.add(Uint8List.fromList(y));
    if (data.length % 4 != 0) data.add(Uint8List(4 - data.length % 4));
    accessors.add({
      for (final e in info.entries)
        if (e.key != 'byteOffset') e.key: e.value,
      'bufferView': views.length - 1,
    });
    replace.add({'accessor': i, 'with': accessors.length - 1});
  }
  final set = <List<Object?>>[];
  for (final k in {...base.json.keys, ...other.json.keys}) {
    if (k == 'buffers' || k == 'bufferViews') continue;
    _diff(base.json[k], other.json[k], '/$k', set);
  }
  final bin = data.toBytes();
  return _Doc({
    'asset': {'version': '2.0'},
    'buffers': [
      {'byteLength': bin.length},
    ],
    'bufferViews': views,
    'accessors': accessors,
    'extras': {
      'time': time,
      'base': 'day',
      'lightsOn': lightsOn,
      'replace': replace,
      'set': set,
    },
  }, bin);
}

/// A linear 0..1 channel of an sRGB byte, as COLOR_0 holds it (16 bits).
int _linear16(int byte) {
  final x = byte / 255;
  final l = x <= 0.04045 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4);
  return (l * 65535).round();
}

/// The crude far version of a tile: its ground as a grid of 5 m
/// squares, grey where there is road and green elsewhere, each colour
/// multiplied by [tint] (a time's light).
_Doc _farTile(Area area, int tint) => _farGrid(
  _tile,
  _tile,
  20,
  20,
  (x, z) => _groundAt(area, x, z, _tile / 2),
  tint,
  area.boundsMin.y,
  area.boundsMax.y,
);

/// The lowest ground of [area] at ([x], [z]) (kept [half] - 5 cm from
/// its middle at most: its edge is still its own) and whether it is
/// road.
(double, bool) _groundAt(Area area, double x, double z, double half) {
  final hit = GroundHit();
  final qx = x.clamp(-half + 0.05, half - 0.05);
  final qz = z.clamp(-half + 0.05, half - 0.05);
  // (The lowest ground there: not a bridge's deck.)
  final heights = area.heightsAt(qx, qz);
  final y = heights.isEmpty ? 0.0 : heights.first;
  return (y, area.surfaceBelow(qx, qz, y + 0.2, hit) && hit.surface.road);
}

/// A grid of [nx] by [nz] squares, [width] by [depth] metres round its
/// own zero; [at] gives the ground's height at a point of it and
/// whether it is road.
_Doc _farGrid(
  double width,
  double depth,
  int nx,
  int nz,
  (double, bool) Function(double x, double z) at,
  int tint,
  double lowest,
  double highest,
) {
  final count = (nx + 1) * (nz + 1);
  final pos = Float32List(count * 3);
  final nor = Float32List(count * 3);
  final col = Uint16List(count * 4);
  for (var r = 0; r <= nz; r++) {
    for (var c = 0; c <= nx; c++) {
      final i = r * (nx + 1) + c;
      final x = -width / 2 + c * width / nx, z = -depth / 2 + r * depth / nz;
      final (y, road) = at(x, z);
      pos
        ..[i * 3] = x
        ..[i * 3 + 1] = y
        ..[i * 3 + 2] = z;
      nor[i * 3 + 1] = 1;
      final rgb = road ? const [96, 96, 100] : const [92, 128, 78];
      for (var k = 0; k < 3; k++) {
        final t = (tint >> (16 - 8 * k)) & 255;
        col[i * 4 + k] = _linear16((rgb[k] * t / 255).round());
      }
      col[i * 4 + 3] = 65535;
    }
  }
  final idx = Uint16List(nx * nz * 6);
  var k = 0;
  for (var r = 0; r < nz; r++) {
    for (var c = 0; c < nx; c++) {
      final a = r * (nx + 1) + c, b = a + 1, d = a + nx + 1, e = d + 1;
      idx.setAll(k, [a, d, b, b, d, e]);
      k += 6;
    }
  }
  final data = BytesBuilder(copy: false);
  final views = <Json>[];
  int view(TypedData d, int target) {
    views.add({
      'buffer': 0,
      'byteOffset': data.length,
      'byteLength': d.lengthInBytes,
      'target': target,
    });
    data.add(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
    if (data.length % 4 != 0) data.add(Uint8List(4 - data.length % 4));
    return views.length - 1;
  }

  final vp = view(pos, 34962), vn = view(nor, 34962);
  final vc = view(col, 34962), vi = view(idx, 34963);
  final bin = data.toBytes();
  return _Doc({
    'asset': {'version': '2.0'},
    'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'nodes': [0],
      },
    ],
    'nodes': [
      {
        'name': 'far_ground',
        'mesh': 0,
        'extras': {'layer': -1},
      },
    ],
    'meshes': [
      {
        'primitives': [
          {
            'attributes': {'POSITION': 0, 'NORMAL': 1, 'COLOR_0': 2},
            'indices': 3,
            'material': 0,
          },
        ],
      },
    ],
    'materials': [
      {
        'name': 'far',
        'pbrMetallicRoughness': {
          'baseColorFactor': [1, 1, 1, 1],
          'metallicFactor': 0,
          'roughnessFactor': 1,
        },
        'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      },
    ],
    'accessors': [
      {
        'bufferView': vp,
        'componentType': 5126,
        'count': count,
        'type': 'VEC3',
        'min': [-width / 2, lowest, -depth / 2],
        'max': [width / 2, highest, depth / 2],
      },
      {'bufferView': vn, 'componentType': 5126, 'count': count, 'type': 'VEC3'},
      {
        'bufferView': vc,
        'componentType': 5123,
        'normalized': true,
        'count': count,
        'type': 'VEC4',
      },
      {
        'bufferView': vi,
        'componentType': 5123,
        'count': idx.length,
        'type': 'SCALAR',
      },
    ],
    'bufferViews': views,
    'buffers': [
      {'byteLength': bin.length},
    ],
    'extras': <String, Object?>{'kind': 'far', 'triangles': nx * nz * 2},
  }, bin);
}

/// A street of a sample as the world's network has it: moved to the
/// tile's place ([dx], [dz]) and named after its tile.
Json _worldRoad(Json road, String tile, double dx, double dz, double half) {
  Object? moved(Object? v, String key) {
    if (v is List && v.length == 3 && v.every((e) => e is num)) {
      if (const {'position', 'centre', 'left', 'right', 'lip'}.contains(key)) {
        return [(v[0] as num) + dx, v[1], (v[2] as num) + dz];
      }
      if (key != 'points') return v;
    }
    if (v is List) {
      if (key == 'points') {
        return [
          for (final p in v)
            [((p as List)[0] as num) + dx, p[1], (p[2] as num) + dz],
        ];
      }
      return [for (final e in v) moved(e, key)];
    }
    if (v is Map) {
      return <String, Object?>{
        for (final e in v.entries) e.key as String: moved(e.value, e.key),
      };
    }
    return v;
  }

  final out = moved(road, '')! as Json;
  String named(Object? id) => '$tile.$id';
  out['id'] = named(out['id']);
  for (final l in (out['lanes']! as List).cast<Json>()) {
    l['id'] = named(l['id']);
    if (l['street'] != null) l['street'] = named(l['street']);
  }
  // (Open only where the road leaves the world.)
  for (final e in (out['ends']! as List).cast<Json>()) {
    final p = e['position']! as List;
    final x = (p[0] as num).toDouble(), z = (p[2] as num).toDouble();
    final wide = standinLayout.first.length * _tile / 2;
    final deep = standinLayout.length * _tile / 2;
    final onEdge = x.abs() > wide - 1 || z.abs() > deep - 1;
    e['open'] = e['open'] == true && onEdge;
  }
  return out;
}

/// Writes the stand-in world into [folder] (made if missing): the map
/// file, `pictures/`, `tiles/`. With [fullInto], every sample's whole
/// file at every time goes there too (a tile's form, for the test that
/// a time's small file gives exactly that). [log] hears what it does.
Future<void> buildStandinWorld(
  String folder, {
  String? fullInto,
  void Function(String)? log,
}) async {
  final clock = Stopwatch()..start();
  final dir = Directory(folder)..createSync(recursive: true);
  for (final sub in const ['pictures', 'tiles', 'far']) {
    final d = Directory.fromUri(dir.uri.resolve('$sub/'));
    if (d.existsSync()) {
      for (final f in d.listSync()) {
        if (f is File && !f.path.endsWith('README.md')) f.deleteSync();
      }
    }
    d.createSync();
  }
  File file(String name) => File.fromUri(dir.uri.resolve(name));

  // Every sample at every time, with its creator's exporter.
  final letters = standinLayout.join().split('').toSet().toList()..sort();
  final jobs = [
    for (final l in letters) ...[
      (l, false, Isolate.run(() => _export((l, false)))),
      (l, true, Isolate.run(() => _export((l, true)))),
    ],
  ];
  final exported = <String, Map<String, Uint8List>>{};
  for (final (l, _, job) in jobs) {
    (exported[l] ??= {}).addAll(await job);
    log?.call(
      '$l: ${exported[l]!.keys.map((k) => k.isEmpty ? 'day' : k).join(', ')} '
      '(${clock.elapsed.inSeconds} s)',
    );
  }

  final pictures = <String, Uint8List>{};
  const dropped = {'area_sky', 'area_backdrop', 'terrain_edge'};
  final base = <String, _Doc>{};
  final times = <String, Map<String, _Doc>>{};
  final far = <String, _Doc>{};
  final farTimes = <String, Map<String, _Doc>>{};
  final ownPictures = <String, List<String>>{};
  final roads = <String, List<Json>>{};
  Json? looks;
  Json? skid;
  final lightsOn = <String, bool>{};
  final areas = <String, Area>{};

  for (final l in letters) {
    final mine = <String, Uint8List>{};
    final dayBytes = exported[l]![''] ?? (throw StateError('$l: no day'));
    final dayExtras = GlbFile.parse(dayBytes).extras;
    roads[l] = ((dayExtras['roads'] as List?) ?? const []).cast<Json>();
    looks ??= dayExtras['timeOfDay'] as Json?;
    for (final look in (looks!['looks']! as List).cast<Json>()) {
      lightsOn[look['name']! as String] = look['lightsOn'] == true;
    }
    // The skid marks, once: every sample's grounds, their pictures by
    // name.
    final s = dayExtras['skidMarks'];
    if (s is Json) {
      final companions = roomSkidCompanions(dayBytes);
      final next = jsonDecode(jsonEncode(s)) as Json..remove('terrain');
      for (final set in (next['sets']! as Json).values.cast<Json>()) {
        final suffix = set.remove('suffix');
        final png = companions[suffix];
        if (png == null) continue;
        final name = '${_hash(png)}.png';
        pictures[name] = png;
        set['file'] = name;
      }
      if (skid == null) {
        skid = next;
      } else {
        for (final k in const ['grounds', 'materials', 'sets']) {
          (skid[k]! as Json).addAll(next[k]! as Json);
        }
      }
    }
    final day = _tileForm(dayBytes, mine, drop: dropped);
    base[l] = day;
    times[l] = {};
    for (final e in exported[l]!.entries) {
      if (e.key.isEmpty) continue;
      final other = _tileForm(e.value, mine, drop: dropped);
      final on = !e.key.endsWith(lightsOffSuffix) && (lightsOn[e.key] ?? false);
      times[l]![e.key] = _timeFile(day, other, e.key, on);
      if (fullInto != null) {
        Directory(fullInto).createSync(recursive: true);
        File.fromUri(Directory(fullInto).uri.resolve('$l.${e.key}.glb'))
            .writeAsBytesSync(other.encode());
      }
    }
    ownPictures[l] = mine.keys.toList()..sort();
    pictures.addAll(mine);

    // The far version, lit by each time's light on added things.
    final area = Area.fromGlb('far $l', GlbFile.parse(day.encode()));
    areas[l] = area;
    int tint(String time) {
      final name = time.split('.').first;
      for (final look in (looks!['looks']! as List).cast<Json>()) {
        if (look['name'] == name) {
          return hexColour((look['onThings'] as Json?)?['multiply']) ??
              0xFFFFFFFF;
        }
      }
      return 0xFFFFFFFF;
    }

    far[l] = _farTile(area, 0xFFFFFFFF);
    farTimes[l] = {
      for (final t in times[l]!.keys)
        t: _timeFile(
          far[l]!,
          _farTile(area, tint(t)),
          t,
          times[l]![t]!.extras['lightsOn']! as bool,
        ),
    };
    log?.call(
      '$l: tile ${(day.bin.length / 1048576).toStringAsFixed(1)} MB, times '
      '${times[l]!.entries.map((e) => '${e.key} '
          '${(e.value.bin.length / 1048576).toStringAsFixed(1)}').join(', ')} MB '
      '(${clock.elapsed.inSeconds} s)',
    );
  }

  // The sky and the far backdrop, once for the world: Town streets'.
  final wide = standinLayout.first.length * _tile;
  final deep = standinLayout.length * _tile;
  Json part(String node, String name, double scale) {
    final from = exported[letters.contains('T') ? 'T' : letters.first]!;
    final mine = <String, Uint8List>{};
    _Doc form(Uint8List bytes) {
      final d = _tileForm(bytes, mine, only: node);
      // (Only what a sky or a backdrop needs of the area's extras.)
      final x = d.extras;
      d.json['extras'] = <String, Object?>{
        'kind': name,
        for (final k in const ['skyThings', 'backdrop'])
          if (x[k] != null) k: x[k],
      };
      // (No pictures of the area's come along.)
      d.json['images'] = <Object?>[];
      d.json['textures'] = <Object?>[];
      d.json['materials'] = [
        for (final m in (d.json['materials']! as List).cast<Json>())
          {
            for (final e in m.entries)
              if (e.key != 'pbrMetallicRoughness')
                e.key: e.value
              else
                e.key: {
                  for (final p in (e.value! as Json).entries)
                    if (p.key != 'baseColorTexture') p.key: p.value,
                },
          },
      ];
      if (scale != 1) {
        final first = (d.json['scenes']! as List).cast<Json>()[0];
        final root = (d.json['nodes']! as List)
            .cast<Json>()[(first['nodes']! as List)[0] as int];
        root['scale'] = [scale, scale, scale];
      }
      return d;
    }

    final day = form(from['']!);
    file('$name.glb').writeAsBytesSync(day.encode());
    final entry = <String, Object?>{
      'file': '$name.glb',
      'bytes': file('$name.glb').lengthSync(),
      'times': <String, Object?>{},
    };
    for (final e in from.entries) {
      if (e.key.isEmpty) continue;
      final on = !e.key.endsWith(lightsOffSuffix) && (lightsOn[e.key] ?? false);
      final t = _timeFile(day, form(e.value), e.key, on);
      final f = '$name.${e.key}.glb';
      file(f).writeAsBytesSync(t.encode());
      (entry['times']! as Json)[e.key] = {
        'file': f,
        'bytes': file(f).lengthSync(),
      };
    }
    return entry;
  }

  final sky = part('area_sky', 'sky', 1);
  final backdrop = part(
    'area_backdrop',
    'backdrop',
    math.max(wide, deep) / _tile,
  );

  // The tiles.
  final tiles = <Json>[];
  final shared = <String, Json>{};
  final network = <Json>[];
  final rows = standinLayout.length, columns = standinLayout.first.length;
  var lowest = double.infinity, highest = double.negativeInfinity;
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++) {
      final l = standinLayout[row][column];
      final id = '${column}_$row';
      final x = (column + 0.5) * _tile - wide / 2;
      final z = (row + 0.5) * _tile - deep / 2;
      final tile = {'id': id, 'column': column, 'row': row};
      final bounds = base[l]!.extras['bounds']! as Json;
      final lo = (bounds['min']! as List).cast<num>();
      final hi = (bounds['max']! as List).cast<num>();
      lowest = math.min(lowest, lo[1].toDouble());
      highest = math.max(highest, hi[1].toDouble());
      // (One file a sample: see standinLayout.)
      Json written(String name, _Doc d) => shared[name] ??= () {
        final j = Map<String, Object?>.of(d.json);
        j['extras'] = {
          ...d.extras,
          'tile': {'id': l, 'standin': 'one file for every tile of $l'},
        };
        file(name).writeAsBytesSync(GlbFile.encode(j, d.bin));
        return {'file': name, 'bytes': file(name).lengthSync()};
      }();

      final streets = [
        for (final r in roads[l]!) _worldRoad(r, id, x, z, _tile / 2),
      ];
      network.addAll(streets);
      String? neighbour(int c, int r) =>
          c < 0 || c >= columns || r < 0 || r >= rows ? null : '${c}_$r';
      tiles.add({
        ...tile,
        'at': [x, 0, z],
        // (The tile's own square: a sample's `bounds` takes in its
        // backdrop, far beyond what the tile holds.)
        'box': {
          'min': [x - _tile / 2, lo[1], z - _tile / 2],
          'max': [x + _tile / 2, hi[1], z + _tile / 2],
        },
        ...written('tiles/$l.glb', base[l]!),
        'triangles': base[l]!.extras['triangles'],
        'times': {
          for (final e in times[l]!.entries)
            e.key: written('tiles/$l.${e.key}.glb', e.value),
        },
        'far': {
          ...written('tiles/$l.far.glb', far[l]!),
          'triangles': far[l]!.extras['triangles'],
          'times': {
            for (final e in farTimes[l]!.entries)
              e.key: written('tiles/$l.far.${e.key}.glb', e.value),
          },
        },
        'pictures': ownPictures[l],
        'streets': [for (final s in streets) s['id']],
        'neighbours': {
          'left': neighbour(column - 1, row),
          'right': neighbour(column + 1, row),
          'back': neighbour(column, row - 1),
          'front': neighbour(column, row + 1),
        },
      });
    }
    log?.call('row $row written (${clock.elapsed.inSeconds} s)');
  }

  for (final e in pictures.entries) {
    file('pictures/${e.key}').writeAsBytesSync(e.value);
  }

  // The far blocks: one light file for each 4 x 4 tiles, a square of
  // the grid every 20 m.
  const span = 4;
  final blocks = <Json>[];
  for (var br = 0; br * span < rows; br++) {
    for (var bc = 0; bc * span < columns; bc++) {
      final c1 = math.min(columns, (bc + 1) * span);
      final r1 = math.min(rows, (br + 1) * span);
      final nc = c1 - bc * span, nr = r1 - br * span;
      final x0 = bc * span * _tile - wide / 2,
          z0 = br * span * _tile - deep / 2;
      final w = nc * _tile, d = nr * _tile;
      (double, bool) at(double x, double z) {
        // (In the tile the point is in.)
        final wx = (x + w / 2).clamp(0.0, w - 0.01);
        final wz = (z + d / 2).clamp(0.0, d - 0.01);
        final c = bc * span + wx ~/ _tile, r = br * span + wz ~/ _tile;
        return _groundAt(
          areas[standinLayout[r][c]]!,
          wx % _tile - _tile / 2,
          wz % _tile - _tile / 2,
          _tile / 2,
        );
      }

      _Doc grid(int tint) =>
          _farGrid(w, d, nc * 5, nr * 5, at, tint, lowest, highest);
      int tint(String time) {
        final name = time.split('.').first;
        for (final look in (looks!['looks']! as List).cast<Json>()) {
          if (look['name'] == name) {
            return hexColour((look['onThings'] as Json?)?['multiply']) ??
                0xFFFFFFFF;
          }
        }
        return 0xFFFFFFFF;
      }

      final id = '${bc}_$br';
      final day = grid(0xFFFFFFFF);
      Json written(String name, _Doc doc) {
        file(name).writeAsBytesSync(doc.encode());
        return {'file': name, 'bytes': file(name).lengthSync()};
      }

      blocks.add({
        'id': id,
        ...written('far/$id.glb', day),
        'triangles': day.extras['triangles'],
        'at': [x0 + w / 2, 0, z0 + d / 2],
        'tiles': [
          for (var r = br * span; r < r1; r++)
            for (var c = bc * span; c < c1; c++) '${c}_$r',
        ],
        'times': {
          for (final t in times.values.first.keys)
            t: written(
              'far/$id.$t.glb',
              _timeFile(
                day,
                grid(tint(t)),
                t,
                lightsOn[t.split('.').first]! && !t.endsWith(lightsOffSuffix),
              ),
            ),
        },
      });
    }
  }
  // (Last: a folder with a map file is a whole world.)
  file('$standinName.world.json').writeAsStringSync(
    jsonEncode({
      'kind': 'world',
      'version': worldFormatVersion,
      'standin': standinVersion,
      'name': 'World (stand-in)',
      'size': [wide, deep],
      'tileSize': _tile,
      'columns': columns,
      'rows': rows,
      'heights': [lowest, highest],
      'time': 'day',
      'timeOfDay': looks,
      'pictures': {
        for (final e in pictures.entries) e.key: {'bytes': e.value.length},
      },
      'tiles': tiles,
      'roads': network,
      'skidMarks': skid,
      'backdrop': backdrop,
      'farBlocks': blocks,
      'sky': sky,
    }),
  );
  log?.call(
    '${tiles.length} tiles, ${pictures.length} pictures '
    '(${clock.elapsed.inSeconds} s) into $folder',
  );
}
