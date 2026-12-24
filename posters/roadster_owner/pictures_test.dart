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
const _out = '../out/p1';

final _car = () {
  var d = CarKit.repair(
    const CarDesign(
      name: 'Tired Roadster',
      parts: {
        'body': 'roadster',
        'drive': 'lhd',
        'headlights': 'popUp',
        'bumperF': 'lip',
        'overfenders': 'riveted',
        'skirts': 'plain',
        'wing': 'ducktail',
        'rim': 'deepDish',
        'rimFinish': 'gold',
        'tyre': 'stretched',
        'wheelSize': '15',
        'offset': 'out20',
        'camber': 'stance',
        'ride': 'slammed',
        'brakes': 'disc',
        'seats': 'racing',
        'rollCage': 'half',
        'paintFinish': 'solid',
        'twoTone': 'mono',
        'wear': 'rusty',
        'dirt': 'dusty',
        'plateFront': 'none',
        'towHook': 'strap',
      },
      colors: {
        'paint': 0xFFD8322A,
        'paint2': 0xFFD8322A,
        'accent': 0xFFE8A020,
        'rim': 0xFFC88A2E,
        'trim': 0xFF1E1E22,
        'interior': 0xFF2A2A30,
        'seat': 0xFF23232A,
      },
    ),
  );
  d = damageAll(d, DamageStage.beatUp);
  d = damagePart(d, 'bumper.front', DamageStage.damaged);
  return d;
}();

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.name == 'Cola');
  final d = base.copyWith(
    name: 'Owner',
    body: 'lean',
    proportions: const Proportions(height: 1.04, legs: 1.1, shoulders: 1.04),
    hair: Platform.environment['HAIR'] ?? 'shaggySurfer',
    top: 'tee_boxy_oversized',
    bottom: 'jeans_baggy_wide',
    shoes: 'shoe_skate_mid',
    socks: 'plain',
    accessories: {
      PartSlot.wrists: 'wrist_jelly_watch',
      PartSlot.back: 'bag_crossbody_pouch',
    },
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFB9794E,
      ColorChannel.hair: 0xFFE9C766,
      ColorChannel.hairShade: 0xFFB58A32,
      ColorChannel.hairLight: 0xFFFFF0A8,
      ColorChannel.eye: 0xFF3A2A1E,
      ColorChannel.top: 0xFFF4F1E8,
      ColorChannel.accent: 0xFF2A2A30,
      ColorChannel.under: 0xFFF4F1E8,
      ColorChannel.bottom: 0xFF4F7FA8,
      ColorChannel.shoe: 0xFF1C1C20,
      ColorChannel.sole: 0xFFF2F0E8,
      ColorChannel.wrist: 0xFF1C1C20,
      ColorChannel.bag: 0xFF2A2A2E,
      ColorChannel.bag2: 0xFFE8A020,
    },
  );
  return CharacterDesign.fromJson(d.toJson()..remove('outer'));
}

/// Sitting on the car's nose: knees apart, leaning forward, the hands
/// hanging together between the knees, the head tipped.
Move _sit(double lift) => Move('noseSit', 'Sitting on the nose', 1, [
  (0, _pose(lift)),
  (1, _pose(lift)),
], loop: false);

Pose _pose(double lift) => {
  'lift': (lift, 0, 0),
  'upperLegL': (_env('THIGH', -68), 0, 16),
  'upperLegR': (_env('THIGH', -68), 0, -16),
  'lowerLegL': (_env('SHIN', 62), 0, 0),
  'lowerLegR': (_env('SHIN', 74), 0, 0),
  'spine': (16, 0, 0),
  'chest': (14, 0, 0),
  'neck': (4, 0, 0),
  'head': (-14, 10, 6),
  'upperArmL': (-38, 0, 18),
  'upperArmR': (-38, 0, -18),
  'lowerArmL': (-40, 0, -52),
  'lowerArmR': (-40, 0, 52),
};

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
    car.pose = const CarPose({lampLidsId: 1}, CarLights(beam: Beam.low));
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
    final seatY = _env('SEAT', 0.62);
    final size = c.hipsY / FacetCharacter.liftRef;
    final lift = (seatY + _env('RUMP', 0.10) - c.hipsY) / size;
    final clip = buildClip(_sit(lift), rig);
    restPose(rig);
    clip.apply(1);
    c.animate(0);
    // He sits on the nose's right corner, turned a little to the camera.
    final seat =
        mid +
        f * (halfLong - _env('BACK', 0.42)) +
        r * (halfWide * _env('SIDE', 0.42));
    final face = _env('FACE', -18) * math.pi / 180;
    final fa = math.atan2(f.x, f.z) + face;
    c.root.position = Vector3(seat.x, 0, seat.z);
    c.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), fa);
    // The camera: front-left of the car, a little above, looking back.
    final ca = _env('YAW', 30) * math.pi / 180;
    final dist = _env('DIST', 7.4), up = _env('UP', 1.9);
    final target = mid + f * _env('TF', 0.35) + Vector3(0, _env('TY', 0.55), 0);
    final off =
        (f * math.cos(ca) - r * math.sin(ca)) * dist + Vector3(0, up, 0);
    final cam = Camera(fov: _env('FOV', 30), near: 0.1)
      ..position = target + off
      ..yaw = math.atan2(off.x, off.z)
      ..pitch = -math.asin((off.y) / off.length);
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
