/// Every body, in the plan's build order.
library;

export 'body.dart';
export 'hot_hatch.dart';
export 'kei_truck.dart';
export 'kei_van.dart';
export 'tall_wagon.dart';
export 'roadster.dart';
export 'gullwing_coupe.dart';
export 'micro_van.dart';
export 'retro_coupe.dart';
export 'kei_4x4.dart';

import 'hot_hatch.dart';
import 'kei_truck.dart';
import 'kei_van.dart';
import 'tall_wagon.dart';
import 'roadster.dart';
import 'gullwing_coupe.dart';
import 'micro_van.dart';
import 'retro_coupe.dart';
import 'kei_4x4.dart';
import 'body.dart';

/// The bodies, in build order.
const List<CarBody> carBodies = [
  hotHatch,
  keiTruck,
  keiVan,
  tallWagon,
  roadster,
  gullwingCoupe,
  microVan,
  retroCoupe,
  kei4x4,
];

/// The body called [id] (null: none).
CarBody? carBody(String id) {
  for (final b in carBodies) {
    if (b.id == id) return b;
  }
  return null;
}
