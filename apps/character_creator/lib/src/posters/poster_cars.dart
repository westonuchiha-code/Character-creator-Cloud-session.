// The car posters: one person with one tuned car, shot together (the
// person really sits on the bonnet or leans on the side: poster_shoot's
// shootDuo), in three layouts: on a flat colour seen from the front, in
// a place (a room or an outdoor area of the Room Creator), and at an
// angle before big type. Each also makes a sticker: the two cut out with
// a white edge. The show cars and their drivers are ours (Car Creator
// parts, the wardrobe); the banner on a show car's windscreen is the
// car's own typed words.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:room_kit/room_kit.dart'
    show garageHangoutShowcase, DayTime, townStreetsSample, withTimeOfDay;

import 'poster_design.dart';
import 'poster_layouts.dart';
import 'poster_paint.dart';
import 'poster_shoot.dart';
import 'poster_type.dart';

const _white = ui.Color(0xFFFFFFFF);
const _black = ui.Color(0xFF000000);

// ------------------------------------------------------------ show cars

CarDesign _show(
  String name,
  String body,
  Map<String, String> parts,
  Map<String, int> colors,
  String banner,
) => CarKit.repair(
  CarDesign(
    name: name,
    parts: {'body': body, 'banner': 'text', ...parts},
    colors: colors,
    texts: {CarTexts.banner: banner},
  ),
);

/// The show cars (a poster's car ref `show:<id>`): tuned cars made of
/// Car Creator parts, each with its own words on the windscreen banner.
final posterShowCars = <String, CarDesign>{
  // A lowered coupe in deep teal: lip, eyelids, mesh grille, deep dish.
  'show:coupe': _show(
    'Show coupe',
    'retroCoupe',
    {
      'bumperF': 'lip',
      'grille': 'mesh',
      'lightCovers': 'eyelids',
      'fogLamps': 'roundYellow',
      'skirts': 'aero',
      'wing': 'ducktail',
      'rim': 'deepDish',
      'rimFinish': 'polishedLip',
      'tyre': 'stretched',
      'ride': 'lowered',
      'camber': 'mild',
      'mirrors': 'aero',
      'twoTone': 'mono',
      'paintFinish': 'solid',
      'seats': 'racing',
      'rollCage': 'half',
      'towHook': 'strap',
    },
    {'paint': 0xFF0F6E78, 'rim': 0xFFF2EEE2, 'accent': 0xFFE8442E},
    'DAY OFF CLUB',
  ),
  // A roadster in cream with a wide-mouth front and a low wing.
  'show:roadster': _show(
    'Show roadster',
    'roadster',
    {
      'bumperF': 'wideMouth',
      'grille': 'intercooler',
      'lightCovers': 'yellow',
      'skirts': 'plain',
      'wing': 'gtLow',
      'overfenders': 'riveted',
      'rim': 'spoke6',
      'rimFinish': 'gold',
      'ride': 'lowered',
      'camber': 'mild',
      'twoTone': 'mono',
      'exhaust': 'twin',
      'underglow': 'sides',
    },
    {'paint': 0xFFEDE3C8, 'rim': 0xFFC9A03A, 'glow': 0xFFFF4FA8},
    'FITMENT',
  ),
  // A hot hatch in lime: aero front, high wing, bonnet vents.
  'show:hatch': _show(
    'Show hatch',
    'hotHatch',
    {
      'bumperF': 'aero',
      'grille': 'mesh',
      'headlights': 'slant',
      'fogLamps': 'square',
      'skirts': 'aero',
      'wing': 'gtHigh',
      'bonnet': 'twinVents',
      'overfenders': 'bubble',
      'rim': 'split5',
      'rimFinish': 'gunmetal',
      'tyre': 'slick',
      'ride': 'lowered',
      'camber': 'mild',
      'twoTone': 'mono',
      'livery': 'offsetStripe',
      'aeroFinish': 'black',
    },
    {
      'paint': 0xFFB4E01E,
      'rim': 0xFF2A2A30,
      'livery1': 0xFF16161C,
      'livery2': 0xFFFFFFFF,
    },
    'ROCKET CLUB',
  ),
};

