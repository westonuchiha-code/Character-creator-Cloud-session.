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
import 'poster_type.dart';

const _white = ui.Color(0xFFFFFFFF);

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
    _splash(c, a);
    _bolt(c, const ui.Offset(70, 330), 1, t);
    _bolt(c, const ui.Offset(536, 410), -1, t);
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
      vapourWisp(c, p.translate(0, -6), 150, a.seed, side: 1);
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
    final dark = mix(t.deep, t.accent, 0.15);
    // The brand.
    var y = 34.0;
    if (a.title.isNotEmpty) {
      final font = _font(a, 'arcade');
      final style = TypeStyle(font, weight: 0.3, slant: 0.2, tracking: 0.6);
      final lines = _balance(_titleCase(a), 2);
      final one = fitWidth(
        lines.join(' '),
        style,
        500,
        aspect: 1.25,
        maxDot: 26,
      );
      final rows = one.style.dotW >= 12 || lines.length == 1
          ? [one]
          : [
              for (final l in lines)
                fitWidth(l, style, 500, aspect: 1.25, maxDot: 26),
            ];
      final dot = rows.map((r) => r.style.dotW).reduce(math.min);
      c.save();
      c.translate(300, 0);
      c.rotate(-0.07);
      c.translate(-300, 0);
      for (final r0 in rows) {
        final r = TypeRun(r0.text, style.sized(dot, dot * 1.25));
        final x = 300 - r.width / 2;
        final w = math.max(3.0, dot * 0.55);
        // Hard drop shade, a dark outline, a white one, the candy fill.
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
          [
            mix(t.pop, _white, 0.55),
            t.pop,
            mix(t.accent, t.pop, 0.3),
            t.accent,
          ],
          stops: [0, 0.38, 0.62, 1],
        );
        y += r.inkHeight + dot * 2.2;
      }
      c.restore();
    }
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
    final tag = a.design.tagline.trim();
    if (tag.isNotEmpty) {
      final run = fitWidth(
        tag.toUpperCase(),
        TypeStyle(PosterFonts.comic, weight: 0.06),
        400,
        aspect: 1.1,
        maxDot: 4.4,
      );
      c.save();
      c.translate(300, y + 26);
      c.rotate(-0.07);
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
      final r = placeAt(fig, const ui.Offset(215, 1210), 830, real: false);
      drawCut(c, fig, r, paint: tinted(t.accent, 0.08));
      final mouth = fig.marks['mouth'];
      if (mouth != null) {
        final m = ui.Offset(
          r.left + mouth.first.dx * r.width,
          r.top + mouth.first.dy * r.height,
        );
        vapourCloud(c, m, 320, a.seed, side: 1, rise: 0.04);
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
          shade: dark ? const ui.Color(0xFF8A8490) : const ui.Color(0xFFB8B2C0),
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
