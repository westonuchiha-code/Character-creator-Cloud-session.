// Damage and heal numbers (digit sets from our pixel fonts, outlined and
// shaded), the few pop-up words battles always need, and the burst drawn
// behind a big hit.
import 'dart:math' as math;

import 'package:font_kit/font_kit.dart';

import 'draw.dart';
import 'piece.dart';

/// A colour style for numbers: a 3-band fill (top to bottom), an outline
/// and a drop shadow (null: none).
typedef NumberStyle = ({List<int> fill, int? outline, int? shadow});

const numberStyles = <String, NumberStyle>{
  'damage': (
    fill: [0xFFFFFFFF, 0xFFEEF0F6, 0xFFC2C8D6],
    outline: 0xFF14141C,
    shadow: 0xA0000000,
  ),
  'critical': (
    fill: [0xFFFFF6A0, 0xFFFFCC30, 0xFFFF7A10],
    outline: 0xFF5A1000,
    shadow: 0xA0200000,
  ),
  'heal': (
    fill: [0xFFDAFFCA, 0xFF6EE070, 0xFF22A04A],
    outline: 0xFF06300E,
    shadow: 0xA0000000,
  ),
  'mp': (
    fill: [0xFFDAF4FF, 0xFF66C4FF, 0xFF2070E0],
    outline: 0xFF081A44,
    shadow: 0xA0000000,
  ),
  'poison': (
    fill: [0xFFF4D2FF, 0xFFC274F2, 0xFF8030C0],
    outline: 0xFF2A0840,
    shadow: 0xA0000000,
  ),
  'guard': (
    fill: [0xFFE6ECF4, 0xFFA8B4C6, 0xFF74849C],
    outline: 0xFF101828,
    shadow: 0xA0000000,
  ),
  'weak': (
    fill: [0xFFFFE2C2, 0xFFFF8A3A, 0xFFD43A1A],
    outline: 0xFF3A0800,
    shadow: 0xA0000000,
  ),
  'hud': (
    fill: [0xFFFFFFFF, 0xFFFFFFFF, 0xFFE0E4EC],
    outline: null,
    shadow: 0xFF101018,
  ),
};

/// Comic's 0 (it has a middle mark, so it reads as 8 when small) and %
/// (reads as X) drawn plainly for the number sets.
const comicDigitFixes = <String, List<String>>{
  '0': [
    '..####..',
    '.######.',
    '###..###',
    '##....##',
    '##....##',
    '##....##',
    '##....##',
    '##....##',
    '###..###',
    '.######.',
    '..####..',
  ],
  '%': [
    '.##.....##',
    '#..#...##.',
    '#..#..##..',
    '.##..##...',
    '....##....',
    '...##.....',
    '..##..##..',
    '.##..#..#.',
    '##...#..#.',
    '#.....##..',
  ],
};

/// [text] in [font], styled: banded fill, outline, shadow. The picture is
/// the font's full line height (so glyphs share a baseline), [width] wide
/// if given.
Px styledText(String text, String font, NumberStyle st, {int? width}) {
  final f = uiFont(font);
  final m = f.measure(text);
  final w = width ?? m.width + 4, h = f.cellHeight + 3;
  final b = PixelBuffer(w, h);
  final own = font == 'comic' ? comicDigitFixes[text] : null;
  final p = Px.of(w, h, b.pixels);
  if (own != null) {
    // Standing on the baseline like the font's own digits.
    p.stamp(own, const {'#': 0xFFFFFFFF}, 1, f.ascent - own.length + 1);
  } else {
    f.draw(b, text, 1, 1);
  }
  // Bands by height within the capitals.
  final cap = f.capHeight > 0 ? f.capHeight : f.ascent;
  final top = 1 + f.ascent - cap;
  for (var y = 0; y < h; y++) {
    final t = (y - top) / cap;
    final c = t < 0.4 ? st.fill[0] : (t < 0.72 ? st.fill[1] : st.fill[2]);
    for (var x = 0; x < w; x++) {
      if (p.solid(x, y)) p.set(x, y, c);
    }
  }
  if (st.outline != null) p.outline(st.outline!, round: false);
  if (st.shadow != null) p.dropShadow(st.shadow!);
  return p;
}

int _inkWidth(Px p) {
  for (var x = p.w - 1; x >= 0; x--) {
    for (var y = 0; y < p.h; y++) {
      if (p.solid(x, y)) return x + 1;
    }
  }
  return 1;
}

