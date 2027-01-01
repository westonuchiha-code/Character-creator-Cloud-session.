// What both renderers must do with the light types beyond a point light
// (scene.dart: SpotLight, DirectionalLight, RimLight); run by
// lights_test.dart (Classic) and gpu_lights_test.dart (the graphics
// card, both looks).
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _w = 160, _h = 120;

Future<Uint8List> _pixels(
  Renderer r,
  Scene scene,
  Camera cam,
  RenderOptions o,
) async {
  final img = await r.renderImage(scene, cam, o, width: _w, height: _h);
  final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  img.dispose();
  return data.buffer.asUint8List();
}

int _luma(Uint8List p, int x, int y) {
  final i = (y * _w + x) * 4;
  return p[i] + p[i + 1] + p[i + 2];
}

(int, int, int) _rgb(Uint8List p, int x, int y) {
  final i = (y * _w + x) * 4;
  return (p[i], p[i + 1], p[i + 2]);
}

/// A dark floor seen from straight above, 8 m across the picture's
/// height, finely cut (lighting per corner).
(Scene, Camera) _floor() {
  final scene = Scene(
    sky: 0xFF000000,
    ambient: 0xFF000000,
    sunColor: 0xFF000000,
    fogNear: 90,
    fogFar: 100,
  );
  scene.root.add(
    Node(
      mesh: planeMesh(12, 12, split: 96),
      material: Surface(color: 0xFFFFFFFF),
      layer: -1,
    ),
  );
  final cam = Camera(fov: 53.13, near: 0.1)
    ..position = Vector3(0, 8, 0)
    ..pitch = -1.5707;
  return (scene, cam);
}

/// A white ball before the camera, nothing else.
(Scene, Camera) _ball() {
  final scene = Scene(
    sky: 0xFF000000,
    ambient: 0xFF000000,
    sunColor: 0xFF000000,
    fogNear: 90,
    fogFar: 100,
  );
  scene.root.add(
    Node(
      mesh: sphereMesh(1, segments: 48, rings: 32),
      material: Surface(color: 0xFFFFFFFF),
    ),
  );
  final cam = Camera(fov: 40, near: 0.1)..position = Vector3(0, 0, 4);
  return (scene, cam);
}

