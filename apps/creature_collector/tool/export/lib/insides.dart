/// The insides of the town's houses: full-size rooms of their own, each
/// reached by a fade at its door. All of it is the Room Creator's, in its
/// realistic look. Every thing a game looks at, uses or moves has its own
/// name in the exported file (`obj_<name>`).
library;

import 'package:room_kit/room_kit.dart';

/// A room being furnished, cell by cell (half a metre).
class _Set {
  /// The room as [asked] for, as the creator allows it: nothing of it may
  /// be lost on the way.
  _Set(RoomDesign asked, {this.mirror = false}) : d = repairRoom(asked) {
    if (d.openings.length != asked.openings.length ||
        d.decks.length != asked.decks.length ||
        d.pits.length != asked.pits.length) {
      throw StateError('${asked.name}: a door, window or floor was dropped');
    }
  }
  RoomDesign d;

  /// Laid out the other way round, left for right.
  final bool mirror;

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
    int level = 0,
  }) {
    if (mirror) {
      final t = roomObjectType(type)!;
      x = d.width - x - (turn.isEven ? t.w : t.d);
      if (turn.isOdd) turn = 4 - turn;
    }
    final (next, why) = placeObject(d, type, x, z, turn, id: id, level: level);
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

/// A wall seen the other way round.
RoomWall _across(RoomWall w, bool mirror) => switch (w) {
  RoomWall.left when mirror => RoomWall.right,
  RoomWall.right when mirror => RoomWall.left,
  _ => w,
};

/// The two windows of each wall of a family house, as outside: [looks]
/// from the front, the back, the left and the right as yours has them.
List<RoomOpening> _houseWindows(
  int width,
  bool mirror,
  Map<RoomWall, (int, int)> at,
  List<InsideWindow> looks,
  String style,
) {
  var i = 0;
  return [
    for (final MapEntry(key: wall, value: (a, b)) in at.entries)
      for (final (n, p) in [a, b].indexed)
        _window(
          'window_${_across(wall, mirror).name}_${n + 1}',
          _across(wall, mirror),
          mirror && (wall == RoomWall.front || wall == RoomWall.back)
              ? width - p - 3
              : p,
          looks[i++],
          style: style,
        ),
  ];
}

/// [marks] of a room laid out the other way round.
List<RoomMark> _sided(bool mirror, List<RoomMark> marks) => [
  for (final m in marks)
    mirror
        ? RoomMark(m.kind, -m.x, m.z, facing: (360 - m.facing) % 360, to: m.to)
        : m,
];

/// A family house downstairs, yours or (mirrored) your rival's: the table
/// ahead as you come in, the kitchen behind it under its windows, the
/// sofa and the television to one side, the stairs up beyond.
_Set _familyDownstairs({
  required String name,
  required String floor,
  required String walls,
  required String door,
  required String windows,
  required List<InsideWindow> looks,
  required Map<String, String> ways,
  bool mirror = false,
}) {
  final s = _Set(
    mirror: mirror,
    RoomDesign(
      name: name,
      width: 22,
      depth: 15,
      height: 4.4,
      floor: floor,
      walls: walls,
      ceiling: 'beams',
      style: RoomStyle.realistic,
      openings: [
        RoomOpening(
          id: 'front_door',
          kind: OpeningKind.door,
          wall: RoomWall.front,
          at: mirror ? 11 : 9,
          style: door,
        ),
        ..._houseWindows(
          22,
          mirror,
          const {
            RoomWall.front: (4, 14),
            RoomWall.back: (13, 17),
            RoomWall.left: (4, 10),
            RoomWall.right: (3, 10),
          },
          looks,
          windows,
        ),
      ],
      decks: [
        RoomDeck(
          id: 'landing',
          x: mirror ? 18 : 0,
          z: 0,
          width: 4,
          depth: 3,
          height: 2.4,
          // (Boxed in: papered like the walls, its steps in the floor's
          // wood.)
          solid: true,
          stairs: [
            RoomStair(
              id: 'stairs_up',
              side: _across(RoomWall.right, mirror),
              width: 3,
            ),
          ],
        ),
      ],
    ),
  );
  void put(String id, String type, int x, int z, int turn, {String? value}) =>
      s.put(id, type, x, z, turn, way: ways[id], value: value);
  // The table, with its four chairs. (Whoever sits at the back is in the
  // middle of that side: clear of the table's corner legs.)
  put('table', 'reTable', 13, 6, 0);
  put('table_chair_1', 'reChair', 14, 5, 0);
  put('table_chair_2', 'reChair', 16, 6, 3);
  put('table_chair_3', 'reChair', 13, 8, 2);
  put('table_chair_4', 'reChair', 15, 8, 2);
  put('mug', 'mug', 14, 7, 0);
  // The kitchen.
  put('kitchen', 'reSink', 14, 0, 0);
  put('stove', 'reStove', 16, 0, 0);
  put('kettle', 'ktKettle', 16, 0, 0);
  put('fridge', 'reFridge', 20, 0, 3);
  put('cabinet', 'inGlassCabinet', 21, 6, 3);
  // The sofa and the television.
  put('tv_stand', 'tvStand', 0, 7, 1);
  put('tv', 'reTubeTv', 0, 7, 1);
  put('living_rug', 'rug', 2, 6, 1);
  put('sofa', 'reSofa', 6, 6, 3);
  put('floor_lamp', 'reFloorLamp', 7, 10, 0);
  put('bookshelf', 'shelf', 0, 13, 1);
  put('plant', 'rePlant', 1, 3, 0);
  return s;
}

/// The marks of a family house downstairs: down from the bedroom, in at
/// the front door, and the ways out.
List<RoomMark> _familyWays(String up) => [
  const RoomMark(MarkKind.start, -4.0, -3.0, facing: 90),
  const RoomMark(MarkKind.start, -0.5, 2.9, facing: 180),
  RoomMark(MarkKind.exit, -5.0, -3.0, facing: 270, to: up),
  const RoomMark(MarkKind.exit, -0.5, 3.4, to: 'First town'),
];

/// A child's bedroom upstairs in a family house, yours or (mirrored) your
/// rival's: the bed, the desk with the computer, the television with the
/// console and room to sit in front of it, and the stairs down.
_Set _familyBedroom({
  required String name,
  required String floor,
  required String walls,
  required String windows,
  required List<InsideWindow> looks,
  required Map<String, String> ways,
  required String poster,
  bool mirror = false,
}) {
  final s = _Set(
    mirror: mirror,
    RoomDesign(
      name: name,
      width: 14,
      depth: 13,
      height: 2.8,
      floor: floor,
      walls: walls,
      ceiling: 'whitePlaster',
      style: RoomStyle.realistic,
      openings: _houseWindows(
        14,
        mirror,
        const {
          RoomWall.front: (3, 9),
          RoomWall.back: (1, 9),
          RoomWall.left: (4, 9),
          RoomWall.right: (2, 7),
        },
        looks,
        windows,
      ),
      pits: [
        RoomPit(
          id: 'stairwell',
          x: mirror ? 0 : 6,
          z: 10,
          width: 8,
          depth: 3,
          deep: 2.6,
          walls: 'whitePlaster',
          floor: floor,
          edge: PitEdge.border,
          edgeColour: 0xFF5A4030,
          stairs: [
            RoomStair(
              id: 'stairs_down',
              side: _across(RoomWall.left, mirror),
              at: 10,
              width: 3,
            ),
          ],
        ),
      ],
    ),
  );
  void put(String id, String type, int x, int z, int turn) =>
      s.put(id, type, x, z, turn, way: ways[id]);
  put('bed', 'reBed', 1, 0, 0);
  put('nightstand', 'hmNightstand', 4, 0, 0);
  put('bed_lamp', 'reTableLamp', 4, 0, 0);
  put('clock', 'hmWallClock', 6, 0, 0);
  put('desk', 'desk', 9, 0, 0);
  put('computer', 'apComputer', 9, 0, 0);
  put('desk_chair', 'reChair', 10, 2, 2);
  put('bookshelf', 'shelf', 12, 0, 0);
  put('tv_stand', 'tvStand', 13, 4, 3);
  put('tv', 'skCrt', 13, 5, 3);
  put('console', 'skConsole', 12, 5, 3);
  put('gamepad', 'skGamepad', 11, 6, 3);
  put('rug', 'rug', 7, 4, 1);
  put('beanbag', 'skBeanbagLeather', 7, 4, 1);
  put('dresser', 'hmDresser', 0, 6, 1);
  put('dresser_radio', 'vtValveRadio', 0, 6, 1);
  put('wardrobe', 'reWardrobe', 0, 12, 2);
  put('poster', poster, 0, 8, 1);
  put('railing_1', 'tsRailing', 6, 9, 0);
  put('railing_2', 'tsRailing', 10, 9, 0);
  return s;
}

/// Its marks: up beside the bed, the bed, up from downstairs, and down.
List<RoomMark> _bedroomWays(String down) => [
  const RoomMark(MarkKind.start, -1.25, -1.5),
  const RoomMark(MarkKind.bed, -2.25, -2.25),
  const RoomMark(MarkKind.start, -1.5, 2.5, facing: 270),
  RoomMark(MarkKind.exit, -0.75, 2.5, facing: 90, to: down),
];

const _homeLooks = [
  InsideWindow(WindowLook.curtains, cloth: _homeCloth),
  InsideWindow(WindowLook.glow),
  InsideWindow(WindowLook.glass),
  InsideWindow(WindowLook.curtains, cloth: _homeCloth),
  InsideWindow(WindowLook.curtains, cloth: _homeCloth),
  InsideWindow(WindowLook.curtains, cloth: _homeCloth),
  InsideWindow(WindowLook.glass),
  InsideWindow(WindowLook.glow),
];

/// Your bedroom, upstairs: where you wake.
RoomDesign homeBedroom() => _familyBedroom(
  name: 'Your bedroom',
  floor: 'oak',
  walls: 'stripes',
  windows: 'slider',
  looks: _homeLooks,
  poster: 'skPoster_bridge',
  ways: const {'tv': 'putty', 'console': 'putty', 'wardrobe': 'darkOak'},
).d.copyWith(marks: _bedroomWays('Your house'));

/// Your house downstairs, with the telephone your mother rings by the
/// foot of the stairs.
RoomDesign homeDownstairs() {
  final s =
      _familyDownstairs(
          name: 'Your house',
          floor: 'oak',
          walls: 'stripes',
          door: 'plank',
          windows: 'slider',
          looks: _homeLooks,
          ways: const {
            'kitchen': 'green',
            'stove': 'avocado',
            'fridge': 'harvestGold',
            'cabinet': 'mustard',
            'sofa': 'oxblood',
          },
        )
        ..put('phone_table', 'hmNightstand', 12, 0, 0)
        ..put('phone', 'ctSlimPhone', 12, 0, 0)
        ..put('notice_board', 'apNoticeBoard', 7, 14, 2)
        ..put('radio_shelf', 'skBookcase', 0, 12, 1)
        ..put('radio', 'vtValveRadio', 0, 12, 1);
  return s.d.copyWith(marks: _familyWays('Your bedroom'));
}

/// The professor's laboratory: ahead, three lit panels where the first
/// three partners wait, the creatures in their tanks behind them; the
/// professor's desk and books on one side, the helpers' bench and cages on
/// the other, and open floor between.
RoomDesign labInside() {
  final s = _Set(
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
  );
  s
    // The creatures' tanks, along the back.
    ..put('tube_1', 'reTank', 1, 0, 0)
    ..put('tube_2', 'reTank', 4, 0, 0, way: 'amber')
    ..put('tube_3', 'reTank', 7, 0, 0)
    ..put('tube_4', 'reTank', 15, 0, 0)
    ..put('tube_5', 'reTank', 18, 0, 0, way: 'amber')
    ..put('tube_6', 'reTank', 21, 0, 0)
    ..put('whiteboard', 'ofWhiteboardStand', 10, 0, 0)
    // The three partners' places, ahead as you come in.
    ..put('partner_1', 'bkFloorLight', 7, 6, 0)
    ..put('partner_2', 'bkFloorLight', 11, 6, 0)
    ..put('partner_3', 'bkFloorLight', 15, 6, 0)
    // The professor's side: the machines, the desk, the books.
    ..put('control_panel', 'dgPanel', 0, 3, 1)
    ..put('scope_desk', 'reLabDesk', 0, 5, 1)
    ..put('desk', 'desk', 0, 10, 1)
    ..put('computer', 'apComputer', 0, 11, 1)
    ..put('desk_chair', 'reChair', 2, 11, 3)
    ..put('bookshelf_1', 'shelf', 0, 13, 1)
    ..put('bookshelf_2', 'shelf', 0, 15, 1)
    ..put('filing_1', 'apFiler', 3, 16, 2)
    ..put('filing_2', 'apFiler', 4, 16, 2)
    ..put('notice_board', 'apNoticeBoard', 8, 16, 2)
    // The helpers' side: the caged creatures, the bench, the generator.
    ..put('cage_table', 'reTable', 22, 6, 1)
    ..put('cage_1', 'reRatCage', 22, 6, 3)
    ..put('cage_2', 'reCage', 22, 8, 3)
    ..put('cage_3', 'reCage', 23, 8, 3, way: 'black')
    ..put('bench', 'reLabDesk', 22, 10, 3, way: 'cream')
    ..put('medicine_cabinet', 'wkMedCabinet', 21, 16, 2)
    ..put('basin', 'apBasin', 19, 16, 2)
    ..put('generator', 'reGenerator', 15, 15, 2, way: 'grey');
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

/// The second town's shop, the game's first: the shop's own lit glass at the front and the
/// sides, the counter by it with room for the clerk behind, one double
/// run of shelves, the cooler humming at the back, and the way up to the
/// clerk's rooms shut.
RoomDesign cornerStore() {
  const glass = InsideWindow(WindowLook.glow);
  final s = _Set(
    RoomDesign(
      name: 'The shop',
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
        _window('window_back_1', RoomWall.back, 0, glass),
        _window('window_back_2', RoomWall.back, 9, glass),
      ],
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
    // (The coolers in a row between the back windows.)
    ..put('cooler_1', 'twCooler', 3, 0, 0, way: 'whiteSteel')
    ..put('cooler_2', 'twCooler', 6, 0, 0, way: 'whiteSteel')
    ..put('magazines', 'reMagRack', 0, 12, 1)
    ..put('fruit_1', 'reCrate', 1, 14, 2)
    ..put('fruit_2', 'reCrate', 3, 14, 2, way: 'green')
    ..put('barrel', 'vgBarrel', 10, 1, 0, way: 'tar')
    ..put('crate_1', 'crate', 0, 0, 0)
    ..put('crate_2', 'crate', 0, 1, 0)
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
      RoomMark(MarkKind.exit, -0.5, 3.7, to: 'Second town'),
      // (The clerk, behind the counter; a customer at the shelves.)
      RoomMark(MarkKind.npc, 2.8, 1.2, facing: 270),
      RoomMark(MarkKind.npc, -0.2, 0.2, facing: 270),
    ],
  );
}

/// The second town's healing house. One tall hall behind the arched door:
/// the long counter ahead, with the healing machine and the attendant
/// behind it; the bench on the left; the terminal on the right; and
/// through the wide arch the foot of the round tower, with the second
/// counter, for playing with friends.
RoomDesign healInside() {
  const glow = InsideWindow(WindowLook.glow);
  RoomOpening round(String id, RoomWall wall, int at) => RoomOpening(
    id: id,
    kind: OpeningKind.window,
    wall: wall,
    at: at,
    width: 2,
    style: 'tallRound',
    tall: 1,
    sillAt: 2.4,
    pane: glow,
  );
  final s = _Set(
    RoomDesign(
      name: 'The healing house',
      width: 32,
      depth: 16,
      height: 3.8,
      floor: 'pkLinoleum',
      walls: 'phEnamelTiles',
      ceiling: 'whitePlaster',
      style: RoomStyle.realistic,
      // (All but the hall, 11 m by 8, and the tower's 5 m square.)
      cut: {
        for (var x = 22; x < 32; x++)
          for (var z = 0; z < 16; z++)
            if (z < 4 || z >= 14) (x, z),
      },
      openings: [
        const RoomOpening(
          id: 'front_door',
          kind: OpeningKind.door,
          wall: RoomWall.front,
          at: 10,
          style: 'porthole',
        ),
        _window(
          'window_front_1',
          RoomWall.front,
          4,
          glow,
          wide: 2,
          style: 'arch',
        ),
        _window(
          'window_front_2',
          RoomWall.front,
          16,
          glow,
          wide: 2,
          style: 'arch',
        ),
        round('window_front_3', RoomWall.front, 1),
        round('window_front_4', RoomWall.front, 7),
        round('window_front_5', RoomWall.front, 13),
        round('window_front_6', RoomWall.front, 19),
        _window(
          'window_left_1',
          RoomWall.left,
          3,
          glow,
          wide: 2,
          style: 'arch',
        ),
        _window(
          'window_left_2',
          RoomWall.left,
          12,
          glow,
          wide: 2,
          style: 'arch',
        ),
        _window('window_tower', RoomWall.right, 7, glow, wide: 4),
      ],
    ),
  );
  s
    // The healing counter, wall to wall round the attendant.
    ..put('counter_1', 'ofReception', 2, 5, 0, way: 'whiteTeal')
    ..put('counter_2', 'ofReception', 6, 5, 0, way: 'whiteTeal')
    ..put('counter_3', 'ofReception', 10, 5, 0, way: 'whiteTeal')
    ..put('healing_tank_1', 'reTank', 3, 0, 0, way: 'amber')
    ..put('healing_machine', 'reLabDesk', 6, 0, 0, way: 'cream')
    ..put('healing_tank_2', 'reTank', 11, 0, 0, way: 'amber')
    ..put('medicine_cabinet', 'wkMedCabinet', 14, 0, 0, way: 'cream')
    ..put('basin', 'apBasin', 1, 0, 0)
    // The terminal, on the wall by the tower.
    ..put('terminal_desk', 'desk', 18, 0, 0, way: 'mallTeal')
    ..put('terminal', 'apComputer', 18, 0, 0)
    ..put('clock', 'hmWallClock', 10, 0, 0)
    // The bench, and the mat at the door.
    ..put('bench', 'sfBench', 0, 8, 1, way: 'teal')
    ..put('mat', 'rug', 9, 12, 0, way: 'mallTeal')
    ..put('notice_board', 'apNoticeBoard', 22, 4, 0)
    // The second counter, in the tower.
    ..put('friends_counter', 'ofReception', 27, 7, 3, way: 'whiteTeal')
    ..put('friends_machine', 'dgPanel', 31, 5, 3)
    // Plants, in pairs.
    ..put('plant_1', 'rePlant', 0, 15, 0)
    ..put('plant_2', 'rePlant', 1, 15, 0)
    ..put('plant_3', 'rePlant', 13, 15, 0)
    ..put('plant_4', 'rePlant', 14, 15, 0)
    ..put('plant_5', 'rePlant', 20, 15, 0)
    ..put('plant_6', 'rePlant', 21, 15, 0)
    ..put('lamp_1', 'skPendant', 6, 10, 0)
    ..put('lamp_2', 'skPendant', 15, 10, 0)
    ..put('lamp_3', 'skPendant', 26, 8, 0);
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, -2.5, 3.0, facing: 180),
      RoomMark(MarkKind.exit, -2.5, 3.7, to: 'Second town'),
      // (The attendant, behind the counter.)
      RoomMark(MarkKind.npc, -4, -1.8),
      // (The second attendant, behind the friends' counter.)
      RoomMark(MarkKind.npc, 6.8, 0.5, facing: 270),
      // (Sitting on the bench, and somebody passing through.)
      RoomMark(MarkKind.npc, -7.5, 0.6, facing: 90),
      RoomMark(MarkKind.npc, 1.2, 1.2, facing: 300),
    ],
  );
}

