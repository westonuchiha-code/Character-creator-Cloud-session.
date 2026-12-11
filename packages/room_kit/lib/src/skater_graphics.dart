/// The pictures on the skater bedroom's things, drawn in code with
/// pixel_kit at 64 texels a metre: deck graphics, posters, stickers, a
/// graffiti piece, the rug and the clothes on the floor. The concept
/// pack's renders were only the brief: every picture here is our own,
/// in ROOM_STYLE.md's world colours (purple-black ink, paper never pure
/// white, flat bands, a few deliberate specks, made-up words).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pixel_kit/pixel_kit.dart' as pk;

const ink = 0xFF1E1A2A, paper = 0xFFF4EEDC, pink = 0xFFFF5AA8;
const lime = 0xFF9CFF4A, cyan = 0xFF38D8F0, purple = 0xFF8C5CE8;
const orange = 0xFFFF8A2A, yellow = 0xFFFFD84A, blue = 0xFF3A6EC8;
const plum = 0xFF4A2E7A, plumDark = 0xFF33205A, hotPink = 0xFFE0408A;
const limeDark = 0xFF6CC838, pinkDark = 0xFFC03A80, paperShade = 0xFFD8CCB4;

/// A picture being drawn: [w]×[h] texels, clear (0) until painted.
class Art {
  Art(this.w, this.h, [int seed = 7]) : px = Uint32List(w * h), _seed = seed;
  final int w, h;
  final Uint32List px;
  int _seed;
  late final pk.Canvas c = pk.Canvas(px, w, h);

  /// The same numbers every run.
  int next(int n) {
    _seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF;
    return (_seed >> 8) % n;
  }

  bool inside(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;
  int get(int x, int y) => inside(x, y) ? px[y * w + x] : 0;
  void set(int x, int y, int col) {
    if (inside(x, y)) px[y * w + x] = col;
  }

  void fill(int col) => px.fillRange(0, px.length, col);

  /// Fills the polygon [pts] (texel units; a texel is in when its middle
  /// is, even-odd).
  void poly(List<(double, double)> pts, int col) {
    for (var y = 0; y < h; y++) {
      final py = y + 0.5;
      final xs = <double>[];
      for (var i = 0; i < pts.length; i++) {
        final (x0, y0) = pts[i];
        final (x1, y1) = pts[(i + 1) % pts.length];
        if ((y0 <= py) != (y1 <= py)) {
          xs.add(x0 + (py - y0) / (y1 - y0) * (x1 - x0));
        }
      }
      xs.sort();
      for (var k = 0; k + 1 < xs.length; k += 2) {
        for (var x = (xs[k] - 0.5).ceil(); x + 0.5 < xs[k + 1]; x++) {
          set(x, y, col);
        }
      }
    }
  }

  /// A star of [n] points round ([cx], [cy]).
  void star(
    double cx,
    double cy,
    double rOut,
    double rIn,
    int col, {
    int n = 5,
    double turn = 0,
  }) => poly([
    for (var i = 0; i < n * 2; i++)
      (
        cx + math.sin(turn + i * math.pi / n) * (i.isEven ? rOut : rIn),
        cy - math.cos(turn + i * math.pi / n) * (i.isEven ? rOut : rIn),
      ),
  ], col);

  void disc(double cx, double cy, double rx, double ry, int col) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
        if (dx * dx + dy * dy <= 1) set(x, y, col);
      }
    }
  }

  void rect(int x, int y, int rw, int rh, int col) =>
      c.rect(x, y, x + rw - 1, y + rh - 1, col, filled: true);

  /// Clear texels next to a painted one (4 ways) become [col], [times]
  /// over: a sticker's die-cut rim, an ink line round a shape.
  void outline(int col, {int times = 1, bool diagonal = false}) {
    for (var t = 0; t < times; t++) {
      final add = <int>[];
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (px[y * w + x] != 0) continue;
          var near = false;
          for (var dy = -1; dy <= 1 && !near; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              if (dx != 0 && dy != 0 && !diagonal) continue;
              if (get(x + dx, y + dy) != 0) near = true;
            }
          }
          if (near) add.add(y * w + x);
        }
      }
      for (final i in add) {
        px[i] = col;
      }
    }
  }

  /// Painted texels of [from] next to a texel of another colour become
  /// [col] (an ink edge inside a shape).
  void edge(int from, int col) {
    final add = <int>[];
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (px[y * w + x] != from) continue;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final n = get(x + dx, y + dy);
          if (n != from && n != col) {
            add.add(y * w + x);
            break;
          }
        }
      }
    }
    for (final i in add) {
      px[i] = col;
    }
  }

  /// Every texel of colour [from] in the rectangle becomes [to] where
  /// the 2×2 ordered dither says so ([level] 1–3 of 4).
  void dither(int from, int to, int level, {int y0 = 0, int? y1}) {
    const bayer = [0, 2, 3, 1];
    for (var y = y0; y < (y1 ?? h); y++) {
      for (var x = 0; x < w; x++) {
        if (get(x, y) == from && bayer[(y % 2) * 2 + x % 2] < level) {
          set(x, y, to);
        }
      }
    }
  }

  /// A few specks of [col] on texels of colour [on] (placed wear).
  void specks(int count, int on, int col) {
    for (var k = 0; k < count * 4 && count > 0; k++) {
      final x = next(w), y = next(h);
      if (get(x, y) == on) {
        set(x, y, col);
        count--;
      }
    }
  }

  /// A frame [t] texels wide in [col].
  void border(int col, [int t = 1]) {
    for (var k = 0; k < t; k++) {
      c.rect(k, k, w - 1 - k, h - 1 - k, col);
    }
  }
}

