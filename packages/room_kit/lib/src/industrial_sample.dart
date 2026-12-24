/// The works: a ready-made industrial district (100 × 100 m, master list
/// step 10j8), a racetrack first: two yard roads shut in the whole way
/// by warehouse and factory walls, yard walls and fences, pipes and a
/// crane over them, a harbour and a city behind.
///
/// The works road runs back to front and the dock road left to right,
/// their four ends open on the area's edges. Sheds and factory blocks
/// stand shoulder to shoulder along both (brick, cast concrete, metal
/// sheet and siding, each its own colours; plant rooms, tanks and roof
/// clutter on the flat roofs, blank sign boards, fire escapes), yard
/// walls and chain-link between them, lamps, ducts and switchgear
/// against their walls; pipe bridges span the roads and the gantry crane
/// stands over the works road; floodlight masts along the kerbs (lit
/// from dusk, their pools on the road, the buildings' windows with
/// them), poles with their wires from one to the next, chimneys and
/// tanks behind the walls. Ways through:
///   the alley      from the works road between two sheds into the tank
///                  yard and out to the dock road (the back left corner
///                  cut)
///   the stacks     from the works road between the gatehouse and the
///                  store into the container yard, between the stacks
///                  and out to the dock road
///                  (the back right corner cut), a steel ramp on the way
///   the long shed  its walls break all round: straight through it from
///                  the dock road to the works road for a car that can
///                  take the hit
///   the dock       a car goes up the loading dock's ramp and off its end
/// The ground is wet after rain (its puddles and dry look are both in
/// the export: the game picks).
library;

import 'dart:math' as math;

import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart';
import 'road_furniture.dart';
import 'rules.dart';

/// The works (see the library comment).
final RoomDesign industrialSample = _works();

/// Why things were not placed (for the sheet tool).
final _missed = <String, String>{};

/// What [industrialSample] could not place, by type.
Map<String, String> get industrialSampleMissed => _missed;

/// A building over ([x0], [z0])..([x1], [z1]) (metres from the back left
/// corner), its front [facing].
AreaBuilding _shed(
  String id,
  double x0,
  double z0,
  double x1,
  double z1,
  BuildingFacing facing, {
  required int wall,
  required int trim,
  required int accent,
  required int roof,
  int floors = 2,
  double storey = 4,
  GroundFloor ground = GroundFloor.bays,
  UpperFloors upper = UpperFloors.bands,
  BuildingRoof top = BuildingRoof.pitched,
  WallFinish finish = WallFinish.metal,
  BreakWalls breaks = BreakWalls.none,
  ShutterState shutter = ShutterState.none,
  bool sign = false,
  bool clutter = false,
  bool ac = false,
  bool fireEscape = false,
  bool awning = false,
  bool crown = false,
  List<BuildingWing> wings = const [],
}) {
  final side = facing == BuildingFacing.left || facing == BuildingFacing.right;
  final w = ((x1 - x0) / RoomDesign.cell).round();
  final dp = ((z1 - z0) / RoomDesign.cell).round();
  return AreaBuilding(
    id: id,
    x: (x0 / RoomDesign.cell).round(),
    z: (z0 / RoomDesign.cell).round(),
    width: side ? dp : w,
    depth: side ? w : dp,
    facing: facing,
    floors: floors,
    storey: storey,
    ground: ground,
    upper: upper,
    roof: top,
    wall: finish,
    wallColour: wall,
    trim: trim,
    accent: accent,
    roofColour: roof,
    roofFinish: top == BuildingRoof.flat
        ? RoofFinish.concrete
        : RoofFinish.metal,
    shutter: shutter,
    sign: sign,
    clutter: clutter,
    acUnits: ac,
    fireEscape: fireEscape,
    awning: awning,
    crown: crown,
    breakWalls: breaks,
    paving: 2,
    wings: wings,
  );
}

