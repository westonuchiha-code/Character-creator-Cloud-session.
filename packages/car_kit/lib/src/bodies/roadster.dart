import '../mounts.dart';
import 'body.dart';

const roadster = CarBody(
  id: 'roadster',
  label: 'Roadster',
  note:
      "A small two-seat open roadster, '90s (blueprint 0048a9f3); "
      'mid engine, soft top up',
  refs: '0048a9f3 3ca5940e 6d505acd',
  length: 3.395,
  width: 1.475,
  height: 1.18,
  wheelbase: 2.285,
  trackF: 1.3,
  trackR: 1.275,
  clearance: 0.125,
  // 165/60 R14.
  wheelRadius: 0.277,
  wheelWidth: 0.165,
  rimInch: 14,
  frontOverhang: 0.61,
  engine: EnginePlace.mid,
  lower: [(0, 0.55), (0.95, 0.78), (2.6, 0.8), (3.395, 0.75)],
  cabin: [(0.95, 0.78), (1.4, 1.18), (2.1, 1.18), (2.55, 0.8)],
  tumblehome: 0.1,
  rows: [SeatRow(1.75, 2)],
  hipY: 0.33,
  doors: [DoorSpec(DoorKind.hinged, 0.98, 2.0)],
  hatch: HatchSpec(DoorKind.bootLid, bottomY: 0.75),
  bay: Span(2.15, 2.85, 0.18, 0.72),
  bonnet: true,
  deck: (2.75, 3.25),
);
