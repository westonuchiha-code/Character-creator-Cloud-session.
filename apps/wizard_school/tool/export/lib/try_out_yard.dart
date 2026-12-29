/// The try-out yard: a plain practice ground for running, jumping and
/// the camera. NOT the game's yard (that waits for the Room Creator's
/// open yards with high walls, pits and deep water). Every shape in it is
/// here to test one thing.
library;

import 'package:room_kit/room_kit.dart';

RoomDesign tryOutYard() {
  // 36 x 40 m; cells of half a metre from the back left corner.
  const w = 72, d = 80;
  final design = const RoomDesign(
    name: 'Try-out yard',
    width: w,
    depth: d,
    floor: 'grass',
    outdoor: true,
  );
  RoomLandform block(
    String id,
    int x,
    int z,
    int wide,
    int deep,
    double high, {
    String top = 'phPavement',
  }) => RoomLandform(
    id: id,
    kind: LandformKind.level,
    x: x,
    z: z,
    width: wide,
    depth: deep,
    height: high,
    top: top,
  );
  final flat = RoomTerrain.flat(design);
  // A pit in the back left: 3.5 m down, to fall into.
  for (var j = 0; j < flat.nz; j++) {
    for (var i = 0; i < flat.nx; i++) {
      if (i >= 6 && i <= 13 && j >= 8 && j <= 15) {
        flat.heights[j * flat.nx + i] = -3.5;
      }
    }
  }
  return design.copyWith(
    terrain: () => flat,
    marks: const [RoomMark(MarkKind.start, 0, 15, facing: 180)],
    // Crates to cast at.
    objects: [
      for (final (i, (x, z)) in const [
        (27, 64), (24, 61), (44, 53), (62, 36), (25, 34), //
      ].indexed)
        PlacedObject(id: 'crate${i + 1}', type: 'tkCrate', x: x, z: z),
    ],
    landforms: [
      // The walls round it.
      block('wallBack', 0, 0, w, 3, 6),
      block('wallFront', 0, d - 3, w, 3, 6),
      block('wallLeft', 0, 3, 3, d - 6, 6),
      block('wallRight', w - 3, 3, 3, d - 6, 6),
      // Steps up: each one a little further and higher than the last.
      block('step1', 32, 52, 6, 6, 0.8),
      block('step2', 32, 42, 6, 5, 1.6),
      block('step3', 32, 30, 6, 5, 2.4),
      block('step4', 30, 18, 10, 5, 3.2),
      // A low kerb to walk up, a ramp and the terrace it leads to.
      block('kerb', 10, 56, 8, 8, 0.3),
      const RoomLandform(
        id: 'ramp',
        kind: LandformKind.ramp,
        x: 52,
        z: 48,
        width: 8,
        depth: 14,
        low: 0,
        height: 2.4,
        rise: RampRise.back,
        top: 'phPavement',
      ),
      block('terrace', 52, 34, 14, 14, 2.4),
      // A narrow wall top, and two blocks close together (a tight place
      // for the camera).
      block('beam', 46, 12, 2, 22, 2.4),
      block('tightA', 8, 34, 8, 6, 3),
      block('tightB', 8, 43, 8, 6, 3),
    ],
  );
}
