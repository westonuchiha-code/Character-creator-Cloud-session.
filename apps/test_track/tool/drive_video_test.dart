// A video of the game as the player sees it: the driving page with its
// screen, on a race track, driven at race pace by the tracks' own driver.
//
//   flutter test tool/drive_video_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<file.mp4> \
//     [--dart-define=TRACK=switchback] [--dart-define=CAR=car_hotHatch]
//     [--dart-define=FROM=380] [--dart-define=SECONDS=40]
//     [--dart-define=HOUR=12] [--dart-define=FPS=30]
//     [--dart-define=WIDTH=1280]
//
// Needs ffmpeg. FROM: metres along the track where the picture starts (it
// is driven there from the grid first). Without sound.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test_track/main.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/android_pad.dart';
import 'package:test_track/src/game/drive_page.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/ui/last_device.dart';
import 'package:test_track/src/ui/ui_kit.dart';

import '../test/support/exports.dart';
import 'world_build/race_driver.dart';
import 'world_build/mountain_tracks.dart';
import 'world_build/to_design.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'drive.mp4');
const _track = String.fromEnvironment('TRACK', defaultValue: 'switchback');
const _car = String.fromEnvironment('CAR', defaultValue: 'car_hotHatch');
const _from = int.fromEnvironment('FROM', defaultValue: 380);
const _seconds = int.fromEnvironment('SECONDS', defaultValue: 40);
const _hour = int.fromEnvironment('HOUR', defaultValue: 12);
const _fps = int.fromEnvironment('FPS', defaultValue: 30);

/// Off the road instead of from FROM: put down at `x,z,heading` (metres,
/// degrees from +Z to +X) and driven straight on at KMH; and with SPIN
/// thrown round there.
const _at = String.fromEnvironment('AT');
const _kmh = int.fromEnvironment('KMH', defaultValue: 65);
const _spin = bool.fromEnvironment('SPIN');

const _w = int.fromEnvironment('WIDTH', defaultValue: 1280), _h = _w * 9 ~/ 16;

/// The screen is a phone's, 853 points wide, at any size of picture.
const _ratio = _w / (1280 / 1.5);

/// A drive only the driver here moves on, not the page's own frames.
class _Filmed extends DriveSession {
  _Filmed(super.place, super.view, {super.smoke}) : super.inPlace();

  @override
  void advance(double dt, CarControls controls) {}

  void move(double dt, CarControls controls) => super.advance(dt, controls);
}

