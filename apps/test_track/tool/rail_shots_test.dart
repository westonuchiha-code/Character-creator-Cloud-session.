// Pictures of guardrails, bridge walls and concrete breaking, driven by the
// game's own session.
//
//   flutter test tool/rail_shots_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<folder> \
//     [--dart-define=WORLD=ridge_run --dart-define=HOUR=12]
//
// Without WORLD: the single areas.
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
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/rails.dart';

import '../test/support/exports.dart';
import 'shots.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _world = String.fromEnvironment('WORLD');
const _hour = String.fromEnvironment('HOUR', defaultValue: '12');
const _w = 960, _h = 540;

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
    await GpuRenderer.prepare();
    r = GpuRenderer();
  });

  /// [s]'s car thrown at [rail] (its file standing at [at]) at [kmh],
  /// [angle] degrees to it: pictures of it before, in and after it.
  Future<void> crash(
    DriveSession s,
    RailSection rail,
    Vec3 at,
    double kmh,
    double angle,
    String name,
    List<(ui.Image, String)> shots,
  ) async {
    final along = (rail.to - rail.from).normalized();
    final a = angle * math.pi / 180;
    final way = (along * math.cos(a) - rail.front * math.sin(a)).normalized();
    final met = at + (rail.from + rail.to) / 2;
    final from = met - way * (5 / math.sin(a));
    s.car.placeOn(
      s.place.ground,
      from.x,
      from.z,
      math.atan2(way.x, way.z),
      below: met.y + 1.5,
    );
    s.car.velocity = way * (kmh / 3.6);
    s.camera.snap();
    s.advance(1e-4, CarControls.none);
    final side = lookAt(
      met + rail.front * 7 + along * 7 + const Vec3(0, 3.2, 0),
      met + const Vec3(0, 0.3, 0),
      fov: 50,
    );
    Future<void> take(String what, Camera? from) async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      shots.add((
        await shoot(s, r, width: _w, height: _h, from: from),
        '$name: $what, ${s.car.speedKmh.abs().round()} km/h',
      ));
    }

    runUntil(s, () => !rail.stops, (_) => CarControls.none, most: 2);
    run(s, 0.08, (_) => CarControls.none);
    await take('through (${rail.state.name})', null);
    run(s, 0.12, (_) => CarControls.none);
    await take('from the side', side);
    run(s, 0.6, (_) => CarControls.none);
    await take('after', side);
  }

  test('rails break', () async {
    final shots = <(ui.Image, String)>[];
    if (_world.isEmpty) {
      for (final (id, kind, car, kmh, angle) in [
        ('town_streets', 'guardrail', 'car_hotHatch', 45.0, 60.0),
        ('town_streets', 'guardrail', 'car_roadster', 90.0, 50.0),
        ('interchange', 'parapet', 'car_keiTruck', 80.0, 60.0),
        ('track_circuit', 'concrete', 'car_tallWagon', 100.0, 70.0),
        ('track_circuit', 'fence', 'car_kei4x4', 50.0, 60.0),
      ]) {
        final s = await session(id, car);
        final all = s.area.area.rails.where((x) => x.kind.name == kind);
        final rail = all.firstWhere(
          (x) => x.open && x.previous != null && x.next != null,
        );
        await crash(s, rail, Vec3.zero, kmh, angle, '$id, $kind', shots);
      }
    } else {
      final w = tiledWorlds.firstWhere((w) => w.id == _world);
      final place = await WorldPlace.open(
        FolderSource('$exportsFolder/${w.folder}'),
        w.mapFile,
        gpu: true,
        hour: double.parse(_hour),
        startX: w.startX,
        startZ: w.startZ,
        heading: w.heading,
      );
      place.streamer.clock.hoursPerSecond = 0;
      final s = DriveSession.inPlace(
        place,
        await CarView.build(
          await prepareCar(('car_roadster', exportBytes('car_roadster'))),
        ),
        smoke: await smokeKit(),
      );
      final line = s.track!.racingLine;
      for (final (n, share) in const [0.1, 0.3, 0.5, 0.7].indexed) {
        final p = line[(line.length * share).round()];
        await place.streamer.settle(p.x, p.z);
        // The nearest one that opens onto a drop.
        RailSection? best;
        var at = Vec3.zero, far = double.infinity;
        for (final t in place.streamer.world.tiles) {
          for (final x in t.area.rails) {
            final d = (x.from + t.offset - p).length;
            if (x.open && x.next != null && x.previous != null && d < far) {
              (best, at, far) = (x, t.offset, d);
            }
          }
        }
        for (var k = 0; k < 2; k++) {
          (await shoot(s, r, width: 160, height: 90)).dispose();
        }
        await crash(
          s,
          best!,
          at,
          [60.0, 90.0, 75.0, 110.0][n],
          50,
          '${w.name}, ${best.kind.name}, ${best.drop.round()} m down',
          shots,
        );
      }
      place.leave();
    }
    await sheet(
      '$_out/rails${_world.isEmpty ? '' : '_${_world}_$_hour'}.png',
      shots,
      across: 3,
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
