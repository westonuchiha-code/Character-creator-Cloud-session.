import '../mounts.dart';
import 'body.dart';

const gullwingCoupe = CarBody(
  id: 'gullwingCoupe',
  label: 'Gullwing Coupe',
  note:
      "A low two-seat kei coupe, '90s class limits; gullwing doors, "
      'mid engine',
  refs: '169805ae 94fa2650',
  length: 3.295,
  width: 1.395,
  height: 1.15,
  wheelbase: 2.235,
  trackF: 1.21,
  trackR: 1.21,
  clearance: 0.13,
  // 155/65 R13.
  wheelRadius: 0.266,
  wheelWidth: 0.155,
  frontOverhang: 0.58,
  engine: EnginePlace.mid,
  lower: [(0, 0.535), (0.68, 0.722), (2.3, 0.8), (3.295, 0.775)],
  cabin: [(0.7, 0.728), (1.39, 1.125), (1.62, 1.15), (2.08, 1.135), (2.3, 0.8)],
  tumblehome: 0.14,
  rows: [SeatRow(1.74, 2)],
  hipY: 0.32,
  doors: [DoorSpec(DoorKind.gullwing, 0.93, 1.98)],
  hatch: HatchSpec(DoorKind.bootLid, bottomY: 0.775),
  bay: Span(2.14, 2.86, 0.17, 0.74),
  bonnet: true,
  deck: (2.9, 3.2),
);
