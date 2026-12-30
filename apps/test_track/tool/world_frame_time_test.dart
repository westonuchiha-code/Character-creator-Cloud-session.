// What handing a tile's meshes to the graphics card costs a frame, with
// the budget and without it: the stand-in world driven across at 1.5
// times the fastest car's top speed on the GPU renderer, in the test
// runner (debug mode: the Dart side is several times slower than a
// release build; the graphics card is whatever the test runner has).
//
//   flutter test tool/world_frame_time_test.dart --enable-impeller \
//     --enable-flutter-gpu
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/scene/world/world_streamer.dart';

import '../test/support/standin.dart';
import 'standin_world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('frame times while tiles come and go', () async {
    await standinMap();
    await GpuRenderer.prepare();
    final gpu = GpuRenderer.enabled && GpuRenderer.available;
    const w = 1688, h = 780; // a phone held sideways
    for (final (name, budget) in [
      ('60,000 vertices a frame', 60000),
      ('no budget (a tile at once)', 1 << 30),
    ]) {
      final s = await WorldStreamer.open(
        standinSource,
        '$standinName.world.json',
        gpu: gpu,
        budgets: WorldBudgets(uploadVertices: budget),
      );
      s.clock.hoursPerSecond = 0;
      final r = GpuRenderer();
      final scene = Scene()..root.add(s.root);
      final camera = Camera();
      final options = RenderOptions.clean.copyWith(
        drawDistance: s.budgets.drawDistance,
      );
      const z = -51.5, speed = 69.0;
      await s.settle(-240, z);
      final quiet = <double>[], busy = <double>[];
      final sent = <int>[];
      var x = -240.0, most = 0.0;
      var frames = 0;
      Future<void> frame(double vx) async {
        final clock = Stopwatch()..start();
        s.update(1 / 60, x, z, vx, 0);
        camera
          ..position = Vector3(x - 6, 2.2, z)
          // (A camera looks down -Z at yaw 0: along +X here.)
          ..yaw = -math.pi / 2;
        s.show(scene, camera, w / h);
        final rec = ui.PictureRecorder();
        r.paint(
          ui.Canvas(rec),
          const ui.Size(w * 1.0, h * 1.0),
          scene,
          camera,
          options,
        );
        final picture = rec.endRecording();
        final image = await picture.toImage(w, h);
        // (Reading a pixel back waits for the card.)
        await image.toByteData();
        final ms = clock.elapsedMicroseconds / 1000;
        image.dispose();
        picture.dispose();
        if (frames++ < 20) return;
        (s.warmer.lastSent > 0 ? busy : quiet).add(ms);
        if (s.warmer.lastSent > 0) sent.add(s.warmer.lastSent);
        most = math.max(most, ms);
      }

      for (var i = 0; i < 40; i++) {
        await frame(0);
      }
      while (x < 240) {
        await frame(speed);
        if (s.groundReady(x, z, speed, 0)) x += speed / 60;
        await Future<void>.delayed(const Duration(milliseconds: 4));
      }
      double mean(List<double> v) =>
          v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
      final vertices = sent.isEmpty ? 0 : sent.reduce((a, b) => a + b);
      // ignore: avoid_print
      print(
        '$name: ${quiet.length} frames with nothing new took '
        '${mean(quiet).toStringAsFixed(1)} ms each; ${busy.length} frames '
        'took meshes to the card, ${mean(busy).toStringAsFixed(1)} ms each '
        '(${sent.isEmpty ? 0 : (vertices / sent.length).round()} vertices '
        'on average, ${s.warmer.mostSent} at most): '
        '${busy.isEmpty ? '-' : ((mean(busy) - mean(quiet)) / (vertices / sent.length) * 10000).toStringAsFixed(2)} '
        'ms for 10,000 vertices; the longest frame '
        '${most.toStringAsFixed(1)} ms; ${r.onGpu ? 'GPU' : 'Classic'} at '
        '${w}x$h',
      );
      s.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
