// A gun beyond its own file: the effects it names are in the effect
// library, its inventory icon is drawn, and an anime character that
// carries one shows the trigger hand in its file.
import 'package:character_creator/src/icons.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every effect a gun names is in the library', () {
    final library = {for (final e in vfxLibrary) e.name};
    for (final barrel in weaponPartsOf(WeaponSlot.barrel)) {
      final d = const WeaponDesign('pistol').withPart(barrel);
      final gun = (glbJson(exportGearGlb(d)!)!['extras']! as Map)['gun'] as Map;
      for (final names in (gun['effects'] as Map).values) {
        for (final n in names as List) {
          expect(library, contains(n), reason: barrel.label);
        }
      }
    }
  });

  testWidgets('each has an inventory icon that fills its square', (t) async {
    await t.runAsync(() async {
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        final png = await weaponIconPng(
          buildWeaponModel(WeaponDesign(type.id))!,
          FacetLook.clean.render,
        );
        final p = img.decodePng(png)!;
        expect(p.width, inventoryIconSize);
        final drawn = [
          for (final x in p)
            if (x.a > 0) x.a,
        ].length;
        expect(drawn / (p.width * p.height), greaterThan(0.1), reason: type.id);
        expect(p.getPixel(0, 0).a, 0);
      }
    });
  });

  test('an anime character with one: the trigger hand', () {
    for (final d in [junoDesign, keiDesign, boDesign]) {
      final armed = d.withWeapon(
        WeaponCarry.rightHand,
        const WeaponDesign('pistol'),
      );
      final glb = exportFacetGlb(
        buildModelJob((armed.toJson(), FacetLook.clean.index)),
        faces: false,
      );
      final hands = (glbJson(glb)!['extras']! as Map)['hands'] as Map;
      expect((hands['default'] as Map)['R'], 'trigger', reason: d.name);
      expect(hands['optional'], contains('trigger'));
    }
  });
}
