/// Pictures drawn in code with pixel_kit for the door and window styles
/// (painted panes, a steel door's braces, shutter slats, glass blocks)
/// and for the decals (two tags, two sticker bombs, a splat, a spill, two
/// drips, a taped crack). The kitchen / garage pack's renders were only
/// the brief: shapes, colours and sizes. Every picture here is our own,
/// in ROOM_STYLE.md's world colours, with our own made-up tag words, at
/// 64 texels a metre for decals, reduced to 15-bit colour.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'pack_art.dart' show to15;
import 'skater_art.dart';
import 'skater_graphics.dart';

/// [a]'s texels reduced to 15-bit colour (clear stays clear).
Uint32List _done(Art a) {
  for (var i = 0; i < a.px.length; i++) {
    if (a.px[i] != 0) a.px[i] = to15(a.px[i]);
  }
  return a.px;
}

// ------------------------------------------------------------ openings

/// A painted pane: blue glass with two pale bands across it on the
/// slant, a darker rim along the bottom and right.
Art _paneArt() {
  final a = Art(32, 32, 5);
  a.fill(0xFF4A90D8);
  a.dither(0xFF4A90D8, 0xFF5AA0E0, 1, y1: 12);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final k = x + y;
      if (k >= 14 && k < 19) a.set(x, y, 0xFF8CC4F0);
      if (k == 22 || k == 23) a.set(x, y, 0xFF7AB4EC);
    }
  }
  a.rect(0, 31, 32, 1, 0xFF3A70B8);
  a.rect(31, 0, 1, 32, 0xFF3A70B8);
  return a;
}

/// The pane with yellow tape crossed on it and a crack.
Uint32List _tapedPane() {
  final a = _paneArt();
  const tape = 0xFFF0C840, tapeDark = 0xFFC8A030;
  a.c.line(5, 26, 26, 5, tape, size: 4);
  a.c.line(6, 6, 25, 25, tape, size: 4);
  a.edge(tape, tapeDark);
  for (final (x, y) in const [(9, 13), (10, 12), (11, 12), (12, 11)]) {
    a.set(x, y, 0xFFD8ECF8);
  }
  a.c.line(20, 22, 27, 29, 0xFFD8ECF8);
  return _done(a);
}

/// A steel door's face: purple, an X brace in each half (lit top left,
/// shaded bottom right), rivets along the braces' ends, a few chips.
Uint32List _steelDoor() {
  final a = Art(40, 84, 9);
  const base = 0xFF7A4AB0, brace = 0xFF9464C8;
  const lit = 0xFFAE84DC, dark = 0xFF5A3488;
  a.fill(base);
  for (final (y0, y1) in const [(6, 40), (45, 79)]) {
    for (final (x0, x1) in const [(6, 34), (34, 6)]) {
      a.c.line(x0, y0, x1, y1, brace, size: 5);
    }
  }
  // (Bands: the lit edge where the texel above-left is the plain face.)
  final add = <(int, int, int)>[];
  for (var y = 1; y < 83; y++) {
    for (var x = 1; x < 39; x++) {
      if (a.get(x, y) != brace) continue;
      if (a.get(x - 1, y - 1) == base) add.add((x, y, lit));
      if (a.get(x + 1, y + 1) == base) add.add((x, y, dark));
    }
  }
  for (final (x, y, c) in add) {
    a.set(x, y, c);
  }
  for (final (x, y) in const [
    (6, 6),
    (33, 6),
    (6, 39),
    (33, 39),
    (6, 45),
    (33, 45),
    (6, 78),
    (33, 78),
  ]) {
    a.rect(x, y, 2, 2, 0xFFD0C8DC);
  }
  for (final (x, y) in const [(15, 30), (28, 60), (9, 70)]) {
    a.rect(x, y, 2, 1, 0xFF8C9096);
  }
  return _done(a);
}

