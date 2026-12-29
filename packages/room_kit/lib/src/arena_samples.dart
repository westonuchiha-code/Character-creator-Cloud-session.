/// Two ready-made arenas (arena.dart), each 100 × 100 m, made with the
/// outdoor editor's own tools: a muddy banger ground and a drained pool in
/// the desert.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart';
import 'rules.dart';
import 'yard_wrecks.g.dart';

/// A banger ground: an oval of dirt and wet mud inside earth banks, a
/// ring of painted big tyres along their top, an arch at each end, two
/// muddy pools, a flat-topped dirt jump in the middle, floodlights at the
/// corners, wrecked cars and scrap in the field round it.
final RoomDesign bangerSample = _banger();

/// A drained swimming pool as big as a town square, sunk in the desert:
/// aqua paint curving up its sides, a concrete rim in pink and mint, a
/// four-way ramp on its floor and a last puddle of its water left in its
/// deep end; dome houses and palms round it, red rocks behind.
final RoomDesign drainedPoolSample = _pool();

final _missed = <String, String>{};

/// What the arena samples could not place, by type.
Map<String, String> get arenaSamplesMissed {
  bangerSample;
  drainedPoolSample;
  return _missed;
}

/// Puts things in an area by the metre (room space: its middle 0, 0).
class _Put {
  _Put(this.d);
  RoomDesign d;

  bool call(
    String type,
    double x,
    double z, {
    int turn = 0,
    String? way,
    Map<String, Object?>? car,
    bool must = true,
  }) {
    final (fw, fd) = roomObjectType(type)!.footprint(turn);
    final cx = ((x + d.widthM / 2) / RoomDesign.cell - fw / 2).round();
    final cz = ((z + d.depthM / 2) / RoomDesign.cell - fd / 2).round();
    final (next, why) = placeObject(
      d,
      type,
      cx,
      cz,
      turn,
      from: car == null
          ? null
          : PlacedObject(id: '', type: type, x: cx, z: cz, car: car),
    );
    if (next == null) {
      if (must) _missed[type] = '${_missed[type] ?? ''} ($x, $z) $why';
      return false;
    }
    d = next;
    if (way != null) {
      if (!colourwaysOf(roomObjectType(type)!).any((w) => w.id == way)) {
        _missed[type] = '${_missed[type] ?? ''} no colourway $way';
      }
      d = d.withObject(d.objects.last.copyWith(colourway: () => way));
    }
    return true;
  }

  void wreck(int i, double x, double z, int turn) {
    final (type, json) = yardWrecks[i];
    call(
      type,
      x,
      z,
      turn: turn,
      car: (jsonDecode(json) as Map).cast<String, Object?>(),
    );
  }
}

