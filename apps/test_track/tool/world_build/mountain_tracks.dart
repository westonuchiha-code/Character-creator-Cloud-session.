// The demo's other mountain tracks, written as race_tracks.dart's are: West
// pass (the drift track), East pass (the fast one on the cliff) and the
// dirt rally. And the list of all five.
library;

import 'dart:math' as math;

import 'package:room_kit/room_kit.dart' show StreetLine, StreetStyle;

import 'package:test_track/src/exports/world_source.dart' show TiledWorldEntry;

import 'land.dart';
import 'race_tracks.dart';
import 'road_line.dart';

export 'race_tracks.dart';

/// Every track, in the order they are offered.
const trackMakers = [switchback, ridgeRun, westPass, eastPass, rally];

/// The tracks still being made: not in the app (`tiledWorlds`), its assets or
/// its export (`raceTracks`, tool/export_tracks.dart) until each is done;
/// only the tools here know them, by name.
const tracksInProgress = [
  TiledWorldEntry(
    id: 'west_pass',
    name: 'West pass',
    folder: 'west_pass',
    mapFile: 'west_pass.world.json',
    startX: 8.25,
    startZ: -236.05,
    heading: -math.pi / 2,
  ),
  TiledWorldEntry(
    id: 'east_pass',
    name: 'East pass',
    folder: 'east_pass',
    mapFile: 'east_pass.world.json',
    startX: -358.25,
    startZ: -184.95,
    heading: math.pi / 2,
  ),
  TiledWorldEntry(
    id: 'rally',
    name: 'Dust rally',
    folder: 'rally',
    mapFile: 'rally.world.json',
    startX: -173.75,
    startZ: 337.95,
    heading: -math.pi / 2,
  ),
];

