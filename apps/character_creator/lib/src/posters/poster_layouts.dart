// The poster layouts, one per kind of poster in the owner's reference
// photos, each read for its layout, type, spacing and colour (never
// traced, no names, words or marks of theirs). A layout says which shots
// it needs (who, from where, in which pose), paints its "photo" (the part
// a film or signal look goes over) and then the poster round it. Only the
// words typed for a poster are ever drawn.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart' show Beam, CarLights, CarPose;

import 'poster_ads.dart';
import 'poster_cars.dart';
import 'poster_design.dart';
import 'poster_food.dart';
import 'poster_paint.dart';
import 'poster_shoot.dart';
import 'poster_spell.dart';
import 'poster_type.dart';

/// What a layout is painted from: the design, its colours and the shots.
class PosterArt {
  PosterArt({
    required this.design,
    this.cast = const [],
    this.cars = const [],
    this.rider,
    this.picture,
    this.products = const [],
    this.spell,
    this.dishes = const [],
    this.duo,
  }) : theme = posterTheme(design.theme);

  final PosterDesign design;
  final PosterTheme theme;

  /// The car and its driver shot together, as [LayoutPlan.duo] asked.
  final DuoCut? duo;

  /// The characters, as the layout's [LayoutPlan.cast] asked.
  final List<Cutout> cast;

  /// The cars, as [LayoutPlan.cars] asked.
  final List<Cutout> cars;
  final Cutout? rider;

  /// The products (vape wands), as [LayoutPlan.products] asked.
  final List<Cutout> products;

  /// The spell's pictures (an ad with a spell chosen).
  final SpellShot? spell;

  /// The dishes (Room Creator food), as [LayoutPlan.dishes] asked.
  final List<Cutout> dishes;

  /// A Locker picture or a backdrop, laid where the layout's own ground
  /// would be.
  final ui.Image? picture;

  String get title => design.title.trim();
  String get kana => design.shownKana;
  List<String> get lines => design.typedLines;
  int get seed => design.seed;
}

/// One character's shot: the pose it starts in and the angle.
class CastShot {
  const CastShot(this.pose, this.view);
  final String pose;
  final ShotView view;
}

/// What a layout needs shot.
class LayoutPlan {
  const LayoutPlan({
    this.cast = const [],
    this.cars = const [],
    this.rider,
    this.carLit = false,
    this.carPose,
    this.products = const [],
    this.dishes = const [],
    this.duo,
    this.setting = '',
  });

  /// A car and its driver shot together (the car layouts), and the
  /// place they are shot in if the design names none ('': nowhere, cut
  /// out).
  final DuoShot? duo;
  final String setting;

  final List<CastShot> cast;

  /// The dishes' angles (one for each dish it can show).
  final List<ShotView> dishes;

  /// The products' angles (one for each product it can show).
  final List<ShotView> products;
  final List<ShotView> cars;

  /// The rider's angle (skate layouts).
  final CastShot? rider;
  final bool carLit;

  /// The cars' doors and lights (null: shut, lit as [carLit] says).
  final CarPose? carPose;
}

/// A poster layout.
abstract class PosterPainter {
  const PosterPainter();

  LayoutPlan get plan;

  /// The part of the poster the look goes over.
  ui.Rect get photo;

  /// Paints the photo (in poster units; clipped to [photo]).
  void paintPhoto(ui.Canvas c, PosterArt a);

  /// Paints the whole poster, [shot] being the photo as painted (with its
  /// look), to be drawn at [photo].
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot);

  /// Paints the layout's sticker (what is cut out of it, in
  /// [stickerRect]); nothing for a layout that has none. An edge is cut
  /// round whatever is painted.
  void paintSticker(ui.Canvas c, PosterArt a) {}

  void drawPhoto(ui.Canvas c, ui.Image shot, {ui.Paint? paint}) =>
      c.drawImageRect(
        shot,
        ui.Rect.fromLTWH(0, 0, shot.width.toDouble(), shot.height.toDouble()),
        photo,
        paint ?? (ui.Paint()..filterQuality = ui.FilterQuality.medium),
      );
}

PosterPainter painterFor(PosterLayout l) => switch (l) {
  PosterLayout.bikeTitle => const BikeTitle(),
  PosterLayout.filmTitle => const FilmTitle(),
  PosterLayout.photoCard => const PhotoCard(),
  PosterLayout.cityPop => const CityPop(),
  PosterLayout.carMag => const CarMag(),
  PosterLayout.bandPhoto => const BandPhoto(),
  PosterLayout.squarePhoto => const SquarePhoto(),
  PosterLayout.gigFlyer => const GigFlyer(),
  PosterLayout.burst => const Burst(),
  PosterLayout.paintedDuo => const PaintedDuo(),
  PosterLayout.walkOut => const WalkOut(),
  PosterLayout.skateMag => const SkateMag(),
  PosterLayout.kraftGig => const KraftGig(),
  PosterLayout.adSplash => const AdSplash(),
  PosterLayout.adStudio => const AdStudio(),
  PosterLayout.adSpell => const AdSpell(),
  PosterLayout.adBreath => const AdBreath(),
  PosterLayout.foodBurst => const FoodBurst(),
  PosterLayout.foodTate => const FoodTate(),
  PosterLayout.foodSet => const FoodSet(),
  PosterLayout.carBonnet => const CarBonnet(),
  PosterLayout.carScene => const CarScene(),
  PosterLayout.carType => const CarType(),
};

const _white = ui.Color(0xFFFFFFFF);
const _black = ui.Color(0xFF000000);

/// Small lines: the Small font, [dot] a dot.
TypeStyle _smallType(double dot, {double weight = 0}) =>
    TypeStyle(PosterFonts.small, dotW: dot, weight: weight, smooth: dot > 1.6);

/// Draws [lines] centred on [cx] from [y] down, [gap] apart; returns the
/// last line's bottom.
double _centredLines(
  ui.Canvas c,
  List<String> lines,
  double cx,
  double y,
  TypeStyle style,
  ui.Color color, {
  double gap = 4,
  double? maxWidth,
}) {
  for (final l in lines) {
    var s = style;
    if (maxWidth != null) {
      final w = TypeRun(l, s).width;
      if (w > maxWidth) s = s.sized(s.dotW * maxWidth / w, s.h * maxWidth / w);
    }
    final r = TypeRun(l, s);
    r.paint(c, cx - r.width / 2, y, color);
    y += r.style.font.cellHeight * r.style.h * 0.82 + gap;
  }
  return y;
}

/// [title] split into lines for stacking: one word a line up to [max]
/// lines (the rest joined on the last).
List<String> _stack(String title, int max) {
  final words = title.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length <= max) return words;
  return [...words.take(max - 1), words.skip(max - 1).join(' ')];
}

// ---------------------------------------------------------------- 1

/// The big title under a vehicle (the owner's favourite), following what
/// every take on it keeps: a pale ground, a fold line down the middle; the
/// vehicle across the top in profile from a little above, front to the
/// left, filling the width, a small shadow under it; a crack running from
/// under its front down to the left edge with chips kicked round it; a
/// small figure from behind and above walking up the fold line to it; the
/// title in heavy black blocks in the lower third with its kana brushed
/// over it in the strong colour; a tiny credit block under.
class BikeTitle extends PosterPainter {
  const BikeTitle();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [CastShot('walk', ShotView(math.pi * 0.97, -0.5, fov: 22))],
    // (Its left side, front to the left, from a little above.)
    cars: [ShotView(math.pi / 2, -0.55, fov: 20)],
  );

  @override
  ui.Rect get photo => posterRect;

  static const _foot = ui.Offset(300, 548);
  static const _carBox = ui.Rect.fromLTRB(16, 46, 584, 300);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    const white = ui.Color(0xFFFFFFFF);
    final tint = mix(white, t.bottom, 0.8);
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
      c.drawRect(posterRect, ui.Paint()..color = white.withValues(alpha: 0.6));
    } else {
      // Paper white in the middle, the theme's tint creeping in at the
      // foot and round the edges.
      vertical(
        c,
        posterRect,
        [mix(white, t.top, 0.5), white, mix(white, tint, 0.5), tint],
        [0, 0.4, 0.75, 1],
      );
    }
    c.drawRect(
      posterRect,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          const ui.Offset(300, 420),
          560,
          [tint.withValues(alpha: 0), tint.withValues(alpha: 0.85)],
          [0.5, 1],
        ),
    );
    // The fold down the middle: a bright ridge with a faint shade beside
    // it; the figure walks up it.
    c.drawLine(
      const ui.Offset(299.5, 0),
      const ui.Offset(299.5, posterH),
      ui.Paint()
        ..color = mix(white, t.ink, 0.16).withValues(alpha: 0.55)
        ..strokeWidth = 1.2,
    );
    c.drawLine(
      const ui.Offset(301, 0),
      const ui.Offset(301, posterH),
      ui.Paint()
        ..color = white.withValues(alpha: 0.9)
        ..strokeWidth = 1.4,
    );
    ui.Rect? car;
    if (a.cars.isNotEmpty) {
      final cut = a.cars.first;
      final r = fitIn(cut, _carBox, alignY: 0.4);
      car = r;
      _crack(c, a, r);
      ui.Offset on(ui.Offset p) =>
          ui.Offset(r.left + p.dx * r.width, r.top + p.dy * r.height);
      // A small, soft shadow right under it.
      final fp = cut.marks['shadow'];
      if (fp != null) {
        final pts = [for (final p in fp) on(p)];
        final mid = pts.reduce((x, y) => x + y) / pts.length.toDouble();
        c.drawPath(
          ui.Path()..addPolygon([
            for (final p in pts) mid + (p - mid) * 1.04 + const ui.Offset(0, 3),
          ], true),
          ui.Paint()
            ..color = t.deep.withValues(alpha: 0.32)
            ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
        );
      } else {
        footShadow(
          c,
          ui.Offset(r.center.dx, r.bottom - 6),
          r.width * 0.85,
          alpha: 0.3,
          color: t.deep,
        );
      }
      drawCut(c, cut, r);
    }
    if (car == null) _crack(c, a, const ui.Rect.fromLTRB(16, 120, 584, 300));
    if (a.cast.isNotEmpty) {
      final fig = a.cast.first;
      footShadow(c, _foot.translate(0, -2), 74, alpha: 0.2, color: t.deep);
      drawCut(c, fig, placeAt(fig, _foot, 232));
    }
  }

  /// A thin ragged crack from under the vehicle's front ([car]: where it
  /// is drawn) down and left to the edge, a few hairline branches off it
  /// and chips of ground scattered round.
  void _crack(ui.Canvas c, PosterArt a, ui.Rect car) {
    final rnd = math.Random(a.seed * 7 + 1);
    final col = mix(const ui.Color(0xFFFFFFFF), a.theme.deep, 0.62);
    final start = ui.Offset(
      car.left + car.width * 0.17,
      car.bottom - car.height * 0.05,
    );
    final end = ui.Offset(-4, start.dy + 330 + rnd.nextDouble() * 40);
    // (Short jagged legs: each turns a little off the line's way.)
    final pts = <ui.Offset>[start];
    const legs = 34;
    for (var i = 1; i <= legs; i++) {
      final s = i / legs;
      final base = ui.Offset.lerp(start, end, s)!;
      final side = (rnd.nextDouble() - 0.5) * 9 * (0.4 + s);
      pts.add(base.translate(side * 0.8, side * 0.45));
    }
    final line = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.miter
      ..color = col;
    // The crack thins out as it runs away from the vehicle.
    for (var i = 0; i + 1 < pts.length; i++) {
      line.strokeWidth = 2.0 - 1.2 * i / pts.length;
      c.drawLine(pts[i], pts[i + 1], line);
    }
    // Its lit lip.
    final lip = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const ui.Color(0xFFFFFFFF).withValues(alpha: 0.9);
    c.drawPath(
      ui.Path()
        ..addPolygon([for (final p in pts) p.translate(1.4, 1.2)], false),
      lip,
    );
    // Hairline branches.
    final hair = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = col.withValues(alpha: 0.8);
    for (var b = 0; b < 7; b++) {
      var q = pts[2 + rnd.nextInt(pts.length - 4)];
      final path = ui.Path()..moveTo(q.dx, q.dy);
      final ang = (rnd.nextBool() ? 0.9 : 3.4) + (rnd.nextDouble() - 0.5);
      for (var k = 0; k < 3 + rnd.nextInt(4); k++) {
        q = q.translate(
          math.cos(ang + (rnd.nextDouble() - 0.5) * 1.2) * 5,
          math.sin(ang + (rnd.nextDouble() - 0.5) * 1.2) * 5,
        );
        path.lineTo(q.dx, q.dy);
      }
      c.drawPath(path, hair);
    }
    // Chips of ground: most round where it starts, a few along it.
    final chip = ui.Paint()..color = col;
    for (var i = 0; i < 40; i++) {
      final near = i < 22;
      final o = near
          ? start.translate(
              (rnd.nextDouble() - 0.6) * 70,
              (rnd.nextDouble() - 0.2) * 40,
            )
          : pts[rnd.nextInt(pts.length)].translate(
              (rnd.nextDouble() - 0.5) * 24,
              (rnd.nextDouble() - 0.5) * 14,
            );
      final s = 0.8 + rnd.nextDouble() * (near ? 2.6 : 1.6);
      final turn = rnd.nextDouble() * math.pi;
      ui.Offset v(double r, double a) =>
          o + ui.Offset(math.cos(turn + a) * r, math.sin(turn + a) * r);
      c.drawPath(
        ui.Path()
          ..addPolygon([v(s, 0), v(s * 0.7, 2.1), v(s * 0.9, 4.0)], true),
        chip,
      );
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    var y = 600.0;
    if (a.title.isNotEmpty) {
      // Heavy black blocks: whole dots, hard edges.
      final title = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(PosterFonts.block, tracking: 1, smooth: false),
        a.title.length <= 3 ? 300 : 470,
        aspect: 1.45,
        maxDot: 14,
        whole: true,
      );
      const top = 600.0;
      final black = mix(t.deep, const ui.Color(0xFF000000), 0.7);
      title.paint(c, (300 - title.width / 2).roundToDouble(), top, black);
      y = top + title.inkHeight;
      // The kana brushed over it in the strong colour, a little taller
      // than the blocks so it spills over them.
      if (a.kana.isNotEmpty && a.kana != a.title) {
        final kana = fitWidth(
          a.kana,
          TypeStyle(PosterFonts.dialog, tracking: 1.5, smooth: false),
          math.min(450, title.width * 0.95),
          aspect: 1.4,
          maxDot: 18,
        );
        final ky = top + title.inkHeight / 2 - kana.inkHeight / 2;
        paintBrushed(
          c,
          kana,
          300 - kana.width / 2,
          ky,
          t.accent,
          seed: a.seed + 3,
          weight: 2.1,
        );
        y = math.max(y, ky + kana.inkHeight);
      }
    }
    // The credit block: small, centred, close under the title; anything
    // past four lines goes in the tiny line at the foot.
    final lines = a.lines;
    _centredLines(
      c,
      lines.take(4).toList(),
      300,
      y + 22,
      _smallType(1.55, weight: 0.08),
      t.deep,
      gap: 5,
      maxWidth: 300,
    );
    if (lines.length > 4) {
      _centredLines(
        c,
        [lines.skip(4).join('   ')],
        300,
        872,
        _smallType(0.9),
        t.deep,
        maxWidth: 560,
      );
    }
    if (a.design.year.isNotEmpty) {
      paintLeft(c, a.design.year, _smallType(0.9), 20, 880, t.deep);
    }
    grain(c, posterRect, a.seed, amount: 0.7);
  }
}

// ---------------------------------------------------------------- 2

/// The film poster: the title stacked big across the top in a bright ink
/// with a hard shadow, one figure leaning out at the viewer from a strong
/// colour, the whole print worn (scratches, rubbed edges, folds).
class FilmTitle extends PosterPainter {
  const FilmTitle();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [CastShot('lean', ShotView(0.25, -0.42, fov: 26))],
  );

  @override
  ui.Rect get photo => posterRect;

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
            const ui.Offset(300, 560),
            620,
            [mix(t.accent, t.pop, 0.25), t.accent, mix(t.accent, t.deep, 0.55)],
            [0, 0.5, 1],
          ),
      );
    }
    if (a.cast.isNotEmpty) {
      final fig = a.cast.first;
      // Big, lit hard from below and toned to the print's colour, its
      // legs off the bottom.
      final r = placeAt(fig, const ui.Offset(300, 1180), 980, real: false);
      footShadow(c, const ui.Offset(300, 890), 520, alpha: 0.35);
      drawCut(c, fig, r, paint: tinted(t.accent, 0.22));
    }
    vignette(c, posterRect, alpha: 0.5);
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    if (a.title.isNotEmpty) {
      var y = 34.0;
      final stack = _stack(a.title.toUpperCase(), 3);
      for (final w in stack) {
        final run = fitWidth(
          w,
          TypeStyle(PosterFonts.block, weight: 0.16, tracking: 0.3),
          w.length <= 3 ? 300 : 500,
          aspect: 1.35,
          maxDot: 16,
        );
        outlined(
          c,
          run,
          300 - run.width / 2,
          y,
          t.pop,
          t.deep,
          2.2,
          shadow: const ui.Offset(5, 6),
          shadowColor: t.deep.withValues(alpha: 0.85),
        );
        y += run.inkHeight + 10;
      }
    }
    final tag = a.design.tagline.trim();
    final small = [if (tag.isNotEmpty) tag, ...a.lines];
    _centredLines(
      c,
      small,
      300,
      860 - small.length * 13,
      _smallType(1.3, weight: 0.05),
      t.pop,
      gap: 3,
      maxWidth: 540,
    );
    printWear(c, posterRect, a.seed, paper: t.paper, amount: 1.2);
    creases(c, posterRect, alpha: 0.16);
    grain(c, posterRect, a.seed, amount: 1.6);
  }
}

