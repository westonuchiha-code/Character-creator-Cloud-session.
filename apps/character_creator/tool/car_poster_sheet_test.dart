// The car posters (poster_cars.dart): each ready-made one as a poster
// and as a sticker, and a sheet of them.
//
//   MODE=<id>|all OUT=<dir> flutter test tool/car_poster_sheet_test.dart \
//     --enable-impeller --enable-flutter-gpu
import 'dart:io';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/posters/poster_cars.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

final _out = Platform.environment['OUT'] ?? '../../review/car_posters';
final _mode = Platform.environment['MODE'] ?? 'all';
final _width = int.parse(Platform.environment['WIDTH'] ?? '1200');

CharacterDesign _who(String ref) => [
  ...facetBaseDesigns,
  ...castDesigns,
].firstWhere((d) => d.name == ref, orElse: () => junoDesign);

final _sources = PosterSources(
  character: _who,
  car: (ref) => CarKit.presets.firstWhere(
    (c) => c.body == ref,
    orElse: () => CarKit.presets.first,
  ),
);

Future<void> _save(ui.Image img, String name) async {
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(await pngOf(img));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final models = PosterModels(inline: true);

  testWidgets('car posters: $_mode', (tester) async {
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      for (final e in posterShowCars.entries) {
        final bad = CarKit.validate(e.value);
        // ignore: avoid_print
        if (bad.isNotEmpty) print('${e.key}: $bad');
      }
      final ids = _mode == 'all' ? carPosters.keys.toList() : _mode.split(',');
      for (final id in ids) {
        var d = carPosters[id]!;
        final body = Platform.environment['BODY'];
        if (body != null) d = d.copyWith(car: body);
        final img = await renderPoster(
          d,
          _sources,
          models,
          width: _width,
          inline: true,
        );
        await _save(img, '$id.png');
        img.dispose();
        if (Platform.environment['STICKER'] != '0') {
          final st = await renderPosterSticker(d, _sources, models);
          if (st != null) {
            await _save(st, '${id}_sticker.png');
            st.dispose();
          }
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 20)));
}
