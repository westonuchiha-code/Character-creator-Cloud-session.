import 'package:room_kit/room_kit.dart';

/// A closed lap of 3 km in the sky, 14 m wide: 160 m of fall down one
/// side with a jump and a full corkscrew that passes 26 m under itself,
/// and the long climb back up the other.
RoomDesign bigSkyArea() {
  const d = RoomDesign(
    name: 'Big sky',
    width: 1152,
    depth: 2688,
    floor: 'phGrass',
    outdoor: true,
  );
  const curve = TrackPieceKind.curve;
  return repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      tracks: const [
        RoomTrack(
          id: 'big',
          x: 446,
          z: 394,
          width: 14,
          kerbs: TrackKerbs.none,
          left: TrackSide.none,
          right: TrackSide.none,
          floats: true,
          sky: TrackSky(height: 190, support: TrackSupport.balloons),
          pieces: [
            TrackPiece(length: 150),
            TrackPiece(length: 200, rise: -26),
            TrackPiece(kind: TrackPieceKind.jump, length: 45, height: 3),
            TrackPiece(length: 200, rise: -26, boost: true),
            TrackPiece(
              kind: curve,
              radius: 55,
              angle: 180,
              bank: 18,
              rise: -13,
            ),
            TrackPiece(
              kind: curve,
              radius: 55,
              angle: 180,
              bank: 18,
              rise: -13,
            ),
            TrackPiece(length: 200, rise: -26),
            TrackPiece(length: 155, rise: -16),
            TrackPiece(
              kind: curve,
              radius: 120,
              angle: -180,
              bank: 14,
              rise: -40,
            ),
            TrackPiece(length: 200, rise: 27),
            TrackPiece(length: 200, rise: 27),
            TrackPiece(length: 200, rise: 27),
            TrackPiece(length: 200, rise: 27),
            TrackPiece(length: 150, rise: 17),
            TrackPiece(
              kind: curve,
              radius: 120,
              angle: -180,
              bank: 14,
              rise: 35,
            ),
          ],
        ),
      ],
    ),
  );
}
