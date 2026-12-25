/// The lakeside edge of town: a ready-made outdoor area (50 × 50 m)
/// where a small town meets the wild, as the world's hubs do (a street
/// of mixed buildings with the hills and a lake right behind and before
/// them). Made with the outdoor editor's own tools: a town street with
/// pavements across the middle; along its back a row of different
/// buildings (a house with a dome, a corner shop, walk-up flats, a
/// garage, an adobe house), each on its own level pad; behind them
/// wooded hills; in front a lake with a sand shore in the low ground, a
/// worn dirt path down to it from the pavement, meadow drifts, groves,
/// bushes, rocks and flowers placed with the nature set (nothing stands
/// in a doorway: rules.dart keeps them clear).
library;

import 'dart:math' as math;

import 'design.dart';
import 'road_furniture.dart';
import 'rules.dart';

/// The lakeside edge of town (see the library comment).
final RoomDesign townEdgeSample = _townEdge();

RoomDesign _townEdge() {
  var d = const RoomDesign(
    name: 'Lakeside edge of town',
    width: 100,
    depth: 100,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.hills,
    sky: 0xFF8CC0EC,
  );
  var t = RoomTerrain.flat(d);
  final rnd = math.Random(11);
  double px(double x) => x + d.widthM / 2;
  double pz(double z) => z + d.depthM / 2;
  void dab(
    TerrainTool tool,
    double x,
    double z,
    double r,
    int k, {
    String? ground,
  }) {
    t = t.brush(tool, px(x), pz(z), r, k, ground: ground, base: d.floor) ?? t;
  }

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

  // ---- The land: wooded hills behind the town, rising to the back
  // corners; the town's shelf gently rolling; the low ground in front,
  // where the lake lies, with a rise to its right.
  for (var i = 0; i < 4; i++) {
    stroke(
      TerrainTool.raise,
      const [(-26.0, -21.0), (-12.0, -23.0), (2.0, -20.5), (16.0, -23.0)],
      8,
      6,
      wobble: 2,
    );
  }
  for (var i = 0; i < 5; i++) {
    dab(TerrainTool.raise, -22, -20, 7, 8);
    dab(TerrainTool.raise, 22, -18, 8, 8);
  }
  for (var i = 0; i < 3; i++) {
    dab(TerrainTool.raise, 20, 20, 7, 7);
    dab(TerrainTool.raise, 24, 12, 5, 6);
  }
  for (var i = 0; i < 2; i++) {
    dab(TerrainTool.lower, -11, 19, 8, 5);
    dab(TerrainTool.lower, 0, 22, 6, 3);
  }
  for (var i = 0; i < 50; i++) {
    dab(
      rnd.nextBool() ? TerrainTool.raise : TerrainTool.lower,
      rnd.nextDouble() * 50 - 25,
      rnd.nextDouble() * 50 - 25,
      2 + rnd.nextDouble() * 3,
      1,
    );
  }
  for (final (x, z) in const [(-12.0, -12.0), (10.0, -12.0), (8.0, 18.0)]) {
    dab(TerrainTool.smooth, x, z, 9, 6);
  }
  t = t.eroded(seed: 5);

  // ---- The paint: meadow drifts on the hills and the rise, bare earth
  // under the woods, a worn path from the pavement down to the shore.
  for (final (x, z, r, k) in const [
    (-20.0, -18.0, 8.0, 6),
    (18.0, -17.0, 8.0, 6),
    (0.0, -20.0, 6.0, 5),
    (20.0, 18.0, 7.0, 6),
    (8.0, 20.0, 4.0, 4),
    (-22.0, 22.0, 4.0, 4),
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
  for (final (x, z) in const [(-17.0, -22.0), (14.0, -22.0), (-3.0, -22.0)]) {
    dab(TerrainTool.paint, x, z, 4, 3, ground: 'phDirt');
  }
  const path = [(-5.0, 14.0), (-6.5, 16.0), (-8.5, 17.5)];
  stroke(TerrainTool.paint, path, 2.0, 3, ground: 'phDirt', wobble: 0.8);
  stroke(TerrainTool.paint, path, 1.1, 8, ground: 'phDirt', wobble: 0.4);
  d = d.copyWith(terrain: () => t);

  // ---- The street across the middle, and the lake in front.
  d = repairRoom(
    d.copyWith(
      streets: const [
        RoomStreet(id: 'street1', points: [(0, 66), (99, 66)]),
      ],
      waters: const [
        RoomWater(
          id: 'lake1',
          points: [(26, 88)],
          width: 15,
          length: 9,
          depth: 1.4,
          shore: 'phSand',
          beach: 2,
        ),
      ],
    ),
  );

  // ---- The buildings: one row along the street's back pavement, each
  // its own type, a gap between them.
  final row = <AreaBuilding>[];
  var x = 1;
  for (final (type, gap) in const [
    (BuildingType.domeHouse, 2),
    (BuildingType.shop, 2),
    (BuildingType.flats, 2),
    (BuildingType.garage, 2),
    (BuildingType.adobe, 0),
  ]) {
    final b = type.make('building${row.length + 1}', 0, 0);
    final (cx, cz) = b.cells;
    if (x + cx > d.width - 2) break;
    // (Its front at the pavement's back edge.)
    row.add(b.copyWith(x: x, z: 55 - cz));
    x += cx + gap;
  }
  d = repairRoom(d.copyWith(buildings: row));

  // ---- The things.
  (int, int) cellOf(double x, double z) => (
    ((x + d.widthM / 2) / RoomDesign.cell).floor(),
    ((z + d.depthM / 2) / RoomDesign.cell).floor(),
  );
  bool put(
    String type,
    double x,
    double z, {
    double spread = 1.2,
    double dry = 0.8,
  }) {
    for (var i = 0; i < 6; i++) {
      final ox = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 2 * spread * i;
      final oz = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 2 * spread * i;
      final (cx, cz) = cellOf(x + ox, z + oz);
      // (Not in the water, nor on the street.)
      final (wx, wz) = d.cellCentre(cx, cz);
      if (waterEdge(d, wx, wz).$1 < dry) continue;
      if (d.streets.isNotEmpty && streetNetOf(d).paved(wx, wz) < 0.5) {
        continue;
      }
      final (next, _) = placeObject(d, type, cx, cz, rnd.nextInt(4));
      if (next != null) {
        d = next;
        if (type == 'ntTreeSpread' || type == 'ntTreeTall') {
          d = d.withObject(d.objects.last.copyWith(colourway: () => 'summer'));
        }
        return true;
      }
    }
    return false;
  }

  T pick<T>(List<T> l) => l[rnd.nextInt(l.length)];
  // The wooded hills behind the town: pines and cypresses in stands,
  // round trees lower down.
  for (final (x, z, n) in const [
    (-22.0, -22.0, 4),
    (-14.0, -22.5, 3),
    (-5.0, -21.0, 2),
    (6.0, -22.0, 3),
    (15.0, -21.5, 4),
    (22.0, -19.0, 3),
  ]) {
    for (var i = 0; i < n; i++) {
      put(
        pick(['ntTreePine', 'ntTreePine', 'ntTreeCypress']),
        x + (rnd.nextDouble() - 0.5) * 5,
        z + (rnd.nextDouble() - 0.5) * 3,
        spread: 0.8,
      );
    }
  }
  for (final (x, z) in const [
    (-18.0, -14.0),
    (-9.0, -15.0),
    (3.0, -15.5),
    (12.0, -14.0),
    (21.0, -12.0),
  ]) {
    put(pick(['ntTreeRound', 'ntTreeTall', 'ntTreeSpread']), x, z);
  }
  // Round the lake and on the rise: a big tree by the water, a few
  // others, bushes, reeds at the water's edge.
  put('ntTreeSpread', -20.0, 14.5);
  for (final (x, z) in const [
    (-2.0, 21.0),
    (19.0, 19.0),
    (22.0, 23.0),
    (14.5, 22.5),
    (-23.0, 23.0),
  ]) {
    put(pick(['ntTreeRound', 'ntTreeTall', 'ntTreePine']), x, z);
  }
  for (final (x, z) in const [
    (-17.0, 21.5),
    (-3.5, 17.5),
    (6.0, 16.5),
    (11.0, 19.0),
    (24.0, 17.0),
    (-23.5, 16.0),
    (17.0, -16.0),
    (-12.0, -18.0),
    (8.0, -18.5),
  ]) {
    put(pick(['ntBushRound', 'ntBushWide', 'ntBushBerry', 'ntBushCone']), x, z);
  }
  for (final (type, x, z) in const [
    ('ntRockBoulder', -1.0, 15.5),
    ('ntRockSmall', -16.0, 16.0),
    ('ntRockFlat', -4.0, 23.5),
    ('ntRockMossy', 16.0, 16.5),
    ('ntRockPile', -20.0, -17.0),
    ('ntRockTall', 19.5, -21.0),
    ('ntRockSmall', 9.0, 14.5),
  ]) {
    put(type, x, z, spread: 0.6);
  }
  for (final (x, z) in const [(20.0, 15.5), (12.0, 21.0), (-21.0, 19.0)]) {
    final kind = pick(['ntDaisies', 'ntTulips', 'ntFlowerSpikes']);
    for (var i = 0; i < 4; i++) {
      put(
        kind,
        x + (rnd.nextDouble() - 0.5) * 2.5,
        z + (rnd.nextDouble() - 0.5) * 2.5,
        spread: 0.5,
      );
    }
  }
  // Grass: tufts along the path and the pavement's edge, tall grass on
  // the rise, reeds at the lake's edge.
  for (final (type, x, z) in const [
    ('ntGrassTuft', -4.0, 15.0),
    ('ntGrassTuft', -7.5, 15.0),
    ('ntGrassTuft', 3.0, 14.5),
    ('ntGrassTuft', 14.0, 14.2),
    ('ntGrassTall', 21.0, 21.0),
    ('ntGrassTall', 18.0, 13.5),
    ('ntGrassPatch', 6.0, 21.0),
    ('ntGrassPatch', -22.0, -10.0),
    ('ntReeds', -20.2, 18.5),
    ('ntReeds', -12.0, 24.2),
    ('ntReeds', -5.0, 21.5),
    ('ntFern', -16.0, -16.0),
    ('ntFern', 13.0, -17.0),
  ]) {
    // (Reeds right at the water's edge.)
    put(type, x, z, spread: 0.5, dry: type == 'ntReeds' ? 0.1 : 0.8);
  }
  // Lantern posts along both pavements, lit from dusk.
  d = lineStreet(d, 'street1', 'sfLampPost', gap: 13).$1;
  return d;
}
