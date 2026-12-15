/// The pictures on the fun park's rides (ride_objects.dart), drawn in
/// code with pixel_kit at about 40 texels a metre (small things finer).
/// The owner's rides pack and home-video frames were only the brief:
/// every picture here is our own, in ROOM_STYLE.md's world colours
/// (purple-black ink, paper never pure white, flat bands, a few placed
/// specks, made-up words): the RiverFlair fun park's checks, bulb trim,
/// a carousel's valance with its bulb-ringed "O" cartouches, its
/// scalloped edge, crown, striped canopy, centre column, deck planks and
/// chariot scrolls; the train cars' scalloped sides with red star
/// medallions; the planes' sides with racing numbers, wings and tails
/// (a bolt, never an insignia); the semi's grille and plate; the kart
/// rink's floor and the guide lane's concrete.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'finishes.dart' show shade;
import 'skater_graphics.dart';

const rideCream = 0xFFEDE2C4, rideCreamShade = 0xFFD2C4A2;
const rideRed = 0xFFC8343C, rideRedDark = 0xFF962634, rideRedLit = 0xFFE05A50;
const rideTeal = 0xFF2EA8B0,
    rideTealDark = 0xFF1E7C88,
    rideTealLit = 0xFF5EC8C8;
const rideGold = 0xFFE8B840,
    rideGoldDark = 0xFFB0802A,
    rideGoldLit = 0xFFF8DC78;
const rideGreen = 0xFF2E7A50, rideGreenDark = 0xFF1F5A3C;
const ridePink = 0xFFE87AA0, ridePinkDark = 0xFFC05A80;
const rideBulb = 0xFFFFF2B0, rideBulbCore = 0xFFFFC85A;
const rideBlue = 0xFF2E4E9E, rideBlueDark = 0xFF223A78;
const rideLilac = 0xFF9A88C0, rideLilacDark = 0xFF7A68A0;

// ------------------------------------------------------------------ font

const _font = <String, List<String>>{
  'F': ['1111', '1...', '111.', '1...', '1...'],
  'U': ['1..1', '1..1', '1..1', '1..1', '.11.'],
  'N': ['1..1', '11.1', '1.11', '1..1', '1..1'],
  'R': ['111.', '1..1', '111.', '1.1.', '1..1'],
  'V': ['1..1', '1..1', '1..1', '.11.', '.11.'],
  '1': ['.1.', '11.', '.1.', '.1.', '111'],
  '2': ['111', '..1', '111', '1..', '111'],
  '3': ['111', '..1', '.11', '..1', '111'],
  '4': ['1.1', '1.1', '111', '..1', '..1'],
  '5': ['111', '1..', '111', '..1', '111'],
  '6': ['111', '1..', '111', '1.1', '111'],
};

/// [word] in small letters (4 or 3 texels wide, 5 tall), its top left at
/// ([x], [y]).
void _word(Art a, String word, int x, int y, int col) {
  var at = x;
  for (final ch in word.split('')) {
    final rows = _font[ch]!;
    for (var r = 0; r < rows.length; r++) {
      for (var k = 0; k < rows[r].length; k++) {
        if (rows[r][k] == '1') a.set(at + k, y + r, col);
      }
    }
    at += rows.first.length + 1;
  }
}

int _wordWidth(String word) =>
    word.split('').fold(0, (w, ch) => w + _font[ch]!.first.length + 1) - 1;

/// A bulb: a lit 2×2 with a warm core texel (a bulb row's unit).
void _bulb(Art a, int x, int y) {
  a.rect(x, y, 2, 2, rideBulb);
  a.set(x + 1, y + 1, rideBulbCore);
}

// ---------------------------------------------------------------- checks

/// Checks (4 texels each: 0.25 m at 16 a metre), each with a lit top
/// row and a shaded bottom one, a few worn corners: the biplane tower's
/// base and cap ([dark] and [light] the two colours).
Uint32List rideChecksArt({int dark = 0xFF2A2436, int light = rideCream}) {
  final a = Art(16, 16, 11);
  for (var ty = 0; ty < 4; ty++) {
    for (var tx = 0; tx < 4; tx++) {
      final c = (tx + ty).isEven ? dark : light;
      a.rect(tx * 4, ty * 4, 4, 4, c);
      a.rect(tx * 4, ty * 4, 4, 1, shade(c, 1.12));
      a.rect(tx * 4, ty * 4 + 3, 4, 1, shade(c, 0.84));
    }
  }
  a.set(3, 3, 0xFF8C9096);
  a.set(12, 8, 0xFF8C9096);
  a.set(9, 15, 0xFF8E4A28);
  return a.px;
}

