/// The sky with a glow ([Scene.skyGlow]): drawn as a grid of coloured
/// points over the screen, each the sky's fade at its height (top colour
/// overhead to the horizon colour, the horizon kept where it is as the
/// camera tilts) brightened toward the glow's colour the nearer it looks
/// to [Scene.skyGlowDirection]. Both renderers draw the same grid, so a
/// sun low in a late sky looks alike in either.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart';

import 'camera.dart';
import 'scene.dart';

/// Columns across the sky's grid (rows: as many again, plus the fade's
/// top and the horizon).
const skyGridColumns = 16;

/// The sky's grid for a [w]×[h] picture: each point's screen place
/// ([xy], pixels), its colour (ARGB) and the triangles (three indices
/// each).
({Float32List xy, Int32List colours, Uint16List indices}) skyGrid(
  Scene scene,
  Camera camera,
  int w,
  int h,
) {
  final f = 1 / math.tan(camera.fov * math.pi / 360);
  final hy = h / 2 + math.tan(camera.pitch) * f * h / 2;
  final ty = hy - h * 0.9;
  final ys = <double>{
    for (var i = 0; i <= skyGridColumns; i++) h * i / skyGridColumns,
    ty.clamp(0.0, h.toDouble()),
    hy.clamp(0.0, h.toDouble()),
  }.toList()..sort();
  const cols = skyGridColumns;
  final top = scene.sky, horizon = scene.skyHorizon ?? scene.sky;
  final glow = scene.skyGlow;
  final toward = (scene.skyGlowDirection ?? -scene.sunDirection).normalized();
  final toWorld = Matrix4.inverted(camera.view);
  final aspect = w / h;
  final n = ys.length * (cols + 1);
  final xy = Float32List(n * 2);
  final colours = Int32List(n);
  final fadeAngle = scene.skyFadeAngle;
  for (final (i, y) in ys.indexed) {
    final ks = hy == ty ? 1.0 : ((y - ty) / (hy - ty)).clamp(0.0, 1.0);
    for (var j = 0; j <= cols; j++) {
      final x = w * j / cols;
      final at = i * (cols + 1) + j;
      xy[at * 2] = x;
      xy[at * 2 + 1] = y;
      final dir = toWorld.rotated3(
        Vector3((x / w * 2 - 1) * aspect / f, (1 - y / h * 2) / f, -1),
      )..normalize();
      // (By the view's height over the horizon: the top colour from
      // [Scene.skyFadeAngle] up, the fade quickest near the horizon; else
      // by the screen, as the plain fade.)
      var k = ks;
      if (fadeAngle != null && fadeAngle > 0) {
        final e = math.asin(dir.y.clamp(-1.0, 1.0)) * 180 / math.pi;
        final u = (1 - e / fadeAngle).clamp(0.0, 1.0);
        k = u * u;
      }
      var c = _mix(top, horizon, k);
      if (glow != null) {
        final t = math.max(0.0, dir.dot(toward));
        // (A wide soft halo and a brighter heart.)
        final g = math.min(
          1.0,
          (math.pow(t, 16) * 0.55 + math.pow(t, 90) * 0.6) *
              ((glow >> 24) & 255) /
              255,
        );
        c = _mix(c, glow | 0xFF000000, g);
      }
      colours[at] = c | 0xFF000000;
    }
  }
  final quads = (ys.length - 1) * cols;
  final indices = Uint16List(quads * 6);
  var q = 0;
  for (var i = 0; i + 1 < ys.length; i++) {
    for (var j = 0; j < cols; j++) {
      final a = i * (cols + 1) + j, b = a + cols + 1;
      indices.setAll(q, [a, b, a + 1, a + 1, b, b + 1]);
      q += 6;
    }
  }
  return (xy: xy, colours: colours, indices: indices);
}

int _mix(int a, int b, double t) {
  int ch(int s) {
    final x = (a >> s) & 255, y = (b >> s) & 255;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}
