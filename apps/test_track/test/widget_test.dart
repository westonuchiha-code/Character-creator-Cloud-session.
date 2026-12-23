import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test_track/main.dart';
import 'package:test_track/src/game/drive_page.dart';
import 'package:test_track/src/game/game_assets.dart';
import 'package:test_track/src/game/input.dart';
import 'package:test_track/src/game/pick_page.dart';
import 'package:test_track/src/game/touch_controls.dart';

import 'support/exports.dart';

/// The app's assets, read from the folder they are bundled from.
class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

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
    final assets = GameAssets(bundle: DiskBundle());
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PickPage(assets: assets),
      ),
    );
    await waitFor(tester, () => find.text('Where').evaluate().isNotEmpty);
    for (final e in exports().entries) {
      expect(find.text(e.name), findsOneWidget);
    }
    expect(find.text('A car from the Asset Locker'), findsOneWidget);
    await tester.tap(find.text('Track kit circuit'));
    await tester.tap(find.text('Micro Van'));
    await tester.pump();
    await tester.tap(find.text('Drive the Micro Van'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // While it loads in the background it says so.
    expect(find.textContaining('Loading Micro Van'), findsOneWidget);
    DrivePageState page() => tester.state(find.byType(DrivePage));
    await waitFor(tester, () => page().session != null);
    final s = page().session!;
    expect(s.view.spec.body, 'microVan');
    expect(s.track, isNotNull);
    expect(find.textContaining('Lap 1'), findsOneWidget);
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
    final assets = GameAssets(bundle: DiskBundle());
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => PickPage(assets: assets),
      ),
    );
    await waitFor(tester, () => find.text('Where').evaluate().isNotEmpty);
    const library = 'Pick from Asset Locker';
    Future<void> pick(String name) async {
      await tester.tap(find.text('A car from the Asset Locker'));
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

  testWidgets('every screen fits a handheld, a phone upright and a window', (
    tester,
  ) async {
    phone(tester);
    final dir = Directory.systemTemp.createTempSync('test_track_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final assets = GameAssets(bundle: DiskBundle());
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
      await waitFor(tester, () => find.text('Where').evaluate().isNotEmpty);
      final input = TouchInput();
      await tester.pumpWidget(MaterialApp(home: TouchControls(input: input)));
      final pad = tester.getRect(find.byKey(const Key('steer')));
      for (final k in ['gas', 'brake', 'handbrake']) {
        final b = tester.getRect(find.byKey(Key(k)));
        expect(b.overlaps(pad.deflate(20)), isFalse, reason: '$size $k');
        expect(b.right, lessThanOrEqualTo(size.width));
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('touch: a thumb slides on the steering pad and from pedal to '
      'pedal', (tester) async {
    phone(tester);
    final input = TouchInput();
    await tester.pumpWidget(MaterialApp(home: TouchControls(input: input)));
    final pad = tester.getRect(find.byKey(const Key('steer')));
    final middle = Offset(pad.left + 20 + 118, pad.bottom - 70);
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
    final third = await tester.startGesture(at('gas'), pointer: 81);
    expect(input.gas && input.handbrake, isTrue);
    await third.up();
    await right.up();
    expect(input.gas || input.brake || input.handbrake, isFalse);
    expect(input.steer, isNot(0));
    await left.up();
    expect(input.steer, 0);
    for (final k in ['gas', 'brake', 'handbrake']) {
      expect(tester.getSize(find.byKey(Key(k))).width, greaterThan(60));
    }
  });
}
