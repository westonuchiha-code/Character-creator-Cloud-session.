// Drawing helpers of the racing HUD (racing_hud.dart): the racing
// numerals (strokes on a small grid, so every size is drawn for itself
// and none is a blown-up copy), leaning, pixel-art enlarging of our pixel
// fonts for the big words, filled shapes, and the block-letter finish.
import 'dart:math' as math;

import 'draw.dart';
import 'piece.dart';

/// The strokes of each racing glyph on a grid 4 wide and 6 tall (y down):
/// lists of x, y pairs. Corners are cut at 45 degrees. A glyph narrower
/// than 4 only uses the left of the grid.
const raceStrokes = <String, List<List<double>>>{
  '0': [
    [1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0],
  ],
  '1': [
    [0.9, 1.5, 2.5, 0, 2.5, 6],
  ],
  '2': [
    [0, 1, 1, 0, 3, 0, 4, 1, 4, 2.2, 0, 5.1, 0, 6, 4, 6],
  ],
  '3': [
    [0, 0.9, 1, 0, 3, 0, 4, 1, 4, 2.1, 3.2, 2.9, 1.5, 2.9],
    [3.2, 2.9, 4, 3.7, 4, 5, 3, 6, 1, 6, 0, 5.1],
  ],
  '4': [
    [3, 0, 0, 3.8, 0, 4.3, 4, 4.3],
    [3, 0, 3, 6],
  ],
  '5': [
    [4, 0, 0, 0, 0, 2.6, 3, 2.6, 4, 3.6, 4, 5, 3, 6, 1, 6, 0, 5.1],
  ],
  '6': [
    [4, 0.9, 3, 0, 1, 0, 0, 1, 0, 5, 1, 6, 3, 6, 4, 5, 4, 3.7, 3, 2.8, 0, 2.8],
  ],
  '7': [
    [0, 0, 4, 0, 4, 0.9, 1.5, 6],
  ],
  '8': [
    [
      1, 0, 3, 0, 4, 1, 4, 2.1, 3.2, 2.9, 4, 3.7, 4, 5, 3, 6, 1, 6, 0, 5, //
      0, 3.7, 0.8, 2.9, 0, 2.1, 0, 1, 1, 0,
    ],
    [0.8, 2.9, 3.2, 2.9],
  ],
  '9': [
    [0, 5.1, 1, 6, 3, 6, 4, 5, 4, 1, 3, 0, 1, 0, 0, 1, 0, 2.3, 1, 3.2, 4, 3.2],
  ],
  'N': [
    [0, 6, 0, 0, 4, 6, 4, 0],
  ],
  'A': [
    [0, 6, 0, 1, 1, 0, 3, 0, 4, 1, 4, 6],
    [0, 3.5, 4, 3.5],
  ],
  'F': [
    [4, 0, 0, 0, 0, 6],
    [0, 2.9, 3, 2.9],
  ],
  'G': [
    [4, 1, 3, 0, 1, 0, 0, 1, 0, 5, 1, 6, 3, 6, 4, 5, 4, 3.3, 2.2, 3.3],
  ],
  'I': [
    [0, 0, 0, 6],
  ],
  'L': [
    [0, 0, 0, 6, 3.6, 6],
  ],
  'O': [
    [1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0],
  ],
  'P': [
    [0, 6, 0, 0, 3, 0, 4, 1, 4, 2.4, 3, 3.4, 0, 3.4],
  ],
  'W': [
    [0, 0, 0.9, 6, 2.8, 2.4, 4.7, 6, 5.6, 0],
  ],
  'Y': [
    [0, 0, 2, 3.1, 4, 0],
    [2, 3.1, 2, 6],
  ],
  'R': [
    [0, 6, 0, 0, 3, 0, 4, 1, 4, 2.2, 3, 3.1, 0, 3.1],
    [2, 3.1, 4, 6],
  ],
  'S': [
    [
      4, 0.9, 3, 0, 1, 0, 0, 1, 0, 2.1, 0.9, 2.9, 3.1, 2.9, 4, 3.8, 4, 5, //
      3, 6, 1, 6, 0, 5.1,
    ],
  ],
  'T': [
    [0, 0, 4, 0],
    [2, 0, 2, 6],
  ],
  'D': [
    [0, 0, 3, 0, 4, 1, 4, 5, 3, 6, 0, 6, 0, 0],
  ],
  'H': [
    [0, 0, 0, 6],
    [4, 0, 4, 6],
    [0, 3, 4, 3],
  ],
  ':': [
    [0, 1.7, 0, 1.7],
    [0, 4.5, 0, 4.5],
  ],
  '.': [
    [0, 6, 0, 6],
  ],
  "'": [
    [0, 0, 0, 1.6],
  ],
  '"': [
    [0, 0, 0, 1.6],
    [2, 0, 2, 1.6],
  ],
  '/': [
    [2.8, 0, 0, 6],
  ],
  '+': [
    [0, 3, 3.2, 3],
    [1.6, 1.3, 1.6, 4.7],
  ],
  '-': [
    [0, 3, 2.8, 3],
  ],
};