/// A shutter's slats: bands of four rows (lit, two mid, a dark groove),
/// a few rust specks low down.
Uint32List _shutterSlats() {
  final a = Art(32, 16, 11);
  const rows = [0xFFB0A8B4, 0xFF948C9A, 0xFF8A8290, 0xFF5E5866];
  for (var y = 0; y < 16; y++) {
    a.rect(0, y, 32, 1, rows[y % 4]);
  }
  for (final (x, y) in const [(5, 10), (6, 10), (21, 13), (27, 6)]) {
    a.set(x, y, 0xFF8E4A28);
  }
  return _done(a);
}

/// A glass block: lime, a lit inner square with a wavy line, a darker
/// rim, a glint at the top left.
Uint32List _glassBlock() {
  final a = Art(16, 16, 13);
  a.fill(0xFF7AB830);
  a.rect(2, 2, 12, 12, 0xFF9CD838);
  a.rect(4, 4, 8, 8, 0xFFB8EC58);
  for (var x = 4; x < 12; x++) {
    a.set(x, 7 + ((x ~/ 2).isEven ? 0 : 1), 0xFF9CD838);
  }
  a.rect(0, 15, 16, 1, 0xFF5A8A24);
  a.rect(15, 0, 1, 16, 0xFF5A8A24);
  a.rect(3, 3, 2, 1, 0xFFF0FFD0);
  a.set(3, 4, 0xFFF0FFD0);
  return _done(a);
}

// ------------------------------------------------------------ decals

/// Our chunky 5×5 letters for the tags.
const _letters = <String, List<String>>{
  'B': ['1111.', '1...1', '1111.', '1...1', '1111.'],
  'A': ['.111.', '1...1', '11111', '1...1', '1...1'],
  'M': ['1...1', '11.11', '1.1.1', '1...1', '1...1'],
  'N': ['1...1', '11..1', '1.1.1', '1..11', '1...1'],
  'E': ['11111', '1....', '1111.', '1....', '11111'],
  'O': ['.111.', '1...1', '1...1', '1...1', '.111.'],
};

/// [word] in fat leaning letters ([s] texels a letter cell), filled by
/// [fill] (by row), from ([x0], [y0]).
void _word(
  Art a,
  String word,
  int s,
  int x0,
  int y0,
  int Function(int y) fill, {
  int gap = 2,
}) {
  for (final (i, ch) in word.split('').indexed) {
    final rows = _letters[ch]!;
    for (var r = 0; r < 5; r++) {
      for (var k = 0; k < 5; k++) {
        if (rows[r][k] != '1') continue;
        for (var y = 0; y < s; y++) {
          for (var x = 0; x < s; x++) {
            final py = y0 + r * s + y;
            final lean = ((y0 + 5 * s - py) / 3).round();
            a.set(x0 + i * (5 * s + gap) + k * s + x + lean, py, fill(py));
          }
        }
      }
    }
  }
}

/// Drips down from texels of [col] at the bottom of the shape: at the
/// columns [xs], [lens] long, a round drop at each end.
void _drips(Art a, int col, List<int> xs, List<int> lens, {int width = 2}) {
  for (final (i, x) in xs.indexed) {
    var y = a.h - 1;
    while (y > 0 && a.get(x, y) != col) {
      y--;
    }
    if (y <= 0) continue;
    final end = math.min(a.h - 3, y + lens[i % lens.length]);
    a.rect(x, y, width, end - y, col);
    a.disc(x + width / 2, end.toDouble(), width / 2 + 0.8, 1.6, col);
  }
}