/// A plant room on a flat roof ([along] cells right of its middle,
/// [back] back from it): a low concrete box, louvred.
BuildingWing _plantRoom(int along, int back, int colour, int trim) =>
    BuildingWing(
      side: WingSide.top,
      along: along,
      back: back,
      part: AreaBuilding(
        id: '',
        x: 0,
        z: 0,
        width: 10,
        depth: 8,
        floors: 1,
        storey: 2.8,
        ground: GroundFloor.plain,
        upper: UpperFloors.plain,
        roof: BuildingRoof.flat,
        wall: WallFinish.cast,
        wallColour: colour,
        trim: trim,
        accent: trim,
        roofColour: 0xFF6A6E72,
        sign: false,
        clutter: true,
      ),
    );

/// A round tank on a flat roof.
BuildingWing _roofTank(int along, int back, int colour, int trim) =>
    BuildingWing(
      side: WingSide.top,
      along: along,
      back: back,
      part: AreaBuilding(
        id: '',
        x: 0,
        z: 0,
        width: 7,
        depth: 7,
        form: BuildingForm.tower,
        floors: 1,
        storey: 3.4,
        ground: GroundFloor.plain,
        upper: UpperFloors.plain,
        roof: BuildingRoof.flat,
        wall: WallFinish.metal,
        wallColour: colour,
        trim: trim,
        accent: trim,
        roofColour: 0xFF6A6E72,
        sign: false,
      ),
    );