/// The car a poster's ref names if it is a show car.
CarDesign? posterShowCar(String ref) => posterShowCars[ref];

// --------------------------------------------------------- show drivers

CharacterDesign _dressed(
  String who,
  String name, {
  String? top,
  String? outer,
  String? bottom,
  String? shoes,
  String? socks,
  Map<String, int> colors = const {},
}) {
  final d = castDesigns.firstWhere((c) => c.name == who);
  return d.copyWith(
    name: name,
    top: top,
    outer: outer,
    outerOpen: true,
    bottom: bottom,
    shoes: shoes,
    socks: socks,
    colors: {...d.colors, ...colors},
  );
}

/// The show drivers (a poster's cast ref `show:<id>`): cast members
/// dressed from the wardrobe for a day at the car meet.
final posterShowCast = <String, CharacterDesign>{
  // Braid in a red bomber over a white tee, denim shorts, high-tops.
  'show:bomber': _dressed(
    'Braid',
    'Braid (car meet)',
    top: 'tee_boxy_oversized',
    outer: 'jacket_crop_bomber',
    bottom: 'shorts_short',
    shoes: 'shoe_skate_mid',
    socks: 'socks_crew_white',
    colors: {
      ColorChannel.top: 0xFFF6F2EA,
      ColorChannel.under: 0xFFF6F2EA,
      ColorChannel.accent: 0xFFE8442E,
      ColorChannel.outer: 0xFFE8442E,
      ColorChannel.trim: 0xFFF6F2EA,
      ColorChannel.bottom: 0xFF3F6FA8,
      ColorChannel.shoe: 0xFFF6F4EE,
      ColorChannel.sole: 0xFFF6F4EE,
      ColorChannel.sock: 0xFFF6F4EE,
    },
  ),
};

/// The character a poster's ref names if it is a show driver.
CharacterDesign? posterShowDriver(String ref) => posterShowCast[ref];

// ------------------------------------------------------------- settings

/// The places a car poster can be shot in (a design's `setting`).
final posterSettings = <PosterSetting>[
  // The tin garage hangout: the car in the bay behind the shutter.
  PosterSetting('garage', 'Tin garage', () => garageHangoutShowcase, x: 2.1),
  // The town's shop street after dark, the lamps on.
  PosterSetting(
    'street',
    'Town street at night',
    () => withTimeOfDay(townStreetsSample, DayTime.night),
    x: 54,
    z: -1.8,
    turn: math.pi / 2,
  ),
];

PosterSetting posterSetting(String id) => posterSettings.firstWhere(
  (s) => s.id == id,
  orElse: () => posterSettings.first,
);

// -------------------------------------------------------------- helpers

TypeStyle _small(double dot, {double weight = 0}) =>
    TypeStyle(PosterFonts.small, dotW: dot, weight: weight, smooth: dot > 1.6);

