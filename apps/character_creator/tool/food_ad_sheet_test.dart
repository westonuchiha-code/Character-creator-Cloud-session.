// Mock restaurant food ads (review/food_ads/): the Room Creator's food
// models in the poster maker's food layouts, no restaurant names, each
// dish named in katakana and English with a yen price, some with a drink
// set. MODE=<ad id> makes one, MODE=all every one and a sheet.
//
//   flutter test tool/food_ad_sheet_test.dart --enable-impeller --enable-flutter-gpu
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/posters/poster_presets.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = '../../review/food_ads';
final _mode = Platform.environment['MODE'] ?? 'all';

CharacterDesign _who(String ref) => [
  ...facetBaseDesigns,
  ...castDesigns,
].firstWhere((d) => d.name == ref, orElse: () => junoDesign);

final _sources = PosterSources(
  character: _who,
  car: (_) => CarKit.presets.first,
);

/// The brands, by id.
final ads = foodAds;

Future<void> _save(ui.Image img, String name) async {
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(await pngOf(img));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final models = PosterModels(inline: true);

  test('food ads: $_mode', () async {
    final ids = _mode == 'all' ? ads.keys.toList() : [_mode];
    final made = <ui.Image>[];
    for (final id in ids) {
      final img = await renderPoster(ads[id]!, _sources, models, inline: true);
      await _save(img, '$id.png');
      made.add(img);
    }
    if (made.length > 1) {
      // The sheet: three across, each 600 wide.
      const w = 600.0, h = 900.0;
      final rows = (made.length / 3).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, img) in made.indexed) {
        c.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          ui.Rect.fromLTWH(i % 3 * w, i ~/ 3 * h, w, h),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
      }
      final pic = rec.endRecording();
      final sheet = await pic.toImage((w * 3).round(), (h * rows).round());
      await _save(sheet, 'sheet.png');
      sheet.dispose();
    }
    for (final i in made) {
      i.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
