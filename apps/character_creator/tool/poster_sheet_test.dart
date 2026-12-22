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
          const WeaponDesign('twinSlot', 'candy'),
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

/// "Pulp Diction" (the owner's title): our take on the pulp-magazine
/// cover one-sheet. Mali, with a black blunt bob, lies on her stomach
/// across a bed, propped on her elbows and facing us, a vape in her
/// hand, an open paperback before her and a pack beside it, on cool
/// sheets. The title runs big across the top in yellow block letters
/// outlined in red, a little skewed, a price tag in the corner; the
/// whole print worn, creased and stained like an old cover.
Future<ui.Image> _pulp(PosterModels models) async {
  const width = 1200;
  const k = width / posterW;
  final d = _who('Mali')
      .copyWith(hair: 'bluntBob')
      .withWeapon(WeaponCarry.rightHand, const WeaponDesign('twinSlot', 'candy'));
  final fig = await shootCharacter(
    models,
    d,
    FacetLook.ps1,
    'proneRead',
    ShotView(
      double.parse(Platform.environment['YAW'] ?? '0.55'),
      double.parse(Platform.environment['PITCH'] ?? '-0.18'),
      fov: 40,
    ),
    size: 1100,
  );
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)..scale(k);
  c.clipRect(posterRect);
  const paperTone = ui.Color(0xFFEAD9AE),
      shade = ui.Color(0xFF1C2238),
      sheet = ui.Color(0xFF7C9CD4),
      sheetLight = ui.Color(0xFFD4E2F4),
      yellow = ui.Color(0xFFFFD31C),
      red = ui.Color(0xFFD8231B),
      darkRed = ui.Color(0xFF5A0A0C);
  // The room behind the bed: deep and dark, for the title to stand on.
  vertical(c, posterRect, [shade, mix(shade, sheet, 0.35)], [0, 0.5]);
  // The bed: the sheet's top seen from a little above, from its far edge
  // to its near edge, where the mattress turns down into shadow.
  const far = 360.0, near = 838.0;
  final top = ui.Path()
    ..moveTo(-10, far + 6)
    ..quadraticBezierTo(300, far - 8, 610, far + 2)
    ..lineTo(610, near)
    ..quadraticBezierTo(300, near + 10, -10, near - 4)
    ..close();
  c.drawPath(
    top,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        const ui.Offset(0, far),
        const ui.Offset(0, near),
        [mix(sheet, shade, 0.15), sheet, sheetLight],
        [0, 0.3, 1],
      ),
  );
  // The mattress's near side, the sheet tucked over it, then the dark
  // under the bed.
  c.drawPath(
    ui.Path()
      ..moveTo(-10, near - 4)
      ..quadraticBezierTo(300, near + 10, 610, near)
      ..lineTo(610, near + 34)
      ..quadraticBezierTo(300, near + 42, -10, near + 30)
      ..close(),
    ui.Paint()
      ..shader = ui.Gradient.linear(
        const ui.Offset(0, near),
        const ui.Offset(0, near + 40),
        [mix(sheet, shade, 0.25), mix(sheet, shade, 0.6)],
      ),
  );
  c.drawRect(
    const ui.Rect.fromLTRB(0, near + 30, posterW, posterH),
    ui.Paint()..color = mix(shade, const ui.Color(0xFF000000), 0.3),
  );
  // The far edge's rolled hem, catching the light.
  c.drawPath(
    ui.Path()
      ..moveTo(-10, far + 6)
      ..quadraticBezierTo(300, far - 8, 610, far + 2),
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = sheetLight.withValues(alpha: 0.5),
  );
  // A pillow at the far left, against the far edge: puffed, its corners
  // pinched, a dent along its middle.
  final pillow = ui.Path()
    ..moveTo(22, far - 26)
    ..quadraticBezierTo(116, far - 50, 212, far - 30)
    ..quadraticBezierTo(232, far + 4, 214, far + 36)
    ..quadraticBezierTo(116, far + 52, 18, far + 38)
    ..quadraticBezierTo(2, far + 6, 22, far - 26)
    ..close();
  c.drawPath(
    pillow.shift(const ui.Offset(8, 10)),
    ui.Paint()
      ..color = shade.withValues(alpha: 0.45)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 9),
  );
  c.drawPath(
    pillow,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        const ui.Offset(112, far - 14),
        120,
        [
          mix(sheetLight, const ui.Color(0xFFFFFFFF), 0.4),
          sheetLight,
          sheet,
          mix(sheet, shade, 0.4),
        ],
        [0, 0.4, 0.8, 1],
      ),
  );
  c.drawPath(
    ui.Path()
      ..moveTo(36, far + 4)
      ..quadraticBezierTo(116, far - 6, 200, far + 2),
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = sheet.withValues(alpha: 0.5)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 3),
  );
  // Folds in the sheet: soft ridges with a shadowed side, faint.
  final rnd = math.Random(5);
  c.save();
  c.clipPath(top);
  for (var i = 0; i < 7; i++) {
    final y0 = far + 40 + rnd.nextDouble() * (near - far - 60);
    final x0 = -40 + rnd.nextDouble() * 300;
    final x1 = x0 + 200 + rnd.nextDouble() * 280;
    final bend = (rnd.nextDouble() - 0.5) * 40;
    final fold = ui.Path()
      ..moveTo(x0, y0)
      ..quadraticBezierTo((x0 + x1) / 2, y0 + bend, x1, y0 - 14 + bend * 0.4);
    c.drawPath(
      fold.shift(const ui.Offset(0, 4)),
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = shade.withValues(alpha: 0.12)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
    );
    c.drawPath(
      fold,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const ui.Color(0xFFFFFFFF).withValues(alpha: 0.12)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4),
    );
  }
  c.restore();
  // Mali, propped on her elbows on the bed.
  final r = fitIn(fig, const ui.Rect.fromLTRB(16, 262, 584, 800), alignY: 1);
  // Her shadow on the sheet: under her middle and legs, and close under
  // her arms where they rest.
  c.drawOval(
    ui.Rect.fromLTRB(
      r.left + r.width * 0.3,
      r.top + r.height * 0.6,
      r.left + r.width * 0.9,
      r.top + r.height * 0.82,
    ),
    ui.Paint()
      ..color = shade.withValues(alpha: 0.5)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 12),
  );
  c.drawOval(
    ui.Rect.fromLTRB(
      r.left - 6,
      r.top + r.height * 0.8,
      r.left + r.width * 0.62,
      r.bottom + 10,
    ),
    ui.Paint()
      ..color = shade.withValues(alpha: 0.5)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 8),
  );
  // The open paperback just before her folded arms, the pack by her
  // left elbow.
  _openBook(c, ui.Offset(r.left + r.width * 0.3, r.bottom + 34), 0.04);
  _pack(c, ui.Offset(r.left + r.width * 0.64, r.top + r.height * 0.9), -0.12);
  drawCut(c, fig, r);
  // The title across the top, skewed a little, yellow outlined in red.
  final run = fitWidth(
    'PULP DICTION',
    TypeStyle(PosterFonts.block, weight: 0.2, tracking: 0.2, slant: 0.12),
    530,
    aspect: 1.9,
  );
  c.save();
  c.translate(304, 150);
  c.rotate(-0.06);
  outlined(
    c,
    run,
    -run.width / 2,
    -run.inkHeight / 2,
    yellow,
    red,
    3.2,
    shadow: const ui.Offset(5, 6),
    shadowColor: darkRed,
  );
  c.restore();
  // The price tag in the top corner.
  _priceTag(c, const ui.Offset(52, 52), yellow, red, darkRed);
  // Age: yellowed ink, stains, rubbed edges, creases, grain.
  c.drawRect(
    posterRect,
    ui.Paint()
      ..color = const ui.Color(0xFFF6E6C4)
      ..blendMode = ui.BlendMode.multiply,
  );
  _stains(c, 3);
  printWear(c, posterRect, 23, paper: paperTone, amount: 0.5);
  _edgeWear(c, paperTone, 9);
  creases(c, posterRect, alpha: 0.12);
  _extraCreases(c, 4);
  grain(c, posterRect, 11, amount: 2.2);
  fig.image.dispose();
  return rec.endRecording().toImage(width, (width * posterH / posterW).round());
}

