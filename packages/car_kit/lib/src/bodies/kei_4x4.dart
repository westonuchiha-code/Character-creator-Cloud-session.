import '../mounts.dart';
import 'body.dart';

const kei4x4 = CarBody(
  id: 'kei4x4',
  label: 'Kei 4x4',
  note:
      "A small boxy four-wheel-drive wagon, '70s-'80s class limits "
      '(blueprint b117b7ce); a side-hinged back door',
  refs: 'b117b7ce ec4989c1',
  length: 2.99,
  width: 1.3,
  height: 1.7,
  wheelbase: 1.85,
  trackF: 1.09,
  trackR: 1.1,
  clearance: 0.235,
  wheelRadius: 0.31,
  wheelWidth: 0.13,
  rimInch: 16,
  frontOverhang: 0.52,
  engine: EnginePlace.front,
  fourWheelDrive: true,
  lower: [(0, 0.9), (0.055, 0.93), (0.78, 1.06), (2.99, 1.06)],
  cabin: [
    (0.78, 1.06),
    (0.98, 1.64),
    (1.32, 1.7),
    (2.72, 1.7),
    (2.86, 1.62),
    (2.968, 1.06),
  ],
  cabinInset: 0.03,
  tumblehome: 0.035,
  rows: [SeatRow(1.36, 2), SeatRow(2.12, 2)],
  hipY: 0.78,
  doors: [DoorSpec(DoorKind.hinged, 0.87, 1.62)],
  hatch: HatchSpec(DoorKind.barn, bottomY: 0.6),
  bay: Span(0.1, 0.68, 0.42, 0.98),
  bonnet: true,
  mirrorS: 0.3,
);
