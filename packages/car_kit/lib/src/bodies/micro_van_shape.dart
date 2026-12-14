/// The Micro Van's shape: a tiny one-seat delivery van of the '90s, our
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
  nose: const [(0.464, 0.03, 0.5), (0.73, 0.045, 0.5), (0.78, 0.07, 0.47)],
  bumperFront: const [
    (0.25, 0.04, 0.45),
    (0.285, 0.01, 0.485),
    (0.435, 0.004, 0.495),
    (0.46, 0.032, 0.498),
  ],
  bumperRear: const [
    (0.25, 2.755, 0.48),
    (0.285, 2.783, 0.535),
    (0.435, 2.795, 0.545),
    (0.46, 2.766, 0.548),
  ],
  cornerS: 0.12,
  tailCornerS: 2.69,
  head: (z0: 0.29, z1: 0.45, y0: 0.55, y1: 0.71),
  grille: (z: 0.15, y0: 0.575, y1: 0.62),
  bonnetLine: const [(0.074, 0.782), (0.17, 0.87), (0.37, 0.945)],
  bonnetZ: 0.5,
  bonnetNoseZ: 0.44,
  cowlS: 0.4,
  cowlY: 0.95,
  headerS: 0.84,
  headerY: 1.5,
  belt: const [(0.4, 0.95), (2.765, 0.95)],
  plan: const [(0.12, 0.625), (0.38, 0.6675)],
  tuck: 0.03,
  shoulderIn: 0.04,
  frontAxle: 0.42,
  rearAxle: 2.26,
  archR: 0.305,
  hubY: 0.271,
  wellZ: 0.44,
  doors: const [
    ShellDoor(0.52, 1.32, y0: 0.6, topS: 0.86, open: 66 * math.pi / 180),
  ],
  sillY: 0.32,
  glassZ0: 0.62,
  tumble: 0.11,
  roofEdgeY: 1.47,
  roof: const [
    (0.84, 1.5),
    (1.0, 1.58),
    (1.25, 1.63),
    (1.55, 1.65),
    (2.0, 1.635),
    (2.35, 1.585),
    (2.5, 1.54),
  ],
  roofFlatZ: 0.26,
  roofFall: 0.012,
  rear: const HatchRear(lowZ: 0.42, y0: 0.55, kind: DoorKind.barn),
  tail: const [(0.464, 2.76, 0.555), (0.72, 2.778, 0.585), (0.95, 2.765, 0.6)],
  tailLamp: (z0: 0.445, z1: 0.555, y0: 0.56, y1: 0.78),
  rearFootS: 2.765,
  rearFootY: 0.95,
  backTopS: 2.6,
  cabin: const ShellCabin(
    floorY: 0.38,
    headlinerY: 1.46,
    trimZ: 0.43,
    bulkheadS: 0.41,
    endS: 2.71,
    hips: [1.06],
    hipZ: 0,
    hipY: 0.71,
    cushionY: 0.63,
    dashS: 0.555,
    dashTopY: 0.95,
    wheelS: 0.68,
    wheelY: 1.0,
    columnY0: 0.84,
    doorCard: 0.075,
    brow: 0.03,
    seatBox: (0.72, 0.53),
    single: true,
  ),
  plateFY: 0.36,
  plateRY: 0.68,
  exhaustZ: -0.34,
  bay: (0.76, 1.3, 0.28, 0.52, 0.4),
  frontTub: (0.115, 0.36, 0.6, 0.38),
);
