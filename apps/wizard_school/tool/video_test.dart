// A whole run, gate to grade, as pictures for a video. OUT=<folder>,
// SHORT=true takes the short way, FPS (default 20).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/input.dart';
import 'package:wizard_school/src/game/panel.dart';
import 'package:wizard_school/src/sim/hero.dart';

import '../test/support/files.dart';
import '../test/support/walker.dart';

const w = 640, h = 480;

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/video');
  const short = bool.fromEnvironment('SHORT');
  const fps = int.fromEnvironment('FPS', defaultValue: 20);

  test('video', () async {
    // First played without drawing, every step's buttons kept.
    final asked = <Asked>[];
    final first = Player((await loadFromDisk()).$1)..heard = asked.add;
    first.wait(1);
    if (!short) {
      // A crate on the way.
      final c = first.data.breakables.reduce((a, b) => a.x > b.x ? a : b);
      expect(first.to(c.x - 0.4, c.z + 4.2), true);
      expect(first.to(c.x, c.z + 3), true);
      first
        ..wait(0.5, const Asked(cast: true))
        ..wait(0.8);
      expect(first.to(c.x, c.z), true);
    }
    expect(first.overWater(), true);
    expect(short ? first.shortWay() : first.longWay(), true);
    expect(first.toDoor(), true);
    first.wait(4);

    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final (s, hud) = await loadFromDisk();
    final to = File('$out/run.rgba')..parent.createSync(recursive: true);
    final sink = to.openSync(mode: FileMode.write);
    Panel? panel;
    const every = 120 ~/ fps;
    for (final (i, a) in asked.indexed) {
      s.advance(Hero.step, a);
      hud.advance(Hero.step);
      if (s.run.over) panel ??= Panel.graded();
      panel?.advance(Hero.step, const Asked(), (_) {});
      if (i % every != 0) continue;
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
    print('${s.run.grade.name}, ${s.run.points}, ${asked.length / 120} s');
  }, timeout: const Timeout(Duration(minutes: 9)));
}
