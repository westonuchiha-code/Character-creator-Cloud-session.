// The food ads: restaurant posters selling a dish (the Room Creator's
// food models), read from the menu ads in the owner's food photos
// (burger-shop sets, family-restaurant menus, café morning sets): the
// dish big and lit, its name in katakana and in stylised English, the
// price in yen, and a set with a drink where one is picked. Every word is
// one the user typed: the title is the English name, the kana the
// Japanese one, the year the price, the tagline a slogan, and the first
// line the set (shown beside the drink when a drink is picked).
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:font_kit/font_kit.dart' show PixelFont;

import 'poster_ads.dart';
import 'poster_design.dart';
import 'poster_layouts.dart';
import 'poster_paint.dart';
import 'poster_shoot.dart';
import 'poster_type.dart';

const _white = ui.Color(0xFFFFFFFF);

/// Dishes served hot (steam can rise off them): by model, the looks that
/// are (null: every look).
const _hot = <String, Set<int>?>{
  'fdHamburg': null,
  'fdSetTray': null,
  'fdMiso': null,
  'fdDonburi': null,
  'fdNoodles': {0, 1},
  'fdPan': null,
};

/// Whether [d] is served hot.
bool dishIsHot(PosterDish d) =>
    _hot.containsKey(d.object) &&
    (_hot[d.object] == null || _hot[d.object]!.contains(d.look));

/// Whether [c] is a dark colour (light things show on it).
bool _dark(ui.Color c) => 0.3 * c.r + 0.59 * c.g + 0.11 * c.b < 0.42;

/// Kana each font draws so they read as another (looked at big, on the
/// sheets): Comic's, Dialog's and Handwriting's ゲ reads as デ; every
/// font's ル reads as ハ; Terminal's ク and グ read as ウ and ヴ. (A word
/// none of them draws well is lettered in the wanted font anyway: better
/// to type another word.)
const _misread = <String, String>{
  'comic': 'ゲル',
  'dialog': 'ゲル',
  'handwriting': 'ゲル',
  'terminal': 'クグル',
};

/// The font [text] is lettered in: [want] when it has every character
/// and draws each so it reads, else Dialog, else Terminal (both have
/// kana, hiragana and Latin-1); [want] if none does.
PixelFont _fontFor(String text, PixelFont want) {
  bool fits(PixelFont f) {
    final bad = _misreadOf(f);
    for (final r in text.runes) {
      if (r == 0x20) continue;
      if (!f.has(r) && !f.has(_upper(r))) return false;
      if (bad.runes.contains(r)) return false;
    }
    return true;
  }

  for (final f in [want, PosterFonts.dialog, PosterFonts.tall]) {
    if (fits(f)) return f;
  }
  return want;
}

/// [f]'s misread kana, found by its id.
String _misreadOf(PixelFont f) {
  for (final e in _misread.entries) {
    if (identical(PosterFonts.of(e.key), f)) return e.value;
  }
  return '';
}

int _upper(int r) => r >= 0x61 && r <= 0x7A ? r - 32 : r;

/// The kana's font: the lettering's when it has kana (Handwriting,
/// Terminal), else Comic's heavy katakana (Dialog for hiragana).
PixelFont _kanaFont(PosterArt a, String text) {
  final own = switch (a.design.lettering) {
    'handwriting' => PosterFonts.hand,
    'terminal' => PosterFonts.tall,
    'dialog' => PosterFonts.dialog,
    _ => PosterFonts.comic,
  };
  return _fontFor(text, own);
}

/// The English name's lettering (the design's, else [own]).
String _english(PosterArt a, String own) =>
    a.design.lettering.isEmpty ? own : a.design.lettering;

/// The set line (the first typed line) when a drink or side is shown,
/// and the small lines after it.
(String?, List<String>) _setAndSmall(PosterArt a) {
  final l = a.lines;
  if (a.dishes.length > 1 && l.isNotEmpty) return (l.first, l.skip(1).toList());
  return (null, l);
}

