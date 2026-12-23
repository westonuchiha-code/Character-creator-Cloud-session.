// Smooth drawing for the HUD styles that are not pixel art: shapes with
// soft edges, see-through fills, light that adds up (glow), blur, and
// lettering made of strokes whose weight, width, lean and roundness are
// a style's own. Colours are ARGB; angles are degrees clockwise on
// screen, 0 pointing right.
import 'dart:math' as math;
import 'dart:typed_data';

import 'piece.dart';

/// The colour at a point.
typedef Paint = int Function(double x, double y);

Paint solid(int c) =>
    (x, y) => c;

int lerpColour(int a, int b, double t) {
  int ch(int s) =>
      (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t).round();
  return (ch(24) << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

/// [c] with its opacity times [a].
int faded(int c, double a) =>
    ((((c >>> 24) & 255) * a).round().clamp(0, 255) << 24) | (c & 0xFFFFFF);

/// From [c0] at [y0] down to [c1] at [y1].
Paint vGrad(double y0, int c0, double y1, int c1) =>
    (x, y) => lerpColour(c0, c1, ((y - y0) / (y1 - y0)).clamp(0.0, 1.0));

/// From [c0] at [x0] across to [c1] at [x1].
Paint hGrad(double x0, int c0, double x1, int c1) =>
    (x, y) => lerpColour(c0, c1, ((x - x0) / (x1 - x0)).clamp(0.0, 1.0));

/// Several colours down from [y0] to [y1], evenly.
Paint vBands(double y0, double y1, List<int> c) => (x, y) {
  final t = ((y - y0) / (y1 - y0)).clamp(0.0, 0.9999) * (c.length - 1);
  return lerpColour(c[t.floor()], c[t.floor() + 1], t - t.floor());
};

/// A picture with soft edges: red, green, blue (times opacity) and
/// opacity, each 0 to 1.
class Vg {
  Vg(this.w, this.h) : d = Float32List(w * h * 4);
  final int w, h;
  final Float32List d;

  /// Fills where [sdf] (the distance to the shape's edge, negative
  /// inside) says, within the box given. [add]: as light, on top.
  /// [soft]: the edge fades over that many dots.
  void shape(
    double x0,
    double y0,
    double x1,
    double y1,
    double Function(double x, double y) sdf,
    Paint p, {
    double alpha = 1,
    bool add = false,
    double soft = 1,
  }) {
    final ax = math.max(0, (x0 - soft).floor());
    final ay = math.max(0, (y0 - soft).floor());
    final bx = math.min(w - 1, (x1 + soft).ceil());
    final by = math.min(h - 1, (y1 + soft).ceil());
    for (var y = ay; y <= by; y++) {
      for (var x = ax; x <= bx; x++) {
        final cov = (0.5 - sdf(x + 0.5, y + 0.5) / soft).clamp(0.0, 1.0);
        if (cov <= 0) continue;
        final c = p(x + 0.5, y + 0.5);
        final a = ((c >>> 24) & 255) / 255 * cov * alpha;
        if (a <= 0) continue;
        final i = (y * w + x) * 4;
        final r = ((c >> 16) & 255) / 255 * a;
        final g = ((c >> 8) & 255) / 255 * a;
        final b = (c & 255) / 255 * a;
        if (add) {
          d[i] += r;
          d[i + 1] += g;
          d[i + 2] += b;
        } else {
          final k = 1 - a;
          d[i] = r + d[i] * k;
          d[i + 1] = g + d[i + 1] * k;
          d[i + 2] = b + d[i + 2] * k;
          d[i + 3] = a + d[i + 3] * k;
        }
      }
    }
  }

  void rect(
    double x,
    double y,
    double rw,
    double rh,
    Paint p, {
    double r = 0,
    double alpha = 1,
    bool add = false,
    double soft = 1,
  }) {
    final cx = x + rw / 2, cy = y + rh / 2;
    shape(
      x,
      y,
      x + rw,
      y + rh,
      (px, py) {
        final qx = (px - cx).abs() - rw / 2 + r,
            qy = (py - cy).abs() - rh / 2 + r;
        final ox = math.max(qx, 0.0), oy = math.max(qy, 0.0);
        return math.sqrt(ox * ox + oy * oy) +
            math.min(math.max(qx, qy), 0.0) -
            r;
      },
      p,
      alpha: alpha,
      add: add,
      soft: soft,
    );
  }

  /// A filled outline of x, y pairs.
  void poly(
    List<double> pts,
    Paint p, {
    double alpha = 1,
    bool add = false,
    double soft = 1,
    double grow = 0,
  }) {
    final n = pts.length ~/ 2;
    var x0 = pts[0], x1 = pts[0], y0 = pts[1], y1 = pts[1];
    for (var i = 1; i < n; i++) {
      x0 = math.min(x0, pts[i * 2]);
      x1 = math.max(x1, pts[i * 2]);
      y0 = math.min(y0, pts[i * 2 + 1]);
      y1 = math.max(y1, pts[i * 2 + 1]);
    }
    shape(
      x0 - grow,
      y0 - grow,
      x1 + grow,
      y1 + grow,
      (px, py) {
        var best = double.infinity;
        var inside = false;
        for (var i = 0, j = n - 1; i < n; j = i++) {
          final ax = pts[i * 2], ay = pts[i * 2 + 1];
          final bx = pts[j * 2], by = pts[j * 2 + 1];
          best = math.min(best, _segDist(px, py, ax, ay, bx, by));
          if ((ay > py) != (by > py) &&
              px < (bx - ax) * (py - ay) / (by - ay) + ax) {
            inside = !inside;
          }
        }
        return (inside ? -best : best) - grow;
      },
      p,
      alpha: alpha,
      add: add,
      soft: soft,
    );
  }

  /// A line through x, y pairs, [width] thick; ends round, or cut
  /// [square].
  void stroke(
    List<double> pts,
    double width,
    Paint p, {
    bool square = false,
    bool closed = false,
    double alpha = 1,
    bool add = false,
    double soft = 1,
  }) {
    final n = pts.length ~/ 2;
    if (n == 0) return;
    final hw = width / 2;
    var x0 = pts[0], x1 = pts[0], y0 = pts[1], y1 = pts[1];
    for (var i = 1; i < n; i++) {
      x0 = math.min(x0, pts[i * 2]);
      x1 = math.max(x1, pts[i * 2]);
      y0 = math.min(y0, pts[i * 2 + 1]);
      y1 = math.max(y1, pts[i * 2 + 1]);
    }
    final segs = closed ? n : n - 1;
    // Cut square: the two ends and every sharp corner; a gentle bend
    // (part of a curve) is joined round, or it would bristle.
    final sharp = List<bool>.filled(n, true);
    if (square) {
      for (var i = 0; i < n; i++) {
        if (!closed && (i == 0 || i == n - 1)) continue;
        final h = (i - 1 + n) % n, j = (i + 1) % n;
        final ax = pts[i * 2] - pts[h * 2],
            ay = pts[i * 2 + 1] - pts[h * 2 + 1];
        final bx = pts[j * 2] - pts[i * 2],
            by = pts[j * 2 + 1] - pts[i * 2 + 1];
        final la = math.sqrt(ax * ax + ay * ay),
            lb = math.sqrt(bx * bx + by * by);
        if (la < 1e-6 || lb < 1e-6) continue;
        final turn = (ax * bx + ay * by) / (la * lb);
        sharp[i] = turn < 0.64 && turn > -0.2;
      }
    }
    shape(
      x0 - hw * 1.5,
      y0 - hw * 1.5,
      x1 + hw * 1.5,
      y1 + hw * 1.5,
      (px, py) {
        var best = double.infinity;
        for (var i = 0; i < math.max(segs, 1); i++) {
          final j = (i + 1) % n;
          final ax = pts[i * 2], ay = pts[i * 2 + 1];
          final bx = pts[j * 2], by = pts[j * 2 + 1];
          if (!square) {
            best = math.min(best, _segDist(px, py, ax, ay, bx, by) - hw);
          } else {
            var ux = bx - ax, uy = by - ay;
            final len = math.sqrt(ux * ux + uy * uy);
            if (len < 1e-6) {
              ux = 1;
              uy = 0;
            } else {
              ux /= len;
              uy /= len;
            }
            final a = (px - ax) * ux + (py - ay) * uy;
            final b = ((py - ay) * ux - (px - ax) * uy).abs();
            final double d;
            if (a < 0 && !sharp[i]) {
              d = math.sqrt(a * a + b * b) - hw;
            } else if (a > len && !sharp[j]) {
              d = math.sqrt((a - len) * (a - len) + b * b) - hw;
            } else {
              d = math.max(b - hw, math.max(-a - hw, a - len - hw));
            }
            best = math.min(best, d);
          }
        }
        return best;
      },
      p,
      alpha: alpha,
      add: add,
      soft: soft,
    );
  }

  void disc(
    double cx,
    double cy,
    double r,
    Paint p, {
    double alpha = 1,
    bool add = false,
    double soft = 1,
  }) => shape(
    cx - r,
    cy - r,
    cx + r,
    cy + r,
    (px, py) => math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy)) - r,
    p,
    alpha: alpha,
    add: add,
    soft: soft,
  );

  /// A band [width] wide on the circle of radius [r], from angle [a0]
  /// clockwise to [a1] (degrees); the whole ring by default.
  void arc(
    double cx,
    double cy,
    double r,
    double width,
    Paint p, {
    double a0 = 0,
    double a1 = 360,
    double alpha = 1,
    bool add = false,
    double soft = 1,
  }) {
    final hw = width / 2, whole = a1 - a0 >= 360;
    shape(
      cx - r - hw,
      cy - r - hw,
      cx + r + hw,
      cy + r + hw,
      (px, py) {
        final dx = px - cx, dy = py - cy;
        final rr = math.sqrt(dx * dx + dy * dy);
        final band = (rr - r).abs() - hw;
        if (whole) return band;
        final a = (math.atan2(dy, dx) * 180 / math.pi - a0) % 360;
        final span = a1 - a0;
        final inAng = a <= span
            ? -math.min(a, span - a)
            : math.min(a - span, 360 - a);
        return math.max(band, inAng * math.pi / 180 * rr);
      },
      p,
      alpha: alpha,
      add: add,
      soft: soft,
    );
  }

  /// A copy blurred about [radius] dots.
  Vg blurred(double radius) {
    final o = Vg(w, h)..d.setAll(0, d);
    final r = math.max(1, (radius / 1.7).round());
    final tmp = Float32List(d.length);
    for (var pass = 0; pass < 3; pass++) {
      _box(o.d, tmp, w, h, r, true);
      _box(tmp, o.d, w, h, r, false);
    }
    return o;
  }

  static void _box(
    Float32List src,
    Float32List dst,
    int w,
    int h,
    int r,
    bool across,
  ) {
    final n = across ? w : h, lines = across ? h : w;
    final step = across ? 4 : w * 4;
    final k = 1 / (2 * r + 1);
    for (var line = 0; line < lines; line++) {
      final base = across ? line * w * 4 : line * 4;
      for (var c = 0; c < 4; c++) {
        var sum = 0.0;
        for (var i = -r; i <= r; i++) {
          sum += src[base + i.clamp(0, n - 1) * step + c];
        }
        for (var i = 0; i < n; i++) {
          dst[base + i * step + c] = sum * k;
          sum +=
              src[base + (i + r + 1).clamp(0, n - 1) * step + c] -
              src[base + (i - r).clamp(0, n - 1) * step + c];
        }
      }
    }
  }

  /// Lays [top] over this, [opacity] see-through.
  void over(Vg top, {double opacity = 1}) {
    for (var i = 0; i < d.length; i += 4) {
      final a = top.d[i + 3] * opacity;
      if (a <= 0 && top.d[i] <= 0 && top.d[i + 1] <= 0 && top.d[i + 2] <= 0) {
        continue;
      }
      final k = 1 - a;
      d[i] = top.d[i] * opacity + d[i] * k;
      d[i + 1] = top.d[i + 1] * opacity + d[i + 1] * k;
      d[i + 2] = top.d[i + 2] * opacity + d[i + 2] * k;
      d[i + 3] = a + d[i + 3] * k;
    }
  }

  /// Adds [top] as light, [k] strong.
  void light(Vg top, [double k = 1]) {
    for (var i = 0; i < d.length; i += 4) {
      d[i] += top.d[i] * k;
      d[i + 1] += top.d[i + 1] * k;
      d[i + 2] += top.d[i + 2] * k;
    }
  }

  /// [layer] with a glow round it: its blur added as light, then itself.
  void glow(Vg layer, double radius, [double strength = 1]) {
    light(layer.blurred(radius), strength);
    over(layer);
  }

  /// As pixels with their own opacity; light that was only added shows
  /// as see-through colour.
  Px toPx() {
    final o = Px(w, h);
    for (var i = 0; i < w * h; i++) {
      final r = d[i * 4], g = d[i * 4 + 1], b = d[i * 4 + 2];
      final a = math.min(
        1.0,
        math.max(d[i * 4 + 3], math.max(r, math.max(g, b))),
      );
      if (a < 1 / 255) continue;
      int ch(double v) => (v / a * 255).round().clamp(0, 255);
      o.px[i] =
          ((a * 255).round() << 24) | (ch(r) << 16) | (ch(g) << 8) | ch(b);
    }
    return o;
  }

  /// This over [bg] (same size), as pixels.
  Px onto(Px bg) {
    final o = Px(w, h);
    for (var i = 0; i < w * h; i++) {
      final c = bg.px[i];
      final k = 1 - d[i * 4 + 3];
      int ch(int s, int j) =>
          (((c >> s) & 255) * k + d[i * 4 + j] * 255).round().clamp(0, 255);
      o.px[i] = 0xFF000000 | (ch(16, 0) << 16) | (ch(8, 1) << 8) | ch(0, 2);
    }
    return o;
  }
}

