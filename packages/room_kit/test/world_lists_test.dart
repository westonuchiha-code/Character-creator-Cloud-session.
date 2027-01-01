// A world's lists (WORLD_FORMAT.md, world_export.dart), read back from
// the files of areas that have them (fences that break, closed roads,
// ramps, linings, water, wires): the map file has each whole, in the
// world's metres, as the area's own .glb has it; a tile has the entries
// with a node in it, their places in the tile's own metres; the loose
// pieces are in the folder once. And their edges match too: land with
// hills, water, paths, tiles that are not a whole number to a side.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_export_test.dart' show expectEdgesMatch;
import 'world_files.dart';

const _lists = [
  'breakables',
  'ramps',
  'linings',
  'waters',
  'fenceRuns',
  'closures',
  'poleWires',
  'railRuns',
  'marks',
];

/// Every list of numbers under [v], with the key it is under, and every
/// node named.
void _walk(
  Object? v,
  String key,
  void Function(String key, List<num> numbers) numbers,
  void Function(String node) node,
) {
  if (v is Map) {
    if (v['node'] case final String n) node(n);
    v.forEach((k, x) => _walk(x, k as String, numbers, node));
  } else if (v is List) {
    if (v.isNotEmpty && v.every((e) => e is num)) {
      numbers(key, v.cast<num>());
    } else {
      for (final e in v) {
        _walk(e, key, numbers, node);
      }
    }
  }
}

