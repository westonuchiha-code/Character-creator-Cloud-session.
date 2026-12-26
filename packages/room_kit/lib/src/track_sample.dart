/// The Track kit's sample (master list step 10j): a ready-made circuit
/// on a 100 × 100 m field of grass, made with the track editor's own
/// pieces, to load and change. A lap of about 260 m going round to the
/// right: the start/finish straight under the gantry with its grid, a
/// right-hander, a straight, a
/// banked right-hander with a tyre wall on its outside, a crest (a ramp
/// up and one down), a jump, a tight right-hander where the track
/// narrows, a boost pad, a left-right chicane, a banked right-hander and
/// the straight to the line with another boost pad. In the infield an
/// arena corner: explosive barrels, crates, tyre walls, cones.
library;

import 'design.dart';
import 'rules.dart';

/// The sample circuit (see the library comment).
final RoomDesign trackSample = _trackSample();

/// The sample circuit's track.
const sampleCircuit = RoomTrack(
  id: 'circuit',
  x: 32,
  z: 100,
  heading: 180,
  surface: 'phAsphalt',
  pieces: [
    // The start/finish straight (the grid stands on its other end, the
    // last piece): concrete walls along it.
    TrackPiece(length: 23, left: TrackSide.concrete, right: TrackSide.concrete),
    TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: 90),
    // The back straight, a boost pad on it.
    TrackPiece(length: 34, boost: true),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 16,
      angle: 90,
      bank: 12,
      left: TrackSide.tyres,
    ),
    // The crest.
    TrackPiece(length: 14, rise: 1.8, left: TrackSide.fence),
    TrackPiece(length: 14, rise: -1.8, left: TrackSide.fence),
    TrackPiece(kind: TrackPieceKind.jump, length: 18, height: 1.2),
    TrackPiece(kind: TrackPieceKind.curve, radius: 12, angle: 90, width: 8),
    TrackPiece(length: 8, boost: true),
    // The chicane, marker posts along it.
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 18,
      angle: -30,
      left: TrackSide.posts,
      right: TrackSide.posts,
    ),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 18,
      angle: 30,
      left: TrackSide.posts,
      right: TrackSide.posts,
    ),
    TrackPiece(length: 12, width: 9),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 14,
      angle: 90,
      bank: 8,
      left: TrackSide.tyres,
    ),
    // The straight up to the line: the grid.
    TrackPiece(
      length: 27.823,
      left: TrackSide.concrete,
      right: TrackSide.concrete,
    ),
  ],
);

RoomDesign _trackSample() {
  const d = RoomDesign(
    name: 'Track kit circuit',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.woodedHills,
    sky: 0xFF8CC0EC,
  );
  PlacedObject o(String id, String type, int x, int z, [int turn = 0]) =>
      PlacedObject(id: id, type: type, x: x, z: z, turn: turn);
  // (Repaired as the editor would: what does not fit is left out.)
  var design = repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      tracks: const [sampleCircuit],
      objects: [
        // The arena corner in the infield.
        o('barrel1', 'tkBarrel', 96, 96),
        o('barrel2', 'tkBarrel', 99, 95),
        o('barrel3', 'tkBarrel', 97, 99),
        o('crate1', 'tkCrate', 104, 92),
        o('crate2', 'tkCrate', 106, 95),
        o('crate3', 'tkCrate', 104, 98),
        o('wall1', 'tkTyreWall', 90, 104),
        o('wall2', 'tkTyreWall', 94, 104),
        o('wall3', 'tkJersey', 100, 104),
        o('wall4', 'tkJersey', 104, 104),
        o('cone1', 'sfCone', 92, 92),
        o('cone2', 'sfCone', 95, 90),
        o('cone3', 'sfCone', 101, 89),
        o('post1', 'tkMarkerPost', 110, 98),
        o('board1', 'tkChevronR', 110, 102, 2),
      ],
    ),
  );
  // Floodlights round the outside of the lap, every 30 m or so, each
  // facing the track: a night race is lit.
  const c = RoomDesign.cell;
  final line = trackLinesOf(design).first;
  var next = 8.0;
  for (final a in line.samples) {
    if (a.s < next) continue;
    for (final out in const [4.0, 5.0, 6.0]) {
      // (The lap turns right: its left is its outside.)
      final (rx, rz) = a.right;
      final x = a.x - rx * (a.width / 2 + out),
          z = a.z - rz * (a.width / 2 + out);
      // (Turn 0 faces +z, 1 +x, 2 -z, 3 -x: the quarter turn nearest
      // the way back to the track.)
      final turn = rx.abs() > rz.abs() ? (rx > 0 ? 1 : 3) : (rz > 0 ? 0 : 2);
      final (placed, _) = placeObject(
        design,
        'inYardLight',
        ((x + design.widthM / 2) / c).floor(),
        ((z + design.depthM / 2) / c).floor(),
        turn,
      );
      if (placed != null) {
        design = placed;
        break;
      }
    }
    next = a.s + 30;
  }
  return design;
}
