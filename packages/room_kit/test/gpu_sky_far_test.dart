// An area's sky from its exported .glb, on the graphics card (`flutter
// test --enable-impeller --enable-flutter-gpu`): kept round the camera
// at skyDomeFar of how far the view draws, every part of it is all
// there, however far that is. (Without Flutter GPU the renderer falls
// back to Classic.)
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Future<int> _lit(Scene s, Camera c, RenderOptions o) async {
  final img = await GpuRenderer().renderImage(s, c, o, width: 128, height: 96);
  final d = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  var n = 0;
  for (var i = 0; i < d.lengthInBytes; i += 4) {
    if (d.getUint8(i) + d.getUint8(i + 1) + d.getUint8(i + 2) > 12) n++;
  }
  return n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test('the exported sky is all there at every draw distance', () async {
    for (final time in [DayTime.day, DayTime.night]) {
      final d = withTimeOfDay(townEdgeSample, time);
      final root = (await loadGltfModel(exportRoomGlb(d), name: 'a')).node;
      Node? sky;
      void find(Node n) {
        if (n.name == skyNode) sky = n;
        n.children.forEach(find);
      }

      find(root);
      expect(sky, isNotNull);
      // (Its parts are drawn by a node of their own under each: on the
      // sky's layer, with the depth bias that takes its set-back away.)
      var drawn = 0;
      void meshes(Node n) {
        if (n.mesh != null) {
          drawn++;
          expect(n.layer, -4, reason: n.name);
          expect(n.depthBias, 0.04, reason: n.name);
        }
        n.children.forEach(meshes);
      }

      meshes(sky!);
      expect(drawn, greaterThanOrEqualTo(4));

      // The sky alone, on black: what shows of each part with the dome
      // close in is what shows of it at skyDomeFar.
      final scene = Scene(sky: 0xFF000000)..root.add(sky!);
      final r = skyRadius(d);
      for (final part in sky!.children) {
        for (final x in sky!.children) {
          x.visible = identical(x, part);
        }
        for (final far in [40.0, 260.0, 1000.0, 4000.0]) {
          final o = RenderOptions(drawDistance: far);
          var near = 0, out = 0;
          for (final yaw in [0.0, 1.6, 3.1, 4.7]) {
            for (final pitch in [0.2, 0.75]) {
              final cam = Camera(
                position: Vector3(6, 1.6, 9),
                yaw: yaw,
                pitch: pitch,
                fov: 75,
              );
              sky!
                ..position = cam.position.clone()
                ..scale = Vector3.all(far * 0.3 / r);
              near += await _lit(scene, cam, o);
              sky!.scale = Vector3.all(far * skyDomeFar / r);
              out += await _lit(scene, cam, o);
            }
          }
          expect(
            out,
            near,
            reason: '${time.name}, ${part.name}, the view draws $far m',
          );
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
