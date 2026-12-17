// The advertisement layouts: posters that sell a product (a vape wand
// from the Weapon Creator), read from the late-90s and early-2000s ads in
// the owner's photos (soda cans, cigarette packs, gadget boxes): the
// product big and lit, the brand lettered loud or spaced wide, the
// flavours, a badge, small print. Every word is one the user typed: the
// title is the brand, the tagline the slogan, lines the flavours and
// small print, the year a badge.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:font_kit/font_kit.dart' show PixelFont;

import 'poster_design.dart';
import 'poster_layouts.dart';
import 'poster_paint.dart';
import 'poster_shoot.dart';
import 'poster_spell.dart';
import 'poster_type.dart';

const _white = ui.Color(0xFFFFFFFF);
const _black = ui.Color(0xFF000000);

/// The title's font: the design's lettering, else [own].
PixelFont _font(PosterArt a, String own) =>
    PosterFonts.of(a.design.lettering.isEmpty ? own : a.design.lettering);

/// Flavour words and the colour each is shown in (a flavour's dot or
/// chip): the first word of a flavour line found here sets it. Later
/// words in the line win over earlier ones ("Black Cherry": cherry).
const flavourColors = <String, int>{
  'apple': 0xFF7ED43A,
  'lime': 0xFF9BE82A,
  'grape': 0xFF7A3CC8,
  'rocket': 0xFFE8403A,
  'pop': 0xFFE8403A,
  'cherry': 0xFFB0122E,
  'strawberry': 0xFFF0384E,
  'raspberry': 0xFFD62A6A,
  'razz': 0xFF2A7CF0,
  'blueberry': 0xFF3A56D8,
  'berry': 0xFF8A2AB8,
  'mint': 0xFF4EE0B8,
  'menthol': 0xFF8EEAF0,
  'ice': 0xFFA8E8FF,
  'glacier': 0xFFA8E8FF,
  'arctic': 0xFFA8E8FF,
  'melon': 0xFF8EE07A,
  'watermelon': 0xFFF0506A,
  'kiwi': 0xFF6EBE2A,
  'mango': 0xFFFFA824,
  'peach': 0xFFFFA67A,
  'orange': 0xFFFF8A1E,
  'tangerine': 0xFFFF8A1E,
  'lemon': 0xFFFFE23A,
  'banana': 0xFFFFE066,
  'pineapple': 0xFFFFD23A,
  'coconut': 0xFFF4EEE0,
  'vanilla': 0xFFF6E6B4,
  'cream': 0xFFF6ECD4,
  'milk': 0xFFF4F0EA,
  'taro': 0xFFB49AE0,
  'matcha': 0xFF8AB84A,
  'sugar': 0xFF9A5A2A,
  'caramel': 0xFFC8822A,
  'coffee': 0xFF6A3E22,
  'cola': 0xFF5A2A16,
  'chocolate': 0xFF5A3018,
  'tobacco': 0xFF8A5A2A,
  'gold': 0xFFE0B040,
  'bubblegum': 0xFFFF8CC6,
  'cotton': 0xFFFFB8E0,
  'candy': 0xFFFF6AB4,
  'punch': 0xFFE8203A,
  'lychee': 0xFFF6D6DA,
  'guava': 0xFFFF7A8A,
  'passion': 0xFFC83A8A,
  // Spells (the magic-wand ads).
  'fire': 0xFFFF5A1E,
  'flame': 0xFFFF5A1E,
  'ember': 0xFFFF7A2A,
  'frost': 0xFF6ED0FF,
  'snow': 0xFFE8FAFF,
  'storm': 0xFFFFE04A,
  'thunder': 0xFFFFE04A,
  'bolt': 0xFFFFE04A,
  'lightning': 0xFFFFE04A,
  'tide': 0xFF2A7CF0,
  'water': 0xFF2A7CF0,
  'stone': 0xFFC89058,
  'earth': 0xFFC89058,
  'gale': 0xFF7CF0C0,
  'wind': 0xFF7CF0C0,
  'holy': 0xFFFFE89A,
  'halo': 0xFFFFE89A,
  'dark': 0xFF9A5AF0,
  'hex': 0xFF9A5AF0,
  'shadow': 0xFF6A3AB0,
  'venom': 0xFF9CE030,
  'poison': 0xFF9CE030,
  'heal': 0xFF6CF09A,
};

/// The colour of the flavour [line] names (null: no flavour word in it).
ui.Color? flavourColor(String line) {
  int? hit;
  for (final w in line.toLowerCase().split(RegExp('[^a-z]+'))) {
    hit = flavourColors[w] ?? hit;
  }
  return hit == null ? null : ui.Color(hit);
}

/// [a]'s title as lettered: capitals, but script faces (blackletter,
/// handwriting) keep the case it was typed in.
String _titleCase(PosterArt a) =>
    const {'blackletter', 'handwriting'}.contains(a.design.lettering)
    ? a.title
    : a.title.toUpperCase();

/// Kana character [ch] as written down a vertical line: the long vowel
/// mark stands upright.
String _upright(int ch) => ch == 0x30FC ? '|' : String.fromCharCode(ch);

/// Small lines in the Small font, [dot] a dot.
TypeStyle _small(double dot, {double weight = 0.05}) =>
    TypeStyle(PosterFonts.small, dotW: dot, weight: weight, smooth: dot > 1.6);

/// [run] filled with a gradient down it through [colors] (chrome or
/// candy letters), its inked top at [y], its left at [x].
void _gradientRun(
  ui.Canvas c,
  TypeRun run,
  double x,
  double y,
  List<ui.Color> colors, {
  List<double>? stops,
}) {
  final r = ui.Rect.fromLTWH(
    x - run.style.dotW * 4 - run.inkHeight * run.style.slant.abs(),
    y - run.style.h * 4,
    run.width + run.style.dotW * 8 + run.inkHeight * run.style.slant.abs() * 2,
    run.inkHeight + run.style.h * 8,
  );
  c.saveLayer(r, ui.Paint());
  run.paint(c, x, y, _white);
  c.drawRect(
    r,
    ui.Paint()
      ..blendMode = ui.BlendMode.srcIn
      ..shader = ui.Gradient.linear(
        ui.Offset(0, y),
        ui.Offset(0, y + run.inkHeight),
        colors,
        stops,
      ),
  );
  c.restore();
}

/// The words of [text] in lines of at most [max] lines, balanced so no
/// line is far longer than the others.
List<String> _balance(String text, int max) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length <= 1 || max <= 1) return [text];
  if (words.length == 2 || max == 2) {
    // The split with the most even halves.
    var best = 1, diff = 1 << 30;
    for (var i = 1; i < words.length; i++) {
      final l = words.take(i).join(' ').length;
      final r = words.skip(i).join(' ').length;
      if ((l - r).abs() < diff) {
        diff = (l - r).abs();
        best = i;
      }
    }
    return [words.take(best).join(' '), words.skip(best).join(' ')];
  }
  return [words.first, ..._balance(words.skip(1).join(' '), max - 1)];
}

/// A wisp of vapour curling up from [o]: soft overlapping puffs along a
/// slow S, widening as it rises, [size] the length of it.
void vapourWisp(
  ui.Canvas c,
  ui.Offset o,
  double size,
  int seed, {
  double side = 1,
  ui.Color shade = const ui.Color(0xFFC8C2CC),
  ui.Color light = const ui.Color(0xFFFFFFFF),
  double alpha = 1,
}) {
  final rnd = math.Random(seed * 31 + 3);
  for (final lit in [false, true]) {
    final r0 = math.Random(seed * 31 + 3);
    for (var i = 0; i < 34; i++) {
      final f = i / 33;
      final p = o.translate(
        side * (math.sin(f * 5.2) * 0.16 + f * 0.22) * size +
            (r0.nextDouble() - 0.5) * 6,
        -f * size,
      );
      final r = (2 + f * f * 0.16 * size) * (0.75 + r0.nextDouble() * 0.5);
      final a = (0.55 - f * 0.45) * (0.7 + rnd.nextDouble() * 0.3) * alpha;
      c.drawCircle(
        lit ? p.translate(-side * r * 0.2, -r * 0.25) : p,
        lit ? r * 0.65 : r,
        ui.Paint()
          ..color = (lit ? light : shade).withValues(
            alpha: lit ? a * 0.8 : a * 0.7,
          )
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, r * 0.4),
      );
    }
  }
}

