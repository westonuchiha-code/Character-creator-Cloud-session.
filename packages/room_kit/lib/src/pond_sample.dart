/// The RiverFlair boat pond (our homage to a 1990s mall's pond by the
/// food court): a 14 × 13 m hall with the big railed pond, the
/// lighthouse island and the fountain standing on its water (both
/// running), benches, plants and lamps round it, a food-court table or
/// two at the back. Its own part of the mall: the fun park is another.
library;

import 'design.dart';
import 'rules.dart';

/// [d] with each of [items] (type, x, z, turn, state) placed in turn (a
/// sample that does not fit is a mistake here, so it throws).
RoomDesign _place(
  RoomDesign d,
  List<(String, int, int, int, Map<String, Object?>?)> items,
) {
  for (final (type, x, z, turn, state) in items) {
    final (next, problem) = placeObject(d, type, x, z, turn, state: state);
    if (next == null) {
      throw StateError('${d.name}: $type at $x, $z: $problem');
    }
    d = next;
  }
  return d;
}

const _running = <String, Object?>{'on': true, 'running': true};

final RoomDesign boatPondSample = _place(
  const RoomDesign(
    name: 'RiverFlair boat pond',
    width: 28,
    depth: 28,
    height: 5.0,
    floor: 'marble',
    walls: 'cream',
    ceiling: 'ceilingTiles',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 13,
        width: 2,
        style: 'entry',
      ),
    ],
  ),
  [
    ('pdPondLRailed', 4, 5, 0, null),
    ('pdLighthouse', 8, 9, 0, _running),
    ('pdFountain', 16, 16, 0, _running),
    // The food court's edge at the back.
    ('table', 3, 1, 0, null),
    ('chair', 2, 1, 1, null),
    ('chair', 6, 1, 3, null),
    ('table', 22, 1, 0, null),
    ('chair', 21, 1, 1, null),
    ('chair', 25, 1, 3, null),
    ('plant', 10, 1, 0, null),
    ('plant', 17, 1, 0, null),
    // Round the pond: benches facing it, plants, lamps.
    ('bench', 0, 12, 1, null),
    ('bench', 26, 12, 3, null),
    ('bench', 7, 26, 2, null),
    ('bench', 18, 26, 2, null),
    ('plant', 1, 25, 0, null),
    ('plant', 26, 25, 0, null),
    ('floorLamp', 1, 6, 0, null),
    ('floorLamp', 26, 6, 0, null),
    // A run of the railing by the door.
    ('pdRail', 6, 27, 0, null),
    ('pdRailPost', 10, 27, 0, null),
    ('pdRail', 18, 27, 0, null),
    ('pdRailPost', 22, 27, 0, null),
  ],
);