/// The car's shadow on a flat ground: its footprint as the shot saw it,
/// in one flat tone.
void _flatShadow(ui.Canvas c, Cutout cut, ui.Rect r, ui.Color color) {
  final m = cut.marks['shadow'];
  if (m == null || m.length < 3) return;
  final p = ui.Path();
  for (final (i, o) in m.indexed) {
    final q = ui.Offset(r.left + o.dx * r.width, r.top + o.dy * r.height);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  p.close();
  c.drawPath(
    p,
    ui.Paint()
      ..color = color
      ..style = ui.PaintingStyle.fill,
  );
  c.drawPath(
    p,
    ui.Paint()
      ..color = color
      ..style = ui.PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeWidth = r.width * 0.03,
  );
}

/// What every car layout's sticker is: the two cut out, big, on nothing.
void _stickerCut(ui.Canvas c, PosterArt a) {
  final duo = a.duo;
  if (duo == null) return;
  drawCut(c, duo.cut, fitIn(duo.cut, stickerRect.deflate(34)));
}

/// The sticker's design size (poster units).
const stickerRect = ui.Rect.fromLTWH(0, 0, 600, 600);

// ---------------------------------------------------------------- flat

/// On the bonnet: the car seen from the front and a little above, its
/// driver sitting on the bonnet's edge, alone on one flat colour; the
/// title small in a corner, its kana down the side.
class CarBonnet extends PosterPainter {
  const CarBonnet();

  @override
  LayoutPlan get plan => const LayoutPlan(
    duo: DuoShot(CarSpot.bonnet, 'bonnetSit', ShotView(0, -0.3, fov: 20)),
  );

  @override
  ui.Rect get photo => posterRect;

  ui.Color _ground(PosterArt a) =>
      a.design.themeCar ? a.theme.pop : a.theme.paint;

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final g = _ground(a);
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
    } else {
      c.drawRect(posterRect, ui.Paint()..color = g);
    }
    final duo = a.duo;
    if (duo == null) return;
    final r = fitIn(
      duo.cut,
      const ui.Rect.fromLTRB(22, 96, 578, 836),
      alignY: 0.2,
    );
    if (a.picture == null) _flatShadow(c, duo.cut, r, mix(g, _black, 0.22));
    drawCut(c, duo.cut, r);
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    final g = _ground(a);
    final ink = g.computeLuminance() > 0.45 ? t.deep : t.paper;
    if (a.title.isNotEmpty) {
      final run = fitWidth(
        a.title.toUpperCase(),
        TypeStyle(PosterFonts.comic, weight: 0.12, tracking: 0.3),
        250,
        aspect: 1.1,
        maxDot: 4.2,
      );
      run.paint(c, 30, 30, ink);
      c.drawRect(
        ui.Rect.fromLTWH(30, 30 + run.inkHeight + 8, run.width, 3),
        ui.Paint()..color = ink,
      );
      if (a.design.tagline.isNotEmpty) {
        paintLeft(
          c,
          a.design.tagline,
          _small(1.5, weight: 0.05),
          30,
          30 + run.inkHeight + 18,
          ink,
        );
      }
    }
    if (a.design.year.isNotEmpty) {
      final y = TypeRun(a.design.year, _small(1.5, weight: 0.05));
      y.paint(c, 570 - y.width, 32, ink);
    }
    if (a.title.isNotEmpty && a.kana.isNotEmpty) {
      // The kana down the right edge, one to a line.
      final style = TypeStyle(PosterFonts.comic, dotW: 2.2, weight: 0.1);
      var y = 64.0;
      for (final ch in a.kana.runes.take(10)) {
        final s = String.fromCharCode(ch);
        if (s == '・' || s == ' ') {
          y += 8;
          continue;
        }
        final r = TypeRun(s == 'ー' ? '|' : s, style);
        r.paint(c, 560 - r.width / 2, y, ink);
        y += r.inkHeight + 6;
      }
    }
    var y = 862.0;
    for (final l in a.lines.take(2).toList().reversed) {
      paintLeft(c, l, _small(1.3), 30, y, ink);
      y -= 14;
    }
    grain(c, posterRect, a.seed, amount: 0.5);
  }

  @override
  void paintSticker(ui.Canvas c, PosterArt a) => _stickerCut(c, a);
}

// --------------------------------------------------------------- place

/// In a place: the car parked in a room or an outdoor area of the Room
/// Creator, its driver leaning on it, the whole picture to the edges;
/// the title big along the foot over a dark fade, its kana and the
/// lines small over it.
class CarScene extends PosterPainter {
  const CarScene();

  @override
  LayoutPlan get plan => const LayoutPlan(
    duo: DuoShot(
      CarSpot.beside,
      'wheelSquat',
      ShotView(1.05, -0.06, fov: 30),
      along: 0.6,
      out: 0.35,
      face: -0.35,
      aspect: 2 / 3,
      zoom: 1.6,
    ),
  );

