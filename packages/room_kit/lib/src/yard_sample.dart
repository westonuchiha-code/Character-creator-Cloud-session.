/// A walled yard under the sky: stone walls 8 m high all round with tops
/// to stand on, two walkways near the top with a gap to jump, ledges and
/// stairs up to them, a chasm and a pool.
library;

import 'design.dart';
import 'rules.dart';
import 'time_of_day.dart';

/// The yard: 18 × 22 m. Its ledges are 1.6 m apart (a jump of 1.9 m, or
/// the stairs), the walkways 3.2 m over the upper one (a ledge to grab,
/// or the stairs), the gap between them 5 m, the wall's top 1.6 m over
/// them.
final RoomDesign castleYardSample = () {
  var d = const RoomDesign(
    name: 'Castle yard',
    width: 36,
    depth: 44,
    height: 8,
    openSky: true,
    floor: 'dgRuinFlags',
    walls: 'dgRuinCourses',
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
        wall: RoomWall.back,
        at: 8,
        width: 2,
      ),
    ],
    decks: [
      RoomDeck(
        id: 'low',
        x: 27,
        z: 24,
        width: 9,
        depth: 10,
        height: 1.6,
        solid: true,
        lip: 0.2,
        stairs: [
          RoomStair(id: 'steps1', side: RoomWall.front, at: 29, width: 4),
        ],
      ),
      RoomDeck(
        id: 'middle',
        x: 27,
        z: 4,
        width: 9,
        depth: 20,
        height: 3.2,
        solid: true,
        lip: 0.2,
        stairs: [
          RoomStair(
            id: 'steps2',
            side: RoomWall.front,
            at: 32,
            width: 4,
            base: 1.6,
          ),
        ],
      ),
      RoomDeck(
        id: 'walk',
        x: 14,
        z: 0,
        width: 22,
        depth: 4,
        height: 6.4,
        solid: true,
        lip: 0.2,
        stairs: [
          RoomStair(
            id: 'steps3',
            side: RoomWall.front,
            at: 33,
            width: 3,
            base: 3.2,
          ),
        ],
      ),
      RoomDeck(
        id: 'walk2',
        x: 0,
        z: 0,
        width: 4,
        depth: 26,
        height: 6.4,
        solid: true,
        lip: 0.2,
      ),
    ],
    pits: [
      RoomPit(
        id: 'chasm',
        x: 10,
        z: 8,
        width: 12,
        depth: 9,
        deep: 7,
        walls: 'dgRuinCourses',
      ),
      RoomPit(
        id: 'pool',
        x: 9,
        z: 24,
        width: 12,
        depth: 9,
        deep: 1,
        liquid: PitLiquid.water,
        level: 0.3,
        colour: 0xFF2EA6B4,
        stairs: [
          RoomStair(id: 'poolSteps', side: RoomWall.front, at: 13, width: 4),
        ],
      ),
    ],
    marks: [
      RoomMark(MarkKind.start, 0, 9.5, facing: 180),
      RoomMark(MarkKind.exit, -1, 10.6, facing: 0),
      RoomMark(MarkKind.exit, -4.5, -10.6, facing: 180),
      RoomMark(MarkKind.chest, -8, 1, facing: 90),
    ],
  );
  d = repairRoom(withTimeOfDay(d, DayTime.day));
  for (final (type, x, z, turn, level) in const [
    ('dwTorch', 12, 43, 2, 0),
    ('dwTorch', 20, 43, 2, 0),
    ('dgPillarBroken', 23, 26, 0, 0),
    ('dgPillarBroken', 5, 34, 0, 0),
    ('dgRubble', 5, 29, 1, 0),
    ('dwBrazier', 7, 20, 0, 0),
    ('dwBrazier', 24, 20, 0, 0),
    ('dwBrazier', 27, 25, 0, 1),
    ('dwBrazier', 28, 5, 0, 1),
  ]) {
    final (next, why) = placeObject(d, type, x, z, turn, level: level);
    assert(next != null, '$type at $x, $z: $why');
    if (next != null) d = next;
  }
  return repairRoom(d);
}();
