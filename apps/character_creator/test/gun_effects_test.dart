// A gun beyond its own file: the effects it names are in the effect
// library, its inventory icon is drawn, and an anime character that
// carries one shows the trigger hand in its file.
import 'package:character_creator/src/icons.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:item_kit/item_kit.dart'
    show PickupFacts, ammoFacts, bombFacts, pickupFacts;
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('one shot: every effect and item it names is there, whatever parts '
      'the gun is made of, and the ammunition says the same guns', () {
    final library = {for (final e in vfxLibrary) e.name};
    void check(WeaponDesign d, String why) {
      final gun = (glbJson(exportGearGlb(d)!)!['extras']! as Map)['gun'] as Map;
      final shot = gun['shot'] as Map;
      final flash = shot['flash'] as Map;
      final names = [
        ...flash['pick'] as List,
        flash['behind'],
        flash['light'],
        ...?(shot['smoke'] as Map?)?.values,
        ...(shot['tracer'] as Map)['shot'] as List,
        ...(shot['tracer'] as Map)['fly'] as List,
        ...(shot['hits'] as Map).values,
        for (final s in (shot['special'] as Map).values) ...(s as Map).values,
      ];
      for (final n in names) {
        expect(library, contains(n), reason: why);
      }
      final round = ammoFacts[shot['round']]!;
      expect(round.ammo, shot['ammo'], reason: why);
      final casing = shot['casing'] as Map?;
      expect(casing?['item'], round.leaves, reason: why);
      if (casing != null) expect(ammoFacts, contains(casing['item']));
    }

    for (final type in weaponTypesOf(WeaponKind.gun)) {
      final d = WeaponDesign(type.id);
      check(d, type.id);
      for (final slot in weaponSlotsOf(WeaponKind.gun)) {
        for (final part in weaponPartsOf(slot)) {
          check(d.withPart(part), '${type.id} ${slot.name} ${part.id}');
        }
      }
      // Its rounds fit it, and nothing fits a gun that is not there.
      final shot = gunInfo(d)!.shot;
      expect(ammoFacts[shot.round]!.fits, contains(type.id));
    }
    final guns = {for (final t in weaponTypesOf(WeaponKind.gun)) t.id};
    for (final e in ammoFacts.entries) {
      expect(guns, containsAll(e.value.fits), reason: e.key);
    }
  });

  test('every effect a gun, a grenade, a mine or a pickup names is in the '
      'library', () {
    final library = {for (final e in vfxLibrary) e.name};
    for (final e in bombFacts.entries) {
      expect(library, containsAll(e.value.effects), reason: e.key);
    }
    for (final e in pickupFacts.entries) {
      expect(library, containsAll(e.value.effects), reason: e.key);
      expect(library, contains(PickupFacts.idle));
    }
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