/// Thin curls of steam rising from [o], [h] tall, in [color].
void dishSteam(
  ui.Canvas c,
  ui.Offset o,
  double h,
  int seed, {
  ui.Color color = _white,
  double spread = 70,
}) {
  final rnd = math.Random(seed * 13 + 7);
  for (var k = 0; k < 4; k++) {
    final x0 = o.dx + (k - 1.5) * spread / 2 + (rnd.nextDouble() - 0.5) * 12;
    final phase = rnd.nextDouble() * math.pi * 2;
    final tall = h * (0.7 + rnd.nextDouble() * 0.35);
    final pts = <ui.Offset>[
      for (var i = 0; i <= 28; i++)
        ui.Offset(
          x0 +
              math.sin(phase + i / 28 * math.pi * 2.2) * (6 + i * 0.7) +
              i * (k.isEven ? 0.4 : -0.4),
          o.dy - i / 28 * tall,
        ),
    ];
    // (Each curl thick and clear at its foot, thin and fading as it
    // rises, softened a little.)
    for (var i = 0; i < pts.length - 1; i++) {
      final f = i / (pts.length - 1);
      final a = math.sin(f * math.pi) * 0.5 * (1 - f * 0.4);
      c.drawLine(
        pts[i],
        pts[i + 1],
        ui.Paint()
          ..color = color.withValues(alpha: a)
          ..strokeWidth = 7 * (1 - f * 0.6)
          ..strokeCap = ui.StrokeCap.round
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2.2),
      );
    }
  }
}

/// [cut] in [r] with a soft shade under it on the ground and a hard
/// one behind (a cut-out on a printed page), with a sticker [edge].
void _plated(
  ui.Canvas c,
  Cutout cut,
  ui.Rect r,
  ui.Color shade, {
  double edge = 5,
  ui.Color edgeColor = _white,
  bool hard = true,
}) {
  c.drawOval(
    ui.Rect.fromCenter(
      center: ui.Offset(r.center.dx + 6, r.bottom - r.height * 0.08),
      width: r.width * 0.96,
      height: r.height * 0.28,
    ),
    ui.Paint()
      ..color = shade.withValues(alpha: 0.4)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, r.width * 0.03),
  );
  if (hard) {
    drawCut(
      c,
      cut,
      r.shift(const ui.Offset(10, 12)),
      paint: flat(shade.withValues(alpha: 0.45)),
    );
  }
  if (edge > 0) {
    drawEdged(c, cut, r, width: edge, color: edgeColor);
  } else {
    drawCut(c, cut, r);
  }
}

/// The price [text] fitted [w] wide centred on [o], in Dialog's bold
/// figures (Comic's 8 reads as 0), outlined; returns its height.
double _price(
  ui.Canvas c,
  String text,
  ui.Offset o,
  double w,
  ui.Color fill,
  ui.Color outline, {
  double maxDot = 9,
  double turn = 0,
  double edge = 3,
}) {
  final run = fitWidth(
    text,
    TypeStyle(_fontFor(text, PosterFonts.dialog), weight: 0.3),
    w,
    aspect: 1.2,
    maxDot: maxDot,
  );
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(turn);
  outlined(c, run, -run.width / 2, -run.inkHeight / 2, fill, outline, edge);
  c.restore();
  return run.inkHeight;
}

/// Small lines centred on [cx] from [y] down; returns the bottom.
double _smallLines(
  ui.Canvas c,
  List<String> lines,
  double cx,
  double y,
  double w,
  ui.Color color, {
  double dot = 1.5,
}) {
  for (final l in lines) {
    final r = fitWidth(
      l,
      TypeStyle(_fontFor(l, PosterFonts.small), weight: 0.05),
      w,
      maxDot: dot,
    );
    r.paint(c, cx - r.width / 2, y, color);
    y += r.inkHeight + 7;
  }
  return y;
}

// ---------------------------------------------------------------- burst

