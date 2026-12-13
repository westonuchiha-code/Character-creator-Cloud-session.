import '../dialog/dialog_font.dart';
import '../font.dart';
import '../forge/bmp.dart';
import '../forge/derive.dart';
import '../glyph.dart';
import 'box.dart';

/// "Terminal": an old computer font in an 8 x 16 cell (every letter 8 wide,
/// kana 16), with box-drawing characters and block shades.
///
/// Capitals are 9 dots tall, small letters 7, descenders 2; strokes are one
/// dot. The Latin letters are Dialog's, stretched into the tall cell
/// (`reshape`); the box drawing and blocks are drawn on the cell's grid so
/// neighbouring cells join.
PixelFont buildTerminalFont() {
  const ascent = 13, cellH = 16, base = 12;
  final dialog = buildDialogFont();
  final glyphs = <int, Glyph>{};

  for (final cp in dialog.codePoints) {
    final g = dialog.glyphs[cp]!;
    if (cp == 0x20 || cp == 0xA0) {
      glyphs[cp] = Glyph.parse('', advance: 8);
      continue;
    }
    if (isKana(cp)) {
      if (cp == 0x3000) {
        glyphs[cp] = Glyph.parse('', advance: 16);
        continue;
      }
      final b = reshape(g, sx: 1.45, sy: 1.3, base: 14, ox: 1);
      glyphs[cp] = b.toGlyph(advance: 16);
      continue;
    }
    final src = Bmp.fromGlyph(g);
    final span = (src.maxX - src.minX).clamp(0, 99);
    final sx = span == 0 ? 1.0 : (6 / span < 1.5 ? 6 / span : 1.5);
    var b = reshape(g, sx: sx, sy: 1.2, base: base);
    final width = b.maxX - b.minX + 1;
    b = b.shifted((8 - width) ~/ 2 - b.minX, 0);
    glyphs[cp] = b.toGlyph(advance: 8);
  }

  // Wide bars: hyphen, underscore, and the box drawing / blocks.
  glyphs[0x2D] = Bmp.parse('#####', x: 1, y: 8).toGlyph(advance: 8);
  glyphs[0x5F] = Bmp.parse('########', y: 14).toGlyph(advance: 8);
  addBoxDrawing(glyphs);
  // Digits: a slashed zero (O stays plain), serifed one.
  glyphs[0x30] = _slashedZero(glyphs[0x30]!);

  final font = PixelFont(
    name: 'Terminal',
    description:
        'Old computer terminal font in an 8x16 cell: Latin, Latin-1, box '
        'drawing, block shades and full width kana.',
    cellHeight: cellH,
    ascent: ascent,
    lineGap: 0,
    xHeight: 7,
    capHeight: 9,
    glyphs: glyphs,
    fallback: Glyph.parse(
      '#######./#.....#./#.....#./#.....#./#.....#./#.....#./#.....#./#######.'
          .replaceAll('.', '.')
          .replaceAll('/', '/'),
      top: 4,
      advance: 8,
    ),
  );
  // A terminal cell is fixed: no kerning.
  return font;
}

Glyph _slashedZero(Glyph zero) {
  final b = Bmp.fromGlyph(zero);
  final x0 = b.minX, x1 = b.maxX, y0 = b.minY, y1 = b.maxY;
  b.line(x0 + 1, y1 - 1, x1 - 1, y0 + 1);
  return b.toGlyph(advance: 8);
}
