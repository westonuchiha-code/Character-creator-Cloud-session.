import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/vehicles/vehicle_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:pad_input/pad_input.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

Future<CreatorHomeState> _pump(
  WidgetTester tester, {
  int cat = 0,
  int page = 0,
  SubjectKind subject = SubjectKind.vehicles,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_vehicle_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  final services = (await tester.runAsync(
    () => ShellServices.create(appConfig, root: dir),
  ))!;
  final factory = ModelFactory(inline: true);
  await tester.pumpWidget(
    ShellApp(
      services: services,
      home: (_) => CreatorApp(
        factory: factory,
        thumbs: ThumbCache(factory, enabled: false),
        home: CreatorHome(
          sfx: Sfx(enabled: false),
          library: CharacterLibrary(services.storage)..loaded = true,
          startCategory: cat,
          startSub: page,
          startSubject: subject,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<CreatorHomeState>(find.byType(CreatorHome));
}

void main() {
  test('every slot and colour of the kit is on a page', () {
    final src = File('lib/src/vehicles/vehicle_tabs.dart').readAsStringSync();
    for (final s in VehicleKit.slots) {
      expect(src.contains("'${s.id}'"), isTrue, reason: 'slot ${s.id}');
    }
    for (final c in VehicleKit.channels) {
      expect(
        src.contains("'${c.id}'") || c.area == 'paint',
        isTrue,
        reason: 'colour ${c.id}',
      );
    }
  });

  test('undo, redo, drags as one step, repairs', () {
    final c = VehicleController();
    final start = c.design;
    for (var i = 0; i < 5; i++) {
      c.set(
        c.design.copyWith(colors: {...c.design.colors, 'body': 0xFF000100 + i}),
        group: 'colour body',
      );
    }
    c.undo();
    expect(sameVehicle(c.design, start), isTrue);
    c.redo();
    expect(c.design.colors['body'], 0xFF000104);
    expect(c.set(c.design.withPart('body', 'no such body')), isTrue);
    expect(VehicleKit.validate(c.design), isEmpty);
    for (var i = 0; i < 20; i++) {
      c.randomise(i.isEven ? null : 'paint');
      expect(VehicleKit.validate(c.design), isEmpty);
    }
  });

  test('the export jobs make a .glb and its sidecar', () {
    final d = vehiclePresets[3];
    final glb = vehicleGlbJob((d.toJson(), 0));
    expect(glb.sublist(0, 4), [0x67, 0x6C, 0x54, 0x46]);
    final side = jsonDecode(vehicleSidecarJob((d.toJson(), 0))) as Map;
    expect(side['kind'], 'vehicle.game');
    expect(side['waterline'], 0);
    expect(side['seats'], isNotEmpty);
  });

  testWidgets('the Vehicle Creator opens on the chassis; every page shows', (
    tester,
  ) async {
    final home = await _pump(tester);
    expect(find.byType(VehicleHome), findsOneWidget);
    final v = tester.state<VehicleHomeState>(find.byType(VehicleHome));
    expect(v.category.id, 'chassis');
    for (final (ci, c) in vehicleCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        v.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(v.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(tester.takeException(), isNull);
      }
    }
    // The Start menu's way over to the character and back.
    home.setSubject(SubjectKind.character);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(VehicleHome), findsNothing);
    home.setSubject(SubjectKind.vehicles);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(VehicleHome), findsOneWidget);
  });

  testWidgets('any body on any chassis, by the pad', (tester) async {
    await _pump(tester);
    final v = tester.state<VehicleHomeState>(find.byType(VehicleHome));
    v.setInputMode(InputMode.pad);
    // Chassis page: the first row is the chassis; right steps it.
    v.handlePad(PadButton.down);
    await tester.pump();
    final was = v.ctl.design.chassis;
    v.handlePad(PadButton.right);
    await tester.pump(const Duration(milliseconds: 50));
    expect(v.ctl.design.chassis, isNot(was));
    // The body category: a boat body on a monster truck.
    v.ctl.set(v.ctl.design.withPart('chassis', 'monster'));
    v.goCategory(1);
    await tester.pump();
    v.ctl.set(v.ctl.design.withPart('body', 'speedboat'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(v.ctl.design.chassis, 'monster');
    expect(v.ctl.design.body, 'speedboat');
    // Randomise (X) changes this category only.
    final chassis = v.ctl.design.chassis;
    for (var i = 0; i < 5; i++) {
      v.handlePad(PadButton.west);
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(v.ctl.design.chassis, chassis);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved vehicle is in the library and loads back', (
    tester,
  ) async {
    await _pump(tester);
    final v = tester.state<VehicleHomeState>(find.byType(VehicleHome));
    final lib = v.s.library!;
    await tester.runAsync(() async {
      await lib.load();
      await lib.save(vehiclePresets[2], id: 'abc');
    });
    expect(lib.items.single.name, vehiclePresets[2].name);
    v.ctl.load(lib.items.single);
    expect(v.ctl.design.body, vehiclePresets[2].body);
    expect(isVehicleBytes(vehicleBytes(v.ctl.design)), isTrue);
    expect(
      vehicleFromBytes(vehicleBytes(v.ctl.design)).name,
      v.ctl.design.name,
    );
  });
}
