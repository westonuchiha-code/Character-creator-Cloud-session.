// A monster's element in the app: a fire cat's file, made by the app's own
// export job, says which effect stays on it and where, a game pack takes
// that effect along (in the colour nearest its own), and the preview
// plays it.
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/monsters/monster_tabs.dart';
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

Map<String, Object?> _file(MonsterDesign d) =>
    glbJson(monsterGlbJob((d.toJson(), FacetLook.ps1.index)))!
        .cast<String, Object?>();

void main() {
  final fire = catType.presets.firstWhere((d) => d.name == 'Fire Cat');

  test('a pack takes the effects that stay on a monster', () {
    expect(clipEffects(_file(catType.start)), isNot(contains('coat_embers')));
    expect(clipEffects(_file(fire)), contains('coat_embers'));
    final ice = _file(
      fire.copyWith(colors: {...fire.colors, 'glow': 0xFF38B8FF}),
    );
    final tinted =
        (((ice['extras'] as Map)['effects'] as List).first as Map)['tinted']
            as String;
    expect(tinted, isNot('coat_embers'));
    expect(clipEffects(ice), containsAll(['coat_embers', tinted]));
  });

  test('the element has its own category on a cat, and only there', () {
    expect(monsterCategoriesOf(catType), contains(elementCategory));
    expect(monsterCategoriesOf(dogType), isNot(contains(elementCategory)));
  });
}
