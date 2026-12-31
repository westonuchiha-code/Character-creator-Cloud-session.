/// The wild ones: what lives where, and whether a step brings one out.
/// Pure Dart.
library;

import 'dart:math';

import 'monsters.dart';

/// One area's list. Another area is another row in [areas].
class Area {
  const Area({required this.name, required this.often, required this.lives});

  /// As the journal has it.
  final String name;

  /// Of 256 steps in its tall grass, how many bring something out.
  final int often;

  /// Ten, the common ones first ([_share]): what and at which level.
  final List<(String, int)> lives;

  /// Of 256, how many are the first of the list, the second, and so on.
  static const _share = [51, 51, 39, 25, 25, 25, 13, 13, 11, 3];

  /// One step (null: nothing).
  Monster? step(Random r) => r.nextInt(256) < often ? any(r) : null;

  Monster any(Random r) {
    var n = r.nextInt(256);
    for (final (i, (kind, level)) in lives.indexed) {
      if ((n -= _share[i]) < 0) {
        return Monster(kind, level, spark: r.nextInt(16));
      }
    }
    throw StateError('ten live in an area');
  }
}

/// By the place's name.
const areas = <String, Area>{
  // (Stand-ins: the three partners, until there are others.)
  'town': Area(
    name: 'first town',
    often: 25,
    lives: [
      ('poisonMushroom', 3), ('fireCat', 3), ('waterCrab', 3), //
      ('poisonMushroom', 2), ('fireCat', 2), ('waterCrab', 2), //
      ('poisonMushroom', 4), ('fireCat', 4), ('waterCrab', 4), //
      ('fireCat', 5),
    ],
  ),
  'road_1': Area(
    name: 'first road',
    often: 25,
    lives: [
      ('fireCat', 3), ('poisonMushroom', 3), ('waterCrab', 3), //
      ('fireCat', 2), ('poisonMushroom', 2), ('waterCrab', 2), //
      ('fireCat', 4), ('poisonMushroom', 4), ('waterCrab', 4), //
      ('poisonMushroom', 5),
    ],
  ),
};