/// A big billowing cloud blown from [m] toward [side]: the vape's own
/// signature, [size] across, rising [rise] of that as it goes.
void vapourCloud(
  ui.Canvas c,
  ui.Offset m,
  double size,
  int seed, {
  double side = 1,
  double rise = 0.32,
  ui.Color shade = const ui.Color(0xFFB8B0C0),
  ui.Color light = const ui.Color(0xFFFFFFFF),
}) {
  final rnd = math.Random(seed * 7 + 11);
  for (final lit in [false, true]) {
    final r0 = math.Random(seed * 7 + 11);
    for (var i = 0; i < 40; i++) {
      final f = i / 39;
      final p = m.translate(
        side * (6 + f * 0.75 * size) + (r0.nextDouble() - 0.5) * 24 * f,
        (-f * rise * size + math.sin(f * 5) * 0.05 * size) +
            (r0.nextDouble() - 0.5) * 30 * f,
      );
      final r = (4 + f * 0.2 * size) * (0.7 + r0.nextDouble() * 0.6);
      final a = (0.75 - f * 0.5) * (0.7 + rnd.nextDouble() * 0.3);
      c.drawCircle(
        lit ? p.translate(-side * r * 0.15, -r * 0.3) : p,
        lit ? r * 0.7 : r,
        ui.Paint()
          ..color = (lit ? light : shade).withValues(
            alpha: lit ? a * 0.75 : a * 0.7,
          )
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, r * 0.35),
      );
    }
  }
}

