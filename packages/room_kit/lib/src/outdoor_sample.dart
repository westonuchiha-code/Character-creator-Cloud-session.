/// The meadow hollow: a ready-made outdoor area (50 × 50 m) made with
/// the outdoor editor's own tools: sculpted with its brushes (a ridge of
/// pines closing the back, rolling hills to the left, a rise to the
/// right, a knoll with a big tree, a dip, the whole weathered), painted
/// with its grounds blending into each other (meadow drifts, a worn dirt
/// trail winding up from the open front to a rocky outcrop with a branch
/// off to the right, gravel round the rocks, a sandy dip), dressed with
/// the nature set in groves and drifts, and a battle set-up on the
/// trampled clearing.
library;

import 'dart:math' as math;

import 'design.dart';
import 'rules.dart';

/// The meadow hollow (see the library comment).
final RoomDesign meadowHollowSample = _meadowHollow();

RoomDesign _meadowHollow() {
  var d = const RoomDesign(
    name: 'Meadow hollow',
    width: 100,
    depth: 100,
    floor: 'grass',
    outdoor: true,
    backdrop: AreaBackdrop.woodedHills,
    sky: 0xFF9CC8E8,
  );
  var t = RoomTerrain.flat(d);
  final rnd = math.Random(7);
  // (Room-space metres to the terrain's points.)
  double px(double x) => x + d.widthM / 2;
  double pz(double z) => z + d.depthM / 2;
  void dab(
    TerrainTool tool,
    double x,
    double z,
    double r,
    int k, {
    String? ground,
    double? level,
  }) {
    t =
        t.brush(
          tool,
          px(x),
          pz(z),
          r,
          k,
          ground: ground,
          base: d.floor,
          level: level,
        ) ??
        t;
  }

  // A stroke: dabs a third of the brush apart along the points.
  void stroke(
    TerrainTool tool,
    List<(double, double)> pts,
    double r,
    int k, {
    String? ground,
    double wobble = 0,
  }) {
    for (var s = 0; s + 1 < pts.length; s++) {
      final (ax, az) = pts[s];
      final (bx, bz) = pts[s + 1];
      final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      final n = math.max(1, (len / (r / 3)).ceil());
      for (var i = 0; i < n; i++) {
        final f = i / n;
        dab(
          tool,
          ax + (bx - ax) * f + (rnd.nextDouble() - 0.5) * wobble,
          az + (bz - az) * f + (rnd.nextDouble() - 0.5) * wobble,
          r * (0.85 + rnd.nextDouble() * 0.3),
          k,
          ground: ground,
        );
      }
    }
  }

  // ---- The land.
  // The ridge closing the back, highest at the outcrop.
  const ridge = [
    (-26.0, -21.0),
    (-14.0, -22.5),
    (-4.0, -20.5),
    (8.0, -22.0),
    (18.0, -20.0),
    (26.0, -22.0),
  ];
  for (var i = 0; i < 2; i++) {
    stroke(TerrainTool.raise, ridge, 7, 6, wobble: 2);
  }
  dab(TerrainTool.raise, -8, -20, 5, 6);
  // Rolling hills on the left, a long low rise on the right.
  for (var i = 0; i < 3; i++) {
    dab(TerrainTool.raise, -21, -6, 8, 8);
    dab(TerrainTool.raise, -20, 11, 6, 7);
  }
  dab(TerrainTool.raise, -24, 20, 6, 8);
  for (var i = 0; i < 2; i++) {
    stroke(
      TerrainTool.raise,
      const [(22.0, -15.0), (21.0, -2.0), (23.0, 12.0), (20.0, 24.0)],
      7,
      6,
      wobble: 2,
    );
  }
  // A mound by the way in, the knoll, the dip.
  dab(TerrainTool.raise, -12, 20, 5, 7);
  dab(TerrainTool.raise, 15, 20, 6, 6);
  for (var i = 0; i < 2; i++) {
    dab(TerrainTool.raise, -6, 4, 5, 6);
  }
  for (var i = 0; i < 2; i++) {
    dab(TerrainTool.lower, 11, 7, 5, 4);
  }
  // Small rises and falls everywhere: no ground is ever quite level.
  for (var i = 0; i < 70; i++) {
    dab(
      rnd.nextBool() ? TerrainTool.raise : TerrainTool.lower,
      rnd.nextDouble() * 50 - 25,
      rnd.nextDouble() * 50 - 25,
      2 + rnd.nextDouble() * 3,
      1 + rnd.nextInt(2),
    );
  }
  for (final (x, z) in const [
    (-14.0, -10.0),
    (8.0, -12.0),
    (-16.0, 8.0),
    (14.0, 4.0),
    (0.0, 16.0),
    (-2.0, -2.0),
  ]) {
    dab(TerrainTool.smooth, x, z, 10, 6);
  }
  t = t.eroded(seed: 3);
  // The clearing (the battle's ground) and the trail's bed, levelled a
  // little, as feet wear it.
  for (var i = 0; i < 2; i++) {
    dab(TerrainTool.flatten, 5, -5, 4.5, 7);
  }
  const trail = [
    (2.0, 25.0),
    (0.5, 18.0),
    (-3.0, 11.0),
    (-1.5, 5.0),
    (3.0, 0.0),
    (5.0, -5.0),
    (2.0, -11.0),
    (-4.0, -15.5),
    (-7.5, -18.0),
  ];
  const branch = [
    (3.0, 0.0),
    (9.5, -1.0),
    (15.0, -6.0),
    (20.0, -7.5),
    (26.0, -9.0),
  ];
  stroke(TerrainTool.smooth, trail, 2.5, 5);
  stroke(TerrainTool.smooth, branch, 2.5, 5);

  // ---- The paint.
  // Meadow in drifts: thick on the hills, thin and broken on the flat.
  for (final (x, z, r, k) in const [
    (-21.0, -6.0, 9.0, 7),
    (-20.0, 12.0, 7.0, 6),
    (-12.0, 20.0, 6.0, 6),
    (22.0, -4.0, 8.0, 5),
    (21.0, 14.0, 7.0, 6),
    (15.0, 20.0, 5.0, 5),
    (-6.0, 4.0, 4.0, 4),
    (10.0, -16.0, 6.0, 5),
    (-16.0, -16.0, 6.0, 5),
  ]) {
    for (var i = 0; i < 3; i++) {
      dab(
        TerrainTool.paint,
        x + (rnd.nextDouble() - 0.5) * r,
        z + (rnd.nextDouble() - 0.5) * r,
        r * (0.5 + rnd.nextDouble() * 0.5),
        k,
        ground: 'phMeadow',
      );
    }
  }
  for (var i = 0; i < 30; i++) {
    dab(
      TerrainTool.paint,
      rnd.nextDouble() * 46 - 23,
      rnd.nextDouble() * 46 - 23,
      1.5 + rnd.nextDouble() * 2.5,
      3 + rnd.nextInt(3),
      ground: 'phMeadow',
    );
  }
  // The trail: a worn bed, its shoulders frayed, wider where it bends.
  stroke(TerrainTool.paint, trail, 2.4, 3, ground: 'phDirt', wobble: 1.2);
  stroke(TerrainTool.paint, branch, 2.2, 3, ground: 'phDirt', wobble: 1.2);
  stroke(TerrainTool.paint, trail, 1.3, 9, ground: 'phDirt', wobble: 0.5);
  stroke(TerrainTool.paint, branch, 1.1, 9, ground: 'phDirt', wobble: 0.5);
  // The clearing trampled: dirt showing through the grass.
  for (var i = 0; i < 6; i++) {
    dab(
      TerrainTool.paint,
      5 + (rnd.nextDouble() - 0.5) * 6,
      -5 + (rnd.nextDouble() - 0.5) * 5,
      1.5 + rnd.nextDouble() * 1.5,
      4,
      ground: 'phDirt',
    );
  }
  // Gravel spilled round the outcrop and under the ridge's rocks; a dry
  // sandy floor to the dip.
  dab(TerrainTool.paint, -8, -18, 3, 6, ground: 'phGravel');
  dab(TerrainTool.paint, -5, -17, 2, 4, ground: 'phGravel');
  dab(TerrainTool.paint, -11, -17.5, 1.8, 4, ground: 'phGravel');
  dab(TerrainTool.paint, -19, -1, 2.5, 4, ground: 'phGravel');
  dab(TerrainTool.paint, 11, 7, 3, 6, ground: 'phSand');
  dab(TerrainTool.paint, 12.5, 8.5, 2, 4, ground: 'phSand');
  // Bare earth under the groves.
  for (final (x, z) in const [(-20.0, 2.0), (-17.0, -12.0), (20.0, -12.0)]) {
    dab(TerrainTool.paint, x, z, 3.5, 2, ground: 'phDirt');
  }
  d = d.copyWith(terrain: () => t);

  // ---- The things.
  (int, int) cellOf(double x, double z) => (
    ((x + d.widthM / 2) / RoomDesign.cell).floor(),
    ((z + d.depthM / 2) / RoomDesign.cell).floor(),
  );
  // Places [type] near ([x], [z]) (metres), a few tries a little way off
  // if it does not fit there; false if none did.
  bool put(
    String type,
    double x,
    double z, {
    double spread = 1.2,
    String? colourway,
  }) {
    for (var i = 0; i < 6; i++) {
      final ox = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 2 * spread * i;
      final oz = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 2 * spread * i;
      final (cx, cz) = cellOf(x + ox, z + oz);
      final (next, _) = placeObject(d, type, cx, cz, rnd.nextInt(4));
      if (next != null) {
        d = next;
        // (One season: the trees whose own look is blossom or gold in
        // summer green, unless asked for their own ('').)
        final way =
            colourway ??
            (type == 'ntTreeSpread' || type == 'ntTreeTall' ? 'summer' : '');
        if (way.isNotEmpty) {
          d = d.withObject(d.objects.last.copyWith(colourway: () => way));
        }
        return true;
      }
    }
    return false;
  }

  T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];
  // The landmark: one great tree on the knoll.
  put('ntTreeSpread', -6, 3.5);
  // Pines on the ridge in stands of a few, some down its slope, gaps
  // between them (and where the trail climbs to the rocks).
  for (final (x, z, n) in const [
    (-22.0, -21.0, 4),
    (-15.5, -22.5, 3),
    (-1.0, -21.5, 2),
    (5.5, -20.5, 4),
    (13.0, -22.5, 3),
    (21.0, -20.0, 4),
    (-18.0, -17.5, 1),
    (9.0, -17.5, 1),
  ]) {
    for (var i = 0; i < n; i++) {
      put(
        pick(['ntTreePine', 'ntTreePine', 'ntTreeCypress', 'ntTreePine']),
        x + (rnd.nextDouble() - 0.5) * 5,
        z + (rnd.nextDouble() - 0.5) * 3.5,
        spread: 0.8,
      );
    }
  }
  // The left grove and the right's scattered trees.
  for (final (x, z) in const [
    (-22.0, -9.0),
    (-18.5, -3.0),
    (-22.5, 2.5),
    (-17.5, 6.5),
    (-21.5, 12.5),
    (-16.0, -13.5),
    (-23.0, 21.0),
  ]) {
    put(
      pick(['ntTreeRound', 'ntTreeSpread', 'ntTreeTall', 'ntTreeRound']),
      x,
      z,
    );
  }
  for (final (x, z) in const [
    (20.5, -13.0),
    (22.5, 2.0),
    (19.0, 12.0),
    (23.0, 21.5),
    (12.0, -18.0),
  ]) {
    put(pick(['ntTreeRound', 'ntTreeTall', 'ntTreePine']), x, z);
  }
  // (One tree in blossom by the way in.)
  put('ntTreeSpread', 16, 20, colourway: '');
  // Bushes at the groves' edges and by the trail's bends.
  for (final (x, z) in const [
    (-15.5, -7.0),
    (-14.0, 1.0),
    (-13.5, 9.5),
    (-12.5, -12.0),
    (-17.0, 16.0),
    (17.0, -10.0),
    (18.0, 5.0),
    (16.0, 9.5),
    (-9.0, 19.0),
    (13.0, 17.0),
    (-10.0, -15.5),
    (6.5, -16.0),
    (-2.0, 8.0),
    (6.0, 2.5),
    (19.5, 18.0),
    (-24.0, -15.0),
    (24.0, -18.0),
    (-4.0, 22.5),
  ]) {
    put(
      pick([
        'ntBushRound',
        'ntBushWide',
        'ntBushBerry',
        'ntBushRound',
        'ntBushCone',
      ]),
      x,
      z,
    );
  }
  // The outcrop, and rocks at the hills' feet and along the trail.
  for (final (type, x, z) in const [
    ('ntRockTall', -8.5, -20.5),
    ('ntRockBoulder', -6.0, -19.0),
    ('ntRockMossy', -10.5, -19.0),
    ('ntRockPile', -7.0, -17.0),
    ('ntRockSmall', -4.5, -18.0),
    ('ntRockSmall', -11.5, -17.0),
    ('ntRockBoulder', -18.0, 0.5),
    ('ntRockFlat', -15.0, 13.0),
    ('ntRockMossy', 17.5, -2.0),
    ('ntRockSmall', 1.5, 13.0),
    ('ntRockSmall', -4.5, 7.5),
    ('ntRockFlat', 9.0, -9.0),
    ('ntRockSmall', 13.0, -4.0),
    ('ntRockBoulder', 13.5, 4.5),
    ('ntRockPile', 21.0, 8.0),
    ('ntRockSmall', 3.5, 21.0),
    ('ntRockMossy', -20.5, 17.5),
  ]) {
    put(type, x, z, spread: 0.6);
  }
  // Flowers in drifts: a few of one kind close together.
  for (final (x, z) in const [
    (-19.0, -6.0),
    (-20.0, 9.5),
    (-11.0, 21.5),
    (21.0, -5.0),
    (20.5, 15.0),
    (14.0, 22.0),
    (9.0, -15.0),
    (-15.0, -17.0),
    (-8.0, 6.5),
    (2.0, 7.0),
    (-3.0, 17.0),
    (11.5, -9.5),
  ]) {
    final kind = pick([
      'ntDaisies',
      'ntTulips',
      'ntFlowerSpikes',
      'ntDaisies',
      'ntFlowerMound',
    ]);
    for (var i = 0; i < 5; i++) {
      put(
        kind,
        x + (rnd.nextDouble() - 0.5) * 3,
        z + (rnd.nextDouble() - 0.5) * 3,
        spread: 0.5,
      );
    }
  }
  for (final (x, z) in const [(19.0, 0.0), (20.0, -1.5), (18.5, -0.5)]) {
    put('ntSunflower', x, z, spread: 0.5);
  }
  // Grass: tufts along the trail's edges, tall grass at the hills' feet,
  // ferns under the grove, reeds in the dip.
  for (final (x, z) in const [
    (3.5, 22.0),
    (-1.5, 15.0),
    (-5.0, 11.0),
    (0.5, 3.0),
    (6.5, -1.5),
    (7.5, -7.5),
    (0.0, -10.0),
    (-6.5, -13.5),
    (7.5, -2.5),
    (13.0, -7.0),
    (18.0, -9.0),
    (-1.0, 20.0),
    (4.0, -12.5),
  ]) {
    put(
      pick(['ntGrassTuft', 'ntGrassTuft', 'ntGrassPatch']),
      x,
      z,
      spread: 0.6,
    );
  }
  for (final (x, z) in const [
    (-16.5, -4.0),
    (-15.5, 5.0),
    (16.0, -6.5),
    (17.5, 7.0),
    (-10.0, 16.5),
    (10.0, 19.0),
    (-14.0, -9.5),
    (14.5, -14.5),
  ]) {
    put('ntGrassTall', x, z);
  }
  for (final (x, z) in const [
    (-20.0, -2.0),
    (-19.5, 5.0),
    (-21.0, -12.0),
    (-18.5, 14.5),
    (21.0, -9.5),
  ]) {
    put('ntFern', x, z);
  }
  for (final (x, z) in const [
    (10.0, 9.0),
    (12.0, 9.5),
    (13.0, 7.0),
    (9.0, 5.0),
  ]) {
    put('ntReeds', x, z, spread: 0.5);
  }
  // Clumps on the open grass: a few tufts or stones together, never one
  // here and one there.
  for (var i = 0; i < 9 && d.objects.length < d.objectCap - 6; i++) {
    final x = rnd.nextDouble() * 40 - 20, z = rnd.nextDouble() * 36 - 18;
    final kind = pick(['ntGrassTuft', 'ntGrassTuft', 'ntRockSmall']);
    for (var k = 0; k < 3 + rnd.nextInt(3); k++) {
      put(
        kind,
        x + (rnd.nextDouble() - 0.5) * 2.4,
        z + (rnd.nextDouble() - 0.5) * 2.4,
        spread: 0.4,
      );
    }
  }

  // ---- The battle: the party at the trail's side of the clearing, the
  // enemies across it, the ridge behind them.
  return d.copyWith(
    battle: () => const RoomBattle(
      party: [
        BattleSpot(2.4, -2.6),
        BattleSpot(3.9, -2.3),
        BattleSpot(5.4, -2.3),
        BattleSpot(6.9, -2.6),
      ],
      enemies: [
        BattleSpot(2.9, -7.6),
        BattleSpot(4.9, -8.0),
        BattleSpot(6.9, -7.6),
      ],
    ),
  );
}
