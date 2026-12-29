/// The school's yard, the first place of the game: a loop round a walled
/// yard, four metres up, to a door half way up the tower in its middle.
/// What each part is for: ../../PLAN.md, "The real yard".
library;

import 'package:room_kit/room_kit.dart';

/// 40 x 40 m; cells of half a metre from the back left corner.
const yardCells = 80;

RoomDesign schoolYard() {
  RoomDeck block(
    String id,
    int x,
    int z,
    int wide,
    int deep,
    double high, {
    String? finish,
    double lip = 0,
  }) => RoomDeck(
    id: id,
    x: x,
    z: z,
    width: wide,
    depth: deep,
    height: high,
    solid: true,
    finish: finish,
    lip: lip,
  );
  RoomPit pit(
    String id,
    int x,
    int z,
    int wide,
    int deep, {
    bool wet = false,
  }) => RoomPit(
    id: id,
    x: x,
    z: z,
    width: wide,
    depth: deep,
    deep: wet ? 3 : 8,
    walls: wet ? 'dgRuinBlocks' : 'dgCaveCrystal',
    floor: wet ? null : 'dgCaveDirt',
    liquid: wet ? PitLiquid.water : null,
    level: 0.4,
    colour: wet ? 0xFF2EA6B4 : null,
  );
  var d = repairRoom(
    withTimeOfDay(
      RoomDesign(
        name: 'School yard',
        width: yardCells,
        depth: yardCells,
        height: 9,
        openSky: true,
        floor: 'dgRuinMoss',
        walls: 'dgRuinBlocks',
        openings: const [
          RoomOpening(
            id: 'gate',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 63,
            width: 2,
            style: 'plank',
          ),
        ],
        decks: [
          // Up: each a metre over the last.
          block('step1', 63, 46, 6, 5, 1, finish: 'dgRuinRose'),
          block('step2', 65, 37, 6, 5, 2, finish: 'dgRuinRose'),
          block('step3', 62, 28, 6, 5, 3, finish: 'dgRuinRose'),
          block('east', 58, 0, 22, 24, 4),
          // Over the water.
          block('island', 40, 6, 4, 6, 4, finish: 'dgRuinRose'),
          block('north', 0, 0, 26, 18, 4),
          // Past the chasm: the gate between two walls.
          block('west', 0, 44, 18, 12, 4),
          block('gateLeft', 0, 56, 7, 2, 8),
          block('gateway', 7, 56, 3, 2, 4),
          block('gateRight', 10, 56, 8, 2, 8),
          block('south', 0, 58, 20, 22, 4),
          // The tower, its porch, and the high ledge by the gate.
          block('tower', 36, 28, 12, 12, 15, finish: 'dgRuinRose'),
          block('porch', 36, 40, 12, 7, 6.4, finish: 'dgRuinRose'),
          block('ledge', 40, 74, 8, 6, 3.2),
        ],
        pits: [
          pit('moatRight', 44, 0, 14, 18, wet: true),
          pit('moatLeft', 26, 0, 14, 18, wet: true),
          pit('moatBack', 40, 0, 4, 6, wet: true),
          pit('moatFront', 40, 12, 4, 6, wet: true),
          pit('chasm', 0, 18, 18, 26),
          pit('gulf', 20, 42, 16, 30),
        ],
        marks: const [
          RoomMark(MarkKind.start, 12, 16.5, facing: 180),
          RoomMark(MarkKind.npc, 9.5, 13, facing: 30),
        ],
      ),
      DayTime.day,
    ),
  );
  for (final (type, x, z, turn, level) in const [
    // Three crates to cast at, and what hides behind the first block.
    ('tkCrate', 57, 60, 0, 0),
    ('tkCrate', 60, 58, 0, 0),
    ('tkCrate', 74, 63, 0, 0),
    // The way on: a crate to push onto the plate, the gate it opens.
    ('dwPushCrate', 4, 47, 0, 1),
    ('dwPlate', 12, 51, 0, 1),
    ('dwPortcullis', 7, 57, 0, 1),
    // The class's door.
    ('dwStoneDoor', 40, 40, 0, 1),
    ('dwBrazier', 37, 40, 0, 1),
    ('dwBrazier', 45, 40, 0, 1),
    ('dwBrazier', 59, 21, 0, 1),
    ('dwBrazier', 23, 1, 0, 1),
    // Green.
    ('ntTreeRound', 73, 50, 0, 0),
    ('ntTreeRound', 52, 66, 0, 0),
    ('ntTreeTall', 52, 34, 0, 0),
    ('ntTreeRound', 25, 30, 0, 0),
    ('ntBushRound', 76, 70, 0, 0),
    ('ntBushRound', 50, 48, 0, 0),
    ('ntBushRound', 74, 40, 0, 0),
    ('ntFlowerMound', 58, 72, 0, 0),
    ('ntFlowerMound', 70, 58, 0, 0),
    ('ntFlowerMound', 56, 44, 0, 0),
    ('avBanner', 59, 78, 0, 0),
    ('avBanner', 67, 78, 0, 0),
  ]) {
    final (next, why) = placeObject(d, type, x, z, turn, level: level);
    if (next == null) throw StateError('$type at $x, $z: $why');
    d = next;
  }
  return repairRoom(d);
}
