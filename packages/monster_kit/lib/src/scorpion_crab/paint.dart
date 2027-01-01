/// The scorpion / crab's texture page: one small picture holding the
/// shell, the back, the tail and its tip, the claws, the legs' three
/// segments, eyes, spines and the spiral shell, painted over the owner's
/// photo tiles (enamel on the hard shell and claws, rubber on the legs,
/// leather underneath), cut to 15-bit colour like a PS1 page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor, weaponTileGrain;

import '../elements.dart' show elementSeatGroups;
import 'spec.dart';

/// The page is laid out in texels of a 128 square (scaled up for the
/// finer looks).
const scorpionCrabPageTexels = 128.0;

abstract final class ScTex {
  static const shell = TexRect(0, 0, 64, 32);
  static const back = TexRect(0, 32, 64, 32);
  static const tail = TexRect(0, 64, 64, 16);
  static const spiral = TexRect(0, 80, 32, 32);
  static const spiralMouth = TexRect(32, 80, 16, 16);
  static const under = TexRect(48, 80, 16, 16);
  static const eye = TexRect(32, 96, 16, 16);
  static const spike = TexRect(48, 96, 16, 16);
  static const stalk = TexRect(0, 112, 32, 16);
  static const feeler = TexRect(32, 112, 32, 16);
  static const thigh = TexRect(64, 0, 64, 16);
  static const shin = TexRect(64, 16, 64, 16);
  static const foot = TexRect(64, 32, 64, 16);
  static const arm = TexRect(64, 48, 64, 16);
  static const palm = TexRect(64, 64, 64, 16);
  static const finger = TexRect(64, 80, 64, 16);
  static const tip = TexRect(64, 96, 32, 16);
  static const knob = TexRect(96, 96, 16, 16);
  static const mouth = TexRect(112, 96, 16, 16);
  static const ball = TexRect(64, 112, 16, 16);

