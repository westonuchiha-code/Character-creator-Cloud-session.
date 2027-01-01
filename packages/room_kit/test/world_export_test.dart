// A big outdoor area as a world's files (WORLD_FORMAT.md,
// world_export.dart): the files read back. Every shared edge holds the
// same points, normals, picture places and colours on both sides;
// nothing is dropped or doubled against the same area exported whole; a
// tile with another time's file on it is that time's whole file, value
// for value; each picture is in the folder once and every tile finds
// its own; the banks are only on the world's outside.
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_files.dart';

/// The sides of triangles of [meshes] that lie in the line where
/// [axis] (0: x, 2: z) is [at], each as its two ends' values (the
/// other two coordinates, normal, picture place, colour), by the node
/// they are in.
Map<String, Set<String>> _onLine(
  List<ReadMesh> meshes,
  int axis,
  double at, {
  double dx = 0,
  double dz = 0,
  int? side,
}) {
  final out = <String, Set<String>>{};
  for (final m in meshes) {
    if (isThing(m.top)) continue;
    // (The area's own points, moved as a tile's are: [dx], [dz].)
    final p = dx == 0 && dz == 0
        ? m.positions
        : Float32List.fromList([
            for (var i = 0; i < m.positions.length; i += 3) ...[
              m.positions[i] - dx,
              m.positions[i + 1],
              m.positions[i + 2] - dz,
            ],
          ]);
    String end(int i) {
      final n = m.normals, c = m.colours;
      // (Value for value: a zero is a zero, whatever its sign.)
      final f = Float32List.fromList([
        p[i * 3 + (axis == 0 ? 2 : 0)] + 0.0,
        p[i * 3 + 1] + 0.0,
        n[i * 3] + 0.0,
        n[i * 3 + 1] + 0.0,
        n[i * 3 + 2] + 0.0,
        m.uvs[i * 2] + 0.0,
        m.uvs[i * 2 + 1] + 0.0,
      ]);
      return '${Uint32List.sublistView(f).join(',')}|'
          '${c[i * 4]},${c[i * 4 + 1]},${c[i * 4 + 2]},${c[i * 4 + 3]}';
    }

    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      for (var k = 0; k < 3; k++) {
        final a = m.indices[t + k], b = m.indices[t + (k + 1) % 3];
        if (p[a * 3 + axis] != at || p[b * 3 + axis] != at) {
          continue;
        }
        // ([side]: only the triangles below the line, -1, or above it
        // and in it, 1.)
        final third = p[m.indices[t + (k + 2) % 3] * 3 + axis];
        if (side != null && (third < at ? -1 : 1) != side) continue;
        final ea = end(a), eb = end(b);
        (out['${m.node} ${m.material}'] ??= {}).add(
          ea.compareTo(eb) < 0 ? '$ea > $eb' : '$eb > $ea',
        );
      }
    }
  }
  return out;
}

