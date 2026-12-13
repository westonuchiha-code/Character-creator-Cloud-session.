/// A book's pages as pictures, for reading it: each page the owner's
/// paper tile in the book's page colour, its text laid out by font_kit in
/// the book's own font (wrapped, cut where the page ends) and its number
/// at the foot.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show photoTile;
import 'package:font_kit/font_kit.dart';

import 'design.dart';
import 'registry.dart';

/// One page as a picture: [width] by [height] texels, opaque ARGB, and
/// whether its text ran past the foot of the page (the rest is cut).
class BookPageArt {
  const BookPageArt(this.width, this.height, this.argb, {this.cut = false});
  final int width, height;
  final Uint32List argb;
  final bool cut;
}

/// How wide a page picture is, in texels (its height follows the book's
/// own shape).
const bookPageTexels = 144;

/// The ink a page is written in.
const bookPageInk = 0xFF2A241E;

/// The page's size in texels for [d] (a book's height over its width).
(int, int) bookPageSize(GameItemDesign d) {
  final k = BookDims(d);
  final h = (bookPageTexels * k.h / k.w).round();
  return (bookPageTexels, h.clamp(bookPageTexels * 3 ~/ 4, bookPageTexels * 2));
}

/// How many pages [d] shows: its own, and at least two (a blank book
/// still opens on two facing pages).
int bookPageCount(GameItemDesign d) => math.max(2, d.pages.length);

/// The text of page [index] of [d] (blank past its last).
String bookPageText(GameItemDesign d, int index) =>
    index >= 0 && index < d.pages.length ? d.pages[index] : '';

int _mix(int a, int b, double t) {
  int ch(int s) =>
      (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t)
          .round()
          .clamp(0, 255);
  return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

/// Page [index] (0 first) of [d] as a picture. [left]: it is the left
/// page of the spread (its spine side, darkened a little, is on the
/// right).
BookPageArt paintBookReaderPage(
  GameItemDesign d,
  int index, {
  required bool left,
}) {
  final (w, h) = bookPageSize(d);
  final paper = ItemKit.channel('bookPages')!.valueIn(d);
  final tile = photoTile('paper')!;
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var c = tile.texel(paper, x, y, gain: 0.9);
      // The page curves into the spine: shade toward the gutter, and the
      // outer edge a touch darker.
      final gutter = left ? w - 1 - x : x;
      if (gutter < 14) c = _mix(c, 0xFF000000, (14 - gutter) / 14 * 0.22);
      final outer = left ? x : w - 1 - x;
      if (outer < 2) c = _mix(c, 0xFF000000, 0.1);
      px[y * w + x] = c;
    }
  }
  final font = bookFontOf(d.part('bookFont', 'dialog'));
  const margin = 10;
  final foot = font.cellHeight + 8;
  final style = const PixelTextStyle(color: bookPageInk, lineSpacing: 1);
  final text = bookPageText(d, index);
  var cut = false;
  if (text.trim().isNotEmpty) {
    final lay = font.layout(text, style: style, maxWidth: w - 2 * margin);
    // As many lines as fit above the page number.
    var n = lay.lines.length;
    while (n > 0 &&
        TextLayout(lay.lines.sublist(0, n), font, style, lay.maxWidth).height >
            h - margin - foot) {
      n--;
    }
    cut = n < lay.lines.length;
    if (n > 0) {
      _draw(
        px,
        w,
        h,
        font,
        TextLayout(lay.lines.sublist(0, n), font, style, lay.maxWidth),
        margin,
        margin,
      );
    }
  }
  // The page number, at the foot in the middle.
  final num = font.layout(
    '${index + 1}',
    style: const PixelTextStyle(color: 0xFF6A6052),
  );
  _draw(px, w, h, font, num, (w - num.textWidth) ~/ 2, h - foot + 3);
  return BookPageArt(w, h, px, cut: cut);
}

/// [lay] drawn onto the page [px] at ([x], [y]) (its own pixels over the
/// paper, where they have colour).
void _draw(
  Uint32List px,
  int w,
  int h,
  PixelFont font,
  TextLayout lay,
  int x,
  int y,
) {
  final pad = lay.style.padding;
  final bw = lay.width + pad.left + pad.right;
  final bh = lay.height + pad.top + pad.bottom;
  if (bw <= 0 || bh <= 0) return;
  final b = PixelBuffer(bw, bh);
  font.drawLayout(b, lay, 0, 0);
  for (var j = 0; j < bh; j++) {
    for (var i = 0; i < bw; i++) {
      final c = b.pixels[j * bw + i];
      final a = (c >> 24) & 255;
      final xx = x + i - pad.left, yy = y + j - pad.top;
      if (a == 0 || xx < 0 || yy < 0 || xx >= w || yy >= h) continue;
      // (Ink soaks into paper: a little of the paper shows through.)
      px[yy * w + xx] = _mix(px[yy * w + xx], c | 0xFF000000, a / 255 * 0.9);
    }
  }
}

/// The two facing pages for the spread that holds page [index]: (left,
/// right) page indices. A book read right to left starts on the right.
(int, int) bookSpreadOf(GameItemDesign d, int index) {
  final first = index - index % 2;
  return BookDims(d).spec.rtl ? (first + 1, first) : (first, first + 1);
}
