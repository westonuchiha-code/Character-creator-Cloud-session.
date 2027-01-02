import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    for (final sex in RealisticSex.values) {
      for (final iris in [null, ...RIris.values]) {
        final f = (sex == RealisticSex.male ? RFaceLook.man : RFaceLook.woman).copyWith(iris: () => iris);
        final b = exportRealisticBody(RealisticDesign(name: 'x', sex: sex, outfit: ROutfit.of(sex), face: f), faces: false).glb;
        final m = await loadGltfModel(b, name: 'x');
        const fov = 18.0;
        final cam = Camera(yaw: 0.1, pitch: -0.03, fov: fov, near: 0.02);
        cam.position = Vector3(0, sex == RealisticSex.male ? 1.67 : 1.565, 0) - cam.forward * (0.15 / 2 / math.tan(fov / 2 * math.pi / 180));
        final img = await r.renderImage(Scene(sky: 0xFF9A9CA2, fogNear: 50, fogFar: 90)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: 320, height: 200);
        File('${const String.fromEnvironment('OUT')}/${sex.name}_${iris?.name ?? 'own'}.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        r.clearCache();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
