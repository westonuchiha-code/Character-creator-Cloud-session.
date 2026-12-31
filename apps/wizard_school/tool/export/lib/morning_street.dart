/// The first stretch of Level 1, "Late for Class": from her front door,
/// over the yard, along a street with traffic and through an alley to the
/// next street. One block with a street on each side of it, so the cars
/// can go round and round. All of it is the Room Creator's.
library;

import 'package:room_kit/room_kit.dart';

/// Metres; everything here is laid out in metres from the back left corner
/// of the first block. What lies behind its far houses ([streetNorth]
/// metres of it: the backyards, the busy street, the school's gate) has
/// its z below nought; the school's ground beyond the gate ([streetWest]
/// metres more) has its x below nought.
const streetWide = 100.0, streetDeep = 76.0;
const streetNorth = 50.0, streetWest = 28.0;
const _wide = streetWide + streetWest, _deep = streetDeep + streetNorth;

int _c(double metres) => (metres * 2).round();
int _cx(double x) => _c(x + streetWest);
int _cz(double z) => _c(z + streetNorth);

/// A point of the layout in the exported place (its middle is 0, 0).
(double, double) placed(double x, double z) =>
    (x + streetWest - _wide / 2, z + streetNorth - _deep / 2);

/// The two ways out of the backyards to the busy street, how wide; the
/// middle of that street, and the school's gate at its end.
const wayOut1 = 62.0, wayOut2 = 34.0, wayOutWide = 3.5;
const busyStreet = -31.0, schoolGate = 16.0;

/// Windows that differ on a house's back too: wide ones, round ones.
const _rooms = UpperFloors.classrooms, _round = UpperFloors.portholes;

/// The houses the pavement comes right up to.
const _paved = {
  'a1', 'a2', 'a3', 'a4', 'a5', 'a6', //
  'n1', 'n2', 'n3', 'n4', 'n5', 'n6',
};

/// The two alleys' west walls, and how wide they are.
const dogAlley = 40.0, catAlley = 58.0, alleyOut = 64.0, alleyWide = 3.5;

/// A wall's colour kept well back, so that she and the coins stand out
/// before it: two fifths of the way to a warm white. (Doors, awnings, trim and roofs
/// keep theirs whole.) The one near black is a dusty lilac.
int _soft(int wall) {
  if (wall == 0xFF3A3450) return 0xFFBDB2CC;
  int mix(int shift, int to) =>
      ((wall >> shift & 255) * 0.6 + to * 0.4).round();
  return 0xFF000000 | mix(16, 0xF6) << 16 | mix(8, 0xF0) << 8 | mix(0, 0xE4);
}

