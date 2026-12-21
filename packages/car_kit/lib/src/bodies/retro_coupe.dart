import '../mounts.dart';
import 'body.dart';

const retroCoupe = CarBody(
  id: 'retroCoupe',
  label: 'Retro Coupe',
  note:
      "A round '60s two-door, 360 class limits; rear engine, fender "
      'mirrors',
  refs: '50f3d1dd 9dd9a52c fcbcdee6 6deecb1b',
  length: 3.395,
  width: 1.475,
  height: 1.36,
  wheelbase: 2.0973,
  trackF: 1.2985,
  trackR: 1.2187,
  clearance: 0.17,
  // 4.50-10.
  wheelRadius: 0.25,
  wheelWidth: 0.115,
  rimInch: 10,
  frontOverhang: 0.5205,
  engine: EnginePlace.rear,
  lower: [
    (0, 0.45),
    (0.1561, 0.62),
    (0.5725, 0.72),
    (0.9889, 0.76),
    (2.6178, 0.76),
    (3.1769, 0.7),
    (3.395, 0.5),
  ],
  cabin: [
    (0.9889, 0.76),
    (1.3786, 1.3),
    (1.65, 1.36),
    (2.2654, 1.34),
    (2.8973, 0.98),
    (3.0651, 0.72),
  ],
  tumblehome: 0.1,
  rows: [SeatRow(1.5821, 2), SeatRow(2.45, 2)],
  hipY: 0.4,
  doors: [DoorSpec(DoorKind.hinged, 0.9889, 2.0192)],
  hatch: HatchSpec(DoorKind.bootLid, bottomY: 0.5, topY: 0.72),
  bay: Span(2.7855, 3.3447, 0.2, 0.68),
  bonnet: true,
  deck: (3.0651, 3.3447),
  mirrorS: 0.4684,
);
