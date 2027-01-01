// What fades before the camera: the street played whole, and each time
// something is at its faintest a picture as it was before and as it is.
// OUT=<folder>: view.png, the before above the after.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/scene/see_past.dart';

import '../test/support/files.dart';
import '../test/support/street_player.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  const many = int.fromEnvironment('MANY', defaultValue: 16);
  const w = 480, h = 360, across = 8;

  test('view', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final asked = [];
    StreetPlayer((await loadStreetFromDisk()).$1)
      ..heard = asked.add
      ..straightOn();
    final s = (await loadStreetFromDisk()).$1;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    var n = 0, steps = 0;
    final shown = <Fading>{};
    for (final a in asked) {
      s.advance(1 / 120, a);
      final now = [
        for (final f in s.seePast!.all)
          if (f.solid < 1) f,
      ];
      if (now.isNotEmpty) steps++;
      final fresh = now.where((f) => f.solid <= SeePast.least + 0.01);
      if (n >= many || fresh.every(shown.contains)) continue;
      shown.addAll(fresh);
      final at = ui.Offset(n % across * w * 1.0, n ~/ across * 2 * h * 1.0);
      Future<ui.Image> shot() => renderer.renderImage(
        s.scene,
        s.camera.camera,
        s.options,
        width: w,
        height: h,
      );
      c.drawImage(await shot(), at + ui.Offset(0, h * 1.0), ui.Paint());
      s.seePast!.whole(true);
      c.drawImage(await shot(), at, ui.Paint());
      s.seePast!.whole(false);
      n++;
      // ignore: avoid_print
      print('step $steps: ${now.map((f) => f.node.name)}');
    }
    // ignore: avoid_print
    print('faded in $steps of ${asked.length} steps');
    final img = await rec.endRecording().toImage(
      across * w,
      (n / across).ceil() * 2 * h,
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/view.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 2)));
}
