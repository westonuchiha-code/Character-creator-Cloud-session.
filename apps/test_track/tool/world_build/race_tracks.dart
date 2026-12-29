// The races, shaped to be driven: each one's line with its heights, corner
// by corner, and the wishes the Room Creator's streets cannot carry yet.
//
// Switchback is written in the plan's 'centre' frame (turned 8 degrees in
// the world), Ridge run in the world's own metres. Both start from the
// plan's roads (world_plan/v4); what was moved is said beside it.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart' show StreetRails;

import 'land.dart';
import 'road_line.dart';

/// Where a road wants a rail, rock or nothing beside it: from, to (metres
/// along it), on its right or left.
enum SideKind { rail, rock, open }

class RoadSide {
  const RoadSide(this.from, this.to, this.right, this.kind);
  final double from, to;
  final bool right;
  final SideKind kind;
}

/// A road that leaves or joins here in the whole world.
class Fork {
  const Fork(this.road, this.s, {required this.right});
  final String road;
  final double s;
  final bool right;
}

class RaceTrack {
  RaceTrack({
    required this.id,
    required this.name,
    required this.race,
    required this.line,
    required this.width,
    required this.frame,
    required this.country,
    required this.shape,
    required this.base,
    this.margin = 48,
    this.rails = StreetRails.both,
    this.plunges = const [],
    this.views = const [],
    this.fall = (0, 20),
    this.fallRight = true,
    this.fallTime = 0.5,
    this.hold,
  });

  final String id, name;

  /// Its number on the plan.
  final int race;
  final RoadLine line;
  final double width;

  /// The plan's frame its metres are in (null: the world's).
  final String? frame;

  /// The country's height round the outside.
  final double Function(double x, double z) country;
  final LandShape shape;
  final double? Function(double x, double z)? hold;

  /// What is taken off every height so the land fits the kit's range.
  final double base;

  /// How much land there is outside the road (metres).
  final double margin;

  /// Its guardrails now: one word for a whole street (kit_wishes.dart has
  /// where each side wants one).
  final StreetRails rails;

  /// Where to try going over the edge: metres along it, at that speed.
  final List<(double, double)> plunges;

  /// Where to take pictures (metres along it) and what each shows; where
  /// one goes over the edge, how fast (m/s) and to which side.
  final List<(double, String)> views;
  final (double, double) fall;
  final bool fallRight;

  /// How long into the fall its picture is (seconds).
  final double fallTime;
}

