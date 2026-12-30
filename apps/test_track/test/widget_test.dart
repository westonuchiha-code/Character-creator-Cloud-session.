import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:test_track/main.dart';
import 'package:test_track/src/game/android_pad.dart';
import 'package:test_track/src/game/drive_page.dart';
import 'package:test_track/src/game/game_assets.dart';
import 'package:test_track/src/game/input.dart';
import 'package:test_track/src/game/pick_page.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/touch_controls.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/sim/vec.dart' show wrapAngle;
import 'package:test_track/src/ui/hud_layout.dart';
import 'package:test_track/src/ui/hud_view.dart';
import 'package:test_track/src/ui/kit_widgets.dart';

import 'support/exports.dart';
import 'support/standin.dart';

/// The app's assets, read from the folder they are bundled from.
class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

/// The demo as it ships, every track's files there.
class _Demo extends GameAssets {
  _Demo() : super(bundle: DiskBundle());
  @override
  Future<WorldSource?> worldSource(TiledWorldEntry w) async => standinSource;
}

/// Words written in the kit's own fonts.
Finder kitText(String text) =>
    find.byWidgetPredicate((w) => w is KitText && w.text == text);

/// Lets real work (isolates, pictures) go on until [done].
Future<void> waitFor(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 400 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(done(), isTrue);
}

void phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(844, 390)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() async {
    exports();
    // (Its answer is kept for good: asked here first, not inside one
    // test's own clock, where the next test would wait on it for ever.)
    await GpuRenderer.prepare();
  });

  testWidgets('the picker shows the nine cars and the four areas, and '
      'drives the ones picked', (tester) async {
    phone(tester);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final assets = GameAssets(bundle: DiskBundle(), testAreas: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PickPage(assets: assets),
      ),
    );
    await waitFor(tester, () => kitText('Where').evaluate().isNotEmpty);
    for (final e in exports().entries) {
      expect(kitText(e.name), findsOneWidget);
    }
    expect(kitText('A car from the Asset Locker'), findsOneWidget);
    await tester.tap(kitText('Track kit circuit'));
    await tester.tap(kitText('Micro Van'));
    await tester.pump();
    await tester.tap(kitText('Drive the Micro Van'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // While it loads in the background it says so.
    expect(
      find.byWidgetPredicate(
        (w) => w is KitText && w.text.contains('Loading Micro Van'),
      ),
      findsOneWidget,
    );
    DrivePageState page() => tester.state(find.byType(DrivePage));
    await waitFor(tester, () => page().session != null);
    final s = page().session!;
    expect(s.view.spec.body, 'microVan');
    expect(s.track, isNotNull);
    expect(page().hudValues.lap, 1);
    expect({
      for (final p in tester.state<HudViewState>(find.byType(HudView)).placed)
        p.item.shows,
    }, HudShows.values.toSet());
    // The keyboard drives it.
    final from = s.car.origin;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    expect(s.car.origin.distanceTo(from), greaterThan(1.5));
    // R puts it back on the track, standing.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
    expect(s.car.velocity.length, lessThan(0.5));
    // Back to the picker; the same area is there at once next time.
    await tester.tap(find.byTooltip('Pick another car or area'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DrivePage), findsNothing);
    final again = await tester.runAsync(
      () => assets.area(exports().byId('track_circuit')),
    );
    expect(identical(again, s.area), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the demo offers its five mountain tracks and nothing else', (
    tester,
  ) async {
    phone(tester);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PickPage(assets: _Demo()),
      ),
    );
    await waitFor(
      tester,
      () => kitText('Mountain track').evaluate().isNotEmpty,
    );
    for (final name in const [
      'Switchback',
      'Ridge run',
      'West pass',
      'East pass',
      'Dust rally',
    ]) {
      expect(kitText(name), findsOneWidget);
    }
    expect(kitText(tiledWorlds.first.name), findsNothing);
    for (final e in exports().areas) {
      expect(kitText(e.name), findsNothing);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a tiled world is one more place to pick, and drives', (
    tester,
  ) async {
    phone(tester);
    await tester.runAsync(standinMap);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final assets = GameAssets(
      bundle: DiskBundle(),
      worldSource: standinSource,
      testAreas: true,
    );
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PickPage(assets: assets),
      ),
    );
    final name = tiledWorlds.first.name;
    await waitFor(tester, () => kitText(name).evaluate().isNotEmpty);
    // The four areas are still there beside it.
    for (final e in exports().areas) {
      expect(kitText(e.name), findsOneWidget);
    }
    await tester.ensureVisible(kitText(name));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(kitText(name));
    await tester.pump();
    await tester.tap(kitText('Micro Van'));
    await tester.pump();
    await tester.tap(kitText('Drive the Micro Van'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    DrivePageState page() => tester.state(find.byType(DrivePage));
    await waitFor(tester, () => page().session != null);
    final s = page().session!;
    expect(s.place, isA<WorldPlace>());
    expect(s.track, isNull);
    final from = s.car.origin;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    expect(s.car.wheelsOnGround, greaterThan(0));
    expect(s.car.origin.distanceTo(from), greaterThan(1.5));
    expect(s.place.problem, isNull);
    await tester.tap(find.byTooltip('Pick another car or area'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DrivePage), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a car saved in the Asset Locker drives; another model is '
      'turned down', (tester) async {
    phone(tester);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(() async {
      final s = await ShellServices.create(appConfig, root: dir);
      if (!s.locker.ready) await s.locker.connect();
      for (final (name, id) in [
        ('My van', 'car_keiVan'),
        ('A race track', 'track_circuit'),
      ]) {
        await s.locker.save(
          type: AssetType.model,
          name: name,
          bytes: exportBytes(id),
          extension: 'glb',
        );
      }
      return s;
    }))!;
    final assets = GameAssets(bundle: DiskBundle(), testAreas: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PickPage(assets: assets),
      ),
    );
    await waitFor(tester, () => kitText('Where').evaluate().isNotEmpty);
    const library = 'Pick from Asset Locker';
    Future<void> pick(String name) async {
      await tester.tap(kitText('A car from the Asset Locker'));
      await waitFor(tester, () => find.text(name).evaluate().isNotEmpty);
      // (The library reads its folder again as it opens: a tap while its
      // list is made anew can miss.)
      while (find.text(library).evaluate().isNotEmpty) {
        await waitFor(tester, () => find.text(name).evaluate().isNotEmpty);
        await tester.tap(find.text(name), warnIfMissed: false);
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }
    }

    await pick('A race track');
    await waitFor(
      tester,
      () => find.text('"A race track" is not a car').evaluate().isNotEmpty,
    );
    // (The message goes away; it lies over the button.)
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await pick('My van');
    await waitFor(tester, () => find.byType(DrivePage).evaluate().isNotEmpty);
    DrivePageState page() => tester.state(find.byType(DrivePage));
    await waitFor(tester, () => page().session != null);
    expect(page().session!.view.spec.body, 'keiVan');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a controller alone: picks a car, drives, pauses, goes back on '
      'the road and changes car', (tester) async {
    phone(tester);
    final pad = PadInput(sources: const []);
    PadInput.instance = pad;
    addTearDown(() => PadInput.instance = null);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final assets = GameAssets(bundle: DiskBundle(), testAreas: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PickPage(assets: assets),
      ),
    );
    await waitFor(tester, () => kitText('Where').evaluate().isNotEmpty);
    Future<void> settle() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 230)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
    }

    Future<void> press(PadButton b) async {
      pad.tap(b);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 250));
    }

    String focused() {
      final at = FocusManager.instance.primaryFocus!.context!;
      return find
          .descendant(
            of: find.byElementPredicate((e) => e == at),
            matching: find.byType(KitText),
          )
          .evaluate()
          // (Not the button prompt after it.)
          .take(1)
          .map((e) => (e.widget as KitText).text)
          .join();
    }

    await settle();
    final cars = exports().cars;
    expect(focused(), cars.first.name);
    await press(PadButton.right);
    expect(focused(), cars[1].name);
    await press(PadButton.south);
    expect(kitText('Drive the ${cars[1].name}'), findsOneWidget);
    // Down through the cars to the places, one of them picked, then on to
    // the button that drives.
    final reached = <String>{};
    for (var i = 0; i < 12; i++) {
      await press(PadButton.down);
      reached.add(focused());
      if (focused() == 'Track kit circuit') await press(PadButton.south);
      if (exports().areas.any((a) => a.name == focused())) {
        for (var k = 0; k < 4 && focused() != 'Track kit circuit'; k++) {
          await press(k < 2 ? PadButton.left : PadButton.right);
        }
        if (focused() == 'Track kit circuit') await press(PadButton.south);
      }
      if (focused().startsWith('Drive the')) break;
      if (focused() == 'A car from the Asset Locker') {
        await press(PadButton.right);
        break;
      }
    }
    expect(focused(), 'Drive the ${cars[1].name}', reason: '$reached');
    await press(PadButton.south);
    DrivePageState page() => tester.state(find.byType(DrivePage));
    await waitFor(tester, () => page().session != null);
    final s = page().session!;
    expect(s.view.spec.id, cars[1].id);
    // Paused, it stands still; resumed, it goes on.
    s.car.velocity = s.car.forward * 10;
    page().pause();
    await tester.pump();
    await settle();
    final at = s.car.origin;
    await tester.pump(const Duration(milliseconds: 100));
    expect(s.car.origin, at);
    expect(focused(), 'Resume');
    await press(PadButton.south);
    expect(page().paused, isFalse);
    expect(kitText('Resume'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(s.car.origin.distanceTo(at), greaterThan(0.2));
    // Start closes it too, and B.
    for (final b in [PadButton.start, PadButton.east]) {
      page().pause();
      await tester.pump();
      await settle();
      await press(b);
      expect(page().paused, isFalse);
    }
    // Back on the road.
    page().pause();
    await tester.pump();
    await settle();
    await press(PadButton.down);
    expect(focused(), 'Back on the road');
    await press(PadButton.south);
    expect(page().paused, isFalse);
    expect(s.car.velocity.length, lessThan(1));
    // Change car: the picker again, with the controller.
    page().pause();
    await tester.pump();
    await settle();
    await press(PadButton.down);
    await press(PadButton.down);
    expect(focused(), 'Change car');
    await press(PadButton.south);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DrivePage), findsNothing);
    await settle();
    await press(PadButton.right);
    expect(focused(), isNotEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Esc pauses and goes on; touch buttons make room for a '
      'controller and come back on a touch', (tester) async {
    phone(tester);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MockStreamHandlerEventSink? to;
    messenger.setMockStreamHandler(
      AndroidPad.channel,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          to = sink;
        },
      ),
    );
    addTearDown(() => messenger.setMockStreamHandler(AndroidPad.channel, null));
    final assets = GameAssets(bundle: DiskBundle(), testAreas: true);
    final car = exports().byId('car_roadster');
    final area = exports().byId('track_circuit');
    final kit = (await tester.runAsync(uiKit))!;
    await tester.pumpWidget(
      MaterialApp(
        home: DrivePage(
          kit: kit,
          carName: car.name,
          areaName: area.name,
          touch: true,
          android: true,
          loadArea: () => assets.area(area),
          loadCar: () => assets.car(car),
        ),
      ),
    );
    DrivePageState page() => tester.state(find.byType(DrivePage));
    await waitFor(tester, () => page().session != null);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('gas')), findsOneWidget);
    // The stick half over and the trigger half down.
    to!.success([0.545, 0.0, 0.0, 0.0, 0.0, 0.525, 0.0, 0.0]);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final s = page().session!;
    expect(s.car.controls.throttle, closeTo(0.5, 0.02));
    expect(s.car.controls.steer, closeTo(0.5, 0.02));
    expect(find.byKey(const Key('gas')), findsNothing);
    expect(find.byTooltip('Back on the road'), findsNothing);
    // The right stick looks round; the car is still in the picture.
    final looked = s.camera.camera.yaw;
    to!.success([0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0]);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(wrapAngle(s.camera.camera.yaw - looked).abs(), greaterThan(1.2));
    to!.success([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]);
    await tester.pump(const Duration(milliseconds: 16));
    // A touch, and they are back.
    await tester.tapAt(const Offset(400, 100));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('gas')), findsOneWidget);
    // Esc, and Esc again.
    for (final on in [true, false]) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      expect(page().paused, on);
      expect(find.byKey(const Key('gas')), on ? findsNothing : findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('every screen fits a handheld, a phone upright and a window', (
    tester,
  ) async {
    phone(tester);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final assets = GameAssets(bundle: DiskBundle(), testAreas: true);
    await tester.runAsync(assets.catalog);
    for (final size in const [
      Size(450, 390),
      Size(390, 844),
      Size(740, 340),
      Size(1280, 720),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        ShellApp(
          services: services,
          home: (_) => PickPage(assets: assets),
        ),
      );
      await waitFor(tester, () => kitText('Where').evaluate().isNotEmpty);
      final input = TouchInput();
      final kit = (await tester.runAsync(uiKit))!;
      await tester.pumpWidget(
        MaterialApp(
          home: TouchControls(kit: kit, input: input),
        ),
      );
      final pad = tester.getRect(find.byKey(const Key('steer pad')));
      for (final k in ['gas', 'brake', 'handbrake']) {
        final b = tester.getRect(find.byKey(Key(k)));
        expect(b.overlaps(pad), isFalse, reason: '$size $k');
        expect(b.right, lessThanOrEqualTo(size.width));
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('touch: a thumb slides on the steering pad and from pedal to '
      'pedal', (tester) async {
    phone(tester);
    final input = TouchInput();
    var resets = 0, pauses = 0;
    final kit = (await tester.runAsync(uiKit))!;
    await tester.pumpWidget(
      MaterialApp(
        home: TouchControls(
          kit: kit,
          input: input,
          onReset: () => resets++,
          onPause: () => pauses++,
        ),
      ),
    );
    final pad = tester.getRect(find.byKey(const Key('steer pad')));
    final middle = pad.center;
    final left = await tester.startGesture(middle);
    expect(input.steer, 0);
    await left.moveBy(const Offset(40, 0));
    expect(input.steer, inExclusiveRange(0.2, 0.8));
    await left.moveBy(const Offset(60, 0));
    expect(input.steer, 1);
    await left.moveBy(const Offset(-190, 0));
    expect(input.steer, lessThan(-0.7));
    // The other thumb at the same time.
    Offset at(String k) => tester.getCenter(find.byKey(Key(k)));
    final right = await tester.startGesture(at('gas'), pointer: 71);
    expect(input.gas, isTrue);
    await right.moveTo(at('brake'));
    expect(input.gas, isFalse);
    expect(input.brake, isTrue);
    await right.moveTo(at('handbrake'));
    expect(input.brake, isFalse);
    expect(input.handbrake, isTrue);
    // From the gas straight onto the drift button: the gas stays down.
    final slid = await tester.startGesture(at('gas'), pointer: 91);
    await slid.moveTo(at('handbrake'));
    expect(input.gas && input.handbrake, isTrue);
    await slid.up();
    expect(input.gas, isFalse);
    final third = await tester.startGesture(at('gas'), pointer: 81);
    expect(input.gas && input.handbrake, isTrue);
    await third.up();
    await right.up();
    expect(input.gas || input.brake || input.handbrake, isFalse);
    expect(input.steer, isNot(0));
    await left.up();
    expect(input.steer, 0);
    // A little beside a button still counts, for the pad too.
    final gas = tester.getRect(find.byKey(const Key('gas')));
    final near = await tester.startGesture(
      Offset(gas.right + 12, gas.center.dy),
      pointer: 101,
    );
    expect(input.gas, isTrue);
    await near.up();
    final over = await tester.startGesture(
      Offset(pad.right - 20, pad.top - 30),
      pointer: 111,
    );
    expect(input.steer, 1);
    await over.up();
    await tester.tap(find.byTooltip('Back on the road'));
    await tester.tap(find.byTooltip('Pause'));
    expect((resets, pauses), (1, 1));
    for (final k in ['gas', 'brake', 'handbrake']) {
      expect(tester.getSize(find.byKey(Key(k))).width, greaterThan(60));
    }
  });
}