double _segDist(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final vx = bx - ax, vy = by - ay;
  final l2 = vx * vx + vy * vy;
  final t = l2 < 1e-9
      ? 0.0
      : (((px - ax) * vx + (py - ay) * vy) / l2).clamp(0.0, 1.0);
  final dx = px - ax - vx * t, dy = py - ay - vy * t;
  return math.sqrt(dx * dx + dy * dy);
}

/// [p] made smaller to [w] x [h] by averaging.
Px shrunk(Px p, int w, int h) {
  final o = Px(w, h);
  final fx = p.w / w, fy = p.h / h;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var r = 0.0, g = 0.0, b = 0.0, n = 0.0;
      final y0 = y * fy, y1 = (y + 1) * fy, x0 = x * fx, x1 = (x + 1) * fx;
      for (var sy = y0.floor(); sy < y1.ceil() && sy < p.h; sy++) {
        final wy = math.min(y1, sy + 1) - math.max(y0, sy);
        for (var sx = x0.floor(); sx < x1.ceil() && sx < p.w; sx++) {
          final k = wy * (math.min(x1, sx + 1) - math.max(x0, sx));
          final c = p.px[sy * p.w + sx];
          r += ((c >> 16) & 255) * k;
          g += ((c >> 8) & 255) * k;
          b += (c & 255) * k;
          n += k;
        }
      }
      o.px[y * w + x] =
          0xFF000000 |
          ((r / n).round() << 16) |
          ((g / n).round() << 8) |
          (b / n).round();
    }
  }
  return o;
}