RoomDesign morningStreet() {
  AreaBuilding house(
    String id,
    BuildingType type,
    double x,
    double z,
    double wide,
    double deep,
    BuildingFacing facing, {
    String colour = 'plain',
    int? floors,
    BuildingRoof? roof,
    WallFinish? wall,
    UpperFloors? upper,
    bool ac = false,
  }) {
    final b = type.make(id, _cx(x), _cz(z));
    final c = buildingColourways.firstWhere((c) => c.id == colour);
    return c
        .on(
          b.copyWith(
            width: _c(wide),
            depth: _c(deep),
            facing: facing,
            floors: floors ?? b.floors,
            roof: roof ?? b.roof,
            wall: wall ?? b.wall,
            upper: upper ?? b.upper,
            acUnits: ac,
            // (Along a street the pavement comes up to them.)
            paving: _paved.contains(id) ? 1.5 : 0,
            pavingFront: _paved.contains(id),
          ),
        )
        .copyWith(wallColour: () => _soft(c.wall));
  }

  const south = BuildingFacing.front, north = BuildingFacing.back;
  final buildings = [
    // Her side of the street: houses behind their front yards.
    house(
      'west_house',
      BuildingType.house,
      9,
      65.5,
      10,
      8,
      north,
      colour: 'sky',
    ),
    house(
      'home',
      BuildingType.house,
      22,
      65.5,
      10,
      8,
      north,
      colour: 'bubblegum',
    ),
    house(
      'carport',
      BuildingType.garage,
      34.5,
      64,
      7,
      7,
      north,
      colour: 'mint',
    ),
    house(
      'neighbour',
      BuildingType.house,
      42.5,
      65.5,
      9,
      8,
      north,
      colour: 'mint',
    ),
    house(
      'row',
      BuildingType.terrace,
      54,
      65,
      21,
      8,
      north,
      colour: 'tangerine',
    ),
    house(
      'corner_flats',
      BuildingType.flats,
      77,
      63.5,
      12,
      9,
      north,
      colour: 'plain',
      ac: true,
    ),
    // Across the street, an alley between them twice.
    house('a1', BuildingType.shop, 19.5, 39, 10, 9.5, south, colour: 'lemon'),
    house(
      'a2',
      BuildingType.cityBlock,
      29.5,
      39,
      10.5,
      9.5,
      south,
      colour: 'plain',
      floors: 3,
      ac: true,
    ),
    house('a3', BuildingType.shop, 43.5, 39, 7, 9.5, south, colour: 'sky'),
    house(
      'a4',
      BuildingType.mainStreet,
      50.5,
      39,
      7.5,
      9.5,
      south,
      colour: 'tangerine',
      floors: 3,
    ),
    house(
      'a5',
      BuildingType.nightBlock,
      61.5,
      39,
      8,
      9.5,
      south,
      colour: 'neon',
      floors: 4,
      ac: true,
    ),
    house(
      'a6',
      BuildingType.mainStreet,
      69.5,
      39,
      11,
      9.5,
      south,
      colour: 'mint',
      floors: 2,
    ),
    // Their backs, and the next street's houses.
    house(
      'b1',
      BuildingType.flats,
      19.5,
      19.5,
      10,
      9.5,
      north,
      colour: 'sky',
      floors: 3,
    ),
    house(
      'b2',
      BuildingType.shop,
      29.5,
      19.5,
      10.5,
      9.5,
      north,
      colour: 'tangerine',
    ),
    house(
      'b3',
      BuildingType.mainStreet,
      43.5,
      19.5,
      10,
      9.5,
      north,
      colour: 'lemon',
      floors: 3,
    ),
    house(
      'b4',
      BuildingType.flats,
      53.5,
      19.5,
      10.5,
      9.5,
      north,
      colour: 'bubblegum',
      floors: 3,
      ac: true,
    ),
    house(
      'b5',
      BuildingType.shop,
      67.5,
      19.5,
      13,
      9.5,
      north,
      colour: 'mint',
      floors: 2,
    ),
    // Low sheds in the yards behind: a cat's way along.
    house(
      'shed1',
      BuildingType.shack,
      52.5,
      31.5,
      5.5,
      5,
      BuildingFacing.right,
      colour: 'lemon',
    ),
    house(
      'shed2',
      BuildingType.garage,
      69,
      31,
      7,
      6,
      BuildingFacing.left,
      colour: 'sky',
    ),
    // The far side of the next street.
    house(
      'n1',
      BuildingType.mainStreet,
      10,
      0.5,
      12,
      8,
      south,
      colour: 'bubblegum',
      floors: 3,
    ),
    house(
      'n2',
      BuildingType.cityBlock,
      23,
      0.5,
      13,
      8,
      south,
      colour: 'plain',
      floors: 4,
    ),
    house(
      'n3',
      BuildingType.shop,
      37,
      0.5,
      11,
      8,
      south,
      colour: 'mint',
      upper: _round,
    ),
    house(
      'n4',
      BuildingType.nightBlock,
      49,
      0.5,
      8,
      8,
      south,
      colour: 'lemon',
      floors: 4,
    ),
    house(
      'n5',
      BuildingType.mainStreet,
      58,
      0.5,
      13,
      8,
      south,
      colour: 'sky',
      floors: 3,
      upper: _rooms,
    ),
    house(
      'n6',
      BuildingType.flats,
      72,
      0.5,
      15,
      8,
      south,
      colour: 'tangerine',
      floors: 4,
    ),
  ];
  // Behind them the backyards, between these houses' backs and those of
  // the next row, which faces the busy street.
  for (final (id, type, x, wide, colour, floors, upper) in const [
    ('m1', BuildingType.house, 20.0, 14.0, 'lemon', 2, null),
    ('m2', BuildingType.terrace, 37.5, 12.0, 'mint', 2, null),
    ('m3', BuildingType.mainStreet, 49.5, 12.5, 'plain', 3, _rooms),
    ('m4', BuildingType.shop, 65.5, 12.5, 'bubblegum', 2, _round),
    ('m5', BuildingType.flats, 78.0, 13.5, 'sky', 3, null),
  ]) {
    buildings.add(
      house(
        id,
        type,
        x,
        -24,
        wide,
        9,
        north,
        colour: colour,
        floors: floors,
        upper: upper,
      ),
    );
  }
  // The yards' two ends.
  buildings
    ..add(
      house(
        'yardsWest',
        BuildingType.terrace,
        12,
        -15,
        8,
        15,
        BuildingFacing.left,
        colour: 'tangerine',
      ),
    )
    ..add(
      house(
        'yardsEast',
        BuildingType.flats,
        92,
        -24,
        7.5,
        30,
        BuildingFacing.left,
        colour: 'plain',
        floors: 3,
      ),
    );
  // The school beyond the gate, as the Room Creator makes it, its front
  // doors open and in line with the gate.
  buildings.add(
    BuildingType.school
        .make('school', _cx(-21), _cz(busyStreet - 17))
        .copyWith(facing: BuildingFacing.right, shutter: ShutterState.open),
  );
  // The far side of the busy street.
  for (final (id, type, x, wide, colour, floors) in const [
    ('f1', BuildingType.cityBlock, 31.5, 13.0, 'tangerine', 4),
    ('f2', BuildingType.shop, 45.0, 11.0, 'sky', 2),
    ('f3', BuildingType.nightBlock, 56.5, 8.0, 'neon', 4),
    ('f4', BuildingType.mainStreet, 65.0, 13.0, 'lemon', 3),
    ('f5', BuildingType.flats, 78.5, 13.0, 'mint', 4),
    ('f6', BuildingType.shop, 92.0, 7.5, 'plain', 2),
  ]) {
    buildings.add(
      house(id, type, x, -45.5, wide, 8, south, colour: colour, floors: floors),
    );
  }
  // The two ends: rows facing in.
  for (final (i, z, w, colour) in const [
    (0, 11.0, 12.0, 'mint'),
    (1, 24.0, 14.0, 'plain'),
    (2, 39.0, 12.0, 'lemon'),
    (3, 52.0, 11.0, 'bubblegum'),
  ]) {
    buildings
      ..add(
        house(
          'w$i',
          i.isEven ? BuildingType.house : BuildingType.flats,
          0.5,
          z,
          w,
          7.5,
          BuildingFacing.right,
          colour: colour,
          floors: i.isEven ? 2 : 3,
        ),
      )
      ..add(
        house(
          'e$i',
          i.isEven ? BuildingType.flats : BuildingType.mainStreet,
          92,
          z,
          w,
          7.5,
          BuildingFacing.left,
          colour: colour,
          floors: 3,
        ),
      );
  }
  const road = RoomStreet(id: '', points: [], speed: RoadSpeed.residential);
  (int, int) at(double x, double z) => (_cx(x), _cz(z));
  var d = RoomDesign(
    name: 'Morning street',
    width: _c(_wide),
    depth: _c(_deep),
    floor: 'grass',
    outdoor: true,
    wires: true,
    backdrop: AreaBackdrop.skyline,
    sky: 0xFF8CC8F0,
  );
  d = d.copyWith(
    streets: [
      road.copyWith(id: 'home', points: [at(14, 54), at(86, 54)]),
      road.copyWith(id: 'next', points: [at(14, 14), at(86, 14)]),
      road.copyWith(id: 'west', points: [at(14, 14), at(14, 54)]),
      road.copyWith(id: 'east', points: [at(86, 14), at(86, 54)]),
      road.copyWith(id: 'busy', points: [at(24, -31), at(100, -31)]),
      road.copyWith(id: 'side', points: [at(24, -50), at(24, -31)]),
    ],
    buildings: buildings,
    areas: [
      // The alleys and the yard behind, paved.
      for (final (id, x, z, w, dp) in const [
        ('dogs', dogAlley, 29.0, alleyWide, 19.75),
        ('dogsOut', dogAlley, 19.5, alleyWide, 9.5),
        ('cat', catAlley, 39.0, alleyWide, 9.75),
        ('back', 43.5, 29.0, 37.0, 10.0),
        ('backWest', 19.5, 29.0, 20.5, 10.0),
        ('catOut', alleyOut, 19.5, alleyWide, 9.5),
        ('yardsIn', 87.0, 0.0, 5.0, 8.5),
        ('yardsOut1', wayOut1, -25.5, wayOutWide, 10.5),
        ('yardsOut2', wayOut2, -25.5, wayOutWide, 10.5),
        ('schoolPath', -8.0, -33.0, 26.5, 4.0),
        // Behind each house of the backyards a patio; the first joins the
        // way in, and one each the two ways out.
        ('patioM5', 80.0, -15.0, 11.5, 2.5),
        ('patioM4', 62.0, -15.0, 16.0, 2.5),
        ('patioM3', 49.5, -15.0, 6.5, 2.5),
        ('patioM2', 34.0, -15.0, 10.0, 2.5),
        ('patioN6', 72.0, -2.0, 20.0, 2.5),
        ('patioN5', 58.0, -2.0, 10.0, 2.5),
        ('patioN4', 45.0, -2.0, 11.0, 2.5),
        ('patioN3', 37.0, -2.0, 7.0, 2.5),
      ])
        GroundArea(
          id: id,
          x: _cx(x),
          z: _cz(z),
          width: _c(w),
          depth: _c(dp),
          ground: 'phConcrete',
        ),
      // The busy street's pavements, on up to the houses. (As the houses'
      // own paving their slabs come out wavy there: the street bends.)
      for (final (id, x, z, w) in const [
        ('paveF', 31.5, -37.5, 68.0),
        ('paveM1', 37.5, -26.5, 24.5),
        ('paveM2', 65.5, -26.5, 26.0),
      ])
        GroundArea(
          id: id,
          x: _cx(x),
          z: _cz(z),
          width: _c(w),
          depth: _c(2.5),
          ground: 'phPavement',
        ),
      // Her path to the gate, and the drive the neighbour's car comes out of.
      GroundArea(
        id: 'path',
        x: _cx(26),
        z: _cz(59.5),
        width: _c(2),
        depth: _c(6),
        ground: 'phPavement',
      ),
      GroundArea(
        id: 'drive',
        x: _cx(36),
        z: _cz(59.5),
        width: _c(4),
        depth: _c(4.5),
        ground: 'phConcrete',
      ),
    ],
    fenceRuns: [
      for (final (id, colour, points) in [
        // Her front yard, open at the path.
        ('homeLeft', null, [at(25.5, 60.2), at(21, 60.2), at(21, 72)]),
        ('homeRight', null, [at(28.5, 60.2), at(33.2, 60.2), at(33.2, 72)]),
        ('westYard', 'sky', [at(20, 60.2), at(10, 60.2), at(10, 65)]),
        ('nextYard', 'sky', [at(42.5, 63), at(42.5, 60.2), at(46, 60.2)]),
        ('nextYard2', 'sky', [at(48.5, 60.2), at(52.5, 60.2), at(52.5, 72)]),
      ])
        RoomFence(id: id, colourway: colour, points: points),
      // Behind the shops, either side of the way through.
      for (final (id, points) in [
        ('backs1', [at(44, 38), at(52, 38)]),
        ('backs2', [at(44, 38), at(44, 30.2)]),
        ('backs3', [at(39.5, 38.5), at(39.5, 29.5)]),
      ])
        RoomFence(id: id, kind: FenceKind.chain, points: points),
      // The backyards, a row for each row of houses with a fence between:
      // every fence whole, wall to wall, and she can hop any of them.
      for (final (id, kind, colour, points) in [
        ('yard1', FenceKind.picket, null, [at(80, -15), at(80, 0)]),
        ('yard2', FenceKind.farm, null, [at(68, -15), at(68, 0)]),
        ('yard3', FenceKind.picket, 'sky', [at(56, -15), at(56, 0)]),
        ('yard4', FenceKind.farm, null, [at(44, -15), at(44, 0)]),
        ('between1', FenceKind.farm, null, [at(68, -7.5), at(80, -7.5)]),
        ('between2', FenceKind.picket, null, [at(56, -7.5), at(68, -7.5)]),
        ('between3', FenceKind.farm, null, [at(44, -7.5), at(56, -7.5)]),
        // The school's, either side of its gate and round its ground (the
        // school stands 34 m wide and 13 m deep, 24 m in from the gate).
        (
          'school1',
          FenceKind.metal,
          null,
          [at(16, -33), at(16, -49.5), at(-27.5, -49.5)],
        ),
        ('school2', FenceKind.metal, null, [at(16, -30), at(16, -15)]),
        (
          'school3',
          FenceKind.metal,
          null,
          [at(12, -12), at(-27.5, -12), at(-27.5, -49.5)],
        ),
      ])
        RoomFence(
          id: id,
          kind: kind,
          colourway: colour,
          gate: false,
          points: points,
        ),
    ],
    // (A mark is placed from the middle of the place.)
    marks: [
      RoomMark(
        MarkKind.start,
        placed(27, 61.6).$1,
        placed(27, 61.6).$2,
        facing: 180,
      ),
    ],
  );
  d = repairRoom(d);
  for (final (street, type, gap, sides) in const [
    ('home', 'sfUtilityPole', 18.0, LineSides.left),
    ('home', 'sfLampPost', 18.0, LineSides.right),
    ('next', 'sfUtilityPole', 20.0, LineSides.left),
    ('next', 'sfLampPost', 16.0, LineSides.right),
    ('west', 'sfLampPost', 14.0, LineSides.both),
    ('east', 'sfLampPost', 14.0, LineSides.both),
    ('busy', 'sfUtilityPole', 20.0, LineSides.left),
    ('busy', 'sfLampPost', 16.0, LineSides.right),
  ]) {
    d = lineStreet(d, street, type, gap: gap, sides: sides).$1;
  }
  // (None at the mouth of the second alley: someone falls down there.)
  d = d.copyWith(
    objects: [
      for (final o in d.objects)
        if (o.type != 'sfLampPost' ||
            o.x < _cx(62) ||
            o.x > _cx(70) ||
            o.z < _cz(15) ||
            o.z > _cz(19))
          o,
    ],
  );
  for (final (type, x, z, turn) in _things) {
    final (next, why) = placeObject(d, type, _cx(x), _cz(z), turn);
    if (next == null) {
      // ignore: avoid_print
      print('NO ROOM $type at $x, $z: $why');
      continue;
    }
    d = next;
  }
  // (The school is open.)
  d = d.copyWith(
    objects: [
      for (final o in d.objects)
        o.type == 'fcMetalGate' ? o.copyWith(value: () => 'open') : o,
    ],
  );
  return repairRoom(withTimeOfDay(d, DayTime.day));
}

