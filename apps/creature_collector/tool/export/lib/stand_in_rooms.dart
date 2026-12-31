/// Plain rooms to play in until the town's own insides are made: the same
/// things stand in them, so the game is built against the real pieces.
library;

import 'package:room_kit/room_kit.dart';

typedef Put = ({
  String type,
  int x,
  int z,
  int turn,
  Map<String, Object?>? state,
  String? colours,
});

Put put(
  String type,
  int x,
  int z, [
  int turn = 0,
  Map<String, Object?>? state,
  String? colours,
]) => (type: type, x: x, z: z, turn: turn, state: state, colours: colours);

/// [d] with [things] put in it one after the other; what does not fit is a
/// mistake.
RoomDesign furnished(RoomDesign d, List<Put> things) {
  for (final p in things) {
    final (next, why) = placeObject(
      d,
      p.type,
      p.x,
      p.z,
      p.turn,
      state: p.state,
    );
    if (next == null) {
      throw StateError('${d.name}: ${p.type} at ${p.x}, ${p.z}: $why');
    }
    d = next;
    if (p.colours case final c?) {
      final id = d.objects.last.id;
      d = d.copyWith(
        objects: [
          for (final o in d.objects)
            o.id == id ? o.copyWith(colourway: () => c) : o,
        ],
      );
    }
  }
  return d;
}

/// Your bedroom, upstairs: 5.5 x 4.5 m, the way down on the right.
RoomDesign bedroom() => furnished(
  const RoomDesign(
    name: 'Your bedroom',
    width: 11,
    depth: 9,
    height: 2.5,
    floor: 'phBoardFloor',
    walls: 'whitePlaster',
    style: RoomStyle.realistic,
    openings: [
      RoomOpening(
        id: 'stairs',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 5,
        width: 2,
        style: 'passage',
      ),
      RoomOpening(
        id: 'window',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 3,
        width: 3,
      ),
    ],
  ),
  [
    put('rug', 4, 4),
    put('inBed', 0, 0),
    put('hmNightstand', 2, 0),
    put('books', 2, 0),
    put('tvStand', 3, 0),
    put('skCrt', 4, 0, 0, const {'on': true}),
    put('skConsole', 3, 0),
    put('desk', 6, 0),
    put('apComputer', 6, 0),
    put('ktWoodChair', 7, 2, 2),
    put('hmWallClock', 10, 0),
    put('hmDresser', 0, 5, 1),
  ],
);

/// The lab, as far as the rival's fight needs it: 9 x 8 m, its things round
/// the walls and the middle left clear.
RoomDesign lab() => furnished(
  const RoomDesign(
    name: 'The lab',
    width: 18,
    depth: 16,
    height: 3,
    floor: 'phConcrete',
    walls: 'phBoardPanels',
    style: RoomStyle.realistic,
    openings: [
      RoomOpening(
        id: 'street',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 8,
        width: 2,
        style: 'passage',
      ),
      RoomOpening(
        id: 'window',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 11,
        width: 3,
      ),
    ],
  ),
  [
    put('apFiler', 1, 0),
    put('apFiler', 2, 0),
    put('shelf', 4, 0),
    put('shelf', 6, 0),
    put('wkMedCabinet', 9, 0),
    put('desk', 14, 0),
    put('apComputer', 14, 0),
    put('ofWhiteboardStand', 0, 5, 1),
    put('desk', 0, 9, 1),
    put('vtScope', 0, 9, 1),
    put('shelf', 17, 4, 3),
    put('apFiler', 17, 7, 3),
  ],
);
