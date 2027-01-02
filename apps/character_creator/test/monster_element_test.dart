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

  test('fire has its own category on a cat, not on a dog', () {
    expect(monsterCategoriesOf(catType), contains(elementCategory));
    expect(monsterCategoriesOf(dogType), isNot(contains(elementCategory)));
  });

  test('a crab has water on its own Element page, and a pack takes its '
      'drips and froth along', () {
    expect(
      monsterCategoriesOf(scorpionCrabType),
      contains(waterElementCategory),
    );
    for (final name in const ['Water Crab', 'Giant Armoured Crab']) {
      final d = scorpionCrabType.presets.firstWhere((d) => d.name == name);
      final both = d.copyWith(
        parts: {...d.parts, 'elementEffect': 'waterBoth'},
      );
      expect(
        clipEffects(_file(both)),
        containsAll(['coat_drips', 'mouth_froth']),
      );
      final own = ((_file(d)['extras'] as Map)['effects'] as List).cast<Map>();
      expect(own, isNotEmpty);
      final packed = clipEffects(_file(d));
      for (final e in own) {
        expect(packed, contains(e['effect']));
      }
    }
  });

  test('a mushroom has poison on its own Element page, and a pack takes its '
      'spores and slime along', () {
    expect(monsterCategoriesOf(mushroomType), contains(poisonElementCategory));
    final giant = mushroomType.presets.firstWhere(
      (d) => d.name == 'Thorny Giant',
    );
    expect(
      clipEffects(_file(giant)),
      containsAll(['coat_spores', 'mouth_drool']),
    );
    expect(
      clipEffects(_file(mushroomType.start)),
      isNot(contains('coat_spores')),
    );
  });

  test('dogs, slimes and scorpions have electricity on their Element page, '
      'and a pack takes its sparks along', () {
    for (final (type, name) in [
      (dogType, 'Lightning Hound'),
      (scorpionCrabType, 'Storm Scorpion'),
    ]) {
      final d = type.presets.firstWhere((d) => d.name == name);
      final file = _file(d);
      final element =
          ((file['extras'] as Map)['game'] as Map)['element'] as Map;
      expect((element['sparks'] as Map)['attack'], isNotEmpty);
      final sparks = _file(
        d.copyWith(parts: {...d.parts, 'elementEffect': 'electricSparks'}),
      );
      expect(clipEffects(sparks), contains('coat_sparks'));
    }
    for (final type in [dogType, slimeType]) {
      expect(monsterCategoriesOf(type), contains(electricElementCategory));
    }
    // (A crab's Element page has them beside its fire and water.)
    expect(
      monsterCategoriesOf(scorpionCrabType),
      contains(waterElementCategory),
    );
  });

  test('scorpions and slimes have rock on their Element page, and the file '
      'made there holds its stones', () {
    for (final (type, name, category) in [
      (scorpionCrabType, 'Geode Crab', waterElementCategory),
      (scorpionCrabType, 'Blue Crystal Stinger', waterElementCategory),
      (slimeType, 'Geode Cube', electricElementCategory),
      (slimeType, 'Quartz Jelly', electricElementCategory),
    ]) {
      expect(monsterCategoriesOf(type), contains(category));
      final file = _file(type.presets.firstWhere((d) => d.name == name));
      final element =
          ((file['extras'] as Map)['game'] as Map)['element'] as Map;
      expect(element['elements'], ['rock'], reason: name);
      expect(element['stones'], isNotEmpty, reason: name);
      // (Rock has no effect of its own for a pack to take.)
      expect(clipEffects(file), isNot(contains('coat_sparks')));
    }
  });
}
