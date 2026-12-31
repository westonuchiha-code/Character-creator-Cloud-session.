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

/// A window [id] of a house, [wide] cells from [at] along [wall].
RoomOpening _window(
  String id,
  RoomWall wall,
  int at,
  InsideWindow pane, {
  int wide = 3,
  String? style = 'slider',
}) => RoomOpening(
  id: id,
  kind: OpeningKind.window,
  wall: wall,
  at: at,
  width: wide,
  style: style,
  pane: pane,
);

/// NOT USED IN THE FIRST TOWN ([keptInsides]).
///
/// The corner store: the shop's own lit glass at the front and the
/// sides, the counter by it with room for the clerk behind, one double
/// run of shelves, the cooler humming at the back, and the way up to the
/// clerk's rooms shut.
RoomDesign cornerStore() {
  const glass = InsideWindow(WindowLook.glow);
  final s = _Set(
    repairRoom(
      RoomDesign(
        name: 'The corner store',
        width: 16,
        depth: 16,
        height: 3,
        floor: 'checker',
        walls: 'phBoardPanels',
        ceiling: 'phBoardCeiling',
        style: RoomStyle.realistic,
        // (The stairs, boxed in at the back on the right.)
        cut: {
          for (var x = 12; x < 16; x++)
            for (var z = 0; z < 4; z++) (x, z),
        },
        openings: [
          const RoomOpening(
            id: 'front_door',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 6,
            style: 'slatted',
          ),
          const RoomOpening(
            id: 'stairs_door',
            kind: OpeningKind.door,
            wall: RoomWall.back,
            line: 4,
            at: 13,
            style: 'plank',
            locked: true,
          ),
          _window(
            'window_front_1',
            RoomWall.front,
            1,
            glass,
            wide: 4,
            style: null,
          ),
          _window(
            'window_front_2',
            RoomWall.front,
            10,
            glass,
            wide: 4,
            style: null,
          ),
          _window('window_right', RoomWall.right, 7, glass, style: null),
          _window('window_left', RoomWall.left, 1, glass, style: null),
          _window('window_back_1', RoomWall.back, 3, glass),
          _window('window_back_2', RoomWall.back, 9, glass),
        ],
      ),
    ),
  );
  s
    // The clerk's counter, and what is kept behind it.
    ..put('counter', 'reCheckout', 11, 9, 3)
    ..put('bottles', 'tvShelf', 15, 11, 3)
    ..put('clerk_chair', 'reChair', 15, 9, 3)
    // The shelves: a double run, and one side of the shop.
    ..put('shelves_1', 'reShelves', 4, 4, 3)
    ..put('shelves_2', 'reShelves', 4, 7, 3, way: 'cream')
    ..put('shelves_3', 'reShelves', 5, 4, 1, way: 'cream')
    ..put('shelves_4', 'reShelves', 5, 7, 1)
    ..put('shelves_5', 'reShelves', 0, 5, 1, way: 'maroon')
    ..put('shelves_6', 'reShelves', 0, 8, 1)
    ..put('cooler', 'twCooler', 7, 0, 0, way: 'whiteSteel')
    ..put('magazines', 'reMagRack', 0, 12, 1)
    ..put('fruit_1', 'reCrate', 1, 14, 2)
    ..put('fruit_2', 'reCrate', 3, 14, 2, way: 'green')
    ..put('barrel', 'vgBarrel', 10, 1, 0, way: 'tar')
    ..put('crate_1', 'crate', 3, 0, 0)
    ..put('crate_2', 'crate', 2, 0, 0)
    ..put('bin', 'twMallBin', 5, 15, 2, way: 'greenGrey')
    ..put('notice_board', 'apNoticeBoard', 8, 15, 2)
    ..put('fan', 'hmFanPedestal', 14, 14, 3)
    ..put('lamp_1', 'skPendant', 8, 8, 0)
    // (Dead: nobody has changed it.)
    ..put('lamp_2', 'skPendant', 2, 7, 0, value: 'off')
    ..put('lamp_3', 'skPendant', 12, 10, 0);
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, -0.5, 3.1, facing: 180),
      RoomMark(MarkKind.exit, -0.5, 3.7),
      // (The clerk, behind the counter.)
      RoomMark(MarkKind.npc, 3.0, 1.5, facing: 270),
    ],
  );
}

