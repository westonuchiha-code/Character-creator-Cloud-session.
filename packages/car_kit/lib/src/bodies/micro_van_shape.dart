/// The Micro Van's shape: a tiny two-seat delivery van of the '90s, our
/// own (the photos' size and stance: 6e0eceeb, 831c5d9b). An egg on
/// four small wheels: a stub of a nose with a round-shouldered lid over
/// the front wheels, a windscreen that carries its slope on up into a
/// domed roof, one door a side, plain panel sides round the load space
/// and a single side-hung door in a tail that leans in to the roof.
library;

import 'dart:math' as math;

import '../mounts.dart';
import 'micro_van.dart';
import 'shell.dart';

final microVanShape = Shape(
  body: microVan,
  base: 0.25,
  crease: 0.46,
  nose: const [
    (0.464, 0.03, 0.5524),
    (0.73, 0.045, 0.5524),
    (0.78, 0.07, 0.5193),
  ],
  bumperFront: const [
    (0.25, 0.04, 0.4972),
    (0.285, 0.01, 0.5359),
    (0.435, 0.004, 0.5469),
    (0.46, 0.032, 0.5502),
  ],
  bumperRear: const [
    (0.25, 3.3435, 0.5303),
    (0.285, 3.3795, 0.5911),
    (0.435, 3.395, 0.6022),
    (0.46, 3.3576, 0.6055),
  ],
  cornerS: 0.12,
  tailCornerS: 3.2597,
  head: (z0: 0.3204, z1: 0.4972, y0: 0.55, y1: 0.71),
  grille: (z: 0.1657, y0: 0.575, y1: 0.62),
  bonnetLine: const [(0.074, 0.782), (0.17, 0.87), (0.37, 0.945)],
  bonnetZ: 0.5524,
  bonnetNoseZ: 0.4861,
  cowlS: 0.4,
  cowlY: 0.95,
  headerS: 0.8821,
  headerY: 1.6565,
  belt: const [(0.4, 0.95), (3.3564, 0.95)],
  plan: const [(0.12, 0.6905), (0.38, 0.7375)],
  tuck: 0.03,
  shoulderIn: 0.04,
  frontAxle: 0.42,
  rearAxle: 2.7058,
  archR: 0.305,
  hubY: 0.271,
  wellZ: 0.4861,
  doors: const [
    ShellDoor(0.52, 1.4949, y0: 0.6, topS: 0.9074, open: 66 * math.pi / 180),
  ],
  sillY: 0.32,
  glassZ0: 0.685,
  tumble: 0.11,
  roofEdgeY: 1.6178,
  roof: const [
    (0.8821, 1.6565),
    (1.0842, 1.7597),
    (1.4048, 1.8242),
    (1.7912, 1.85),
    (2.3709, 1.8307),
    (2.8218, 1.7662),
    (3.015, 1.7081),
  ],
  roofFlatZ: 0.2873,
  roofFall: 0.012,
  rear: const HatchRear(lowZ: 0.464, y0: 0.55, kind: DoorKind.barn),
  tail: const [
    (0.464, 3.3499, 0.6132),
    (0.72, 3.3731, 0.6463),
    (0.95, 3.3564, 0.6629),
  ],
  tailLamp: (z0: 0.4917, z1: 0.6132, y0: 0.56, y1: 0.78),
  rearFootS: 3.3564,
  rearFootY: 0.95,
  backTopS: 3.1438,
  cabin: const ShellCabin(
    floorY: 0.38,
    headlinerY: 1.6049,
    trimZ: 0.5856,
    bulkheadS: 0.41,
    endS: 3.2855,
    hips: [1.16],
    hipZ: 0.2983,
    hipY: 0.71,
    cushionY: 0.63,
    dashS: 0.555,
    dashTopY: 0.95,
    wheelS: 0.68,
    wheelY: 1.0116,
    columnY0: 0.84,
    doorCard: 0.075,
    brow: 0.03,
    seatBox: (0.82, 0.53),
  ),
  plateFY: 0.36,
  plateRY: 0.68,
  exhaustZ: -0.3757,
  bay: (0.7811, 1.4692, 0.28, 0.52, 0.4419),
  frontTub: (0.115, 0.36, 0.6, 0.4199),
);
