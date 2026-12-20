// Review sheet: the lakeside edge of town (room_kit
// town_edge_sample.dart): from above, along the street, from the lake,
// from the hills, in the clean and the PS1 looks.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/town_edge_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:math' as math;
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

Vector3 _on(RoomDesign d, double x, double z, double up) =>
    Vector3(x, groundHeight(d, x, z) + up, z);

void main() {
  testWidgets('town edge sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      const clean = RenderOptions.clean;
      const ps1 = RenderOptions();
      final d = townEdgeSample;
      final pics = <(String, ui.Image)>[
        (
          'From above: hills, the street and its buildings, the lake',
          await _shot(
            d,
            _look(Vector3(0, 30, 36), Vector3(0, 0, 0), fov: 60),
            clean,
          ),
        ),
        (
          'Along the street (pavement, eye height)',
          await _shot(
            d,
            _look(_on(d, 20, 12, 1.6), _on(d, -10, 6, 1.5)),
            clean,
          ),
        ),
        (
          'From the lake shore back to the town',
          await _shot(
            d,
            _look(_on(d, -6, 23, 1.6), _on(d, -10, 0, 2.5)),
            clean,
          ),
        ),
        (
          'From the hills over the roofs to the lake (PS1 look)',
          await _shot(d, _look(_on(d, 4, -21, 9), _on(d, -8, 16, 0)), ps1),
        ),
      ];
      await sheet('town_edge.png', pics, cols: 2);
    });
  });
}