void _check(String name, int tileSize) {
  final d = roomSamples.firstWhere((s) => s.name == name);
  final world = WorldFiles(d, tileSize: tileSize);
  final areaGlb = exportRoomGlb(d);
  final area = jsonOf(areaGlb)['extras']! as Map;

  // The map file: the area's own lists, whole.
  for (final k in const [
    'roads',
    'fenceRuns',
    'linings',
    'closures',
    'poleWires',
    'ramps',
    'tracks',
    'shortcuts',
  ]) {
    expect(world.map[k], area[k], reason: '$name: the map\'s $k');
  }
  expect(world.map.containsKey('time'), isFalse, reason: 'no time is set');
  expect(world.map.containsKey('timeOfDay'), isFalse);
  expect(
    jsonFile(world.files['$name.design.json']!),
    area['design'],
    reason: 'the design, once',
  );
  expect(world.map['design'], {'file': '$name.design.json'});

  // The area's places and nodes, by list.
  final places = <String, Set<String>>{}, nodes = <String, Set<String>>{};
  // (To the centimetre: the lists are written to a tenth of a millimetre,
  // and a tile's are rounded again in its own metres.)
  String place(String k, num x, num y, num z) =>
      '$k ${(x * 100).round()} ${(y * 100).round()} ${(z * 100).round()}';
  bool near(Set<String>? all, String p) {
    if (all == null) return false;
    final f = p.split(' ');
    for (var dx = -1; dx <= 1; dx++) {
      for (var dz = -1; dz <= 1; dz++) {
        if (all.contains(
          '${f[0]} ${int.parse(f[1]) + dx} ${f[2]} ${int.parse(f[3]) + dz}',
        )) {
          return true;
        }
      }
    }
    return false;
  }

  // (What a smashed thing breaks into: nodes of the world's pieces file,
  // named by the thing, in no tile.)
  final broken = <String>{}, brokenInTiles = <String>{};
  bool loose(String n) => n.startsWith('breakpiece_');
  for (final k in _lists) {
    _walk(area[k], k, (key, v) {
      expect(
        worldPlaceKeys.contains(key) != worldOtherKeys.contains(key),
        isTrue,
        reason: '$name, $k: "$key" is a place or it is not',
      );
      if (worldPlaceKeys.contains(key) && v.length == 3) {
        (places[k] ??= {}).add(place(key, v[0], v[1], v[2]));
      }
    }, (n) => loose(n) ? broken.add(n) : (nodes[k] ??= {}).add(n));
  }

  final inTiles = <String, Map<String, int>>{};
  final found = <String, Set<String>>{};
  for (final t in world.tiles) {
    final json = jsonOf(world.glb(t['id']! as String));
    final extras = json['extras']! as Map;
    final at = (t['at']! as List).cast<num>();
    final here = {for (final n in json['nodes']! as List) (n as Map)['name']};
    for (final k in _lists) {
      _walk(
        extras[k],
        k,
        (key, v) {
          if (!worldPlaceKeys.contains(key) || v.length != 3) return;
          // (In the tile's own metres: at its place, the area's.)
          // (But what breaks: its pieces' places are its node's own.)
          final own = k == 'breakables';
          final p = place(
            key,
            v[0] + (own ? 0 : at[0]),
            v[1],
            v[2] + (own ? 0 : at[2]),
          );
          expect(near(places[k], p), isTrue, reason: '$name ${t['id']}, $k $p');
          (found[k] ??= {}).add(p);
        },
        (n) {
          if (loose(n)) {
            brokenInTiles.add(n);
            return;
          }
          expect(here, contains(n), reason: '$name ${t['id']}, $k: its node');
          final count = inTiles[k] ??= {};
          count[n] = (count[n] ?? 0) + 1;
        },
      );
    }
    // (Marks and wires name their nodes without a `node` key.)
    for (final names in (extras['marks'] as Map? ?? const {}).values) {
      expect(here.containsAll(names as List), isTrue);
    }
    // (A puddle and a wet film: in the tile's wet weather file.)
    final wetNodes = {
      if (world.wet(t['id']! as String) case final w?)
        for (final n in jsonOf(w)['nodes']! as List) (n as Map)['name'],
    };
    for (final k in const ['puddles', 'shine']) {
      for (final n in ((extras['weather'] as Map?)?[k] as List? ?? [])) {
        expect(wetNodes, contains(n));
        expect(here, isNot(contains(n)));
      }
    }
    for (final b in (extras['breakables'] as List? ?? const [])) {
      expect(
        area['breakables'],
        anyElement(equals(b)),
        reason: 'as the area has it',
      );
    }
    expect(extras.containsKey('tracks'), isFalse);
    expect(extras.containsKey('shortcuts'), isFalse);
    expect(extras.containsKey('design'), isFalse);
  }
  for (final k in _lists) {
    // (Every node of the area's list is in a tile's: a thing in one.)
    expect(
      (inTiles[k] ?? const {}).keys.toSet(),
      nodes[k] ?? const <String>{},
      reason: '$name: the nodes of $k',
    );
    for (final e in (inTiles[k] ?? const <String, int>{}).entries) {
      if (isThing(e.key)) {
        expect(e.value, 1, reason: '$name, $k: ${e.key} in one tile');
      }
    }
    // (And every place of the area's list is in some tile's.)
    for (final p in places[k] ?? const <String>{}) {
      expect(near(found[k], p), isTrue, reason: '$name: $k $p in no tile');
    }
  }
  // (Every mark and every puddle in one tile.)
  final marks = [
    for (final t in world.tiles)
      for (final names
          in ((jsonOf(world.glb(t['id']! as String))['extras']! as Map)['marks']
                      as Map? ??
                  const {})
              .values)
        ...names as List,
  ]..sort();
  expect(
    marks,
    [
      for (final names in (area['marks'] as Map? ?? const {}).values)
        ...names as List,
    ]..sort(),
  );

  // The loose pieces: once, in pieces.glb.
  final pieces = {
    ...((area['fenceRuns'] as Map?)?['pieces'] as Map? ?? const {}).keys,
    ...((area['closures'] as Map?)?['pieces'] as Map? ?? const {}).keys,
    ...broken,
    ...((area['railRuns'] as Map?)?['pieces'] as Map? ?? const {}).keys,
  };
  expect(brokenInTiles, broken, reason: '$name: what its things break into');
  if (pieces.isEmpty) {
    expect(world.files.containsKey('pieces.glb'), isFalse);
  } else {
    final json = jsonOf(world.files['pieces.glb']!);
    final names = {for (final n in json['nodes']! as List) (n as Map)['name']};
    expect(names.containsAll(pieces), isTrue);
    expect(((json['extras']! as Map)['pieces']! as Map).keys.toSet(), pieces);
    expect((world.map['pieces']! as Map)['file'], 'pieces.glb');
    for (final t in world.tiles) {
      final here = {
        for (final n in jsonOf(world.glb(t['id']! as String))['nodes']! as List)
          (n as Map)['name'],
      };
      expect(here.intersection(pieces), isEmpty);
    }
  }

  final (sides, _) = expectEdgesMatch(world, readMeshes(areaGlb));
  expect(sides, greaterThan(200), reason: '$name: its edges');
}

void main() {
  const run = String.fromEnvironment('RUN');
  // (Fences that break, a closed road, ramps, wires.)
  test('The works: its lists and its edges', () {
    _check('The works', 32);
  }, skip: run.isNotEmpty && run != 'works');
  // (Hills, a river, paths, linings, a shortcut; 5 tiles a side, the
  // last 4 m wide.)
  test('Cedar pass: its lists and its edges', () {
    _check('Cedar pass', 24);
  }, skip: run.isNotEmpty && run != 'cedar');
  // (A beach and the sea, half the size.)
  test('Beach town: its lists and its edges', () {
    _check('Beach town', 16);
  }, skip: run.isNotEmpty && run != 'beach');
}