/// The colour of the rival's curtains, the same from outside
/// (blocks.dart).
const _rivalCloth = 0xFF5A4A58;

/// Your rival's house, next door: both front windows boarded over, and
/// under the one with a light behind it the sewing machine, where the
/// rival's sister is up late. The kitchen at the back, the way up the
/// tower shut, and an empty cage by the door.
RoomDesign rivalHouse() {
  const curtains = InsideWindow(WindowLook.curtains, cloth: _rivalCloth);
  const dirty = InsideWindow(WindowLook.dirty);
  final s = _Set(
    repairRoom(
      RoomDesign(
        name: "Your rival's house",
        width: 14,
        depth: 17,
        height: 2.9,
        floor: 'walnut',
        walls: 'phPaperLilac',
        ceiling: 'phPaperCeiling',
        style: RoomStyle.realistic,
        openings: [
          const RoomOpening(
            id: 'front_door',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 6,
            style: 'slatted',
          ),
          const RoomOpening(
            id: 'tower_door',
            kind: OpeningKind.door,
            wall: RoomWall.left,
            at: 8,
            style: 'plank',
            locked: true,
          ),
          _window(
            'window_front_1',
            RoomWall.front,
            2,
            const InsideWindow(
              WindowLook.curtains,
              cloth: _rivalCloth,
              boards: true,
            ),
            wide: 2,
            style: 'arch',
          ),
          _window(
            'window_front_2',
            RoomWall.front,
            10,
            const InsideWindow(WindowLook.glow, boards: true),
            wide: 2,
            style: 'arch',
          ),
          for (final (id, wall, at, pane) in const [
            ('window_back_1', RoomWall.back, 2, dirty),
            ('window_back_2', RoomWall.back, 10, curtains),
            ('window_left_1', RoomWall.left, 3, curtains),
            ('window_left_2', RoomWall.left, 12, dirty),
            ('window_right_1', RoomWall.right, 3, dirty),
            ('window_right_2', RoomWall.right, 12, curtains),
          ])
            _window(id, wall, at, pane, wide: 2, style: 'arch'),
        ],
      ),
    ),
  );
  s
    // The sister's corner.
    ..put('sewing_machine', 'reSewing', 10, 16, 2)
    ..put('sewing_chair', 'reChair', 10, 15, 0, way: 'darkOak')
    ..put('sewing_lamp', 'reFloorLamp', 12, 16, 0, way: 'redShade')
    ..put('wardrobe', 'reWardrobe', 13, 14, 3, way: 'darkOak')
    ..put('mirror', 'hmMirrorTall', 13, 10, 3, way: 'plumGold')
    ..put('screen', 'inScreen', 9, 12, 0, way: 'dusk')
    // The kitchen, along the back.
    ..put('fridge', 'reFridge', 0, 0, 0, way: 'powderBlue')
    ..put('sink', 'reSink', 2, 0, 0, way: 'brown')
    ..put('stove', 'reStove', 4, 0, 0, way: 'charcoal')
    ..put('cabinet', 'inGlassCabinet', 6, 0, 0, way: 'midnight')
    ..put('table', 'reTable', 3, 4, 0, way: 'dark')
    ..put('table_chair_1', 'reChair', 4, 3, 0, way: 'darkOak')
    ..put('table_chair_2', 'reChair', 4, 6, 2, way: 'darkOak')
    ..put('mug', 'mug', 3, 4, 0)
    // The sofa, on the right.
    ..put('rug', 'rug', 9, 5, 1)
    ..put('sofa', 'reSofa', 12, 5, 3, way: 'oxblood')
    ..put('low_table', 'hmCoffeeWood', 9, 6, 1, way: 'walnut')
    ..put('bookshelf', 'shelf', 12, 0, 0)
    ..put('clock', 'hmWallClock', 9, 0, 0)
    ..put('old_rug', 'skRug', 4, 10, 0, way: 'rustSky')
    // The rival's own things, by the door.
    ..put('dresser', 'hmDresser', 2, 16, 2, way: 'limeGrey')
    ..put('empty_cage', 'reCage', 2, 16, 2, way: 'black')
    ..put('plant', 'rePlant', 4, 16, 0, way: 'dying')
    ..put('crate_1', 'crate', 0, 16, 0)
    ..put('crate_2', 'crate', 0, 15, 0);
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, 0, 3.3, facing: 180),
      RoomMark(MarkKind.exit, 0, 3.9, to: 'First town'),
      // (The rival's sister, sitting at the machine, her back to you.)
      RoomMark(MarkKind.npc, 1.75, 3.5),
    ],
  );
}

