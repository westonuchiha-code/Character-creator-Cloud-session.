import 'dart:math' as math;

import 'buffer.dart';
import 'font.dart';
import 'glyph.dart';

enum PixelAlign { left, center, right }

/// How text looks. Sizes are in font pixels; [scale] makes every font pixel
/// a block of scale x scale dots on the picture.
class PixelTextStyle {
  const PixelTextStyle({
    this.scale = 1,
    this.color = 0xFFFFFFFF,
    this.outline,
    this.shadow,
    this.shadowDx = 1,
    this.shadowDy = 1,
    this.letterSpacing = 0,
    this.lineSpacing = 0,
    this.align = PixelAlign.left,
  });

  final int scale;
  final int color;

  /// Colour of a one-font-pixel outline around every letter (null = none).
  final int? outline;

  /// Colour of a drop shadow (letters and outline), offset by
  /// ([shadowDx], [shadowDy]) font pixels (null = none).
  final int? shadow;
  final int shadowDx, shadowDy;

  /// Extra font pixels between letters / between lines.
  final int letterSpacing, lineSpacing;
  final PixelAlign align;

  /// Dots the effects reach beyond the text box: left, top, right, bottom.
  ({int left, int top, int right, int bottom}) get padding {
    final o = outline == null ? 0 : scale;
    var l = o, t = o, r = o, b = o;
    if (shadow != null) {
      l = math.max(l, o - shadowDx * scale);
      r = math.max(r, o + shadowDx * scale);
      t = math.max(t, o - shadowDy * scale);
      b = math.max(b, o + shadowDy * scale);
    }
    return (left: l, top: t, right: r, bottom: b);
  }

  PixelTextStyle copyWith({
    int? scale,
    int? color,
    int? outline,
    int? shadow,
    int? shadowDx,
    int? shadowDy,
    int? letterSpacing,
    int? lineSpacing,
    PixelAlign? align,
  }) => PixelTextStyle(
    scale: scale ?? this.scale,
    color: color ?? this.color,
    outline: outline ?? this.outline,
    shadow: shadow ?? this.shadow,
    shadowDx: shadowDx ?? this.shadowDx,
    shadowDy: shadowDy ?? this.shadowDy,
    letterSpacing: letterSpacing ?? this.letterSpacing,
    lineSpacing: lineSpacing ?? this.lineSpacing,
    align: align ?? this.align,
  );
}

class PlacedGlyph {
  const PlacedGlyph(this.codePoint, this.glyph, this.x);
  final int codePoint;
  final Glyph glyph;

  /// Pen position in font pixels from the line's start.
  final int x;
}

class TextLine {
  const TextLine(this.text, this.glyphs, this.width);
  final String text;
  final List<PlacedGlyph> glyphs;

  /// In font pixels (no trailing letter spacing).
  final int width;
}

/// Text broken into lines, ready to measure or draw.
class TextLayout {
  const TextLayout(this.lines, this.font, this.style, this.maxWidth);
  final List<TextLine> lines;
  final PixelFont font;
  final PixelTextStyle style;

  /// The width asked for, in dots (null = as wide as the longest line).
  final int? maxWidth;

  int get _lineStep => font.lineHeight + style.lineSpacing;

  /// Widest line, in dots.
  int get textWidth =>
      lines.fold(0, (m, l) => math.max(m, l.width)) * style.scale;

  /// Width of the text box in dots: [maxWidth] if given, else [textWidth].
  int get width => maxWidth ?? textWidth;

  /// Height of all lines in dots.
  int get height => lines.isEmpty
      ? 0
      : (font.cellHeight + (lines.length - 1) * _lineStep) * style.scale;

  /// The line's left edge in dots, from the box's left, after alignment.
  int lineOffset(TextLine l) {
    final free = width - l.width * style.scale;
    return switch (style.align) {
      PixelAlign.left => 0,
      PixelAlign.center => free ~/ 2,
      PixelAlign.right => free,
    };
  }
}