// ------------------------------------------------------------ lettering

/// The bones of each letter on a grid 4 wide and 6 tall (y down): paths
/// of x, y pairs. A path's inner corners are rounded as much as the
/// font says; where a corner must stay sharp the path is split there.
const _bones = <String, List<List<double>>>{
  '0': [
    [2, 0, 4, 0, 4, 6, 0, 6, 0, 0, 2, 0],
  ],
  '1': [
    [0.6, 1.4, 2.2, 0],
    [2.2, 0, 2.2, 6],
  ],
  '2': [
    [0, 0, 4, 0, 4, 2.8, 0, 6],
    [0, 6, 4, 6],
  ],
  '3': [
    [0, 0, 4, 0, 4, 6, 0, 6],
    [1.3, 3, 4, 3],
  ],
  '4': [
    [3.1, 0, 0, 4.2],
    [0, 4.2, 4, 4.2],
    [3.1, 0, 3.1, 6],
  ],
  '5': [
    [4, 0, 0, 0],
    [0, 0, 0, 2.6],
    [0, 2.6, 4, 2.6, 4, 6, 0, 6],
  ],
  '6': [
    [4, 0, 0, 0, 0, 6, 4, 6, 4, 3, 0, 3],
  ],
  '7': [
    [0, 0, 4, 0],
    [4, 0, 1.4, 6],
  ],
  '8': [
    [2, 0, 4, 0, 4, 6, 0, 6, 0, 0, 2, 0],
    [0, 3, 4, 3],
  ],
  '9': [
    [0, 6, 4, 6, 4, 0, 0, 0, 0, 3, 4, 3],
  ],
  'A': [
    [0, 6, 2, 0],
    [2, 0, 4, 6],
    [0.9, 4, 3.1, 4],
  ],
  'B': [
    [0, 0, 0, 6],
    [0, 0, 3.3, 0, 3.3, 2.9, 0, 2.9],
    [0, 2.9, 4, 2.9, 4, 6, 0, 6],
  ],
  'C': [
    [4, 0, 0, 0, 0, 6, 4, 6],
  ],
  'D': [
    [0, 0, 0, 6],
    [0, 0, 2.6, 0, 4, 1.4, 4, 4.6, 2.6, 6, 0, 6],
  ],
  'E': [
    [4, 0, 0, 0],
    [0, 0, 0, 6],
    [0, 6, 4, 6],
    [0, 3, 3.2, 3],
  ],
  'F': [
    [4, 0, 0, 0],
    [0, 0, 0, 6],
    [0, 3, 3.2, 3],
  ],
  'G': [
    [4, 0, 0, 0, 0, 6, 4, 6, 4, 3.3],
    [4, 3.3, 2.2, 3.3],
  ],
  'H': [
    [0, 0, 0, 6],
    [4, 0, 4, 6],
    [0, 3, 4, 3],
  ],
  'I': [
    [0, 0, 0, 6],
  ],
  'J': [
    [4, 0, 4, 6, 0, 6, 0, 4.4],
  ],
  'K': [
    [0, 0, 0, 6],
    [4, 0, 0, 3.5],
    [1.3, 2.5, 4, 6],
  ],
  'L': [
    [0, 0, 0, 6],
    [0, 6, 4, 6],
  ],
  'M': [
    [0, 6, 0, 0],
    [0, 0, 2.5, 3.8],
    [2.5, 3.8, 5, 0],
    [5, 0, 5, 6],
  ],
  'N': [
    [0, 6, 0, 0],
    [0, 0, 4, 6],
    [4, 6, 4, 0],
  ],
  'O': [
    [2, 0, 4, 0, 4, 6, 0, 6, 0, 0, 2, 0],
  ],
  'P': [
    [0, 6, 0, 0],
    [0, 0, 4, 0, 4, 3.2, 0, 3.2],
  ],
  'Q': [
    [2, 0, 4, 0, 4, 6, 0, 6, 0, 0, 2, 0],
    [2.6, 4.6, 4.4, 6.6],
  ],
  'R': [
    [0, 6, 0, 0],
    [0, 0, 4, 0, 4, 3.2, 0, 3.2],
    [2, 3.2, 4, 6],
  ],
  'S': [
    [4, 0, 0, 0, 0, 3, 4, 3, 4, 6, 0, 6],
  ],
  'T': [
    [0, 0, 4, 0],
    [2, 0, 2, 6],
  ],
  'U': [
    [0, 0, 0, 6, 4, 6, 4, 0],
  ],
  'V': [
    [0, 0, 2, 6],
    [2, 6, 4, 0],
  ],
  'W': [
    [0, 0, 1.2, 6],
    [1.2, 6, 2.5, 2],
    [2.5, 2, 3.8, 6],
    [3.8, 6, 5, 0],
  ],
  'X': [
    [0, 0, 4, 6],
    [4, 0, 0, 6],
  ],
  'Y': [
    [0, 0, 2, 3.1],
    [4, 0, 2, 3.1],
    [2, 3.1, 2, 6],
  ],
  'Z': [
    [0, 0, 4, 0],
    [4, 0, 0, 6],
    [0, 6, 4, 6],
  ],
  ':': [
    [0.3, 1.7, 0.3, 1.71],
    [0.3, 4.6, 0.3, 4.61],
  ],
  '.': [
    [0.3, 5.9, 0.3, 5.91],
  ],
  '\'': [
    [0.3, 0, 0.3, 1.2],
  ],
  '/': [
    [3, 0, 0, 6],
  ],
  '%': [
    [3.8, 0, 0.2, 6],
    [0, 0, 1.3, 0, 1.3, 1.7, 0, 1.7, 0, 0, 1.3, 0],
    [2.7, 4.3, 4, 4.3, 4, 6, 2.7, 6, 2.7, 4.3, 4, 4.3],
  ],
  '+': [
    [0, 3, 3, 3],
    [1.5, 1.5, 1.5, 4.5],
  ],
  '-': [
    [0, 3, 3, 3],
  ],
  '>': [
    [0, 1, 3, 3],
    [3, 3, 0, 5],
  ],
};