/// A starburst badge at [o]: [points] spikes from [r] * 0.78 to [r].
ui.Path _burstPath(ui.Offset o, double r, {int points = 18, double turn = 0}) {
  final p = ui.Path();
  for (var i = 0; i < points * 2; i++) {
    final a = turn + i * math.pi / points;
    final k = i.isEven ? r : r * 0.8;
    final q = ui.Offset(o.dx + math.cos(a) * k, o.dy + math.sin(a) * k);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  return p..close();
}

/// [text] stacked in lines centred on [o], fitted [w] wide, turned [turn].
void _badgeText(
  ui.Canvas c,
  String text,
  ui.Offset o,
  double w,
  ui.Color color,
  double turn,
) {
  final lines = _balance(text.toUpperCase(), 3);
  final runs = [
    for (final l in lines)
      fitWidth(
        l,
        TypeStyle(PosterFonts.comic, weight: 0.08),
        w,
        aspect: 1.1,
        maxDot: 4.2,
      ),
  ];
  final dot = runs.map((r) => r.style.dotW).reduce(math.min);
  final even = [
    for (final l in lines)
      TypeRun(
        l,
        TypeStyle(PosterFonts.comic, weight: 0.08, dotW: dot, dotH: dot * 1.1),
      ),
  ];
  final gap = dot * 2;
  final total =
      even.fold(0.0, (s, r) => s + r.inkHeight) + gap * (even.length - 1);
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(turn);
  var y = -total / 2;
  for (final r in even) {
    r.paint(c, -r.width / 2, y, color);
    y += r.inkHeight + gap;
  }
  c.restore();
}

/// The brand in fat slanted letters from [top] down (at most two lines,
/// fitted [width] wide), filled with a gradient through [fill] inside a
/// white and a dark outline, a hard drop shade under it, the whole tilted
/// a little. Returns where the next thing goes (y).
double _loudTitle(
  ui.Canvas c,
  PosterArt a,
  double top,
  List<ui.Color> fill, {
  List<double>? stops,
  String own = 'arcade',
  double width = 500,
  double maxDot = 26,
  double cx = 300,
  double turn = -0.07,
  double? maxHeight,
}) {
  final t = a.theme;
  if (a.title.isEmpty) return top;
  final dark = mix(t.deep, t.accent, 0.15);
  var y = top;
  final font = _font(a, own);
  final style = TypeStyle(font, weight: 0.3, slant: 0.2, tracking: 0.6);
  final lines = _balance(_titleCase(a), 2);
  final one = fitWidth(
    lines.join(' '),
    style,
    width,
    aspect: 1.25,
    maxDot: maxDot,
  );
  final rows = one.style.dotW >= maxDot * 0.46 || lines.length == 1
      ? [one]
      : [
          for (final l in lines)
            fitWidth(l, style, width, aspect: 1.25, maxDot: maxDot),
        ];
  var dot = rows.map((r) => r.style.dotW).reduce(math.min);
  if (maxHeight != null) {
    // (No taller than [maxHeight], its gaps counted.)
    double tall(double d) => rows.fold(
      0.0,
      (s, r) =>
          s + TypeRun(r.text, style.sized(d, d * 1.25)).inkHeight + d * 2.2,
    );
    final h = tall(dot);
    if (h > maxHeight) dot *= maxHeight / h;
  }
  c.save();
  c.translate(cx, 0);
  c.rotate(turn);
  c.translate(-cx, 0);
  for (final r0 in rows) {
    final r = TypeRun(r0.text, style.sized(dot, dot * 1.25));
    final x = cx - r.width / 2;
    final w = math.max(3.0, dot * 0.55);
    // Hard drop shade, a dark outline, a white one, the fill.
    for (var k = 0; k < 12; k++) {
      final q = k / 12 * math.pi * 2;
      r.paint(
        c,
        x + 9 + math.cos(q) * w * 2,
        y + 11 + math.sin(q) * w * 2,
        t.deep,
      );
    }
    for (var k = 0; k < 12; k++) {
      final q = k / 12 * math.pi * 2;
      r.paint(c, x + math.cos(q) * w * 2, y + math.sin(q) * w * 2, dark);
    }
    for (var k = 0; k < 12; k++) {
      final q = k / 12 * math.pi * 2;
      r.paint(c, x + math.cos(q) * w, y + math.sin(q) * w, _white);
    }
    _gradientRun(
      c,
      r,
      x,
      y,
      fill,
      stops:
          stops ??
          [for (var i = 0; i < fill.length; i++) i / (fill.length - 1)],
    );
    y += r.inkHeight + dot * 2.2;
  }
  c.restore();
  return y;
}

/// [text] on a tilted ribbon centred at ([cx], [cy]), its folded ends
/// notched, in the theme's dark with a bright edge.
void _ribbon(
  ui.Canvas c,
  PosterArt a,
  String text,
  double cy, {
  double cx = 300,
  double width = 400,
  double turn = -0.07,
}) {
  final t = a.theme;
  final tag = text.trim();
  if (tag.isEmpty) return;
  final run = fitWidth(
    tag.toUpperCase(),
    TypeStyle(PosterFonts.comic, weight: 0.06),
    width,
    aspect: 1.1,
    maxDot: 4.4,
  );
  c.save();
  c.translate(cx, cy);
  c.rotate(turn);
  final band = ui.Rect.fromCenter(
    center: ui.Offset.zero,
    width: run.width + 56,
    height: run.inkHeight + 22,
  );
  // (The ribbon's folded ends, a notch cut in each.)
  final e = band.width / 2;
  for (final s in [-1.0, 1.0]) {
    final p = ui.Path()
      ..moveTo(s * (e - 12), band.top + 10)
      ..lineTo(s * (e + 28), band.top + 10)
      ..lineTo(s * (e + 14), band.center.dy + 5)
      ..lineTo(s * (e + 28), band.bottom + 10)
      ..lineTo(s * (e - 12), band.bottom + 10)
      ..close();
    c.drawPath(p, ui.Paint()..color = mix(t.deep, t.accent, 0.35));
  }
  c.drawRect(
    band.shift(const ui.Offset(4, 5)),
    ui.Paint()..color = t.deep.withValues(alpha: 0.4),
  );
  c.drawRect(band, ui.Paint()..color = t.deep);
  c.drawRect(
    band.deflate(3),
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = t.pop.withValues(alpha: 0.7),
  );
  run.paint(c, -run.width / 2, -run.inkHeight / 2, _white);
  c.restore();
}

// ---------------------------------------------------------------- splash

/// The splash ad: a loud late-90s can-and-candy ad. Thick rays turn out
/// from behind the product; a crown of juice splashes up round it with
/// droplets flying; two lightning bolts. The product stands big on a
/// tilt with a white sticker edge and a hard shadow. Over the top the
/// brand in fat slanted letters, filled with a candy gradient inside a
/// white and a dark outline, a hard drop shade under it, its kana running
/// down the side; the slogan on a tilted ribbon; a starburst badge (the
/// year / issue: "NEW!", a price); the flavours on pills in a dark band
/// along the foot, small print under them.
class AdSplash extends PosterPainter {
  const AdSplash();

  @override
  LayoutPlan get plan =>
      const LayoutPlan(products: [ShotView(0.45, -0.16, fov: 22)]);

  @override
  ui.Rect get photo => posterRect;

  static const _mid = ui.Offset(300, 500);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      c.drawRect(
        posterRect,
        ui.Paint()
          ..shader = ui.Gradient.radial(
            _mid,
            620,
            [
              mix(t.pop, _white, 0.35),
              t.pop,
              t.accent,
              mix(t.accent, t.deep, 0.55),
            ],
            [0, 0.18, 0.55, 1],
          ),
      );
      // Thick rays turning out from behind the product.
      const n = 22;
      for (var i = 0; i < n; i += 2) {
        final a0 = -0.2 + i * 2 * math.pi / n;
        final a1 = a0 + 2 * math.pi / n;
        final p = ui.Path()
          ..moveTo(_mid.dx, _mid.dy)
          ..lineTo(_mid.dx + math.cos(a0) * 900, _mid.dy + math.sin(a0) * 900)
          ..lineTo(_mid.dx + math.cos(a1) * 900, _mid.dy + math.sin(a1) * 900)
          ..close();
        c.drawPath(
          p,
          ui.Paint()
            ..shader = ui.Gradient.radial(_mid, 640, [
              _white.withValues(alpha: 0.5),
              _white.withValues(alpha: 0.12),
            ]),
        );
      }
      _halftone(c, const ui.Offset(0, 900), t.deep, 380, a.seed);
      _halftone(c, const ui.Offset(600, 120), _white, 300, a.seed + 1);
    }
    final spell = a.spell;
    if (spell == null) {
      _splash(c, a);
      _bolt(c, const ui.Offset(70, 330), 1, t);
      _bolt(c, const ui.Offset(536, 410), -1, t);
    } else {
      // (With a spell: its impact bursts behind the product in place of
      // the juice, sparkles flying off.)
      drawSpellCut(
        c,
        spell.impact,
        _mid.translate(0, 120),
        360,
        glow: spell.spell.glow,
        glowAlpha: 0.8,
      );
      final rnd = math.Random(a.seed * 5 + 3);
      for (var i = 0; i < 16; i++) {
        final q = rnd.nextDouble() * math.pi * 2;
        final d = 220 + rnd.nextDouble() * 120;
        _sparkle(
          c,
          _mid + ui.Offset(math.cos(q) * d, math.sin(q) * d * 0.9),
          6 + rnd.nextDouble() * 10,
          (i.isEven ? spell.spell.core : _white).withValues(alpha: 0.9),
        );
      }
    }
    if (a.products.isEmpty) return;
    final cut = a.products.first;
    // The product: big, on a tilt, a hard shade behind it and a white
    // sticker edge round it.
    final wide = cut.aspect > 1.1;
    final box = wide
        ? ui.Rect.fromCenter(center: _mid, width: 440, height: 340)
        : ui.Rect.fromCenter(center: _mid, width: 300, height: 500);
    final r = fitIn(cut, box);
    const turn = -0.3;
    c.save();
    c.translate(_mid.dx, _mid.dy);
    c.rotate(wide ? turn * 0.5 : turn);
    c.translate(-_mid.dx, -_mid.dy);
    drawCut(
      c,
      cut,
      r.shift(const ui.Offset(14, 16)),
      paint: flat(a.theme.deep.withValues(alpha: 0.55)),
    );
    drawEdged(c, cut, r, width: 6);
    // A glint down its side.
    c.restore();
    final tip = cut.marks['tip'];
    if (tip != null) {
      final local = ui.Offset(
        r.left + tip.first.dx * r.width,
        r.top + tip.first.dy * r.height,
      );
      // (The tip turned with the product.)
      final d = local - _mid;
      final k = wide ? turn * 0.5 : turn;
      final p =
          _mid +
          ui.Offset(
            d.dx * math.cos(k) - d.dy * math.sin(k),
            d.dx * math.sin(k) + d.dy * math.cos(k),
          );
      if (spell == null) {
        vapourWisp(c, p.translate(0, -6), 150, a.seed, side: 1);
      } else {
        // (The spell's cast streaming up from the mouthpiece.)
        drawSpellCut(c, spell.cast, p, 70, turn: -1.25, glow: spell.spell.glow);
      }
    }
  }

  /// Dots shrinking away from [o] (a printed halftone corner).
  void _halftone(
    ui.Canvas c,
    ui.Offset o,
    ui.Color color,
    double reach,
    int seed,
  ) {
    const step = 16.0;
    final paint = ui.Paint()..color = color.withValues(alpha: 0.3);
    for (var y = -reach; y <= reach; y += step) {
      for (var x = -reach; x <= reach; x += step) {
        final p = o.translate(x, y);
        final d = (p - o).distance / reach;
        if (d >= 1) continue;
        c.drawCircle(p, (1 - d) * step * 0.45, paint);
      }
    }
  }

  /// A crown of juice splashing up round the product's foot and behind
  /// it, droplets flying off its tips, in the theme's bright colour with
  /// a white rim and a light down each lobe.
  void _splash(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final rnd = math.Random(a.seed * 5 + 1);
    final juice = t.pop;
    final rim = mix(t.accent, t.deep, 0.35);
    final o = _mid.translate(0, 120);
    final path = ui.Path();
    const n = 13;
    final pts = <ui.Offset>[];
    for (var i = 0; i <= n * 4; i++) {
      final f = i / (n * 4);
      final ang = math.pi * (1.05 + f * 0.9);
      // Lobes: tall tongues of juice with dips between.
      final lobe = math.pow(math.sin(f * n * math.pi).abs(), 3).toDouble();
      final rr = 150 + lobe * (90 + rnd.nextDouble() * 120);
      pts.add(o + ui.Offset(math.cos(ang) * rr * 1.25, math.sin(ang) * rr));
    }
    path.moveTo(o.dx - 210, o.dy + 40);
    for (final p in pts) {
      path.lineTo(p.dx, p.dy);
    }
    path
      ..lineTo(o.dx + 210, o.dy + 40)
      ..quadraticBezierTo(o.dx, o.dy + 110, o.dx - 210, o.dy + 40)
      ..close();
    c.drawPath(
      path.shift(const ui.Offset(8, 10)),
      ui.Paint()..color = t.deep.withValues(alpha: 0.35),
    );
    c.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeJoin = ui.StrokeJoin.round
        ..color = rim,
    );
    c.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = ui.StrokeJoin.round
        ..color = _white,
    );
    c.drawPath(
      path,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          o.translate(0, -260),
          o.translate(0, 80),
          [mix(juice, _white, 0.45), juice, mix(juice, t.accent, 0.5)],
          [0, 0.45, 1],
        ),
    );
    // Lights down the lobes.
    for (var i = 0; i < n; i++) {
      final f = (i + 0.5) / n;
      final ang = math.pi * (1.05 + f * 0.9);
      final p = o + ui.Offset(math.cos(ang) * 175, math.sin(ang) * 140);
      c.drawOval(
        ui.Rect.fromCenter(center: p, width: 10, height: 30),
        ui.Paint()..color = _white.withValues(alpha: 0.55),
      );
    }
    // Droplets flying off.
    for (var i = 0; i < 18; i++) {
      final ang = math.pi * (1.0 + rnd.nextDouble());
      final d = 250 + rnd.nextDouble() * 150;
      final p = o + ui.Offset(math.cos(ang) * d * 1.2, math.sin(ang) * d);
      final r = 4 + rnd.nextDouble() * 11;
      c.drawCircle(
        p.translate(3, 4),
        r,
        ui.Paint()..color = t.deep.withValues(alpha: 0.35),
      );
      c.drawCircle(p, r + 2.5, ui.Paint()..color = rim);
      c.drawCircle(p, r, ui.Paint()..color = juice);
      c.drawCircle(
        p.translate(-r * 0.35, -r * 0.35),
        r * 0.3,
        ui.Paint()..color = _white.withValues(alpha: 0.85),
      );
    }
  }

  /// A lightning bolt at [o], pointing down, mirrored by [side].
  void _bolt(ui.Canvas c, ui.Offset o, double side, PosterTheme t) {
    const pts = [
      (0.0, -70.0),
      (34.0, -70.0),
      (14.0, -16.0),
      (40.0, -16.0),
      (-14.0, 74.0),
      (0.0, 6.0),
      (-24.0, 6.0),
    ];
    final p = ui.Path();
    for (final (i, (x, y)) in pts.indexed) {
      final q = o.translate(x * side, y);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    p.close();
    c.drawPath(
      p.shift(const ui.Offset(5, 6)),
      ui.Paint()..color = t.deep.withValues(alpha: 0.5),
    );
    c.drawPath(
      p,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = ui.StrokeJoin.round
        ..color = t.deep,
    );
    c.drawPath(p, ui.Paint()..color = mix(t.pop, _white, 0.3));
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    // The brand.
    var y = _loudTitle(
      c,
      a,
      34,
      [mix(t.pop, _white, 0.55), t.pop, mix(t.accent, t.pop, 0.3), t.accent],
      stops: const [0, 0.38, 0.62, 1],
    );
    // Its kana down the right edge.
    final kana = a.kana;
    if (kana.isNotEmpty && a.title.isNotEmpty) {
      var ky = y + 96;
      for (final ch in kana.runes.take(10)) {
        final r = TypeRun(
          _upright(ch),
          TypeStyle(PosterFonts.dialog, dotW: 2.6, weight: 0.25),
        );
        outlined(c, r, 566 - r.width / 2, ky, _white, t.deep, 2.4);
        ky += r.inkHeight + 7;
      }
    }
    // The slogan on a tilted ribbon.
    _ribbon(c, a, a.design.tagline, y + 26);
    // The badge.
    final badge = a.design.year.trim();
    if (badge.isNotEmpty) {
      const o = ui.Offset(486, 640);
      final p = _burstPath(o, 66, turn: a.seed * 0.1);
      c.drawPath(
        p.shift(const ui.Offset(5, 6)),
        ui.Paint()..color = t.deep.withValues(alpha: 0.45),
      );
      c.drawPath(
        p,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeJoin = ui.StrokeJoin.round
          ..color = t.deep,
      );
      c.drawPath(p, ui.Paint()..color = mix(t.accent, t.paint, 0.4));
      c.drawCircle(
        o,
        46,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _white.withValues(alpha: 0.7),
      );
      _badgeText(c, badge, o, 74, _white, 0.18);
    }
    // The flavours on pills in a dark band along the foot.
    final flavours = a.lines.take(4).toList();
    final small = a.lines.skip(4).toList();
    if (flavours.isNotEmpty || small.isNotEmpty) {
      final rows = (flavours.length / 2).ceil();
      final double top;
      top = 900.0 - 26 - rows * 50 - (small.isEmpty ? 0 : 14 * small.length);
      final band = ui.Path()..moveTo(0, top);
      for (var x = 0.0; x <= 600; x += 20) {
        band.lineTo(x, top - 8 + math.sin(x / 38 + a.seed) * 7);
      }
      band
        ..lineTo(600, 900)
        ..lineTo(0, 900)
        ..close();
      c.drawPath(band, ui.Paint()..color = t.deep);
      c.drawPath(
        band,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = t.pop,
      );
      final dots = [t.pop, t.accent, mix(t.pop, t.paint, 0.5), t.paint];
      for (final (i, f) in flavours.indexed) {
        final col = flavours.length == 1 ? 0.5 : (i % 2 == 0 ? 0.25 : 0.75);
        final last = flavours.length.isOdd && i == flavours.length - 1;
        final cx = last ? 300.0 : 600 * col;
        final cy = top + 16 + (i ~/ 2) * 50 + 20;
        final run = fitWidth(
          f.toUpperCase(),
          TypeStyle(PosterFonts.comic, weight: 0.14),
          200,
          aspect: 1,
          maxDot: 1.9,
        );
        final pill = ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(center: ui.Offset(cx, cy), width: 268, height: 38),
          const ui.Radius.circular(19),
        );
        c.drawRRect(pill, ui.Paint()..color = _white);
        c.drawCircle(
          ui.Offset(pill.left + 21, cy),
          11,
          ui.Paint()..color = flavourColor(f) ?? dots[i % dots.length],
        );
        c.drawCircle(
          ui.Offset(pill.left + 21, cy),
          11,
          ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = t.deep,
        );
        run.paint(
          c,
          pill.left + 40 + (206 - run.width) / 2,
          cy - run.inkHeight / 2,
          t.deep,
        );
      }
      var sy = 900 - 18 - 14.0 * small.length;
      for (final l in small) {
        final r = fitWidth(l, _small(1.3), 560, maxDot: 1.3);
        r.paint(c, 300 - r.width / 2, sy, _white.withValues(alpha: 0.75));
        sy += 14;
      }
    }
    grain(c, posterRect, a.seed, amount: 0.6);
  }
}