/// A digit set: one frame per character of [chars], all the same size,
/// with how wide each really is.
UiPiece digitSet(
  String id,
  String font,
  String style,
  String chars,
  String about,
) {
  final st = numberStyles[style]!;
  final f = uiFont(font);
  final adv = chars
      .split('')
      .map(
        (c) => font == 'comic' && comicDigitFixes.containsKey(c)
            ? comicDigitFixes[c]![0].length
            : f.measure(c).width,
      )
      .reduce(math.max);
  final frames = [
    for (final c in chars.split('')) styledText(c, font, st, width: adv + 4),
  ];
  return UiPiece(
    id: id,
    group: 'Numbers',
    frames: frames,
    kind: UiKind.glyphs,
    glyphs: chars,
    glyphWidths: [for (final p in frames) _inkWidth(p)],
    about: about,
  );
}

const battleDigits = '0123456789+-%';
const hudDigits = '0123456789/:%';

/// A starburst, [w] x [h], scaled [k] (for its pop): long and short
/// spikes in turn.
Px burst(int w, int h, double k, List<int> fill, int outline) {
  const spikes = 12;
  final p = Px(w, h);
  final cx = (w - 1) / 2, cy = (h - 1) / 2;
  final rx = (w / 2 - 2) * k, ry = (h / 2 - 2) * k;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final dx = (x - cx) / rx, dy = (y - cy) / ry;
      final r = math.sqrt(dx * dx + dy * dy);
      final a = math.atan2(dy, dx) + 0.13;
      // 0 at a spike's tip, 1 halfway between two.
      final u = ((a / (2 * math.pi) * spikes) % 1 - 0.5).abs() * 2;
      final tip = ((a / (2 * math.pi) * spikes).floor().isEven) ? 1.0 : 0.8;
      final edge = (0.68 + 0.32 * (1 - u) * (1 - u)) * tip;
      if (r > edge) continue;
      final v = r / edge;
      p.set(x, y, v < 0.45 ? fill[0] : (v < 0.78 ? fill[1] : fill[2]));
    }
  }
  return p..outline(outline);
}

List<UiPiece> numberPieces() {
  UiPiece word(String id, String text, String font, String style) => UiPiece(
    id: id,
    group: 'Numbers',
    frames: [crop(styledText(text, font, numberStyles[style]!))],
    about: 'The word "$text" for a hit pop-up',
  );
  List<Px> pop(List<int> fill, int outline) => [
    for (final k in [0.55, 1.1, 1.0]) burst(56, 38, k, fill, outline),
  ];
  return [
    digitSet(
      'digits_damage',
      'comic',
      'damage',
      battleDigits,
      'Damage digits, white',
    ),
    digitSet(
      'digits_critical',
      'comic',
      'critical',
      battleDigits,
      'Critical-hit digits, yellow to orange',
    ),
    digitSet('digits_heal', 'comic', 'heal', battleDigits, 'Heal digits'),
    digitSet('digits_mp', 'comic', 'mp', battleDigits, 'MP digits'),
    digitSet(
      'digits_poison',
      'comic',
      'poison',
      battleDigits,
      'Poison damage digits',
    ),
    digitSet(
      'digits_guard',
      'comic',
      'guard',
      battleDigits,
      'Blocked or reduced damage digits',
    ),
    digitSet(
      'digits_hud',
      'small',
      'hud',
      hudDigits,
      'Small digits for HP / MP readouts',
    ),
    digitSet(
      'digits_menu',
      'dialog',
      'hud',
      hudDigits,
      'Menu digits (prices, stats)',
    ),
    word('word_miss', 'MISS', 'comic', 'guard'),
    word('word_guard', 'GUARD', 'comic', 'guard'),
    word('word_weak', 'WEAK', 'comic', 'weak'),
    word('word_critical', 'CRITICAL', 'comic', 'critical'),
    UiPiece(
      id: 'burst',
      group: 'Numbers',
      frames: pop(const [0xFFFFF6B8, 0xFFFFD040, 0xFFFF8A20], 0xFF8A1A00),
      kind: UiKind.animation,
      durationsMs: const [50, 60, 400],
      loop: false,
      about: 'Burst behind a big hit\'s number (pops in, holds)',
    ),
    UiPiece(
      id: 'burst_red',
      group: 'Numbers',
      frames: pop(const [0xFFFFC8B0, 0xFFFF5A3A, 0xFFC8201A], 0xFF4A0000),
      kind: UiKind.animation,
      durationsMs: const [50, 60, 400],
      loop: false,
      about: 'Red burst (a weak spot hit) behind a number',
    ),
  ];
}