// ------------------------------------------------------------ bulb trim

/// A gold trim strip with a row of bulbs (8 texels a repeat): the
/// carousel's rims and the biplane platform's skirt ([base] the strip).
Uint32List bulbTrimArt({int base = rideGold, int dark = rideGoldDark}) {
  final a = Art(8, 4, 3);
  a.fill(base);
  a.rect(0, 0, 8, 1, shade(base, 1.1));
  a.rect(0, 3, 8, 1, dark);
  _bulb(a, 3, 1);
  return a.px;
}

/// A teal skirt with red lamps in gold rings (16 texels a repeat): the
/// biplane ride's platform edge.
Uint32List skirtLampsArt() {
  final a = Art(16, 8, 5);
  a.fill(rideTeal);
  a.rect(0, 0, 16, 1, rideGold);
  a.rect(0, 7, 16, 1, rideTealDark);
  a.disc(8, 4, 2.6, 2.6, rideGold);
  a.disc(8, 4, 1.7, 1.7, 0xFFFF5A4A);
  a.set(7, 3, 0xFFFFC8A8);
  a.set(2, 5, rideTealLit);
  return a.px;
}

// -------------------------------------------------------------- carousel

/// One valance panel of the carousel's crown (48 × 24: a facet, 1.2 ×
/// 0.6 m): teal with a gold frame, an oval "O" cartouche ringed with
/// bulbs round a pink mirror in the middle, cream leaf scrolls either
/// side, bulbs along the top.
Uint32List valanceArt() {
  final a = Art(48, 24, 17);
  a.fill(rideTeal);
  a.rect(0, 0, 48, 3, rideGold);
  a.rect(0, 21, 48, 3, rideGold);
  a.rect(0, 3, 48, 1, rideGoldDark);
  a.rect(0, 20, 48, 1, rideTealDark);
  for (var x = 2; x < 48; x += 6) {
    _bulb(a, x, 0);
  }
  // The cartouche: a gold oval, bulbs round it, the mirror inside.
  a.disc(24, 12, 9.5, 8, rideGold);
  a.disc(24, 12, 7.5, 6, rideGoldDark);
  a.disc(24, 12, 6.5, 5, ridePink);
  a.disc(22.5, 10.5, 3, 2, 0xFFF0A8C4);
  for (var i = 0; i < 12; i++) {
    final t = i * math.pi * 2 / 12;
    final x = (24 + math.cos(t) * 8.6 - 1).round();
    final y = (12 + math.sin(t) * 7.1 - 1).round();
    _bulb(a, x, y);
  }
  // Leaf scrolls either side, mirrored.
  for (final s in [-1, 1]) {
    int x(int dx) => 24 + s * dx;
    for (final (dx, dy) in const [
      (13, 12),
      (14, 11),
      (15, 10),
      (16, 10),
      (17, 11),
      (18, 12),
      (19, 13),
      (20, 13),
      (21, 12),
      (14, 13),
      (15, 14),
      (16, 14),
    ]) {
      a.set(x(dx), dy, rideCream);
    }
    a.set(x(17), 9, rideCream);
    a.set(x(19), 11, rideCreamShade);
    a.set(x(21), 14, rideTealLit);
  }
  a.specks(3, rideTeal, rideTealDark);
  return a.px;
}

/// The scallops under the valance (48 × 8, clear between them: the
/// cut-out's outline): four pink lobes with gold rims and a bulb each.
Uint32List scallopArt() {
  final a = Art(48, 8, 19);
  for (var i = 0; i < 4; i++) {
    final cx = 6.0 + i * 12;
    a.disc(cx, 0, 6, 7.5, rideGold);
    a.disc(cx, 0, 4.6, 6, ridePink);
    _bulb(a, cx.round() - 1, 3);
  }
  a.rect(0, 0, 48, 1, rideGold);
  return a.px;
}

