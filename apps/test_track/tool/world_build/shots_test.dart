// Pictures of the tracks being driven: the exported areas in the game's
// own session, camera and clean look.
//
//   flutter test tool/world_build/shots_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=EXPORTS=<build_test's OUT> \
//     --dart-define=OUT=<folder> [--dart-define=TRACKS=..]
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
import 'package:test_track/src/scene/area_view.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/vec.dart';

import '../../test/support/exports.dart';
import '../shots.dart';
import 'race_driver.dart';
import 'race_tracks.dart';
import 'to_design.dart';

const _exports = String.fromEnvironment('EXPORTS');
const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _only = String.fromEnvironment('TRACKS');

Future<DriveSession> _session(String id, String car) async {
  final skids = <String, Uint8List>{
    for (final f in Directory(_exports).listSync().whereType<File>())
      if (f.uri.pathSegments.last case final n
          when n.startsWith('$id.skid_') && !n.contains('blood'))
        n.substring(id.length + 6, n.length - 4): f.readAsBytesSync(),
  };
  final p = await prepareArea((
    id,
    File('$_exports/$id.glb').readAsBytesSync(),
  ));
  final v = await prepareCar((car, exportBytes(car)));
  return DriveSession(
    await AreaView.build(p, skids),
    await CarView.build(v),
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

  for (final (make, car) in [
    (switchback, 'car_hotHatch'),
    (ridgeRun, 'car_roadster'),
  ]) {
    final t = make();
    if (_only.isNotEmpty && !_only.split(',').contains(t.id)) continue;
    test(t.id, () async {
      final b = buildTrack(t, things: false);
      final road = b.points(1);
      final line = RaceLine(road, t.width / 2 - 2.2, loop: t.line.closed);
      final shots = <(ui.Image, String)>[];
      final clock = Stopwatch()..start();
      const w = 1280, h = 720;
      Future<void> driven() async {
        final s = await _session(t.id, car);
        // ignore: avoid_print
        print(
          '${s.area.triangles} triangles, ready in ${clock.elapsed.inSeconds} s',
        );
        startOn(s, line.points, 0, 6);
        final d = RaceDriver(line, s.car);
        final views = [...t.views]..sort((a, b) => a.$1.compareTo(b.$1));
        for (final (at, what) in views) {
          for (var n = 0; n < 60 * 200 && line.s[d.index] < at; n++) {
            s.advance(1 / 60, d.drive(s.car, 1 / 60));
          }
          final v = s.car.speedKmh.abs().round();
          shots.add((
            await shoot(s, r, width: w, height: h),
            '$what   (${at.round()} m, $v km/h${s.car.drifting ? ', sliding ${(s.car.slideAngle.abs() * 57.3).round()} deg' : ''}'
                '${s.car.airborne ? ', in the air' : ''})',
          ));
        }
        // (Let go before the next area is loaded: they are big.)
        s.area.dispose();
      }

      await driven();
      // Going over the edge, from the area without its rails.
      final open = await _session('${t.id}_open', car);
      final (from, speed) = t.fall;
      final i = line.s.indexWhere((v) => v >= from);
      startOn(open, line.points, i, speed);
      final way = open.car.velocity.normalized();
      final low = t.fallRight ? 1.0 : -1.0;
      final a = 42 * math.pi / 180;
      open.car.velocity =
          (way * math.cos(a) +
              Vec3(-way.z * low, 0, way.x * low) * math.sin(a)) *
          speed;
      open.car.placeOn(
        open.world,
        line.points[i].x,
        line.points[i].z,
        math.atan2(open.car.velocity.x, open.car.velocity.z),
        below: line.points[i].y + 1,
      );
      final go = Vec3(
        math.sin(open.car.yaw) * speed,
        0,
        math.cos(open.car.yaw) * speed,
      );
      open.car.velocity = go;
      open.camera.snap();
      for (var n = 0; n < 200 && open.car.airTime < t.fallTime; n++) {
        open.advance(1 / 60, const CarControls(throttle: 1));
      }
      shots.add((
        await shoot(open, r, width: w, height: h),
        'Over the edge at ${from.round()} m: the road below',
      ));
      // From above and to one side.
      final hi = Vec3(b.design.widthM / 2, 40, b.design.depthM / 2);
      final lo = Vec3(-hi.x, 0, -hi.z);
      final mid = Vec3(0, b.points(1)[b.points(1).length ~/ 2].y, 0);
      final size = math.max((hi.x - lo.x) * 0.72, hi.z - lo.z);
      final eye = mid + Vec3(-size * 0.25, size * 0.56, size * 0.86);
      final look = lookAt(eye, mid + Vec3(0, 0, size * 0.13), fov: 44);
      open.seenFrom(look, w / h);
      open.scene
        ..fogNear = 1e5
        ..fogFar = 1e6
        ..sky = 0xFFDCEAF0
        ..skyHorizon = null;
      final wide = b.design.widthM / 2 + 5, deep = b.design.depthM / 2 + 5;
      final top = road.fold(0.0, (m, p) => math.max(m, p.y)) + 60;
      // (Without the sun and the clouds between.)
      for (final n in open.area.root.children) {
        final p = n.mesh?.positions;
        if (p == null) continue;
        for (var k = 0; k < p.length; k += 3) {
          if (p[k].abs() > wide || p[k + 2].abs() > deep || p[k + 1] > top) {
            n.visible = false;
            break;
          }
        }
      }
      shots.add((
        await r.renderImage(
          open.scene,
          look,
          open.options.copyWith(drawDistance: 4000),
          width: w,
          height: h,
        ),
        'From above: ${t.line.length.round()} m',
      ));
      await sheet(
        '$_out/${t.id}.png',
        shots,
        title: '${t.name}, the exported area driven at race pace',
      );
    }, timeout: const Timeout(Duration(minutes: 30)));
  }

  // As the app shows them: from their tiled folders, through its loader.
  test(
    'app',
    () async {
      final shots = <(ui.Image, String)>[];
      for (final (make, stops) in [
        (switchback, [440.0, 1108.0]),
        (ridgeRun, [430.0, 1440.0]),
      ]) {
        final t = make();
        final w = tiledWorlds.firstWhere((w) => w.id == t.id);
        final place = await WorldPlace.open(
          FolderSource('$exportsFolder/${w.folder}'),
          w.mapFile,
          gpu: true,
          startX: w.startX,
          startZ: w.startZ,
          heading: w.heading,
        );
        final s = DriveSession.inPlace(
          place,
          await CarView.build(
            await prepareCar(('car_hotHatch', exportBytes('car_hotHatch'))),
          ),
          smoke: await smokeKit(),
        );
        final line = RaceLine(
          buildTrack(t, things: false).points(1),
          t.width / 2 - 2.2,
          loop: t.line.closed,
        );
        final d = RaceDriver(line, s.car);
        for (final at in stops) {
          while (line.s[d.index] < at) {
            s.advance(1 / 60, d.drive(s.car, 1 / 60));
            // (Drawn small every few frames: the loader's new meshes go to the
            // card as they are drawn.)
            if (s.sim.tick % 24 < 2) {
              (await shoot(s, r, width: 160, height: 90)).dispose();
            }
            await Future<void>.delayed(const Duration(milliseconds: 4));
          }
          shots.add((
            await shoot(s, r, width: 1280, height: 720),
            '${w.name} in the app, ${at.round()} m',
          ));
        }
        place.leave();
      }
      await sheet('$_out/in_app.png', shots);
    },
    skip: _only != 'app',
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
