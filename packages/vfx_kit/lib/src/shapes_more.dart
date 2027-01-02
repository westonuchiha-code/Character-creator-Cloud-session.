// More sprite shapes (render.dart draws them through [moreFacet]): the
// pixel, the scribble, the hand, the moth and the rest of [moreShapes].
import 'dart:math' as math;

import 'effect.dart';

/// The shapes drawn here.
const moreShapes = {
  SpriteShape.square,
  SpriteShape.scrawl,
  SpriteShape.hand,
  SpriteShape.moth,
  SpriteShape.card,
  SpriteShape.thread,
  SpriteShape.drip,
  SpriteShape.crack,
  SpriteShape.eye,
  SpriteShape.cog,
  SpriteShape.web,
  SpriteShape.spiral,
  SpriteShape.bar,
  SpriteShape.blot,
  SpriteShape.sign,
  SpriteShape.bubble,
};

double _hash(double x) {
  final h = math.sin(x) * 43758.5453;
  return h - h.floorToDouble();
}

/// How far (x, y) is from the line from (ax, ay) to (bx, by).
double _seg(double x, double y, double ax, double ay, double bx, double by) {
  final ex = bx - ax, ey = by - ay;
  final l = ex * ex + ey * ey;
  final k = l <= 0
      ? 0.0
      : (((x - ax) * ex + (y - ay) * ey) / l).clamp(0.0, 1.0);
  final px = x - ax - ex * k, py = y - ay - ey * k;
  return math.sqrt(px * px + py * py);
}