bool _isWide(int c) =>
    (c >= 0x3000 && c <= 0x30FF) ||
    (c >= 0x4E00 && c <= 0x9FFF) ||
    (c >= 0xFF00 && c <= 0xFFEF);

/// Characters that may not start a line (closing marks, long vowel, small kana).
const _noStart =
    '、。，．」』）】！？～・ー゛゜ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮ'
    '!?.,:;)]}%';

/// Characters that may not end a line.
const _noEnd = '「『（【([{';

extension PixelFontText on PixelFont {
  int _lineWidth(String text, PixelTextStyle style) =>
      _placeLine(text, style).width;

  TextLine _placeLine(String text, PixelTextStyle style) {
    final placed = <PlacedGlyph>[];
    var x = 0;
    int? prev;
    var first = true;
    for (final c in text.runes) {
      if (c == 0x0D) continue;
      final cp = c == 9 ? 0x20 : c;
      final g = glyphFor(cp);
      if (!first) x += style.letterSpacing;
      if (prev != null) x += kern(prev, cp);
      placed.add(PlacedGlyph(cp, g, x));
      x += g.advance;
      prev = cp;
      first = false;
    }
    return TextLine(text, placed, x);
  }

  /// Breaks [text] into lines: at '\n', and (when [maxWidth] in dots is
  /// given) at spaces, between Japanese characters (not before 。」 and the
  /// like), and inside words wider than the box.
  TextLayout layout(
    String text, {
    PixelTextStyle style = const PixelTextStyle(),
    int? maxWidth,
  }) {
    final out = <TextLine>[];
    final limit = maxWidth == null ? null : maxWidth ~/ style.scale;
    for (final para in text.replaceAll('\r', '').split('\n')) {
      if (limit == null) {
        out.add(_placeLine(para, style));
        continue;
      }
      var line = '';
      void flush() {
        out.add(_placeLine(line.trimRight(), style));
        line = '';
      }

      for (final unit in _units(para)) {
        final isSpace = unit.trim().isEmpty;
        if (_lineWidth(line + unit, style) <= limit ||
            (isSpace) ||
            (line.isEmpty && unit.runes.length == 1) ||
            (line.isNotEmpty && _noStart.contains(unit.characters1))) {
          line += unit;
          continue;
        }
        // Does not fit.
        if (line.isNotEmpty) {
          var carry = '';
          if (_noEnd.contains(line.trimRight().characters1Last)) {
            final t = line.trimRight();
            carry = t.substring(t.length - 1);
            line = t.substring(0, t.length - 1);
          }
          flush();
          line = carry;
          if (_lineWidth(line + unit, style) <= limit) {
            line += unit;
            continue;
          }
        }
        // A unit wider than the box on its own: split between characters.
        for (final c in unit.runes.map(String.fromCharCode)) {
          if (line.isNotEmpty &&
              _lineWidth(line + c, style) > limit &&
              !_noStart.contains(c)) {
            flush();
          }
          line += c;
        }
      }
      flush();
    }
    return TextLayout(out, this, style, maxWidth);
  }

  /// Size in dots of [text] (without outline or shadow; see
  /// [PixelTextStyle.padding]).
  ({int width, int height}) measure(
    String text, {
    PixelTextStyle style = const PixelTextStyle(),
    int? maxWidth,
  }) {
    final l = layout(text, style: style, maxWidth: maxWidth);
    return (width: l.textWidth, height: l.height);
  }

  /// Draws [text] with its top-left corner at ([x], [y]) on [dst] and
  /// returns the layout used. Alignment is within [maxWidth] (dots) when
  /// given, otherwise within the longest line.
  TextLayout draw(
    PixelBuffer dst,
    String text,
    int x,
    int y, {
    PixelTextStyle style = const PixelTextStyle(),
    int? maxWidth,
  }) {
    final lay = layout(text, style: style, maxWidth: maxWidth);
    drawLayout(dst, lay, x, y);
    return lay;
  }

