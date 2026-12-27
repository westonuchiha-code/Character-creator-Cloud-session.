/// Ready-made battle places, made with the editor's own tools from
/// things the catalogue already has, each with its battle set-up: four
/// party spots, enemy spots for a small group, the spot for one huge
/// enemy (a boss the size of a house: 7.5 m clear round its middle), room for a
/// parked vehicle, and its own camera.
///
/// The desert road (64 × 48 m): a plain two-lane road runs straight
/// away through sand to the mountains; poles and wires down one side, a
/// roadside stop with a water tank, standing stones, boulders, palms at
/// a water hole's edge, dunes at the sides. The fight is on the road:
/// the party across it, the enemies up the road.
///
/// The town street (64 × 48 m): a wide street with pavements across the
/// area, a row of different buildings along its back, a paved square in
/// front; lamps, a bus stop, benches, bins, meters, a hydrant, a post
/// box; road works shut its far end. The fight is along the street: the
/// party at one end, the enemies at the other, the buildings behind.
///
/// The great hall (40 × 34 m indoors, 8 m high under a beamed
/// ceiling): stone slabs, coursed stone walls, a colonnade of stone
/// pillars down the back, tables and benches behind it, an open archway
/// at each end. The fight is along the hall.
library;

import 'dart:math' as math;

import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart';
import 'road_furniture.dart';
import 'rules.dart';

/// The desert road (see the library comment).
final RoomDesign desertRoadBattle = _desertRoad();

/// The town street (see the library comment).
final RoomDesign townStreetBattle = _townStreet();

/// The great hall (see the library comment).
final RoomDesign greatHallBattle = _greatHall();

/// The ready-made battle places.
final List<RoomDesign> battlePlaces = [
  desertRoadBattle,
  townStreetBattle,
  greatHallBattle,
];

/// How far from the middle of its huge enemy's spot each is kept clear
/// of everything that stands (metres; buildings and walls are 6.5 m off
/// or more).
const battlePlaceHugeClear = 7.5;

/// What each could not place (by place name, then type and spot: why).
final battlePlacesMissed = <String, Map<String, String>>{};

/// Places things in a design by metres from its middle.
class _Setter {
  _Setter(this.d);
  RoomDesign d;

  /// Where nothing may stand: (x, z, radius) in metres from the middle.
  final keep = <(double, double, double)>[];

  bool put(
    String type,
    double x,
    double z,
    int turn, {
    String? colourway,
    bool must = true,
  }) {
    final (fw, fd) = roomObjectType(type)!.footprint(turn);
    final hw = fw * RoomDesign.cell / 2 + 0.25,
        hd = fd * RoomDesign.cell / 2 + 0.25;
    for (final (kx, kz, r) in keep) {
      final dx = math.max((x - kx).abs() - hw, 0.0);
      final dz = math.max((z - kz).abs() - hd, 0.0);
      if (dx * dx + dz * dz < r * r) return false;
    }
    final (next, why) = placeObject(
      d,
      type,
      ((x + d.widthM / 2) / RoomDesign.cell - fw / 2).round(),
      ((z + d.depthM / 2) / RoomDesign.cell - fd / 2).round(),
      turn,
    );
    if (next == null) {
      if (must) {
        final m = battlePlacesMissed[d.name] ??= {};
        m['$type at $x, $z'] = '$why';
      }
      return false;
    }
    d = next;
    if (colourway != null) {
      // (One it does not have would quietly show as its plain look.)
      final ways = colourwaysOf(roomObjectType(type)!);
      if (!ways.any((w) => w.id == colourway)) {
        final m = battlePlacesMissed[d.name] ??= {};
        m['$type at $x, $z'] = 'no colourway $colourway';
      }
      d = d.withObject(d.objects.last.copyWith(colourway: () => colourway));
    }
    return true;
  }
}

/// Paints ground on a design's terrain by metres from its middle.
class _Painter {
  _Painter(this.d) : t = RoomTerrain.flat(d);
  final RoomDesign d;
  RoomTerrain t;

  void dab(
    TerrainTool tool,
    double x,
    double z,
    double r,
    int k, {
    String? ground,
  }) {
    t =
        t.brush(
          tool,
          x + d.widthM / 2,
          z + d.depthM / 2,
          r,
          k,
          ground: ground,
          base: d.floor,
        ) ??
        t;
  }