// ---------------------------------------------------------------- 3

/// The minimal photo card: a group "photo" (flash-lit, a warm room with
/// curtains, a table edge in front) on an off-white card; under it the
/// title in condensed bold with the year beside it, then a few small
/// lines, left-aligned.
class PhotoCard extends PosterPainter {
  const PhotoCard();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [
      CastShot('think', ShotView(0.35, -0.12, fov: 24)),
      CastShot('stand', ShotView(0.1, -0.12, fov: 24)),
      CastShot('shrug', ShotView(-0.3, -0.12, fov: 24)),
    ],
  );

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(38, 38, 562, 540);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final r = photo;
    if (a.picture != null) {
      drawCover(c, a.picture!, r);
    } else {
      // A warm wall hung with curtains: soft folds of light and shade.
      vertical(c, r, [
        mix(t.paper, t.accent, 0.18),
        mix(t.paper, t.deep, 0.45),
      ]);
      final rnd = math.Random(a.seed);
      var x = r.left;
      while (x < r.right) {
        final w = 10 + rnd.nextDouble() * 18;
        c.drawRect(
          ui.Rect.fromLTWH(x, r.top, w, r.height),
          ui.Paint()
            ..shader = ui.Gradient.linear(
              ui.Offset(x, 0),
              ui.Offset(x + w, 0),
              [
                const ui.Color(0x00000000),
                ui.Color.fromRGBO(0, 0, 0, 0.10 + rnd.nextDouble() * 0.12),
                const ui.Color(0x00000000),
              ],
              [0, 0.5, 1],
            ),
        );
        x += w;
      }
      // Darker drapes at each side.
      for (final side in [r.left, r.right - 70]) {
        c.drawRect(
          ui.Rect.fromLTWH(side, r.top, 70, r.height),
          ui.Paint()
            ..color = mix(t.deep, t.accent, 0.25).withValues(alpha: 0.55),
        );
      }
    }
    // The group, the middle one a step back.
    final n = a.cast.length;
    const xs = [
      [0.5],
      [0.36, 0.64],
      [0.24, 0.52, 0.78],
    ];
    for (final i in _order(n)) {
      final fx = r.left + r.width * xs[n - 1][i];
      final back = n == 3 && i == 1;
      final fig = a.cast[i];
      final rr = placeAt(
        fig,
        ui.Offset(fx, r.bottom + (back ? -30 : 70)),
        back ? 360 : 400,
      );
      drawCut(c, fig, rr);
    }
    // The table's edge in front of them, a shine along it.
    final table = ui.Rect.fromLTRB(r.left, r.bottom - 88, r.right, r.bottom);
    vertical(c, table, [mix(t.deep, t.accent, 0.3), t.deep]);
    c.drawRect(
      ui.Rect.fromLTWH(table.left, table.top, table.width, 2),
      ui.Paint()..color = _white.withValues(alpha: 0.35),
    );
    // Flash: bright in the middle, falling off to the corners.
    c.drawRect(
      r,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          r.center,
          r.width * 0.7,
          [
            _white.withValues(alpha: 0.10),
            const ui.Color(0x00FFFFFF),
            _black.withValues(alpha: 0.32),
          ],
          [0, 0.55, 1],
        ),
    );
  }

  /// The back one drawn first.
  List<int> _order(int n) => n == 3 ? [1, 0, 2] : List.generate(n, (i) => i);

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    paper(c, posterRect, t.paper, a.seed, fibres: 0.4);
    drawPhoto(c, shot);
    var y = 566.0;
    if (a.title.isNotEmpty) {
      final title = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(PosterFonts.tall, weight: 0.42, tracking: 0.5),
        380,
        aspect: 1.55,
        maxDot: 4.2,
      );
      title.paint(c, 40, y, t.deep);
      if (a.design.year.isNotEmpty) {
        final yr = TypeRun(
          a.design.year,
          TypeStyle(
            PosterFonts.tall,
            dotW: title.style.dotW * 0.6,
            dotH: title.style.h * 0.55,
          ),
        );
        yr.paint(
          c,
          40 + title.width + 10,
          y + title.inkHeight - yr.inkHeight,
          t.deep,
        );
      }
      y += title.inkHeight + 22;
    }
    for (final l in a.lines) {
      paintLeft(c, l, _smallType(1.35), 40, y, t.deep);
      y += 22;
    }
    if (a.design.tagline.trim().isNotEmpty) {
      paintLeft(
        c,
        a.design.tagline.trim(),
        _smallType(1.35),
        40,
        y + 12,
        t.deep,
      );
    }
    grain(c, posterRect, a.seed, amount: 0.5);
  }
}

// ---------------------------------------------------------------- 4