/// A way of lettering: everything a style can turn.
class StrokeFont {
  const StrokeFont({
    this.weight = 0.12,
    this.width = 0.58,
    this.slant = 0,
    this.round = 0.5,
    this.track = 0.16,
    this.square = false,
  });

  /// Stroke thickness, cell width and space between letters, as parts of
  /// the height.
  final double weight, width, track;

  /// How far the top leans right, as a part of the height.
  final double slant;

  /// 0: every corner sharp; 1: as round as the letter allows.
  final double round;

  /// Stroke ends cut square (else round).
  final bool square;

  StrokeFont copy({
    double? weight,
    double? width,
    double? slant,
    double? track,
  }) => StrokeFont(
    weight: weight ?? this.weight,
    width: width ?? this.width,
    slant: slant ?? this.slant,
    round: round,
    track: track ?? this.track,
    square: square,
  );

  double _reach(String ch) {
    final b = _bones[ch];
    if (b == null) return 2.2;
    var m = 0.0;
    for (final p in b) {
      for (var i = 0; i < p.length; i += 2) {
        m = math.max(m, p[i]);
      }
    }
    return m;
  }

  /// How wide [text] is at height [size].
  double measure(String text, double size) {
    var x = 0.0;
    for (final ch in text.split('')) {
      x += _reach(ch) / 4 * width * size + (weight + track) * size;
    }
    return x - track * size;
  }