/// Race 11's mountain: hairpin into hairpin down an autumn face, each leg
/// right over the next.
RaceTrack westPass() {
  final line = RoadLine.lay(
    const [
      // (The start line's stretch lies level, on open land.)
      ['s', 36],
      ['y', 210],
      ['s', 26],
      ['y', 208.6],
      ['rock', 'chalk'],
      ['hill', 'rock', 36],
      ['mark', 'corner', 'Summit flick'],
      ['r', 58, 32],
      ['l', 52, 40],
      ['y', 203],
      ['mark', 'end'],
      ['s', 14],
      ['y', 201.8],
      // The staircase: four hairpins, hardly a car's length between.
      ['mark', 'corner', 'First stair'],
      ['mark', 'bank', 10],
      ['l', 26, 172],
      ['y', 195],
      ['s', 26],
      ['y', 192.4],
      ['mark', 'corner', 'Second stair'],
      ['mark', 'bank', 9],
      ['r', 20, 180],
      ['y', 187.2],
      ['s', 26],
      ['y', 184.6],
      ['mark', 'corner', 'Third stair'],
      ['mark', 'bank', 9],
      ['l', 19, 180],
      ['y', 179.8],
      ['s', 26],
      ['y', 177.2],
      ['mark', 'corner', 'Fourth stair'],
      ['mark', 'bank', 9],
      ['r', 22, 180],
      ['y', 171.4],
      ['mark', 'end'],
      // The wall leg: esses under the concrete.
      ['hill', 'wall', 36],
      ['mark', 'corner', 'Wall esses'],
      ['r', 60, 40],
      ['l', 42, 84],
      ['y', 162],
      ['r', 42, 80],
      ['l', 55, 42],
      ['y', 152],
      ['mark', 'end'],
      ['hill', 'rock', 36],
      // One bend with two hearts: wide, then tight.
      ['mark', 'corner', 'Double heart'],
      ['mark', 'bank', 7],
      ['l', 36, 97],
      ['y', 146],
      ['mark', 'bank', 10],
      ['l', 18, 92],
      ['y', 143],
      ['mark', 'end'],
      // The snake: bend into bend, never straight.
      ['mark', 'corner', 'Snake one'],
      ['mark', 'bank', 7],
      ['r', 30, 104],
      ['y', 137.4],
      ['mark', 'corner', 'Snake two'],
      ['mark', 'bank', 7],
      ['l', 27, 122],
      ['y', 131.6],
      ['mark', 'corner', 'Snake three'],
      ['mark', 'bank', 7],
      ['r', 28, 118],
      ['y', 125.6],
      ['mark', 'corner', 'Snake four'],
      ['mark', 'bank', 7],
      ['l', 30, 100],
      ['y', 120.2],
      ['mark', 'end'],
      // The big slide: one long bend, held all the way round.
      ['s', 40],
      ['y', 116.4],
      ['mark', 'corner', 'The big slide'],
      ['mark', 'bank', 10],
      ['r', 42, 180],
      ['y', 103.6],
      ['mark', 'end'],
      ['s', 60],
      ['y', 97.6],
      // The ladder: three tight ones, one over the other.
      ['mark', 'corner', 'Top rung'],
      ['mark', 'bank', 10],
      ['l', 17, 180],
      ['y', 93.4],
      ['s', 58],
      ['y', 87.4],
      ['mark', 'corner', 'Middle rung'],
      ['mark', 'bank', 10],
      ['r', 17, 180],
      ['y', 83.2],
      ['s', 58],
      ['y', 77.2],
      ['mark', 'corner', 'Bottom rung'],
      ['mark', 'bank', 10],
      ['l', 18, 180],
      ['y', 72.6],
      ['mark', 'end'],
      ['s', 30],
      ['y', 69.8],
      // The way out: three wide ones, each thrown into the next.
      ['mark', 'corner', 'Throw right'],
      ['mark', 'bank', 5],
      ['r', 54, 52],
      ['y', 65.4],
      ['mark', 'corner', 'Throw left'],
      ['mark', 'bank', 11],
      ['l', 46, 100],
      ['y', 58.4],
      ['mark', 'corner', 'Throw right again'],
      ['mark', 'bank', 11],
      ['r', 46, 104],
      ['y', 51.4],
      ['mark', 'corner', 'Last left'],
      ['mark', 'bank', 8],
      ['l', 56, 56],
      ['y', 47.2],
      ['mark', 'end'],
      ['s', 24],
      ['y', 46],
      // The finish, level as the start is, and its run-off.
      ['hill', 'none'],
      ['s', 24],
      ['y', 45.4],
      ['s', 40],
      ['y', 45.4],
      ['s', 50],
      ['y', 42.6],
    ],
    x: -640,
    z: -1075,
    heading: 270,
    y: 210,
    // (Off these edges a car lands on the leg below.)
    gaps: const [(590, 614), (1184, 1206), (1296, 1318), (1422, 1444)],
  );
  final (fx, fz, _) = line.at(line.length - 70);
  return RaceTrack(
    id: 'west_pass',
    name: 'West pass',
    race: 11,
    line: line,
    width: 10,
    frame: null,
    ground: 'phLitter',
    style: StreetStyle.town,
    centre: StreetLine.solid,
    // One long face, down toward the finish.
    country: (x, z) =>
        206 -
        0.3 * (z + 1075) +
        6 * math.sin(x / 61 + 1) +
        4 * math.sin(x / 37),
    shape: const LandShape(
      shoulder: 0.3,
      over: 1.2,
      cliff: 14,
      reach: 24,
      hills: 3.4,
    ),
    base: 30,
    start: 20,
    finish: line.length - 70,
    zone: (45, 210),
    margin: 64,
    pads: [
      const TrackPad(-660, -1075, 20, 15, 210),
      TrackPad(fx, fz, 22, 22, 45.4),
    ],
    warnings: const [
      (124, 'turn_left'),
      (240, 'winding_right'),
      (476, 'winding_right'),
      (668, 'turn_left'),
      (768, 'double_turn_right'),
      (1030, 'turn_right'),
      (1220, 'turn_left'),
      (1340, 'turn_right'),
      (1452, 'turn_left'),
      (1540, 'winding_right'),
    ],
    plunges: const [
      (236, 14),
      (412, 14),
      (600, 18),
      (900, 14),
      (1212, 18),
      (1318, 16),
      (1432, 16),
      (1640, 18),
    ],
    views: const [
      (1, 'On the grid'),
      (300, 'Second stair'),
      (560, 'Wall esses'),
      (752, 'Double heart'),
      (872, 'The snake'),
      (1128, 'The big slide'),
      (1404, 'The ladder'),
    ],
    nightViews: const [(300, 'Second stair'), (1128, 'The big slide')],
    fall: (412, 15),
    fallTime: 0.6,
  );
}

