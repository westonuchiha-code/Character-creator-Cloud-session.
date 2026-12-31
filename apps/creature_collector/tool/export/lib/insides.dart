/// The insides of the town's houses: full-size rooms of their own, each
/// reached by a fade at its door. All of it is the Room Creator's, in its
/// realistic look. Every thing a game looks at, uses or moves has its own
/// name in the exported file (`obj_<name>`).
library;

import 'package:room_kit/room_kit.dart';

/// A room being furnished, cell by cell (half a metre).
class _Set {
  _Set(this.d);
  RoomDesign d;

  /// [type] called [id] at cell ([x], [z]), turned [turn] quarter turns.
  void put(
    String id,
    String type,
    int x,
    int z,
    int turn, {
    String? way,
    bool alt = false,
    String? value,
  }) {
    final (next, why) = placeObject(d, type, x, z, turn, id: id);
    if (next == null) throw StateError('$id ($type) at $x, $z: $why');
    d = next.copyWith(
      objects: [
        for (final o in next.objects)
          if (o.id != id)
            o
          else
            _state(
              o.copyWith(
                colourway: () => way,
                state: {...o.state, if (alt) 'alt': true},
              ),
              value,
            ),
      ],
    );
  }

  static PlacedObject _state(PlacedObject o, String? v) =>
      v == null ? o : o.withValue(v);
}

/// The colour of your house's curtains, the same from outside
/// (blocks.dart).
const _homeCloth = 0xFF9A6A50;

/// Your bedroom, upstairs: the bed you wake in, the television and the
/// console, the computer, the clock, and the stairs down.
RoomDesign homeBedroom() {
  final s = _Set(
    repairRoom(
      const RoomDesign(
        name: 'Your bedroom',
        width: 14,
        depth: 13,
        height: 2.8,
        floor: 'oak',
        walls: 'stripes',
        ceiling: 'whitePlaster',
        style: RoomStyle.realistic,
        openings: [
          RoomOpening(
            id: 'window_back',
            kind: OpeningKind.window,
            wall: RoomWall.back,
            at: 5,
            width: 3,
            style: 'slider',
            pane: InsideWindow(WindowLook.curtains, cloth: _homeCloth),
          ),
          RoomOpening(
            id: 'window_left',
            kind: OpeningKind.window,
            wall: RoomWall.left,
            at: 5,
            width: 3,
            style: 'slider',
            pane: InsideWindow(WindowLook.curtains, cloth: _homeCloth),
          ),
        ],
        pits: [
          RoomPit(
            id: 'stairwell',
            x: 6,
            z: 10,
            width: 8,
            depth: 3,
            deep: 2.6,
            walls: 'whitePlaster',
            floor: 'oak',
            edge: PitEdge.border,
            edgeColour: 0xFF5A4030,
            stairs: [
              RoomStair(
                id: 'stairs_down',
                side: RoomWall.left,
                at: 10,
                width: 3,
              ),
            ],
          ),
        ],
      ),
    ),
  );
  s
    ..put('bed', 'inBed', 1, 0, 0, way: 'midnight')
    ..put('nightstand', 'hmNightstand', 3, 0, 0)
    ..put('bed_lamp', 'tableLamp', 3, 0, 0)
    ..put('radiator', 'hmRadiator', 5, 0, 0)
    ..put('clock', 'hmWallClock', 8, 0, 0)
    ..put('desk', 'desk', 9, 0, 0)
    ..put('computer', 'apComputer', 9, 0, 0)
    ..put('desk_chair', 'ktWoodChair', 10, 2, 2)
    ..put('bookshelf', 'shelf', 12, 0, 0)
    ..put('tv_stand', 'tvStand', 13, 4, 3)
    ..put('tv', 'skCrt', 13, 5, 3, way: 'putty')
    ..put('poster', 'skPoster_bridge', 13, 2, 3)
    ..put('console', 'skConsole', 12, 5, 3, way: 'putty')
    ..put('gamepad', 'skGamepad', 11, 6, 3)
    ..put('rug', 'rug', 7, 4, 1)
    ..put('beanbag', 'skBeanbagLeather', 7, 4, 1)
    ..put('dresser', 'hmDresser', 0, 9, 1)
    ..put('dresser_radio', 'vtValveRadio', 0, 9, 1)
    ..put('wardrobe', 'wardrobe', 2, 12, 2)
    ..put('railing_1', 'tsRailing', 6, 9, 0)
    ..put('railing_2', 'tsRailing', 10, 9, 0);
  return s.d.copyWith(
    marks: const [
      // (Beside the bed, as you get up.)
      RoomMark(MarkKind.start, -1.4, -1.5),
      RoomMark(MarkKind.bed, -2.5, -2.25),
      // (Up from downstairs.)
      RoomMark(MarkKind.start, -1.5, 2.5, facing: 270),
      RoomMark(MarkKind.exit, -0.75, 2.5, facing: 90, to: 'Your house'),
    ],
  );
}

