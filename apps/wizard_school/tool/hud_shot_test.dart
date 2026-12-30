// The clock, the coins and the health over the street, on a phone, on a
// Retroid and on a narrow window. OUT=<folder>: hud.png.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/gpu.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';
import '../test/support/street_player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');

  test('hud', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final (s, hud) = await loadStreetFromDisk();
    StreetPlayer(s)
      ..wait(1)
      ..to(27, 58.6)
      ..to(34, 57.6);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    var x = 0.0;
    for (final (i, (w, h)) in [(1280, 720), (827, 720), (480, 720)].indexed) {
      if (i == 1) s.run.knocked(70);
      final img = await renderer.renderImage(
        s.scene,
        s.camera.camera,
        s.options,
        width: w,
        height: h,
      );
      c
        ..save()
        ..translate(x, 0)
        ..drawImage(img, Offset.zero, Paint());
      hud.paint(c, Size(w * 1.0, h * 1.0), s, 1);
      c.restore();
      x += w + 16;
    }
    final img = await rec.endRecording().toImage(x.toInt() - 16, 720);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/hud.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
