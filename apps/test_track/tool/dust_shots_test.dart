// Pictures of what the wheels throw up: dirt and dust on the rally by day
// and by night, grass beside a mountain road, and sand, gravel and snow on
// a road sample laid on them (none of the tracks has snow).
//
//   flutter test --no-test-assets tool/dust_shots_test.dart \
//     --enable-impeller --enable-flutter-gpu --dart-define=OUT=<folder>
//     [--dart-define=SHOTS=rally,grass,grounds]
//
// The rally's and Ridge run's folders must be exported first.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:test_track/src/exports/asset_catalog.dart';
import 'package:test_track/src/exports/glb.dart' show Json;
import 'package:test_track/src/exports/world_source.dart';
import 'package:test_track/src/game/drive_session.dart';
import 'package:test_track/src/game/world_place.dart';
import 'package:test_track/src/scene/area_view.dart';
import 'package:test_track/src/scene/car_view.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';

import '../test/support/exports.dart';
import 'shots.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _shots = String.fromEnvironment(
  'SHOTS',
  defaultValue: 'rally,grass,grounds',
);
const _w = 1024, _h = 576;

Future<DriveSession> _track(String id, String car, double hour) async {
  final w = tiledWorlds.firstWhere((w) => w.id == id);
  final place = await WorldPlace.open(
    FolderSource('$exportsFolder/${w.folder}'),
    w.mapFile,
    gpu: true,
    hour: hour,
  );
  place.streamer.clock.hoursPerSecond = 0;
  return DriveSession.inPlace(
    place,
    await CarView.build(await prepareCar((car, exportBytes(car)))),
    smoke: await smokeKit(),
  );
}

