// Pictures of the game's screens as the app shows them: the drive screen
// (with the touch controls, and with a controller), the pause menu and
// the picker, on a handheld, a phone held sideways and a big screen.
//
//   flutter test tool/ui_shot_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<folder> \
//     [--dart-define=LOOKS=arcade,neon:clean] [--dart-define=SIZES=phone]
//     [--dart-define=SCREENS=drive,touch,pause,picker]
//     [--dart-define=TRACK=ridge_run] (`touch` on that track, thumbs down)
//
// LOOKS: racing HUD styles, each with a Game UI theme after a colon (else
// the game's own), written to a folder of their own (default: the look
// the game wears, from assets/exports).
import 'dart:io';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test_track/main.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/ui_look.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/android_pad.dart';
import 'package:test_track/src/game/drive_page.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/game_assets.dart';
import 'package:test_track/src/game/pick_page.dart';
import 'package:test_track/src/game/touch_controls.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/ui/last_device.dart';
import 'package:test_track/src/ui/ui_kit.dart';

import '../test/support/exports.dart';
import '../test/support/driver.dart';
import 'export_ui.dart';
import 'shots.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _looks = String.fromEnvironment('LOOKS');
const _sizes = String.fromEnvironment('SIZES');
const _screens = String.fromEnvironment('SCREENS');
const _track = String.fromEnvironment('TRACK');

/// A drive on the race track [_track], a little way along it.
Future<DriveSession> _onTrack() async {
  final w = tiledWorlds.firstWhere((w) => w.id == _track);
  final place = await WorldPlace.open(
    FolderSource('$exportsFolder/${w.folder}'),
    w.mapFile,
    gpu: true,
    hour: 12,
    startX: w.startX,
    startZ: w.startZ,
    heading: w.heading,
  );
  final s = DriveSession.inPlace(
    place,
    await CarView.build(
      await prepareCar(('car_roadster', exportBytes('car_roadster'))),
    ),
    smoke: await smokeKit(),
  );
  final line = s.track!.racingLine, i = line.length ~/ 5;
  final p = line[i], q = line[i + 1];
  await place.streamer.settle(p.x, p.z);
  s.car.placeOn(
    place.ground,
    p.x,
    p.z,
    math.atan2(q.x - p.x, q.z - p.z),
    below: p.y + 1,
  );
  s.car.velocity = (q - p).normalized() * 22;
  s.camera.snap();
  final d = along(line, 22)..index = i;
  run(s, 0.8, (_) => d.drive(s.car));
  await place.streamer.settle(s.car.origin.x, s.car.origin.z);
  return s;
}

/// Pixels, and how many to a point.
const _displays = {
  'retroid': (Size(1240, 1080), 2.75),
  'phone': (Size(2532, 1170), 3.0),
  'big': (Size(2796, 1290), 3.0),
  'small': (Size(2220, 1080), 3.0),
  'desk': (Size(1920, 1080), 1.0),
};

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

bool _wants(String list, String name) =>
    list.isEmpty || list.split(',').contains(name);