// ---------------------------------------------------------------- decks

/// A deck's graphic (14×42: 0.21 × 0.66 m), its tail at the bottom.
Uint32List deckArt(String kind) {
  final a = Art(14, 42, kind.hashCode);
  switch (kind) {
    case 'alien':
      a.fill(plumDark);
      // Flames up from the tail.
      for (final (x, top) in const [(1.0, 28.0), (5.0, 24.0), (9.5, 27.0)]) {
        a.poly([(x - 1.5, 42), (x + 1, top), (x + 4.5, 42)], hotPink);
        a.poly([(x - 0.2, 42), (x + 1.2, top + 6), (x + 3, 42)], orange);
      }
      // The alien: a lime head tapering to its chin, slanted eyes.
      a.poly([
        (1.5, 12),
        (3, 7),
        (7, 5),
        (11, 7),
        (12.5, 12),
        (10, 18),
        (7, 21),
        (4, 18),
      ], lime);
      a.edge(lime, limeDark);
      a.poly([(3, 11), (6.2, 12.5), (6, 15), (3.5, 13)], ink);
      a.poly([(11, 11), (7.8, 12.5), (8, 15), (10.5, 13)], ink);
      a.set(4, 12, paper);
      a.set(10, 12, paper);
    case 'star':
      a.fill(hotPink);
      for (var y = 0; y < 42; y += 6) {
        a.rect(0, y, 14, 1, pinkDark);
      }
      a.star(7, 20, 7.5, 3.2, paper, n: 8, turn: 0.2);
      a.star(7, 20, 4, 1.8, lime, n: 5);
      a.edge(paper, paperShade);
    case 'wave':
      a.fill(0xFF1E4E7A);
      a.dither(0xFF1E4E7A, 0xFF2A6A9A, 2, y1: 14);
      for (var k = 0; k < 8; k++) {
        final t = k * math.pi / 4;
        a.c.line(
          7,
          8,
          (7 + math.sin(t) * 5).round(),
          (8 - math.cos(t) * 5).round(),
          yellow,
        );
      }
      a.disc(7, 8, 3.2, 3.2, orange);
      // The wave: a curl of blue with a paper crest.
      a.disc(7, 25, 6.5, 6.5, blue);
      a.disc(8.5, 24, 3.6, 3.6, 0xFF1E4E7A);
      a.disc(9.5, 23.5, 2, 2, cyan);
      a.poly([(0, 31), (14, 31), (14, 34), (0, 34)], blue);
      a.edge(blue, paper);
      // The city at the tail.
      for (final (x, top) in const [
        (0, 34),
        (3, 31),
        (6, 35),
        (9, 32),
        (12, 34),
      ]) {
        a.rect(x, top, 3, 42 - top, purple);
        a.set(x + 1, top + 2, yellow);
      }
  }
  // Rails a step darker, chips to paper on the edges.
  for (var y = 0; y < 42; y++) {
    for (final x in [0, 13]) {
      a.set(x, y, _darker(a.get(x, y)));
    }
  }
  for (var k = 0; k < 5; k++) {
    a.set(a.next(2) * 13, a.next(42), paperShade);
  }
  return a.px;
}

int _darker(int c) {
  int ch(int v) => (v * 0.72).round();
  return 0xFF000000 |
      ch(c >> 16 & 0xFF) << 16 |
      ch(c >> 8 & 0xFF) << 8 |
      ch(c & 0xFF);
}

// -------------------------------------------------------------- posters

