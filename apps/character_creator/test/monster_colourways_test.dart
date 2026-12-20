// The Save menu's "Colourways in .glb" for monsters (EXPORTS.md, Colour
// variants): on, every kind's .glb carries its colourways as colour
// variants; off, the file is the plain export.
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final type in MonsterKit.types.values) {
    test('${type.id}: colourways in its .glb', () {
      final d = type.start.toJson();
      final look = FacetLook.ps1.index;
      expect(monsterGlbVariantsJob((d, look, false)), monsterGlbJob((d, look)));
      final json = glbJson(monsterGlbVariantsJob((d, look, true)))!;
      final list = (json['extras']! as Map)['colourVariants']! as List;
      expect(
        list.length,
        monsterColourwayVariants(MonsterKit.repair(type.start)).length + 1,
      );
      expect(json['extensionsUsed'], contains('KHR_materials_variants'));
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
