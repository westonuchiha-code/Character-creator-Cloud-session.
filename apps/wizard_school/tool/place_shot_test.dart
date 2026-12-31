// Review pictures of a place's file by itself: from above, and from where
// SPOTS says (x,z,yaw degrees;...). PLACE=street OUT=<folder>.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_school/src/scene/place_view.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/shots');
  const place = String.fromEnvironment('PLACE', defaultValue: 'street');
  const spots = String.fromEnvironment('SPOTS');

  test('place', () async {
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    final bytes = File('assets/exports/$place.glb').readAsBytesSync();
    final t = Stopwatch()..start();
    final view = await PlaceView.load(bytes);
    final scene = Scene();
    view.light(scene);
    scene.root.add(view.root);
    // ignore: avoid_print
    print(
      '${view.data.solids.count} solid triangles, ${t.elapsedMilliseconds} ms',
    );
    final cameras = [
      Camera(position: Vector3(0, 78, 38), yaw: 0, pitch: -1.12, fov: 52),
      for (final s in spots.split(';').where((s) => s.isNotEmpty))
        () {
          final n = s.split(',').map(double.parse).toList();
          return Camera(
            position: Vector3(n[0], n.length > 3 ? n[3] : 2.4, n[1]),
            yaw: n[2] * math.pi / 180,
            pitch: n.length > 4 ? n[4] : -0.12,
            fov: 58,
          );
        }(),
    ];
    const w = 960, h = 600;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    for (final (k, camera) in cameras.indexed) {
      view.follow(camera);
      ui.Image? img;
      for (var i = 0; i < 2; i++) {
        img = await renderer.renderImage(
          scene,
          camera,
          RenderOptions.clean.copyWith(drawDistance: 200, fog: false),
          width: w,
          height: h,
        );
      }
      c.drawImage(
        img!,
        ui.Offset((k % 2) * (w + 6), (k ~/ 2) * (h + 6)),
        ui.Paint(),
      );
    }
    final sheet = await rec.endRecording().toImage(
      cameras.length == 1 ? w : w * 2 + 6,
      ((cameras.length + 1) ~/ 2) * (h + 6),
    );
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$place.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
