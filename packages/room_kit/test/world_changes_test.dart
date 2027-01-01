// Which tiles a change touches (world_changes.dart): after each kind of
// change made on the page, no tile it leaves out may come out otherwise
// when the changed area is exported whole.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';

/// Kept short in the suite; every change with
/// `--dart-define=EVERY_CHANGE=true` (about a minute each).
const _every = bool.fromEnvironment('EVERY_CHANGE');

const _tile = 32;

Map<String, Uint8List> _export(RoomDesign d) {
  final files = <String, Uint8List>{};
  exportRoomWorld(
    d,
    tileSize: _tile,
    look: FacetLook.ps1,
    times: const ['night'],
    write: (path, bytes) => files[path] = bytes,
    read: (path) => files[path]!,
  );
  return files;
}

bool _equal(Uint8List? a, Uint8List? b) {
  if (a == null || b == null || a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

void main() {
  // (256 m a side: eight tiles each way.)
  final d = withTimeOfDay(worldArea(512, 512), DayTime.day);
  late Map<String, Uint8List> base;
  late Map<String, Object?> map;

  T far<T>(List<T> l, bool Function(T) at) => l.firstWhere(at);

  final changes = <String, RoomDesign Function()>{
    'an object moved': () {
      final o = far(d.objects, (o) => o.type == 'ntTreePine' && o.x > 400);
      return d.withObject(o.copyWith(x: o.x + 3));
    },
    'a building moved': () {
      final b = far(d.buildings, (b) => b.x > 380 && b.z > 380);
      return d.copyWith(
        buildings: [
          for (final x in d.buildings)
            x.id == b.id ? x.copyWith(x: x.x - 4) : x,
        ],
      );
    },
    'a lamp put down': () => d.copyWith(
      objects: [
        const PlacedObject(id: 'new', type: 'sfLampPost', x: 450, z: 60),
        ...d.objects,
      ],
    ),
    'a street\'s end moved': () => d.copyWith(
      streets: [
        for (final s in d.streets)
          s.id == 'ns_384'
              ? s.copyWith(
                  points: [...s.points.take(s.points.length - 1), (440, 500)],
                )
              : s,
      ],
    ),
    'a street taken away': () => d.copyWith(
      streets: [
        for (final s in d.streets)
          if (s.id != 'ns_128') s,
      ],
    ),
    'the land raised': () => d.copyWith(
      terrain: () => d.terrain!.brush(
        TerrainTool.raise,
        200,
        40,
        9,
        RoomTerrain.maxStrength,
      ),
    ),
    'a building taken away': () =>
        d.copyWith(buildings: d.buildings.sublist(1)),
    'a fence, a path and a pond': () => d.copyWith(
      fenceRuns: d.fenceRuns.sublist(1),
      paths: [
        for (final (i, p) in d.paths.indexed)
          i == 0 ? p.copyWith(width: p.width + 2) : p,
      ],
      waters: [
        for (final w in d.waters) w.id == 'lake60' ? w.copyWith(length: 24) : w,
      ],
    ),
  };

  setUpAll(() {
    base = _export(d);
    map = jsonDecode(
      utf8.decode(
        base.entries.firstWhere((e) => e.key.endsWith('.world.json')).value,
      ),
    ) as Map<String, Object?>;
  });

  test('nothing changed: no tile; the sky or the size: every tile', () {
    expect(worldTilesChanged(d, d, tileSize: _tile), isEmpty);
    expect(worldTilesChanged(d, RoomDesign.fromJson(d.toJson())!), isEmpty);
    expect(worldTilesChanged(d, d.copyWith(wet: 0.5)), isNull);
    expect(worldTilesChanged(d, withTimeOfDay(d, DayTime.dusk)), isNull);
  });

  test('a tile has its own streets\' data, not the whole area\'s', () {
    var fewer = 0;
    for (final e in base.entries) {
      if (!RegExp(r'^tiles/\d+_\d+\.glb$').hasMatch(e.key)) continue;
      final json = glbJson(e.value);
      final got = <String>{
        for (final n in (json['nodes']! as List).cast<Map>())
          if ((n['extras'] as Map?)?['streets'] case final List l)
            for (final s in l) (s as Map)['id']! as String,
      };
      final lists = [
        for (final n in (json['nodes']! as List).cast<Map>())
          if ((n['extras'] as Map?)?['streets'] is List) n,
      ];
      if (lists.isEmpty) continue;
      final id = e.key.split('/').last.split('.').first;
      final entry = (map['tiles']! as List).cast<Map>().firstWhere(
        (t) => t['id'] == id,
      );
      expect(got, {...(entry['streets']! as List)}, reason: id);
      if (got.length < d.streets.length) fewer++;
    }
    expect(fewer, greaterThan(20));
  });

  for (final (i, e) in changes.entries.indexed) {
    test(
      '${e.key}: every tile it leaves out is as it was',
      () {
        final now = e.value();
        expect(now == d, isFalse);
        final sw = Stopwatch()..start();
        final named = worldTilesChanged(d, now, tileSize: _tile)!;
        final ms = sw.elapsedMilliseconds;
        final got = _export(now);
        final tile = RegExp(r'^tiles/(\d+_\d+)\.');
        final differ = <String>{};
        for (final path in {...got.keys, ...base.keys}) {
          final t = tile.firstMatch(path)?[1];
          if (t != null && !_equal(got[path], base[path])) differ.add(t);
        }
        printOnFailure('${e.key}: $named');
        // ignore: avoid_print
        print(
          '${e.key}: names ${named.length} of 64, '
          '${differ.length} differ, $ms ms',
        );
        expect(differ, isNotEmpty);
        expect(differ.difference(named), isEmpty);
        if (e.key.startsWith('an object')) {
          expect(named.length, lessThan(20));
        }
      },
      skip: !_every && i > 1,
      timeout: Timeout.none,
    );
  }
}