// ---------------------------------------------------------------- studio

/// The studio ad: a glossy magazine page. A smooth ground with a
/// spotlight; behind, if someone is cast, a figure waist-up blowing a
/// big cloud with the product at the lips; in front a shiny counter the
/// products stand on, each with its reflection, a thin wisp rising from
/// the first. The brand across the top spaced wide between thin rules,
/// the slogan under it; each product's flavour on the counter under it
/// with a colour chip; the year / issue in a ring (a price, "NEW"); the
/// kana small down the left edge; small print along the foot.
class AdStudio extends PosterPainter {
  const AdStudio();

  static const _view = ShotView(0.4, -0.14, fov: 22);

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [CastShot('standVape', ShotView(0.15, -0.04, fov: 24))],
    products: [_view, _view, _view, _view],
  );

  @override
  ui.Rect get photo => posterRect;

  /// The counter's top edge.
  static const _counter = 690.0;

  /// Whether the ground is dark (words on it are light).
  static bool _dark(PosterTheme t) => t.top.computeLuminance() < 0.3;

  /// Where product [i] of [n] stands (its foot) and how tall it is.
  static (ui.Offset, double) _slot(int i, int n, bool person) {
    if (n == 1) {
      return person
          ? (const ui.Offset(440, _counter + 34), 330)
          : (const ui.Offset(300, _counter + 34), 420);
    }
    final span = person && n == 2 ? 300.0 : 480.0;
    final left = person && n == 2 ? 300.0 : 300 - span / 2;
    final x = left + span * (i + 0.5) / n + (person && n == 2 ? 0 : 0);
    final h = switch (n) {
      2 => 340.0,
      3 => 320.0,
      _ => 300.0,
    };
    return (ui.Offset(x, _counter + 34), h);
  }

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final dark = _dark(t);
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      vertical(c, posterRect, [t.top, t.bottom]);
      // The spotlight on the back wall.
      c.drawRect(
        posterRect,
        ui.Paint()
          ..shader = ui.Gradient.radial(const ui.Offset(300, 470), 380, [
            (dark ? t.pop : _white).withValues(alpha: dark ? 0.32 : 0.85),
            (dark ? t.accent : _white).withValues(alpha: 0),
          ]),
      );
      // Soft light streaks across the wall, as in a lit studio.
      for (var i = 0; i < 4; i++) {
        final x = 60.0 + i * 150;
        final p = ui.Path()
          ..moveTo(x, 0)
          ..lineTo(x + 70, 0)
          ..lineTo(x + 170, _counter)
          ..lineTo(x + 120, _counter)
          ..close();
        c.drawPath(
          p,
          ui.Paint()
            ..color = (dark ? t.pop : _white).withValues(
              alpha: dark ? 0.04 : 0.18,
            )
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 14),
        );
      }
    }
    // Someone behind the counter, the product at the lips, blowing a
    // big cloud across.
    if (a.cast.isNotEmpty) {
      final fig = a.cast.first;
      // (Behind three or four products, stood higher and further in, so
      // the face and the cloud clear their tops.)
      final many = a.products.length >= 3;
      final r = placeAt(
        fig,
        many ? const ui.Offset(255, 1080) : const ui.Offset(215, 1210),
        830,
        real: false,
      );
      drawCut(c, fig, r, paint: tinted(t.accent, 0.08));
      final mouth = fig.marks['mouth'];
      if (mouth != null) {
        final m = ui.Offset(
          r.left + mouth.first.dx * r.width,
          r.top + mouth.first.dy * r.height,
        );
        final spell = a.spell;
        if (spell == null) {
          vapourCloud(c, m, 320, a.seed, side: 1, rise: 0.04);
        } else {
          // (The spell blown across, landing at the right.)
          _blowSpell(
            c,
            spell,
            m,
            ui.Offset(math.min(m.dx + 300, 520), m.dy - 20),
            impact: 1.2,
          );
        }
      }
    }
    // The counter: glossy, lit along its front edge.
    const top = ui.Rect.fromLTRB(0, _counter, 600, 900);
    final base = dark
        ? mix(t.bottom, t.deep, 0.3)
        : mix(t.bottom, t.accent, 0.18);
    vertical(
      c,
      top,
      [mix(base, _white, dark ? 0.08 : 0.3), base, mix(base, t.deep, 0.5)],
      [0, 0.35, 1],
    );
    c.drawRect(
      const ui.Rect.fromLTRB(0, _counter - 1, 600, _counter + 2),
      ui.Paint()..color = _white.withValues(alpha: dark ? 0.35 : 0.9),
    );
    final n = a.products.length;
    for (var i = 0; i < n; i++) {
      final cut = a.products[i];
      final (foot, h) = _slot(i, n, a.cast.isNotEmpty);
      final wide = cut.aspect > 1.1;
      var r = placeAt(cut, foot, wide ? h * 0.55 : h, real: false);
      // (Never wider than its share of the counter.)
      final room = n == 1 ? 420.0 : 480 / n * 0.82;
      if (r.width > room) {
        r = placeAt(cut, foot, r.height * room / r.width, real: false);
      }
      // The reflection, flipped under the foot and fading out.
      c.saveLayer(top, ui.Paint());
      c.save();
      c.translate(0, foot.dy * 2);
      c.scale(1, -1);
      drawCut(
        c,
        cut,
        r,
        paint: ui.Paint()..color = _white.withValues(alpha: 0.32),
      );
      c.restore();
      c.drawRect(
        top,
        ui.Paint()
          ..blendMode = ui.BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            ui.Offset(0, foot.dy),
            ui.Offset(0, foot.dy + h * 0.45),
            [_white, _white.withValues(alpha: 0)],
          ),
      );
      c.restore();
      footShadow(
        c,
        foot,
        r.width * 1.3,
        alpha: dark ? 0.6 : 0.3,
        color: t.deep,
      );
      drawCut(c, cut, r);
      // A glint down its left side.
      c.drawRect(
        ui.Rect.fromLTWH(
          r.left + r.width * 0.3,
          r.top + r.height * 0.1,
          2,
          r.height * 0.75,
        ),
        ui.Paint()
          ..color = _white.withValues(alpha: 0.18)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2),
      );
      final tip = cut.marks['tip'];
      if (i == 0 && tip != null && a.cast.isEmpty) {
        vapourWisp(
          c,
          ui.Offset(
            r.left + tip.first.dx * r.width,
            r.top + tip.first.dy * r.height - 4,
          ),
          h * 0.6,
          a.seed,
          side: -1,
          shade:
              a.spell?.spell.glow ??
              (dark ? const ui.Color(0xFF8A8490) : const ui.Color(0xFFB8B2C0)),
          light: a.spell?.spell.core ?? _white,
          alpha: 0.8,
        );
      }
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    final dark = _dark(t);
    drawPhoto(c, shot);
    final ink = dark ? t.ink : t.ink;
    // The brand, spaced wide.
    var y = 52.0;
    if (a.title.isNotEmpty) {
      final font = _font(a, 'terminal');
      final heavy =
          a.design.lettering == 'arcade' || a.design.lettering == 'comic';
      final style = TypeStyle(
        font,
        weight: heavy ? 0.12 : 0.22,
        tracking: heavy ? 1.5 : 2.5,
      );
      final lines = _balance(_titleCase(a), 2);
      final one = fitWidth(
        lines.join(' '),
        style,
        500,
        aspect: 1.35,
        maxDot: 12,
      );
      final rows = one.style.dotW >= 6 || lines.length == 1
          ? [one]
          : [
              for (final l in lines)
                fitWidth(l, style, 500, aspect: 1.35, maxDot: 12),
            ];
      final dot = rows.map((r) => r.style.dotW).reduce(math.min);
      for (final r0 in rows) {
        final r = TypeRun(r0.text, style.sized(dot, dot * 1.35));
        if (!dark) {
          r.paint(
            c,
            300 - r.width / 2 + 2,
            y + 3,
            _white.withValues(alpha: 0.8),
          );
        }
        if (dark) {
          _gradientRun(
            c,
            r,
            300 - r.width / 2,
            y,
            [mix(t.pop, _white, 0.5), t.accent, mix(t.accent, t.deep, 0.3)],
            stops: [0, 0.55, 1],
          );
        } else {
          r.paint(c, 300 - r.width / 2, y, ink);
        }
        y += r.inkHeight + dot * 3;
      }
    }
    // Thin rules round the slogan.
    final tag = a.design.tagline.trim();
    final rule = ui.Paint()
      ..strokeWidth = 1.4
      ..color = (dark ? t.accent : ink).withValues(alpha: 0.8);
    if (tag.isNotEmpty) {
      final run = fitWidth(
        tag,
        TypeStyle(PosterFonts.hand, weight: 0.12),
        360,
        aspect: 1,
        maxDot: 2.6,
      );
      final cy = y + 14;
      run.paint(
        c,
        300 - run.width / 2,
        cy,
        dark ? t.ink : mix(ink, t.accent, 0.35),
      );
      final mid = cy + run.inkHeight / 2;
      c.drawLine(
        ui.Offset(40, mid),
        ui.Offset(300 - run.width / 2 - 16, mid),
        rule,
      );
      c.drawLine(
        ui.Offset(300 + run.width / 2 + 16, mid),
        ui.Offset(560, mid),
        rule,
      );
    } else if (a.title.isNotEmpty) {
      c.drawLine(ui.Offset(120, y + 10), ui.Offset(480, y + 10), rule);
    }
    // The kana, small, down the left edge.
    final kana = a.kana;
    if (kana.isNotEmpty && a.title.isNotEmpty) {
      var ky = 230.0;
      for (final ch in kana.runes.take(12)) {
        final r = TypeRun(
          _upright(ch),
          TypeStyle(PosterFonts.dialog, dotW: 2, weight: 0.15),
        );
        r.paint(
          c,
          30 - r.width / 2,
          ky,
          (dark ? t.accent : ink).withValues(alpha: 0.75),
        );
        ky += r.inkHeight + 6;
      }
    }
    // The year / issue in a ring.
    final badge = a.design.year.trim();
    if (badge.isNotEmpty) {
      final o = ui.Offset(518, y + 96);
      c.drawCircle(o, 50, ui.Paint()..color = t.accent);
      c.drawCircle(
        o,
        44,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = _white.withValues(alpha: 0.8),
      );
      _badgeText(c, badge, o, 66, _white, -0.12);
    }
    // Each product's flavour on the counter under it.
    final n = a.products.length;
    final flavours = a.lines.take(n).toList();
    for (final (i, f) in flavours.indexed) {
      final (foot, _) = _slot(i, n, a.cast.isNotEmpty);
      final w = n == 1 ? 300.0 : math.min(150.0, 540 / n - 18);
      // (Side by side, a flavour of two words or more takes two lines.)
      final rows = n >= 3 ? _balance(f.toUpperCase(), 2) : [f.toUpperCase()];
      final style = TypeStyle(PosterFonts.comic, weight: 0.06, tracking: 0.6);
      final dot = rows
          .map(
            (l) => fitWidth(
              l,
              style,
              w,
              aspect: 1.2,
              maxDot: n == 1 ? 3.6 : (n >= 3 ? 1.7 : 2.4),
            ).style.dotW,
          )
          .reduce(math.min);
      const cy = 800.0;
      final chip =
          flavourColor(f) ??
          [t.accent, t.pop, t.paint, mix(t.accent, t.pop, 0.5)][i % 4];
      c.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(foot.dx, cy - 12),
          width: 56,
          height: 4,
        ),
        ui.Paint()..color = chip,
      );
      var ly = cy;
      for (final l in rows) {
        final run = TypeRun(l, style.sized(dot, dot * 1.2));
        run.paint(c, foot.dx - run.width / 2, ly, dark ? t.ink : t.deep);
        ly += run.inkHeight + dot * 2;
      }
    }
    // Small print along the foot.
    final small = a.lines.skip(n).toList();
    var sy = 900 - 16 - 13.0 * small.length;
    for (final l in small) {
      final r = fitWidth(l, _small(1.2), 540, maxDot: 1.2);
      r.paint(c, 300 - r.width / 2, sy, _white.withValues(alpha: 0.7));
      sy += 13;
    }
    grain(c, posterRect, a.seed, amount: 0.4);
  }
}

