// The five cars with who drives them, from the side and the front, on the
// street. OUT=<folder>: drivers.png.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';
import '../test/support/street_player.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  // (BEFORE=true: without them.)
  const without = bool.fromEnvironment('BEFORE');
  const w = 480, h = 360;

  test('drivers', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final s = (await loadStreetFromDisk()).$1;
    StreetPlayer(s).wait(1.5);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (i, v) in s.carViews.indexed) {
      v.driver.visible = !without;
      final car = s.traffic.cars[i];
      final to = Vector3(car.box.x, car.box.y + 0.95, car.box.z);
      for (final (k, (turn, far)) in [(0.5, 3.6), (-1.35, 3.1)].indexed) {
        final a = car.facing + turn;
        final at = to + Vector3(math.sin(a) * far, 0.35, math.cos(a) * far);
        final d = to - at;
        late ui.Image img;
        for (var n = 0; n < 2; n++) {
          img = await renderer.renderImage(
            s.scene,
            Camera(
              position: at,
              yaw: math.atan2(-d.x, -d.z),
              pitch: -0.1,
              fov: 48,
            ),
            s.options,
            width: w,
            height: h,
          );
        }
        c.drawImage(img, ui.Offset(i * w * 1.0, k * h * 1.0), ui.Paint());
      }
    }
    final img = await rec.endRecording().toImage(5 * w, 2 * h);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/drivers.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 2)));
}