/// The second town's ochre house, the toadstool: one tall round-cornered
/// room, and the room sat on top of it a sleeping loft up its own stairs,
/// boxed in under it as in the first town's houses.
RoomDesign ochreHouse() {
  const curtains = InsideWindow(WindowLook.curtains, cloth: 0xFFB08A6A);
  final s = _Set(
    RoomDesign(
      name: 'The ochre house',
      width: 20,
      depth: 16,
      height: 4.8,
      floor: 'phBoardFloor',
      walls: 'stripes',
      ceiling: 'beams',
      style: RoomStyle.realistic,
      cut: {
        for (final (x, z) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) ...{
          (x, 15 - z),
          (19 - x, 15 - z),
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
        _window('window_front_1', RoomWall.front, 5, curtains),
        _window('window_front_2', RoomWall.front, 12, curtains),
        _window('window_back_1', RoomWall.back, 1, curtains),
        _window('window_back_2', RoomWall.back, 5, curtains),
        // (Up in the loft.)
        RoomOpening(
          id: 'window_back_3',
          kind: OpeningKind.window,
          wall: RoomWall.back,
          at: 15,
          width: 3,
          style: 'slider',
          pane: curtains,
          level: 1,
        ),
        _window('window_left_1', RoomWall.left, 5, curtains),
        _window('window_left_2', RoomWall.left, 11, curtains),
        _window('window_right_1', RoomWall.right, 6, curtains),
        _window('window_right_2', RoomWall.right, 11, curtains),
      ],
      decks: const [
        RoomDeck(
          id: 'loft',
          x: 14,
          z: 0,
          width: 6,
          depth: 6,
          height: 2.4,
          solid: true,
          rail: 'banister',
          trim: 0xFF5A4030,
          stairs: [RoomStair(id: 'stairs_up', side: RoomWall.left, width: 2)],
        ),
      ],
    ),
  );
  s
    // The kitchen, beside the loft.
    ..put('fridge', 'reFridge', 18, 10, 3, way: 'harvestGold')
    ..put('sink', 'reSink', 18, 6, 3, way: 'green')
    ..put('stove', 'reStove', 18, 8, 3, way: 'avocado')
    ..put('kettle', 'ktKettle', 18, 8, 3, way: 'cherryCola')
    // The table.
    ..put('table', 'reTable', 8, 7, 0, way: 'pine')
    ..put('table_chair_1', 'reChair', 9, 6, 0, way: 'oldGreen')
    ..put('table_chair_2', 'reChair', 8, 9, 2, way: 'oldGreen')
    ..put('table_chair_3', 'reChair', 10, 9, 2, way: 'oldGreen')
    ..put('mug', 'mug', 9, 7, 0)
    // The sofa under its window, the shelves.
    ..put('sofa', 'reSofa', 0, 5, 1, way: 'mustard')
    ..put('sofa_rug', 'rug', 2, 5, 1, way: 'rustSky')
    ..put('floor_lamp', 'reFloorLamp', 0, 4, 0, way: 'greenShade')
    ..put('bookshelf_1', 'shelf', 3, 15, 2)
    ..put('bookshelf_2', 'shelf', 15, 15, 2)
    ..put('sideboard', 'hmDresser', 0, 9, 1, way: 'cherryBrass')
    ..put('radio', 'vtValveRadio', 0, 9, 1, way: 'blondeOak')
    ..put('plant_1', 'rePlant', 0, 13, 0, way: 'greenPot')
    ..put('plant_2', 'rePlant', 19, 13, 0, way: 'whitePot')
    ..put('clock', 'hmWallClock', 0, 9, 1)
    ..put('lamp', 'skPendant', 9, 11, 0, way: 'mustardPanel')
    // Up in the loft: two beds.
    ..put('bed_1', 'reBed', 16, 0, 3, level: 1)
    ..put('bed_2', 'reBed', 16, 3, 3, way: 'whiteIron', level: 1);
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, 0, 3, facing: 180),
      RoomMark(MarkKind.exit, 0, 3.7, to: 'Second town'),
      // (One sitting at the table, one by the sofa.)
      RoomMark(MarkKind.npc, -0.25, -0.75),
      RoomMark(MarkKind.npc, -2.75, 1.75, facing: 60),
    ],
  );
}

