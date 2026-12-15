// Poster review sheets (review/posters/): MODE=keika (the first
// showcase), baddies, loser, citypop (the next three), layouts (every
// layout), akira (the big-title layout across bodies, cars and colour
// themes), pd (a public-domain picture finished as a city-pop print),
// collage (small face and reaction pictures of the cast, for papering a
// wall).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart' show pngOf;
import 'package:character_creator/src/posters/poster_design.dart';
import 'package:character_creator/src/posters/poster_layouts.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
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
