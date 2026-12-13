import '../mounts.dart';
import 'body.dart';

const tallWagon = CarBody(
  id: 'tallWagon',
  label: 'Tall Wagon',
  note:
      "A tall five-door kei wagon, late-'90s class limits; front "
      'engine, room for everyone',
  refs: '5129eea9 d4076856 983ab039 420e48dc',
  length: 3.395,
  width: 1.475,
  height: 1.68,
  wheelbase: 2.36,
  trackF: 1.29,
  trackR: 1.285,
  clearance: 0.155,
  // 155/65 R13.
  wheelRadius: 0.266,
  wheelWidth: 0.155,
  rimInch: 14,
  frontOverhang: 0.58,
  engine: EnginePlace.front,
  lower: [(0, 0.68), (0.62, 0.9), (3.395, 0.95)],
  cabin: [(0.62, 0.9), (1.45, 1.68), (3.3, 1.68), (3.36, 1.6), (3.385, 0.95)],
  rows: [SeatRow(1.55, 2), SeatRow(2.4, 2)],
  hipY: 0.62,
  doors: [
    DoorSpec(DoorKind.hinged, 0.75, 1.85),
    DoorSpec(DoorKind.hinged, 1.88, 2.75),
  ],
  hatch: HatchSpec(DoorKind.liftgate, bottomY: 0.55),
  bay: Span(0.05, 0.6, 0.25, 0.82),
  bonnet: true,
);
