import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/saves.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/stage.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_creator/src/tabs_gear.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_creator/src/weapons/weapon_stage.dart';
import 'package:character_creator/src/weapons/weapon_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

import 'name_answer.dart';
import 'widget_test.dart' show tooSmallToTap;

Future<(CreatorHomeState, ShellServices)> _pump(
  WidgetTester tester, {
  int cat = 0,
  int page = 0,
  SubjectKind subject = SubjectKind.weapons,
  Size size = const Size(1280, 800),
  CharacterLibrary? characters,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_weapon_test');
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
          library:
              characters ?? (CharacterLibrary(services.storage)..loaded = true),
          rideLibrary: RideLibrary(services.storage)..loaded = true,
          weaponLibrary: WeaponLibrary(services.storage)..loaded = true,
          startCategory: cat,
          startSub: page,
          startSubject: subject,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return (tester.state<CreatorHomeState>(find.byType(CreatorHome)), services);
}

/// Real time for files and pictures, then a frame.
Future<void> _idle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pump(const Duration(milliseconds: 30));
}

/// Types [text] into the open name box and finishes it.
Future<void> _answerName(
  WidgetTester tester,
  String text, {
  bool ask = true,
}) async {
  if (ask) {
    await tester.enterText(find.byKey(const Key('askText')), text);
    await tester.testTextInput.receiveAction(TextInputAction.done);
  }
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 40));
  }
}

