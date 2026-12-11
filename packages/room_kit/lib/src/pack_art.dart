/// The kitchen / garage pack's surfaces as room finishes: eleven of the
/// pack's tiles (reduced to 15-bit colour and at most 32 colours by
/// tool/pack_art.py, 32 texels a metre: 4 m a repeat, nearest), and what
/// we draw ourselves with pixel_kit where the pack had a picture: the
/// paint splats on the concrete and three wallpapers (bolts, orbits,
/// stars, 2 m a repeat, set out in a half drop).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'finishes.dart';
import 'skater_graphics.dart';

part 'pack_art.g.dart';

/// [c] reduced to 15-bit colour (5 bits a channel, as PS1 pages are).
int to15(int c) {
  int ch(int v) => (v >> 3) * 255 ~/ 31;
  return 0xFF000000 |
      ch(c >> 16 & 0xFF) << 16 |
      ch(c >> 8 & 0xFF) << 8 |
      ch(c & 0xFF);
}

Uint32List _decodeTile(String id) {
  final (w, h, pal, b64) = _packArt[id]!;
  final idx = base64Decode(b64);
  final px = Uint32List(w * h);
  for (var i = 0; i < idx.length; i++) {
    px[i] = pal[idx[i]];
  }
  return px;
}

final _cache = <String, Uint32List>{};

/// The pack tile [id]'s texels (128 square).
Uint32List packTile(String id) =>
    _cache.putIfAbsent(id, () => _decodeTile(id));

/// The concrete with our own paint splats on it (a pink and a cyan one:
/// a blob, a lit rim at the top left, droplets thrown out one way).
Uint32List _concrete() {
  final px = Uint32List.fromList(packTile('concrete'));
  final a = Art(128, 128, 41);
  void splat(double cx, double cy, double r, int col, int lit, int dark) {
    a.disc(cx, cy, r, r * 0.8, col);
    a.disc(cx + r * 0.7, cy - r * 0.3, r * 0.45, r * 0.4, col);
    a.disc(cx - r * 0.6, cy + r * 0.5, r * 0.4, r * 0.35, col);
    for (final (dx, dy, s) in const [
      (1.8, -0.9, 0.22),
      (2.3, -0.2, 0.16),
      (-1.7, 1.2, 0.18),
      (0.4, 1.9, 0.14),
    ]) {
      a.disc(cx + dx * r, cy + dy * r, r * s + 0.6, r * s + 0.6, col);
    }
    a.edge(col, dark);
    // (The lit rim: texels whose upper left neighbour is bare.)
    for (var y = 1; y < 128; y++) {
      for (var x = 1; x < 128; x++) {
        if (a.get(x, y) == col && a.get(x - 1, y - 1) == 0) a.set(x, y, lit);
      }
    }
  }

  splat(34, 40, 6, 0xFFE0408A, 0xFFFF7AB8, 0xFFA02A64);
  splat(92, 96, 5, 0xFF2AA8B8, 0xFF6ADCE4, 0xFF1A7480);
  for (var i = 0; i < px.length; i++) {
    if (a.px[i] != 0) px[i] = to15(a.px[i]);
  }
  return px;
}

/// A wallpaper: [bg] paper with a calm two-step mottle, four motifs a
/// 64-texel page (2 m: one a metre, every other column dropped half a
/// step), small dots between; every colour 15-bit.
Uint32List _paper(
  int bg,
  int dot,
  void Function(Art a, double cx, double cy) motif,
) {
  final a = Art(64, 64, bg);
  a.fill(bg);
  // (Mottle: soft lighter and darker patches in a 2×2 dither.)
  final light = shade(bg, 1.06), dark = shade(bg, 0.94);
  for (var k = 0; k < 9; k++) {
    final x = a.next(64), y = a.next(64), r = 3 + a.next(4);
    for (var j = -r; j <= r; j++) {
      for (var i = -r; i <= r; i++) {
        if (i * i + j * j > r * r || (x + i + y + j).isOdd) continue;
        final px = (x + i) % 64, py = (y + j) % 64;
        if (a.get(px, py) == bg) a.set(px, py, k.isEven ? light : dark);
      }
    }
  }
  for (final (x, y) in const [(16, 8), (16, 40), (48, 24), (48, 56)]) {
    motif(a, x.toDouble(), y.toDouble());
  }
  for (final (x, y) in const [(31, 6), (31, 38), (63, 22), (63, 54)]) {
    a.rect(x, y, 2, 2, dot);
  }
  for (var i = 0; i < a.px.length; i++) {
    a.px[i] = to15(a.px[i]);
  }
  return a.px;
}

