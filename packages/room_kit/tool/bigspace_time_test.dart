// Times a frame of big spaces (bigger spaces' object budget,
// RoomDesign.objectCap): 40 m and 24 m halls filled with more and more
// objects spread over the floor, and the four bigger-space samples,
// drawn with the engine's exact order inside the room's sort groups at
// the Room Creator's stage size, from the corner shot and from closer.
// Compare with tool/flush_time_test.dart (a full 12 m room of 40).
//
//   flutter test tool/bigspace_time_test.dart
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

/// A [cells]-square hall with [n] objects of the catalogue in turn,
/// spread evenly over the floor (things that fit only).
RoomDesign hall(int cells, int n) {
  var d = RoomDesign(name: 'Hall $n', width: cells, depth: cells, height: 6);
  final types = roomObjects
      .where((t) => !t.cover && t.mount == RoomMount.floor)
      .toList();
  final per = math.sqrt(n).ceil();
  final step = cells ~/ per;
  var k = 0;
  for (var j = 0; j < per && d.objects.length < n; j++) {
    for (var i = 0; i < per && d.objects.length < n; i++) {
      for (var tries = 0; tries < types.length; tries++) {
        final t = types[k++ % types.length];
        final (next, _) = placeObject(d, t.id, i * step + 1, j * step + 1, 0);
        if (next != null) {
          d = next;
          break;
        }
      }
    }
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('time', () async {
    final rooms = [
      for (final n in [40, 80, 120]) hall(80, n),
      for (final n in [40, 52]) hall(48, n),
      hall(64, 66),
      lShapedSample,
      bigHallSample,
      yardSample,
      mezzanineSample,
    ];
    for (final d in rooms) {
      final v = await instantiateRoom(buildRoomModel(d));
      final (near, far) = roomFogRange(d);
      final scene = flushScene()
        ..fogNear = near
        ..fogFar = far
        ..root.add(v.root);
      final r = Renderer();
      for (final (shot, k) in [('whole', 1.0), ('closer', 0.45)]) {
        final cam = Camera(fov: 40, pitch: -0.6, yaw: 0.75);
        final span = math.max(d.widthM, d.depthM);
        cam.position =
            Vector3(0, d.height * 0.3, 0) -
            cam.forward *
                ((span * 1.1 / 2 / math.tan(20 * math.pi / 180) + span * 0.25) *
                    k);
        v.cutaway(cam.forward);
        Renderer.exactSort = true;
        // (A warm-up frame, then the average of 10.)
        r.draw(
          ui.Canvas(ui.PictureRecorder()),
          1280,
          1080,
          scene,
          cam,
          const RenderOptions(),
        );
        final w = Stopwatch()..start();
        const n = 10;
        for (var i = 0; i < n; i++) {
          final rec = ui.PictureRecorder();
          r.draw(ui.Canvas(rec), 1280, 1080, scene, cam, const RenderOptions());
          rec.endRecording().dispose();
        }
        // ignore: avoid_print
        print(
          '${d.name} ${d.widthM.round()}x${d.depthM.round()} m '
          '(${d.objects.length}/${d.objectCap} objects) $shot: '
          '${(w.elapsedMicroseconds / n / 1000).toStringAsFixed(2)} ms '
          '(${r.stats.triangles} tris)',
        );
      }
      v.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
