import 'package:creature_collector/src/world/warden.dart';

/// A STAND-IN, for the tests and films only: the name, the looks, the words,
/// the monsters, their levels and the pay are all still to be settled. It
/// stands beside the track north of the town, looking across it,
/// short of the tall grass.
Warden standIn({List<(String, int)>? has}) => Warden(
  'standIn',
  'town',
  -4,
  0,
  -12,
  1.5707963267948966,
  name: 'Stand-in',
  looks: 'rival',
  has: has ?? const [('fireCat', 3), ('waterCrab', 3)],
  pays: 15,
  before: const ['(Stand-in line before the fight.)'],
  beatenSays: '(Stand-in line on being beaten.)',
  after: const ['(Stand-in line for afterward.)'],
);
