// Times a frame of a character drawn with and without the engine's exact
// order (Renderer.exactSort): full body and a head close-up, 1080 high.
//
//   flutter test tool/hair_sort_time_test.dart
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/sort_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('time', () async {
    for (final d in [junoDesign, sortCheckRookie2]) {
      final spec = d.toSpec();
      final c = await buildFacet(spec);
      c.restPose();
      final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 90)
        ..root.add(c.root);
      final r = Renderer();
      final full = Camera(
        position: Vector3(1.2, 1.0, 2.6),
        yaw: math.atan2(1.2, 2.6),
        pitch: -0.05,
        fov: 40,
      );
      final close = sortCheckCamera(spec, 0.7, -0.2);
      for (final (name, cam) in [('full', full), ('head', close)]) {
        for (final exact in [false, true, false, true]) {
          Renderer.exactSort = exact;
          final w = Stopwatch()..start();
          const n = 30;
          for (var i = 0; i < n; i++) {
            final rec = ui.PictureRecorder();
            r.draw(
              ui.Canvas(rec),
              1080,
              1080,
              scene,
              cam,
              const RenderOptions(),
            );
            rec.endRecording().dispose();
          }
          // ignore: avoid_print
          print(
            '${d.name} $name exact=$exact '
            '${(w.elapsedMicroseconds / n / 1000).toStringAsFixed(2)} ms '
            '(${r.stats.triangles} tris)',
          );
        }
      }
      c.dispose();
    }
    Renderer.exactSort = true;
  });
}