/// The kit's road sample's land alone, of [floor].
Future<DriveSession> _onGround(String floor, String car) async {
  final design = RoomDesign.fromJson(
    {...roadSample.toJson(), 'floor': floor}
      ..remove('streets')
      ..remove('objects'),
  )!;
  final glb = exportRoomGlb(design, look: FacetLook.clean);
  final beside = roomSkidCompanions(glb);
  final p = await prepareArea((floor, glb));
  final sets = (p.area.extras['skidMarks']! as Json)['sets']! as Json;
  return DriveSession(
    await AreaView.build(p, <String, Uint8List>{
      for (final s in sets.entries)
        if (beside[(s.value! as Json)['suffix']] case final Uint8List b)
          s.key: b,
    }),
    await CarView.build(await prepareCar((car, exportBytes(car)))),
    smoke: await smokeKit(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Renderer r;
  final shots = <(ui.Image, String)>[];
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

  Future<void> shot(DriveSession s, String what, {Camera? from}) async {
    // (Twice: what is new goes to the card with the first.)
    (await shoot(s, r, width: _w, height: _h, from: from)).dispose();
    final image = await shoot(s, r, width: _w, height: _h, from: from);
    final thrown = [
      for (var i = 0; i < 4; i++)
        if (s.smoke!.sprayOf(i) case (final g, final k)) '$g $k' else '-',
    ];
    shots.add((
      image,
      '$what, ${(s.car.velocity.length * 3.6).round()} km/h '
          '(wheels: ${thrown.join(', ')}; ${s.smoke!.cards} cards)',
    ));
  }

  /// The car at ([x], [z]) facing [yaw] at [kmh], then [held] for a while.
  Future<void> put(
    DriveSession s,
    Vec3 at,
    double yaw,
    double kmh,
    CarControls held, {
    double seconds = 1.6,
    List<Vec3>? line,
  }) async {
    final place = s.place;
    if (place is WorldPlace) await place.streamer.settle(at.x, at.z);
    s.car.placeOn(place.ground, at.x, at.z, yaw, below: at.y + 0.8);
    for (var k = 0; k < 60; k++) {
      s.sim.step();
    }
    s.car.velocity = s.car.forward * (kmh / 3.6);
    s.camera.snap();
    final d = line == null ? null : (along(line, kmh / 3.6)..index = 0);
    run(
      s,
      seconds,
      (t) => d == null || held.handbrake > 0 && t > seconds - 0.9
          ? held
          : d.drive(s.car),
    );
    if (place is WorldPlace) {
      final o = s.car.origin;
      await place.streamer.settle(o.x, o.z);
      (await shoot(s, r, width: 160, height: 90)).dispose();
    }
  }

  /// A place near one of [near] with 20 m of open land ahead, off any
  /// road, and the way to face.
  Future<(Vec3, double)> clear(DriveSession s, List<Vec3> near) async {
    final under = GroundHit(), wall = WallHit();
    for (final n in near) {
      if (s.place case final WorldPlace p) await p.streamer.settle(n.x, n.z);
      for (var k = 0; k < 48; k++) {
        final yaw = k % 16 * math.pi / 8, off = 6.0 + k ~/ 16 * 5;
        final way = Vec3(math.sin(yaw), 0, math.cos(yaw));
        final a = n + Vec3(way.z, 0, -way.x) * off;
        var open = true;
        var y = n.y + 3;
        for (var d = -3.0; open && d < 20; d += 1) {
          final p = a + way * d;
          open =
              s.place.ground.surfaceBelow(p.x, p.z, y, under) &&
              !under.surface.road &&
              under.surface.kind != SurfaceKind.hard &&
              under.ny > 0.92 &&
              !s.place.ground.deepestWall(
                p.x,
                p.z,
                p.x,
                p.z,
                1.6,
                under.y + 0.3,
                under.y + 1.5,
                0,
                0, //
                wall,
              );
          y = under.y + 1.5;
        }
        if (open) return (a, yaw);
      }
    }
    throw StateError('no open land');
  }

  test('dust', () async {
    final asked = _shots.split(',');
    if (asked.contains('rally')) {
      for (final (hour, name) in [(12.0, 'day'), (22.0, 'night')]) {
        final s = await _track('rally', 'car_kei4x4', hour);
        final line = s.track!.centreLine;
        for (final (at, kmh, held, what) in [
          (240, 25.0, CarControls.none, 'slowly'),
          (240, 85.0, CarControls.none, 'fast'),
          (
            240,
            75.0,
            const CarControls(throttle: 1, steer: 0.7, handbrake: 1),
            'drifting',
          ),
        ]) {
          final a = line[at], b = line[at + 1];
          await put(
            s,
            a,
            math.atan2(b.x - a.x, b.z - a.z),
            kmh,
            held,
            seconds: 2,
            line: line.sublist(at),
          );
          await shot(s, 'Dust rally, $name, $what');
          if (what == 'fast') {
            await shot(
              s,
              'The same from beside',
              from: beside(s, round: -55, far: 9, up: 2.2, fov: 48),
            );
          }
        }
        s.place.leave();
      }
    }
    if (asked.contains('grass')) {
      final s = await _track('ridge_run', 'car_retroCoupe', 12);
      final (a, yaw) = await clear(s, [
        for (final (i, p) in s.track!.centreLine.indexed)
          if (i % 20 == 0) p,
      ]);
      await put(s, a, yaw, 60, const CarControls(throttle: 1), seconds: 1);
      await shot(s, 'Ridge run, on the grass');
      await shot(
        s,
        'The same from beside',
        from: beside(s, round: 60, far: 10, up: 2, fov: 44),
      );
      s.place.leave();
    }
    if (asked.contains('grounds')) {
      for (final (floor, name) in [
        ('phSand', 'Sand'),
        ('phGravel', 'Gravel'),
        ('snowFresh', 'Snow'),
      ]) {
        final s = await _onGround(floor, 'car_kei4x4');
        final far = s.area.area.boundsMax;
        await put(
          s,
          Vec3(0, 0, -far.z * 0.6),
          0,
          60,
          const CarControls(throttle: 1),
          seconds: 1,
        );
        await shot(s, '$name (a sample laid on it)');
        await shot(
          s,
          'The same from beside',
          from: beside(s, round: 60, far: 10, up: 2, fov: 44),
        );
      }
    }
    await sheet('$_out/dust.png', shots, title: 'What the wheels throw up');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
