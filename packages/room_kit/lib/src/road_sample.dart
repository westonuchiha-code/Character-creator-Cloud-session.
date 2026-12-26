/// The road system's sample (master list step 10j2, step 1): a ready-made
/// small road network on a 100 × 100 m field of grass, made with the
/// street editor's own pieces, to load and change. A divided highway
/// (2 + 2 lanes 3.5 m wide, a 3 m median) runs up the right side, gains a
/// lane each way, curves right across the back and drops back to two
/// lanes each way before it leaves by the left edge; a four-lane main
/// road comes in from the left edge, curves right and narrows to two
/// lanes where it meets a town street (laid through points, as streets
/// always were) at a T. Its open ends lie on the area's edges, where the
/// next area's roads join on.
library;

import 'catalogue.dart';
import 'design.dart';
import 'road_furniture.dart';
import 'rules.dart';

/// The sample network (see the library comment).
final RoomDesign roadSample = _roadSample();

RoomDesign _roadSample() {
  const d = RoomDesign(
    name: 'Road network',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.hills,
    sky: 0xFF8CC0EC,
  );
  var design = repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: const [
        RoomStreet(
          id: 'hw',
          points: [(170, 0)],
          width: 17,
          walk: 0,
          kerb: 0.15,
          style: StreetStyle.plain,
          centre: StreetLine.none,
          edges: true,
          crossings: false,
          forward: 2,
          backward: 2,
          median: 3,
          pieces: [
            RoadPiece(length: 17),
            RoadPiece(length: 30, forward: 3, backward: 3),
            RoadPiece(kind: RoadPieceKind.curve, radius: 38, angle: 90),
            RoadPiece(length: 30, forward: 2, backward: 2),
            RoadPiece(length: 17.25),
          ],
        ),
        RoomStreet(
          id: 'main',
          points: [(0, 60)],
          heading: 90,
          width: 13,
          forward: 2,
          backward: 2,
          pieces: [
            RoadPiece(length: 18),
            RoadPiece(kind: RoadPieceKind.curve, radius: 20, angle: 90),
            RoadPiece(length: 12, forward: 1, backward: 1),
            RoadPiece(length: 3),
          ],
        ),
        RoomStreet(id: 'town', points: [(0, 130), (105, 130)]),
      ],
    ),
  );
  // Lamps along every road, lit from dusk: tall ones over the highway
  // and the main road, lantern posts on the town street's pavements.
  for (final (street, type, gap) in const [
    ('hw', 'sfLampTall', 24.0),
    ('main', 'sfLampTall', 22.0),
    ('town', 'sfLampPost', 14.0),
  ]) {
    design = lineStreet(design, street, type, gap: gap).$1;
  }
  return design;
}

/// The road system's second sample (master list step 10j2, step 2): a
/// diamond interchange on a 100 × 100 m field. A divided highway (2 + 2,
/// 3.5 m lanes, a 3 m median) runs front to back, dropping into a
/// cutting 2.6 m deep through the middle; a two-lane road crosses it
/// left to right, climbing 2.5 m on embankments to an overpass, a bridge
/// 30 m long over the highway. Four slip roads (one lane each) join
/// them: an off-ramp leaves each way of the highway before the bridge
/// and climbs to the crossing road; an on-ramp comes down from it and
/// joins each way after the bridge.
final RoomDesign interchangeSample = _interchange();