  @override
  ui.Rect get photo => posterRect;

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    final duo = a.duo;
    if (duo?.scene != null) {
      drawCover(c, duo!.scene!, posterRect);
    } else {
      vertical(c, posterRect, [t.deep, mix(t.deep, t.accent, 0.3)]);
      if (duo != null) {
        drawCut(
          c,
          duo.cut,
          fitIn(duo.cut, const ui.Rect.fromLTRB(20, 120, 580, 760)),
        );
      }
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    if (a.title.isEmpty && a.lines.isEmpty) return;
    // The fade the words stand on.
    c.drawRect(
      const ui.Rect.fromLTRB(0, 610, 600, 900),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          const ui.Offset(0, 610),
          const ui.Offset(0, 900),
          [
            t.deep.withValues(alpha: 0),
            t.deep.withValues(alpha: 0.86),
            t.deep.withValues(alpha: 0.96),
          ],
          [0, 0.55, 1],
        ),
    );
    var top = 852.0;
    if (a.title.isNotEmpty) {
      final words = a.title.toUpperCase();
      final run = fitWidth(
        words,
        TypeStyle(PosterFonts.block, weight: 0.16, tracking: 0.25),
        540,
        aspect: 1.5,
        maxDot: 9,
      );
      top = 846 - run.inkHeight;
      outlined(c, run, 300 - run.width / 2, top, t.pop, t.deep, 2.5);
      if (a.kana.isNotEmpty) {
        final k = fitWidth(
          a.kana,
          TypeStyle(PosterFonts.dialog, weight: 0.2, tracking: 0.6),
          380,
          maxDot: 3.5,
        );
        k.paint(c, 300 - k.width / 2, top - k.inkHeight - 12, t.ink);
        top -= k.inkHeight + 12;
      }
    }
    if (a.design.tagline.isNotEmpty) {
      paintCentred(c, a.design.tagline, _small(1.6, weight: 0.06), 300, 862, t.ink);
    }
    if (a.design.year.isNotEmpty) {
      final y = TypeRun(a.design.year, _small(1.5, weight: 0.05));
      y.paint(c, 576 - y.width, 24, t.ink);
    }
    var y = 24.0;
    for (final l in a.lines.take(3)) {
      y = paintLeft(c, l, _small(1.4, weight: 0.04), 24, y, t.ink) + 5;
    }
    vignette(c, posterRect, alpha: 0.3);
    grain(c, posterRect, a.seed, amount: 0.8);
  }

  @override
  void paintSticker(ui.Canvas c, PosterArt a) => _stickerCut(c, a);
}

// ---------------------------------------------------------------- type

/// Big type: the car at an angle with its driver leaning on the door,
/// cut out with a white edge over the title stacked huge across a
/// two-colour ground with slanted stripes; the kana on a slanted bar,
/// the lines small along the foot.
class CarType extends PosterPainter {
  const CarType();

  @override
  LayoutPlan get plan => const LayoutPlan(
    duo: DuoShot(
      CarSpot.side,
      'carLean',
      ShotView(0.72, -0.2, fov: 22),
      along: 0.1,
    ),
  );

  @override
  ui.Rect get photo => posterRect;

  @override
  void paintPhoto(ui.Canvas c, PosterArt a) {
    final t = a.theme;
    if (a.picture != null) {
      drawCover(c, a.picture!, posterRect);
      return;
    }
    c.drawRect(posterRect, ui.Paint()..color = t.deep);
    // The slanted block of the pop colour, and thin stripes under it.
    final block = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(600, 0)
      ..lineTo(600, 470)
      ..lineTo(0, 610)
      ..close();
    c.drawPath(block, ui.Paint()..color = t.pop);
    for (final (i, col) in [t.accent, t.paper, t.accent].indexed) {
      final y = 628.0 + i * 20;
      c.drawPath(
        ui.Path()
          ..moveTo(0, y)
          ..lineTo(600, y - 140)
          ..lineTo(600, y - 140 + 9)
          ..lineTo(0, y + 9)
          ..close(),
        ui.Paint()..color = col,
      );
    }
    // Halftone dots fading down the dark part.
    final dot = ui.Paint()..color = mix(t.deep, t.accent, 0.35);
    for (var row = 0; row < 14; row++) {
      for (var col = 0; col < 34; col++) {
        final x = 10.0 + col * 18 + (row.isOdd ? 9 : 0);
        final y = 700.0 + row * 15;
        c.drawCircle(ui.Offset(x, y), 5.2 * (1 - row / 14), dot);
      }
    }
  }