/// The burst ad (the burger-shop poster): a sunburst of wide rays in the
/// theme's warm colours, halftone dots in the corners; the dish big in
/// the middle with a white sticker edge and a hard shade; the English
/// name loud across the top, the slogan on a ribbon, the price on a
/// starburst; the kana huge along the foot, outlined. With a drink: the
/// drink in a ring beside the dish, the set line on a bar under it.
class FoodBurst extends PosterPainter {
  const FoodBurst();

  @override
  LayoutPlan get plan => const LayoutPlan(
    dishes: [ShotView(0.35, -0.62, fov: 22), ShotView(0.3, -0.62, fov: 22)],
  );

  @override
  ui.Rect get photo => posterRect;

  static const _mid = ui.Offset(300, 470);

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
            640,
            [
              mix(t.pop, _white, 0.5),
              t.pop,
              t.accent,
              mix(t.accent, t.deep, 0.5),
            ],
            [0, 0.22, 0.6, 1],
          ),
      );
      // Wide rays, every other one lit.
      const n = 28;
      for (var i = 0; i < n; i += 2) {
        final a0 = 0.1 + i * 2 * math.pi / n;
        final a1 = a0 + 2 * math.pi / n;
        final p = ui.Path()
          ..moveTo(_mid.dx, _mid.dy)
          ..lineTo(_mid.dx + math.cos(a0) * 900, _mid.dy + math.sin(a0) * 900)
          ..lineTo(_mid.dx + math.cos(a1) * 900, _mid.dy + math.sin(a1) * 900)
          ..close();
        c.drawPath(
          p,
          ui.Paint()
            ..shader = ui.Gradient.radial(_mid, 700, [
              _white.withValues(alpha: 0.55),
              _white.withValues(alpha: 0.08),
            ]),
        );
      }
      _halftone(c, const ui.Offset(0, 0), t.deep, 260);
      _halftone(c, const ui.Offset(600, 900), t.deep, 300);
    }
    if (a.dishes.isEmpty) return;
    final drink = a.dishes.length > 1 ? a.dishes[1] : null;
    final mid = drink == null ? _mid : _mid.translate(-40, -10);
    // A pale glow round the dish, so it lifts off the rays.
    c.drawCircle(
      mid,
      230,
      ui.Paint()
        ..shader = ui.Gradient.radial(mid, 230, [
          _white.withValues(alpha: 0.75),
          _white.withValues(alpha: 0),
        ]),
    );
    final r = fitIn(
      a.dishes.first,
      ui.Rect.fromCenter(
        center: mid,
        width: drink == null ? 540 : 470,
        height: 380,
      ),
    );
    _plated(c, a.dishes.first, r, t.deep);
    if (drink != null) {
      // The drink in a ring beside the dish.
      const o = ui.Offset(484, 566);
      c.drawCircle(
        o.translate(6, 8),
        92,
        ui.Paint()..color = t.deep.withValues(alpha: 0.45),
      );
      c.drawCircle(o, 92, ui.Paint()..color = t.deep);
      c.drawCircle(o, 86, ui.Paint()..color = _white);
      c.drawCircle(o, 78, ui.Paint()..color = mix(t.pop, _white, 0.55));
      drawCut(
        c,
        drink,
        fitIn(drink, ui.Rect.fromCenter(center: o, width: 128, height: 136)),
      );
    }
  }

  /// Dots shrinking away from [o] (a printed halftone corner).
  void _halftone(ui.Canvas c, ui.Offset o, ui.Color color, double reach) {
    const step = 15.0;
    final paint = ui.Paint()..color = color.withValues(alpha: 0.28);
    for (var y = -reach; y <= reach; y += step) {
      for (var x = -reach; x <= reach; x += step) {
        final p = o.translate(x, y);
        final d = (p - o).distance / reach;
        if (d >= 1) continue;
        c.drawCircle(p, (1 - d) * step * 0.45, paint);
      }
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    // The English name, loud across the top.
    var y = adLoudTitle(
      c,
      a,
      30,
      [_white, mix(t.pop, _white, 0.3), t.pop],
      own: _english(a, 'comic'),
      maxDot: 18,
      maxHeight: 150,
    );
    adRibbon(c, a, a.design.tagline, y + 22, width: 360);
    // The price on a starburst, over the dish's upper left.
    final price = a.design.year.trim();
    if (price.isNotEmpty) {
      const o = ui.Offset(104, 330);
      final p = adBurstPath(o, 74, points: 16, turn: a.seed * 0.1);
      c.drawPath(
        p.shift(const ui.Offset(6, 7)),
        ui.Paint()..color = t.deep.withValues(alpha: 0.45),
      );
      c.drawPath(p, ui.Paint()..color = t.deep);
      c.drawPath(
        adBurstPath(o, 66, points: 16, turn: a.seed * 0.1),
        ui.Paint()..color = t.accent,
      );
      _price(c, price, o, 104, _white, t.deep, turn: -0.12);
    }
    // The kana, huge along the foot.
    final (set, small) = _setAndSmall(a);
    final kana = a.kana;
    final footTop = set == null ? 900.0 - 30 - 16.0 * small.length : 792.0;
    if (kana.isNotEmpty && a.title.isNotEmpty) {
      final style = TypeStyle(_kanaFont(a, kana), weight: 0.22);
      var run = fitWidth(kana, style, 540, aspect: 1.15, maxDot: 12);
      // (No taller than the room between the dish and the foot.)
      if (run.inkHeight > 92) {
        final d = run.style.dotW * 92 / run.inkHeight;
        run = TypeRun(kana, style.sized(d, d * 1.15));
      }
      final ky = footTop - 22 - run.inkHeight;
      c.save();
      c.translate(300, ky + run.inkHeight / 2);
      c.rotate(-0.05);
      outlined(
        c,
        run,
        -run.width / 2,
        -run.inkHeight / 2,
        _white,
        t.deep,
        run.style.dotW * 0.9,
        shadow: ui.Offset(run.style.dotW * 0.9, run.style.dotW * 1.1),
        shadowColor: t.accent,
      );
      c.restore();
    }
    // The set on a bar along the foot; small lines under it.
    if (set != null) {
      c.drawRect(
        const ui.Rect.fromLTWH(0, 792, 600, 108),
        ui.Paint()..color = t.deep,
      );
      c.drawRect(
        const ui.Rect.fromLTWH(0, 798, 600, 3),
        ui.Paint()..color = t.pop,
      );
      final run = fitWidth(
        set,
        TypeStyle(_fontFor(set, PosterFonts.dialog), weight: 0.26),
        520,
        aspect: 1.15,
        maxDot: small.isEmpty ? 5.2 : 3.8,
      );
      final sy = small.isEmpty ? 846 - run.inkHeight / 2 : 816.0;
      outlined(c, run, 300 - run.width / 2, sy, t.pop, t.deep, 2);
      _smallLines(c, small, 300, sy + run.inkHeight + 12, 540, _white);
    } else if (small.isNotEmpty) {
      _smallLines(c, small, 300, 900 - 22 - 16.0 * small.length, 540, t.deep);
    }
    grain(c, posterRect, a.seed, amount: 0.5);
  }
}