RoomDesign _banger() {
  var d = const RoomDesign(
    name: 'Banger ground',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF8FB4D0,
    skyFade: SkyFade(0xFFE8D4B4),
    backdrop: AreaBackdrop.hills,
    wet: 1,
  );
  // The field: rolling a little, worn to earth round the ring and down
  // the way in at each end.
  var t = RoomTerrain.flat(d);
  final rnd = math.Random(41);
  void brush(
    TerrainTool tool,
    double x,
    double z,
    double r,
    int k, [
    String? ground,
  ]) {
    t = t.brush(tool, x + 50, z + 50, r, k, ground: ground, base: d.floor) ?? t;
  }

  for (var i = 0; i < 16; i++) {
    final a = i / 16 * 2 * math.pi + rnd.nextDouble() * 0.3;
    brush(
      TerrainTool.raise,
      math.cos(a) * 50,
      math.sin(a) * 50,
      7 + rnd.nextDouble() * 5,
      3,
    );
  }
  for (var i = 0; i < 46; i++) {
    final a = i / 46 * 2 * math.pi;
    final r = 1 + rnd.nextDouble() * 0.12;
    brush(
      TerrainTool.paint,
      math.cos(a) * 39 * r,
      math.sin(a) * 32 * r,
      2.4 + rnd.nextDouble() * 2.4,
      3 + rnd.nextInt(3),
      i.isEven ? 'phEarth' : 'phDirt',
    );
  }
  for (var x = 34.0; x < 50; x += 2) {
    for (final s in const [-1.0, 1.0]) {
      brush(TerrainTool.paint, s * x, rnd.nextDouble() - 0.5, 3.6, 5, 'phDirt');
    }
  }
  d = d.copyWith(
    terrain: () => t,
    arenas: const [
      RoomArena(
        id: 'ring',
        x: 100,
        z: 100,
        width: 60,
        length: 44,
        bank: 2.6,
        bankWidth: 5.5,
        bumps: 0.16,
        floor: 'phDirt',
        patches: 'phMud',
        side: 'phEarth',
        wall: ArenaWall.bigTyres,
        gates: 2,
        gateTurn: 0,
        gateWidth: 5,
        middle: ArenaMiddle.table,
        middleHeight: 1.7,
        middleSize: 15,
        starts: 12,
      ),
    ],
    waters: const [
      RoomWater(
        id: 'mudPool1',
        points: [(68, 82)],
        width: 8,
        length: 5.5,
        depth: 0.35,
        colour: 0xFF6E5238,
        shore: 'phMud',
        beach: 1.5,
        flat: true,
      ),
      RoomWater(
        id: 'mudPool2',
        points: [(134, 118)],
        width: 9,
        length: 6,
        depth: 0.35,
        colour: 0xFF6E5238,
        shore: 'phMud',
        beach: 1.5,
        flat: true,
      ),
    ],
  );
  final put = _Put(repairRoom(d));
  // Floodlights on the diagonals, outside the banks.
  for (final (x, z, turn) in const [
    (-27.0, -30.0, 0),
    (27.0, -30.0, 0),
    (-27.0, 30.0, 2),
    (27.0, 30.0, 2),
    (0.0, -35.0, 0),
    (0.0, 35.0, 2),
  ]) {
    put('arTower', x, z, turn: turn);
  }
  // Wrecks hauled out of the ring, tyres and barrels by them.
  for (final (i, (x, z, turn)) in const [
    (-38.0, -26.0, 0),
    (-34.5, -30.0, 1),
    (38.0, -27.0, 1),
    (36.0, 28.0, 0),
    (-37.0, 27.0, 1),
    (40.0, 24.0, 0),
  ].indexed) {
    put.wreck(i, x, z, turn);
  }
  for (final (type, x, z, way) in const [
    ('spTyres', -41.0, -21.0, null),
    ('spTyres', 41.0, -22.0, 'dusty'),
    ('spPanels', -40.5, 23.0, 'cobalt'),
    ('spPanels', 33.0, 32.5, 'rusted'),
    ('arTyre', -34.5, -25.0, null),
    ('arTyre', 34.5, -30.5, 'hazard'),
    ('arTyre', 39.5, 30.5, null),
    ('tkBarrel', -44.0, -9.0, 'rusty'),
    ('tkBarrel', -45.0, -8.2, 'blue'),
    ('tkBarrel', 44.5, 9.0, 'yellow'),
    ('tkBarrel', 45.4, 9.6, null),
    ('tkCrate', 44.5, -9.5, 'old'),
    ('tkCrate', -44.5, 10.0, 'red'),
    ('sfCone', -45.0, 5.0, null),
    ('sfCone', -45.0, -5.0, null),
    ('sfCone', 45.0, 5.0, null),
    ('sfCone', 45.0, -5.0, null),
  ]) {
    put(type, x, z, way: way);
  }
  // Trees and tall grass along the field's edges.
  for (var i = 0; i < 26; i++) {
    final a = i / 26 * 2 * math.pi + 0.12;
    final k = 45.5 / math.max(math.cos(a).abs(), math.sin(a).abs());
    final x = math.cos(a) * k, z = math.sin(a) * k;
    if (z.abs() < 9) continue;
    put(
      const ['ntTreeRound', 'ntBushWide', 'ntTreeSpread', 'ntGrassTall'][i % 4],
      x,
      z,
      turn: i % 4,
      must: false,
    );
  }
  return put.d;
}

