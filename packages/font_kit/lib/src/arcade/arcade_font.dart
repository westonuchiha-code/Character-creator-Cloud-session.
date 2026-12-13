import '../dialog/dialog_font.dart';
import '../font.dart';
import '../forge/bmp.dart';
import '../forge/derive.dart';
import '../glyph.dart';

/// Letters and digits as skeletons on a 6 x 7 grid (x 0-5, y 0-6): strokes
/// of `x,y x,y ...` separated by '|'. Every skeleton dot becomes a 2 x 2
/// block ([brush2]), so letters are 7 wide and 8 tall with two dot strokes.
const arcadeSkeleton = <String, String>{
  'A': '0,6 0,2 2,0 3,0 5,2 5,6|0,3 5,3',
  'B': '0,0 4,0 5,1 5,2 4,3 0,3|4,3 5,4 5,5 4,6 0,6|0,0 0,6',
  'C': '5,1 4,0 1,0 0,1 0,5 1,6 4,6 5,5',
  'D': '0,0 3,0 5,2 5,4 3,6 0,6 0,0',
  'E': '5,0 0,0 0,6 5,6|0,3 4,3',
  'F': '5,0 0,0 0,6|0,3 4,3',
  'G': '5,1 4,0 1,0 0,1 0,5 1,6 4,6 5,5 5,3 3,3',
  'H': '0,0 0,6|5,0 5,6|0,3 5,3',
  'I': '0,0 2,0|1,0 1,6|0,6 2,6',
  'J': '5,0 5,5 4,6 1,6 0,5',
  'K': '0,0 0,6|5,0 1,3|1,3 5,6',
  'L': '0,0 0,6 5,6',
  'M': '0,6 0,0 2,3 3,3 5,0 5,6',
  'N': '0,6 0,0 5,6 5,0',
  'O': '1,0 4,0 5,1 5,5 4,6 1,6 0,5 0,1 1,0',
  'P': '0,6 0,0 4,0 5,1 5,2 4,3 0,3',
  'Q': '1,0 4,0 5,1 5,5 4,6 1,6 0,5 0,1 1,0|3,4 5,6',
  'R': '0,6 0,0 4,0 5,1 5,2 4,3 0,3|2,3 5,6',
  'S': '5,1 4,0 1,0 0,1 0,2 1,3 4,3 5,4 5,5 4,6 1,6 0,5',
  'T': '0,0 5,0|2,0 2,6',
  'U': '0,0 0,5 1,6 4,6 5,5 5,0',
  'V': '0,0 2,6 3,6 5,0',
  'W': '0,0 0,6 2,3 3,3 5,6 5,0',
  'X': '0,0 5,6|5,0 0,6',
  'Y': '0,0 2,3 3,3 5,0|2,3 2,6',
  'Z': '0,0 5,0 0,6 5,6',
  '0': '1,0 4,0 5,1 5,5 4,6 1,6 0,5 0,1 1,0|1,5 4,1',
  '1': '0,2 2,0 2,6|0,6 4,6',
  '2': '0,1 1,0 4,0 5,1 5,2 0,6 5,6',
  '3': '0,0 5,0 2,3 4,3 5,4 5,5 4,6 1,6 0,5',
  '4': '4,0 4,6|4,0 0,4 5,4',
  '5': '5,0 0,0 0,3 4,3 5,4 5,5 4,6 1,6 0,5',
  '6': '5,1 4,0 1,0 0,1 0,5 1,6 4,6 5,5 5,4 4,3 0,3',
  '7': '0,0 5,0 2,6',
  '8': '1,0 4,0 5,1 5,2 4,3 1,3 0,2 0,1 1,0|4,3 5,4 5,5 4,6 1,6 0,5 0,4 1,3',
  '9': '0,5 1,6 4,6 5,5 5,1 4,0 1,0 0,1 0,2 1,3 5,3',
  // Signs.
  '!': '0,0 0,4|0,6',
  '"': '0,0 0,1|3,0 3,1',
  '#': '1,0 1,6|4,0 4,6|0,2 5,2|0,5 5,5',
  r'$': '5,2 4,1 1,1 0,2 1,3 4,3 5,4 4,5 1,5 0,4|2,0 2,6',
  '%': '0,0 1,0 1,1 0,1 0,0|4,5 5,5 5,6 4,6 4,5|5,0 0,6',
  '&': '5,6 1,2 1,1 2,0 3,0 4,1 4,2 0,5 1,6 3,6 5,4',
  "'": '0,0 0,1',
  '(': '2,0 1,1 1,5 2,6',
  ')': '1,0 2,1 2,5 1,6',
  '*': '2,0 2,6|0,1 4,5|4,1 0,5',
  '+': '2,1 2,5|0,3 5,3',
  '-': '0,3 3,3',
  '/': '5,0 0,6',
  ':': '0,1|0,5',
  '<': '5,0 0,3 5,6',
  '=': '0,1 5,1|0,4 5,4',
  '>': '0,0 5,3 0,6',
  '?': '0,1 1,0 4,0 5,1 5,2 4,3 2,3 2,4|2,6',
  '[': '3,0 1,0 1,6 3,6',
  r'\': '0,0 5,6',
  ']': '0,0 2,0 2,6 0,6',
  '^': '0,3 2,0 3,0 5,3',
  '_': '0,6 5,6',
  '`': '0,0 1,1',
  '{': '3,0 2,0 1,1 1,2 0,3 1,4 1,5 2,6 3,6',
  '|': '0,0 0,6',
  '}': '0,0 1,0 2,1 2,2 3,3 2,4 2,5 1,6 0,6',
  '~': '0,4 1,3 2,3 3,4 4,4 5,3',
};