/// A facet of the crown round the carousel's spire (24 × 12, clear above
/// the points): a gold band with a bulb row and two points with balls.
Uint32List crownArt() {
  final a = Art(24, 12, 23);
  a.rect(0, 7, 24, 5, rideGold);
  a.rect(0, 11, 24, 1, rideGoldDark);
  for (var x = 1; x < 24; x += 6) {
    _bulb(a, x, 8);
  }
  for (var i = 0; i < 2; i++) {
    final cx = 6.0 + i * 12;
    a.poly([(cx - 3.5, 7.5), (cx, 2.5), (cx + 3.5, 7.5)], rideGold);
    a.disc(cx, 2, 1.6, 1.6, rideGoldLit);
    a.set(cx.round() - 1, 5, rideGoldDark);
  }
  return a.px;
}

/// The canopy's stripes (16 × 16 a panel: the left half pink, the right
/// cream), seams and sun-faded specks.
Uint32List canopyArt() {
  final a = Art(16, 16, 29);
  a.rect(0, 0, 8, 16, ridePink);
  a.rect(8, 0, 8, 16, rideCream);
  a.rect(7, 0, 1, 16, ridePinkDark);
  a.rect(15, 0, 1, 16, rideCreamShade);
  a.specks(4, ridePink, 0xFFF098B8);
  a.specks(3, rideCream, 0xFFF8F0DC);
  return a.px;
}

/// The centre column's panels (24 × 48: a facet 0.55 × 1.1 m): teal in
/// a gold frame, a cream oval mirror with a pink glint, a leaf below.
Uint32List columnArt() {
  final a = Art(24, 48, 31);
  a.fill(rideTeal);
  a.border(rideGold, 2);
  a.rect(2, 2, 20, 1, rideGoldDark);
  a.disc(12, 18, 7.5, 12, rideGold);
  a.disc(12, 18, 6, 10.5, 0xFFD8E8E4);
  a.disc(10, 13, 2, 4, 0xFFF4F8F0);
  a.set(14, 24, 0xFFF0A8C4);
  for (final (x, y) in const [
    (11, 36),
    (12, 35),
    (13, 36),
    (10, 37),
    (14, 37),
    (12, 38),
    (12, 39),
    (9, 38),
    (15, 38),
  ]) {
    a.set(x, y, rideCream);
  }
  a.specks(4, rideTeal, rideTealDark);
  return a.px;
}

/// Deck planks (32 × 32, 0.8 m a repeat): faded rose boards, 4 texels
/// wide (10 cm) with dark seams, staggered butt joints and nail specks.
Uint32List deckPlanksArt() {
  final a = Art(32, 32, 37);
  const board = 0xFFC88A7A, seam = 0xFF7A4A44, lit = 0xFFDCA290;
  a.fill(board);
  for (var x = 0; x < 32; x += 4) {
    a.rect(x, 0, 1, 32, seam);
    final j = (x * 7) % 32;
    a.rect(x, j, 4, 1, seam);
    a.set(x + 2, (j + 2) % 32, 0xFF8C5A50);
    a.set(x + 2, (j + 30) % 32, 0xFF8C5A50);
    a.set(x + 1, (j + 9) % 32, lit);
    a.set(x + 1, (j + 10) % 32, lit);
  }
  a.specks(6, board, 0xFFB47A6C);
  return a.px;
}

/// A chariot's side (40 × 24, clear round its outline): a teal panel
/// curling up into a scroll at the front, a gold rim and leaf, a pink
/// heart in a cream oval.
Uint32List chariotSideArt() {
  final a = Art(40, 24, 41);
  a.poly([
    (1, 23.5),
    (1, 8),
    (6, 5),
    (24, 6),
    (31, 2),
    (37, 2),
    (39.5, 6),
    (37, 11),
    (33, 10),
    (35, 7),
    (32, 6),
    (30, 12),
    (32, 23.5),
  ], rideTeal);
  a.outline(rideGold);
  a.edge(rideTeal, rideTealDark);
  a.disc(16, 15, 6, 5, rideCream);
  a.disc(16, 15, 4.6, 3.6, rideGold);
  a.disc(16, 15, 3.6, 2.8, rideCream);
  a.disc(14.8, 14.5, 1.5, 1.5, ridePink);
  a.disc(17.2, 14.5, 1.5, 1.5, ridePink);
  a.poly([(13.4, 15), (18.6, 15), (16, 18)], ridePink);
  for (final (x, y) in const [
    (26, 9),
    (27, 10),
    (28, 11),
    (27, 12),
    (25, 13),
  ]) {
    a.set(x, y, rideGoldLit);
  }
  return a.px;
}

