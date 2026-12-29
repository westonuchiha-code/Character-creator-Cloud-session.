// The school yard as it stands, from a few places. OUT=<folder>.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/school_yard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('look', () async {
    const out = String.fromEnvironment('OUT', defaultValue: 'build');
    await GpuRenderer.prepare();
    final bytes = await exportRoomGlb(schoolYard());
    File('$out/school_yard.glb').writeAsBytesSync(bytes);
    // ignore: avoid_print
    print('${bytes.length ~/ 1024} KB');
    final scene = Scene()
      ..sky = 0xFF8CC8F0
      ..root.add(await loadGltf(bytes, name: 'yard'));
    final views = <(List<double>, List<double>)>[
      ([14.0, 3.2, 21.0], [2.0, 5.0, -4.0]),
      ([19.0, 25.0, 24.0], [-1.0, 0.0, -1.0]),
      ([14.0, 7.5, -12.0], [-6.0, 3.5, -16.0]),
      ([-17.0, 8.0, -14.0], [-14.0, 3.0, 4.0]),
      ([-17.0, 8.0, 18.0], [-1.0, 5.5, 2.0]),
      ([-12.0, 7.0, -1.0], [-16.0, 4.0, 12.0]),
    ];
    final r = ui.PictureRecorder();
    final c = ui.Canvas(r);
    for (final (i, (a, b)) in views.indexed) {
      final from = Vector3(a[0], a[1], a[2]);
      final to = Vector3(b[0], b[1], b[2]) - from;
      final cam = Camera(
        yaw: math.atan2(-to.x, -to.z),
        pitch: math.asin(to.y / to.length),
        fov: 60,
      )..position = from;
      final gpu = GpuRenderer();
      await gpu.renderImage(
        scene,
        cam,
        RenderOptions(),
        width: 640,
        height: 480,
      );
      c.drawImage(
        await gpu.renderImage(
          scene,
          cam,
          RenderOptions(),
          width: 640,
          height: 480, //
        ),
        ui.Offset(i % 2 * 640.0, i ~/ 2 * 480.0),
        ui.Paint(),
      );
    }
    final img = await r.endRecording().toImage(1280, 1440);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/look.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
