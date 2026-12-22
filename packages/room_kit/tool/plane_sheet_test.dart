// Pictures of the biplane ride's two plane bodies
// (ride_objects.dart: rideBiplane, rdBiplanes): one sheet with body A
// and body B (three quarters and side), every colourway of each, and the
// mixed ride running (its arm bulbs lit) with a close look at one arm.
//
//   flutter test tool/plane_sheet_test.dart --dart-define=OUT=some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart' show flushCamera, visibleBounds;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/rides');
  final r = Renderer();

  void shoot(
    ui.Canvas canvas,
    Scene scene,
    Camera cam,
    double x,
    double y,
    int w,
    int h,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF8C8C96),
    );
    r.paint(
      canvas,
      ui.Size(w.toDouble(), h.toDouble()),
      scene,
      cam,
      const RenderOptions(fog: false, wobble: false),
    );
    canvas.restore();
  }

  RoomObjectType plane(bool b, int look) => RoomObjectType(
    'plane${b ? 'B' : 'A'}$look',
    'Plane',
    'Rides',
    6,
    6,
    1.2,
    (k) => rideBiplane(k, b: b, look: look),
  );

  test('plane bodies: drawn', () async {
    const w = 1800, h = 450 + 300 + 300 + 900 + 450;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (j, b) in [false, true].indexed) {
      final n = objectNode(plane(b, 0), state: {'on': true});
      final scene = flushScene()..root.add(n);
      final bb = visibleBounds(n)!;
      shoot(canvas, scene, flushCamera(bb, 0.7, -0.35), j * 900.0, 0, 450, 450);
      shoot(
        canvas,
        scene,
        flushCamera(bb, math.pi / 2, -0.08),
        j * 900.0 + 450,
        0,
        450,
        450,
      );
    }
    for (final (j, b) in [false, true].indexed) {
      for (var l = 0; l < 6; l++) {
        final n = objectNode(plane(b, l), state: {'on': true});
        final scene = flushScene()..root.add(n);
        shoot(
          canvas,
          scene,
          flushCamera(visibleBounds(n)!, 0.7, -0.35),
          l * 300.0,
          450 + j * 300.0,
          300,
          300,
        );
      }
    }
    // The camera on arm [i]'s bulbs [t] seconds in, from its side.
    Camera armCam(int i, double t, double dist) {
      final th = 5.5 * 2 * math.pi / 60 * t + i * math.pi / 3;
      final look = Vector3(math.sin(th) * 2.2, 3.45, math.cos(th) * 2.2);
      final c = Camera(
        yaw: th - math.pi / 2,
        pitch: -0.30,
        fov: 45,
        near: 0.05,
      );
      c.position = look - c.forward * dist;
      return c;
    }

    final ride = objectNode(
      roomObjectType('rdBiplanes')!,
      state: {'on': true, 'running': true, 'time': 1.3},
    );
    final scene = flushScene()..root.add(ride);
    final over = Camera(yaw: 0.5, pitch: -0.42, fov: 45, near: 0.05);
    over.position = Vector3(0, 2.4, 0) - over.forward * 15;
    shoot(canvas, scene, over, 0, 1050, 1200, 900);
    shoot(canvas, scene, armCam(1, 1.3, 3.4), 1200, 1050, 600, 900);
    // One arm's bulbs stepping through the fill pattern, four steps.
    for (var f = 0; f < 4; f++) {
      final t = 25.0 + f * 0.09;
      final n = objectNode(
        roomObjectType('rdBiplanes')!,
        state: {'on': true, 'running': true, 'time': t},
      );
      shoot(
        canvas,
        flushScene()..root.add(n),
        armCam(0, t, 3.0),
        f * 450.0,
        1950,
        450,
        450,
      );
    }
    final img = await rec.endRecording().toImage(w, h);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/plane2.png').writeAsBytesSync(Uint8List.sublistView(bytes!));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
