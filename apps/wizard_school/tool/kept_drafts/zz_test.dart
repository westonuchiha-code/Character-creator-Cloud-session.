import 'dart:io';
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/support/files.dart';
import '../test/support/street_player.dart';
void main() => test('z', () async {
  await GpuRenderer.prepare();
  final r = GpuRenderer();
  final s = (await loadStreetFromDisk()).$1;
  StreetPlayer(s).wait(0.1);
  final rec = ui.PictureRecorder(); final c = ui.Canvas(rec);
  for (final (i, cam) in [
    Camera(position: Vector3(62 - 36, 46, 8 - 13), pitch: -1.35, fov: 62),
    Camera(position: Vector3(89.5 - 36, 3, 9 - 13), yaw: 0.0, pitch: -0.2, fov: 60),
    Camera(position: Vector3(38 - 36, 3, -4 - 13), yaw: 0.2, pitch: -0.2, fov: 60),
    Camera(position: Vector3(25 - 36, 2.6, -31 - 13), yaw: 1.5708, pitch: -0.08, fov: 60),
    Camera(position: Vector3(36 - 36, 3, 57 - 13), yaw: 3.0, pitch: -0.1, fov: 60),
    Camera(position: Vector3(62 - 36, 3, -30 - 13), yaw: 1.3, pitch: -0.1, fov: 60),
  ].indexed) {
    s.place.follow(cam);
    c.drawImage(await r.renderImage(s.scene, cam, s.options, width: 640, height: 480), ui.Offset(i % 3 * 640.0, i ~/ 3 * 480.0), ui.Paint());
  }
  final img = await rec.endRecording().toImage(1920, 960);
  File('${Platform.environment['OUT']}/yards.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
});
