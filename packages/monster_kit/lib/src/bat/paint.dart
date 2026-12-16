/// The bat's texture page: one small picture holding the fur of the body
/// and head, the jaw, the wing membranes, the ears (outside and in), the
/// nose leaf, bones, skin, eyes, teeth and claws, painted over the
/// owner's photo tiles (leather on the membranes and ears, rubber on the
/// bare skin, felt in the fur), cut to 15-bit colour like a PS1 page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor;

import 'spec.dart';

/// The page is laid out in texels of a 128 square (scaled up for the
/// finer looks).
const batPageTexels = 128.0;

abstract final class BatTex {
  static const body = TexRect(0, 0, 64, 32);
  static const head = TexRect(0, 32, 64, 32);
  static const membrane = TexRect(0, 64, 64, 64);
  static const earOut = TexRect(64, 0, 32, 32);
  static const earIn = TexRect(96, 0, 32, 32);
  static const jaw = TexRect(64, 32, 32, 16);
  static const bone = TexRect(96, 32, 32, 16);
  static const skin = TexRect(64, 48, 32, 16);
  static const nose = TexRect(96, 48, 32, 16);
  static const eye = TexRect(64, 64, 16, 16);
  static const mouth = TexRect(80, 64, 16, 16);
  static const tooth = TexRect(96, 64, 16, 16);
  static const claw = TexRect(112, 64, 16, 16);
  static const spikeFur = TexRect(64, 80, 16, 16);
  static const spikeBelly = TexRect(80, 80, 16, 16);
  static const spikeAccent = TexRect(96, 80, 16, 16);
  static const spikeSkin = TexRect(112, 80, 16, 16);
  static const tragus = TexRect(64, 96, 32, 16);
}

const _black = 0xFF000000, _white = 0xFFFFFFFF;

/// A repeatable hash 0..1 of two whole numbers.
double _hash(int x, int y, [int seed = 0]) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

