import '../font.dart';
import '../glyph.dart';
import 'bmp.dart';

/// Dialog's baseline: its bottom row above the baseline is row 10.
const dialogBase = 10;

/// True for a code point that is a Japanese kana (and the marks round them).
bool isKana(int cp) =>
    (cp >= 0x3000 && cp <= 0x30FF) || (cp >= 0xFF00 && cp <= 0xFFEF);

/// [g] (one of Dialog's glyphs) stretched by [sx] across and [sy] up and
/// down from the baseline (the bottom row above it lands on row [base]),
/// slanted by [slant] (dots across per dot up; positive leans right).
/// Strokes keep their one dot weight (see [Bmp.warped]).
Bmp reshape(
  Glyph g, {
  double sx = 1,
  double sy = 1,
  double slant = 0,
  int base = dialogBase,
  double ox = 0,
  double oy = 0,
  (double, double) Function(double x, double y)? wobble,
}) {
  final src = Bmp.fromGlyph(g);
  return src.warped((x, y) {
    final ny = base + (y - dialogBase) * sy + oy;
    var nx = x * sx + slant * (base - ny) + ox;
    var yy = ny;
    if (wobble != null) {
      final (a, b) = wobble(nx, yy);
      nx += a;
      yy += b;
    }
    return (nx, yy);
  });
}

/// Moves [b] so its left edge is at [left]; returns it.
Bmp leftAt(Bmp b, int left) => b.isEmpty ? b : b.shifted(left - b.minX, 0);

/// A font with the same code points as [src], each glyph made by [make]
/// (return null to leave one out); copies [src]'s fallback style through
/// [fallback].
Map<int, Glyph> deriveGlyphs(
  PixelFont src,
  Glyph? Function(int cp, Glyph g) make,
) {
  final out = <int, Glyph>{};
  for (final cp in src.codePoints) {
    final g = make(cp, src.glyphs[cp]!);
    if (g != null) out[cp] = g;
  }
  return out;
}

/// [b] moved up or down, if it has to be, to sit inside rows 0 to cellH - 1.
Bmp fitRows(Bmp b, int cellH) {
  if (b.isEmpty) return b;
  if (b.maxY >= cellH) return b.shifted(0, cellH - 1 - b.maxY);
  if (b.minY < 0) return b.shifted(0, -b.minY);
  return b;
}

/// Is [cp] a letter of the basic Latin alphabet?
bool isUpperAscii(int cp) => cp >= 0x41 && cp <= 0x5A;
bool isLowerAscii(int cp) => cp >= 0x61 && cp <= 0x7A;

/// Letters of Dialog that reach the capital line.
final dialogTall = <int>{...'bdfhklt'.runes, 0xDF, 0xFE, 0xF0};

bool isCapitalLatin(int cp) =>
    (cp >= 0x41 && cp <= 0x5A) || (cp >= 0xC0 && cp <= 0xDE && cp != 0xD7);

/// Where Dialog's row [y] lands when the body is stretched by [sy] up from
/// the baseline row [base] (rows below the baseline, and accents above the
/// body, keep their size so they stay legible in a short cell). [cp] says
/// where the body starts: capitals, tall letters and signs at Dialog's row 3,
/// the other small letters at row 5.
double Function(double y) rowMapper(int cp, int base, double sy) {
  final yb = (isCapitalLatin(cp) || dialogTall.contains(cp) || cp < 0x41)
      ? 3
      : 5;
  final top = base + (yb - dialogBase) * sy;
  return (y) {
    if (y >= yb) {
      return y > dialogBase
          ? (base + (y - dialogBase)).toDouble()
          : base + (y - dialogBase) * sy;
    }
    return top + (y - yb);
  };
}
