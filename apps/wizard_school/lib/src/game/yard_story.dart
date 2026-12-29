/// What is in the practice yard: where the coins lie, where the teacher
/// stands, what the teacher says.
library;

import 'dart:math' as math;

import '../scene/place_view.dart' show Breakable;
import '../sim/pickups.dart';
import '../sim/solids.dart';
import '../sim/talk.dart';

/// Ordinary coins count one, the rare ones five.
const _coins = [
  (0.0, 12.6), (-0.5, 11.0), // toward the steps
  (-0.5, 7.5), (-0.5, 2.2), (-0.5, -3.8), // on them
  (-11.0, 10.0), (-12.0, 0.75), // the kerb, between the two blocks
  (10.0, 9.0), (10.0, 6.0), (11.0, 1.0), // up the ramp
  (5.5, -5.0), (5.5, -8.5), // along the narrow wall
];
const _rare = [(-0.5, -9.8), (5.5, -12.8)];

List<Pickup> yardCoins(Solids s) => [
  for (final (list, kind, worth) in const [
    (_coins, 'coin', 1),
    (_rare, 'coinRare', 5),
  ])
    for (final (x, z) in list)
      Pickup(kind, worth, x, s.floorBelow(x, z, 50)!.y + 0.75, z),
];

/// Two coins inside every crate.
List<Pickup> crateCoins(List<Breakable> crates) => [
  for (final c in crates)
    for (var i = 0; i < 2; i++)
      Pickup('coin', 1, c.x, c.y, c.z)..inside = c.node,
];

const teacherX = 3.2, teacherZ = 10.6;
const teacherFacing = -math.pi * 0.15;

List<Line> teacherSays({required int left, required bool met}) => left == 0
    ? const [
        Line("Every last one! You were on that wall like a cat."),
        Line(
          "Hang on to them. Somebody in my class sells things "
          "you'll want.",
          move: 'talkExplain',
        ),
      ]
    : met
    ? [
        Line(
          left == 1
              ? 'One more coin out there. Up high, or in a crate.'
              : '$left coins still out there. Up high, or in the crates.',
          move: 'talkExplain',
        ),
      ]
    : const [
        Line("There you are! Nice hat. And you found your vape stick."),
        Line(
          'Before I let you summon anything with legs, '
          'show me you can use yours.',
          move: 'talkExplain',
        ),
        Line(
          'Draw in, hold it, then blow it at those crates. '
          'Hold it longer for a big one.',
          move: 'talkExplain',
        ),
        Line('Then bring me every coin in this yard. Some are up high.'),
      ];
