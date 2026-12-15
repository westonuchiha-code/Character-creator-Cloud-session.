/// The pictures on the kitchen's and the garage's things, drawn in code
/// with pixel_kit (about 40-130 texels a metre: small things finer):
/// stickered fridge doors, the range's splash and side, cabinet doors,
/// jars of sweets, a towel, chair seats, lockers, a sofa's taped
/// cushions, a vending machine's lit drinks and side, arcade cabinets'
/// side art, marquees and screens, a mural and spray cans' labels. The
/// owner's pack renders were only the brief: every picture here is our
/// own, in ROOM_STYLE.md's world colours (purple-black ink, paper never
/// pure white, flat bands, a few deliberate specks, made-up words).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'skater_graphics.dart';

const _mint = 0xFF8CCBA0, _mintDark = 0xFF6AAE84, _mintLight = 0xFFA8DDB8;
const _primer = 0xFF8C9096, _rust = 0xFF8E4A28;
const _teal = 0xFF2EA8B0, _tealDark = 0xFF1E7C88;
const _ember = 0xFFF07A2A, _emberDark = 0xFFC85A1E;

// ------------------------------------------------------------------ font

const _font = <String, List<String>>{
  'A': ['.111.', '1...1', '11111', '1...1', '1...1'],
  'E': ['11111', '1....', '1111.', '1....', '11111'],
  'K': ['1...1', '1..1.', '111..', '1..1.', '1...1'],
  'N': ['1...1', '11..1', '1.1.1', '1..11', '1...1'],
  'O': ['.111.', '1...1', '1...1', '1...1', '.111.'],
  'P': ['1111.', '1...1', '1111.', '1....', '1....'],
  'S': ['.1111', '1....', '.111.', '....1', '1111.'],
  'Z': ['11111', '...1.', '..1..', '.1...', '11111'],
  '8': ['.111.', '1...1', '.111.', '1...1', '.111.'],
};

/// [word] in the 5×5 letters, [s] texels a letter cell, its top left at
/// ([x], [y]); [lean] shifts rows further up right (texels a row).
void _word(
  Art a,
  String word,
  int x,
  int y,
  int col, {
  int s = 1,
  double lean = 0,
}) {
  for (final (i, ch) in word.split('').indexed) {
    final rows = _font[ch]!;
    for (var r = 0; r < 5; r++) {
      for (var k = 0; k < 5; k++) {
        if (rows[r][k] != '1') continue;
        for (var dy = 0; dy < s; dy++) {
          for (var dx = 0; dx < s; dx++) {
            final py = y + r * s + dy;
            final shift = ((5 * s - (py - y)) * lean).round();
            a.set(x + i * 6 * s + k * s + dx + shift, py, col);
          }
        }
      }
    }
  }
}

// --------------------------------------------------------------- helpers

/// Chipped paint: a few chips of [primer] (with a rust speck) low down
/// and at the edges, where hands and feet go.
void _chips(Art a, int on, {int count = 8, int primer = _primer}) {
  for (var k = 0; k < count * 6 && count > 0; k++) {
    final edge = a.next(3);
    final x = edge == 0
        ? a.next(3)
        : (edge == 1 ? a.w - 1 - a.next(3) : a.next(a.w));
    final y = edge == 2 ? a.h - 1 - a.next(a.h ~/ 4 + 1) : a.next(a.h);
    if (a.get(x, y) != on) continue;
    a.set(x, y, primer);
    if (a.get(x + 1, y) == on) a.set(x + 1, y, primer);
    if (a.next(3) == 0) a.set(x, y + 1, _rust);
    count--;
  }
}

/// A die-cut sticker drawn by [paint] onto a scratch picture, then
/// stamped onto [a] with its paper rim at ([x], [y]).
void _sticker(Art a, int x, int y, int w, int h, void Function(Art s) paint) {
  final s = Art(w, h, x * 31 + y);
  paint(s);
  s.outline(paper, diagonal: true);
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      final c = s.get(i, j);
      if (c != 0) a.set(x + i, y + j, c);
    }
  }
}

void _starSticker(Art s, int col, int dark) {
  s.star(s.w / 2, s.h / 2 + 0.5, s.w / 2 - 1.5, (s.w / 2 - 1.5) * 0.45, col);
  s.edge(col, dark);
}

