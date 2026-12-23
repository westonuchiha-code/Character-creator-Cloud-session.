// Frame times of the GPU renderer while driving in each area, measured
// in the test runner (debug mode): what one frame costs the processor
// (the game, and handing the scene to the graphics card), and the whole
// frame drawn. bench_main.dart measures the real app.
//
//   flutter test tool/frame_time_test.dart --enable-impeller \
//     --enable-flutter-gpu
import 'dart:ui' as ui;

import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/exports.dart';
import 'shots.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('frame times', () async {
    await GpuRenderer.prepare();
    for (final id in areaIds) {
      final s = await session(id, 'car_hotHatch');
      final r = GpuRenderer();
      final track = s.track;
      final line =
          track?.racingLine ?? s.area.area.roads.first.lanes.first.points;
      startOn(s, line, 3, 12);
      final d = along(line, 14, loop: track != null)..index = 3;
      final game = <double>[], paint = <double>[], whole = <double>[];
      var calls = 0, triangles = 0;
      const w = 1688, h = 780; // a phone held sideways
      for (var i = 0; i < 240; i++) {
        final clock = Stopwatch()..start();
        s
          ..advance(frame, d.done ? s.car.controls : d.drive(s.car))
          ..cull(w / h);
        game.add(clock.elapsedMicroseconds / 1000);
        final rec = ui.PictureRecorder();
        r.paint(
          ui.Canvas(rec),
          const ui.Size(w * 1.0, h * 1.0),
          s.scene,
          s.camera.camera,
          s.options,
        );
        paint.add(r.stats.ms);
        final picture = rec.endRecording();
        final image = await picture.toImage(w, h);
        // (Reading a pixel back waits for the card.)
        await image.toByteData();
        whole.add(clock.elapsedMicroseconds / 1000);
        image.dispose();
        picture.dispose();
        calls = calls > r.stats.drawCalls ? calls : r.stats.drawCalls;
        triangles = triangles > r.stats.triangles
            ? triangles
            : r.stats.triangles;
      }
      String of(List<double> v) {
        final x = v.sublist(30)..sort();
        return '${x[x.length ~/ 2].toStringAsFixed(1)} '
            '(95%: ${x[(x.length * 0.95).floor()].toStringAsFixed(1)})';
      }

      // ignore: avoid_print
      print(
        '$id: game ${of(game)} ms, scene to the card ${of(paint)} ms, whole '
        'frame ${of(whole)} ms at ${w}x$h; most $calls draw calls, '
        '$triangles triangles of ${s.area.triangles + s.view.triangles}; '
        '${r.onGpu ? 'GPU' : 'Classic'}',
      );
      s.area.dispose();
      s.view.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
