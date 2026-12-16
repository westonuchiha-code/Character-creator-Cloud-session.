// Screenshots of the Game pack page: a phone (390×844 dp) and a desktop
// window (1280×720), with one of each kind in the Locker and a few
// picked.
//
//   flutter test tool/game_pack_shot_test.dart --dart-define=OUT=../../review/game_pack
//   (writes <OUT>/game_pack_phone.png and <OUT>/game_pack_desktop.png)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/game_pack/game_pack_page.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart' hide glbJson;
import 'package:vehicle_kit/vehicle_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: '.');

Future<void> _fonts() async {
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    (
      'MaterialIcons',
      [
        '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ],
    ),
  ]) {
    final l = FontLoader(fam);
    for (final f in files) {
      if (!File(f).existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }
}

Future<AssetLocker> _locker(Directory dir) async {
  final locker = AssetLocker.atDirectory('character_creator', dir);
  final sword = weaponTypesOf(WeaponKind.sword).first;
  for (final (kind, name, bytes) in [
    ('character', junoDesign.name, characterBytes(junoDesign)),
    ('character', 'Kei', characterBytes(junoDesign.copyWith(name: 'Kei'))),
    ('weapon', 'Sword', weaponBytes(WeaponDesign(sword.id))),
    ('ride', skateboardPresets.first.name, rideBytes(skateboardPresets.first)),
    ('room', startRoom.name, roomBytes(startRoom)),
    ('item', gameItemPresets.first.name, itemBytes(gameItemPresets.first)),
    ('vehicle', vehiclePresets.first.name, vehicleBytes(vehiclePresets.first)),
    ('car', CarKit.presets.first.name, carBytes(CarKit.presets.first)),
  ]) {
    await locker.save(
      type: AssetType.preset,
      name: name,
      bytes: bytes,
      extension: 'json',
      tags: [kind, 'character creator'],
      extra: {'kind': kind},
    );
  }
  return locker;
}

Future<ui.Image> _shot(
  WidgetTester t,
  AssetLocker locker,
  Size size,
  double ratio,
) async {
  t.view.physicalSize = size * ratio;
  t.view.devicePixelRatio = ratio;
  await t.pumpWidget(
    RepaintBoundary(
      key: const Key('s'),
      child: MaterialApp(
        theme: Cc.theme(),
        debugShowCheckedModeBanner: false,
        home: GamePackPage(locker: locker, look: FacetLook.ps1),
      ),
    ),
  );
  final s = t.state<GamePackPageState>(find.byType(GamePackPage));
  await t.runAsync(s.reload);
  await t.pump();
  // (A few picked: both characters, the sword.)
  await t.tap(find.text('All').first);
  await t.tap(find.text('Sword'));
  await t.pump();
  // (The ticks and the button finish their animations.)
  await t.pump(const Duration(milliseconds: 600));
  final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('s')));
  return (await t.runAsync(() => b.toImage(pixelRatio: ratio)))!;
}

Future<void> _save(WidgetTester t, ui.Image img, String name) =>
    t.runAsync(() async {
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
    });

void main() {
  testWidgets('game pack shots', (t) async {
    await t.runAsync(_fonts);
    addTearDown(t.view.reset);
    final tmp = (await t.runAsync(
      () => Directory.systemTemp.createTemp('game_pack_shot'),
    ))!;
    final locker = (await t.runAsync(() => _locker(tmp)))!;
    await _save(
      t,
      await _shot(t, locker, const Size(390, 844), 2),
      'game_pack_phone.png',
    );
    await _save(
      t,
      await _shot(t, locker, const Size(1280, 720), 1),
      'game_pack_desktop.png',
    );
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => tmp.delete(recursive: true));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