void _boltSticker(Art s) {
  final cx = s.w / 2;
  s.poly([
    (cx + 2, 1.5),
    (cx - 3, s.h / 2 + 1),
    (cx, s.h / 2 + 1),
    (cx - 2, s.h - 1.5),
    (cx + 3, s.h / 2 - 1),
    (cx, s.h / 2 - 1),
  ], yellow);
  s.edge(yellow, orange);
}

void _alienFace(Art s, double cx, double cy, double r) {
  s.poly([
    (cx - r, cy - r * 0.3),
    (cx - r * 0.6, cy - r),
    (cx + r * 0.6, cy - r),
    (cx + r, cy - r * 0.3),
    (cx + r * 0.4, cy + r * 0.8),
    (cx, cy + r),
    (cx - r * 0.4, cy + r * 0.8),
  ], lime);
  s.edge(lime, limeDark);
  s.poly([
    (cx - r * 0.8, cy - r * 0.25),
    (cx - r * 0.15, cy - r * 0.05),
    (cx - r * 0.25, cy + r * 0.35),
  ], ink);
  s.poly([
    (cx + r * 0.8, cy - r * 0.25),
    (cx + r * 0.15, cy - r * 0.05),
    (cx + r * 0.25, cy + r * 0.35),
  ], ink);
}

void _checker(Art a, int x, int y, int cols, int rows, int sq, int c1, int c2) {
  for (var j = 0; j < rows; j++) {
    for (var i = 0; i < cols; i++) {
      a.rect(x + i * sq, y + j * sq, sq, sq, (i + j).isEven ? c1 : c2);
    }
  }
}

void _flame(
  Art a,
  double x,
  double bottom,
  double w,
  double h,
  int c1,
  int c2,
) {
  a.poly([
    (x - w / 2, bottom),
    (x - w * 0.45, bottom - h * 0.45),
    (x - w * 0.1, bottom - h * 0.7),
    (x - w * 0.2, bottom - h * 0.45),
    (x + w * 0.05, bottom - h),
    (x + w * 0.35, bottom - h * 0.55),
    (x + w * 0.5, bottom - h * 0.25),
    (x + w / 2, bottom),
  ], c1);
  a.poly([
    (x - w * 0.25, bottom),
    (x - w * 0.15, bottom - h * 0.35),
    (x + w * 0.05, bottom - h * 0.6),
    (x + w * 0.25, bottom - h * 0.3),
    (x + w * 0.25, bottom),
  ], c2);
}

/// A burst: [n] spikes round ([cx], [cy]) between [rIn] and [rOut].
void _burst(
  Art a,
  double cx,
  double cy,
  double rOut,
  double rIn,
  int col, {
  int n = 8,
  double turn = 0.2,
}) => a.star(cx, cy, rOut, rIn, col, n: n, turn: turn);

// --------------------------------------------------------------- kitchen

/// The fridge's freezer door (46×28): mint enamel, an alien and a pink
/// flame sticker, a chipped edge.
Uint32List fridgeTopArt() {
  final a = Art(46, 28, 21);
  a.fill(_mint);
  a.rect(0, 0, 46, 2, _mintLight);
  a.rect(0, 26, 46, 2, _mintDark);
  _sticker(a, 6, 5, 15, 16, (s) => _alienFace(s, 7.5, 8, 6));
  _sticker(a, 26, 4, 13, 18, (s) {
    _flame(s, 6.5, 17, 11, 16, hotPink, pink);
  });
  _chips(a, _mint, count: 6);
  a.specks(10, _mint, _mintDark);
  return a.px;
}

