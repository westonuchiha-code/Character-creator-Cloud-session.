// Poster review sheets (review/posters/): MODE=keika (the first
// showcase), baddies, loser, citypop (the next three), layouts (every
// layout), akira (the big-title layout across bodies, cars and colour
// themes), pd (a public-domain picture finished as a city-pop print),
// collage (small face and reaction pictures of the cast, for papering a
// wall).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';

import 'dart:math' as math;

import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/posters/poster_design.dart';
import 'package:character_creator/src/posters/poster_layouts.dart';
import 'package:character_creator/src/posters/poster_paint.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
import 'package:character_creator/src/posters/poster_type.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = '../../review/posters';
final _mode = Platform.environment['MODE'] ?? 'keika';

CharacterDesign _who(String ref) {
  // ('<name> (vape)': the cast member with a vape wand in the right hand.)
  final vape = ref.endsWith(' (vape)');
  final name = vape ? ref.substring(0, ref.length - 7) : ref;
  final d = [...facetBaseDesigns, ...castDesigns].firstWhere(
    (d) => d.name.toLowerCase() == name.toLowerCase(),
    orElse: () => junoDesign,
  );
  return vape
      ? d.withWeapon(
          WeaponCarry.rightHand,
          const WeaponDesign('rayGun', 'candy'),
        )
      : d;
}

CarDesign _car(String ref) => CarKit.presets.firstWhere(
  (d) => d.body == ref,
  orElse: () => CarKit.presets.firstWhere((d) => d.body == 'hotHatch'),
);

final sources = PosterSources(
  character: _who,
  car: _car,
  otherCars: [for (final b in modelledBodies.keys) _car(b)],
);

const keika = PosterDesign(
  title: 'Keika',
  kana: 'ケイカ',
  theme: 'orangeBlue',
  lines: ['KEIKA', 'ケイカ'],
  cast: [PosterCast('Juno', 'walk')],
  car: 'hotHatch',
);

/// The walk-out: three walking out in front of the gullwing coupe.
const baddies = PosterDesign(
  layout: PosterLayout.walkOut,
  title: 'Baddies',
  theme: 'gold',
  lines: ['BULK', 'REDLINE', 'ROCKET', 'BADDIES'],
  cast: [
    PosterCast('Bulk', 'walk'),
    PosterCast('Redline', 'walk'),
    PosterCast('Rocket (vape)', 'walkVape'),
  ],
  car: 'gullwingCoupe',
  themeCar: false,
);

/// The cut-out burst: Okay before a rainbow burst over a street.
const loser = PosterDesign(
  layout: PosterLayout.burst,
  title: 'Loser',
  theme: 'orangeBlue',
  cast: [PosterCast('Okay', 'bowSmall')],
  car: 'keiTruck',
  themeCar: false,
);

/// The city-pop print: the retro coupe on a night road.
const citypop = PosterDesign(
  layout: PosterLayout.cityPop,
  title: 'Night Drive',
  kana: 'ナイトドライブ',
  theme: 'blue',
  cast: [],
  car: 'retroCoupe',
  themeCar: false,
);

/// The public-domain poster: Frank R. Paul's tripods over a burning town
/// (the cover art of a US science-fiction magazine, August 1927: published
/// in the US before 1931, so public domain; source: Wikimedia Commons,
/// File:Amazing_Stories_1927_08.jpg). Cropped to the art in
/// tool/poster_pd/tripods_1927.jpg, the masthead and printed words painted
/// out.
const tripods = PosterDesign(
  layout: PosterLayout.cityPop,
  title: 'Tripods',
  kana: 'トライポッド',
  theme: 'orangeBlue',
  year: '1927',
  lines: ['FIRE OVER THE TOWN'],
  cast: [],
  car: 'retroCoupe',
  themeCar: false,
);

