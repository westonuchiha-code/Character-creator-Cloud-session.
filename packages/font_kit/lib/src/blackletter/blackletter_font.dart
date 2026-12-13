import '../dialog/dialog_font.dart';
import '../font.dart';
import '../forge/bmp.dart';
import '../forge/derive.dart';
import '../glyph.dart';

/// A vertical run of dots: column x, rows y0..y1.
typedef _Stem = (int x, int y0, int y1);

List<_Stem> _stems(Bmp b, {int minLen = 3}) {
  final out = <_Stem>[];
  final cols = <int>{for (final p in b.d) p.$1};
  for (final x in cols) {
    final ys = [
      for (final p in b.d)
        if (p.$1 == x) p.$2,
    ]..sort();
    var s = ys.first;
    for (var i = 1; i <= ys.length; i++) {
      if (i == ys.length || ys[i] != ys[i - 1] + 1) {
        if (ys[i - 1] - s + 1 >= minLen) out.add((x, s, ys[i - 1]));
        if (i < ys.length) s = ys[i];
      }
    }
  }
  return out;
}

/// Source columns carried to new ones: stems end up at least [gap] apart,
/// everything in between is stretched evenly.
double Function(int) _spread(Bmp src, List<_Stem> stems, double sx, int gap) {
  final cols = {for (final s in stems) s.$1}.toList()..sort();
  final keys = <int>[src.minX, ...cols, src.maxX];
  final xs = <int>[];
  for (final k in keys) {
    if (xs.isEmpty || xs.last != k) xs.add(k);
  }
  final tx = <double>[0];
  for (var i = 1; i < xs.length; i++) {
    final step = (xs[i] - xs[i - 1]) * sx;
    final stemPair = cols.contains(xs[i]) && cols.contains(xs[i - 1]);
    tx.add(tx.last + (stemPair && step < gap ? gap : step));
  }
  return (int x) {
    for (var i = 1; i < xs.length; i++) {
      if (x <= xs[i]) {
        final t = (x - xs[i - 1]) / (xs[i] - xs[i - 1]);
        return tx[i - 1] + t * (tx[i] - tx[i - 1]);
      }
    }
    return tx.last;
  };
}

final _tall = <int>{...'bdfhklt'.runes, 0xDF, 0xFE, 0xF0};

bool _isCapital(int cp) =>
    (cp >= 0x41 && cp <= 0x5A) || (cp >= 0xC0 && cp <= 0xDE && cp != 0xD7);

/// "Blackletter": a gothic text hand for spell tomes and old documents.
///
/// Cell 14 dots high (baseline below row 11): capitals 9 tall, small letters
/// 7, descenders 2. Down strokes are three dots thick with slanted diamond
/// ends, joins and curves are hairlines; capitals get a flag at the head and
/// a spur at the foot. Built from Dialog's letters (their strokes are
/// re-drawn with the pen: see `_inked`).
PixelFont buildBlackletterFont() {
  const base = 11, ascent = 12, cellH = 14, sy = 1.2;
  final dialog = buildDialogFont();
  final glyphs = <int, Glyph>{};
  glyphs[0x20] = Glyph.parse('', advance: 5);
  glyphs[0xA0] = Glyph.parse('', advance: 5);
  for (final cp in dialog.codePoints) {
    final g = dialog.glyphs[cp]!;
    if (isKana(cp) || cp == 0x20 || cp == 0xA0) continue;
    final cap = _isCapital(cp);
    final src = Bmp.fromGlyph(g);
    final xmap = _spread(src, _stems(src), cap ? 1.3 : 1.15, cap ? 6 : 4);
    // Rows above [yb] (accents) keep their size; the body is stretched.
    final yb = (cap || _tall.contains(cp) || cp < 0x41) ? 3 : 5;
    final top = base + (yb - dialogBase) * sy;
    var b = src.warped((x, y) {
      final double ny = y >= yb
          ? (y > dialogBase
                ? (base + (y - dialogBase)).toDouble()
                : base + (y - dialogBase) * sy)
          : top + (y - yb);
      return (xmap(x), ny);
    });
    b = _inked(b, cap);
    if (cp == 0x31) b = _baseBar(b);
    b = fitRows(b, cellH);
    b = b.shifted(-b.minX, 0);
    glyphs[cp] = b.toGlyph(advance: b.maxX + 2);
  }
  final font = PixelFont(
    name: 'Blackletter',
    description:
        'Gothic text hand for spell tomes and old documents: thick down '
        'strokes with diamond feet, hairline joins, flagged capitals; '
        'Latin and Latin-1.',
    cellHeight: cellH,
    ascent: ascent,
    lineGap: 1,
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

/// The skeleton drawn with the pen: down strokes become thick stems with
/// slanted (diamond) ends, the rest stays hairline.
Bmp _inked(Bmp sk, bool cap) {
  final out = sk.copy();
  for (final (x, y0, y1) in _stems(sk)) {
    for (var y = y0; y <= y1; y++) {
      out.add(x - 1, y);
      out.add(x, y);
      out.add(x + 1, y);
    }
    out.d.remove((x - 1, y0));
    out.d.remove((x + 1, y1));
    if (cap) {
      out.add(x - 2, y0);
      out.add(x - 3, y0 - 1);
      out.add(x + 2, y1);
      out.add(x + 3, y1);
    }
  }
  if (cap) {
    // Long bars across a capital (T, E, F, Z ...) are a dot thicker.
    for (final p in sk.d) {
      if (sk.has(p.$1 + 1, p.$2) &&
          sk.has(p.$1 + 2, p.$2) &&
          sk.has(p.$1 + 3, p.$2) &&
          !sk.has(p.$1, p.$2 + 1) &&
          !sk.has(p.$1 + 1, p.$2 + 1)) {
        out.add(p.$1, p.$2 + 1);
        out.add(p.$1 + 1, p.$2 + 1);
        out.add(p.$1 + 2, p.$2 + 1);
        out.add(p.$1 + 3, p.$2 + 1);
      }
    }
  }
  return out;
}

/// The figure one stands on a bar, so it is not the small letter l.
Bmp _baseBar(Bmp b) {
  final y = b.maxY, x = (b.minX + b.maxX) ~/ 2;
  for (var i = -3; i <= 3; i++) {
    b.add(x + i, y);
  }
  return b;
}

const _kerning = <String, int>{
  'AV': -1,
  'AW': -1,
  'AT': -1,
  'TA': -1,
  'LT': -1,
  'LV': -1,
  'LY': -1,
  'To': -1,
  'Ta': -1,
  'Te': -1,
  'Tr': -1,
  'Yo': -1,
  'Ya': -1,
  'Wa': -1,
  'Wo': -1,
  'Vo': -1,
  'Va': -1,
  'T.': -2,
  'T,': -2,
  'F.': -2,
  'P.': -2,
  'Y.': -2,
  'V.': -2,
};