/// The gamer's house: one narrow room in the steel boxes, dark but for
/// the television, with a rat in a cage beside whoever is playing and
/// rubbish nobody has taken out.
RoomDesign gamerHouse() {
  const blinds = InsideWindow(WindowLook.blinds, cloth: 0xFF6A6470);
  const dirty = InsideWindow(WindowLook.dirty);
  final s = _Set(
    repairRoom(
      RoomDesign(
        name: "The gamer's house",
        width: 15,
        depth: 7,
        height: 2.6,
        floor: 'phBoardFloor',
        walls: 'pkCorrugated',
        ceiling: 'pkCorrugated',
        style: RoomStyle.realistic,
        // (A dark room with a television on: how a game lights it is its
        // own.)
        lighting: 'tvRoom',
        openings: [
          const RoomOpening(
            id: 'front_door',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 5,
            style: 'steel',
          ),
          _window('window_front_1', RoomWall.front, 1, blinds),
          _window('window_front_2', RoomWall.front, 8, dirty),
          _window('window_back_1', RoomWall.back, 1, dirty),
          _window('window_back_2', RoomWall.back, 8, blinds),
        ],
      ),
    ),
  );
  s
    // The television, the console and the beanbag in front of them.
    ..put('tv_stand', 'tvStand', 14, 2, 3)
    ..put('tv', 'reTubeTv', 14, 2, 3, way: 'blackPlastic', value: 'on')
    ..put('games_rug', 'rug', 10, 2, 0, way: 'mallTeal')
    ..put('console', 'skConsole', 13, 3, 3, way: 'putty')
    ..put('gamepad', 'skGamepad', 12, 4, 3)
    ..put('beanbag', 'skBeanbagLeather', 9, 2, 1, way: 'bottleGreen')
    // The rat, where it can be watched.
    ..put('rat_table', 'hmDresser', 11, 0, 0)
    ..put('rat_cage', 'reRatCage', 11, 0, 0)
    ..put('fridge', 'reFridge', 13, 5, 3, way: 'avocado')
    ..put('noodles_1', 'fdNoodles', 8, 1, 0, way: 'black')
    ..put('can_1', 'sdCan', 12, 1, 0, way: 'graphite')
    ..put('can_2', 'sdCanCrushed', 11, 5, 1, way: 'graphite')
    ..put('can_3', 'sdCanCrushed', 8, 5, 0, way: 'tealCopper')
    ..put('bottle', 'sdBottle2L', 12, 6, 0)
    ..put('fan', 'hmFanBox', 9, 6, 2, way: 'almond')
    // The bed and the other computer, at the dark end.
    ..put('bed', 'reBed', 0, 0, 1, way: 'hospital')
    ..put('desk', 'desk', 0, 5, 2)
    ..put('computer', 'sgComputer', 1, 6, 2, way: 'black')
    ..put('monitor', 'sgMonitor', 0, 6, 2, way: 'black')
    ..put('noodles_2', 'fdNoodles', 2, 6, 0, way: 'navy')
    ..put('rubbish', 'sfBinBags', 5, 0, 0)
    ..put('tapes', 'sgTapeBox', 4, 3, 0)
    ..put('lamp', 'skPendant', 6, 3, 0, value: 'off');
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, -0.75, 0.9, facing: 180),
      RoomMark(MarkKind.exit, -0.75, 1.4, to: 'First town'),
      // (In the beanbag, playing.)
      RoomMark(MarkKind.npc, 1.5, 0.0, facing: 90),
    ],
  );
}