/// The fridge's main door (46×68): stars, bolts, a purple checker patch,
/// a wave, a starburst tag with a drip.
Uint32List fridgeMainArt() {
  final a = Art(46, 68, 23);
  a.fill(_mint);
  a.rect(0, 0, 46, 2, _mintLight);
  a.rect(0, 66, 46, 2, _mintDark);
  // (Wear low on the door, where feet go.)
  a.dither(_mint, _mintDark, 1, y0: 56);
  _sticker(a, 3, 3, 12, 12, (s) => _starSticker(s, pink, pinkDark));
  _sticker(a, 20, 6, 20, 20, (s) => _burst(s, 10, 10, 9, 4, pink, n: 8));
  _sticker(a, 4, 20, 9, 14, _boltSticker);
  _sticker(a, 32, 28, 9, 14, _boltSticker);
  _sticker(a, 14, 30, 16, 15, (s) {
    s.disc(7, 8, 6.5, 6.5, cyan);
    s.disc(9, 6, 3.5, 3.5, 0);
    s.rect(1, 9, 14, 5, cyan);
    s.edge(cyan, blue);
  });
  _sticker(a, 5, 48, 13, 13, (s) {
    _checker(s, 1, 1, 4, 4, 3, purple, paper);
  });
  _sticker(a, 25, 48, 14, 14, (s) => _starSticker(s, orange, _emberDark));
  _chips(a, _mint, count: 10);
  return a.px;
}

/// The range's back splash (48×8): a cream panel, a pink starburst.
Uint32List rangeSplashArt() {
  final a = Art(48, 8, 25);
  a.fill(_ember);
  a.rect(0, 0, 48, 1, 0xFFFFA050);
  a.rect(14, 1, 20, 6, paper);
  _burst(a, 24, 4, 9, 2.5, hotPink, n: 6, turn: 0.5);
  _burst(a, 24, 4, 3, 1.5, yellow, n: 6, turn: 0.5);
  return a.px;
}

/// The range's side (40×46): orange enamel, a pink bolt, a purple and
/// cream checker band low down, chips to primer.
Uint32List rangeSideArt() {
  final a = Art(40, 46, 27);
  a.fill(_ember);
  a.rect(0, 0, 40, 2, 0xFFFFA050);
  a.poly([(24, 4), (12, 22), (19, 22), (13, 38), (29, 18), (21, 18)], hotPink);
  a.edge(hotPink, pinkDark);
  _checker(a, 22, 36, 6, 2, 3, purple, paper);
  _chips(a, _ember, count: 10);
  a.specks(12, _ember, _emberDark);
  return a.px;
}

/// The oven window (30×14): dark glass in a checker of two smoky tones,
/// a lit streak.
Uint32List ovenGlassArt() {
  final a = Art(30, 14, 29);
  _checker(a, 0, 0, 10, 5, 3, 0xFF3A2E3E, 0xFF4E3E4E);
  a.c.line(3, 12, 9, 1, 0xFF7A6A7A, size: 1);
  a.border(0xFF241C28);
  return a.px;
}

/// A sink-cabinet door (28×38): teal paint, a star or a bolt.
Uint32List cabinetDoorArt(String kind) {
  final a = Art(28, 38, kind.hashCode);
  a.fill(_teal);
  a.rect(0, 0, 28, 1, 0xFF4AC0C4);
  a.rect(0, 37, 28, 1, _tealDark);
  a.rect(27, 0, 1, 38, _tealDark);
  if (kind == 'star') {
    a.star(14, 18, 10, 4.2, hotPink);
    a.edge(hotPink, pinkDark);
  } else {
    a.poly([(17, 6), (8, 20), (13, 20), (9, 32), (20, 16), (15, 16)], lime);
    a.edge(lime, limeDark);
  }
  _chips(a, _teal, count: 9);
  a.specks(8, _teal, _tealDark);
  return a.px;
}

/// A tea towel (12×20): pink and cream checks, a hem.
Uint32List towelArt() {
  final a = Art(12, 20, 31);
  _checker(a, 0, 0, 6, 10, 2, hotPink, paper);
  a.rect(0, 18, 12, 2, pinkDark);
  return a.px;
}

