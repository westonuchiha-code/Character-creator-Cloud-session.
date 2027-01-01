/// A big hilly area with a race track on its ground: straights, curves
/// with kerbs, a jump, every kind of barrier and a start gantry.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart';

RoomDesign farTrackArea() {
  final d = RoomDesign(
    name: 'Far track',
    width: 640,
    depth: 512,
    floor: 'phGrass',
    outdoor: true,
  );
  const straight = TrackPieceKind.straight, curve = TrackPieceKind.curve;
  return d.copyWith(
    terrain: () => terrainFrom(
      d,
      (x, z) => 5 * math.sin(x / 41) * math.cos(z / 37) + 2 * math.sin(x / 17),
      (x, z) => 'phGrass',
    ),
    tracks: const [
      RoomTrack(
        id: 'ring',
        x: 220,
        z: 110,
        width: 10,
        left: TrackSide.guardrail,
        right: TrackSide.concrete,
        pieces: [
          TrackPiece(kind: straight, length: 90),
          TrackPiece(kind: curve, radius: 45, angle: 180),
          TrackPiece(
            kind: straight,
            length: 60,
            left: TrackSide.tyres,
            right: TrackSide.none,
          ),
          TrackPiece(kind: TrackPieceKind.jump, length: 30, height: 1.6),
          TrackPiece(kind: curve, radius: 45, angle: 180),
        ],
      ),
    ],
  );
}
