import '../mounts.dart';
import 'body.dart';

const keiTruck = CarBody(
  id: 'keiTruck',
  label: 'Kei Truck',
  note:
      "A cab-over kei truck, '70s-'80s class limits (blueprint "
      'ad8480ed); engine under the seat',
  refs: 'ad8480ed 7cc0e02c fb32a8f3 ef64ef02 7fefcda1',
  length: 3.395,
  width: 1.475,
  height: 1.85,
  wheelbase: 2.0176,
  trackF: 1.2757,
  trackR: 1.2529,
  clearance: 0.17,
  wheelRadius: 0.265,
  wheelWidth: 0.135,
  rimInch: 12,
  // (The blueprint: 0.56 behind the rear axle.)
  frontOverhang: 0.7818,
  engine: EnginePlace.underSeat,
  lower: [(0, 0.99), (1.3956, 0.99), (1.3956, 0.93), (3.395, 0.93)],
  cabin: [
    (0.065, 0.99),
    (0.3, 1.7734),
    (0.4974, 1.8361),
    (0.7758, 1.85),
    (1.3774, 1.8416),
    (1.385, 0.99),
  ],
  cabinInset: 0.03,
  tumblehome: 0.05,
  rows: [SeatRow(0.8, 2)],
  hipY: 0.78,
  doors: [DoorSpec(DoorKind.hinged, 0.19, 1.2558)],
  hatch: HatchSpec(DoorKind.dropSide, bottomY: 0.655, topY: 0.93),
  bay: Span(1.4541, 2.156, 0.3, 0.645),
  // (The blueprint's bed: 1.87 by 1.23, its floor 0.655 up.)
  cargo: Span(1.4063, 3.3737, 0.655, 0.93),
);
