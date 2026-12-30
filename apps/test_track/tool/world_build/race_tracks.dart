// The races, shaped to be driven: each one's line with its heights, corner
// by corner, its hillsides, banks and jumps, its start and finish, and where
// its signs and level places go.
//
// Switchback is written in the plan's 'centre' frame (turned 8 degrees in
// the world), Ridge run in the world's own metres. Both start from the
// plan's roads (world_plan/v4); what was moved is said beside it.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart'
    show StreetLine, StreetRails, StreetStyle;

import 'land.dart';
import 'road_line.dart';

/// A level place beside a road: its middle, half its sides, its height.
class TrackPad {
  const TrackPad(this.x, this.z, this.halfX, this.halfZ, this.y);
  final double x, z, halfX, halfZ, y;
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
    this.start = 3,
    this.finish = 0,
    this.zone = (0, 60),
    this.warnings = const [],
    this.pads = const [],
    this.margin = 48,
    this.rails = StreetRails.none,
    this.plunges = const [],
    this.views = const [],
    this.nightViews = const [],
    this.fall = (0, 20),
    this.fallRight = true,
    this.fallTime = 0.5,
    this.hold,
    this.ground = 'phMeadow',
    this.style = StreetStyle.plain,
    this.centre = StreetLine.dashed,
    this.dirt,
    this.kicker = 3,
    this.pace = 0.86,
  });

  /// How much of asphalt's grip its simple driver counts on
  /// (race_driver.dart).
  final double pace;

  /// What a dirt road is (a ground of the catalogue): laid as the Track
  /// kit's track, not as a street. How high its jumps' kickers are.
  final String? dirt;
  final double kicker;

  /// What its land is (a ground of the catalogue).
  final String ground;

  /// Its road's asphalt and lines, and its centre line.
  final StreetStyle style;
  final StreetLine centre;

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

  /// Guardrails for the whole street, beside those its hillsides' drops
  /// have of their own (road_line.dart, 'hill' and 'rail').
  final StreetRails rails;

  /// Where its start line is and, on an open road, its finish (metres
  /// along it; 16 m of road either way lies level on open land, for the
  /// kit's gantry stands on 4 m of track of its own).
  final double start, finish;

  /// The heights its plants change between, the lowest and the highest.
  final (double, double) zone;

  /// Signs before the bends: (metres along it, the Japanese warning's id).
  final List<(double, String)> warnings;

  /// Level places beside the road (the track's own metres).
  final List<TrackPad> pads;

  /// Where to try going over the edge: metres along it, at that speed.
  final List<(double, double)> plunges;

  /// Where to take pictures (metres along it) and what each shows; where
  /// one goes over the edge, how fast (m/s) and to which side.
  final List<(double, String)> views;

  /// The same at dusk and by night.
  final List<(double, String)> nightViews;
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
      // The bayfront: the grid, and the flat out bit. (The start line's
      // stretch lies level: the kit's gantry stands there.)
      ['s', 22],
      ['y', 6],
      ['hill', 'earth', 34],
      ['s', 20],
      ['y', 5.2],
      ['mark', 'corner', 'Bayfront right'],
      ['r', 38, 62],
      ['y', 6],
      ['mark', 'end'],
      // The steps: four short steep ramps up through the houses, each
      // over a brow and round the next bend, left, right, left, right.
      ['hill', 'wall', 34, 'right', 3.5],
      ['mark', 'corner', 'First step'],
      ['l', 42, 38],
      ['y', 9.4],
      ['s', 8],
      ['y', 9.7],
      ['mark', 'corner', 'Second step'],
      ['r', 34, 78],
      ['y', 14.2],
      ['s', 8],
      ['y', 14.5],
      ['mark', 'corner', 'Third step'],
      ['l', 34, 70],
      ['y', 18.6],
      ['s', 8],
      ['y', 18.9],
      ['mark', 'corner', 'Fourth step'],
      ['r', 38, 62],
      ['y', 23],
      ['mark', 'end'],
      ['s', 8],
      ['y', 23.2],
      ['hill', 'wall', 36],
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
      ['hill', 'earth', 36],
      ['mark', 'corner', 'Brow left'],
      ['p', -35, -20, 0, 56.5],
      ['mark', 'end'],
      // The hilltop: three quarters of a ring that tightens over its top,
      // where the road falls away, and opens again.
      ['mark', 'corner', 'Hilltop ring'],
      ['mark', 'bank', 5],
      ['r', 96, 18],
      ['mark', 'bank', 8],
      ['r', 60, 94],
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
      ['hill', 'wall', 36],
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
      ['s', 101],
      ['y', 22.4],
      ['mark', 'corner', 'Fold right again'],
      ['r', 30, 85],
      ['y', 18.9],
      ['mark', 'corner', 'Foot flick'],
      ['l', 40, 28],
      ['r', 40, 28],
      ['y', 15.4],
      ['mark', 'end'],
      ['p', 6, 333, 180, 13.4],
      ['hill', 'earth', 34],
      ['mark', 'corner', 'Front right'],
      ['r', 32, 90],
      ['y', 8.3],
      ['mark', 'end'],
      ['p', -46, 365, 270, 6],
      ['hill', 'none'],
      ['s', 20],
    ],
    x: -66,
    z: 365,
    heading: 270,
    y: 6,
    closed: true,
    // (Off these edges a car lands well.)
    gaps: const [(538, 556), (622, 644), (850, 880), (1274, 1294)],
  );
  return RaceTrack(
    id: 'switchback',
    name: 'Switchback',
    ground: 'phGrass',
    race: 6,
    line: line,
    width: 11,
    frame: 'centre',
    country: (x, z) {
      // The town round the hill's foot, higher toward the north.
      return 4 + 9 * _smooth((40 - z) / 170);
    },
    shape: const LandShape(
      shoulder: 0.3,
      over: 1.2,
      cliff: 16,
      reach: 26,
      hills: 4.5,
      hillsFrom: 26,
    ),
    margin: 80,
    base: 0,
    zone: (4, 62),
    pads: const [TrackPad(-70, 365, 22, 16, 6)],
    warnings: const [
      (20, 'turn_right'),
      (96, 'winding_right'),
      (246, 'turn_right'),
      (410, 'turn_left'),
      (655, 'curve_left'),
      (850, 'turn_right'),
      (1010, 'turn_left'),
      (1175, 'turn_right'),
      (1272, 'turn_left'),
      (1424, 'turn_right'),
      (1534, 'turn_right'),
    ],
    views: const [
      (1, 'On the grid'),
      (68, 'Bayfront right'),
      (140, 'Second step'),
      (200, 'Third step'),
      (377, 'Leg one under the hill'),
      (472, 'Lower hairpin'),
      (890, 'The hilltop tightens'),
      (1138, 'The jump'),
      (1342, 'Fold hairpin'),
      (1482, 'Fold right again'),
    ],
    nightViews: const [
      (1, 'On the grid'),
      (200, 'Third step'),
      (890, 'The hilltop tightens'),
      (1482, 'Fold right again'),
    ],
    fall: (540, 17),
    fallRight: false,
    fallTime: 0.6,
    plunges: const [
      (522, 14),
      (547, 14),
      (632, 16),
      (672, 18),
      (860, 22),
      (1282, 18),
    ],
  );
}

