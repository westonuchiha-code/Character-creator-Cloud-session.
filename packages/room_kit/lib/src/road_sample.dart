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
