// Inventory icons: every weapon type (swords, shields, vape wands) and
// every ready-made item of every family the Item Creator offers comes out
// as a square icon, the thing filling it with nothing cut off at an edge.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/icons.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

/// Checks a [size] icon: the outer ring clear (nothing cut off), and the
/// thing's outline at least [minFill] of the icon on its long side.
Future<void> checkIcon(
  String what,
  Uint8List png, {
  int size = inventoryIconSize,
  double minFill = 0.8,
}) async {
  final codec = await ui.instantiateImageCodec(png);
  final img = (await codec.getNextFrame()).image;
  expect((img.width, img.height), (size, size), reason: what);
  final px = (await img.toByteData())!;
  img.dispose();
  int alpha(int x, int y) => px.getUint8((y * size + x) * 4 + 3);
  var x0 = size, x1 = -1, y0 = size, y1 = -1;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      if (alpha(x, y) == 0) continue;
      if (x < x0) x0 = x;
      if (x > x1) x1 = x;
      if (y < y0) y0 = y;
      if (y > y1) y1 = y;
    }
  }
  expect(x1, greaterThanOrEqualTo(0), reason: '$what: drawn');
  expect(
    [x0, y0, size - 1 - x1, size - 1 - y1].reduce((a, b) => a < b ? a : b),
    greaterThanOrEqualTo(2),
    reason: '$what: not cut off (outline $x0,$y0 - $x1,$y1)',
  );
  final long = (x1 - x0 > y1 - y0 ? x1 - x0 : y1 - y0) + 1;
  expect(long, greaterThanOrEqualTo(size * minFill), reason: '$what: fills it');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final render = GraphicsSafety.stage(FacetLook.ps1);

  for (final kind in WeaponKind.values) {
    for (final t in weaponTypesOf(kind)) {
      test('weapon icon: ${t.label}', () async {
        final m = buildWeaponModel(WeaponDesign(t.id))!;
        await checkIcon(t.label, await weaponIconPng(m, render));
      });
    }
  }

  for (final f in itemFamilies.where((f) => f.ready)) {
    test('item icons: ${f.label}', () async {
      final presets = ItemKit.presetsOf(f.id);
      expect(presets, isNotEmpty, reason: f.id);
      for (final d in presets) {
        final m = buildItemModel(d);
        await checkIcon('${f.id} ${d.name}', await itemIconPng(m, render));
      }
    });
  }

  test('plain item icons still read at 32 pixels: enough of the square '
      'is the thing itself', () async {
    for (final k in plainKinds) {
      final f = k.family;
      final m = buildItemModel(
        GameItemDesign(
          name: k.label,
          family: f,
          parts: {'${f}Kind': k.id, '${f}Way': '${k.id}.${k.ways.first.id}'},
        ),
      );
      final codec = await ui.instantiateImageCodec(
        await itemIconPng(m, render),
      );
      final img = (await codec.getNextFrame()).image;
      final px = (await img.toByteData())!;
      img.dispose();
      var on = 0;
      for (var i = 3; i < px.lengthInBytes; i += 4) {
        if (px.getUint8(i) > 0) on++;
      }
      final share = on / (inventoryIconSize * inventoryIconSize);
      // (Seen from the usual angle a wrench had 0.08, a syringe 0.06.)
      expect(share, greaterThan(0.1), reason: k.id);
    }
  });

  test('the clean look too, and the icon is named after the thing', () async {
    final m = buildWeaponModel(const WeaponDesign('longSword'))!;
    await checkIcon(
      'clean long sword',
      await weaponIconPng(m, GraphicsSafety.stage(FacetLook.clean)),
    );
    expect(iconName('  Dusk Blade ', 'Weapon'), 'Dusk Blade');
    expect(iconName(' ', 'Weapon'), 'Weapon');
  });
}
