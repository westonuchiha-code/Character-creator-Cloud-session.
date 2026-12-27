// Walks the Weapon Creator's rows for every design of one kind (a file a
// kind: each builds a thousand weapons).
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_creator/src/weapons/weapon_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'row_walk.dart';

void walkWeapons(WeaponKind kind) =>
    test('every row changes the model or says why', () {
      final c = WeaponController();
      final ctx = WeaponCtx(
        c,
        FacetLook.values.first,
        WeaponThumbs(WeaponFactory(), enabled: false),
      );
      walkRows<WeaponDesign>(
        designs: [
          for (final t in weaponTypesOf(kind))
            (t.id, WeaponDesign(t.id, '', t.id)),
        ],
        said: const [('cart.count', 'Its slots go with the export for a game')],
        // (A part's material starts as the colourway's own colour for it.)
        asMade: RegExp(
          r'(aterial|zone\.\w+)/(Main|Second|Metal|Wrap|Jewel) colour$',
        ),
        load: c.load,
        design: () => c.design,
        pages: () => [
          for (final cat in weaponCategoriesFor(c.type.kind))
            for (final p in cat.pages)
              ('${cat.label} > ${p.label}', () => p.rows(ctx)),
        ],
        json: (d) => d.toJson(),
        look: (d) => glbLook(gearGlbJob((d.toJson(), 0))!),
      );
    }, timeout: const Timeout(Duration(minutes: 5)));
