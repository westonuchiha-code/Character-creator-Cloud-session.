// The street played, as pictures for a video: SCENE=start|dogs|car|cat|...
// (test/support/street_player.dart) or whole. OUT=<folder>, FPS (20).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/panel.dart';
import 'package:wizard_school/src/sim/hero.dart';

import '../test/support/files.dart';
import '../test/support/street_player.dart';

const w = 640, h = 480;

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/video');
  const scenes = String.fromEnvironment('SCENE', defaultValue: 'start');
  const fps = int.fromEnvironment('FPS', defaultValue: 20);

  test('video', () async {
    await GpuRenderer.prepare();
    for (final scene in scenes.split(',')) {
      // First played without drawing, every step's buttons kept.
      final asked = <Asked>[];
      final p = StreetPlayer((await loadStreetFromDisk()).$1)
        ..heard = asked.add;
      var from = 0;
      if (scene == 'whole') {
        p.wait(1);
        p.straightOn();
        p.wait(4);
      } else {
        final s = streetScenes[scene]!;
        s.before(p);
        from = asked.length;
        s.then(p);
      }

      final renderer = GpuRenderer();
      final (s, hud) = await loadStreetFromDisk();
      final to = File('$out/$scene.rgba')..parent.createSync(recursive: true);
      final sink = to.openSync(mode: FileMode.write);
      var now = 0;
      s.play = (n) {
        // ignore: avoid_print
        if (now >= from) print('${((now - from) / 120).toStringAsFixed(2)} $n');
      };
      Panel? panel;
      const every = 120 ~/ fps;
      for (final (i, a) in asked.indexed) {
        now = i;
        s.advance(Hero.step, a);
        hud.advance(Hero.step);
        if (s.over) panel ??= Panel.graded();
        panel?.advance(Hero.step, const Asked(), (_) {});
        if (i < from || (i - from) % every != 0) continue;
        final img = await renderer.renderImage(
          s.scene,
          s.camera.camera,
          s.options,
          width: w,
          height: h,
        );
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
        hud.paint(c, ui.Size(w.toDouble(), h.toDouble()), s, 1, panel);
        final done = await rec.endRecording().toImage(w, h);
        final data = await done.toByteData();
        sink.writeFromSync(data!.buffer.asUint8List());
        img.dispose();
        done.dispose();
      }
      sink.closeSync();
      // ignore: avoid_print
      print('$scene: ${(asked.length - from) / 120} s, health ${s.run.health}');
    }
  }, timeout: const Timeout(Duration(minutes: 12)));
}
