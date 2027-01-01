import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:character_kit/src/facet/realistic/face_art.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    const D = String.fromEnvironment('D');
    RTile rd(String f) => RFaceArt.readTile(im.decodePng(File('$D/$f.png').readAsBytesSync())!);
    final j = (jsonDecode(File('$D/man.json').readAsStringSync()) as Map).cast<String, Object?>();
    for (var k = 0; k < 5; k++) {
      for (var c = 0; c < 4; c++) {
        final e = File('$D/e${k}_$c.png');
        RFaceArt.overEyes = e.existsSync() ? rd('e${k}_$c') : null;
        RFaceArt.overMouth = rd('m${k}_$c');
        RFaceArt.pose = c;
        final b = exportRealisticBody(RealisticDesign.fromJson({...j, 'face': {'head': 20, 'age': 0.2 + k * 0.01 + c * 0.002}}), faces: false).glb;
        final m = await loadGltfModel(b, name: 'x');
        const fov = 18.0;
        final cam = Camera(yaw: 0.25, pitch: -0.03, fov: fov, near: 0.02);
        cam.position = Vector3(0, 1.645, 0) - cam.forward * (0.29 / 2 / math.tan(fov / 2 * math.pi / 180));
        final g = await r.renderImage(Scene(sky: 0xFF9A9CA2, fogNear: 50, fogFar: 90)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: 400, height: 400);
        File('$D/o${k}_$c.png').writeAsBytesSync((await g.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        r.clearCache();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