/// Your house downstairs: the front door, the living room with the
/// television, the kitchen at the back, the telephone your mother rings
/// by the foot of the stairs, and the stairs up to the bedroom.
RoomDesign homeDownstairs() {
  final s = _Set(
    repairRoom(
      const RoomDesign(
        name: 'Your house',
        width: 22,
        depth: 15,
        height: 4.4,
        floor: 'oak',
        walls: 'stripes',
        ceiling: 'beams',
        style: RoomStyle.realistic,
        openings: [
          RoomOpening(
            id: 'front_door',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 9,
            style: 'plank',
          ),
          RoomOpening(
            id: 'window_front',
            kind: OpeningKind.window,
            wall: RoomWall.front,
            at: 14,
            width: 3,
            style: 'slider',
            pane: InsideWindow(WindowLook.curtains, cloth: _homeCloth),
          ),
          RoomOpening(
            id: 'window_left',
            kind: OpeningKind.window,
            wall: RoomWall.left,
            at: 10,
            width: 3,
            style: 'slider',
            pane: InsideWindow(WindowLook.curtains, cloth: _homeCloth),
          ),
          RoomOpening(
            id: 'window_kitchen',
            kind: OpeningKind.window,
            wall: RoomWall.right,
            at: 4,
            width: 3,
            style: 'slider',
            pane: InsideWindow(WindowLook.glass),
          ),
        ],
        decks: [
          RoomDeck(
            id: 'landing',
            x: 0,
            z: 0,
            width: 4,
            depth: 3,
            height: 2.4,
            // (Boxed in: papered like the walls, its steps in the floor's
            // wood.)
            solid: true,
            stairs: [
              RoomStair(id: 'stairs_up', side: RoomWall.right, width: 3),
            ],
          ),
        ],
      ),
    ),
  );
  s
    // The kitchen, at the back on the right.
    ..put('kitchen', 'apKitchenetteWood', 14, 0, 0)
    ..put('kettle', 'ktKettle', 14, 0, 0)
    ..put('fridge', 'ktFridge', 18, 0, 0, way: 'cherryCola')
    ..put('jar_shelf', 'ktJarShelves', 21, 1, 3)
    ..put('table', 'table', 16, 6, 0)
    ..put('table_chair_1', 'ktWoodChair', 16, 8, 2)
    ..put('table_chair_2', 'ktWoodChair', 18, 5, 0)
    ..put('mug', 'mug', 17, 7, 0)
    ..put('cabinet', 'inGlassCabinet', 21, 9, 3, way: 'mustard')
    ..put('bin', 'twMallBin', 20, 1, 0, way: 'greenGrey')
    // The telephone, by the foot of the stairs.
    ..put('phone_table', 'hmNightstand', 12, 0, 0)
    ..put('phone', 'ctSlimPhone', 12, 0, 0)
    ..put('notice_board', 'apNoticeBoard', 7, 14, 2)
    // The living room.
    ..put('tv_stand', 'tvStand', 0, 6, 1)
    ..put('tv', 'skCrt', 0, 7, 1, way: 'cherryCola')
    ..put('living_rug', 'rug', 2, 5, 1)
    ..put('coffee_table', 'hmCoffeeWood', 3, 6, 1)
    ..put('sofa', 'inSofa', 6, 5, 3)
    ..put('armchair', 'armchair', 3, 10, 2)
    ..put('floor_lamp', 'floorLamp', 1, 10, 0)
    ..put('radio_shelf', 'skBookcase', 0, 13, 1)
    ..put('radio', 'vtValveRadio', 0, 13, 1);
  return s.d.copyWith(
    marks: const [
      // (Down from the bedroom; then in at the front door.)
      RoomMark(MarkKind.start, -4.0, -3.0, facing: 90),
      RoomMark(MarkKind.start, -0.5, 2.9, facing: 180),
      RoomMark(MarkKind.exit, -5.0, -3.0, facing: 270, to: 'Your bedroom'),
      RoomMark(MarkKind.exit, -0.5, 3.4, to: 'First town'),
    ],
  );
}

