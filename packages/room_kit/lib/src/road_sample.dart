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

import 'design.dart';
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
    sky: 0xFF8CC0EC,
  );
  return repairRoom(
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
  return design;
}