/// A paperback lying open, flat on the bed, its pages fanned a little, at
/// [at] (the middle of its near edge) turned by [turn] (radians).
void _openBook(ui.Canvas c, ui.Offset at, double turn) {
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  c.scale(1.2);
  c.drawOval(
    const ui.Rect.fromLTWH(-92, -44, 184, 52),
    ui.Paint()
      ..color = const ui.Color(0x55000000)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6),
  );
  // The cover under the pages (red), wider than they are.
  c.drawPath(
    ui.Path()
      ..moveTo(-90, 0)
      ..lineTo(90, 0)
      ..lineTo(72, -46)
      ..lineTo(-72, -46)
      ..close(),
    ui.Paint()..color = const ui.Color(0xFFB01E22),
  );
  // The two pages, curving up to the gutter.
  const page = ui.Color(0xFFF2E6C6);
  for (final side in [-1.0, 1.0]) {
    final p = ui.Path()
      ..moveTo(0, -4)
      ..quadraticBezierTo(side * 40, -12, side * 84, -5)
      ..lineTo(side * 68, -44)
      ..quadraticBezierTo(side * 34, -52, 0, -44)
      ..close();
    c.drawPath(
      p,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          const ui.Offset(0, 0),
          ui.Offset(side * 84, 0),
          [mix(page, const ui.Color(0xFF8A7A60), 0.35), page],
          [0, 0.4],
        ),
    );
  }
  // The page edges along the near side.
  c.drawLine(
    const ui.Offset(-84, -3),
    const ui.Offset(84, -3),
    ui.Paint()
      ..color = const ui.Color(0xFFD8C8A2)
      ..strokeWidth = 2,
  );
  c.restore();
}

