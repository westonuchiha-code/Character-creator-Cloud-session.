/// The scrapyard: a ready-made boss battle place (64 × 64 m), made with
/// the outdoor editor's own tools and the things the yards, the track,
/// the garage and the street already have.
///
/// A chain-link fence shuts the yard in, its way in open at the front.
/// A worn asphalt pad lies in the middle of the dirt (the battle's
/// ground: a boss the size of a house has room to walk, slam and be
/// knocked back on it). Round it and high behind it: heaps of scrapped
/// car parts (the Car Creator's own doors, bonnets, wings and wheels),
/// stacks of old tyres over a person's head, piles of doors and bonnets,
/// junk rolled off them at their feet, six wrecked cars (whole Car Creator
/// cars, [PlacedObject.car]). Beyond: shipping containers down
/// both sides, the gantry crane over the back of the pad, tanks and a
/// chimney, a press and its conveyor, an engine hoist and a tyre
/// changer, pipe runs, floodlight masts at the pad's corners (lit from
/// dusk), barricades and cones at the way in.
/// The ground is wet after rain (its puddles and dry look are both in
/// the export: the game picks).
///
/// The battle: the party in a row inside the way in, one enemy spot
/// across the pad under the crane, the camera back and to one side far
/// enough to have a nine-metre boss whole.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'catalogue.dart';
import 'colourways.dart';
import 'design.dart';
import 'rules.dart';
import 'yard_wrecks.g.dart';

/// The scrapyard (see the library comment).
final RoomDesign junkyardSample = _scrapyard();

/// Where the wrecked cars stand in [junkyardSample]: (x, z) in
/// room-space metres (the area's middle 0, 0) and the way it faces
/// (degrees about y, 0 faces +z; [yardWrecks] in the same order, whole
/// Car Creator designs). Each has 2 m clear round its middle, along
/// the containers, by the press and at the back, none within 9 m of the
/// boss's spot.
const junkyardWreckSpots = <(double, double, int)>[
  (-19.7, -10, 0),
  (20.3, -6.5, 180),
  (-19, 9.8, 270),
  (19, 11.5, 180),
  (1.5, -25, 90),
  (-11, 22, 90),
];

/// The heaps of scrap (metres from the back left corner): (type, x, z,
/// quarter turns).
const _heaps = <(String, double, double, int)>[
  ('spHeapBig', 25.0, 6.0, 0),
  ('spHeapBig', 40.5, 6.0, 0),
  ('spHeapBig', 19.5, 12.8, 0),
  ('spHeapBig', 45.0, 13.0, 0),
  ('spHeapBig', 18.5, 29.5, 1),
  ('spHeapBig', 46.0, 33.5, 1),
  ('spHeap', 12.8, 31.0, 0),
  ('spHeap', 12.8, 36.0, 0),
  ('spHeap', 51.4, 31.5, 0),
  ('spHeap', 51.4, 36.5, 0),
  ('spHeap', 14.4, 50.6, 0),
  ('spHeap', 50.0, 51.0, 0),
];

/// Why things were not placed (for the sheet tool).
final _missed = <String, String>{};

/// What [junkyardSample] could not place, by type.
Map<String, String> get junkyardSampleMissed => _missed;

