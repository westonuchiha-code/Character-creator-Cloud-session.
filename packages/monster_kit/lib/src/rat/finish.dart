/// The rat's finishes: materials laid over its painted page (a stitched
/// plush toy, the same toy moth-eaten and mouldy, gold leaf, tarnished
/// gold with black boils). Paint only: the shape never changes.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show mixColor, shadeColor;

/// What a texel belongs to.
enum RatSurface { coat, tuft, skin, hard, eye, eye2, other }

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

double _fbm(double x, double y, int seed) =>
    0.6 * _noise(x, y, seed) + 0.4 * _noise(x * 2.3, y * 2.3, seed + 11);

/// A sewn-on button seen from the front ([u], [v] 0..1 across the eye):
/// four holes and a cross of [thread]. [lost]: the button is gone, its
/// threads left hanging over the hole.
int _button(double u, double v, int thread, int cloth, bool lost) {
  final dx = (u - 0.5) * 2, dy = (v - 0.5) * 2;
  final r = math.sqrt(dx * dx + dy * dy);
  final cross = (dx - dy).abs() < 0.13 || (dx + dy).abs() < 0.13;
  if (lost) {
    if (r > 0.8) return shadeColor(cloth, 0.55);
    if (cross && r < 0.7 && dy > -0.2) return thread;
    return mixColor(0xFF0C080A, cloth, 0.15 * r);
  }
  if (r > 0.96) return shadeColor(cloth, 0.5);
  const button = 0xFF17131B;
  if (r > 0.8) return mixColor(button, _white, 0.28);
  if (cross && r < 0.42) return thread;
  for (final (hx, hy) in const [
    (-.24, -.24),
    (.24, -.24),
    (-.24, .24),
    (.24, .24),
  ]) {
    if ((dx - hx) * (dx - hx) + (dy - hy) * (dy - hy) < 0.012) return thread;
  }
  final glint = (dx + 0.35) * (dx + 0.35) + (dy + 0.45) * (dy + 0.45) < 0.05;
  return glint ? mixColor(button, _white, 0.6) : button;
}