/// The pink tag (1.4 × 0.94 m): "BAM" in lime and pale yellow, a fat pink
/// outline with spikes off it, pink and lime drips, a sprayed halo.
Uint32List _pinkTag() {
  final a = Art(90, 60, 21);
  const lime = 0xFFC8F04A, pale = 0xFFF4F0B0, pink = 0xFFFF4AA0;
  const pinkDark = 0xFFC02A78;
  _word(a, 'BAM', 5, 8, 12, (y) => y < 20 ? pale : lime, gap: 3);
  a.outline(pink, times: 2);
  // Spikes: sharp points thrown off the outline.
  for (final (x, y, dx, dy) in const [
    (10, 12, -6, -7),
    (40, 11, 2, -9),
    (72, 12, 8, -6),
    (86, 30, 3, 2),
    (6, 36, -5, 4),
  ]) {
    a.poly([
      (x - 2.0, y + 0.0),
      (x + 2.0, y + 0.0),
      (x + dx + 0.0, y + dy + 0.0),
    ], pink);
  }
  a.edge(pink, pinkDark);
  _drips(a, pinkDark, const [14, 30, 52, 70], const [9, 14, 7, 12]);
  _drips(a, lime, const [22, 60], const [6, 9]);
  a.specks(30, 0, pink);
  return _done(a);
}

/// The cyan tag (1.4 × 1.05 m): "NEO" in cyan with a pale top band, a
/// purple outline, a four-point sparkle, drips.
Uint32List _cyanTag() {
  final a = Art(90, 67, 23);
  const cyan = 0xFF38D8F0, pale = 0xFFB8F4FC, purple = 0xFF7A3ED0;
  const purpleDark = 0xFF4E2490;
  _word(a, 'NEO', 5, 6, 20, (y) => y < 27 ? pale : cyan, gap: 3);
  a.outline(purple, times: 2);
  a.star(78, 12, 9, 2.5, purple, n: 4);
  a.star(78, 12, 6, 1.6, pale, n: 4);
  a.edge(purple, purpleDark);
  _drips(a, purpleDark, const [12, 33, 47, 66], const [12, 8, 15, 9]);
  _drips(a, cyan, const [26, 56], const [7, 10]);
  a.specks(24, 0, cyan);
  return _done(a);
}

/// One die-cut sticker drawn by [draw] onto [into] with a paper rim and
/// a dark edge under its right and bottom (so stacked ones read apart).
void _slap(Art into, void Function(Art s) draw) {
  final s = Art(into.w, into.h, into.w * 31 + into.h);
  draw(s);
  s.outline(paper, diagonal: true);
  for (var y = 0; y < into.h; y++) {
    for (var x = 0; x < into.w; x++) {
      final c = s.get(x, y);
      if (c != 0) {
        into.set(x, y, c);
      } else if (s.get(x - 1, y - 1) != 0 && into.get(x, y) != 0) {
        into.set(x, y, plumDark);
      }
    }
  }
}

/// An alien face: a lime head, two slanted ink eyes.
void _alien(Art s, double cx, double cy, double r) {
  s.poly([
    (cx - r, cy - r * 0.3),
    (cx - r * 0.6, cy - r),
    (cx + r * 0.6, cy - r),
    (cx + r, cy - r * 0.3),
    (cx + r * 0.35, cy + r * 0.8),
    (cx, cy + r),
    (cx - r * 0.35, cy + r * 0.8),
  ], lime);
  s.poly([
    (cx - r * 0.8, cy - r * 0.3),
    (cx - r * 0.15, cy - r * 0.05),
    (cx - r * 0.3, cy + r * 0.4),
  ], ink);
  s.poly([
    (cx + r * 0.8, cy - r * 0.3),
    (cx + r * 0.15, cy - r * 0.05),
    (cx + r * 0.3, cy + r * 0.4),
  ], ink);
}

/// A sticker bomb (0.64 × 0.53 m): a checker square, a bolt, an alien on
/// purple, a pink star, a small star square, slapped over each other.
Uint32List _stickers() {
  final a = Art(41, 34, 27);
  _slap(a, (s) {
    for (var y = 0; y < 10; y++) {
      for (var x = 0; x < 10; x++) {
        s.set(20 + x, 3 + y, ((x ~/ 2) + (y ~/ 2)).isEven ? purple : pink);
      }
    }
  });
  _slap(a, (s) {
    s.poly([(35, 2), (29, 11), (33, 11), (30, 19), (37, 8), (33, 8)], yellow);
    s.edge(yellow, orange);
  });
  _slap(a, (s) {
    s.rect(3, 8, 16, 16, plum);
    _alien(s, 11, 16, 6);
  });
  _slap(a, (s) {
    s.star(28, 22, 9, 4, pink);
    s.star(28, 22, 4, 1.8, paper);
    s.edge(pink, pinkDark);
  });
  _slap(a, (s) {
    s.rect(4, 26, 7, 6, purple);
    s.star(7.5, 29, 3, 1.3, yellow);
  });
  return _done(a);
}