/// Holds every shared edge of [w]: the two tiles have the same sides of
/// triangles in it, node for node, with the same points, normals,
/// picture places and colours. (Where the edge of a lamp's pool runs
/// along a tile's edge, one side's triangles are the ground's lit twin,
/// `<node>_lit`, and the other's the ground itself, as inside an area:
/// the same points, normals and picture places, each side its own
/// material's colours.) Returns how many sides it compared, and how
/// many of them were such.
///
/// A side of a triangle in the edge that only one tile has is one the
/// area itself has there with nothing beyond it (a kerb's end face, a
/// road that stops on the line): it must be one of [area]'s own, the
/// same area exported whole.
(int, int) expectEdgesMatch(WorldFiles w, List<ReadMesh> area) {
  final half = w.tileSize / 2;
  final meshes = {
    for (final t in w.tiles) t['id']: w.meshes(t['id']! as String),
  };
  String family(String k) =>
      k.split(' ').first.replaceFirst(RegExp(r'_lit$'), '');
  String shape(String side) =>
      side.split(' > ').map((e) => e.split('|').first).join(' > ');
  Map<String, Set<String>> shapes(Map<String, Set<String>> sides) {
    final out = <String, Set<String>>{};
    sides.forEach((k, v) => (out[family(k)] ??= {}).addAll(v.map(shape)));
    return out;
  }

  var sides = 0, twins = 0;
  for (final t in w.tiles) {
    final near = t['neighbours']! as Map;
    for (final (way, axis) in const [('right', 0), ('front', 2)]) {
      final other = near[way];
      if (other == null) continue;
      final mine = _onLine(meshes[t['id']]!, axis, half);
      final theirs = _onLine(meshes[other]!, axis, -half);
      // (The same sides of triangles, whatever their colours; one only
      // one tile has is the area's own, whole.)
      final a = shapes(mine), b = shapes(theirs);
      final own = <int, Map<String, Set<String>>>{};
      for (final k in {...a.keys, ...b.keys}) {
        final x = a[k] ?? const <String>{}, y = b[k] ?? const <String>{};
        for (final (side, alone) in [
          (-1, x.difference(y)),
          (1, y.difference(x)),
        ]) {
          if (alone.isEmpty) continue;
          final at = (t['at']! as List).cast<num>();
          final whole = own[side] ??= shapes(
            _onLine(
              area,
              axis,
              half,
              dx: at[0].toDouble(),
              dz: at[2].toDouble(),
              side: side,
            ),
          );
          final across = own[-side] ??= shapes(
            _onLine(
              area,
              axis,
              half,
              dx: at[0].toDouble(),
              dz: at[2].toDouble(),
              side: -side,
            ),
          );
          expect(
            alone.difference(whole[k] ?? const {}),
            isEmpty,
            reason: '${t['id']} $way, $k: on one side only, not the area\'s',
          );
          expect(
            alone.intersection(across[k] ?? const {}),
            isEmpty,
            reason: '${t['id']} $way, $k: the area has it on both sides',
          );
        }
      }
      // (And the same colours, node for node.)
      for (final k in {...mine.keys, ...theirs.keys}) {
        final a = mine[k] ?? const <String>{},
            b = theirs[k] ?? const <String>{};
        final as = a.map(shape).toSet(), bs = b.map(shape).toSet();
        for (final side in a) {
          sides++;
          if (bs.contains(shape(side))) {
            expect(b, contains(side), reason: '${t['id']} $way, $k: colours');
          } else {
            twins++;
          }
        }
        for (final side in b) {
          if (as.contains(shape(side))) {
            expect(a, contains(side), reason: '${t['id']} $way, $k: colours');
          }
        }
      }
    }
  }
  return (sides, twins);
}

/// Holds [w] against [area], the same area exported whole (and [d], its
/// design): nothing is dropped and nothing doubled. Every thing has all
/// its triangles, in one tile; what is cut keeps its whole surface; every
/// object is there once. Returns how many things and how many cut parts
/// it held.
(int, int) expectNothingLost(WorldFiles w, List<ReadMesh> area, RoomDesign d) {
  final whole = <String, (int, double)>{};
  for (final m in area) {
    final (n, a) = whole[m.top] ?? (0, 0.0);
    whole[m.top] = (n + m.triangles, a + m.area);
  }
  final tiles = <String, (int, double)>{};
  final tilesOf = <String, Set<String>>{};
  for (final t in w.tiles) {
    for (final m in w.meshes(t['id']! as String)) {
      final (n, a) = tiles[m.top] ?? (0, 0.0);
      tiles[m.top] = (n + m.triangles, a + m.area);
      (tilesOf[m.top] ??= {}).add(t['id']! as String);
    }
  }
  for (final (file, tops) in const [
    ('backdrop.glb', ['area_backdrop']),
    ('sky.glb', ['area_sky']),
    (
      'pieces.glb',
      ['fence_pieces', 'closure_pieces', 'break_pieces', 'rail_pieces'],
    ),
  ]) {
    // (An area with no backdrop has no file for one.)
    if (!w.files.containsKey(file)) continue;
    for (final m in readMeshes(w.files[file]!)) {
      expect(tops, contains(m.top));
      final (n, a) = tiles[m.top] ?? (0, 0.0);
      tiles[m.top] = (n + m.triangles, a + m.area);
    }
  }
  expect(tiles.keys.toSet(), whole.keys.toSet());
  var things = 0, cut = 0, worst = 0.0;
  var worstOf = '';
  for (final e in whole.entries) {
    final (n, a) = e.value;
    final (tn, ta) = tiles[e.key]!;
    if (isThing(e.key) ||
        e.key.startsWith('area_') ||
        e.key.endsWith('_pieces')) {
      // (A thing: whole, in one file.)
      expect(tn, n, reason: '${e.key}: its triangles');
      if (isThing(e.key)) {
        expect(tilesOf[e.key], hasLength(1), reason: '${e.key}: one tile');
        things++;
      }
    } else {
      // (What is cut: the same surface, in no fewer triangles.)
      expect(tn, greaterThanOrEqualTo(n), reason: '${e.key}: its triangles');
      expect(ta, closeTo(a, a * 1e-5 + 1e-4), reason: '${e.key}: its area');
      if ((ta - a).abs() / a > worst) {
        worst = (ta - a).abs() / a;
        worstOf = '${e.key} $a m2, $n triangles';
      }
      cut++;
    }
  }
  // (The points' own rounding, moved into their tiles: about 1e-6 of a
  // ground's area, 6e-6 of the thin strips of road paint 100 m out.)
  expect(worst, lessThan(2e-5), reason: worstOf);
  // (Every object once, by its id.)
  final ids = [
    for (final t in w.tiles)
      for (final n in (jsonOf(w.glb(t['id']! as String))['nodes']! as List))
        if (((n as Map)['name'] as String).startsWith('obj_')) n['name'],
  ]..sort();
  // (The objects placed, and a fence's panels and a closure's pieces,
  // which are nodes of the same kind.)
  expect(ids.toSet(), hasLength(ids.length), reason: 'an object twice');
  expect(
    ids.toSet().containsAll([for (final o in d.objects) 'obj_${o.id}']),
    isTrue,
  );
  expect(ids.toSet(), {
    for (final m in area)
      if (m.top.startsWith('obj_')) m.top,
    for (final o in d.objects) 'obj_${o.id}',
  });
  return (things, cut);
}