/// A sea dragon's fin (20 × 16, clear round it): a fan of teal spines
/// with pale webbing and a gold edge.
Uint32List dragonFinArt() {
  final a = Art(20, 16, 43);
  a.poly([
    (0.5, 15.5),
    (3, 4),
    (7, 1),
    (11, 3),
    (15, 0.5),
    (19.5, 6),
    (17, 15.5),
  ], 0xFF7AD0B8);
  for (final x in [4, 8, 12, 16]) {
    for (var y = 15; y > 3 + (x % 8) ~/ 2; y--) {
      a.set(x, y, rideTealDark);
    }
  }
  a.outline(rideGold);
  return a.px;
}

// ------------------------------------------------------------------ train

/// A train car's side (72 × 16: 1.8 × 0.4 m): green, a teal band of
/// scallops along the top with cream dots in them, red star medallions
/// with yellow stars in gold rings, a gold line, a scuffed bottom.
Uint32List carSideArt({int w = 72, int medallions = 2}) {
  final a = Art(w, 16, 47);
  a.fill(rideGreen);
  a.rect(0, 0, w, 1, 0xFF3A9060);
  a.rect(0, 1, w, 5, rideTeal);
  for (var x = 0; x < w; x += 6) {
    a.disc(x + 3.0, 6, 3, 2.5, rideTeal);
    a.set(x + 2, 4, rideCream);
    a.set(x + 3, 4, rideCream);
  }
  a.rect(0, 1, w, 1, rideTealLit);
  a.rect(0, 13, w, 1, rideGold);
  a.rect(0, 15, w, 1, rideGreenDark);
  for (var i = 0; i < medallions; i++) {
    final cx = w * (i + 0.5) / medallions;
    a.disc(cx, 10, 4.5, 4, rideGold);
    a.disc(cx, 10, 3.6, 3.1, rideRed);
    a.star(cx, 10.3, 3, 1.3, 0xFFFFD84A);
  }
  a.specks(4, rideGreen, rideGreenDark);
  a.specks(2, rideGreen, 0xFF8C9096);
  return a.px;
}

/// The engine's cab arch (16 × 20, clear inside): a gold arch round a
/// window opening, the posts down the sides.
Uint32List archArt() {
  final a = Art(16, 20, 53);
  a.rect(0, 6, 2, 14, rideGold);
  a.rect(14, 6, 2, 14, rideGold);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 16; x++) {
      final dx = (x + 0.5 - 8) / 8, dy = (y + 0.5 - 8) / 8;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r <= 1 && r > 0.74) a.set(x, y, rideGold);
    }
  }
  a.edge(rideGold, rideGoldDark);
  return a.px;
}

/// The engine's frame (32 × 8 a repeat): red with a gold line and brass
/// rivets.
Uint32List engineFrameArt() {
  final a = Art(32, 8, 59);
  a.fill(rideRed);
  a.rect(0, 0, 32, 1, rideRedLit);
  a.rect(0, 7, 32, 1, rideRedDark);
  a.rect(0, 2, 32, 1, rideGold);
  for (var x = 3; x < 32; x += 8) {
    a.set(x, 5, rideGoldLit);
  }
  a.specks(2, rideRed, 0xFF8C9096);
  return a.px;
}

/// The cowcatcher's slats (8 × 16: up its slope across, 0.4 m along it
/// down): red slats with dark gaps between them.
Uint32List pilotArt() {
  final a = Art(8, 16, 61);
  a.fill(rideRed);
  for (var y = 3; y < 16; y += 4) {
    a.rect(0, y, 8, 1, 0xFF5A1A24);
  }
  a.rect(0, 0, 1, 16, rideRedLit);
  return a.px;
}

// ----------------------------------------------------------------- planes

