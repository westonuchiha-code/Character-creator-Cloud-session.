// Poster 8: a battered old coupe sliding through an alley, low wide camera.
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
final _out = Platform.environment['OUTDIR'] ?? '../out/p8';

final _car = CarKit.repair(
  CarDesign(
    name: 'Slider',
    parts: {
      'body': 'retroCoupe',
      'headlights': 'roundSingle',
      'bumperF': 'overrider',
      'grille': 'chromeRetro',
      'mirrors': 'fender',
      'overfenders': Platform.environment['ARCH'] ?? 'riveted',
      'rim': 'deepDish',
      'tyre': 'street',
      'tyreWidth': '205',
      'offset': 'out35',
      'camber': 'mild',
      'ride': 'lowered',
      'wear': Platform.environment['WEAR'] ?? 'rusty',
      'wing': 'none',
      'livery': 'none',
      'twoTone': 'mono',
    },
    colors: {'paint': 0xFF9AA0A8, 'paint2': 0xFF9AA0A8, 'rim': 0xFF3A3A40},
    damage: {
      for (final p in (Platform.environment['DMG'] ?? 'bumper.front,wing.front.left,door.left,bonnet').split(','))
        if (p.isNotEmpty) p: Platform.environment['STAGE'] ?? 'beatUp',
    },
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 8 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    print('CARPARTS ${_car.parts} ${_car.damage}');
    print('PROBLEMS ${CarKit.validate(_car)}');
    final carModel = buildCarJob(_car.toJson());
    final car = await instantiateCar(carModel);
    car.pose = const CarPose({}, CarLights(beam: Beam.low));
    car.steer(_env('STEER', -25) * math.pi / 180);
    final d = castDesigns.firstWhere((x) => x.name == (Platform.environment['WHO'] ?? 'Root'));
    final c = await instantiateFacet(buildModelJob((d.toJson(), look.index)));
    seatCharacter(c, car, carModel.driverSeat);
    // The set, and the car stood in it.
    final sets = {'town': townEdgeSample, 'streets': townStreetsSample, 'road': roadSample, 'forest': forestSample, 'industrial': industrialSample, 'interchange': interchangeSample};
    final set = sets[Platform.environment['SET'] ?? 'industrial']!;
    final view = await instantiateRoom(buildRoomModel(set));
    final s = roomScene()..fogNear = 4000..fogFar = 5000;
    if (set.outdoor) roomSkyOn(s, set);
    s.root.add(view.root);
    view.light(s);
    final cx = _env('X', 0), cz = _env('Z', 15), ha = _env('HEADING', 0) * math.pi / 180;
    Vector3 turn(Vector3 v) => Vector3(v.x * math.cos(ha) + v.z * math.sin(ha), v.y, -v.x * math.sin(ha) + v.z * math.cos(ha));
    final at = Vector3(cx, groundHeight(set, cx, cz), cz);
    car.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), ha);
    car.root.position = at;
    s.root.add(car.root);
    final b = carModel.bounds;
    final fy = carModel.shots['front']!.yaw;
    final f = turn(Vector3(math.sin(fy), 0, math.cos(fy)));
    final r = Vector3(-f.z, 0, f.x);
    final mid = at + turn(Vector3((b[0] + b[3]) / 2, 0, (b[2] + b[5]) / 2));
    print('FRONT $f AT $at');
    final ca = _env('YAW', -38) * math.pi / 180;
    final dist = _env('DIST', 3.6), up = _env('UP', -0.1);
    final target = mid + f * _env('TF', 0.5) + Vector3(0, _env('TY', 0.6), 0);
    final off =
        (f * math.cos(ca) + r * math.sin(ca)) * dist + Vector3(0, up, 0);
    final cam = Camera(fov: _env('FOV', 58), near: 0.1)
      ..position = target + off
      ..yaw = math.atan2(off.x, off.z)
      ..pitch = -math.asin((off.y) / off.length);
    final w = _env('W', 1800).round(), h = _env('H', 1400).round();
    final render = (Platform.environment['CLEAN'] == '1' ? RenderOptions.clean : look.render).copyWith(
      lowRes: _env('LINES', 600).round(),
      drawDistance: 400,
    );
    final img = await renderPicture(GpuRenderer(), s, cam, render, w, h);
    File('$_out/both.png').writeAsBytesSync(await pngOf(img));
    // The car alone from the same camera, to know which pixels are the car.
    s.root.children.remove(car.root);
    final alone = Scene(sky: 0x00000000, ambient: 0xFF9A9A9A, sunDirection: Vector3(0.45, -0.75, -0.35), sunColor: 0xFF8A8A8A, fogNear: 4000, fogFar: 5000);
    alone.root.add(car.root);
    File('$_out/car.png').writeAsBytesSync(await pngOf(await renderPicture(GpuRenderer(), alone, cam, render, w, h)));
    // The creator's own tyre smoke, as the pictures a game lays at the tyres.
    for (final fx in tyreSmokes) {
      final size = racingFrame(fx) * 4;
      final frames = renderFrames(fx, size: size);
      for (final k in [fx.frames ~/ 3, fx.frames ~/ 2, fx.frames * 2 ~/ 3]) {
        File('$_out/${fx.name}_$k.png').writeAsBytesSync(encodePng(frames[k]));
      }
      print('SMOKE ${fx.name} frames ${fx.frames} size $size pivot ${fx.pivotX} ${fx.pivotY}');
    }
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
