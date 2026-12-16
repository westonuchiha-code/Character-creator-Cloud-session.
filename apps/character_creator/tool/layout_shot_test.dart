// Screenshots of the creators' top rows side by side, at the TV's full
// screen (1920×1080): the Character Creator, the Weapon Creator with a
// sword and with a shield, the skateboard, the Start menu with its Load
// row, and the Load screens.
//
//   flutter test tool/layout_shot_test.dart --dart-define=OUT=build/layout
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:vehicle_kit/vehicle_kit.dart' show vehiclePresets;
import 'package:item_kit/item_kit.dart' show gameItemPresets;

const out = String.fromEnvironment('OUT', defaultValue: 'build/layout');
const flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: 'C:/src/flutter-3.50.1',
);

Future<void> _fonts() async {
  final icons =
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf';
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    ('MaterialIcons', [icons]),
    (
      'Roboto',
      ['$flutterRoot/bin/cache/artifacts/material_fonts/roboto-regular.ttf'],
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

void main() {
  const screen = Size(1920, 1080);
  int cat(String id) => categories.indexWhere((c) => c.id == id);
  final shots = <(String, SubjectKind, int, String)>[
    ('1_character_body', SubjectKind.character, cat('body'), ''),
    ('2_weapon_sword_blade', SubjectKind.weapons, 0, ''),
    ('3_weapon_sword_blade_adjust', SubjectKind.weapons, 0, 'adjust'),
    ('3b_weapon_sword_blade_colour', SubjectKind.weapons, 0, 'colour'),
    ('5b_weapon_shield_face_colour', SubjectKind.weapons, 0, 'shieldFace'),
    ('4_weapon_shield_shape', SubjectKind.weapons, 0, 'shield'),
    ('5_weapon_shield_boss_colour', SubjectKind.weapons, 0, 'shieldBoss'),
    ('6_skateboard_deck', SubjectKind.rides, 0, ''),
    ('7_weapon_menu_load_row', SubjectKind.weapons, 0, 'menu'),
    ('8_weapon_load_swords', SubjectKind.weapons, 0, 'load'),
    ('9_weapon_load_shields', SubjectKind.weapons, 0, 'loadShields'),
    ('10_skateboard_menu_load_row', SubjectKind.rides, 0, 'menu'),
    ('11_skateboard_load', SubjectKind.rides, 0, 'load'),
    ('12_vehicle_body', SubjectKind.vehicles, 1, 'vehicle'),
    ('13_vehicle_paint', SubjectKind.vehicles, 6, 'vehicle'),
    ('14_item_type', SubjectKind.items, 0, 'item'),
    ('15_item_floaties', SubjectKind.items, 4, 'item'),
    ('16_item_key_type', SubjectKind.items, 0, 'item'),
    ('17_item_coin_faces', SubjectKind.items, 2, 'item'),
    ('18_item_gem_type', SubjectKind.items, 0, 'item'),
  ];
  for (final (name, subject, c, step) in shots) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('creator_layout');
      final services = (await tester.runAsync(() async {
        await _fonts();
        return ShellServices.create(appConfig, root: dir);
      }))!;
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('s'),
          child: ShellApp(
            services: services,
            home: (_) => CreatorApp(
              home: CreatorHome(
                sfx: Sfx(enabled: false),
                library: CharacterLibrary(services.storage)..loaded = true,
                startCategory: c,
                startSubject: subject,
                rideLibrary: RideLibrary(services.storage)..loaded = true,
                weaponLibrary: WeaponLibrary(services.storage)
                  ..loaded = true
                  ..items.add(
                    const WeaponDesign('longSword', 'sunforge', 'Dawnbreaker'),
                  ),
              ),
            ),
          ),
        ),
      );
      final CreatorInput input = switch (subject) {
        SubjectKind.rides => tester.state<RideHomeState>(find.byType(RideHome)),
        SubjectKind.weapons => tester.state<WeaponHomeState>(
          find.byType(WeaponHome),
        ),
        SubjectKind.rooms => tester.state<RoomHomeState>(find.byType(RoomHome)),
        SubjectKind.vehicles => tester.state<VehicleHomeState>(
          find.byType(VehicleHome),
        ),
        SubjectKind.items => tester.state<ItemHomeState>(find.byType(ItemHome)),
        SubjectKind.cars => tester.state<CarHomeState>(find.byType(CarHome)),
        SubjectKind.monsters => tester.state<MonsterHomeState>(
          find.byType(MonsterHome),
        ),
        SubjectKind.character => tester.state<CreatorHomeState>(
          find.byType(CreatorHome),
        ),
      };
      Future<void> wait(int n) async {
        for (var i = 0; i < n; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 12)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      input.padKindOverride = PadKind.xbox;
      input.setInputMode(InputMode.pad);
      if (input is ItemHomeState && step == 'item') {
        // (Orbitz drifting in a clear bottle; boba milk tea on the type.)
        input.ctl.load(
          gameItemPresets.firstWhere(
            (d) =>
                d.name ==
                (name.contains('floaties')
                    ? 'Orbit Drift'
                    : name.contains('key')
                    ? 'Castle Key'
                    : name.contains('coin')
                    ? 'Holo Ghost POG'
                    : name.contains('gem')
                    ? 'Diamond Stone'
                    : 'Boba Milk Tea'),
          ),
        );
        await tester.pump();
        input.goCategory(c);
        await tester.pump();
      }
      if (input is VehicleHomeState && step == 'vehicle') {
        // (A monster truck wearing a speedboat body.)
        input.ctl.load(
          vehiclePresets.firstWhere((v) => v.name == 'Boat Monster'),
        );
        await tester.pump();
      }
      if (input is WeaponHomeState) {
        if (step.startsWith('shield')) {
          input.ctl.load(const WeaponDesign('kiteShield', 'royal', 'Shield'));
          await tester.pump();
          if (step == 'shieldBoss') {
            input.goCategory(3, pageIndex: 2);
          } else if (step == 'shieldFace') {
            input.goCategory(1, pageIndex: 1);
          } else {
            input.goCategory(0, pageIndex: 0);
          }
        } else if (step == 'adjust') {
          input.goCategory(0, pageIndex: 1);
        } else if (step == 'colour') {
          // (The core in a colour of its own, the edge in gold.)
          input.ctl.set(
            input.ctl.design
                .withZoneColour(
                  const WeaponZone(WeaponSlot.blade, WeaponChannel.second),
                  0xFF2D6BE0,
                )
                .withOption(
                  WeaponSlot.blade,
                  input.ctl.design
                      .partAt(WeaponSlot.blade)!
                      .option('material')!,
                  7,
                ),
          );
          input.goCategory(0, pageIndex: 2);
        }
      }
      await wait(400);
      switch (step) {
        case 'menu':
          input.handlePad(PadButton.start);
          await wait(10);
          for (var i = 0; i < 1; i++) {
            input.handlePad(PadButton.down);
            await wait(4);
          }
        case 'load' || 'loadShields':
          if (input is WeaponHomeState) {
            unawaited(input.openLoad());
          } else if (input is RideHomeState) {
            unawaited(input.openLoad());
          }
          await wait(10);
          if (step == 'loadShields') {
            input.handlePad(PadButton.r1);
          }
          await wait(300);
        default:
          input.handlePad(PadButton.down);
      }
      await wait(30);
      final b = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('s')),
      );
      await tester.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(out).createSync(recursive: true);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
      await tester.pumpWidget(const SizedBox());
      dir.deleteSync(recursive: true);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
