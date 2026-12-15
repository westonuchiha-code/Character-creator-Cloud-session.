// Poster lettering in our own pixel fonts (font_kit): each glyph's dots
// drawn as blocks at any size, wide or tall, bolder (each dot spread) and
// either crisp (pixel blocks) or "stamped": the blocks blurred and cut at
// half their strength, so the letters keep their shapes with rounded,
// inked edges.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:font_kit/font_kit.dart';
import 'package:pixel_kit/pixel_kit.dart' as px;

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

/// Draws [run] as brush lettering: each glyph's strokes (its runs of dots
/// across, down and on both diagonals) painted with pixel_kit's brush
/// (wobble, taper, dry edges) at [sub] brush pixels a dot, [weight] dots
/// thick, and laid down as hard-edged pixels in [color]. Thin fonts
/// (Dialog's kana: strokes one dot wide) brush best. The inked top is at
/// [y], the left at [x].
void paintBrushed(
  ui.Canvas c,
  TypeRun run,
  double x,
  double y,
  ui.Color color, {
  int sub = 6,
  double weight = 1.8,
  int seed = 1,
}) {
  typeLog?.add(run.text);
  final style = run.style;
  final p = style.dotW / sub;
  final rowPx = style.h / p;
  final (top, _) = run.inkRows;
  final margin = (sub * weight * 2).ceil();
  final w = (run.width / p).ceil() + margin * 2;
  final h = (run.inkHeight / p).ceil() + margin * 2;
  if (w <= 0 || h <= 0 || w * h > 4000000) return;
  final canvas = px.Canvas(Uint32List(w * h), w, h);
  final brush = px.BrushStyle(
    width: sub * weight,
    wobble: 0.6,
    dry: 0.35,
    taper: 0.5,
    seed: seed,
  );
  var n = 0;
  for (final (i, (glyph, font)) in run.glyphs.indexed) {
    final k = style.font.cellHeight / font.cellHeight;
    (int, int) at(int col, int row) => (
      (margin + (run.pens[i] + (glyph.left + col + 0.5) * k) * sub).round(),
      (margin + ((glyph.top + row + 0.5) * k - top) * rowPx).round(),
    );
    for (final stroke in glyphStrokes(glyph)) {
      final pts = [for (final (col, row) in stroke) at(col, row)];
      if (pts.length == 1) {
        final (bx, by) = pts.first;
        pts
          ..clear()
          ..addAll([(bx - sub ~/ 2, by), (bx + sub ~/ 2, by)]);
      }
      px.brushStroke(
        canvas,
        pts,
        0xFFFFFFFF,
        px.BrushStyle(
          width: brush.width,
          wobble: brush.wobble,
          dry: brush.dry,
          taper: brush.taper,
          seed: seed * 31 + n++,
        ),
      );
    }
  }
  // Hard-edged pixels, each row's runs as one rect.
  final path = ui.Path();
  final ox = x - margin * p, oy = y - margin * p;
  for (var row = 0; row < h; row++) {
    var start = -1;
    for (var col = 0; col <= w; col++) {
      final inked = col < w && canvas.pixels[row * w + col] != 0;
      if (inked && start < 0) start = col;
      if (!inked && start >= 0) {
        path.addRect(
          ui.Rect.fromLTRB(
            ox + start * p,
            oy + row * p,
            ox + col * p,
            oy + (row + 1) * p,
          ),
        );
        start = -1;
      }
    }
  }
  c.drawPath(path, ui.Paint()..color = color);
}

/// [g]'s strokes, for a font whose strokes are one dot wide: chains of
/// touching dots (diagonal steps too) followed from an end or a junction
/// to the next, carrying straight on through a junction where one way
/// goes on nearly straight. Lone dots are strokes of one point.
List<List<(int, int)>> glyphStrokes(Glyph g) {
  bool on(int x, int y) =>
      x >= 0 && y >= 0 && x < g.width && y < g.height && g.ink(x, y);
  List<(int, int)> near(int x, int y) => [
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)])
      if (on(x + dx, y + dy)) (x + dx, y + dy),
    // (A diagonal step only where no square step joins the two already.)
    for (final (dx, dy) in const [(1, 1), (-1, 1), (1, -1), (-1, -1)])
      if (on(x + dx, y + dy) && !on(x + dx, y) && !on(x, y + dy))
        (x + dx, y + dy),
  ];
  int key((int, int) a, (int, int) b) {
    final ka = a.$2 * 64 + a.$1, kb = b.$2 * 64 + b.$1;
    return ka < kb ? ka * 4096 + kb : kb * 4096 + ka;
  }

  final used = <int>{};
  final strokes = <List<(int, int)>>[];
  List<(int, int)> walk((int, int) from, (int, int) to) {
    final path = [from, to];
    used.add(key(from, to));
    var prev = from, cur = to;
    while (true) {
      final next = [
        for (final n in near(cur.$1, cur.$2))
          if (!used.contains(key(cur, n))) n,
      ];
      if (next.isEmpty) break;
      (int, int)? pick;
      if (next.length == 1 && near(cur.$1, cur.$2).length <= 2) {
        pick = next.first;
      } else {
        // (Through a junction: the way that goes on straightest.)
        final dx = (cur.$1 - prev.$1).toDouble(),
            dy = (cur.$2 - prev.$2).toDouble();
        var best = 0.7;
        for (final n in next) {
          final ex = (n.$1 - cur.$1).toDouble(),
              ey = (n.$2 - cur.$2).toDouble();
          final d =
              (dx * ex + dy * ey) /
              (math.sqrt(dx * dx + dy * dy) * math.sqrt(ex * ex + ey * ey));
          if (d > best) {
            best = d;
            pick = n;
          }
        }
      }
      if (pick == null) break;
      used.add(key(cur, pick));
      path.add(pick);
      prev = cur;
      cur = pick;
    }
    return path;
  }

  final dots = [
    for (var y = 0; y < g.height; y++)
      for (var x = 0; x < g.width; x++)
        if (on(x, y)) (x, y),
  ];
  // Ends first, then junctions, then whatever is left (loops).
  for (final pass in [1, 3, 2]) {
    for (final d in dots) {
      final nb = near(d.$1, d.$2);
      if (pass == 1 ? nb.length != 1 : (pass == 3 ? nb.length < 3 : false)) {
        continue;
      }
      for (final n in nb) {
        if (!used.contains(key(d, n))) strokes.add(walk(d, n));
      }
    }
  }
  for (final d in dots) {
    if (near(d.$1, d.$2).isEmpty) strokes.add([d]);
  }
  return strokes;
}