/// A jar of sweets (12×18): glass rim, sweets of [kind] filling it up
/// to the shoulder, a lit streak, a paper label with a mark.
Uint32List jarArt(String kind) {
  final a = Art(12, 18, kind.hashCode);
  const glass = 0xFFC8DCE0, glassShade = 0xFF9CB4BC;
  a.fill(glass);
  final (c1, c2) = switch (kind) {
    'pink' => (pink, hotPink),
    'lime' => (lime, limeDark),
    'orange' => (orange, _emberDark),
    'purple' => (purple, plum),
    'yellow' => (yellow, 0xFFD8A82A),
    'cyan' => (cyan, blue),
    'berry' => (hotPink, purple),
    _ => (0xFF9CE070, limeDark),
  };
  a.rect(1, 4, 10, 13, c2);
  for (var y = 4; y < 17; y += 2) {
    for (var x = (y ~/ 2).isOdd ? 2 : 1; x < 11; x += 3) {
      if (kind == 'lime' || kind == 'yellow') {
        a.set(x, y, c1);
        a.set(x + 1, y, c1);
        a.set(x, y + 1, c1);
      } else {
        a.rect(x, y, 2, 2, c1);
      }
    }
  }
  a.rect(0, 0, 12, 1, glassShade);
  a.rect(0, 0, 1, 18, glassShade);
  a.rect(11, 0, 1, 18, glassShade);
  a.rect(0, 17, 12, 1, glassShade);
  a.rect(2, 2, 1, 12, 0xFFF4F8F4);
  // The label: paper, an ink mark.
  a.rect(3, 9, 7, 4, paper);
  a.rect(5, 10, 3, 1, ink);
  a.set(6, 11, c2);
  return a.px;
}

/// The school chair's seat (26×26): pink, a cream checker at the front,
/// rivets at the corners.
Uint32List chairSeatArt() {
  final a = Art(26, 26, 33);
  a.fill(pink);
  _checker(a, 1, 14, 8, 3, 3, paper, pink);
  for (final (x, y) in const [(2, 2), (23, 2), (2, 23), (23, 23)]) {
    a.set(x, y, 0xFFB8B4C0);
  }
  a.rect(0, 0, 26, 1, 0xFFFF8CC4);
  _chips(a, pink, count: 6);
  return a.px;
}

/// The school chair's back (26×11): pink, a lime bolt, four rivets.
Uint32List chairBackArt() {
  final a = Art(26, 11, 35);
  a.fill(pink);
  a.poly([(15, 1), (9, 6), (13, 6), (10, 10), (17, 4.5), (13, 4.5)], lime);
  a.edge(lime, limeDark);
  for (final (x, y) in const [(2, 2), (23, 2), (2, 8), (23, 8)]) {
    a.set(x, y, 0xFFB8B4C0);
  }
  _chips(a, pink, count: 4);
  return a.px;
}

// ---------------------------------------------------------------- garage

/// A locker door (22×104) in [kind]: pink with a cream starburst, teal
/// with an alien in pink flames, lime with a checker patch and a bolt.
/// Vents and handle are built; number plate, dents and chips are here.
Uint32List lockerArt(String kind) {
  final a = Art(22, 104, kind.hashCode);
  final (base, dark, light) = switch (kind) {
    'pink' => (0xFFE8508E, 0xFFB83A70, 0xFFFF7AAE),
    'teal' => (_teal, _tealDark, 0xFF4AC0C4),
    _ => (0xFFB4E040, 0xFF84B02E, 0xFFCCF060),
  };
  a.fill(base);
  a.rect(0, 0, 22, 1, light);
  a.rect(0, 0, 1, 104, light);
  a.rect(21, 0, 1, 104, dark);
  a.rect(0, 103, 22, 1, dark);
  switch (kind) {
    case 'pink':
      _burst(a, 11, 52, 11, 4, paper, n: 8, turn: 0.3);
      _burst(a, 11, 52, 5, 2.2, yellow, n: 8, turn: 0.3);
    case 'teal':
      for (final (x, h) in const [(4.0, 30.0), (11.0, 38.0), (18.0, 30.0)]) {
        _flame(a, x, 74, 7, h, hotPink, pink);
      }
      _alienFace(a, 11, 40, 7);
    default:
      _checker(a, 3, 60, 5, 6, 3, paper, base);
      a.poly([
        (14, 20),
        (7, 36),
        (11, 36),
        (8, 50),
        (16, 32),
        (12, 32),
      ], purple);
      a.edge(purple, plum);
  }
  // A number plate and a dent (a darker smudge with a lit lip).
  a.rect(8, 8, 6, 3, 0xFFC8D0DA);
  a.set(10, 9, ink);
  a.set(11, 9, ink);
  a.rect(4, 86, 4, 2, dark);
  a.rect(4, 85, 4, 1, light);
  a.dither(base, dark, 1, y0: 92);
  _chips(a, base, count: 14);
  return a.px;
}