/// The second town's plum house, the tall cone: the table and the kitchen
/// in the cone, a landing up to the floor above, and the half dome beside
/// it open to them, where one of them sews.
RoomDesign plumHouse() {
  const curtains = InsideWindow(WindowLook.curtains, cloth: 0xFFB08A6A);
  final s = _Set(
    RoomDesign(
      name: 'The plum house',
      width: 24,
      depth: 14,
      height: 4.6,
      floor: 'walnut',
      walls: 'mint',
      ceiling: 'beams',
      style: RoomStyle.realistic,
      cut: {
        // (The cone is round outside, and so is the half dome, lower.)
        for (final (x, z) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) ...{
          (x, z),
          (x, 13 - z),
          (23 - x, 13 - z),
          (23 - x, 4 + z),
        },
        for (var x = 14; x < 24; x++)
          for (var z = 0; z < 4; z++) (x, z),
      },
      openings: [
        const RoomOpening(
          id: 'front_door',
          kind: OpeningKind.door,
          wall: RoomWall.front,
          at: 6,
          style: 'plank',
        ),
        _window('window_front_1', RoomWall.front, 3, curtains),
        _window('window_front_2', RoomWall.front, 9, curtains),
        _window('window_front_3', RoomWall.front, 16, curtains),
        _window('window_left_1', RoomWall.left, 3, curtains),
        _window('window_left_2', RoomWall.left, 8, curtains),
        _window('window_right', RoomWall.right, 7, curtains),
        // (Over the landing.)
        const RoomOpening(
          id: 'window_back',
          kind: OpeningKind.window,
          wall: RoomWall.back,
          at: 10,
          width: 3,
          style: 'slider',
          pane: curtains,
          level: 1,
        ),
      ],
      decks: const [
        RoomDeck(
          id: 'landing',
          x: 10,
          z: 0,
          width: 4,
          depth: 3,
          height: 2.4,
          solid: true,
          rail: 'banister',
          trim: 0xFF5A4030,
          stairs: [RoomStair(id: 'stairs_up', side: RoomWall.left, width: 3)],
        ),
      ],
    ),
  );
  s
    // The kitchen, along the left.
    ..put('fridge', 'reFridge', 0, 3, 1, way: 'paleMint')
    ..put('sink', 'reSink', 0, 5, 1, way: 'blue')
    ..put('stove', 'reStove', 0, 7, 1, way: 'charcoal')
    ..put('kettle', 'ktKettle', 0, 7, 1, way: 'cherryCola')
    // The table.
    ..put('table', 'reTable', 6, 5, 0, way: 'dark')
    ..put('table_chair_1', 'reChair', 5, 5, 1, way: 'darkOak')
    ..put('table_chair_2', 'reChair', 9, 6, 3, way: 'darkOak')
    ..put('mug', 'mug', 7, 5, 0)
    ..put('lamp', 'skPendant', 7, 7, 0, way: 'mustardPanel')
    // In the half dome: the sewing, and a chair to sit in.
    ..put('sewing_machine', 'reSewing', 18, 4, 0, way: 'greenMachine')
    ..put('sewing_chair', 'reChair', 18, 5, 2, way: 'darkOak')
    ..put('bookshelf', 'shelf', 15, 4, 0)
    ..put('half_dome_rug', 'rug', 17, 8, 0, way: 'mallTeal')
    ..put('armchair', 'reArmchair', 21, 9, 3, way: 'oxblood')
    ..put('floor_lamp', 'reFloorLamp', 22, 11, 0, way: 'redShade')
    ..put('plant_1', 'rePlant', 13, 12, 0, way: 'whitePot')
    ..put('clock', 'hmWallClock', 14, 13, 2);
  return s.d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, -2.5, 2.4, facing: 180),
      RoomMark(MarkKind.start, -0.75, -2.75, facing: 270),
      RoomMark(MarkKind.exit, -2.5, 3.15, to: 'Second town'),
      RoomMark(
        MarkKind.exit,
        0.25,
        -2.75,
        facing: 90,
        to: "The plum house's bedroom",
      ),
      // (One sewing with their back to the door, one at the table.)
      RoomMark(MarkKind.npc, 3.25, -0.75, facing: 180),
      RoomMark(MarkKind.npc, -1.25, -0.25, facing: 270),
    ],
  );
}