/// A cottage's round-cornered room downstairs: the kitchen at the back on
/// the left, a table, two armchairs at the television, and the stairs up
/// to the bedroom along the back. [panes] are its windows' looks, from the
/// front round to the right; [ways] its things' colours.
_Set _cottageRoom({
  required String name,
  required String floor,
  required String walls,
  required List<InsideWindow> panes,
  required Map<String, String> ways,
  String? tv,
}) {
  final s = _Set(
    repairRoom(
      RoomDesign(
        name: name,
        width: 20,
        depth: 13,
        height: 4.4,
        floor: floor,
        walls: walls,
        ceiling: 'beams',
        style: RoomStyle.realistic,
        // (The house is round outside: its corners are taken off, but for
        // the one the stairs fill.)
        cut: {
          for (final (x, z) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) ...{
            (x, z),
            (x, 12 - z),
            (19 - x, 12 - z),
          },
        },
        openings: [
          const RoomOpening(
            id: 'front_door',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 9,
            style: 'plank',
          ),
          for (final (i, (id, wall, at)) in const [
            ('window_front_1', RoomWall.front, 4),
            ('window_front_2', RoomWall.front, 13),
            ('window_back_1', RoomWall.back, 6),
            ('window_left', RoomWall.left, 5),
            ('window_right_1', RoomWall.right, 3),
            ('window_right_2', RoomWall.right, 7),
          ].indexed)
            _window(id, wall, at, panes[i]),
        ],
        decks: const [
          RoomDeck(
            id: 'landing',
            x: 16,
            z: 0,
            width: 4,
            depth: 3,
            height: 2.4,
            solid: true,
            stairs: [RoomStair(id: 'stairs_up', side: RoomWall.left, width: 3)],
          ),
        ],
      ),
    ),
  );
  s
    // The kitchen, at the back on the left.
    ..put('stove', 'reStove', 2, 0, 0, way: ways['stove'])
    ..put('kettle', 'ktKettle', 2, 0, 0, way: ways['kettle'])
    ..put('sink', 'reSink', 4, 0, 0, way: ways['sink'])
    ..put('fridge', 'reFridge', 0, 2, 1, way: ways['fridge'])
    ..put('cabinet', 'inGlassCabinet', 0, 8, 1, way: ways['cabinet'])
    // The table.
    ..put('table', 'reTable', 4, 5, 0, way: ways['table'])
    ..put('table_chair_1', 'reChair', 3, 5, 1, way: ways['table_chair_1'])
    ..put('table_chair_2', 'reChair', 7, 6, 3, way: ways['table_chair_2'])
    // The armchairs and the television.
    ..put('tv_stand', 'tvStand', 19, 5, 3, way: ways['tv_stand'])
    ..put('tv', 'reTubeTv', 19, 5, 3, way: ways['tv'], value: tv)
    ..put('living_rug', 'rug', 15, 4, 1, way: ways['living_rug'])
    ..put('armchair_1', 'reArmchair', 13, 4, 1, way: ways['armchair_1'])
    ..put('armchair_2', 'reArmchair', 13, 7, 1, way: ways['armchair_2'])
    ..put('floor_lamp', 'reFloorLamp', 13, 6, 0, way: ways['floor_lamp'])
    ..put('plant_1', 'rePlant', 2, 12, 0, way: ways['plant_1'])
    ..put('clock_1', 'hmWallClock', 0, 4, 1);
  return s;
}