// ---------------------------------------------------------------- magic

/// The glow a spell ad is lit by: the spell's, else the theme's accent.
ui.Color _glowOf(PosterArt a) => a.spell?.spell.glow ?? a.theme.accent;

/// The bright core of it (words, sparks).
ui.Color _coreOf(PosterArt a) =>
    a.spell?.spell.core ?? mix(a.theme.pop, _white, 0.6);

/// Draws [cut] (a spell's frame) with its pivot at [at], [perMetre]
/// poster units to the metre, turned [turn] round the pivot, mirrored
/// when [flip] (a cast blown to the left), over a soft glow in [glow].
/// Its pixels stay hard, as in the game.
void drawSpellCut(
  ui.Canvas c,
  SpellCut cut,
  ui.Offset at,
  double perMetre, {
  double turn = 0,
  bool flip = false,
  ui.Color? glow,
  double glowAlpha = 0.6,
}) {
  final s = perMetre * cut.metres / cut.image.width;
  final src = ui.Rect.fromLTWH(
    0,
    0,
    cut.image.width.toDouble(),
    cut.image.height.toDouble(),
  );
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  c.scale(flip ? -s : s, s);
  c.translate(-cut.pivot.dx, -cut.pivot.dy);
  if (glow != null) {
    c.drawImageRect(
      cut.image,
      src,
      src.inflate(24 / s),
      ui.Paint()
        ..colorFilter = ui.ColorFilter.mode(
          glow.withValues(alpha: glowAlpha),
          ui.BlendMode.srcIn,
        )
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 14 / s, sigmaY: 14 / s)
        ..blendMode = ui.BlendMode.plus,
    );
  }
  c.drawImageRect(
    cut.image,
    src,
    src,
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
  c.restore();
}

