/// The Track kit's sky track sample: a downhill stage that starts 33 m
/// up, runs down round a banked bend, over a jump, down a spiral that
/// passes under itself, through an S and a long last run, and comes to
/// the ground for its finish. See-through plastic with lit edges,
/// balloons and clouds; made with the track editor's own pieces.
library;

import 'design.dart';
import 'rules.dart';

/// The sample sky track.
const sampleSkyTrack = RoomTrack(
  id: 'skyrun',
  x: 24,
  z: 178,
  heading: 180,
  width: 10,
  kerbs: TrackKerbs.none,
  left: TrackSide.none,
  right: TrackSide.none,
  closed: false,
  grid: 6,
  floats: true,
  sky: TrackSky(height: 33, support: TrackSupport.balloons),
  pieces: [
    // The start, level, its grid on it.
    TrackPiece(length: 30),
    TrackPiece(length: 24, rise: -3),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 22,
      angle: 90,
      rise: -4,
      bank: 12,
    ),
    TrackPiece(kind: TrackPieceKind.jump, length: 20, height: 1.4),
    TrackPiece(length: 14, rise: -1.5, boost: true),
    // The spiral: once round and a quarter, down under itself.
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 20,
      angle: 90,
      rise: -2,
      bank: 10,
    ),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 20,
      angle: 180,
      rise: -4,
      bank: 10,
    ),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 20,
      angle: 180,
      rise: -4,
      bank: 10,
    ),
    TrackPiece(length: 30, rise: -3.5, boost: true),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 22,
      angle: 90,
      rise: -3.5,
      bank: 12,
    ),
    // The S.
    TrackPiece(kind: TrackPieceKind.curve, radius: 32, angle: -30, rise: -1.5),
    TrackPiece(kind: TrackPieceKind.curve, radius: 32, angle: 30, rise: -1.5),
    TrackPiece(
      kind: TrackPieceKind.curve,
      radius: 16,
      angle: 90,
      rise: -1.5,
      bank: 8,
    ),
    TrackPiece(length: 30, rise: -3),
    // Down on the ground: barriers, and the finish.
    TrackPiece(
      length: 20,
      floats: false,
      left: TrackSide.guardrail,
      right: TrackSide.guardrail,
    ),
  ],
);

final RoomDesign skyTrackSample = () {
  const d = RoomDesign(
    name: 'Sky track',
    width: 200,
    depth: 200,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.woodedHills,
    sky: 0xFF8CC0EC,
  );
  return repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      tracks: const [sampleSkyTrack],
    ),
  );
}();
