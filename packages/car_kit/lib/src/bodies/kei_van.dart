import '../mounts.dart';
import 'body.dart';

const keiVan = CarBody(
  id: 'keiVan',
  label: 'Kei Van',
  note:
      "A cab-over kei van, '90s class limits; sliding back doors, "
      'engine under the seats',
  refs: '04cc071e 64aa4f18 907f8d83 0620e911',
  length: 3.295,
  width: 1.395,
  height: 1.88,
  wheelbase: 1.9,
  trackF: 1.22,
  trackR: 1.21,
  clearance: 0.16,
  // 145 R12.
  wheelRadius: 0.271,
  wheelWidth: 0.145,
  rimInch: 12,
  frontOverhang: 0.6,
  engine: EnginePlace.underSeat,
  lower: [(0, 0.95), (3.295, 0.95)],
  cabin: [
    (0.02, 0.95),
    (0.3, 1.8),
    (0.45, 1.88),
    (3.25, 1.88),
    (3.28, 1.85),
    (3.29, 0.95),
  ],
  rows: [SeatRow(0.72, 2), SeatRow(1.75, 2)],
  hipY: 0.8,
  doors: [
    DoorSpec(DoorKind.hinged, 0.25, 1.05),
    DoorSpec(DoorKind.sliding, 1.1, 1.85),
  ],
  hatch: HatchSpec(DoorKind.liftgate, bottomY: 0.5),
  bay: Span(0.95, 1.65, 0.22, 0.6),
  cargo: Span(2.15, 3.25, 0.62, 1.75),
);