/// A spell's cast blown from [mouth] to [hit] and its impact blooming
/// there ([impact] its size against the cast's), each over its glow.
void _blowSpell(
  ui.Canvas c,
  SpellShot s,
  ui.Offset mouth,
  ui.Offset hit, {
  double impact = 1.6,
}) {
  final d = hit - mouth;
  final flip = d.dx < 0;
  final turn = math.atan2(d.dy, d.dx) - (flip ? math.pi : 0);
  final per = d.distance / ((s.spell.cast().reachMetres ?? 2.5) * 0.92);
  drawSpellCut(
    c,
    s.cast,
    mouth,
    per,
    turn: turn,
    flip: flip,
    glow: s.spell.glow,
  );
  drawSpellCut(
    c,
    s.impact,
    hit,
    per * impact,
    flip: flip,
    glow: s.spell.glow,
    glowAlpha: 0.75,
  );
}

/// Where [cut] lands, [h] tall, with its 'mouth' mark at [mouth] (else
/// its feet at [foot]).
(ui.Rect, ui.Offset?) _byMouth(
  Cutout cut,
  double h,
  ui.Offset mouth,
  ui.Offset foot,
) {
  final r = placeAt(cut, foot, h, real: false);
  final m = cut.marks['mouth']?.first;
  if (m == null) return (r, null);
  final at = ui.Offset(r.left + m.dx * r.width, r.top + m.dy * r.height);
  return (r.shift(mouth - at), mouth);
}

/// Little four-point sparkles at [o], [r] across.
void _sparkle(ui.Canvas c, ui.Offset o, double r, ui.Color color) {
  final p = ui.Path()
    ..moveTo(o.dx, o.dy - r)
    ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
    ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
    ..close();
  c.drawPath(p, ui.Paint()..color = color);
}

/// A night sky in [r]: [glow] rising from the foot, stars.
void _night(ui.Canvas c, ui.Rect r, PosterTheme t, ui.Color glow, int seed) {
  vertical(
    c,
    r,
    [mix(t.deep, glow, 0.28), mix(t.deep, glow, 0.08), t.deep],
    [0, 0.55, 1],
  );
  final rnd = math.Random(seed * 13 + 7);
  for (var i = 0; i < r.width * r.height / 2600; i++) {
    final p = ui.Offset(
      r.left + rnd.nextDouble() * r.width,
      r.top + rnd.nextDouble() * r.height,
    );
    final k = rnd.nextDouble();
    if (k > 0.93) {
      _sparkle(c, p, 4 + k * 3, _white.withValues(alpha: 0.7));
    } else {
      c.drawCircle(
        p,
        0.8 + k * 1.2,
        ui.Paint()..color = _white.withValues(alpha: 0.25 + k * 0.4),
      );
    }
  }
}

/// A glowing cast circle on the ground at [o], [w] across: rings, a
/// six-point star between them, ticks round the rim.
void _castCircle(ui.Canvas c, ui.Offset o, double w, ui.Color glow) {
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(1, 0.28);
  final r = w / 2;
  c.drawCircle(
    ui.Offset.zero,
    r * 1.15,
    ui.Paint()
      ..color = glow.withValues(alpha: 0.35)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, r * 0.25),
  );
  final line = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..color = mix(glow, _white, 0.45).withValues(alpha: 0.9)
    ..strokeWidth = 3;
  c.drawCircle(ui.Offset.zero, r, line);
  c.drawCircle(ui.Offset.zero, r * 0.86, line..strokeWidth = 1.6);
  c.drawCircle(ui.Offset.zero, r * 0.5, line);
  for (final start in [0.0, math.pi / 3]) {
    final p = ui.Path();
    for (var i = 0; i < 3; i++) {
      final q = start - math.pi / 2 + i * math.pi * 2 / 3;
      final v = ui.Offset(math.cos(q) * r * 0.86, math.sin(q) * r * 0.86);
      i == 0 ? p.moveTo(v.dx, v.dy) : p.lineTo(v.dx, v.dy);
    }
    c.drawPath(p..close(), line);
  }
  for (var i = 0; i < 36; i++) {
    final q = i * math.pi * 2 / 36;
    final u = ui.Offset(math.cos(q), math.sin(q));
    c.drawLine(u * r * 0.88, u * r * (i.isEven ? 0.98 : 0.94), line);
  }
  c.restore();
}

/// The year / issue in a starburst at [o].
void _burstBadge(
  ui.Canvas c,
  PosterArt a,
  ui.Offset o, {
  double r = 58,
  ui.Color? fill,
}) {
  final badge = a.design.year.trim();
  if (badge.isEmpty) return;
  final t = a.theme;
  final p = _burstPath(o, r, turn: a.seed * 0.1);
  c.drawPath(
    p.shift(const ui.Offset(5, 6)),
    ui.Paint()..color = t.deep.withValues(alpha: 0.45),
  );
  c.drawPath(
    p,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = ui.StrokeJoin.round
      ..color = t.deep,
  );
  c.drawPath(p, ui.Paint()..color = fill ?? mix(t.accent, t.paint, 0.4));
  c.drawCircle(
    o,
    r * 0.7,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _white.withValues(alpha: 0.7),
  );
  _badgeText(c, badge, o, r * 1.12, _white, 0.18);
}