  void paint(double x, double z, double r, int k, String ground) =>
      dab(TerrainTool.paint, x, z, r, k, ground: ground);
}

// ---------------------------------------------------------------- road

RoomDesign _desertRoad() {
  var d = const RoomDesign(
    name: 'The desert road',
    width: 128,
    depth: 96,
    floor: 'phSand',
    outdoor: true,
    sky: 0xFF8CC0EC,
    skyFade: SkyFade(0xFFF2DDB0),
    backdrop: AreaBackdrop.hills,
    wires: true,
  );
  final rnd = math.Random(31);
  final g = _Painter(d);
  // ---- The land: dunes down both sides and across the back corners,
  // the road's strip and the fight's ground left level.
  for (final (x, z, r, k) in const [
    (-27.0, -16.0, 8.0, 7),
    (-29.0, -2.0, 6.0, 5),
    (-26.0, 12.0, 7.0, 6),
    (-29.0, 21.0, 5.0, 5),
    (27.0, -18.0, 8.0, 8),
    (29.0, -5.0, 6.0, 6),
    (28.0, 8.0, 6.0, 5),
    (26.0, 20.0, 6.0, 6),
    (-17.0, -22.0, 5.0, 4),
    (16.0, -22.0, 5.0, 4),
  ]) {
    for (var i = 0; i < 3; i++) {
      g.dab(
        TerrainTool.raise,
        x + (rnd.nextDouble() - 0.5) * 3,
        z + (rnd.nextDouble() - 0.5) * 3,
        r,
        k,
      );
    }
  }
  for (final (x, z) in const [
    (-26.0, -8.0),
    (-26.0, 16.0),
    (27.0, -10.0),
    (27.0, 14.0),
  ]) {
    g.dab(TerrainTool.smooth, x, z, 10, 6);
  }
  // ---- The paint: wind ripples on the dunes, stony shoulders along the
  // road, bare earth and gravel where things stand and tyres have run.
  for (var i = 0; i < 26; i++) {
    final left = i.isEven;
    g.paint(
      (left ? -1 : 1) * (15 + rnd.nextDouble() * 15),
      -22 + rnd.nextDouble() * 44,
      3 + rnd.nextDouble() * 3,
      3 + rnd.nextInt(3),
      'phSandRipple',
    );
  }
  for (var z = -23.0; z <= 23; z += 2.2) {
    for (final side in const [-1, 1]) {
      g.paint(
        side * (5.6 + rnd.nextDouble() * 1.2),
        z + rnd.nextDouble(),
        1.6 + rnd.nextDouble() * 0.8,
        3 + rnd.nextInt(3),
        rnd.nextInt(3) == 0 ? 'phGravel' : 'phStones',
      );
    }
  }
  for (final (x, z, r) in const [
    (-15.0, -14.0, 6.0),
    (-12.0, -9.0, 4.0),
    (9.0, 14.0, 4.5),
    (13.0, -17.0, 5.0),
  ]) {
    g.paint(x, z, r, 5, 'phEarth');
    g.paint(x + 1, z - 1, r * 0.6, 4, 'phGravel');
  }
  // (The turn-off to the stop.)
  for (var x = -5.0; x > -12; x -= 1.6) {
    g.paint(x, -11 - (x + 5) * 0.2, 2.0, 5, 'phDirt');
  }
  d = d.copyWith(terrain: () => g.t);

  // ---- The road, straight up the middle to the back.
  d = repairRoom(
    d.copyWith(
      streets: const [
        RoomStreet(
          id: 'road1',
          points: [(64, 0), (64, 95)],
          width: 8,
          walk: 0,
          style: StreetStyle.plain,
          centre: StreetLine.dashed,
          edges: true,
          crossings: false,
        ),
      ],
    ),
  );

  // ---- The roadside stop at the back left: a stacked desert house and
  // a corrugated shack.
  final stop = <AreaBuilding>[];
  for (final (type, x, z) in const [
    (BuildingType.desertStack, -22.0, -19.0),
    (BuildingType.shack, -11.5, -20.5),
  ]) {
    final b = type.make('building${stop.length + 1}', 0, 0);
    stop.add(
      b.copyWith(
        x: ((x + d.widthM / 2) / RoomDesign.cell).round(),
        z: ((z + d.depthM / 2) / RoomDesign.cell).round(),
      ),
    );
  }
  d = repairRoom(d.copyWith(buildings: stop));

  final s = _Setter(d);
  // (The fight's ground and the parked vehicle's.)
  s.keep
    ..add((0, -10, battlePlaceHugeClear))
    ..add((0, 2.5, 8))
    ..add((7.2, 15.5, 4));
  // Poles down the left of the road, their wires from one to the next.
  for (var z = -21.0; z <= 21; z += 10.5) {
    s.put('sfUtilityPole', -6.5, z, 0, colourway: 'bleached');
  }
  // The stop's yard: a water tank on legs, barrels, tyres, a pallet.
  s.put('inTank', -13.5, -5.0, 0, colourway: 'mint');
  for (final (type, x, z, turn) in const [
    ('tkBarrel', -11.0, -14.5, 0),
    ('tkBarrel', -9.4, -13.2, 0),
    ('tkBarrel', -19.5, -9.5, 0),
    ('tkTyreWall', -17.5, -7.5, 1),
    ('dgPallet', -19.0, -13.5, 0),
    ('tkCrate', -9.5, -17.0, 0),
    ('sfBinBags', -8.5, -18.5, 0),
  ]) {
    s.put(type, x, z, turn);
  }
  // Signs at the road's edge; a barricade and cones far up the road.
  s.put('sfSignRoad', 5.4, 19.5, 2);
  s.put('sfSignRoad', -5.4, -21.0, 0);
  s.put('sfBarricade', -1.4, -22.5, 0);
  s.put('sfBarricade', 1.9, -22.9, 0);
  for (final (x, z) in const [(-3.4, -21.6), (0.2, -21.4), (3.6, -21.8)]) {
    s.put('sfCone', x, z, 0);
  }
  // A farm fence along the right of the road, fallen short of the end.
  d = s.d.copyWith(
    fenceRuns: const [
      RoomFence(
        id: 'roadFence',
        kind: FenceKind.farm,
        points: [(86, 92), (86, 62)],
        gate: false,
      ),
      RoomFence(
        id: 'roadFenceFar',
        kind: FenceKind.farm,
        points: [(86, 28), (86, 4)],
        gate: false,
      ),
    ],
  );
  s.d = repairRoom(d);
  // Standing stones and boulders in clumps; palms where water lies
  // under the sand on the right.
  for (final (type, x, z, turn) in const [
    ('ntRockTall', 13.5, -12.0, 0),
    ('ntRockTall', 15.5, -14.0, 1),
    ('ntRockBoulder', 12.0, -14.5, 0),
    ('ntRockPile', 16.5, -10.5, 2),
    ('ntRockTall', -13.0, 4.0, 2),
    ('ntRockBoulder', -14.8, 5.6, 1),
    ('ntRockFlat', -11.5, 6.5, 0),
    ('ntRockPile', -17.0, 13.0, 1),
    ('ntRockBoulder', 12.5, 3.0, 3),
    ('ntRockFlat', 14.5, 5.0, 1),
    ('ntRockTall', 19.5, 15.0, 0),
    ('ntRockBoulder', -20.5, -3.0, 0),
    ('ntRockPile', 21.0, -3.0, 0),
    ('ntRockSmall', 6.8, 8.5, 0),
    ('ntRockSmall', -7.6, -3.5, 0),
    ('ntRockSmall', 7.4, -15.5, 0),
  ]) {
    s.put(type, x, z, turn);
  }
  for (final (type, x, z) in const [
    ('ntPalmTall', 18.0, -19.0),
    ('ntPalmLean', 21.0, -16.5),
    ('ntPalmTwin', 24.0, -20.5),
    ('ntPalmLean', -22.5, 8.5),
  ]) {
    s.put(type, x, z, rnd.nextInt(4));
  }
  // Dry grass in tufts, thicker by the stones and the fence.
  for (var i = 0; i < 46; i++) {
    final x = -30 + rnd.nextDouble() * 60, z = -22 + rnd.nextDouble() * 44;
    if (x.abs() < 5.2) continue;
    s.put(
      rnd.nextInt(4) == 0 ? 'ntGrassTall' : 'ntGrassTuft',
      x,
      z,
      rnd.nextInt(4),
      must: false,
    );
  }

  return repairRoom(
    s.d.copyWith(
      battle: () => const RoomBattle(
        party: [
          BattleSpot(-3.6, 8.0),
          BattleSpot(-1.2, 8.6),
          BattleSpot(1.2, 8.6),
          BattleSpot(3.6, 8.0),
        ],
        enemies: [
          BattleSpot(-4.8, -3.6),
          BattleSpot(-1.6, -4.6),
          BattleSpot(1.6, -4.6),
          BattleSpot(4.8, -3.6),
        ],
        huge: BattleSpot(0, -10),
        vehicles: [BattleParking(7.2, 15.5, turn: 180)],
        camera: BattleCamera((10.5, 4.6, 20), (-0.5, 3.4, -5), fov: 52),
        backdrop: BattleBackdrop.none,
      ),
      marks: const [RoomMark(MarkKind.start, 0, 21, facing: 180)],
    ),
  );
}

