// Frames of moves on the PS2-look figures, both side by side, from their
// exported .glb files (OUT/ps2_moves_*.glb): GIF=move@from-to,... FPS=15
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'hands_shown.dart';

const _in = String.fromEnvironment('IN');
const _to = String.fromEnvironment('TO');
const _gif = String.fromEnvironment('GIF');
const _fps = int.fromEnvironment('FPS', defaultValue: 15);
const _yaw = String.fromEnvironment('YAW', defaultValue: '0.75');
const _span = String.fromEnvironment('SPAN', defaultValue: '2.1');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('gif frames', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    for (final sex in ['female', 'male']) {
      final glb = File('$_in/ps2_moves_$sex.glb').readAsBytesSync(); final ms = <String, GltfModel>{}; final base = ms['base'] = await loadGltfModel(glb);
      for (final g in _gif.split(',')) {
        final id = g.split('@').first;
        final clip = base.animations[id]!;
        final rg = g.contains('@') ? g.split('@').last.split('-') : ['0', '${clip.duration}'];
        final a = double.parse(rg[0]), b = math.min(double.parse(rg[1]), clip.duration - 1e-4);
        final n = ((b - a) * _fps).ceil();
        for (var i = 0; i < n; i++) {
          final hs = handsAt(glb, id, a + i / _fps); final m = ms['$hs'] ??= await loadGltfModel(withHands(glb, hs));
          m.animations[id]!.apply(a + i / _fps);
          final cam = Camera(yaw: double.parse(_yaw), pitch: -0.12, fov: 24, near: 0.05);
          final span = double.parse(_span);
          cam.position = Vector3(0, span * 0.36, 0) - cam.forward * (span / 2 / math.tan(12 * math.pi / 180));
          final scene = Scene(sky: 0xFF55626A, fogNear: 50, fogFar: 90)..root.add(m.node);
          final img = await r.renderImage(scene, cam, RenderOptions.clean.copyWith(fog: false), width: 400, height: 400);
          scene.root.children.remove(m.node);
          final d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_to/$id.$sex.${i.toString().padLeft(3, '0')}.png').writeAsBytesSync(d!.buffer.asUint8List());
        }
      }
      r.clearCache();
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