/// The city-pop print: a black frame round an off-white sheet, the kana
/// title heavy across the top, a thin rule and a row of small typed lines
/// between little ticks, then the framed scene: a figure at a railing
/// over a city at dusk (or, with nobody cast, a car on a night road).
class CityPop extends PosterPainter {
  const CityPop();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [CastShot('stand', ShotView(math.pi + 0.15, -0.05, fov: 24))],
    // (Both cars drive straight up the left lane, as on a Japanese road: the
    // near one seen a little from its right, the far one from behind; tail
    // lamps on.)
    cars: [
      ShotView(math.pi + 0.2, -0.04, fov: 24),
      ShotView(math.pi + 0.02, -0.04, fov: 24),
    ],
    carPose: CarPose({}, CarLights(beam: Beam.low, brake: true)),
  );

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(56, 196, 544, 842);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final r = photo;
    final dusk = a.cast.isNotEmpty;
    if (a.picture != null) {
      drawCover(c, a.picture!, r);
    } else if (dusk) {
      final hz = r.top + r.height * 0.6;
      vertical(
        c,
        ui.Rect.fromLTRB(r.left, r.top, r.right, hz),
        [
          mix(mix(t.deep, t.accent, 0.35), const ui.Color(0xFF2A2C6A), 0.5),
          mix(mix(t.accent, t.pop, 0.35), const ui.Color(0xFFE8706A), 0.5),
          mix(mix(t.pop, _white, 0.45), const ui.Color(0xFFFFC890), 0.5),
        ],
        [0, 0.55, 1],
      );
      // Soft cloud bands lit from below.
      for (var i = 0; i < 4; i++) {
        c.drawRect(
          ui.Rect.fromLTWH(r.left, r.top + 40 + i * 46.0, r.width, 7),
          ui.Paint()
            ..color = mix(t.pop, _white, 0.3).withValues(alpha: 0.22)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
        );
      }
      // The city: far rows hazy, near rows dark with lit windows.
      skyline(
        c,
        r,
        hz + 6,
        60,
        mix(t.deep, t.accent, 0.45),
        t.pop,
        a.seed,
        windows: 0.4,
      );
      c.drawRect(
        ui.Rect.fromLTRB(r.left, hz + 4, r.right, r.bottom),
        ui.Paint()..color = mix(t.deep, t.accent, 0.2),
      );
      final rnd = math.Random(a.seed + 9);
      final lit = ui.Paint();
      for (var i = 0; i < 900; i++) {
        final y = hz + 8 + math.pow(rnd.nextDouble(), 1.4) * (r.bottom - hz);
        lit.color = mix(
          t.pop,
          _white,
          rnd.nextDouble() * 0.5,
        ).withValues(alpha: 0.3 + rnd.nextDouble() * 0.6);
        c.drawRect(
          ui.Rect.fromLTWH(
            r.left + rnd.nextDouble() * r.width,
            y.toDouble(),
            1.6,
            1.4,
          ),
          lit,
        );
      }
      // Wires sagging across the sky.
      final wire = ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = t.deep.withValues(alpha: 0.7);
      for (var i = 0; i < 4; i++) {
        final y0 = r.top + 120 + i * 34.0;
        c.drawPath(
          ui.Path()
            ..moveTo(r.left, y0)
            ..quadraticBezierTo(r.center.dx, y0 + 26, r.right, y0 - 10),
          wire,
        );
      }
      // The figure, then the railing in front of its legs.
      final fig = a.cast.first;
      final foot = ui.Offset(r.center.dx + 10, r.bottom + 30);
      drawCut(
        c,
        fig,
        placeAt(fig, foot, 400),
        paint: tinted(t.deep, 0.35, light: 0.8),
      );
      final rail = ui.Paint()..color = t.deep;
      final ry = r.bottom - 170;
      c.drawRect(ui.Rect.fromLTRB(r.left + 30, ry, r.right - 10, ry + 6), rail);
      c.drawRect(
        ui.Rect.fromLTRB(r.left + 30, ry + 62, r.right - 10, ry + 66),
        rail,
      );
      for (final x in [
        r.left + 34,
        r.left + 210.0,
        r.right - 120,
        r.right - 30,
      ]) {
        c.drawRect(ui.Rect.fromLTWH(x, ry, 6, r.bottom - ry), rail);
      }
    } else {
      _nightRoad(c, a, r);
    }
  }

  /// The night road: a deep blue sky full of stars burning down to a
  /// pink glow behind the city, a road running off toward it under
  /// sodium lamps, palms black against the sky, the car driving away in
  /// the near lane, its tail lamps glowing and shining on the road, and
  /// another car's lamps far ahead.
  void _nightRoad(ui.Canvas c, PosterArt a, ui.Rect r) {
    final rnd = math.Random(a.seed + 2);
    final hz = r.top + r.height * 0.72;
    final vp = ui.Offset(r.left + r.width * 0.62, hz);
    const navy = ui.Color(0xFF0A1230);
    const sodium = ui.Color(0xFFFFC27A);
    const tail = ui.Color(0xFFFF4A2E);
    vertical(
      c,
      ui.Rect.fromLTRB(r.left, r.top, r.right, hz),
      [
        mix(navy, a.theme.deep, 0.3),
        const ui.Color(0xFF15295C),
        const ui.Color(0xFF24477E),
        const ui.Color(0xFF3A6496),
        const ui.Color(0xFFB87A8E),
        const ui.Color(0xFFF2A070),
      ],
      [0, 0.36, 0.68, 0.86, 0.95, 1],
    );
    // The faint band of the galaxy across the sky.
    c.save();
    c.translate(r.left + r.width * 0.5, r.top + r.height * 0.22);
    c.rotate(-0.42);
    c.drawOval(
      ui.Rect.fromCenter(center: ui.Offset.zero, width: 700, height: 90),
      ui.Paint()
        ..color = const ui.Color(0xFF6A8AC8).withValues(alpha: 0.16)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 26),
    );
    final dust = ui.Paint();
    for (var i = 0; i < 700; i++) {
      final g = (rnd.nextDouble() + rnd.nextDouble() + rnd.nextDouble()) / 3;
      dust.color = const ui.Color(0xFFDCE6FF)
          .withValues(alpha: 0.15 + rnd.nextDouble() * 0.35);
      c.drawCircle(
        ui.Offset((rnd.nextDouble() - 0.5) * 700, (g - 0.5) * 110),
        0.35 + rnd.nextDouble() * 0.4,
        dust,
      );
    }
    c.restore();
    // Stars: many small, thinning toward the glow, a few big ones with
    // a glint, and two falling.
    final s = ui.Paint();
    for (var i = 0; i < 320; i++) {
      final y = r.top + math.pow(rnd.nextDouble(), 1.3) * (hz - r.top) * 0.86;
      s.color = const ui.Color(0xFFFFFFFF)
          .withValues(alpha: 0.35 + rnd.nextDouble() * 0.65);
      c.drawCircle(
        ui.Offset(r.left + rnd.nextDouble() * r.width, y),
        0.45 + math.pow(rnd.nextDouble(), 5) * 1.4,
        s,
      );
    }
    for (var i = 0; i < 11; i++) {
      final p = ui.Offset(
        r.left + 20 + rnd.nextDouble() * (r.width - 40),
        r.top + 14 + rnd.nextDouble() * (hz - r.top) * 0.6,
      );
      final big = 1.2 + rnd.nextDouble() * 1.6;
      final warm = rnd.nextDouble() < 0.3;
      final col = warm
          ? const ui.Color(0xFFFFE6B0)
          : const ui.Color(0xFFE6F0FF);
      c.drawCircle(
        p,
        big * 5,
        ui.Paint()
          ..color = col.withValues(alpha: 0.28)
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, big * 3),
      );
      final glint = ui.Paint()
        ..color = col.withValues(alpha: 0.85)
        ..strokeWidth = 0.7;
      c.drawLine(p.translate(-big * 5, 0), p.translate(big * 5, 0), glint);
      c.drawLine(p.translate(0, -big * 5), p.translate(0, big * 5), glint);
      c.drawCircle(p, big, ui.Paint()..color = col);
    }
    for (final (x, y, len) in [
      (r.left + r.width * 0.2, r.top + 40.0, 120.0),
      (r.left + r.width * 0.62, r.top + 96.0, 70.0),
    ]) {
      final from = ui.Offset(x, y), to = ui.Offset(x + len, y + len * 0.22);
      c.drawLine(
        from,
        to,
        ui.Paint()
          ..strokeWidth = 1.1
          ..shader = ui.Gradient.linear(from, to, [
            const ui.Color(0x00FFFFFF),
            const ui.Color(0xEEFFFFFF),
          ]),
      );
    }
    // Low clouds over the city, lit pink from below.
    for (var i = 0; i < 6; i++) {
      final cx = r.left + rnd.nextDouble() * r.width;
      final cy = hz - 40 - rnd.nextDouble() * 70;
      final w = 40 + rnd.nextDouble() * 80;
      c.drawOval(
        ui.Rect.fromCenter(center: ui.Offset(cx, cy), width: w, height: 9),
        ui.Paint()
          ..color = const ui.Color(0xFF1C2A58).withValues(alpha: 0.45)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3.5),
      );
      c.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy + 3.5),
          width: w * 0.8,
          height: 3,
        ),
        ui.Paint()
          ..color = const ui.Color(0xFFE88A8A).withValues(alpha: 0.4)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 1.5),
      );
    }
    // The city: a hazy far row, the glow behind it, then towers with lit
    // windows floor by floor, a palm before them.
    _city(c, r, hz, a.seed);
    // The ground: our road running off to the city, a median with its
    // rail and lamps on the left, the other carriageway beyond it, low
    // verges of grass and clipped bushes either side.
    const verge = ui.Color(0xFF10223A);
    c.drawRect(
      ui.Rect.fromLTRB(r.left, hz, r.right, r.bottom),
      ui.Paint()..color = verge,
    );
    ui.Offset along(ui.Offset foot, double k) => ui.Offset.lerp(vp, foot, k)!;
    final roadL = ui.Offset(r.left + r.width * 0.02, r.bottom);
    final roadR = ui.Offset(r.right + r.width * 0.55, r.bottom);
    final medL = ui.Offset(r.left - r.width * 0.12, r.bottom);
    final farL = ui.Offset(r.left - r.width * 0.9, r.bottom);
    final farLL = ui.Offset(r.left - r.width * 1.5, r.bottom);
    ui.Path wedge(ui.Offset a, ui.Offset b) =>
        ui.Path()..addPolygon([vp, vp, b, a], true);
    final asphalt = ui.Paint()
      ..shader = ui.Gradient.linear(
        vp,
        ui.Offset(vp.dx, r.bottom),
        const [
          ui.Color(0xFF55608A),
          ui.Color(0xFF353E62),
          ui.Color(0xFF242B46),
        ],
        [0, 0.35, 1],
      );
    // (The other carriageway, a sliver beyond the median.)
    c.drawPath(wedge(farLL, farL), asphalt);
    c.drawPath(wedge(roadL, roadR), asphalt);
    // Texture on the tarmac: specks, patches, a shine down the lane.
    final rnd2 = math.Random(a.seed + 31);
    c.save();
    c.clipPath(wedge(roadL, roadR));
    final speck = ui.Paint();
    for (var i = 0; i < 1600; i++) {
      final k = math.pow(rnd2.nextDouble(), 0.7).toDouble();
      final p = ui.Offset.lerp(
        along(roadL, k),
        along(roadR, k),
        rnd2.nextDouble(),
      )!;
      speck.color =
          (rnd2.nextBool()
                  ? const ui.Color(0xFF8A94BC)
                  : const ui.Color(0xFF14182C))
              .withValues(alpha: 0.35);
      c.drawRect(ui.Rect.fromLTWH(p.dx, p.dy, 0.4 + k, 0.4 + k * 0.5), speck);
    }
    c.restore();
    // The median: a kerb, a strip of grass, a low rail.
    c.drawPath(
      wedge(medL, roadL),
      ui.Paint()..color = const ui.Color(0xFF1A2E3E),
    );
    c.drawPath(
      wedge(farL, medL),
      ui.Paint()..color = const ui.Color(0xFF14283A),
    );
    _grass(c, (k) => (along(farL, k), along(roadL, k)), a.seed + 5, 700);
    final edge = ui.Paint()
      ..color = const ui.Color(0xFFD8D4C4).withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    c.drawLine(along(roadL, 0.01), along(roadL, 1), edge);
    c.drawLine(along(roadR, 0.01), along(roadR, 1), edge);
    final mid = ui.Offset(r.left + r.width * 0.72, r.bottom);
    for (var i = 0; i < 11; i++) {
      final k0 = math.pow(i / 11, 1.7).toDouble();
      final k1 = math.pow((i + 0.45) / 11, 1.7).toDouble();
      c.drawLine(
        along(mid, k0),
        along(mid, k1),
        ui.Paint()
          ..color = const ui.Color(0xFFE8E0C8).withValues(alpha: 0.75)
          ..strokeWidth = 0.6 + k1 * 3.4,
      );
    }
    final railFoot = ui.Offset(r.left - r.width * 0.06, r.bottom - 28);
    final rail = ui.Paint()
      ..color = const ui.Color(0xFF9AA4C4).withValues(alpha: 0.8)
      ..strokeWidth = 1.1;
    c.drawLine(vp.translate(-2, -1), railFoot, rail);
    for (var i = 1; i < 16; i++) {
      final k = math.pow(i / 16, 1.6).toDouble();
      final p = ui.Offset.lerp(vp.translate(-2, -1), railFoot, k)!;
      c.drawLine(p, p.translate(0, 2 + k * 18), rail..strokeWidth = 0.5 + k);
    }
    // The right verge: grass and a row of clipped bushes going away.
    final vergeR = ui.Offset(r.right + r.width * 1.6, r.bottom);
    _grass(c, (k) => (along(roadR, k), along(vergeR, k)), a.seed + 9, 500);
    final bush = math.Random(a.seed + 13);
    for (var i = 30; i >= 0; i--) {
      final k = math.pow(i / 30, 1.5).toDouble() * 1.1 + 0.02;
      final p = along(ui.Offset(r.right + r.width * 0.95, r.bottom), k);
      final w = 70 * k + 2;
      c.drawOval(
        ui.Rect.fromCenter(
          center: p.translate(0, -w * 0.18),
          width: w,
          height: w * 0.5,
        ),
        ui.Paint()..color = const ui.Color(0xFF0C1A30),
      );
      for (var j = 0; j < 5; j++) {
        c.drawCircle(
          p.translate(
            (bush.nextDouble() - 0.5) * w * 0.7,
            -w * (0.28 + bush.nextDouble() * 0.12),
          ),
          w * 0.08 + 0.3,
          ui.Paint()..color = const ui.Color(0xFF2A4A5E).withValues(alpha: 0.8),
        );
      }
    }
    // Far side: a dark hedge row along the far carriageway.
    for (var i = 26; i >= 0; i--) {
      final k = math.pow(i / 26, 1.5).toDouble() * 0.9 + 0.02;
      final p = along(ui.Offset(r.left - r.width * 1.1, r.bottom), k);
      final w = 90 * k + 2;
      c.drawOval(
        ui.Rect.fromCenter(
          center: p.translate(0, -w * 0.2),
          width: w * 1.2,
          height: w * 0.55,
        ),
        ui.Paint()..color = const ui.Color(0xFF0A1628),
      );
    }
    // Lamps in the median: tall poles, two arms out over both roads, warm
    // heads, a pool of light under each.
    for (final k in [0.1, 0.2, 0.38, 0.72]) {
      final base = ui.Offset.lerp(vp.translate(-2, -1), railFoot, k)!;
      final h = 26 + k * 440;
      final top = base.translate(0, -h);
      final pole = ui.Paint()
        ..color = const ui.Color(0xFF0A1024)
        ..strokeWidth = 0.8 + k * 4
        ..style = ui.PaintingStyle.stroke;
      c.drawLine(base, top, pole);
      for (final side in [1.0, -1.0]) {
        final head = top.translate(side * h * 0.2, h * 0.04);
        c.drawPath(
          ui.Path()
            ..moveTo(top.dx, top.dy + h * 0.05)
            ..quadraticBezierTo(
              top.dx + side * h * 0.08,
              top.dy - h * 0.03,
              head.dx,
              head.dy,
            ),
          pole,
        );
        final pool = ui.Offset(head.dx, base.dy + h * 0.04);
        c.drawOval(
          ui.Rect.fromCenter(center: pool, width: h * 0.8, height: h * 0.14),
          ui.Paint()
            ..color = sodium.withValues(alpha: 0.16)
            ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, h * 0.06),
        );
        c.drawCircle(
          head,
          h * 0.12,
          ui.Paint()
            ..color = sodium.withValues(alpha: 0.35)
            ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, h * 0.06),
        );
        c.drawOval(
          ui.Rect.fromCenter(
            center: head,
            width: 3 + h * 0.05,
            height: 1.4 + h * 0.015,
          ),
          ui.Paint()..color = const ui.Color(0xFFFFF0D0),
        );
      }
    }
    // Palms: a tall stand on the left, one before the city, one at the
    // right edge.
    const leaf = ui.Color(0xFF070C1E);
    for (final (x, base, h, lean) in [
      (r.left + 6, hz + 46, 360.0, 0.08),
      (r.left + 58, hz + 24, 290.0, -0.05),
      (r.left + 100, hz + 12, 200.0, 0.1),
      (r.left + r.width * 0.7, hz + 2, 96.0, -0.04),
      (r.right - 14, hz + 30, 250.0, -0.1),
    ]) {
      _palm(c, ui.Offset(x, base), h, leaf, lean, a.seed + x.round());
    }
    // A car far ahead in our lane, its tail lamps two red sparks.
    if (a.cars.length > 1) {
      final far = a.cars[1];
      final p = along(ui.Offset(r.left + r.width * 0.37, r.bottom), 0.1);
      const w = 22.0;
      final fr = ui.Rect.fromLTWH(
        p.dx - w / 2,
        p.dy - w / far.aspect,
        w,
        w / far.aspect,
      );
      drawCut(c, far, fr, paint: tinted(navy, 0.6, light: 0.5));
      _glow(c, far, fr, tail, 0.6);
    }
    // The car, driving away in our lane.
    if (a.cars.isNotEmpty) {
      final car = a.cars.first;
      final w = r.width * 0.52;
      final h = w / car.aspect;
      final cr = ui.Rect.fromLTWH(
        r.left + r.width * 0.06,
        r.bottom - 22 - h,
        w,
        h,
      );
      final fp = car.marks['shadow'];
      if (fp != null) {
        final pts = [
          for (final p in fp)
            ui.Offset(cr.left + p.dx * cr.width, cr.top + p.dy * cr.height),
        ];
        c.drawPath(
          ui.Path()..addPolygon(pts, true),
          ui.Paint()
            ..color = const ui.Color(0xFF05081A).withValues(alpha: 0.7)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6),
        );
      }
      // (Lit from the lamps above: cool below, warm along the top.)
      c.saveLayer(cr.inflate(2), ui.Paint());
      drawCut(c, car, cr, paint: tinted(navy, 0.38, light: 0.8));
      c.drawRect(
        cr,
        ui.Paint()
          ..blendMode = ui.BlendMode.srcATop
          ..shader = ui.Gradient.linear(cr.topCenter, cr.bottomCenter, [
            sodium.withValues(alpha: 0.22),
            sodium.withValues(alpha: 0),
          ]),
      );
      c.restore();
      // The tail lamps' glow, and their red shine down the road.
      final lamps = car.marks['lamps'] ?? const [];
      if (lamps.isNotEmpty) {
        final shine = ui.Paint()
          ..color = tail.withValues(alpha: 0.05)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3);
        for (final l in lamps.take(400)) {
          final p = ui.Offset(
            cr.left + l.dx * cr.width,
            cr.top + l.dy * cr.height,
          );
          c.drawRect(
            ui.Rect.fromLTRB(p.dx - 1.5, cr.bottom - 6, p.dx + 1.5, r.bottom),
            shine,
          );
        }
      }
      _glow(c, car, cr, tail, 3.2);
    }
    // The print's soft dark corners.
    vignette(c, r, alpha: 0.32);
  }

  /// The city behind the road: a pale far row lost in the haze, the pink
  /// glow over the horizon, then towers, each lit on one face and shaded
  /// on the other, stepped back near the top, its windows a grid of
  /// floors (some offices bright all over, others nearly dark), lit
  /// crowns and masts with red lamps; mist round their feet.
  void _city(ui.Canvas c, ui.Rect r, double hz, int seed) {
    final rnd = math.Random(seed + 41);
    c.save();
    c.clipRect(ui.Rect.fromLTRB(r.left, r.top, r.right, hz + 1));
    // (The farthest row: low, pale, a few dim windows.)
    var x = r.left - 6;
    while (x < r.right) {
      final w = 6 + rnd.nextDouble() * 16;
      final h = 8 + math.pow(rnd.nextDouble(), 1.5) * 34.0;
      c.drawRect(
        ui.Rect.fromLTWH(x, hz - h, w, h),
        ui.Paint()..color = const ui.Color(0xFF5E6A98),
      );
      for (var wy = hz - h + 2; wy < hz - 2; wy += 3) {
        for (var wx = x + 1.5; wx < x + w - 1.5; wx += 2.5) {
          if (rnd.nextDouble() < 0.12) {
            c.drawRect(
              ui.Rect.fromLTWH(wx, wy, 1, 1),
              ui.Paint()
                ..color = const ui.Color(0xFFFFE6C0).withValues(alpha: 0.5),
            );
          }
        }
      }
      x += w;
    }
    c.drawRect(
      ui.Rect.fromLTRB(r.left, hz - 44, r.right, hz + 2),
      ui.Paint()
        ..shader = ui.Gradient.linear(ui.Offset(0, hz - 44), ui.Offset(0, hz), [
          const ui.Color(0x00F0907A),
          const ui.Color(0xFFF0907A).withValues(alpha: 0.5),
        ]),
    );
    // (The towers, two rows: the farther hazier, the nearer darker.)
    for (final (row, tone, shade, maxH, haze) in [
      (0, const ui.Color(0xFF3A4878), const ui.Color(0xFF2C3866), 96.0, 0.3),
      (1, const ui.Color(0xFF222C58), const ui.Color(0xFF161E44), 128.0, 0.0),
    ]) {
      x = r.left - 10 + row * 7;
      while (x < r.right) {
        // (Taller toward the middle right, where the road runs in.)
        final mid = 1 - ((x - (r.left + r.width * 0.62)) / r.width).abs();
        final w = 13 + rnd.nextDouble() * 24;
        final h =
            maxH *
            (0.25 + math.pow(rnd.nextDouble(), 1.4) * 0.75) *
            (0.55 + mid * 0.5);
        if (rnd.nextDouble() < 0.18 + row * 0.1) {
          x += w * 0.6;
          continue;
        }
        final body = ui.Rect.fromLTWH(x, hz - h, w, h + 1);
        final lit = ui.Paint()..color = tone;
        final dark = ui.Paint()..color = shade;
        // A step back near the top on some, a crown on others.
        final step = rnd.nextDouble() < 0.4;
        final topH = step ? h * (0.12 + rnd.nextDouble() * 0.12) : 0.0;
        final inset = step ? w * 0.2 : 0.0;
        c.drawRect(
          ui.Rect.fromLTRB(body.left, body.top + topH, body.right, body.bottom),
          lit,
        );
        if (step) {
          c.drawRect(
            ui.Rect.fromLTRB(
              body.left + inset,
              body.top,
              body.right - inset,
              body.top + topH,
            ),
            lit,
          );
        }
        // The shaded face: the right third.
        final sx = body.left + w * 0.66;
        c.drawRect(
          ui.Rect.fromLTRB(sx, body.top + topH, body.right, body.bottom),
          dark,
        );
        if (step) {
          c.drawRect(
            ui.Rect.fromLTRB(
              math.max(sx, body.left + inset),
              body.top,
              body.right - inset,
              body.top + topH,
            ),
            dark,
          );
        }
        // Windows: rows of floors in columns, each building its own
        // mood.
        final busy = math.pow(rnd.nextDouble(), 0.8).toDouble() * 0.75;
        final warm = rnd.nextDouble() < 0.65;
        final col = warm
            ? const ui.Color(0xFFFFD9A0)
            : const ui.Color(0xFFE4F0FF);
        final floor = 2.6 + rnd.nextDouble() * 0.8;
        final cols = math.max(2, (w / 3.2).floor());
        final cw = (w - 3) / cols;
        // (Whole floors lit together now and then.)
        for (var fy = body.top + topH + 3; fy < body.bottom - 3; fy += floor) {
          final allOn = rnd.nextDouble() < 0.08;
          for (var i = 0; i < cols; i++) {
            if (!allOn && rnd.nextDouble() > busy) continue;
            final wx = body.left + 1.5 + i * cw;
            final inShade = wx > sx;
            c.drawRect(
              ui.Rect.fromLTWH(wx, fy, math.max(0.8, cw * 0.55), 1.2),
              ui.Paint()
                ..color = col.withValues(
                  alpha: (inShade ? 0.45 : 0.85) * (1 - haze),
                ),
            );
          }
        }
        // A lit crown band, or a mast with a red lamp.
        final roll = rnd.nextDouble();
        if (roll < 0.22) {
          c.drawRect(
            ui.Rect.fromLTWH(
              body.left + inset,
              body.top - 1,
              w - inset * 2,
              1.6,
            ),
            ui.Paint()..color = col.withValues(alpha: 0.9),
          );
        } else if (roll < 0.45 && h > maxH * 0.45) {
          final mx = body.left + w * 0.45;
          final mh = 6 + rnd.nextDouble() * 12;
          c.drawRect(
            ui.Rect.fromLTWH(mx, body.top - mh, 1, mh),
            ui.Paint()..color = tone,
          );
          c.drawCircle(
            ui.Offset(mx + 0.5, body.top - mh),
            2.4,
            ui.Paint()
              ..color = const ui.Color(0xFFFF4A2E).withValues(alpha: 0.4)
              ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2),
          );
          c.drawCircle(
            ui.Offset(mx + 0.5, body.top - mh),
            0.9,
            ui.Paint()..color = const ui.Color(0xFFFF6A4A),
          );
        }
        x += w + rnd.nextDouble() * 3;
      }
      // Mist over each row's feet.
      c.drawRect(
        ui.Rect.fromLTRB(r.left, hz - 30, r.right, hz + 1),
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset(0, hz - 30),
            ui.Offset(0, hz),
            [
              const ui.Color(0x00C07A90),
              const ui.Color(0xFFC07A90).withValues(alpha: 0.4 - row * 0.15),
            ],
          ),
      );
    }
    // A low band of trees and roofs at the horizon, before the city.
    final trees = ui.Path()..moveTo(r.left, hz + 1);
    for (var tx = r.left; tx <= r.right + 4; tx += 3) {
      trees.lineTo(
        tx,
        hz - 2 - rnd.nextDouble() * 4 - (rnd.nextDouble() < 0.1 ? 4 : 0),
      );
    }
    trees
      ..lineTo(r.right, hz + 1)
      ..close();
    c.drawPath(trees, ui.Paint()..color = const ui.Color(0xFF0E1834));
    c.restore();
  }

  /// Grass on a strip of ground running off to the vanishing point:
  /// [edges] gives the strip's two sides at depth k (0 far, 1 near); a
  /// darker fill, then tufts that grow with nearness.
  void _grass(
    ui.Canvas c,
    (ui.Offset, ui.Offset) Function(double k) edges,
    int seed,
    int n,
  ) {
    final rnd = math.Random(seed);
    final (a0, b0) = edges(0);
    final (a1, b1) = edges(1.2);
    c.drawPath(
      ui.Path()..addPolygon([a0, b0, b1, a1], true),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          a0,
          a1,
          const [
            ui.Color(0xFF2A3E5A),
            ui.Color(0xFF15283C),
            ui.Color(0xFF0E1C2C),
          ],
          [0, 0.4, 1],
        ),
    );
    final tuft = ui.Paint()..strokeCap = ui.StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final k = math.pow(rnd.nextDouble(), 0.55).toDouble() * 1.2;
      final (a, b) = edges(k);
      final p = ui.Offset.lerp(a, b, rnd.nextDouble())!;
      final len = 0.6 + k * 6 * (0.5 + rnd.nextDouble());
      tuft
        ..strokeWidth = 0.5 + k * 1.1
        ..color =
            (rnd.nextDouble() < 0.6
                    ? const ui.Color(0xFF3C5A70)
                    : const ui.Color(0xFF081420))
                .withValues(alpha: 0.7);
      c.drawLine(
        p,
        p.translate((rnd.nextDouble() - 0.5) * len * 0.6, -len),
        tuft,
      );
    }
  }

  /// A glow round [cut]'s lit lamps (drawn at [r]): a wide soft haze and
  /// a bright core, [size] its spread.
  void _glow(ui.Canvas c, Cutout cut, ui.Rect r, ui.Color col, double size) {
    final lamps = cut.marks['lamps'] ?? const [];
    if (lamps.isEmpty) return;
    final step = math.max(1, lamps.length ~/ 300);
    final haze = ui.Paint()
      ..blendMode = ui.BlendMode.plus
      ..color = col.withValues(alpha: 0.06)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, size * 2.5);
    final core = ui.Paint()
      ..blendMode = ui.BlendMode.plus
      ..color = mix(
        col,
        const ui.Color(0xFFFFC090),
        0.3,
      ).withValues(alpha: 0.14)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, size * 0.5);
    for (var i = 0; i < lamps.length; i += step) {
      final p = ui.Offset(
        r.left + lamps[i].dx * r.width,
        r.top + lamps[i].dy * r.height,
      );
      c.drawCircle(p, size * 3, haze);
      c.drawCircle(p, size * 0.8, core);
    }
  }

  /// A palm against the night: a thin curved trunk and a crown of
  /// drooping fronds, each feathered with leaflets.
  void _palm(
    ui.Canvas c,
    ui.Offset foot,
    double h,
    ui.Color col,
    double lean,
    int seed,
  ) {
    final rnd = math.Random(seed);
    final top = ui.Offset(foot.dx + h * lean, foot.dy - h);
    final trunk = ui.Paint()
      ..color = col
      ..style = ui.PaintingStyle.stroke
      ..strokeCap = ui.StrokeCap.round;
    // (The trunk thins as it rises.)
    const n = 12;
    for (var i = 0; i < n; i++) {
      final t0 = i / n, t1 = (i + 1) / n;
      ui.Offset at(double t) => ui.Offset(
        foot.dx + (top.dx - foot.dx) * t + math.sin(t * math.pi) * h * 0.04,
        foot.dy + (top.dy - foot.dy) * t,
      );
      trunk.strokeWidth = h * (0.028 - 0.012 * t0);
      c.drawLine(at(t0), at(t1), trunk);
    }
    final frond = ui.Paint()
      ..color = col
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, h * 0.006)
      ..strokeCap = ui.StrokeCap.round;
    final leaflet = ui.Paint()
      ..color = col
      ..strokeWidth = math.max(0.6, h * 0.004)
      ..strokeCap = ui.StrokeCap.round;
    for (var i = 0; i < 13; i++) {
      final ang =
          -math.pi / 2 + (i - 6) * 0.42 + (rnd.nextDouble() - 0.5) * 0.2;
      final len = h * (0.26 + rnd.nextDouble() * 0.12);
      final droop =
          h *
          (0.1 + rnd.nextDouble() * 0.12) *
          (0.4 + math.cos(ang + math.pi / 2).abs());
      final end = ui.Offset(
        top.dx + math.cos(ang) * len,
        top.dy + math.sin(ang) * len * 0.5 + droop,
      );
      final ctrl = ui.Offset(
        top.dx + math.cos(ang) * len * 0.55,
        top.dy + math.sin(ang) * len * 0.55 - h * 0.05,
      );
      c.drawPath(
        ui.Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy),
        frond,
      );
      // Leaflets hanging off it, shorter toward its tip.
      for (var k = 1; k < 16; k++) {
        final t = k / 16;
        final p = ui.Offset(
          (1 - t) * (1 - t) * top.dx +
              2 * (1 - t) * t * ctrl.dx +
              t * t * end.dx,
          (1 - t) * (1 - t) * top.dy +
              2 * (1 - t) * t * ctrl.dy +
              t * t * end.dy,
        );
        final l = h * 0.07 * (1 - t * 0.7);
        for (final side in [-1.0, 1.0]) {
          final la = ang + side * 0.9 + 0.5;
          c.drawLine(
            p,
            p +
                ui.Offset(
                  math.cos(la) * l * 0.5,
                  math.sin(la).abs() * l + l * 0.3,
                ),
            leaflet,
          );
        }
      }
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    c.drawRect(posterRect, ui.Paint()..color = const ui.Color(0xFF141414));
    final sheet = const ui.Rect.fromLTRB(22, 22, 578, 878);
    paper(c, sheet, t.paper, a.seed, fibres: 0.3);
    final head = a.kana.isNotEmpty ? a.kana : a.title.toUpperCase();
    if (head.isNotEmpty) {
      final run = fitWidth(
        head,
        TypeStyle(PosterFonts.comic, weight: 0.22, tracking: 0.3),
        488,
        aspect: 1.05,
        maxDot: 14,
      );
      run.paint(
        c,
        56,
        56 + (96 - run.inkHeight).clamp(0, 96) / 2,
        const ui.Color(0xFF151515),
      );
    }
    final ink = ui.Paint()..color = const ui.Color(0xFF151515);
    c.drawRect(const ui.Rect.fromLTWH(56, 166, 488, 1.6), ink);
    // The row under the rule: the latin title, then typed lines, split by
    // little ticks, and the black bar at the right end.
    final cells = [
      if (a.kana.isNotEmpty && a.title.isNotEmpty) a.title,
      ...a.lines.take(2),
    ];
    var x = 56.0;
    for (final (i, s) in cells.indexed) {
      if (i > 0) c.drawRect(ui.Rect.fromLTWH(x - 10, 172, 1, 12), ink);
      final run = TypeRun(s, _smallType(1.1));
      run.paint(c, x, 174, const ui.Color(0xFF151515));
      x += 150;
    }
    c.drawRect(const ui.Rect.fromLTWH(470, 173, 74, 8), ink);
    drawPhoto(c, shot);
    if (a.design.year.isNotEmpty) {
      paintLeft(
        c,
        a.design.year,
        _smallType(1),
        56,
        854,
        const ui.Color(0xFF151515),
      );
    }
  }
}

