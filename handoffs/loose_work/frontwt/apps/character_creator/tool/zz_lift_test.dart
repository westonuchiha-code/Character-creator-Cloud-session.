import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer(); const out = String.fromEnvironment('OUT'); Directory(out).createSync(recursive: true);
    final j = (jsonDecode(File(const String.fromEnvironment('DESIGN')).readAsStringSync()) as Map).cast<String, Object?>();
    const shots = [('kick', .42, 0.0, 0.0), ('kick', .42, 0.6, 0.35), ('kick', .42, -1.5, 0.0), ('crouch', .5, 0.4, 0.0), ('crouch', .5, 0.0, 0.5), ('sitChair', .8, 0.5, 0.1), ('jumpBig', .5, 0.3, 0.5), ('jumpBig', .5, 2.8, 0.5), ('standEasy', .2, 0.0, 1.0), ('standEasy', .2, 0.5, 0.0)];
    for (final spec in const String.fromEnvironment('OUTFITS').split(',')) {
      final m = await loadGltfModel(realisticGlbJob(({...j, 'top': spec.split('+')[0], 'bottom': spec.split('+')[1]}, {for (final s in shots) s.$1}.toList(), false, 1024)), name: 'x');
      for (var i = 0; i < shots.length; i++) { final (mv, at, yaw, pitch) = shots[i]; final a = m.animations.entries.firstWhere((e) => e.key.startsWith(mv)).value; a.apply(a.duration * at);
        final cam = Camera(yaw: yaw, pitch: pitch, fov: 14, near: 0.2); cam.position = Vector3(0, mv == 'crouch' ? 0.55 : mv == 'jumpBig' ? 1.1 : 0.85, 0) - cam.forward * 4.2;
        final img = await r.renderImage(Scene(sky: 0xFFB9BDC6, fogNear: 500, fogFar: 900)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: 360, height: 360);
        File('$out/${spec}_$i.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); }
      r.clearCache();
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
