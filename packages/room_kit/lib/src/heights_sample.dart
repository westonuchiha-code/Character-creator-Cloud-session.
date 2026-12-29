/// A stone hall with heights in it: a deep pit, a pool with a shallow
/// end to wade out of, and three ledges climbing round the back to the
/// highest, each joined to the next by stairs.
library;

import 'design.dart';
import 'marks.dart';
import 'rules.dart';

/// The hall: 16 × 20 m, 12 m high (its ledges 1.6, 3.4 and 5.2 m up).
final RoomDesign sunkenHallSample = () {
  var d = const RoomDesign(
    name: 'Sunken hall',
    width: 32,
    depth: 40,
    height: 12,
    floor: 'dgRuinFlags',
    walls: 'dgRuinBlocks',
    ceiling: 'dgRuinCourses',
    vaulted: true,
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 14,
        width: 4,
        style: 'archway',
      ),
      RoomOpening(
        id: 'door2',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 34,
        width: 2,
      ),
    ],
    decks: [
      RoomDeck(
        id: 'low',
        x: 23,
        z: 20,
        width: 9,
        depth: 10,
        height: 1.6,
        solid: true,
        lip: 0.2,
        stairs: [
          RoomStair(id: 'steps1', side: RoomWall.front, at: 25, width: 4),
        ],
      ),
      RoomDeck(
        id: 'middle',
        x: 23,
        z: 6,
        width: 9,
        depth: 14,
        height: 3.4,
        solid: true,
        lip: 0.2,
        stairs: [
          RoomStair(
            id: 'steps2',
            side: RoomWall.front,
            at: 27,
            width: 4,
            base: 1.6,
          ),
        ],
      ),
      RoomDeck(
        id: 'high',
        x: 0,
        z: 0,
        width: 23,
        depth: 7,
        height: 5.2,
        solid: true,
        lip: 0.2,
        stairs: [
          RoomStair(
            id: 'steps3',
            side: RoomWall.right,
            at: 6,
            width: 1,
            base: 3.4,
          ),
        ],
      ),
    ],
    pits: [
      RoomPit(
        id: 'chasm',
        x: 11,
        z: 10,
        width: 9,
        depth: 14,
        deep: 9,
        walls: 'dgRuinCourses',
      ),
      RoomPit(
        id: 'pool',
        x: 1,
        z: 10,
        width: 7,
        depth: 14,
        deep: 3,
        liquid: PitLiquid.water,
        level: 0.3,
        colour: 0xFF2EA6B4,
      ),
      RoomPit(
        id: 'shallows',
        x: 1,
        z: 24,
        width: 7,
        depth: 6,
        deep: 0.8,
        liquid: PitLiquid.water,
        level: 0.3,
        colour: 0xFF2EA6B4,
        stairs: [
          RoomStair(id: 'poolSteps', side: RoomWall.front, at: 3, width: 3),
        ],
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 8.5, facing: 180),
      RoomMark(MarkKind.exit, 0, 9.6, facing: 0),
      RoomMark(MarkKind.exit, -7.6, 7.5, facing: 270),
      RoomMark(MarkKind.chest, -6, -9, facing: 0),
    ],
  );
  d = repairRoom(d);
  for (final (type, x, z, turn, level) in const [
    ('dwBrazier', 21, 33, 0, 0),
    ('dwBrazier', 9, 33, 0, 0),
    ('dwBrazier', 21, 26, 0, 0),
    ('dgPillarBroken', 27, 35, 0, 0),
    ('dgRubble', 4, 37, 1, 0),
    ('dwTorch', 0, 32, 1, 0),
    ('dwTorch', 0, 38, 1, 0),
    ('dwBrazier', 23, 28, 0, 1),
    ('dwBrazier', 23, 18, 0, 1),
    ('dwBrazier', 13, 1, 0, 1),
    ('dwAltar', 6, 1, 0, 1),
    ('dwBrazier', 1, 1, 0, 1),
  ]) {
    final (next, why) = placeObject(d, type, x, z, turn, level: level);
    assert(next != null, '$type at $x, $z: $why');
    if (next != null) d = next;
  }
  return repairRoom(d);
}();