// ---------------------------------------------------------------- 5

/// The car magazine cover: a masthead across the top, cars at angles
/// down a night sky over a speed burst, the headline (kana) big and
/// outlined in two colours, the issue number by it, a list of typed lines
/// down the left.
class CarMag extends PosterPainter {
  const CarMag();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cars: [
      ShotView(0.75, -0.3, fov: 24),
      ShotView(-0.9, -0.28, fov: 24),
      ShotView(0.65, -0.32, fov: 24),
      ShotView(-0.6, -0.3, fov: 24),
    ],
  );

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(14, 126, 586, 886);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final r = photo;
    if (a.picture != null) {
      drawCover(c, a.picture!, r);
    } else {
      c.drawRect(
        r,
        ui.Paint()
          ..shader = ui.Gradient.radial(
            ui.Offset(r.center.dx + 40, r.top + r.height * 0.55),
            r.height * 0.75,
            [mix(t.accent, t.deep, 0.35), mix(t.deep, _black, 0.2)],
          ),
      );
      final rnd = math.Random(a.seed);
      final s = ui.Paint();
      for (var i = 0; i < 120; i++) {
        s.color = _white.withValues(alpha: 0.2 + rnd.nextDouble() * 0.6);
        c.drawCircle(
          ui.Offset(
            r.left + rnd.nextDouble() * r.width,
            r.top + rnd.nextDouble() * r.height,
          ),
          0.5 + math.pow(rnd.nextDouble(), 4) * 1.8,
          s,
        );
      }
    }
    final o = ui.Offset(r.center.dx + 30, r.top + r.height * 0.48);
    speedBurst(c, o, 520, t.pop, n: 60, seed: a.seed);
    speedBurst(c, o, 420, _white, n: 26, seed: a.seed + 1);
    // The cars, zigzagging down, the first the biggest.
    const boxes = [
      ui.Rect.fromLTRB(230, 130, 580, 330),
      ui.Rect.fromLTRB(20, 440, 330, 620),
      ui.Rect.fromLTRB(300, 520, 580, 700),
      ui.Rect.fromLTRB(110, 690, 380, 870),
    ];
    for (final (i, car) in a.cars.take(4).indexed) {
      final cr = fitIn(car, boxes[i]);
      c.drawImageRect(
        car.image,
        ui.Rect.fromLTWH(
          0,
          0,
          car.image.width.toDouble(),
          car.image.height.toDouble(),
        ),
        cr.shift(const ui.Offset(5, 7)),
        flat(_black.withValues(alpha: 0.35)),
      );
      drawCut(c, car, cr);
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    paper(c, posterRect, mix(t.paper, t.pop, 0.12), a.seed, fibres: 0.6);
    drawPhoto(c, shot);
    if (a.title.isNotEmpty) {
      final mast = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(PosterFonts.block, weight: 0.2, tracking: 0.2),
        a.title.length <= 3 ? 260 : 400,
        aspect: 1.1,
        maxDot: 12,
      );
      outlined(c, mast, 20, 22, t.paper, t.deep, 2.4);
      if (a.design.tagline.isNotEmpty) {
        paintLeft(
          c,
          a.design.tagline,
          _smallType(1.2),
          20,
          22 + mast.inkHeight + 8,
          t.deep,
        );
      }
    }
    // The headline: the kana, big, filled and twice outlined, tilted up.
    if (a.kana.isNotEmpty) {
      final head = fitWidth(
        a.kana,
        TypeStyle(PosterFonts.block, weight: 0.24, tracking: 0.4),
        430,
        aspect: 1.2,
        maxDot: 11,
      );
      c.save();
      c.translate(40, 318);
      c.rotate(-0.06);
      outlined(c, head, 0, 0, t.pop, _white, 7);
      outlined(c, head, 0, 0, t.pop, t.accent, 3.5);
      c.restore();
      if (a.design.year.isNotEmpty) {
        final n = fitWidth(
          a.design.year,
          TypeStyle(PosterFonts.block, weight: 0.15),
          70,
          aspect: 1.6,
          maxDot: 7,
        );
        n.paint(c, 500, 300, t.paper);
      }
    }
    var y = 420.0;
    for (final l in a.lines.take(8)) {
      paintLeft(c, l, _smallType(1.25, weight: 0.05), 26, y, _white);
      y += 18;
    }
    printWear(c, posterRect, a.seed, paper: t.paper, amount: 0.5);
    grain(c, posterRect, a.seed, amount: 1.2);
  }
}

// ---------------------------------------------------------------- 6

/// The band photo: the title tall and condensed across the whole top in a
/// bright ink, the band posed in front of a big sky, one crouched close
/// in front and cut off by the bottom edge, the others standing behind,
/// seen a little from below.
class BandPhoto extends PosterPainter {
  const BandPhoto();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [
      CastShot('crouch', ShotView(0.2, 0.06, fov: 26)),
      CastShot('stand', ShotView(0.45, 0.1, fov: 26)),
      CastShot('think', ShotView(-0.5, 0.1, fov: 26)),
    ],
  );

  @override
  ui.Rect get photo => posterRect;

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      final sky = mix(const ui.Color(0xFF2F6FD8), t.accent, 0.15);
      vertical(
        c,
        posterRect,
        [
          mix(sky, _black, 0.25),
          sky,
          mix(sky, _white, 0.55),
          mix(t.pop, const ui.Color(0xFFB89A6A), 0.6),
        ],
        [0, 0.4, 0.68, 0.7],
      );
      cloud(c, const ui.Offset(120, 300), 220, alpha: 0.5);
      cloud(c, const ui.Offset(470, 420), 260, alpha: 0.4);
      // Dry ground: a band of warm dirt with texture.
      final ground = const ui.Rect.fromLTRB(0, 630, 600, 900);
      vertical(c, ground, [
        const ui.Color(0xFFB89A6A),
        const ui.Color(0xFF7A5E3E),
      ]);
      grain(
        c,
        ground,
        a.seed + 4,
        amount: 4,
        light: const ui.Color(0xFFE8D2A8),
      );
    }
    // Back row first, then the one in front, big and cut by the edge.
    final n = a.cast.length;
    final back = [
      if (n > 1) (a.cast[1], const ui.Offset(190, 760)),
      if (n > 2) (a.cast[2], const ui.Offset(450, 740)),
    ];
    for (final (fig, foot) in back) {
      drawCut(c, fig, placeAt(fig, foot, 560));
    }
    if (n > 0) {
      final fig = a.cast.first;
      drawCut(
        c,
        fig,
        placeAt(fig, ui.Offset(n == 1 ? 300 : 330, 1040), n == 1 ? 820 : 640),
      );
    }
    // Warm sun on everything.
    c.drawRect(
      posterRect,
      ui.Paint()
        ..shader = ui.Gradient.radial(const ui.Offset(560, 120), 700, [
          const ui.Color(0x33FFE6A0),
          const ui.Color(0x00FFE6A0),
        ]),
    );
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    if (a.title.isNotEmpty) {
      final run = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(PosterFonts.tall, weight: 0.34, tracking: 1.6),
        556,
        aspect: 3.1,
        maxDot: 9,
      );
      run.paint(
        c,
        300 - run.width / 2 + 3,
        26 + 4,
        _black.withValues(alpha: 0.25),
      );
      run.paint(c, 300 - run.width / 2, 26, t.pop);
    }
    final small = [
      if (a.design.tagline.isNotEmpty) a.design.tagline,
      ...a.lines,
    ];
    var y = 880.0 - small.length * 15;
    for (final l in small) {
      final r = TypeRun(l, _smallType(1.2, weight: 0.05));
      r.paint(c, 584 - r.width, y, _white);
      y += 15;
    }
    grain(c, posterRect, a.seed, amount: 1.2);
  }
}

// ---------------------------------------------------------------- 7

/// The square photo on a light ground: a toned studio photo framed by a
/// thin dark border, seen close through a wide lens, the title under it
/// in bold capitals (a bigger first line, a smaller second).
class SquarePhoto extends PosterPainter {
  const SquarePhoto();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [
      CastShot('stand', ShotView(0.05, -0.38, fov: 28)),
      CastShot('think', ShotView(0.5, -0.38, fov: 28)),
      CastShot('shrug', ShotView(-0.4, -0.38, fov: 28)),
    ],
  );

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(46, 56, 554, 564);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final r = photo;
    if (a.picture != null) {
      drawCover(c, a.picture!, r);
    } else {
      // A dim warm room seen through a wide lens: a lit arc of ceiling,
      // walls falling away into the dark.
      c.drawRect(r, ui.Paint()..color = mix(t.deep, t.accent, 0.2));
      c.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(r.center.dx, r.top + 40),
          width: r.width * 1.4,
          height: 220,
        ),
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset(0, r.top),
            ui.Offset(0, r.top + 150),
            [
              mix(t.pop, const ui.Color(0xFFB07840), 0.5),
              mix(t.deep, t.accent, 0.2),
            ],
          ),
      );
      for (var i = 0; i < 9; i++) {
        c.drawArc(
          ui.Rect.fromCenter(
            center: ui.Offset(r.center.dx, r.top + 120),
            width: r.width * 1.3,
            height: 200 + i * 10.0,
          ),
          math.pi,
          math.pi,
          false,
          ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _black.withValues(alpha: 0.18),
        );
      }
      // Lights and shapes low in front, soft (out of focus).
      final rnd = math.Random(a.seed);
      final b = ui.Paint()
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3);
      for (var i = 0; i < 70; i++) {
        b.color = [
          t.pop,
          t.accent,
          _white,
          const ui.Color(0xFF6ACB6A),
        ][rnd.nextInt(4)].withValues(alpha: 0.35 + rnd.nextDouble() * 0.4);
        c.drawCircle(
          ui.Offset(
            r.left + rnd.nextDouble() * r.width,
            r.bottom - rnd.nextDouble() * 150,
          ),
          1.5 + rnd.nextDouble() * 2.5,
          b,
        );
      }
    }
    // Leaning in close, their middles cut by a dark sill in front.
    final n = a.cast.length;
    const xs = [
      [0.5],
      [0.34, 0.66],
      [0.22, 0.5, 0.78],
    ];
    for (final i in [for (var i = n - 1; i >= 0; i--) i]) {
      final fig = a.cast[i];
      final x = r.left + r.width * xs[n - 1][i];
      drawCut(
        c,
        fig,
        placeAt(
          fig,
          ui.Offset(x, r.bottom + 250 - (i == 0 ? 20 : 0)),
          600,
          real: false,
        ),
      );
    }
    vertical(c, ui.Rect.fromLTRB(r.left, r.bottom - 130, r.right, r.bottom), [
      mix(t.deep, _black, 0.2),
      _black,
    ]);
    // Cross-processed tone and the wide lens's dark corners.
    c.drawRect(
      r,
      ui.Paint()
        ..color = mix(
          t.pop,
          const ui.Color(0xFF6A8A20),
          0.5,
        ).withValues(alpha: 0.16),
    );
    vignette(c, r, alpha: 0.6);
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    paper(c, posterRect, mix(t.paper, _white, 0.4), a.seed, fibres: 0.25);
    c.drawRRect(
      ui.RRect.fromRectAndRadius(photo.inflate(4), const ui.Radius.circular(6)),
      ui.Paint()..color = const ui.Color(0xFF111111),
    );
    c.save();
    c.clipRRect(ui.RRect.fromRectAndRadius(photo, const ui.Radius.circular(4)));
    drawPhoto(c, shot);
    c.restore();
    if (a.title.isNotEmpty) {
      final words = a.title.toUpperCase().split(RegExp(r'\s+'));
      final split = words.length > 2
          ? (words.length / 2).floor()
          : (words.length > 1 ? 1 : words.length);
      final first = words.take(split).join(' '),
          second = words.skip(split).join(' ');
      final big = fitWidth(
        first,
        TypeStyle(PosterFonts.block, weight: 0.12),
        300,
        aspect: 1.15,
        maxDot: 7.5,
      );
      big.paint(c, 300 - big.width / 2, 640, t.deep);
      var y = 640 + big.inkHeight + 8;
      if (second.isNotEmpty) {
        final small = TypeRun(
          second,
          big.style.sized(big.style.dotW * 0.62, big.style.h * 0.62),
        );
        small.paint(c, 300 - small.width / 2, y, t.deep);
        y += small.inkHeight;
      }
      _centredLines(
        c,
        a.lines,
        300,
        y + 26,
        _smallType(1.1),
        t.deep,
        gap: 4,
        maxWidth: 480,
      );
    }
    if (a.design.year.isNotEmpty) {
      paintLeft(c, a.design.year, _smallType(0.9), 20, 880, t.deep);
    }
  }
}