/// [text] in outlined capitals centred on [cx] from [y], fitted [w] wide:
/// a spell's name or a caption. Returns its bottom.
double _shout(
  ui.Canvas c,
  String text,
  double cx,
  double y,
  double w,
  ui.Color fill,
  ui.Color edge, {
  double maxDot = 5,
  double turn = 0,
}) {
  final run = fitWidth(
    text.toUpperCase(),
    TypeStyle(PosterFonts.comic, weight: 0.12, tracking: 0.4),
    w,
    aspect: 1.15,
    maxDot: maxDot,
  );
  final e = math.max(2.0, run.style.dotW * 0.7);
  c.save();
  c.translate(cx, y + run.inkHeight / 2);
  c.rotate(turn);
  outlined(
    c,
    run,
    -run.width / 2,
    -run.inkHeight / 2,
    fill,
    edge,
    e,
    shadow: ui.Offset(e * 1.2, e * 1.5),
    shadowColor: edge.withValues(alpha: 0.6),
  );
  c.restore();
  return y + run.inkHeight;
}

/// Small lines centred along the foot, their last line's bottom at
/// [bottom].
void _footPrint(
  ui.Canvas c,
  List<String> small,
  ui.Color color, {
  double bottom = 888,
}) {
  var sy = bottom - 13.0 * small.length;
  for (final l in small) {
    final r = fitWidth(l, _small(1.25), 540, maxDot: 1.25);
    r.paint(c, 300 - r.width / 2, sy, color);
    sy += 13;
  }
}

/// The spell ad: a JRPG battle poster. A night sky lit by the spell's
/// colour, stars; on the right someone stands on a glowing cast circle,
/// the wand just away from the lips, blowing the spell (the real game
/// effect, vfx_kit's cast) across the page to the left, where its impact
/// blooms. Over the top the brand in fat letters filled with the spell's
/// colours, the slogan on a ribbon; the spell's name (line 1) shouted
/// under the impact; the wand on a card at the bottom left with the
/// year / issue on a starburst; the kana down the right edge; small
/// print (the other lines) along the foot.
class AdSpell extends PosterPainter {
  const AdSpell();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [CastShot('standVape', ShotView(0.9, -0.05, fov: 24))],
    products: [ShotView(0.45, -0.16, fov: 22)],
  );

  @override
  ui.Rect get photo => posterRect;

  static const _hit = ui.Offset(150, 440);
  static const _mouth = ui.Offset(392, 392);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final glow = _glowOf(a);
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
      c.drawRect(
        posterRect,
        ui.Paint()..color = t.deep.withValues(alpha: 0.45),
      );
    } else {
      _night(c, posterRect, t, glow, a.seed);
    }
    // The light where the spell lands, and rays from it.
    c.drawRect(
      posterRect,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          _hit,
          360,
          [
            glow.withValues(alpha: 0.55),
            glow.withValues(alpha: 0.12),
            glow.withValues(alpha: 0),
          ],
          [0, 0.5, 1],
        ),
    );
    for (var i = 0; i < 18; i++) {
      final a0 = i * math.pi * 2 / 18 + a.seed * 0.07;
      final p = ui.Path()
        ..moveTo(_hit.dx, _hit.dy)
        ..lineTo(_hit.dx + math.cos(a0) * 900, _hit.dy + math.sin(a0) * 900)
        ..lineTo(
          _hit.dx + math.cos(a0 + 0.07) * 900,
          _hit.dy + math.sin(a0 + 0.07) * 900,
        )
        ..close();
      c.drawPath(
        p,
        ui.Paint()
          ..shader = ui.Gradient.radial(_hit, 520, [
            mix(glow, _white, 0.5).withValues(alpha: 0.22),
            glow.withValues(alpha: 0),
          ]),
      );
    }
    // The ground.
    vertical(c, const ui.Rect.fromLTRB(0, 800, 600, 900), [
      t.deep.withValues(alpha: 0),
      t.deep,
    ]);
    // The caster on a cast circle.
    ui.Offset? mouth;
    if (a.cast.isNotEmpty) {
      final fig = a.cast.first;
      const foot = ui.Offset(420, 872);
      _castCircle(c, foot, 300, glow);
      final (r, m) = _byMouth(fig, 600, _mouth, foot);
      mouth = m;
      // (Rim light in the spell's colour, then the figure.)
      drawCut(
        c,
        fig,
        r.shift(const ui.Offset(-3, 0)),
        paint: flat(mix(glow, _white, 0.3).withValues(alpha: 0.9))
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
      );
      drawCut(c, fig, r, paint: tinted(glow, 0.12));
    }
    final s = a.spell;
    if (s != null) _blowSpell(c, s, mouth ?? _mouth, _hit);
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    final glow = _glowOf(a), core = _coreOf(a);
    drawPhoto(c, shot);
    var y = _loudTitle(
      c,
      a,
      30,
      [core, mix(glow, core, 0.35), glow, mix(glow, t.deep, 0.3)],
      maxDot: 24,
      maxHeight: 190,
    );
    _ribbon(c, a, a.design.tagline, y + 22, width: 380);
    // The spell's name under where it lands.
    final lines = a.lines;
    if (lines.isNotEmpty) {
      _shout(
        c,
        lines.first,
        _hit.dx + 10,
        _hit.dy + 140,
        250,
        core,
        mix(glow, t.deep, 0.65),
        maxDot: 4.6,
        turn: -0.06,
      );
    }
    // The wand on a card.
    if (a.products.isNotEmpty) {
      const card = ui.Rect.fromLTRB(36, 652, 216, 868);
      c.save();
      c.translate(card.center.dx, card.center.dy);
      c.rotate(-0.06);
      c.translate(-card.center.dx, -card.center.dy);
      final rr = ui.RRect.fromRectAndRadius(card, const ui.Radius.circular(14));
      c.drawRRect(
        rr.shift(const ui.Offset(6, 8)),
        ui.Paint()..color = _black.withValues(alpha: 0.4),
      );
      c.drawRRect(
        rr,
        ui.Paint()
          ..shader = ui.Gradient.linear(card.topCenter, card.bottomCenter, [
            mix(glow, t.deep, 0.55),
            t.deep,
          ]),
      );
      c.drawRRect(
        rr.deflate(5),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = mix(glow, _white, 0.4).withValues(alpha: 0.8),
      );
      final cut = a.products.first;
      final r = fitIn(cut, card.deflate(26));
      drawEdged(c, cut, r, width: 4);
      c.restore();
    }
    _burstBadge(c, a, const ui.Offset(212, 660), r: 50);
    // The kana down the right edge.
    final kana = a.kana;
    if (kana.isNotEmpty && a.title.isNotEmpty) {
      var ky = y + 70;
      for (final ch in kana.runes.take(12)) {
        final r = TypeRun(
          _upright(ch),
          TypeStyle(PosterFonts.dialog, dotW: 2.2, weight: 0.2),
        );
        outlined(c, r, 570 - r.width / 2, ky, core, t.deep, 2);
        ky += r.inkHeight + 6;
      }
    }
    _footPrint(c, lines.skip(1).toList(), _white.withValues(alpha: 0.75));
    grain(c, posterRect, a.seed, amount: 0.5);
  }
}