/// A cottage's bedroom, up under the thatch (no windows: there are none in
/// the roof outside), and the stairs down to the room called [down].
RoomDesign _cottageBedroom({
  required String name,
  required String down,
  required String floor,
  required String walls,
  required Map<String, String> ways,
}) {
  final s = _Set(
    repairRoom(
      RoomDesign(
        name: name,
        width: 14,
        depth: 11,
        height: 2.6,
        floor: floor,
        walls: walls,
        ceiling: 'beams',
        style: RoomStyle.realistic,
        cut: const {(0, 0), (13, 0), (0, 10)},
        pits: [
          RoomPit(
            id: 'stairwell',
            x: 6,
            z: 8,
            width: 8,
            depth: 3,
            deep: 2.4,
            walls: walls,
            floor: floor,
            edge: PitEdge.border,
            edgeColour: 0xFF5A4030,
            stairs: const [
              RoomStair(
                id: 'stairs_down',
                side: RoomWall.left,
                at: 8,
                width: 3,
              ),
            ],
          ),
        ],
      ),
    ),
  );
  s
    ..put('bed', 'reBed', 5, 0, 0, way: ways['bed'])
    ..put('nightstand', 'hmNightstand', 8, 0, 0, way: ways['nightstand'])
    ..put('bed_lamp', 'reTableLamp', 8, 0, 0, way: ways['bed_lamp'])
    ..put('wardrobe', 'reWardrobe', 0, 3, 1, way: ways['wardrobe'])
    ..put('dresser', 'hmDresser', 13, 3, 3, way: ways['dresser'])
    ..put('radio', 'vtValveRadio', 13, 3, 3, way: ways['radio'])
    ..put('clock', 'hmWallClock', 10, 0, 0)
    ..put('railing_1', 'tsRailing', 6, 7, 0)
    ..put('railing_2', 'tsRailing', 10, 7, 0);
  return s.d.copyWith(
    marks: [
      const RoomMark(MarkKind.start, -1.25, 2, facing: 270),
      RoomMark(MarkKind.exit, -0.75, 2, facing: 90, to: down),
    ],
  );
}

/// In at the front door, and down from the bedroom called [up]; out at
/// the door, and up to it.
List<RoomMark> _cottageWays(String up) => [
  const RoomMark(MarkKind.start, 0, 2.2, facing: 180),
  const RoomMark(MarkKind.start, 3.25, -2.5, facing: 270),
  const RoomMark(MarkKind.exit, 0, 2.9, to: 'First town'),
  RoomMark(MarkKind.exit, 4.25, -2.5, facing: 90, to: up),
];

/// The old couple's cottage: an armchair where one of them sleeps in front
/// of a television showing nothing, a table scrubbed over and over by the
/// other, the clocks ticking.
RoomDesign coupleHouse() {
  const curtains = InsideWindow(WindowLook.curtains, cloth: 0xFFCFC4A6);
  const glow = InsideWindow(WindowLook.glow);
  final s = _cottageRoom(
    name: "The old couple's house",
    floor: 'terracotta',
    walls: 'cream',
    panes: const [
      curtains, glow, curtains, curtains, curtains, glow, //
    ],
    tv: 'static',
    ways: const {
      'stove': 'paleMint',
      'sink': 'blue',
      'fridge': 'harvestGold',
      'cabinet': 'mint',
      'table': 'pine',
      'table_chair_1': 'pine',
      'table_chair_2': 'pine',
      'tv': 'paleOak',
      'living_rug': 'rustSky',
      'armchair_1': 'moss',
      'armchair_2': 'moss',
      'plant_1': 'whitePot',
    },
  )..put('clock_2', 'hmWallClock', 8, 12, 2);
  return s.d.copyWith(
    marks: [
      ..._cottageWays("The old couple's bedroom"),
      // (Asleep in the armchair; then the one who cleans, at the table.)
      const RoomMark(MarkKind.npc, 2, -0.75, facing: 90),
      const RoomMark(MarkKind.npc, -2.25, 0.5, facing: 180),
    ],
  );
}

/// Upstairs there: the bed, and nothing much else.
RoomDesign coupleBedroom() => _cottageBedroom(
  name: "The old couple's bedroom",
  down: "The old couple's house",
  floor: 'oak',
  walls: 'cream',
  ways: const {
    'bed': 'whiteIron',
    'bed_lamp': 'cream',
    'wardrobe': 'pine',
    'dresser': 'pineWhite',
    'radio': 'blondeOak',
  },
);