// ---------------------------------------------------------------- 8

/// The gig flyer: two panels. On the left the art: a hot sky with falling
/// streaks, the figure from below and behind, the title in a fat comic
/// face with a hard drop shade. On the right a pale sheet: the title
/// again, smaller, then the typed lines down it as a list of nights and
/// acts: date lines on coloured bands, act lines big, stars between,
/// the tagline boxed at the foot and the year in a box (folded in from
/// the wall of gig flyers).
class GigFlyer extends PosterPainter {
  const GigFlyer();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [CastShot('cheer', ShotView(math.pi * 0.82, 0.18, fov: 26))],
  );

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(0, 0, 300, 900);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final r = photo;
    if (a.picture != null) {
      drawCover(c, a.picture!, r);
    } else {
      vertical(
        c,
        r,
        [
          mix(t.accent, const ui.Color(0xFFC81818), 0.35),
          t.accent,
          mix(t.pop, const ui.Color(0xFFFFD040), 0.4),
          mix(t.pop, _white, 0.55),
        ],
        [0, 0.35, 0.75, 1],
      );
      // Falling streaks, each a blazing head with a trail.
      final rnd = math.Random(a.seed + 5);
      for (var i = 0; i < 5; i++) {
        final head = ui.Offset(
          60 + rnd.nextDouble() * 220,
          160 + rnd.nextDouble() * 280,
        );
        final tail = head.translate(
          -90 - rnd.nextDouble() * 60,
          -120 - rnd.nextDouble() * 60,
        );
        for (var k = 0; k < 9; k++) {
          c.drawLine(
            head.translate(k * 3.0 - 12, -k * 1.5 + 6),
            tail.translate(k * 3.0 - 12, -k * 1.5 + 6),
            ui.Paint()
              ..strokeWidth = 2.6
              ..shader = ui.Gradient.linear(head, tail, [
                mix(t.accent, t.deep, 0.3),
                mix(t.accent, t.deep, 0.3).withValues(alpha: 0),
              ]),
          );
        }
        c.drawCircle(
          head,
          14 + rnd.nextDouble() * 8,
          ui.Paint()..color = mix(t.accent, t.deep, 0.2),
        );
        c.drawCircle(
          head.translate(-3, -3),
          7,
          ui.Paint()..color = mix(t.pop, _white, 0.5),
        );
      }
    }
    if (a.cast.isNotEmpty) {
      final fig = a.cast.first;
      final rr = placeAt(fig, const ui.Offset(165, 1010), 660, real: false);
      drawEdged(
        c,
        fig,
        rr,
        width: 3,
        color: t.deep,
        paint: tinted(t.pop, 0.25),
      );
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    final right = const ui.Rect.fromLTRB(300, 0, 600, 900);
    paper(c, right, mix(t.top, t.pop, 0.1), a.seed, fibres: 0.4);
    drawPhoto(c, shot);
    if (a.title.isNotEmpty) {
      final big = fitWidth(
        a.title.toLowerCase(),
        TypeStyle(PosterFonts.comic, weight: 0.32, tracking: 0.3),
        262,
        aspect: 1.1,
        maxDot: 9,
      );
      outlined(
        c,
        big,
        150 - big.width / 2,
        34,
        t.top,
        t.deep,
        2.5,
        shadow: const ui.Offset(5, 5),
      );
      final small = fitWidth(
        a.title.toLowerCase(),
        TypeStyle(PosterFonts.comic, weight: 0.32, tracking: 0.3),
        240,
        aspect: 1.1,
        maxDot: 6,
      );
      outlined(
        c,
        small,
        450 - small.width / 2,
        26,
        t.accent,
        t.deep,
        1.5,
        shadow: const ui.Offset(3, 3),
      );
    }
    // The list: alternating date bands and big act lines, spread down
    // the sheet; the kana stamped down the space under a short list.
    final lines = a.lines.take(12).toList();
    final kana = a.kana != a.title ? a.kana : '';
    final listH = lines.length * 44.0;
    final room = kana.isEmpty ? 690.0 : 470.0;
    final gap = lines.isEmpty
        ? 0.0
        : ((room - listH) / (lines.length + 1)).clamp(6.0, 40.0);
    var y = 118 + gap;
    for (final (i, l) in lines.indexed) {
      if (y > 800) break;
      if (i.isEven) {
        final band = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(316, y, 268, 22),
          const ui.Radius.circular(11),
        );
        c.drawRRect(band, ui.Paint()..color = t.accent);
        _centredLines(
          c,
          [l.toUpperCase()],
          450,
          y + 6,
          _smallType(1.2, weight: 0.12),
          t.top,
          maxWidth: 250,
        );
        y += 22 + gap;
      } else {
        final run = fitWidth(
          l.toUpperCase(),
          TypeStyle(PosterFonts.block, weight: 0.12),
          258,
          aspect: 1.2,
          maxDot: 4.4,
        );
        run.paint(c, 450 - run.width / 2, y, t.deep);
        y += run.inkHeight + gap * 0.6;
        if (i + 1 < lines.length) {
          star(c, ui.Offset(450, y + 4), 5, t.accent);
          y += 10 + gap * 0.5;
        }
      }
    }
    if (kana.isNotEmpty) {
      // One character under the other, as a column of stamps.
      final chars = kana.runes.map(String.fromCharCode).toList();
      final top = math.max(y + 16, 820.0 - 120.0 * math.min(chars.length, 5));
      final each = (800 - top) / chars.length;
      for (final (i, ch) in chars.indexed) {
        final g = fitWidth(
          ch,
          TypeStyle(PosterFonts.block, weight: 0.2),
          each * 0.86,
          maxDot: 14,
        );
        outlined(
          c,
          g,
          450 - g.width / 2,
          top + i * each + (each - g.inkHeight) / 2,
          t.accent,
          t.deep,
          2,
          shadow: const ui.Offset(3, 3),
        );
      }
    }
    final tag = a.design.tagline.trim();
    if (tag.isNotEmpty) {
      final box = ui.Rect.fromLTRB(320, 820, 580, 846);
      c.drawRect(box, ui.Paint()..color = t.deep);
      _centredLines(
        c,
        [tag.toUpperCase()],
        450,
        827,
        _smallType(1.2, weight: 0.12),
        t.top,
        maxWidth: 240,
      );
    }
    if (a.design.year.isNotEmpty) {
      final r = TypeRun(a.design.year, _smallType(1.4, weight: 0.1));
      final box = ui.Rect.fromLTWH(580 - r.width - 12, 856, r.width + 12, 22);
      c.drawRect(
        box,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = t.deep,
      );
      r.paint(c, box.left + 6, box.top + 5, t.deep);
    }
    // A fold between the panels.
    c.drawLine(
      const ui.Offset(300, 0),
      const ui.Offset(300, 900),
      ui.Paint()
        ..color = t.deep
        ..strokeWidth = 2,
    );
    printWear(c, posterRect, a.seed, paper: t.top, amount: 0.4);
    grain(c, posterRect, a.seed, amount: 1);
  }
}

// ---------------------------------------------------------------- 9

