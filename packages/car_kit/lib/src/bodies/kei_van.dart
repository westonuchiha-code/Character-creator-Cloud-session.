import '../mounts.dart';
import 'body.dart';

const keiVan = CarBody(
  id: 'keiVan',
  label: 'Kei Van',
  note:
      "A cab-over kei van, '90s class limits; sliding back doors, "
      'engine under the seats',
  refs: '04cc071e 64aa4f18 907f8d83 0620e911',
  length: 3.395,
  width: 1.475,
  height: 1.88,
  wheelbase: 1.9592,
  trackF: 1.29,
  trackR: 1.2794,
  clearance: 0.16,
  // 145 R12.
  wheelRadius: 0.271,
  wheelWidth: 0.145,
  rimInch: 12,
  // (The side photo: the front wheels under the front doors, a short
  // tail behind the rear ones.)
  frontOverhang: 0.8208,
  engine: EnginePlace.underSeat,
  lower: [(0, 1.0), (0.45, 1.08), (3.395, 1.08)],
  cabin: [
    (0.17, 1.0),
    (0.45, 1.82),
    (0.6171, 1.865),
    (0.9, 1.88),
    (3.15, 1.88),
    (3.3, 1.86),
    (3.34, 1.8),
    (3.362, 1.08),
  ],
  cabinInset: 0.0475,
  tumblehome: 0.05,
  rows: [SeatRow(0.9, 2), SeatRow(1.95, 2)],
  hipY: 0.8,
  doors: [
    DoorSpec(DoorKind.hinged, 0.27, 1.194),
    DoorSpec(DoorKind.sliding, 1.2675, 2.24),
  ],
  hatch: HatchSpec(DoorKind.liftgate, bottomY: 0.6),
  // (The liftgate's top, behind the roof.)
  deck: (3.3, 3.34),
  bay: Span(1.6875, 2.4, 0.3, 0.58),
  cargo: Span(2.4, 3.3, 0.6, 1.79),
);
