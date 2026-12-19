// The sky's fade and glow (sky.dart): overhead the top colour, at the
// horizon its own, a glow toward Scene.skyGlowDirection; the Classic and
// GPU renderers draw the same sky (`flutter test --enable-impeller
// --enable-flutter-gpu test/gpu_sky_glow_test.dart` checks the GPU one;
// without Flutter GPU it draws with the Classic one).
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _w = 160, _h = 120;

Scene _scene({bool glow = true}) => Scene(
  sky: 0xFF3050A0,
  skyHorizon: 0xFFF0B080,
  skyGlow: glow ? 0xFFFFF0C0 : null,
  skyGlowDirection: Vector3(0.0, 0.1, -1.0),
  fogNear: 50,
  fogFar: 60,
);

final _cam = Camera(fov: 60)..position = Vector3(0, 1.6, 0);

Future<Uint8List> _rgba(ui.Image img) async {
  final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  return data.buffer.asUint8List();
}

Future<Uint8List> _classic(Scene s) async {
  final rec = ui.PictureRecorder();
  Renderer().paint(
    ui.Canvas(rec),
    const ui.Size(_w + 0.0, _h + 0.0),
    s,
    _cam,
    RenderOptions.clean,
  );
  final pic = rec.endRecording();
  final img = await pic.toImage(_w, _h);
  return _rgba(img);
}

(int, int, int) _at(Uint8List px, int x, int y) {
  final i = (y * _w + x) * 4;
  return (px[i], px[i + 1], px[i + 2]);
}

int _sum((int, int, int) c) => c.$1 + c.$2 + c.$3;

void _checkSky(Uint8List px, String who) {
  // (Just over the horizon, straight ahead: the glow, brighter than the
  // same height off to the side; overhead: near the top colour.)
  final ahead = _at(px, _w ~/ 2, _h ~/ 2 - 8);
  final side = _at(px, 2, _h ~/ 2 - 8);
  final top = _at(px, _w ~/ 2, 1);
  expect(_sum(ahead), greaterThan(_sum(side) + 30), reason: who);
  expect(_sum(top), lessThan(_sum(ahead) - 60), reason: '$who: top');
  // (Overhead is bluer than the warm horizon.)
  expect(top.$3 - top.$1, greaterThan(ahead.$3 - ahead.$1), reason: who);
}

void main() {
  test('the grid glows toward the glow and fades to the horizon', () {
    final s = _scene();
    final g = skyGrid(s, _cam, _w, _h);
    expect(g.colours.length * 2, g.xy.length);
    expect(g.indices.length % 3, 0);
    // (Without a glow, every point is only the fade.)
    final plain = skyGrid(_scene(glow: false), _cam, _w, _h);
    var brighter = 0;
    for (var i = 0; i < g.colours.length; i++) {
      int sum(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
      if (sum(g.colours[i]) > sum(plain.colours[i])) brighter++;
    }
    expect(brighter, greaterThan(10));
  });

  test('a fade by angle: the top colour over the land, camera tilted', () {
    final s = _scene(glow: false)..skyFadeAngle = 18;
    final cam = Camera(fov: 55)
      ..position = Vector3(0, 3, 0)
      ..pitch = -0.28;
    final g = skyGrid(s, cam, _w, _h);
    // (The frame's top row looks about 11 degrees up: nearly the top
    // colour; by the screen it would be half way to the horizon's.)
    final c = g.colours[skyGridColumns ~/ 2];
    int dist(int a, int b) =>
        ((a >> 16 & 255) - (b >> 16 & 255)).abs() +
        ((a >> 8 & 255) - (b >> 8 & 255)).abs() +
        ((a & 255) - (b & 255)).abs();
    expect(dist(c, s.sky), lessThan(dist(c, s.skyHorizon!) ~/ 4));
    final screen = skyGrid(_scene(glow: false), cam, _w, _h);
    expect(
      dist(screen.colours[skyGridColumns ~/ 2], s.sky),
      greaterThan(dist(c, s.sky)),
    );
  });

  testWidgets('both renderers draw the glowing sky', (tester) async {
    await tester.runAsync(() async {
      _checkSky(await _classic(_scene()), 'Classic');
      if (await GpuRenderer.prepare()) {
        final img = await GpuRenderer().renderImage(
          _scene(),
          _cam,
          RenderOptions.clean,
          width: _w,
          height: _h,
        );
        _checkSky(await _rgba(img), 'GPU');
      }
    });
  });
}