/// A poster's picture with its paper border and a dog-eared corner.
Uint32List posterArt(String kind, int w, int h) {
  final a = Art(w, h, kind.hashCode);
  a.fill(plum);
  final cx = w / 2, cy = h / 2;
  switch (kind) {
    case 'skater':
      // Pink rays from behind the rider, a skyline, the rider mid-air.
      a.fill(pink);
      for (var k = 0; k < 12; k += 2) {
        final t0 = k * math.pi / 6, t1 = (k + 1) * math.pi / 6;
        a.poly([
          (cx, cy - 4),
          (cx + math.sin(t0) * 60, cy - 4 - math.cos(t0) * 60),
          (cx + math.sin(t1) * 60, cy - 4 - math.cos(t1) * 60),
        ], 0xFFFF8CC4);
      }
      for (final (x, top) in const [
        (2, 40),
        (7, 36),
        (12, 41),
        (17, 38),
        (24, 35),
        (30, 40),
        (34, 37),
      ]) {
        a.rect(x, top, 5, h - top, plum);
        a.set(x + 2, top + 2, yellow);
      }
      // The rider: head, body leaning, arms out, knees up, the board.
      a.disc(21, 9, 2.6, 2.6, plum);
      a.poly([(19, 12), (23, 12), (24, 20), (18, 21)], plum);
      a.c.line(18, 14, 11, 11, plum, size: 2);
      a.c.line(24, 14, 30, 18, plum, size: 2);
      a.c.line(19, 21, 14, 25, plum, size: 2);
      a.c.line(23, 21, 26, 26, plum, size: 2);
      a.poly([(9, 27), (31, 24), (31.5, 26), (9.5, 29)], ink);
      a.set(12, 30, ink);
      a.set(28, 27, ink);
    case 'flame':
      a.poly([
        (cx, 4),
        (cx + 3, 10),
        (cx + 7, 8),
        (cx + 8, 18),
        (cx + 6, 28),
        (cx, h - 4.0),
        (cx - 6, 28),
        (cx - 8, 17),
        (cx - 5, 12),
        (cx - 3, 15),
      ], lime);
      a.poly([
        (cx, 13),
        (cx + 4, 20),
        (cx + 3, 27),
        (cx, h - 9.0),
        (cx - 3, 27),
        (cx - 4, 21),
      ], yellow);
      a.edge(lime, limeDark);
    case 'cat':
      a.poly([
        (4, 8),
        (8, 12),
        (cx - 3, 10),
        (cx + 3, 10),
        (w - 8.0, 12),
        (w - 4.0, 8),
        (w - 5.0, 20),
        (cx, h - 6.0),
        (5, 20),
      ], lime);
      a.poly([(7, 16), (cx - 2, 18), (cx - 3, 20), (9, 19)], ink);
      a.poly([(w - 7.0, 16), (cx + 2, 18), (cx + 3, 20), (w - 9.0, 19)], ink);
      a.edge(lime, limeDark);
      a.set(cx.floor(), h - 9, pink);
    case 'bridge':
      a.dither(plum, purple, 1, y1: h ~/ 2);
      for (final (x, top) in const [
        (2, 6),
        (8, 9),
        (14, 4),
        (21, 8),
        (27, 6),
      ]) {
        a.rect(x, top, 5, 20 - top, 0xFF6A48B0);
        a.set(x + 2, top + 2, yellow);
      }
      a.rect(0, 18, w, 3, plumDark);
      for (var x = 2; x < w; x += 10) {
        a.disc(x + 4.5, 27, 4, 6, plum);
        a.rect(x - 1, 21, 2, h - 21, plumDark);
      }
      a.rect(0, h - 4, w, 4, plumDark);
    case 'bolt':
      a.poly([
        (cx + 3, 3),
        (cx - 5, cy + 1),
        (cx - 0.5, cy + 1),
        (cx - 3, h - 3.0),
        (cx + 5, cy - 2),
        (cx + 0.5, cy - 2),
      ], pink);
      a.edge(pink, pinkDark);
    case 'star':
      a.star(cx, cy + 0.5, w * 0.36, w * 0.15, paper);
  }
  a.border(paper, w >= 30 ? 2 : 1);
  // A dog-ear at the top right, a little paper wear.
  a.set(w - 1, 0, 0);
  a.set(w - 2, 0, paperShade);
  a.set(w - 1, 1, paperShade);
  a.specks(4, paper, paperShade);
  return a.px;
}

// ------------------------------------------------------------- stickers

