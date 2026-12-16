// Review sheets for people (not an export format): rows of pieces,
// each with its frames side by side, scaled up, labelled.
import 'package:font_kit/font_kit.dart';

import 'piece.dart';

PixelFont? _small;

/// One row per entry of [rows]: a label, then each piece's [UiPiece.demo]
/// frames. [scale] blows every dot up.
Px reviewSheet(
  List<(String, List<UiPiece>)> rows, {
  int scale = 3,
  int background = 0xFF3A4150,
  int labelWidth = 90,
}) {
  final font = _small ??= buildFontById('small')!;
  const gap = 4;
  final heights = <int>[], widths = <int>[];
  for (final (_, pieces) in rows) {
    var w = 0, h = 10;
    for (final p in pieces) {
      for (final f in p.demo) {
        w += f.w * scale + gap;
        if (f.h * scale > h) h = f.h * scale;
      }
      w += gap * 2;
    }
    widths.add(w);
    heights.add(h);
  }
  final width = labelWidth + widths.fold<int>(0, (m, w) => w > m ? w : m) + gap;
  final height = heights.fold<int>(0, (s, h) => s + h + gap * 2) + gap;
  final out = Px(width, height);
  out.px.fillRange(0, out.px.length, background);
  final buf = PixelBuffer.wrap(width, height, out.px);
  var y = gap;
  for (final (r, (label, pieces)) in rows.indexed) {
    // A darker band behind each row, a checker under the pictures.
    for (var j = y - 2; j < y + heights[r] + 2; j++) {
      for (var i = 0; i < width; i++) {
        final dark = i >= labelWidth && ((i ~/ 6 + j ~/ 6) & 1) == 0;
        out.set(i, j, dark ? 0xFF323844 : 0xFF353C4A);
      }
    }
    font.draw(
      buf,
      label,
      4,
      y + 2,
      style: const PixelTextStyle(color: 0xFFE8ECF4),
      maxWidth: labelWidth - 8,
    );
    var x = labelWidth;
    for (final p in pieces) {
      for (final f in p.demo) {
        for (var j = 0; j < f.h * scale; j++) {
          for (var i = 0; i < f.w * scale; i++) {
            out.over(x + i, y + j, f.px[(j ~/ scale) * f.w + i ~/ scale]);
          }
        }
        x += f.w * scale + gap;
      }
      x += gap * 2;
    }
    y += heights[r] + gap * 2;
  }
  return out;
}
