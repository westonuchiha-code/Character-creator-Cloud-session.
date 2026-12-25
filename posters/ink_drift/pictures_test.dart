// Poster 14: a two-tone hatch drifting round a mountain bend with tyre smoke, seen from above and behind.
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
import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode;

double _env(String k, double d) =>
    double.tryParse(Platform.environment[k] ?? '') ?? d;
final _out = Platform.environment['OUTDIR'] ?? '../out/p14';

final _car = CarKit.repair(
  CarDesign(
    name: 'Two-tone hatch',
    parts: {
      'body': Platform.environment['BODY'] ?? 'hotHatch',
      'rim': 'rally8',
      'wing': Platform.environment['WING'] ?? 'ducktail',
      'twoTone': Platform.environment['TWOTONE'] ?? 'sills',
      'ride': 'lowered',
      'wear': 'showroom',
      'livery': 'none',
    },
    colors: {'paint': 0xFFF2F2F0, 'paint2': 0xFF1A1A1E, 'rim': 0xFF2A2A30},
  ),
);

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.name == 'Lima');
  final d = base.copyWith(
    name: 'Window',
    hair: Platform.environment['HAIR'] ?? 'longWaves',
    top: 'top_crop_tank',
    bottom: 'shorts_short',
    shoes: 'shoe_sneaker_white_chunky',
    accessories: const {},
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFF6D8BC,
      ColorChannel.hair: 0xFFB8322E,
      ColorChannel.hairShade: 0xFF7A1C1E,
      ColorChannel.hairLight: 0xFFE2604A,
      ColorChannel.eye: 0xFFB8862A,
      ColorChannel.top: 0xFF17171C,
      ColorChannel.accent: 0xFF17171C,
      ColorChannel.trim: 0xFF17171C,
      ColorChannel.bottom: 0xFF2A2A30,
    },
  );
  final j = d.toJson()..remove('clear')..remove('outer')..remove('socks');
  return CharacterDesign.fromJson(j);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 14 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    print('CARPARTS ${_car.parts} ${_car.damage}');
    print('PROBLEMS ${CarKit.validate(_car)}');
    final carModel = buildCarJob(_car.toJson());
    final car = await instantiateCar(carModel);
    car.pose = const CarPose({}, CarLights(beam: Beam.low));
    car.pose = const CarPose({}, CarLights(beam: Beam.low, brake: true));
    car.steer(_env('STEER', 20) * math.pi / 180);
    final d = castDesigns.firstWhere((x) => x.name == 'Root');
    final c = await instantiateFacet(buildModelJob((d.toJson(), look.index)));
    seatCharacter(c, car, carModel.driverSeat);
    // The set, and the car stood in it.
    final sets = {'town': townEdgeSample, 'streets': townStreetsSample, 'road': roadSample, 'forest': forestSample, 'industrial': industrialSample, 'interchange': interchangeSample};
    final set = sets[Platform.environment['SET'] ?? 'forest']!;
    final view = await instantiateRoom(buildRoomModel(set));
    final s = roomScene()..fogNear = 4000..fogFar = 5000;
    if (set.outdoor) roomSkyOn(s, set);
    s.root.add(view.root);
    view.light(s);
    final net = streetNetOf(set);
    final along = _env('S', 80);
    final (rx, rz, _, _) = net.frameAt(0, along);
    final (rx2, rz2, _, _) = net.frameAt(0, along + 1);
    final way = _env('WAY', 1);
    final dx = (rx2 - rx) * way, dz = (rz2 - rz) * way;
    final ha = math.atan2(-dz, dx) + _env('DRIFT', 0) * math.pi / 180;
    final lane = _env('LANE', 1.6);
    final cx = rx + dz * lane, cz = rz - dx * lane;
    print('ROAD $rx $rz dir $dx $dz length ${net.length(0)}');
    Vector3 turn(Vector3 v) => Vector3(v.x * math.cos(ha) + v.z * math.sin(ha), v.y, -v.x * math.sin(ha) + v.z * math.cos(ha));
    final at = Vector3(cx, groundHeight(set, cx, cz), cz);
    // The car sits on the road's slope: the ground under its four corners sets its tilt and height.
    {
      final fw = turn(Vector3(1, 0, 0)), sd = turn(Vector3(0, 0, 1));
      double g(double a, double b) => groundHeight(set, cx + fw.x * a + sd.x * b, cz + fw.z * a + sd.z * b);
      const a = 1.2, b = 0.65;
      final hf = (g(a, b) + g(a, -b)) / 2, hb = (g(-a, b) + g(-a, -b)) / 2;
      final hl = (g(a, b) + g(-a, b)) / 2, hr = (g(a, -b) + g(-a, -b)) / 2;
      final slopeF = (hf - hb) / (2 * a), slopeS = (hl - hr) / (2 * b);
      final n = (Vector3(0, 1, 0) - fw * slopeF - sd * slopeS).normalized();
      final axis = Vector3(0, 1, 0).cross(n);
      final ang = math.asin(axis.length.clamp(0.0, 1.0));
      final tilt = axis.length < 1e-6 ? Quaternion.identity() : Quaternion.axisAngle(axis.normalized(), ang);
      car.root.rotation = tilt * Quaternion.axisAngle(Vector3(0, 1, 0), ha);
      final top = [g(a, b), g(a, -b), g(-a, b), g(-a, -b)];
      final mean = top.reduce((x, y) => x + y) / 4;
      final bump = [g(a, b) - (mean + slopeF * a + slopeS * b), g(a, -b) - (mean + slopeF * a - slopeS * b), g(-a, b) - (mean - slopeF * a + slopeS * b), g(-a, -b) - (mean - slopeF * a - slopeS * b)].reduce(math.max);
      car.root.position = Vector3(cx, mean + math.max(0, bump) + _env('RAISE', 0.02), cz);
      print('SLOPE along $slopeF across $slopeS corners $top centre ${at.y} set ${car.root.position.y}');
    }
    s.root.add(car.root);
    final b = carModel.bounds;
    final fy = carModel.shots['front']!.yaw;
    final f = turn(Vector3(math.sin(fy), 0, math.cos(fy)));
    final r = Vector3(-f.z, 0, f.x);
    final mid = at + turn(Vector3((b[0] + b[3]) / 2, 0, (b[2] + b[5]) / 2));
    print('FRONT $f AT $at');
    final side = r * _env('SIDE', -1);
    final target = mid + f * _env('TF', -0.5) + side * _env('TS', 0.7) + Vector3(0, _env('TY', 1.15), 0);
    final from = mid - f * _env('BACK', 3.4) + side * _env('OFF', 1.7) + Vector3(0, _env('CY', 1.0), 0);
    final off = from - target;
    final cam = Camera(fov: _env('FOV', 40), near: 0.1)
      ..position = from
      ..yaw = math.atan2(off.x, off.z)
      ..pitch = -math.asin((off.y) / off.length);
    final w = _env('W', 1800).round(), h = _env('H', 1400).round();
    final render = (Platform.environment['CLEAN'] == '1' ? RenderOptions.clean : look.render).copyWith(
      lowRes: _env('LINES', 600).round(),
      drawDistance: 400,
    );
    final img = await renderPicture(GpuRenderer(), s, cam, render, w, h);
    File('$_out/both.png').writeAsBytesSync(await pngOf(img));
    // The car alone from the same camera, to know which pixels are the car (it stays sharp).
    s.root.children.remove(car.root);
    File('$_out/bg.png').writeAsBytesSync(await pngOf(await renderPicture(GpuRenderer(), s, cam, render, w, h)));
    final alone = Scene(sky: 0x00000000, ambient: 0xFF9A9A9A, sunDirection: Vector3(0.45, -0.75, -0.35), sunColor: 0xFF8A8A8A, fogNear: 4000, fogFar: 5000);
    alone.root.add(car.root);
    File('$_out/car.png').writeAsBytesSync(await pngOf(await renderPicture(GpuRenderer(), alone, cam, render, w, h)));
    List<double>? px(Vector3 p) {
      final q = cam.view.transformed3(p);
      if (q.z > -cam.near) return null;
      final t = math.tan(cam.fov * math.pi / 360);
      return [w / 2 + q.x / -q.z / t * h / 2, h / 2 - q.y / -q.z / t * h / 2];
    }
    double ext(Vector3 a) => [
      for (final x in [b[0], b[3]])
        for (final z in [b[2], b[5]]) (at + turn(Vector3(x, 0, z)) - mid).dot(a).abs(),
    ].reduce(math.max);
    final hl = ext(f), hw = ext(r);
    File('$_out/marks.json').writeAsStringSync(
      jsonEncode({
        'foot': [
          for (final (a, s) in [(1, 1), (1, -1), (-1, -1), (-1, 1)])
            px(mid + f * (hl * a) + r * (hw * s)),
        ],
        'rearWheels': [px(mid - f * (hl * 0.62) - r * (hw * 0.85)), px(mid - f * (hl * 0.62) + r * (hw * 0.85))],
        'pxPerM': [(px(mid - f * (hl * 0.62) + Vector3(0, 1, 0))![1] - px(mid - f * (hl * 0.62))![1]).abs()],
        'far': px(mid - f * 60),
        'horizon': px(mid - f * 5000),
      }),
    );
  }, timeout: const Timeout(Duration(minutes: 25)));
}