// -------------------------------------------------------------- street

/// The town street's middle line (metres in front of the area's middle).
const _streetZ = 2.0;

RoomDesign _townStreet() {
  var d = const RoomDesign(
    name: 'The town street',
    width: 128,
    depth: 96,
    floor: 'phPavement',
    outdoor: true,
    sky: 0xFF8CC0EC,
    skyFade: SkyFade(0xFFE8D8B8),
    backdrop: AreaBackdrop.skyline,
    wires: true,
  );
  final rnd = math.Random(47);
  final g = _Painter(d);
  // ---- The ground: slabs on the square in front, concrete patches and
  // repairs, grass and earth beds at the front corners.
  for (var x = -30.0; x <= 30; x += 3) {
    for (var z = 12.0; z <= 23; z += 3) {
      g.paint(x, z, 2.6, 6, 'phSlabs');
    }
  }
  for (var i = 0; i < 12; i++) {
    g.paint(
      -30 + rnd.nextDouble() * 60,
      11 + rnd.nextDouble() * 12,
      1.2 + rnd.nextDouble() * 1.6,
      3,
      'phConcrete',
    );
  }
  for (final (x, z) in const [(-27.0, 19.0), (27.0, 19.0)]) {
    g.paint(x, z, 4.2, 7, 'phGrass');
    g.paint(x, z, 2.0, 4, 'phEarth');
  }
  for (var x = -30.0; x <= 30; x += 4) {
    g.paint(x, -21, 3.4, 6, 'phConcrete');
  }
  d = d.copyWith(terrain: () => g.t);

  // ---- The street across the area: two lanes and room to park, wide
  // pavements.
  final line = ((_streetZ + d.depthM / 2) / RoomDesign.cell).round();
  d = repairRoom(
    d.copyWith(
      streets: [
        RoomStreet(
          id: 'street1',
          points: [(0, line), (127, line)],
          width: 10,
          walk: 3,
          centre: StreetLine.dashed,
          edges: true,
        ),
      ],
    ),
  );

  // ---- The buildings along the back pavement, each its own kind.
  final row = <AreaBuilding>[];
  final front = ((_streetZ - 8 + d.depthM / 2) / RoomDesign.cell).round();
  var x = 2;
  for (final (type, gap) in const [
    (BuildingType.mainStreet, 2),
    (BuildingType.flats, 3),
    (BuildingType.shop, 2),
    (BuildingType.nightBlock, 3),
    (BuildingType.terrace, 2),
    (BuildingType.garage, 2),
    (BuildingType.mainStreet, 0),
  ]) {
    final b = type.make('building${row.length + 1}', 0, 0);
    final (cx, cz) = b.cells;
    if (x + cx > d.width - 2 || cz > front - 2) continue;
    row.add(b.copyWith(x: x, z: front - cz));
    x += cx + gap;
  }
  d = repairRoom(d.copyWith(buildings: row));

  final s = _Setter(d);
  s.keep
    ..add((-11, _streetZ, battlePlaceHugeClear))
    ..add((2, _streetZ, 7.5))
    ..add((18.5, _streetZ - 3.6, 3.4));
  // Street lamps along both pavements, lit from dusk.
  s.d = lineStreet(
    s.d,
    'street1',
    'sfLampTall',
    gap: 16,
    sides: LineSides.left,
  ).$1;
  // (None where the huge enemy stands.)
  s.d = s.d.copyWith(
    objects: [
      for (final o in s.d.objects)
        if (o.type != 'sfLampTall' ||
            (d.cellCentre(o.x, o.z).$1 + 11).abs() > battlePlaceHugeClear)
          o,
    ],
  );
  // The back pavement: meters at the kerb, a hydrant, a post box, bins
  // and benches between the doors, bin bags by the alleys.
  const back = _streetZ - 6.2, kerb = _streetZ - 5.4;
  for (var x = 8.0; x <= 28; x += 5) {
    s.put('sfMeter', x, kerb, 0);
  }
  for (final (type, x, z, turn) in const [
    ('sfHydrant', 4.5, kerb, 0),
    ('sfPostBox', -18.5, back - 0.8, 0),
    ('sfBinSlat', 14.5, back - 0.2, 0),
    ('sfBinSlat', -24.0, back - 1.0, 0),
    ('sfBench', 23.0, back - 1.0, 0),
    ('sfBench', -27.5, back - 1.0, 0),
    ('sfBinBags', 29.5, back - 1.2, 0),
    ('sfSignBlade', 30.5, kerb, 0),
    ('sfSignBlade', -30.5, kerb, 0),
  ]) {
    s.put(type, x, z, turn);
  }
  // The square in front: a bus stop and benches to the left, bollards
  // along the kerb, trees and bins at the corners, poles at the ends.
  const frontKerb = _streetZ + 5.4, sq = _streetZ + 7.4;
  s.put('sfBusStop', -24.5, sq, 2);
  for (var x = -30.0; x <= 30; x += 3) {
    if (x.abs() < 15) continue;
    s.put('sfBollard', x, frontKerb + 0.4, 0, must: false);
  }
  for (final (type, x, z, turn) in const [
    ('sfBench', 24.0, 13.0, 2),
    ('sfBench', 19.0, 13.0, 2),
    ('sfBinSquare', 27.5, 13.5, 0),
    ('sfBinSlat', -19.0, 12.8, 0),
    ('sfPostBox', 29.5, sq, 0),
    ('ntTreeRound', -27.0, 19.0, 0),
    ('ntTreeTall', 27.0, 19.0, 0),
    ('ntBushRound', -23.5, 20.5, 0),
    ('ntBushWide', 23.0, 21.0, 0),
    ('sfUtilityPole', -31.0, sq + 1, 0),
    ('sfUtilityPole', -10.5, 21.0, 0),
    ('sfUtilityPole', 10.5, 21.0, 0),
    ('sfUtilityPole', 29.5, sq + 2.5, 0),
    ('sfTrafficLight', 28.0, frontKerb + 1.2, 0),
  ]) {
    s.put(type, x, z, turn);
  }
  // Road works shut the street's far end behind the enemies.
  for (final (type, x, z, turn) in const [
    ('cbBarrier', -27.5, _streetZ - 3.2, 1),
    ('cbBarrier', -27.5, _streetZ, 1),
    ('cbBarrier', -27.5, _streetZ + 3.2, 1),
    ('sfCone', -25.5, _streetZ - 4.4, 0),
    ('sfCone', -25.0, _streetZ - 1.6, 0),
    ('sfCone', -25.0, _streetZ + 1.6, 0),
    ('sfCone', -25.5, _streetZ + 4.4, 0),
    ('cbHoarding', -30.0, _streetZ - 2.0, 1),
    ('cbHoarding', -30.0, _streetZ + 2.0, 1),
  ]) {
    s.put(type, x, z, turn);
  }

  return repairRoom(
    s.d.copyWith(
      battle: () => const RoomBattle(
        party: [
          BattleSpot(8.0, _streetZ - 3.6),
          BattleSpot(8.6, _streetZ - 1.2),
          BattleSpot(8.6, _streetZ + 1.2),
          BattleSpot(8.0, _streetZ + 3.6),
        ],
        enemies: [
          BattleSpot(-3.6, _streetZ - 3.9),
          BattleSpot(-4.8, _streetZ - 1.3),
          BattleSpot(-4.8, _streetZ + 1.3),
          BattleSpot(-3.6, _streetZ + 3.9),
        ],
        huge: BattleSpot(-11, _streetZ),
        vehicles: [BattleParking(18.5, _streetZ - 3.6, turn: 270)],
        camera: BattleCamera((-2.5, 6, 23), (-3, 3.2, 1), fov: 56),
        backdrop: BattleBackdrop.none,
      ),
      marks: const [RoomMark(MarkKind.start, 28, _streetZ, facing: 270)],
    ),
  );
}

