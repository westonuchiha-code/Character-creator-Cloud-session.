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
  lower: [(0, 1.0), (1.125, 1.0), (1.125, 0.93), (2.995, 0.93)],
  cabin: [
    (0.03, 1.0),
    (0.2, 1.58),
    (0.3, 1.61),
    (1.05, 1.61),
    (1.1, 1.58),
    (1.115, 1.0),
  ],
  cabinInset: 0.03,
  tumblehome: 0.05,
  rows: [SeatRow(0.68, 2)],
  hipY: 0.8,
  doors: [DoorSpec(DoorKind.hinged, 0.2, 1.05)],
  hatch: HatchSpec(DoorKind.dropSide, bottomY: 0.655, topY: 0.93),
  bay: Span(0.85, 1.45, 0.25, 0.6),
  // (The blueprint's bed: 1.87 by 1.23, its floor 0.655 up.)
  cargo: Span(1.125, 2.975, 0.655, 0.93),
);