/// A soft pack of cigarettes lying on its side at [at], turned by [turn]:
/// a plain white pack with a red band, the foil torn open at the top.
void _pack(ui.Canvas c, ui.Offset at, double turn) {
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  c.drawOval(
    const ui.Rect.fromLTWH(-36, -8, 72, 18),
    ui.Paint()
      ..color = const ui.Color(0x55000000)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4),
  );
  // Top face, then the front.
  c.drawPath(
    ui.Path()
      ..moveTo(-30, -18)
      ..lineTo(26, -18)
      ..lineTo(34, -26)
      ..lineTo(-22, -26)
      ..close(),
    ui.Paint()..color = const ui.Color(0xFFD9D6CC),
  );
  c.drawRect(
    const ui.Rect.fromLTRB(-30, -18, 26, 2),
    ui.Paint()..color = const ui.Color(0xFFF4F1E8),
  );
  c.drawRect(
    const ui.Rect.fromLTRB(-30, -12, 26, -4),
    ui.Paint()..color = const ui.Color(0xFFC81E24),
  );
  // The end, in shade.
  c.drawPath(
    ui.Path()
      ..moveTo(26, -18)
      ..lineTo(34, -26)
      ..lineTo(34, -6)
      ..lineTo(26, 2)
      ..close(),
    ui.Paint()..color = const ui.Color(0xFFB8B4A8),
  );
  // Two cigarettes slid half out of the open end.
  final cig = ui.Paint()..color = const ui.Color(0xFFF8F6F0);
  final tip = ui.Paint()..color = const ui.Color(0xFFD89A4A);
  for (final y in [-15.0, -8.0]) {
    c.drawRect(ui.Rect.fromLTWH(30, y, 18, 4.5), cig);
    c.drawRect(ui.Rect.fromLTWH(30, y, 6, 4.5), tip);
  }
  c.restore();
}

