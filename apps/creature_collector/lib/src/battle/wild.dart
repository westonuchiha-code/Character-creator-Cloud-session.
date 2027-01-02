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
  const Area({
    required this.name,
    required this.often,
    required this.lives,
    this.atNight = const [],
  });

  /// As the journal has it.
  final String name;

  /// Of 256 steps in its tall grass, how many bring something out.
  final int often;

  /// Ten, the common ones first ([WildNumbers.share]): what and at which
  /// level; and those that come out at night (none: the same).
  final List<(String, int)> lives, atNight;

  /// One step (null: nothing). [often]: how much likelier than usual.
  Monster? step(Random r, {double often = 1, bool night = false}) =>
      r.nextInt(256) < this.often * often ? any(r, night: night) : null;

  Monster any(Random r, {bool night = false}) {
    var n = r.nextInt(256);
    for (final (i, (kind, level))
        in (night && atNight.isNotEmpty ? atNight : lives).indexed) {
      if ((n -= WildNumbers.share[i]) >= 0) continue;
      final m = Monster(kind, level, born: r.nextInt(65536));
      var of = r.nextInt(256);
      for (final (item, share) in m.kind.carries) {
        if ((of -= share) >= 0) continue;
        m.held = item;
        break;
      }
      return m;
    }
    throw StateError('ten live in an area');
  }
}

/// By the place's name.
const areas = <String, Area>{
  'town': Area(
    name: 'first town',
    often: WildNumbers.town,
    lives: [
      ('hoodedRat', 2), ('scruffyTerrier', 2), ('tabbyKitten', 2), //
      ('hoodedRat', 3), ('gardenWriter', 2), ('fiddlerCrab', 2), //
      ('scruffyTerrier', 3), ('meatCube', 3), ('rootFairy', 3), //
      ('crystalStinger', 4),
    ],
    atNight: [
      ('hoodedRat', 2), ('tabbyKitten', 2), ('toxicPuddle', 2), //
      ('hoodedRat', 3), ('bandedGhost', 2), ('fiddlerCrab', 2), //
      ('ghostCrab', 3), ('meatCube', 3), ('rottenFairy', 3), //
      ('templeCat', 4),
    ],
  ),
  'road_1': Area(
    name: 'first road',
    often: WildNumbers.road1,
    lives: [
      ('hoodedRat', 3), ('gardenWriter', 3), ('scruffyTerrier', 3), //
      ('fiddlerCrab', 3), ('desertScorpion', 3), ('butterflyFairy', 4), //
      ('pondStrider', 4), ('hermitCrab', 4), ('stoneScorpion', 4), //
      ('stormScorpion', 5),
    ],
    atNight: [
      ('hoodedRat', 3), ('toxicPuddle', 3), ('tabbyKitten', 3), //
      ('meatCube', 3), ('bandedGhost', 4), ('cobaltTarantula', 4), //
      ('iceCube', 4), ('ghostCrab', 4), ('coalFairy', 4), //
      ('lanternFairy', 5),
    ],
  ),
};