  @override
  void paintPoster(ui.Canvas c, PosterArt a, ui.Image shot) {
    final t = a.theme;
    drawPhoto(c, shot);
    // The title, stacked: a word to a line, each as wide as the poster.
    if (a.title.isNotEmpty) {
      final words = a.title.toUpperCase().split(RegExp(r'\s+')).take(3);
      var y = 34.0;
      for (final w in words) {
        final run = fitWidth(
          w,
          TypeStyle(PosterFonts.block, weight: 0.2, tracking: 0.15),
          548,
          aspect: words.length == 1 ? 2.2 : 1.55,
          maxDot: 16,
        );
        run.paint(c, 26 + 5, y + 6, t.accent);
        run.paint(c, 26, y, t.deep);
        y += run.inkHeight + 20;
      }
    }
    final duo = a.duo;
    if (duo != null) {
      final r = fitIn(
        duo.cut,
        const ui.Rect.fromLTRB(-30, 250, 630, 800),
        alignY: 1,
      );
      _flatShadow(c, duo.cut, r, _black.withValues(alpha: 0.45));
      drawEdged(c, duo.cut, r, width: 5, color: t.paper);
    }
    if (a.title.isNotEmpty && a.kana.isNotEmpty) {
      // The kana on a slanted bar under the car.
      final k = fitWidth(
        a.kana,
        TypeStyle(PosterFonts.comic, weight: 0.1, tracking: 0.8),
        330,
        maxDot: 3.4,
      );
      c.save();
      c.translate(30, 842);
      c.rotate(-0.23);
      c.drawRect(
        ui.Rect.fromLTWH(-10, -8, k.width + 20, k.inkHeight + 16),
        ui.Paint()..color = t.accent,
      );
      k.paint(c, 0, 0, t.paper);
      c.restore();
    }
    if (a.design.year.isNotEmpty) {
      final y = fitWidth(
        a.design.year,
        TypeStyle(PosterFonts.dialog, weight: 0.3),
        120,
        maxDot: 3,
      );
      y.paint(c, 572 - y.width, 800, t.pop);
    }
    var y = 874.0;
    for (final l in a.lines.take(2).toList().reversed) {
      final r = TypeRun(l, _small(1.3, weight: 0.04));
      r.paint(c, 572 - r.width, y, t.paper);
      y -= 14;
    }
    if (a.design.tagline.isNotEmpty) {
      final r = TypeRun(a.design.tagline, _small(1.7, weight: 0.08));
      r.paint(c, 572 - r.width, y - 6, t.paper);
    }
    grain(c, posterRect, a.seed, amount: 0.7);
  }

  @override
  void paintSticker(ui.Canvas c, PosterArt a) => _stickerCut(c, a);
}

// ----------------------------------------------------------- ready-made

/// The ready-made car posters, by id.
final carPosters = <String, PosterDesign>{
  // On the bonnet on a flat marigold: the teal coupe.
  'dayOff': const PosterDesign(
    layout: PosterLayout.carBonnet,
    theme: 'marigold',
    title: 'Day Off',
    kana: 'デイオフ',
    tagline: 'Sunday meet, rain or shine',
    year: 'No. 01',
    cast: [PosterCast('show:bomber', 'bonnetSit')],
    car: 'kei4x4',
    themeCar: false,
  ),
  // At the front wheel, squatting to check the fitment: ink on paper.
  'fitment': const PosterDesign(
    layout: PosterLayout.carScene,
    theme: 'inkPaper',
    title: '',
    cast: [PosterCast('Redline', 'wheelSquat')],
    car: 'show:roadster',
    themeCar: false,
  ),
  // Big type: the lime hatch at an angle.
  'pocketRocket': const PosterDesign(
    layout: PosterLayout.carType,
    theme: 'lime',
    title: 'Pocket Rocket',
    kana: 'ポケットロケット',
    tagline: 'Small car, big noise',
    year: 'No. 03',
    cast: [PosterCast('Static', 'carLean')],
    car: 'show:hatch',
    themeCar: false,
  ),
};
