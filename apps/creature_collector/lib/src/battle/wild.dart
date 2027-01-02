/// The wild ones: what lives where, and whether a step brings one out.
/// Pure Dart.
library;

import 'dart:math';

import 'monsters.dart';

/// Every number of the wild ones, to change here and nowhere else.
abstract final class WildNumbers {
  /// Of 256 steps in tall grass, how many bring something out.
  static const town = 25, road1 = 25;

  /// After a fight, this many steps without another.
  static const quiet = 3;

  /// How many steps the spray keeps the weaker ones off.
  static const spray = 100;

  /// Of 256 that come out, how many are the first of an area's list
  /// ([Area.lives]), the second, and so on.
  static const share = [51, 51, 39, 25, 25, 25, 13, 13, 11, 3];
}

/// One area's list. Another area is another row in [areas].
class Area {
  const Area({required this.name, required this.often, required this.lives});

  /// As the journal has it.
  final String name;

  /// Of 256 steps in its tall grass, how many bring something out.
  final int often;

  /// Ten, the common ones first ([WildNumbers.share]): what and at which
  /// level.
  final List<(String, int)> lives;

  /// One step (null: nothing).
  Monster? step(Random r) => r.nextInt(256) < often ? any(r) : null;

  Monster any(Random r) {
    var n = r.nextInt(256);
    for (final (i, (kind, level)) in lives.indexed) {
      if ((n -= WildNumbers.share[i]) < 0) {
        return Monster(kind, level, born: r.nextInt(65536));
      }
    }
    throw StateError('ten live in an area');
  }
}

/// Two kinds, about as common as each other. (Stand-ins: two of the three
/// partners, until there are others.)
const _firstTwo = [
  ('fireCat', 3), ('poisonMushroom', 3), ('poisonMushroom', 3), //
  ('poisonMushroom', 2), ('fireCat', 2), ('fireCat', 3), //
  ('fireCat', 3), ('poisonMushroom', 4), ('fireCat', 4), //
  ('fireCat', 5),
];

/// By the place's name. (The same live on both sides of the town's edge.)
const areas = <String, Area>{
  'town': Area(name: 'first town', often: WildNumbers.town, lives: _firstTwo),
  'road_1': Area(
    name: 'first road',
    often: WildNumbers.road1,
    lives: _firstTwo,
  ),
};