/// Race 12's mountain: three long legs across a snowed cliff, one fast
/// bend out of another, the drop always beside them, two hairpins.
RaceTrack eastPass() {
  final line = RoadLine.lay(
    const [
      // (The start line's stretch lies level, on open land.)
      ['s', 36],
      ['y', 225],
      ['s', 30],
      ['y', 223],
      ['rock', 'slate'],
      ['hill', 'rock', 56],
      ['mark', 'corner', 'Over the edge'],
      ['mark', 'bank', 4],
      ['r', 150, 26],
      ['mark', 'corner', 'First sweeper'],
      ['mark', 'bank', 5],
      ['l', 120, 46],
      ['y', 208.5],
      ['mark', 'corner', 'Second sweeper'],
      ['mark', 'bank', 6],
      ['r', 105, 46],
      ['mark', 'corner', 'Third sweeper'],
      ['mark', 'bank', 5],
      ['l', 140, 40],
      ['y', 190.5],
      ['mark', 'end'],
      ['s', 60],
      ['y', 188],
      ['mark', 'crest'],
      ['mark', 'corner', 'Blind right'],
      ['mark', 'bank', 5],
      ['r', 160, 32],
      ['y', 178.5],
      ['mark', 'corner', 'Long left'],
      ['mark', 'bank', 5],
      ['l', 115, 40],
      ['y', 170.5],
      ['mark', 'end'],
      ['s', 44],
      ['y', 167],
      ['mark', 'corner', 'East hairpin'],
      ['mark', 'bank', 10],
      ['r', 30, 187],
      ['y', 160.5],
      ['mark', 'end'],
      // Leg two, back under the first.
      ['s', 30],
      ['y', 158],
      ['mark', 'corner', 'Ledge right'],
      ['mark', 'bank', 4],
      ['r', 130, 26],
      ['mark', 'corner', 'Ledge left'],
      ['mark', 'bank', 6],
      ['l', 105, 50],
      ['y', 143.5],
      ['mark', 'corner', 'Ledge right again'],
      ['mark', 'bank', 5],
      ['r', 150, 34],
      ['y', 134.5],
      ['mark', 'end'],
      // Flat out along the balcony, over its brow.
      ['s', 56],
      ['y', 132.6],
      ['mark', 'crest'],
      ['s', 64],
      ['y', 125],
      ['mark', 'corner', 'Buttress left'],
      ['mark', 'bank', 7],
      ['l', 84, 47],
      ['y', 118],
      ['mark', 'corner', 'Buttress right'],
      ['mark', 'bank', 7],
      ['r', 88, 60],
      ['y', 108.5],
      ['mark', 'corner', 'Buttress out'],
      ['mark', 'bank', 5],
      ['l', 150, 28],
      ['y', 100],
      ['mark', 'end'],
      ['s', 50],
      ['y', 95.6],
      ['mark', 'corner', 'West hairpin'],
      ['mark', 'bank', 11],
      ['l', 27, 150],
      ['y', 90],
      ['mark', 'end'],
      // Leg three: the fastest, out over the valley.
      ['s', 40],
      ['y', 86.4],
      ['mark', 'corner', 'Valley left'],
      ['mark', 'bank', 4],
      ['l', 150, 22],
      ['mark', 'corner', 'Valley right'],
      ['mark', 'bank', 6],
      ['r', 115, 56],
      ['y', 69],
      ['mark', 'corner', 'Valley left again'],
      ['mark', 'bank', 6],
      ['l', 130, 56],
      ['y', 59],
      ['mark', 'end'],
      ['s', 60],
      ['y', 54],
      ['mark', 'corner', 'Last right'],
      ['mark', 'bank', 5],
      ['r', 160, 40],
      ['y', 45],
      ['mark', 'corner', 'Last left'],
      ['mark', 'bank', 5],
      ['l', 140, 28],
      ['y', 40],
      ['mark', 'end'],
      ['s', 20],
      ['y', 39.4],
      // The finish, level as the start is, and its run-off.
      ['hill', 'none'],
      ['s', 24],
      ['y', 39],
      ['s', 40],
      ['y', 39],
      ['s', 60],
      ['y', 37],
    ],
    x: 560,
    z: -1080,
    heading: 90,
    y: 225,
    // (Off these edges it is a long way down.)
    gaps: const [
      (276, 306),
      (512, 540),
      (930, 954),
      (1086, 1130),
      (1310, 1336),
      (1720, 1746),
    ],
  );
  final (fx, fz, _) = line.at(line.length - 80);
  return RaceTrack(
    id: 'east_pass',
    name: 'East pass',
    race: 12,
    line: line,
    width: 9,
    frame: null,
    ground: 'snowFresh',
    centre: StreetLine.double,
    // A steep white face down to a valley floor.
    country: (x, z) =>
        math.max(10, 205 - 0.47 * (z + 1060)) +
        6 * math.sin(x / 71) +
        4 * math.sin(x / 41 + 2),
    shape: const LandShape(
      shoulder: 0.3,
      over: 1.2,
      cliff: 24,
      reach: 36,
      hills: 3.4,
      hillsFrom: 20,
    ),
    base: 30,
    start: 20,
    finish: line.length - 80,
    zone: (38, 225),
    margin: 64,
    pads: [
      const TrackPad(580, -1080, 20, 15, 225),
      TrackPad(fx, fz, 24, 20, 39),
    ],
    warnings: const [
      (58, 'winding_right'),
      (450, 'curve_right'),
      (640, 'turn_right'),
      (806, 'winding_right'),
      (1150, 'winding_left'),
      (1440, 'turn_left'),
      (1580, 'winding_left'),
      (1920, 'curve_right'),
    ],
    plunges: const [
      (200, 28),
      (290, 28),
      (525, 30),
      (940, 26),
      (1108, 33),
      (1322, 26),
      (590, 22),
      (1500, 20),
      (1732, 28),
      (1990, 30),
    ],
    views: const [
      (1, 'On the grid'),
      (190, 'First sweeper'),
      (360, 'Third sweeper'),
      (735, 'East hairpin'),
      (925, 'Ledge left'),
      (1300, 'Buttress right'),
      (1700, 'Valley right'),
    ],
    nightViews: const [(270, 'Second sweeper'), (1520, 'West hairpin')],
    fall: (525, 28),
    fallTime: 0.9,
  );
}