/// The neighbour's: one room, round-cornered like the house, about its
/// table: laid for four, and one person sitting at it, seen from the door.
/// A place to read on one side of it, the kitchen on the other.
RoomDesign neighbourHouse() {
  const curtains = InsideWindow(WindowLook.curtains, cloth: 0xFFA8764E);
  const glow = InsideWindow(WindowLook.glow);
  const glass = InsideWindow(WindowLook.glass);
  final s = _Set(
    repairRoom(
      RoomDesign(
        name: "The neighbour's house",
        width: 20,
        depth: 13,
        height: 2.8,
        floor: 'phBoardFloor',
        walls: 'skaterPlaster',
        ceiling: 'beams',
        style: RoomStyle.realistic,
        cut: {
          for (final (x, z) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) ...{
            (x, z),
            (19 - x, z),
            (x, 12 - z),
            (19 - x, 12 - z),
          },
        },
        openings: [
          const RoomOpening(
            id: 'front_door',
            kind: OpeningKind.door,
            wall: RoomWall.front,
            at: 9,
            style: 'plank',
          ),
          // (As in the town, where each stands on the round wall outside.)
          _window('window_front_1', RoomWall.front, 4, curtains),
          _window('window_front_2', RoomWall.front, 13, glow),
          _window('window_back_1', RoomWall.back, 6, glow),
          _window('window_left', RoomWall.left, 5, glass),
          _window('window_right_1', RoomWall.right, 3, curtains),
          _window('window_right_2', RoomWall.right, 7, glass),
        ],
      ),
    ),
  );
  s
    // The table, laid for four.
    ..put('table', 'reTable', 8, 5, 0, way: 'dark')
    ..put('table_chair_1', 'reChair', 8, 4, 0, way: 'darkOak')
    ..put('table_chair_2', 'reChair', 10, 4, 0, way: 'darkOak')
    ..put('table_chair_3', 'reChair', 8, 7, 2, way: 'darkOak')
    ..put('table_chair_4', 'reChair', 10, 7, 2, way: 'darkOak')
    ..put('bowl_1', 'fdDonburi', 8, 5, 0, way: 'rust')
    ..put('bowl_2', 'fdDonburi', 10, 5, 0, way: 'rust')
    ..put('bowl_3', 'fdDonburi', 8, 6, 2, way: 'rust')
    ..put('bowl_4', 'fdDonburi', 10, 6, 2, way: 'rust')
    // The kitchen.
    ..put('sink', 'reSink', 18, 3, 3, way: 'brown')
    ..put('stove', 'reStove', 18, 5, 3, way: 'harvestGold')
    ..put('kettle', 'ktKettle', 18, 5, 3, way: 'cherryCola')
    ..put('fridge', 'reFridge', 16, 0, 0, way: 'powderBlue')
    ..put('cabinet', 'inGlassCabinet', 12, 0, 0, way: 'mustard')
    // A place to read.
    ..put('bookshelf_1', 'shelf', 2, 0, 0)
    ..put('bookshelf_2', 'shelf', 4, 0, 0)
    ..put('sofa', 'reSofa', 0, 4, 1, way: 'oxblood')
    ..put('sofa_rug', 'rug', 2, 4, 1, way: 'mallTeal')
    ..put('floor_lamp', 'reFloorLamp', 0, 8, 0, way: 'redShade')
    ..put('plant_1', 'rePlant', 2, 12, 0, way: 'greenPot')
    ..put('plant_2', 'rePlant', 17, 12, 0, way: 'greenPot')
    ..put('clock_1', 'hmWallClock', 11, 0, 0);
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, 0, 2.2, facing: 180),
      RoomMark(MarkKind.exit, 0, 2.9, to: 'First town'),
      // (Sitting at the table, facing the door.)
      RoomMark(MarkKind.npc, -0.75, -1),
    ],
  );
}

/// Every inside, by its file's name (assets/exports/<name>.glb).
final insides = <String, RoomDesign Function()>{
  'home_bedroom': homeBedroom,
  'home_downstairs': homeDownstairs,
  'lab_inside': labInside,
  'rival_house': rivalHouse,
  'gamer_house': gamerHouse,
  'couple_house': coupleHouse,
  'couple_bedroom': coupleBedroom,
  'neighbour_house': neighbourHouse,
};

/// Rooms made and kept for later: in no town yet, and not written with
/// the rest. The corner store waits for the second town, which has the
/// game's first shop; the first town has none.
final keptInsides = <String, RoomDesign Function()>{
  'store_inside': cornerStore,
};