void main() {
  setUpAll(() async {
    exports();
    final root = Platform.environment['FLUTTER_ROOT'];
    final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(icons.readAsBytes().then(ByteData.sublistView))).load();
    }
    final gpu = await GpuRenderer.prepare();
    // ignore: avoid_print
    print(gpu ? 'GPU renderer' : 'Classic: ${GpuRenderer.unavailableReason}');
  });

  final looks = {
    if (_looks.isEmpty)
      uiLook.hud: null
    else
      for (final l in _looks.split(','))
        l.split(':').first: UiLook(
          hud: l.split(':').first,
          theme: l.contains(':') ? l.split(':').last : uiLook.theme,
          text: uiLook.text,
          title: uiLook.title,
        ),
  };
  for (final MapEntry(key: name, value: look) in looks.entries) {
    for (final MapEntry(key: display, value: (pixels, ratio))
        in _displays.entries) {
      if (!_wants(_sizes, display)) continue;
      testWidgets('$name $display', (tester) async {
        tester.view
          ..physicalSize = pixels
          ..devicePixelRatio = ratio;
        addTearDown(tester.view.reset);
        final temp = Directory.systemTemp.createTempSync('test_track_ui');
        addTearDown(() => temp.deleteSync(recursive: true));
        final (services, kit) = (await tester.runAsync(() async {
          final from = look == null ? 'assets/exports' : '${temp.path}/look';
          if (look != null) exportUi(from, look: look);
          return (
            await ShellServices.create(appConfig, root: temp),
            await UiKit.load((f) => File('$from/ui/$f').readAsBytes()),
          );
        }))!;
        final key = GlobalKey();
        Future<void> save(String screen) async {
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 400));
          });
          await tester.pump(const Duration(milliseconds: 16));
          await tester.runAsync(() async {
            final b =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            await savePicture(
              '$_out/${name}_${display}_$screen.png',
              await b.toImage(pixelRatio: ratio),
            );
          });
        }

        Widget app(Widget home) => RepaintBoundary(
          key: key,
          child: ShellApp(services: services, home: (_) => home),
        );

        MockStreamHandlerEventSink? stick;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockStreamHandler(
              AndroidPad.channel,
              MockStreamHandler.inline(
                onListen: (_, to) {
                  stick = to;
                },
              ),
            );
        for (final (shot, touch) in [('drive', false), ('touch', true)]) {
          final pausing = shot == 'drive' && _wants(_screens, 'pause');
          if (!_wants(_screens, shot) && !pausing) continue;
          LastDevice.instance.used(touch ? InputKind.pointer : InputKind.pad);
          final s = (await tester.runAsync(
            () => _track.isEmpty || !touch
                ? session('track_circuit', 'car_retroCoupe')
                : _onTrack(),
          ))!;
          // Two laps by a driver of its own, and into a drift on the
          // third, so everything has something to show.
          final line = s.track!.racingLine;
          final own = _track.isNotEmpty && touch;
          if (!own) {
            startOn(s, line, 0, 10);
            for (final (lap, speed) in [(1, 12.5), (2, 13.5)]) {
              final d = along(line, speed, loop: true)..index = 0;
              runUntil(
                s,
                () => s.laps!.laps >= lap,
                (_) => d.drive(s.car),
                most: 120,
              );
            }
            final drifts = DriftDriver(line, loop: true, speed: 17)..index = 0;
            runUntil(
              s,
              () => s.car.drift.built > 0.6,
              (_) => drifts.drive(s.car, frame),
              most: 40,
            );
            expect(s.laps!.laps, 2);
            expect(s.car.drift.built, greaterThan(0.5));
          }
          await tester.pumpWidget(
            app(
              DrivePage(
                key: UniqueKey(),
                kit: kit,
                carName: 'Retro Coupe',
                areaName: 'Track',
                touch: touch,
                android: true,
                loadSmoke: smokeKit,
                loadPlace: (_) async => s.place,
                loadCar: () async => s.view,
              ),
            ),
          );
          final page = tester.state<DrivePageState>(find.byType(DrivePage));
          for (var i = 0; i < 40 && page.session == null; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump();
          }
          page.session = s;
          if (!touch) stick!.success([0.0, 0.0, 0.0, 0.0, 0.0, 0.4, 0.0, 0.0]);
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          if (own) {
            final stick = tester.getCenter(find.byKey(TouchPart.stick.key));
            await tester.startGesture(stick + const Offset(-26, -10));
            await tester.startGesture(
              tester.getCenter(find.byKey(TouchPart.gas.key)),
              pointer: 9,
            );
            for (var i = 0; i < 6; i++) {
              await tester.pump(const Duration(milliseconds: 16));
            }
          }
          if (_wants(_screens, shot)) {
            await save(own ? '${shot}_$_track' : shot);
          }
          if (pausing) {
            FocusManager.instance.highlightStrategy =
                FocusHighlightStrategy.alwaysTraditional;
            page.pause();
            await tester.pump(const Duration(milliseconds: 16));
            await tester.pump(const Duration(milliseconds: 16));
            await save('pause');
          }
          await tester.pumpWidget(const SizedBox());
        }
        if (_wants(_screens, 'picker')) {
          LastDevice.instance.used(
            display == 'phone' ? InputKind.pointer : InputKind.pad,
          );
          FocusManager.instance.highlightStrategy = display == 'phone'
              ? FocusHighlightStrategy.alwaysTouch
              : FocusHighlightStrategy.alwaysTraditional;
          final assets = _LookAssets(kit);
          await tester.pumpWidget(app(PickPage(assets: assets)));
          for (var i = 0; i < 60; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 40)),
            );
            await tester.pump(const Duration(milliseconds: 30));
          }
          await save('picker');
          FocusManager.instance.highlightStrategy =
              FocusHighlightStrategy.automatic;
          await tester.pumpWidget(const SizedBox());
        }
      }, timeout: const Timeout(Duration(minutes: 10)));
    }
  }
}

class _LookAssets extends GameAssets {
  _LookAssets(this._kit) : super(bundle: _DiskBundle());
  final UiKit _kit;
  @override
  Future<UiKit> ui() async => _kit;
  @override
  Future<List<AssetEntry>> worlds() async => [
    for (final w in tiledWorlds.skip(1))
      AssetEntry(AssetKind.area, w.id, w.name, w.mapFile),
  ];
}
