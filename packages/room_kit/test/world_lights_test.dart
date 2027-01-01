/// The lights a world's files are lit by, told from the design alone, are
/// those of the area built whole.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';

void main() {
  test(
    "a world's lights are the built area's: lamps, viaducts, brightness",
    () {
      final d = worldArea(300, 300, block: 128).copyWith(
        streets: [
          RoomStreet(
            id: 'high',
            points: const [(20, 150)],
            heading: 90,
            walk: 0,
            edges: true,
            viaduct: const ViaductLook(),
            pieces: const [
              RoadPiece(length: 14, rise: 5.6),
              RoadPiece(length: 50, bridge: true),
              RoadPiece(length: 14, rise: -5.6),
            ],
          ).withLanes(forward: 1, backward: 1, lane: 3.5),
        ],
        lamps: const RoomLamps(brightness: 1.5, reach: 1.2),
      );
      List<Object?> told(List<RoomLight> lights) => [
        for (final l in lights)
          [
            l.objectId,
            for (final v in l.position.storage) v.toStringAsFixed(3),
            l.tag.power,
            l.tag.range,
            l.tag.colour,
            l.on,
          ],
      ];
      final built = buildRoomModel(d).lights;
      expect(built.where((l) => l.objectId.startsWith('viaduct_')), isNotEmpty);
      expect(
        built.where((l) => !l.objectId.startsWith('viaduct_')),
        isNotEmpty,
      );
      expect(told(worldLights(d)), told(built));
    },
  );
}