RoomDesign _works() {
  var d = const RoomDesign(
    name: 'The works',
    width: 200,
    depth: 200,
    floor: 'phConcrete',
    outdoor: true,
    sky: 0xFF8CBCE4,
    skyFade: SkyFade(0xFFD8DEE0),
    backdrop: AreaBackdrop.harbour,
    wet: 1,
    wires: true,
  );
  final streets = [
    const RoomStreet(
      id: 'works',
      points: [(100, 0), (100, 199)],
      walk: 1.5,
      style: StreetStyle.plain,
      edges: true,
    ).withLanes(forward: 1, backward: 1, lane: 3.5),
    const RoomStreet(
      id: 'dock',
      points: [(0, 128), (199, 128)],
      walk: 1.5,
      style: StreetStyle.plain,
      edges: true,
    ).withLanes(forward: 1, backward: 1, lane: 3.5),
  ];
  // ---- The ground: worn asphalt and gravel patches on the yards'
  // concrete, weeds along the edges.
  var t = RoomTerrain.flat(d);
  final rnd = math.Random(41);
  void paint(double x, double z, double r, int k, String ground) {
    t =
        t.brush(TerrainTool.paint, x, z, r, k, ground: ground, base: d.floor) ??
        t;
  }

  for (var i = 0; i < 30; i++) {
    paint(
      rnd.nextDouble() * 100,
      rnd.nextDouble() * 100,
      3 + rnd.nextDouble() * 5,
      3 + rnd.nextInt(4),
      i.isEven ? 'phAsphalt' : 'phGravel',
    );
  }
  for (var i = 0; i < 26; i++) {
    final along = rnd.nextDouble() * 100, off = rnd.nextDouble() * 2.5;
    final (x, z) = switch (i % 4) {
      0 => (along, off),
      1 => (along, 100 - off),
      2 => (off, along),
      _ => (100 - off, along),
    };
    paint(x, z, 2.5, 5, 'phGrass');
  }

  const left = BuildingFacing.left, right = BuildingFacing.right;
  const front = BuildingFacing.front, back = BuildingFacing.back;
  const cream = 0xFFEDE6D2, slate = 0xFF3A4654;
  d = repairRoom(
    d.copyWith(
      terrain: () => t,
      streets: streets,
      paths: const [
        // (The alley: in between two sheds, through the tank yard, out
        // between two more.)
        RoomPath(
          id: 'alley',
          points: [(88, 85), (42, 85), (42, 116)],
          ground: 'phAsphalt',
          width: 7,
          shortcut: true,
        ),
        // (The stacks: through the container yard.)
        RoomPath(
          id: 'stacks',
          points: [(112, 66), (150, 70), (167, 116)],
          ground: 'phAsphalt',
          width: 8,
          shortcut: true,
        ),
      ],
      buildings: [
        // Back left: along the works road, then round onto the dock road.
        _shed(
          'teal',
          27,
          2,
          43,
          22,
          right,
          wall: 0xFF4E8C8A,
          trim: cream,
          accent: 0xFFE0A93A,
          roof: 0xFF4A5560,
          floors: 3,
          sign: true,
          ac: true,
        ),
        _shed(
          'brickworks',
          27,
          25,
          43,
          40,
          right,
          wall: 0xFFA85440,
          trim: 0xFFE8DCC4,
          accent: 0xFF3E8C8A,
          roof: 0xFF6E6A66,
          floors: 3,
          storey: 3.6,
          top: BuildingRoof.flat,
          finish: WallFinish.brick,
          ground: GroundFloor.garage,
          upper: UpperFloors.windows,
          shutter: ShutterState.closed,
          clutter: true,
          fireEscape: true,
          crown: true,
          ac: true,
          wings: [_plantRoom(-8, 3, 0xFFC9C2B4, 0xFF3E8C8A)],
        ),
        _shed(
          'ochre',
          23,
          45,
          43,
          57,
          front,
          wall: 0xFFD2A654,
          trim: slate,
          accent: 0xFF8F3A2E,
          roof: 0xFF6E6A66,
          floors: 3,
          top: BuildingRoof.flat,
          finish: WallFinish.cast,
          ground: GroundFloor.garage,
          shutter: ShutterState.open,
          clutter: true,
          sign: true,
          wings: [_roofTank(10, 2, 0xFF8FAE8A, slate)],
        ),
        _shed(
          'slate',
          2,
          43,
          19,
          57,
          front,
          wall: 0xFF6C86A8,
          trim: cream,
          accent: 0xFFF0B840,
          roof: 0xFF4E5A52,
          floors: 2,
          storey: 4.5,
          sign: true,
        ),
        // Back right: a shed, the yard's gatehouse and store either side
        // of its way in, the dock road's row.
        _shed(
          'plum',
          57,
          2,
          75,
          20,
          left,
          wall: 0xFF7E5E7E,
          trim: 0xFFE8DCC4,
          accent: 0xFF9ED0B8,
          roof: 0xFF4A4E5A,
          floors: 3,
          ac: true,
          sign: true,
        ),
        _shed(
          'gatehouse',
          57,
          21,
          65,
          29.5,
          left,
          wall: 0xFFE6D9A8,
          trim: 0xFF5A6E7A,
          accent: 0xFFC8503C,
          roof: 0xFF6E6A66,
          floors: 2,
          storey: 3.2,
          top: BuildingRoof.flat,
          finish: WallFinish.stucco,
          ground: GroundFloor.lobby,
          upper: UpperFloors.windows,
          clutter: true,
          awning: true,
          sign: true,
          crown: true,
        ),
        _shed(
          'store',
          57,
          37.5,
          65,
          46.5,
          left,
          wall: 0xFF8FAE8A,
          trim: 0xFF3C4A4E,
          accent: 0xFFE8694E,
          roof: 0xFF5A4E4A,
          floors: 1,
          storey: 5,
          top: BuildingRoof.shed,
          finish: WallFinish.siding,
          ground: GroundFloor.garage,
          upper: UpperFloors.plain,
          shutter: ShutterState.closed,
        ),
        _shed(
          'mint',
          57,
          47,
          77,
          57,
          front,
          wall: 0xFFA9CDB9,
          trim: 0xFF3E4C5A,
          accent: 0xFFE07A9A,
          roof: 0xFF5A6A7A,
          floors: 2,
          storey: 4.5,
          top: BuildingRoof.shed,
          sign: true,
        ),
        _shed(
          'mill',
          90,
          43,
          98,
          57,
          front,
          wall: 0xFF9E4B38,
          trim: cream,
          accent: 0xFF4E8C8A,
          roof: 0xFF6E6A66,
          floors: 4,
          storey: 3.4,
          top: BuildingRoof.flat,
          finish: WallFinish.brick,
          ground: GroundFloor.garage,
          upper: UpperFloors.windows,
          clutter: true,
          fireEscape: true,
          crown: true,
          ac: true,
        ),
        // Front left: the factory block and its neighbour.
        _shed(
          'factory',
          21,
          71,
          43,
          91,
          back,
          wall: 0xFFBDB6A8,
          trim: 0xFF2F55A8,
          accent: 0xFFE2572B,
          roof: 0xFF6E6A66,
          floors: 4,
          storey: 3.6,
          top: BuildingRoof.flat,
          finish: WallFinish.cast,
          clutter: true,
          sign: true,
          crown: true,
          ac: true,
          wings: [
            _plantRoom(-12, 6, 0xFFA8A296, 0xFF2F55A8),
            _roofTank(12, -8, 0xFFE2572B, 0xFF3A4654),
          ],
        ),
        _shed(
          'terracotta',
          2,
          71,
          18,
          87,
          back,
          wall: 0xFFC8785A,
          trim: cream,
          accent: 0xFF2F6F7A,
          roof: 0xFF4E5A52,
          floors: 2,
          storey: 4.5,
          finish: WallFinish.siding,
          sign: true,
        ),
        // Front right: the long shed (breakable all round) and two more.
        _shed(
          'longShed',
          57,
          71,
          85,
          86,
          back,
          wall: 0xFFE9E4D6,
          trim: 0xFF2F55A8,
          accent: 0xFF2F55A8,
          roof: 0xFF5E7E6A,
          floors: 1,
          storey: 5,
          upper: UpperFloors.plain,
          breaks: BreakWalls.all,
          sign: true,
        ),
        _shed(
          'pine',
          88,
          71,
          98,
          89,
          back,
          wall: 0xFF3F6470,
          trim: cream,
          accent: 0xFFF0B840,
          roof: 0xFF3A4048,
          floors: 3,
          ac: true,
        ),
        _shed(
          'olive',
          57,
          89,
          75,
          99,
          left,
          wall: 0xFFB7A24E,
          trim: slate,
          accent: 0xFFC8503C,
          roof: 0xFF5A4E4A,
          floors: 2,
          storey: 4.5,
          top: BuildingRoof.shed,
          sign: true,
        ),
      ],
      fenceRuns: const [
        // (Across the gap between the two back left blocks.)
        RoomFence(
          id: 'gapA',
          kind: FenceKind.chain,
          points: [(85, 44), (85, 50)],
          gate: false,
        ),
        // (The yard's front between the gatehouse's block and the shed.)
        RoomFence(
          id: 'gapB',
          kind: FenceKind.chain,
          points: [(114, 40), (114, 42)],
          gate: false,
        ),
        // (The dock road's, either side of the way out.)
        RoomFence(
          id: 'yardC',
          kind: FenceKind.chain,
          points: [(156, 115), (162, 115)],
          gate: false,
        ),
        RoomFence(
          id: 'yardD',
          kind: FenceKind.chain,
          points: [(173, 115), (179, 115)],
          gate: false,
        ),
      ],
      closures: const [
        RoomClosure(
          id: 'gate',
          street: 'dock',
          kind: ClosureKind.chainLink,
          at: 0.96,
          gate: true,
        ),
      ],
    ),
  );

  // ---- The things (metres from the back left corner, each one's
  // middle).
  bool put(String type, double x, double z, int turn, [String? colourway]) {
    final (fw, fd) = roomObjectType(type)!.footprint(turn);
    final (next, why) = placeObject(
      d,
      type,
      (x / RoomDesign.cell - fw / 2).round(),
      (z / RoomDesign.cell - fd / 2).round(),
      turn,
    );
    if (next == null) {
      _missed[type] = '${_missed[type] ?? ''} $why';
      return false;
    }
    d = next;
    if (colourway != null) {
      d = d.withObject(d.objects.last.copyWith(colourway: () => colourway));
    }
    return true;
  }

  // Over the roads: two pipe bridges and the gantry crane.
  if (!put('inPipeBridge', 50, 33.5, 0, 'tangerine')) {
    put('inPipeBridge', 50, 42.5, 0, 'tangerine');
  }
  put('inPipeBridge', 50, 87.5, 0, 'grape');
  put('inPipeBridge', 19, 64, 1, 'cherry');
  put('inCrane', 50, 78.5, 0);

  // Yard walls closing the gaps between the buildings, along the kerbs.
  void wallsX(double x0, double x1, double z, [String? way]) {
    for (var x = x0 + 2; x <= x1 - 2 + 0.01; x += 4) {
      put('inWall', x, z, 0, way);
    }
  }

  void wallsZ(double z0, double z1, double x, [String? way]) {
    for (var z = z0 + 2; z <= z1 - 2 + 0.01; z += 4) {
      put('inWall', x, z, 1, way);
    }
  }

  wallsX(2, 26, 1.5);
  wallsZ(87, 99, 44.5, 'teal');
  wallsX(2, 20, 92.5, 'teal');
  wallsX(78, 98, 1.5, 'mint');
  wallsZ(2, 42, 98.5, 'mint');
  wallsX(76, 98, 99, 'sun');
  // Barriers at the crossing's corners and the alley's mouths.
  for (final (x, z, turn) in const [
    (44.2, 58.2, 1),
    (55.8, 58.2, 1),
    (44.2, 69.8, 1),
    (55.8, 69.8, 1),
    (42.0, 58.6, 0),
    (58.0, 58.6, 0),
    (42.0, 69.4, 0),
    (58.0, 69.4, 0),
  ]) {
    put('inBarrier', x, z, turn, (x + z).round().isEven ? 'hazard' : null);
  }
  for (final z in const [22.6, 24.6, 26.6]) {
    put('inBarrier', 56.2, z, 1, 'sea');
  }

  // The tank yard behind the left sheds: tanks, a chimney, pipes.
  const tanks = [null, 'coral', 'mint', 'lemon', null];
  for (var i = 0; i < 5; i++) {
    put('inTank', 5.5 + (i % 3) * 6.0, i < 3 ? 8 : 16, 0, tanks[i]);
  }
  put('inChimney', 22.5, 12, 0);
  for (var i = 0; i < 3; i++) {
    put('inPipeRun', 6 + i * 4.0, 24, 0, i.isOdd ? 'aqua' : null);
  }
  put('inContainer', 8, 36.5, 1, 'cobalt');
  for (final (x, z) in const [(13.0, 38.5), (14.2, 38.7), (13.4, 39.8)]) {
    put('tkBarrel', x, z, 0);
  }
  // The dock in the sky shed's forecourt (up its ramp and off its end).
  put('inDock', 13, 30.5, 0);

  // The container yard: stacks in rows either side of the way through.
  const ways = ['teal', null, 'lemon', 'bubblegum', 'cobalt'];
  var n = 0;
  for (final (x, z, turn) in const [
    (79.5, 5.5, 0),
    (82.5, 5.5, 0),
    (85.5, 5.5, 0),
    (90.0, 5.5, 0),
    (93.0, 5.5, 0),
    (69.5, 23.5, 0),
    (72.5, 23.5, 0),
    (69.5, 42.0, 0),
    (72.5, 42.0, 0),
    (88.0, 16.0, 0),
    (91.0, 16.0, 0),
    (94.0, 16.0, 0),
    (91.0, 27.0, 0),
    (94.0, 27.0, 0),
    (88.0, 38.5, 1),
    (94.0, 36.0, 0),
  ]) {
    put('inContainer', x, z, turn, ways[n++ % ways.length]);
  }
  put('rpSteel', 81.5, 50, 0);
  for (final (x, z) in const [(78.5, 45.0), (79.5, 45.4), (86.5, 46.0)]) {
    put('tkBarrel', x, z, 0);
  }
  put('inChimney', 95.5, 40, 0, 'brick');
  // Behind the factory: a chimney and tanks over its roof line.
  put('inChimney', 10, 96, 0, 'sky');
  put('inTank', 24, 95.5, 0, 'lemon');
  put('inTank', 30, 95.5, 0, 'coral');
  put('inContainer', 81, 93, 1, 'teal');
  put('inContainer', 90, 94.5, 1, 'lemon');
  for (final (x, z) in const [(58.5, 69.2), (59.7, 69.2), (86.5, 69.3)]) {
    put('tkCrate', x, z, 0);
  }

  // Against the walls along both roads: lamps, ducts, switchgear (what
  // a door or a bay leaves room for).
  const onWalls = ['inWallLamp', 'inDuct', 'inWallLamp', 'inCabinet'];
  var w = 0;
  void wallRow(double a0, double a1, double at, int turn) {
    for (var a = a0 + 1.6; a < a1 - 1; a += 3.4) {
      final type = onWalls[w % onWalls.length];
      // (Its own colours, then each of its colourways in turn.)
      final ways = colourwaysOf(roomObjectType(type)!);
      final id = ways[(w ~/ 2) % ways.length].id;
      final way = id == 'original' ? null : id;
      if (turn.isOdd
          ? put(type, at, a, turn, way)
          : put(type, a, at, turn, way)) {
        w++;
      }
    }
  }

  // (The works road's two sides, then the dock road's.)
  for (final (a0, a1) in const [(2.0, 22.0), (25.0, 40.0), (71.0, 91.0)]) {
    wallRow(a0, a1, 43.25, 1);
  }
  for (final (a0, a1) in const [
    (2.0, 20.0),
    (21.0, 29.5),
    (37.5, 46.5),
    (71.0, 86.0),
    (89.0, 99.0),
  ]) {
    wallRow(a0, a1, 56.75, 3);
  }
  for (final (a0, a1) in const [
    (2.0, 19.0),
    (23.0, 43.0),
    (57.0, 77.0),
    (90.0, 98.0),
  ]) {
    wallRow(a0, a1, 57.25, 0);
  }
  for (final (a0, a1) in const [
    (2.0, 18.0),
    (21.0, 43.0),
    (57.0, 85.0),
    (88.0, 98.0),
  ]) {
    wallRow(a0, a1, 70.75, 2);
  }

  // Floodlight masts in rows along both roads (lit from dusk), poles
  // between them, their wires from pole to pole.
  d = lineStreet(d, 'works', 'inYardLight', gap: 30, sides: LineSides.left).$1;
  d = lineStreet(d, 'dock', 'inYardLight', gap: 30, sides: LineSides.right).$1;
  d = lineStreet(
    d,
    'works',
    'sfUtilityPole',
    gap: 18,
    sides: LineSides.right,
  ).$1;
  d = lineStreet(d, 'dock', 'sfUtilityPole', gap: 18, sides: LineSides.left).$1;

  // ---- The marked spots: where a car starts (the works road's back
  // end), the four ways out, a hand at the dock, a pick-up in the stacks.
  return d.copyWith(
    marks: const [
      RoomMark(MarkKind.start, 1.75, -46, facing: 0),
      RoomMark(MarkKind.exit, 0, -49.5, facing: 180, to: 'North road'),
      RoomMark(MarkKind.exit, 0, 49.5, facing: 0, to: 'South road'),
      RoomMark(MarkKind.exit, -49.5, 14, facing: 270, to: 'West road'),
      RoomMark(MarkKind.exit, 49.5, 14, facing: 90, to: 'East road'),
      RoomMark(MarkKind.npc, -38, 11, facing: 0),
      RoomMark(MarkKind.chest, 41, -23, facing: 180),
    ],
  );
}
