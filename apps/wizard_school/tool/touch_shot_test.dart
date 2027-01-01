// The street with the touch controls on a phone and on the handheld.
// OUT=<folder>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/touch.dart';

import '../test/support/files.dart';
import '../test/support/street_player.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  test('touch', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final (s, hud) = await loadStreetFromDisk();
    StreetPlayer(s)
      ..to(27, 58.6)
      ..to(36, 53);
    final touch = await TouchControls.load(
      (f) => File('assets/exports/$f').readAsBytes(),
    );
    for (final (name, wide, high, ratio) in [
      ('street_phone', 2400, 1080, 2.625),
      ('street_handheld', 1240, 1080, 2.75),
    ]) {
      ui.Image? img;
      for (var i = 0; i < 2; i++) {
        img = await renderer.renderImage(
          s.scene,
          s.camera.camera,
          s.options,
          width: wide,
          height: high,
        );
      }
      final size = ui.Size(wide / ratio, high / ratio);
      touch
        ..casts = s.casts
        ..canTalk = s.canTalk
        ..lay(size, ratio);
      final stick = touch.centreOf(TouchControl.stick);
      touch
        ..down(1, stick)
        ..move(1, stick - const ui.Offset(0, 60));
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..drawImage(img!, ui.Offset.zero, ui.Paint());
      c.scale(ratio);
      hud.paint(c, size, s, ratio);
      touch.paint(c);
      touch.up(1);
      final done = await rec.endRecording().toImage(wide, high);
      final png = await done.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