/// The second sticker bomb (0.6 × 0.5 m): a big pink star, an alien on
/// purple, a star square, lime sparkles.
Uint32List _stickersAlt() {
  final a = Art(38, 32, 29);
  for (final (x, y) in const [(8.0, 5.0), (33.0, 22.0)]) {
    a.star(x, y, 4, 1.2, lime, n: 4);
  }
  _slap(a, (s) {
    s.rect(24, 3, 10, 10, purple);
    s.star(29, 8, 4, 1.8, paper);
  });
  _slap(a, (s) {
    s.star(12, 15, 11, 5, pink);
    s.edge(pink, pinkDark);
  });
  _slap(a, (s) {
    s.rect(17, 14, 14, 14, plum);
    _alien(s, 24, 21, 5.5);
  });
  _slap(a, (s) {
    s.rect(5, 24, 7, 6, pink);
    s.star(8.5, 27, 2.6, 1.1, lime);
  });
  return _done(a);
}

/// A splat (0.8 × 0.72 m, on the floor): an orange blob, droplets thrown
/// out, a lit rim at the top left, a darker edge.
Uint32List _splat() {
  final a = Art(51, 46, 31);
  const col = 0xFFFF8A2A, lit = 0xFFFFB86A, dark = 0xFFC85A14;
  a.disc(24, 23, 13, 11, col);
  a.disc(33, 17, 6, 5, col);
  a.disc(16, 30, 6, 5, col);
  a.disc(28, 31, 5, 4, col);
  for (final (x, y, r) in const [
    (44.0, 9.0, 2.2),
    (47.0, 20.0, 1.6),
    (6.0, 37.0, 2.0),
    (10.0, 8.0, 1.5),
    (38.0, 40.0, 1.8),
    (3.0, 22.0, 1.2),
  ]) {
    a.disc(x, y, r, r, col);
  }
  a.c.line(36, 14, 43, 10, col, size: 2);
  a.c.line(13, 33, 7, 36, col, size: 2);
  a.edge(col, dark);
  for (var y = 1; y < 46; y++) {
    for (var x = 1; x < 51; x++) {
      if (a.get(x, y) == col && a.get(x - 1, y - 1) == 0) a.set(x, y, lit);
    }
  }
  return _done(a);
}

/// A spill (1 × 0.48 m, on the floor): a flat purple puddle, a pale shine
/// along it, a darker rim, two drops off its end.
Uint32List _spill() {
  final a = Art(64, 31, 33);
  const col = 0xFF8C4ACC, shine = 0xFFC08CF0, dark = 0xFF5E2C94;
  a.disc(24, 16, 20, 10, col);
  a.disc(42, 14, 14, 8, col);
  a.disc(14, 20, 9, 6, col);
  a.disc(55, 23, 3.5, 2.5, col);
  a.disc(60, 27, 2, 1.5, col);
  a.edge(col, dark);
  for (final (x, y, w) in const [(14, 11, 10), (30, 9, 8), (40, 10, 6)]) {
    a.rect(x, y, w, 2, shine);
  }
  a.rect(18, 19, 5, 1, shine);
  return _done(a);
}

