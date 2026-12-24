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
final _out = Platform.environment['OUTDIR'] ?? '../out/p3';

final _car = CarKit.repair(
  CarDesign(
    name: 'Buttercup',
    parts: {
      'body': Platform.environment['BODY'] ?? 'microVan',
      'headlights': 'roundSingle',
      'wing': 'gtLow',
      'rim': 'rally8',
      'rimFinish': 'painted',
      'tyre': 'street',
      'ride': 'lowered',
      'offset': 'out10',
      'livery': 'twinStripes',
      'twoTone': 'mono',
      'seats': 'racing',
      'mirrors': 'door',
      'plate': 'yellow',
    },
    colors: {
      'paint': 0xFFF6CF3C,
      'paint2': 0xFFF6CF3C,
      'accent': 0xFFF6F3EA,
      'rim': 0xFF3F9A5E,
      'livery1': 0xFFF8F5EC,
      'livery2': 0xFFF8F5EC,
      'livery3': 0xFFF8F5EC,
      'seat': 0xFF8A93A0,
      'interior': 0xFF3A3F4A,
    },
  ),
);

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.name == 'Lima');
  final d = base.copyWith(
    name: 'Twin Tails',
    hair: Platform.environment['HAIR'] ?? 'pigtails',
    top: 'top_crop_tee',
    outer: 'jacket_crop_track',
    outerOpen: false,
    bottom: 'skirt_pleated_mini',
    shoes: 'shoe_sneaker_white_chunky',
    socks: 'tights_opaque',
    accessories: const {},
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFF6D2B0,
      ColorChannel.hair: 0xFF6A4630,
      ColorChannel.hairShade: 0xFF4A2E1E,
      ColorChannel.hairLight: 0xFF9A6A48,
      ColorChannel.eye: 0xFF7A4A2A,
      ColorChannel.top: 0xFFF8F5EC,
      ColorChannel.accent: 0xFF2F4FA8,
      ColorChannel.outer: 0xFFF08A2A,
      ColorChannel.trim: 0xFFF8F5EC,
      ColorChannel.bottom: 0xFFF08A2A,
      ColorChannel.sock: 0xFF26262E,
      ColorChannel.shoe: 0xFFF8F5EC,
      ColorChannel.sole: 0xFFD8322A,
    },
  );
  final j = d.toJson()..remove('clear');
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
    car.pose = CarPose.shut;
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
    final tip = _env('TIP', 55);
    final lean = <String, (double, double, double)>{
      'hips': (tip, 0, 0),
      'slide': (0, _env('HIPBACK', -0.12), 0),
      'lift': (_env('LIFT', -0.02), 0, 0),
      'upperLegL': (-tip + _env('LEGL', -8), 0, _env('KNEEZ', 3)),
      'upperLegR': (-tip + _env('LEGR', 7), 0, -_env('KNEEZ', 3)),
      'lowerLegL': (_env('SHINL', 3), 0, 0),
      'lowerLegR': (_env('SHINR', 10), 0, 0),
      'spine': (_env('SPINE', -6), 0, 0),
      'chest': (_env('CHEST', -8), 0, 0),
      'neck': (_env('NECK', -22), _env('HEADYAW', 0) * 0.4, 0),
      'head': (_env('HEAD', -24), _env('HEADYAW', 0) * 0.6, _env('HEADTILT', 8)),
      'upperArmL': (_env('ARML', -118), 0, 8),
      'upperArmR': (_env('ARMR', -126), 0, -8),
      'lowerArmL': (_env('FORE', -10), 0, _env('FOREZ', -6)),
      'lowerArmR': (_env('FORE', -10), 0, -_env('FOREZ', -6)),
      'footR': (_env('FOOTR', 0), 0, 0),
    };
    final clip = buildClip(
      Move('bonnetLean', 'Leaning on the bonnet', 1, [(0, lean), (1, lean)], loop: false),
      rig,
    );
    restPose(rig);
    clip.apply(1);
    await c.setFaceState(Platform.environment['MOOD'] == 'bigsmile'
        ? FaceState.both(eyes: EyeState(), brows: BrowState(raise: 0.8, arch: 0.4), mouth: MouthShape.curve, mouthCurve: 1.0, mouthOpen: _env('MOPEN', 0.9), teeth: 1, blush: 1)
        : FaceState.mood(Mood.values.byName(Platform.environment['MOOD'] ?? 'laughter')));
    if (_env('FLAT', 1) > 0) {
      final ws = <String, Matrix4>{};
      for (final ch in c.root.children) {
        ch.visit(Matrix4.identity(), (n, w) { if (n.name.isNotEmpty) ws[n.name] = w.clone(); });
      }
      print('JOINTS ${c.joints.keys.where((k) => k.toLowerCase().contains('hand') || k.toLowerCase().contains('lowerarm')).toList()}');
      for (final s in ['L', 'R']) {
        final sg = (s == 'L' ? 1.0 : -1.0) * _env('PALMSIGN', 1);
        final q = Quaternion.axisAngle(Vector3(1, 0, 0), _env('HTILT', 15) * math.pi / 180) *
            Quaternion.axisAngle(Vector3(0, 0, 1), sg * _env('HFAN', 12) * math.pi / 180) *
            Quaternion.axisAngle(Vector3(0, 1, 0), -sg * math.pi / 2) *
            Quaternion.axisAngle(Vector3(0, 0, 1), math.pi);
        final pw = ws['lowerArm$s']!;
        final pq = Quaternion.fromRotation(pw.getRotation())..normalize();
        c.joints['hand$s']!.rotation = pq.inverted() * q;
      }
    }
    c.animate(0);
    // He sits on the nose's right corner, turned a little to the camera.
    final seat =
        mid +
        f * (halfLong + _env('ALONG', 0.6)) -
        r * (halfWide + _env('GAP', 0.3));
    final face = _env('FACE', -18) * math.pi / 180;
    final fa = face;
    c.root.position = Vector3(seat.x, 0, seat.z);
    c.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), fa);
    // The camera: front-left of the car, a little above, looking back.
    final ca = _env('YAW', 30) * math.pi / 180;
    final dist = _env('DIST', 7.4), up = _env('UP', 1.9);
    final target = mid + f * _env('TF', 0.35) + Vector3(0, _env('TY', 0.55), 0);
    final off =
        (f * math.cos(ca) + r * math.sin(ca)) * dist + Vector3(0, up, 0);
    final cam = Camera(fov: _env('FOV', 30), near: 0.1)
      ..position = target + off
      ..yaw = math.atan2(off.x, off.z)
      ..pitch = -math.asin((off.y) / off.length);
    final offFlat = Vector3(off.x, 0, off.z).normalized();
    final dir = (r * _env('TOCAR', 0.8) + offFlat * _env('TOCAM', 0.5)).normalized();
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
