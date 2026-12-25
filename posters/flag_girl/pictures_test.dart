// Poster 15: a race girl holding the chequered flag (the Weapon Creator's raceFlag) on a plain white studio.
import 'dart:io';
import 'dart:math' as math;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = '../out/p15';
double _env(String k, double d) => double.tryParse(Platform.environment[k] ?? '') ?? d;
String _s(String k, String d) => Platform.environment[k] ?? d;

/// The turn that takes x, y, z to [a], [b], [c] (a right-handed set).
Quaternion _basis(Vector3 a, Vector3 b, Vector3 c) {
  final m00 = a.x, m10 = a.y, m20 = a.z, m01 = b.x, m11 = b.y, m21 = b.z, m02 = c.x, m12 = c.y, m22 = c.z;
  final t = m00 + m11 + m22;
  double x, y, z, w;
  if (t > 0) {
    final s = math.sqrt(t + 1) * 2;
    w = s / 4; x = (m21 - m12) / s; y = (m02 - m20) / s; z = (m10 - m01) / s;
  } else if (m00 > m11 && m00 > m22) {
    final s = math.sqrt(1 + m00 - m11 - m22) * 2;
    w = (m21 - m12) / s; x = s / 4; y = (m01 + m10) / s; z = (m02 + m20) / s;
  } else if (m11 > m22) {
    final s = math.sqrt(1 + m11 - m00 - m22) * 2;
    w = (m02 - m20) / s; x = (m01 + m10) / s; y = s / 4; z = (m12 + m21) / s;
  } else {
    final s = math.sqrt(1 + m22 - m00 - m11) * 2;
    w = (m10 - m01) / s; x = (m02 + m20) / s; y = (m12 + m21) / s; z = s / 4;
  }
  return Quaternion(x, y, z, w)..normalize();
}

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.name == 'Lima');
  final d = base.copyWith(
    name: 'Flag girl',
    hair: _s('HAIR', 'longStraight'),
    top: _s('TOP', 'top_crop_tank'),
    outer: _s('OUTER', 'jacket_crop_moto'),
    outerOpen: _env('OPEN', 0) > 0,
    bottom: _s('BOTTOM', 'skirt_pleated_mini'),
    shoes: 'shoe_heel_low',
    accessories: const {},
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFD9A47A,
      ColorChannel.hair: 0xFF8A5A34,
      ColorChannel.hairShade: 0xFF5E3A20,
      ColorChannel.hairLight: 0xFFB98452,
      ColorChannel.eye: 0xFF4E7A6A,
      ColorChannel.top: 0xFFF4F4F6,
      ColorChannel.accent: 0xFF28B4D8,
      ColorChannel.outer: 0xFF2440B8,
      ColorChannel.bottom: 0xFFF6F6F8,
      ColorChannel.shoe: 0xFFF4F4F6,
    },
  );
  final j = d.toJson()..remove('clear')..remove('socks');
  (j['face'] as Map)['marks'] = <String>[];
  return CharacterDesign.fromJson(j).withWeapon(WeaponCarry.rightHand, WeaponDesign('raceFlag', '', '', const {}, {
    'blade.fly': _env('FLY', 0.9),
    'blade.checks': _env('CHECKS', 5),
    'blade.length': _env('POLE', 1.0),
  }));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 15 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    final d = _who();
    final c = await instantiateFacet(FacetModel.holding(d.toSpec(), look, left: true, right: true));
    final wm = buildWeaponModel(d.rightHand!)!;
    final wpn = await instantiateWeapon(wm);
    attachWeapon(c, wpn, left: true);
    final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
    final pose = <String, (double, double, double)>{
      'hips': (0, 0, _env('HIPZ', -5)),
      'spine': (0, 0, _env('SWAY', 4)),
      'chest': (0, _env('CHESTYAW', 0), _env('SWAY', 4)),
      'neck': (0, 0, 0),
      'head': (_env('HEAD', 0), _env('HEADYAW', 0), _env('HEADTILT', 5)),
      'upperLegL': (0, 0, _env('LEGZ', 3)),
      'upperLegR': (0, 0, -_env('LEGZ', 3)),
      'upperArmR': (_env('ARMRX', 30), _env('ARMRY', 0), _env('ARMRZ', -25)),
      'lowerArmR': (_env('FORERX', -100), _env('FORERY', 0), _env('FORERZ', 0)),
            'upperArmL': (_env('ARMLX', 15), _env('ARMLY', 0), _env('ARMLZ', 8)),
      'lowerArmL': (_env('FORELX', 45), _env('FORELY', 0), _env('FORELZ', 0)),
    };
    final clip = buildClip(Move('flag', 'Flag', 1, [(0, pose), (1, pose)], loop: false), rig);
    restPose(rig);
    clip.apply(1);
    await c.setFaceState(FaceState.mood(Mood.values.byName(_s('MOOD', 'joy'))));
    // The pole's foot is in her left fist, low at the hip; it runs up through her right fist, which grips it
    // from underneath (RTWIST turns that fist round the pole). Worked out in a few rounds, since turning a fist
    // moves the middle of its grip.
    final gripL = swordGripOffset(c.model.spec, left: true), gripR = swordGripOffset(c.model.spec);
    var pole = Vector3(-0.6, 0.78, 0);
    for (var round = 0; round < 6; round++) {
      final ws = <String, Matrix4>{};
      for (final ch in c.root.children) {
        ch.visit(Matrix4.identity(), (n, w) { if (n.name.isNotEmpty) ws[n.name] = w.clone(); });
      }
      if (round > 0) {
        final lo = ws['handL']!.transformed3(gripL.clone()), hi = ws['handR']!.transformed3(gripR.clone());
        pole = (hi - lo).normalized();
        if (round == 5) print('GRIPS lo $lo hi $hi apart ${(hi - lo).length}');
      }
      var cloth = Vector3(_env('CX', -0.8), _env('CY', -0.5), _env('CZ', 0));
      cloth = (cloth - pole * cloth.dot(pole)).normalized();
      final up = -cloth;
      final wq = _basis(up.cross(pole), up, pole);
      for (final side in ['L', 'R']) {
        final pq = Quaternion.fromRotation(ws['lowerArm$side']!.getRotation())..normalize();
        var q = wq * wpn.node.rotation.inverted();
        if (side == 'R') q = Quaternion.axisAngle(pole, _env('RTWIST', 180) * math.pi / 180) * q;
        c.joints['hand$side']!.rotation = pq.inverted() * q;
      }
    }
    c.animate(0);
    c.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), _env('TURN', 0) * math.pi / 180);
    final h = c.model.spec.height;
    final s = Scene(sky: 0xFFFFFFFF, ambient: 0xFFE4E2E0, sunDirection: Vector3(0.3, -0.7, -0.6), sunColor: 0xFF3A3834, fogNear: 80, fogFar: 120);
    s.root.add(c.root);
    final w = _env('W', 1400).round(), hh = _env('H', 1600).round();
    final cam = Camera(yaw: _env('YAW', 0) * math.pi / 180, pitch: _env('PITCH', -0.03), fov: _env('FOV', 30));
    cam.position = Vector3(_env('TX', 0.45), h * _env('TY', 0.72), 0) - cam.forward * _env('DIST', 3.6);
    final render = look.render.copyWith(fog: false, lowRes: _env('LINES', 700).round(), drawDistance: 120);
    File('$_out/pic.png').writeAsBytesSync(await pngOf(await renderPicture(GpuRenderer(), s, cam, render, w, hh)));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
