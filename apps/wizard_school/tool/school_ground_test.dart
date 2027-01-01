// The school's ground from above, and as she comes in at the gate.
// OUT=<folder>: school_ground.png.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/street_story.dart' show planX, planZ;

import '../test/support/files.dart';
import '../test/support/street_player.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  const w = 960, h = 640;
  test('school ground', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final s = (await loadStreetFromDisk()).$1;
    StreetPlayer(s).wait(0.1);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (i, camera) in [
      Camera(
        position: Vector3(0 - planX, 42, -8 - planZ),
        pitch: -1.1,
        fov: 60,
      ),
      Camera(
        position: Vector3(25 - planX, 2.6, -31 - planZ),
        yaw: 1.5708,
        pitch: -0.08,
        fov: 60,
      ),
    ].indexed) {
      s.place.follow(camera);
      final img = await renderer.renderImage(
        s.scene,
        camera,
        s.options,
        width: w,
        height: h,
      );
      c.drawImage(img, ui.Offset(i * w * 1.0, 0), ui.Paint());
    }
    final img = await rec.endRecording().toImage(2 * w, h);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/school_ground.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
