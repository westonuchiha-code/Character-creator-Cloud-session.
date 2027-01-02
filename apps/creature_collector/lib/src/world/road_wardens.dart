/// The Wardens beside the first road, from the town up: where each stands,
/// and what they have. Another is another row; what they say is in words.dart.
library;

import 'dart:math' as math;

import 'warden.dart';
import 'words.dart';

List<Warden> roadWardens([String road = 'road_1']) {
  Warden at(
    int n,
    double x,
    double y,
    double z,
    double facing,
    List<(String, int)> has,
    int pays,
  ) {
    final id = 'road_warden_$n', says = wardenWords[id]!;
    return Warden(
      id,
      road,
      x,
      y,
      z,
      facing,
      name: says.name,
      looks: id,
      has: has,
      pays: pays,
      before: says.before,
      beatenSays: says.beaten,
      after: says.after,
      sight: 5,
    );
  }

  const north = math.pi, west = -math.pi / 2;
  return [
    at(1, -21.6, 1.29, 68, west, const [
      ('hoodedRat', 3),
      ('desertScorpion', 3),
    ], 12),
    at(2, 12, 2.834, 48.6, north, const [('scruffyTerrier', 5)], 16),
    at(3, 5, 5.487, 15.6, north, const [('pondStrider', 5)], 20),
    at(4, 2, 10.3, -44.6, north, const [
      ('fiddlerCrab', 4),
      ('meatCube', 5),
    ], 24),
    at(5, -10, 10.63, -58, north, const [
      ('tabbyKitten', 5),
      ('blackCat', 5),
    ], 32),
  ];
}
