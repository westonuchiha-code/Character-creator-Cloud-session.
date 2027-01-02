// Every row and choice of the Monster Creator changes the model, or its page
// says why it does not (row_walk.dart).
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'row_walk.dart';

/// The ready-made monsters of the kinds [ids] (a file for each few kinds,
/// so none takes over ten minutes).
void walkMonsters(Set<String> ids) =>
    test('every row changes the model or says why', () {
      final c = MonsterController();
      final ctx = MonsterCtx(
        c,
        FacetLook.values.first,
        MonsterThumbs(MonsterFactory(), enabled: false),
      );
      walkRows<MonsterDesign>(
        designs: [
          for (final MapEntry(:key, :value) in MonsterKit.types.entries)
            if (ids.contains(key))
              for (final d in value.presets) (d.name, d),
        ],
        // (Where their page says what they wait for.)
        said: [
          for (final id in ['glow', 'glowHot', 'ore'])
            ('colour:$id', 'Nothing on it wears these now'),
          ('part:legFinish', 'Rock is not clear'),
        ],
        // (A move to look at: no part of the monster.)
        preview: (r, _) => r.id == 'move',
        load: c.load,
        design: () => c.design,
        pages: () => [
          for (final cat in monsterCategoriesOf(c.type))
            for (final p in cat.pages)
              ('${cat.label} > ${p.label}', () => p.rows(ctx)),
        ],
        json: (d) => d.toJson(),
        // (The effects that stay on it are seen too: the file says which.)
        look: (d) {
          final glb = monsterGlbJob((d.toJson(), 0));
          final extras = glbJson(glb)!['extras'] as Map;
          return Object.hash(glbLook(glb), '${extras['effects']}');
        },
      );
    }, timeout: const Timeout(Duration(minutes: 20)));

/// The kinds each file walks.
const monsterFiles = [
  {'spider', 'bat'},
  {'rat', 'mushroom'},
  {'slime'},
  {'scorpionCrab'},
  {'junkApe'},
  {'dog'},
  {'cat'},
  {'junkSnake', 'junkBird'},
  {'junkCat', 'junkDog'},
  {'fairy'},
];
