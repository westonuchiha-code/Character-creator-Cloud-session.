import '../mounts.dart';
import 'body.dart';
import 'hot_hatch_shape.dart';

/// The Hot Hatch. Its panels are modelled (hot_hatch_build.dart, from
/// [HatchShape]); the outline here is the same shape, for the kit's
/// checks and the creator's lists.
const hotHatch = CarBody(
  id: 'hotHatch',
  label: 'Hot Hatch',
  note: "A boxy three-door kei hatch, '90s class limits; front engine",
  refs: '060c6aa4 c5621636 2e7dac24 da43f33f a391655a',
  length: HatchShape.length,
  width: HatchShape.width,
  height: HatchShape.height,
  wheelbase: 2.335,
  trackF: 1.215,
  trackR: 1.2,
  clearance: HatchShape.base,
  // 155/65 R13.
  wheelRadius: 0.266,
  wheelWidth: 0.155,
  frontOverhang: HatchShape.frontAxle,
  engine: EnginePlace.front,
  lower: [
    (0, 0.47),
    (0.032, 0.47),
    (0.032, 0.632),
    (0.046, 0.64),
    (0.7, 0.8),
    (0.76, 0.8),
    (3.222, 0.86),
    (3.262, 0.47),
    (3.295, 0.47),
  ],
  cabin: [
    (0.76, 0.8),
    (1.45, 1.372),
    (1.9, 1.385),
    (2.6, 1.385),
    (3.02, 1.377),
    (3.07, 1.345),
    (3.222, 0.86),
  ],
  cabinInset: 0.0425,
  tumblehome: 0.07,
  rows: [SeatRow(HatchShape.frontHipS, 2), SeatRow(HatchShape.rearHipS, 2)],
  hipY: HatchShape.hipY,
  doors: [DoorSpec(DoorKind.hinged, HatchShape.doorS0, HatchShape.doorS1)],
  hatch: HatchSpec(DoorKind.liftgate, bottomY: HatchShape.hatchY0),
  bay: Span(HatchShape.bayS0, HatchShape.bayS1, HatchShape.bayY0, 0.62),
  bonnet: true,
  deck: (2.9, 3.07),
);
