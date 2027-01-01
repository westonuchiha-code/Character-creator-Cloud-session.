/// What is in the practice yard: where the coins lie, where the teacher
/// stands, what the teacher says.
library;

import 'dart:math' as math;

import '../scene/place_view.dart' show Breakable, PlaceData;
import '../sim/pickups.dart';
import 'play_session.dart' show Goal;
import '../sim/solids.dart';
import '../sim/talk.dart';

/// Ordinary coins count one, the rare ones five. They show the way.
const _coins = [
  (13.0, 10.5), (13.0, 7.5), // toward the steps
  (13.0, 4.25), (14.0, -0.25), (12.5, -4.75), // on them
  (14.5, -10.5), (13.0, -14.0), (10.5, -15.5), // to the water
  (1.0, -15.5), // on the island
  (-14.0, -9.0), (-16.5, -6.0), (-14.0, -3.0), (-16.5, 0.0), // on the tiles
  (-9.0, -15.5), (-14.0, -14.5), // past it, to the chasm
  (-13.0, 3.5), (-15.5, 11.0), // the ledge past it, through the gate
  (-13.0, 13.0), (0.0, 2.6), (2.5, 2.5), // to the tower
  (-7.25, -8.25), (-4.25, -1.25), // the short way
  (0.8, 18.5), (3.2, 18.5), // beside the disc on the high ledge
];

/// Off the way: behind the tower, on the high ledge (up from the crate).
const _rare = [(1.0, -7.0), (2.0, 18.5)];

List<Pickup> yardCoins(Solids s) => [
  for (final (list, kind, worth) in const [
    (_coins, 'coin', 1),
    (_rare, 'coinRare', 5),
  ])
    for (final (x, z) in list)
      Pickup(kind, worth, x, s.floorBelow(x, z, 50)!.y + 0.75, z),
];

/// Before the class's door, on the porch.
Goal classDoor(PlaceData d) {
  final m = d.movers.firstWhere((m) => m.object == 'dwStoneDoor');
  final z = m.restZ + 1;
  return Goal(m.restX, d.solids.floorBelow(m.restX, z, 9)!.y, z);
}

/// Two coins inside every crate.
List<Pickup> crateCoins(List<Breakable> crates) => [
  for (final c in crates)
    for (var i = 0; i < 2; i++)
      Pickup('coin', 1, c.x, c.y, c.z)..inside = c.node,
];

const teacherX = 6.8, teacherZ = 13.4;
const teacherFacing = math.pi * 0.25;

List<Line> teacherSays({required int left, required bool met}) => left == 0
    ? const [Line('Every last coin! Now get to that door.')]
    : met
    ? const [
        Line('Up the steps, over the water, round the wall. Run!'),
        Line(
          'Or hop the stones behind the tower. '
          'Quicker, but it is a long way down.',
          move: 'talkExplain',
        ),
      ]
    : const [
        Line("There you are! The bell is about to ring."),
        Line(
          'Class is through the door half way up that tower. '
          'Up the steps and round the wall.',
          move: 'talkExplain',
        ),
        Line(
          'Hop the stones behind the tower if you dare. '
          'Quicker, but it is a long way down.',
          move: 'talkExplain',
        ),
        Line(
          'Blow at crates with your vape stick for coins. '
          'Coins help your grade.',
          move: 'talkExplain',
        ),
      ];
