// Every row and choice of the Ride Creator changes the model, or its page
// says why it does not (row_walk.dart).
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/rides/ride_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'row_walk.dart';

void main() {
  test('every row changes the model or says why', () {
    final c = RideController();
    final ctx = RideCtx(
      c,
      FacetLook.values.first,
      RideThumbs(RideFactory(), enabled: false),
    );
    walkRows<ItemDesign>(
      designs: [
        for (final t in RideKit.types.values)
          for (final d in t.presets) (d.name, d),
        // (Your own painting has its own colours, not the graphic's.)
        (
          'own painting',
          skateboardType.start.copyWith(
            parts: {...skateboardType.start.parts, 'graphic': ownArt},
          ),
        ),
      ],
      // (Which sticker the rows below it move: no part of the ride.)
      preview: (r, _) => r.id == 'sticker',
      said: const [
        ('style:graphicTop', 'only where there is no grip'),
        ('part:rideOn', 'only rides on snow'),
      ],
      load: c.load,
      design: () => c.design,
      pages: () => [
        for (final cat in rideCategories(c.type))
          for (final p in cat.pages)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
      ],
      json: (d) => d.toJson(),
      look: (d) => glbLook(rideGlbJob((d.toJson(), 0, null))),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}
