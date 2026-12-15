// The GPU renderer. Without Flutter GPU (plain `flutter test`) it must
// draw with the Classic renderer; with it (`flutter test
// --enable-impeller --enable-flutter-gpu test/gpu_renderer_test.dart`)
// its depth buffer, look and picture are checked.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _pixels(
  Renderer r,
  Scene scene,
  Camera cam,
  RenderOptions o, {
  int w = 160,
  int h = 120,
}) async {
  final rec = ui.PictureRecorder();
  r.paint(ui.Canvas(rec), ui.Size(w.toDouble(), h.toDouble()), scene, cam, o);
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  img.dispose();
  return data.buffer.asUint8List();
}

/// A lit box on a textured floor, a tall box behind it, fog far away.
Future<(Scene, Camera)> _scene() async {
  final tex = await checkerTexture(0xFFFF0000, 0xFF0000FF, size: 32);
  final scene = Scene(sky: 0xFF202020, fogNear: 50, fogFar: 60);
  scene.root
    ..add(
      Node(
        mesh: boxMesh(1, 1, 1),
        material: Surface(texture: tex),
        position: Vector3(-0.8, 0.5, 0),
      ),
    )
    ..add(
      Node(
        mesh: boxMesh(1, 2, 1),
        material: Surface(color: 0xFF40C040),
        position: Vector3(0.8, 1, -1),
      ),
    )
    ..add(
      Node(
        mesh: planeMesh(8, 8, split: 4),
        material: Surface(color: 0xFF808080),
        layer: -1,
      ),
    );
  final cam = Camera(fov: 50)
    ..position = Vector3(0, 1.5, 4)
    ..pitch = -0.2;
  return (scene, cam);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('draws (on the GPU, or with the Classic renderer)', () async {
    final ok = await GpuRenderer.prepare();
    expect(GpuRenderer.available, ok);
    expect(ok || GpuRenderer.unavailableReason != null, isTrue);
    final (scene, cam) = await _scene();
    final r = GpuRenderer();
    await _pixels(r, scene, cam, RenderOptions.clean);
    expect(r.onGpu, ok);
    expect(r.stats.triangles, greaterThan(20));
    expect(r.stats.width, 160);
    // The PS1 look's low resolution.
    await _pixels(r, scene, cam, const RenderOptions(lowRes: 60));
    expect(r.stats.height, 60);
    r.dispose();
  });

  test('the depth buffer: what is nearer wins, whatever the order', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // Near red drawn first, far green after (Classic would sort them).
    final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 60);
    scene.root
      ..add(
        Node(
          mesh: planeMesh(1, 1, split: 1),
          material: Surface(color: 0xFFFF0000, lit: false),
          position: Vector3(0, 0, -2),
          rotation: Quaternion.axisAngle(Vector3(1, 0, 0), 1.5708),
        ),
      )
      ..add(
        Node(
          mesh: planeMesh(4, 4, split: 1),
          material: Surface(color: 0xFF00FF00, lit: false),
          position: Vector3(0, 0, -4),
          rotation: Quaternion.axisAngle(Vector3(1, 0, 0), 1.5708),
        ),
      );
    final cam = Camera(fov: 60)..position = Vector3(0, 0, 0);
    final px = await _pixels(GpuRenderer(), scene, cam, RenderOptions.clean);
    int at(int x, int y) => (y * 160 + x) * 4;
    final c = at(80, 60), edge = at(80, 30);
    expect(px[c], greaterThan(200), reason: 'red in the middle');
    expect(px[c + 1], lessThan(40));
    expect(px[edge + 1], greaterThan(200), reason: 'green around it');
  });

  test('looks like the Classic renderer', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    final (scene, cam) = await _scene();
    for (final o in [RenderOptions.clean, const RenderOptions(lowRes: 120)]) {
      final a = await _pixels(GpuRenderer(), scene, cam, o);
      final b = await _pixels(Renderer(), scene, cam, o);
      var diff = 0, far = 0;
      for (var i = 0; i < a.length; i += 4) {
        var d = 0;
        for (var k = 0; k < 3; k++) {
          d += (a[i + k] - b[i + k]).abs();
        }
        diff += d;
        if (d > 90) far++;
      }
      final pixels = a.length ~/ 4;
      // (Edges and texels land a pixel apart here and there.)
      expect(diff / pixels / 3, lessThan(12), reason: 'lowRes ${o.lowRes}');
      expect(far / pixels, lessThan(0.06), reason: 'lowRes ${o.lowRes}');
    }
  });
}