int _to15(int c) {
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

/// Paints [s]'s page, [scale] device texels a texel (side 128 x scale).
Uint32List paintBatPage(BatSpec s, int scale) {
  final size = (batPageTexels * scale).round();
  final px = Uint32List(size * size);
  final c = s.colors;
  final leather = photoTile('leather'),
      rubber = photoTile('rubber'),
      felt = photoTile('paper');

  void fill(TexRect r, int Function(double u, double v, int x, int y) f) {
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, v = (j + 0.5) / h;
        final tx = ((i + 0.5) / scale).floor() + r.x.toInt();
        final ty = ((j + 0.5) / scale).floor() + r.y.toInt();
        px[(y0 + j) * size + x0 + i] = _to15(f(u, v, tx, ty));
      }
    }
  }

  int grain(PhotoTile? t, int col, int x, int y, double gain) =>
      t == null ? col : t.texel(col, x, y, gain: gain);

  final furC = c['fur']!, bellyC = c['belly']!, accent = c['accent']!;
  final skinC = c['skin']!, mem = c['membrane']!, bones = c['bones']!;
  final inner = c['mouth']!;
  final bare = s.fur == 'bare';

  /// Fur: short streaks along the hair's way (v), roots darker, a few
  /// pale tips (many when frosted); bare skin is wrinkled instead.
  int furry(int col, int x, int y) {
    if (bare) {
      final wr = math.sin(x * 1.7 + math.sin(y * 0.9) * 2.0);
      col = mixColor(skinC, col, 0.25);
      if (wr > 0.86) col = shadeColor(col, 0.82);
      return grain(rubber, col, x, y, 0.3);
    }
    final streak = _hash(x, y ~/ 3, 11);
    if (streak > 0.8) col = shadeColor(col, 0.8);
    if (streak < 0.12) col = mixColor(col, _white, 0.14);
    final tip = _hash(x, y, 4);
    if (s.furLook == 'frosted' && tip > 0.6) {
      col = mixColor(col, accent, 0.55);
    } else if (tip > 0.93) {
      col = mixColor(col, _white, 0.18);
    }
    return grain(felt, col, x, y, 0.28);
  }

  // The body: u round it (0.5 its back), v front (0) to back.
  fill(BatTex.body, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2; // 0 back .. 1 belly
    final across = (u - 0.5) * 2;
    var col = furC;
    final belly = s.furLook == 'plain' ? mixColor(furC, bellyC, 0.35) : bellyC;
    if (side > 0.58) col = mixColor(furC, belly, _ramp(side, 0.58, 0.75));
    switch (s.furLook) {
      case 'mantle':
        if (v < 0.42 && side < 0.8) {
          col = mixColor(col, accent, _ramp(0.42 - v, 0, 0.12));
        }
      case 'stripe':
        if (across.abs() < 0.08 && v > 0.08) col = accent;
      case 'epaulettes':
        for (final sx in const [-0.4, 0.4]) {
          final dx = across - sx, dv = v - 0.25;
          if (dx * dx + dv * dv * 1.6 < 0.018) col = accent;
        }
    }
    col = shadeColor(col, 1.1 - 0.35 * side);
    return furry(col, x, y);
  });

  // The head: u round (0.5 its top), v front (0) to back. Its face (the
  // snout) is bare skin; the mouth's line runs under it.
  final face = 1 - (s.snoutStart + 1) / 2; // v where the snout starts
  fill(BatTex.head, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    var col = side > 0.62 ? mixColor(furC, bellyC, 0.6) : furC;
    if (s.furLook == 'mantle' && v > 0.7) col = mixColor(col, accent, 0.5);
    col = shadeColor(col, 1.1 - 0.3 * side);
    col = furry(col, x, y);
    // (The snout: skin, fading into the fur.)
    final k = _ramp(face + 0.06 - v, 0, 0.12);
    if (k > 0) {
      var sk = grain(rubber, shadeColor(skinC, 1.05 - 0.2 * side), x, y, 0.3);
      if (s.headKind == 'bulldog' && side > 0.3 && side < 0.9) {
        // Jowl folds.
        if (math.sin(v * 70 + side * 6) > 0.7) sk = shadeColor(sk, 0.75);
      }
      col = mixColor(col, sk, k);
      // The lips' line, underneath.
      if (side > 0.78) col = mixColor(col, _black, 0.55);
      // Nostrils at the very tip.
      if (v < 0.035 && (side - 0.16).abs() < 0.07) col = shadeColor(col, 0.35);
    }
    return col;
  });

  // The jaw: its top is the mouth inside, the rest skin and fur.
  fill(BatTex.jaw, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    if (side < 0.35) return grain(rubber, inner, x, y, 0.2);
    final col = mixColor(skinC, bellyC, v * 0.6);
    return grain(rubber, shadeColor(col, 1.05 - 0.25 * side), x, y, 0.25);
  });
  fill(BatTex.mouth, (u, v, x, y) => shadeColor(inner, 0.7));

  // Ears: the outside skin with fur at the foot; inside, the inner colour
  // with ridges (many on ribbed ears).
  fill(BatTex.earOut, (u, v, x, y) {
    // (v: 0 the tip .. 1 the foot.)
    var col = shadeColor(skinC, 0.95 + 0.1 * (1 - v));
    if (v > 0.78 && !bare) col = mixColor(col, furC, (v - 0.78) / 0.22);
    return grain(leather, col, x, y, 0.3);
  });
  final ribs = s.earKind == 'ribbed' ? 14.0 : 6.0;
  fill(BatTex.earIn, (u, v, x, y) {
    var col = mixColor(skinC, inner, 0.6);
    final edge = (u - 0.5).abs() * 2;
    if (edge > 0.78) col = skinC;
    if (math.sin(v * ribs * math.pi) > 0.72 && edge < 0.7) {
      col = shadeColor(col, 0.8);
    }
    return grain(leather, shadeColor(col, 0.95 + 0.15 * v), x, y, 0.25);
  });
  fill(
    BatTex.tragus,
    (u, v, x, y) => grain(leather, mixColor(skinC, inner, 0.35), x, y, 0.25),
  );

  // The wing membrane: u along (the root to the fingers' tips), v across
  // (1 its free trailing edge).
  fill(BatTex.membrane, (u, v, x, y) {
    var col = mem;
    switch (s.membraneLook) {
      case 'veined':
        final a = math.sin(u * 23 + math.sin(v * 9) * 1.6);
        final b = math.sin(v * 31 + u * 7);
        if (a > 0.93 || (b > 0.95 && u > 0.3)) col = shadeColor(col, 0.7);
      case 'spotted':
        final cu = (u * 7).floor(), cv = (v * 7).floor();
        final du = u * 7 - cu - 0.5, dv = v * 7 - cv - 0.5;
        if (_hash(cu, cv, 3) > 0.45 && du * du + dv * dv < 0.07) {
          col = mixColor(col, accent, 0.75);
        }
      case 'edge':
        if (v > 0.82) col = mixColor(col, accent, _ramp(v, 0.82, 0.92));
      case 'dark':
        col = mixColor(col, _black, 0.55 * _ramp(u, 0.45, 0.95));
    }
    // Fine wrinkles across the membrane.
    if (math.sin((u * 3 + v) * 60) > 0.9) col = shadeColor(col, 0.9);
    return grain(leather, shadeColor(col, 1.05 - 0.15 * v), x, y, 0.3);
  });

  // Bones (the arm and fingers), with darker knuckles at the ends.
  fill(BatTex.bone, (u, v, x, y) {
    var col = bones;
    if (u > 0.9) col = shadeColor(col, 0.75);
    col = shadeColor(col, 1.1 - 0.3 * (v - 0.5).abs() * 2);
    return grain(rubber, col, x, y, 0.2);
  });
  fill(BatTex.skin, (u, v, x, y) {
    final col = shadeColor(skinC, 1.05 - 0.3 * (v - 0.5).abs() * 2);
    return grain(rubber, col, x, y, 0.25);
  });
  fill(BatTex.nose, (u, v, x, y) {
    // (u across, v up: a fold down its middle, the edge darker.)
    var col = shadeColor(mixColor(skinC, inner, 0.4), 0.82);
    if ((u - 0.5).abs() < 0.05) col = shadeColor(col, 0.7);
    if (u < 0.1 || u > 0.9) col = shadeColor(col, 0.65);
    if (math.sin(v * 18) > 0.85) col = shadeColor(col, 0.88);
    return grain(rubber, col, x, y, 0.3);
  });
  fill(BatTex.tooth, (u, v, x, y) {
    final col = mixColor(0xFFF0EADA, _white, 0.3 * (1 - u));
    return u > 0.85 ? mixColor(col, _black, 0.15) : col;
  });
  fill(BatTex.claw, (u, v, x, y) {
    final col = mixColor(0xFF2A2420, 0xFFB8A890, 0.5 * u);
    return shadeColor(col, 1.1 - 0.3 * (v - 0.5).abs() * 2);
  });

  // Fur tufts (spikes): the fur, the belly, the markings, bare skin.
  for (final (r, col) in [
    (BatTex.spikeFur, furC),
    (BatTex.spikeBelly, bellyC),
    (BatTex.spikeAccent, accent),
    (BatTex.spikeSkin, skinC),
  ]) {
    fill(r, (u, v, x, y) {
      var k = shadeColor(col, 0.8 + 0.35 * u);
      if (s.furLook == 'frosted' && u > 0.7) k = mixColor(k, accent, 0.6);
      return k;
    });
  }

  // An eye: a dome seen from the front (centre 0.5, 0.5).
  final iris = c['eyes']!;
  fill(BatTex.eye, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    // (A wide catchlight up front and a pale lid rim, so the eye reads
    // from the front on any fur, dark or light.)
    final hi = (u - 0.4) * (u - 0.4) + (v - 0.36) * (v - 0.36) < 0.025;
    final rim = mixColor(iris, 0xFFE2DCD2, 0.75);
    int col;
    switch (s.eyeLook) {
      case 'ringed':
        col = r > 0.62
            ? rim
            : r > 0.28
            ? shadeColor(iris, 1.15 - 0.3 * r)
            : 0xFF0A0A0C;
      case 'glow':
        // (Lit from inside: even a dark iris colour burns bright.)
        final hot = shadeColor(mixColor(iris, 0xFFFFF0B0, 0.4), 1.25);
        col = r > 0.58
            ? 0xFF16120E
            : mixColor(_white, hot, math.min(1.0, 0.3 + r));
      case 'milky':
        col = r > 0.6 ? 0xFF2A2624 : mixColor(0xFFE8ECEE, iris, 0.25 + 0.2 * r);
        if (r < 0.3) col = mixColor(col, _black, 0.25);
      default:
        col = r > 0.56 ? rim : mixColor(0xFF0A0A0C, iris, 0.3 * r);
    }
    if (hi && s.eyeLook != 'glow') col = mixColor(col, _white, 0.9);
    return col;
  });
  return px;
}

double _ramp(double x, double a, double b) =>
    ((x - a) / (b - a)).clamp(0.0, 1.0);