/// The professor's laboratory: creatures in glass tubes along the back,
/// cages hung from the ceiling, benches of instruments, and three lit
/// panels in the middle where the first three partners wait.
RoomDesign labInside() {
  final s = _Set(
    repairRoom(
      const RoomDesign(
        name: 'The laboratory',
        width: 24,
        depth: 17,
        height: 4,
        floor: 'pkLinoleum',
        walls: 'phEnamelTiles',
        ceiling: 'dgFactoryConcrete',
        style: RoomStyle.realistic,
        openings: [
          RoomOpening(
            id: 'front_door',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 11,
            style: 'porthole',
          ),
          RoomOpening(
            id: 'window_left',
            kind: OpeningKind.window,
            wall: RoomWall.left,
            at: 6,
            width: 4,
            style: 'factory',
            pane: InsideWindow(WindowLook.dirty),
          ),
          RoomOpening(
            id: 'window_right',
            kind: OpeningKind.window,
            wall: RoomWall.right,
            at: 6,
            width: 4,
            style: 'factory',
            pane: InsideWindow(WindowLook.blinds, cloth: 0xFF8E9A94),
          ),
        ],
      ),
    ),
  );
  s
    // The creatures' tubes, along the back.
    ..put('tube_1', 'bkTube', 0, 0, 0)
    ..put('tube_2', 'bkTube', 3, 0, 0)
    ..put('tube_3', 'bkTube', 6, 0, 0)
    ..put('tube_4', 'bkTube', 15, 0, 0)
    ..put('tube_5', 'bkTube', 18, 0, 0)
    ..put('tube_6', 'bkTube', 21, 0, 0)
    ..put('whiteboard', 'ofWhiteboardStand', 10, 0, 0)
    // The cages.
    ..put('cage_1', 'dwCage', 1, 4, 0)
    ..put('cage_2', 'dwCage', 4, 4, 0)
    ..put('cage_3', 'dwCage', 21, 4, 0)
    // The three partners' places.
    ..put('partner_1', 'bkFloorLight', 7, 6, 0)
    ..put('partner_2', 'bkFloorLight', 11, 6, 0)
    ..put('partner_3', 'bkFloorLight', 15, 6, 0)
    // The professor's desk, on the left.
    ..put('desk', 'desk', 0, 11, 1)
    ..put('computer', 'apComputer', 0, 12, 1)
    ..put('desk_chair', 'ktWoodChair', 2, 12, 3)
    ..put('bookshelf_1', 'shelf', 0, 14, 1)
    ..put('bookshelf_2', 'shelf', 2, 16, 2)
    ..put('filing_1', 'apFiler', 4, 16, 2)
    ..put('filing_2', 'apFiler', 5, 16, 2)
    ..put('filing_3', 'apFiler', 6, 16, 2)
    ..put('notice_board', 'apNoticeBoard', 8, 16, 2)
    // The benches, on the right.
    ..put('control_panel', 'dgPanel', 23, 4, 3)
    ..put('bench', 'grWorkbench', 22, 11, 3)
    ..put('scope', 'vtScope', 22, 11, 3)
    ..put('meter', 'vtMeter', 22, 13, 3)
    ..put('medicine_cabinet', 'wkMedCabinet', 20, 16, 2)
    ..put('basin', 'apBasin', 18, 16, 2)
    ..put('pallet', 'dgPallet', 15, 15, 0);
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, 0, 3.3, facing: 180),
      RoomMark(MarkKind.exit, 0, 3.9, to: 'First town'),
      // (The professor behind the partners, the rival at their side.)
      RoomMark(MarkKind.npc, 0, -2.3),
      RoomMark(MarkKind.npc, 4.4, -0.2, facing: 270),
      // (Two helpers: at the bench, and at the tubes.)
      RoomMark(MarkKind.npc, 4.4, 2.2, facing: 90),
      RoomMark(MarkKind.npc, -2.2, -2.2, facing: 180),
    ],
  );
}

/// Every inside, by its file's name (assets/exports/<name>.glb).
final insides = <String, RoomDesign Function()>{
  'home_bedroom': homeBedroom,
  'home_downstairs': homeDownstairs,
  'lab_inside': labInside,
};