/// A biplane's colourway (ROOM_STYLE.md's world colours): its paint
/// [main] with its [dark] shade and [lit] highlight; [second], body B's
/// upper half; [trim], the stripes (A's side stripe and number rim, B's
/// pinstripe and fin ring); [accent], A's wing stripe and number disc;
/// [cowl], A's cowling; [bolt], the bolt on A's fin; [number], A's
/// racing number.
class PlaneLook {
  const PlaneLook(
    this.id,
    this.label,
    this.main,
    this.dark,
    this.lit,
    this.second,
    this.trim,
    this.accent,
    this.cowl, {
    this.bolt = 0xFFFFD84A,
    this.number = rideCream,
  });
  final String id, label;
  final int main, dark, lit, second, trim, accent, cowl, bolt, number;
}

const _red = PlaneLook(
  'red',
  'red/black',
  rideRed,
  rideRedDark,
  rideRedLit,
  0xFF2A2436,
  rideCream,
  rideTeal,
  rideCream,
);

/// The planes' colourways, plane `i` of a ride in the `i`th with racing
/// number `i + 1`: red/black (the first plane, as it always was),
/// cream/charcoal, teal/cream, mustard/burgundy, pink/cyan, lilac/navy.
const planeLooks = <PlaneLook>[
  _red,
  PlaneLook(
    'cream',
    'cream/charcoal',
    rideCream,
    rideCreamShade,
    0xFFF8F0DC,
    0xFF4A4650,
    rideRed,
    0xFFF08A3A,
    0xFF4A4650,
  ),
  PlaneLook(
    'teal',
    'teal/cream',
    rideTeal,
    rideTealDark,
    rideTealLit,
    rideCream,
    ridePink,
    rideCream,
    rideCream,
    number: rideTealDark,
  ),
  PlaneLook(
    'mustard',
    'mustard/burgundy',
    0xFFD8A838,
    0xFFB0802A,
    0xFFF0C860,
    0xFF7A2438,
    rideCream,
    0xFF7A2438,
    0xFF7A2438,
    bolt: rideCream,
  ),
  PlaneLook(
    'pink',
    'pink/cyan',
    ridePink,
    ridePinkDark,
    0xFFF8A0C0,
    0xFF30C0D8,
    rideCream,
    0xFF30C0D8,
    rideCream,
  ),
  PlaneLook(
    'lilac',
    'lilac/navy',
    rideLilac,
    rideLilacDark,
    0xFFB8A8DC,
    0xFF2A3460,
    rideCream,
    0xFFA8D84A,
    0xFF2A3460,
    number: 0xFF2A3460,
  ),
];

/// A plane's side (40 × 16: 1.0 × 0.4 m) in [l]'s colours (red by
/// default): its paint with a trim stripe, an accent disc with its
/// racing number [n], rivet specks, wear.
Uint32List planeSideArt(int n, [PlaneLook l = _red]) {
  final a = Art(40, 16, 67 + n);
  a.fill(l.main);
  a.rect(0, 0, 40, 1, l.lit);
  a.rect(0, 15, 40, 1, l.dark);
  a.rect(0, 11, 40, 2, l.trim);
  a.disc(20, 7, 6, 5.5, l.trim);
  a.disc(20, 7, 5, 4.5, l.accent);
  final word = '$n';
  _word(a, word, 20 - (_wordWidth(word) + 1) ~/ 2, 5, l.number);
  for (var x = 2; x < 40; x += 6) {
    a.set(x, 2, l.dark);
  }
  a.specks(5, l.main, l.trim);
  a.specks(2, l.main, 0xFF8C9096);
  return a.px;
}

/// A wing (32 × 16 a repeat, 0.8 × 0.4 m): [l]'s paint with trim and
/// accent stripes across, chipped to the trim at the edges.
Uint32List wingArt([PlaneLook l = _red]) {
  final a = Art(32, 16, 71);
  a.fill(l.main);
  a.rect(4, 0, 3, 16, l.trim);
  a.rect(8, 0, 3, 16, l.accent);
  a.rect(0, 0, 32, 1, l.lit);
  a.rect(0, 15, 32, 1, l.dark);
  for (var x = 0; x < 32; x += 4) {
    a.set(x + 2, 8, l.dark);
  }
  a.specks(6, l.main, l.trim);
  return a.px;
}