/// The Room Creator's things that are carried here, lying in a room of
/// their own: a monitor, and the toast on its plate (till there is a slice
/// by itself).
RoomDesign streetThings() {
  var d = repairRoom(const RoomDesign(name: 'Things', width: 8, depth: 8));
  for (final (type, x) in const [('sgMonitor', 2), ('fdToast', 5)]) {
    final (next, why) = placeObject(d, type, x, 3, 0);
    if (next == null) throw StateError('$type: $why');
    d = next;
  }
  return d;
}

/// What stands about: its kind, where (metres), its quarter turn (0 faces
/// the front, toward her side), its colours.
const _things = <(String, double, double, int)>[
  // The front yards.
  ('ntTreeRound', 22, 62, 0),
  ('ntBushRound', 30, 63.5, 0),
  ('ntBushWide', 22.5, 64, 0),
  ('ntTreeSpread', 12, 62, 0),
  ('ntBushRound', 16, 63.5, 0),
  ('ntTreeRound', 50, 62, 0),
  ('ntBushWide', 44, 64, 0),
  ('ntTreeTall', 56, 61, 0),
  ('ntTreeRound', 65, 61, 0),
  ('ntBushRound', 70, 62.5, 0),
  ('ntTreeTall', 74, 61, 0),
  ('sfPostBox', 29, 58.5, 2),
  ('sfBinSquare', 41, 60, 2),
  ('sfHydrant', 53, 58.5, 2),
  ('sfBusStop', 62, 57.7, 2),
  // Before the shops.
  ('grVending', 48.5, 47.6, 0),
  ('grVending', 49.5, 47.6, 0),
  ('sfBench', 73, 48.6, 0),
  ('sfBinSlat', 75.5, 48.7, 0),
  ('sfMeter', 46, 50, 2),
  ('sfMeter', 54, 50, 2),
  // The dogs' alley.
  ('sfBinBags', 40.1, 41, 1),
  ('sfBinSquare', 42.4, 38, 3),
  ('sfBinBags', 42.4, 36.5, 3),
  // The cat's.
  ('sfBinSquare', 58.1, 44, 1),
  ('sfBinBags', 58.1, 42.5, 1),
  ('sfBinBags', 60.4, 39.5, 3),
  ('sfBinSquare', 63, 37.8, 0),
  ('sfBinBags', 66.4, 24, 3),
  ('sfBinSquare', 64.1, 21, 1),
  // The yard behind.
  ('ntTreeTall', 48, 33, 0),
  ('ntTreeRound', 34, 33, 0),
  ('ntTreeSpread', 24, 32, 0),
  // The next street.
  ('sfBench', 70, 18.3, 2),
  ('sfPostBox', 74, 18.6, 2),
  ('grVending', 60, 9, 0),
  ('sfBusStop', 40, 9, 0),
  ('sfHydrant', 66, 10, 0),
  ('sfBinSlat', 78, 18.6, 2),
  // The school's gate, across the end of the busy street.
  ('fcMetalGate', 16, -33, 1),
];
