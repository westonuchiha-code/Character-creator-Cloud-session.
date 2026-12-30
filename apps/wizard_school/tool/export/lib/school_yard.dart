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
          // (Out of reach but from the crate, pushed before it.)
          block('ledge', 40, 74, 8, 6, 4.2),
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
          RoomMark(MarkKind.npc, 6.8, 13.4, facing: 45),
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
    ('dwPushCrate', 43, 64, 0, 0),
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
    ('ntTreeRound', 46, 60, 0, 0),
    ('ntTreeTall', 52, 34, 0, 0),
    ('ntTreeRound', 49, 22, 0, 0),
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

/// What moves in the yard, over the water, the chasm and the gulf: a file
/// of its own, the same yard with nothing else in it. (The Room Creator
/// has no platforms over pits yet; when it has, these go into
/// [schoolYard] as they are.)
RoomDesign schoolYardPlatforms() {
  var d = repairRoom(
    withTimeOfDay(
      const RoomDesign(
        name: 'School yard, what moves',
        width: yardCells,
        depth: yardCells,
        height: 9,
        openSky: true,
      ),
      DayTime.day,
    ),
  );
  void platform(
    String id,
    PlatformMade made,
    int x,
    int z,
    double top,
    PlatformMotion motion, {
    int width = 4,
    int depth = 4,
    bool round = false,
  }) {
    final p = RoomPlatform(
      made: made,
      width: width,
      depth: depth,
      round: round,
      top: top,
      motion: motion,
    );
    final o = platformObject(p);
    final (next, why) = placeObject(d, o.type, x, z, 0, id: id, from: o);
    if (next == null) throw StateError('$id at $x, $z: $why');
    d = next;
  }

  const glide = PlatformMotion(to: (-4, 0, 0), speed: 2.2, pause: 1.3);
  platform('glideA', PlatformMade.stone, 53, 7, 4, glide);
  platform('glideB', PlatformMade.stone, 35, 7, 4, glide.copyWith(phase: 0.5));
  for (final (i, (x, z)) in const [
    (10, 20),
    (5, 26),
    (10, 32),
    (5, 38),
  ].indexed) {
    platform(
      'tile${i + 1}',
      PlatformMade.boards,
      x,
      z,
      4,
      PlatformMotion.of(PlatformKind.crumble).copyWith(hold: 0.9),
    );
  }
  final turner = PlatformMotion.of(PlatformKind.turn)
      .copyWith(stops: 4, pause: 1.4);
  platform(
    'turnA',
    PlatformMade.boards,
    23,
    61,
    4.6,
    turner,
    width: 6,
    depth: 2,
  );
  platform(
    'round',
    PlatformMade.magic,
    28,
    52,
    5.2,
    PlatformMotion.of(PlatformKind.sink).copyWith(depth: 0.4, speed: 0.6),
    round: true,
  );
  platform(
    'turnB',
    PlatformMade.boards,
    26,
    45,
    5.8,
    turner.copyWith(spin: -0.7854, phase: 0.1),
    width: 6,
    depth: 2,
  );
  // The short way: from the north wall behind the tower, over the bare
  // yard. Small, and none of them waits long.
  platform(
    'shortA',
    PlatformMade.stone,
    24,
    22,
    4.6,
    PlatformMotion.of(PlatformKind.crumble).copyWith(hold: 0.8),
    width: 3,
    depth: 3,
  );
  platform(
    'shortB',
    PlatformMade.stone,
    26,
    29,
    5.2,
    const PlatformMotion(to: (2, 0, 0), speed: 1.6, pause: 0.8),
    width: 3,
    depth: 3,
  );
  platform(
    'shortC',
    PlatformMade.stone,
    30,
    35,
    5.8,
    PlatformMotion.of(PlatformKind.crumble).copyWith(hold: 0.8),
    width: 3,
    depth: 3,
  );
  return repairRoom(d);
}
