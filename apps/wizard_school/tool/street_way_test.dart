// The second half of the street: how long each way through takes, and
// pictures of it from above and as the player sees it. OUT=<folder>,
// EARLY=true the first way out of the yards.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/game/street_story.dart' show planX, planZ;

import '../test/support/files.dart';
import '../test/support/street_player.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  const early = bool.fromEnvironment('EARLY');
  const w = 480, h = 360;

  test('way', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final shots = <ui.Image>[];
    {
      final (s, _) = await loadStreetFromDisk();
      final p = StreetPlayer(s);
      p.straightOn(dogs: false, on: false);
      final from = s.run.left;
      final (x, z) = p.at;
      var n = 0;
      final seen = <(Vector3, double, double)>[];
      p.heard = (_) {
        if (n++ % 300 == 0) {
          final c = s.camera.camera;
          seen.add((c.position.clone(), c.yaw, c.pitch));
        }
      };
      final there = p.yards(early: early);
      final (a, b) = p.at;
      // ignore: avoid_print
      print(
        'early $early: from ${x.round()}, ${z.round()} with ${from.round()} s '
        'left; there $there at ${a.toStringAsFixed(1)}, '
        '${b.toStringAsFixed(1)} in ${(from - s.run.left).round()} s; '
        'hits ${s.run.hits}, coins ${s.coins.worth}, over ${s.over}',
      );
      Future<void> shot(Camera c) async {
        ui.Image? img;
        for (var i = 0; i < 2; i++) {
          img = await renderer.renderImage(
            s.scene,
            c,
            s.options,
            width: w,
            height: h,
          );
        }
        shots.add(img!);
      }

      if (!early) {
        for (final (at, up) in [((70.0, -8.0), 45.0), ((35.0, -20.0), 45.0)]) {
          await shot(
            Camera(
              position: Vector3(at.$1 - planX, up, at.$2 - planZ + 18),
              pitch: -math.pi / 2 + 0.4,
              fov: 60,
            ),
          );
        }
      }
      for (final (at, yaw, pitch) in seen.take(10)) {
        await shot(Camera(position: at, yaw: yaw, pitch: pitch, fov: 58));
      }
    }
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (i, m) in shots.indexed) {
      c.drawImage(m, ui.Offset(i % 4 * w * 1.0, i ~/ 4 * h * 1.0), ui.Paint());
    }
    final img = await rec.endRecording().toImage(
      4 * w,
      (shots.length / 4).ceil() * h,
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/way_$early.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 3)));
}
