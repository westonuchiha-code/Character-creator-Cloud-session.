// Pictures of the tracks being driven: their tiled folders through the
// app's own loader, in the game's session, camera and clean look.
//
//   flutter test tool/world_build/shots_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<folder> \
//     [--dart-define=TRACKS=..] [--dart-define=SHEETS=day,night]
//     [--dart-define=EXPORTS=<the exports' folder>] [--dart-define=AT=30,250]
//
// <id>.png: round (or down) it by day, over an edge, and from above;
// night_<id>.png: at dusk and by night. AT: only those places, by day.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/scene/world/world_streamer.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';

import '../../test/support/exports.dart';
import '../shots.dart';
import 'race_driver.dart';
import 'mountain_tracks.dart';
import 'to_design.dart';

const _exports = String.fromEnvironment('EXPORTS');
const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _only = String.fromEnvironment('TRACKS');
const _sheets = String.fromEnvironment('SHEETS', defaultValue: 'day,night');
const _at = String.fromEnvironment('AT');
const _w = 1280, _h = 720;

/// A drive in track [t]'s folder at [hour] (its clock stopped), in [car].
Future<DriveSession> _session(
  RaceTrack t,
  String car,
  double hour, {
  WorldBudgets budgets = const WorldBudgets(),
}) async {
  final w = [
    ...tiledWorlds,
    ...tracksInProgress,
  ].firstWhere((w) => w.id == t.id);
  final root = _exports.isEmpty ? exportsFolder : _exports;
  final place = await WorldPlace.open(
    FolderSource('$root/${w.folder}'),
    w.mapFile,
    gpu: true,
    hour: hour,
    budgets: budgets,
    startX: w.startX,
    startZ: w.startZ,
    heading: w.heading,
  );
  place.streamer.clock.hoursPerSecond = 0;
  return DriveSession.inPlace(
    place,
    await CarView.build(await prepareCar((car, exportBytes(car)))),
    smoke: await smokeKit(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Renderer r;
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    final font = File(
      '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    );
    if (font.existsSync()) {
      await (FontLoader(
        'R',
      )..addFont(font.readAsBytes().then(ByteData.sublistView))).load();
    }
    final gpu = await GpuRenderer.prepare();
    // ignore: avoid_print
    print(gpu ? 'GPU renderer' : 'Classic: ${GpuRenderer.unavailableReason}');
    r = GpuRenderer();
  });

  // One step of the game, drawn small every few: the loader's new meshes go
  // to the card as they are drawn, its workers get a frame's time.
  Future<void> step(DriveSession s, CarControls c) async {
    s.advance(1 / 60, c);
    if (s.sim.tick % 24 < 2) {
      (await shoot(s, r, width: 160, height: 90)).dispose();
    }
    await Future<void>.delayed(const Duration(milliseconds: 3));
  }

  /// [views] of [t] driven at race pace at [hour], added to [shots].
  Future<void> drive(
    RaceTrack t,
    String car,
    double hour,
    List<(double, String)> views,
    List<(ui.Image, String)> shots,
  ) async {
    final s = await _session(t, car, hour);
    final line = RaceLine(
      buildTrack(t, things: false).points(1),
      t.width / 2 - 2.2,
      loop: t.line.closed,
    );
    final d = RaceDriver(line, s.car, pace: t.pace);
    // (From its grid: on a loop that is just before the line.)
    if (t.line.closed) d.index = line.points.length - 4;
    for (final (at, what) in [...views]..sort((a, b) => a.$1.compareTo(b.$1))) {
      for (
        var n = 0;
        n < 60 * 200 && (line.s[d.index] < at || line.s[d.index] > at + 400);
        n++
      ) {
        await step(s, d.drive(s.car, 1 / 60));
      }
      final v = s.car.speedKmh.abs().round();
      shots.add((
        await shoot(s, r, width: _w, height: _h),
        '$what   (${at.round()} m, $v km/h${s.car.drifting ? ', sliding ${(s.car.slideAngle.abs() * 57.3).round()} deg' : ''}'
            '${s.car.airborne ? ', in the air' : ''})',
      ));
    }
    s.place.leave();
  }

  Future<void> overTheEdge(
    RaceTrack t,
    String car,
    List<(ui.Image, String)> shots,
  ) async {
    final s = await _session(t, car, 12);
    final line = RaceLine(
      buildTrack(t, things: false).points(1),
      t.width / 2 - 2.2,
      loop: t.line.closed,
    );
    final (from, speed) = t.fall;
    final i = line.s.indexWhere((v) => v >= from);
    final p = line.points[i], q = line.points[i + 2];
    await (s.place as WorldPlace).streamer.settle(p.x, p.z);
    final way = Vec3(q.x - p.x, 0, q.z - p.z).normalized();
    final low = t.fallRight ? 1.0 : -1.0;
    const a = 42 * math.pi / 180;
    final go =
        way * math.cos(a) + Vec3(-way.z * low, 0, way.x * low) * math.sin(a);
    s.car.placeOn(
      s.place.ground,
      p.x,
      p.z,
      math.atan2(go.x, go.z),
      below: p.y + 1,
    );
    s.car.velocity = go * speed;
    s.camera.snap();
    for (var n = 0; n < 200 && s.car.airTime < t.fallTime; n++) {
      await step(s, const CarControls(throttle: 1));
    }
    shots.add((
      await shoot(s, r, width: _w, height: _h),
      'Over the edge at ${from.round()} m: the road below',
    ));
    s.place.leave();
  }

  /// The whole of it from above and to one side.
  Future<void> above(
    RaceTrack t,
    String car,
    List<(ui.Image, String)> shots,
  ) async {
    final b = buildTrack(t, things: false);
    final s = await _session(
      t,
      car,
      12,
      budgets: const WorldBudgets(nearRadius: 900),
    );
    await (s.place as WorldPlace).streamer.settle(0, 0);
    final road = b.points(4);
    final size = math.max(b.design.widthM * 0.72, b.design.depthM);
    final mid = Vec3(0, road[road.length ~/ 2].y, 0);
    final eye = mid + Vec3(-size * 0.25, size * 0.5, size * 0.78);
    final look = lookAt(eye, mid + Vec3(0, 0, size * 0.1), fov: 44);
    ui.Image? image;
    for (var n = 0; n < 3; n++) {
      image?.dispose();
      s.seenFrom(look, _w / _h);
      s.scene
        ..fogNear = 1e5
        ..fogFar = 1e6;
      image = await r.renderImage(
        s.scene,
        look,
        s.options.copyWith(drawDistance: 4000),
        width: _w,
        height: _h,
      );
    }
    shots.add((image!, 'From above: ${t.line.length.round()} m'));
    s.place.leave();
  }

  for (final (make, car) in [
    (switchback, 'car_hotHatch'),
    (ridgeRun, 'car_roadster'),
    (westPass, 'car_retroCoupe'),
    (eastPass, 'car_gullwingCoupe'),
    (rally, 'car_kei4x4'),
  ]) {
    final t = make();
    if (_only.isEmpty
        ? !tiledWorlds.any((w) => w.id == t.id)
        : !_only.split(',').contains(t.id)) {
      continue;
    }
    test(
      '${t.id} by day',
      () async {
        final shots = <(ui.Image, String)>[];
        if (_at.isNotEmpty) {
          await drive(t, car, 12, [
            for (final v in _at.split(',')) (double.parse(v), 'Here'),
          ], shots);
          await sheet('$_out/${t.id}_at.png', shots);
          return;
        }
        await drive(t, car, 12, t.views, shots);
        await overTheEdge(t, car, shots);
        await above(t, car, shots);
        await sheet(
          '$_out/${t.id}.png',
          shots,
          title: '${t.name}, as the app shows it, driven at race pace',
        );
      },
      skip: !_sheets.contains('day'),
      timeout: const Timeout(Duration(minutes: 30)),
    );
    test(
      '${t.id} at dusk and by night',
      () async {
        final shots = <(ui.Image, String)>[];
        for (final (hour, name) in [(18.5, 'dusk'), (0.0, 'night')]) {
          await drive(t, car, hour, [
            for (final (at, what) in t.nightViews) (at, '$what, $name'),
          ], shots);
        }
        await sheet(
          '$_out/night_${t.id}.png',
          shots,
          title: '${t.name} at dusk and by night, as the app shows it',
        );
      },
      skip: !_sheets.contains('night') || _at.isNotEmpty,
      timeout: const Timeout(Duration(minutes: 30)),
    );
  }
  // The three later tracks' nights on one sheet (SHEETS=mountains).
  test(
    'the mountains at dusk and by night',
    () async {
      final shots = <(ui.Image, String)>[];
      for (final (make, car) in [
        (westPass, 'car_retroCoupe'),
        (eastPass, 'car_gullwingCoupe'),
        (rally, 'car_kei4x4'),
      ]) {
        final t = make();
        for (final (hour, name) in [(18.5, 'dusk'), (0.0, 'night')]) {
          await drive(t, car, hour, [
            for (final (at, what) in t.nightViews)
              (at, '${t.name}: $what, $name'),
          ], shots);
        }
      }
      await sheet(
        '$_out/night_mountains.png',
        shots,
        title: 'The three mountains at dusk and by night, as the app shows it',
      );
    },
    skip: !_sheets.contains('mountains'),
    timeout: const Timeout(Duration(minutes: 30)),
  );
}
