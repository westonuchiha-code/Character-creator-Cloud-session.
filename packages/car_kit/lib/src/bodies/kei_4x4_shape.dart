/// The Kei 4x4's shape: a tiny boxy four-wheel-drive wagon of the
/// '70s-'80s, our own (the blueprint's size and lines: b117b7ce; how
/// high it stands: ec4989c1). A flat upright face with two lamps and a
/// slot between them over a slim bumper bar, a short bonnet between
/// flat wing tops, an upright glasshouse with a long window behind the
/// door, the wheels at the corners under a body that stands high, and
/// a back that leans in above the belt, its door hinged at the side.
library;

import '../mounts.dart';
import 'kei_4x4.dart';
import 'shell.dart';

final kei4x4Shape = Shape(
  body: kei4x4,
  base: 0.38,
  crease: 0.5,
  nose: const [
    (0.504, 0.035, 0.6694),
    (0.9, 0.035, 0.6694),
    (0.927, 0.05, 0.6524),
  ],
  bumperFront: const [
    (0.38, 0.045, 0.624),
    (0.405, 0.012, 0.6694),
    (0.48, 0.006, 0.6751),
    (0.5, 0.04, 0.6785),
  ],
  bumperRear: const [
    (0.38, 3.3446, 0.624),
    (0.405, 3.3816, 0.6694),
    (0.48, 3.395, 0.6751),
    (0.5, 3.3558, 0.6785),
  ],
  cornerS: 0.11,
  tailCornerS: 3.2717,
  head: (z0: 0.4085, z1: 0.6127, y0: 0.68, y1: 0.86),
  grille: (z: 0.3404, y0: 0.7, y1: 0.84),
  bonnetLine: const [(0.055, 0.93), (0.24, 0.99), (0.74, 1.052)],
  bonnetZ: 0.59,
  bonnetNoseZ: 0.5673,
  cowlS: 0.78,
  cowlY: 1.06,
  headerS: 0.98,
  headerY: 1.6626,
  belt: const [(0.78, 1.06), (3.3703, 1.06)],
  tuck: 0.015,
  frontAxle: 0.52,
  rearAxle: 2.7002,
  archR: 0.345,
  hubY: 0.31,
  wellZ: 0.4879,
  doors: const [ShellDoor(0.87, 1.8144, y0: 0.46, topS: 1.0)],
  sillY: 0.44,
  glassZ0: 0.6864,
  tumble: 0.035,
  roofEdgeY: 1.6418,
  roof: const [
    (0.98, 1.6626),
    (1.1366, 1.7063),
    (1.4371, 1.725),
    (3.0924, 1.725),
    (3.2045, 1.7094),
  ],
  roofFlatZ: 0.5333,
  rear: const HatchRear(lowZ: 0.4992, y0: 0.6, kind: DoorKind.barn),
  tail: const [(0.504, 3.3591, 0.6808), (1.06, 3.3703, 0.6978)],
  tailLamp: (z0: 0.5389, z1: 0.6638, y0: 0.64, y1: 0.84),
  rearFootS: 3.3703,
  rearFootY: 1.06,
  backTopS: 3.2493,
  windows: const [(1.9355, 2.5545), (2.6217, 3.1821)],
  pillarC: 0.14,
  cabin: const ShellCabin(
    floorY: 0.455,
    headlinerY: 1.6314,
    trimZ: 0.59,
    bulkheadS: 0.785,
    endS: 3.2941,
    hips: [1.56, 2.42],
    hipZ: 0.3063,
    hipY: 0.78,
    cushionY: 0.7,
    dashS: 0.905,
    dashTopY: 1.06,
    wheelS: 1.0,
    wheelY: 1.122,
    columnY0: 0.92,
    doorCard: 0.075,
    brow: 0.035,
    seatBox: (2.2141, 0.67),
  ),
  plateFY: 0.44,
  plateRY: 0.76,
  exhaustZ: -0.4538,
  bay: (0.1, 0.68, 0.42, 0.98, 0.4765),
);