/// A drip (from high on a wall): a ragged band, runs of [col] down from
/// it of many lengths, each ending in a drop, lit down their left.
Uint32List _drip(int w, int h, int col, int lit, int dark, int seed) {
  final a = Art(w, h, seed);
  for (var x = 0; x < w; x++) {
    final depth = 6 + ((x * 7 + seed) % 5) - ((x ~/ 6).isEven ? 0 : 2);
    a.rect(x, 0, 1, depth, col);
  }
  final xs = <int>[for (var x = 2; x < w - 3; x += 5 + a.next(3)) x];
  for (final x in xs) {
    final len = 8 + a.next(h - 16);
    final width = 2 + a.next(2);
    a.rect(x, 4, width, len, col);
    a.disc(x + width / 2, 4.0 + len, width / 2 + 0.9, 1.8, col);
  }
  a.edge(col, dark);
  for (var y = 0; y < h; y++) {
    for (var x = 1; x < w; x++) {
      if (a.get(x, y) == col &&
          a.get(x - 1, y) != col &&
          a.get(x - 1, y) != lit) {
        a.set(x, y, lit);
      }
    }
  }
  return _done(a);
}

/// A crack (0.36 × 0.73 m): a jagged dark split with a lit lip, two
/// strips of tan tape across it.
Uint32List _crack() {
  final a = Art(23, 47, 37);
  const split = 0xFF3A2450, lip = 0xFF9A84B0;
  const tape = 0xFFD8B878, tapeLit = 0xFFEED4A0, tapeDark = 0xFFB09058;
  final pts = [(12, 0), (9, 8), (14, 15), (8, 24), (13, 31), (9, 39), (12, 46)];
  for (var i = 0; i + 1 < pts.length; i++) {
    a.c.line(
      pts[i].$1,
      pts[i].$2,
      pts[i + 1].$1,
      pts[i + 1].$2,
      split,
      size: 2,
    );
  }
  a.c.line(14, 15, 19, 12, split);
  a.c.line(8, 24, 4, 27, split);
  a.outline(lip);
  for (final (y, tilt) in const [(10, 2), (33, -2)]) {
    a.poly([
      (1.0, y - 3.0 + tilt),
      (22.0, y - 3.0 - tilt),
      (22.0, y + 3.0 - tilt),
      (1.0, y + 3.0 + tilt),
    ], tape);
    a.edge(tape, tapeDark);
    a.c.line(2, y - 2 + tilt, 21, y - 2 - tilt, tapeLit);
  }
  return _done(a);
}

/// The decal pictures: (id, texels across, down).
const decalArtSizes = <(String, int, int)>[
  ('pink_tag', 90, 60),
  ('cyan_tag', 90, 67),
  ('stickers', 41, 34),
  ('stickers_alt', 38, 32),
  ('splat', 51, 46),
  ('spill', 64, 31),
  ('teal_drip', 52, 40),
  ('pink_drip', 51, 42),
  ('crack', 23, 47),
];

Uint32List _decal(String id) => switch (id) {
  'pink_tag' => _pinkTag(),
  'cyan_tag' => _cyanTag(),
  'stickers' => _stickers(),
  'stickers_alt' => _stickersAlt(),
  'splat' => _splat(),
  'spill' => _spill(),
  'teal_drip' => _drip(52, 40, 0xFF2AB8B0, 0xFF7AE4DC, 0xFF1A8078, 41),
  'pink_drip' => _drip(51, 42, 0xFFFF4AA0, 0xFFFF9ACC, 0xFFC02A78, 43),
  _ => _crack(),
};

/// The openings' and decals' textures, by id.
final Map<String, RoomTexture> surfaceTextures = {
  'op_pane': RoomTexture.drawn('op_pane', 32, 32, () => _done(_paneArt())),
  'op_pane_tape': RoomTexture.drawn('op_pane_tape', 32, 32, _tapedPane),
  'op_steel': RoomTexture.drawn('op_steel', 40, 84, _steelDoor),
  'op_shutter': RoomTexture.drawn('op_shutter', 32, 16, _shutterSlats),
  'op_glassblock': RoomTexture.drawn('op_glassblock', 16, 16, _glassBlock),
  for (final (id, w, h) in decalArtSizes)
    'decal_$id': RoomTexture.drawn('decal_$id', w, h, () => _decal(id)),
};
