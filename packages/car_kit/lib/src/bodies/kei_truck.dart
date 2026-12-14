import '../mounts.dart';
import 'body.dart';

const keiTruck = CarBody(
  id: 'keiTruck',
  label: 'Kei Truck',
  note:
      "A cab-over kei truck, '70s-'80s class limits (blueprint "
      'ad8480ed); engine under the seat',
  refs: 'ad8480ed 7cc0e02c fb32a8f3 ef64ef02 7fefcda1',
  length: 2.995,
  width: 1.295,
  height: 1.61,
  wheelbase: 1.73,
  trackF: 1.12,
  trackR: 1.1,
  clearance: 0.17,
  wheelRadius: 0.265,
  wheelWidth: 0.135,
  rimInch: 12,
  // (The blueprint: 0.56 behind the rear axle.)
  frontOverhang: 0.705,
  engine: EnginePlace.underSeat,
  lower: [(0, 0.99), (1.115, 0.99), (1.115, 0.93), (2.995, 0.93)],
  cabin: [
    (0.065, 0.99),
    (0.3, 1.555),
    (0.47, 1.6),
    (0.7, 1.61),
    (1.1, 1.604),
    (1.105, 0.99),
  ],
  cabinInset: 0.03,
  tumblehome: 0.05,
  rows: [SeatRow(0.72, 2)],
  hipY: 0.78,
  doors: [DoorSpec(DoorKind.hinged, 0.19, 1.02)],
  hatch: HatchSpec(DoorKind.dropSide, bottomY: 0.655, topY: 0.93),
  bay: Span(1.17, 1.83, 0.3, 0.645),
  // (The blueprint's bed: 1.87 by 1.23, its floor 0.655 up.)
  cargo: Span(1.125, 2.975, 0.655, 0.93),
);
