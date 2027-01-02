/// The walking mushroom's finishes: materials laid over its painted page
/// (glazed porcelain, crazed and bruised; the same broken and mended with
/// gold). Paint only: the shape never changes.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show mixColor, shadeColor;

/// What a texel belongs to.
enum MushSurface { cap, part, eye }

const _white = 0xFFFFFFFF;

double _hash(int x, int y, [int seed = 0]) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

double _noise(double x, double y, int seed) {
  final x0 = x.floor(), y0 = y.floor();
  var fx = x - x0, fy = y - y0;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  final a = _hash(x0, y0, seed), b = _hash(x0 + 1, y0, seed);
  final c = _hash(x0, y0 + 1, seed), d = _hash(x0 + 1, y0 + 1, seed);
  final top = a + (b - a) * fx, bot = c + (d - c) * fx;
  return top + (bot - top) * fy;
}

/// How near (0 on it) the closest crack between cells [cell] texels wide
/// is.
double _crack(double x, double y, double cell, int seed) {
  final gx = x / cell, gy = y / cell;
  final cx = gx.floor(), cy = gy.floor();
  var f1 = 9.0, f2 = 9.0;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      final px = cx + i + _hash(cx + i, cy + j, seed);
      final py = cy + j + _hash(cx + i, cy + j, seed + 5);
      final d = math.sqrt((gx - px) * (gx - px) + (gy - py) * (gy - py));
      if (d < f1) {
        f2 = f1;
        f1 = d;
      } else if (d < f2) {
        f2 = d;
      }
    }
  }
  return f2 - f1;
}

double _luma(int c) =>
    (((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11) /
    255;

/// [col] (already painted) in [finish], on [on], at page texel ([x], [y])
/// (fractions: finer pages draw the same shapes crisper), ([u], [v])
/// across its place on the page.
int mushroomFinish(
  String finish,
  MushSurface on,
  int col,
  double x,
  double y,
  double u,
  double v,
) {
  // (See-through stays see-through; eyes stay eyes.)
  if ((col >> 24) & 255 == 0 || on == MushSurface.eye) return col;
  if (finish != 'porcelain' && finish != 'kintsugi') return col;
  final mended = finish == 'kintsugi';
  final dark = _luma(col);
  // Glazed china: what was painted shows as underglaze colour on white,
  // what was dark (a mouth, a pit) stays dark.
  var c = dark < 0.16 ? col : mixColor(col, 0xFFF6F6F2, 0.18);
  // A window's light in the glaze.
  final gx = u - 0.36, gy = v - 0.3;
  final glint = math.exp(-(gx * gx * 30 + gy * gy * 60));
  c = mixColor(c, _white, 0.55 * glint);
  if (dark >= 0.16) {
    // Bruises under the glaze: plum, yellowing at their edges.
    final b = 0.6 * _noise(x / 9, y / 9, 91) + 0.4 * _noise(x / 4, y / 4, 92);
    if (b > 0.7) {
      c = mixColor(c, 0xFF5A2E86, 0.6);
    } else if (b > 0.66) {
      c = mixColor(c, mended ? 0xFF8A5AA8 : 0xFFB8B040, 0.4);
    }
  }
  // Crazing: hairlines all over.
  if (_crack(x, y, 10, 93) < 0.03) c = mixColor(c, 0xFF6A5A5A, 0.45);
  if (mended) {
    // Broken in big pieces and joined again with gold.
    final d = _crack(x, y, on == MushSurface.cap ? 17 : 13, 94);
    if (d < 0.035) return 0xFFFFF2A8;
    if (d < 0.1) return mixColor(0xFFE8A820, 0xFFB87410, (d - 0.035) / 0.065);
    if (d < 0.14) c = shadeColor(c, 0.78);
  }
  return c;
}