  /// Writes [text] with its top left at ([x], [y]) (or its middle or
  /// right there: [align] 0 or 1), capitals [size] high; how wide.
  double draw(
    Vg g,
    String text,
    double x,
    double y,
    double size,
    Paint p, {
    int align = -1,
    double alpha = 1,
    bool add = false,
    double grow = 0,
  }) {
    final total = measure(text, size);
    var cx = x - (align == 0 ? total / 2 : (align == 1 ? total : 0));
    final t = weight * size + grow * 2;
    final hh = size - weight * size, cw = width * size;
    for (final ch in text.split('')) {
      final b = _bones[ch];
      if (b != null) {
        for (final path in b) {
          final pts = _rounded(path, round);
          final out = <double>[];
          for (var i = 0; i < pts.length; i += 2) {
            final yy = y + weight * size / 2 + pts[i + 1] / 6 * hh;
            out
              ..add(
                cx +
                    weight * size / 2 +
                    pts[i] / 4 * cw +
                    slant * (y + size - yy),
              )
              ..add(yy);
          }
          g.stroke(out, t, p, square: square, alpha: alpha, add: add);
        }
      }
      cx += _reach(ch) / 4 * cw + (weight + track) * size;
    }
    return total;
  }

  static List<double> _rounded(List<double> p, double round) {
    final n = p.length ~/ 2;
    if (round <= 0 || n < 3) return p;
    final o = <double>[p[0], p[1]];
    for (var i = 1; i < n - 1; i++) {
      final ax = p[i * 2 - 2], ay = p[i * 2 - 1];
      final bx = p[i * 2], by = p[i * 2 + 1];
      final cx = p[i * 2 + 2], cy = p[i * 2 + 3];
      final l1 = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
      final l2 = math.sqrt((cx - bx) * (cx - bx) + (cy - by) * (cy - by));
      final cut = math.min(round * 1.9, math.min(l1, l2) / 2);
      final sx = bx + (ax - bx) / l1 * cut, sy = by + (ay - by) / l1 * cut;
      final ex = bx + (cx - bx) / l2 * cut, ey = by + (cy - by) / l2 * cut;
      for (var k = 0; k <= 6; k++) {
        final t = k / 6, u = 1 - t;
        o
          ..add(u * u * sx + 2 * u * t * bx + t * t * ex)
          ..add(u * u * sy + 2 * u * t * by + t * t * ey);
      }
    }
    return o
      ..add(p[n * 2 - 2])
      ..add(p[n * 2 - 1]);
  }
}