RoomDesign _interchange() {
  const d = RoomDesign(
    name: 'Interchange',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.skyline,
    sky: 0xFF8CC0EC,
  );
  final highway = const RoomStreet(
    id: 'hw',
    points: [(100, 0)],
    walk: 0,
    kerb: 0.15,
    style: StreetStyle.plain,
    centre: StreetLine.none,
    edges: true,
    crossings: false,
    pieces: [
      RoadPiece(length: 14),
      RoadPiece(length: 22, rise: -2.6),
      RoadPiece(length: 28),
      RoadPiece(length: 22, rise: 2.6),
      RoadPiece(length: 13.5),
    ],
  ).withLanes(forward: 2, backward: 2, lane: 3.5, median: 3);
  final crossing = const RoomStreet(
    id: 'cross',
    points: [(0, 100)],
    heading: 90,
    walk: 1.5,
    crossings: false,
    pieces: [
      RoadPiece(length: 35, rise: 2.5),
      RoadPiece(length: 30, bridge: true),
      RoadPiece(length: 34.5, rise: -2.5),
    ],
  ).withLanes(forward: 1, backward: 1, lane: 3.5);
  // (Each slip road: out from beside the highway, straight, back parallel
  // to it, then up to the crossing road; off-ramps turn right away from
  // it, on-ramps, laid back from where they join, left.)
  RoomStreet slip(String id, double at, bool right, SlipKind kind) {
    // (The side away from the highway: an off-ramp's right, as it
    // leaves the traffic's right; an on-ramp's left, laid against it.)
    final a = kind == SlipKind.off ? 20.0 : -20.0;
    return RoomStreet(
      id: id,
      points: const [(100, 100)],
      walk: 0,
      kerb: 0.15,
      style: StreetStyle.plain,
      centre: StreetLine.none,
      edges: true,
      crossings: false,
      slip: RoadSlip(street: 'hw', at: at, right: right, kind: kind),
      pieces: [
        RoadPiece(kind: RoadPieceKind.curve, radius: 40, angle: a),
        const RoadPiece(length: 8),
        RoadPiece(kind: RoadPieceKind.curve, radius: 40, angle: -a),
        const RoadPiece(length: 7.5),
      ],
    ).withLanes(forward: 1, backward: 0, lane: 3.75);
  }

  var design = repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: [
        highway,
        crossing,
        slip('nb_off', 6, true, SlipKind.off),
        slip('nb_on', 94, true, SlipKind.on),
        slip('sb_off', 94, false, SlipKind.off),
        slip('sb_on', 6, false, SlipKind.on),
      ],
    ),
  );
  // Each slip road climbs from the highway's height where it leaves it
  // to the crossing road's where it meets it, spread over its pieces.
  final net = StreetNet.of(design);
  final ci = net.streets.indexWhere((s) => s.id == 'cross');
  design = repairRoom(
    design.copyWith(
      streets: [
        for (final (i, s) in net.streets.indexed)
          if (s.slip == null)
            s
          else
            () {
              final (x, z, _, _) = net.frameAt(i, net.length(i));
              final up =
                  net.elevAt(ci, net.spot(ci, x, z).s) - net.elevAt(i, 0);
              final len = net.length(i);
              return s.copyWith(
                pieces: [
                  for (final p in s.pieces)
                    p.copyWith(rise: up * p.lengthM / len),
                ],
              );
            }(),
      ],
    ),
  );
  // Tall lamps along the highway and the road over it, lit from dusk.
  for (final (street, gap) in const [('hw', 24.0), ('cross', 22.0)]) {
    design = lineStreet(design, street, 'sfLampTall', gap: gap).$1;
  }
  return design;
}

/// The road system's town sample (master list step 10j2, step 3): a
/// roundabout in the middle of a 100 × 100 m field with four roads
/// joining it. Two town streets (pavements, lamps) come in from the
/// back and the right, the right one lined with buildings on paved
/// lots; a country road with guardrails both sides and utility poles
/// comes in from the left; a plain road with a guardrail on its right
/// leaves by the front, roadworks (a barricade, cones) on its verge.
/// Give-way signs stand at the approaches, a post box, hydrants and a
/// bus shelter on the pavements; the lamps are lit at night.
final RoomDesign townStreetsSample = _townStreets();