void main() {
  // (A picture shared between tests could be left waiting in one that
  // ended: each test uploads its own.)
  setUp(() => TextureCache.instance.enabled = false);
  tearDown(() => TextureCache.instance.enabled = true);

  test('undo, redo, repair and shuffle', () {
    final c = WeaponController();
    expect(c.design, startWeapon);
    c.set(c.design.copyWith(type: 'kiteShield'));
    // (A colourway of another type: its own first instead.)
    expect(c.design.colourway, weaponType('kiteShield')!.colourways.first.id);
    c.rename('  Guard ');
    expect(c.design.name, 'Guard');
    c.undo();
    expect(c.design.name, 'Kite shield');
    c.redo();
    expect(c.design.name, 'Guard');
    c.set(c.design.copyWith(name: ''));
    expect(c.design.name, isNotEmpty, reason: 'never without a name');
    final before = c.design;
    c.randomise();
    expect(c.design.type, before.type, reason: 'only the colourway');
    expect(c.design.colourway, isNot(before.colourway));
    for (var i = 0; i < 20; i++) {
      c.randomise(all: true);
      expect(buildWeaponModel(c.design), isNotNull);
    }
    c.startPreview(const WeaponDesign('longSword', 'dusk'));
    expect(c.shown.type, 'longSword');
    c.endPreview();
    expect(c.shown, c.design);
  });

  test('every design is offered, old ids load whole', () {
    for (final t in weaponTypes) {
      expect(repairWeapon(WeaponDesign(t.id)).type, t.id);
    }
    // A first-save weapon (old id, old colourway) is kept as it was.
    expect(
      weaponFromBytes(
        utf8.encode(
          '{"kind":"weapon","type":"roundShield","colourway":"hornet","name":"Sting"}',
        ),
      ),
      const WeaponDesign('roundShield', 'hornet', 'Sting'),
    );
    // An unknown colourway falls back to the design's first.
    expect(
      repairWeapon(const WeaponDesign('gunShield', 'nope', 'Bang')).colourway,
      weaponType('gunShield')!.colourways.first.id,
    );
    expect(
      builtInWeapons(WeaponCarry.leftForearm).length,
      weaponTypesOf(WeaponKind.shield).length,
    );
  });

  test('weapons save and load (device list and Locker bytes)', () async {
    final dir = Directory.systemTemp.createTempSync('creator_weapons');
    addTearDown(() => dir.deleteSync(recursive: true));
    final storage = AppStorage(dir);
    final lib = WeaponLibrary(storage);
    const a = WeaponDesign('longSword', 'sunforge', 'Dawn');
    const b = WeaponDesign('roundShield', 'hornet', 'Sting');
    final ida = await lib.save(a, thumb: [1, 2]);
    await lib.save(b);
    await lib.save(a, id: ida);
    final again = WeaponLibrary(storage);
    await again.load();
    expect(again.items, [a, b]);
    final dawn = again.items.first;
    expect(again.idOf(dawn), ida);
    expect(await again.thumb(dawn), [1, 2]);
    await again.delete(dawn);
    expect(again.items, [b]);
    expect(await again.thumb(dawn), isNull);

    final bytes = weaponBytes(a);
    expect(isWeaponBytes(bytes), isTrue);
    expect(weaponFromBytes(bytes), a);
    expect(jsonDecode(utf8.decode(bytes))['kind'], 'weapon');
    expect(isWeaponBytes(characterBytes(junoDesign)), isFalse);
    expect(
      () => weaponFromBytes(characterBytes(junoDesign)),
      throwsFormatException,
    );
  });

  test('the turntable frames every weapon', () async {
    for (final t in weaponTypes) {
      final show = WeaponDisplay(
        await instantiateWeapon(buildWeaponModel(WeaponDesign(t.id))!),
      );
      // (A box mod lying on its side stands low: it is long across.)
      expect(
        math.max(show.height, show.width),
        greaterThan(0.12),
        reason: t.id,
      );
      expect(show.height, greaterThan(0.05), reason: t.id);
      expect(show.span, greaterThan(show.height), reason: t.id);
      // (It stands on the floor, its middle over the turntable's.)
      final b = <double>[];
      show.root.visit(Matrix4.identity(), (n, w) {
        if (n.mesh == null) return;
        final p = n.mesh!.positions;
        for (var i = 0; i < p.length; i += 3) {
          b.add(w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).y);
        }
      });
      expect(
        b.reduce((x, y) => x < y ? x : y),
        closeTo(WeaponDisplay.lift, 1e-3),
      );
      final cam = WeaponCam()..fit(show);
      expect(
        cam.at.y,
        closeTo(show.centre.y - show.span * WeaponCam.lookBelow, 1e-6),
      );
      show.dispose();
    }
  });

  test('the turntable stops when the weapon is turned by hand', () {
    final cam = WeaponCam();
    expect(cam.autoTurn, isFalse, reason: 'it first stands front on');
    cam.toggleAutoTurn();
    cam.update(1);
    expect(cam.turn, closeTo(WeaponCam.turntableRate, 1e-9));
    cam.nudge(0.5, 0);
    expect(cam.autoTurn, isFalse);
    final held = cam.turn;
    cam.update(1);
    expect(cam.turn, held, reason: 'it stays where it was left');
    cam.toggleAutoTurn();
    cam.update(1);
    expect(cam.turn, greaterThan(held));
    cam.spin = 1;
    cam.update(0.1);
    expect(cam.autoTurn, isFalse, reason: 'the stick stops it too');
  });

  test(
    'a shield stands still, front on, and L3 brings the front back',
    () async {
      final sword = WeaponDisplay(
        await instantiateWeapon(buildWeaponModel(startWeapon)!),
      );
      final shield = WeaponDisplay(
        await instantiateWeapon(
          buildWeaponModel(const WeaponDesign('kiteShield'))!,
        ),
      );
      final cam = WeaponCam()..fit(sword);
      cam.update(5);
      expect(cam.autoTurn, isFalse, reason: 'a sword first stands still too');
      cam.toggleAutoTurn();
      cam.update(5);
      expect(cam.autoTurn, isTrue, reason: 'and turns when switched on');
      // The shield arrives: the turntable stops and turns back to its front.
      cam.fit(shield);
      expect(cam.autoTurn, isFalse);
      for (var i = 0; i < 120; i++) {
        cam.update(1 / 30);
      }
      double front() {
        // (The face looks out along +x of the turned stand; the camera sits
        // at (sin yaw, cos yaw) round it.)
        final face = Vector3(math.cos(cam.turn), 0, -math.sin(cam.turn));
        final eye = Vector3(math.sin(cam.yaw), 0, math.cos(cam.yaw));
        return face.dot(eye);
      }

      expect(front(), greaterThan(0.6), reason: 'its painted face shows');
      final held = cam.turn;
      for (var i = 0; i < 120; i++) {
        cam.update(1 / 30);
      }
      expect(cam.turn, held, reason: 'it stays still');
      // Turned round to its back by hand, then L3 (the page's shot).
      cam.drag(330, 0);
      cam.update(0.5);
      expect(front(), lessThan(0));
      cam.reset();
      for (var i = 0; i < 120; i++) {
        cam.update(1 / 30);
      }
      expect(front(), greaterThan(0.6), reason: 'front on again');
      // Switched on with X it turns; a new page's shot stops it, front on.
      cam.toggleAutoTurn();
      cam.update(4);
      cam.go('face');
      for (var i = 0; i < 120; i++) {
        cam.update(1 / 30);
      }
      expect(cam.autoTurn, isFalse);
      expect(
        front(),
        closeTo(math.cos(math.pi / 2 - weaponFaceYaw), 0.01),
        reason: 'the flat side',
      );
      sword.dispose();
      shield.dispose();
    },
  );

  for (final (name, size) in [
    ('TV', const Size(1920, 1080)),
    ('Retroid', const Size(451, 393)),
  ]) {
    testWidgets('every weapon page lays out on a $name screen', (tester) async {
      for (final (kind, d) in const [
        (WeaponKind.sword, WeaponDesign('glassPaddle', '', 'Club')),
        (WeaponKind.shield, WeaponDesign('gunShield', '', 'Bang')),
      ]) {
        for (final (ci, c) in weaponCategoriesFor(kind).indexed) {
          for (final (pi, p) in c.pages.indexed) {
            await _pump(tester, cat: ci, page: pi, size: size);
            final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
            w.ctl.load(d);
            w.goCategory(ci, pageIndex: pi);
            await tester.pump(const Duration(milliseconds: 50));
            final why = '${kind.name} ${c.label} › ${p.label}';
            expect(w.category.id, c.id, reason: why);
            expect(w.page.label, p.label, reason: why);
            expect(find.text(p.label.toUpperCase()), findsWidgets, reason: why);
            expect(tooSmallToTap(tester), isEmpty, reason: why);
            expect(tester.takeException(), isNull, reason: why);
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    });
  }

  testWidgets('the Start menu reaches the Weapon Creator and back', (
    tester,
  ) async {
    final (home, _) = await _pump(tester, subject: SubjectKind.character);
    home.setInputMode(InputMode.pad);
    Future<void> menu(CreatorInput input, String label) async {
      input.handlePad(PadButton.start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      for (
        var i = 0;
        i < 20 && find.text(label).hitTestable().evaluate().isEmpty;
        i++
      ) {
        input.handlePad(PadButton.r1);
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.tap(find.text(label));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await menu(home, 'Weapon Creator');
    expect(home.subject, SubjectKind.weapons);
    final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
    // It opens on the Type tab; then the first part, left/right a row's
    // value, LT/RT the categories.
    expect(w.category.id, 'type');
    w.stepCategory(1);
    await tester.pump();
    expect(w.category.id, 'blade');
    expect(w.page.label, 'Style');
    final was = w.ctl.design.partAt(WeaponSlot.blade);
    w.setInputMode(InputMode.pad);
    for (final b in [PadButton.up, PadButton.right]) {
      w.handlePad(b);
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(w.ctl.design.partAt(WeaponSlot.blade), isNot(was));
    expect(w.ctl.design.type, startWeapon.type, reason: 'only the blade');
    w.stepCategory(1);
    await tester.pump();
    expect(w.category.id, 'guard');
    w.stepCategory(-3);
    await tester.pump();
    expect(w.category.id, 'pommel');
    await menu(w, 'Ride Creator');
    expect(home.subject, SubjectKind.rides);
    home.setSubject(SubjectKind.weapons);
    await tester.pump(const Duration(milliseconds: 50));
    // Its design and page were kept.
    expect(home.weapons.ctl.design.partAt(WeaponSlot.blade), isNot(was));
    final again = tester.state<WeaponHomeState>(find.byType(WeaponHome));
    expect(again.category.id, 'type', reason: 'it opens on Type');
    await menu(again, 'Character Creator');
    expect(home.subject, SubjectKind.character);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Load in the menu: ready-made swords and shields, and mine', (
    tester,
  ) async {
    final (home, _) = await _pump(tester);
    const mine = WeaponDesign('longSword', 'glacier', 'Frost');
    home.weapons.library!.items.add(mine);
    final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
    w.setInputMode(InputMode.pad);
    Future<void> press(PadButton b) async {
      w.handlePad(b);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    String? focused() {
      final c = FocusManager.instance.primaryFocus?.context;
      String? t;
      void look(Element e) {
        if (t != null) return;
        if (e.widget is Text) t = (e.widget as Text).data;
        e.visitChildren(look);
      }

      (c as Element?)?.visitChildren(look);
      return t;
    }

    Future<void> openLoad() async {
      await press(PadButton.start);
      for (var i = 0; i < 10 && focused() != 'Load sword or shield'; i++) {
        await press(PadButton.down);
      }
      expect(focused(), 'Load sword or shield');
      await press(PadButton.south);
      expect(find.byType(LoadDialog<(WeaponDesign, bool)>), findsOneWidget);
    }

    // It opens on the Type tab, the weapon as it is.
    expect(w.category.id, 'type');
    await openLoad();
    final load = tester.state<LoadDialogState<(WeaponDesign, bool)>>(
      find.byType(LoadDialog<(WeaponDesign, bool)>),
    );
    expect(load.tab, 0, reason: 'a sword: the swords first');
    expect(find.text(weaponCarryNote), findsOneWidget);
    expect(
      focused(),
      weaponType(startWeapon.type)!.label,
      reason: 'the cursor on the one being made',
    );
    // RB: the shields; A loads the first, and the creator opens on its
    // first part.
    await press(PadButton.r1);
    expect(load.tab, 1);
    final shield = weaponTypesOf(WeaponKind.shield).first;
    expect(focused(), shield.label);
    await press(PadButton.south);
    expect(find.byType(LoadDialog<(WeaponDesign, bool)>), findsNothing);
    expect(w.ctl.design.type, shield.id);
    expect(w.ctl.design.name, shield.label, reason: 'named for its type');
    expect(w.category.id, 'shape');
    expect(w.ctl.canUndo, isTrue, reason: 'undone like any change');
    // My weapons: the saved one, as it was saved.
    await openLoad();
    await press(PadButton.r1);
    expect(focused(), 'Frost');
    await press(PadButton.south);
    expect(w.ctl.design, mine);
    expect(w.s.savedId, home.weapons.library!.idOf(mine));
    expect(w.category.id, 'blade');
    // B closes it with nothing changed.
    await openLoad();
    await press(PadButton.east);
    expect(find.byType(LoadDialog<(WeaponDesign, bool)>), findsNothing);
    expect(w.ctl.design, mine);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving a weapon asks for a name: not empty, not taken', (
    tester,
  ) async {
    final (home, _) = await _pump(tester);
    final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
    final lib = home.weapons.library!;
    const other = WeaponDesign('longSword', 'glacier', 'Frost');
    await tester.runAsync(() => lib.save(other));
    // A new vape wand is not called Blade.
    w.ctl.set(WeaponDesign(weaponTypesOf(WeaponKind.vape).first.id));
    expect(w.ctl.design.name, isNot('Blade'));
    expect(w.ctl.design.name, w.ctl.type.label);
    // Old "Blade" names on non-blades read as their type; a type change
    // renames a type-named weapon.
    expect(
      repairWeapon(const WeaponDesign('kiteShield', '', 'Blade')).name,
      weaponType('kiteShield')!.label,
    );
    w.ctl.set(w.ctl.design.copyWith(type: 'kiteShield'));
    expect(w.ctl.design.name, weaponType('kiteShield')!.label);
    w.ctl.set(WeaponDesign(weaponTypesOf(WeaponKind.vape).first.id));

    // It asks first (pre-filled), and nothing is saved until answered.
    unawaited(w.save());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('askText')), findsOneWidget);
    expect(lib.items.length, 1);
    await _answerName(tester, '');
    expect(find.byKey(const Key('askText')), findsOneWidget, reason: 'empty');
    await _answerName(tester, 'frost');
    expect(find.byKey(const Key('askText')), findsOneWidget, reason: 'taken');
    expect(lib.items.length, 1);
    await _answerName(tester, 'Puffer');
    for (var i = 0; i < 100 && (lib.items.length < 2 || i < 25); i++) {
      await _answerName(tester, 'Puffer', ask: false);
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(lib.items.length, 2);
    expect(lib.items.first.name, 'Puffer');
    final id = w.s.savedId!;
    // Saving the same one again may keep its name; it stays one save.
    unawaited(w.save());
    await tester.pump(const Duration(milliseconds: 100));
    await _answerName(tester, 'Puffer');
    for (var i = 0; i < 25; i++) {
      await _answerName(tester, 'Puffer', ask: false);
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(lib.items.length, 2);
    expect(w.s.savedId, id);
    expect(tester.takeException(), isNull);
  });

  test('each part page shuffles only its own', () {
    final c = WeaponController();
    final was = c.design;
    c.randomiseSlot(WeaponSlot.guard);
    expect(
      c.design.partAt(WeaponSlot.guard),
      isNot(was.partAt(WeaponSlot.guard)),
    );
    expect(c.design.partAt(WeaponSlot.blade), was.partAt(WeaponSlot.blade));
    final before = c.design;
    c.randomiseOptions(WeaponSlot.blade, isSizeOption);
    expect(c.design, isNot(before));
    expect(c.design.options.keys.every((k) => k.startsWith('blade.')), isTrue);
    for (final k in c.design.options.keys) {
      final o = c.design.partAt(WeaponSlot.blade)!.option(k.split('.').last)!;
      expect(isSizeOption(o), isTrue, reason: k);
    }
    c.randomiseOptions(WeaponSlot.blade, isColourOption);
    expect(buildWeaponModel(c.design), isNotNull);
  });

  testWidgets('each zone of a part has its material and its colour', (
    tester,
  ) async {
    await _pump(tester, cat: 1, page: 2);
    final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
    expect(w.category.id, 'blade');
    expect(w.page.label, 'Colour');
    final rows = w.nav.rows();
    expect(rows.map((r) => r.label), [
      'Colourway (all parts)',
      'Edge material',
      'Edge colour',
      'Core material',
      'Core colour',
    ]);
    // The core in a colour off the colourway, the edge as it was.
    final core = rows.firstWhere((r) => r.label == 'Core colour') as ColourRow;
    expect(core.palette.length, greaterThan(12), reason: 'a full palette');
    core.onPick(0xFF2060E0);
    await tester.pump();
    const zone = WeaponZone(WeaponSlot.blade, WeaponChannel.second);
    expect(w.ctl.design.zoneColour(zone), 0xFF2060E0);
    // A material picked after drops the colour.
    final mat =
        w.nav.rows().firstWhere((r) => r.label == 'Core material') as ChoiceRow;
    mat.choices[7].pick();
    await tester.pump();
    expect(w.ctl.design.zoneColour(zone), isNull);
    expect(w.ctl.design.zoneMaterial(zone), 7);
    // Every part's Colour page has rows (or says why not).
    for (final kind in WeaponKind.values) {
      w.ctl.load(
        weaponTypesOf(kind).first.id == 'shortSword'
            ? startWeapon
            : WeaponDesign(weaponTypesOf(kind).first.id),
      );
      for (final (ci, c) in weaponCategoriesFor(kind).indexed.skip(1)) {
        w.goCategory(ci, pageIndex: c.pages.length - 1);
        await tester.pump();
        expect(w.page.label, 'Colour');
        expect(w.nav.rows(), isNotEmpty, reason: c.id);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Type tab switches blades, wands and shields', (
    tester,
  ) async {
    await _pump(tester);
    final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
    ChoiceRow row() => w.nav.rows().first as ChoiceRow;
    expect(w.category.id, 'type');
    expect(row().choices.map((c) => c.label), [
      'Blades',
      'Shields',
      'Wands',
      'Brushes',
      'Walking sticks',
      'Guns',
    ]);
    expect(w.ctl.type.kind, WeaponKind.sword);
    // Walking sticks: their own parts, the handle first.
    row().choices[4].pick();
    await tester.pump();
    expect(w.ctl.type.kind, WeaponKind.stick);
    expect(w.ctl.design.type, weaponTypesOf(WeaponKind.stick).first.id);
    w.stepCategory(1);
    await tester.pump();
    expect(w.category.id, weaponSlotsOf(WeaponKind.stick).first.name);
    w.stepCategory(-1);
    await tester.pump();
    // Paintbrushes: their own parts, the bristles first.
    row().choices[3].pick();
    await tester.pump();
    expect(w.ctl.type.kind, WeaponKind.brush);
    expect(w.ctl.design.type, weaponTypesOf(WeaponKind.brush).first.id);
    w.stepCategory(1);
    await tester.pump();
    expect(w.category.id, weaponSlotsOf(WeaponKind.brush).first.name);
    w.stepCategory(-1);
    await tester.pump();
    row().choices[2].pick();
    await tester.pump();
    expect(w.ctl.type.kind, WeaponKind.vape);
    expect(w.ctl.design.type, weaponTypesOf(WeaponKind.vape).first.id);
    expect(w.category.id, 'type');
    expect(w.ctl.canUndo, isTrue);
    w.stepCategory(1);
    await tester.pump();
    expect(w.category.id, weaponSlotsOf(WeaponKind.vape).first.name);
    w.stepCategory(-1);
    await tester.pump();
    row().choices[1].pick();
    await tester.pump();
    expect(w.ctl.type.kind, WeaponKind.shield);
    w.stepCategory(1);
    await tester.pump();
    expect(w.category.id, 'shape');
    w.stepCategory(-1);
    await tester.pump();
    w.ctl.undo();
    await tester.pump();
    expect(w.ctl.type.kind, WeaponKind.vape);
    expect(tester.takeException(), isNull);
  });

  test('every kind first shows its front to the viewer', () {
    for (final kind in WeaponKind.values) {
      final cam = WeaponCam()..shield = kind == WeaponKind.shield;
      cam.turning = true;
      cam.go('full');
      for (var i = 0; i < 300; i++) {
        cam.update(1 / 30);
      }
      expect(cam.turning, isFalse, reason: kind.name);
      expect(cam.turn % (2 * math.pi), closeTo(0, 1e-3), reason: kind.name);
      expect(cam.yaw, closeTo(WeaponCam.frontYaw, 1e-3), reason: kind.name);
    }
  });

  test('every part option is on exactly one page of its part', () {
    for (final kind in WeaponKind.values) {
      final cats = weaponCategoriesFor(kind);
      expect(cats.map((c) => c.id), [
        'type',
        for (final s in weaponSlotsOf(kind)) s.name,
      ]);
      for (final slot in weaponSlotsOf(kind)) {
        final pages = cats.firstWhere((c) => c.id == slot.name).pages;
        expect(pages.first.label, 'Style');
        for (final p in weaponPartsOf(slot)) {
          for (final o in p.options) {
            final page = isColourOption(o)
                ? 'Colour'
                : isSizeOption(o)
                ? 'Adjust'
                : 'Style';
            expect(
              pages.map((x) => x.label),
              contains(page),
              reason: '${slot.name}.${o.id}',
            );
          }
        }
      }
    }
  });

  testWidgets('a weapon saves to the device and the Asset Locker, and loads', (
    tester,
  ) async {
    final (home, services) = await _pump(tester);
    final w = tester.state<WeaponHomeState>(find.byType(WeaponHome));
    Future<void> idle([int n = 6]) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    w.ctl.set(const WeaponDesign('kiteShield', 'wildfire', 'Blaze wall'));
    await tester.pump();
    unawaited(w.save());
    await tester.pump(const Duration(milliseconds: 100));
    await _answerName(tester, 'Blaze wall');
    for (var i = 0; i < 200 && !home.weapons.library!.has('Blaze wall'); i++) {
      await idle(1);
    }
    expect(home.weapons.library!.items.single.name, 'Blaze wall');
    List<AssetInfo> presets = const [];
    for (var i = 0; i < 100 && presets.isEmpty; i++) {
      await idle(1);
      presets = (await tester.runAsync(
        () => services.locker.list(type: AssetType.preset),
      ))!;
    }
    expect(presets.map((a) => a.name), ['Blaze wall']);
    expect(presets.single.extra['kind'], WeaponDesign.kind);
    expect(isCreation(presets.single), isTrue);
    final bytes = (await tester.runAsync(
      () => services.locker.read(presets.single),
    ))!;
    expect(weaponFromBytes(bytes), w.ctl.design);

    // Loaded back (as the Locker's picker or My saves would).
    w.ctl.load(startWeapon);
    w.ctl.load(weaponFromBytes(bytes));
    expect(w.ctl.design.name, 'Blaze wall');
    expect(w.ctl.canUndo, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the character carries a sword and a shield, moves and all', (
    tester,
  ) async {
    final gear = categories.indexWhere((c) => c.id == 'gear');
    final (home, services) = await _pump(
      tester,
      subject: SubjectKind.character,
      cat: gear,
    );
    // A saved weapon is offered beside the built-ins.
    const mine = WeaponDesign('longSword', 'glacier', 'Frost');
    home.weapons.library!.items.add(mine);
    home.goCategory(gear);
    await tester.pump();
    final rows = home.nav.rows();
    expect(rows.map((r) => r.label), containsAll(['Right hand', 'Left arm']));
    final right = rows.firstWhere((r) => r.label == 'Right hand') as ChoiceRow;
    final labels = [for (final c in right.choices) c.label];
    expect(labels.first, 'Nothing');
    expect(labels, contains('Frost'));
    expect(labels.length, 1 + 1 + builtInWeapons(WeaponCarry.rightHand).length);

    // The pad: down to the row, right picks the next (Frost).
    home.setInputMode(InputMode.pad);
    for (final b in [PadButton.up, PadButton.right]) {
      home.handlePad(b);
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(home.ctl.design.rightHand, mine);
    home.ctl.set(
      home.ctl.design.withWeapon(
        WeaponCarry.leftForearm,
        const WeaponDesign('kiteShield', 'royal'),
      ),
    );
    // A built-in in another colourway: still chosen on its row, its
    // colours beside it.
    home.ctl.set(
      home.ctl.design.withWeapon(
        WeaponCarry.leftForearm,
        const WeaponDesign('kiteShield', 'moss'),
      ),
    );
    await tester.pump();
    final gearRows = home.nav.rows();
    final left = gearRows.firstWhere((r) => r.label == 'Left arm') as ChoiceRow;
    expect(left.at, greaterThan(0));
    final colours =
        gearRows.firstWhere((r) => r.label == 'Shield colours') as ChoiceRow;
    expect(colours.choices[colours.at].label, 'Moss');
    expect([
      for (final c in left.choices) c.label,
    ], containsAll(['Pavise', 'Gun shield', 'Beast face']));
    home.ctl.set(
      home.ctl.design.withWeapon(
        WeaponCarry.leftForearm,
        const WeaponDesign('kiteShield', 'royal'),
      ),
    );
    final stage = tester.state<CharacterStageState>(
      find.byType(CharacterStage),
    );
    stage.flushRebuild();
    for (var i = 0; i < 200 && stage.weapons.length < 2; i++) {
      await _idle(tester);
    }
    expect(stage.weapons.map((w) => w.model.type.id), [
      'longSword',
      'kiteShield',
    ]);
    final c = stage.character!;
    expect(c.joints['handR']!.children, contains(stage.weapons[0].node));
    expect(c.joints['lowerArmL']!.children, contains(stage.weapons[1].node));
    // (The kite shield settles to each pose.)
    expect(c.posed, isNotEmpty);
    // A move plays with them on.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(tester.takeException(), isNull);

    // Saved with the character, and read back.
    final lib = CharacterLibrary(services.storage);
    await tester.runAsync(() => lib.save(home.ctl.design));
    final back = CharacterLibrary(services.storage);
    await tester.runAsync(back.load);
    expect(back.items.single.rightHand, mine);
    expect(back.items.single.leftArm?.type, 'kiteShield');
    final fromLocker = characterFromBytes(characterBytes(home.ctl.design));
    expect(fromLocker.toJson(), home.ctl.design.toJson());

    // Taken off: the figure is built again without them.
    home.ctl.set(
      home.ctl.design
          .withWeapon(WeaponCarry.rightHand, null)
          .withWeapon(WeaponCarry.leftForearm, null),
    );
    stage.flushRebuild();
    for (var i = 0; i < 200 && stage.weapons.isNotEmpty; i++) {
      await _idle(tester);
    }
    expect(stage.weapons, isEmpty);
    expect(home.ctl.design.toJson().containsKey('weapons'), isFalse);
    expect(tester.takeException(), isNull);
  });

  test('an old character file loads unchanged', () {
    final old = junoDesign.toJson();
    expect(old.containsKey('weapons'), isFalse);
    final d = CharacterDesign.fromJson(jsonDecode(jsonEncode(old)));
    expect(d.rightHand, isNull);
    expect(d.leftArm, isNull);
    expect(jsonEncode(d.toJson()), jsonEncode(old));
  });
}