/// The cut-out burst: quote lines white on black over the top (only when
/// typed), one figure cut out with a thin white edge and printed in hot
/// red-orange tones, looming a little from below, in front of a burst of
/// fine lines whose colours run in rings out from a dark swirl behind its
/// head; under it a cool, washed-out small-town street running away to
/// the middle; the title in heavy wide capitals on a solid colour bar
/// along the foot, the credit lines small under it.
class Burst extends PosterPainter {
  const Burst();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [CastShot('stand', ShotView(0.18, 0.1, fov: 26))],
    // (Work vans parked at the left kerb, from behind and the road
    // side.)
    cars: [
      ShotView(math.pi - 0.55, -0.1, fov: 24),
      ShotView(math.pi - 0.5, -0.08, fov: 24),
    ],
  );

  static const _bar = 776.0;

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(0, 0, 600, _bar);

  double _top(PosterArt a) => a.lines.isEmpty ? 0 : 26.0 + a.lines.length * 24;

  static const _rings = [
    ui.Color(0xFF2A1E78),
    ui.Color(0xFF7ACB3A),
    ui.Color(0xFFFFE23A),
    ui.Color(0xFFFFA020),
    ui.Color(0xFFF2461E),
    ui.Color(0xFFE02A6A),
    ui.Color(0xFF8A3AC8),
    ui.Color(0xFF3A50D8),
    ui.Color(0xFF28A060),
  ];

  /// How far out each of [_rings] lies.
  static const _ringAt = [126.0, 160, 205, 262, 322, 388, 455, 535, 625];

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final top = _top(a);
    // (The burst's heart sits behind the head.)
    final o = ui.Offset(286, top + 236);
    c.drawRect(photo, ui.Paint()..color = const ui.Color(0xFF07060C));
    final rnd = math.Random(a.seed + 5);
    // The burst: fine straight lines, their colour running out in rings.
    const n = 420;
    for (var i = 0; i < n; i++) {
      final ang = i / n * math.pi * 2 + (rnd.nextDouble() - 0.5) * 0.004;
      final r0 = 96 + rnd.nextDouble() * 30;
      const r1 = 760.0;
      final s = o + ui.Offset(math.cos(ang), math.sin(ang)) * r0;
      final e = o + ui.Offset(math.cos(ang), math.sin(ang)) * r1;
      c.drawLine(
        s,
        e,
        ui.Paint()
          ..strokeWidth = 1.05 + rnd.nextDouble() * 0.5
          ..shader = ui.Gradient.radial(o, r1, _rings, [
            for (final rr in _ringAt) rr / r1,
          ]),
      );
    }
    // The swirl at its heart: fine lines curling in.
    for (var i = 0; i < 90; i++) {
      final a0 = i / 90 * math.pi * 2;
      final path = ui.Path();
      for (var k = 0; k <= 24; k++) {
        final f = k / 24;
        final rr = 4 + f * 124;
        final ang = a0 + (1 - f) * 2.4;
        final p = o + ui.Offset(math.cos(ang), math.sin(ang)) * rr;
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      c.drawPath(
        path,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..shader = ui.Gradient.radial(
            o,
            102,
            const [
              ui.Color(0xFF0A0820),
              ui.Color(0xFF3A2C9A),
              ui.Color(0xFF2E58C8),
            ],
            [0, 0.5, 1],
          ),
      );
    }
    // The street: low, cool and washed out, running off to the middle.
    const hz = 590.0;
    final st = ui.Rect.fromLTRB(0, hz - 70, 600, _bar);
    if (a.picture != null) {
      drawCover(c, a.picture!, st);
    } else {
      _street(c, hz, a);
    }
    if (a.cast.isNotEmpty) {
      final fig = a.cast.first;
      final rr = placeAt(fig, ui.Offset(300, top + 1150), 1020, real: false);
      _hotPrint(c, fig, rr, t);
    }
  }

  /// A small-town main street seen from the middle of the road, printed
  /// like the hand-tinted green photo it stands in for: everything drawn
  /// in light and shade, then toned from deep green to pale mint.
  /// Shopfronts in the sun down the left (awnings, signboards, windows
  /// floor by floor, parked work vans at the kerb), big shade trees and a
  /// row in shadow down the right, poles and their wires, a patched road
  /// with its lines running off to a far, hazy end of town.
  void _street(ui.Canvas c, double hz, PosterArt a) {
    final rnd = math.Random(a.seed + 3);
    const vp = ui.Offset(300, 590);
    const b = _bar;
    const st = ui.Rect.fromLTRB(0, 280, 600, _bar);
    // (Everything in greys, toned green at the end.)
    const dark = ui.Color(0xFF03261A), light = ui.Color(0xFFB0EAC2);
    c.saveLayer(
      st,
      ui.Paint()
        ..colorFilter = ui.ColorFilter.matrix([
          0.3 * (light.r - dark.r),
          0.59 * (light.r - dark.r),
          0.11 * (light.r - dark.r),
          0,
          dark.r * 255,
          0.3 * (light.g - dark.g),
          0.59 * (light.g - dark.g),
          0.11 * (light.g - dark.g),
          0,
          dark.g * 255,
          0.3 * (light.b - dark.b),
          0.59 * (light.b - dark.b),
          0.11 * (light.b - dark.b),
          0,
          dark.b * 255,
          0,
          0,
          0,
          1,
          0,
        ]),
    );
    ui.Color grey(double v) => ui.Color.from(
      alpha: 1,
      red: v.clamp(0.0, 1.0),
      green: v.clamp(0.0, 1.0),
      blue: v.clamp(0.0, 1.0),
    );
    // A point [k] of the way from the far end to the foot [footX].
    ui.Offset at(double footX, double k) =>
        ui.Offset(vp.dx + (footX - vp.dx) * k, vp.dy + (b - vp.dy) * k);
    // (Haze: far things paler.)
    double hazed(double v, double k) => v + (0.82 - v) * (1 - k) * 0.55;
    ui.Paint fill(double v) => ui.Paint()..color = grey(v);
    ui.Path quad(ui.Offset p, ui.Offset q, ui.Offset r, ui.Offset s) =>
        ui.Path()..addPolygon([p, q, r, s], true);

    // The road, the kerbs and the pavements.
    c.drawRect(ui.Rect.fromLTRB(0, vp.dy, 600, b), fill(0.66));
    const roadL = -40.0, roadR = 640.0, wallL = -420.0, wallR = 1020.0;
    c.drawPath(
      quad(at(roadL, 0), at(roadR, 0), at(roadR, 1.2), at(roadL, 1.2)),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          vp,
          const ui.Offset(300, b),
          [grey(0.62), grey(0.46), grey(0.36)],
          [0, 0.35, 1],
        ),
    );
    // Patches and cracks in the road, wide and flat with distance.
    for (var i = 0; i < 26; i++) {
      final k = 0.15 + rnd.nextDouble() * 1.0;
      final p = at(roadL + rnd.nextDouble() * (roadR - roadL), k);
      final w = (30 + rnd.nextDouble() * 120) * k;
      c.drawRect(
        ui.Rect.fromLTWH(p.dx - w / 2, p.dy, w, w * 0.12),
        fill(hazed(rnd.nextBool() ? 0.3 : 0.48, k)),
      );
    }
    final crack = ui.Paint()
      ..color = grey(0.18)
      ..strokeWidth = 0.7
      ..style = ui.PaintingStyle.stroke;
    for (var i = 0; i < 14; i++) {
      final k = 0.4 + rnd.nextDouble() * 0.8;
      var p = at(roadL + rnd.nextDouble() * (roadR - roadL), k);
      final path = ui.Path()..moveTo(p.dx, p.dy);
      for (var j = 0; j < 6; j++) {
        p = p.translate(
          (rnd.nextDouble() - 0.3) * 14 * k,
          (rnd.nextDouble() - 0.5) * 3 * k,
        );
        path.lineTo(p.dx, p.dy);
      }
      c.drawPath(path, crack);
    }
    // Grain of the tarmac.
    final grit = ui.Paint();
    for (var i = 0; i < 2400; i++) {
      final k = math.pow(rnd.nextDouble(), 0.7).toDouble() * 1.2;
      final p = at(roadL + rnd.nextDouble() * (roadR - roadL), k);
      grit.color = grey(rnd.nextBool() ? 0.2 : 0.7).withValues(alpha: 0.35);
      c.drawRect(ui.Rect.fromLTWH(p.dx, p.dy, 0.4 + k, 0.4 + k * 0.6), grit);
    }
    // The lines: a double centre line and lane dashes.
    void band(double footX, double w, double k0, double k1, double v) {
      c.drawPath(
        quad(
          at(footX - w, k0),
          at(footX + w, k0),
          at(footX + w, k1),
          at(footX - w, k1),
        ),
        fill(v),
      );
    }

    band(318, 5, 0.01, 1.2, 0.9);
    band(334, 5, 0.01, 1.2, 0.9);
    for (final x in [110.0, 520.0]) {
      for (var i = 0; i < 12; i++) {
        final k0 = math.pow(i / 12, 1.6).toDouble() * 1.25;
        final k1 = math.pow((i + 0.45) / 12, 1.6).toDouble() * 1.25;
        band(x, 6, k0, k1, 0.88);
      }
    }
    // Pavements: pale slabs with joints, a lit kerb edge.
    for (final (kerb, wall) in [(roadL, wallL), (roadR, wallR)]) {
      c.drawPath(
        quad(at(kerb, 0), at(wall, 0), at(wall, 1.2), at(kerb, 1.2)),
        fill(0.74),
      );
      final joint = ui.Paint()
        ..color = grey(0.5)
        ..strokeWidth = 0.6;
      for (var i = 1; i < 30; i++) {
        final k = math.pow(i / 30, 1.5).toDouble() * 1.2;
        c.drawLine(at(kerb, k), at(wall, k), joint);
      }
      c.drawLine(
        at(kerb, 0),
        at(kerb, 1.2),
        ui.Paint()
          ..color = grey(0.95)
          ..strokeWidth = 1.4,
      );
    }
    // The far end of town: low hazy blocks, a water tower.
    var fx = vp.dx - 70;
    while (fx < vp.dx + 70) {
      final w = 6 + rnd.nextDouble() * 16, h = 6 + rnd.nextDouble() * 26;
      c.drawRect(
        ui.Rect.fromLTWH(fx, vp.dy - h, w, h + 1),
        fill(0.72 + rnd.nextDouble() * 0.1),
      );
      fx += w;
    }
    final tower = fill(0.62);
    c.drawRect(ui.Rect.fromLTWH(vp.dx + 32, vp.dy - 52, 1, 22), tower);
    c.drawRect(ui.Rect.fromLTWH(vp.dx + 44, vp.dy - 52, 1, 22), tower);
    c.drawOval(ui.Rect.fromLTWH(vp.dx + 28, vp.dy - 64, 21, 14), tower);
    // Little cars far down the road.
    for (final (x, k, v) in [
      (270.0, 0.06, 0.25),
      (350.0, 0.09, 0.8),
      (240.0, 0.13, 0.4),
    ]) {
      final p = at(x, k);
      final w = 140 * k;
      c.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(p.dx - w / 2, p.dy - w * 0.55, w, w * 0.55),
          ui.Radius.circular(w * 0.12),
        ),
        fill(hazed(v, k)),
      );
      c.drawRect(
        ui.Rect.fromLTWH(p.dx - w / 2, p.dy - w * 0.1, w, w * 0.1),
        fill(0.12),
      );
    }
    // A run of buildings along a kerb line, far to near: in sun (left)
    // or shade (right).
    void row(double wall, bool sun, List<double> ks) {
      final side = wall < vp.dx ? -1.0 : 1.0;
      for (var i = 0; i + 1 < ks.length; i++) {
        final k0 = ks[i], k1 = ks[i + 1];
        final floors = 1 + rnd.nextInt(3);
        final storey = 150.0 + rnd.nextDouble() * 20;
        final hgt = floors * storey + 24;
        final base = (sun ? 0.7 : 0.4) + rnd.nextDouble() * 0.16;
        final km = (k0 + k1) / 2;
        // (Local u across the front, h up it, in units at the foot.)
        ui.Offset p(double u, double h) {
          final k = k0 + (k1 - k0) * u;
          final g = at(wall, k);
          return g.translate(0, -h * k);
        }

        ui.Path face(double u0, double u1, double h0, double h1) =>
            quad(p(u0, h0), p(u1, h0), p(u1, h1), p(u0, h1));
        c.drawPath(face(0, 1, 0, hgt), fill(hazed(base, km)));
        // A parapet and a cornice.
        c.drawPath(face(0, 1, hgt - 14, hgt), fill(hazed(base + 0.1, km)));
        c.drawPath(
          face(0, 1, hgt - 18, hgt - 14),
          fill(hazed(base - 0.25, km)),
        );
        // Upper floors: windows in a row each.
        for (var f = 1; f < floors; f++) {
          final y0 = f * storey + 40, y1 = y0 + storey * 0.5;
          final n = 3 + rnd.nextInt(3);
          for (var w = 0; w < n; w++) {
            final u0 = (w + 0.25) / n, u1 = (w + 0.75) / n;
            c.drawPath(face(u0, u1, y0, y1), fill(hazed(0.16, km)));
            c.drawPath(face(u0, u1, y1 - 6, y1), fill(hazed(base + 0.12, km)));
            // (A blind half down in some.)
            if (rnd.nextDouble() < 0.4) {
              c.drawPath(
                face(u0, u1, y1 - storey * 0.22, y1 - 6),
                fill(hazed(0.6, km)),
              );
            }
          }
        }
        // The shopfront: dark glass, a door, a pale signboard above, an
        // awning out over the pavement.
        c.drawPath(face(0.06, 0.94, 8, storey * 0.62), fill(hazed(0.12, km)));
        c.drawPath(
          face(0.1, 0.5, storey * 0.3, storey * 0.58),
          fill(hazed(0.32, km))
            ..color = grey(hazed(0.32, km)).withValues(alpha: 0.6),
        );
        c.drawPath(face(0.7, 0.82, 8, storey * 0.55), fill(hazed(0.06, km)));
        c.drawPath(
          face(0.04, 0.96, storey * 0.7, storey * 0.92),
          fill(hazed(rnd.nextBool() ? 0.92 : 0.3, km)),
        );
        for (var s = 0; s < 3; s++) {
          c.drawPath(
            face(0.12 + s * 0.26, 0.3 + s * 0.26, storey * 0.76, storey * 0.86),
            fill(hazed(0.55, km)),
          );
        }
        if (rnd.nextDouble() < 0.75) {
          final out = 34.0 * km * -side;
          final a0 = p(0.02, storey * 0.66), a1 = p(0.98, storey * 0.66);
          c.drawPath(
            quad(
              a0,
              a1,
              a1.translate(out, 14 * km),
              a0.translate(out, 14 * km),
            ),
            fill(hazed(sun ? 0.5 : 0.22, km)),
          );
          // (Its stripes.)
          for (var s = 0; s < 6; s++) {
            final u0 = s / 6 + 0.02, u1 = u0 + 1 / 12;
            final q0 = p(u0, storey * 0.66), q1 = p(u1, storey * 0.66);
            c.drawPath(
              quad(
                q0,
                q1,
                q1.translate(out, 14 * km),
                q0.translate(out, 14 * km),
              ),
              fill(hazed(sun ? 0.85 : 0.4, km)),
            );
          }
        }
        // The joint to the next building.
        c.drawLine(
          p(1, 0),
          p(1, hgt),
          ui.Paint()
            ..color = grey(0.1)
            ..strokeWidth = 0.5 + km,
        );
      }
    }

    row(wallL, true, const [
      0.02,
      0.04,
      0.06,
      0.085,
      0.11,
      0.14,
      0.18,
      0.23,
      0.3,
      0.38,
      0.48,
    ]);
    row(wallR, false, const [
      0.02,
      0.035,
      0.05,
      0.07,
      0.1,
      0.13,
      0.17,
      0.22,
      0.29,
      0.38,
      0.48,
    ]);
    // Poles down the left pavement and their wires.
    final tops = <ui.Offset>[];
    for (final k in [0.06, 0.1, 0.16, 0.26, 0.42]) {
      final g = at(-230, k);
      final h = 560 * k;
      final pole = ui.Paint()
        ..color = grey(hazed(0.1, k))
        ..strokeWidth = 0.6 + 9 * k;
      c.drawLine(g, g.translate(0, -h), pole);
      final arm = g.translate(0, -h * 0.94);
      c.drawLine(
        arm.translate(-h * 0.1, 0),
        arm.translate(h * 0.1, 0),
        pole..strokeWidth = 0.5 + 5 * k,
      );
      c.drawRect(
        ui.Rect.fromLTWH(
          arm.dx + h * 0.03,
          arm.dy + h * 0.05,
          h * 0.03,
          h * 0.05,
        ),
        fill(0.2),
      );
      tops.add(arm);
    }
    final wire = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..color = grey(0.12)
      ..strokeWidth = 0.6;
    for (var i = 0; i + 1 < tops.length; i++) {
      for (final d in [-0.08, 0.0, 0.08]) {
        final h = (tops[i + 1].dx - tops[i].dx).abs();
        final p = tops[i].translate(d * h * 0.4, 0);
        final q = tops[i + 1].translate(d * h, 0);
        c.drawPath(
          ui.Path()
            ..moveTo(p.dx, p.dy)
            ..quadraticBezierTo(
              (p.dx + q.dx) / 2,
              math.max(p.dy, q.dy) + h * 0.06,
              q.dx,
              q.dy,
            ),
          wire,
        );
      }
    }
    // Work vans parked at the left kerb, far one first.
    final parked = [
      for (final (i, k) in [(1, 0.4), (0, 0.62)])
        if (i < a.cars.length) (a.cars[i], k),
    ];
    for (final (car, k) in parked) {
      final g = at(roadL + 40, k);
      final w = 330 * k;
      final h = w / car.aspect;
      final r = ui.Rect.fromLTWH(g.dx - w * 0.55, g.dy - h, w, h);
      c.drawOval(
        ui.Rect.fromCenter(
          center: g.translate(0, -2),
          width: w * 1.1,
          height: w * 0.12,
        ),
        ui.Paint()
          ..color = grey(0.08).withValues(alpha: 0.6)
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 2 + w * 0.02),
      );
      drawCut(c, car, r);
    }
    // Shade trees down the right pavement: dappled shadows on the
    // ground, a trunk, a crown of leafy clumps lit from the left.
    for (final k in [0.07, 0.12, 0.2, 0.32, 0.5]) {
      final g = at(780, k);
      final crown = 300 * k;
      for (var i = 0; i < 9; i++) {
        c.drawOval(
          ui.Rect.fromCenter(
            center: g.translate(
              (rnd.nextDouble() - 0.7) * crown * 1.6,
              (rnd.nextDouble() - 0.5) * crown * 0.12,
            ),
            width: crown * (0.4 + rnd.nextDouble() * 0.6),
            height: crown * 0.1,
          ),
          ui.Paint()
            ..color = grey(0.12).withValues(alpha: 0.35)
            ..maskFilter = ui.MaskFilter.blur(
              ui.BlurStyle.normal,
              1 + crown * 0.03,
            ),
        );
      }
    }
    for (final k in [0.07, 0.12, 0.2, 0.32, 0.5]) {
      final g = at(780, k);
      final crown = 300 * k;
      final trunkTop = g.translate(0, -crown * 1.1);
      c.drawPath(
        quad(
          g.translate(-crown * 0.05, 0),
          g.translate(crown * 0.05, 0),
          trunkTop.translate(crown * 0.03, 0),
          trunkTop.translate(-crown * 0.03, 0),
        ),
        fill(hazed(0.12, k)),
      );
      final o = trunkTop.translate(0, -crown * 0.35);
      for (final (shade, n, spread, size) in [
        (0.06, 70, 1.0, 0.2),
        (0.2, 110, 0.92, 0.14),
        (0.38, 120, 0.8, 0.1),
        (0.58, 80, 0.66, 0.07),
      ]) {
        for (var i = 0; i < n; i++) {
          final ang = rnd.nextDouble() * math.pi * 2;
          final d = math.sqrt(rnd.nextDouble()) * crown * 0.62 * spread;
          // (The lit clumps sit up and to the left.)
          final lift = shade > 0.3
              ? ui.Offset(-crown * 0.14, -crown * 0.14) * shade
              : ui.Offset.zero;
          final q =
              o + ui.Offset(math.cos(ang) * d, math.sin(ang) * d * 0.8) + lift;
          final rr = crown * size * (0.5 + rnd.nextDouble() * 0.6);
          c.save();
          c.translate(q.dx, q.dy);
          c.rotate(rnd.nextDouble() * math.pi);
          c.drawOval(
            ui.Rect.fromCenter(
              center: ui.Offset.zero,
              width: rr * 1.7,
              height: rr,
            ),
            fill(hazed(shade, k)),
          );
          c.restore();
        }
      }
      // Leaves breaking the crown's edge.
      for (var i = 0; i < 90; i++) {
        final ang = rnd.nextDouble() * math.pi * 2;
        final d = crown * (0.55 + rnd.nextDouble() * 0.2);
        c.drawCircle(
          o + ui.Offset(math.cos(ang) * d, math.sin(ang) * d * 0.8),
          crown * 0.02 + 0.4,
          fill(hazed(rnd.nextBool() ? 0.15 : 0.5, k)),
        );
      }
    }
    // A traffic light hanging over the far end.
    final tl = at(470, 0.11);
    final tlh = 470 * 0.11;
    c.drawLine(
      tl,
      tl.translate(0, -tlh),
      ui.Paint()
        ..color = grey(0.2)
        ..strokeWidth = 1.2,
    );
    c.drawLine(
      tl.translate(0, -tlh),
      tl.translate(-tlh * 0.9, -tlh),
      ui.Paint()
        ..color = grey(0.2)
        ..strokeWidth = 1,
    );
    c.drawRect(
      ui.Rect.fromLTWH(tl.dx - tlh * 0.6, tl.dy - tlh, 3.5, 9),
      fill(0.15),
    );
    // The print's light and grain.
    c.drawRect(
      st,
      ui.Paint()
        ..blendMode = ui.BlendMode.srcATop
        ..shader = ui.Gradient.linear(
          const ui.Offset(0, 420),
          const ui.Offset(0, _bar),
          [grey(1).withValues(alpha: 0.1), grey(0).withValues(alpha: 0.08)],
        ),
    );
    final speck = ui.Paint()..blendMode = ui.BlendMode.srcATop;
    for (var i = 0; i < 1800; i++) {
      speck.color = grey(rnd.nextBool() ? 0 : 1).withValues(alpha: 0.12);
      c.drawRect(
        ui.Rect.fromLTWH(
          rnd.nextDouble() * 600,
          420 + rnd.nextDouble() * (_bar - 420),
          0.9,
          0.9,
        ),
        speck,
      );
    }
    c.restore();
  }

  /// [cut] at [r] printed in hot tones (deep red darks, red middles,
  /// orange-yellow lights) with a thin white cut edge.
  void _hotPrint(ui.Canvas c, Cutout cut, ui.Rect r, PosterTheme t) {
    // The white edge.
    final edge = flat(_white);
    for (var k = 0; k < 16; k++) {
      final ang = k / 16 * math.pi * 2;
      drawCut(
        c,
        cut,
        r.shift(ui.Offset(math.cos(ang), math.sin(ang)) * 3.2),
        paint: edge,
      );
    }
    c.saveLayer(r.inflate(2), ui.Paint());
    drawCut(c, cut, r, paint: flat(const ui.Color(0xFFE0361C)));
    // (Lights: yellow-orange where it is bright.)
    drawCut(
      c,
      cut,
      r,
      paint: ui.Paint()
        ..blendMode = ui.BlendMode.srcATop
        ..colorFilter = const ui.ColorFilter.matrix([
          0, 0, 0, 0, 255, //
          0, 0, 0, 0, 196,
          0, 0, 0, 0, 92,
          0.6, 1.18, 0.22, 0, -1.0 * 255,
        ]),
    );
    // (Darks: deep red where it is dark.)
    drawCut(
      c,
      cut,
      r,
      paint: ui.Paint()
        ..blendMode = ui.BlendMode.srcATop
        ..colorFilter = const ui.ColorFilter.matrix([
          0, 0, 0, 0, 92, //
          0, 0, 0, 0, 8,
          0, 0, 0, 0, 14,
          -0.75, -1.47, -0.28, 0, 0.95 * 255,
        ]),
    );
    // (Both laid only over the figure's own shape: srcATop.)
    c.restore();
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    final top = _top(a);
    if (top > 0) {
      c.drawRect(ui.Rect.fromLTRB(0, 0, 600, top), ui.Paint()..color = _black);
      _centredLines(
        c,
        a.lines.map((l) => l.toUpperCase()).toList(),
        300,
        16,
        _smallType(1.7, weight: 0.2),
        _white,
        gap: 6,
        maxWidth: 560,
      );
    }
    c.drawRect(
      const ui.Rect.fromLTRB(0, _bar, 600, 900),
      ui.Paint()..color = t.pop,
    );
    final small = [
      if (a.design.tagline.isNotEmpty) a.design.tagline,
      if (a.design.year.isNotEmpty) a.design.year,
    ];
    // (Alone, the title sits in the middle of the bar.)
    var y = small.isEmpty ? _bar + 26 : _bar + 18;
    if (a.title.isNotEmpty) {
      // Heavy, wide capitals: dots wider than tall.
      final run = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(PosterFonts.small, weight: 0.1, tracking: 0.7, smooth: false),
        a.title.length <= 5 ? 420 : 500,
        aspect: 0.72,
        maxDot: 20,
      );
      run.paint(c, 300 - run.width / 2, y, _black);
      y += run.inkHeight + 14;
    }
    if (small.isNotEmpty) {
      _centredLines(
        c,
        small.map((l) => l.toUpperCase()).toList(),
        300,
        y,
        _smallType(1.25, weight: 0.08),
        _black,
        gap: 3,
        maxWidth: 520,
      );
    }
    grain(c, posterRect, a.seed, amount: 1);
  }
}