RoomDesign _townStreets() {
  const d = RoomDesign(
    name: 'Town streets',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.skyline,
    sky: 0xFF8CC0EC,
  );
  final ring = RoomStreet.roundabout(
    id: 'ring',
    x: 100,
    z: 100,
    radius: 14,
    lane: 4.5,
    walk: 2.5,
  );
  const town = RoomStreet(id: '', points: [], walk: 3, crossings: true);
  final streets = [
    ring,
    town
        .copyWith(id: 'north', points: const [(100, 0), (100, 72)])
        .withLanes(forward: 1, backward: 1, lane: 3.5),
    town
        .copyWith(id: 'east', points: const [(199, 100), (128, 100)])
        .withLanes(forward: 1, backward: 1, lane: 3.5),
    const RoomStreet(
      id: 'west',
      points: [(0, 100), (72, 100)],
      walk: 0,
      style: StreetStyle.plain,
      edges: true,
      crossings: false,
      rails: StreetRails.both,
    ).withLanes(forward: 1, backward: 1, lane: 3.5),
    const RoomStreet(
      id: 'south',
      points: [(100, 128), (100, 199)],
      walk: 1.5,
      style: StreetStyle.plain,
      edges: true,
      crossings: false,
      rails: StreetRails.right,
    ).withLanes(forward: 1, backward: 1, lane: 3.5),
  ];
  const shop = AreaBuilding(
    id: '',
    x: 0,
    z: 0,
    width: 20,
    depth: 18,
    ground: GroundFloor.shop,
    paving: 3,
    pavingFront: true,
  );
  var design = repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: streets,
      buildings: [
        shop.copyWith(id: 'b1', x: 140, z: 64, wall: WallFinish.brick),
        shop.copyWith(
          id: 'b2',
          x: 166,
          z: 64,
          width: 24,
          floors: 3,
          wall: WallFinish.tiles,
          awning: true,
        ),
        shop.copyWith(
          id: 'b3',
          x: 144,
          z: 118,
          facing: BuildingFacing.back,
          wall: WallFinish.stucco,
          ground: GroundFloor.house,
        ),
        shop.copyWith(
          id: 'b4',
          x: 170,
          z: 118,
          width: 22,
          facing: BuildingFacing.back,
          wall: WallFinish.siding,
          ground: GroundFloor.garage,
          paving: 2.5,
          pavingFront: false,
        ),
      ],
    ),
  );
  // The lamps, poles and bollards along the roads.
  for (final (street, type, gap, sides) in const [
    ('ring', 'sfLampTall', 22.0, LineSides.right),
    ('north', 'sfLampTall', 20.0, LineSides.both),
    ('east', 'sfLampPost', 14.0, LineSides.both),
    ('west', 'sfUtilityPole', 26.0, LineSides.left),
    ('west', 'sfLampTall', 26.0, LineSides.right),
    ('south', 'sfLampTall', 26.0, LineSides.left),
  ]) {
    design = lineStreet(design, street, type, gap: gap, sides: sides).$1;
  }
  // The rest, one by one (cells; turn 0 faces +z, 1 +x, 2 -z, 3 -x).
  for (final (type, x, z, turn, look) in const [
    ('sfSignPost', 109, 58, 2, 2),
    ('sfSignPost', 142, 109, 1, 2),
    ('sfSignRoad', 52, 91, 1, 2),
    ('sfSignRoad', 109, 160, 0, 1),
    ('sfPostBox', 136, 89, 0, 0),
    ('sfHydrant', 160, 111, 2, 0),
    ('sfHydrant', 108, 30, 3, 0),
    ('sfBusStop', 186, 88, 0, 0),
    ('sfBarricade', 92, 176, 1, 0),
    ('sfCone', 94, 168, 0, 0),
    ('sfCone', 94, 184, 0, 0),
    ('sfBollard', 132, 92, 0, 0),
    ('sfBollard', 132, 108, 0, 0),
  ]) {
    final (next, _) = placeObject(
      design,
      type,
      x,
      z,
      turn,
      state: {
        ...roomObjectType(type)!.tags.startState,
        if (look == 1) 'alt': true,
        if (look > 1) 'look': look - 1,
      },
    );
    if (next != null) design = next;
  }
  return design;
}
