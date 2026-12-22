/// The Kei Van's shape: a one-box cab-over kei van of the '90s, our own
/// (the photos: 04cc071e 64aa4f18 907f8d83 0620e911). A short upright
/// nose with two lamps and a slot between them over a small bumper, a
/// raked windscreen running up into a tall flat roof, a front door over
/// the front wheel, a sliding door and a fixed window behind it, and an
/// upright tail with a liftgate between low lamps.
library;

import '../mounts.dart';
import 'kei_van.dart';
import 'shell.dart';

final keiVanShape = Shape(
  body: keiVan,
  base: 0.27,
  crease: 0.5,
  nose: const [
    (0.504, 0.03, 0.6344),
    (0.86, 0.05, 0.6608),
    (1.0, 0.17, 0.6873),
  ],
  bumperFront: const [
    (0.27, 0.04, 0.5815),
    (0.3, 0.012, 0.6238),
    (0.475, 0.006, 0.6291),
    (0.5, 0.035, 0.6323),
  ],
  bumperRear: const [
    (0.27, 3.36, 0.5921),
    (0.3, 3.385, 0.6397),
    (0.475, 3.395, 0.645),
    (0.5, 3.368, 0.6482),
  ],
  cornerS: 0.22,
  tailCornerS: 3.3,
  head: (z0: 0.4229, z1: 0.6133, y0: 0.64, y1: 0.78),
  grille: (z: 0.3172, y0: 0.67, y1: 0.75),
  cowlS: 0.17,
  cowlY: 1.0,
  headerS: 0.45,
  headerY: 1.82,
  belt: const [(0.17, 1.0), (0.45, 1.08), (3.362, 1.08)],
  tuck: 0.015,
  frontAxle: 0.8208,
  rearAxle: 2.78,
  archR: 0.31,
  hubY: 0.271,
  wellZ: 0.5181,
  doors: const [
    ShellDoor(0.27, 1.194, y0: 0.6, topS: 0.47, tag: 'front'),
    ShellDoor(
      1.2675,
      2.24,
      y0: 0.6,
      kind: DoorKind.sliding,
      open: 0.8,
      tag: 'rear',
    ),
  ],
  sillY: 0.33,
  glassZ0: 0.6873,
  tumble: 0.05,
  roofEdgeY: 1.8,
  roof: const [
    (0.45, 1.82),
    (0.6171, 1.865),
    (0.9, 1.88),
    (3.15, 1.88),
    (3.3, 1.86),
  ],
  rear: const HatchRear(lowZ: 0.4441, y0: 0.6),
  tail: const [(0.504, 3.372, 0.6503), (1.08, 3.362, 0.6714)],
  tailLamp: (z0: 0.4758, z1: 0.6238, y0: 0.52, y1: 0.7),
  rearFootS: 3.362,
  rearFootY: 1.08,
  backTopS: 3.34,
  windows: const [(2.32, 3.13)],
  pillarC: 0.23,
  cabin: const ShellCabin(
    floorY: 0.46,
    headlinerY: 1.79,
    trimZ: 0.6027,
    bulkheadS: 0.2,
    endS: 3.3,
    hips: [0.9, 1.95],
    hipZ: 0.3066,
    hipY: 0.8,
    cushionY: 0.715,
    dashS: 0.33,
    dashTopY: 1.0,
    wheelS: 0.47,
    wheelY: 1.08,
    columnY0: 0.86,
    doorCard: 0.075,
    brow: 0.025,
    seatBox: (0.55, 0.6),
  ),
  plateFY: 0.385,
  plateRY: 0.72,
  exhaustZ: -0.4229,
  bay: (1.6875, 2.4, 0.3, 0.58, 0.497),
);
