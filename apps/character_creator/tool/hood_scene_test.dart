// A scene from the owner's photo: a girl sitting on the hood of a beige
// coupe, seen from the front and a little above. Writes the 3D shot as
// OUT/hood.png. Car Creator, Character Creator and engine only.
//   OUT=<dir> flutter test tool/hood_scene_test.dart --enable-impeller --enable-flutter-gpu
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/cars/car_render.dart' show buildCarJob;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart' show buildModelJob;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

double _e(String k, double d) =>
    double.tryParse(Platform.environment[k] ?? '') ?? d;

Quaternion _q(double x, double y, double z) =>
    Quaternion.axisAngle(Vector3(1, 0, 0), x * math.pi / 180) *
    Quaternion.axisAngle(Vector3(0, 1, 0), y * math.pi / 180) *
    Quaternion.axisAngle(Vector3(0, 0, 1), z * math.pi / 180);

// Her hands flat on the hood beside her hips: arms straight down, a
// little out and back.
const _hands = <String, (double, double, double)>{
  'upperArmL': (2, 0, 30),
  'lowerArmL': (0, 0, 0),
  'upperArmR': (2, 0, -30),
  'lowerArmR': (0, 0, 0),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('hood scene', (tester) async {
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      final out = Platform.environment['OUT'] ?? '/tmp';
      // The Car Creator's coupe, lowered, with a lip, mesh grille,
      // deep-dish wheels and a windscreen banner, in beige.
      final car = CarKit.repair(CarDesign(
        name: 'Beige coupe',
        parts: {
          'body': Platform.environment['BODY'] ?? 'gullwingCoupe',
          'headlights': 'slim',
          'banner': 'text',
          'bumperF': 'lip',
          'grille': 'mesh',
          'skirts': 'aero',
          'rim': 'deepDish',
          'tyre': 'stretched',
          'ride': 'lowered',
          'camber': 'mild',
          'mirrors': 'aero',
          'seats': 'racing',
          'rollCage': 'half',
        },
        colors: {'paint': 0xFFCFC39A, 'rim': 0xFF2A2A2A, 'accent': 0xFF2BA3A8},
        texts: {CarTexts.banner: 'DAY OFF CLUB'},
      ));
      // A Character Creator cast member dressed from the wardrobe: long
      // straight black hair, a teal jacket over a white tee, dark
      // shorts, black high-tops.
      final braid = castDesigns.firstWhere((c) => c.name == 'Braid');
      final girl = braid.copyWith(
        hair: 'himeCut',
        tweaks: BodyTweaks(legWidth: _e('LW', -0.35)),
        proportions: Proportions(height: 1.0, legs: _e('LEGS', 1.3), build: 1.02),
        top: 'tee_boxy_oversized',
        outer: 'jacket_crop_bomber',
        outerOpen: true,
        bottom: 'shorts_short',
        shoes: 'shoe_skate_mid',
        socks: 'socks_crew_white',
        colors: {
          ...braid.colors,
          ColorChannel.hair: 0xFF1E1A1C,
          ColorChannel.hairLight: 0xFF3A3236,
          ColorChannel.hairShade: 0xFF0E0C0E,
          ColorChannel.top: 0xFFF6F2EA,
          ColorChannel.under: 0xFFF6F2EA,
          ColorChannel.outer: 0xFF2BA3A8,
          ColorChannel.accent: 0xFF2BA3A8,
          ColorChannel.trim: 0xFFF2F2F0,
          ColorChannel.bottom: 0xFF2A2E36,
          ColorChannel.shoe: 0xFF1C1C1E,
          ColorChannel.sole: 0xFFF4F2EE,
          ColorChannel.sock: 0xFFF4F2EE,
        },
      );
      print('hair ${girl.hair}');
      final vehicle = await instantiateCar(buildCarJob(car.toJson()));
      final c = await instantiateFacet(
          buildModelJob((girl.toJson(), FacetLook.ps1.index)));
      final rig = Character('human', c.root, c.joints, c.rest, c.hipsY,
          liftRef: FacetCharacter.liftRef);
      // The Character Creator's own 'Sit down' move, at its end.
      restPose(rig);
      final rest = {
        for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
      };
      buildClip(moveById('sit')!, rig).apply(1.0);
      _hands.forEach((j, a) {
        final n = c.joints[j];
        if (n != null) n.rotation = rest[j]! * _q(a.$1, a.$2, a.$3);
      });
      c.animate(0);
      final scene = Scene(sky: 0xFF26BEBE, ambient: 0xFFC8C4BC,
          sunDirection: Vector3(0.2, -0.8, -0.5), sunColor: 0xFF5E5A52);
      scene.root.add(vehicle.root);
      final cb = boundsOf(vehicle.root)!;
      print('car x ${cb[0]}..${cb[3]} y ${cb[1]}..${cb[4]} z ${cb[2]}..${cb[5]}');
      // The car's top along its middle, measured from its own shape: the
      // highest point at each step back from the nose.
      final pts = <Vector3>[];
      vehicle.root.visit(Matrix4.identity(), (n, w) {
        final m = n.mesh;
        if (m == null) return;
        final p = m.positions, ix = m.indices;
        Vector3 at(int k) =>
            w.transformed3(Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]));
        // (Points spread over every face: a low-poly hood has few corners.)
        for (var t = 0; t + 2 < ix.length; t += 3) {
          final a = at(ix[t]), b = at(ix[t + 1]), cc = at(ix[t + 2]);
          for (var i = 0; i <= 8; i++) {
            for (var j = 0; i + j <= 8; j++) {
              final v = a * (i / 8) + b * (j / 8) + cc * ((8 - i - j) / 8);
              if (v.z.abs() < 0.3) pts.add(v);
            }
          }
        }
      });
      double topAt(double x) {
        var t = 0.0;
        for (final v in pts) {
          if ((v.x - x).abs() < 0.04 && v.y > t) t = v.y;
        }
        return t;
      }
      // The hood's level, then its front edge: the first step from the
      // nose that comes nearly up to it.
      final level = topAt(cb[3] - 0.7);
      var edge = cb[3] - 0.7;
      for (var x = cb[3]; x > cb[3] - 0.7; x -= 0.02) {
        if (topAt(x) >= level - 0.06) {
          edge = x;
          break;
        }
      }
      print('hood level $level edge $edge');
      // Facing out over the nose, the back of her seat on the edge.
      final fig = Node(children: [c.root])
        ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2);
      scene.root.add(fig);
      Vector3? hp;
      var low = 9.0;
      scene.root.visit(Matrix4.identity(), (n, w) {
        if (identical(n, c.joints['hips'])) hp = w.transformed3(Vector3.zero());
      });
      fig.visit(Matrix4.identity(), (n, w) {
        final m = n.mesh;
        if (m == null) return;
        final p = m.positions;
        for (var i = 0; i < p.length; i += 3) {
          final v = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
          if ((v.x - hp!.x).abs() < 0.12 && v.z.abs() < 0.15 && v.y < low) {
            low = v.y;
          }
        }
      });
      print('hips $hp low $low seat ${topAt(edge - _e('BACK', 0.1))} profile ${[for (var x = cb[3]; x > cb[3] - 1.2; x -= 0.1) topAt(x).toStringAsFixed(2)]}');
      fig.position = Vector3(edge - _e('BACK', 0.1) - hp!.x,
          topAt(edge - _e('BACK', 0.1)) + _e('SEAT', 0.13) - hp!.y, 0);
      // (The skinned mesh keeps its standing shape in its positions, so
      // the seat is set from the hips: they sit SEAT above the surface.)
      final look = Vector3(cb[3] - _e('LX', 0.6), _e('LY', 0.7), 0);
      final eye = Platform.environment['SIDEVIEW'] != null
          ? Vector3(cb[3] - 0.9, 0.9, 7)
          : Vector3(cb[3] + _e('D', 4.5), _e('EY', 2.4), 0);
      final aim = look - eye;
      final cam = Camera(yaw: math.atan2(-aim.x, -aim.z),
          pitch: math.atan2(aim.y, math.sqrt(aim.x * aim.x + aim.z * aim.z)),
          fov: _e('FOV', 30), near: 0.05)
        ..position = eye;
      final img = await renderPicture(GpuRenderer(), scene, cam,
          FacetLook.ps1.render.copyWith(fog: false, lowRes: FacetLook.ps1.render.lowRes == 0 ? 0 : 520), 900, 1200);
      Directory(out).createSync(recursive: true);
      File('$out/hood.png').writeAsBytesSync(await pngOf(img));
    });
  });
}
