// Every row and choice of the Item Creator changes the model, or its page
// says why it does not (row_walk.dart).
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/items/item_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:item_kit/item_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'row_walk.dart';

void main() {
  test('every row changes the model or says why', () {
    final c = ItemController();
    final ctx = ItemCtx(
      c,
      FacetLook.values.first,
      ItemThumbs(ItemFactory(), enabled: false),
    );
    walkRows<GameItemDesign>(
      designs: [for (final d in gameItemPresets) ('${d.family} ${d.name}', d)],
      said: const [
        ('part:smoke', 'not see-through'),
        ('part:smoke', 'no room in it'),
        ('part:smoke', 'a very slim bottle shows none'),
        ('part:fizz', 'not see-through'),
        ('part:fizz', 'no room in it'),
        ('part:floaties', 'not see-through'),
        ('part:floaties', 'no room in it'),
        ('slider:fill', 'not see-through'),
        ('part:glow', 'not see-through'),
        ('slider:keyCut', 'the export carries its cut code'),
        ('part:coinValue', 'Neither face shows its value'),
        ('part:coinFinish', 'Card and plastic look alike'),
        ('part:bookFont', 'too long for this lettering'),
        ('part:boxFill', 'show when the box is open'),
      ],
      load: c.load,
      design: () => c.design,
      pages: () => [
        for (final cat in itemCategoriesFor(c.design.family))
          for (final p in cat.pages)
            ('${cat.label} > ${p.label}', () => p.rows(ctx)),
      ],
      json: (d) => d.toJson(),
      look: (d) => glbLook(itemGlbJob((d.toJson(), 0))),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}
