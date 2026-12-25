// Poster 13: a silver coupe with blue stripes; one main picture and three close-ups.
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = '../out/p13';
double _e(String k, double d) => double.tryParse(Platform.environment[k] ?? '') ?? d;

final _car = CarKit.repair(
  CarDesign(
    name: 'Silver stripes',
    parts: {
      'body': Platform.environment['BODY'] ?? 'retroCoupe',
      'livery': Platform.environment['LIVERY'] ?? 'twinStripes',
      'paintFinish': 'metallic',
      'headlights': Platform.environment['LAMPS'] ?? 'rect',
      'bumperF': 'aero',
      'skirts': 'aero',
      'bonnet': 'stock',
      'wing': 'gtLow',
      'rim': 'spoke6',
      'rimFinish': 'chrome',
      'ride': 'lowered',
      'overfenders': 'bubble',
      'tyreWidth': '205',
      'offset': 'out20',
      'underglow': Platform.environment['GLOW'] ?? 'full',
      'wear': 'showroom',
      'twoTone': 'mono',
    },
    colors: {'paint': 0xFFC4C9D2, 'paint2': 0xFFC4C9D2, 'livery1': 0xFF1E46D8, 'livery2': 0xFF1E46D8, 'livery3': 0xFF1E46D8, 'rim': 0xFFD8DCE2, 'glow': 0xFF2A5CFF, 'accent': 0xFF1E46D8},
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 13 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    print('PARTS ${_car.parts['livery']} ${_car.parts['headlights']} PROBLEMS ${CarKit.validate(_car)}');
    final carModel = buildCarJob(_car.toJson());
    final car = await instantiateCar(carModel);
    car.pose = const CarPose({}, CarLights(beam: Beam.low));
    final b = carModel.bounds;
    final fy = carModel.shots['front']!.yaw;
    final f = Vector3(math.sin(fy), 0, math.cos(fy));
    final r = Vector3(-f.z, 0, f.x);
    final mid = Vector3((b[0] + b[3]) / 2, 0, (b[2] + b[5]) / 2);
    double ext(Vector3 a) => [
      for (final x in [b[0], b[3]])
        for (final z in [b[2], b[5]]) (Vector3(x, 0, z) - mid).dot(a).abs(),
    ].reduce(math.max);
    final hl = ext(f), hw = ext(r);
    final render = look.render.copyWith(fog: false, lowRes: 800, drawDistance: 120);
    // name, target (along, across, up), camera yaw from the nose, distance, height, fov, size
    final shots = <(String, double, double, double, double, double, double, double, int, int)>[
      ('main', 0.1, 0, 0.5, 30, 5.0, 0.15, 36, 1800, 1100),
      ('lamp', 0.95, 0.7, 0.62, 30, 1.25, 0.2, 42, 900, 1500),
      ('wheel', 0.62, 1.0, 0.32, 62, 1.15, 0.1, 42, 900, 1500),
      ('tail', -0.95, 0.6, 0.7, 152, 1.6, 0.35, 42, 900, 1500),
    ];
    for (final (name, al, ac, ty, yaw, dist, up, fov, w, h) in shots) {
      final ca = yaw * math.pi / 180;
      final target = mid + f * (hl * al) + r * (hw * ac) + Vector3(0, ty, 0);
      final off = (f * math.cos(ca) + r * math.sin(ca)) * dist + Vector3(0, up, 0);
      final cam = Camera(fov: fov, near: 0.1)
        ..position = target + off
        ..yaw = math.atan2(off.x, off.z)
        ..pitch = -math.asin(off.y / off.length);
      final s = Scene(sky: 0x00000000, ambient: 0xFFB8B6B4, sunDirection: Vector3(0.35, -0.75, -0.55), sunColor: 0xFF5E5A52, fogNear: 80, fogFar: 120);
      s.root.add(car.root);
      final img = await renderPicture(GpuRenderer(), s, cam, render, w, h);
      File('$_out/$name.png').writeAsBytesSync(await pngOf(img));
      s.root.children.remove(car.root);
    }
  }, timeout: const Timeout(Duration(minutes: 25)));
}