// ---------------------------------------------------------------- hall

RoomDesign _greatHall() {
  final d = RoomDesign(
    name: 'The great hall',
    width: 80,
    depth: 68,
    height: RoomDesign.maxHeight,
    floor: 'paving',
    walls: 'dgRuinCourses',
    ceiling: 'beams',
    openings: [
      // (An open archway at each end: the party's way in on the right.)
      const RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 32,
        style: 'archway',
      ),
      const RoomOpening(
        id: 'door2',
        kind: OpeningKind.door,
        wall: RoomWall.left,
        at: 32,
        style: 'archway',
      ),
      for (var i = 0; i < 7; i++)
        RoomOpening(
          id: 'window${i + 1}',
          kind: OpeningKind.window,
          wall: RoomWall.back,
          at: 7 + i * 10,
          style: 'arch',
        ),
    ],
  );
  final s = _Setter(repairRoom(d));
  s.keep
    ..add((-11, 0, battlePlaceHugeClear))
    ..add((2, 0, 7.5))
    ..add((14.5, 11.5, 3.6));
  // The colonnade down the back, a pillar between each pair of windows,
  // and broken ones where the hall has been fought in before.
  for (var x = -17.5; x <= 18; x += 5) {
    s.put('dgPillar', x, -13.0, 0);
  }
  s.put('dgPillarBroken', -18.2, 13.5, 0, must: false);
  s.put('dgFallenBlocks', -15.5, 14.8, 0, must: false);
  s.put('dgRubble', -18.0, 10.5, 1, must: false);
  // Behind the colonnade: tables with benches each side, between the
  // windows.
  for (var x = -15.0; x <= 16; x += 10) {
    s.put('table', x, -15.4, 0);
    s.put('bench', x, -14.5, 0);
  }
  // Along the front wall and at the ends, out of the fight's way:
  // benches, bookshelves, crates and plants.
  for (final (type, x, z, turn) in const [
    ('bench', -6.0, 16.3, 2),
    ('bench', 0.0, 16.3, 2),
    ('bench', 6.0, 16.3, 2),
    ('crate', 18.6, -15.8, 0),
    ('crate', 19.2, -15.0, 0),
    ('crate', 18.9, -14.1, 0),
    ('plant', 19.0, 16.0, 0),
    ('plant', -19.0, -16.0, 0),
    ('plant', 19.0, -12.0, 0),
    ('plant', 19.2, 3.6, 0),
    ('plant', 19.2, -4.6, 0),
    ('shelf', 12.0, 16.5, 2),
    ('shelf', 14.0, 16.5, 2),
    ('shelf', -12.0, 16.5, 2),
    ('dgPillar', 18.6, 6.5, 0),
    ('dgPillar', 18.6, -7.5, 0),
    ('dgPillar', -18.6, 6.5, 0),
    ('dgPillar', -18.6, -7.5, 0),
  ]) {
    s.put(type, x, z, turn);
  }

  return repairRoom(
    s.d.copyWith(
      battle: () => const RoomBattle(
        party: [
          BattleSpot(8.0, -3.6),
          BattleSpot(8.6, -1.2),
          BattleSpot(8.6, 1.2),
          BattleSpot(8.0, 3.6),
        ],
        enemies: [
          BattleSpot(-3.6, -3.9),
          BattleSpot(-4.8, -1.3),
          BattleSpot(-4.8, 1.3),
          BattleSpot(-3.6, 3.9),
        ],
        huge: BattleSpot(-11, 0),
        vehicles: [BattleParking(14.5, 11.5, turn: 270)],
        camera: BattleCamera((-1.5, 5.6, 16.4), (-2, 3.0, 0), fov: 62),
      ),
      marks: const [
        RoomMark(MarkKind.start, 17.5, -0.5, facing: 270),
        RoomMark(MarkKind.exit, 19.2, -0.5, facing: 90, to: 'Hall door'),
      ],
    ),
  );
}
