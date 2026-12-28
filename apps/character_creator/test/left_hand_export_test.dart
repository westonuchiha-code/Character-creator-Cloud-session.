// What the character carries, each saved as its own .glb from the Start
// menu: a sword in each hand gives two files, the left hand's its own
// sword and not the right's again; a shield takes the left sword's place
// in the menu.
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

void main() {
  testWidgets('each hand\'s sword and the shield export from the menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('left_hand');
    addTearDown(() => dir.deleteSync(recursive: true));
    final out = Directory('${dir.path}/exports');
    Exports.folderOverride = out;
    addTearDown(() => Exports.folderOverride = null);
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final swords = weaponTypesOf(WeaponKind.sword);
    final right = WeaponDesign(swords.first.id);
    final left = WeaponDesign(swords[1].id);
    final shield = WeaponDesign(weaponTypesOf(WeaponKind.shield).first.id);
    final two = junoDesign
        .withWeapon(WeaponCarry.rightHand, right)
        .withLeftHand(left);
    final factory = ModelFactory(inline: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            controller: CreatorController(two),
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));

    Future<void> idle(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    Future<void> press(PadButton b) async {
      home.handlePad(b);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
    }

    String? focused() {
      final c = FocusManager.instance.primaryFocus?.context as Element?;
      String? t;
      void look(Element e) {
        if (t != null) return;
        if (e.widget case final Text w) t = w.data;
        e.visitChildren(look);
      }

      c?.visitChildren(look);
      return t;
    }

    /// Start, down to [label]; A when it is [there], else B.
    Future<void> choose(String label, {bool there = true}) async {
      await press(PadButton.start);
      await idle(5);
      for (var i = 0; i < 60 && focused() != label; i++) {
        await press(PadButton.down);
      }
      expect(focused() == label, there, reason: label);
      await press(there ? PadButton.south : PadButton.east);
      await idle(5);
    }

    Future<Uint8List> file(WeaponDesign d) async {
      final f = File('${out.path}/${Exports.fileName(d.label, 'weapon')}.glb');
      for (var i = 0; i < 1000 && !f.existsSync(); i++) {
        await idle(1);
      }
      expect(f.existsSync(), isTrue, reason: '${d.label} written');
      await idle(10);
      return f.readAsBytesSync();
    }

    Uint8List own(WeaponDesign d) => gearGlbJob((d.toJson(), home.look.index))!;

    await choose('Export left-hand sword (.glb)');
    final leftFile = await file(left);
    expect(leftFile, own(left));
    // (Read back: this sword's own design, and where the hand holds it.)
    final j = glbJson(leftFile)!;
    expect(((j['extras']! as Map)['design']! as Map)['type'], left.type);
    expect([
      for (final n in j['nodes']! as List) (n as Map)['name'],
    ], contains('grip'));

    await choose('Export held sword (.glb)');
    final rightFile = await file(right);
    expect(rightFile, own(right));
    expect(rightFile, isNot(leftFile));

    await choose('Export shield (.glb)', there: false);
    home.ctl.load(two.withWeapon(WeaponCarry.leftForearm, shield));
    await idle(2);
    await choose('Export left-hand sword (.glb)', there: false);
    await choose('Export shield (.glb)');
    expect(await file(shield), own(shield));
    expect(tester.takeException(), isNull);
  });
}