/// Race 13's mountain: off the north ridge in four stacked legs, down to
/// the ring road.
RaceTrack ridgeRun() {
  final line = RoadLine.lay(
    const [
      // (The start line's stretch lies level, on open land.)
      ['s', 36],
      ['y', 200],
      ['hill', 'rock', 38],
      ['s', 34],
      ['y', 196],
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
      ['rock', 'canyon'],
      ['mark', 'corner', 'East hairpin'],
      ['mark', 'bank', 10],
      ['r', 29, 180],
      ['y', 142],
      ['mark', 'end'],
      // Leg three, the long one, with the jump.
      ['s', 50],
      ['y', 138],
      ['mark', 'corner', 'Long left'],
      ['p', 262, -938, 256, 131],
      // The nose: out round a spur of rock, blind, the drop outside.
      ['mark', 'corner', 'Nose in'],
      ['l', 60, 36],
      ['y', 127.5],
      ['mark', 'corner', 'The nose'],
      ['mark', 'bank', 8],
      ['r', 30, 104],
      ['y', 123.5],
      ['mark', 'corner', 'Nose out'],
      ['l', 46, 58],
      ['y', 119.6],
      ['mark', 'end'],
      ['p', 60, -942, 262, 118],
      ['s', 32],
      ['y', 114.8],
      ['mark', 'jump'],
      ['s', 22],
      ['y', 116.56],
      ['mark', 'lip'],
      ['s', 18],
      ['y', 114.1],
      ['s', 70],
      ['y', 104.4],
      ['s', 28],
      ['y', 102.8],
      ['mark', 'corner', 'Spur right'],
      ['r', 62, 48],
      ['y', 101],
      ['mark', 'corner', 'Spur left'],
      ['l', 66, 78],
      ['y', 96.5],
      ['mark', 'end'],
      ['p', -335, -950, 270, 92],
      ['rock', 'slate'],
      ['mark', 'corner', 'West hairpin'],
      ['mark', 'bank', 10],
      ['l', 35, 180],
      ['y', 86],
      ['mark', 'end'],
      // Leg four: sweepers down to the ring road.
      ['s', 55],
      ['y', 82],
      // The two bowls: steeply banked, falling away, one into the other.
      ['mark', 'corner', 'First bowl'],
      ['mark', 'bank', 12],
      ['r', 38, 112],
      ['y', 73.5],
      ['s', 14],
      ['y', 72.5],
      ['mark', 'corner', 'Second bowl'],
      ['mark', 'bank', 12],
      ['l', 36, 122],
      ['y', 66],
      ['mark', 'end'],
      // Fast banked esses along the foot to the ring road.
      ['s', 14],
      ['y', 65.6],
      ['mark', 'corner', 'Foot left'],
      ['mark', 'bank', 5],
      ['l', 66, 48],
      ['y', 65.4],
      ['mark', 'corner', 'Foot right'],
      ['mark', 'bank', 10],
      ['r', 70, 88],
      ['y', 62],
      ['mark', 'corner', 'Foot left again'],
      ['mark', 'bank', 7],
      ['l', 74, 58],
      ['y', 62.4],
      ['mark', 'end'],
      ['s', 24],
      ['y', 62.5],
      ['mark', 'corner', 'Last right'],
      ['p', 130, -770, 90, 58.8],
      ['mark', 'end'],
      // The finish, level as the start is, and its run-off.
      ['hill', 'none'],
      ['s', 40],
      ['y', 58.8],
      ['s', 60],
      ['y', 54],
    ],
    x: 150,
    z: -1115,
    heading: 270,
    y: 200,
    gaps: const [(112, 134), (692, 718), (1316, 1340), (1494, 1512)],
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
          162 * t +
          7 * math.sin(x / 70) * (1 - t) +
          5 * math.sin(x / 43 + 1);
    },
    shape: const LandShape(
      shoulder: 0.3,
      over: 1.2,
      cliff: 19,
      reach: 30,
      hills: 3.4,
    ),
    base: 0,
    start: 20,
    finish: 2371,
    zone: (58, 200),
    pads: const [
      TrackPad(-101, -1075, 9, 15, 184.9),
      TrackPad(150, -752, 19, 10, 58.8),
      TrackPad(130, -1115, 20, 16, 200),
      TrackPad(150, -772, 20, 15, 58.8),
    ],
    warnings: const [
      (150, 'turn_left'),
      (318, 'winding_right'),
      (590, 'falling_rocks'),
      (700, 'turn_right'),
      (958, 'chevron_right'),
      (1190, 'steep_down'),
      (1560, 'turn_left'),
      (1745, 'double_turn_right'),
      (1950, 'winding_left'),
    ],
    views: const [
      (1, 'On the grid'),
      (250, 'Lookout hairpin'),
      (430, 'Face left'),
      (1048, 'The nose'),
      (1268, 'The jump'),
      (1455, 'Spur left'),
      (1670, 'West hairpin'),
      (1836, 'First bowl'),
      (2050, 'Foot right'),
      (2348, 'The finish'),
    ],
    nightViews: const [
      (225, 'Into the lookout hairpin'),
      (430, 'Face left'),
      (805, 'East hairpin'),
      (1836, 'First bowl'),
    ],
    fall: (1326, 28),
    fallRight: false,
    fallTime: 0.8,
    plunges: const [
      (120, 25),
      (400, 20),
      (560, 28),
      (700, 28),
      (990, 26),
      (1045, 18),
      (1320, 30),
      (1500, 28),
      (1830, 22),
    ],
    margin: 70,
  );
}