// ---------------------------------------------------------------- 10

/// The painted duo: two figures dancing face to face on a flat warm wall
/// over a pale floor, soft shadows, a painted finish (soft edges, brush
/// marks), a thin black frame. No words at all.
class PaintedDuo extends PosterPainter {
  const PaintedDuo();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [
      CastShot('runningMan', ShotView(-1.05, -0.08, fov: 26)),
      CastShot('dance', ShotView(1.1, -0.08, fov: 26)),
    ],
  );

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(16, 16, 584, 884);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final r = photo;
    const floor = 650.0;
    if (a.picture != null) {
      drawCover(c, a.picture!, r);
    } else {
      c.drawRect(
        ui.Rect.fromLTRB(r.left, r.top, r.right, floor),
        ui.Paint()..color = t.pop,
      );
      final rnd = math.Random(a.seed);
      final blot = ui.Paint()
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 16);
      for (var i = 0; i < 40; i++) {
        blot.color = (rnd.nextBool() ? _white : t.accent).withValues(
          alpha: 0.05 + rnd.nextDouble() * 0.07,
        );
        c.drawCircle(
          ui.Offset(
            r.left + rnd.nextDouble() * r.width,
            r.top + rnd.nextDouble() * (floor - r.top),
          ),
          20 + rnd.nextDouble() * 50,
          blot,
        );
      }
      c.drawRect(
        ui.Rect.fromLTRB(r.left, floor - 8, r.right, floor),
        ui.Paint()..color = mix(t.accent, t.deep, 0.4),
      );
      vertical(c, ui.Rect.fromLTRB(r.left, floor, r.right, r.bottom), [
        mix(t.paper, t.accent, 0.12),
        t.paper,
      ]);
      // A pale ring painted on the floor between them.
      c.drawOval(
        ui.Rect.fromCenter(
          center: const ui.Offset(300, 770),
          width: 260,
          height: 56,
        ),
        ui.Paint()..color = mix(t.paper, t.deep, 0.25).withValues(alpha: 0.6),
      );
      c.drawOval(
        ui.Rect.fromCenter(
          center: const ui.Offset(300, 770),
          width: 120,
          height: 24,
        ),
        ui.Paint()..color = mix(t.paper, t.accent, 0.4).withValues(alpha: 0.5),
      );
    }
    const feet = [ui.Offset(190, 760), ui.Offset(420, 780)];
    for (final (i, fig) in a.cast.take(2).indexed) {
      final f = a.cast.length == 1 ? const ui.Offset(300, 770) : feet[i];
      final rr = placeAt(fig, f, 470);
      footShadow(c, f, 130, alpha: 0.25);
      // Painted: a soft under-copy, then the figure.
      drawCut(
        c,
        fig,
        rr,
        paint: ui.Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 2.2, sigmaY: 2.2),
      );
      drawCut(
        c,
        fig,
        rr,
        paint: ui.Paint()..color = const ui.Color(0xDDFFFFFF),
      );
    }
    // Brush marks over everything.
    final rnd = math.Random(a.seed + 77);
    final stroke = ui.Paint()
      ..strokeCap = ui.StrokeCap.round
      ..strokeWidth = 3;
    for (var i = 0; i < 1600; i++) {
      final p = ui.Offset(
        r.left + rnd.nextDouble() * r.width,
        r.top + rnd.nextDouble() * r.height,
      );
      final ang = -0.5 + rnd.nextDouble() * 0.4;
      stroke
        ..strokeWidth = 1.5 + rnd.nextDouble() * 3
        ..color = (rnd.nextBool() ? _white : _black).withValues(
          alpha: 0.025 + rnd.nextDouble() * 0.03,
        );
      c.drawLine(
        p,
        p.translate(math.cos(ang) * 14, math.sin(ang) * 14),
        stroke,
      );
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    c.drawRect(posterRect, ui.Paint()..color = const ui.Color(0xFF1A1A1A));
    drawPhoto(c, shot);
  }
}

// ---------------------------------------------------------------- 11

/// The walk-out: names along the top, the title in a band of distressed
/// stencil capitals between rough rules, three figures walking out at the
/// viewer in front of a car with its doors up. The sun sits low right
/// behind them: the sky burns white round them and deepens to gold and
/// orange at the edges, the ground is bleached pale near the horizon,
/// their shadows fall long toward the viewer and a warm rim of light
/// rounds each figure; palms stand in the heat haze, a mirage under them.
class WalkOut extends PosterPainter {
  const WalkOut();

  @override
  LayoutPlan get plan => const LayoutPlan(
    cast: [
      CastShot('walk', ShotView(0.12, 0.06, fov: 26)),
      CastShot('walk', ShotView(0.0, 0.03, fov: 26)),
      CastShot('walk', ShotView(-0.12, 0.06, fov: 26)),
    ],
    // (From behind and a little above, its doors up.)
    cars: [ShotView(math.pi + 0.12, -0.07, fov: 22)],
    carPose: CarPose({
      'door.left': 1,
      'door.right': 1,
      'door.front.left': 1,
      'door.front.right': 1,
    }),
  );

  @override
  ui.Rect get photo => posterRect;

  static const _hz = 600.0;
  static const _sun = ui.Offset(300, 540);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final hot = mix(t.pop, _white, 0.82);
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      // The sky: burnt gold at the top, through yellow, to white heat at
      // the horizon.
      vertical(
        c,
        const ui.Rect.fromLTRB(0, 0, 600, _hz),
        [
          mix(t.accent, const ui.Color(0xFFC0501A), 0.35),
          mix(t.accent, t.pop, 0.55),
          mix(t.pop, _white, 0.35),
          hot,
        ],
        [0, 0.32, 0.72, 1],
      );
      // The sun's glare round the car and the heads.
      c.drawCircle(
        _sun,
        430,
        ui.Paint()
          ..shader = ui.Gradient.radial(
            _sun,
            430,
            [
              _white,
              _white.withValues(alpha: 0.95),
              hot.withValues(alpha: 0.6),
              hot.withValues(alpha: 0),
            ],
            [0, 0.3, 0.62, 1],
          ),
      );
      _ground(c, a, hot);
      // Palms far off in the haze, each with a wavering mirage under it.
      final haze = mix(t.accent, hot, 0.35);
      for (final (x, h, lean, al) in [
        (34.0, 112.0, 0.1, 0.62),
        (70.0, 84.0, -0.08, 0.5),
        (108.0, 64.0, 0.14, 0.4),
        (500.0, 96.0, -0.12, 0.55),
        (548.0, 122.0, 0.08, 0.62),
        (585.0, 70.0, -0.05, 0.45),
      ]) {
        final col = haze.withValues(alpha: al);
        palm(c, ui.Offset(x, _hz + 3), h, col, lean: lean);
        // (The mirage: the palm again upside down, squashed, faint.)
        c.save();
        c.translate(x, _hz + 3);
        c.scale(1, -0.22);
        palm(
          c,
          ui.Offset.zero,
          h,
          haze.withValues(alpha: al * 0.35),
          lean: lean,
        );
        c.restore();
      }
      // Two nearer palms, dark against the glare.
      final dark = mix(t.deep, t.accent, 0.4);
      for (final (x, h, lean) in [(26.0, 196.0, 0.12), (578.0, 168.0, -0.1)]) {
        palm(
          c,
          ui.Offset(x, _hz + 6),
          h,
          dark.withValues(alpha: 0.82),
          lean: lean,
        );
      }
      // The heat shimmer along the horizon.
      c.drawRect(
        const ui.Rect.fromLTRB(0, _hz - 14, 600, _hz + 18),
        ui.Paint()
          ..color = hot.withValues(alpha: 0.75)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 7),
      );
    }
    // The car behind them, its doors up.
    if (a.cars.isNotEmpty) {
      final car = a.cars.first;
      const w = 330.0;
      final h = w / car.aspect;
      final cr = ui.Rect.fromLTWH(300 - w / 2, 660 - h, w, h);
      _sunShadow(c, ui.Offset(cr.center.dx, cr.bottom - 8), w * 0.95, t.deep);
      drawCut(c, car, cr, paint: tinted(t.pop, 0.12, light: 0.97));
      _sunRim(c, car, cr, hot, 3.5, 0.55);
    }
    final n = a.cast.length;
    final feet = switch (n) {
      1 => const [ui.Offset(300, 780)],
      2 => const [ui.Offset(190, 780), ui.Offset(410, 780)],
      _ => const [
        ui.Offset(166, 778),
        ui.Offset(302, 718),
        ui.Offset(440, 786),
      ],
    };
    final tall = n == 3 ? const [350.0, 285.0, 350.0] : const [380.0, 380.0];
    final order = n == 3 ? [1, 0, 2] : List.generate(n, (i) => i);
    for (final i in order) {
      final fig = a.cast[i];
      final r = placeAt(fig, feet[i], tall[i % tall.length]);
      _sunShadow(c, feet[i], r.width * 0.8, t.deep);
      footShadow(c, feet[i], r.width * 0.5, alpha: 0.4, color: t.deep);
      drawCut(c, fig, r, paint: tinted(t.accent, 0.1, light: 0.96));
      _sunRim(c, fig, r, hot, 4, 0.8);
      final mouth = fig.marks['mouth'];
      if (mouth != null) {
        final m = ui.Offset(
          r.left + mouth.first.dx * r.width,
          r.top + mouth.first.dy * r.height,
        );
        _vapour(c, m, r.height, m.dx >= 300 ? 1 : -1, a.seed + i);
      }
    }
    // The low sun's warm haze over it all, strongest at the horizon.
    c.drawRect(
      posterRect,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          const ui.Offset(0, 300),
          const ui.Offset(0, 900),
          [
            t.pop.withValues(alpha: 0.05),
            hot.withValues(alpha: 0.18),
            t.accent.withValues(alpha: 0.08),
          ],
          [0, 0.4, 1],
        ),
    );
  }

  /// The ground: sun-bleached at the horizon, rust and ochre dust toward
  /// us, mottled in flat patches that grow as they come near, streaked
  /// across, gritty, with faint tyre tracks running in to the car.
  void _ground(ui.Canvas c, PosterArt a, ui.Color hot) {
    final t = a.theme;
    final rnd = math.Random(a.seed + 41);
    const g = ui.Rect.fromLTRB(0, _hz, 600, 900);
    const sand = ui.Color(0xFFE6C690);
    const ochre = ui.Color(0xFFD29A58);
    const rust = ui.Color(0xFFB8643A);
    vertical(
      c,
      g,
      [mix(hot, sand, 0.35), sand, mix(ochre, t.accent, 0.2), rust],
      [0, 0.18, 0.55, 1],
    );
    double depth(double y) => (y - _hz) / (900 - _hz);
    // Flat mottled patches, light and dark, bigger as they come near.
    for (var i = 0; i < 900; i++) {
      final y = _hz + 2 + math.pow(rnd.nextDouble(), 1.2) * (900 - _hz);
      final k = depth(y);
      final w = 8 + k * k * 140 * (0.4 + rnd.nextDouble());
      final light = rnd.nextBool();
      c.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(rnd.nextDouble() * 640 - 20, y),
          width: w,
          height: w * (0.08 + k * 0.12),
        ),
        ui.Paint()
          ..color = (light ? const ui.Color(0xFFF6E2B8) : rust).withValues(
            alpha: (light ? 0.12 : 0.1) + rnd.nextDouble() * 0.1,
          )
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 1 + w * 0.08),
      );
    }
    // Long streaks of redder dust across, tight near the horizon.
    for (var i = 0; i < 60; i++) {
      final y = _hz + 3 + math.pow(rnd.nextDouble(), 1.8) * (900 - _hz);
      final k = depth(y);
      final x = rnd.nextDouble() * 600 - 60;
      c.drawLine(
        ui.Offset(x, y),
        ui.Offset(x + 60 + rnd.nextDouble() * 260, y + (k - 0.5) * 2),
        ui.Paint()
          ..strokeWidth = 0.5 + k * 2.5
          ..color = (i.isEven ? const ui.Color(0xFF9C4A26) : _white).withValues(
            alpha: 0.07 + (1 - k) * 0.1,
          )
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 0.4 + k),
      );
    }
    // Faint tyre tracks from the foot up to the car's rear wheels.
    for (final (x0, x1) in [
      (150.0, 214.0),
      (190.0, 232.0),
      (450.0, 384.0),
      (410.0, 368.0),
    ]) {
      final p = ui.Path()
        ..moveTo(x0, 900)
        ..quadraticBezierTo((x0 + x1) / 2 + (x0 - 300) * 0.2, 760, x1, 652);
      c.drawPath(
        p,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 7
          ..shader = ui.Gradient.linear(
            const ui.Offset(0, 900),
            const ui.Offset(0, 652),
            [
              const ui.Color(0xFF7A3E1E).withValues(alpha: 0.16),
              const ui.Color(0xFF7A3E1E).withValues(alpha: 0.03),
            ],
          )
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 1.6),
      );
    }
    // Grit and pebbles: specks everywhere, bigger and lit on top near us.
    final speck = ui.Paint();
    for (var i = 0; i < 4200; i++) {
      final y = _hz + math.pow(rnd.nextDouble(), 0.8) * (900 - _hz);
      final k = depth(y);
      speck.color =
          (rnd.nextDouble() < 0.65
                  ? const ui.Color(0xFF6A3418)
                  : const ui.Color(0xFFFFF0D0))
              .withValues(alpha: 0.12 + rnd.nextDouble() * 0.3);
      c.drawCircle(
        ui.Offset(rnd.nextDouble() * 600, y),
        0.25 + k * rnd.nextDouble() * 1.1,
        speck,
      );
    }
    for (var i = 0; i < 90; i++) {
      final y = _hz + 100 + rnd.nextDouble() * (800 - _hz);
      final k = depth(y);
      final o = ui.Offset(rnd.nextDouble() * 600, y);
      final r = 0.8 + k * rnd.nextDouble() * 2.6;
      c.drawOval(
        ui.Rect.fromCenter(
          center: o.translate(r * 0.4, r * 0.5),
          width: r * 2.6,
          height: r,
        ),
        ui.Paint()..color = const ui.Color(0xFF5A2A12).withValues(alpha: 0.3),
      );
      c.drawOval(
        ui.Rect.fromCenter(center: o, width: r * 2, height: r * 1.1),
        ui.Paint()..color = mix(ochre, _white, 0.3),
      );
    }
  }

  /// A cloud of vapour blown from the lips at [m], drifting up and out to
  /// the side [side] (1: right): puffs swelling and thinning as they go.
  void _vapour(ui.Canvas c, ui.Offset m, double size, double side, int seed) {
    final rnd = math.Random(seed * 13 + 7);
    final s = size / 350;
    // (Grey-violet in its shade, so it shows against the glare, lit warm
    // white along its top.)
    for (final lit in [false, true]) {
      final r0 = math.Random(seed * 13 + 7);
      for (var i = 0; i < 26; i++) {
        final f = i / 25;
        final o = m.translate(
          side * (8 + f * 120) * s + (r0.nextDouble() - 0.5) * 14 * s,
          (-2 - f * 96 + math.sin(f * 6) * 10) * s,
        );
        final r = (4 + f * 34) * s * (0.75 + r0.nextDouble() * 0.5);
        final a = (0.8 - f * 0.55) * (0.7 + rnd.nextDouble() * 0.3);
        c.drawCircle(
          lit ? o.translate(-side * r * 0.15, -r * 0.3) : o,
          lit ? r * 0.7 : r,
          ui.Paint()
            ..color =
                (lit ? const ui.Color(0xFFFFFCF4) : const ui.Color(0xFFB8AEB8))
                    .withValues(alpha: lit ? a * 0.8 : a * 0.75)
            ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, r * 0.32),
        );
      }
    }
  }

  /// The shadow a sun low behind throws toward the viewer from feet at
  /// [foot]: short, dark at the feet and soft as it runs out.
  void _sunShadow(ui.Canvas c, ui.Offset foot, double w, ui.Color color) {
    final r = ui.Rect.fromLTWH(foot.dx - w / 2, foot.dy - 6, w, w * 0.42);
    c.drawOval(
      r,
      ui.Paint()
        ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [
          color.withValues(alpha: 0.5),
          color.withValues(alpha: 0),
        ])
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, w * 0.06),
    );
  }

  /// The sun's rim round [cut] (drawn at [r]): a soft warm light just
  /// outside its edge, brightest along its top and its sides.
  void _sunRim(
    ui.Canvas c,
    Cutout cut,
    ui.Rect r,
    ui.Color light,
    double width,
    double alpha,
  ) {
    c.saveLayer(r.inflate(width * 4), ui.Paint());
    c.saveLayer(
      r.inflate(width * 4),
      ui.Paint()
        ..imageFilter = ui.ImageFilter.blur(sigmaX: width, sigmaY: width),
    );
    drawCut(
      c,
      cut,
      r.inflate(width * 0.6),
      paint: flat(light.withValues(alpha: alpha)),
    );
    c.restore();
    // (Only outside the figure: its own pixels cut the light away.)
    drawCut(c, cut, r, paint: ui.Paint()..blendMode = ui.BlendMode.dstOut);
    c.restore();
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    final burnt = mix(t.accent, const ui.Color(0xFF7A2A0A), 0.45);
    // The print's sun-burnt edges: deeper at the top corners, sprayed.
    c.drawRect(
      posterRect,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          const ui.Offset(300, 520),
          640,
          [burnt.withValues(alpha: 0), burnt.withValues(alpha: 0.55)],
          [0.62, 1],
        ),
    );
    final rnd = math.Random(a.seed + 23);
    final spray = ui.Paint();
    for (var i = 0; i < 1400; i++) {
      final edge = rnd.nextInt(4);
      final d = math.pow(rnd.nextDouble(), 2.6).toDouble() * 60;
      final along = rnd.nextDouble();
      final p = switch (edge) {
        0 => ui.Offset(along * 600, d),
        1 => ui.Offset(along * 600, 900 - d * 0.6),
        2 => ui.Offset(d * 0.8, along * 900),
        _ => ui.Offset(600 - d * 0.8, along * 900),
      };
      spray.color = burnt.withValues(alpha: 0.25 + rnd.nextDouble() * 0.5);
      c.drawCircle(p, 0.4 + rnd.nextDouble() * 1.3, spray);
    }
    final ink = mix(t.deep, _black, 0.6);
    // The names along the top, spread like billing.
    final names = a.lines.take(3).toList();
    if (names.isNotEmpty) {
      final w = 548 / names.length;
      for (final (i, nm) in names.indexed) {
        final run = fitWidth(
          nm.toUpperCase(),
          TypeStyle(PosterFonts.small, weight: 0.18, tracking: 0.9),
          w - 34,
          aspect: 1.15,
          maxDot: 4.2,
        );
        run.paint(c, 26 + w * i + (w - run.width) / 2, 36, ink);
      }
    }
    if (a.design.tagline.isNotEmpty) {
      final tag = fitWidth(
        a.design.tagline.toUpperCase(),
        TypeStyle(PosterFonts.small, weight: 0.15, tracking: 0.6),
        340,
        aspect: 1.1,
        maxDot: 2.4,
      );
      tag.paint(c, 300 - tag.width / 2, 836, mix(t.accent, _black, 0.25));
    }
    if (a.title.isNotEmpty) {
      // The band: rough rules above and below, the title's heavy capitals
      // stamped between, worn through in specks and dragged scratches.
      const band = ui.Rect.fromLTRB(26, 118, 574, 268);
      c.saveLayer(band.inflate(24), ui.Paint());
      final rough = ui.Paint()..color = ink;
      for (final (y0, y1) in [
        (band.top, band.top + 12.0),
        (band.bottom - 12, band.bottom),
      ]) {
        c.drawRect(ui.Rect.fromLTRB(band.left, y0, band.right, y1), rough);
        // (Ragged edges.)
        for (var x = band.left; x < band.right; x += 2 + rnd.nextDouble() * 4) {
          final up = rnd.nextDouble() * 2.6;
          c.drawRect(ui.Rect.fromLTWH(x, y0 - up, 3, up + 1), rough);
          final dn = rnd.nextDouble() * 2.6;
          c.drawRect(ui.Rect.fromLTWH(x, y1 - 1, 3, dn + 1), rough);
        }
      }
      final run = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(
          PosterFonts.small,
          weight: 0.12,
          tracking: 0.6,
          smooth: false,
        ),
        520,
        aspect: 1.15,
        maxDot: 24,
      );
      run.paint(
        c,
        300 - run.width / 2,
        band.center.dy - run.inkHeight / 2,
        ink,
      );
      // Scratches dragged across the letters, then the specks.
      final cut = ui.Paint()..blendMode = ui.BlendMode.dstOut;
      for (var i = 0; i < 9; i++) {
        final y = band.top + 22 + rnd.nextDouble() * (band.height - 44);
        final x = band.left + rnd.nextDouble() * band.width * 0.6;
        cut.color = _black.withValues(alpha: 0.6 + rnd.nextDouble() * 0.4);
        c.drawRect(
          ui.Rect.fromLTWH(
            x,
            y,
            60 + rnd.nextDouble() * 240,
            0.8 + rnd.nextDouble() * 1.8,
          ),
          cut,
        );
      }
      distress(c, band.inflate(6), a.seed, amount: 0.7);
      c.restore();
    }
    final more = a.lines.skip(3).toList();
    if (more.isNotEmpty) {
      _centredLines(
        c,
        more,
        300,
        872 - (more.length - 1) * 12,
        _smallType(1.2, weight: 0.08),
        mix(t.deep, _black, 0.3),
        gap: 3,
        maxWidth: 520,
      );
    }
    grain(c, posterRect, a.seed, amount: 1.3);
  }
}

