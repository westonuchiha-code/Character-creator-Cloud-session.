// Pictures of the car's lamps at work: a track and the town by dusk and
// night, driven by the game's own session, beams off and on; and what a
// frame costs either way.
//
//   flutter test tool/night_shots_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<folder> \
//     [--dart-define=SHEETS=ridge,bends,town,lamps,cost]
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
import 'package:test_track/src/scene/car_lamps.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/roads.dart';

import '../test/support/exports.dart';
import 'shots.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _sheets = String.fromEnvironment(
  'SHEETS',
  defaultValue: 'ridge,bends,town,lamps,cost',
);
const _w = 960, _h = 540;

Future<DriveSession> _open(String id, String car, double hour) async {
  final w = tiledWorlds.firstWhere((w) => w.id == id);
  final place = await WorldPlace.open(
    FolderSource('$exportsFolder/${w.folder}'),
    w.mapFile,
    gpu: true,
    hour: hour,
    startX: w.startX,
    startZ: w.startZ,
    heading: w.heading,
  );
  place.streamer.clock.hoursPerSecond = 0;
  final s = DriveSession.inPlace(
    place,
    await CarView.build(await prepareCar((car, exportBytes(car)))),
    smoke: await smokeKit(),
  );
  return s;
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

  /// Everything round the car here and on the card.
  Future<void> settle(DriveSession s) async {
    final o = s.car.origin;
    await (s.place as WorldPlace).streamer.settle(o.x, o.z);
    for (var i = 0; i < 2; i++) {
      (await shoot(s, r, width: 160, height: 90)).dispose();
    }
  }

  /// The car on [line] nearest [at] of its way, going [kmh], a moment on.
  Future<void> put(
    DriveSession s,
    List<Vec3> line,
    double at,
    double kmh, {
    double seconds = 0.8,
  }) async {
    final i = (line.length * at).round().clamp(0, line.length - 3);
    final a = line[i], b = line[i + 1];
    await (s.place as WorldPlace).streamer.settle(a.x, a.z);
    s.car.placeOn(
      s.place.ground,
      a.x,
      a.z,
      math.atan2(b.x - a.x, b.z - a.z),
      below: a.y + 0.8,
    );
    for (var k = 0; k < 60; k++) {
      s.sim.step();
    }
    s.car.velocity = (b - a).normalized() * (kmh / 3.6);
    s.camera.snap();
    final d = along(line, kmh / 3.6)..index = i;
    run(s, seconds, (_) => d.drive(s.car));
    await settle(s);
  }

  List<Vec3> road(DriveSession s, String id) =>
      readRoads({'roads': (s.place as WorldPlace).streamer.map.roads})
          .firstWhere((r) => r.id == id)
          .lanes
          .first
          .points;

  void make(String name, Future<void> Function() body) => test(
    name,
    body,
    skip: !_sheets.split(',').contains(name),
    timeout: const Timeout(Duration(minutes: 20)),
  );

  make('ridge', () async {
    final shots = <(ui.Image, String)>[];
    for (final (hour, name) in [(18.6, 'dusk'), (22.0, 'night')]) {
      final s = await _open('ridge_run', 'car_roadster', hour);
      final line = s.track!.racingLine;
      for (final (at, kmh) in [
        (0.08, 40.0),
        (0.22, 95.0),
        (0.45, 60.0),
        (0.7, 100.0),
      ]) {
        await put(s, line, at, kmh);
        if (at == 0.22) {
          s.beams = false;
          s.advance(1e-4, CarControls.none);
          shots.add((
            await shoot(s, r, width: _w, height: _h),
            '$name, lamps throwing no light',
          ));
          s.beams = true;
          s.advance(1e-4, CarControls.none);
        }
        shots.add((
          await shoot(s, r, width: _w, height: _h),
          '$name, ${s.car.speedKmh.round()} km/h, '
              'high beam ${(s.view.highBeam * 100).round()}%',
        ));
      }
      s.place.leave();
    }
    await sheet('$_out/lights_ridge_run.png', shots, across: 5);
  });

  make('bends', () async {
    final shots = <(ui.Image, String)>[];
    final s = await _open('ridge_run', 'car_roadster', 22);
    final line = s.track!.racingLine;
    for (final at in const String.fromEnvironment(
      'AT',
      defaultValue: '0.05,0.25,0.45,0.95',
    ).split(',').map(double.parse)) {
      await put(s, line, at, 100, seconds: 0.5);
      shots.add((
        await shoot(s, r, width: 1280, height: 720),
        'Ridge run, night, ${(at * 100).round()}% of the way, '
            '${s.car.speedKmh.round()} km/h, high beam',
      ));
    }
    s.place.leave();
    await sheet('$_out/lights_ridge_night.png', shots);
  });

  make('town', () async {
    final shots = <(ui.Image, String)>[];
    for (final (hour, name) in [(18.6, 'dusk'), (22.0, 'night')]) {
      final s = await _open('world', 'car_hotHatch', hour);
      for (final (id, at, kmh) in [
        ('3_0.north', 0.3, 40.0),
        ('3_0.west', 0.5, 45.0),
        ('3_0.ring', 0.4, 25.0),
        ('3_0.east', 0.4, 80.0),
      ]) {
        await put(s, road(s, id), at, kmh, seconds: 0.4);
        shots.add((
          await shoot(s, r, width: _w, height: _h),
          'Town streets, $name, ${s.car.speedKmh.round()} km/h',
        ));
      }
      s.place.leave();
    }
    await sheet('$_out/lights_town.png', shots, across: 4);
  });

  make('lamps', () async {
    final shots = <(ui.Image, String)>[];
    final s = await _open('ridge_run', 'car_hotHatch', 22);
    final line = s.track!.racingLine;
    await put(s, line, 0.22, 40);
    Future<void> take(String what, Camera from) async =>
        shots.add((await shoot(s, r, width: _w, height: _h, from: from), what));
    await take('tail lamps', beside(s, round: 12, far: 5, up: 1.3));
    await take('from the front', beside(s, round: 160, far: 7, up: 1.6));
    await take('from the side', beside(s, far: 13, up: 4));
    run(s, 0.4, (_) => const CarControls(brake: 1));
    await take('braking', beside(s, round: 12, far: 5, up: 1.3));
    runUntil(s, () => s.car.reversing, (_) => const CarControls(brake: 1));
    run(s, 0.3, (_) => const CarControls(brake: 1));
    await take('reversing', beside(s, round: 12, far: 5, up: 1.3));
    run(s, 1.5, (_) => const CarControls(throttle: 1, steer: 1));
    run(s, 1.2, (_) => const CarControls(throttle: 1, steer: 1, handbrake: 1));
    await take('smoke', beside(s, round: 40, far: 8, up: 2));
    s.place.leave();
    await sheet('$_out/lights_lamps.png', shots, across: 3);
  });

  make('cost', () async {
    for (final (id, name) in [('ridge_run', 'Ridge run'), ('world', 'Town')]) {
      final s = await _open(id, 'car_roadster', 22);
      final line = s.track?.racingLine ?? road(s, '3_0.north');
      await put(s, line, 0.22, 90, seconds: 0.4);
      // (Taken in turns, so other work on the machine weighs on all alike.)
      const ways = [
        ('no beams', false),
        ('all five lights', true),
        ('LampTuning.cheap', true),
      ];
      final cpu = [for (final _ in ways) <int>[]];
      final all = [for (final _ in ways) <int>[]];
      for (var i = 0; i < 30 * ways.length; i++) {
        final k = i % ways.length;
        s
          ..beams = ways[k].$2
          ..lamps.tuning = k == 2
              ? const LampTuning.cheap()
              : const LampTuning();
        final w = Stopwatch()..start();
        s.advance(1e-5, CarControls.none);
        s.cull(16 / 9);
        final rec = ui.PictureRecorder();
        r.paint(
          ui.Canvas(rec),
          const ui.Size(1280, 720),
          s.scene,
          s.camera.camera,
          s.options,
        );
        cpu[k].add(w.elapsedMicroseconds);
        final image = await rec.endRecording().toImage(1280, 720);
        await image.toByteData();
        all[k].add(w.elapsedMicroseconds);
        image.dispose();
      }
      String ms(List<int> l, int share) =>
          ((l..sort())[l.length ~/ share] / 1000).toStringAsFixed(2);
      for (final (k, way) in ways.indexed) {
        // ignore: avoid_print
        print(
          '$name, ${way.$1}: ${ms(cpu[k], 2)} ms of the processor (its '
          'best quarter ${ms(cpu[k], 4)}); drawn and read back by the '
          'software card at 1280 x 720 ${ms(all[k], 2)} ms (best quarter '
          '${ms(all[k], 4)}); ${r.stats.drawCalls} draws',
        );
      }
      s.place.leave();
    }
  });
}
