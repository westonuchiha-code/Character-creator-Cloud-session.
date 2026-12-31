// A small house room can have a door and two windows on each wall, and all
// of them are kept and exported.
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('a door and two windows on every wall of a small room', () {
    final asked = RoomDesign(
      name: 'House',
      width: 14,
      depth: 13,
      openings: [
        const RoomOpening(
          id: 'door',
          kind: OpeningKind.door,
          wall: RoomWall.front,
          at: 6,
        ),
        for (final w in RoomWall.values)
          for (final at in [1, 9])
            RoomOpening(
              id: 'window_${w.name}_$at',
              kind: OpeningKind.window,
              wall: w,
              at: at,
              width: 3,
            ),
      ],
    );
    final d = repairRoom(asked);
    expect(d.openings, hasLength(9));
    final names = [
      for (final n
          in glbJson(exportRoomGlb(d, look: FacetLook.clean))['nodes']! as List)
        (n as Map)['name'],
    ].join(' ');
    for (final o in asked.openings) {
      expect(names, contains(o.id));
    }
  });
}
