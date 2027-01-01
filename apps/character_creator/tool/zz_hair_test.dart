import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    const dir = String.fromEnvironment('DIR');
    const only = String.fromEnvironment('ONLY');
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    for (final f in Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.json') && (only.isEmpty || only.split(',').any(f.path.contains)))) {
      final j = (jsonDecode(f.readAsStringSync()) as Map).cast<String, Object?>();
      final glb = realisticGlbJob((j, const ['idle'], false, 512));
      final man = f.path.contains('/man');
      for (final (s, w, h, y, tall, yaw) in [('f', 480, 480, man ? 1.66 : 1.56, 0.42, 0.0), ('q', 480, 480, man ? 1.66 : 1.56, 0.42, 0.7), ('s', 480, 480, man ? 1.66 : 1.56, 0.42, 1.57), ('b', 480, 480, man ? 1.66 : 1.56, 0.42, 3.14)]) {
        final m = await loadGltfModel(glb, name: 'x');
        m.animations['idle']?.apply(0.2);
        const fov = 9.0;
        final cam = Camera(yaw: yaw, pitch: 0.0, fov: fov, near: 0.5);
        cam.position = Vector3(0, y, 0) - cam.forward * (tall / 2 / math.tan(fov / 2 * math.pi / 180));
        final img = await r.renderImage(Scene(sky: 0xFFB9BDC6, fogNear: 500, fogFar: 900)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
        File(f.path.replaceAll('.json', '_$s.png')).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        r.clearCache();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
