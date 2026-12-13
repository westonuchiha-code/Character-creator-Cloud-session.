import '../mounts.dart';
import 'body.dart';

const retroCoupe = CarBody(
  id: 'retroCoupe',
  label: 'Retro Coupe',
  note:
      "A round '60s two-door, 360 class limits; rear engine, fender "
      'mirrors',
  refs: '50f3d1dd 9dd9a52c fcbcdee6 6deecb1b',
  length: 2.995,
  width: 1.295,
  height: 1.36,
  wheelbase: 1.8,
  trackF: 1.14,
  trackR: 1.07,
  clearance: 0.17,
  // 4.50-10.
  wheelRadius: 0.25,
  wheelWidth: 0.115,
  rimInch: 10,
  frontOverhang: 0.5,
  engine: EnginePlace.rear,
  lower: [
    (0, 0.45),
    (0.15, 0.62),
    (0.55, 0.72),
    (0.95, 0.76),
    (2.3, 0.76),
    (2.8, 0.7),
    (2.995, 0.5),
  ],
  cabin: [
    (0.95, 0.76),
    (1.3, 1.3),
    (1.5, 1.36),
    (2.0, 1.34),
    (2.55, 0.98),
    (2.7, 0.72),
  ],
  tumblehome: 0.1,
  rows: [SeatRow(1.45, 2), SeatRow(2.15, 2)],
  hipY: 0.4,
  doors: [DoorSpec(DoorKind.hinged, 0.95, 1.8)],
  hatch: HatchSpec(DoorKind.bootLid, bottomY: 0.5, topY: 0.72),
  bay: Span(2.45, 2.95, 0.2, 0.68),
  bonnet: true,
  deck: (2.7, 2.95),
  mirrorS: 0.45,
);