/// Coverage and lighting (0 dark .. 1 lit) of one of [moreShapes], as
/// render.dart's own shaped sprites: (dx, dy) are screen offsets in
/// low-res pixels (y down), (u, v) along and across the sprite's own
/// axis, [r] its size, [lump] the particle's own number (0 .. 2 pi) and
/// [ang] its angle.
(double, double) moreFacet(
  SpriteShape s,
  double dx,
  double dy,
  double u,
  double v,
  double r,
  double lump,
  double ang,
) {
  const none = (0.0, 0.0);
  final d = math.sqrt(dx * dx + dy * dy);
  final thin = math.max(0.75, r * 0.05);
  switch (s) {
    case SpriteShape.square:
      final h = math.max(r, 0.5);
      if (dx.abs() > h || dy.abs() > h) return none;
      return (1, h >= 1.5 && dy > h - 1.2 ? 0.6 : 0.85);

    case SpriteShape.scrawl:
      if (u.abs() > r) return none;
      const strokes = 5;
      final k = (u + r) / (2 * r) * strokes;
      final i = k.floor(), f = k - i;
      double peak(int n) =>
          (n.isEven ? 1 : -1) * r * (0.45 + 0.4 * _hash(lump * 3.7 + n * 9.1));
      final a = peak(i), b = peak(i + 1);
      final slope = (b - a) / (2 * r / strokes);
      final off = (v - (a + (b - a) * f)).abs() / math.sqrt(1 + slope * slope);
      return off < thin ? (1, 0.85) : none;

    case SpriteShape.hand:
      // The arm, thinning back.
      if (u < -0.5 * r) {
        if (u < -1.45 * r) return none;
        final k = (-0.5 * r - u) / (0.95 * r);
        return v.abs() < math.max(0.7, r * (0.17 - 0.1 * k))
            ? (1, 0.7 - 0.2 * k)
            : none;
      }
      // The palm.
      final pu = (u + 0.3 * r) / (0.36 * r), pv = v / (0.36 * r);
      if (pu * pu + pv * pv < 1) return (1, 0.8);
      // Four fingers, fanned, the middle ones longest, hooked at the tip.
      for (var n = 0; n < 4; n++) {
        final i = n - 1.5;
        final tip = r * (0.98 - 0.1 * i * i);
        if (u < -0.15 * r || u > tip) continue;
        final k = (u + 0.15 * r) / (tip + 0.15 * r);
        final centre = i * r * (0.16 + 0.16 * k) - i * r * 0.09 * k * k * k;
        final w = math.max(0.7, r * 0.075 * (1 - 0.65 * k));
        if ((v - centre).abs() < w) return (1, 0.85);
      }
      // The thumb.
      final side = lump > math.pi ? 1.0 : -1.0;
      if (_seg(u, v, -0.4 * r, side * 0.25 * r, 0.02 * r, side * 0.66 * r) <
          math.max(0.7, r * 0.07)) {
        return (1, 0.85);
      }
      return none;

    case SpriteShape.moth:
      final beat = 0.22 + 0.78 * math.cos(ang).abs();
      final x = dx.abs() / (r * beat), y = dy / r;
      if (dx.abs() < 0.8 && y > -0.4 && y < 0.5) return (1, 0.45);
      if (x >= 1) return none;
      // Upper wing, then the lower.
      if (y <= 0.16 * (1 - x) && y >= -0.85 * math.pow(x, 0.55)) {
        final ex = x - 0.58, ey = y + 0.3;
        final spot = ex * ex + ey * ey;
        if (spot < 0.012) return (1, 0.3);
        if (spot < 0.04) return (1, 1.0);
        return (1, x > 0.86 ? 0.55 : 0.8);
      }
      if (x < 0.62 && y > 0 && y < 0.7 * math.sqrt(1 - x * x / 0.3844)) {
        return (1, y > 0.45 ? 0.55 : 0.7);
      }
      return none;

    case SpriteShape.card:
      final turn = math.cos(ang);
      final sq = math.max(0.1, turn.abs());
      final lean = (lump - math.pi) * 0.12;
      final cx = dx * math.cos(lean) + dy * math.sin(lean);
      final cy = -dx * math.sin(lean) + dy * math.cos(lean);
      final x = cx / (0.64 * r * sq), y = cy / r;
      if (x.abs() >= 1 || y.abs() >= 1) return none;
      final rim =
          x.abs() > 1 - math.min(0.5, 1.6 / (0.64 * r * sq)) ||
          y.abs() > 1 - math.min(0.5, 1.6 / r);
      if (rim) return (1, 1.0);
      // (Its back: a lattice; its face: plain, with a mark.)
      if (turn < 0) {
        return (1, ((cx + cy) / 2.5).floor().isEven ? 0.45 : 0.62);
      }
      return (1, x.abs() + y.abs() < 0.42 ? 0.5 : 0.9);

    case SpriteShape.thread:
      if (u > 0.45 * r || u < -1.45 * r) return none;
      final k = (0.45 * r - u) / (1.9 * r);
      final wave = 0.3 * r * k * math.sin(k * 10 + lump);
      final slope = 0.3 * k * 10 / 1.9 * math.cos(k * 10 + lump);
      return (v - wave).abs() / math.sqrt(1 + slope * slope) < thin
          ? (1, 0.9 - 0.3 * k)
          : none;

    case SpriteShape.drip:
      // A thin run from where it starts, swelling into one fat drop.
      final len = 1.4 * r, bead = math.max(1.3, 0.24 * r);
      if (dy < -0.5 || dy > len) return none;
      final by = dy - (len - bead);
      if (dx * dx + by * by < bead * bead) {
        return (1, dx < -bead * 0.2 && by < 0 ? 1.0 : 0.8);
      }
      if (dy > len - bead) return none;
      final k = ((dy - (len - 3.2 * bead)) / (2.2 * bead)).clamp(0.0, 1.0);
      final w = math.max(0.6, 0.035 * r) + (bead * 0.8 - 0.6) * k * k;
      return dx.abs() < w ? (1, 0.8) : none;

    case SpriteShape.crack:
      if (d > r * 1.2) return none;
      final arms = 5 + (lump * 1.3).floor() % 3;
      final th = math.atan2(dy, dx);
      var best = 0.0;
      for (var n = 0; n < arms; n++) {
        final a =
            lump +
            n * 2 * math.pi / arms +
            (_hash(lump * 2.3 + n * 5.7) - 0.5) * 0.7;
        final reach = r * (0.6 + 0.4 * _hash(lump * 4.1 + n * 3.3));
        final along = d * math.cos(th - a);
        if (along < 0 || along > reach) continue;
        final k = along / reach * 4;
        final i = k.floor(), f = k - i;
        double jag(int j) => j <= 0
            ? 0
            : (_hash(lump * 6.1 + n * 7.7 + j * 13.3) - 0.5) * 0.22 * r;
        final across =
            d * math.sin(th - a) - (jag(i) * (1 - f) + jag(i + 1) * f);
        final w = math.max(0.7, r * 0.025 * (1.4 - along / reach));
        if (across.abs() < w) best = math.max(best, 1.0);
        // A fork off its middle.
        final fa = a + (n.isEven ? 0.6 : -0.6);
        final ox = math.cos(a) * reach * 0.5, oy = math.sin(a) * reach * 0.5;
        if (_seg(
              dx,
              dy,
              ox,
              oy,
              ox + math.cos(fa) * reach * 0.38,
              oy + math.sin(fa) * reach * 0.38,
            ) <
            0.7) {
          best = math.max(best, 0.7);
        }
      }
      return best > 0 ? (1, best) : none;

    case SpriteShape.eye:
      if (dx.abs() >= r) return none;
      final open = math.min(1.0, 0.12 + 2.4 * math.cos(ang).abs());
      final x = dx / r;
      final lid = 0.56 * r * open * (1 - x * x);
      if (dy.abs() > lid + 1) return none;
      if (dy.abs() > lid - 0.9) return (1, 0.1);
      // (Its pupil is a hole: what is behind it shows.)
      if (d < 0.2 * r) return none;
      if (d < 0.4 * r) return (1, d > 0.34 * r ? 0.2 : 0.55);
      return (1, 1.0);

    case SpriteShape.cog:
      const teeth = 8;
      final a = math.atan2(v, u);
      final tooth = math.cos(a * teeth) > 0.1;
      if (d > r * (tooth ? 1.0 : 0.76) || d < r * 0.26) return none;
      final l = (-dx * 0.45 - dy * 0.75) / r;
      final ring = d > r * 0.6 || d < r * 0.34;
      return (1, ((ring ? 0.85 : 0.6) + 0.3 * l).clamp(0.2, 1.0));

    case SpriteShape.web:
      if (d > r) return none;
      const spokes = 6;
      final a = math.atan2(v, u);
      final between = a / (2 * math.pi / spokes);
      final f = between - between.roundToDouble();
      if ((d * math.sin(f * 2 * math.pi / spokes)).abs() < 0.7) {
        return (1, 0.95);
      }
      for (final ring in const [0.5, 0.97]) {
        // (Each stretch of a ring sags towards the middle.)
        final at = r * ring * (1 - 0.16 * math.cos(f * math.pi));
        if ((d - at).abs() < 0.7) return (1, 0.8);
      }
      return none;

    case SpriteShape.spiral:
      if (d > r) return none;
      const turns = 2.5;
      var a = math.atan2(v, u);
      if (a < 0) a += 2 * math.pi;
      final k = d / r * turns - a / (2 * math.pi);
      final off = (k - k.roundToDouble()).abs() * r / turns;
      return off < math.max(0.8, r * 0.07) ? (1, 0.55 + 0.45 * d / r) : none;

    case SpriteShape.bar:
      // (Its ends are ragged, each bar's own.)
      final left = r * (0.75 + 0.25 * _hash(lump * 3.1));
      final right = r * (0.75 + 0.25 * _hash(lump * 5.3));
      if (dx < -left || dx > right) return none;
      return dy.abs() <= math.max(0.6, r * 0.06) ? (1, 0.85) : none;

    case SpriteShape.blot:
      final a = math.atan2(dy, dx);
      final edge =
          r *
          (0.46 +
              0.3 * math.sin(2.5 * a + lump).abs() +
              0.13 * math.sin(7 * a + lump * 2));
      if (d < edge) {
        final gx = dx + 0.18 * r, gy = dy + 0.2 * r;
        return (1, gx * gx + gy * gy < 0.012 * r * r ? 1.0 : 0.8);
      }
      for (var n = 0; n < 6; n++) {
        final da = lump * 1.7 + n * 1.13 + _hash(lump + n * 3.1) * 0.8;
        final dr = r * (0.98 + 0.3 * _hash(lump * 2.9 + n * 4.3));
        final ex = dx - math.cos(da) * dr, ey = dy - math.sin(da) * dr;
        final size = math.max(0.7, r * (0.06 + 0.08 * _hash(lump + n * 8.9)));
        if (ex * ex + ey * ey < size * size) return (1, 0.8);
      }
      return none;

    case SpriteShape.sign:
      final g = 0.78 * r;
      if (dx.abs() > g + 1 || dy.abs() > g + 1) return none;
      final w = math.max(0.75, r * 0.09);
      var n = 0, on = false;
      bool stroke(int ax, int ay, int bx, int by, double chance) {
        n++;
        if (_hash(lump * 7.3 + n * 11.7) > chance) return false;
        return _seg(dx, dy, ax * g, ay * g, bx * g, by * g) < w;
      }
      for (var y = -1; y <= 1; y++) {
        for (var x = -1; x < 1; x++) {
          on = stroke(x, y, x + 1, y, 0.42) || on;
          on = stroke(y, x, y, x + 1, 0.42) || on;
        }
      }
      on = stroke(-1, -1, 1, 1, 0.25) || on;
      on = stroke(-1, 1, 1, -1, 0.25) || on;
      on = stroke(0, -1, 0, 1, 0.3) || on;
      return on ? (1, 0.9) : none;

    case SpriteShape.bubble:
      if (d > r) return none;
      if (r < 3.2) return (1, d < r * 0.5 ? 1.0 : 0.85);
      if (d > r - math.max(1.0, r * 0.06)) return (1, 0.9);
      // (A glint up on its left, a fainter one down on its right.)
      final gx = dx + 0.45 * r, gy = dy + 0.45 * r;
      if (gx * gx + gy * gy < 0.02 * r * r) return (1, 1.0);
      final hx = dx - 0.5 * r, hy = dy - 0.5 * r;
      if (hx * hx + hy * hy < 0.006 * r * r) return (0.7, 1.0);
      return (0.16, 0.9);

    default:
      return none;
  }
}
