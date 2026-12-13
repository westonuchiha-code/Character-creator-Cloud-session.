import '../mounts.dart';
import 'body.dart';

const hotHatch = CarBody(
  id: 'hotHatch',
  label: 'Hot Hatch',
  note: "A boxy three-door kei hatch, '90s class limits; front engine",
  refs: '060c6aa4 c5621636 2e7dac24 da43f33f a391655a',
  length: 3.295,
  width: 1.395,
  height: 1.385,
  wheelbase: 2.335,
  trackF: 1.215,
  trackR: 1.2,
  clearance: 0.15,
  // 155/65 R13.
  wheelRadius: 0.266,
  wheelWidth: 0.155,
  frontOverhang: 0.55,
  engine: EnginePlace.front,
  lower: [(0, 0.64), (0.7, 0.8), (2.55, 0.86), (3.295, 0.86)],
  cabin: [(0.7, 0.8), (1.45, 1.385), (2.95, 1.385), (3.2, 1.33), (3.24, 0.86)],
  rows: [SeatRow(1.65, 2), SeatRow(2.45, 2)],
  hipY: 0.45,
  doors: [DoorSpec(DoorKind.hinged, 0.95, 2.05)],
  hatch: HatchSpec(DoorKind.liftgate, bottomY: 0.58),
  bay: Span(0.05, 0.68, 0.25, 0.74),
  bonnet: true,
  deck: (2.95, 3.2),
);
