// Bigger spaces (room file version 3): floor plans that are not
// rectangles (walls along the outline, inner corners, openings and wall
// things on any run), sizes up to 40 m with an object budget by area,
// outdoor areas (no ceiling, a fence or none, gateways, a sky), and decks
// one level up with stairs and ramps; saved, read back, repaired, built
// and exported for games.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Set<(int, int)> block(int x0, int z0, int x1, int z1) => {
  for (var x = x0; x < x1; x++)
    for (var z = z0; z < z1; z++) (x, z),
};

void main() {
  group('floor plans', () {
    test('a rectangle has its four walls, named as before', () {
      const d = RoomDesign(name: 'R', width: 10, depth: 8);
      expect(d.wallRuns.map((r) => r.name), [
        'wall_back',
        'wall_left',
        'wall_right',
        'wall_front',
      ]);
      expect(d.wallRuns.every((r) => r.convexStart(d)), isTrue);
      expect(d.planRows.every((r) => r == '#' * 10), isTrue);
      expect(d.toJson().containsKey('plan'), isFalse, reason: 'v2 shape');
    });

    test('an L has six runs, one inner corner, its outline one loop', () {
      final d = lShapedSample;
      final runs = d.wallRuns;
      expect(runs.length, 6);
      expect(runs.where((r) => !r.convexStart(d)).length, 1);
      final loops = floorOutline(d);
      expect(loops.length, 1);
      expect(loops.single.length, 6);
      expect(d.isFloor(12, 10), isFalse);
      expect(d.isFloor(3, 10), isTrue);
    });

    test('a plan reads back, and a broken one is put right', () {
      final d = lShapedSample;
      final j = jsonDecode(jsonEncode(d.toJson())) as Map;
      expect(j['version'], RoomDesign.version);
      expect((j['plan'] as List).length, d.depth);
      expect(RoomDesign.fromJson(j), d);
      expect(repairRoom(d), d);
      // (Split in two: back to the whole rectangle.)
      final split = d.copyWith(cut: {...d.cut, ...block(0, 5, 16, 6)});
      expect(planProblem(split.cut, split.width, split.depth), isNotNull);
      expect(repairRoom(split).cut, isEmpty);
      // (Two cells meeting by a corner only.)
      expect(
        planProblem({(1, 1), (2, 2)}, 3, 3),
        'Floor cells may not meet at a corner only',
      );
    });

    test('objects stay on the floor; openings and wall things on any run', () {
      final d = lShapedSample;
      expect(checkPlace(d, 'crate', 12, 10, 0).fits, isFalse);
      // (The door on the inner front wall.)
      final door = d.opening('door1')!;
      expect(d.runOf(door)!.line, 7);
      expect(door.line, 7);
      expect(doorCells(d), contains((13, 6)));
      // (A door in hand by the inner right wall goes on it.)
      final held = RoomOpening.of('', null, RoomWall.back, 1);
      final at = openingAtCursor(d, held, 8, 8);
      expect(at.wall, RoomWall.right);
      expect(d.lineOf(at), 9);
      // (The wall shelf hangs on the inner right wall's node.)
      final m = buildRoomModel(d);
      final wall = m.root.all.firstWhere(
        (p) => p.name == wallRunOfObject(d, d.objects.last)!.name,
      );
      expect(wall.children.any((p) => p.name.startsWith('obj_')), isTrue);
    });

    test('version 2 rooms read unchanged', () {
      for (final d in roomSamples.take(6)) {
        final j = d.toJson()..['version'] = 2;
        final back = RoomDesign.fromJson(jsonDecode(jsonEncode(j)))!;
        expect(back, d);
        expect(back.cut, isEmpty);
        expect(back.decks, isEmpty);
        expect(back.outdoor, isFalse);
      }
    });
  });

  group('big spaces', () {
    test('40 m a side; the object budget grows with the floor', () {
      const small = RoomDesign(name: 'S', width: 24, depth: 24);
      const hall = RoomDesign(name: 'H', width: 80, depth: 80);
      expect(small.objectCap, RoomDesign.maxObjects);
      expect(
        hall.objectCap,
        inInclusiveRange(RoomDesign.maxObjects + 1, RoomDesign.maxObjectsBig),
      );
      const park = RoomDesign(
        name: 'P',
        width: RoomDesign.maxOutdoorSize,
        depth: RoomDesign.maxOutdoorSize,
        outdoor: true,
      );
      expect(park.objectCap, RoomDesign.maxObjectsBig);
      expect(
        bigHallSample.objectCap,
        inInclusiveRange(RoomDesign.maxObjects + 1, RoomDesign.maxObjectsBig),
      );
      expect(hall.openingCap, RoomDesign.maxOpeningsBig);
      expect(
        RoomDesign.fromJson({'kind': 'room', 'width': 200})!.width,
        RoomDesign.maxSize,
      );
      // (Its faces cut coarser: a hall's floor is no more triangles than
      // a 12 m room's.)
      final f = buildRoomModel(hall).root.children
          .firstWhere((p) => p.name == 'floor');
      expect(f.mesh!.triangleCount, lessThanOrEqualTo(24 * 24 * 2));
    });
  });

  group('outdoors', () {
    test('no ceiling, a fence for walls, gateways only, a sky', () {
      final d = yardSample;
      final m = buildRoomModel(d);
      expect(m.root.all.any((p) => p.name == 'ceiling'), isFalse);
      expect(d.wallHeight, 1.0);
      final wall = m.root.all.firstWhere((p) => p.name == 'wall_back');
      expect(wall.extras['fence'], isTrue);
      expect(m.root.all.any((p) => p.name.startsWith('door_')), isFalse);
      final window = RoomOpening.of(
        'w',
        null,
        RoomWall.back,
        3,
        kind: OpeningKind.window,
      );
      expect(placeOpening(d, window).$2, isNotNull);
      // (A wall thing on the 1 m fence hangs lowered, its top at the
      // fence's: rules.dart's fenceFit, test/fence_fit_test.dart.)
      final (shelved, _) = placeObject(d, 'skWallShelf', 3, 0, 0);
      final (_, y, _, _) = objectPlacement(shelved!, shelved.objects.last);
      final (_, top) = wallThingSpan(roomObjectType('skWallShelf')!);
      expect(y + top, lessThanOrEqualTo(1.0 + 1e-9));
      expect(checkPlace(d, 'skPendant', 6, 6, 0).fits, isFalse);
      final j = jsonDecode(jsonEncode(d.toJson())) as Map;
      expect(j['sky'], '#8CC8F0');
      expect(RoomDesign.fromJson(j), d);
      // (No fence: no walls at all, the outline still exported.)
      final open = d.copyWith(fence: 0, openings: const []);
      expect(open.wallRuns, isEmpty);
      expect(floorOutline(open).single.length, 4);
    });
  });

  group('decks', () {
    test('stairs climb the deck exactly; a ramp at 1 in 2.5', () {
      final k = mezzanineSample.decks.single;
      final stairs = k.stairs.firstWhere((s) => !s.ramp);
      final n = stairs.steps(k.height);
      expect(stairs.rise(k.height) * n, closeTo(k.height, 1e-9));
      expect(stairs.rise(k.height), lessThanOrEqualTo(RoomStair.maxRise));
      expect(
        stairs.run(k.height) * n,
        closeTo(stairs.length(k.height) * RoomDesign.cell, 1e-9),
      );
      final ramp = k.stairs.firstWhere((s) => s.ramp);
      expect(ramp.length(k.height), 13);
    });

    test('things on the deck stand on it; under it only where it is high', () {
      final d = mezzanineSample;
      final up = d.objects.where((o) => o.level == 1).toList();
      expect(up, isNotEmpty);
      for (final o in up) {
        expect(standHeight(d, o), d.decks.single.height);
      }
      expect(checkPlace(d, 'crate', 5, 8, 0).fits, isFalse, reason: 'stairs');
      final low = d.withDeck(d.decks.single.copyWith(height: 1.6));
      expect(
        checkPlace(low, 'crate', 15, 2, 0).problem,
        'The deck is too low over there',
      );
      expect(checkPlace(d, 'crate', 15, 2, 0, level: 1).fits, isTrue);
      expect(
        checkPlace(d, 'crate', 5, 5, 0, level: 1).problem,
        'The stairs need that space',
      );
      expect(checkPlace(d, 'crate', 5, 12, 0, level: 1).fits, isFalse);
    });

    test('repair keeps headroom, floor under it and free stairs', () {
      final d = mezzanineSample;
      expect(repairRoom(d), d);
      // (A 3 m room: the deck comes down to leave 2 m over it.)
      final lowRoom = repairRoom(d.copyWith(height: 4.0, objects: const []));
      expect(lowRoom.decks.single.height, 2.0);
      // (Stairs that would run into the wall go.)
      final k = d.decks.single;
      final bad = d.withDeck(
        k.copyWith(
          stairs: [
            ...k.stairs,
            const RoomStair(id: 'x', side: RoomWall.back, at: 2),
          ],
        ),
      );
      expect(repairRoom(bad).decks.single.stairs.length, 2);
    });

    test('built and exported with what a game walks on', () {
      final d = mezzanineSample;
      final j = glbJson(exportRoomGlb(d));
      final extras = j['extras'] as Map;
      expect((extras['levels'] as List).length, 2);
      final deck = (extras['decks'] as List).single as Map;
      expect(deck['height'], 2.6);
      final flights = (deck['stairs'] as List).cast<Map>();
      final st = flights.firstWhere((f) => f['kind'] == 'stairs');
      expect(st['steps'], 13);
      expect((st['top'] as List)[1], 2.6);
      expect((st['bottom'] as List)[1], 0);
      final ramp = flights.firstWhere((f) => f['kind'] == 'ramp');
      expect(ramp['slope'], closeTo(0.4, 1e-3));
      final nodes = (j['nodes'] as List).cast<Map>();
      expect(nodes.any((n) => n['name'] == 'deck_deck1'), isTrue);
      expect(extras['outline'], isNotEmpty);
      final back = RoomDesign.fromJson(extras['design'])!;
      expect(back, d);
    });
  });
}