double _segDist(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final vx = bx - ax, vy = by - ay;
  final len = vx * vx + vy * vy;
  var u = len == 0 ? 0.0 : ((px - ax) * vx + (py - ay) * vy) / len;
  u = u.clamp(0.0, 1.0);
  final dx = px - (ax + vx * u), dy = py - (ay + vy * u);
  return math.sqrt(dx * dx + dy * dy);
}

/// A line through [pts] (x, y pairs, in dots, corners of dots being whole
/// numbers), [t] dots thick, round ends, in [c].
void strokePath(Px p, List<double> pts, double t, int c) {
  for (var k = 0; k + 3 < pts.length || k == 0; k += 2) {
    final ax = pts[k], ay = pts[k + 1];
    final bx = k + 3 < pts.length ? pts[k + 2] : ax;
    final by = k + 3 < pts.length ? pts[k + 3] : ay;
    final x0 = (math.min(ax, bx) - t).floor(),
        x1 = (math.max(ax, bx) + t).ceil();
    final y0 = (math.min(ay, by) - t).floor(),
        y1 = (math.max(ay, by) + t).ceil();
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (_segDist(x + 0.5, y + 0.5, ax, ay, bx, by) <= t / 2) {
          p.set(x, y, c);
        }
      }
    }
    if (k + 3 >= pts.length) break;
  }
}

/// Racing glyph [ch] in white, upright, in a box [w] x [h] with strokes
/// [t] dots thick: every straight stroke is exactly [t] dots. (A glyph
/// drawn past the grid's 4, the W, gets a wider box.)
Px strokeGlyph(String ch, int w, int h, int t) {
  var reach = 4.0;
  for (final s in raceStrokes[ch]!) {
    for (var k = 0; k < s.length; k += 2) {
      reach = math.max(reach, s[k]);
    }
  }
  final p = Px(reach > 4 ? (t + reach / 4 * (w - t)).round() : w, h);
  double snap(double v) => (v - t / 2).round() + t / 2;
  for (final s in raceStrokes[ch]!) {
    strokePath(
      p,
      [
        for (var k = 0; k < s.length; k += 2) ...[
          snap(t / 2 + s[k] / 4 * (w - t)),
          snap(t / 2 + s[k + 1] / 6 * (h - t)),
        ],
      ],
      t.toDouble(),
      0xFFFFFFFF,
    );
  }
  return p;
}

/// [text] in racing glyphs (see [strokeGlyph]) as one white shape,
/// each letter as wide as its ink.
Px strokeWord(String text, int w, int h, int t) {
  final gap = (t * 0.4).round() + 1;
  final parts = <(Px, int)>[];
  var x = 0;
  for (final ch in text.split('')) {
    if (ch == ' ') {
      x += w ~/ 2 + gap;
      continue;
    }
    final g = strokeGlyph(ch, w, h, t);
    var ink = 1;
    for (var i = g.w - 1; i >= 0 && ink == 1; i--) {
      for (var j = 0; j < h; j++) {
        if (g.solid(i, j)) {
          ink = i + 1;
          break;
        }
      }
    }
    parts.add((g, x));
    x += ink + gap;
  }
  final o = Px(x - gap, h);
  for (final (g, at) in parts) {
    o.paste(g, at, 0);
  }
  return o;
}

/// [p] leaning right: each row moved, the top the furthest ([k] dots a
/// row). The bottom row stays where it is.
Px lean(Px p, [double k = 0.25]) {
  final o = Px(p.w + leanOf(p.h, k), p.h);
  for (var y = 0; y < p.h; y++) {
    final dx = ((p.h - 1 - y) * k).round();
    for (var x = 0; x < p.w; x++) {
      final c = p.px[y * p.w + x];
      if (c != 0) o.px[y * o.w + x + dx] = c;
    }
  }
  return o;
}

/// How far the top row of a picture [h] high leans.
int leanOf(int h, [double k = 0.25]) => ((h - 1) * k).round();

