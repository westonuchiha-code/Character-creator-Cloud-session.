// Times a frame of a full room (40 objects, as many as a room holds)
// drawn with and without the engine's exact order inside the room's sort
// groups (Renderer.exactSort), at the Room Creator's stage size.
//
//   flutter test tool/flush_time_test.dart
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

/// A 24 x 24 room filled to [RoomDesign.maxObjects] with the catalogue
/// in turn (things that fit only).
RoomDesign fullRoom() {
  var d = const RoomDesign(name: 'Full', width: 24, depth: 24);
  final types = roomObjects.where((t) => !t.cover).toList();
  var k = 0;
  for (var z = 0; z < 24 && d.objects.length < RoomDesign.maxObjects; z += 3) {
    for (
      var x = 0;
      x < 24 && d.objects.length < RoomDesign.maxObjects;
      x += 4
    ) {
      for (var tries = 0; tries < types.length; tries++) {
        final t = types[k++ % types.length];
        final (next, _) = placeObject(d, t.id, x, z, 0);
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
    for (final d in [fullRoom(), livingRoomSample]) {
      final v = await instantiateRoom(buildRoomModel(d));
      final scene = flushScene()..root.add(v.root);
      final r = Renderer();
      final cam = Camera(fov: 45, pitch: -0.6, yaw: 0.7);
      cam.position =
          Vector3(0, 0.8, 0) -
          cam.forward * (math.max(d.widthM, d.depthM) * 1.1);
      v.cutaway(cam.forward);
      for (final exact in [false, true, false, true]) {
        Renderer.exactSort = exact;
        final w = Stopwatch()..start();
        const n = 20;
        for (var i = 0; i < n; i++) {
          final rec = ui.PictureRecorder();
          r.draw(ui.Canvas(rec), 1280, 1080, scene, cam, const RenderOptions());
          rec.endRecording().dispose();
        }
        // ignore: avoid_print
        print(
          '${d.name} (${d.objects.length} objects) exact=$exact '
          '${(w.elapsedMicroseconds / n / 1000).toStringAsFixed(2)} ms '
          '(${r.stats.triangles} tris)',
        );
      }
      v.dispose();
    }
    Renderer.exactSort = true;
  });
}
