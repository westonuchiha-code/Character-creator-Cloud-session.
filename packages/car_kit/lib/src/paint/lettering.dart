/// Lettering painted on a car: a big side script, a trade's signwriting
/// (an arched name, an oval badge, a framed panel, a menu board), all in
/// font_kit's own pixel fonts and in the owner's words. Like the
/// stickers, they are painted into the car's page once.
library;

import 'dart:math' as math;

import 'package:font_kit/font_kit.dart';

import '../design.dart';
import 'stickers.dart';

T _named<T extends Enum>(List<T> values, String? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

final PixelFont _hand = buildHandwritingFont();
final PixelFont _black = buildBlackletterFont();
final PixelFont _comic = buildComicFont();
final PixelFont _arcade = buildArcadeFont();
final PixelFont _dialog = buildDialogFont();
final PixelFont _small = buildSmallFont();

/// A big script along each side (the design's text 'script'), in the
/// lettering's two colours.
enum ScriptStyle {
  none('None', 'No script'),
  hand('Handwriting', 'Brush handwriting, underlined with a stroke'),
  blackletter('Blackletter', 'Old broken letters, shadowed'),
  comic('Comic', 'Bold comic capitals, shadowed'),
  arcade('Arcade', 'Chunky arcade capitals, outlined');

  const ScriptStyle(this.label, this.note);
  final String label, note;

  static const slot = 'script';
  static ScriptStyle of(CarDesign d) => _named(values, d.parts[slot], none);
}

/// A trade's signwriting on each side (the design's texts 'signName' and
/// 'signLine'), in the lettering's two colours.
enum SignStyle {
  none('None', 'No signwriting'),
  arch('Arched name', 'The name on an arch, the trade under it, ruled'),
  oval('Oval badge', 'The name and the trade in an oval badge'),
  panel('Framed panel', 'A script name over the trade in a lined frame'),
  menu(
    'Menu board',
    'A board: the name as its heading, then the trade\'s words (put '
        'commas between them): four on a body with the room, the first '
        'two on a short door',
  );

  const SignStyle(this.label, this.note);
  final String label, note;

  static const slot = 'signwriting';
  static SignStyle of(CarDesign d) => _named(values, d.parts[slot], none);
}

/// A race number on the top of the car too (in the number's style).
enum NumberTop {
  none('Doors only', 'The number on the doors'),
  bonnet(
    'Bonnet',
    'On the bonnet too (a body with none: on the roof\'s front)',
  ),
  roof('Roof', 'On the roof too'),
  both('Bonnet and roof', 'On the bonnet and on the roof');

  const NumberTop(this.label, this.note);
  final String label, note;

  static const slot = 'numberTop';
  static NumberTop of(CarDesign d) => _named(values, d.parts[slot], none);

  bool get onBonnet => this == bonnet || this == both;
  bool get onRoof => this == roof || this == both;
}

/// [text] drawn in [font] as a sticker (cut to its ink).
Decal _typed(PixelFont font, String text, PixelTextStyle style) {
  final m = font.measure(text, style: style);
  final pad = style.padding;
  final buf = PixelBuffer(
    m.width + pad.left + pad.right + 2,
    m.height + pad.top + pad.bottom + 2,
  );
  font.draw(buf, text, pad.left + 1, pad.top + 1, style: style);
  var x0 = buf.width, x1 = -1, y0 = buf.height, y1 = -1;
  for (var j = 0; j < buf.height; j++) {
    for (var i = 0; i < buf.width; i++) {
      if (buf.at(i, j) == 0) continue;
      x0 = math.min(x0, i);
      x1 = math.max(x1, i);
      y0 = math.min(y0, j);
      y1 = math.max(y1, j);
    }
  }
  if (x1 < 0) return Decal(1, 1);
  final d = Decal(x1 - x0 + 1, y1 - y0 + 1);
  for (var j = 0; j < d.h; j++) {
    for (var i = 0; i < d.w; i++) {
      d.px[j * d.w + i] = buf.at(x0 + i, y0 + j);
    }
  }
  return d;
}

/// The biggest of [tries] (a font and a scale) in which [text] is no
/// wider than [maxW].
Decal _fit(
  String text,
  int maxW,
  List<(PixelFont, int)> tries,
  PixelTextStyle style,
) {
  late Decal d;
  for (final (font, scale) in tries) {
    d = _typed(font, text, style.copyWith(scale: scale));
    if (d.w <= maxW) return d;
  }
  // (Too long for one line even in the smallest: on two or three.)
  return d.w <= maxW ? d : _wrapped(text, style.copyWith(scale: 1), maxW);
}

/// [text] in the Small font in [style] (its shadow or outline too), on as many lines as keep it no
/// wider than [maxW] ([maxLines] at most), each line centred.
Decal _wrapped(
  String text,
  PixelTextStyle style,
  int maxW, {
  int maxLines = 3,
}) {
  final lines = <String>[];
  var line = '';
  for (final word in text.split(' ')) {
    if (word.isEmpty) continue;
    final next = line.isEmpty ? word : '$line $word';
    if (line.isNotEmpty && typedWidth(next) > maxW) {
      lines.add(line);
      line = word;
    } else {
      line = next;
    }
  }
  if (line.isNotEmpty) lines.add(line);
  final rows = [for (final l in lines.take(maxLines)) _typed(_small, l, style)];
  if (rows.isEmpty) return Decal(1, 1);
  final w = math.min(maxW, rows.map((r) => r.w).reduce(math.max));
  // (Plain letters 8 apart, those with a shadow or an outline further.)
  final step = math.max(8, rows.map((r) => r.h).reduce(math.max) + 1);
  final d = Decal(w, (rows.length - 1) * step + math.max(7, rows.last.h));
  for (final (i, r) in rows.indexed) {
    d.stamp(r, (w - r.w) ~/ 2, i * step);
  }
  return d;
}

/// The side script's picture: [text] in [style], in [ink] with its
/// shadow or outline in [ink2], no wider than [maxW] texels (null:
/// none).
Decal? scriptArt(
  ScriptStyle style,
  String text,
  int ink,
  int ink2, {
  int maxW = 96,
}) {
  if (style == ScriptStyle.none || text.trim().isEmpty) return null;
  switch (style) {
    case ScriptStyle.none:
      return null;
    case ScriptStyle.hand:
      final word = _fit(text, maxW, [
        (_hand, 2),
        (_hand, 1),
      ], PixelTextStyle(color: ink, shadow: ink2));
      // A brush stroke under it: thick where the brush lands, thinning
      // to its end.
      final d = Decal(word.w, word.h + 4)..stamp(word, 0, 0);
      for (var x = 2; x < d.w; x++) {
        final t = x / d.w;
        final thick = t < 0.25 ? 3 : (t < 0.7 ? 2 : 1);
        d.rect(
          x,
          d.h - 3 + (t > 0.5 ? 0 : 1) - (thick > 2 ? 1 : 0),
          1,
          thick,
          ink,
        );
      }
      return d;
    case ScriptStyle.blackletter:
      return _fit(text, maxW, [
        (_black, 2),
        (_black, 1),
      ], PixelTextStyle(color: ink, shadow: ink2));
    case ScriptStyle.comic:
      return _fit(text.toUpperCase(), maxW, [
        (_comic, 2),
        (_comic, 1),
        (_small, 1),
      ], PixelTextStyle(color: ink, shadow: ink2));
    case ScriptStyle.arcade:
      return _fit(text.toUpperCase(), maxW, [
        (_arcade, 2),
        (_arcade, 1),
        (_small, 1),
      ], PixelTextStyle(color: ink, outline: ink2));
  }
}

/// The signwriting's picture: [name] and [line] in [style], lettered in
/// [ink] on (or shadowed in) [ink2], no wider than [maxW] texels and,
/// by leaving the trade's last lines off, no taller than [maxH] (null:
/// none).
Decal? signArt(
  SignStyle style,
  String name,
  String line,
  int ink,
  int ink2, {
  int maxW = 56,
  int maxH = 40,
}) {
  if (style == SignStyle.none || name.trim().isEmpty) return null;
  final caps = name.toUpperCase(), tag = line.toUpperCase().trim();
  // The trade's words under a name [used] texels tall (with its
  // frame): as many lines as the height leaves, null for none.
  Decal? small(String t, int c, int w, int used) {
    final lines = ((maxH - used + 1) ~/ 8).clamp(0, 3);
    return t.isEmpty || lines == 0
        ? null
        : _wrapped(t, PixelTextStyle(color: c), w, maxLines: lines);
  }

  switch (style) {
    case SignStyle.none:
      return null;
    case SignStyle.arch:
      // The name set on an arch: each column lifted by where it is
      // across the word.
      final word = _fit(caps, maxW, [
        (_comic, 1),
        (_dialog, 1),
        (_small, 1),
      ], PixelTextStyle(color: ink, shadow: ink2));
      final rise = math.min(3, word.w ~/ 12);
      final t = small(tag, ink, maxW - 8, word.h + rise + 2);
      final w = math.min(maxW, math.max(word.w, (t?.w ?? 0) + 8));
      final d = Decal(w, word.h + rise + (t == null ? 0 : t.h + 3));
      final ox = (w - word.w) ~/ 2;
      for (var x = 0; x < word.w; x++) {
        final u = (x + 0.5) / word.w * 2 - 1;
        final lift = (rise * (1 - u * u)).round();
        for (var y = 0; y < word.h; y++) {
          final c = word.at(x, y);
          if (c != 0) d.set(ox + x, y + rise - lift, c);
        }
      }
      if (t != null) {
        final ty = word.h + rise + 2, tx = (w - t.w) ~/ 2;
        d.stamp(t, tx, ty);
        // A rule each side of the trade's words.
        final my = ty + 3;
        if (tx > 4 && t.h < 8) {
          d.rect(0, my, tx - 2, 1, ink);
          d.rect(tx + t.w + 2, my, w - tx - t.w - 2, 1, ink);
        }
      }
      return d;
    case SignStyle.oval:
      final word = _fit(caps, maxW - 14, [
        (_dialog, 1),
        (_small, 1),
      ], PixelTextStyle(color: ink));
      final t = small(tag, ink, maxW - 16, word.h + 12);
      final w = math.max(word.w, t?.w ?? 0) + 14;
      final h = word.h + (t == null ? 0 : t.h + 2) + 10;
      final d = Decal.shape(w, h, (x, y) {
        final u = (x - w / 2) / (w / 2), v = (y - h / 2) / (h / 2);
        final q = u * u + v * v;
        if (q > 1) return 0;
        // (A fine line just inside its edge.)
        final e = (1 - math.sqrt(q)) * math.min(w, h) / 2;
        return e > 1.5 && e < 2.6 ? ink : ink2;
      });
      d.stamp(word, (w - word.w) ~/ 2, 5);
      if (t != null) d.stamp(t, (w - t.w) ~/ 2, 5 + word.h + 2);
      return d;
    case SignStyle.panel:
      final word = _fit(name, maxW - 8, [
        (_hand, 1),
        (_small, 1),
      ], PixelTextStyle(color: ink));
      final t = small(tag, ink, maxW - 8, word.h + 11);
      final w = math.max(word.w, t?.w ?? 0) + 8;
      final h = word.h + (t == null ? 0 : t.h + 4) + 7;
      final d = Decal(w, h)..rect(0, 0, w, h, ink2);
      // The frame: a line a texel in, its corners cut.
      for (var x = 1; x < w - 1; x++) {
        d.set(x, 1, ink);
        d.set(x, h - 2, ink);
      }
      for (var y = 1; y < h - 1; y++) {
        d.set(1, y, ink);
        d.set(w - 2, y, ink);
      }
      for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
        d.set(x, y, 0);
      }
      d.stamp(word, (w - word.w) ~/ 2, 3);
      if (t != null) {
        d.rect(4, 3 + word.h + 1, w - 8, 1, ink);
        d.stamp(t, (w - t.w) ~/ 2, 3 + word.h + 3);
      }
      return d;
    case SignStyle.menu:
      // The heading reversed out of a bar; under it the trade's words,
      // two rows of them, in as many columns as the board has room for.
      final items = [
        for (final w in tag.split(','))
          if (w.trim().isNotEmpty)
            _typed(_small, w.trim(), PixelTextStyle(color: ink)),
      ];
      final head = _typed(_small, caps, PixelTextStyle(color: ink2));
      final colW = items.isEmpty
          ? 0
          : items.map((r) => r.w).reduce(math.max) + 5;
      final cols = colW == 0
          ? 0
          : ((maxW - 5) ~/ colW).clamp(1, (items.length + 1) ~/ 2);
      final shown = items.take(cols * 2).toList();
      final rows = shown.isEmpty ? 0 : (shown.length > cols ? 2 : 1);
      // (maxH: a menu board is short enough for every body's side.)
      final w = math.min(maxW, math.max(head.w + 6, cols * colW + 5));
      final h = head.h + 4 + rows * 8 + (rows > 0 ? 2 : 0);
      final d = Decal(w, h)..rect(0, 0, w, h, ink);
      d.rect(1, 1, w - 2, h - 2, ink2);
      d.rect(1, 1, w - 2, head.h + 2, ink);
      d.stamp(head, (w - head.w) ~/ 2, 2);
      for (final (i, r) in shown.indexed) {
        final x = 3 + (i % cols) * colW, y = head.h + 5 + (i ~/ cols) * 8;
        // (A bullet before each.)
        d.rect(x, y + 3, 2, 2, ink);
        d.stamp(r, x + 4, y);
      }
      return d;
  }
}