// ---------------------------------------------------------------- 12

/// The skate magazine cover: the masthead huge across the top, leaning
/// forward, a rider caught in the air over a big steel ledge on a bridge
/// in the mist, the city faint beyond, the issue number by the masthead.
class SkateMag extends PosterPainter {
  const SkateMag();

  @override
  LayoutPlan get plan => const LayoutPlan(
    rider: CastShot('crouch', ShotView(0.7, -0.08, fov: 26)),
  );

  @override
  ui.Rect get photo => posterRect;

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      vertical(
        c,
        posterRect,
        [
          const ui.Color(0xFFD9DCDD),
          const ui.Color(0xFFC4C8CA),
          const ui.Color(0xFF8E9295),
        ],
        [0, 0.55, 1],
      );
      // The city, faint in the mist.
      skyline(
        c,
        posterRect,
        520,
        60,
        const ui.Color(0xFFB4B9BC),
        const ui.Color(0xFFB4B9BC),
        a.seed,
        windows: 0,
      );
      // The bridge: a tower, its cables, the deck running off.
      final steel = ui.Paint()..color = const ui.Color(0xFF8A9094);
      c.drawRect(const ui.Rect.fromLTRB(400, 150, 414, 560), steel);
      c.drawRect(const ui.Rect.fromLTRB(456, 160, 470, 570), steel);
      for (final y in <double>[180, 300, 420]) {
        c.drawRect(ui.Rect.fromLTRB(400, y, 470, y + 10), steel);
      }
      final cable = ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const ui.Color(0xFF7A8084);
      c.drawPath(
        ui.Path()
          ..moveTo(100, 470)
          ..quadraticBezierTo(260, 480, 407, 160),
        cable,
      );
      c.drawPath(
        ui.Path()
          ..moveTo(462, 165)
          ..quadraticBezierTo(540, 380, 640, 420),
        cable,
      );
      for (var x = 140.0; x < 400; x += 22) {
        final y = 470 - math.pow((x - 100) / 307, 2) * 310;
        c.drawLine(
          ui.Offset(x, y.toDouble()),
          ui.Offset(x, 545),
          cable..strokeWidth = 0.8,
        );
      }
      cable.strokeWidth = 2;
      // The road deck and its lanes.
      c.drawPath(
        ui.Path()
          ..moveTo(0, 900)
          ..lineTo(600, 900)
          ..lineTo(600, 600)
          ..lineTo(430, 545)
          ..lineTo(300, 548)
          ..close(),
        ui.Paint()..color = const ui.Color(0xFF6E7276),
      );
      final lane = ui.Paint()..color = const ui.Color(0xFFDADADA);
      for (var i = 0; i < 6; i++) {
        final y = 560 + i * i * 9.0;
        c.drawRect(
          ui.Rect.fromLTWH(440 + i * 14.0, y, 2 + i * 0.6, 6 + i * 3.0),
          lane,
        );
      }
      // The ledge: a big steel wedge with ribs and rivets, front left.
      final wedge = ui.Path()
        ..moveTo(30, 900)
        ..lineTo(70, 520)
        ..lineTo(170, 500)
        ..lineTo(300, 900)
        ..close();
      c.drawPath(wedge, ui.Paint()..color = const ui.Color(0xFF9CA2A6));
      c.drawPath(
        ui.Path()
          ..moveTo(170, 500)
          ..lineTo(300, 900)
          ..lineTo(330, 900)
          ..lineTo(186, 498)
          ..close(),
        ui.Paint()..color = const ui.Color(0xFF6E7478),
      );
      final rib = ui.Paint()
        ..strokeWidth = 2
        ..color = const ui.Color(0xFF7E8488);
      for (var k = 1; k < 6; k++) {
        final s = k / 6;
        c.drawLine(
          ui.Offset(70 - 40 * s * 0 + 100 * s, 520 - 20 * s),
          ui.Offset(30 + 270 * s, 900),
          rib,
        );
      }
      final rivet = ui.Paint()..color = const ui.Color(0xFF5E6468);
      for (var k = 0; k < 14; k++) {
        c.drawCircle(ui.Offset(72 + k * 7.0, 520 - k * 1.4 + 6), 1.4, rivet);
      }
    }
    if (a.rider != null) {
      final rr = fitIn(
        a.rider!,
        const ui.Rect.fromLTRB(20, 200, 330, 520),
        alignY: 1,
      );
      drawCut(c, a.rider!, rr);
    }
    // Mist.
    c.drawRect(
      posterRect,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          const ui.Offset(0, 100),
          const ui.Offset(0, 600),
          [const ui.Color(0x55E8EAEB), const ui.Color(0x00E8EAEB)],
        ),
    );
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    if (a.title.isNotEmpty) {
      final mast = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(PosterFonts.comic, weight: 0.28, tracking: 0.2, slant: 0.18),
        540,
        aspect: 1.5,
        maxDot: 14,
      );
      outlined(c, mast, 300 - mast.width / 2, 22, t.accent, _black, 2.6);
      if (a.design.year.isNotEmpty) {
        final n = TypeRun(
          a.design.year,
          TypeStyle(PosterFonts.block, dotW: 2.6, weight: 0.1),
        );
        final ctr = ui.Offset(300 + mast.width / 2 - 6, 30 + mast.inkHeight);
        c.drawCircle(
          ctr,
          math.max(n.width, n.inkHeight) / 2 + 7,
          ui.Paint()..color = _black,
        );
        n.paint(c, ctr.dx - n.width / 2, ctr.dy - n.inkHeight / 2, _white);
      }
    }
    final small = [
      if (a.design.tagline.isNotEmpty) a.design.tagline,
      ...a.lines,
    ];
    if (small.isNotEmpty) {
      final box = ui.Rect.fromLTRB(420, 880 - small.length * 13 - 10, 588, 888);
      c.drawRect(box, ui.Paint()..color = _white);
      var y = box.top + 6;
      for (final l in small) {
        paintLeft(c, l, _smallType(0.95), box.left + 6, y, _black);
        y += 13;
      }
    }
    grain(c, posterRect, a.seed, amount: 1.4);
  }
}

// ---------------------------------------------------------------- 13

/// The one-colour gig poster on kraft paper: everything in one ink. The
/// name hand-lettered big and uneven across the top, the performer
/// printed below it in the ink, the tagline in a tilted badge, the typed
/// lines each in its own box down the right, the year boxed at the foot.
class KraftGig extends PosterPainter {
  const KraftGig();

  @override
  LayoutPlan get plan =>
      const LayoutPlan(cast: [CastShot('mic', ShotView(0.3, -0.05, fov: 26))]);

  @override
  ui.Rect get photo => const ui.Rect.fromLTRB(30, 150, 400, 860);

  static ui.Color _paper(PosterTheme t) =>
      mix(const ui.Color(0xFFD8B48A), t.paint, 0.06);

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final r = photo;
    final ink = mix(t.accent, t.deep, 0.25);
    if (a.picture != null) {
      drawCover(c, a.picture!, r, paint: oneInk(ink, contrast: 1.8));
    }
    if (a.cast.isNotEmpty) {
      final fig = a.cast.first;
      final rr = placeAt(
        fig,
        ui.Offset(r.center.dx, r.bottom + 160),
        860,
        real: false,
      );
      drawCut(c, fig, rr, paint: oneInk(ink, contrast: 2.1, lift: 0.08));
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    final ink = mix(t.accent, t.deep, 0.25);
    paper(c, posterRect, _paper(t), a.seed, fibres: 1.4);
    c.saveLayer(posterRect, ui.Paint()..blendMode = ui.BlendMode.multiply);
    drawPhoto(c, shot);
    c.restore();
    // The name: each letter on its own, a little bigger or smaller, up or
    // down, as if lettered by hand.
    if (a.title.isNotEmpty) {
      final s = a.title.toUpperCase();
      final base = fitWidth(
        s,
        TypeStyle(PosterFonts.hand, weight: 0.7, tracking: 1),
        520,
        aspect: 1.5,
        maxDot: 16,
      );
      final rnd = math.Random(a.seed + 11);
      var x = 300 - base.width / 2;
      for (final (i, ch) in s.runes.indexed) {
        final k = 0.88 + rnd.nextDouble() * 0.3;
        final g = TypeRun(
          String.fromCharCode(ch),
          base.style.sized(base.style.dotW * k, base.style.h * k),
        );
        c.save();
        c.translate(
          x + g.width / 2,
          40 + base.inkHeight / 2 + (rnd.nextDouble() - 0.5) * 14,
        );
        c.rotate((rnd.nextDouble() - 0.5) * 0.12);
        g.paint(c, -g.width / 2, -g.inkHeight / 2, ink);
        c.restore();
        x += i + 1 < base.pens.length
            ? (base.pens[i + 1] - base.pens[i]) * base.style.dotW
            : g.width;
      }
    }
    final line = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = ink;
    if (a.design.tagline.isNotEmpty) {
      final tag = fitWidth(
        a.design.tagline.toUpperCase(),
        TypeStyle(PosterFonts.block, weight: 0.12),
        150,
        aspect: 1.15,
        maxDot: 5,
      );
      c.save();
      c.translate(470, 196);
      c.rotate(-0.08);
      final box = ui.Rect.fromLTWH(
        -tag.width / 2 - 10,
        -tag.inkHeight / 2 - 8,
        tag.width + 20,
        tag.inkHeight + 16,
      );
      c.drawRect(box, line);
      tag.paint(c, -tag.width / 2, -tag.inkHeight / 2, ink);
      c.restore();
    }
    var y = 250.0;
    for (final l in a.lines) {
      if (y > 780) break;
      final run = fitWidth(
        l.toUpperCase(),
        TypeStyle(PosterFonts.block, weight: 0.1),
        150,
        aspect: 1.2,
        maxDot: 3.2,
      );
      final box = ui.Rect.fromLTWH(400, y, 170, run.inkHeight + 16);
      c.drawRect(box, ui.Paint()..color = ink);
      run.paint(c, box.left + 10, y + 8, _paper(t));
      y += box.height + 10;
    }
    if (a.design.year.isNotEmpty) {
      final run = fitWidth(
        a.design.year.toUpperCase(),
        TypeStyle(PosterFonts.block, weight: 0.14),
        300,
        aspect: 1.2,
        maxDot: 6,
      );
      final box = ui.Rect.fromLTWH(
        300 - run.width / 2 - 12,
        812,
        run.width + 24,
        run.inkHeight + 18,
      );
      c.drawRect(box, line);
      run.paint(c, box.left + 12, box.top + 9, ink);
    }
    printWear(c, posterRect, a.seed, paper: _paper(t), amount: 0.6);
    grain(c, posterRect, a.seed, amount: 1.5);
  }
}
