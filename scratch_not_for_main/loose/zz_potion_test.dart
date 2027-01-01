import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/held_props.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('potion', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final id = Platform.environment['MOVE']!;
    final imgs = <ui.Image>[];
    for (final sex in RealisticSex.values) {
      final d = RealisticDesign.dressed(sex: sex);
      final m = await loadGltfModel(realisticGlbJob((d.toJson(), [id], false, 512)), name: 'x');
      final prop = await loadGltf(realisticPropFiles(d, [id]).first.$2);
      final grip = m.node.find('grip_R')!;
      grip.add(prop);
      final clip = m.animations[id]!;
      for (final f in [0.3, 0.45, 0.6]) {
        clip.apply(clip.duration * f);
        updateSkins(m.node);
        final scene = Scene(sky: 0xFF3A3F47, fogNear: 50, fogFar: 90)..root.add(m.node);
        final w = <Node, Matrix4>{};
        scene.root.visit(Matrix4.identity(), (n, x) => w[n] = x.clone());
        final at = w[grip]!.getTranslation();
        for (final yaw in [0.0, -1.2]) {
          final cam = Camera(yaw: yaw, pitch: -0.1, fov: 24);
          cam.position = at - cam.forward * (0.6 / 2 / math.tan(12 * math.pi / 180));
          final pr = ui.PictureRecorder();
          r.paint(ui.Canvas(pr), const ui.Size(330, 330), scene, cam, FacetLook.clean.render.copyWith(fog: false));
          imgs.add(await pr.endRecording().toImage(330, 330));
        }
        scene.root.children.clear();
      }
    }
    final rec = ui.PictureRecorder();
    final cv = ui.Canvas(rec);
    for (final (i, im) in imgs.indexed) {
      cv.drawImage(im, ui.Offset((i % 6) * 334.0, (i ~/ 6) * 334.0), ui.Paint());
    }
    final im = await rec.endRecording().toImage(6 * 334, (imgs.length ~/ 6) * 334);
    File('${Platform.environment['OUT']}/potion.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 9)));
}