/// Signs drawn dot by dot ('top:rows'; 8 rows in the cell).
const arcadeDirect = <String, String>{
  ',': '5:##/##/#.',
  '.': '6:##/##',
  ';': '1:##/##/../../##/##/#.',
  '@': '0:.#####./##...##/##.####/##.#.##/##.####/##...../.#####.',
};

PixelFont buildArcadeFont() {
  final glyphs = <int, Glyph>{};
  glyphs[0x20] = Glyph.parse('', advance: 6);
  glyphs[0xA0] = Glyph.parse('', advance: 6);
  glyphs[0x3000] = Glyph.parse('', advance: 8);

  final shapes = <String, Glyph>{};
  arcadeSkeleton.forEach((ch, s) {
    final b = (Bmp()..strokes(s)).dilated(brush2);
    final digit = ch.codeUnitAt(0) >= 0x30 && ch.codeUnitAt(0) <= 0x39;
    final w = b.maxX + 1;
    // Digits are all 8 wide (scores line up); the rest 1 dot of space.
    shapes[ch] = digit
        ? b.shifted((7 - w) ~/ 2, 0).toGlyph(advance: 8)
        : b.toGlyph(advance: w + 1);
  });
  arcadeDirect.forEach((ch, s) {
    final i = s.indexOf(':');
    final g = Glyph.parse(
      s.substring(i + 1),
      top: int.parse(s.substring(0, i)),
    );
    shapes[ch] = g.copyWith(advance: g.width + 2);
  });
  shapes.forEach((ch, g) => glyphs[ch.runes.first] = g);
  // Lower case is capitals too.
  for (var c = 0x41; c <= 0x5A; c++) {
    glyphs[c + 0x20] = glyphs[c]!;
  }

  _addKana(glyphs);

  final font = PixelFont(
    name: 'Arcade',
    description:
        'Chunky bold capitals in an 8x8 cell for titles and scores: ASCII '
        '(lower case draws capitals) and bold hiragana and katakana.',
    cellHeight: 8,
    ascent: 8,
    lineGap: 1,
    xHeight: 8,
    capHeight: 8,
    glyphs: glyphs,
    fallback: Glyph.parse(
      '#####./#...#./#...#./#...#./#...#./#...#./#####.',
      top: 1,
      advance: 7,
    ),
  );
  font.addKerning(const {
    'AV': -1,
    'VA': -1,
    'AT': -1,
    'TA': -1,
    'LT': -1,
    'LY': -1,
    'AY': -1,
    'YA': -1,
  });
  return font;
}

/// Kana in the same 8 x 8 cell: Dialog's strokes squeezed to 7 dots and
/// made bold across (down strokes two dots thick, as in classic 8 x 8 game
/// kana; the horizontal strokes stay one dot so the shapes keep their gaps).
void _addKana(Map<int, Glyph> glyphs) {
  final dialog = buildDialogFont();
  for (final cp in dialog.codePoints) {
    if (!isKana(cp) || cp == 0x3000) continue;
    final src = Bmp.fromGlyph(dialog.glyphs[cp]!);
    var b = src.warped((x, y) => (x * 0.62, y * 0.7)).dilated(const [
      (0, 0),
      (1, 0),
    ]);
    b = fitRows(b.shifted(-b.minX, 0), 8);
    glyphs[cp] = b.toGlyph(advance: 8);
  }
}