/// Upstairs there, in the cone, with a window each way.
RoomDesign plumBedroom() {
  const curtains = InsideWindow(WindowLook.curtains, cloth: 0xFFB08A6A);
  return _cottageBedroom(
    name: "The plum house's bedroom",
    down: 'The plum house',
    floor: 'walnut',
    walls: 'mint',
    windows: [
      _window('window_back', RoomWall.back, 2, curtains),
      _window('window_left', RoomWall.left, 6, curtains),
      _window('window_right', RoomWall.right, 5, curtains),
      _window('window_front', RoomWall.front, 2, curtains),
    ],
    ways: const {
      'bed': 'oxblood',
      'bed_lamp': 'brown',
      'wardrobe': 'darkOak',
      'dresser': 'cherryBrass',
      'radio': 'redLacquer',
    },
  );
}

/// The colour of the rival's curtains, the same from outside
/// (blocks.dart).
const _rivalCloth = 0xFF5A4A58;

const _rivalLooks = [
  InsideWindow(WindowLook.glow, boards: true),
  InsideWindow(WindowLook.curtains, cloth: _rivalCloth, boards: true),
  InsideWindow(WindowLook.dirty),
  InsideWindow(WindowLook.curtains, cloth: _rivalCloth),
  InsideWindow(WindowLook.curtains, cloth: _rivalCloth),
  InsideWindow(WindowLook.dirty),
  InsideWindow(WindowLook.dirty),
  InsideWindow(WindowLook.curtains, cloth: _rivalCloth),
];