// ----------------------------------------------------------------- tall

/// The tall-kana ad (the premium burger and family-restaurant posters):
/// a seigaiha wave pattern over a deep or warm ground, a big sun disc
/// behind the dish; the kana brushed big down the right edge in a column,
/// the dish big to its left (steam curling off a hot one on a dark
/// ground); the English name and slogan in the top left; the price in a
/// red seal; a drink beside the seal with the set line over it.
class FoodTate extends PosterPainter {
  const FoodTate();

  @override
  LayoutPlan get plan => const LayoutPlan(
    dishes: [ShotView(0.4, -0.55, fov: 22), ShotView(0.3, -0.6, fov: 22)],
  );

  @override
  ui.Rect get photo => posterRect;

  static const _dishBox = ui.Rect.fromLTRB(24, 250, 446, 690);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      vertical(c, posterRect, [t.top, t.bottom]);
      _waves(c, a);
      // The sun disc behind the dish.
      final o = _dishBox.center.translate(0, -20);
      // (A flat printed disc, pale on a pale ground.)
      final disc = _dark(t.bottom) ? t.pop : mix(t.pop, _white, 0.4);
      c.drawCircle(
        o,
        200,
        ui.Paint()
          ..shader = ui.Gradient.radial(
            o,
            200,
            [disc, disc, mix(disc, t.accent, 0.35)],
            [0, 0.86, 1],
          ),
      );
      c.drawCircle(
        o,
        206,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = t.pop.withValues(alpha: 0.6),
      );
    }
    if (a.dishes.isEmpty) return;
    final cut = a.dishes.first;
    final r = fitIn(cut, _dishBox, alignY: 0.3);
    _plated(c, cut, r, t.deep, edge: 0, hard: false);
    final dish = a.design.shownDishes.first;
    final top = cut.marks['top'];
    if (dishIsHot(dish) && top != null && _dark(t.bottom)) {
      final p = ui.Offset(
        r.left + top.first.dx * r.width,
        r.top + top.first.dy * r.height,
      );
      dishSteam(
        c,
        p.translate(0, r.height * 0.1),
        170,
        a.seed,
        spread: r.width * 0.4,
      );
    }
    if (a.dishes.length > 1) {
      final d = a.dishes[1];
      final dr = fitIn(
        d,
        ui.Rect.fromCenter(
          center: const ui.Offset(340, 772),
          width: 120,
          height: 140,
        ),
        alignY: 1,
      );
      _plated(c, d, dr, t.deep, edge: 3, hard: false);
    }
  }

  /// Seigaiha: rows of overlapping rings of waves, each row laid over the
  /// one above it.
  void _waves(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    const r = 34.0;
    final dark = _dark(t.bottom);
    final line = (dark ? _white : t.deep).withValues(alpha: 0.12);
    for (var row = 0; row < 900 / (r * 0.5) + 2; row++) {
      final y = row * r * 0.5;
      final shift = row.isEven ? 0.0 : r;
      final fill = ui.Color.lerp(t.top, t.bottom, (y / 900).clamp(0, 1))!;
      for (var x = -r + shift; x < 600 + r; x += r * 2) {
        final o = ui.Offset(x, y);
        c.drawCircle(o, r, ui.Paint()..color = fill);
        for (final k in [1.0, 0.76, 0.52, 0.28]) {
          c.drawCircle(
            o,
            r * k,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 2.2
              ..color = line,
          );
        }
      }
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    final ink = t.ink;
    // The kana brushed down the right in a column on a band.
    final kana = a.kana;
    if (kana.isNotEmpty && a.title.isNotEmpty) {
      final n = kana.runes.length;
      final cell = math.min(108.0, 800 / n);
      c.drawRect(
        ui.Rect.fromLTRB(462, 0, 588, 900),
        ui.Paint()
          ..color = t.deep.withValues(alpha: _dark(t.bottom) ? 0.5 : 0.08),
      );
      var y = 450 - cell * n / 2;
      final font = _kanaFont(a, kana);
      for (final ch in kana.runes) {
        final s = ch == 0x30FC ? '|' : String.fromCharCode(ch);
        final run = fitWidth(
          s,
          TypeStyle(font, weight: 0.25),
          cell * 0.86,
          maxDot: cell * 0.86 / 8,
        );
        final x = 525 - run.width / 2;
        final yy = y + (cell - run.inkHeight) / 2;
        if (font == PosterFonts.dialog || font == PosterFonts.hand) {
          paintBrushed(c, run, x + 3, yy + 4, t.deep.withValues(alpha: 0.5));
          paintBrushed(c, run, x, yy, ink);
        } else {
          outlined(c, run, x, yy, ink, t.deep, run.style.dotW * 0.5);
        }
        y += cell;
      }
    }
    // The English name and slogan, top left.
    var y = 46.0;
    final tag = a.design.tagline.trim();
    if (tag.isNotEmpty) {
      final r = fitWidth(
        tag.toUpperCase(),
        TypeStyle(PosterFonts.small, weight: 0.1, tracking: 1.2),
        380,
        maxDot: 2.6,
      );
      c.drawRect(
        ui.Rect.fromLTWH(36, y - 8, r.width + 24, r.inkHeight + 16),
        ui.Paint()..color = t.accent,
      );
      r.paint(c, 48, y, _white);
      y += r.inkHeight + 28;
    }
    if (a.title.isNotEmpty) {
      final id = _english(a, 'comic');
      final script = const {'handwriting', 'blackletter'}.contains(id);
      final text = script ? a.title : a.title.toUpperCase();
      final words = text.split(' ');
      // (One line, or two balanced ones when it is long.)
      final lines = words.length > 1 && text.length > 11
          ? [
              words.take((words.length + 1) ~/ 2).join(' '),
              words.skip((words.length + 1) ~/ 2).join(' '),
            ]
          : [text];
      final style = TypeStyle(PosterFonts.of(id), weight: 0.1, slant: 0.12);
      final dot = lines
          .map(
            (l) => fitWidth(l, style, 400, aspect: 1.2, maxDot: 9).style.dotW,
          )
          .reduce(math.min);
      for (final l in lines) {
        final run = TypeRun(l, style.sized(dot, dot * 1.2));
        outlined(
          c,
          run,
          40,
          y,
          ink,
          // (An edge that differs from the letters, or they run together.)
          _dark(t.bottom) ? t.deep : _white,
          dot * 0.45,
          shadow: ui.Offset(dot * 0.7, dot * 0.8),
          shadowColor: t.accent,
        );
        y += run.inkHeight + dot * 2;
      }
    }
    // The price in a red seal.
    final price = a.design.year.trim();
    if (price.isNotEmpty) {
      const o = ui.Offset(130, 772);
      final seal = mix(t.accent, const ui.Color(0xFFD0301C), 0.5);
      c.drawCircle(
        o.translate(4, 5),
        76,
        ui.Paint()..color = t.deep.withValues(alpha: 0.4),
      );
      c.drawCircle(o, 76, ui.Paint()..color = seal);
      c.drawCircle(
        o,
        68,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = _white.withValues(alpha: 0.8),
      );
      _price(c, price, o, 112, _white, mix(seal, t.deep, 0.5), edge: 2);
    }
    // The set over the drink; small lines along the foot.
    final (set, small) = _setAndSmall(a);
    if (set != null) {
      final run = fitWidth(
        set,
        TypeStyle(_fontFor(set, PosterFonts.dialog), weight: 0.26),
        200,
        aspect: 1.15,
        maxDot: 3.4,
      );
      final o = const ui.Offset(340, 694);
      final box = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: o,
          width: run.width + 22,
          height: run.inkHeight + 14,
        ),
        const ui.Radius.circular(6),
      );
      c.drawRRect(box, ui.Paint()..color = t.deep);
      run.paint(c, o.dx - run.width / 2, o.dy - run.inkHeight / 2, t.pop);
    }
    if (small.isNotEmpty) {
      _smallLines(
        c,
        small,
        230,
        900 - 20 - 15.0 * small.length,
        420,
        ink,
        dot: 2,
      );
    }
    grain(c, posterRect, a.seed, amount: 0.5);
  }
}