Future<ui.Image> _readImage(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

Future<void> _save(ui.Image img, String name) async {
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(await pngOf(img));
}

Future<ui.Image> _sheet(List<ui.Image> cells, int cols, int w, int h) async {
  final rows = (cells.length / cols).ceil();
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  const gap = 16;
  final sw = cols * (w + gap) + gap, sh = rows * (h + gap) + gap;
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, sw.toDouble(), sh.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF2A2C30),
  );
  for (final (i, img) in cells.indexed) {
    c.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      ui.Rect.fromLTWH(
        (gap + (i % cols) * (w + gap)).toDouble(),
        (gap + (i ~/ cols) * (h + gap)).toDouble(),
        w.toDouble(),
        h.toDouble(),
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  return rec.endRecording().toImage(sw, sh);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final models = PosterModels(inline: true);

  test('posters: $_mode', () async {
    if (_mode == 'keika') {
      final img = await renderPoster(keika, sources, models, inline: true);
      await _save(img, 'keika.png');
    } else if (const {'baddies', 'loser', 'citypop'}.contains(_mode)) {
      final d = {
        'baddies': baddies,
        'loser': loser,
        'citypop': citypop,
      }[_mode]!;
      final img = await renderPoster(d, sources, models, inline: true);
      await _save(img, '$_mode.png');
    } else if (_mode == 'pd') {
      final pic = await _readImage('tool/poster_pd/tripods_1927.jpg');
      final img = await renderPoster(
        tripods,
        PosterSources(
          character: _who,
          car: _car,
          otherCars: sources.otherCars,
          picture: pic,
        ),
        models,
        inline: true,
      );
      await _save(img, 'tripods.png');
    } else if (_mode == 'pulp') {
      await _save(await _pulp(models), 'pulp_diction.png');
    } else if (_mode == 'collage') {
      await _collage(models);
    } else if (_mode == 'layouts') {
      final cells = <ui.Image>[];
      for (final l in PosterLayout.values) {
        cells.add(
          await renderPoster(
            sampleFor(l),
            sources,
            models,
            width: 600,
            inline: true,
          ),
        );
      }
      await _save(await _sheet(cells, 5, 400, 600), 'layouts.png');
    } else if (_mode == 'one') {
      // One layout big (LAYOUT=<name>), with the Keika words.
      final l = PosterLayout.values.byName(Platform.environment['LAYOUT']!);
      final img = await renderPoster(
        sampleFor(l),
        sources,
        models,
        inline: true,
      );
      await _save(img, 'one_${l.name}.png');
    } else if (_mode == 'akira') {
      final cells = <ui.Image>[];
      final bodies = ['Juno', 'Kei', 'Bo'];
      final cars = modelledBodies.keys.toList();
      final themes = posterThemes;
      final n = [cars.length, themes.length].reduce((a, b) => a > b ? a : b);
      for (var i = 0; i < n; i++) {
        cells.add(
          await renderPoster(
            keika.copyWith(
              theme: themes[i % themes.length].id,
              car: cars[i % cars.length],
              cast: [PosterCast(bodies[i % 3], 'walk')],
            ),
            sources,
            models,
            width: 600,
            inline: true,
          ),
        );
      }
      await _save(await _sheet(cells, 5, 400, 600), 'akira_bases.png');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

/// A sample design of [l] for the sheet: the Keika words, a cast of the
/// three origins.
PosterDesign sampleFor(PosterLayout l) => keika.copyWith(
  layout: l,
  theme: posterThemes[l.index % posterThemes.length].id,
  cast: [
    for (final (i, who) in ['Juno', 'Kei', 'Bo'].indexed)
      PosterCast(who, posePlan(l, i)),
  ],
);

/// The pose a layout starts slot [i] in.
String posePlan(PosterLayout l, int i) {
  final p = painterFor(l).plan;
  if (i < p.cast.length) return p.cast[i].pose;
  return p.rider?.pose ?? 'stand';
}

// ---------------------------------------------------------------- collage

/// Cast members already starring on a poster (Baddies, Loser): left off
/// the collage so the wall shows new faces.
const _onPosters = {'Redline', 'Rocket', 'Bulk', 'Okay'};

/// Full-body shots for the collage: mid-move poses (ones that read at a
/// glance; arms-out holds look stiff this small).
const _moves = [
  'runningMan',
  'cheer',
  'pump',
  'hop',
  'kick',
  'shrug',
  'wave',
  'bboy',
  'crouch',
  'lean',
  'squat',
];

/// The face shots' reactions (portraits' emotions, neutral left out).
final _reactions = [
  for (final e in portraitEmotions)
    if (e.mood != null) e,
];

/// Card grounds: a pair of colours each (bright, then deep).
const _grounds = [
  (ui.Color(0xFFFFD23A), ui.Color(0xFFE0408A)),
  (ui.Color(0xFF52C8F5), ui.Color(0xFF1C2E8C)),
  (ui.Color(0xFFFF9A2E), ui.Color(0xFFC81D1B)),
  (ui.Color(0xFFC6E83A), ui.Color(0xFF1E7A5A)),
  (ui.Color(0xFFF7B8D2), ui.Color(0xFF6A2C9A)),
  (ui.Color(0xFFF1EEE6), ui.Color(0xFF15357F)),
  (ui.Color(0xFF7EE0C8), ui.Color(0xFFE05A2A)),
  (ui.Color(0xFFFFE9A8), ui.Color(0xFF3A2210)),
  (ui.Color(0xFFB8A4F0), ui.Color(0xFF0E1C44)),
  (ui.Color(0xFFFF6A5A), ui.Color(0xFF2A1A3A)),
];

/// The collage filler: every cast member not yet on a poster as a small
/// snapshot card (a face mid-reaction, a bust, or the whole figure
/// mid-move), each on its own coloured ground with a white print edge,
/// laid out as sheets of cards that can be cut apart and papered over a
/// wall.
Future<void> _collage(PosterModels models) async {
  const look = FacetLook.ps1;
  final who = [
    for (final d in castDesigns)
      if (!_onPosters.contains(d.name)) d,
  ];
  final rnd = math.Random(7);
  final cards = <ui.Image>[];
  for (final (i, d) in who.indexed) {
    final g = _grounds[(i * 7) % _grounds.length];
    final kind = i % 3; // 0 face, 1 bust, 2 whole figure
    if (kind == 2) {
      final pose = _moves[(i ~/ 3) % _moves.length];
      final cut = await shootCharacter(
        models,
        d,
        look,
        pose,
        ShotView(0.35 - rnd.nextDouble() * 0.7, -0.12, fov: 24),
        size: 700,
      );
      cards.add(
        await _card(i, g, (c, r) {
          footShadow(c, ui.Offset(r.center.dx, r.bottom - 20), r.width * 0.5);
          drawCut(c, cut, fitIn(cut, r.deflate(14), alignY: 0.6));
        }),
      );
      cut.image.dispose();
    } else {
      final e = _reactions[(i * 5) % _reactions.length];
      final rig = await PortraitRig.build(d, look);
      await rig.setMood(e.mood);
      final img = await rig.shot(bust: kind == 1, w: 480, h: 480);
      rig.dispose();
      cards.add(
        await _card(i, g, (c, r) {
          c.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
            r,
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }),
      );
      img.dispose();
    }
    // ignore: avoid_print
    print('card ${i + 1}/${who.length}: ${d.name}');
  }
  const perSheet = 30, cols = 6;
  for (var s = 0; s * perSheet < cards.length; s++) {
    final part = cards.skip(s * perSheet).take(perSheet).toList();
    await _save(
      await _sheet(part, cols, _cardW, _cardH),
      'collage_${s + 1}.png',
    );
  }
  for (final c in cards) {
    c.dispose();
  }
}

const _cardW = 300, _cardH = 360;

/// One snapshot card: a white print edge round a picture on a ground of
/// [g], [paintIn] drawing the subject into the picture's rect.
Future<ui.Image> _card(
  int i,
  (ui.Color, ui.Color) g,
  void Function(ui.Canvas c, ui.Rect r) paintIn,
) async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  final w = _cardW.toDouble(), h = _cardH.toDouble();
  final card = ui.Rect.fromLTWH(0, 0, w, h);
  c.drawRect(card, ui.Paint()..color = const ui.Color(0xFFF6F3EC));
  final pic = ui.Rect.fromLTWH(14, 14, w - 28, h - 28 - (i.isEven ? 30 : 0));
  c.save();
  c.clipRect(pic);
  // The ground: three kinds by turn (a soft spot of light, a diagonal
  // split, rays from behind).
  switch (i % 4) {
    case 0:
      c.drawRect(
        pic,
        ui.Paint()
          ..shader = ui.Gradient.radial(
            pic.center.translate(0, -20),
            pic.height * 0.75,
            [g.$1, mix(g.$1, g.$2, 0.75)],
          ),
      );
    case 1:
      c.drawRect(pic, ui.Paint()..color = g.$2);
      c.drawPath(
        ui.Path()
          ..moveTo(pic.left, pic.top)
          ..lineTo(pic.right, pic.top)
          ..lineTo(pic.left, pic.bottom - pic.height * 0.25)
          ..close(),
        ui.Paint()..color = g.$1,
      );
    case 2:
      c.drawRect(pic, ui.Paint()..color = g.$1);
      radialBurst(c, pic.center.translate(0, -30), 20, pic.height, 44, [
        mix(g.$1, g.$2, 0.2),
        mix(g.$1, g.$2, 0.45),
      ], width: 9);
    default:
      vertical(c, pic, [g.$1, g.$2], [0, 1]);
  }
  paintIn(c, pic);
  vignette(c, pic, alpha: 0.25);
  grain(c, pic, i * 31 + 5, amount: 1.4);
  c.restore();
  final out = await rec.endRecording().toImage(_cardW, _cardH);
  return out;
}

// ---------------------------------------------------------------- pulp

/// "Pulp Diction" (the owner's title): our own late-night take on a pulp
/// paperback poster. Mali has dozed off on her bed mid-book, the
/// paperback tented on the quilt by her hand, a bedside lamp the only
/// light: a warm pool over the bed, the room deep indigo round it. The
/// title stacked in the lower third, small credit lines under it.
Future<ui.Image> _pulp(PosterModels models) async {
  const width = 1200;
  const k = width / posterW;
  final d = _who('Mali');
  final fig = await shootCharacter(
    models,
    d,
    FacetLook.ps1,
    'asleep',
    ShotView(
      double.parse(Platform.environment['YAW'] ?? '0.4'),
      double.parse(Platform.environment['PITCH'] ?? '-0.6'),
      fov: 26,
    ),
    size: 1100,
  );
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)..scale(k);
  c.clipRect(posterRect);
  const wall = ui.Color(0xFF1B1840),
      deep = ui.Color(0xFF0B0A1E),
      lamp = ui.Color(0xFFFFC46A),
      quilt = ui.Color(0xFFB8344A),
      quiltDark = ui.Color(0xFF6A1830),
      cream = ui.Color(0xFFF4E6C8);
  // The room.
  vertical(c, posterRect, [wall, deep], [0, 1]);
  // The lamp's pool of light, from the top right.
  const glow = ui.Offset(470, 250);
  c.drawRect(
    posterRect,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        glow,
        430,
        [
          lamp.withValues(alpha: 0.55),
          lamp.withValues(alpha: 0.18),
          lamp.withValues(alpha: 0),
        ],
        [0, 0.45, 1],
      ),
  );
  // The headboard: a dark slatted board along the left.
  final board = ui.Paint()..color = mix(deep, wall, 0.4);
  c.drawRect(const ui.Rect.fromLTRB(0, 210, 46, 640), board);
  for (var y = 230.0; y < 620; y += 46) {
    c.drawRect(
      ui.Rect.fromLTWH(0, y, 46, 3),
      ui.Paint()..color = deep.withValues(alpha: 0.6),
    );
  }
  // The bed: the quilt seen from above at a slant, lit warm toward the
  // lamp.
  final bed = ui.Path()
    ..moveTo(30, 300)
    ..lineTo(600, 250)
    ..lineTo(600, 640)
    ..lineTo(30, 640)
    ..close();
  c.drawPath(
    bed,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        const ui.Offset(560, 260),
        const ui.Offset(60, 640),
        [mix(quilt, lamp, 0.35), quilt, quiltDark],
        [0, 0.45, 1],
      ),
  );
  // Quilt stitching: a slanted grid.
  final stitch = ui.Paint()
    ..color = cream.withValues(alpha: 0.13)
    ..strokeWidth = 1.2;
  c.save();
  c.clipPath(bed);
  for (var x = -200.0; x < 700; x += 54) {
    c.drawLine(ui.Offset(x, 640), ui.Offset(x + 120, 240), stitch);
  }
  for (var y = 300.0; y < 680; y += 54) {
    c.drawLine(ui.Offset(0, y), ui.Offset(600, y - 50), stitch);
  }
  c.restore();
  // The quilt's front edge, falling over the side of the bed.
  c.drawRect(
    const ui.Rect.fromLTRB(0, 640, 600, 668),
    ui.Paint()..color = quiltDark,
  );
  // The pillow at the head end.
  final pillow = ui.RRect.fromRectAndRadius(
    const ui.Rect.fromLTWH(54, 300, 150, 92),
    const ui.Radius.circular(30),
  );
  c.drawRRect(
    pillow.shift(const ui.Offset(4, 8)),
    ui.Paint()
      ..color = deep.withValues(alpha: 0.35)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6),
  );
  c.drawRRect(
    pillow,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        const ui.Offset(204, 300),
        const ui.Offset(54, 392),
        [cream, mix(cream, quiltDark, 0.35)],
      ),
  );
  // Mali, asleep across the bed, her head on the pillow.
  final r = fitIn(fig, const ui.Rect.fromLTRB(60, 250, 560, 600));
  footShadow(
    c,
    ui.Offset(r.center.dx, r.bottom - 6),
    r.width * 0.95,
    alpha: 0.35,
  );
  drawCut(c, fig, r);
  // The paperback, open face down and tented on the quilt by her hand.
  _paperback(c, const ui.Offset(440, 560), -0.18);
  // The bedside lamp's shade, just in at the top right.
  final shade = ui.Path()
    ..moveTo(520, 120)
    ..lineTo(600, 120)
    ..lineTo(600, 200)
    ..lineTo(500, 200)
    ..close();
  c.drawPath(
    shade,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        const ui.Offset(520, 120),
        const ui.Offset(520, 200),
        [mix(lamp, cream, 0.4), lamp],
      ),
  );
  c.drawRect(
    const ui.Rect.fromLTRB(498, 198, 600, 203),
    ui.Paint()..color = mix(lamp, ui.Color(0xFFFFFFFF), 0.6),
  );
  vignette(c, posterRect, alpha: 0.55);
  // The title, stacked in the lower third, cream with a deep shadow.
  var y = 700.0;
  for (final w in ['PULP', 'DICTION']) {
    final run = fitWidth(
      w,
      TypeStyle(PosterFonts.block, weight: 0.16, tracking: 0.25),
      w.length <= 4 ? 250 : 430,
      aspect: 1.2,
      maxDot: 14,
    );
    outlined(
      c,
      run,
      300 - run.width / 2,
      y,
      cream,
      quiltDark,
      2,
      shadow: const ui.Offset(4, 5),
      shadowColor: deep,
    );
    y += run.inkHeight + 8;
  }
  final small = TypeStyle(PosterFonts.small, dotW: 1.2, smooth: false);
  for (final (i, l) in ['MALI', 'A NIGHT OF LIGHT READING'].indexed) {
    final run = TypeRun(l, small);
    run.paint(c, 300 - run.width / 2, y + 6 + i * 13.0, lamp);
  }
  printWear(c, posterRect, 11, paper: cream, amount: 0.6);
  creases(c, posterRect, alpha: 0.12);
  grain(c, posterRect, 11, amount: 1.6);
  fig.image.dispose();
  return rec.endRecording().toImage(width, (width * posterH / posterW).round());
}

