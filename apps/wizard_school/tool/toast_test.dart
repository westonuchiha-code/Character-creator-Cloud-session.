// Her toast from the front: in her mouth, falling, and on the ground.
// OUT=<folder>: toast.png, and toast.rgba for a video (FILM=true).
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
  const film = bool.fromEnvironment('FILM');
  const w = 640, h = 480;

  test('toast', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final (s, hud) = await loadStreetFromDisk();
    final p = StreetPlayer(s);
    Future<ui.Image> shot(Vector3 at, Vector3 to, {double fov = 40}) async {
      final d = to - at;
      s.girl.root.visible = true;
      final img = await renderer.renderImage(
        s.scene,
        Camera(
          position: at,
          yaw: math.atan2(-d.x, -d.z),
          pitch: math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z)),
          fov: fov,
        ),
        s.options,
        width: w,
        height: h,
      );
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
      hud.paint(c, ui.Size(w.toDouble(), h.toDouble()), s, 1, null);
      final done = await rec.endRecording().toImage(w, h);
      img.dispose();
      return done;
    }

    Vector3 before(double far, double side, double high) {
      final f = s.hero.facing;
      return Vector3(
        s.hero.x + math.sin(f) * far + math.cos(f) * side,
        s.hero.y + high,
        s.hero.z + math.cos(f) * far - math.sin(f) * side,
      );
    }

    // Beside the car's way out, knocked down as in the game.
    streetScenes['car']!.before(p);
    p.to(30, 58.4);
    final shots = <ui.Image>[
      await shot(before(1.5, 0.2, 1.45), before(0, 0, 1.3)),
      await shot(before(0.7, 0.7, 1.4), before(0, 0, 1.3)),
      await shot(before(-2.4, 0.5, 1.8), before(0, 0, 1.1)),
    ];
    final sink = film
        ? File('$out/toast.rgba').openSync(mode: FileMode.write)
        : null;
    final cam = before(3.6, 1.6, 1.5), look = before(0, 0.3, 0.8);
    final hit = before(1, 0, 0);
    Future<void> frame() async {
      final img = await shot(cam, look, fov: 46);
      final data = await img.toByteData();
      sink?.writeFromSync(data!.buffer.asUint8List());
      shots.add(img);
    }

    for (var i = 0; i < 20 && film; i++) {
      p.wait(0.05);
      await frame();
    }
    s.knockForPicture(hit.x, hit.z);
    for (var i = 0; i < (film ? 70 : 6); i++) {
      p.wait(film ? 0.05 : 0.22);
      await frame();
    }
    sink?.closeSync();
    final t = s.toast.position;
    shots.add(await shot(t + Vector3(0.5, 0.7, 0.5), t));
    if (!film) {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, m) in shots.indexed) {
        c.drawImage(
          m,
          ui.Offset(i % 4 * w * 1.0, i ~/ 4 * h * 1.0),
          ui.Paint(),
        );
      }
      final img = await rec.endRecording().toImage(
        4 * w,
        (shots.length / 4).ceil() * h,
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/toast.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
