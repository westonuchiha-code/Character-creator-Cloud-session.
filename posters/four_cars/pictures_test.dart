// Poster 10: four panels, each a car with a girl beside it.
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

const _out = '../out/p10';
double _e(int p, String k, double d) =>
    double.tryParse(Platform.environment['P${p}_$k'] ?? '') ?? d;

typedef Pose = Map<String, (double, double, double)>;

class Panel {
  const Panel(this.car, this.who, this.pose, {required this.yaw, required this.along, required this.across, this.y = 0, required this.face, this.dist = 7.2, this.up = 0.75, this.mood = Mood.joy});
  final CarDesign car;
  final CharacterDesign who;
  final Pose pose;
  final double yaw, along, across, y, face, dist, up;
  final Mood mood;
}

CarDesign _carOf(String body, int paint, Map<String, String> parts, {int rim = 0xFFC9CCD2}) => CarKit.repair(
  CarDesign(
    name: body,
    parts: {'body': body, 'wear': 'showroom', 'livery': 'none', 'twoTone': 'mono', 'ride': 'lowered', ...parts},
    colors: {'paint': paint, 'paint2': paint, 'rim': rim},
  ),
);

CharacterDesign _girl(String hair, int hairCol, String top, int topCol, String bottom, int bottomCol, String shoes, int shoeCol, {String? socks, int eye = 0xFF3E7A52, int skin = 0xFFF6D8BC}) {
  final base = castDesigns.firstWhere((d) => d.name == 'Lima');
  final d = base.copyWith(
    name: 'Girl',
    tweaks: const BodyTweaks(armLength: 0.2),
    hair: hair,
    top: top,
    bottom: bottom,
    shoes: shoes,
    accessories: const {},
    colors: {
      ...base.colors,
      ColorChannel.skin: skin,
      ColorChannel.eye: eye,
      ColorChannel.hair: hairCol,
      ColorChannel.hairShade: 0xFF0C0C10,
      ColorChannel.hairLight: hairCol,
      ColorChannel.top: topCol,
      ColorChannel.accent: topCol,
      ColorChannel.trim: topCol,
      ColorChannel.bottom: bottomCol,
      ColorChannel.shoe: shoeCol,
      ColorChannel.sole: 0xFFE8E4DC,
    },
  );
  final j = d.toJson()..remove('clear')..remove('outer')..remove('socks');
  if (socks != null) j['socks'] = socks;
  return CharacterDesign.fromJson(j);
}

Pose _stand({double tip = -6, double legL = -4, double legR = 4, double armL = 10, double armR = 10, double foreL = -10, double foreR = -10, double outL = 10, double outR = 10, double headYaw = 0, double sway = 4}) => {
  'hips': (tip, 0, 0),
  'upperLegL': (-tip + legL, 0, 5),
  'upperLegR': (-tip + legR, 0, -5),
  'lowerLegL': (legL < -8 ? 14 : 2, 0, 0),
  'lowerLegR': (legR < -8 ? 14 : 2, 0, 0),
  'spine': (2, 0, sway),
  'chest': (2, 0, sway),
  'neck': (2, headYaw * 0.4, 0),
  'head': (4, headYaw * 0.6, 6),
  'upperArmL': (armL, 0, outL),
  'upperArmR': (armR, 0, -outR),
  'lowerArmL': (foreL, 0, 0),
  'lowerArmR': (foreR, 0, 0),
};

const Pose _sit = {
  'hips': (-8, 0, 0),
  'upperLegL': (-78, 0, 3),
  'upperLegR': (-70, 0, -3),
  'lowerLegL': (78, 0, 0),
  'lowerLegR': (62, 0, 0),
  'footL': (20, 0, 0),
  'footR': (20, 0, 0),
  'spine': (6, 0, 0),
  'chest': (4, 0, 0),
  'neck': (2, 14, 0),
  'head': (4, 20, 6),
  'upperArmL': (-14, 0, 9),
  'upperArmR': (-14, 0, -9),
  'lowerArmL': (-8, 0, 0),
  'lowerArmR': (-8, 0, 0),
};

final Pose _lookBack = () {
  final t = double.tryParse(Platform.environment['TWIST'] ?? '') ?? -1.2;
  return <String, (double, double, double)>{
    'hips': (-4, 0, 6),
    'upperLegL': (4, 0, 2),
    'upperLegR': (-10, 0, -10),
    'lowerLegL': (2, 0, 0),
    'lowerLegR': (16, 0, 0),
    'spine': (-4, 22 * t, -6),
    'chest': (-4, 26 * t, -4),
    'neck': (0, 30 * t, 0),
    'head': (6, 38 * t, 8 * t),
    'upperArmL': (8, 0, 8),
    'upperArmR': (10, 0, -10),
    'lowerArmL': (-8, 0, 0),
    'lowerArmR': (-14, 0, 0),
  };
}();

