/// The Wardens beside the first road, from the town up: where each stands,
/// what they have and what they say. Another is another row.
library;

import 'dart:math' as math;

import 'warden.dart';

List<Warden> roadWardens([String road = 'road_1']) {
  Warden at(
    int n,
    String name,
    double x,
    double y,
    double z,
    double facing,
    List<(String, int)> has,
    int pays,
    List<String> before,
    String beaten,
    List<String> after, {
    double sight = 5,
  }) => Warden(
    'road_warden_$n',
    road,
    x,
    y,
    z,
    facing,
    name: name,
    looks: 'road_warden_$n',
    has: has,
    pays: pays,
    before: before,
    beatenSays: beaten,
    after: after,
    sight: sight,
  );
  const north = math.pi, west = -math.pi / 2;
  return [
    at(
      1,
      'Stone Turner Ollie',
      -21.6,
      1.29,
      68,
      west, //
      const [('hoodedRat', 3), ('gardenWriter', 3)],
      12,
      const ['Wait! Look what I found under that rock!'],
      "Well, it was asleep a minute ago.",
      const ['If you hold still, they come out by themselves.'],
    ),
    at(
      2,
      'Runner Bea',
      12,
      2.834,
      48.6,
      north, //
      const [('scruffyTerrier', 5)],
      16,
      const ['You have one too! Quick, before it gets dark!'],
      'Ugh! Again!',
      const ['Mine only listens when I run.'],
    ),
    at(
      3,
      'Reader Tobias',
      5,
      5.487,
      15.6,
      north, //
      const [('pondStrider', 4), ('butterflyFairy', 5)],
      20,
      const ['I have read everything there is about this. Allow me.'],
      'That was not in the book.',
      const ['Some of them only come out at night. That part is true.'],
    ),
    at(
      4,
      'Old Hand Marge',
      2,
      10.3,
      -44.6,
      north, //
      const [('fiddlerCrab', 5), ('meatCube', 5)],
      24,
      const ["Forty years I've stood here. Nobody walks by for free."],
      'Good. Good! Off you go, then.',
      const ['Give yours something to hold. It makes all the difference.'],
    ),
    at(
      5,
      'Show-off Lex',
      -10,
      10.63,
      -58,
      north, //
      const [('tabbyKitten', 5), ('emberProwler', 6)],
      32,
      const ["You won't get to the next town. Not past me."],
      'I was not even trying.',
      const ['The next town is right up there. Enjoy it, I guess.'],
    ),
  ];
}
