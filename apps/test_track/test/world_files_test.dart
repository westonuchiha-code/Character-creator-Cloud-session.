// The big world's files (WORLD_FORMAT.md) read on the real stand-in:
// the map file, what is refused and how it is said, and every time's
// small file laid over its tile giving exactly that time's whole
// export.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/world/tiled/day_clock.dart';
import 'package:test_track/src/scene/world/tile_prepare.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/tiled/tiled_world.dart';

import '../tool/standin_world.dart';
import 'support/standin.dart';

Uint8List _file(String name) => File('$standinFolder/$name').readAsBytesSync();

bool _same(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _same(a[k], b[k]));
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

Matcher _refused(String saying) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(saying)),
);

void main() {
  late WorldMap map;
  late String text;
  setUpAll(() async {
    map = await standinMap();
    text = File('$standinFolder/$standinName.world.json').readAsStringSync();
  });

  test('a world exported without a dawn: its morning is its dusk again, '
      'the lamps off as the day comes, nothing jumping', () {
    expect(map.hours.map((l) => l.name), ['dawn', 'day', 'dusk', 'night']);
    final j = jsonDecode(text) as Json;
    void drop(Object? v) {
      if (v is List) v.forEach(drop);
      if (v is! Json) return;
      if (v['times'] case final Json times) {
        times.removeWhere((k, _) => k.startsWith('dawn'));
      }
      v.values.forEach(drop);
    }

    drop(j);
    final less = WorldMap.parse(jsonEncode(j));
    expect(less.hours.map((l) => l.name), ['dusk', 'day', 'dusk', 'night']);
    final clock = DayClock(less.hours, base: less.time, hour: 12);
    (String, String, bool) at(double hour) {
      clock.hour = hour;
      final b = clock.blend;
      return (b.fromKey, b.toKey, b.lightsOn);
    }

    expect(at(12), ('day', 'dusk', false));
    expect(at(19), ('dusk', 'night', true));
    expect(at(2), ('night', 'dusk', true));
    expect(at(7), ('dusk', 'day', false));
    // Right round the day the light never jumps.
    var was = (clock..hour = 0).blend.onThings;
    for (var h = 0.0; h <= 24; h += 1 / 60) {
      final now = (clock..hour = h).blend.onThings;
      for (final shift in [16, 8, 0]) {
        expect(
          ((now >> shift) & 255) - ((was >> shift) & 255),
          inInclusiveRange(-3, 3),
          reason: '$h',
        );
      }
      was = now;
    }
  });

  test('the map file: its size, tiles, times, roads and pictures', () {
    expect(map.columns * map.rows, greaterThanOrEqualTo(20));
    expect(map.tiles, hasLength(map.columns * map.rows));
    expect(map.tileSize, 100);
    expect(map.width, map.columns * map.tileSize);
    expect(map.depth, map.rows * map.tileSize);
    expect(map.time, 'day');
    expect(map.looks.map((l) => l.name), ['dawn', 'day', 'dusk', 'night']);
    expect(map.look('dawn')!.lightsEitherWay, isTrue);
    expect(map.look('night')!.lightsOn, isTrue);
    expect(map.look('day')!.lightsOn, isFalse);
    expect(map.look('night')!.onThings, isNot(0xFFFFFFFF));
    expect(map.roads, isNotEmpty);
    expect(map.sky, isNotNull);
    expect(map.backdrop, isNotNull);
    expect((map.skidMarks!['sets']! as Map).values.first, contains('file'));
    for (final t in map.tiles) {
      // Each stands where its column and row say, the world's middle
      // at zero.
      expect(t.atX, (t.column + 0.5) * map.tileSize - map.width / 2);
      expect(t.atZ, (t.row + 0.5) * map.tileSize - map.depth / 2);
      expect(map.tileAt(t.column, t.row), same(t));
      expect(map.columnOf(t.atX), t.column);
      expect(map.rowOf(t.atZ), t.row);
      expect(
        t.times.keys,
        containsAll(['dawn', 'dawn.lightsoff', 'dusk', 'night']),
      );
      expect(t.far, isNotNull);
      expect(t.far!.triangles, lessThanOrEqualTo(5000));
      expect(File('$standinFolder/${t.file}').existsSync(), isTrue);
      for (final s in t.streets) {
        expect(map.road(s), isNotNull, reason: '${t.id}: street $s');
      }
      for (final p in t.pictures) {
        expect(File('$standinFolder/pictures/$p').existsSync(), isTrue);
      }
    }
    expect(map.tileAt(-1, 0), isNull);
    expect(map.tileAt(map.columns, 0), isNull);
    // Every picture is there once, under its own name.
    final onDisk = Directory('$standinFolder/pictures')
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.png'))
        .toSet();
    expect(onDisk, map.pictures.keys.toSet());
  });

  test('what the reader does not know is left alone (lists that come '
      'later, such as railRuns)', () {
    final j = jsonDecode(text) as Map<String, Object?>;
    j['railRuns'] = [
      {
        'id': 'r1',
        'sections': [1, 2, 3],
      },
    ];
    j['somethingNew'] = {'a': 1};
    final tiles = (j['tiles']! as List).cast<Map<String, Object?>>();
    tiles.first['railRuns'] = ['r1'];
    tiles.first['somethingNew'] = true;
    final m = WorldMap.parse(jsonEncode(j), file: 'x.world.json');
    expect(m.tiles, hasLength(map.tiles.length));
    expect(m.tiles.first.file, map.tiles.first.file);
    expect(m.roads.length, map.roads.length);
  });

  test('a tile\'s reach is what its box says, over any number of tiles', () {
    // The longest any reaches is found from the boxes...
    expect(map.tilesOver, 1);
    final far = map.tiles.first;
    expect((far.column, far.row), (0, 0));
    // ...so one thing two and a half tiles long is waited for wherever
    // it is.
    final j = jsonDecode(text) as Json;
    final box = ((j['tiles']! as List).first as Json)['box']! as Json;
    final max = box['max']! as List;
    box['max'] = [far.atX + 50 + 150, max[1], max[2]];
    final long = WorldMap.parse(jsonEncode(j));
    expect(long.overhang, closeTo(150, 1));
    expect(long.tilesOver, 2);
    expect(long.overCell(0, 0).first.id, far.id);
    expect(long.overCell(1, 0).map((t) => t.id), contains(far.id));
    expect(long.overCell(2, 0).map((t) => t.id), contains(far.id));
    expect(long.overCell(3, 0).map((t) => t.id), isNot(contains(far.id)));
    expect(map.overCell(2, 0).map((t) => t.id), isNot(contains(far.id)));
    // Every tile is asked at its own square, first.
    for (final t in long.tiles) {
      expect(identical(long.overCell(t.column, t.row).first, t), isTrue);
    }
    final here = TiledWorld(long);
    final area = Area.fromGlb(
      'empty',
      GlbFile.parse(_file(long.tiles.first.file)),
    );
    for (final t in long.tiles) {
      if (t.id != far.id) here.add(t, area);
    }
    // (Over the far end of the long thing, two tiles off.)
    expect(here.ready(far.atX + 190, far.atZ), isFalse);
    expect(here.ready(far.atX + 210, far.atZ), isTrue);
    here.add(far, area);
    expect(here.ready(far.atX + 190, far.atZ), isTrue);
  });

  test('a wrong version or a broken map file is refused, and says why', () {
    final j = jsonDecode(text) as Map<String, Object?>;
    String with_(void Function(Map<String, Object?>) change) {
      final copy = jsonDecode(text) as Map<String, Object?>;
      change(copy);
      return jsonEncode(copy);
    }

    expect(
      () => WorldMap.parse(with_((m) => m['version'] = 2), file: 'w.json'),
      _refused('w.json: version 2, and this game reads version 1'),
    );
    expect(
      () => WorldMap.parse(with_((m) => m['kind'] = 'room')),
      _refused('not a world map (kind room)'),
    );
    expect(() => WorldMap.parse('{"kind": "wor'), _refused('not JSON'));
    expect(() => WorldMap.parse('[1, 2]'), _refused('not a JSON object'));
    expect(
      () => WorldMap.parse(with_((m) => m.remove('tileSize'))),
      _refused('"tileSize" should be a number'),
    );
    expect(
      () => WorldMap.parse(with_((m) => m.remove('tiles'))),
      _refused('"tiles" is missing'),
    );
    expect(
      () => WorldMap.parse(
        with_((m) => ((m['tiles']! as List)[3] as Map).remove('file')),
      ),
      _refused('tile 3_0: "file" is missing'),
    );
    expect(
      () => WorldMap.parse(
        with_((m) => ((m['tiles']! as List)[1] as Map)['column'] = 0),
      ),
      _refused('a second tile at column 0, row 0'),
    );
    expect(
      () => WorldMap.parse(
        with_((m) => ((m['tiles']! as List)[1] as Map)['row'] = 40),
      ),
      _refused('is off the map'),
    );
    expect(
      () => WorldMap.parse(
        with_(
          (m) => (((m['tiles']! as List)[0] as Map)['pictures']! as List).add(
            'nowhere.png',
          ),
        ),
      ),
      _refused('picture nowhere.png is not in the map\'s pictures'),
    );
    expect(j['version'], worldFormatVersion);
  });

  test('a broken tile or time file is refused, and says which', () async {
    final tile = map.tiles.first;
    final time = _file(tile.times['night']!.file);
    final whole = _file(tile.file);
    // Cut short, not a .glb, not a time's file.
    expect(
      () => TimeFile.parse(Uint8List.sublistView(time, 0, 400), file: 'n.glb'),
      _refused('n.glb:'),
    );
    expect(
      () => TimeFile.parse(Uint8List(64), file: 'n.glb'),
      _refused('n.glb: not a .glb file'),
    );
    expect(
      () => TimeFile.parse(whole, file: 't.glb'),
      _refused('t.glb: not a time\'s file'),
    );
    // A time's file for another tile's lists.
    final other = map.tiles.firstWhere((t) => t.file != tile.file);
    expect(
      () => applyTimeFile(_file(other.file), time, file: 'n.glb'),
      _refused('n.glb:'),
    );
    // The loader says the file's name too.
    final dir = Directory.systemTemp.createTempSync('broken_world');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/cut.glb').writeAsBytesSync(whole.sublist(0, 5000));
    TileJob job(String file) => TileJob(
      source: FolderSource(dir.path),
      id: 'x',
      file: file,
      baseKey: 'day',
      baseLightsOn: false,
      files: const {},
      tableKeys: const [],
      fromKey: 'day',
      toKey: 'day',
      blend: 0,
    );
    await expectLater(prepareTile(job('cut.glb')), _refused('cut.glb:'));
    await expectLater(
      prepareTile(job('missing.glb')),
      _refused('missing.glb: cannot be read'),
    );
  });

  test('JSON Pointers: set, add at a list\'s end, remove', () {
    final j = <String, Object?>{
      'a': <Object?>[
        1,
        <String, Object?>{'b~/c': 2},
      ],
      'd': <String, Object?>{'e': 3},
    };
    setPointer(j, '/a/0', 5, 'f');
    setPointer(j, '/a/1/b~0~1c', 6, 'f');
    setPointer(j, '/a/2', 7, 'f');
    setPointer(j, '/d/e', null, 'f');
    setPointer(j, '/d/new', {'x': 1}, 'f');
    expect(j, {
      'a': [
        5,
        {'b~/c': 6},
        7,
      ],
      'd': {
        'new': {'x': 1},
      },
    });
    expect(
      () => setPointer(j, '/a/9', 1, 'f.glb'),
      _refused('f.glb: set /a/9'),
    );
    expect(() => setPointer(j, '/zz/a', 1, 'f.glb'), _refused('no "zz"'));
    expect(
      () => setPointer(j, 'a', 1, 'f.glb'),
      _refused('not a JSON Pointer'),
    );
  });

  test('every time\'s small file laid over its tile is exactly that time\'s '
      'whole export', () {
    final seen = <String>{};
    var checked = 0;
    for (final tile in map.tiles) {
      if (!seen.add(tile.file)) continue;
      // (The stand-in names its files after the sample: T, I, W.)
      final sample = tile.file.split('/').last.split('.').first;
      final base = _file(tile.file);
      for (final e in tile.times.entries) {
        final applied = GlbFile.parse(
          applyTimeFile(base, _file(e.value.file), file: e.value.file),
        );
        final full = GlbFile.parse(
          File('$standinFullFolder/$sample.${e.key}.glb').readAsBytesSync(),
        );
        // (Which tile it is, is the tile's own.)
        (applied.json['extras']! as Map).remove('tile');
        final reason = '$sample at ${e.key}';
        expect(_same(applied.json, full.json), isTrue, reason: reason);
        expect(applied.bin.length, full.bin.length, reason: reason);
        expect(_sameBytes(applied.bin, full.bin), isTrue, reason: reason);
        // The small file is small: under half of the tile's own.
        expect(e.value.bytes, lessThan(tile.bytes / 2), reason: reason);
        // The lights are the only nodes that come and go, and they go
        // with `lightsOn`.
        final time = TimeFile.parse(_file(e.value.file));
        expect(time.time, e.key);
        expect(time.lightsOn, lightsOnAt(map, e.key), reason: reason);
        final changed = time.changedNodes(applied.nodes);
        final switched = [
          for (final c in changed.entries)
            if (_hidden(c.value) != _hidden(GlbFile.parse(base).nodes[c.key]))
              c.key,
        ];
        expect(switched.isNotEmpty, time.lightsOn, reason: reason);
        checked++;
      }
    }
    expect(seen, hasLength(3));
    expect(checked, 12);
  }, timeout: const Timeout(Duration(minutes: 5)));
}

bool _hidden(Map<String, Object?> node) {
  final e = node['extras'];
  if (e is Map && e['visible'] == false) return true;
  final x = node['extensions'];
  return x is Map &&
      x['KHR_node_visibility'] is Map &&
      (x['KHR_node_visibility'] as Map)['visible'] == false;
}

bool _sameBytes(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