/// A sofa cushion's fabric (40×40, 0.8 m): purple weave rows, a taped
/// cross (cream gaffer tape, a lit edge) off the middle.
Uint32List sofaTapeArt() {
  final a = Art(40, 40, 37);
  const fab = 0xFF7A4AB8, fabDark = 0xFF5E3896, tape = 0xFFE8DCC0;
  a.fill(fab);
  for (var y = 0; y < 40; y += 4) {
    a.rect(0, y, 40, 1, fabDark);
  }
  a.c.line(8, 9, 26, 25, tape, size: 3);
  a.c.line(26, 9, 8, 25, tape, size: 3);
  a.specks(14, tape, 0xFFC8BCA0);
  a.specks(20, fab, 0xFF8C5CC8);
  return a.px;
}

/// A throw pillow (16×16): lime and cream checks, a darker seam round.
Uint32List pillowCheckArt() {
  final a = Art(16, 16, 39);
  _checker(a, 0, 0, 4, 4, 4, lime, paper);
  a.border(limeDark);
  return a.px;
}

/// The vending machine's lit window (34×70): five shelves of bottles in
/// world colours, their caps, labels, a cool glow behind.
Uint32List vendWindowArt() {
  final a = Art(34, 70, 41);
  a.fill(0xFFB8E8F0);
  for (var y = 0; y < 70; y += 2) {
    a.rect(0, y, 34, 1, 0xFFA8DCE8);
  }
  const drinks = [pink, lime, cyan, orange, purple, yellow];
  for (var row = 0; row < 5; row++) {
    final shelf = 13 + row * 14;
    a.rect(0, shelf, 34, 2, 0xFF8C9AA8);
    for (var k = 0; k < 4; k++) {
      final x = 2 + k * 8;
      final c = drinks[(row + k) % drinks.length];
      a.rect(x + 1, shelf - 10, 3, 2, 0xFFF4EEDC);
      a.rect(x, shelf - 8, 5, 8, c);
      a.rect(x, shelf - 5, 5, 2, paper);
      a.set(x + 2, shelf - 4, ink);
      a.set(x, shelf - 8, shade2(c));
    }
  }
  a.border(0xFF5A6A7A);
  return a.px;
}

/// The vending machine's side (34×77): orange, a big cream starburst
/// with a pink heart, chips.
Uint32List vendSideArt() {
  final a = Art(34, 77, 43);
  a.fill(_ember);
  _burst(a, 17, 34, 16, 7, paper, n: 9, turn: 0.1);
  _burst(a, 17, 34, 8, 3.5, hotPink, n: 9, turn: 0.1);
  a.dither(_ember, _emberDark, 1, y0: 66);
  _chips(a, _ember, count: 12);
  return a.px;
}

/// The coin panel (13×26): a two-digit display, a 3×4 keypad, a coin
/// slot, a return button.
Uint32List vendPanelArt() {
  final a = Art(13, 26, 45);
  a.fill(0xFFC8D0DA);
  a.rect(2, 2, 9, 4, ink);
  a.rect(3, 3, 2, 2, lime);
  a.rect(6, 3, 2, 2, lime);
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 3; c++) {
      a.rect(2 + c * 3, 8 + r * 3, 2, 2, r == 3 && c == 2 ? pink : 0xFF6A7280);
    }
  }
  a.rect(5, 21, 3, 3, ink);
  a.set(6, 22, 0xFFC8D0DA);
  a.border(0xFF8C9096);
  return a.px;
}

