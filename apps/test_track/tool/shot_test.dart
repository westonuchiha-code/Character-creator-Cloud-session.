// Pictures of the test circuit, for review: the car on the grid, two
// moments of a lap driven by the test autopilot (the front wheels
// steered), and the whole circuit from above. Classic renderer, or the
// GPU one when Flutter GPU is on:
//
//   flutter test tool/shot_test.dart --dart-define=OUT=<folder> \
//     [--dart-define=CAR=<body id>] [--enable-impeller --enable-flutter-gpu]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/chase.dart';
import 'package:test_track/src/driving.dart';
import 'package:test_track/src/race_car.dart';
import 'package:test_track/src/track.dart';
import 'package:test_track/src/track_scene.dart';

import '../test/autopilot.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const carId = String.fromEnvironment('CAR');
  TestWidgetsFlutterBinding.ensureInitialized();
  test('test track shots', () async {
    final gpuOn = await GpuRenderer.prepare();
    final Renderer r = gpuOn ? GpuRenderer() : Renderer();
    final t = Track.circuit();
    final ts = await TrackScene.build(t);
    final design = CarKit.presets.firstWhere(
      (d) => carId.isEmpty || d.body == carId,
    );
    final car = await loadRaceCar(design, inline: true);
    ts.scene.root.add(car.car.root);
    final rig = ChaseRig();
    const w = 640, h = 480;
    final options = RenderOptions.clean.copyWith(drawDistance: 150);

    final (x, z) = t.at(-8);
    final s = DriveState(x: x, z: z, heading: t.heading(t.locate(x, z).index));
    void place(double dt) {
      car.car.root
        ..position = Vector3(s.x, ts.groundY(t.locate(s.x, s.z).offset), s.z)
        ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), s.heading);
      car.car.roll(s.roll);
      car.car.steer(s.steer);
      rig.follow(s, dt);
      ts.follow(s.x, s.z);
    }

    Future<ui.Image> shot(Camera cam) async {
      final rec = ui.PictureRecorder();
      r.paint(
        ui.Canvas(rec),
        const ui.Size(w * 1.0, h * 1.0),
        ts.scene,
        cam,
        options,
      );
      final pic = rec.endRecording();
      final img = await pic.toImage(w, h);
      pic.dispose();
      return img;
    }

    final shots = <ui.Image>[];
    place(0);
    shots.add(await shot(rig.camera));
    // Round the lap: a moment in the first bend and one in the hairpin.
    const dt = 1 / 60;
    var steered = 0.0, steeredAt = 0.0;
    var taken = 0;
    for (var i = 0; i < 60 * 60 && taken < 2; i++) {
      final input = autopilot(t, s);
      final spot = t.locate(s.x, s.z);
      s.step(dt, input, car.handling, onRoad: t.onRoad(spot.offset));
      place(dt);
      if (s.steer.abs() > steered) {
        steered = s.steer.abs();
        steeredAt = spot.distance;
      }
      final mark = taken == 0 ? 205.0 : 330.0;
      if (spot.distance > mark && spot.distance < mark + 50) {
        shots.add(await shot(rig.camera));
        taken++;
      }
    }
    // Standing, full lock to the left: the front right wheel close up.
    s.speed = 0;
    for (var i = 0; i < 60; i++) {
      s.step(dt, const DriveInput(steer: -1), car.handling);
    }
    place(0);
    shots.add(await shot(_carShot(car, s, 'wheel')));
    // ignore: avoid_print
    print(
      'most steer ${steered.toStringAsFixed(2)} rad at ${steeredAt.round()} m',
    );
    // From above, the whole circuit (fog off for it).
    final (a, b, c, d) = t.bounds;
    final mid = Vector3((a + c) / 2, 0, (b + d) / 2);
    final top = Camera(fov: 50, pitch: -1.2, yaw: 0, near: 1)
      ..position = mid + Vector3(0, 290, 110);
    ts.follow(mid.x, mid.z);
    final fogFar = ts.scene.fogFar, fogNear = ts.scene.fogNear;
    ts.scene
      ..fogNear = 900
      ..fogFar = 1000;
    final rTop = Renderer();
    final rec = ui.PictureRecorder();
    rTop.paint(
      ui.Canvas(rec),
      const ui.Size(w * 1.0, h * 1.0),
      ts.scene,
      top,
      const RenderOptions(drawDistance: 1000, lowRes: 480),
    );
    shots.add(await rec.endRecording().toImage(w, h));
    ts.scene
      ..fogNear = fogNear
      ..fogFar = fogFar;

    // Another body on the grid.
    final other = await loadRaceCar(
      CarKit.presets.firstWhere((d) => d.body != design.body),
      inline: true,
    );
    ts.scene.root.children.remove(car.car.root);
    ts.scene.root.add(other.car.root);
    final g = DriveState(
      x: x,
      z: z,
      heading: t.heading(t.locate(x, z).index),
      steer: 0.2,
    );
    other.car.root
      ..position = Vector3(g.x, 0, g.z)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), g.heading);
    other.car.steer(g.steer);
    ts.follow(g.x, g.z);
    shots.add(await shot(_carShot(other, g, 'full')));

    // 3 x 2.
    final sheet = ui.PictureRecorder();
    final cv = ui.Canvas(sheet);
    for (var i = 0; i < shots.length; i++) {
      cv.drawImage(
        shots[i],
        ui.Offset((i % 3) * (w + 6.0), (i ~/ 3) * (h + 6.0)),
        ui.Paint(),
      );
    }
    final img = await sheet.endRecording().toImage(w * 3 + 12, h * 2 + 6);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    final name =
        'test_track_${gpuOn ? 'gpu' : 'classic'}'
        '${carId.isEmpty ? '' : '_$carId'}.png';
    File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('$out/$name (${gpuOn ? 'GPU' : 'Classic'} renderer)');
    expect(shots.length, 6);
    expect(math.max(steered, 0.05), greaterThan(0.05));
  }, timeout: const Timeout(Duration(minutes: 5)));
}

/// [car]'s camera shot [name] (car_kit's, in car space) where the car
/// stands at [s].
Camera _carShot(RaceCar car, DriveState s, String name) {
  final cam = car.car.model.shots[name]!.camera(fov: 34);
  final p = cam.position;
  final c = math.cos(s.heading), n = math.sin(s.heading);
  cam
    ..position = Vector3(s.x + p.x * c + p.z * n, p.y, s.z - p.x * n + p.z * c)
    ..yaw += s.heading;
  return cam;
}
