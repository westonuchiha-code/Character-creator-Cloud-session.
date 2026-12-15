// The outdoor plants and rocks (nature_objects.dart): all in the
// catalogue, light enough for a game, standing on the ground at the
// size they say, painted with textures that exist, every colour of
// theirs in a slot so each colourway repaints all of it.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

int _triangles(Node n) {
  var t = n.mesh?.triangleCount ?? 0;
  for (final c in n.children) {
    t += _triangles(c);
  }
  return t;
}

void main() {
  test('the nature set is in the catalogue, five families of it', () {
    expect(roomObjects.toSet().containsAll(natureObjects), isTrue);
    expect({for (final t in natureObjects) t.id}.length, natureObjects.length);
    final families = <String, int>{};
    for (final t in natureObjects) {
      expect(t.id, startsWith('nt'));
      families[t.group] = (families[t.group] ?? 0) + 1;
    }
    expect(families.keys, ['Trees', 'Bushes', 'Rocks', 'Grass', 'Flowers']);
    for (final n in families.values) {
      expect(n, greaterThanOrEqualTo(5));
    }
  });

  test('each is game-light and stands on the ground at its size', () {
    for (final t in natureObjects) {
      final k = t.shape();
      var triangles = 0;
      var lo = double.infinity, hi = -double.infinity;
      for (final p in k.parts) {
        triangles += p.mesh.triangleCount;
        final b = p.mesh.bounds;
        if (b[1] < lo) lo = b[1];
        if (b[4] > hi) hi = b[4];
        if (p.tex != null) {
          expect(roomTexture(p.tex!), isNotNull, reason: '${t.id} ${p.tex}');
        }
      }
      expect(triangles, lessThanOrEqualTo(200), reason: t.id);
      expect(_triangles(objectNode(t)), triangles, reason: t.id);
      expect(lo, closeTo(0, 0.03), reason: t.id);
      expect(hi, closeTo(t.height, 0.12), reason: t.id);
    }
  });

  test('every colour is in a slot; each has four colourways of its own', () {
    for (final t in natureObjects) {
      final slotted = {for (final s in colourSlotsOf(t)) ...s.colours};
      final own = t.shape();
      expect(
        slotted.containsAll({for (final p in own.parts) p.colour}),
        isTrue,
        reason: t.id,
      );
      final ways = colourwaysOf(t);
      expect(ways, hasLength(5), reason: t.id);
      for (final w in ways.skip(1)) {
        final painted = colouredShape(t, w.id);
        for (final (i, p) in painted.parts.indexed) {
          expect(
            p.colour,
            isNot(own.parts[i].colour),
            reason: '${t.id} ${w.id}',
          );
          expect(p.tex, own.parts[i].tex, reason: '${t.id} ${w.id}');
        }
      }
    }
  });

  test('a bush stands inside its footprint; a crown covers its leaves', () {
    for (final t in natureObjects) {
      if (t.group != 'Bushes' && t.group != 'Trees') continue;
      final k = t.shape();
      var x0 = 9.0, z0 = 9.0, x1 = -9.0, z1 = -9.0, low = 9.0;
      for (final p in k.parts) {
        if (p.tex == 'nt_bark') continue;
        final b = p.mesh.bounds;
        x0 = b[0] < x0 ? b[0] : x0;
        x1 = b[3] > x1 ? b[3] : x1;
        z0 = b[2] < z0 ? b[2] : z0;
        z1 = b[5] > z1 ? b[5] : z1;
        low = b[1] < low ? b[1] : low;
      }
      final c = t.crown;
      if (t.group == 'Bushes') {
        expect(c, isNull, reason: t.id);
        final hw = t.w * RoomDesign.cell / 2, hd = t.d * RoomDesign.cell / 2;
        expect(x0 >= -hw - 0.03 && x1 <= hw + 0.03, isTrue, reason: t.id);
        expect(z0 >= -hd - 0.03 && z1 <= hd + 0.03, isTrue, reason: t.id);
        continue;
      }
      expect(c, isNotNull, reason: t.id);
      expect(c!.x0, lessThanOrEqualTo(x0 + 0.005), reason: t.id);
      expect(c.z0, lessThanOrEqualTo(z0 + 0.005), reason: t.id);
      expect(c.x1, greaterThanOrEqualTo(x1 - 0.005), reason: t.id);
      expect(c.z1, greaterThanOrEqualTo(z1 - 0.005), reason: t.id);
      expect(c.from, lessThanOrEqualTo(low + 0.005), reason: t.id);
    }
  });

  group("a tree's crown claims its space", () {
    RoomDesign park({List<PlacedObject> objects = const []}) => RoomDesign(
      name: 'Park',
      width: 30,
      depth: 30,
      floor: 'grass',
      outdoor: true,
      objects: objects,
    );
    RoomDesign put(RoomDesign d, String type, int x, int z, [int turn = 0]) {
      final (out, problem) = placeObject(d, type, x, z, turn);
      expect(problem, isNull, reason: '$type at $x,$z');
      return out!;
    }

    test("its cells: the crown's reach, turned with the tree", () {
      final t = roomObjectType('ntTreeRound')!;
      final cells = crownCells(t, 10, 10, 0);
      // (A 2x2 trunk at 10..11; the crown about 1.5 m round it.)
      expect(cells.contains((10, 10)), isTrue);
      expect(cells.contains((8, 8)), isTrue);
      expect(cells.contains((13, 13)), isTrue);
      expect(cells.contains((7, 10)), isFalse);
      expect(cells.contains((14, 10)), isFalse);
      final palm = roomObjectType('ntTreePalm')!;
      for (var turn = 0; turn < 4; turn++) {
        expect(crownCells(palm, 10, 10, turn).length, greaterThan(60));
      }
      // (The palm leans to +x: turned, its reach goes with it.)
      expect(crownCells(palm, 10, 10, 0).contains((16, 11)), isTrue);
      expect(crownCells(palm, 10, 10, 2).contains((16, 11)), isFalse);
      expect(crownCells(palm, 10, 10, 2).contains((5, 10)), isTrue);
      expect(crownCells(roomObjectType('table')!, 10, 10, 0), isEmpty);
    });

    test('nothing tall under it, low things are fine', () {
      final d = put(park(), 'ntTreeRound', 10, 10);
      expect(checkPlace(d, 'ntRockSmall', 8, 8, 0).fits, isTrue);
      expect(checkPlace(d, 'ntBushRound', 13, 8, 0).fits, isTrue);
      expect(checkPlace(d, 'ntTreePine', 13, 10, 0).fits, isFalse);
      expect(checkPlace(d, 'ntRockTall', 8, 10, 0).fits, isFalse);
      // (Far enough off, a second tree: crowns side by side.)
      expect(checkPlace(d, 'ntTreeRound', 16, 10, 0).fits, isTrue);
      expect(checkPlace(d, 'ntTreeRound', 15, 10, 0).fits, isFalse);
    });

    test('a tree does not go where its crown would hit tall things', () {
      final d = put(park(), 'ntRockTall', 10, 10);
      expect(checkPlace(d, 'ntTreeRound', 12, 10, 0).fits, isFalse);
      expect(checkPlace(d, 'ntTreeRound', 15, 10, 0).fits, isTrue);
      final low = put(park(), 'ntRockSmall', 10, 10);
      expect(checkPlace(low, 'ntTreeRound', 11, 10, 0).fits, isTrue);
    });

    test('nor where its crown runs off the ground or into a wall', () {
      expect(checkPlace(park(), 'ntTreeRound', 0, 10, 0).fits, isFalse);
      expect(checkPlace(park(), 'ntTreeRound', 3, 10, 0).fits, isTrue);
      final room = RoomDesign(name: 'Hall', width: 12, depth: 12, height: 6);
      expect(checkPlace(room, 'ntTreeRound', 1, 5, 0).fits, isFalse);
      expect(checkPlace(room, 'ntTreeRound', 3, 5, 0).fits, isTrue);
    });
  });
}