/// An arcade cabinet's side as seen from +x (36×81, 0.74 × 1.69 m, its
/// front at the left): the cabinet's outline filled in [kind]'s colour
/// (pink with a cream starburst, teal with pink and cream flames), a
/// dark t-molding edge, chips low down; clear outside.
Uint32List arcadeSideArt(String kind) {
  const w = 36, h = 81;
  final a = Art(w, h, kind.hashCode);
  // (Metres to texels: z from 0.34 at the front (x 0) to -0.40.)
  double tx(double z) => (0.34 - z) / 0.74 * w;
  double ty(double y) => (1.69 - y) / 1.69 * h;
  final outline = [
    (tx(0.33), ty(0.05)),
    (tx(0.21), ty(0.05)),
    (tx(0.21), ty(0.89)),
    (tx(0.33), ty(0.91)),
    (tx(0.33), ty(0.99)),
    (tx(0.05), ty(1.05)),
    (tx(0.05), ty(1.56)),
    (tx(0.17), ty(1.58)),
    (tx(0.17), ty(1.68)),
    (tx(-0.39), ty(1.68)),
    (tx(-0.39), ty(0.05)),
  ];
  final (base, dark) = kind == 'star'
      ? (0xFFE8508E, 0xFFB83A70)
      : (_teal, _tealDark);
  a.poly(outline, base);
  if (kind == 'star') {
    _burst(a, 18, 48, 13, 5, paper, n: 8, turn: 0.25);
    _burst(a, 18, 48, 6, 2.5, lime, n: 8, turn: 0.25);
  } else {
    for (final (x, fh) in const [(9.0, 44.0), (18.0, 56.0), (27.0, 40.0)]) {
      _flame(a, x, 78, 11, fh, hotPink, paper);
    }
  }
  // (Art only inside the outline.)
  final mask = Art(w, h);
  mask.poly(outline, 1);
  for (var i = 0; i < a.px.length; i++) {
    if (mask.px[i] == 0) a.px[i] = 0;
  }
  a.dither(base, dark, 1, y0: 72);
  _chips(a, base, count: 10);
  a.edge(base, ink);
  return a.px;
}

/// A marquee (48×7): sun rays and ZAP, or flames and NEO.
Uint32List marqueeArt(String kind) {
  final a = Art(48, 7, kind.hashCode);
  if (kind == 'sun') {
    a.fill(yellow);
    for (var k = 0; k < 10; k++) {
      final t = -math.pi / 2 + (k + 0.5) * math.pi / 10;
      a.poly([
        (24, 7),
        (24 + math.sin(t) * 40, 7 - math.cos(t).abs() * 12 - 1),
        (24 + math.sin(t + 0.12) * 40, 7 - math.cos(t + 0.12).abs() * 12 - 1),
      ], orange);
    }
    a.rect(15, 0, 19, 7, hotPink);
    _word(a, 'ZAP', 16, 1, paper);
  } else {
    a.fill(hotPink);
    for (var x = 1; x < 48; x += 6) {
      _flame(a, x + 2.0, 7, 6, 6, orange, yellow);
    }
    a.rect(15, 0, 19, 7, plumDark);
    _word(a, 'NEO', 16, 1, lime);
  }
  return a.px;
}

/// An arcade screen (32×24): [kind] 'a' a night city with a ship and
/// shots, 'b' a sunset road with a racer; scanlines, a dark bezel edge.
Uint32List arcadeScreenArt(String kind) {
  final a = Art(32, 24, kind.hashCode);
  final skies = kind == 'a'
      ? const [0xFF3A2E8A, 0xFF4A3EA8, 0xFF6A5CC8, 0xFF8C7CE0]
      : const [0xFFFF7AAE, 0xFFFF9A7A, 0xFFFFC05A, 0xFFFFD84A];
  for (var y = 0; y < 24; y++) {
    a.rect(0, y, 32, 1, skies[(y * 4 ~/ 16).clamp(0, 3)]);
  }
  if (kind == 'a') {
    for (final (x, w, top) in const [
      (0, 5, 14),
      (5, 4, 10),
      (9, 6, 16),
      (15, 4, 12),
      (19, 5, 15),
      (24, 4, 9),
      (28, 4, 13),
    ]) {
      a.rect(x, top, w, 24 - top, 0xFF2A1E5A);
      for (var y = top + 2; y < 22; y += 3) {
        a.set(x + 1, y, yellow);
      }
    }
    a.poly([(6, 6), (12, 8), (6, 10)], cyan);
    a.rect(14, 8, 2, 1, lime);
    a.rect(19, 8, 2, 1, lime);
    a.star(25, 5, 2.5, 1, pink);
  } else {
    a.disc(16, 9, 5, 5, paper);
    a.poly([(0, 24), (13, 12), (19, 12), (32, 24)], 0xFF3A2E4A);
    a.poly([(15.5, 13), (16.5, 13), (17.5, 24), (14.5, 24)], yellow);
    a.rect(12, 18, 8, 3, hotPink);
    a.rect(13, 17, 6, 1, cyan);
  }
  for (var y = 1; y < 24; y += 2) {
    for (var x = 0; x < 32; x++) {
      a.px[y * 32 + x] = shade2(a.px[y * 32 + x], 0.86);
    }
  }
  a.border(0xFF1E1A2A);
  return a.px;
}

