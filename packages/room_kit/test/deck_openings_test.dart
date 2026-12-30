// Doors, windows and wall things over a deck (RoomOpening.level 1, a
// wall thing's level 1): real holes in the wall at the deck's floor,
// over those of the room's floor too, reached by walking, and in the
// .glb.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// A hall with a gallery along its back wall, stairs up to it.
RoomDesign _hall({
  double height = 6,
  double deck = 2.8,
  List<RoomOpening> openings = const [],
  bool rough = false,
  bool crumbled = false,
  bool vaulted = false,
  bool solid = false,
}) => repairRoom(
  RoomDesign(
    name: 'Gallery',
    width: 24,
    depth: 20,
    height: height,
    rough: rough,
    crumbled: crumbled,
    vaulted: vaulted,
    openings: openings,
    decks: [
      RoomDeck(
        id: 'deck1',
        x: 0,
        z: 0,
        width: 24,
        depth: 5,
        height: deck,
        solid: solid,
        stairs: const [
          RoomStair(id: 'st', side: RoomWall.front, at: 18, width: 3),
        ],
      ),
    ],
  ),
);

RoomOpening _on(String id, OpeningStyle? s, int at, {int level = 1}) =>
    RoomOpening.of(id, s, RoomWall.back, at).copyWith(level: level);

Iterable<RoomPart> _parts(RoomPart p) sync* {
  yield p;
  for (final c in p.children) {
    yield* _parts(c);
  }
}

double _insideArea(RoomDesign d) {
  final wall = _parts(buildRoomModel(d).root)
      .firstWhere((p) => p.name == 'wall_back_inside')
      .mesh!;
  Vector3 at(int i) => Vector3(
    wall.positions[i * 3],
    wall.positions[i * 3 + 1],
    wall.positions[i * 3 + 2],
  );
  var a = 0.0;
  for (var t = 0; t < wall.indices.length; t += 3) {
    final p = at(wall.indices[t]);
    a +=
        (at(wall.indices[t + 1]) - p)
            .cross(at(wall.indices[t + 2]) - p)
            .length /
        2;
  }
  return a;
}