/// Your rival's house, next door: yours the other way round, in paler
/// wood, the front windows boarded over. The rival's sister sits at the
/// table; her sewing machine is by the door.
RoomDesign rivalHouse() {
  final s =
      _familyDownstairs(
          name: "Your rival's house",
          mirror: true,
          floor: 'skaterOak',
          walls: 'phPaperLilac',
          door: 'slatted',
          windows: 'arch',
          looks: _rivalLooks,
          ways: const {
            'table': 'pine',
            'table_chair_1': 'pine',
            'table_chair_2': 'pine',
            'table_chair_3': 'pine',
            'table_chair_4': 'pine',
            'kitchen': 'blue',
            'stove': 'charcoal',
            'fridge': 'powderBlue',
            'cabinet': 'midnight',
            'tv': 'paleOak',
            'living_rug': 'mallTeal',
            'sofa': 'slate',
            'floor_lamp': 'redShade',
            'plant': 'dying',
          },
        )
        ..put('sewing_machine', 'reSewing', 18, 14, 2, way: 'paleMachine')
        ..put('sewing_chair', 'reChair', 18, 13, 0, way: 'pine')
        ..put('clock', 'hmWallClock', 12, 0, 0);
  return s.d.copyWith(
    marks: _sided(true, [
      ..._familyWays("Your rival's bedroom"),
      // (The rival's sister, sitting at the table, facing the door.)
      const RoomMark(MarkKind.npc, 1.75, -1),
    ]),
  );
}

