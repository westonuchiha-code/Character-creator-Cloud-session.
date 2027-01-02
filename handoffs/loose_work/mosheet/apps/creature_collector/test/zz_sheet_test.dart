import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/scene/effects_view.dart';
import 'package:creature_collector/src/scene/monster_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('sheet', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    for (final k in ['fireCat','burningPanther','waterCrab','giantCrab','poisonMushroom','thornyGiant']) {
      final m = await MonsterView.load(await exported('$k.glb'));
      final fx = await EffectsView.load(const ['coat_embers','coat_drips','mouth_froth','coat_spores','mouth_drool'], exported);
      print('NN $k ${kinds[k]!.name} size ${m.size}');

      final scene = Scene(sky: 0xFF8E929C, fogNear: 200, fogFar: 400)..root.add(m.root)..root.add(fx.root);
      final s = m.size;
      for (final (i, yaw) in [0.6, math.pi / 2, math.pi + .6].indexed) {
        final cam = Camera(yaw: yaw, pitch: -0.18, fov: 26, near: 0.02);
        final wide = i == 1 ? s[2] : math.sqrt(s[0] * s[0] * .7 + s[2] * s[2] * .45);
        final fit = math.max(wide * 1.0, s[1] * 1.05) * 2.3;
        cam.position = Vector3(0, s[1] * .48, 0) - cam.forward * (fit / 2 / math.tan(13 * math.pi / 180));
        for (var n = 0; n < 24; n++) { m.advance(1 / 30); fx.advance(1 / 30, cam); }
        final img = await r.renderImage(scene, cam, RenderOptions.clean.copyWith(fog: false), width: 1500, height: 1500);
        File('${Platform.environment['OUT']}/${k}_$i.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      }
      r.clearCache();
    }
  });
}
