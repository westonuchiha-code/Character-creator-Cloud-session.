// Review pictures of the game: scripted drives with the game's own
// session, camera and renderer, as sheets.
//
//   flutter test tool/shot_test.dart --enable-impeller --enable-flutter-gpu \
//     --dart-define=OUT=<folder> [--dart-define=SHEETS=cars,drift]
//
// Sheets: cars, areas, drift, drift_cars, drift_compare, drift_lines, burnout, jump, roll,
// lamps, bridge, screen. Without the two
// flags they are drawn by the Classic renderer.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test_track/main.dart';
import 'package:test_track/src/game/android_pad.dart';
import 'package:test_track/src/game/drive_page.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/game_assets.dart';
import 'package:test_track/src/game/pick_page.dart';
import 'package:test_track/src/game/touch_controls.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';

import '../test/support/driver.dart';
import '../test/support/exports.dart';
import 'shots.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _only = String.fromEnvironment('SHEETS');

Future<void> _font(String family, String file) async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final f = File('$root/bin/cache/artifacts/material_fonts/$file');
  if (root == null || !f.existsSync()) return;
  await (FontLoader(
    family,
  )..addFont(f.readAsBytes().then(ByteData.sublistView))).load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Renderer r;
  setUpAll(() async {
    await _font('R', 'Roboto-Regular.ttf');
    await _font('Roboto', 'Roboto-Regular.ttf');
    await _font('MaterialIcons', 'MaterialIcons-Regular.otf');
    final gpu = await GpuRenderer.prepare();
    // ignore: avoid_print
    print(gpu ? 'GPU renderer' : 'Classic: ${GpuRenderer.unavailableReason}');
    r = GpuRenderer();
  });

  void make(String name, Future<void> Function() body) {
    final on = _only.isEmpty || _only.split(',').contains(name);
    if (!on) return;
    test(name, body, timeout: const Timeout(Duration(minutes: 10)));
  }

  String kmh(DriveSession s) => '${s.car.speedKmh.abs().round()} km/h';

  make('cars', () async {
    final shots = <(ui.Image, String)>[];
    const where = ['town_streets', 'interchange', 'road_network'];
    for (final (i, e) in exports().cars.indexed) {
      final s = await session(where[i % 3], e.id);
      final road = s.area.area.roads.firstWhere(
        (r) => r.id == ['ring', 'cross', 'main'][i % 3],
      );
      final line = road.lanes.first.points;
      startOn(s, line, line.length ~/ 4 + i, 9);
      final d = along(line, 10)..index = line.length ~/ 4 + i;
      run(s, 1.2, (_) => d.drive(s.car));
      final cam = beside(s, round: i.isEven ? 132 : -40, far: 5.4, up: 1.5);
      shots.add((
        await shoot(s, r, width: 640, height: 400, from: cam),
        '${e.name}, ${exports().byId(where[i % 3]).name}',
      ));
    }
    await sheet('$_out/cars.png', shots, across: 3);
  });

  make('areas', () async {
    final shots = <(ui.Image, String)>[];
    for (final (area, car, road, share) in [
      ('town_streets', 'car_hotHatch', 'east', 0.08),
      ('town_streets', 'car_keiTruck', 'ring', 0.55),
      ('interchange', 'car_keiVan', 'nb_off', 0.2),
      ('interchange', 'car_kei4x4', 'hw', 0.2),
      ('road_network', 'car_tallWagon', 'main', 0.2),
      ('road_network', 'car_retroCoupe', 'hw', 0.3),
      ('track_circuit', 'car_roadster', '', 0.25),
      ('track_circuit', 'car_gullwingCoupe', '', 0.75),
    ]) {
      final s = await session(area, car);
      final track = s.track;
      final line = track != null
          ? track.racingLine
          : s.area.area.road(road)!.lanes.last.points;
      final from = (line.length * share).round();
      final slow = road == 'ring';
      startOn(s, line, from, slow ? 7 : 12);
      final d = along(line, slow ? 9 : 17, loop: track != null)..index = from;
      run(s, 1.6, (_) => d.drive(s.car));
      shots.add((
        await shoot(s, r),
        '${exports().byId(area).name}: ${s.view.spec.name}, ${kmh(s)}',
      ));
    }
    await sheet('$_out/areas.png', shots);
  });

  /// [s] on its way round a bend, its driver drifting it as a player
  /// does, from point [from] of [line].
  DriftDriver drifter(
    DriveSession s,
    List<Vec3> line,
    int from,
    double kmh, {
    bool loop = false,
  }) {
    startOn(s, line, from, kmh / 3.6);
    return DriftDriver(line, loop: loop, speed: kmh / 3.6)..index = from;
  }

  make('drift', () async {
    final shots = <(ui.Image, String)>[];
    // Round the town's roundabout: from the tail going to the push.
    final s = await session('town_streets', 'car_roadster');
    final line = s.area.area.road('ring')!.lanes.first.points;
    final d = drifter(s, line, 2, 40, loop: true);
    CarControls go(double _) => d.drive(s.car, frame);
    Future<void> take(String what) async {
      final label =
          '$what: ${kmh(s)}, ${(s.car.slideAngle.abs() * 57.3).round()} deg, '
          'built ${(s.car.drift.built * 100).round()}%';
      shots
        ..add((await shoot(s, r), label))
        ..add((
          await shoot(s, r, from: beside(s, round: 62, far: 8, up: 2.2)),
          'from the side',
        ));
    }

    runUntil(s, () => s.car.drifting, go);
    run(s, 0.12, go);
    await take('The tail goes');
    run(s, 0.45, go);
    await take('A wisp');
    runUntil(s, () => s.car.drift.built > 0.4, go, most: 3);
    await take('It builds');
    runUntil(s, () => s.car.drift.built > 0.8, go, most: 6);
    run(s, 0.4, go);
    await take('Nearly all of it');
    // (Let go, straight ahead, the gas down.)
    run(s, 0.3, (_) => const CarControls(throttle: 1));
    await take('Let go: the push');
    final (at, _) = s.car.drawn(1);
    shots.add((
      await shoot(
        s,
        r,
        from: lookAt(at + const Vec3(-3, 24, -14), at, fov: 70),
      ),
      'From above',
    ));
    await sheet('$_out/drift.png', shots);
  });

  make('drift_cars', () async {
    final shots = <(ui.Image, String)>[];
    for (final (i, e) in exports().cars.indexed) {
      final (id, road, from, speed) = [
        ('road_network', 'hw', 20, 64.0),
        ('town_streets', 'ring', 2, 38.0),
        ('road_network', 'main', 4, 48.0),
      ][i % 3];
      final s = await session(id, e.id);
      final l = s.area.area.road(road)!.lanes.first;
      final d = drifter(s, l.points, from, speed, loop: l.loop);
      CarControls go(double _) => d.drive(s.car, frame);
      runUntil(s, () => s.car.drifting, go);
      run(s, i % 3 == 2 ? 0.9 : 1.5, go);
      final side = s.car.drift.side.toDouble();
      shots.add((
        await shoot(
          s,
          r,
          width: 640,
          height: 400,
          from: beside(s, round: side * 48, far: 6.6, up: 1.9),
        ),
        '${e.name}: ${kmh(s)}, '
            '${(s.car.slideAngle.abs() * 57.3).round()} deg',
      ));
    }
    await sheet('$_out/drift_cars.png', shots, across: 3);
  });

  make('drift_compare', () async {
    await sheet('$_out/drift_compare.png', [
      (
        await driftCompare(allCars()),
        'The same stick, button and gas for all nine: their paths from above '
            '(cars drawn every 1.5 s), and the angle of the slide over time '
            '(up: tail out to the left)',
      ),
    ], across: 1);
  });

  make('drift_lines', () async {
    final shots = <(ui.Image, String)>[];
    for (final spec in allCars()) {
      shots.add((
        await driftLines(spec, 480, 420),
        '${spec.name}: the same drift, the stick away / let go / into it',
      ));
    }
    await sheet('$_out/drift_lines.png', shots, across: 3);
  });

  make('burnout', () async {
    final shots = <(ui.Image, String)>[];
    for (final car in ['car_roadster', 'car_hotHatch']) {
      final s = await session('track_circuit', car);
      for (var k = 0; k < 4; k++) {
        run(s, 0.22, (_) => const CarControls(throttle: 1));
        shots.add((
          await shoot(s, r, from: beside(s, round: 55, far: 6)),
          '${s.view.spec.name}, off the line: ${kmh(s)}',
        ));
      }
    }
    await sheet('$_out/burnout.png', shots, across: 4);
  });

  make('jump', () async {
    final shots = <(ui.Image, String)>[];
    final s = await session('track_circuit', 'car_keiTruck');
    final t = s.track!;
    final line = t.centreLine;
    final jump = t.ramps.firstWhere((x) => x.jump);
    final from = ((jump.from - 26) / t.length * line.length).round();
    startOn(s, line, from, 14);
    final d = along(line, 15, loop: true)..index = from;
    CarControls go(double _) => d.drive(s.car);
    Future<void> take(String what) async {
      final squeeze = s.car.wheels
          .map((w) => (w.compression * 100).round())
          .join('/');
      final label = '$what: ${kmh(s)}, springs $squeeze cm';
      shots
        ..add((await shoot(s, r), label))
        ..add((
          await shoot(s, r, from: beside(s, round: -78, far: 6.5, up: 1.7)),
          'from the side',
        ));
    }

    runUntil(s, () => s.car.origin.z > jump.lip!.z - 3.5, go);
    await take('Up the kicker');
    runUntil(s, () => s.car.airTime > 0.05, go);
    await take('Take-off');
    runUntil(s, () => s.car.airTime > 0.3, go);
    await take('In the air');
    runUntil(s, () => s.car.wheelsOnGround > 1, go);
    var most = 0.0;
    runUntil(
      s,
      () {
        final now = s.car.wheels.fold(0.0, (a, w) => a + w.compression);
        final past = now < most - 0.01 && most > 0.1;
        most = math.max(most, now);
        return past;
      },
      go,
      most: 0.5,
    );
    await take('Landed');
    run(s, 0.22, go);
    await take('Springing back');
    await sheet('$_out/jump.png', shots);
  });

  make('roll', () async {
    final shots = <(ui.Image, String)>[];
    for (final car in ['car_keiVan', 'car_hotHatch']) {
      final s = await session('track_circuit', car);
      final line = s.track!.centreLine;
      startOn(s, line, line.length - 10, 15);
      Future<void> take(String what) async => shots.add((
        await shoot(s, r),
        '${s.view.spec.name}, $what: ${kmh(s)}, leaning '
            '${(math.asin(s.car.left.y).abs() * 57.3).toStringAsFixed(1)} deg',
      ));
      run(s, 0.5, (_) => const CarControls(throttle: 0.4));
      await take('straight');
      run(s, 0.55, (_) => const CarControls(steer: 0.8, throttle: 0.4));
      await take('right');
      run(s, 0.75, (_) => const CarControls(steer: -0.9, throttle: 0.4));
      await take('left');
      run(s, 0.45, (_) => const CarControls(brake: 1));
      await take('braking');
    }
    await sheet('$_out/roll.png', shots);
  });

  make('lamps', () async {
    final shots = <(ui.Image, String)>[];
    for (final e in exports().cars) {
      final s = await session('track_circuit', e.id);
      run(s, 0.6, (_) => CarControls.none);
      for (final (brake, reverse, what) in [
        (false, false, 'driving'),
        (true, false, 'braking'),
        (false, true, 'reversing'),
      ]) {
        s.view.lamps(brake: brake, reverse: reverse);
        shots.add((
          await shoot(
            s,
            r,
            width: 300,
            height: 190,
            from: beside(s, round: 0, far: 4.4, up: 0.75, fov: 26),
          ),
          '${e.name}, $what',
        ));
      }
    }
    await sheet('$_out/lamps.png', shots, across: 6);
  });

  make('bridge', () async {
    final shots = <(ui.Image, String)>[];
    final s = await session('interchange', 'car_tallWagon');
    Future<void> drive(String road, String way, bool Function() at) async {
      final line = s.area.area.road(road)!.lanes.first.points;
      startOn(s, line, 3, 14);
      final d = along(line, 15)..index = 3;
      runUntil(s, at, (_) => d.drive(s.car));
      shots.add((await shoot(s, r), '$way, ${kmh(s)}'));
    }

    double x() => s.car.origin.x.abs();
    double z() => s.car.origin.z.abs();
    await drive('cross', 'Up to the bridge', () => x() < 22);
    await drive('cross', 'On the bridge', () => x() < 6);
    await drive('hw', 'Toward the bridge', () => z() < 18);
    await drive('hw', 'Under it', () => z() < 1);
    final o = s.car.origin;
    await drive('hw', 'Out the other side', () {
      final n = s.car.origin;
      return n.z.sign != 0 && z() < 9 && (n.z > 0) == (s.car.velocity.z > 0);
    });
    shots.add((
      await shoot(
        s,
        r,
        from: lookAt(o + const Vec3(16, 9, 16), o + const Vec3(0, 2, 0)),
      ),
      'From outside',
    ));
    await sheet('$_out/bridge.png', shots);
  });

  if (_only.isEmpty || _only.split(',').contains('screen')) {
    testWidgets('screen', (tester) async {
      tester.view
        ..physicalSize = const Size(844 * 2, 390 * 2)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('test_track_shot');
      addTearDown(() => dir.deleteSync(recursive: true));
      final services = (await tester.runAsync(
        () => ShellServices.create(appConfig, root: dir),
      ))!;
      final key = GlobalKey();
      MockStreamHandlerEventSink? sink;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            AndroidPad.channel,
            MockStreamHandler.inline(
              onListen: (_, to) {
                sink = to;
              },
            ),
          );
      Future<void> save(String name) async {
        await tester.runAsync(() async {
          final b =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await savePicture('$_out/$name', await b.toImage(pixelRatio: 2));
        });
      }

      Widget app(Widget home) => RepaintBoundary(
        key: key,
        child: ShellApp(services: services, home: (_) => home),
      );
      final s = (await tester.runAsync(
        () => session('track_circuit', 'car_retroCoupe'),
      ))!;
      await tester.pumpWidget(
        app(
          DrivePage(
            kit: (await tester.runAsync(uiKit))!,
            carName: 'Retro Coupe',
            areaName: 'Track',
            touch: true,
            android: true,
            loadSmoke: smokeKit,
            loadArea: () async => s.area,
            loadCar: () async => s.view,
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      final page = tester.state<DrivePageState>(find.byType(DrivePage));
      for (var i = 0; i < 20 && page.session == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      final gas = await tester.startGesture(
        tester.getCenter(find.byKey(TouchPart.gas.key)),
      );
      for (var i = 0; i < 110; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final stick = tester.getCenter(find.byKey(TouchPart.stick.key));
      final steer = await tester.startGesture(stick + const Offset(50, 0));
      for (var i = 0; i < 38; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      // (Textures finish going to the card between frames.)
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump(const Duration(milliseconds: 16));
      await save('screen_phone.png');
      await gas.up();
      await steer.up();
      // A controller picked up: the buttons on the screen make room.
      sink!.success([0.6, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0]);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await save('screen_controller.png');
      page.pause();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      await save('screen_pause.png');
      final assets = GameAssets(bundle: _DiskBundle());
      await tester.pumpWidget(app(PickPage(assets: assets)));
      await tester.runAsync(() => assets.catalog());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await save('screen_picker.png');
      await tester.pumpWidget(const SizedBox());
    });
  }
}

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}