RoomDesign _pool() {
  var d = const RoomDesign(
    name: 'Drained pool',
    width: 200,
    depth: 200,
    floor: 'phSand',
    outdoor: true,
    sky: 0xFF58B4D8,
    skyFade: SkyFade(0xFFF8DCB0),
    backdrop: AreaBackdrop.mesas,
  );
  var t = RoomTerrain.flat(d);
  final rnd = math.Random(7);
  void brush(
    TerrainTool tool,
    double x,
    double z,
    double r,
    int k, [
    String? ground,
  ]) {
    t = t.brush(tool, x + 50, z + 50, r, k, ground: ground, base: d.floor) ?? t;
  }

  // Dunes round the outside, ripples and stony sand between.
  for (var i = 0; i < 12; i++) {
    final a = i / 12 * 2 * math.pi + rnd.nextDouble() * 0.3;
    brush(
      TerrainTool.raise,
      math.cos(a) * 54,
      math.sin(a) * 54,
      8 + rnd.nextDouble() * 5,
      5,
    );
  }
  for (var i = 0; i < 40; i++) {
    brush(
      TerrainTool.paint,
      (rnd.nextDouble() - 0.5) * 96,
      (rnd.nextDouble() - 0.5) * 96,
      3 + rnd.nextDouble() * 5,
      2 + rnd.nextInt(3),
      i.isEven ? 'phSandRipple' : 'wlPebbleSand',
    );
  }
  d = d.copyWith(
    terrain: () => t,
    arenas: const [
      RoomArena(
        id: 'pool',
        x: 100,
        z: 96,
        outline: ArenaOutline.kidney,
        width: 62,
        length: 40,
        level: -3,
        bank: 3,
        bankWidth: 6,
        crest: 3,
        bumps: 0,
        floor: 'phPoolAqua',
        side: 'phPoolCream',
        wall: ArenaWall.blocks,
        wallColourway: 'candy',
        gates: 3,
        gateTurn: 90,
        gateWidth: 5,
        gateColourway: 'candy',
        starts: 8,
      ),
    ],
    waters: const [
      RoomWater(
        id: 'deepEnd',
        points: [(140, 104)],
        width: 9,
        length: 7,
        depth: 0.4,
        colour: 0xFF2E9CA8,
        shore: '',
        beach: 1,
        flat: true,
      ),
    ],
  );
  final put = _Put(repairRoom(d));
  put('arRamp', 0, -1.5, way: 'candy');
  for (final (x, z, turn) in const [
    (-33.0, -23.0, 0),
    (33.0, -25.0, 0),
    (-36.0, 22.0, 2),
    (36.0, 23.0, 2),
  ]) {
    put('arTower', x, z, turn: turn, way: 'candy');
  }
  d = put.d;
  // Dome houses behind, their fronts to the pool.
  d = repairRoom(
    d.copyWith(
      buildings: const [
        AreaBuilding(
          id: 'dome1',
          x: 36,
          z: 6,
          width: 20,
          depth: 20,
          form: BuildingForm.dome,
          upper: UpperFloors.portholes,
          wallColour: 0xFFF2E4C8,
          accent: 0xFFF070A8,
          roofColour: 0xFFE87A5A,
        ),
        AreaBuilding(
          id: 'dome2',
          x: 92,
          z: 2,
          width: 24,
          depth: 24,
          floors: 3,
          form: BuildingForm.dome,
          upper: UpperFloors.portholes,
          wallColour: 0xFF8AD0C4,
          accent: 0xFFF2C434,
          roofColour: 0xFF2F8F94,
        ),
        AreaBuilding(
          id: 'dome3',
          x: 146,
          z: 6,
          width: 18,
          depth: 18,
          form: BuildingForm.cone,
          upper: UpperFloors.portholes,
          wallColour: 0xFFF4B8A0,
          accent: 0xFF2FA8A0,
          roofColour: 0xFFF6EBCB,
        ),
      ],
    ),
  );
  put.d = d;
  for (final (x, z, k) in const [
    (-41.0, -20.0, 0),
    (-43.5, -8.0, 1),
    (-42.0, 12.0, 2),
    (-28.0, 33.0, 0),
    (-14.0, 38.0, 1),
    (16.0, 38.0, 2),
    (29.0, 34.0, 0),
    (43.0, 14.0, 1),
    (43.5, -6.0, 0),
    (41.0, -19.0, 2),
    (-17.0, -40.0, 0),
    (18.0, -42.0, 0),
  ]) {
    put(const ['ntPalmTall', 'ntPalmLean', 'ntPalmTwin'][k], x, z);
  }
  for (final (type, x, z) in const [
    ('wlButte', -43.0, 40.0),
    ('wlMound', 42.0, 41.0),
    ('wlMound', -43.5, 3.0),
    ('wlStones', -23.0, 42.0),
    ('wlStones', 38.0, 32.0),
    ('wlStones', 44.0, 4.0),
    ('wlDryBush', -36.0, 34.0),
    ('wlDryBush', 24.0, 42.0),
  ]) {
    put(type, x, z);
  }
  return put.d;
}