// ------------------------------------------------------------------ set

/// The set-meal ad (the café morning set and diner menu card): a checked
/// tablecloth seen from above; a header band like an awning, its edge
/// scalloped, holding the kana and the English name; the dish and the
/// drink side by side on the cloth with a plus between them; the price
/// on a hanging tag (the set line over the price); the lines in boxes.
class FoodSet extends PosterPainter {
  const FoodSet();

  @override
  LayoutPlan get plan => const LayoutPlan(
    dishes: [ShotView(0.35, -0.7, fov: 22), ShotView(0.35, -0.62, fov: 22)],
  );

  @override
  ui.Rect get photo => posterRect;

  static const _band = 236.0;

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      // Gingham: the cloth, then stripes each way where they cross darker.
      c.drawRect(posterRect, ui.Paint()..color = t.paper);
      const s = 38.0;
      final stripe = ui.Paint()..color = t.accent.withValues(alpha: 0.38);
      for (var x = 0.0; x < 600; x += s * 2) {
        c.drawRect(ui.Rect.fromLTWH(x, 0, s, 900), stripe);
      }
      for (var y = 0.0; y < 900; y += s * 2) {
        c.drawRect(ui.Rect.fromLTWH(0, y, 600, s), stripe);
      }
      // (The weave: fine lines across the stripes.)
      final weave = ui.Paint()
        ..color = t.paper.withValues(alpha: 0.18)
        ..strokeWidth = 1;
      for (var d = -900.0; d < 600; d += 6) {
        c.drawLine(ui.Offset(d, 0), ui.Offset(d + 900, 900), weave);
      }
      vignette(c, posterRect, alpha: 0.28);
    }
    if (a.dishes.isEmpty) return;
    final drink = a.dishes.length > 1 ? a.dishes[1] : null;
    final box = drink == null
        ? const ui.Rect.fromLTRB(40, _band + 30, 560, 680)
        : const ui.Rect.fromLTRB(24, _band + 40, 384, 660);
    _plated(
      c,
      a.dishes.first,
      fitIn(a.dishes.first, box),
      t.deep,
      edge: 0,
      hard: false,
    );
    if (drink != null) {
      final dr = fitIn(
        drink,
        const ui.Rect.fromLTRB(428, _band + 70, 580, 640),
        alignY: 0.4,
      );
      _plated(c, drink, dr, t.deep, edge: 0, hard: false);
      // The plus between them.
      const o = ui.Offset(408, 470);
      c.drawCircle(
        o.translate(3, 4),
        25,
        ui.Paint()..color = t.deep.withValues(alpha: 0.4),
      );
      c.drawCircle(o, 25, ui.Paint()..color = t.accent);
      c.drawCircle(
        o,
        25,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = _white,
      );
      final plus = ui.Paint()
        ..color = _white
        ..strokeWidth = 7
        ..strokeCap = ui.StrokeCap.round;
      c.drawLine(o.translate(-11, 0), o.translate(11, 0), plus);
      c.drawLine(o.translate(0, -11), o.translate(0, 11), plus);
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    // The header: an awning band, its foot scalloped.
    final band = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(600, 0)
      ..lineTo(600, _band);
    const n = 8;
    for (var i = n; i > 0; i--) {
      final x1 = 600 / n * (i - 1);
      band.arcToPoint(
        ui.Offset(x1, _band),
        radius: const ui.Radius.circular(600 / n / 2),
      );
    }
    band.close();
    c.drawPath(
      band.shift(const ui.Offset(0, 6)),
      ui.Paint()..color = t.deep.withValues(alpha: 0.35),
    );
    c.drawPath(band, ui.Paint()..color = t.deep);
    c.drawRect(
      const ui.Rect.fromLTWH(0, 14, 600, 3),
      ui.Paint()..color = t.pop,
    );
    var y = 36.0;
    final kana = a.kana;
    if (kana.isNotEmpty && a.title.isNotEmpty) {
      final style = TypeStyle(_kanaFont(a, kana), weight: 0.2);
      var run = fitWidth(kana, style, 520, aspect: 1.1, maxDot: 9);
      // (The header holds the kana, the name and the slogan: each kept
      // to its share of it.)
      if (run.inkHeight > 76) {
        final d = run.style.dotW * 76 / run.inkHeight;
        run = TypeRun(kana, style.sized(d, d * 1.1));
      }
      outlined(
        c,
        run,
        300 - run.width / 2,
        y,
        _white,
        t.accent,
        run.style.dotW * 0.55,
      );
      y += run.inkHeight + 20;
    }
    if (a.title.isNotEmpty) {
      final id = _english(a, 'handwriting');
      final script = const {'handwriting', 'blackletter'}.contains(id);
      final text = script ? a.title : a.title.toUpperCase();
      final style = TypeStyle(
        PosterFonts.of(id),
        weight: 0.15,
        slant: script ? 0 : 0.12,
      );
      var run = fitWidth(text, style, 420, aspect: 1.1, maxDot: 5.2);
      if (run.inkHeight > 44) {
        final d = run.style.dotW * 44 / run.inkHeight;
        run = TypeRun(text, style.sized(d, d * 1.1));
      }
      run.paint(c, 300 - run.width / 2, y, t.pop);
      y += run.inkHeight + 12;
    }
    final tag = a.design.tagline.trim();
    if (tag.isNotEmpty) {
      final r = fitWidth(
        tag.toUpperCase(),
        TypeStyle(PosterFonts.small, weight: 0.08, tracking: 1.5),
        420,
        maxDot: 2.2,
      );
      final ty = math.min(y, _band - 26);
      c.drawRect(
        ui.Rect.fromLTWH(300 - r.width / 2 - 70, ty + r.inkHeight / 2, 56, 1.5),
        ui.Paint()..color = t.pop,
      );
      c.drawRect(
        ui.Rect.fromLTWH(300 + r.width / 2 + 14, ty + r.inkHeight / 2, 56, 1.5),
        ui.Paint()..color = t.pop,
      );
      r.paint(c, 300 - r.width / 2, ty, t.paper);
    }
    // The price on a hanging tag, the set line over the price.
    final (set, small) = _setAndSmall(a);
    final price = a.design.year.trim();
    if (price.isNotEmpty || set != null) {
      c.save();
      c.translate(462, 770);
      c.rotate(0.06);
      final tag = ui.Path()
        ..moveTo(-110, -62)
        ..lineTo(80, -62)
        ..lineTo(118, 0)
        ..lineTo(80, 62)
        ..lineTo(-110, 62)
        ..close();
      c.drawPath(
        tag.shift(const ui.Offset(5, 6)),
        ui.Paint()..color = t.deep.withValues(alpha: 0.4),
      );
      c.drawPath(tag, ui.Paint()..color = t.pop);
      c.drawPath(
        tag,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = t.deep,
      );
      c.drawCircle(const ui.Offset(88, 0), 7, ui.Paint()..color = t.paper);
      c.drawCircle(
        const ui.Offset(88, 0),
        7,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = t.deep,
      );
      // (Its string, up out of sight.)
      c.drawLine(
        const ui.Offset(88, -7),
        const ui.Offset(130, -140),
        ui.Paint()
          ..color = t.deep
          ..strokeWidth = 2,
      );
      var py = 0.0;
      if (set != null) {
        final run = fitWidth(
          set,
          TypeStyle(_fontFor(set, PosterFonts.dialog), weight: 0.26),
          170,
          aspect: 1.1,
          maxDot: 3.2,
        );
        final sy = price.isEmpty ? -run.inkHeight / 2 : -46.0;
        run.paint(c, -15 - run.width / 2, sy, t.deep);
        py = sy + run.inkHeight + 6;
      }
      if (price.isNotEmpty) {
        final h = set == null ? 0.0 : (62 + py) / 2 - 0;
        _price(
          c,
          price,
          ui.Offset(-15, set == null ? 0 : h + 0),
          170,
          t.accent,
          t.deep,
          maxDot: 8,
          edge: 2.5,
        );
      }
      c.restore();
    }
    // The lines in boxes along the foot, on the left.
    var by = 700.0;
    for (final l in small.take(4)) {
      final run = fitWidth(
        l,
        TypeStyle(_fontFor(l, PosterFonts.small), weight: 0.06),
        270,
        maxDot: 2,
      );
      final box = ui.Rect.fromLTWH(30, by, 300, run.inkHeight + 18);
      c.drawRect(box, ui.Paint()..color = t.paper);
      c.drawRect(
        box,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = t.deep,
      );
      run.paint(c, box.left + 14, by + 9, t.ink);
      by += box.height + 8;
    }
    grain(c, posterRect, a.seed, amount: 0.4);
  }
}
