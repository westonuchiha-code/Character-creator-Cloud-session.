import '../mounts.dart';
import 'body.dart';

const microVan = CarBody(
  id: 'microVan',
  label: 'Micro Van',
  note:
      "A tiny kei delivery van, '90s: two seats, round nose, a box behind "
      'the cab; engine under the seat',
  refs: '6e0eceeb 831c5d9b',
  length: 3.395,
  width: 1.475,
  height: 1.85,
  wheelbase: 2.2858,
  trackF: 1.2596,
  trackR: 1.2596,
  clearance: 0.15,
  // 145 R12.
  wheelRadius: 0.271,
  wheelWidth: 0.145,
  rimInch: 12,
  frontOverhang: 0.42,
  engine: EnginePlace.underSeat,
  lower: [(0, 0.68), (0.4, 0.9), (1.598, 0.95), (1.598, 1.85), (3.395, 1.85)],
  cabin: [(0.5, 0.92), (0.8947, 1.6565), (1.4692, 1.6823), (1.5722, 0.95)],
  tumblehome: 0.09,
  rows: [SeatRow(1.16, 2)],
  hipY: 0.7,
  doors: [DoorSpec(DoorKind.hinged, 0.55, 1.5336)],
  hatch: HatchSpec(DoorKind.barn, bottomY: 0.55, topY: 1.7855),
  bay: Span(0.7684, 1.4692, 0.2, 0.55),
  bonnet: true,
  cargo: Span(1.6624, 3.3628, 0.55, 1.7855),
);
