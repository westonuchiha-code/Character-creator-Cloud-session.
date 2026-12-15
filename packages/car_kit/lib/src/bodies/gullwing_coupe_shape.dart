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
  nose: const [(0.404, 0.03, 0.575), (0.535, 0.075, 0.56)],
  bumperFront: const [
    (0.14, 0.075, 0.49),
    (0.2, 0.012, 0.555),
    (0.375, 0.004, 0.565),
    (0.4, 0.03, 0.57),
  ],
  bumperRear: const [
    (0.14, 3.225, 0.5),
    (0.2, 3.287, 0.585),
    (0.375, 3.295, 0.59),
    (0.4, 3.268, 0.595),
  ],
  cornerS: 0.13,
  tailCornerS: 3.115,
  head: (z0: 0.36, z1: 0.535, y0: 0.415, y1: 0.52),
  grille: (z: 0.24, y0: 0.432, y1: 0.476),
  bonnetLine: const [(0.083, 0.543), (0.29, 0.622), (0.68, 0.722)],
  bonnetZ: 0.585,
  bonnetNoseZ: 0.47,
  cowlS: 0.7,
  cowlY: 0.728,
  headerS: 1.39,
  headerY: 1.125,
  belt: const [(0.7, 0.728), (1.98, 0.795), (2.3, 0.8), (3.235, 0.775)],
  shoulderIn: 0.02,
  frontAxle: 0.58,
  rearAxle: 2.815,
  archR: 0.3,
  hubY: 0.266,
  wellZ: 0.505,
  doors: const [
    ShellDoor(
      0.93,
      1.98,
      y0: 0.35,
      kind: DoorKind.gullwing,
      topS: 1.41,
      open: 76 * math.pi / 180,
      roofZ: 0.315,
    ),
  ],
  sillY: 0.25,
  glassZ0: 0.655,
  tumble: 0.14,
  roofEdgeY: 1.1,
  roof: const [(1.39, 1.125), (1.62, 1.15), (1.95, 1.148), (2.08, 1.135)],
  roofFlatZ: 0.2,
  roofFall: 0.004,
  rear: const DeckRear(lid: (2.345, 2.83, 0.43), engine: true, sailS: 2.86),
  tail: const [(0.404, 3.268, 0.6), (0.775, 3.235, 0.625)],
  tailLamp: (z0: 0.37, z1: 0.585, y0: 0.5, y1: 0.62),
  rearFootS: 2.3,
  rearFootY: 0.8,
  backTopS: 2.08,
  cabin: const ShellCabin(
    floorY: 0.165,
    headlinerY: 1.115,
    trimZ: 0.53,
    bulkheadS: 0.705,
    endS: 2.08,
    hips: [1.74],
    hipZ: 0.265,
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
  exhaustZ: -0.36,
  bay: (2.14, 2.86, 0.17, 0.74, 0.47),
  noseBox: (0.135, 0.66, 0.2, 0.6, 0.44),
  sideVent: (2.06, 2.38, 0.46, 0.67),
  flap: (2.62, 2.74, 0.62, 0.72),
  strip: false,
);
