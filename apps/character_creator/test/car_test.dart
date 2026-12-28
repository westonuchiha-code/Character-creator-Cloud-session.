import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/cars/car_stage.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart' show TextureCache;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:pad_input/pad_input.dart';

Future<CreatorHomeState> _pump(
  WidgetTester tester, {
  int cat = 0,
  int page = 0,
  SubjectKind subject = SubjectKind.cars,
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_car_test');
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

int _cat(String id) => carCategories.indexWhere((c) => c.id == id);

void main() {
  test('every slot, colour and text of the kit is on a page', () {
    final src = File('lib/src/cars/car_tabs.dart').readAsStringSync();
    // (By name in the source, or among the rows the pages show.)
    final ctx = CarCtx(
      CarController(
        armourSets
            .firstWhere((v) => v.id == 'shieldWall')
            .applyTo(CarKit.presets.first)
            .withPart(armourColourSlot, 'dyed')
            .withPart(RamArmour.slot, RamArmour.values.last.name)
            .withPart(BumperArmour.slot, BumperArmour.values.last.name)
            .withPart(RoofWeapon.slot, RoofWeapon.values.last.name)
            .withPart(WeaponFinish.slot, WeaponFinish.painted.name),
      ),
      FacetLook.values.first,
      CarThumbs(CarFactory(), enabled: false),
    );
    final shown = {
      for (final c in carCategories)
        for (final p in c.pages)
          for (final r in p.rows(ctx)) r.id.split(':').last,
    };
    bool on(String id) => src.contains("'$id'") || shown.contains(id);
    for (final s in CarKit.slots) {
      expect(on(s.id), isTrue, reason: 'slot ${s.id}');
    }
    for (final c in CarKit.channels) {
      expect(on(c.id), isTrue, reason: 'colour ${c.id}');
    }
    expect(src.contains('CarTexts.plate'), isTrue);
    expect(src.contains('CarTexts.number'), isTrue);
    expect(src.contains('CarTexts.banner'), isTrue);
    // (Every area of the kit is shuffled by some category.)
    final areas = {for (final c in carCategories) ...c.areas};
    for (final a in CarKit.areas) {
      expect(areas, contains(a.id), reason: 'area ${a.id}');
    }
  });

  test('undo, redo, drags as one step, refuses what cannot be built', () {
    final c = CarController();
    final start = c.design;
    for (var i = 0; i < 5; i++) {
      c.set(
        c.design.copyWith(
          colors: {...c.design.colors, 'paint': 0xFF000100 + i},
        ),
        group: 'colour paint',
      );
    }
    c.undo();
    expect(sameCar(c.design, start), isTrue);
    c.redo();
    expect(c.design.colors['paint'], 0xFF000104);
    // (A harness without the racing buckets is repaired away.)
    expect(c.set(c.design.withPart('harness', 'fourPoint')), isTrue);
    expect(CarKit.validate(c.design), isEmpty);
    for (var i = 0; i < 20; i++) {
      c.randomise(i.isEven ? null : const ['paint', 'livery']);
      expect(CarKit.validate(c.design), isEmpty);
    }
    expect(c.canUndo, isTrue);
  });

  test('blocked options say why', () {
    final d = CarKit.start.withPart('seats', 'buckets');
    final harness = CarKit.slot('harness')!;
    final why = carOptionProblem(d, harness, harness.option('fourPoint')!);
    expect(why, isNotNull);
    expect(why, isNotEmpty);
    // (With the racing buckets it goes.)
    final racing = CarKit.repair(d.withPart('seats', 'racing'));
    expect(
      carOptionProblem(racing, harness, harness.option('fourPoint')!),
      isNull,
    );
    // (A wheel that does not fit the arches, on a slammed car.)
    final slammed = CarKit.repair(CarKit.start.withPart('ride', 'slammed'));
    final blocked = [
      for (final s in CarKit.wheelSlots)
        for (final o in s.options)
          if (carOptionProblem(slammed, s, o) case final why?) '${s.id}: $why',
    ];
    expect(blocked, isNotEmpty, reason: 'some wheels do not fit');
  });

  test('the views open what each page shows', () {
    final m = buildCarModel(CarKit.start);
    expect(carShotOf('engine@bay'), 'engine');
    expect(carOpenFor('engine@bay', m), {m.bayAccess: 1});
    expect(carOpenFor('cabin@doors', m).keys, containsAll(['door.right']));
    expect(carOpenFor('full', m), isEmpty);
    // (The lights on: pop-up lids up over their lamps.)
    expect(carOpenFor('front@lit', m)[lampLidsId], 1);
    expect(carLitFor('front@lit'), isTrue);
    expect(carLitFor('front@lit'), isTrue);
    for (final c in carCategories) {
      for (final p in c.pages) {
        expect(
          m.shots.containsKey(carShotOf(p.view)),
          isTrue,
          reason: '${c.label} › ${p.label}: ${p.view}',
        );
      }
    }
    final engine = carCategories[_cat('engine')].pages.first;
    expect(engine.view, 'engine@bay');
    final interior = carCategories[_cat('interior')].pages.first;
    expect(interior.view, 'cabin@doors');
  });

  test('a saved car reads back', () {
    final d = CarKit.presets[0];
    expect(isCarBytes(carBytes(d)), isTrue);
    expect(sameCar(carFromBytes(carBytes(d)), d), isTrue);
    expect(isCarBytes([1, 2, 3]), isFalse);
  });

  testWidgets('the Start menu opens the Car Creator; every page shows', (
    tester,
  ) async {
    final home = await _pump(tester, subject: SubjectKind.character);
    home.setSubject(SubjectKind.cars);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CarHome), findsOneWidget);
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    expect(car.category.id, 'body');
    for (final (ci, c) in carCategories.indexed) {
      for (var pi = 0; pi < c.pages.length; pi++) {
        car.goCategory(ci, pageIndex: pi);
        await tester.pump(const Duration(milliseconds: 30));
        expect(car.panelNav.rows(), isNotEmpty, reason: c.pages[pi].label);
        expect(car.cam.shot, carShotOf(c.pages[pi].view));
        expect(tester.takeException(), isNull);
      }
    }
    home.setSubject(SubjectKind.character);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CarHome), findsNothing);
    home.setSubject(SubjectKind.cars);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CarHome), findsOneWidget);
    expect(car.mounted, isFalse);
  });

  testWidgets('the pad changes parts; X randomises this category only', (
    tester,
  ) async {
    await _pump(tester, cat: _cat('front'));
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.setInputMode(InputMode.pad);
    final was = CarKit.slot('bumperF')!.valueIn(car.ctl.design);
    // (The first row is the front bumper.)
    final rows = car.panelNav.rows();
    expect(rowKey(rows[car.panelNav.cursorIn(rows)]), 'part:bumperF');
    car.handlePad(PadButton.right);
    await tester.pump(const Duration(milliseconds: 50));
    expect(CarKit.slot('bumperF')!.valueIn(car.ctl.design), isNot(was));
    final body = car.ctl.design.body;
    final paint = car.ctl.design.colors['paint'];
    for (var i = 0; i < 5; i++) {
      car.handlePad(PadButton.west);
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(car.ctl.design.body, body);
    expect(car.ctl.design.colors['paint'], paint);
    car.ctl.undo();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the night preview switches on the Lights page', (tester) async {
    await _pump(tester, cat: _cat('lights'));
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.setInputMode(InputMode.pad);
    final rows = car.panelNav.rows();
    expect(rowKey(rows.first), 'night');
    expect(car.s.night, isFalse);
    (rows.first as SwitchRow).step(1);
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.night, isTrue);
    // (It stays on over the other pages until it is switched off.)
    car.goCategory(_cat('engine'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.night, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Damage page sets each part, or the whole car', (
    tester,
  ) async {
    await _pump(tester, cat: _cat('damage'));
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.setInputMode(InputMode.pad);
    final rows = car.panelNav.rows();
    expect(rowKey(rows.first), 'damage:all');
    // (Every panel part of the body has its row, the glass and lamps
    // theirs on the next page.)
    final keys = rows.map(rowKey).toList();
    for (final p in damagePartsOf(car.ctl.design.body)) {
      if (p.kind == DamageKind.glass ||
          p.kind == DamageKind.headlight ||
          p.kind == DamageKind.taillight) {
        continue;
      }
      expect(keys, contains('damage:${p.id}'));
    }
    final bonnet =
        rows.firstWhere((r) => rowKey(r) == 'damage:bonnet') as ChoiceRow;
    bonnet.choices.last.pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(damageOf(car.ctl.design, 'bonnet'), DamageStage.wrecked);
    expect(damageOf(car.ctl.design, 'boot'), DamageStage.good);
    final all = car.panelNav.rows().first as ChoiceRow;
    all.choices[2].pick();
    await tester.pump(const Duration(milliseconds: 50));
    for (final p in damagePartsOf(car.ctl.design.body)) {
      expect(damageOf(car.ctl.design, p.id), DamageStage.damaged);
    }
    // X shuffles the damage alone.
    final body = car.ctl.design.body;
    final paint = car.ctl.design.colors['paint'];
    final seen = <Map<String, String>>{};
    for (var i = 0; i < 5; i++) {
      car.handlePad(PadButton.west);
      await tester.pump(const Duration(milliseconds: 30));
      seen.add(car.ctl.design.damage);
    }
    expect(seen.length, greaterThan(1));
    expect(car.ctl.design.body, body);
    expect(car.ctl.design.colors['paint'], paint);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Tyres page pops each wheel, or every wheel', (tester) async {
    final damage = carCategories[_cat('damage')];
    final page = damage.pages.indexWhere((p) => p.label == 'Tyres');
    expect(page, isNonNegative);
    await _pump(tester, cat: _cat('damage'), page: page);
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.setInputMode(InputMode.pad);
    final rows = car.panelNav.rows();
    expect(rows.map(rowKey), [
      'tyres:all',
      for (final w in tyreWheels) 'tyres:$w',
    ]);
    (rows[1] as ChoiceRow).choices[1].pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tyreOf(car.ctl.design, 'front.right'), TyreState.flat);
    expect(tyreOf(car.ctl.design, 'rear.left'), TyreState.good);
    (car.panelNav.rows()[4] as ChoiceRow).choices[2].pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tyreOf(car.ctl.design, 'rear.left'), TyreState.rim);
    // (It reaches the export: the car's game data names each state.)
    final m = buildCarModel(car.ctl.design);
    final states = (m.gameData['tyres'] as Map)['states'] as Map;
    expect(states['front.right'], 'flat');
    expect(states['rear.left'], 'rim');
    (car.panelNav.rows().first as ChoiceRow).choices[0].pick();
    await tester.pump(const Duration(milliseconds: 50));
    for (final w in tyreWheels) {
      expect(tyreOf(car.ctl.design, w), TyreState.good);
    }
    expect(car.ctl.design.tyres, isEmpty);
    expect(tester.takeException(), isNull);
  });

  test('a car exports with every damage stage, or without', () {
    expect(carDamageSetting.defaultValue, isTrue);
    final d = damagePart(CarKit.start, 'bonnet', DamageStage.wrecked).toJson();
    final full = carGlbJob((d, 0));
    final bare = carGlbDamageJob((d, 0, false));
    expect((glbJson(full)!['extras'] as Map).containsKey('damage'), isTrue);
    expect((glbJson(bare)!['extras'] as Map).containsKey('damage'), isFalse);
    expect(bare.length, lessThan(full.length));
    expect(carGlbDamageJob((d, 0, true)), full);
  });

  test('a car exports with its feelings as clips, or without', () {
    expect(carActsSetting.defaultValue, isTrue);
    final d = CarKit.start.toJson();
    expect(carGlbActsJob((d, 0, true, false)), carGlbJob((d, 0)));
    final json = glbJson(carGlbActsJob((d, 0, false, true)))!;
    final clips = [for (final a in json['animations'] as List) a['name']];
    expect(clips, containsAll(['happy', 'status_healing', 'knocked_out']));
    final acts = (json['extras'] as Map)['acts'] as Map;
    expect([for (final a in acts['list'] as List) a['clip']], clips);
  });

  testWidgets('a blocked option is greyed with its reason in the grid', (
    tester,
  ) async {
    await _pump(tester, cat: _cat('interior'));
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.ctl.load(CarKit.start.withPart('seats', 'buckets'));
    await tester.pump();
    final rows = car.panelNav.rows();
    final harness =
        rows.firstWhere((r) => rowKey(r) == 'part:harness') as ChoiceRow;
    final four = harness.choices.firstWhere((c) => c.label != 'None');
    expect(four.note, isNotNull);
    // (Left and right step over it: nothing else to choose.)
    expect(harness.step(1), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved car is in the library and loads back', (tester) async {
    await _pump(tester);
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    final lib = car.s.library!;
    await tester.runAsync(() async {
      await lib.load();
      await lib.save(CarKit.presets[1], id: 'abc');
    });
    expect(lib.items.single.name, CarKit.presets[1].name);
    car.ctl.load(lib.items.single);
    expect(car.ctl.design.body, CarKit.presets[1].body);
  });

  test('the preview lights the taxi and patrol lamps as a game would', () {
    final d = CarKit.repair(patrolLooks.first.applyTo(CarKit.start));
    expect(RoofSign.of(d).isBar, isTrue);
    const off = CarServiceShow();
    expect(off.apply(CarLights.off, d, 0), CarLights.off);
    final steady = off
        .copyWith(beacons: BeaconShow.steady)
        .apply(CarLights.off, d, 0);
    expect(steady.beacon && steady.beaconLeft && steady.beaconRight, isTrue);
    // (Flashing: each step as the pattern says, the pattern the car's
    // file names.)
    final flash = off.copyWith(beacons: BeaconShow.flash);
    final p = flash.patternFor(d);
    final m = buildCarModel(d);
    final beacon = (m.gameData['service']! as Map)['beacon']! as Map;
    expect(beacon['pattern'], p.id);
    expect((beacon['modes']! as List), [
      for (final b in BeaconShow.values) b.name,
    ]);
    for (var ms = 0; ms < p.roundMs; ms += p.stepMs) {
      expect(flash.apply(CarLights.off, d, ms), p.lights(CarLights.off, ms));
    }
    for (final q in BeaconPattern.all) {
      expect(flash.copyWith(pattern: q.id).patternFor(d), q);
      expect((beacon['patterns']! as Map).containsKey(q.id), isTrue);
    }
    final lit = off
        .copyWith(sign: true, meter: true)
        .apply(carShowLights, d, 0);
    expect(lit.sign && lit.meter && !lit.beacon, isTrue);
    expect(lit.copyWith(sign: false, meter: false), carShowLights);
  });

  testWidgets('the Windows page winds each side window down', (tester) async {
    final body = carCategories[_cat('body')];
    expect(body.pages.map((p) => p.label), ['Body', 'Windows', 'Top & back']);
    TextureCache.instance.enabled = false;
    addTearDown(() => TextureCache.instance.enabled = true);
    await _pump(tester, cat: _cat('body'), page: 1);
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.setInputMode(InputMode.pad);
    List<PageRow> rows() => car.panelNav.rows();
    PageRow row(String key) => rows().firstWhere((r) => rowKey(r) == key);
    final ids = windowIdsFor(CarKit.bodyOf(car.ctl.design));
    expect(ids, isNotEmpty);
    expect(
      rows().map(rowKey),
      containsAll(['window:all', for (final id in ids) id]),
    );
    // One window half down, then all of them down.
    (row(ids.first) as ChoiceRow).choices[1].pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.windows, {ids.first: 0.5});
    expect((row(ids.first) as ChoiceRow).at, 1);
    (row('window:all') as ChoiceRow).choices[2].pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.windows, {for (final id in ids) id: 1.0});
    expect((row('window:all') as ChoiceRow).at, 2);
    // (The car on the stage winds them down: built for real, so this
    // waits for it, a minute at most.)
    final stage = tester.state<CarStageState>(find.byType(CarStage));
    final waited = Stopwatch()..start();
    var down = false;
    while (waited.elapsed < const Duration(minutes: 1) && !down) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 35));
      final c = stage.car;
      if (c != null && stage.built == car.ctl.design) {
        down = ids.every((id) => c.pose.of(id) == 1);
      }
    }
    expect(down, isTrue);
    // Shut again.
    (row('window:all') as ChoiceRow).choices.first.pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.windows, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Livery page puts a paint job on ready dressed', (
    tester,
  ) async {
    TextureCache.instance.enabled = false;
    addTearDown(() => TextureCache.instance.enabled = true);
    await _pump(tester, cat: _cat('livery'));
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.setInputMode(InputMode.pad);
    ChoiceRow row() =>
        car.panelNav.rows().firstWhere((r) => rowKey(r) == 'looks:paint')
            as ChoiceRow;
    expect(row().choices.length, paintJobLooks.length);
    row().choices.last.pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(Livery.of(car.ctl.design), Livery.galaxy);
    expect(
      car.ctl.design.colors['livery1'],
      paintJobLooks.last.colors['livery1'],
    );
    expect(row().at, paintJobLooks.length - 1);
  });

  testWidgets('the Taxi & patrol pages: looks, lamps, the flash preview', (
    tester,
  ) async {
    final service = carCategories[_cat('service')];
    expect(service.pages.map((p) => p.label), ['Parts', 'Looks', 'Lamps']);
    // (The car is built for real here: an upload an earlier test left
    // unfinished in the shared texture cache would hold it up.)
    TextureCache.instance.enabled = false;
    addTearDown(() => TextureCache.instance.enabled = true);
    await _pump(tester, cat: _cat('service'), page: 1);
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    car.setInputMode(InputMode.pad);
    List<PageRow> rows() => car.panelNav.rows();
    PageRow row(String key) => rows().firstWhere((r) => rowKey(r) == key);
    // A taxi look: its sign, meter, livery and crest.
    final taxi = row('looks:taxi') as ChoiceRow;
    expect(taxi.choices.length, taxiLooks.length);
    taxi.choices.first.pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(RoofSign.of(car.ctl.design), RoofSign.taxiLantern);
    expect(FareMeter.of(car.ctl.design), FareMeter.dash);
    expect((row('looks:taxi') as ChoiceRow).at, 0);
    car.goPage(2);
    await tester.pump(const Duration(milliseconds: 50));
    var keys = rows().map(rowKey).toList();
    expect(keys, containsAll(['night', 'lamp:sign', 'lamp:meter']));
    expect(keys, isNot(contains('lamp:beacons')));
    (row('lamp:sign') as SwitchRow).step(1);
    (row('lamp:meter') as SwitchRow).step(1);
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.service.sign && car.s.service.meter, isTrue);
    // A patrol look: its beacons, and a pattern picked flashes them.
    car.goPage(1);
    await tester.pump(const Duration(milliseconds: 50));
    (row('looks:patrol') as ChoiceRow).choices.first.pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(RoofSign.of(car.ctl.design), RoofSign.patrolBar);
    expect(FareMeter.of(car.ctl.design), FareMeter.none);
    car.goPage(2);
    await tester.pump(const Duration(milliseconds: 50));
    keys = rows().map(rowKey).toList();
    expect(keys, containsAll(['lamp:beacons', 'lamp:pattern']));
    expect(keys, isNot(contains('lamp:sign')));
    final pattern = row('lamp:pattern') as ChoiceRow;
    expect(pattern.choices[pattern.at].label, BeaconPattern.alternate.label);
    pattern.choices[1].pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.service.flashing, isTrue);
    expect(car.s.service.pattern, BeaconPattern.all[1].id);
    // (The car on the stage flashes: its beacons' halves change. The car
    // is built for real, so this waits for it, a minute at most.)
    final stage = tester.state<CarStageState>(find.byType(CarStage));
    final seen = <(bool, bool)>{};
    final waited = Stopwatch()..start();
    while (waited.elapsed < const Duration(minutes: 1) && seen.length < 2) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 35));
      final l = stage.car?.lights;
      if (l != null && stage.built == car.ctl.design) {
        expect(l.beacon, isTrue);
        seen.add((l.beaconLeft, l.beaconRight));
      }
    }
    expect(seen.length, greaterThan(1));
    // Off again.
    (row('lamp:beacons') as ChoiceRow).choices.first.pick();
    await tester.pump(const Duration(milliseconds: 50));
    expect(car.s.service.beacons, BeaconShow.off);
    expect(stage.car?.lights.beacon, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every car page fits the Retroid and a phone', (tester) async {
    for (final size in const [Size(451, 393), Size(390, 844)]) {
      await _pump(tester, size: size);
      final car = tester.state<CarHomeState>(find.byType(CarHome));
      for (final (ci, c) in carCategories.indexed) {
        for (var pi = 0; pi < c.pages.length; pi++) {
          car.goCategory(ci, pageIndex: pi);
          await tester.pump(const Duration(milliseconds: 30));
          expect(find.byType(RowPanel), findsOneWidget);
          expect(tester.takeException(), isNull, reason: '$size ${c.label}');
        }
      }
    }
  });
}