/// A die-cut sticker: its picture, a paper rim, clear round it.
Uint32List stickerArt(String kind, int w, int h) {
  final a = Art(w, h, kind.hashCode);
  final cx = w / 2, cy = h / 2;
  switch (kind) {
    case 'alien':
      a.poly([
        (cx - 5, cy - 2),
        (cx - 3, cy - 6),
        (cx + 3, cy - 6),
        (cx + 5, cy - 2),
        (cx + 2, cy + 4),
        (cx, cy + 5),
        (cx - 2, cy + 4),
      ], lime);
      a.poly([(cx - 4, cy - 2), (cx - 1, cy - 1), (cx - 1.5, cy + 1)], ink);
      a.poly([(cx + 4, cy - 2), (cx + 1, cy - 1), (cx + 1.5, cy + 1)], ink);
    case 'bolt':
      a.poly([
        (cx + 2, 2),
        (cx - 3.5, cy + 1),
        (cx, cy + 1),
        (cx - 2, h - 2.0),
        (cx + 3.5, cy - 1),
        (cx, cy - 1),
      ], yellow);
      a.edge(yellow, orange);
    case 'star':
      a.star(cx, cy + 0.5, cx - 1.5, (cx - 1.5) * 0.45, pink);
      a.edge(pink, pinkDark);
    case 'sun':
      for (var k = 0; k < 8; k++) {
        final t = k * math.pi / 4;
        a.poly([
          (cx + math.sin(t - 0.3) * 3, cy - math.cos(t - 0.3) * 3),
          (cx + math.sin(t) * (cx - 1.5), cy - math.cos(t) * (cy - 1.5)),
          (cx + math.sin(t + 0.3) * 3, cy - math.cos(t + 0.3) * 3),
        ], yellow);
      }
      a.disc(cx, cy, 3.6, 3.6, orange);
    case 'wave':
      a.disc(cx - 1, cy + 1, cx - 2, cy - 2, cyan);
      a.disc(cx + 0.5, cy - 0.5, cx * 0.45, cy * 0.45, 0);
      a.poly([
        (1.5, cy + 1),
        (w - 1.5, cy + 1),
        (w - 1.5, h - 2.0),
        (1.5, h - 2.0),
      ], cyan);
      a.edge(cyan, blue);
  }
  a.outline(paper, times: 1, diagonal: true);
  return a.px;
}

// ------------------------------------------------------------- graffiti

const _font = <String, List<String>>{
  'R': ['1111.', '1...1', '1111.', '1..1.', '1...1'],
  'A': ['.111.', '1...1', '11111', '1...1', '1...1'],
  'D': ['1111.', '1...1', '1...1', '1...1', '1111.'],
  'Z': ['11111', '...1.', '..1..', '.1...', '11111'],
  'P': ['1111.', '1...1', '1111.', '1....', '1....'],
};

/// A graffiti piece: fat leaning letters in two bands, an ink outline, a
/// block shadow, shine dashes, drips (84×46: 1.3 × 0.72 m).
Uint32List graffitiArt([String word = 'ZAP']) {
  final a = Art(84, 46, 3);
  const s = 5; // texels a letter cell
  final shadow = Art(84, 46);
  void letters(Art into, int dx, int dy, int Function(int y) col) {
    for (final (i, ch) in word.split('').indexed) {
      final rows = _font[ch]!;
      for (var r = 0; r < 5; r++) {
        for (var k = 0; k < 5; k++) {
          if (rows[r][k] != '1') continue;
          for (var y = 0; y < s; y++) {
            for (var x = 0; x < s; x++) {
              final py = 6 + r * s + y + dy;
              // (Leaning: rows further up shift right.)
              final lean = ((30 - py) / 4).round();
              final px = 6 + i * 26 + k * s + x + dx + lean;
              into.set(px, py, col(py));
            }
          }
        }
      }
    }
  }

  letters(shadow, 3, 3, (_) => plumDark);
  letters(a, 0, 0, (y) => y < 15 ? paper : (y < 22 ? pink : hotPink));
  // The block shadow under the letters.
  for (var i = 0; i < a.px.length; i++) {
    if (a.px[i] == 0 && shadow.px[i] != 0) a.px[i] = shadow.px[i];
  }
  a.outline(ink);
  // Shine dashes and drips.
  for (final (x, y) in const [(12, 8), (38, 8), (63, 8)]) {
    a.set(x, y, paper);
    a.set(x + 1, y, paper);
  }
  for (final (x, len) in const [(14, 9), (33, 6), (47, 11), (66, 7)]) {
    final y0 = 33;
    for (var y = y0; y < y0 + len; y++) {
      if (a.get(x, y) == 0) a.set(x, y, lime);
    }
    a.set(x, y0 + len, lime);
    a.set(x + 1, y0 + len, lime);
  }
  // A sprayed pink halo.
  a.outline(pink);
  a.specks(30, pink, 0);
  return a.px;
}

