/// A small worked example to copy from: two mountain roads for a racing
/// game, each one [RoomStreet] laid in [RoadPiece]s.
///
/// The pass climbs a hillside, folds back over itself round a banked
/// hairpin 15 m round, then splits. Straight on (the pass) goes over a
/// jump and falls away; the fork (the ridge) swings off the other way.
/// About 350 m of road, 8 m wide, a lane each way.
///
/// How a map's road becomes a street:
///
///  * one street a road; its pieces run end to end, straights and curves
///    (`angle`: degrees, more than 0 to the right, less than 0 to the left;
///    `radius`: to the road's middle line);
///  * each piece climbs its own `rise` (metres, less than 0 falls), and the
///    slopes run into one another by themselves. A road's height at a
///    joint is all its rises up to there added up;
///  * `bank` leans a curve into its turn, easing in and out;
///  * `hill` cuts the piece into a hillside: `side` raises one where the
///    land has none, the drop is on the other side with its rail;
///  * a point is a cell, half a metre: metre 80 is cell 160. Metre 0 is a
///    corner of the area, not its middle;
///  * a guardrail stands along every drop by itself, and breaks a section
///    at a time (`railRuns` in the file); `railGaps` leave one open, for a
///    shortcut down to the road below;
///  * a fork has no start of its own: it says which street it leaves, how
///    many metres along it, and to which side.
///
/// `exportRoomGlb(raceRoads())` is the area as one file;
/// `exportRoomWorld` cuts a big one into tiles. Every road is in the
/// file's `roads` too: its lanes, banks, rails, jumps and forks
/// (EXPORTS.md, Roads and traffic).
library;

import 'package:room_kit/room_kit.dart';

/// The pass's pieces, in order.
const passPieces = [
  // Up along the hillside: rock on the left, the drop on the right.
  RoadPiece(length: 15, rise: 0.5),
  RoadPiece(length: 60, rise: 5, hill: RoadHill(side: HillSide.left, high: 6)),
  // Round to the left and back above itself, climbing all the way.
  RoadPiece(
    kind: RoadPieceKind.curve,
    radius: 15,
    angle: -180,
    bank: 9,
    rise: 3,
    hill: RoadHill(),
  ),
  // The way back, high over the first leg and on past its start (so what
  // comes next has room and crosses nothing).
  RoadPiece(length: 85, rise: 3, hill: RoadHill()),
  // Where the fork leaves, this one bends away left (a true Y).
  RoadPiece(
    kind: RoadPieceKind.curve,
    radius: 120,
    angle: -25,
    hill: RoadHill(),
  ),
  // A jump 3 m high on a piece that falls: more air. Then room to land.
  RoadPiece(length: 60, rise: -4, crest: RoadCrest.jump(height: 3)),
  RoadPiece(length: 50, rise: -4),
];

/// The ridge's: off to the right, then a fast banked bend.
const ridgePieces = [
  RoadPiece(
    kind: RoadPieceKind.curve,
    radius: 120,
    angle: 25,
    hill: RoadHill(),
  ),
  RoadPiece(length: 25, rise: -2),
  RoadPiece(
    kind: RoadPieceKind.curve,
    radius: 60,
    angle: 40,
    bank: 6,
    rise: -3,
  ),
  RoadPiece(length: 25, rise: -2),
];

/// Metres along the pass to where the ridge leaves it: at the start of its
/// bend to the left.
double get forkAt =>
    passPieces.take(4).fold(0.0, (sum, piece) => sum + piece.lengthM);

/// The area with both roads.
RoomDesign raceRoads() => RoomDesign(
  name: 'Race roads',
  // (In cells of half a metre: 240 m by 300 m.)
  width: 480,
  depth: 600,
  floor: 'phGrass',
  outdoor: true,
  streets: [
    const RoomStreet(
      id: 'pass',
      // (85 m across, 185 m back; setting off along +Z.)
      points: [(170, 370)],
      heading: 0,
      walk: 0,
      centre: StreetLine.double,
      edges: true,
      crossings: false,
      speed: RoadSpeed.highway,
      // (Open over the first leg: off the edge and down onto it.)
      railGaps: const [RailGap(150, 166, StreetRails.left)],
      pieces: passPieces,
    ).withLanes(forward: 1, backward: 1, lane: 4),
    RoomStreet(
      id: 'ridge',
      // (A fork's start comes from the road it leaves.)
      points: const [(0, 0)],
      walk: 0,
      centre: StreetLine.double,
      edges: true,
      crossings: false,
      speed: RoadSpeed.highway,
      fork: RoadFork(street: 'pass', at: forkAt),
      pieces: ridgePieces,
    ).withLanes(forward: 1, backward: 1, lane: 4),
  ],
);