/// A fat lightning bolt (14 texels tall) with a dark edge down its right.
void _bolt(Art a, double cx, double cy) {
  const fill = 0xFFD8F04A, edge = 0xFF7CA82A;
  a.poly([
    (cx + 3, cy - 7),
    (cx - 4, cy + 1),
    (cx - 0.5, cy + 1),
    (cx - 3, cy + 7),
    (cx + 4.5, cy - 1.5),
    (cx + 0.5, cy - 1.5),
    (cx + 5, cy - 7),
  ], fill);
  a.edge(fill, edge);
}

/// A ringed planet: a cream ball in two bands, a dark ring across it.
void _orbit(Art a, double cx, double cy) {
  const ball = 0xFFF8E4B8, band = 0xFFE8B878, ring = 0xFF3A2450;
  a.disc(cx, cy, 5.5, 5.5, ball);
  a.rect(cx.round() - 5, cy.round() + 2, 11, 2, band);
  a.poly([
    (cx - 10, cy + 0.5),
    (cx + 10, cy - 1.5),
    (cx + 10, cy + 0.5),
    (cx - 10, cy + 2.5),
  ], ring);
  a.set(cx.round() - 2, cy.round() - 3, 0xFFFFF8E8);
}

/// A four-point sparkle with a lighter middle.
void _sparkle(Art a, double cx, double cy) {
  const fill = 0xFFFFB07A, core = 0xFFFFE0B8;
  a.star(cx, cy, 8, 2.2, fill, n: 4);
  a.disc(cx, cy, 1.6, 1.6, core);
}

/// A finish from a pack tile (4 m a repeat, 128 texels).
RoomFinish _tile(
  String id,
  String label,
  Set<FinishUse> uses,
  int colour, {
  Uint32List Function()? source,
  String? tile,
}) => RoomFinish(
  id,
  label,
  uses,
  colour,
  (_) {},
  metres: 4,
  size: 128,
  source: source ?? () => packTile(tile!),
);

/// The pack's finishes (after the skater room's in the menus).
final packFinishes = <RoomFinish>[
  _tile(
    'pkBathroom',
    'Bathroom tiles',
    {FinishUse.walls, FinishUse.floor},
    0xFF6CC4C4,
    tile: 'bathroom',
  ),
  _tile(
    'pkCarpet',
    'Berry carpet',
    {FinishUse.floor},
    0xFF8A3A6A,
    tile: 'carpet',
  ),
  _tile(
    'pkChalkboard',
    'Chalkboard',
    {FinishUse.walls},
    0xFF2E5450,
    tile: 'chalkboard',
  ),
  _tile(
    'pkConcrete',
    'Concrete, paint-spattered',
    {FinishUse.floor, FinishUse.walls, FinishUse.ceiling},
    0xFF9A928A,
    source: () => _cache.putIfAbsent('concrete+', _concrete),
  ),
  _tile(
    'pkCorrugated',
    'Corrugated metal',
    {FinishUse.walls, FinishUse.ceiling},
    0xFF8A7A8E,
    tile: 'corrugated',
  ),
  _tile(
    'pkKitchenBorder',
    'Kitchen tiles, border',
    {FinishUse.walls},
    0xFFECC89A,
    tile: 'kitchen_border',
  ),
  _tile(
    'pkKitchen',
    'Kitchen tiles',
    {FinishUse.walls, FinishUse.floor},
    0xFFECC89A,
    tile: 'kitchen_plain',
  ),
  _tile(
    'pkLinoleum',
    'Yellow linoleum',
    {FinishUse.floor},
    0xFFD8A040,
    tile: 'linoleum',
  ),
  _tile(
    'pkPaintedBrick',
    'Painted brick',
    {FinishUse.walls},
    0xFF2E8A84,
    tile: 'painted_brick',
  ),
  _tile(
    'pkPeelingBrick',
    'Peeling brick',
    {FinishUse.walls},
    0xFF3A8A80,
    tile: 'peeling_brick',
  ),
  _tile(
    'pkRubber',
    'Rubber matting',
    {FinishUse.floor},
    0xFF3A3640,
    tile: 'rubber',
  ),
  for (final (id, label, bg, dot, motif) in <(
    String,
    String,
    int,
    int,
    void Function(Art, double, double),
  )>[
    ('pkPaperBolts', 'Bolt wallpaper', 0xFF2A7A80, 0xFFD8F04A, _bolt),
    ('pkPaperOrbit', 'Orbit wallpaper', 0xFFD8507E, 0xFFF8E4B8, _orbit),
    ('pkPaperStars', 'Star wallpaper', 0xFF4E2E6A, 0xFFFFB07A, _sparkle),
  ])
    RoomFinish(
      id,
      label,
      {FinishUse.walls},
      bg,
      (_) {},
      metres: 2,
      size: 64,
      source: () => _cache.putIfAbsent(id, () => _paper(bg, dot, motif)),
    ),
];
