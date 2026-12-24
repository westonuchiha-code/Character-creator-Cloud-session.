// Poster 1: a beat-up red roadster, its owner sitting on the nose.
// Takes the pictures (car, character, both) from one camera, each on a
// clear ground; the poster is put together from them in 2D afterwards.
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
final _out = Platform.environment['OUTDIR'] ?? '../out/p2';

final _car = CarKit.repair(
  CarDesign(
    name: 'Number Twelve',
    parts: {
      'body': 'retroCoupe',
      'headlights': 'roundSingle',
      'overfenders': Platform.environment['OF'] ?? 'riveted',
      'wing': 'none',
      'rim': 'deepDish',
      'rimFinish': 'polishedLip',
      'tyre': 'stretched',
      'offset': 'out20',
      'camber': 'mild',
      'ride': 'lowered',
      'engine': 'fourSwap',
      'intake': 'pod',
      'strutBrace': 'bar',
      'engineView': Platform.environment['EV'] ?? 'picture1',
      'taillights': 'round',
      'exhaust': 'twin',
      'number': 'roundel',
      'twoTone': 'mono',
      'aeroFinish': 'paint',
      'mirrors': 'fender',
    },
    colors: {
      'paint': 0xFFF3F0E6,
      'paint2': 0xFF58B078,
      'accent': 0xFF58B078,
      'rim': 0xFF2A2A30,
      'livery1': 0xFFE23A2E,
      'livery2': 0xFFF3F0E6,
      'camCover': 0xFFD8322A,
    },
    texts: {'number': '12'},
  ),
);

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.name == 'Lima');
  final d = base.copyWith(
    name: 'Mechanic',
    hair: 'highPonytail',
    top: 'top_crop_tee',
    bottom: 'jeans_flared',
    shoes: 'shoe_skate_suede_low',
    accessories: const {},
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFF2C9A4,
      ColorChannel.hair: 0xFF3A2A22,
      ColorChannel.hairShade: 0xFF241812,
      ColorChannel.hairLight: 0xFF6A4A36,
      ColorChannel.eye: 0xFF4A3020,
      ColorChannel.top: 0xFFF6F3EA,
      ColorChannel.accent: 0xFF58B078,
      ColorChannel.bottom: 0xFF4F7FA8,
      ColorChannel.shoe: 0xFFE23A2E,
      ColorChannel.sole: 0xFFF6F3EA,
    },
  );
  final j = d.toJson()..remove('outer')..remove('clear');
  return CharacterDesign.fromJson(j);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 1 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    print('CAR ${_car.parts} ${_car.damage}');
    print('PROBLEMS ${CarKit.validate(_car)}');
    print('FIT ${CarKit.slot('headlights')!.options.map((o) => '${o.id}:${CarKit.fitProblem(o, CarKit.bodyOf(_car))}').join(' | ')}');
    final carModel = buildCarJob(_car.toJson());
    final car = await instantiateCar(carModel);
    car.pose = CarPose({carModel.bayAccess: 1, if (Platform.environment['HATCH'] != null) 'hatch': 1});
    print('BAY ${carModel.bayAccess} MOVERS ${carModel.movers.map((m) => '${m.id}:${m.angle.toStringAsFixed(2)}').join(',')} open ${car.openOf(carModel.bayAccess)}');
    final d = _who();
    final model = buildModelJob((d.toJson(), look.index));
    final c = await instantiateFacet(model);
    final rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: FacetCharacter.liftRef,
    );
    // Where things are: the car's front, its right, its box.
    final b = carModel.bounds;
    final fy = carModel.shots['front']!.yaw;
    final f = Vector3(math.sin(fy), 0, math.cos(fy));
    final r = Vector3(-f.z, 0, f.x);
    final mid = Vector3((b[0] + b[3]) / 2, 0, (b[2] + b[5]) / 2);
    double ext(Vector3 a) => [
      for (final x in [b[0], b[3]])
        for (final z in [b[2], b[5]]) (Vector3(x, 0, z) - mid).dot(a).abs(),
    ].reduce(math.max);
    final halfLong = ext(f), halfWide = ext(r);
    final seatY = 0.0;
    final lean = <String, (double, double, double)>{
      'slide': (0, _env('HIPBACK', -0.12), 0),
      'lift': (-0.03, 0, 0),
      'upperLegL': (-16, 0, 4),
      'upperLegR': (-10, 0, -4),
      'lowerLegL': (6, 0, 0),
      'lowerLegR': (4, 0, 0),
      'spine': (_env('SPINE', 20), 0, 0),
      'chest': (_env('CHEST', 14), 0, 0),
      'neck': (-18, 0, 0),
      'head': (_env('HEAD', -34), _env('HEADYAW', 0), 6),
      'upperArmL': (_env('ARM', -52), 0, 10),
      'upperArmR': (_env('ARM', -52), 0, -10),
      'lowerArmL': (_env('FORE', -30), 0, -14),
      'lowerArmR': (_env('FORE', -30), 0, 14),
    };
    final clip = buildClip(
      Move('bonnetLean', 'Leaning on the bonnet', 1, [(0, lean), (1, lean)], loop: false),
      rig,
    );
    restPose(rig);
    clip.apply(1);
    await c.setFaceState(FaceState.mood(Mood.joy));
    c.animate(0);
    // He sits on the nose's right corner, turned a little to the camera.
    final seat =
        mid +
        f * (halfLong + _env('GAP', 0.3)) +
        r * _env('ACROSS', -0.2);
    final face = _env('FACE', -18) * math.pi / 180;
    final fa = face;
    c.root.position = Vector3(seat.x, 0, seat.z);
    c.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), fa);
    // The camera: front-left of the car, a little above, looking back.
    final ca = _env('YAW', 30) * math.pi / 180;
    final dist = _env('DIST', 7.4), up = _env('UP', 1.9);
    final target = mid + f * _env('TF', 0.35) + Vector3(0, _env('TY', 0.55), 0);
    final off =
        (-f * math.cos(ca) + r * math.sin(ca)) * dist + Vector3(0, up, 0);
    final cam = Camera(fov: _env('FOV', 30), near: 0.1)
      ..position = target + off
      ..yaw = math.atan2(off.x, off.z)
      ..pitch = -math.asin((off.y) / off.length);
    final offFlat = Vector3(off.x, 0, off.z).normalized();
    final dir = (-f * _env('TOCAR', 0.8) + offFlat * _env('TOCAM', 0.5)).normalized();
    c.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), math.atan2(dir.x, dir.z) + fa);
    final w = _env('W', 1800).round(), h = _env('H', 1200).round();
    final render = look.render.copyWith(
      fog: false,
      lowRes: _env('LINES', 600).round(),
      drawDistance: 120,
    );
    Scene scene() => Scene(
      sky: 0x00000000,
      ambient: 0xFFB8B6B4,
      sunDirection: Vector3(0.35, -0.75, -0.55),
      sunColor: 0xFF5E5A52,
      fogNear: 80,
      fogFar: 120,
    );
    final gpu = GpuRenderer();
    Future<void> shot(String name, List<Node> nodes) async {
      final s = scene();
      for (final n in nodes) {
        s.root.add(n);
      }
      final img = await renderPicture(gpu, s, cam, render, w, h);
      File('$_out/$name.png').writeAsBytesSync(await pngOf(img));
      for (final n in nodes) {
        s.root.children.remove(n);
      }
    }

    final only = Platform.environment['ONLY'] ?? '';
    if (only.isEmpty || only == 'both') await shot('both', [car.root, c.root]);
    if (only.isEmpty) {
      await shot('car', [car.root]);
      await shot('char', [c.root]);
    }
    // Ground points seen from the camera, for the shadows.
    List<double>? px(Vector3 p) {
      final q = cam.view.transformed3(p);
      if (q.z > -cam.near) return null;
      final t = math.tan(cam.fov * math.pi / 360);
      return [w / 2 + q.x / -q.z / t * h / 2, h / 2 - q.y / -q.z / t * h / 2];
    }

    File('$_out/marks.json').writeAsStringSync(
      jsonEncode({
        'w': w,
        'h': h,
        'carFoot': [
          for (final (a, s) in [(1, 1), (1, -1), (-1, -1), (-1, 1)])
            px(mid + f * (halfLong * a) + r * (halfWide * s)),
        ],
        'seat': px(Vector3(seat.x, 0, seat.z)),
        'seatTop': px(Vector3(seat.x, seatY, seat.z)),
        'bounds': b,
        'hipsY': c.hipsY,
      }),
    );
  }, timeout: const Timeout(Duration(minutes: 20)));
}