  // (Painted only on one that has them.)
  static const weed = TexRect(80, 112, 16, 16);
  static const crystal = TexRect(96, 112, 16, 16);
  static const vent = TexRect(112, 112, 16, 16);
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
Uint32List paintScorpionCrabPage(ScorpionCrabSpec s, int scale) {
  final size = (scorpionCrabPageTexels * scale).round();
  final px = Uint32List(size * size);
  final c = s.colors;
  final enamel = photoTile('enamel'),
      leather = photoTile('leather'),
      rubber = photoTile('rubber');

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

  final shell = c['shell']!, belly = c['underside']!, pat = c['pattern']!;

  /// The shell's pattern at (u round, 0.5 the top; v front 0 to back 1);
  /// [rows] pairs of bands along it (0: one band, on a segment's plate).
  int armour(int base, double u, double v, int x, int y, {int rows = 1}) {
    final side = (u - 0.5).abs() * 2; // 0 top .. 1 underneath
    final across = (u - 0.5) * 2;
    if (side > 0.64) {
      return grain(leather, shadeColor(belly, 0.95), x, y, 0.25);
    }
    var col = base;
    switch (s.pattern) {
      case 'spots':
        final cu = (u * 12).floor(), cv = (v * 7).floor();
        final du = u * 12 - cu - 0.5, dv = v * 7 - cv - 0.5;
        final big = _hash(cu, cv, 3) > 0.45;
        if (du * du * 1.4 + dv * dv < (big ? 0.1 : 0.04)) col = pat;
      case 'speckle':
        final h = _hash(x ~/ 2, y ~/ 2, 5);
        if (h > 0.7) col = mixColor(col, pat, 0.55);
        if (h < 0.18) col = mixColor(col, _black, 0.3);
      case 'stripes':
        for (final k in const [0.0, 0.32, -0.32]) {
          if ((across - k).abs() < 0.07) col = mixColor(col, pat, 0.85);
        }
      case 'bands':
        // (A segment's plate takes one band across its back half.)
        final b = rows == 0 ? v : (v * rows * 2) % 1.0;
        if (b > 0.62) col = mixColor(col, pat, 0.7);
      case 'rim':
        if (side > 0.42) col = pat;
      case 'patches':
        final n =
            math.sin(across * 7 + v * 3) * math.cos(v * 9 - across * 2) +
            0.35 * math.sin(v * 21 + across * 5);
        if (n > 0.55) col = pat;
    }
    // Painted light: lighter on top, darker down the sides.
    col = shadeColor(col, 1.14 - 0.45 * side);
    final glint = math.exp(
      -((side - 0.18) * (side - 0.18) + (v - 0.3) * (v - 0.3)) * 30,
    );
    col = mixColor(col, _white, 0.22 * glint);
    return grain(enamel, col, x, y, 0.28);
  }

  fill(ScTex.shell, (u, v, x, y) {
    var col = armour(shell, u, v, x, y);
    // Grooves of a crab's shell regions (painted, faint).
    final side = (u - 0.5).abs() * 2;
    if (side < 0.6 && ((v - 0.5).abs() < 0.015 || (side - 0.3).abs() < 0.012)) {
      col = mixColor(col, _black, 0.18);
    }
    return col;
  });
  fill(ScTex.back, (u, v, x, y) {
    final segments = s.backKind == 'segments';
    var col = armour(shell, u, v, x, y, rows: segments ? 0 : 1);
    // A seam at each plate's back edge.
    if (segments && v > 0.86) col = mixColor(col, _black, 0.35);
    return col;
  });
  fill(ScTex.under, (u, v, x, y) {
    return grain(leather, shadeColor(belly, 0.85), x, y, 0.3);
  });
  fill(ScTex.mouth, (u, v, x, y) {
    return grain(enamel, mixColor(belly, _black, 0.3), x, y, 0.2);
  });

  // Tail segments: u along, v round (0.5 its top).
  final tail = c['tail']!, tipCol = c['tip']!;
  fill(ScTex.tail, (u, v, x, y) {
    final under = (v - 0.5).abs() * 2;
    var col = tail;
    if (s.pattern == 'bands' || s.pattern == 'stripes') {
      if ((v - 0.5).abs() < 0.08) col = mixColor(col, pat, 0.7);
    }
    if (s.pattern == 'patches' && _hash(x ~/ 3, y ~/ 3, 11) > 0.72) col = pat;
    if (u > 0.88) col = mixColor(col, _black, 0.3);
    col = shadeColor(col, 1.12 - 0.4 * under);
    return grain(enamel, col, x, y, 0.25);
  });
  fill(ScTex.tip, (u, v, x, y) {
    final under = (v - 0.5).abs() * 2;
    var col = u > 0.55
        ? mixColor(tipCol, _black, 0.35 * (u - 0.55) / 0.45)
        : tipCol;
    col = shadeColor(col, 1.12 - 0.35 * under);
    if ((v - 0.3).abs() < 0.07 && u < 0.6) col = mixColor(col, _white, 0.3);
    return grain(enamel, col, x, y, 0.2);
  });

  // Claws: arm, palm and fingers (u along, v round).
  final claw = c['claws']!, clawTip = c['clawTips']!;
  fill(ScTex.arm, (u, v, x, y) {
    final under = (v - 0.5).abs() * 2;
    var col = claw;
    if (u > 0.9) col = mixColor(col, _black, 0.25);
    col = shadeColor(col, 1.1 - 0.35 * under);
    return grain(enamel, col, x, y, 0.25);
  });
  fill(ScTex.palm, (u, v, x, y) {
    final under = (v - 0.5).abs() * 2;
    var col = claw;
    if (s.pattern == 'spots' &&
        _hash((u * 8).floor(), (v * 4).floor(), 4) > 0.6) {
      final du = (u * 8) % 1.0 - 0.5, dv = (v * 4) % 1.0 - 0.5;
      if (du * du + dv * dv < 0.08) col = pat;
    }
    col = mixColor(col, clawTip, 0.25 * math.max(0, u - 0.7) / 0.3);
    col = shadeColor(col, 1.14 - 0.4 * under);
    final glint = (v - 0.32).abs() < 0.06 && u > 0.2 && u < 0.8;
    if (glint) col = mixColor(col, _white, 0.28);
    return grain(enamel, col, x, y, 0.22);
  });
  fill(ScTex.finger, (u, v, x, y) {
    final under = (v - 0.5).abs() * 2;
    final t = ((u - 0.35) / 0.4).clamp(0.0, 1.0);
    var col = mixColor(claw, clawTip, t);
    col = shadeColor(col, 1.1 - 0.35 * under);
    return grain(enamel, col, x, y, 0.2);
  });

  // Legs: along each row (u) and round (v: 0.5 its upper side).
  final legs = c['legs']!, marks = c['legMarks']!;
  for (final (row, k) in [(ScTex.thigh, 0), (ScTex.shin, 1), (ScTex.foot, 2)]) {
    fill(row, (u, v, x, y) {
      var col = legs;
      switch (s.legMarks) {
        case 'tips':
          if (k == 2 && u > 0.45) col = marks;
        case 'bands':
          if (((u * 2 + k * 0.5) % 1.0) > 0.62) col = marks;
        case 'twoTone':
          if (k == 2 || (k == 1 && u > 0.55)) col = marks;
      }
      if (u > 0.92 && k < 2) col = mixColor(col, _black, 0.25);
      final under = (v - 0.5).abs() * 2;
      col = shadeColor(col, 1.1 - 0.35 * under);
      if (s.legType == 'hairy' && _hash(x, y, 7) > 0.78) {
        col = mixColor(col, _white, 0.3);
      }
      return grain(rubber, col, x, y, 0.25);
    });
  }
  fill(ScTex.stalk, (u, v, x, y) {
    final col = shadeColor(
      mixColor(shell, belly, 0.3),
      1.05 - 0.3 * (v - 0.5).abs() * 2,
    );
    return grain(enamel, col, x, y, 0.2);
  });
  fill(ScTex.feeler, (u, v, x, y) {
    var col = u > 0.6 ? mixColor(legs, marks, 0.6) : legs;
    if (((u * 6) % 1.0) > 0.8) col = mixColor(col, _black, 0.25);
    return grain(rubber, shadeColor(col, 1.05), x, y, 0.2);
  });
  final spines = c['spines']!;
  fill(ScTex.spike, (u, v, x, y) {
    return mixColor(spines, _white, 0.35 * u);
  });
  fill(ScTex.knob, (u, v, x, y) {
    final col = mixColor(spines, _black, 0.1 + 0.15 * v);
    return grain(enamel, col, x, y, 0.2);
  });

  final growths = elementSeatGroups(s.design);
  if (growths.contains('weed')) {
    // A strand from its root (v 0) to its tip, a paler rib down it.
    final green = mixColor(c['glow']!, 0xFF1C3A1C, 0.62);
    fill(ScTex.weed, (u, v, x, y) {
      var col = mixColor(shadeColor(green, 0.55), green, v);
      if ((u - 0.5).abs() < 0.1) col = mixColor(col, _white, 0.16);
      if (_hash(x, y ~/ 2, 13) > 0.72) col = mixColor(col, _black, 0.35);
      return col;
    });
  }
  if (s.plates == 'crystals') {
    // Up a crystal (u), each of its sides (v) its own shade.
    fill(ScTex.crystal, (u, v, x, y) {
      var col = mixColor(spines, _white, 0.1 + 0.4 * u);
      col = shadeColor(col, 0.66 + 0.5 * _hash((v * 5).floor(), 1, 17));
      if ((v * 5) % 1.0 < 0.14) col = mixColor(col, _white, 0.45);
      return col;
    });
  }
  if (s.plates == 'barnacles' || growths.contains('jet')) {
    // A barnacle: its ribbed side (outside) and its dark mouth (middle).
    final chalk = mixColor(spines, 0xFFB8B4A4, 0.45);
    fill(ScTex.vent, (u, v, x, y) {
      final dx = u - 0.5, dy = v - 0.5;
      final far = math.sqrt(dx * dx + dy * dy) * 2;
      if (far < 0.62) return shadeColor(chalk, 0.12 + 0.2 * far);
      final rib = math.sin(math.atan2(dy, dx) * 9) > 0.2 ? 0.72 : 1.0;
      return shadeColor(chalk, rib * (far < 0.78 ? 1.15 : 0.85));
    });
  }

  // The inside of a plasma ball's glass: dark, a breath of its light in it.
  if (growths.contains('globe')) {
    final deep = shadeColor(0xFF000000 | c['glow']!, 0.22);
    // (On the weed's place: nothing has both.)
    fill(ScTex.weed, (u, v, x, y) {
      final col = mixColor(deep, _black, 0.65 * (1 - (v - 0.5).abs() * 2));
      final g = weaponTileGrain('glass', x, y);
      return g < 0
          ? mixColor(col, _black, -g * 0.6)
          : mixColor(col, _white, g * 0.3);
    });
  }

  // An eye: a dome seen from the front (centre 0.5, 0.5).
  final iris = c['eyes']!;
  int eyeAt(double u, double v) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    final hi = (u - 0.36) * (u - 0.36) + (v - 0.34) * (v - 0.34) < 0.012;
    int col;
    switch (s.eyeLook) {
      case 'jewel':
        col = r > 0.72
            ? iris
            : (r > 0.58 ? mixColor(iris, _black, 0.5) : 0xFF0A0A0C);
      case 'glow':
        col = mixColor(_white, iris, math.min(1.0, 0.35 + r));
      case 'milky':
        col = mixColor(0xFFE8ECEE, iris, 0.25 + 0.2 * r);
        if (r < 0.3) col = mixColor(col, _black, 0.25);
      default:
        col = mixColor(0xFF0A0A0C, iris, 0.25 * r);
    }
    if (hi && s.eyeLook != 'glow') col = mixColor(col, _white, 0.85);
    return col;
  }

  fill(ScTex.eye, (u, v, x, y) => eyeAt(u, v));
  // A stalk eye's ball, round its lofted surface (u round, v along).
  fill(ScTex.ball, (u, v, x, y) {
    final front = (u - 0.5).abs() * 2; // 0 its front (top of the loft)
    return eyeAt(0.5 + 0.35 * front * math.cos(v * 6), 0.5 + 0.4 * (v - 0.5));
  });

  // The spiral shell: u along the coil (mouth 0 .. tip 1), v round it.
  final spiral = c['spiral']!;
  fill(ScTex.spiral, (u, v, x, y) {
    final round = (v - 0.5).abs() * 2;
    var col = spiral;
    // Growth lines across the coil, and a band along it.
    if (((u * 22) % 1.0) < 0.18) col = mixColor(col, _black, 0.15);
    if ((v - 0.3).abs() < 0.06) col = mixColor(col, pat, 0.45);
    col = shadeColor(col, 1.12 - 0.3 * round);
    return grain(enamel, col, x, y, 0.35);
  });
  fill(ScTex.spiralMouth, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2;
    return r > 0.8
        ? mixColor(spiral, _white, 0.3)
        : mixColor(belly, _black, 0.55);
  });
  return px;
}
