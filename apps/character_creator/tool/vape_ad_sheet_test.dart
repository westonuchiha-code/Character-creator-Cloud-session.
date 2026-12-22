// Fake advertisement posters for the vape wands and their juice
// cartridges (review/vape_ads/): made-up brands, each in one of the
// poster maker's ad layouts with the Weapon Creator's wands as the
// product. MODE=<brand id> makes one, MODE=all every one and a sheet.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/posters/poster_presets.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = '../../review/vape_ads';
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
final ads = vapeAds;

Future<void> _save(ui.Image img, String name) async {
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(await pngOf(img));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final models = PosterModels(inline: true);

  test('vape ads: $_mode', () async {
    final ids = _mode == 'all' ? ads.keys.toList() : [_mode];
    for (final id in ids) {
      final img = await renderPoster(ads[id]!, _sources, models, inline: true);
      await _save(img, '$id.png');
      img.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