void main() {
  final town = withTimeOfDay(
    roomSamples.firstWhere((s) => s.name == 'Town streets'),
    DayTime.day,
  );
  late WorldFiles world;
  late List<ReadMesh> area;
  setUpAll(() {
    world = WorldFiles(town, tileSize: 32, times: ['dusk', 'night']);
    area = readMeshes(exportRoomGlb(town));
  });

  test('the map file: the grid, the tiles, their files and neighbours', () {
    final m = world.map;
    expect(m['kind'], 'world');
    expect(m['version'], worldVersion);
    expect(m['size'], [100.0, 100.0]);
    expect([m['tileSize'], m['columns'], m['rows']], [32, 4, 4]);
    expect(m['time'], 'day');
    expect((m['timeOfDay']! as Map)['now'], 'day');
    expect(world.tiles, hasLength(16));
    expect(
      jsonFile(world.files['Town streets.world.json']!),
      m,
      reason: 'the map file is what the exporter returns',
    );
    for (final t in world.tiles) {
      final c = t['column']! as int, r = t['row']! as int;
      expect(t['id'], '${c}_$r');
      expect(t['at'], [-50 + 32 * c + 16.0, 0, -50 + 32 * r + 16.0]);
      final glb = world.files[t['file']]!;
      expect(t['bytes'], glb.length);
      final extras = jsonOf(glb)['extras']! as Map;
      expect(extras['tile'], {'id': t['id'], 'column': c, 'row': r});
      expect(extras['triangles'], t['triangles']);
      expect(extras.containsKey('roads'), isFalse);
      expect(extras.containsKey('skidMarks'), isFalse);
      expect(extras['skidTerrain'], isNotNull);
      // (Its box: the world's, the tile's own bounds moved to its place.)
      final box = t['box']! as Map, own = extras['bounds']! as Map;
      final at = (t['at']! as List).cast<num>();
      for (final k in const ['min', 'max']) {
        for (var a = 0; a < 3; a++) {
          expect(
            (box[k] as List)[a],
            closeTo((own[k] as List)[a] + at[a], 1e-3),
          );
        }
      }
      final near = t['neighbours']! as Map;
      expect(near['left'], c > 0 ? '${c - 1}_$r' : null);
      expect(near['right'], c < 3 ? '${c + 1}_$r' : null);
      expect(near['back'], r > 0 ? '${c}_${r - 1}' : null);
      expect(near['front'], r < 3 ? '${c}_${r + 1}' : null);
      expect((t['times']! as Map).keys, ['dusk', 'night']);
    }
    // (The time the files themselves show has no entry.)
    expect(world.files.keys.where((f) => f.contains('.day.')), isEmpty);
  });

  test('every shared edge is the same on both sides, value for value', () {
    final (sides, twins) = expectEdgesMatch(world, area);
    expect(sides, greaterThan(500), reason: 'the land and roads reach them');
    expect(twins, lessThan(sides * 0.25));
  });

  test('nothing is dropped or doubled against the area exported whole', () {
    final (things, cut) = expectNothingLost(world, area, town);
    expect(things, greaterThan(30));
    expect(cut, greaterThan(10));
  });

  test('the banks are only on the outside of the world', () {
    var banks = 0;
    for (final t in world.tiles) {
      final at = (t['at']! as List).cast<num>();
      for (final m in readMeshes(world.glb(t['id']! as String))) {
        if (m.top != 'terrain_edge') continue;
        banks++;
        for (var i = 0; i < m.positions.length; i += 3) {
          final x = m.positions[i] + at[0], z = m.positions[i + 2] + at[2];
          expect(
            (x.abs() - 50).abs() < 1e-4 || (z.abs() - 50).abs() < 1e-4,
            isTrue,
            reason: '${t['id']}: a bank at $x, $z',
          );
        }
      }
    }
    // (The twelve tiles round the outside, not the four in the middle.)
    expect(banks, 12);
  });

  test('each picture is in the folder once and every tile finds its own', () {
    final listed = (world.map['pictures']! as Map).cast<String, Map>();
    final inFolder = {
      for (final f in world.files.keys)
        if (f.startsWith('pictures/')) f.substring(9),
    };
    expect(inFolder, listed.keys.toSet());
    final seen = <String>{};
    for (final e in listed.entries) {
      final bytes = world.files['pictures/${e.key}']!;
      expect(e.key, '${sha256Hex(bytes).substring(0, 20)}.png');
      expect(e.value['bytes'], bytes.length);
      final b = ByteData.sublistView(bytes);
      expect(e.value['size'], [b.getUint32(16), b.getUint32(20)]);
      expect(seen.add(sha256Hex(bytes)), isTrue, reason: 'one picture twice');
    }
    final used = <String>{};
    void check(Uint8List glb, Map entry, String prefix, List<String> more) {
      final json = jsonOf(glb);
      final uris = <String>{};
      for (final i in (json['images']! as List).cast<Map>()) {
        expect(i.containsKey('bufferView'), isFalse);
        final uri = i['uri']! as String;
        expect(uri.startsWith(prefix), isTrue, reason: uri);
        uris.add(uri.substring(prefix.length));
      }
      expect(inFolder.containsAll(uris), isTrue);
      expect({...(entry['pictures']! as List), ...more}, uris);
      used.addAll(uris);
    }

    for (final t in world.tiles) {
      final id = t['id']! as String;
      check(world.glb(id), t, '../pictures/', const []);
      // (Its wet weather file, and that at each time.)
      if ((t['weather'] as Map?)?['wet'] case final Map wet) {
        final file = world.files[wet['file']]!;
        expect(wet['bytes'], file.length);
        check(file, wet, '../pictures/', const []);
        for (final e in (wet['times'] as Map? ?? const {}).entries) {
          check(
            worldTileAt(file, world.files[(e.value as Map)['file']]!),
            wet,
            '../pictures/',
            ((e.value as Map)['pictures'] as List? ?? const []).cast<String>(),
          );
        }
      }
      for (final e in (t['times']! as Map).entries) {
        check(
          worldTileAt(world.glb(id), world.files[(e.value as Map)['file']]!),
          t,
          '../pictures/',
          ((e.value as Map)['pictures'] as List? ?? const []).cast<String>(),
        );
      }
    }
    for (final k in const ['backdrop', 'sky']) {
      final entry = world.map[k]! as Map;
      check(world.files[entry['file']]!, entry, 'pictures/', const []);
    }
    // (The skid marks' pictures are in the folder too.)
    final skid = world.map['skidMarks']! as Map;
    expect(skid.containsKey('terrain'), isFalse);
    for (final s in (skid['sets']! as Map).values.cast<Map>()) {
      expect(s.containsKey('suffix'), isFalse);
      expect(inFolder, contains(s['file']));
      expect(inFolder, contains((s['blood']! as Map)['file']));
      used
        ..add(s['file']! as String)
        ..add((s['blood']! as Map)['file']! as String);
    }
    expect(used, inFolder, reason: 'no picture nothing uses');
  });

  test('a tile with another time on it is that time\'s whole file', () {
    for (final (time, t) in const [
      ('dusk', DayTime.dusk),
      ('night', DayTime.night),
    ]) {
      final full = WorldFiles(
        withTimeOfDay(town, t),
        tileSize: 32,
        times: const [],
      );
      var replaced = 0;
      for (final path in [
        for (final tile in world.tiles) 'tiles/${tile['id']}',
        'backdrop',
        'sky',
      ]) {
        final changes = world.files['$path.$time.glb']!;
        final (cj, _) = worldGlbParts(changes);
        expect(cj.containsKey('nodes'), isFalse);
        final extras = cj['extras']! as Map;
        expect(extras['time'], time);
        expect(extras['base'], '${path.split('/').last}.glb');
        expect(extras['lightsOn'], isTrue);
        replaced += (extras['replace']! as List).length;
        for (final s in (extras['set']! as List).cast<List>()) {
          expect(
            s[1] == null || s[1] is! Map || !(s[1] as Map).containsValue(null),
            isTrue,
          );
        }
        final (json, bin) = worldGlbParts(
          worldTileAt(world.files['$path.glb']!, changes),
        );
        final (wantJson, wantBin) = worldGlbParts(full.files['$path.glb']!);
        expect(json, wantJson, reason: '$path at $time: its JSON');
        expect(bin, wantBin, reason: '$path at $time: its lists');
        expect(
          changes.length,
          lessThan(world.files['$path.glb']!.length * 0.7),
          reason: '$path at $time: only what differs',
        );
      }
      expect(replaced, greaterThan(100));
      // (And that time's own world has the same edges.)
      expectEdgesMatch(full, area);
    }
  });

  test('two meshes alike by day and not at night have a list each', () {
    // (An area's own .glb shares equal colour lists; a tile's never,
    // since another time's file replaces them one by one.)
    var pairs = 0;
    for (final t in world.tiles) {
      final id = t['id']! as String;
      final day = readMeshes(world.glb(id));
      final night = readMeshes(
        worldTileAt(world.glb(id), world.files['tiles/$id.night.glb']!),
      );
      expect({for (final m in day) m.colourAccessor}, hasLength(day.length));
      final byDay = <String, List<int>>{};
      for (final (i, m) in day.indexed) {
        (byDay[m.colours.join(',')] ??= []).add(i);
      }
      for (final same in byDay.values) {
        for (final i in same.skip(1)) {
          if (night[i].colours.join(',') !=
              night[same.first].colours.join(',')) {
            pairs++;
          }
        }
      }
    }
    expect(pairs, greaterThan(0), reason: 'the area has such meshes');
  });

  test('the roads are one network, in the map file only', () {
    final area = jsonOf(exportRoomGlb(town))['extras']! as Map;
    expect(world.map['roads'], area['roads']);
    final ids = {for (final r in (area['roads']! as List)) (r as Map)['id']};
    final inTiles = <Object?>{};
    for (final t in world.tiles) {
      expect(ids.containsAll(t['streets']! as List), isTrue);
      inTiles.addAll(t['streets']! as List);
    }
    expect(inTiles, ids);
  });

  test('the clean look: lighter streets, every tile meeting the next', () {
    // (Streets hold only the corners they need, street_merge.dart: a tile
    // at a time, its corners on its edges all kept.)
    final clean = WorldFiles(
      town,
      tileSize: 32,
      times: ['night'],
      look: FacetLook.clean,
    );
    final built = readMeshes(
      exportRoomModelGlb(
        buildRoomModel(town, look: FacetLook.clean, allLooks: true),
        look: FacetLook.clean,
      ),
    );
    final (sides, _) = expectEdgesMatch(clean, built);
    expect(sides, greaterThan(500));
    (int, double) streets(WorldFiles w) {
      var n = 0;
      var area = 0.0;
      for (final t in w.tiles) {
        for (final m in readMeshes(w.glb(t['id']! as String))) {
          if (!m.top.startsWith('street_') || m.top.endsWith('_shine')) {
            continue;
          }
          n += m.triangles;
          area += m.area;
        }
      }
      return (n, area);
    }

    final (was, wide) = streets(world);
    final (now, still) = streets(clean);
    // ignore: avoid_print
    print('street triangles in the tiles: $was, now $now');
    expect(now, lessThan(was * 0.5));
    expect(still, closeTo(wide, wide * 1e-4), reason: 'none of it lost');
    // (Another time's file fits its tile, value for value.)
    final full = WorldFiles(
      withTimeOfDay(town, DayTime.night),
      tileSize: 32,
      times: const [],
      look: FacetLook.clean,
    );
    for (final t in clean.tiles) {
      final (json, bin) = worldGlbParts(
        worldTileAt(
          clean.files['tiles/${t['id']}.glb']!,
          clean.files['tiles/${t['id']}.night.glb']!,
        ),
      );
      final (wantJson, wantBin) = worldGlbParts(
        full.files['tiles/${t['id']}.glb']!,
      );
      expect(json, wantJson, reason: '${t['id']}: its JSON');
      expect(bin, wantBin, reason: '${t['id']}: its lists');
    }
  });
}
