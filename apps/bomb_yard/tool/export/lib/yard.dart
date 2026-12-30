/// The loading yard round the levels, and the pieces the levels are laid
/// out with: all of them the Room Creator's own objects.
library;

import 'package:room_kit/room_kit.dart';

typedef Put = (String type, int x, int z, int turn, String? way);

RoomDesign _with(
  RoomDesign d,
  List<Put> things, {
  Map<String, Object?>? state,
}) {
  for (final (type, x, z, turn, way) in things) {
    final (next, problem) = placeObject(d, type, x, z, turn, state: state);
    if (next == null) throw StateError('$type at $x, $z: $problem');
    d = next;
    if (way != null) {
      final o = d.objects.last;
      if (!colourwaysOf(roomObjectType(type)!).any((c) => c.id == way)) {
        throw StateError('$type has no colourway $way');
      }
      d = d.copyWith(
        objects: [
          ...d.objects.take(d.objects.length - 1),
          o.copyWith(colourway: () => way),
        ],
      );
    }
  }
  return d;
}

/// 30 x 42 m of concrete, the middle 15 x 13 m left bare for the levels.
/// (Bare to the front: an upright phone sees far down it.)
RoomDesign yard() => _with(
  const RoomDesign(
    name: 'Bomb yard',
    width: 60,
    depth: 84,
    floor: 'phConcrete',
    outdoor: true,
    backdrop: AreaBackdrop.skyline,
  ),
  const [
    // Behind: the dock and containers.
    ('inDock', 19, 16, 0, null),
    ('inContainer', 4, 17, 1, 'teal'),
    ('inContainer', 43, 17, 1, 'lemon'),
    ('inYardLight', 13, 25, 0, null),
    ('inYardLight', 46, 25, 0, null),
    // The sides.
    ('inContainer', 3, 27, 0, 'cobalt'),
    ('inContainer', 3, 43, 0, 'lemon'),
    ('inContainer', 52, 27, 0, 'teal'),
    ('inContainer', 52, 43, 0, 'cobalt'),
    ('spTyres', 9, 28, 1, null),
    ('dgPallet', 10, 36, 0, null),
    ('wcDrum', 10, 40, 0, null),
    ('dgPallet', 48, 30, 0, null),
    ('wcDrum', 48, 36, 0, null),
    ('wcDrum', 48, 39, 0, null),
    ('spTyres', 48, 46, 1, null),
  ],
);

/// One of each piece a level is laid out with, 3 m apart.
const pieces = [
  'dwPushBlock', 'tkCrate', 'vgBarrel', 'dwHatch', 'dwCrystalSwitch', //
  'inBarrier',
];

RoomDesign pieceSheet() => _with(
  const RoomDesign(
    name: 'Pieces',
    width: 60,
    depth: 12,
    floor: 'phConcrete',
    outdoor: true,
  ),
  [for (final (i, p) in pieces.indexed) (p, 4 + i * 6, 4, 0, null)],
);

/// The same, the dungeon workings in their factory finish.
RoomDesign factoryPieces() {
  final d = pieceSheet();
  return d.copyWith(
    objects: [
      for (final o in d.objects)
        o.type.startsWith('dw')
            ? o.copyWith(state: {...o.state, 'look': 1})
            : o,
    ],
  );
}