double _smooth(double t) {
  final u = t.clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

/// Race 6. Up the west face in three stacked legs, three quarters round
/// the hilltop, off a jump down the south face, esses to the bayfront.
RaceTrack switchback() {
  final line = RoadLine.lay(
    const [
      // The bayfront: the grid, and the flat out bit.
      ['s', 42],
      ['y', 4.5],
      ['mark', 'corner', 'Bayfront right'],
      ['r', 38, 62],
      ['y', 6],
      ['mark', 'end'],
      ['p', -199, 262, 356, 11.5],
      ['s', 20],
      ['y', 13],
      ['p', -192, 160, 6, 20],
      // Leg one, under the wall of the second.
      ['mark', 'corner', 'First leg right'],
      ['r', 30, 78],
      ['y', 22.5],
      ['mark', 'end'],
      ['p', -84, 104, 92, 33.3],
      ['mark', 'corner', 'Lower hairpin'],
      ['mark', 'bank', 9],
      ['l', 17, 182],
      ['y', 37],
      ['mark', 'end'],
      // Leg two.
      ['p', -138, 68, 266, 43.6],
      ['mark', 'corner', 'Upper hairpin'],
      ['mark', 'bank', 9],
      ['r', 16, 188],
      ['y', 47.2],
      ['mark', 'end'],
      // Leg three, over the brow onto the hilltop.
      ['s', 52],
      ['y', 54.2],
      ['mark', 'corner', 'Brow left'],
      ['p', -35, -20, 0, 56.5],
      ['mark', 'end'],
      // The hilltop: three quarters of a ring that tightens over its top,
      // where the road falls away, and opens again.
      ['mark', 'corner', 'Hilltop ring'],
      ['mark', 'bank', 6],
      ['r', 62, 110],
      ['y', 59],
      ['mark', 'corner', 'Hilltop tightens'],
      ['mark', 'bank', 8],
      ['r', 44, 100],
      ['y', 57.4],
      ['mark', 'corner', 'Hilltop opens'],
      ['mark', 'bank', 6],
      ['r', 62, 60],
      ['y', 56],
      ['mark', 'end'],
      ['s', 8],
      ['mark', 'corner', 'Jump left'],
      ['l', 40, 90],
      ['y', 54.4],
      ['mark', 'end'],
      // The jump: a kicker, and a long slope to come down on.
      ['s', 20],
      ['y', 53.7],
      ['mark', 'jump'],
      ['s', 16],
      ['y', 55.5],
      ['mark', 'lip'],
      ['s', 14],
      ['y', 53.6],
      ['s', 60],
      ['y', 45.3],
      // The fold: west along the hill's foot and back under it.
      ['mark', 'corner', 'Fold right'],
      ['r', 32, 80],
      ['y', 41.5],
      ['mark', 'end'],
      ['s', 62],
      ['y', 34.2],
      ['mark', 'corner', 'Fold hairpin'],
      ['mark', 'bank', 9],
      ['l', 17, 165],
      ['y', 31],
      ['mark', 'end'],
      ['s', 82],
      ['y', 22.4],
      ['mark', 'corner', 'Fold right again'],
      ['r', 30, 85],
      ['y', 18.9],
      ['mark', 'corner', 'Foot flick'],
      ['l', 40, 28],
      ['r', 40, 28],
      ['y', 15.4],
      ['mark', 'end'],
      ['p', 6, 333, 180, 14],
      ['mark', 'corner', 'Front right'],
      ['r', 32, 90],
      ['y', 9.5],
      ['mark', 'end'],
      ['p', -66, 365, 270, 6],
    ],
    x: -66,
    z: 365,
    heading: 270,
    y: 6,
    closed: true,
  );
  return RaceTrack(
    id: 'switchback',
    name: 'Switchback',
    race: 6,
    line: line,
    width: 11,
    frame: 'centre',
    country: (x, z) {
      // The town round the hill's foot, higher toward the north.
      return 4 + 9 * _smooth((40 - z) / 170);
    },
    shape: const LandShape(cliff: 13, hills: 4.5, hillsFrom: 26),
    margin: 80,
    // (The outside of nearly every bend, the town and the hill's inside left
    // open to cut across or fall down.)
    rails: StreetRails.left,
    base: 0,
    views: const [
      (70, 'Bayfront right'),
      (345, 'Leg one under the hill'),
      (440, 'Lower hairpin'),
      (545, 'Upper hairpin'),
      (850, 'The hilltop tightens'),
      (1108, 'The jump'),
      (1200, 'Fold right'),
      (1300, 'Fold hairpin'),
      (1420, 'Fold right again'),
    ],
    fall: (508, 17),
    fallRight: false,
    fallTime: 0.6,
    plunges: const [
      (490, 14),
      (515, 14),
      (600, 16),
      (640, 18),
      (820, 22),
      (1240, 18),
    ],
  );
}

/// Race 13's mountain: off the north ridge in four stacked legs, down to
/// the ring road.
RaceTrack ridgeRun() {
  final line = RoadLine.lay(
    const [
      ['s', 70],
      ['y', 197],
      ['mark', 'corner', 'Ridge kink'],
      ['p', 10, -1104, 254, 192],
      ['mark', 'end'],
      ['p', -62, -1098, 270, 186.5],
      ['mark', 'corner', 'Lookout hairpin'],
      ['mark', 'bank', 10],
      ['l', 23, 180],
      ['y', 182],
      ['mark', 'end'],
      // Leg two: right, left, right along the face.
      ['s', 45],
      ['y', 178],
      ['mark', 'corner', 'Face right'],
      ['r', 75, 36],
      ['mark', 'corner', 'Face left'],
      ['l', 62, 66],
      ['y', 171],
      ['mark', 'corner', 'Face right again'],
      ['r', 70, 52],
      ['y', 167],
      ['mark', 'end'],
      ['s', 40],
      ['y', 166],
      ['mark', 'crest'],
      ['s', 60],
      ['y', 159],
      ['p', 392, -1012, 90, 148],
      ['mark', 'corner', 'East hairpin'],
      ['mark', 'bank', 10],
      ['r', 29, 180],
      ['y', 142],
      ['mark', 'end'],
      // Leg three, the long one, with the jump.
      ['s', 50],
      ['y', 138],
      ['mark', 'corner', 'Long left'],
      ['p', 250, -930, 256, 131],
      ['mark', 'corner', 'Long right'],
      ['p', 150, -935, 288, 125],
      ['mark', 'corner', 'Gully left'],
      ['p', 60, -942, 262, 119],
      ['mark', 'end'],
      ['s', 32],
      ['y', 117.2],
      ['mark', 'jump'],
      ['s', 24],
      ['y', 118.1],
      ['mark', 'lip'],
      ['s', 18],
      ['y', 115.6],
      ['s', 70],
      ['y', 105.8],
      ['s', 26],
      ['y', 103.4],
      ['mark', 'corner', 'Spur right'],
      ['r', 62, 48],
      ['y', 101],
      ['mark', 'corner', 'Spur left'],
      ['l', 66, 78],
      ['y', 96.5],
      ['mark', 'end'],
      ['p', -335, -950, 270, 92],
      ['mark', 'corner', 'West hairpin'],
      ['mark', 'bank', 10],
      ['l', 35, 180],
      ['y', 86],
      ['mark', 'end'],
      // Leg four: sweepers down to the ring road.
      ['s', 55],
      ['y', 82],
      ['mark', 'corner', 'Low left'],
      ['l', 85, 32],
      ['y', 80],
      ['mark', 'corner', 'Low right'],
      ['r', 58, 82],
      ['y', 75],
      ['mark', 'corner', 'Low left again'],
      ['l', 72, 52],
      ['y', 71],
      ['mark', 'end'],
      ['p', 30, -845, 95, 65],
      ['mark', 'corner', 'Last right'],
      ['r', 60, 46],
      ['y', 62.5],
      ['mark', 'corner', 'Ring road left'],
      ['p', 200, -770, 85, 58],
      ['mark', 'end'],
      ['s', 30],
      ['y', 57.5],
    ],
    x: 150,
    z: -1115,
    heading: 270,
    y: 200,
  );
  return RaceTrack(
    id: 'ridge_run',
    name: 'Ridge run',
    race: 13,
    line: line,
    width: 9,
    frame: null,
    country: (x, z) {
      // The ridge along the north, the foothills along the south, its west
      // end a spur and its east end falling to the valley.
      final t = (z + 1165) / 445;
      return 206 -
          152 * t +
          7 * math.sin(x / 70) * (1 - t) +
          5 * math.sin(x / 43 + 1);
    },
    shape: const LandShape(cliff: 13, reach: 24, hills: 3.4),
    base: 0,
    views: const [
      (30, 'Off the summit'),
      (245, 'Lookout hairpin'),
      (430, 'Face left'),
      (800, 'East hairpin'),
      (1075, 'Long right'),
      (1262, 'The jump'),
      (1440, 'Spur left'),
      (1655, 'West hairpin'),
      (1850, 'Low right'),
    ],
    fall: (1310, 28),
    fallRight: false,
    fallTime: 0.8,
    plunges: const [
      (120, 25),
      (400, 20),
      (560, 28),
      (700, 28),
      (1000, 28),
      (1300, 30),
      (1500, 28),
      (1800, 25),
    ],
    margin: 70,
  );
}