final _panels = [
  // 1: yellow coupe from the rear quarter, big wing; she stands at its side in black.
  Panel(
    _carOf('gullwingCoupe', 0xFFF6C21A, {'wing': 'gtHigh', 'rim': 'spoke5', 'bumperR': 'diffuser'}),
    _girl('bluntBob', 0xFF1A1A20, 'top_crop_tank', 0xFF17171C, 'pants_leather_slim', 0xFF17171C, 'shoe_sneaker_white_chunky', 0xFFF4F1EA, eye: 0xFF6A4BB8, skin: 0xFFF2CFB0),
    _stand(legL: -14, armL: 14, armR: 4, headYaw: 10),
    yaw: 215, along: 0.1, across: 0.16, face: 0, mood: Mood.joy,
  ),
  // 2: white hatch from the front quarter; she stands by it, hand on hip, mini skirt.
  Panel(
    _carOf('hotHatch', 0xFFF2F2F0, {'bonnet': 'scoop', 'rim': 'mesh', 'bumperF': 'aero', 'wing': 'ducktail'}, rim: 0xFFC9A54A),
    _girl('longStraight', 0xFF1A1A20, 'top_crop_tee', 0xFFF4F1EA, 'skirt_pleated_mini', 0xFF17171C, 'shoe_heel_low', 0xFFD8C2A8, eye: 0xFF7A4A22, skin: 0xFFC98F66),
    _stand(legR: -12, armL: 34, foreL: -95, outL: 38, armR: 6, headYaw: -14, sway: -4),
    yaw: 35, along: -0.35, across: 0.55, face: 0, mood: Mood.amusement,
  ),
  // 3: red coupe from the front quarter; she sits on the bonnet's corner.
  Panel(
    _carOf('retroCoupe', 0xFFD4222A, {'rim': 'rally8', 'bumperF': 'aero', 'wing': 'gtLow', 'headlights': 'roundSingle'}, rim: 0xFF2A2A30),
    _girl('longWaves', 0xFF6A4630, 'top_tube', 0xFF17171C, 'skirt_denim_mini', 0xFF17171C, 'shoe_heel_low', 0xFF17171C, eye: 0xFF2E7FD0, skin: 0xFFF8DEC8),
    _sit,
    yaw: 35, along: 0.8, across: -0.4, y: -0.04, face: 0, mood: Mood.contentment,
  ),
  // 4: white roadster from the rear quarter, big wing; she stands with her back to us.
  Panel(
    _carOf('roadster', 0xFFF2F2F0, {'wing': 'swanNeck', 'rim': 'spoke6'}, rim: 0xFFC9A54A),
    _girl('longStraight', 0xFF1A1A20, 'top_crop_tee', 0xFFF4F1EA, 'skirt_pleated_mini', 0xFF17171C, 'shoe_sneaker_white_chunky', 0xFFF4F1EA, eye: 0xFF3A3A40, skin: 0xFFE6B890),
    _lookBack,
    yaw: 215, along: 0.25, across: 0.3, face: 182, mood: Mood.amusement,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 10 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    final only = Platform.environment['ONLY'];
    for (var i = 0; i < _panels.length; i++) {
      final n = i + 1;
      if (only != null && !only.split(',').contains('$n')) continue;
      final p = _panels[i];
      print('PANEL $n ${p.car.parts['body']} wing ${p.car.parts['wing']} PROBLEMS ${CarKit.validate(p.car)}');
      final carModel = buildCarJob(p.car.toJson());
      final car = await instantiateCar(carModel);
      car.pose = const CarPose({}, CarLights(beam: Beam.low));
      final c = await instantiateFacet(buildModelJob((p.who.toJson(), look.index)));
      final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
      final clip = buildClip(Move('pose', 'Pose', 1, [(0, p.pose), (1, p.pose)], loop: false), rig);
      restPose(rig);
      clip.apply(1);
      await c.setFaceState(FaceState.mood(p.mood));
      c.animate(0);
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
      print('  half length $hl half width $hw top ${b[4]} hipsY ${c.hipsY}');
      final ca = _e(n, 'YAW', p.yaw) * math.pi / 180;
      final off = (f * math.cos(ca) + r * math.sin(ca)) * _e(n, 'DIST', p.dist) + Vector3(0, _e(n, 'UP', p.up), 0);
      final target = mid + Vector3(0, _e(n, 'TY', 0.75), 0);
      final cam = Camera(fov: _e(n, 'FOV', 30), near: 0.1)
        ..position = target + off
        ..yaw = math.atan2(off.x, off.z)
        ..pitch = -math.asin(off.y / off.length);
      // Where she is: along the car (1 = the nose) and out from its middle
      // (1 = the side's skin), on the side the camera sees.
      final side = math.sin(ca) >= 0 ? 1.0 : -1.0; // the camera's side
      final at = mid + f * (hl * _e(n, 'ALONG', p.along)) + r * (side * (hw + _e(n, 'ACROSS', p.across)));
      c.root.position = Vector3(at.x, _e(n, 'Y', p.y), at.z);
      final offFlat = Vector3(off.x, 0, off.z).normalized();
      c.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), math.atan2(offFlat.x, offFlat.z) + _e(n, 'FACE', p.face) * math.pi / 180);
      final s = Scene(sky: 0x00000000, ambient: 0xFFB8B6B4, sunDirection: Vector3(0.35, -0.75, -0.55), sunColor: 0xFF5E5A52, fogNear: 80, fogFar: 120);
      s.root.add(car.root);
      s.root.add(c.root);
      final render = look.render.copyWith(fog: false, lowRes: 700, drawDistance: 120);
      final img = await renderPicture(GpuRenderer(), s, cam, render, 1800, 1200);
      File('$_out/panel$n.png').writeAsBytesSync(await pngOf(img));
    }
  }, timeout: const Timeout(Duration(minutes: 25)));
}