// ------------------------------------------------------------------ rug

/// The round rug (118 texels across: 1.85 m): a warm braided field,
/// faded concentric rings, an uneven worn edge; clear outside.
Uint32List rugArt() {
  const n = 118;
  final a = Art(n, n, 11);
  const field = 0xFFC8A47C, fieldDark = 0xFFB08C68, edgeTone = 0xFF9A7A5C;
  const c = n / 2;
  // (The edge: a radius that wanders a texel or two round the disc.)
  final wobble = [for (var k = 0; k < 24; k++) a.next(3) - 1.0];
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final dx = x + 0.5 - c, dy = y + 0.5 - c;
      final r = math.sqrt(dx * dx + dy * dy);
      final t = (math.atan2(dy, dx) / (2 * math.pi) + 0.5) * 24;
      final edge = 57.5 + wobble[t.floor() % 24];
      if (r > edge) continue;
      // Braided rings: a band a step darker every 4 texels.
      var col = (r ~/ 2).isEven ? field : fieldDark;
      if (r > edge - 3) col = edgeTone;
      if (r > 44 && r < 50) col = (r ~/ 2).isEven ? hotPink : pinkDark;
      if (r > 38 && r < 40) col = purple;
      if (r > 20 && r < 22) col = hotPink;
      a.set(x, y, col);
    }
  }
  // Faded where feet go: the pink worn back to the field here and there.
  a.dither(hotPink, field, 1);
  a.specks(60, pinkDark, fieldDark);
  a.specks(40, field, paperShade);
  return a.px;
}

// --------------------------------------------------------------- clothes

/// A tee lying flat (30×28: 0.46 × 0.43 m), a pink star on its front.
Uint32List teeArt() {
  final a = Art(30, 28, 5);
  const cloth = 0xFFE4DCD0, shadeC = 0xFFC4BAB0;
  a.poly([
    (8, 1),
    (12, 3),
    (18, 3),
    (22, 1),
    (29, 7),
    (25, 11),
    (23, 9),
    (23, 27),
    (7, 27),
    (7, 9),
    (5, 11),
    (1, 7),
  ], cloth);
  a.disc(15, 2.5, 3.5, 2, 0xFF8C8078);
  a.star(15, 14, 6, 2.6, pink);
  a.edge(cloth, shadeC);
  a.rect(18, 20, 4, 1, shadeC);
  a.rect(9, 23, 5, 1, shadeC);
  return a.px;
}

/// Two striped socks (27×22: 0.42 × 0.34 m).
Uint32List socksArt() {
  final a = Art(27, 22, 9);
  void sock(double x, double y) {
    a.poly([
      (x, y),
      (x + 6, y),
      (x + 6, y + 11),
      (x + 11, y + 13),
      (x + 11, y + 17),
      (x + 1, y + 17),
      (x, y + 11),
    ], purple);
    a.rect(x.round(), y.round() + 2, 6, 2, paper);
    a.rect(x.round(), y.round() + 5, 6, 1, paper);
  }

  sock(1, 1);
  sock(13, 4);
  a.edge(purple, plum);
  return a.px;
}

/// A teal hoodie dropped on the floor (51×39: 0.8 × 0.61 m), cream
/// stripes down the sleeves, the folds in flat bands.
Uint32List jacketArt() {
  final a = Art(51, 39, 13);
  const teal = 0xFF2E8C96, tealDark = 0xFF1E6470, tealLight = 0xFF46A8AE;
  a.poly([(14, 4), (36, 3), (40, 30), (12, 33)], teal);
  a.poly([(14, 5), (2, 20), (5, 27), (17, 15)], teal);
  a.poly([(36, 4), (49, 16), (45, 22), (34, 14)], teal);
  a.disc(25, 6, 7, 5, tealDark);
  a.disc(25, 7, 4, 3, 0xFF143E48);
  // Stripes down the sleeves, folds, the pocket.
  a.poly([(8, 13), (10, 15), (4, 23), (3, 21)], paper);
  a.poly([(42, 10), (44, 9), (48, 16), (46, 17)], paper);
  a.poly([(17, 20), (34, 19), (34, 24), (17, 25)], tealDark);
  a.poly([(18, 12), (30, 11), (31, 13), (19, 14)], tealLight);
  a.poly([(15, 28), (37, 26), (38, 30), (16, 32)], tealDark);
  a.edge(teal, tealDark);
  return a.px;
}
