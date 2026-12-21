/// The Gullwing Coupe's shape: a tiny mid-engined two-seater of the
/// '90s, our own (studied from 169805ae and 94fa2650). A short wedge of
/// a nose that runs straight on into a long, steeply raked windscreen
/// set far forward; high, wide sills under doors that are hinged on a
/// narrow spine along the roof and take the roof's glass up with them; a
/// leaning back window between two sloping pillars, an intake behind
/// each door, and a flat deck with the engine's slatted lid in it down
/// to a short upright tail.
library;

import 'dart:math' as math;

import '../mounts.dart';
import 'gullwing_coupe.dart';
import 'shell.dart';

final gullwingCoupeShape = Shape(
  body: gullwingCoupe,
  base: 0.14,
  crease: 0.4,
  split: 0.345,
  nose: const [(0.404, 0.03, 0.608), (0.535, 0.075, 0.5921)],
  bumperFront: const [
    (0.14, 0.075, 0.5181),
    (0.2, 0.012, 0.5868),
    (0.375, 0.004, 0.5974),
    (0.4, 0.03, 0.6027),
  ],
  bumperRear: const [
    (0.14, 3.325, 0.5287),
    (0.2, 3.387, 0.6185),
    (0.375, 3.395, 0.6238),
    (0.4, 3.368, 0.6291),
  ],
  cornerS: 0.13,
  tailCornerS: 3.215,
  head: (z0: 0.3806, z1: 0.5657, y0: 0.415, y1: 0.52),
  grille: (z: 0.2538, y0: 0.432, y1: 0.476),
  bonnetLine: const [(0.083, 0.543), (0.29, 0.622), (0.68, 0.722)],
  bonnetZ: 0.6185,
  bonnetNoseZ: 0.497,
  cowlS: 0.7,
  cowlY: 0.728,
  headerS: 1.4105,
  headerY: 1.125,
  belt: const [(0.7, 0.728), (2.08, 0.795), (2.4, 0.8), (3.335, 0.775)],
  shoulderIn: 0.02,
  frontAxle: 0.58,
  rearAxle: 2.915,
  archR: 0.3,
  hubY: 0.266,
  wellZ: 0.534,
  doors: const [
    ShellDoor(
      0.93,
      2.08,
      y0: 0.35,
      kind: DoorKind.gullwing,
      topS: 1.435,
      open: 76 * math.pi / 180,
      roofZ: 0.315,
    ),
  ],
  sillY: 0.25,
  glassZ0: 0.6926,
  tumble: 0.14,
  roofEdgeY: 1.1,
  roof: const [(1.4105, 1.125), (1.6927, 1.15), (2.05, 1.148), (2.18, 1.135)],
  roofFlatZ: 0.2115,
  roofFall: 0.004,
  rear: const DeckRear(lid: (2.445, 2.93, 0.4547), engine: true, sailS: 2.96),
  tail: const [(0.404, 3.368, 0.6344), (0.775, 3.335, 0.6608)],
  tailLamp: (z0: 0.3912, z1: 0.6185, y0: 0.5, y1: 0.62),
  rearFootS: 2.4,
  rearFootY: 0.8,
  backTopS: 2.18,
  cabin: const ShellCabin(
    floorY: 0.165,
    headlinerY: 1.115,
    trimZ: 0.5604,
    bulkheadS: 0.705,
    endS: 2.18,
    hips: [1.84],
    hipZ: 0.2802,
    hipY: 0.32,
    cushionY: 0.24,
    dashS: 1.16,
    dashTopY: 0.728,
    wheelS: 1.3,
    wheelY: 0.62,
    columnY0: 0.42,
    doorCard: 0.08,
    brow: 0.06,
  ),
  plateFY: 0.27,
  plateRY: 0.57,
  exhaustZ: -0.3806,
  bay: (2.24, 2.96, 0.17, 0.74, 0.497),
  noseBox: (0.135, 0.66, 0.2, 0.6, 0.4652),
  sideVent: (2.16, 2.48, 0.46, 0.67),
  flap: (2.72, 2.84, 0.62, 0.72),
  strip: false,
);