void main() {
  testWidgets('the drive as a video', (tester) async {
    await tester.runAsync(GpuRenderer.prepare);
    expect(GpuRenderer.unavailableReason, isNull);
    tester.view
      ..physicalSize = Size(_w.toDouble(), _h.toDouble())
      ..devicePixelRatio = _ratio;
    addTearDown(tester.view.reset);
    final temp = Directory.systemTemp.createTempSync('test_track_video');
    addTearDown(() => temp.deleteSync(recursive: true));
    final t = [for (final make in trackMakers) make()]
        .firstWhere((t) => t.id == _track);
    final (services, kit, s) = (await tester.runAsync(() async {
      final w = tiledWorlds.firstWhere((w) => w.id == _track);
      final place = await WorldPlace.open(
        FolderSource('$exportsFolder/${w.folder}'),
        w.mapFile,
        gpu: true,
        hour: _hour.toDouble(),
        startX: w.startX,
        startZ: w.startZ,
        heading: w.heading,
      );
      place.streamer.clock.hoursPerSecond = 0;
      return (
        await ShellServices.create(appConfig, root: temp),
        await UiKit.load((f) => File('$exportsFolder/ui/$f').readAsBytes()),
        _Filmed(
          place,
          await CarView.build(await prepareCar((_car, exportBytes(_car)))),
          smoke: await smokeKit(),
        ),
      );
    }))!;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          AndroidPad.channel,
          MockStreamHandler.inline(onListen: (_, _) {}),
        );
    LastDevice.instance.used(InputKind.pad);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ShellApp(
          services: services,
          home: (_) => DrivePage(
            kit: kit,
            carName: _car,
            areaName: t.name,
            touch: false,
            android: true,
            loadSmoke: smokeKit,
            loadPlace: (_) async => s.place,
            loadCar: () async => s.view,
          ),
        ),
      ),
    );
    final page = tester.state<DrivePageState>(find.byType(DrivePage));
    for (var i = 0; i < 100 && page.session == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    page.session = s;
    final line = RaceLine(
      buildTrack(t, things: false).points(1),
      t.width / 2 - 2.2,
      loop: t.line.closed,
    );
    final d = RaceDriver(line, s.car, pace: t.pace);
    if (t.line.closed) d.index = line.points.length - 4;

    /// The car at AT, on its way.
    Future<void> putDown() async {
      final [x, z, heading] = _at.split(',').map(double.parse).toList();
      await (s.place as WorldPlace).streamer.settle(x, z);
      s.car
        ..placeOn(s.place.ground, x, z, heading * math.pi / 180)
        ..velocity = s.car.forward * (_kmh / 3.6);
      s.camera.snap();
    }

    var beganAt = double.infinity, time = 0.0;
    CarControls held() {
      time += 1 / 60;
      if (time < beganAt) return d.drive(s.car, 1 / 60);
      final t = time - beganAt;
      if (_spin && t > 1.2) {
        // Thrown round, wheels spinning, and again.
        final u = (t - 1.2) % 4;
        return CarControls(throttle: 1, steer: -1, handbrake: u < 1.6 ? 1 : 0);
      }
      return CarControls(throttle: s.car.speedKmh < _kmh ? 0.7 : 0);
    }

    /// One frame of the game (no time passes on the page itself: the
    /// driver here steps the game).
    Future<void> frame({int ms = 4}) async {
      for (var i = 0; i < 60 ~/ _fps; i++) {
        s.move(1 / 60, held());
      }
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: ms)),
      );
    }

    Future<ui.Image> picture() async =>
        (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: _ratio);
    for (
      var n = 0;
      _at.isEmpty &&
          n < 200 * _fps &&
          (line.s[d.index] < _from || line.s[d.index] > _from + 400);
      n++
    ) {
      await frame();
      if (n % 10 == 0) {
        await tester.runAsync(() async => (await picture()).dispose());
      }
    }
    if (_at.isNotEmpty) {
      await tester.runAsync(putDown);
      for (var n = 0; n < 4; n++) {
        await frame(ms: 60);
        await tester.runAsync(() async => (await picture()).dispose());
      }
      beganAt = time;
    }
    final ffmpeg = (await tester.runAsync(
      () => Process.start('ffmpeg', [
        '-y', '-loglevel', 'error', //
        '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${_w}x$_h',
        '-r', '$_fps', '-i', '-', //
        '-c:v', 'libx264', '-preset', 'slow', '-crf', '21',
        '-pix_fmt', 'yuv420p', '-movflags', '+faststart', _out,
      ]),
    ))!;
    ffmpeg.stderr.listen(stderr.add);
    final clock = Stopwatch()..start();
    for (var n = 0; n < _seconds * _fps; n++) {
      await frame(ms: 1);
      await tester.runAsync(() async {
        final image = await picture();
        final bytes = await image.toByteData();
        image.dispose();
        ffmpeg.stdin.add(bytes!.buffer.asUint8List());
        await ffmpeg.stdin.flush();
      });
      if (n % 15 == 0) {
        // ignore: avoid_print
        print(
          'frame $n, ${line.s[d.index].round()} m, '
          '${s.car.speedKmh.abs().round()} km/h, ${clock.elapsed.inSeconds} s',
        );
      }
    }
    await tester.runAsync(() async {
      await ffmpeg.stdin.close();
      expect(await ffmpeg.exitCode, 0);
    });
    await tester.pumpWidget(const SizedBox());
    // (The renderer's own short timers run out.)
    await tester.pump(const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 60)));
}
