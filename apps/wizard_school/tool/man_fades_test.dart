// The man with the monitors between the camera and her, solid and faded.
// OUT=<folder>: man.png.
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
  const w = 480, h = 360;
  test('man', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final s = (await loadStreetFromDisk()).$1;
    StreetPlayer(s).wait(1);
    final m = s.man;
    s.hero.placeAt(m.x + 0.1, m.z - 1.6, from: 1.5, face: math.pi);
    StreetPlayer(s).wait(0.05);
    final c = Camera(
      position: Vector3(m.x + 0.3, m.y + 2.0, m.z + 2.0),
      yaw: 0.05,
      pitch: -0.2,
      fov: 60,
    );
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (var i = 0; i < 2; i++) {
      if (i == 0) s.seePast!.whole(true);
      if (i == 1) s.seePast!.whole(false);
      if (i == 1) s.seePast!.look(c, s.hero.x, s.hero.y, s.hero.z, 1);
      final img = await renderer.renderImage(
        s.scene,
        c,
        s.options,
        width: w,
        height: h,
      );
      canvas.drawImage(img, ui.Offset(i * w * 1.0, 0), ui.Paint());
    }
    final img = await rec.endRecording().toImage(2 * w, h);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/man.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
