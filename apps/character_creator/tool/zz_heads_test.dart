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
    const out = String.fromEnvironment('OUT');
    const only = String.fromEnvironment('ONLY');
    const views = String.fromEnvironment('VIEWS', defaultValue: 'full,hf,hq,hb');
    const move = String.fromEnvironment('MOVE', defaultValue: 'idle');
    final at = double.parse(const String.fromEnvironment('AT', defaultValue: '0.2'));
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(out).createSync(recursive: true);
    final all = {
      'k0': (520, 520, 1.68, 0.34, 0.0, 0.0),
      'k1': (520, 520, 1.68, 0.34, 0.7, 0.0),
      'k2': (520, 520, 1.68, 0.34, 1.5708, 0.0),
      'k3': (520, 520, 1.68, 0.34, 0.0, -0.7),
      'e0': (600, 600, 1.66, 0.2, 1.3, 0.0),
      'e1': (600, 600, 1.66, 0.2, 2.0, 0.0),
      'e2': (600, 600, 1.66, 0.2, 0.7, 0.0),
      'w0': (600, 600, 1.55, 0.2, 1.3, 0.0),
      'f0': (700, 700, 1.6, 0.22, 0.45, 0.0),
      'f1': (700, 700, 1.6, 0.22, 1.0, 0.0),
      'mq': (560, 640, 1.64, 0.5, 0.6, 0.0),
      'mb': (560, 640, 1.64, 0.5, 2.7, 0.0),
      'bq': (560, 640, 1.49, 0.56, 0.6, 0.0),
      'bb': (560, 640, 1.49, 0.56, 2.7, 0.0),
      'full': (300, 620, 0.92, 1.95, 0.0, 0.0),
      'fq': (300, 620, 0.92, 1.95, 0.6, 0.0),
      'hf': (420, 420, 0.86, 0.72, 0.0, 0.0),
      'hq': (420, 420, 0.86, 0.72, 0.65, 0.0),
      'hs': (420, 420, 0.86, 0.72, 1.5708, 0.0),
      'hb': (420, 420, 0.86, 0.72, 3.14159, 0.0),
      'hl': (420, 420, 0.80, 0.55, 0.0, -1.25),
      'hm': (420, 420, 0.80, 0.55, 0.0, -0.8),
      'hu': (420, 420, 0.86, 0.72, 0.0, -0.45),
      'sit': (420, 420, 0.6, 1.1, 0.65, 0.0),
      'cf': (840, 1120, 1.32, 0.96, 0.0, 0.0),
      'cq': (840, 1120, 1.32, 0.96, 0.7, 0.0),
      'cs': (840, 1120, 1.32, 0.96, 1.5708, 0.0),
    };
    for (final f in Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.json') && (only.isEmpty || only.split(',').any(f.path.contains)))) {
      final j = (jsonDecode(f.readAsStringSync()) as Map).cast<String, Object?>();
      final glb = realisticGlbJob((j, const [move], false, 512));
      final name = f.uri.pathSegments.last.replaceAll('.json', '');
      for (final s in views.split(',')) {
        final (w, h, y, tall, yaw, pitch) = all[s]!;
        final m = await loadGltfModel(glb, name: 'x');
        if (const bool.fromEnvironment('CLAY')) {
          void walk(Node n) {
            if (n.material != null) n.material = Surface(color: 0xFFB8B8B8);
            n.children.forEach(walk);
          }
          walk(m.node);
        }
        final a = m.animations.values.first;
        a.apply(at <= 1 ? a.duration * at : at);
        const fov = 9.0;
        final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.5);
        cam.position = Vector3(0, y, 0) - cam.forward * (tall / 2 / math.tan(fov / 2 * math.pi / 180));
        final img = await r.renderImage(Scene(sky: 0xFFB9BDC6, fogNear: 500, fogFar: 900)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
        File('$out/${name}_$s.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        r.clearCache();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
