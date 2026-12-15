// Poster lettering in our own pixel fonts (font_kit): each glyph's dots
// drawn as blocks at any size, wide or tall, bolder (each dot spread) and
// either crisp (pixel blocks) or "stamped": the blocks blurred and cut at
// half their strength, so the letters keep their shapes with rounded,
// inked edges.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:font_kit/font_kit.dart';

/// The fonts posters letter in (built once).
class PosterFonts {
  static final _built = <String, PixelFont>{};

  static PixelFont of(String id) =>
      _built[id] ??= buildFontById(id) ?? buildFontById('dialog')!;

  /// Bold capitals (kana too): titles.
  static PixelFont get block => of('arcade');

  /// Tall thin letters and kana: condensed titles, labels.
  static PixelFont get tall => of('terminal');

  /// Small lines (Latin; kana falls back to Dialog).
  static PixelFont get small => of('small');
  static PixelFont get dialog => of('dialog');

  /// Hand-drawn letters and kana: brush kana.
  static PixelFont get hand => of('handwriting');

  /// Comic capitals and katakana: gig posters.
  static PixelFont get comic => of('comic');
}

/// Every run of lettering painted while this is set (tests check that
/// only typed words are ever drawn).
List<String>? typeLog;

/// How a run of lettering is drawn.
class TypeStyle {
  const TypeStyle(
    this.font, {
    this.dotW = 4,
    this.dotH,
    this.weight = 0,
    this.tracking = 0,
    this.smooth = true,
    this.slant = 0,
    this.soft = 0.26,
  });

  final PixelFont font;

  /// A dot's width and height in poster units.
  final double dotW;
  final double? dotH;

  /// How far each dot spreads, as a share of a dot (0.6: much bolder).
  final double weight;

  /// Extra dots between letters.
  final double tracking;

  /// Stamped (rounded inked edges) or crisp pixel blocks.
  final bool smooth;

  /// Shear (x moved by -slant per unit of height: italic).
  final double slant;

  /// How round a stamped letter's corners are (a share of a dot).
  final double soft;

  double get h => dotH ?? dotW;

  TypeStyle sized(double dotW, [double? dotH]) => TypeStyle(
    font,
    dotW: dotW,
    dotH: dotH,
    weight: weight,
    tracking: tracking,
    smooth: smooth,
    slant: slant,
    soft: soft,
  );
}

/// [s]'s glyphs: in [style.font], else Dialog (kana and Latin-1), else
/// the font's own stand-in.
List<(Glyph, PixelFont)> _glyphs(String s, PixelFont f) {
  final dialog = PosterFonts.dialog;
  return [
    for (final r in s.runes)
      if (f.has(r))
        (f.glyphFor(r), f)
      else if (f.has(_upper(r)))
        (f.glyphFor(_upper(r)), f)
      else if (dialog.has(r))
        (dialog.glyphFor(r), dialog)
      else
        (f.fallback, f),
  ];
}

int _upper(int r) => r >= 0x61 && r <= 0x7A
    ? r - 32
    : String.fromCharCode(r).toUpperCase().runes.first;

/// A laid-out line: each glyph's pen position in dots.
class TypeRun {
  TypeRun._(this.text, this.style, this.glyphs, this.pens, this.widthDots);
  final String text;
  final TypeStyle style;
  final List<(Glyph, PixelFont)> glyphs;
  final List<double> pens;
  final double widthDots;

  factory TypeRun(String text, TypeStyle style) {
    final g = _glyphs(text, style.font);
    final pens = <double>[];
    var x = 0.0;
    for (final (i, (glyph, font)) in g.indexed) {
      pens.add(x);
      // (A glyph from another font is scaled to this one's cell.)
      final k = style.font.cellHeight / font.cellHeight;
      x += glyph.advance * k + style.tracking;
      if (i + 1 < g.length) {
        x += style.font.kern(
          text.runes.elementAt(i),
          text.runes.elementAt(i + 1),
        );
      }
    }
    if (g.isNotEmpty) x -= style.tracking;
    return TypeRun._(text, style, g, pens, x);
  }

  double get width => widthDots * style.dotW;

  /// The rows with ink, top and bottom, in dots of the cell.
  (double, double) get inkRows {
    var top = double.infinity, bottom = -double.infinity;
    for (final (glyph, font) in glyphs) {
      if (glyph.isBlank) continue;
      final k = style.font.cellHeight / font.cellHeight;
      top = math.min(top, glyph.top * k);
      bottom = math.max(bottom, (glyph.top + glyph.height) * k);
    }
    if (top == double.infinity) return (0, style.font.cellHeight.toDouble());
    return (top, bottom);
  }