/// The cover price: a small yellow disc ringed in red with "10¢".
void _priceTag(
  ui.Canvas c,
  ui.Offset at,
  ui.Color fill,
  ui.Color ring,
  ui.Color ink,
) {
  c.drawCircle(at.translate(2, 3), 30, ui.Paint()..color = ink);
  c.drawCircle(at, 30, ui.Paint()..color = ring);
  c.drawCircle(at, 25, ui.Paint()..color = fill);
  final run = fitWidth(
    '10¢',
    TypeStyle(PosterFonts.block, weight: 0.12),
    36,
    aspect: 1.3,
  );
  run.paint(c, at.dx - run.width / 2, at.dy - run.inkHeight / 2, ink);
}

/// Stains on an old cover: a cup ring and a few faint brown blotches.
void _stains(ui.Canvas c, int seed) {
  final rnd = math.Random(seed * 7 + 1);
  const brown = ui.Color(0xFF7A5222);
  for (var i = 0; i < 6; i++) {
    c.drawCircle(
      ui.Offset(rnd.nextDouble() * posterW, rnd.nextDouble() * posterH),
      18 + rnd.nextDouble() * 60,
      ui.Paint()
        ..color = brown.withValues(alpha: 0.05 + rnd.nextDouble() * 0.06)
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          8 + rnd.nextDouble() * 14,
        ),
    );
  }
  // The cup ring, low on the right.
  c.drawCircle(
    const ui.Offset(528, 808),
    34,
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = brown.withValues(alpha: 0.2)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 1.5),
  );
}

/// Edges rubbed down to the paper: a ragged pale band round the border
/// and the corners worn round.
void _edgeWear(ui.Canvas c, ui.Color paper, int seed) {
  final rnd = math.Random(seed);
  final p = ui.Paint()
    ..color = paper.withValues(alpha: 0.5)
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2);
  for (var t = 0.0; t < 1; t += 0.004) {
    for (final side in [0, 1, 2, 3]) {
      // (Worn more in some stretches than others.)
      final worn = math.sin(t * 23 + side * 2) * 0.5 + 0.5;
      if (rnd.nextDouble() > worn * worn) continue;
      final d = math.pow(rnd.nextDouble(), 3).toDouble() * (3 + worn * 8);
      final o = switch (side) {
        0 => ui.Offset(t * posterW, d),
        1 => ui.Offset(t * posterW, posterH - d),
        2 => ui.Offset(d, t * posterH),
        _ => ui.Offset(posterW - d, t * posterH),
      };
      c.drawCircle(o, 1.5 + rnd.nextDouble() * 3, p);
    }
  }
  for (final o in const [
    ui.Offset(0, 0),
    ui.Offset(posterW, 0),
    ui.Offset(0, posterH),
    ui.Offset(posterW, posterH),
  ]) {
    c.drawCircle(
      o,
      26,
      ui.Paint()
        ..color = paper.withValues(alpha: 0.6)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 10),
    );
  }
}

/// Creases from handling: a folded-down corner's line and a few short
/// bent-paper marks.
void _extraCreases(ui.Canvas c, int seed) {
  final rnd = math.Random(seed);
  final light = ui.Paint()
    ..color = const ui.Color(0x30FFFFFF)
    ..strokeWidth = 1.2;
  final dark = ui.Paint()
    ..color = const ui.Color(0x1E000000)
    ..strokeWidth = 1.6
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 1.2);
  void crease(ui.Offset a, ui.Offset b) {
    c.drawLine(a.translate(1.2, 1.2), b.translate(1.2, 1.2), dark);
    c.drawLine(a, b, light);
  }

  // The top right corner, once folded down.
  crease(const ui.Offset(500, 0), const ui.Offset(600, 96));
  // The bottom left corner, bent.
  crease(const ui.Offset(0, 812), const ui.Offset(74, 900));
  for (var i = 0; i < 7; i++) {
    final a = ui.Offset(rnd.nextDouble() * posterW, rnd.nextDouble() * posterH);
    final t = rnd.nextDouble() * math.pi;
    final l = 30 + rnd.nextDouble() * 90;
    crease(a, a + ui.Offset(math.cos(t) * l, math.sin(t) * l));
  }
}
