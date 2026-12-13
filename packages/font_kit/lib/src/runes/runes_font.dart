import '../font.dart';
import '../forge/bmp.dart';
import '../glyph.dart';

/// "Runes": a made-up alphabet of our own, for an in-game language.
///
/// Every letter A-Z has an angular rune (the a-z code points draw the same
/// runes: the alphabet has no case), every digit a numeral, and a few signs
/// are drawn plainly. [runeStrokes] is the one table that defines the
/// shapes; the font, [runesEncode] and [runesDecode] all come from it.
///
/// A rune is drawn as one dot lines on a 5 x 9 grid (x 0-4, y 0-8): strokes
/// of `x,y x,y ...` separated by '|' (see `dialog/strokes.dart`). Numerals
/// are only 5 tall (y 2-6) so a number never looks like a word.
///
/// Letters (a staff is the long stroke down the middle):
///   A  staff, two branches leaning up to the right
///   B  staff, two branches leaning up to the left
///   C  staff, outward branches at the head and foot, right
///   D  the same on the left
///   E  staff with a crossbar high up
///   F  staff with a crossbar low down
///   G  staff, a bump on the right at the head
///   H  staff, a bump on the right at the foot
///   I  staff, a bump on the left at the head
///   J  staff, a bump on the left at the foot
///   K  staff on the left, an arrowhead pointing left (`<`)
///   L  staff on the right, an arrowhead pointing right (`>`)
///   M  two peaks (like a crown's teeth)
///   N  two staves joined by a slope
///   O  a diamond
///   P  staff on the left, a pennant on the right
///   Q  a diamond with a staff through it
///   R  staff on the right, a pennant on the left
///   S  a lightning bolt
///   T  an I-beam: a staff with a bar at each end
///   U  a cup
///   V  a triangle pointing down
///   W  a roof (a house without a floor)
///   X  a cross of two slopes
///   Y  a staff with a fork at its head
///   Z  a zig-zag with a bar at each end
const runeStrokes = <String, String>{
  'A': '2,0 2,8|2,3 4,1|2,6 4,4',
  'B': '2,0 2,8|2,3 0,1|2,6 0,4',
  'C': '2,0 2,8|2,2 4,0|2,6 4,8',
  'D': '2,0 2,8|2,2 0,0|2,6 0,8',
  'E': '2,0 2,8|0,3 4,3',
  'F': '2,0 2,8|0,6 4,6',
  'G': '2,0 2,8|2,0 4,2 2,4',
  'H': '2,0 2,8|2,4 4,6 2,8',
  'I': '2,0 2,8|2,0 0,2 2,4',
  'J': '2,0 2,8|2,4 0,6 2,8',
  'K': '0,0 0,8|0,4 4,0|0,4 4,8',
  'L': '4,0 4,8|4,4 0,0|4,4 0,8',
  'M': '0,8 0,0 2,4 4,0 4,8',
  'N': '0,0 0,8|4,0 4,8|0,2 4,6',
  'O': '2,0 4,4 2,8 0,4 2,0',
  'P': '0,0 0,8|0,1 4,3 0,5',
  'Q': '2,0 4,4 2,8 0,4 2,0|2,0 2,8',
  'R': '4,0 4,8|4,1 0,3 4,5',
  'S': '4,0 0,3 4,5 0,8',
  'T': '2,0 2,8|0,0 4,0|0,8 4,8',
  'U': '0,0 0,5 2,8 4,5 4,0',
  'V': '0,0 2,8 4,0 0,0',
  'W': '0,8 0,2 2,0 4,2 4,8',
  'X': '0,0 4,8|4,0 0,8',
  'Y': '0,0 2,3 4,0|2,3 2,8',
  'Z': '0,0 4,0 0,8 4,8',
  '0': '0,2 4,2 4,6 0,6 0,2',
  '1': '2,2 2,6',
  '2': '1,2 1,6|3,2 3,6',
  '3': '0,2 0,6|2,2 2,6|4,2 4,6',
  '4': '0,2 4,2|0,6 4,6|2,2 2,6',
  '5': '0,2 2,6 4,2',
  '6': '0,6 2,2 4,6',
  '7': '0,2 4,2 0,6',
  '8': '0,2 4,6|4,2 0,6',
  '9': '2,2 4,4 2,6 0,4 2,2',
  '.': '2,8',
  ',': '2,7 1,8',
  '!': '2,0 2,5|2,8',
  '?': '0,2 2,0 4,2 2,5|2,8',
  ':': '2,2|2,6',
  ';': '2,2|2,6 1,8',
  '-': '1,4 3,4',
  "'": '2,0 2,2',
  '"': '1,0 1,2|3,0 3,2',
  '(': '3,0 1,4 3,8',
  ')': '1,0 3,4 1,8',
};