/// Your rival's bedroom, upstairs there: yours the other way round, and an
/// empty cage by the bed.
RoomDesign rivalBedroom() {
  final s = _familyBedroom(
    name: "Your rival's bedroom",
    mirror: true,
    floor: 'skaterOak',
    walls: 'phPaperLilac',
    windows: 'arch',
    looks: const [
      InsideWindow(WindowLook.dirty),
      InsideWindow(WindowLook.curtains, cloth: _rivalCloth),
      InsideWindow(WindowLook.curtains, cloth: _rivalCloth),
      InsideWindow(WindowLook.dirty),
      InsideWindow(WindowLook.curtains, cloth: _rivalCloth),
      InsideWindow(WindowLook.dirty),
      InsideWindow(WindowLook.dirty),
      InsideWindow(WindowLook.curtains, cloth: _rivalCloth),
    ],
    poster: 'skPoster_bolt',
    ways: const {
      'bed': 'oxblood',
      'bed_lamp': 'blackRed',
      'desk_chair': 'pine',
      'wardrobe': 'pine',
      'dresser': 'pineWhite',
      'rug': 'mallTeal',
      'tv': 'cherryCola',
      'console': 'grapeSoda',
    },
  )..put('empty_cage', 'reCage', 5, 0, 0, way: 'black');
  return s.d.copyWith(marks: _sided(true, _bedroomWays("Your rival's house")));
}

