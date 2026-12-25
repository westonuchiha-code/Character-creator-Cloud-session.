/// Two more ready-made outdoor areas, made with the outdoor editor's own
/// tools: a beach town (the lakeside edge of town, its lake a beach:
/// white sand, a wet band at the waterline, surf foam) and a small
/// snowy mountain town (35 × 35 m: a slushy street, a log cabin, a
/// house and an inn, pine hills behind, a frozen pond, snowmen and the
/// winter things about).
library;

import 'dart:math' as math;

import 'design.dart';
import 'rules.dart';
import 'town_edge_sample.dart';

/// The beach town: the lakeside edge of town with its lake made a
/// beach: a flat white sand shore 5 m wide, wet sand at the waterline
/// and surf foam on the water.
final RoomDesign beachTownSample = _beachTown();

RoomDesign _beachTown() {
  final d = townEdgeSample;
  return d.copyWith(
    name: 'Beach town',
    waters: [
      for (final w in d.waters)
        w.copyWith(
          shore: 'phSandWhite',
          beach: 5,
          wet: 1,
          foam: true,
          flat: true,
          colour: 0xFF2EA6B4,
        ),
    ],
  );
}

/// The snowy mountain town: a slushy street across the middle, a log
/// cabin, a house and an inn along its back, pine hills behind under
/// far peaks, a frozen pond in front with a snowman, and
/// the winter things about.
final RoomDesign snowTownSample = _snowTown();

RoomDesign _snowTown() {
  var d = const RoomDesign(
    name: 'Snowy mountain town',
    width: 70,
    depth: 70,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.mountains,
    sky: 0xFFA8C4E0,
    snow: 0.7,
  );
  var t = RoomTerrain.flat(d);
  double px(double x) => x + d.widthM / 2;
  double pz(double z) => z + d.depthM / 2;
  for (var i = 0; i < 5; i++) {
    for (final (x, r) in const [(-12.0, 7.0), (0.0, 6.0), (12.0, 7.0)]) {
      t = t.brush(TerrainTool.raise, px(x), pz(-16), r, 7, base: d.floor) ?? t;
    }
  }
  t = t.eroded(seed: 3);
  d = d.copyWith(terrain: () => t);
  d = repairRoom(
    d.copyWith(
      streets: const [
        RoomStreet(id: 'street1', points: [(0, 40), (69, 40)]),
      ],
      waters: const [
        RoomWater(
          id: 'pond1',
          points: [(22, 60)],
          width: 9,
          length: 5,
          depth: 0.8,
          frozen: true,
        ),
      ],
    ),
  );
  // (As many of these as the street's back has room for: the first
  // three.)
  final row = <AreaBuilding>[];
  var x = 1;
  for (final type in const [
    BuildingType.cabin,
    BuildingType.house,
    BuildingType.inn,
    BuildingType.shop,
  ]) {
    final b = type.make('building${row.length + 1}', 0, 0);
    final (cx, cz) = b.cells;
    if (x + cx > d.width - 1) break;
    row.add(b.copyWith(x: x, z: 31 - cz));
    x += cx + 2;
  }
  d = repairRoom(d.copyWith(buildings: row));
  final rnd = math.Random(7);
  void put(String type, double x, double z, [int turn = 0]) {
    for (var i = 0; i < 8; i++) {
      final ox = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 1.6 * i;
      final oz = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 1.6 * i;
      final cx = (px(x + ox) / RoomDesign.cell).floor();
      final cz = (pz(z + oz) / RoomDesign.cell).floor();
      final (next, _) = placeObject(d, type, cx, cz, turn);
      if (next != null) {
        d = next;
        return;
      }
    }
  }

  for (var i = 0; i < 14; i++) {
    put(
      'ntTreePine',
      -16 + rnd.nextDouble() * 32,
      -16.5 + (rnd.nextDouble() - 0.5) * 3,
    );
  }
  for (final (x, z) in const [(-15.0, 13.0), (15.0, 14.0), (-4.0, 16.0)]) {
    put('ntTreePine', x, z);
  }
  for (final (x, z) in const [(-12.0, 6.6), (0.0, 6.6), (12.0, 6.6)]) {
    put('sfLampPost', x, z);
  }
  put('wnSnowman', -14, 11.5);
  put('wnSnowKid', -12.8, 13);
  put('wnSled', -0.5, 10.5, 1);
  put('wnFirewood', -11.5, -3.6);
  put('wnStovePipe', -14.5, -2.5);
  put('wnSkiRack', 6.5, 6.4);
  put('wnStringLights', -3, 7.2);
  put('wnDriftBank', 12, 10.5);
  put('wnDrift', 5, 14);
  put('wnLogPile', 14.5, 16);
  put('wnSnowmanBig', 9, 12.5, 3);
  return d;
}
