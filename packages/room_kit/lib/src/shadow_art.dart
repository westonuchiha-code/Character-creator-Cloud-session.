/// The picture of the soft shadows things stand in outdoors (master list
/// 10j9, shadows): what the ground under a thing is multiplied by, white
/// (no change) at its rim. Two blots, one over the other:
///
/// * the top half, a contact shadow: dark and even under the thing,
///   fading out round it;
/// * the bottom half, a crown's shade: lighter, its edge broken into
///   leaf-sized pieces, with a few gaps of light inside.
///
/// A little blue in it, as shade outdoors is lit by the sky. Drawn in
/// code, texel by texel.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'skater_art.dart' show RoomTexture;

/// The shadows' picture's id, and its size: [shadowSize] wide, two
/// blots high.
const shadowTexture = 'sh_shadow';
const shadowSize = 64;

/// The rows of the picture: a contact shadow, a crown's shade.
const shadowRowContact = 0, shadowRowCrown = 1;

/// How dark each blot is in its middle (what the ground is multiplied
/// by: red, green, blue).
const shadowContactDeep = (0.46, 0.48, 0.58),
    shadowCrownDeep = (0.58, 0.62, 0.72);

int _hash(int a, int b) {
  var h = (a * 374761393 + b * 668265263 + 4711) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

Uint32List _shadows() {
  const s = shadowSize;
  final px = Uint32List(s * s * 2)..fillRange(0, s * s * 2, 0xFFFFFFFF);
  int shade((double, double, double) deep, double k) {
    int ch(double v) => ((1 - (1 - v) * k) * 255).round().clamp(0, 255);
    return 0xFF000000 | ch(deep.$1) << 16 | ch(deep.$2) << 8 | ch(deep.$3);
  }

  for (var y = 0; y < s; y++) {
    for (var x = 0; x < s; x++) {
      final dx = (x + 0.5 - s / 2) / (s / 2), dy = (y + 0.5 - s / 2) / (s / 2);
      final r = math.sqrt(dx * dx + dy * dy);
      // The contact shadow: whole to 0.45 of the way out, then fading,
      // gone before the picture's edge.
      {
        final t = ((r - 0.45) / 0.47).clamp(0.0, 1.0);
        final k = 1 - t * t * (3 - 2 * t);
        px[y * s + x] = shade(shadowContactDeep, k);
      }
      // The crown's shade: in leaf-sized pieces (4 texels), its edge
      // ragged, a few of the pieces inside let the light through.
      {
        final bx = x ~/ 4, by = y ~/ 4;
        final cx = (bx * 4 + 2 - s / 2) / (s / 2),
            cy = (by * 4 + 2 - s / 2) / (s / 2);
        final cr = math.sqrt(cx * cx + cy * cy);
        final h = _hash(bx, by) % 100;
        final edge = 0.62 + 0.26 * (h / 100);
        var k = cr < edge ? 1.0 : 0.0;
        if (k > 0 && cr > 0.3 && _hash(by, bx) % 100 < 9) k = 0.35;
        // (Softer toward its rim.)
        k *= 1 - 0.45 * (cr / 0.9).clamp(0.0, 1.0);
        if (cr > 0.9) k = 0;
        px[(s + y) * s + x] = shade(shadowCrownDeep, k);
      }
    }
  }
  return px;
}

/// The shadows' picture by id.
final shadowTextures = <String, RoomTexture>{
  shadowTexture: RoomTexture.made(
    shadowTexture,
    shadowSize,
    shadowSize * 2,
    _shadows,
  ),
};
