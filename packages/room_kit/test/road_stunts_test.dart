// Ramps, closed roads and shortcuts in an area (lib/src/road_stunts.dart,
// closures.dart, closure_build.dart): closures lay across their whole
// road; ramps' jump data marks a landing on a building or off the area;
// a shortcut knows where it leaves and rejoins the road and what is in
// its way; and all of it is in the exported .glb, read back here, and in
// the design's JSON.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// An 80 x 60 cell area: a street along x through its middle, a house
/// north of it whose walls break, a farm fence between, a ramp on the
/// road, one facing the house, every kind of closure, and a shortcut
/// through the fence and the house.
RoomDesign _street({List<RoomClosure>? closures}) {
  final base = RoomDesign(
    name: 's',
    width: 80,
    depth: 60,
    floor: 'phGrass',
    outdoor: true,
  );
  return base.copyWith(
    terrain: () => RoomTerrain.flat(base),
    streets: const [
      RoomStreet(
        id: 'r',
        points: [(4, 34)],
        heading: 90,
        walk: 2,
        pieces: [RoadPiece(length: 34)],
      ),
    ],
    buildings: const [
      AreaBuilding(
        id: 'h',
        x: 24,
        z: 4,
        width: 12,
        depth: 10,
        breakWalls: BreakWalls.all,
      ),
    ],
    fenceRuns: const [
      RoomFence(id: 'f', kind: FenceKind.farm, points: [(4, 22), (74, 22)]),
    ],
    objects: const [
      PlacedObject(id: 'jump', type: 'rpSteel', x: 8, z: 33, turn: 1),
      PlacedObject(id: 'wallJump', type: 'rpPlank', x: 28, z: 18, turn: 2),
    ],
    closures:
        closures ??
        const [
          RoomClosure(id: 'c1', street: 'r', kind: ClosureKind.roadworks),
          RoomClosure(
            id: 'c2',
            street: 'r',
            kind: ClosureKind.chainLink,
            at: 0.75,
            gate: true,
          ),
          RoomClosure(
            id: 'c3',
            street: 'r',
            kind: ClosureKind.hoarding,
            at: 0.3,
            colourway: 'teal',
          ),
          RoomClosure(id: 'c4', street: 'r', kind: ClosureKind.crates, at: 0.9),
        ],
    paths: const [
      RoomPath(
        id: 'cut',
        points: [(14, 32), (14, 9), (46, 9), (46, 32)],
        shortcut: true,
      ),
      RoomPath(id: 'plain', points: [(2, 2), (8, 2)]),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a closure stands across its whole road', () {
    final d = _street();
    final ls = closureLayout(d);
    expect(ls, hasLength(4));
    final net = streetNetOf(d);
    for (final l in ls) {
      expect(l.pieces, isNotEmpty, reason: l.closure.id);
      for (final p in l.pieces) {
        expect(roomObjectType(p.object), isNotNull, reason: p.object);
        expect(closurePieceType(p), isNotNull, reason: p.object);
        expect(p.y, closeTo(groundHeight(d, p.x, p.z), 0.2));
      }
      // (From one edge of the road to the other: nothing a car fits
      // round.)
      final across = [
        for (final p in l.pieces)
          if (p.object != 'sfCone')
            (p.x - l.at.$1) * -l.way.$2 + (p.z - l.at.$3) * l.way.$1,
      ]..sort();
      final sc = net.sectionAt(l.street, l.s);
      final reach = l.closure.kind == ClosureKind.roadworks
          ? 0.9
          : (l.closure.kind == ClosureKind.crates ? 0.8 : 1.4);
      expect(across.first, lessThan(-sc.left + reach), reason: l.closure.id);
      expect(across.last, greaterThan(sc.right - reach), reason: l.closure.id);
    }
    // (The chain-link one has its gate in the middle.)
    final chain = ls.firstWhere((l) => l.closure.id == 'c2');
    expect(chain.pieces.where((p) => p.object == 'fcChainGate'), hasLength(1));
  });

  test('closures and shortcuts round-trip through the design JSON', () {
    final d = _street();
    final back = RoomDesign.fromJson(d.toJson())!;
    expect(back.closures, d.closures);
    expect(back.paths.first.shortcut, isTrue);
    expect(back.paths.last.shortcut, isFalse);
    expect(back, d);
    // (Repair keeps them; one on a street the area has not is dropped.)
    final fixed = repairRoom(
      d.copyWith(
        closures: [
          ...d.closures,
          const RoomClosure(id: 'x', street: 'no'),
        ],
      ),
    );
    expect(fixed.closures, d.closures);
    expect(repairRoom(d.copyWith(outdoor: false)).closures, isEmpty);
  });

  test('the export carries the ramps, closures and shortcuts', () async {
    final d = _street();
    final glb = exportRoomGlb(d);
    final j = _json(glb);
    final ex = j['extras']! as Map;
    final nodes = (j['nodes']! as List).cast<Map>();
    Map? node(String name) => nodes.where((n) => n['name'] == name).firstOrNull;

    // Ramps.
    final ramps = (ex['ramps']! as List).cast<Map>();
    expect(ramps, hasLength(2));
    final jump = ramps.firstWhere((r) => r['node'] == 'obj_jump');
    expect(node('obj_jump'), isNotNull);
    expect(jump['lipHeight'] as num, closeTo(rampSpecOf('rpSteel')!.lip, 0.1));
    expect((jump['direction']! as List)[0], closeTo(1, 1e-3));
    final lip = (jump['lip']! as List).cast<num>();
    final foot = (jump['foot']! as List).cast<num>();
    expect(lip[0], greaterThan(foot[0]));
    final lands = (jump['landings']! as List).cast<Map>();
    expect(lands, hasLength(rampSpeeds.length));
    // (Faster goes further.)
    for (var k = 1; k < lands.length; k++) {
      if (lands[k]['clear'] == true && lands[k - 1]['clear'] == true) {
        expect(
          lands[k]['distance'] as num,
          greaterThan(lands[k - 1]['distance'] as num),
        );
      }
    }
    expect(lands.first['clear'], isTrue);
    expect(jump['jumpsIn'], isNot(contains('broken')));
    // (The one aimed at the house: marked, the house named.)
    final wall = ramps.firstWhere((r) => r['node'] == 'obj_wallJump');
    final wm = (wall['marks']! as List).cast<Map>();
    expect(wm.map((m) => m['kind']), contains('landingBlocked'));
    expect(
      (wall['landings']! as List).cast<Map>().map((l) => l['building']),
      contains('h'),
    );

    // Closures: their pieces are nodes, they break, their chunks are
    // hidden nodes.
    final cl = ex['closures']! as Map;
    final cs = (cl['closures']! as List).cast<Map>();
    expect(cs.map((c) => c['kind']), [
      'roadworks',
      'chainLink',
      'hoarding',
      'crates',
    ]);
    final breakables = (ex['breakables']! as List).cast<Map>();
    for (final c in cs) {
      expect(c['street'], 'r');
      for (final n in (c['nodes']! as List).cast<String>()) {
        final nd = node(n);
        expect(nd, isNotNull, reason: n);
        expect((nd!['extras'] as Map)['closure'], c['id']);
      }
      final broke = breakables.where((b) => b['closure'] == c['id']);
      expect(broke, isNotEmpty, reason: '${c['id']}');
    }
    final pieces = (cl['pieces']! as Map).cast<String, Object?>();
    expect(pieces.keys, isNotEmpty);
    for (final name in pieces.keys) {
      expect(node(name), isNotNull, reason: name);
    }
    expect(pieces.keys.any((k) => k.contains('_teal')), isTrue);
    final holder = node('closure_pieces')!;
    expect(
      ((holder['extensions'] as Map)['KHR_node_visibility'] as Map)['visible'],
      isFalse,
    );
    // (The crates' gaps are marked.)
    expect(
      ((cs.last['marks'] as List).cast<Map>()).map((m) => m['kind']),
      contains('gapsBetween'),
    );

    // Shortcuts: only the marked path, its ends on the road, what is in
    // its way in order.
    final ss = (ex['shortcuts']! as List).cast<Map>();
    expect(ss, hasLength(1));
    final s = ss.single;
    expect(s['id'], 'cut');
    for (final e in ['entry', 'exit']) {
      final m = s[e]! as Map;
      expect(m['street'], 'r');
      expect(m['offRoad'] as num, lessThan(3));
    }
    expect(s['saves'] as num, lessThan(0), reason: 'a detour, not shorter');
    final blocks = (s['blocks']! as List).cast<Map>();
    final kinds = blocks.map((b) => b['kind']).toList();
    expect(kinds.where((k) => k == 'fence'), hasLength(2));
    expect(kinds, contains('building'));
    final along = [for (final b in blocks) b['along'] as num];
    expect(along, orderedEquals([...along]..sort()));
    final house = blocks.firstWhere((b) => b['kind'] == 'building');
    expect(house['building'], 'h');
    expect((house['walls']! as List), isNotEmpty);
    for (final w in (house['walls']! as List).cast<String>()) {
      expect(node(w), isNotNull, reason: w);
    }
    expect((s['marks']! as List), isEmpty);
    for (final b in blocks.where((b) => b['kind'] == 'fence')) {
      expect(node(b['node']! as String), isNotNull);
    }

    // The road says which closures and shortcuts are on it.
    final road = (ex['roads']! as List).cast<Map>().single;
    expect(
      (road['closures']! as List).map((c) => (c as Map)['id']),
      containsAll(['c1', 'c2', 'c3', 'c4']),
    );
    expect((road['shortcuts']! as List).map((c) => (c as Map)['end']), [
      'entry',
      'exit',
    ]);
  });

  test('a shortcut through a house whose walls do not break is marked', () {
    final d = _street(closures: const []);
    final solid = d.copyWith(
      buildings: [d.buildings.single.copyWith(breakWalls: BreakWalls.none)],
    );
    final s = shortcutGameData(solid, buildRoomModel(solid).root).single;
    expect(
      (s['marks']! as List).cast<Map>().map((m) => m['kind']),
      contains('throughBuilding'),
    );
  });

  test('an object with no state set exports in its starting state; one '
      'with a state keeps it', () {
    final base = RoomDesign(
      name: 'n',
      width: 40,
      depth: 40,
      floor: 'phAsphalt',
      outdoor: true,
    );
    final d = base.copyWith(
      terrain: () => RoomTerrain.flat(base),
      objects: const [
        PlacedObject(id: 'a', type: 'rpSteel', x: 6, z: 6),
        PlacedObject(id: 'b', type: 'rpSteel', x: 20, z: 6, value: 'bent'),
      ],
    );
    final j = _json(exportRoomGlb(d));
    final nodes = (j['nodes']! as List).cast<Map>();
    Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
    bool shown(Map n) =>
        ((n['extensions'] as Map?)?['KHR_node_visibility']
            as Map?)?['visible'] !=
        false;
    expect((node('obj_a')['extras'] as Map)['state'], 'intact');
    expect((node('obj_b')['extras'] as Map)['state'], 'bent');
    for (final (id, on) in const [('a', 'intact'), ('b', 'bent')]) {
      final stated = nodes.where(
        (n) => (n['name'] as String).startsWith('${id}_state_'),
      );
      expect(stated, isNotEmpty);
      for (final n in stated) {
        final states = (n['name'] as String).split('_state_').last.split('+');
        expect(shown(n), states.contains(on), reason: '${n['name']}');
      }
    }
    // (The design it carries is as the Creator would hold it.)
    final objs = (((j['extras']! as Map)['design'] as Map)['objects'] as List)
        .cast<Map>();
    expect(objs.map((o) => o['state']), ['intact', 'bent']);
    // (A design whose states are all set is left as it is.)
    final set = d.copyWith(
      objects: [for (final o in d.objects) o.withValue(o.value ?? 'intact')],
    );
    expect(identical(withStartStates(set), set), isTrue);
  });
}
