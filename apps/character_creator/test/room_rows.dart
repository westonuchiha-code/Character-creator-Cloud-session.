// Walks the Room Creator's rows on ready-made rooms (a file for each few:
// a room takes a while to build).
import 'dart:typed_data';

import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'row_walk.dart';

/// What room [d] is in a game: the whole .glb, its data too (switches,
/// spots and battle places are data, not shapes).
int roomLook(RoomDesign d) {
  final Uint8List b = roomGlbJob((d.toJson()..remove('name'), 0));
  return bytesLook(b);
}

/// A small area with one of each thing the ground carries: a street with
/// a closure, a wall of trees, a fence, a house, a lake, a path and a
/// raised level.
RoomDesign groundArea() {
  final c = RoomController(
    repairRoom(
      const RoomDesign(name: 'Ground', width: 72, depth: 72, outdoor: true),
    ),
  );
  c.set(
    c.design.copyWith(
      streets: const [
        RoomStreet(id: 'street1', points: [(0, 12), (71, 12)]),
      ],
      closures: const [RoomClosure(id: 'closure1', street: 'street1')],
      linings: const [RoomLining(id: 'lining1', street: 'street1')],
      fenceRuns: const [RoomFence(id: 'fence1', building: 'building1')],
      buildings: [BuildingType.house.make('building1', 46, 34)],
      waters: const [
        RoomWater(
          id: 'lake1',
          kind: WaterKind.lake,
          points: [(14, 56)],
          width: 8,
          length: 6,
        ),
      ],
      paths: const [
        RoomPath(id: 'path1', points: [(30, 24), (30, 60)]),
      ],
      landforms: const [
        RoomLandform(id: 'level1', x: 6, z: 28, width: 10, depth: 10),
      ],
    ),
  );
  return c.design;
}

/// A small area with a race track.
RoomDesign trackArea() => repairRoom(
  const RoomDesign(
    name: 'Track',
    width: 80,
    depth: 80,
    outdoor: true,
    tracks: [
      RoomTrack(
        id: 'track1',
        x: 30,
        z: 20,
        closed: false,
        pieces: [
          TrackPiece(length: 20),
          TrackPiece(kind: TrackPieceKind.curve, radius: 12, angle: 90),
        ],
      ),
    ],
  ),
);

bool _all(String category) => true;

/// Every row of every page (or of those [which] says) on the ready-made rooms named [names] (and
/// 'Ground' and 'Track', the areas above).
void walkRooms(
  Set<String> names, {
  bool Function(String category) which = _all,
}) => test('every row changes the room or says why', () {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = RoomController();
  final ctx = RoomCtx(c, onHold: (_) {});
  final rooms = [
    for (final d in [...roomSamples, groundArea(), trackArea()])
      if (names.contains(d.name)) (d.name, d),
  ];
  expect(rooms.length, names.length);
  walkRows<RoomDesign>(
    designs: rooms,
    // (Things picked to put in hand or to show, no part of the room yet.)
    preview: (r, _) =>
        const {'addOpening', 'Add', 'logic:pick', 'level'}.contains(r.id),
    everyChoice: false,
    refused: () {
      final why = c.problem;
      c.problem = null;
      return why != null;
    },
    load: c.load,
    design: () => c.design,
    pages: () => [
      for (final cat in roomCategories)
        if (which(cat.id)) (cat.label, () => cat.rows(ctx)),
    ],
    json: (d) => d.toJson(),
    look: roomLook,
  );
}, timeout: const Timeout(Duration(minutes: 5)));
