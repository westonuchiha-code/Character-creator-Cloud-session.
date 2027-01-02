/// The spider's texture page: one small picture holding the front
/// section, the abdomen and its pattern, the legs' three segments, jaws,
/// feelers, the eyes and the fan, painted over the owner's photo tiles
/// (enamel on the hard shell, leather on the abdomen, rubber on legs),
/// cut to 15-bit colour like a PS1 page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor;

import 'finish.dart';
import 'spec.dart';

/// The page is laid out in texels of a 128 square (scaled up for the
/// finer looks).
const spiderPageTexels = 128.0;

abstract final class SpiderTex {
  static const carapace = TexRect(0, 0, 64, 32);
  static const abdomen = TexRect(0, 32, 64, 64);
  static const thigh = TexRect(64, 0, 64, 16);
  static const shin = TexRect(64, 16, 64, 16);
  static const foot = TexRect(64, 32, 64, 16);
  static const jaw = TexRect(64, 48, 32, 16);
  static const palp = TexRect(96, 48, 32, 16);
  static const eye = TexRect(64, 64, 16, 16);
  static const under = TexRect(80, 64, 16, 16);
  static const hair = TexRect(96, 64, 16, 16);
  static const fanTop = TexRect(64, 96, 32, 32);
  static const fanUnder = TexRect(96, 96, 32, 32);
  static const spike = TexRect(112, 64, 16, 16);
  static const turret = TexRect(0, 96, 32, 32);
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
Uint32List paintSpiderPage(SpiderSpec s, int scale) {
  final size = (spiderPageTexels * scale).round();
  final px = Uint32List(size * size);
  final c = s.colors;
  final enamel = photoTile('enamel'),
      leather = photoTile('leather'),
      rubber = photoTile('rubber');

  // Fills [r] with f(u, v, x, y): u, v 0..1 across it, x, y whole texels
  // (of the 128 page) for the grain.
  // A finish ([on]: what the rows are; [round]: whether u goes round the
  // part, as on the bodies, or v, as on the legs) is laid over it.
  final finish = s.finish;
  void fill(
    TexRect r,
    int Function(double u, double v, int x, int y) f, [
    SpiderSurface on = SpiderSurface.other,
    bool round = true,
  ]) {
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, v = (j + 0.5) / h;
        final tx = ((i + 0.5) / scale).floor() + r.x.toInt();
        final ty = ((j + 0.5) / scale).floor() + r.y.toInt();
        var col = f(u, v, tx, ty);
        if (finish != 'none') {
          col = spiderFinish(
            finish,
            on,
            col,
            r.x + u * r.w,
            r.y + v * r.h,
            ((round ? u : v) - 0.5).abs() * 2,
            round ? v : u,
          );
        }
        px[(y0 + j) * size + x0 + i] = _to15(col);
      }
    }
  }

  int grain(PhotoTile? t, int col, int x, int y, double gain) =>
      t == null ? col : t.texel(col, x, y, gain: gain);

  final fuzzy = s.hair == 'fuzzy' || s.hair == 'shaggy';
  int hairy(int col, int x, int y) {
    if (!fuzzy) return col;
    final h = _hash(x, y, 7);
    if (h > 0.82) return mixColor(col, _white, 0.28);
    if (h < 0.12) return shadeColor(col, 0.78);
    return col;
  }

  // The front section. u round it (0.5 the top), v front (0) to back.
  final shell = c['carapace']!;
  final sternum = mixColor(shell, c['legs']!, 0.4);
  fill(SpiderTex.carapace, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2; // 0 top .. 1 underneath
    if (side > 0.62) {
      return grain(enamel, shadeColor(sternum, 0.8), x, y, 0.25);
    }
    var col = shell;
    switch (s.carapaceMark) {
      case 'eyePatch':
        if (v < 0.32 && side < 0.45) col = mixColor(col, _black, 0.72);
      case 'stripes':
        if ((side - 0.18).abs() < 0.07) col = c['pattern']!;
      case 'violin':
        final w = 0.06 + 0.06 * math.sin(v * math.pi * 1.6).abs();
        if (v > 0.12 && v < 0.65 && side < w) {
          col = mixColor(col, _black, 0.6);
        }
      case 'rim':
        if (side > 0.32 && side < 0.45) col = c['pattern']!;
      case 'rays':
        final dx = (u - 0.5) * 4, dy = v - 0.55;
        final ang = math.atan2(dy, dx);
        if (math.sin(ang * 8).abs() > 0.82 && dx * dx + dy * dy > 0.02) {
          col = mixColor(col, _black, 0.45);
        }
        if (dx * dx + dy * dy < 0.008) col = mixColor(col, _black, 0.6);
    }
    // Painted light: lighter on top, darker down the sides.
    col = shadeColor(col, 1.12 - 0.45 * side);
    return hairy(grain(enamel, col, x, y, 0.3), x, y);
  }, SpiderSurface.shell);
  fill(
    SpiderTex.turret,
    (u, v, x, y) => grain(enamel, shell, x, y, 0.3),
    SpiderSurface.shell,
  );

  // The abdomen, round (u, 0.5 its top) and along (v front to back).
  final belly = c['abdomen']!, pat = c['pattern']!;
  fill(SpiderTex.abdomen, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    final across = (u - 0.5) * 2; // -1 .. 1 across the top
    var col = belly;
    var mark = false;
    switch (s.pattern) {
      case 'spots':
        final rows = 7.0, cols = 10.0;
        final cu = (u * cols).floor(), cv = (v * rows).floor();
        final du = u * cols - cu - 0.5, dv = v * rows - cv - 0.5;
        final big = _hash(cu, cv, 3) > 0.4;
        if (side < 0.75 && du * du * 1.6 + dv * dv < (big ? 0.11 : 0.05)) {
          mark = true;
        }
      case 'zigzag':
        final bar = (v * 6 + 0.25 * math.sin(across * 12)).floor();
        if (side < 0.82 && bar.isOdd && v > 0.12 && v < 0.92) mark = true;
        if (side < 0.06) col = mixColor(col, _black, 0.5);
      case 'bands':
        if (((v * 7) % 1.0) < 0.42 && v > 0.08) mark = true;
      case 'mirror':
        if (side < 0.8 && v > 0.06 && v < 0.94) {
          final gu = u * 11 + (v * 8).floor() * 0.5, gv = v * 8;
          final eu = gu % 1.0, ev = gv % 1.0;
          if (eu > 0.1 && ev > 0.12) {
            final hi = _hash(gu.floor(), gv.floor(), 9);
            col = mixColor(pat, _white, 0.15 + 0.5 * hi * (1 - side));
            if (eu < 0.3 && ev < 0.35) col = mixColor(col, _white, 0.6);
            return grain(rubber, col, x, y, 0.1);
          }
          col = mixColor(belly, _black, 0.25);
        }
      case 'stripe':
        if (side < 0.12 && v > 0.08 && v < 0.85) mark = true;
        if ((side - 0.16).abs() < 0.03 && v < 0.8) {
          col = mixColor(col, _black, 0.4);
        }
      case 'filigree':
        for (var k = 0; k < 3; k++) {
          final cx = 0.16 + 0.18 * k + 0.07 * math.sin(v * 9 + k * 1.7);
          if ((across.abs() - cx).abs() < 0.035 && v > 0.15 && v < 0.85) {
            mark = true;
          }
        }
        if (side < 0.04 && v > 0.1 && v < 0.6) mark = true;
      case 'speckle':
        if (_hash(x, y, 5) > 0.72 && side < 0.85) mark = true;
      case 'blocks':
        final bu = (across * 3).floor(), bv = (v * 4).floor();
        final eu = (across * 3) % 1.0, ev = (v * 4) % 1.0;
        if (side < 0.85 && eu > 0.14 && ev > 0.14 && (bu + bv).isEven) {
          mark = true;
        } else if (side < 0.85 && (eu < 0.14 || ev < 0.14)) {
          col = mixColor(col, _black, 0.55);
        }
      case 'hourglass':
        final under = 1 - side; // 0 at the very bottom
        final w = 0.08 + 0.18 * (v - 0.5).abs() * 2;
        if (side > 0.7 && under < w && v > 0.2 && v < 0.8) mark = true;
        final dv = v - 0.82, du = across;
        if (dv * dv + du * du * 0.4 < 0.004) mark = true;
      case 'folium':
        final edge = 0.32 + 0.1 * math.sin(v * 18) - 0.2 * v;
        if (side < edge && v > 0.18) col = mixColor(col, _black, 0.3);
        if (side < edge - 0.05 && v > 0.2) col = mixColor(belly, pat, 0.25);
        // (A few pale spots down the front, as the garden spiders have.)
        for (final (sv, su) in const [
          (0.12, 0.0),
          (0.2, 0.0),
          (0.28, 0.0),
          (0.2, 0.09),
          (0.2, -0.09),
        ]) {
          final dv = v - sv, du = across - su;
          if (dv * dv + du * du * 0.5 < 0.0012) mark = true;
        }
    }
    if (mark) col = pat;
    // Underneath: a little darker; painted light on top.
    if (side > 0.82 && s.pattern != 'hourglass') {
      col = mixColor(col, _black, 0.2);
    }
    col = shadeColor(col, 1.14 - 0.42 * side);
    final glint = math.exp(
      -((side - 0.15) * (side - 0.15) + (v - 0.3) * (v - 0.3)) * 40,
    );
    if (s.hair == 'smooth' || s.hair == 'bristly') {
      col = mixColor(col, _white, 0.35 * glint);
    }
    return hairy(grain(leather, col, x, y, 0.32), x, y);
  }, SpiderSurface.abdomen);

  // Legs: along each row (u) and round (v: 0.5 its upper side).
  final legs = c['legs']!, marks = c['legMarks']!;
  for (final (row, k) in [
    (SpiderTex.thigh, 0),
    (SpiderTex.shin, 1),
    (SpiderTex.foot, 2),
  ]) {
    fill(
      row,
      (u, v, x, y) {
        var col = legs;
        switch (s.legMarks) {
          case 'rings':
            if (u > 0.82) col = marks;
          case 'tips':
            if (k == 2 && u > 0.3) col = marks;
            if (k == 1 && u > 0.88) col = marks;
          case 'bands':
            if (((u * 3 + k * 0.5) % 1.0) > 0.6) col = marks;
          case 'twoTone':
            if (k == 2 || (k == 1 && u > 0.55)) col = marks;
        }
        final under = (v - 0.5).abs() * 2;
        col = shadeColor(col, 1.1 - 0.35 * under);
        return hairy(grain(rubber, col, x, y, 0.25), x, y);
      },
      SpiderSurface.leg,
      false,
    );
  }
  final jaws = c['jaws']!;
  fill(
    SpiderTex.jaw,
    (u, v, x, y) {
      var col = u > 0.7 ? mixColor(jaws, _black, 0.55) : jaws;
      col = shadeColor(col, 1.1 - 0.3 * (v - 0.5).abs() * 2);
      final glint = (v - 0.3).abs() < 0.08 && u < 0.7;
      return grain(enamel, glint ? mixColor(col, _white, 0.3) : col, x, y, 0.2);
    },
    SpiderSurface.shell,
    false,
  );
  fill(
    SpiderTex.palp,
    (u, v, x, y) {
      final col = u > 0.75 ? mixColor(legs, marks, 0.6) : legs;
      return hairy(grain(rubber, shadeColor(col, 1.05), x, y, 0.25), x, y);
    },
    SpiderSurface.leg,
    false,
  );
  fill(
    SpiderTex.under,
    (u, v, x, y) => grain(leather, shadeColor(sternum, 0.7), x, y, 0.3),
  );
  fill(SpiderTex.hair, (u, v, x, y) => mixColor(legs, _white, 0.2));
  fill(SpiderTex.spike, (u, v, x, y) {
    final base = s.hair == 'bristly'
        ? shadeColor(marks, 0.8)
        : mixColor(legs, _white, 0.25);
    return mixColor(base, _white, 0.4 * u);
  });

  // An eye: a dome seen from the front (centre 0.5, 0.5).
  final iris = c['eyes']!;
  fill(SpiderTex.eye, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final r = math.sqrt(dx * dx + dy * dy) * 2; // 0 middle .. 1 rim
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
  }, SpiderSurface.eye);

  // The fan: rings round its hinge (u across, v out from it).
  final shimmer = c['shimmer']!;
  fill(SpiderTex.fanTop, (u, v, x, y) {
    final dx = (u - 0.5) * 2, r = math.sqrt(dx * dx + v * v);
    if (r > 0.88) return mixColor(belly, _black, 0.3);
    if (r < 0.22) return mixColor(pat, _black, 0.2);
    final band = (r * 5).floor().isEven;
    var col = band ? shimmer : mixColor(shimmer, pat, 0.55);
    if (dx.abs() < 0.08 && r < 0.7) col = mixColor(belly, _black, 0.6);
    return mixColor(col, _white, 0.18 * (1 - r));
  }, SpiderSurface.fan);
  fill(
    SpiderTex.fanUnder,
    (u, v, x, y) => grain(leather, shadeColor(belly, 0.7), x, y, 0.3),
  );
  return px;
}
