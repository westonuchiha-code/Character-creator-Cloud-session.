/// The Roadster's shape: a small mid-engined two-seat roadster of the
/// '90s, our own (the blueprint's size: 0048a9f3; the photos: 3ca5940e
/// 6d505acd). A low smooth nose with two wide lamps over a deep bumper,
/// a short front lid falling away from a raked windscreen, a snug
/// folding top with a window sewn into its back, an intake cut in each
/// side ahead of the rear wheel, and a flat slotted deck over the engine
/// running to a short upright tail with wide lamps.
library;

import 'roadster.dart';
import 'shell.dart';

final roadsterShape = Shape(
  body: roadster,
  base: 0.125,
  crease: 0.4,
  nose: const [(0.404, 0.03, 0.523), (0.535, 0.062, 0.5)],
  bumperFront: const [
    (0.125, 0.07, 0.45),
    (0.19, 0.012, 0.505),
    (0.375, 0.004, 0.517),
    (0.4, 0.035, 0.52),
  ],
  bumperRear: const [
    (0.125, 3.325, 0.52),
    (0.19, 3.383, 0.59),
    (0.375, 3.395, 0.6),
    (0.4, 3.362, 0.603),
  ],
  cornerS: 0.24,
  tailCornerS: 3.235,
  head: (z0: 0.25, z1: 0.48, y0: 0.42, y1: 0.52),
  grille: (z: 0.16, y0: 0.45, y1: 0.495),
  bonnetLine: const [(0.075, 0.542), (0.3, 0.635), (0.62, 0.725), (0.9, 0.772)],
  bonnetZ: 0.61,
  bonnetNoseZ: 0.42,
  cowlS: 0.96,
  cowlY: 0.78,
  headerS: 1.42,
  headerY: 1.14,
  belt: const [(0.96, 0.78), (2.32, 0.805), (3.0, 0.79), (3.335, 0.745)],
  tuck: 0.03,
  // (Upright over the arches: the stock tyre stays under the skin.)
  shoulderIn: 0.008,
  frontAxle: 0.61,
  rearAxle: 2.895,
  archR: 0.312,
  hubY: 0.277,
  wellZ: 0.52,
  doors: const [ShellDoor(1.0, 1.95, y0: 0.215, topS: 1.44)],
  sillY: 0.21,
  glassZ0: 0.655,
  tumble: 0.085,
  roofEdgeY: 1.115,
  roof: const [(1.42, 1.14), (1.62, 1.172), (1.85, 1.18), (2.06, 1.165)],
  roofFlatZ: 0.44,
  roofFall: 0.012,
  rear: const PanelDeckRear(
    lid: (2.38, 2.98, 0.48),
    window: (z0: 0, z1: 0.36, y0: 0.88, y1: 1.04),
    softTop: true,
  ),
  tail: const [(0.404, 3.365, 0.6), (0.745, 3.335, 0.64)],
  tailLamp: (z0: 0.33, z1: 0.6, y0: 0.555, y1: 0.655),
  rearFootS: 2.32,
  rearFootY: 0.805,
  backTopS: 2.06,
  cabin: const ShellCabin(
    floorY: 0.19,
    headlinerY: 1.125,
    trimZ: 0.53,
    bulkheadS: 0.97,
    endS: 2.16,
    hips: [1.75],
    hipZ: 0.31,
    hipY: 0.33,
    cushionY: 0.25,
    dashS: 1.25,
    dashTopY: 0.775,
    wheelS: 1.36,
    wheelY: 0.7,
    columnY0: 0.5,
  ),
  plateFY: 0.27,
  plateRY: 0.6,
  exhaustZ: -0.3,
  bay: (2.2, 2.92, 0.2, 0.72, 0.5),
  noseBox: (0.2, 0.9, 0.25, 0.6, 0.45),
  sideIntake: (2.37, 2.5, 0.45, 0.67),
  flap: (2.05, 2.16, 0.6, 0.7),
  strip: false,
);