/// The inhale / exhale ad: two panels like a comic. The brand loud across
/// the top, the slogan on a ribbon. In the first panel a close-up: the
/// wand at the lips, the magic drawn in, sparkles streaming round into
/// the wand, line 1 in a caption box. In the second the same person blows
/// it out as the spell (the game's cast) to where its impact blooms, line
/// 2 in a caption box. The wand in a round window and the year / issue on
/// a starburst between the panels; small print (the other lines) along
/// the foot.
class AdBreath extends PosterPainter {
  const AdBreath();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [
      CastShot('drawVape', ShotView(0.9, -0.03, fov: 24)),
      CastShot('standVape', ShotView(0.9, -0.05, fov: 24)),
    ],
    products: [ShotView(0.45, -0.16, fov: 22)],
  );

  @override
  ui.Rect get photo => posterRect;

  static const _top = ui.Rect.fromLTRB(24, 232, 576, 540);
  static const _bottom = ui.Rect.fromLTRB(24, 558, 576, 862);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final glow = _glowOf(a), core = _coreOf(a);
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      vertical(c, posterRect, [t.top, t.bottom]);
      _halftoneDots(c, const ui.Offset(560, 40), t.accent, 260);
    }
    // The first panel: breathing it in.
    c.save();
    c.clipRect(_top);
    _night(c, _top, t, glow, a.seed);
    final inhale = a.cast.isNotEmpty ? a.cast.first : null;
    final lips = ui.Offset(_top.left + _top.width * 0.66, _top.top + 140);
    var into = lips.translate(-120, 6);
    if (inhale != null) {
      final (r, m) = _byMouth(inhale, 1200, lips, _top.bottomCenter);
      drawCut(c, inhale, r, paint: tinted(glow, 0.1));
      if (m != null) into = m.translate(-0.1 * r.height, 0.015 * r.height);
    }
    _drawIn(c, a, into, glow, core);
    c.restore();
    // The second panel: blowing it out.
    c.save();
    c.clipRect(_bottom);
    _night(c, _bottom, t, glow, a.seed + 3);
    final mouth = ui.Offset(
      _bottom.left + _bottom.width * 0.7,
      _bottom.top + 120,
    );
    final hit = ui.Offset(_bottom.left + 120, _bottom.top + 150);
    c.drawCircle(
      hit,
      240,
      ui.Paint()
        ..shader = ui.Gradient.radial(hit, 240, [
          glow.withValues(alpha: 0.5),
          glow.withValues(alpha: 0),
        ]),
    );
    ui.Offset? m;
    if (a.cast.length > 1) {
      final fig = a.cast[1];
      final (r, mm) = _byMouth(fig, 760, mouth, _bottom.bottomCenter);
      m = mm;
      drawCut(c, fig, r, paint: tinted(glow, 0.1));
    }
    final s = a.spell;
    if (s != null) _blowSpell(c, s, m ?? mouth, hit, impact: 1.5);
    c.restore();
  }

  /// Dots shrinking away from [o].
  void _halftoneDots(ui.Canvas c, ui.Offset o, ui.Color color, double reach) {
    const step = 14.0;
    final paint = ui.Paint()..color = color.withValues(alpha: 0.28);
    for (var y = -reach; y <= reach; y += step) {
      for (var x = -reach; x <= reach; x += step) {
        final p = o.translate(x, y);
        final d = (p - o).distance / reach;
        if (d >= 1) continue;
        c.drawCircle(p, (1 - d) * step * 0.42, paint);
      }
    }
  }

  /// The magic drawn in: streams of sparkles curling round from the
  /// panel's far side into [into] (the wand), smaller and brighter as
  /// they near it, and a glow where they meet.
  void _drawIn(
    ui.Canvas c,
    PosterArt a,
    ui.Offset into,
    ui.Color glow,
    ui.Color core,
  ) {
    final rnd = math.Random(a.seed * 3 + 1);
    c.drawCircle(
      into,
      90,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          into,
          90,
          [
            core.withValues(alpha: 0.8),
            glow.withValues(alpha: 0.35),
            glow.withValues(alpha: 0),
          ],
          [0, 0.35, 1],
        ),
    );
    for (var k = 0; k < 7; k++) {
      // Each stream starts out at the left and spirals in.
      final a0 = math.pi * (0.55 + k * 0.13) + rnd.nextDouble() * 0.1;
      final r0 = 300 + rnd.nextDouble() * 120;
      final swirl = 1.1 + rnd.nextDouble() * 0.5;
      final pts = <ui.Offset>[];
      for (var i = 0; i <= 40; i++) {
        final f = i / 40;
        final ang = a0 + swirl * f;
        final rad = r0 * (1 - f) * (1 - f * 0.15);
        pts.add(
          into + ui.Offset(math.cos(ang) * rad, math.sin(ang) * rad * 0.55),
        );
      }
      final path = ui.Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      c.drawPath(
        path,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = ui.StrokeCap.round
          ..color = glow.withValues(alpha: 0.28)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
      );
      c.drawPath(
        path,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = core.withValues(alpha: 0.55),
      );
      for (var i = 2; i < 40; i += 3 + rnd.nextInt(3)) {
        final f = i / 40;
        final size = 9 * (1 - f) + 2.5;
        _sparkle(
          c,
          pts[i],
          size,
          (i.isEven ? core : mix(glow, _white, 0.4)).withValues(
            alpha: 0.6 + f * 0.4,
          ),
        );
      }
    }
  }

  /// A comic caption box with [text] in it, its corner at [at] ([right]:
  /// its right edge there).
  void _caption(
    ui.Canvas c,
    PosterArt a,
    String text,
    ui.Offset at, {
    bool right = false,
  }) {
    final t = a.theme;
    final run = fitWidth(
      text.toUpperCase(),
      TypeStyle(PosterFonts.comic, weight: 0.1, tracking: 0.4),
      300,
      aspect: 1.15,
      maxDot: 3.2,
    );
    final w = run.width + 28, h = run.inkHeight + 22;
    final box = ui.Rect.fromLTWH(right ? at.dx - w : at.dx, at.dy, w, h);
    c.drawRect(
      box.shift(const ui.Offset(4, 5)),
      ui.Paint()..color = _black.withValues(alpha: 0.45),
    );
    c.drawRect(box, ui.Paint()..color = t.paper);
    c.drawRect(
      box,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = t.deep,
    );
    run.paint(c, box.left + 14, box.top + 11, t.deep);
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    final glow = _glowOf(a);
    drawPhoto(c, shot);
    final y = _loudTitle(
      c,
      a,
      24,
      [mix(t.pop, _white, 0.5), t.pop, t.accent, mix(t.accent, t.deep, 0.3)],
      own: 'comic',
      maxDot: 20,
      maxHeight: 150,
    );
    _ribbon(c, a, a.design.tagline, math.min(y + 18, 200), width: 380);
    // The panels' frames.
    for (final p in [_top, _bottom]) {
      c.drawRect(
        p.inflate(2),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = _white,
      );
      c.drawRect(
        p.inflate(5),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = t.deep,
      );
    }
    final lines = a.lines;
    if (lines.isNotEmpty) {
      _caption(c, a, lines[0], _top.topLeft.translate(14, 14));
    }
    if (lines.length > 1) {
      _caption(
        c,
        a,
        lines[1],
        _bottom.bottomRight.translate(-14, -54),
        right: true,
      );
    }
    // The wand in a round window between the panels.
    if (a.products.isNotEmpty) {
      final o = ui.Offset(_top.left + 70, (_top.bottom + _bottom.top) / 2);
      c.drawCircle(
        o.translate(4, 5),
        64,
        ui.Paint()..color = _black.withValues(alpha: 0.4),
      );
      c.drawCircle(o, 64, ui.Paint()..color = t.deep);
      c.drawCircle(
        o,
        64,
        ui.Paint()
          ..shader = ui.Gradient.radial(o, 64, [
            mix(glow, _white, 0.2).withValues(alpha: 0.65),
            glow.withValues(alpha: 0.1),
          ]),
      );
      c.drawCircle(
        o,
        64,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = _white,
      );
      final cut = a.products.first;
      drawEdged(
        c,
        cut,
        fitIn(cut, ui.Rect.fromCenter(center: o, width: 96, height: 100)),
        width: 3,
      );
    }
    _burstBadge(
      c,
      a,
      ui.Offset(_top.right - 54, (_top.bottom + _bottom.top) / 2),
      r: 52,
      fill: mix(glow, t.deep, 0.25),
    );
    _footPrint(c, lines.skip(2).toList(), mix(t.ink, t.top, 0.15));
    grain(c, posterRect, a.seed, amount: 0.5);
  }
}

// ------------------------------------------------- shared with food ads

/// The brand lettered loud (see [_loudTitle]), for the food ads.
double adLoudTitle(
  ui.Canvas c,
  PosterArt a,
  double top,
  List<ui.Color> fill, {
  String own = 'comic',
  double width = 500,
  double maxDot = 26,
  double cx = 300,
  double turn = -0.07,
  double? maxHeight,
}) => _loudTitle(
  c,
  a,
  top,
  fill,
  own: own,
  width: width,
  maxDot: maxDot,
  cx: cx,
  turn: turn,
  maxHeight: maxHeight,
);

/// [text] on a tilted ribbon (see [_ribbon]), for the food ads.
void adRibbon(
  ui.Canvas c,
  PosterArt a,
  String text,
  double cy, {
  double cx = 300,
  double width = 400,
  double turn = -0.07,
}) => _ribbon(c, a, text, cy, cx: cx, width: width, turn: turn);

/// A starburst (see [_burstPath]), for the food ads.
ui.Path adBurstPath(
  ui.Offset o,
  double r, {
  int points = 18,
  double turn = 0,
}) => _burstPath(o, r, points: points, turn: turn);
