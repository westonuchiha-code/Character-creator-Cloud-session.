import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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
    const hairs = String.fromEnvironment('HAIRS');
    const views = String.fromEnvironment('VIEWS', defaultValue: 'fqsbg');
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    for (final who in ['man', 'woman']) {
      for (final hair in hairs.split(',')) {
        final j = (jsonDecode(File('$dir/../$who.json').readAsStringSync()) as Map).cast<String, Object?>();
        final parts = hair.split(':');
        j['hair'] = parts[0];
        if (parts.length > 1) j['colors'] = {'hair': int.parse(parts[1], radix: 16)};
        final glb = realisticGlbJob((j, const ['idle'], false, 512));
        if (who == 'man') {
          final bd = ByteData.sublistView(glb);
          final len = bd.getUint32(12, Endian.little);
          final g = jsonDecode(utf8.decode(glb.sublist(20, (20 + len).toInt()))) as Map;
          final out = StringBuffer();
          for (final m in g['meshes'] as List) {
            for (final p in m['primitives'] as List) {
              final mat = (g['materials'] as List)[p['material'] as int]['name'];
              out.write('${m['name']}/$mat:${((g['accessors'] as List)[p['indices'] as int]['count'] as int) ~/ 3} ');
            }
          }
          File('$dir/${parts[0]}.tris').writeAsStringSync(out.toString());
        }
        final man = who == 'man';
        final hy = man ? 1.66 : 1.56;
        for (final (s, w, h, y, tall, yaw) in [('f', 400, 400, hy, 0.42, 0.0), ('q', 400, 400, hy, 0.42, 0.7), ('s', 400, 400, hy, 0.42, 1.57), ('b', 400, 400, hy, 0.42, 3.14), ('g', 200, 340, 0.9, 1.95, 0.45)]) {
          if (!views.contains(s)) continue;
          final m = await loadGltfModel(glb, name: 'x');
          m.animations['idle']?.apply(0.2);
          const fov = 9.0;
          final cam = Camera(yaw: yaw, pitch: 0.0, fov: fov, near: 0.5);
          cam.position = Vector3(0, y, 0) - cam.forward * (tall / 2 / math.tan(fov / 2 * math.pi / 180));
          final img = await r.renderImage(Scene(sky: 0xFFB9BDC6, fogNear: 500, fogFar: 900)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
          File('$dir/${who}_${parts[0]}_$s.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
          r.clearCache();
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
