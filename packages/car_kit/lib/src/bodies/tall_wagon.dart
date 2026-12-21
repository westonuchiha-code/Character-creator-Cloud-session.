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
  height: 1.78,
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
  lower: [(0, 0.76), (0.64, 0.93), (3.395, 0.98)],
  cabin: [
    (0.7, 0.93),
    (1.24, 1.7112),
    (1.45, 1.7628),
    (1.75, 1.78),
    (3.05, 1.78),
    (3.26, 1.7571),
    (3.3, 1.6882),
    (3.36, 0.98),
  ],
  cabinInset: 0.0475,
  tumblehome: 0.055,
  rows: [SeatRow(1.55, 2), SeatRow(2.4, 2)],
  hipY: 0.62,
  doors: [
    DoorSpec(DoorKind.hinged, 0.93, 1.8),
    DoorSpec(DoorKind.hinged, 1.83, 2.62),
  ],
  hatch: HatchSpec(DoorKind.liftgate, bottomY: 0.52),
  // (The liftgate's top, behind the roof.)
  deck: (3.26, 3.3),
  bay: Span(0.1, 0.685, 0.27, 0.85),
  bonnet: true,
);