/// [p] twice the size, steps smoothed the pixel-art way (single dots
/// and straight edges stay sharp, stairs become slopes).
Px twice(Px p) {
  final o = Px(p.w * 2, p.h * 2);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final c = p.get(x, y);
      final a = p.get(x, y - 1), b = p.get(x + 1, y);
      final l = p.get(x - 1, y), d = p.get(x, y + 1);
      o.set(x * 2, y * 2, l == a && l != d && a != b ? a : c);
      o.set(x * 2 + 1, y * 2, a == b && a != l && b != d ? b : c);
      o.set(x * 2, y * 2 + 1, d == l && d != b && l != a ? l : c);
      o.set(x * 2 + 1, y * 2 + 1, b == d && b != a && d != l ? d : c);
    }
  }
  return o;
}

/// [text] in one of our pixel fonts as a white shape, [times] doublings
/// big (0: as drawn).
Px wordShape(String text, String font, {int times = 0}) {
  var p = textPx(text, font, 0xFFFFFFFF);
  for (var k = 0; k < times; k++) {
    p = twice(p);
  }
  return p;
}

/// The shape with corners [pts] (x, y pairs) filled with [c].
void fillShape(Px p, List<double> pts, int c) {
  final n = pts.length ~/ 2;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final px = x + 0.5, py = y + 0.5;
      var inside = false;
      for (var i = 0, j = n - 1; i < n; j = i++) {
        final xi = pts[i * 2], yi = pts[i * 2 + 1];
        final xj = pts[j * 2], yj = pts[j * 2 + 1];
        if ((yi > py) != (yj > py) &&
            px < (xj - xi) * (py - yi) / (yj - yi) + xi) {
          inside = !inside;
        }
      }
      if (inside) p.set(x, y, c);
    }
  }
}

/// Every solid dot of [p] coloured by its height: [fill] top to bottom
/// in bands, measured over the shape's own height.
Px banded(Px p, List<int> fill, {List<double>? stops}) {
  var y0 = p.h, y1 = -1;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (p.solid(x, y)) {
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
  }
  final st =
      stops ??
      [
        for (var k = 1; k < fill.length; k++)
          k / fill.length + (k == 1 ? 0.06 : 0),
      ];
  final o = Px(p.w, p.h);
  for (var y = y0; y <= y1; y++) {
    final t = (y - y0 + 0.5) / (y1 - y0 + 1);
    var k = 0;
    while (k < st.length && t >= st[k]) {
      k++;
    }
    for (var x = 0; x < p.w; x++) {
      if (p.solid(x, y)) o.set(x, y, fill[k]);
    }
  }
  return o;
}

/// [p] on a bigger sheet, [pad] clear dots on every side.
Px padded(Px p, int pad) =>
    Px(p.w + pad * 2, p.h + pad * 2)..paste(p, pad, pad);

/// Block letters: [p] (coloured, room round it) gets a dark line, a
/// solid side [depth] dots down and right in [side], and a line round
/// the lot.
Px blocked(Px p, int ink, int side, int depth) {
  final o = padded(p, depth + 2)..outline(ink, round: false);
  final face = o.copy();
  for (var k = 1; k <= depth; k++) {
    final was = o.copy();
    for (var y = 0; y < o.h; y++) {
      for (var x = 0; x < o.w; x++) {
        if (face.solid(x - k, y - k) && !was.solid(x, y)) o.set(x, y, side);
      }
    }
  }
  return o..outline(ink);
}

/// [p] with [pad] dots of room, an optional pale [keyline] round it
/// (a cut-out sticker's edge) and a soft shadow down and right.
Px stickered(Px p, {int? keyline, int pad = 2}) {
  final o = padded(p, pad);
  if (keyline != null) o.outline(keyline, round: false);
  return o..dropShadow(0x70000000);
}

/// [p] with every solid dot (but the colour [keep]) turned to [c]: the
/// white flash of something popping in.
Px flashed(Px p, int c, int keep) {
  final o = p.copy();
  for (var i = 0; i < o.px.length; i++) {
    if (alphaByte(o.px[i]) == 255 && o.px[i] != keep) o.px[i] = c;
  }
  return o;
}

int alphaByte(int c) => (c >> 24) & 0xFF;

/// [p] at half size (every other dot), for the first frame of a pop.
Px halved(Px p) {
  final o = Px((p.w + 1) ~/ 2, (p.h + 1) ~/ 2);
  for (var y = 0; y < o.h; y++) {
    for (var x = 0; x < o.w; x++) {
      o.px[y * o.w + x] = p.get(x * 2, y * 2);
    }
  }
  return o;
}

/// [p] in the middle of a clear sheet [w] x [h].
Px centred(Px p, int w, int h) =>
    Px(w, h)..paste(p, (w - p.w) ~/ 2, (h - p.h) ~/ 2);
