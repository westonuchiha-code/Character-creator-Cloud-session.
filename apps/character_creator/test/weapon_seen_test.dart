// Options that change the file but were never seen: a picture of the weapon
// changes with each.
import 'dart:ui' as ui;

import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> seen(
    WidgetTester tester,
    WeaponKind kind,
    WeaponSlot slot,
  ) async {
    final dead = <String>[];
    await tester.runAsync(() async {
      final thumbs = WeaponThumbs(WeaponFactory());
      Future<List<int>> pixels(WeaponDesign d) async {
        final img = await thumbs.request(
          repairWeapon(d),
          FacetLook.values.first,
        )!;
        final b = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
        return b!.buffer.asUint8List();
      }

      bool differ(List<int> a, List<int> b) {
        for (var i = 0; i < a.length; i++) {
          if ((a[i] - b[i]).abs() > 4) return true;
        }
        return false;
      }

      for (final t in weaponTypesOf(kind)) {
        final d = repairWeapon(WeaponDesign(t.id, '', t.id));
        final was = await pixels(d);
        for (final o in d.partAt(slot)?.options ?? const <WeaponOption>[]) {
          // (A wand's slots are a game's, on a body with a tank of its own.)
          if (!vapeOptionShows(d, slot, o.id) || o.id == 'count') continue;
          var shows = false;
          for (final v in [
            if (o.isChoice)
              for (var i = 0; i < o.labels.length; i++) i.toDouble()
            else ...[o.min, o.max],
          ]) {
            if (differ(was, await pixels(d.withOption(slot, o, v)))) {
              shows = true;
              break;
            }
          }
          if (!shows) dead.add('${t.id}: ${o.label}');
        }
      }
    });
    expect(dead, isEmpty);
  }

  testWidgets(
    'every option of a shield\'s face is seen on it',
    (t) => seen(t, WeaponKind.shield, WeaponSlot.face),
  );
  testWidgets(
    'every option of a wand\'s cartridge is seen on it',
    (t) => seen(t, WeaponKind.vape, WeaponSlot.cart),
  );
}
