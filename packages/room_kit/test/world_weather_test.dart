// A world's wet weather files (WORLD_FORMAT.md, "A tile's wet weather
// file"): a tile's wet films and puddles are in a file of their own
// beside it. Read back: the tile and its wet file together are the tile
// exported with all in one, node for node and list for list, at each
// time of day; the tile has nothing of the wet weather's, its wet file
// nothing else; the map and both files name each other.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_files.dart';

bool _wet(ReadMesh m) => m.material == 'wetshine' || m.material == 'puddle';

Map<String, List<ReadMesh>> _byNode(Iterable<ReadMesh> meshes) {
  final out = <String, List<ReadMesh>>{};
  for (final m in meshes) {
    (out[m.node] ??= []).add(m);
  }
  return out;
}

Map<String, Object?> _nodes(Uint8List glb) => {
  for (final n in jsonOf(glb)['nodes']! as List)
    if ((n as Map).containsKey('mesh')) n['name']! as String: n['extras'],
};

void main() {
  final town = withTimeOfDay(
    roomSamples.firstWhere((s) => s.name == 'Town streets'),
    DayTime.day,
  );
  late WorldFiles apart, whole;
  setUpAll(() {
    apart = WorldFiles(town, tileSize: 32, times: ['night']);
    whole = WorldFiles(
      town,
      tileSize: 32,
      times: ['night'],
      weatherApart: false,
    );
  });

  test(
    'a tile and its wet file are the tile with all in one, at each time',
    () {
      var withWet = 0, films = 0, puddles = 0, changed = 0;
      for (final t in apart.tiles) {
        final id = t['id']! as String;
        final wetEntry = (t['weather'] as Map?)?['wet'] as Map?;
        final wetFile = apart.wet(id);
        expect(wetEntry == null, wetFile == null, reason: id);
        for (final time in const [null, 'night']) {
          Uint8List at(WorldFiles w, String path) => time == null
              ? w.files['$path.glb']!
              : worldTileAt(w.files['$path.glb']!, w.files['$path.$time.glb']!);
          final own = readMeshes(at(apart, 'tiles/$id'));
          final wet = wetFile == null
              ? const <ReadMesh>[]
              : readMeshes(at(apart, 'tiles/$id.wet'));
          final all = readMeshes(at(whole, 'tiles/$id'));
          // (The tile: nothing of the wet weather's. Its wet file: nothing
          // else.)
          expect(own.where(_wet), isEmpty, reason: '$id $time');
          expect(wet.every(_wet), isTrue, reason: '$id $time');
          expect(wet.length, all.where(_wet).length, reason: '$id $time');
          final got = _byNode([...own, ...wet]), want = _byNode(all);
          expect(got.keys.toSet(), want.keys.toSet(), reason: '$id $time');
          for (final e in want.entries) {
            final g = got[e.key]!;
            expect(g, hasLength(e.value.length), reason: '$id ${e.key}');
            for (final (k, w) in e.value.indexed) {
              final why = '$id $time ${e.key}';
              expect(g[k].top, w.top, reason: why);
              expect(g[k].material, w.material, reason: why);
              expect(g[k].hidden, w.hidden, reason: why);
              expect(g[k].positions, w.positions, reason: why);
              expect(g[k].normals, w.normals, reason: why);
              expect(g[k].uvs, w.uvs, reason: why);
              expect(g[k].colours, w.colours, reason: why);
              expect(g[k].indices, w.indices, reason: why);
            }
          }
          // (Each node's own data too.)
          expect(
            {
              ..._nodes(at(apart, 'tiles/$id')),
              if (wetFile != null) ..._nodes(at(apart, 'tiles/$id.wet')),
            },
            _nodes(at(whole, 'tiles/$id')),
            reason: '$id $time: the nodes\' extras',
          );
        }
        final extras = jsonOf(apart.glb(id))['extras']! as Map;
        final lists = extras['weather'] as Map?;
        final allLists =
            (jsonOf(whole.glb(id))['extras']! as Map)['weather'] as Map?;
        if (wetFile == null) {
          expect(lists?['file'], isNull);
          expect(lists, allLists);
          expect(apart.files.keys.where((f) => f.contains('$id.wet')), isEmpty);
          continue;
        }
        withWet++;
        // (The map, the tile and the wet file name each other.)
        expect(wetEntry!['file'], 'tiles/$id.wet.glb');
        expect(wetEntry['bytes'], wetFile.length);
        final wet = readMeshes(wetFile);
        expect(
          wetEntry['triangles'],
          wet.fold<int>(0, (n, m) => n + m.triangles),
        );
        expect(lists!['file'], '$id.wet.glb');
        expect({...lists}..remove('file'), allLists);
        final w = jsonOf(wetFile)['extras']! as Map;
        expect(w['kind'], 'worldTileWeather');
        expect(w['weather'], 'wet');
        expect(w['base'], '$id.glb');
        expect(w['tile'], extras['tile']);
        expect(w['at'], extras['at']);
        expect(w['wet'], allLists);
        expect(
          {for (final m in wet) m.node},
          {
            ...(lists['shine']! as List),
            ...(lists['puddles']! as List),
            for (final p in lists['puddles']! as List) '${p}_shine',
          },
          reason: '$id: the wet nodes the tile names',
        );
        films += (lists['shine']! as List).length;
        puddles += (lists['puddles']! as List).length;
        // (Its night file: what the night changes in the wet file, as a
        // tile's own.)
        final night = (wetEntry['times']! as Map)['night']! as Map;
        expect(night['file'], 'tiles/$id.wet.night.glb');
        final nj = jsonOf(apart.files[night['file']]!);
        expect(nj.containsKey('nodes'), isFalse);
        final ne = nj['extras']! as Map;
        expect(ne['base'], '$id.wet.glb');
        expect(ne['time'], 'night');
        changed += (ne['replace']! as List).length;
        // (The tile is the lighter for it, and so is its night file.)
        expect(t['bytes']! as int, lessThan(whole.tile(id)['bytes']! as int));
        expect(
          ((t['times']! as Map)['night']! as Map)['bytes']! as int,
          lessThanOrEqualTo(
            ((whole.tile(id)['times']! as Map)['night']! as Map)['bytes']!
                as int,
          ),
        );
      }
      expect(withWet, greaterThan(3));
      expect(films, greaterThan(10));
      expect(puddles, greaterThan(0));
      expect(changed, greaterThan(10));
      // (With all in one there is no wet file.)
      expect(whole.files.keys.where((f) => f.contains('.wet.')), isEmpty);
      expect(whole.tiles.where((t) => t.containsKey('weather')), isEmpty);
    },
  );
}
