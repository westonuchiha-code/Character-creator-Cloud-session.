/// Ready-made taxi and patrol looks: each a colourway (the paint, the
/// livery's colours, the sign's or the beacons') with the parts that
/// make it (the roof's sign, the livery, the door's crest; a taxi's fare
/// meter, a patrol car's push bar). Our own pairings; one of each
/// kind is the usual look. Applied like any colourway
/// ([CarColorway.applyTo]) and then repaired for the body.
library;

import '../registry.dart';

CarColorway _taxi(
  String label,
  int paint,
  int a,
  int b,
  int sign,
  int mark, {
  String roof = 'taxiLantern',
  String livery = 'cabBand',
  String crest = 'crestLantern',
  bool faithful = false,
}) => CarColorway(
  label,
  {'paint': paint, 'livery1': a, 'livery2': b, 'sign': sign, 'signMark': mark},
  parts: {
    'roofSign': roof,
    'fareMeter': 'dash',
    'roofRack': 'none',
    'livery': livery,
    'doorCrest': crest,
    'twoTone': 'mono',
    'paintFinish': 'solid',
  },
  faithful: faithful,
);

/// Taxi looks.
final List<CarColorway> taxiLooks = [
  _taxi(
    'Sunflower Cab',
    0xFFF2C81E,
    0xFF202226,
    0xFFF4F1E6,
    0xFFF2D640,
    0xFF202226,
    faithful: true,
  ),
  _taxi(
    'Mint Cab',
    0xFF9EDFC0,
    0xFF1E6E64,
    0xFFF4F1E6,
    0xFFF4F1E6,
    0xFF1E6E64,
    roof: 'taxiGlobe',
    livery: 'cabDoors',
    crest: 'crestChecker',
  ),
  _taxi(
    'Tangerine Cab',
    0xFFE8742A,
    0xFF1D2B5C,
    0xFFF4F1E6,
    0xFFF4F1E6,
    0xFF1D2B5C,
  ),
  _taxi(
    'Plum Cab',
    0xFF5B2E5E,
    0xFFF2D640,
    0xFFE0408C,
    0xFFE0408C,
    0xFFF4F1E6,
    livery: 'cabDoors',
    crest: 'crestChecker',
  ),
  _taxi(
    'Sky Cab',
    0xFF38C0D8,
    0xFFF4F1E6,
    0xFF1D2B5C,
    0xFFF2D640,
    0xFF1D2B5C,
    roof: 'taxiGlobe',
  ),
  _taxi(
    'Night Cab',
    0xFF202226,
    0xFFD8B04A,
    0xFFC8302C,
    0xFFB6E04A,
    0xFF202226,
    livery: 'cabDoors',
    crest: 'crestChecker',
  ),
];

CarColorway _patrol(
  String label,
  int paint,
  int a,
  int b,
  int beacon,
  int beacon2, {
  String roof = 'patrolBar',
  String livery = 'patrolHalves',
  String crest = 'crestPatrol',
  String bumper = 'pushBar',
  bool faithful = false,
}) => CarColorway(
  label,
  {
    'paint': paint,
    'livery1': a,
    'livery2': b,
    'beacon': beacon,
    'beacon2': beacon2,
  },
  parts: {
    'roofSign': roof,
    // (No fare meter: one left from a taxi look goes.)
    'fareMeter': 'none',
    'roofRack': 'none',
    'bumperF': bumper,
    'livery': livery,
    'doorCrest': crest,
    'twoTone': 'mono',
    'paintFinish': 'solid',
  },
  faithful: faithful,
);

/// Patrol looks.
final List<CarColorway> patrolLooks = [
  _patrol(
    'Panda Patrol',
    0xFFF0F0EC,
    0xFF202226,
    0xFFC8302C,
    0xFFD8201C,
    0xFFD8201C,
    faithful: true,
  ),
  _patrol(
    'Harbour Patrol',
    0xFFF4F1E6,
    0xFF1D2B5C,
    0xFFF2D640,
    0xFF2A62D8,
    0xFF2A62D8,
    roof: 'patrolVee',
    livery: 'patrolBand',
    crest: 'crestTower',
  ),
  _patrol(
    'Night Watch',
    0xFF2A2C30,
    0xFF1E8C8A,
    0xFFB6E04A,
    0xFFD8201C,
    0xFF2A62D8,
    crest: 'crestTower',
  ),
  _patrol(
    'Orchard Ranger',
    0xFFF4ECD2,
    0xFF3C6E3A,
    0xFFE8742A,
    0xFFF2A018,
    0xFFF2A018,
    roof: 'patrolVee',
    crest: 'crestLeaf',
  ),
  _patrol(
    'Violet Beat',
    0xFFB8A2E0,
    0xFF5B2E5E,
    0xFFF4F1E6,
    0xFFE0408C,
    0xFF2A62D8,
    livery: 'patrolBand',
  ),
];
