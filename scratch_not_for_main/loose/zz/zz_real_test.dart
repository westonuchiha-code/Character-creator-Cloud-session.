import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import '../tool/hands_shown.dart';
const out = String.fromEnvironment('OUT');
const only = String.fromEnvironment('ONLY'); // id:who,...
const every = int.fromEnvironment('EVERY', defaultValue: 1);
final who = <String, RealisticDesign>{
  'man': RealisticDesign.dressed(),
  'woman': RealisticDesign.dressed(sex: RealisticSex.female),
  'tee': const RealisticDesign(outfit: ROutfit.stripedTee, stubble: 0.7),
  'teeW': const RealisticDesign(sex: RealisticSex.female, outfit: ROutfit.stripedTee),
};
Node? find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) { final f = find(c, name); if (f != null) return f; }
  return null;
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('real', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(out).createSync(recursive: true);
    final by = <String, List<String>>{};
    for (final a in only.split(',')) (by[a.split(':')[1]] ??= []).add(a.split(':')[0]);
    for (final e in by.entries) {
      final glb = realisticGlbJob((who[e.key]!.toJson(), e.value, false, 1024));
      for (final id in e.value) {
        final model = await loadGltfModel(withHands(glb, handsAt(glb, id, 0)));
        final d = moveById(id)!.duration, n = (d * 30).round();
        for (final (v, yaw) in id.startsWith('walk') || id.startsWith('dramaS') || id.startsWith('dramaC') ? [('side', 90.0), ('front', 25.0)] : [('side', 50.0), ('front', 0.0)]) {
          for (var i = 0; i < n; i += every) {
            model.animations[id]!.apply(d * i / n);
            final cam = Camera(yaw: yaw * math.pi / 180, pitch: -0.08, fov: 24, near: 0.05);
            cam.position = Vector3(0, 1.0, id.startsWith('dramaCart') ? 0.1 + 2.6 * (((i / n) - 0.15) / 0.6).clamp(0.0, 1.0) : 0) - cam.forward * ((id.startsWith('dramaCart') ? 3.0 : 2.35) / 2 / math.tan(12 * math.pi / 180));
            final scene = Scene(sky: 0xFF39424E, fogNear: 50, fogFar: 90)..root.add(model.node);
            if (id.startsWith('dramaCart')) scene.root.add(Node(mesh: planeMesh(12, 12, split: 24), material: Surface(color: 0xFF5B6B62))..layer = -1);
            if (id.startsWith('dramaCart')) for (var k = -4; k < 12; k++) scene.root.add(Node(mesh: boxMesh(8, 0.002, 0.025), material: Surface(color: 0xFF7C8E82))..position.setValues(0, 0.001, k * 0.5));
            if (id == 'benchLaugh') scene.root.add(Node(mesh: boxMesh(1.1, 0.46, 0.46), material: Surface(color: 0xFF4A5F8C))..position.setValues(0, 0.23, -0.44));
            final img = await r.renderImage(scene, cam, RenderOptions.clean.copyWith(fog: false), width: 400, height: 400);
            scene.root.children.remove(model.node);
            final b = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$out/${id}_${v}_${i.toString().padLeft(3, '0')}.png').writeAsBytesSync(b!.buffer.asUint8List());
          }
        }
        r.clearCache();
      }
    }
  }, timeout: Timeout.none);
}