/// Seven-bar digits (a liquid crystal or LED readout), [size] high, top
/// left at ([x], [y]) or right-aligned there; [ghost] draws the unlit
/// bars too. How wide.
double sevenSeg(
  Vg g,
  String text,
  double x,
  double y,
  double size,
  Paint on, {
  int? ghost,
  double slant = 0.08,
  bool right = false,
  bool add = false,
}) {
  const bars = {
    '0': 'abcdef',
    '1': 'bc',
    '2': 'abged',
    '3': 'abgcd',
    '4': 'fgbc',
    '5': 'afgcd',
    '6': 'afgedc',
    '7': 'abc',
    '8': 'abcdefg',
    '9': 'abcdfg',
    '-': 'g',
    ' ': '',
  };
  final cw = size * 0.52, t = size * 0.13, step = cw + size * 0.24;
  double wide(String s) {
    var v = 0.0;
    for (final ch in s.split('')) {
      v += ch == ':' || ch == '.' ? size * 0.26 : step;
    }
    return v - size * 0.24;
  }

  var cx = right ? x - wide(text) : x;
  for (final ch in text.split('')) {
    double sx(double px, double py) => cx + px + slant * (size - py);
    if (ch == ':' || ch == '.') {
      for (final py in ch == ':' ? [size * 0.3, size * 0.72] : [size - t / 2]) {
        g.rect(sx(0, py) - t / 2, y + py - t / 2, t, t, on, add: add);
      }
      cx += size * 0.26;
      continue;
    }
    final m = size / 2, e = t * 0.75;
    final segs = <String, List<double>>{
      'a': [e, t / 2, cw - e, t / 2],
      'b': [cw - t / 2, e, cw - t / 2, m - e * 0.6],
      'c': [cw - t / 2, m + e * 0.6, cw - t / 2, size - e],
      'd': [e, size - t / 2, cw - e, size - t / 2],
      'e': [t / 2, m + e * 0.6, t / 2, size - e],
      'f': [t / 2, e, t / 2, m - e * 0.6],
      'g': [e, m, cw - e, m],
    };
    for (final s in segs.entries) {
      final lit = (bars[ch] ?? '').contains(s.key);
      if (!lit && ghost == null) continue;
      final v = s.value;
      g.stroke(
        [sx(v[0], v[1]), y + v[1], sx(v[2], v[3]), y + v[3]],
        t * 0.82,
        lit ? on : solid(ghost!),
        add: add && lit,
      );
    }
    cx += step;
  }
  return wide(text);
}
