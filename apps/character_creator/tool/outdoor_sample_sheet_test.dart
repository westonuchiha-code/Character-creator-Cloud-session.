// Review sheet of the ready-made outdoor area, the meadow hollow
// (room_kit's outdoor_sample.dart): from above, from a game camera
// following someone up the trail, at eye height walking it, and the
// battle camera; clean look (and one PS1).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/outdoor_sample_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show looking, render, sheet, walker;

/// The trail's points (metres), as the sample paints it.
const trail = [
  (2.0, 25.0),
  (0.5, 18.0),
  (-3.0, 11.0),
  (-1.5, 5.0),
  (3.0, 0.0),
  (5.0, -5.0),
  (2.0, -11.0),
  (-4.0, -15.5),
  (-7.5, -18.0),
];

/// Yaw that looks from ([ax], [az]) toward ([bx], [bz]) (yaw 0 looks
/// toward -z).
double yawTo(double ax, double az, double bx, double bz) =>
    math.atan2(-(bx - ax), -(bz - az));

/// A game camera: [back] metres behind the walker at ([x], [z]), [up]
/// over their head, looking along [yaw] a little down at them.
Camera follow(
  RoomDesign d,
  double x,
  double z,
  double yaw, {
  double back = 6,
  double up = 2.6,
}) {
  final c = Camera(yaw: yaw, pitch: -0.28, fov: 55, near: 0.05);
  final bx = x + math.sin(yaw) * back, bz = z + math.cos(yaw) * back;
  c.position = Vector3(
    bx,
    math.max(groundHeight(d, bx, bz), groundHeight(d, x, z)) + 1.2 + up,
    bz,
  );
  return c;
}

void main() {
  testWidgets('meadow hollow sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final d = meadowHollowSample;
      final model = buildRoomModel(d);
      var tris = 0;
      for (final p in model.root.all) {
        tris += p.mesh?.triangleCount ?? 0;
      }
      // ignore: avoid_print
      print(
        '${d.name}: ${d.objects.length}/${d.objectCap} things, $tris tris, '
        'heights ${d.terrain!.span}, grounds ${d.terrain!.grounds}',
      );
      final v = await instantiateRoom(model);
      const clean = RenderOptions.clean;
      final pics = <(String, ui.Image)>[];
      Future<void> add(String label, Camera c, {bool walk = false}) async =>
          pics.add((label, await render(v, d, c, clean, walk: walk)));
      await add(
        'From above, from the way in · $tris triangles, '
        '${d.objects.length} things',
        looking(d, 0, -2, 0.15, -0.62, 62),
      );
      await add(
        'From above, from the ridge',
        looking(d, 0, 2, math.pi + 0.5, -0.55, 58),
      );
      for (final (k, label) in [
        (1, 'Game camera: up the trail from the way in'),
        (3, 'Game camera: past the knoll toward the clearing'),
        (6, 'Game camera: the climb to the outcrop'),
      ]) {
        final (ax, az) = trail[k];
        final (bx, bz) = trail[k + 1];
        await add(label, follow(d, ax, az, yawTo(ax, az, bx, bz)));
      }
      final b = d.battle!;
      final bc = battleCameraOf(d, b);
      await add(
        'Battle camera on the clearing',
        Camera(
          yaw: bc.yawPitch.$1,
          pitch: bc.yawPitch.$2,
          fov: bc.fov,
          near: 0.05,
        )..position = Vector3(bc.position.$1, bc.position.$2, bc.position.$3),
      );
      for (final (k, label) in [
        (0, 'Eye height: walking in'),
        (2, 'Eye height: the trail bends by the knoll'),
        (4, 'Eye height: into the clearing'),
        (7, 'Eye height: up among the rocks'),
      ]) {
        final (ax, az) = trail[k];
        final (bx, bz) = trail[k + 1];
        await add(
          label,
          walker(d, ax, az, yawTo(ax, az, bx, bz), -0.04),
          walk: true,
        );
      }
      await add(
        'Eye height: back down from the ridge (walk fog)',
        walker(d, -6, -16, yawTo(-6, -16, 2, 10), -0.08),
        walk: true,
      );
      pics.add((
        'Game camera, PS1 look',
        await render(
          v,
          d,
          follow(d, 3, 0, yawTo(3, 0, 5, -5)),
          const RenderOptions(),
        ),
      ));
      await sheet('meadow_hollow.png', pics, cols: 3);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