void main() {
  test('every style over a deck, alone and over every kind below', () {
    final whole = _insideArea(_hall());
    double lost(RoomDesign d) => whole - _insideArea(d);
    final below = [
      openingStyle('plank'),
      openingStyle('entry'),
      openingStyle('round'),
    ];
    final lostBelow = [
      for (final b in below) lost(_hall(openings: [_on('b', b, 5, level: 0)])),
    ];
    for (final s in [null, ...openingStyles]) {
      final alone = _hall(openings: [_on('a', s, 4)]);
      expect(alone.decks, hasLength(1));
      expect(alone.openings, hasLength(1), reason: s?.id);
      final hole = openingHole(alone, 'a')!;
      expect(hole.bottom, greaterThanOrEqualTo(2.8 - 1e-9));
      expect(hole.top, lessThanOrEqualTo(6));
      if (alone.openings.single.kind == OpeningKind.door) {
        expect(hole.bottom, closeTo(2.8, 1e-9), reason: s?.id);
      }
      final mine = lost(alone);
      expect(mine, greaterThan(0.2), reason: s?.id);
      for (final (i, b) in below.indexed) {
        final both = _hall(
          openings: [_on('b', b, 5, level: 0), _on('a', s, 4)],
        );
        expect(both.openings, hasLength(2), reason: '${s?.id} over ${b?.id}');
        // (What both take out of the wall is what each does alone.)
        expect(
          lost(both),
          closeTo(mine + lostBelow[i], 0.01),
          reason: '${s?.id} over ${b?.id}',
        );
      }
    }
  });

  test('on rough, crumbled and arched walls, and off a solid ledge', () {
    for (final (rough, crumbled, vaulted) in [
      (true, false, false),
      (false, true, false),
      (false, false, true),
    ]) {
      final d = _hall(
        height: 7,
        rough: rough,
        crumbled: crumbled,
        vaulted: vaulted,
        openings: [
          _on('a', openingStyle('plank'), 4),
          _on('b', openingStyle('tallPointed'), 9),
          RoomOpening.of(
            'c',
            openingStyle('plank'),
            RoomWall.left,
            1,
          ).copyWith(level: 1),
        ],
      );
      expect(d.openings, hasLength(3));
      final m = buildRoomModel(d);
      final door = _parts(m.root).firstWhere((p) => p.name.contains('a'));
      expect(door, isNotNull);
      final (_, rise) = vaultRise(d);
      if (vaulted) expect(7 - rise, greaterThan(2.8 + 2));
    }
    final ledge = _hall(solid: true, openings: [_on('a', null, 4)]);
    expect(openingHole(ledge, 'a')!.bottom, closeTo(2.8, 1e-9));
  });

  test('refused with why: no deck, a low ceiling, furniture in its way', () {
    final d = _hall();
    String? why(RoomDesign d, RoomOpening o) => placeOpening(d, o).$2;
    final front = RoomOpening.of(
      'f',
      openingStyle('plank'),
      RoomWall.front,
      5,
    ).copyWith(level: 1);
    expect(why(d, front), 'There is no deck along the wall there');
    final low = _hall(height: 4.8);
    expect(why(low, _on('a', null, 4)), 'The ceiling is too low up there');
    final (made, none) = placeOpening(d, _on('a', openingStyle('plank'), 4));
    expect(none, isNull);
    // (The deck's own floor in front of it is kept clear, not the one
    // under it.)
    expect(checkPlace(made!, 'table', 4, 0, 0, level: 1).fits, isFalse);
    expect(checkPlace(made, 'table', 4, 0, 0).fits, isTrue);
    expect(checkPlace(made, 'table', 10, 0, 0, level: 1).fits, isTrue);
    // (A tall window behind a deck is not cut by it, nor the deck lost.)
    expect(
      why(d, _on('w', openingStyle('tallLeaded'), 4, level: 0)),
      'The deck is in the way',
    );
    // (Saved and read back.)
    expect(RoomDesign.fromJson(made.toJson()), made);
    expect((made.toJson()['openings']! as List).single['level'], 1);
  });

  test('walked to and used from the deck, the one under it from below', () {
    final d = _hall(
      openings: [
        _on('up', openingStyle('plank'), 5),
        _on('down', openingStyle('plank'), 5, level: 0),
      ],
    );
    final w = WalkMap(d);
    final (x, z) = d.cellCentre(6, 1);
    // (Up the stairs from the floor, along the deck to the door.)
    final st = d.decks.single.stairs.single;
    final (sx, sz) = d.cellCentre(st.at + 1, 5 + st.length(2.8) + 1);
    var at = (sx, sz, 0.0);
    for (var i = 0; i < 400; i++) {
      at = w.move(at.$1, at.$2, at.$3, 0, z - at.$2 > -0.03 ? 0 : -0.05);
    }
    expect(at.$3, closeTo(2.8, 1e-6));
    for (var i = 0; i < 400 && at.$1 > x; i++) {
      at = w.move(at.$1, at.$2, at.$3, -0.05, 0);
    }
    expect((at.$1 - x).abs(), lessThan(0.1));
    expect(thingInReach(d, at.$1, at.$2, at.$3, math.pi), 'up');
    expect(thingInReach(d, x, z, 0, math.pi), 'down');
    expect(logicAnchor(d, 'up')!.y, greaterThan(4));
  });

  test('wall things over a deck: in the .glb at its floor', () {
    final d0 = _hall();
    var placed = 0;
    for (final t in roomObjects) {
      if (t.mount != RoomMount.wall || t.height > 3) continue;
      final (d, why) = placeObject(d0, t.id, 6, 0, 0, level: 1);
      expect(why, isNull, reason: t.id);
      final o = d!.objects.single;
      expect(standHeight(d, o), closeTo(2.8, 1e-9));
      expect(repairRoom(d).objects.single, o);
      if (placed++ % 12 != 0 && t.id != 'dwTorch') continue;
      final j = glbJson(exportRoomGlb(d));
      final nodes = (j['nodes']! as List).cast<Map>();
      final n = nodes.firstWhere((n) => n['name'] == 'obj_${o.id}');
      expect((n['translation'] as List)[1], closeTo(2.8, 1e-4), reason: t.id);
      final m = buildRoomModel(d);
      for (final l in m.lights) {
        expect(l.position.y, greaterThan(2.8));
      }
      // (Another beside it on the floor below: not in its way.)
      if (t.height < 2.5) {
        expect(placeObject(d, t.id, 6, 0, 0).$2, isNull, reason: t.id);
      }
      expect(placeObject(d, t.id, 6, 0, 0, level: 1).$1, isNull);
    }
    expect(placed, greaterThan(20));
  });

  test('the door in the .glb: at the deck, its floor said', () {
    final d = _hall(openings: [_on('up', openingStyle('plank'), 5)]);
    final j = glbJson(exportRoomGlb(d));
    final nodes = (j['nodes']! as List).cast<Map>();
    final n = nodes.firstWhere((n) => (n['extras'] as Map?)?['floor'] == 2.8);
    expect((n['translation'] as List)[1], closeTo(2.8, 1e-6));
    final design = (j['extras']! as Map)['design'];
    if (design is Map) {
      expect((design['openings'] as List).single['level'], 1);
    }
  });
}
