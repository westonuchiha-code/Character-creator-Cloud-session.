import '../mounts.dart';
import 'body.dart';
import 'hot_hatch_shape.dart';

/// The Hot Hatch. Its panels are modelled (hot_hatch_build.dart, from
/// [HatchShape]); the outline here is the same shape as built (the
/// drawing stretched to full kei size), for the kit's checks and the
/// creator's lists.
const hotHatch = CarBody(
  id: 'hotHatch',
  label: 'Hot Hatch',
  note: "A boxy three-door kei hatch, '90s class limits; front engine",
  refs: '060c6aa4 c5621636 2e7dac24 da43f33f a391655a',
  length: HatchShape.builtLength,
  width: HatchShape.builtWidth,
  height: HatchShape.height,
  // (The drawing's, stretched as built.)
  wheelbase: (HatchShape.rearAxle - HatchShape.frontAxle) * HatchShape.ks,
  trackF: 1.215 * HatchShape.kz,
  trackR: 1.2 * HatchShape.kz,
  clearance: HatchShape.base,
  // 155/65 R13.
  wheelRadius: 0.266,
  wheelWidth: 0.155,
  frontOverhang: HatchShape.frontAxle * HatchShape.ks,
  engine: EnginePlace.front,
  lower: [
    (0, 0.47),
    (0.033, 0.47),
    (0.033, 0.632),
    (0.0474, 0.64),
    (0.7212, 0.8),
    (0.7831, 0.8),
    (3.3198, 0.86),
    (3.361, 0.47),
    (3.395, 0.47),
  ],
  cabin: [
    (0.7831, 0.8),
    (1.494, 1.372),
    (1.9577, 1.385),
    (2.6789, 1.385),
    (3.1117, 1.377),
    (3.1632, 1.345),
    (3.3198, 0.86),
  ],
  cabinInset: 0.0449,
  tumblehome: 0.074,
  rows: [
    SeatRow(HatchShape.frontHipS * HatchShape.ks, 2),
    SeatRow(HatchShape.rearHipS * HatchShape.ks, 2),
  ],
  hipY: HatchShape.hipY,
  doors: [
    DoorSpec(
      DoorKind.hinged,
      HatchShape.doorS0 * HatchShape.ks,
      HatchShape.doorS1 * HatchShape.ks,
    ),
  ],
  hatch: HatchSpec(DoorKind.liftgate, bottomY: HatchShape.hatchY0),
  bay: Span(
    HatchShape.bayS0 * HatchShape.ks,
    HatchShape.bayS1 * HatchShape.ks,
    HatchShape.bayY0,
    0.62,
  ),
  bonnet: true,
  deck: (2.988, 3.1632),
);
