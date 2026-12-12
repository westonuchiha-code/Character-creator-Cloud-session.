import '../font.dart';
import '../glyph.dart';
import 'hiragana.dart';
import 'katakana.dart';
import 'kana_compose.dart';
import 'strokes.dart';
import 'latin.dart';
import 'latin_extra.dart';
import 'punct_ja.dart';

/// "Dialog": a clean, very readable font for JRPG text boxes and menus.
///
/// Cell 13 dots high (baseline below row 10), capitals 8 high, small letters
/// 6, descenders 2; kana are full width (12 dots) and 11 dots wide inside.
PixelFont buildDialogFont() {
  final glyphs = <int, Glyph>{};

  Glyph spec(String s, {int? advance, int gap = 1}) {
    final i = s.indexOf(':');
    final top = int.parse(s.substring(0, i));
    return Glyph.parse(
      s.substring(i + 1),
      top: top,
      advance: advance,
      gap: gap,
    );
  }

  void put(Map<String, String> m) {
    m.forEach((k, v) => glyphs[k.runes.first] = spec(v));
  }

  put(latinUpperDigits);
  put(latinLower);
  put(latinPunct);
  put(latinExtra);
  addComposedLatin(glyphs);
  glyphs[0x20] = Glyph.parse('', advance: 4);
  glyphs[0xA0] = Glyph.parse('', advance: 4);
  glyphs[0x3000] = Glyph.parse('', advance: 12);

  // Kana: full width, drawn from strokes (strokes.dart).
  void kana(Map<String, String> m, {int top = 1}) {
    m.forEach((k, v) {
      final rows = strokesToRows(v, height: 11);
      glyphs[k.runes.first] = Glyph.parse(
        rows.split('/').take(usedRows(rows)).join('/'),
        top: top,
        advance: 12,
      );
    });
  }

  hiraganaBase.forEach((k, v) {
    glyphs[k.runes.first] = Glyph.parse(
      v.trim().split('\n').map((l) => l.trim()).join('/'),
      top: 1,
      advance: 12,
    );
  });
  kana(katakanaStrokes);
  kana(japanesePunct);
  addSmallKana(glyphs);
  addVoicedKana(glyphs);

  final font = PixelFont(
    name: 'Dialog',
    description:
        'Clean, readable text for JRPG text boxes and menus: Latin, Latin-1, '
        'hiragana and katakana.',
    cellHeight: 13,
    ascent: 11,
    lineGap: 2,
    xHeight: 6,
    capHeight: 8,
    glyphs: glyphs,
    fallback: Glyph.parse(
      '#####/#...#/#...#/#...#/#...#/#...#/#...#/#####',
      top: 3,
      advance: 7,
    ),
  );
  font.addKerning(dialogKerning);
  return font;
}

/// Pair adjustments (dots; negative closer).
const dialogKerning = <String, int>{
  'AT': -1,
  'TA': -1,
  'LT': -1,
  'LV': -1,
  'LY': -1,
  'To': -2,
  'Ta': -2,
  'Te': -2,
  'Tc': -2,
  'Ts': -2,
  'Tu': -2,
  'Tr': -2,
  'Tw': -2,
  'Ty': -2,
  'Yo': -1,
  'Ya': -1,
  'Ye': -1,
  'Yu': -1,
  'T.': -2,
  'T,': -2,
  'F.': -2,
  'F,': -2,
  'P.': -2,
  'P,': -2,
  'Y.': -1,
  'Y,': -1,
  'V.': -1,
  'V,': -1,
  'r.': -1,
  'r,': -1,
};