RoomDesign _scrapyard() {
  var d = const RoomDesign(
    name: 'The scrapyard',
    width: 128,
    depth: 128,
    floor: 'phDirt',
    outdoor: true,
    sky: 0xFF9FC4DE,
    skyFade: SkyFade(0xFFE8D8B8),
    backdrop: AreaBackdrop.skyline,
    wet: 1,
  );
  const mid = 32.0;
  // ---- The ground: the asphalt pad, gravel and bare earth round it,
  // litter drifted against the fence.
  var t = RoomTerrain.flat(d);
  final rnd = math.Random(23);
  void paint(double x, double z, double r, int k, String ground) {
    t =
        t.brush(TerrainTool.paint, x, z, r, k, ground: ground, base: d.floor) ??
        t;
  }

  for (var i = 0; i < 5; i++) {
    paint(mid, mid - 1, 13.5 - i * 1.5, 4, 'phAsphalt');
  }
  for (var i = 0; i < 14; i++) {
    final a = i / 14 * math.pi * 2 + rnd.nextDouble() * 0.3;
    paint(
      mid + math.cos(a) * (12 + rnd.nextDouble() * 3),
      mid - 1 + math.sin(a) * (12 + rnd.nextDouble() * 3),
      2.5 + rnd.nextDouble() * 2,
      3 + rnd.nextInt(3),
      i.isEven ? 'phGravel' : 'phAsphaltGrey',
    );
  }
  for (var i = 0; i < 22; i++) {
    paint(
      4 + rnd.nextDouble() * 56,
      4 + rnd.nextDouble() * 56,
      2 + rnd.nextDouble() * 3,
      2 + rnd.nextInt(3),
      i % 3 == 0 ? 'phEarth' : 'phGravel',
    );
  }
  for (var i = 0; i < 28; i++) {
    final along = 3 + rnd.nextDouble() * 58, off = 2.5 + rnd.nextDouble() * 2;
    final (x, z) = switch (i % 4) {
      0 => (along, off),
      1 => (along, 64 - off),
      2 => (off, along),
      _ => (64 - off, along),
    };
    paint(x, z, 2.2, 4, i.isEven ? 'phLitter' : 'phGrass');
  }
  // (The way in: a gravel track from the gate onto the pad.)
  for (var z = 46.0; z < 63; z += 2.5) {
    paint(mid, z, 3.2, 5, 'phGravel');
  }

  d = d.copyWith(
    terrain: () => t,
    fenceRuns: const [
      // (Round the yard, open at the front between the two runs.)
      RoomFence(
        id: 'yardLeft',
        kind: FenceKind.chain,
        points: [(54, 124), (4, 124), (4, 4), (64, 4)],
        gate: false,
      ),
      RoomFence(
        id: 'yardRight',
        kind: FenceKind.chain,
        points: [(64, 4), (124, 4), (124, 124), (74, 124)],
        gate: false,
      ),
    ],
  );

  // ---- The things (metres from the back left corner, each one's
  // middle).
  bool put(
    String type,
    double x,
    double z,
    int turn, [
    String? colourway,
    bool must = true,
  ]) {
    final (fw, fd) = roomObjectType(type)!.footprint(turn);
    final (next, why) = placeObject(
      d,
      type,
      (x / RoomDesign.cell - fw / 2).round(),
      (z / RoomDesign.cell - fd / 2).round(),
      turn,
    );
    if (next == null) {
      if (!must) return false;
      _missed[type] = '${_missed[type] ?? ''} ($x, $z) $why';
      return false;
    }
    d = next;
    if (colourway != null) {
      // (One it does not have would quietly show as its plain look.)
      final ways = colourwaysOf(roomObjectType(type)!);
      if (!ways.any((w) => w.id == colourway)) {
        _missed[type] = '${_missed[type] ?? ''} no colourway $colourway';
      }
      d = d.withObject(d.objects.last.copyWith(colourway: () => colourway));
    }
    return true;
  }

  // The gantry crane over the back of the pad, the boss under it.
  put('inCrane', mid, 13, 0, 'safety');

  // Containers: a row along the back, rows down both sides.
  const ways = ['teal', null, 'lemon', 'bubblegum', 'cobalt'];
  var n = 0;
  for (final (x, z, turn) in const [
    (8.5, 6.5, 1),
    (15.5, 6.5, 1),
    (48.5, 6.5, 1),
    (55.5, 6.5, 1),
    (6.0, 22.0, 0),
    (9.0, 22.0, 0),
    (6.0, 30.0, 0),
    (6.0, 38.0, 0),
    (9.0, 38.0, 0),
    (6.0, 47.0, 0),
    (58.0, 22.0, 0),
    (55.0, 22.0, 0),
    (58.0, 30.0, 0),
    (58.0, 38.0, 0),
    (58.0, 46.0, 0),
    (55.0, 46.0, 0),
    (9.0, 30.0, 0),
    (9.0, 47.0, 0),
    (55.0, 30.0, 0),
    (55.0, 38.0, 0),
    (12.0, 54.0, 1),
    (52.0, 55.0, 1),
  ]) {
    put('inContainer', x, z, turn, ways[n++ % ways.length]);
  }

  // Tanks and a chimney behind the back row, pipes along the fence.
  put('inChimney', 6, 13.5, 0, 'brick');
  put('inTank', 57.5, 13.5, 0, 'coral');
  put('inTank', 51, 13.5, 0, 'galvanised');
  put('inPipeRun', 12, 57.5, 0, 'rusty');
  put('inPipeRun', 17, 57.5, 0, 'rusty');
  put('inPipeRun', 47, 57.5, 0, 'aqua');
  put('inPipeRun', 52, 57.5, 0, 'rusty');

  // The scrap itself: heaps of car parts high along the back and round
  // the pad, stacks of old tyres and piles of doors and bonnets by each,
  // clear ground between them.
  const heapWays = [null, 'grape', 'rusted', 'cobalt'];
  var h = 0;
  for (final (type, x, z, turn) in _heaps) {
    put(type, x, z, turn, heapWays[h++ % heapWays.length]);
  }
  for (final (x, z, turn) in const [
    (22.6, 17.2, 0),
    (41.4, 17.4, 0),
    (23.0, 31.0, 0),
    (22.8, 28.4, 0),
    (41.8, 35.4, 0),
    (41.8, 32.8, 0),
    (15.4, 47.0, 0),
  ]) {
    put('spTyres', x, z, turn, turn == 0 && x > 40 ? 'dusty' : null);
  }
  for (final (x, z, turn, way) in const [
    (22.9, 19.8, 1, 'cobalt'),
    (41.4, 20.0, 1, null),
    (22.6, 35.6, 1, null),
    (41.6, 28.8, 1, 'grape'),
    (47.4, 41.0, 0, 'rusted'),
  ]) {
    put('spPanels', x, z, turn, way);
  }
  // Tyre walls each side of the way onto the pad.
  const wallWays = [null, 'bare', 'yellowBlack', 'bare', 'blueWhite'];
  var w = 0;
  for (final deg in const [40, 54, 68, 292, 306, 320]) {
    // (0 degrees: toward the front.)
    final r = deg * math.pi / 180;
    put(
      'tkTyreWall',
      mid + math.sin(r) * 17.5,
      mid - 1 + math.cos(r) * 17.5,
      math.sin(r).abs() > 0.7 ? 1 : 0,
      wallWays[w++ % wallWays.length],
      false,
    );
  }

  // The press and its conveyor, the hoist and the tyre changer.
  put('dgPress', 14.5, 17, 0, 'rustSky');
  put('dgConveyor', 17.5, 17, 0, 'rustSky');
  put('gtHoist', 49.5, 19.5, 0, 'yellow');
  put('gtTyreChanger', 47.0, 19.4, 0, 'teal');
  put('gtOilDrain', 51.5, 17.5, 0, 'red');

  // Barrels, crates and pallets in clumps.
  const barrels = [null, 'rusty', 'yellow', 'toxic', 'blue'];
  var b = 0;
  for (final (x, z) in const [
    (20.4, 17.4),
    (20.2, 18.8),
    (21.4, 19.0),
    (44.0, 17.4),
    (45.2, 17.2),
    (11.6, 45.8),
    (12.7, 46.3),
    (46.4, 52.2),
    (47.2, 53.0),
    (46.2, 53.8),
  ]) {
    put('tkBarrel', x, z, 0, barrels[b++ % barrels.length]);
  }
  for (final (x, z, way) in const [
    (11.4, 50.4, null),
    (17.8, 50.0, 'old'),
    (17.6, 51.8, 'painted'),
    (49.5, 39.5, 'red'),
    (50.7, 39.7, null),
    (30.8, 8.6, 'old'),
  ]) {
    put('tkCrate', x, z, 0, way);
  }
  for (final (x, z, way) in const [
    (12.0, 26.0, null),
    (49.0, 45.6, 'cyanNavy'),
    (20.6, 37.6, 'mustardPanel'),
  ]) {
    put('dgPallet', x, z, 0, way);
  }

  // Floodlight masts at the pad's corners (lit from dusk), poles along
  // the fence.
  for (final (x, z) in const [(19.0, 22.5), (45.0, 23.0), (15.0, 48.0)]) {
    put('inYardLight', x, z, 0, 'galvanised');
  }
  put('inYardLight', 49, 48, 0, 'galvanised');
  for (final (x, z) in const [(4.0, 4.0), (4.0, 58.0), (60.0, 4.0)]) {
    put('sfUtilityPole', x, z, 0, 'tar');
  }
  put('sfUtilityPole', 60, 58, 0, 'tar');

  // The way in: barriers, barricades, cones, bin bags.
  put('inBarrier', 25.5, 60, 0, 'hazard');
  put('inBarrier', 38.5, 60, 0, 'hazard');
  put('sfBarricade', 26, 55.5, 0, 'worn');
  put('sfBarricade', 38, 56, 0, 'yellow');
  for (final (x, z, way) in const [
    (28.5, 58.5, null),
    (35.5, 58.5, null),
    (28.0, 54.0, 'faded'),
    (36.2, 53.5, null),
    (29.0, 50.5, 'faded'),
  ]) {
    put('sfCone', x, z, 0, way);
  }
  put('sfBinBags', 23, 58.5, 0, 'grey');
  put('sfBinBags', 41.5, 59, 0, null);
  put('tkJersey', 22, 50, 0, 'raw');
  put('tkJersey', 42, 50.5, 0, 'raw');

  // What has rolled off the heaps: small things round the foot of each,
  // where there is room (never on the pad or the way in).
  const strewn = [
    ('tkBarrel', ['rusty', 'yellow', 'blue', 'toxic']),
    ('tkCrate', ['old', 'painted', 'pale']),
    ('dgPallet', ['mustardPanel', 'cyanNavy']),
    ('dgRubble', ['original', 'mustardPanel']),
    ('dgGirder', ['rustSky']),
    ('dgFallenBlocks', ['mustardPanel']),
    ('rpTrestle', ['rustSky']),
    ('sfBinBags', ['grey']),
    ('gtJackStand', ['yellow', 'orange']),
    ('tkTyreWall', ['bare']),
  ];
  final strew = math.Random(5);
  for (var i = 0; i < 170; i++) {
    final (type0, hx, hz, _) = _heaps[i % _heaps.length];
    final off = type0 == 'spHeapBig' ? 4.2 : 2.7;
    final a = strew.nextDouble() * 2 * math.pi;
    final x = hx + math.cos(a) * (off + strew.nextDouble() * 1.2),
        z = hz + math.sin(a) * (off + strew.nextDouble() * 1.2);
    if (x < 4 || z < 4 || x > 60 || z > 60) continue;
    final far = math.sqrt(math.pow(x - mid, 2) + math.pow(z - (mid - 1), 2));
    if (far < 14.5 || ((x - mid).abs() < 6 && z > mid)) continue;
    // (The spots kept for wrecked cars stay clear.)
    if (junkyardWreckSpots.any(
      (w) => math.pow(x - mid - w.$1, 2) + math.pow(z - mid - w.$2, 2) < 12.25,
    )) {
      continue;
    }
    final (type, kinds) = strewn[strew.nextInt(strewn.length)];
    final way = strew.nextInt(3) == 0
        ? null
        : kinds[strew.nextInt(kinds.length)];
    put(type, x, z, strew.nextInt(2), way, false);
  }

  // The wrecked cars, one a spot.
  for (final (i, (x, z, facing)) in junkyardWreckSpots.indexed) {
    final (type, json) = yardWrecks[i];
    final turn = facing ~/ 90;
    final (fw, fd) = roomObjectType(type)!.footprint(turn);
    final cx = ((mid + x) / RoomDesign.cell - fw / 2).round(),
        cz = ((mid + z) / RoomDesign.cell - fd / 2).round();
    final (next, why) = placeObject(
      d,
      type,
      cx,
      cz,
      turn,
      from: PlacedObject(
        id: '',
        type: type,
        x: cx,
        z: cz,
        car: (jsonDecode(json) as Map).cast<String, Object?>(),
      ),
    );
    if (next == null) {
      _missed[type] = '${_missed[type] ?? ''} ($x, $z) $why';
      continue;
    }
    d = next;
  }

  // ---- The battle and the marked spots: the party inside the way in,
  // the boss across the pad under the crane.
  return d.copyWith(
    battle: () => const RoomBattle(
      party: [
        BattleSpot(-3.6, 9),
        BattleSpot(-1.2, 9.4),
        BattleSpot(1.2, 9.4),
        BattleSpot(3.6, 9),
      ],
      enemies: [BattleSpot(0, -9)],
      camera: BattleCamera((11.5, 5, 21), (-0.5, 3.6, -4), fov: 52),
      closeCamera: BattleCamera((8.5, 3, 8), (-1, 4.6, -9), fov: 44),
      backdrop: BattleBackdrop.none,
    ),
    marks: const [
      RoomMark(MarkKind.start, 0, 29, facing: 180),
      RoomMark(MarkKind.exit, 0, 31.5, facing: 0, to: 'Yard gate'),
    ],
  );
}
