// The areas the open sea is checked and drawn on (sea_test.dart,
// tool/sea_sheet_test.dart).
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart';

import 'walk_height_test.dart' show slope;

/// A small beach: 35 m across, the sea in front.
RoomDesign smallBeach() {
  const base = RoomDesign(
    name: 'Small beach',
    width: 70,
    depth: 70,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.hills,
  );
  return repairRoom(
    base.copyWith(
      terrain: () => slope(base, (i, j) => math.max(0, 14 - j) * 0.09),
      waters: const [
        RoomWater(
          id: 'sea',
          kind: WaterKind.sea,
          points: [],
          sides: {RoomWall.front: 12},
          shore: 'phSandWhite',
          beach: 5,
          wet: 1.5,
          foam: true,
          flat: true,
          depth: 2,
          colour: 0xFF2EA6B4,
          far: {SeaShape.islets, SeaShape.headland, SeaShape.ships},
        ),
      ],
    ),
  );
}

/// The largest area drawn whole (100 m): a coast sculpted in the land, the sea at
/// level 0 over a bed at -3 along its front and round a cape on its right.
RoomDesign largeCoast() => repairRoom(coast(RoomDesign.areaSize));

/// That coast [n] cells across, however large (as it is, not repaired).
RoomDesign coast(int n) {
  final base = RoomDesign(
    name: 'Long coast',
    width: n,
    depth: n,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.woodedHills,
  );
  final m = n * RoomDesign.cell;
  return base.copyWith(
    terrain: () => slope(base, (i, j) {
      // (How far inland of the shore line, and of the cape's end.)
      final x = i.toDouble(), z = j.toDouble();
      final inland = math.min(
        m * 0.72 + 4 * math.sin(x / 13) - z,
        m * 0.86 + 3 * math.sin(z / 11) - x,
      );
      return (inland * 0.22).clamp(-3.0, 1.2) +
          math.max(0.0, inland - 22) * 0.07;
    }),
    waters: const [
      RoomWater(
        id: 'sea',
        kind: WaterKind.sea,
        points: [],
        sides: {RoomWall.front: 0, RoomWall.right: 0},
        level: 0,
        shore: 'phSand',
        beach: 4,
        wet: 1,
        foam: true,
        colour: 0xFF3A68A8,
        far: {SeaShape.islets, SeaShape.headland, SeaShape.ships},
      ),
    ],
  );
}

/// The small beach with a cliff on the sea's side and the sea on two
/// sides across from each other; [all]: an island, the sea all round.
RoomDesign cliffs({bool all = false}) {
  const base = RoomDesign(
    name: 'Cliffs',
    width: 80,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.skyline,
  );
  return repairRoom(
    base.copyWith(
      terrain: () => slope(base, (i, j) => 1 + 2.5 * math.sin(i / 9)),
      waters: [
        RoomWater(
          id: 'sea',
          kind: WaterKind.sea,
          points: const [],
          sides: {
            RoomWall.front: 0,
            RoomWall.back: 8,
            if (all) ...{RoomWall.left: 0, RoomWall.right: 0},
          },
          level: 0,
          foam: true,
          far: const {SeaShape.headland},
        ),
      ],
    ),
  );
}

/// A lake and a river of the area's own reaching the edge, the sea on
/// from them.
RoomDesign lakeToSea() {
  const base = RoomDesign(
    name: 'Lake to sea',
    width: 80,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
    backdrop: AreaBackdrop.harbour,
  );
  return repairRoom(
    base.copyWith(
      terrain: () => RoomTerrain.flat(base),
      waters: const [
        RoomWater(
          id: 'lake',
          points: [(40, 78)],
          width: 50,
          length: 24,
          depth: 3,
        ),
        RoomWater(
          id: 'sea',
          kind: WaterKind.sea,
          points: [],
          sides: {RoomWall.front: 0},
        ),
      ],
    ),
  );
}

final seaAreas = <String, RoomDesign Function()>{
  'small': smallBeach,
  'large': largeCoast,
  'cliffs': cliffs,
  'island': () => cliffs(all: true),
  'lake': lakeToSea,
};

/// A world 500 m across (drawn when asked for: slow to build).
RoomDesign seaWorld() => coast(1000);

/// Where each is looked at from: the eye, the way it looks (degrees; 180
/// to the front) and how far up.
final seaViews = <String, List<(Vector3, double, double)>>{
  'small': [
    (Vector3(-3, 1.8, 0), 180, -3),
    (Vector3(8, 3, 4), 110, -4),
    (Vector3(-12, 3, 4), 245, -4),
    (Vector3(0, 26, -34), 180, -22),
  ],
  'large': [
    (Vector3(-10, 3, 14), 180, -3),
    (Vector3(20, 6, 0), 240, -5),
    (Vector3(-20, 55, -60), 205, -22),
  ],
  'world': [
    (Vector3(-60, 6, 85), 180, -3),
    (Vector3(150, 12, 60), 240, -5),
    (Vector3(-60, 160, -300), 205, -22),
  ],
  'cliffs': [
    (Vector3(0, 5, 10), 180, -6),
    (Vector3(-10, 5, 40), 60, -14),
    (Vector3(60, 40, 90), 40, -22),
  ],
  'island': [
    (Vector3(0, 5, 10), 220, -6),
    (Vector3(10, 5, -8), 330, -6),
    (Vector3(60, 40, 90), 40, -22),
  ],
  'lake': [
    (Vector3(0, 2, 4), 180, -4),
    (Vector3(-14, 2.5, 16), 90, -4),
    (Vector3(0, 40, -40), 180, -26),
  ],
};
