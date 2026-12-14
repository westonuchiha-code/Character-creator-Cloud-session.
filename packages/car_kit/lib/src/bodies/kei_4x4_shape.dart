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
  nose: const [(0.504, 0.035, 0.59), (0.9, 0.035, 0.59), (0.927, 0.05, 0.575)],
  bumperFront: const [
    (0.38, 0.045, 0.55),
    (0.405, 0.012, 0.59),
    (0.48, 0.006, 0.595),
    (0.5, 0.04, 0.598),
  ],
  bumperRear: const [
    (0.38, 2.945, 0.55),
    (0.405, 2.978, 0.59),
    (0.48, 2.99, 0.595),
    (0.5, 2.955, 0.598),
  ],
  cornerS: 0.11,
  tailCornerS: 2.88,
  head: (z0: 0.36, z1: 0.54, y0: 0.68, y1: 0.86),
  grille: (z: 0.3, y0: 0.7, y1: 0.84),
  bonnetLine: const [(0.055, 0.93), (0.24, 0.99), (0.74, 1.052)],
  bonnetZ: 0.52,
  bonnetNoseZ: 0.5,
  cowlS: 0.78,
  cowlY: 1.06,
  headerS: 0.98,
  headerY: 1.64,
  belt: const [(0.78, 1.06), (2.968, 1.06)],
  tuck: 0.015,
  frontAxle: 0.52,
  rearAxle: 2.37,
  archR: 0.345,
  hubY: 0.31,
  wellZ: 0.43,
  doors: const [ShellDoor(0.87, 1.62, y0: 0.46, topS: 1.0)],
  sillY: 0.44,
  glassZ0: 0.605,
  tumble: 0.035,
  roofEdgeY: 1.62,
  roof: const [
    (0.98, 1.64),
    (1.1, 1.682),
    (1.32, 1.7),
    (2.72, 1.7),
    (2.82, 1.685),
  ],
  roofFlatZ: 0.47,
  rear: const HatchRear(lowZ: 0.44, y0: 0.6, kind: DoorKind.barn),
  tail: const [(0.504, 2.958, 0.6), (1.06, 2.968, 0.615)],
  tailLamp: (z0: 0.475, z1: 0.585, y0: 0.64, y1: 0.84),
  rearFootS: 2.968,
  rearFootY: 1.06,
  backTopS: 2.86,
  windows: const [(1.72, 2.24), (2.3, 2.8)],
  pillarC: 0.14,
  cabin: const ShellCabin(
    floorY: 0.455,
    headlinerY: 1.665,
    trimZ: 0.52,
    bulkheadS: 0.785,
    endS: 2.9,
    hips: [1.41, 2.12],
    hipZ: 0.27,
    hipY: 0.78,
    cushionY: 0.7,
    dashS: 0.905,
    dashTopY: 1.06,
    wheelS: 1.0,
    wheelY: 1.12,
    columnY0: 0.92,
    doorCard: 0.075,
    brow: 0.035,
    seatBox: (1.95, 0.67),
  ),
  plateFY: 0.44,
  plateRY: 0.76,
  exhaustZ: -0.4,
  bay: (0.1, 0.68, 0.42, 0.98, 0.42),
);
