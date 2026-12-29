import 'package:room_kit/room_kit.dart';

import 'room_rows.dart';

// The tall windows' rows, and the light a window throws in: every shape
// in a high wall, an older window lit; a gallery's columns, arches and
// rail; a room's wall details.
void main() => walkRooms(
  const {},
  which: (c) => c == 'openings' || c == 'room',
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
    repairRoom(
      const RoomDesign(
        name: 'Wall details',
        lamps: RoomLamps(daylight: 0.5, brightness: 1.5, reach: 0.6),
        trim: WallTrim(
          wall: RoomWall.back,
          wallFinish: 'brick',
          band: 'oak',
          skirting: 'board',
          cornice: 'cove',
        ),
      ),
    ),
    repairRoom(
      RoomDesign(
        name: 'Gallery',
        width: 20,
        depth: 16,
        height: 6,
        decks: const [
          RoomDeck(
            id: 'k',
            x: 0,
            z: 0,
            width: 20,
            depth: 5,
            height: 2.8,
            columns: 'pier',
            arches: 'round',
            rail: 'banister',
          ),
        ],
        openings: [
          for (final (i, s) in const ['plank', 'tallPointed'].indexed)
            RoomOpening.of(
              'o$i',
              openingStyle(s),
              RoomWall.back,
              3 + i * 7,
            ).copyWith(level: 1),
        ],
      ),
    ),
  ],
);