void lightTests(String name, Renderer Function() make, RenderOptions o) {
  group(name, () {
    test('a spotlight lights its cone and nothing outside it', () async {
      final (scene, cam) = _floor();
      scene.lights.add(
        SpotLight(
          position: Vector3(0, 3, 0),
          direction: Vector3(0, -1, 0),
          range: 12,
          intensity: 3,
          inner: 15,
          outer: 25,
        ),
      );
      final p = await _pixels(make(), scene, cam, o);
      // (The picture is 8 m high: 15 px a metre. The beam's edge on the
      // floor: 3 tan 25 = 1.4 m.)
      expect(_luma(p, 80, 60), greaterThan(300), reason: 'the middle');
      expect(_luma(p, 80 + 9, 60), greaterThan(200), reason: '0.6 m out');
      expect(_luma(p, 80 + 30, 60), lessThan(12), reason: '2 m out');
      expect(_luma(p, 80, 60 - 34), lessThan(12));
      // The same light without a cone reaches there.
      scene.lights
        ..clear()
        ..add(PointLight(position: Vector3(0, 3, 0), range: 12, intensity: 3));
      final q = await _pixels(make(), scene, cam, o);
      expect(_luma(q, 80 + 30, 60), greaterThan(60));
      // Inside the whole of the beam the two are the same light.
      expect((_luma(p, 80, 60) - _luma(q, 80, 60)).abs(), lessThan(9));
    });

    test('a spotlight aimed away lights nothing', () async {
      final (scene, cam) = _floor();
      scene.lights.add(
        SpotLight(
          position: Vector3(0, 3, 0),
          direction: Vector3(1, 0, 0),
          range: 12,
          intensity: 3,
        ),
      );
      final p = await _pixels(make(), scene, cam, o);
      expect(_luma(p, 80, 60), lessThan(12));
    });

    test('a second light from far away lights what faces it', () async {
      final (scene, cam) = _ball();
      scene.moreSuns.add(
        DirectionalLight(direction: Vector3(-1, 0, 0), color: 0xFFFF0000),
      );
      final p = await _pixels(make(), scene, cam, o);
      // (Light travelling toward -x: the ball's +x side, the picture's
      // right.)
      final (r, g, b) = _rgb(p, 80 + 30, 60);
      expect(r, greaterThan(120));
      expect(g + b, lessThan(12));
      expect(_luma(p, 80 - 30, 60), lessThan(12));
      // Two of them add up.
      scene.moreSuns.add(
        DirectionalLight(direction: Vector3(1, 0, 0), color: 0xFF0000FF),
      );
      final q = await _pixels(make(), scene, cam, o);
      expect(_rgb(q, 80 - 30, 60).$3, greaterThan(120));
      expect(_rgb(q, 80 + 30, 60).$1, greaterThan(120));
    });

    test('bright light keeps its colour when asked, and only then', () async {
      // A red ball, its middle lit [k] times over from the camera's way.
      Future<(Uint8List, Uint8List)> both(double k, Vector3 way) async {
        final (scene, cam) = _ball();
        scene.root.children.first.material = Surface(color: 0xFFCC3322);
        scene.moreSuns.add(DirectionalLight(direction: way, intensity: k));
        return (
          await _pixels(make(), scene, cam, o),
          await _pixels(make(), scene, cam, o.copyWith(keepHue: true)),
        );
      }

      final ahead = Vector3(0, 0, -1);
      expect(o.keepHue, isFalse);
      // Lit up to full: the same picture, to the pixel.
      final (dimOff, dimOn) = await both(1.2, ahead);
      expect(_rgb(dimOff, 80, 60).$1, inInclusiveRange(235, 254));
      expect(dimOn, dimOff);
      // Four times over: off, each stops at full (0.8, 0.2, 0.133 by 4);
      // on, as red as it was.
      final (off, on) = await both(4, ahead);
      final (r0, g0, b0) = _rgb(off, 80, 60);
      expect(r0, 255);
      expect(g0, closeTo(204, 4));
      expect(b0, closeTo(136, 4));
      final (r1, g1, b1) = _rgb(on, 80, 60);
      expect(r1, closeTo(255, 1));
      expect(g1, closeTo(64, 3));
      expect(b1, closeTo(43, 3));
      // Lit from the side, so that some of it is past full and some not:
      // what was not is the same in both: each pixel, lit per pixel; each
      // triangle with no corner past full, lit per corner (the ball's
      // reach 9.4 degrees from corner to corner: full at 71.8 degrees
      // round, so from 81.2 on, where its red is 125).
      final perPixel = o.pixelLighting && GpuRenderer.available;
      final under = perPixel ? 254 : 100;
      final (side, sideOn) = await both(4, Vector3(-1, 0, 0));
      expect(sideOn, isNot(side));
      var same = 0;
      for (var i = 0; i < side.length; i += 4) {
        // (Inside the ball's edge, 41 px out, which may be smoothed.)
        final dx = i ~/ 4 % _w - 80, dy = i ~/ 4 ~/ _w - 60;
        if (dx * dx + dy * dy > 37 * 37) continue;
        if (side[i] > under) continue;
        if (side[i] > 20) same++;
        expect(
          [sideOn[i], sideOn[i + 1], sideOn[i + 2]],
          [side[i], side[i + 1], side[i + 2]],
          reason: '$i',
        );
      }
      expect(same, greaterThan(50));
    });

    test('a rim lights the edges, not the middle', () async {
      final (scene, cam) = _ball();
      scene.rim = RimLight(color: 0xFF00FF00, power: 3);
      final p = await _pixels(make(), scene, cam, o);
      expect(_luma(p, 80, 60), lessThan(12), reason: 'the middle');
      // (The ball's edge: about 41 px out.)
      final (_, g, _) = _rgb(p, 80 + 38, 60);
      expect(g, greaterThan(35));
      expect(_rgb(p, 80 - 38, 60).$2, greaterThan(35));
      // With a direction: only the edge that faces the light.
      scene.rim = RimLight(
        color: 0xFF00FF00,
        power: 3,
        direction: Vector3(-1, 0, 0),
      );
      final q = await _pixels(make(), scene, cam, o);
      expect(_rgb(q, 80 + 38, 60).$2, greaterThan(35));
      expect(_rgb(q, 80 - 38, 60).$2, lessThan(12));
    });
  });
}
