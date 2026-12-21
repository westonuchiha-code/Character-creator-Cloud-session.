import '../mounts.dart';
import 'body.dart';

const microVan = CarBody(
  id: 'microVan',
  label: 'Micro Van',
  note:
      "A tiny kei delivery van, '90s: two seats, round nose, a box behind "
      'the cab; engine under the seat',
  refs: '6e0eceeb 831c5d9b',
  length: 2.795,
  width: 1.335,
  height: 1.65,
  wheelbase: 1.84,
  trackF: 1.14,
  trackR: 1.14,
  clearance: 0.15,
  // 145 R12.
  wheelRadius: 0.271,
  wheelWidth: 0.145,
  rimInch: 12,
  frontOverhang: 0.42,
  engine: EnginePlace.underSeat,
  lower: [(0, 0.68), (0.4, 0.9), (1.4, 0.95), (1.4, 1.65), (2.795, 1.65)],
  cabin: [(0.5, 0.92), (0.85, 1.5), (1.3, 1.52), (1.38, 0.95)],
  tumblehome: 0.09,
  rows: [SeatRow(1.06, 2)],
  hipY: 0.7,
  doors: [DoorSpec(DoorKind.hinged, 0.55, 1.35)],
  hatch: HatchSpec(DoorKind.barn, bottomY: 0.55, topY: 1.6),
  bay: Span(0.75, 1.3, 0.2, 0.55),
  bonnet: true,
  cargo: Span(1.45, 2.77, 0.55, 1.6),
);
