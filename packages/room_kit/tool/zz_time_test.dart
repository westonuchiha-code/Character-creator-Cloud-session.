import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test/flush_subjects.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('t', () async {
    final want = {'obj:reCage', 'obj:sofa', 'obj:reStove', 'obj:reCheckout', 'obj:reGenerator', 'obj:reDesk'};
    for (final s in objectSubjects()) {
      if (want.contains(s.name)) {
        final r = Renderer();
        final cam = flushCamera(visibleBounds(s.subject ?? s.scene.root)!, .7, -.3);
        s.prepare?.call(cam);
        final w = Stopwatch();
        for (var i = 0; i < 260; i++) {
          if (i == 60) w.start();
          final rec = ui.PictureRecorder();
          r.draw(ui.Canvas(rec), 640, 480, s.scene, cam, const RenderOptions());
          rec.endRecording().dispose();
        }
        print('TIME ${s.name} ${(w.elapsedMicroseconds / 200 / 1000).toStringAsFixed(2)} ms');
      }
      s.dispose?.call();
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