/// First code point of the rune letters in the private use area:
/// [runeLetterBase] + 0 is A, + 25 is Z; [runeDigitBase] + 0 is 0.
const runeLetterBase = 0xE000;
const runeDigitBase = 0xE020;

/// Writes [text] in runes: letters (any case) and digits become the
/// font's private use code points, everything else stays as it is. Show the
/// result in the Runes font (it draws the private use points too), and
/// [runesDecode] gets the words back (in capitals).
String runesEncode(String text) {
  final b = StringBuffer();
  for (final c in text.runes) {
    if (c >= 0x61 && c <= 0x7A) {
      b.writeCharCode(runeLetterBase + c - 0x61);
    } else if (c >= 0x41 && c <= 0x5A) {
      b.writeCharCode(runeLetterBase + c - 0x41);
    } else if (c >= 0x30 && c <= 0x39) {
      b.writeCharCode(runeDigitBase + c - 0x30);
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

/// Reads runes written by [runesEncode] back as English capitals and digits.
/// Also reads plain letters and digits (so mixed text is fine).
String runesDecode(String runes) {
  final b = StringBuffer();
  for (final c in runes.runes) {
    if (c >= runeLetterBase && c < runeLetterBase + 26) {
      b.writeCharCode(0x41 + c - runeLetterBase);
    } else if (c >= runeDigitBase && c < runeDigitBase + 10) {
      b.writeCharCode(0x30 + c - runeDigitBase);
    } else if (c >= 0x61 && c <= 0x7A) {
      b.writeCharCode(c - 0x20);
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

/// The picture of the rune for [char] (a letter of either case, a digit or a
/// sign of the table) as rows of '#' and '.' separated by '/' (the glyph's
/// own rows), or null if there is none.
String? runePicture(String char) {
  final font = _runesCache ??= buildRunesFont();
  final cp = char.toUpperCase().runes.first;
  return font.glyphs[cp]?.rows;
}

/// The character a rune picture ([runePicture]) stands for, or null.
String? runeCharFor(String picture) {
  final font = _runesCache ??= buildRunesFont();
  for (final k in runeStrokes.keys) {
    if (font.glyphs[k.runes.first]!.rows == picture) return k;
  }
  return null;
}

PixelFont? _runesCache;

PixelFont buildRunesFont() {
  final glyphs = <int, Glyph>{};
  runeStrokes.forEach((ch, s) {
    final b = Bmp()..strokes(s, oy: 1);
    final g = b.toGlyph(advance: b.maxX + 3);
    final cp = ch.runes.first;
    glyphs[cp] = g;
    if (cp >= 0x41 && cp <= 0x5A) {
      glyphs[cp + 0x20] = g;
      glyphs[runeLetterBase + cp - 0x41] = g;
    }
    if (cp >= 0x30 && cp <= 0x39) {
      glyphs[runeDigitBase + cp - 0x30] = g;
    }
  });
  // Runes keep a little more room than plain signs; signs are narrow.
  for (final c in '.,!:;\'-"()'.runes) {
    final g = glyphs[c]!;
    glyphs[c] = g.copyWith(advance: g.left + g.width + 2);
  }
  glyphs[0x20] = Glyph.parse('', advance: 5);
  glyphs[0xA0] = Glyph.parse('', advance: 5);
  return PixelFont(
    name: 'Runes',
    description:
        'A made-up rune alphabet: A-Z (and a-z) angular runes, rune numerals '
        'and basic signs. Write English, show runes, decode back with '
        'runesDecode.',
    cellHeight: 12,
    ascent: 10,
    lineGap: 1,
    xHeight: 9,
    capHeight: 9,
    glyphs: glyphs,
    fallback: Glyph.parse(
      '#####/#...#/#...#/#...#/#...#/#...#/#...#/#...#/#####',
      top: 1,
      advance: 7,
    ),
  );
}
