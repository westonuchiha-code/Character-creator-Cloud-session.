import 'dart:math' as math;

import '../dialog/dialog_font.dart';
import '../font.dart';
import '../forge/bmp.dart';
import '../forge/derive.dart';
import '../glyph.dart';

/// "Comic": bold lettering for comics and sound effects.
///
/// Cell 16 dots high (baseline below row 13): capitals 11 tall, strokes two
/// dots thick, every letter a touch off level and off upright (the same on
/// every machine). Small letters are small capitals: the code points a-z
/// (and the accented ones) draw smaller versions of the capitals. Katakana
/// are bold too, for sound effects; there is no hiragana.
PixelFont buildComicFont() {
  const base = 12, ascent = 14, cellH = 16;
  final dialog = buildDialogFont();
  final glyphs = <int, Glyph>{};
  glyphs[0x20] = Glyph.parse('', advance: 6);
  glyphs[0xA0] = Glyph.parse('', advance: 6);
  glyphs[0x3000] = Glyph.parse('', advance: 15);

  bool isHiragana(int cp) => cp >= 0x3040 && cp <= 0x309F;

  /// The capital that a small letter is the small version of (or null).
  int? capitalOf(int cp) {
    if (cp >= 0x61 && cp <= 0x7A) return cp - 0x20;
    if (cp >= 0xE0 && cp <= 0xFE && cp != 0xF7) return cp - 0x20;
    if (cp == 0x131) return 0x49;
    return null;
  }

  for (final cp in dialog.codePoints) {
    if (cp == 0x20 || cp == 0xA0 || cp == 0x3000) continue;
    if (isHiragana(cp)) continue;
    final h = mix(cp);
    final dy = switch (h % 6) {
      0 => 1,
      1 => -1,
      _ => 0,
    };
    final slant = ((h >> 5) % 5 - 2) * 0.05;
    if (isKana(cp)) {
      var b = reshape(
        dialog.glyphs[cp]!,
        sx: 1.25,
        sy: 1.2,
        base: 13,
        slant: slant,
      ).dilated(brush2);
      b = fitRows(b.shifted(1 - b.minX, 0), cellH);
      glyphs[cp] = b.toGlyph(advance: b.maxX + 2);
      continue;
    }
    final cap = capitalOf(cp);
    final small = cap != null && dialog.has(cap);
    final srcGlyph = small ? dialog.glyphs[cap]! : dialog.glyphs[cp]!;
    final sy = small ? 1.0 : 1.25;
    final sx = small ? 1.1 : 1.25;
    final map = rowMapper(small ? cap : cp, base, sy);
    var b = Bmp.fromGlyph(srcGlyph).warped((x, y) {
      final ny = map(y.toDouble());
      return (x * sx + slant * (base - ny), ny);
    });
    b = b.dilated(brush2).shifted(0, small ? 0 : 0);
    if (small) {
      // Small capitals stand on the same baseline as the full ones.
    }
    b = fitRows(b.shifted(-b.minX, dy), cellH);
    // Punctuation that should be tall, lines up with the caps already.
    glyphs[cp] = b.toGlyph(advance: b.maxX + 2);
  }
  // Keep the maths symbols and digits from drifting too far.
  final font = PixelFont(
    name: 'Comic',
    description:
        'Bold, slightly irregular lettering for comics and sound effects: '
        'capitals with small capitals for lower case, Latin-1, katakana.',
    cellHeight: cellH,
    ascent: ascent,
    lineGap: 2,
    xHeight: 9,
    capHeight: 11,
    glyphs: glyphs,
    fallback: Glyph.parse(
      '######/##..##/##..##/##..##/##..##/##..##/######',
      top: 5,
      advance: 8,
    ),
  );
  font.addKerning(_kerning);
  math.max(1, 1);
  return font;
}

const _kerning = <String, int>{
  'AV': -1,
  'AW': -1,
  'AT': -1,
  'AY': -1,
  'TA': -1,
  'VA': -1,
  'WA': -1,
  'YA': -1,
  'LT': -2,
  'LV': -1,
  'LY': -1,
  'To': -1,
  'Yo': -1,
  'T.': -2,
  'T,': -2,
  'F.': -2,
  'P.': -2,
  'Y.': -2,
  'V.': -2,
  'W.': -1,
};
