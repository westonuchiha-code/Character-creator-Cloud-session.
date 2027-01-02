/// The spider's finishes: materials laid over its painted page (blown
/// glass, rust and verdigris, an oil film, obsidian with magma seams, old
/// bone). Paint only: the shape never changes.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show mixColor, shadeColor;

/// What a texel belongs to.
enum SpiderSurface { shell, abdomen, leg, eye, fan, other }

const _white = 0xFFFFFFFF;

double _hash(int x, int y, [int seed = 0]) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

/// Smooth noise 0..1.
double _noise(double x, double y, int seed) {
  final x0 = x.floor(), y0 = y.floor();
  var fx = x - x0, fy = y - y0;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  final a = _hash(x0, y0, seed), b = _hash(x0 + 1, y0, seed);
  final c = _hash(x0, y0 + 1, seed), d = _hash(x0 + 1, y0 + 1, seed);
  return a + (b - a) * fx + (c + (d - c) * fx - a - (b - a) * fx) * fy;
}

double _fbm(double x, double y, int seed) =>
    0.6 * _noise(x, y, seed) + 0.4 * _noise(x * 2.3, y * 2.3, seed + 11);

/// How near (0 on it .. 1 far) the closest crack between cells [cell]
/// texels wide is.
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

int _hue(double h) {
  h = (h % 1.0) * 6;
  final k = h.floor(), f = h - k;
  int c(double r, double g, double b) =>
      0xFF000000 |
      ((r * 255).round() << 16) |
      ((g * 255).round() << 8) |
      (b * 255).round();
  return switch (k) {
    0 => c(1, f, 0),
    1 => c(1 - f, 1, 0),
    2 => c(0, 1, f),
    3 => c(0, 1 - f, 1),
    4 => c(f, 0, 1),
    _ => c(1, 0, 1 - f),
  };
}

double _luma(int c) =>
    (((c >> 16) & 255) * 0.3 + ((c >> 8) & 255) * 0.59 + (c & 255) * 0.11) /
    255;

/// [col] (already painted) in [finish], on [on], at page texel ([x], [y])
/// (fractions: finer pages draw the same shapes crisper); [side] 0 on the
/// part's lit top .. 1 underneath, [along] 0..1 along it.
int spiderFinish(
  String finish,
  SpiderSurface on,
  int col,
  double x,
  double y,
  double side,
  double along,
) {
  if (on == SpiderSurface.eye) return col;
  switch (finish) {
    case 'glass':
      // Blown glass: deep at the edges, a long window light, bubbles.
      var c = col;
      c = mixColor(c, shadeColor(col, 0.45), (side * side).clamp(0, 1) * 0.75);
      final streak = math.exp(-(side - 0.3) * (side - 0.3) * 70);
      final window = on == SpiderSurface.leg
          ? streak * 0.75
          : streak * (0.35 + 0.65 * math.sin(along * math.pi)) * 0.6;
      c = mixColor(c, _white, window);
      if (on != SpiderSurface.leg) {
        final bx = (x / 5).floor(), by = (y / 5).floor();
        if (_hash(bx, by, 21) > 0.7) {
          final dx = x / 5 - bx - 0.5, dy = y / 5 - by - 0.5;
          final r = math.sqrt(dx * dx + dy * dy);
          if (r < 0.3 && r > 0.18) c = mixColor(c, _white, 0.45);
          if (r < 0.18) c = shadeColor(c, 0.9);
        }
        // A thin bright rim just before the dark edge.
        if ((side - 0.66).abs() < 0.03) c = mixColor(c, _white, 0.3);
      }
      return c;
    case 'rust':
      // Old iron: scabs of rust, verdigris in the hollows, pits.
      final n = _fbm(x / 7, y / 7, 31);
      final m = _fbm(x / 9 + 40, y / 9, 32);
      var c = mixColor(shadeColor(col, 0.7), 0xFF3A302C, 0.35);
      if (n > 0.52) {
        final t = ((n - 0.52) / 0.2).clamp(0.0, 1.0);
        final rust = mixColor(0xFF7A2E10, 0xFFE07A22, _noise(x / 2, y / 2, 33));
        c = mixColor(c, rust, 0.55 + 0.45 * t);
        if (_hash(x.floor(), y.floor(), 34) > 0.9) c = shadeColor(c, 0.55);
      } else if (m + 0.25 * side > 0.62) {
        final v = mixColor(0xFF2E9C88, 0xFFA8F0D8, _noise(x / 3, y / 3, 35));
        c = mixColor(c, v, 0.85);
      } else if (_hash(x.floor(), y.floor(), 36) > 0.93) {
        c = mixColor(c, _white, 0.3);
      }
      return c;
    case 'oil':
      // A film of oil on black water: slow bands of every colour.
      final swirl = _fbm(x / 11, y / 11, 41);
      final phase = x * 0.035 + y * 0.05 + swirl * 2.6;
      final film = _hue(phase);
      final base = mixColor(shadeColor(col, 0.3), 0xFF08060E, 0.55);
      final band = 0.5 + 0.5 * math.sin(phase * math.pi * 6);
      if (on == SpiderSurface.leg) {
        // (Thin legs would vanish black: they are all film, bright, and
        // white-hot at each joint.)
        final joint = math.min(along, 1 - along);
        if (joint < 0.1) return mixColor(film, _white, 0.85);
        return mixColor(film, _white, 0.2 + 0.25 * band);
      }
      var c = mixColor(
        base,
        mixColor(film, _white, 0.15),
        (0.5 + 0.4 * band) * (1 - 0.4 * side),
      );
      // What was painted pale (markings) stays as a brighter film.
      final pale = _luma(col);
      if (pale > 0.6) c = mixColor(c, mixColor(film, _white, 0.5), 0.5);
      final glint = math.exp(-(side - 0.25) * (side - 0.25) * 90);
      return mixColor(c, _white, 0.35 * glint);
    case 'magma':
      // Obsidian: black glass, cracked, fire in the cracks.
      final d = _crack(x, y, on == SpiderSurface.leg ? 9 : 8, 51);
      var c = mixColor(shadeColor(col, 0.2), 0xFF0A0910, 0.55);
      final glint = math.exp(-(side - 0.22) * (side - 0.22) * 120);
      c = mixColor(c, 0xFFB0B8E0, 0.4 * glint);
      if (_hash(x.floor(), y.floor(), 52) > 0.95) c = mixColor(c, _white, 0.25);
      if (d < 0.05) return 0xFFFFE890;
      if (d < 0.11) return 0xFFFF8A1C;
      if (d < 0.2) return mixColor(0xFFC8300C, c, (d - 0.11) / 0.09);
      return c;
    case 'bone':
      // Old bone: chalky, yellowed in the hollows, hairline cracks.
      final pale = _luma(col);
      var c = mixColor(0xFFF2EBD8, col, pale < 0.3 ? 0.88 : 0.12);
      if (pale >= 0.3) {
        c = mixColor(c, 0xFFB89A62, 0.55 * side * side);
        c = shadeColor(c, 0.92 + 0.12 * _noise(x / 2, y / 2, 61));
        if (_crack(x, y, 11, 62) < 0.035) c = mixColor(c, 0xFF4A3A2A, 0.7);
        if (_hash(x.floor(), y.floor(), 63) > 0.94) c = shadeColor(c, 0.8);
      }
      return c;
  }
  return col;
}
