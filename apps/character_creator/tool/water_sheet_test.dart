// Review sheet: water (room_kit water.dart): a lake in the meadow
// hollow's dip with a pebble shore, and a river winding down a valley
// with a sand shore, from above and at eye height.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/water_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show sheet;

Future<ui.Image> _shot(RoomDesign d, Camera cam, RenderOptions o) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final scene = roomScene()
    ..fogNear = 4000
    ..fogFar = 5000;
  if (d.outdoor) roomSkyOn(scene, d);
  scene.root.add(v.root);
  v.light(scene);
  return GpuRenderer().renderImage(scene, cam, o, width: 640, height: 400);
}

Camera _look(Vector3 from, Vector3 at, {double fov = 55}) {
  final f = at - from;
  final flat = math.sqrt(f.x * f.x + f.z * f.z);
  return Camera(
    yaw: math.atan2(-f.x, -f.z),
    pitch: math.atan2(f.y, flat),
    fov: fov,
    near: 0.05,
  )..position = from;
}

/// The meadow hollow with a lake in its dip.
RoomDesign lakeArea() => repairRoom(
  meadowHollowSample.copyWith(
    waters: const [
      RoomWater(id: 'pond', points: [(72, 64)], width: 10, length: 7.5),
    ],
  ),
);

/// A valley falling to the front, a river winding down it.
RoomDesign riverArea() {
  const base = RoomDesign(
    name: 'River valley',
    width: 80,
    depth: 80,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF9CC8E8,
  );
  final (nx, nz) = RoomTerrain.pointsFor(base.width, base.depth);
  final h = Float32List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      // (Sides rising from a winding floor, the whole falling to the
      // front, with small rolls.)
      final mid = 20 + math.sin(j * 0.18) * 5;
      final side = ((i - mid).abs() / 6).clamp(0.0, 3.0);
      h[j * nx + i] =
          side * side * 0.6 -
          j * 0.08 +
          math.sin(i * 0.7 + j * 0.3) * 0.15 +
          math.cos(j * 0.5 - i * 0.2) * 0.12;
    }
  }
  final pts = [
    for (var k = 0; k <= 8; k++)
      () {
        final j = k * 10.0;
        return (
          ((20 + math.sin(j * 0.18) * 5) * 2).round().clamp(0, 79),
          (j * 2).round().clamp(0, 79),
        );
      }(),
  ];
  return repairRoom(
    base.copyWith(
      terrain: () => RoomTerrain(nx: nx, nz: nz, heights: h),
      waters: [
        RoomWater(
          id: 'river',
          kind: WaterKind.river,
          points: pts,
          width: 3.5,
          depth: 0.9,
          shore: 'phSand',
          beach: 1.5,
        ),
      ],
    ),
  );
}

void main() {
  testWidgets('water sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      const clean = RenderOptions.clean;
      const ps1 = RenderOptions();
      final lake = lakeArea(), river = riverArea();
      final (lx, lz) = (11.0, 7.0);
      final ly = waterShapesOf(lake).single.levels.single;
      final pics = <(String, ui.Image)>[
        (
          'Meadow: a lake in the dip, pebble shore (from above)',
          await _shot(
            lake,
            _look(Vector3(lx - 4, ly + 16, lz + 18), Vector3(lx, ly, lz)),
            clean,
          ),
        ),
        (
          'Meadow lake at eye height',
          await _shot(
            lake,
            _look(
              Vector3(lx - 9, groundHeight(lake, lx - 9, lz + 6) + 1.6, lz + 6),
              Vector3(lx, ly, lz),
            ),
            clean,
          ),
        ),
        (
          'River valley from above: sand shore, falling to the front',
          await _shot(
            river,
            _look(Vector3(-4, 18, 26), Vector3(-6, 0, 0), fov: 60),
            clean,
          ),
        ),
        (
          'River from its bank, looking upstream (PS1 look)',
          await _shot(
            river,
            _look(
              Vector3(4.5, groundHeight(river, 4.5, 14) + 1.6, 14),
              Vector3(1.3, groundHeight(river, 1.3, -4), -4),
            ),
            ps1,
          ),
        ),
      ];
      await sheet('water.png', pics, cols: 2);
    });
  });
}