/// A paperback lying open, face down, its spine up like a little tent,
/// at [at] turned by [turn] (radians).
void _paperback(ui.Canvas c, ui.Offset at, double turn) {
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  // Its shadow on the quilt.
  c.drawOval(
    const ui.Rect.fromLTWH(-48, -4, 100, 22),
    ui.Paint()
      ..color = const ui.Color(0x66000000)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4),
  );
  // The page edges under the covers.
  c.drawPath(
    ui.Path()
      ..moveTo(-42, 8)
      ..lineTo(0, -24)
      ..lineTo(42, 8)
      ..close(),
    ui.Paint()..color = const ui.Color(0xFFEFE2C2),
  );
  // The two covers: the near one lit, the far one in shade.
  c.drawPath(
    ui.Path()
      ..moveTo(-46, 6)
      ..lineTo(0, -28)
      ..lineTo(-2, -20)
      ..lineTo(-40, 10)
      ..close(),
    ui.Paint()..color = const ui.Color(0xFF1E6E6A),
  );
  c.drawPath(
    ui.Path()
      ..moveTo(46, 6)
      ..lineTo(0, -28)
      ..lineTo(0, -21)
      ..lineTo(40, 10)
      ..close(),
    ui.Paint()..color = const ui.Color(0xFFE8B23A),
  );
  // The spine.
  c.drawLine(
    const ui.Offset(0, -28),
    const ui.Offset(0, -22),
    ui.Paint()
      ..color = const ui.Color(0xFF14100C)
      ..strokeWidth = 2,
  );
  c.restore();
}