  void drawLayout(PixelBuffer dst, TextLayout lay, int x, int y) {
    final st = lay.style;
    final s = st.scale;
    final pad = st.padding;
    final boxW = lay.width, boxH = lay.height;
    final w = boxW + pad.left + pad.right;
    final h = boxH + pad.top + pad.bottom;
    if (w <= 0 || h <= 0) return;
    // 1 = ink, 2 = outline, 3 = shadow (drawn in that order of priority).
    final ink = List<bool>.filled(w * h, false);
    for (var li = 0; li < lay.lines.length; li++) {
      final line = lay.lines[li];
      final ox = pad.left + lay.lineOffset(line);
      final oy = pad.top + li * lay._lineStep * s;
      for (final p in line.glyphs) {
        final g = p.glyph;
        for (var gy = 0; gy < g.height; gy++) {
          for (var gx = 0; gx < g.width; gx++) {
            if (!g.ink(gx, gy)) continue;
            final px = ox + (p.x + g.left + gx) * s;
            final py = oy + (g.top + gy) * s;
            for (var j = 0; j < s; j++) {
              for (var i = 0; i < s; i++) {
                final xx = px + i, yy = py + j;
                if (xx >= 0 && yy >= 0 && xx < w && yy < h) {
                  ink[yy * w + xx] = true;
                }
              }
            }
          }
        }
      }
    }
    final outline = st.outline == null ? null : _dilate(ink, w, h, s);
    final under = outline ?? ink;
    List<bool>? shadow;
    if (st.shadow != null) {
      shadow = List<bool>.filled(w * h, false);
      final dx = st.shadowDx * s, dy = st.shadowDy * s;
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          if (!under[j * w + i]) continue;
          final xx = i + dx, yy = j + dy;
          if (xx >= 0 && yy >= 0 && xx < w && yy < h) {
            shadow[yy * w + xx] = true;
          }
        }
      }
    }
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final k = j * w + i;
        int? c;
        if (ink[k]) {
          c = st.color;
        } else if (outline != null && outline[k]) {
          c = st.outline;
        } else if (shadow != null && shadow[k]) {
          c = st.shadow;
        }
        if (c != null) dst.blend(x - pad.left + i, y - pad.top + j, c);
      }
    }
  }
}

/// [ink] grown by [r] dots in all 8 directions (the dots themselves stay).
List<bool> _dilate(List<bool> ink, int w, int h, int r) {
  final out = List<bool>.from(ink);
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      if (!ink[j * w + i]) continue;
      for (var dj = -r; dj <= r; dj++) {
        for (var di = -r; di <= r; di++) {
          final xx = i + di, yy = j + dj;
          if (xx >= 0 && yy >= 0 && xx < w && yy < h) out[yy * w + xx] = true;
        }
      }
    }
  }
  return out;
}

/// Splits a paragraph into break units: words, runs of spaces and single
/// Japanese characters.
Iterable<String> _units(String s) sync* {
  final b = StringBuffer();
  var space = false;
  void emit(List<String> out) {
    if (b.isNotEmpty) {
      out.add(b.toString());
      b.clear();
    }
  }

  final out = <String>[];
  for (final c in s.runes) {
    final ch = String.fromCharCode(c);
    final sp = c == 0x20 || c == 9;
    if (_isWide(c)) {
      emit(out);
      out.add(ch);
      space = false;
    } else {
      if (b.isNotEmpty && sp != space) emit(out);
      space = sp;
      b.write(ch);
    }
  }
  emit(out);
  yield* out;
}

extension on String {
  String get characters1 => isEmpty ? '' : String.fromCharCode(runes.first);
  String get characters1Last => isEmpty ? '' : String.fromCharCode(runes.last);
}