/// The gamer's house: one narrow room in the steel boxes, dark but for
/// the television, with a rat in a cage beside whoever is playing and
/// rubbish nobody has taken out.
RoomDesign gamerHouse() {
  const blinds = InsideWindow(WindowLook.blinds, cloth: 0xFF6A6470);
  const dirty = InsideWindow(WindowLook.dirty);
  final s = _Set(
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

/// A cottage's bedroom, up under the roof (with [windows] only where the
/// roof outside has them), and the stairs down to the room called [down].
RoomDesign _cottageBedroom({
  required String name,
  required String down,
  required String floor,
  required String walls,
  required Map<String, String> ways,
  List<RoomOpening> windows = const [],
}) {
  final s = _Set(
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
      openings: windows,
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
            RoomStair(id: 'stairs_down', side: RoomWall.left, at: 8, width: 3),
          ],
        ),
      ],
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
  );
  s
    // The table, laid for four.
    ..put('table', 'reTable', 8, 5, 0, way: 'dark')
    ..put('table_chair_1', 'reChair', 9, 4, 0, way: 'darkOak')
    ..put('table_chair_2', 'reChair', 11, 5, 3, way: 'darkOak')
    ..put('table_chair_3', 'reChair', 8, 7, 2, way: 'darkOak')
    ..put('table_chair_4', 'reChair', 10, 7, 2, way: 'darkOak')
    ..put('bowl_1', 'fdDonburi', 9, 5, 0, way: 'rust')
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
      RoomMark(MarkKind.npc, -0.25, -1),
    ],
  );
}

/// Every inside, by its file's name (assets/exports/<name>.glb).
final insides = <String, RoomDesign Function()>{
  'home_bedroom': homeBedroom,
  'home_downstairs': homeDownstairs,
  'lab_inside': labInside,
  'rival_house': rivalHouse,
  'rival_bedroom': rivalBedroom,
  'gamer_house': gamerHouse,
  'couple_house': coupleHouse,
  'couple_bedroom': coupleBedroom,
  'neighbour_house': neighbourHouse,
  'heal_inside': healInside,
  'store_inside': cornerStore,
  'ochre_house': ochreHouse,
  'plum_house': plumHouse,
  'plum_bedroom': plumBedroom,
};
