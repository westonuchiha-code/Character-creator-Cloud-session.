import 'dart:math' as math;

import '../dialog/dialog_font.dart';
import '../font.dart';
import '../forge/bmp.dart';
import '../forge/derive.dart';
import '../glyph.dart';

/// "Handwriting": a pen hand for diaries, notes and letters.
///
/// Cell 15 dots high (baseline below row 11): capitals 9, small letters 7,
/// descenders 2. Every letter leans right, sits a dot higher or lower than
/// its neighbours (the same on every machine: the shift comes from the
/// letter itself), and small letters carry a short entry and exit stroke so
/// words look joined. Built from Dialog's strokes.
PixelFont buildHandwritingFont() {
  const base = 11, ascent = 12, cellH = 15;
  final dialog = buildDialogFont();
  final glyphs = <int, Glyph>{};
  glyphs[0x20] = Glyph.parse('', advance: 5);
  glyphs[0xA0] = Glyph.parse('', advance: 5);
  glyphs[0x3000] = Glyph.parse('', advance: 14);

  for (final cp in dialog.codePoints) {
    final g = dialog.glyphs[cp]!;
    if (cp == 0x20 || cp == 0xA0 || cp == 0x3000) continue;
    final h = mix(cp);
    // The baseline wanders: mostly level, sometimes a dot up or down.
    final dy = switch (h % 8) {
      0 => 1,
      1 => -1,
      2 => 1,
      _ => 0,
    };
    final phase = (h >> 4) % 628 / 100.0;
    if (isKana(cp)) {
      final map = rowMapper(cp, base, 1.1);
      var b = Bmp.fromGlyph(g).warped((x, y) {
        final ny = map(y.toDouble());
        final nx =
            x * 1.2 + 0.26 * (base - ny) + math.sin(y * 0.8 + phase) * 0.45;
        return (nx, ny);
      });
      b = fitRows(b.shifted(1 - b.minX, dy), cellH);
      glyphs[cp] = b.toGlyph(advance: b.maxX + 2);
      continue;
    }
    final small = cp >= 0x61 && cp <= 0x7A || cp >= 0xDF && cp != 0xF7;
    final map = rowMapper(cp, base, 1.1);
    var b = Bmp.fromGlyph(g).warped((x, y) {
      final ny = map(y.toDouble());
      final nx = x * 1.1 + 0.28 * (base - ny) + math.sin(y * 0.7 + phase) * 0.4;
      return (nx, ny);
    });
    if (small && cp != 0xF7 && cp != 0xDF) b = _join(b, base);
    b = fitRows(b.shifted(0, dy), cellH);
    final adv = small ? b.maxX - b.minX + 1 : b.maxX - b.minX + 2;
    b = b.shifted(-b.minX, 0);
    glyphs[cp] = b.toGlyph(advance: adv);
  }
  final font = PixelFont(
    name: 'Handwriting',
    description:
        'Slanted pen hand for diaries, notes and letters: joined small '
        'letters, an uneven baseline, Latin, Latin-1, hiragana and katakana.',
    cellHeight: cellH,
    ascent: ascent,
    lineGap: 2,
    xHeight: 7,
    capHeight: 9,
    glyphs: glyphs,
    fallback: Glyph.parse(
      '#####/#...#/#...#/#...#/#...#/#...#/#...#/#####',
      top: 4,
      advance: 7,
    ),
  );
  font.addKerning(_kerning);
  return font;
}

/// Adds the pen's exit stroke: a hairline from the last dot on the baseline
/// (or from the rightmost dot at the top of a letter that ends there) that
/// meets the next letter.
Bmp _join(Bmp b, int base) {
  final out = b.copy();
  var rx = -1;
  for (final p in b.d) {
    if (p.$2 == base && p.$1 > rx) rx = p.$1;
  }
  final topRow = b.d.where((p) => p.$2 <= base - 5 && p.$2 >= base - 7);
  if (rx >= 0 && rx >= b.maxX - 1) {
    out.add(rx + 1, base);
    out.add(rx + 2, base - 1);
  } else if (topRow.isNotEmpty) {
    var tx = -1, ty = 0;
    for (final p in topRow) {
      if (p.$1 > tx) {
        tx = p.$1;
        ty = p.$2;
      }
    }
    if (tx >= b.maxX - 1) {
      out.add(tx + 1, ty);
      out.add(tx + 2, ty);
    }
  }
  // Entry: a small flick into the first dot on the baseline.
  var lx = 1 << 20;
  for (final p in b.d) {
    if (p.$2 == base && p.$1 < lx) lx = p.$1;
  }
  if (lx < (1 << 20) && lx <= b.minX + 1) {
    out.add(lx - 1, base - 1);
  }
  return out;
}

const _kerning = <String, int>{
  'AT': -1,
  'TA': -1,
  'To': -2,
  'Ta': -1,
  'Te': -1,
  'Tr': -1,
  'Yo': -1,
  'Wa': -1,
  'Vo': -1,
  'T.': -2,
  'T,': -2,
  'F.': -2,
  'P.': -2,
};
