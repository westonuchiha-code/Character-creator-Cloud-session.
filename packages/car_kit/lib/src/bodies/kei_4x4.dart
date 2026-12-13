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
  frontOverhang: 0.45,
  engine: EnginePlace.front,
  fourWheelDrive: true,
  lower: [(0, 0.75), (0.06, 0.92), (0.62, 0.95), (2.99, 0.98)],
  cabin: [
    (0.62, 0.95),
    (0.85, 1.62),
    (0.95, 1.7),
    (2.95, 1.7),
    (2.985, 1.66),
    (2.985, 0.98),
  ],
  cabinInset: 0.03,
  tumblehome: 0.05,
  rows: [SeatRow(1.3, 2), SeatRow(2.2, 2)],
  hipY: 0.65,
  doors: [DoorSpec(DoorKind.hinged, 0.65, 1.55)],
  hatch: HatchSpec(DoorKind.barn, bottomY: 0.4),
  bay: Span(0.05, 0.6, 0.3, 0.88),
  bonnet: true,
  mirrorS: 0.3,
);