/// The mountain rally, all of it dirt (what serves of race 3's): off a red
/// mesa, along a cliff edge, over the whoops and off a kicker into a ravine.
RaceTrack rally() {
  final line = RoadLine.lay(
    const [
      // (The start's stretch lies level.)
      ['s', 54],
      ['y', 150],
      ['s', 26],
      ['y', 148.4],
      ['hill', 'earth'],
      ['mark', 'corner', 'Dust sweeper'],
      ['mark', 'bank', 12],
      ['r', 62, 95],
      ['y', 140],
      ['mark', 'corner', 'Loose left'],
      ['mark', 'bank', 8],
      ['l', 48, 60],
      ['mark', 'corner', 'Loose right'],
      ['mark', 'bank', 10],
      ['r', 48, 75],
      ['y', 131],
      ['mark', 'end'],
      // The cliff edge: nothing beside it but posts.
      ['mark', 'corner', 'Cliff edge'],
      ['l', 120, 40],
      ['y', 124],
      ['r', 140, 50],
      ['y', 114],
      ['l', 110, 44],
      ['y', 107.4],
      ['r', 100, 44],
      ['l', 105, 46],
      ['y', 98],
      ['r', 90, 36],
      ['y', 95],
      ['mark', 'end'],
      ['s', 16],
      ['y', 93.6],
      ['mark', 'corner', 'The berm'],
      ['mark', 'bank', 22],
      ['r', 25, 125],
      ['y', 89],
      ['mark', 'end'],
      ['s', 30],
      ['y', 86.6],
      // The whoops.
      ['mark', 'crest'],
      ['s', 12],
      ['y', 87.6],
      ['s', 14],
      ['y', 84.6],
      ['s', 12],
      ['y', 85.6],
      ['s', 14],
      ['y', 82.4],
      ['s', 12],
      ['y', 83.4],
      ['s', 16],
      ['y', 80],
      ['mark', 'corner', 'Whoops left'],
      ['mark', 'bank', 10],
      ['l', 46, 50],
      ['mark', 'corner', 'Whoops right'],
      ['mark', 'bank', 10],
      ['r', 46, 65],
      ['y', 72],
      ['mark', 'end'],
      // Flat out for the rim.
      ['s', 96],
      ['y', 61.4],
      ['mark', 'jump'],
      ['s', 21],
      ['y', 61],
      ['mark', 'lip'],
      ['s', 3],
      ['y', 60.6],
      ['s', 12],
      ['y', 54.4],
      ['s', 24],
      ['y', 46.7],
      ['s', 26],
      ['y', 37.4],
      ['s', 24],
      ['y', 33.8],
      // The ravine's floor, rock both sides.
      ['mark', 'corner', 'Ravine left'],
      ['mark', 'bank', 6],
      ['l', 60, 50],
      ['mark', 'corner', 'Ravine right'],
      ['mark', 'bank', 10],
      ['r', 44, 85],
      ['y', 29],
      ['mark', 'corner', 'Ravine left again'],
      ['mark', 'bank', 10],
      ['l', 42, 80],
      ['mark', 'corner', 'Ravine mouth'],
      ['mark', 'bank', 8],
      ['r', 55, 60],
      ['y', 21],
      ['mark', 'end'],
      ['s', 20],
      ['y', 20],
      ['mark', 'corner', 'Low berm'],
      ['mark', 'bank', 20],
      ['l', 27, 115],
      ['y', 16],
      ['mark', 'end'],
      ['s', 40],
      ['y', 13.6],
      ['mark', 'corner', 'Out right'],
      ['mark', 'bank', 7],
      ['r', 70, 60],
      ['mark', 'corner', 'Out left'],
      ['mark', 'bank', 7],
      ['l', 60, 50],
      ['y', 6],
      ['mark', 'corner', 'Last slide'],
      ['mark', 'bank', 12],
      ['r', 46, 110],
      ['y', 1],
      ['mark', 'end'],
      ['s', 26],
      ['y', 0],
      ['hill', 'none'],
      ['s', 30],
      ['y', 0],
      // (The run-off, past the finish.)
      ['s', 60],
      ['y', 0],
    ],
    x: 3000,
    z: 0,
    heading: 270,
    y: 150,
  );
  double at(String kind, [String? text]) => line.marks
      .firstWhere((m) => m.kind == kind && (text == null || m.text == text))
      .s;
  // The ravine: from under the kicker's lip to its mouth, its rims as high
  // as the ground beside the lip and coming down to the road's.
  final lip = at('lip'), mouth = at('corner', 'Low berm') - 20;
  final ravine = [
    for (var s = lip + 14; s < mouth; s += 3)
      () {
        final (x, z, _) = line.at(s);
        final on = (s - lip) / (mouth - lip);
        return (x, z, line.heightAt(s) + 13 - 6 * on);
      }(),
  ];
  final all = [for (var s = 0.0; s < line.length; s += 6) line.at(s)];
  double off(double x, double z, double px, double pz) =>
      math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
  final (fx, fz, _) = line.at(line.length - 63);
  return RaceTrack(
    id: 'rally',
    name: 'Dust rally',
    race: 3,
    line: line,
    width: 11,
    frame: null,
    dirt: 'phDirt',
    kicker: 2.6,
    pace: 0.6,
    ground: 'phSandCoral',
    // The mesa's west cliff, and the low country east and south of it.
    country: (x, z) {
      final t = ((z + 640) / 760).clamp(0.0, 1.0);
      final c = 92 - 90 * t - 14 * ((x - 3150) / 200).clamp(0.0, 1.0);
      final west = ((2900 - x) / 80).clamp(0.0, 1.0);
      return c +
          (52 - 30 * t - c) * west +
          5 * math.sin(x / 57) +
          4 * math.sin(z / 43);
    },
    hold: (x, z) {
      var best = 1e9, rim = 0.0;
      for (final (px, pz, y) in ravine) {
        final d = off(x, z, px, pz);
        if (d < best) {
          best = d;
          rim = y;
        }
      }
      if (best > 13 && best < 24) return rim;
      // The mesa's top, inside the first leg.
      if (x > 2880 && x < 3010 && z > -400 && z < -60) {
        if (all.every((p) => off(x, z, p.$1, p.$2) > 46)) return 168;
      }
      return null;
    },
    shape: const LandShape(
      shoulder: 0.9,
      over: 5,
      cliff: 17,
      reach: 26,
      hills: 3.4,
    ),
    base: 0,
    start: 22,
    finish: line.length - 63,
    zone: (0, 160),
    margin: 84,
    pads: [const TrackPad(2975, 0, 22, 15, 150), TrackPad(fx, fz, 17, 24, 0)],
    warnings: const [
      (60, 'curve_right'),
      (300, 'winding_left'),
      (760, 'turn_right'),
    ],
    plunges: const [(330, 18), (420, 20), (560, 20), (700, 18)],
    views: const [
      (1, 'On the grid'),
      (400, 'Cliff edge'),
      (850, 'The berm'),
      (960, 'The whoops'),
      (1205, 'Off the kicker'),
      (1350, 'In the ravine'),
      (1560, 'Low berm'),
    ],
    nightViews: const [(1350, 'In the ravine'), (400, 'Cliff edge')],
    fall: (420, 20),
    fallRight: false,
  );
}