/// A plane's tail fin (16 × 16): [l]'s paint, a bolt (never an
/// insignia), a trim stripe at the root.
Uint32List tailArt([PlaneLook l = _red]) {
  final a = Art(16, 16, 73);
  a.fill(l.main);
  a.rect(0, 13, 16, 3, l.trim);
  a.poly([
    (10, 1.5),
    (4.5, 7.5),
    (7.5, 7.5),
    (5, 12.5),
    (11.5, 5.5),
    (8.5, 5.5),
  ], l.bolt);
  a.edge(l.bolt, 0xFFFF8A2A);
  a.specks(3, l.main, l.trim);
  return a.px;
}

/// Body B's fin marking (16 × 16, a cut-out): a plain ring, near white
/// (the part's colour tints it), never an insignia.
Uint32List planeRingArt() {
  final a = Art(16, 16, 89);
  a.disc(8, 8, 7.5, 7.5, 0xFFF4F0E8);
  a.disc(8, 8, 5.6, 5.6, 0);
  return a.px;
}

/// Body B's seat cushions (16 × 16, 0.32 m across): light ribs with dark
/// seams down them (the part's colour tints them).
Uint32List seatRibsArt() {
  final a = Art(16, 16, 97);
  a.fill(0xFFD8D4DC);
  for (var x = 0; x < 16; x += 4) {
    a.rect(x, 0, 1, 16, 0xFF8A8690);
    a.rect(x + 1, 0, 1, 16, 0xFFF0ECF4);
  }
  a.rect(0, 0, 16, 1, 0xFFF0ECF4);
  a.rect(0, 15, 16, 1, 0xFF8A8690);
  return a.px;
}

// ------------------------------------------------------------------- semi

/// The semi's grille (20 × 16: 0.5 × 0.4 m): chrome slats in a chrome
/// surround, dark between them, a cream badge on top.
Uint32List grilleArt() {
  final a = Art(20, 16, 79);
  a.fill(0xFFB8C0CC);
  a.rect(2, 3, 16, 12, 0xFF3A3642);
  for (var y = 4; y < 15; y += 2) {
    a.rect(2, y, 16, 1, 0xFFC8D0DA);
  }
  a.rect(0, 0, 20, 1, 0xFFE4E8EE);
  a.rect(8, 0, 4, 2, rideCream);
  a.set(9, 0, 0xFFFFFFE8);
  a.border(0xFF8C9096);
  return a.px;
}

/// The semi's plate (20 × 8): blue with a cream rim and "FUN".
Uint32List plateArt() {
  final a = Art(20, 8, 83);
  a.fill(0xFF3A5AB0);
  a.border(rideCream);
  _word(a, 'FUN', 10 - (_wordWidth('FUN') + 1) ~/ 2, 2, rideCream);
  return a.px;
}

// ------------------------------------------------------------------ rink

/// The kart rink's floor (64 × 64, 1.6 m a repeat): smooth polished
/// slate-teal, faint seams every 0.8 m, the ceiling's lights glinting in
/// it, a few tyre scuffs.
Uint32List rinkFloorArt() {
  final a = Art(64, 64, 89);
  const base = 0xFF3E5A66, seam = 0xFF324A56, lit = 0xFF56747E;
  a.fill(base);
  a.rect(0, 0, 64, 1, seam);
  a.rect(0, 32, 64, 1, seam);
  a.rect(0, 0, 1, 64, seam);
  a.rect(32, 0, 1, 64, seam);
  for (final (x, y) in const [(9, 12), (41, 20), (22, 47), (54, 52)]) {
    a.rect(x, y, 3, 1, lit);
    a.set(x + 1, y - 1, 0xFF7A98A0);
    a.set(x + 1, y + 1, lit);
  }
  for (var k = 0; k < 5; k++) {
    final x = a.next(56), y = a.next(60);
    a.rect(x, y, 5 + a.next(4), 1, 0xFF34505C);
  }
  a.specks(10, base, 0xFF46626E);
  return a.px;
}

/// The guide lane's concrete (32 × 32, 0.8 m a repeat): warm grey with
/// a saw-cut joint, darker tyre bands, specks.
Uint32List laneArt() {
  final a = Art(32, 32, 97);
  const base = 0xFF9A9690, dark = 0xFF86827C;
  a.fill(base);
  a.rect(0, 0, 32, 1, 0xFF6E6A66);
  a.rect(5, 0, 5, 32, dark);
  a.rect(22, 0, 5, 32, dark);
  a.specks(12, base, 0xFFAAA6A0);
  a.specks(6, dark, 0xFF7A7670);
  return a.px;
}