/// The garage mural (108×60, 2.7 × 1.5 m): a big cream and pink shard
/// burst, SK8 in fat leaning letters (two bands, an ink outline, a block
/// shadow), lime drips, a sprayed halo; clear outside.
Uint32List muralArt() {
  const w = 108, h = 60;
  final a = Art(w, h, 47);
  // The burst behind: long shards from the middle.
  for (var k = 0; k < 10; k++) {
    final t = k * math.pi / 5 + 0.3;
    final r = k.isEven ? 54.0 : 42.0;
    a.poly([
      (54 + math.sin(t - 0.22) * 14, 28 - math.cos(t - 0.22) * 11),
      (54 + math.sin(t) * r, 28 - math.cos(t) * r * 0.55),
      (54 + math.sin(t + 0.22) * 14, 28 - math.cos(t + 0.22) * 11),
    ], k.isEven ? hotPink : lime);
  }
  a.disc(54, 28, 14, 10, hotPink);
  final shadow = Art(w, h);
  _word(shadow, 'SK8', 19 + 3, 15 + 3, plumDark, s: 4);
  final letters = Art(w, h);
  _word(letters, 'SK8', 19, 15, paper, s: 4);
  for (var i = 0; i < letters.px.length; i++) {
    final y = i ~/ w;
    if (letters.px[i] != 0) {
      a.px[i] = y < 24 ? paper : (y < 30 ? pink : hotPink);
    } else if (shadow.px[i] != 0) {
      a.px[i] = plumDark;
    }
  }
  // Ink round the letters (texels next to a letter that are not one).
  final add = <int>[];
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (letters.get(x, y) != 0) continue;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        if (letters.get(x + dx, y + dy) != 0) {
          add.add(y * w + x);
          break;
        }
      }
    }
  }
  for (final i in add) {
    a.px[i] = ink;
  }
  // Shine dashes and drips.
  for (final (x, y) in const [(21, 16), (45, 16), (69, 16)]) {
    a.rect(x, y, 3, 1, paper);
  }
  for (final (x, len) in const [(24, 10), (40, 7), (58, 9), (80, 8), (88, 5)]) {
    for (var y = 36; y < 36 + len; y++) {
      a.set(x, y, lime);
    }
    a.rect(x, 36 + len, 2, 2, lime);
  }
  a.outline(pink);
  a.specks(60, pink, 0);
  return a.px;
}

/// A spray can's label (8×14): [kind] a yellow bolt on teal, a cream
/// star on pink, or cream drips on lime.
Uint32List canLabelArt(String kind) {
  final a = Art(8, 14, kind.hashCode);
  switch (kind) {
    case 'bolt':
      a.fill(_teal);
      a.poly([
        (5, 1),
        (1.5, 7.5),
        (4, 7.5),
        (2.5, 13),
        (6.5, 6),
        (4, 6),
      ], yellow);
    case 'star':
      a.fill(hotPink);
      a.star(4, 7, 3.6, 1.6, paper);
    default:
      a.fill(lime);
      a.rect(0, 0, 8, 3, paper);
      for (final (x, len) in const [(1, 4), (3, 7), (6, 5)]) {
        a.rect(x, 3, 1, len, paper);
      }
  }
  return a.px;
}

/// [c] a step darker ([k] of its brightness).
int shade2(int c, [double k = 0.72]) {
  int ch(int v) => (v * k).round().clamp(0, 255);
  return 0xFF000000 |
      ch(c >> 16 & 0xFF) << 16 |
      ch(c >> 8 & 0xFF) << 8 |
      ch(c & 0xFF);
}
