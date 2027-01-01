// Walks the Room Creator's rows on ready-made rooms (a file for each few:
// a room takes a while to build).
import 'dart:math' as math;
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

/// A small area with two arenas: one of each kind of thing they have, the
/// second drawn by its corners.
RoomDesign arenaArea() {
  const d = RoomDesign(name: 'Arena', width: 160, depth: 80, outdoor: true);
  return repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      arenas: const [
        RoomArena(
          id: 'arena1',
          x: 40,
          z: 40,
          width: 22,
          length: 20,
          bank: 1,
          bankWidth: 3,
          crest: 2,
          gateTurn: 60,
          middle: ArenaMiddle.mound,
          middleSize: 7,
          middleHeight: 1,
          starts: 4,
        ),
        RoomArena(
          id: 'arena2',
          x: 118,
          z: 40,
          outline: ArenaOutline.drawn,
          points: [(95, 25), (140, 22), (142, 55), (98, 58)],
          bank: 1,
          bankWidth: 3,
          crest: 2,
          gates: 1,
          starts: 4,
        ),
      ],
    ),
  );
}

/// The same with a short track in the sky, one piece on the ground.
RoomDesign skyTrackArea() => repairRoom(
  const RoomDesign(
    name: 'Sky',
    width: 80,
    depth: 80,
    outdoor: true,
    tracks: [
      RoomTrack(
        id: 'track1',
        x: 30,
        z: 20,
        closed: false,
        floats: true,
        sky: TrackSky(height: 6),
        pieces: [TrackPiece(length: 20), TrackPiece(length: 12, floats: false)],
      ),
    ],
  ),
);

/// A bare area with a street, for the Surroundings page: no wall, no
/// poles, no backdrop yet.
RoomDesign roadArea() => repairRoom(
  const RoomDesign(
    name: 'Road',
    width: 48,
    depth: 48,
    outdoor: true,
    streets: [
      RoomStreet(id: 'street1', points: [(0, 24), (47, 24)]),
    ],
  ),
);

/// The same with two streets, a wall along each and a line of poles.
RoomDesign closedInArea() {
  var d = repairRoom(
    roadArea().copyWith(
      name: 'Closed in',
      streets: const [
        RoomStreet(id: 'street1', points: [(0, 12), (47, 12)]),
        RoomStreet(id: 'street2', points: [(0, 34), (47, 34)]),
      ],
      linings: const [
        RoomLining(id: 'lining1', street: 'street1'),
        RoomLining(id: 'lining2', street: 'street2', kind: LiningKind.rock),
      ],
    ),
  );
  final pole = roomObjects.firstWhere((t) => t.label == 'Utility pole').id;
  for (final x in const [6, 24, 40]) {
    d = placeObject(d, pole, x, 24, 0).$1 ?? d;
  }
  return d;
}

/// A yard with one [type] of thing in it.
RoomDesign yardWith(String type) => placeObject(
  RoomDesign(name: type, width: 32, depth: 32, outdoor: true),
  type,
  10,
  10,
  0,
).$1!;

bool _all(String category) => true;

/// Every row of every page (or of those [which] says) on the ready-made
/// rooms named [names] (and 'Ground', 'Track' and 'Sky', the areas above) and
/// [more], the cursor on each one's first thing.
void walkRooms(
  Set<String> names, {
  bool Function(String category) which = _all,
  List<RoomDesign> Function()? more,
}) => test('every row changes the room or says why', () {
  TestWidgetsFlutterBinding.ensureInitialized();
  final c = RoomController();
  final ctx = RoomCtx(c, onHold: (_) {});
  final rooms = [
    for (final d in [
      ...roomSamples,
      groundArea(),
      trackArea(),
      skyTrackArea(),
      arenaArea(),
    ])
      if (names.contains(d.name)) (d.name, d),
    for (final d in more?.call() ?? const <RoomDesign>[]) (d.name, d),
  ];
  expect(rooms.length, greaterThanOrEqualTo(math.max(1, names.length)));
  walkRows<RoomDesign>(
    designs: rooms,
    // (Things picked to put in hand or to show, no part of the room yet.)
    preview: (r, _) => const {
      'addOpening',
      'addPlatform',
      'Add',
      'objectStyle',
      'logic:pick',
      'level',
      'lining',
      // (The terrain's brush.)
      'terrainTool',
      'brushSize',
      'brushStrength',
      'paintGround',
    }.contains(r.id),
    everyChoice: false,
    refused: () {
      final why = c.problem;
      c.problem = null;
      return why != null;
    },
    load: (d) {
      c.load(d);
      if (more == null) return;
      if (d.objects.firstOrNull case final o?) {
        c
          ..cursorX = o.x
          ..cursorZ = o.z;
      }
    },
    design: () => c.design,
    pages: () => [
      for (final cat in roomCategories)
        if (which(cat.id)) (cat.label, () => cat.rows(ctx)),
    ],
    json: (d) => d.toJson(),
    look: roomLook,
  );
}, timeout: const Timeout(Duration(minutes: 5)));