/// [col] (already painted) in [finish], on [on], at page texel ([x], [y])
/// (fractions: finer pages draw the same shapes crisper); [side] 0 on the
/// part's back .. 1 underneath, [along] 0..1 along it, ([u], [v]) across
/// its place on the page. [thread] sews it, [patch] mends it.
int ratFinish(
  String finish,
  RatSurface on,
  int col,
  double x,
  double y,
  double side,
  double along,
  double u,
  double v, {
  required int thread,
  required int patch,
}) {
  if (on == RatSurface.other) return col;
  final xi = x.floor(), yi = y.floor();
  switch (finish) {
    case 'plush':
    case 'mothEaten':
      final old = finish == 'mothEaten';
      if (on == RatSurface.eye || on == RatSurface.eye2) {
        return _button(u, v, thread, 0xFF6A5A50, old && on == RatSurface.eye2);
      }
      if (on == RatSurface.hard) {
        // Felt teeth and claws: flat, a stitched edge.
        final c = mixColor(col, 0xFFF0E8D8, 0.35);
        return (xi + yi).isEven ? c : shadeColor(c, 0.9);
      }
      // Woven cloth, a nap on it.
      var c = shadeColor(col, (xi + yi).isEven ? 1.04 : 0.88);
      if (xi % 4 == 0) c = shadeColor(c, 0.93);
      if (on == RatSurface.skin) {
        c = mixColor(c, shadeColor(col, 0.9), 0.3);
      }
      if (on == RatSurface.coat) {
        // Sewn-on patches of another cloth, checked.
        const cell = 13.0;
        final px = (x / cell).floor(), py = (y / cell).floor();
        if (_hash(px, py, 71) > 0.74) {
          final fx = x / cell - px, fy = y / cell - py;
          const lo = 0.16, hi = 0.84;
          if (fx > lo && fx < hi && fy > lo && fy < hi) {
            final check = ((x / 2.5).floor() + (y / 2.5).floor()).isEven;
            c = check ? patch : mixColor(patch, _white, 0.55);
            c = shadeColor(c, 0.78 + 0.3 * (1 - side));
            final edge = math.min(
              math.min(fx - lo, hi - fx),
              math.min(fy - lo, hi - fy),
            );
            if (edge < 0.1 && ((fx + fy) * cell / 2.2).floor().isEven) {
              c = thread;
            }
          }
        }
        // Seams: down the back and along each flank, cross-stitched.
        for (final at in const [0.0, 0.63]) {
          final d = (side - at).abs();
          if (d < 0.022) c = shadeColor(c, 0.5);
          if (d < 0.1 && ((along * 16) % 1.0) < 0.28) c = thread;
        }
      }
      if (old && on != RatSurface.hard) {
        // Damp, mould, and holes the stuffing comes out of.
        c = mixColor(c, 0xFF4A4A38, 0.12);
        final mould = _fbm(x / 6 + 9, y / 6, 73);
        if (mould > 0.64 && _hash(xi, yi, 74) > 0.35) {
          c = mixColor(
            c,
            _hash(xi, yi, 75) > 0.6 ? 0xFFC8E8A0 : 0xFF5A8A58,
            0.75,
          );
        }
        if (on == RatSurface.coat || on == RatSurface.skin) {
          final hole = _fbm(x / 8, y / 8, 76);
          if (hole > 0.74) {
            c = mixColor(0xFF140C10, 0xFF3A2028, _hash(xi, yi, 77));
          } else if (hole > 0.68) {
            final puff = _noise(x / 1.6, y / 1.6, 78);
            c = mixColor(0xFFF6F2E4, 0xFFB8B0A0, puff);
          }
        }
      }
      return c;
    case 'gilt':
    case 'tarnish':
      if (on == RatSurface.eye || on == RatSurface.eye2) return col;
      // Beaten metal in the painted colour: hard lights, squares of leaf.
      final wob = _noise(x / 5, y / 5, 81);
      final l = 0.5 + 0.5 * math.cos(side * math.pi * 1.7 + wob * 1.4 - 0.5);
      var c = l < 0.55
          ? mixColor(shadeColor(col, 0.3), col, l / 0.55)
          : mixColor(col, _white, math.pow((l - 0.55) / 0.45, 2) * 0.85);
      const leaf = 8.0;
      final lx = (x / leaf).floor(), ly = (y / leaf).floor();
      c = shadeColor(c, 0.9 + 0.2 * _hash(lx, ly, 82));
      if (x / leaf - lx < 0.09 || y / leaf - ly < 0.09) c = shadeColor(c, 0.72);
      if (_hash(xi, yi, 83) > 0.96) c = mixColor(c, _white, 0.5);
      if (finish == 'tarnish') {
        final t = _fbm(x / 8 + 3, y / 8, 84) + 0.12 * side;
        if (t > 0.66) {
          c = mixColor(c, 0xFF10140F, 0.88);
        } else if (t > 0.61) {
          c = mixColor(c, 0xFF3F9C7C, 0.7);
        }
        if (on == RatSurface.coat || on == RatSurface.skin) {
          // Boils: black domes, a sore red ring round each.
          const cell = 9.0;
          final bx = (x / cell).floor(), by = (y / cell).floor();
          if (_hash(bx, by, 85) > 0.66) {
            final ox = 0.5 + 0.3 * (_hash(bx, by, 86) - 0.5);
            final oy = 0.5 + 0.3 * (_hash(bx, by, 87) - 0.5);
            final dx = x / cell - bx - ox, dy = y / cell - by - oy;
            final r = math.sqrt(dx * dx + dy * dy);
            final size = 0.16 + 0.16 * _hash(bx, by, 88);
            if (r < size) {
              c = mixColor(0xFF2A1420, 0xFF08060A, r / size);
              if ((dx + size * 0.35) * (dx + size * 0.35) +
                      (dy + size * 0.35) * (dy + size * 0.35) <
                  size * size * 0.09) {
                c = 0xFFE8E0F0;
              }
            } else if (r < size + 0.08) {
              c = mixColor(c, 0xFFC81E2D, 0.8);
            }
          }
        }
      }
      return c;
  }
  return col;
}
