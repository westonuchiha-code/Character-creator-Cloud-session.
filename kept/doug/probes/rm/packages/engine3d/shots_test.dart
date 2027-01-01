import 'dart:io';
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
const out = String.fromEnvironment('OUT');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('shots', () async {
    Directory(out).createSync(recursive: true);
    for (final (name, make, o) in [
      ('classic', Renderer.new as Renderer Function(), const RenderOptions()),
      ('classicclean', Renderer.new as Renderer Function(), RenderOptions.clean),
      ('gpucorner', GpuRenderer.new as Renderer Function(), const RenderOptions()),
      ('gpupixel', GpuRenderer.new as Renderer Function(), RenderOptions.clean),
    ]) {
      final s = Scene(sky: 0xFF203040, ambient: 0xFF606070, sunColor: 0xFFFFE0C0);
      s.root.add(Node(mesh: planeMesh(12, 12, split: 24), material: Surface(color: 0xFF905030), layer: -1));
      for (final (i, c) in [0xFFD02010, 0xFF2050D0, 0xFF909090, 0xFF20C040].indexed) {
        s.root.add(Node(mesh: sphereMesh(.6, segments: 24, rings: 16), material: Surface(color: c, clear: i == 3 ? const Clear(tint: .4, cover: .6, edge: .3, shine: .5) : null))..position = Vector3(i * 1.5 - 2.2, .7, 0));
      }
      s.lights.addAll([
        PointLight(position: Vector3(-1.5, 2, 1.5), range: 5, intensity: 4),
        SpotLight(position: Vector3(1.5, 3, 2), direction: Vector3(0, -1, -.6), color: 0xFFFFC080, range: 6, intensity: 5, inner: 15, outer: 30),
      ]);
      s.rim = RimLight(color: 0xFF80A0FF, power: 2);
      final cam = Camera(fov: 45, near: .1, pitch: -.3)..position = Vector3(0, 3, 7);
      final img = await make().renderImage(s, cam, o, width: 320, height: 240);
      final d = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      File('$out/$name.rgba').writeAsBytesSync(d!.buffer.asUint8List());
    }
  });
}
