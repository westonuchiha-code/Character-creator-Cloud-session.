// Poster 7: a two-tone van on a mountain road, two people in the front seats.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

double _env(String k, double d) =>
    double.tryParse(Platform.environment[k] ?? '') ?? d;
final _out = Platform.environment['OUTDIR'] ?? '../out/p7';

final _car = CarKit.repair(
  CarDesign(
    name: 'Van',
    parts: {
      'body': Platform.environment['BODY'] ?? 'keiVan',
      'drive': 'lhd',
      'headlights': 'rect',
      'twoTone': Platform.environment['TWO'] ?? 'sills',
      'trimStyle': 'chrome',
      'livery': 'none',
      'wing': 'none',
    },
    colors: {
      'paint': 0xFFD9C3A0,
      'paint2': 0xFF8E7A62,
      'rim': 0xFFE8E6E0,
      'seat': 0xFF7A6A58,
      'interior': 0xFF6A5C4C,
    },
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 7 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    print('CARPARTS ${_car.parts}');
    print('PROBLEMS ${CarKit.validate(_car)}');
    final carModel = buildCarJob(_car.toJson());
    final car = await instantiateCar(carModel);
    car.pose = CarPose.shut;
    final names = (Platform.environment['WHO'] ?? 'Root,Ginger').split(',');
    final seats = [
      carModel.driverSeat,
      carModel.seats.firstWhere((s) => !s.driver),
    ];
    for (var i = 0; i < 2; i++) {
      final d = castDesigns.firstWhere((x) => x.name == names[i]);
      final c = await instantiateFacet(buildModelJob((d.toJson(), look.index)));
      final pose = seatCharacter(c, car, seats[i]);
      print('SEATED ${names[i]} $pose');
    }
    final b = carModel.bounds;
    final fy = carModel.shots['front']!.yaw;
    final f = Vector3(math.sin(fy), 0, math.cos(fy));
    final r = Vector3(-f.z, 0, f.x);
    final mid = Vector3((b[0] + b[3]) / 2, 0, (b[2] + b[5]) / 2);
    final ca = _env('YAW', 30) * math.pi / 180;
    final dist = _env('DIST', 7.4), up = _env('UP', 0.9);
    final target = mid + f * _env('TF', 0.2) + Vector3(0, _env('TY', 0.85), 0);
    final off =
        (f * math.cos(ca) + r * math.sin(ca)) * dist + Vector3(0, up, 0);
    final cam = Camera(fov: _env('FOV', 30), near: 0.1)
      ..position = target + off
      ..yaw = math.atan2(off.x, off.z)
      ..pitch = -math.asin((off.y) / off.length);
    final w = _env('W', 1800).round(), h = _env('H', 1400).round();
    final render = look.render.copyWith(
      fog: false,
      lowRes: _env('LINES', 600).round(),
      drawDistance: 120,
    );
    final s = Scene(
      sky: 0x00000000,
      ambient: 0xFFB8B2A6,
      sunDirection: Vector3(0.35, -0.75, -0.55),
      sunColor: 0xFF6E6250,
      fogNear: 80,
      fogFar: 120,
    );
    s.root.add(car.root);
    final img = await renderPicture(GpuRenderer(), s, cam, render, w, h);
    File('$_out/both.png').writeAsBytesSync(await pngOf(img));
    List<double>? px(Vector3 p) {
      final q = cam.view.transformed3(p);
      if (q.z > -cam.near) return null;
      final t = math.tan(cam.fov * math.pi / 360);
      return [w / 2 + q.x / -q.z / t * h / 2, h / 2 - q.y / -q.z / t * h / 2];
    }
    double ext(Vector3 a) => [
      for (final x in [b[0], b[3]])
        for (final z in [b[2], b[5]]) (Vector3(x, 0, z) - mid).dot(a).abs(),
    ].reduce(math.max);
    final hl = ext(f), hw = ext(r);
    final away = Vector3(-off.x, 0, -off.z).normalized();
    final side = Vector3(-away.z, 0, away.x);
    File('$_out/marks.json').writeAsStringSync(
      jsonEncode({
        'foot': [
          for (final (a, s) in [(1, 1), (1, -1), (-1, -1), (-1, 1)])
            px(mid + f * (hl * a) + r * (hw * s)),
        ],
        'kerb': [px(mid + away * 4.5 - side * 30), px(mid + away * 4.5 + side * 30)],
        'railTop': [px(mid + away * 4.5 - side * 30 + Vector3(0, 1.0, 0)), px(mid + away * 4.5 + side * 30 + Vector3(0, 1.0, 0))],
        'horizon': px(mid + away * 5000),
      }),
    );
  });
}
