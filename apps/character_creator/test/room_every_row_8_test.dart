import 'package:room_kit/room_kit.dart';

import 'room_rows.dart';

// The tall windows' rows, and the light a window throws in: every shape
// in a high wall, an older window lit.
void main() => walkRooms(
  const {},
  which: (c) => c == 'openings',
  more: () => [
    for (final s in openingStyles)
      if (s.tall != null)
        repairRoom(
          RoomDesign(
            name: s.label,
            width: 20,
            depth: 14,
            height: 7,
            openings: [
              RoomOpening.of(
                'w',
                s,
                RoomWall.back,
                4,
              ).copyWith(light: () => windowLightColours.first.$2),
              RoomOpening.of('r', openingStyle('round'), RoomWall.left, 4),
            ],
          ),
        ),
  ],
);