  /// The inked height in poster units.
  double get inkHeight {
    final (t, b) = inkRows;
    return (b - t) * style.h;
  }

  /// Draws it with the inked top at [y] and its left at [x].
  void paint(ui.Canvas c, double x, double y, ui.Color color) {
    typeLog?.add(text);
    final (t, _) = inkRows;
    final top = y - t * style.h;
    final dw = style.dotW, dh = style.h;
    final spread = style.weight;
    final bounds = ui.Rect.fromLTWH(
      x - dw * 4 - style.slant.abs() * inkHeight,
      y - dh * 4,
      width + dw * 8 + style.slant.abs() * inkHeight * 2,
      inkHeight + dh * 8,
    );
    final ink = ui.Paint()..color = color.withAlpha(255);
    if (style.smooth) {
      final r = math.min(dw, dh);
      // (Cut at half strength: the letters keep their weight.)
      final a = color.a;
      c.saveLayer(
        bounds,
        ui.Paint()
          ..colorFilter = ui.ColorFilter.matrix([
            0, 0, 0, 0, color.r * 255, //
            0, 0, 0, 0, color.g * 255,
            0, 0, 0, 0, color.b * 255,
            0, 0, 0, 14 * a, -7 * 255 * a,
          ]),
      );
      c.saveLayer(
        bounds,
        ui.Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: r * style.soft,
            sigmaY: r * style.soft,
          ),
      );
    } else if (color.a < 1) {
      c.saveLayer(bounds, ui.Paint()..color = color);
    }
    final path = ui.Path();
    for (final (i, (glyph, font)) in glyphs.indexed) {
      final k = style.font.cellHeight / font.cellHeight;
      final gx = x + (pens[i] + glyph.left * k) * dw;
      for (var row = 0; row < glyph.height; row++) {
        var run = -1;
        for (var col = 0; col <= glyph.width; col++) {
          final on = col < glyph.width && glyph.ink(col, row);
          if (on && run < 0) run = col;
          if (!on && run >= 0) {
            final y0 = top + (glyph.top + row) * k * dh;
            final sh = -style.slant * (y0 - y);
            path.addRect(
              ui.Rect.fromLTRB(
                gx + run * k * dw - spread * dw + sh,
                y0 - spread * dh,
                gx + col * k * dw + spread * dw + sh,
                y0 + k * dh + spread * dh,
              ),
            );
            run = -1;
          }
        }
      }
    }
    c.drawPath(path, ink);
    if (style.smooth) {
      c.restore();
      c.restore();
    } else if (color.a < 1) {
      c.restore();
    }
  }
}

/// [text] in [style], its dots sized so it is [width] wide ([aspect]: a
/// dot's height over its width), at most [maxDot] a dot.
TypeRun fitWidth(
  String text,
  TypeStyle style,
  double width, {
  double aspect = 1,
  double? maxDot,
  bool whole = false,
}) {
  final probe = TypeRun(text, style.sized(1, aspect));
  var d = probe.widthDots <= 0 ? 1.0 : width / probe.widthDots;
  if (maxDot != null) d = math.min(d, maxDot);
  // ([whole]: dots a whole number of units wide and tall, so blocks
  // land on whole pixels: crisp edges, nothing stretched unevenly.)
  if (whole) {
    d = math.max(1, d.floorToDouble());
    return TypeRun(text, style.sized(d, (d * aspect).roundToDouble()));
  }
  return TypeRun(text, style.sized(d, d * aspect));
}

/// Draws [text] centred on [cx] with its inked top at [y]; returns the
/// inked bottom.
double paintCentred(
  ui.Canvas c,
  String text,
  TypeStyle style,
  double cx,
  double y,
  ui.Color color,
) {
  if (text.isEmpty) return y;
  final r = TypeRun(text, style);
  r.paint(c, cx - r.width / 2, y, color);
  return y + r.inkHeight;
}

/// Draws [text] from [x] with its inked top at [y]; returns the inked
/// bottom.
double paintLeft(
  ui.Canvas c,
  String text,
  TypeStyle style,
  double x,
  double y,
  ui.Color color,
) {
  if (text.isEmpty) return y;
  final r = TypeRun(text, style);
  r.paint(c, x, y, color);
  return y + r.inkHeight;
}
