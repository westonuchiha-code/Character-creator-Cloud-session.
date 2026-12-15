// The GPU renderer next to the Classic one on the big hall (40 m, 120
// objects): times a frame of each (Dart time, and the whole frame until
// the picture is made) and writes a side-by-side picture, GPU left,
// Classic right, PS1 look above, clean look below.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gpu_compare_test.dart --dart-define=OUT=<folder>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab3d/src/hall.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  TestWidgetsFlutterBinding.ensureInitialized();
  test('GPU vs Classic on the big hall', () async {
    expect(
      await GpuRenderer.prepare(),
      isTrue,
      reason: '${GpuRenderer.unavailableReason}',
    );
    final h = await LabHall.build();
    var tris = 0;
    h.scene.root.visit(Matrix4.identity(), (n, _) {
      tris += n.mesh?.triangleCount ?? 0;
    });
    // ignore: avoid_print
    print('hall: ${h.design.objects.length} objects, $tris triangles');
    const w = 1280, ht = 1080;
    final shots = <ui.Image>[];
    for (final (label, o) in [
      ('PS1 look', const RenderOptions()),
      ('clean look', RenderOptions.clean.copyWith(drawDistance: 200)),
    ]) {
      for (final (shot, k) in [('whole', 1.0), ('closer', 0.45)]) {
        final cam = Camera(fov: 40, pitch: -0.6, yaw: 0.75);
        cam.position = h.centre - cam.forward * (h.distance * k);
        h.cutaway(cam.forward);
        for (final gpuOn in [true, false]) {
          final r = gpuOn ? GpuRenderer() : Renderer();
          Future<ui.Image> frame() async {
            final rec = ui.PictureRecorder();
            r.paint(
              ui.Canvas(rec),
              const ui.Size(w * 1.0, ht * 1.0),
              h.scene,
              cam,
              o,
            );
            final pic = rec.endRecording();
            final img = await pic.toImage(w, ht);
            pic.dispose();
            return img;
          }

          (await frame()).dispose(); // (warm-up: uploads, caches)
          const n = 10;
          var dart = 0.0;
          final whole = Stopwatch()..start();
          ui.Image? last;
          for (var i = 0; i < n; i++) {
            last?.dispose();
            last = await frame();
            dart += r.stats.ms;
          }
          whole.stop();
          // ignore: avoid_print
          print(
            '${gpuOn ? 'GPU    ' : 'Classic'} $label $shot: '
            'Dart ${(dart / n).toStringAsFixed(2)} ms, '
            'whole frame ${(whole.elapsedMicroseconds / n / 1000).toStringAsFixed(1)} ms, '
            '${r.stats.drawCalls} draw calls, ${r.stats.triangles} triangles, '
            '${r.stats.width}x${r.stats.height}'
            '${gpuOn && !(r as GpuRenderer).onGpu ? ' (NOT ON GPU)' : ''}',
          );
          if (shot == 'closer') {
            shots.add(last!);
          } else {
            last!.dispose();
          }
          if (r is GpuRenderer) r.dispose();
        }
      }
    }
    // GPU | Classic, PS1 above, clean below (each shot at half size).
    const sw = w ~/ 2, sh = ht ~/ 2;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (var i = 0; i < shots.length; i++) {
      final dst = ui.Rect.fromLTWH(
        (i % 2) * (sw + 8.0),
        (i ~/ 2) * (sh + 8.0),
        sw.toDouble(),
        sh.toDouble(),
      );
      c.drawImageRect(
        shots[i],
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        dst,
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    }
    final sheet = await rec.endRecording().toImage(sw * 2 + 8, sh * 2 + 8);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/lab3d_compare.png').writeAsBytesSync(png!.buffer.asUint8List());
    h.dispose();
    expect(math.max(1, tris), greaterThan(10000));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
