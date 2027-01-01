// The driver poster: a character in the driver's seat seen through the
// open driver's window, one hand on the wheel, the other raised by the
// face holding the Room Creator's burning cigarette.
//   OUT=<dir> flutter test tool/driver_poster_test.dart --enable-impeller --enable-flutter-gpu
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/posters/poster_render.dart';
import 'package:character_creator/src/posters/poster_shoot.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

final _out = Platform.environment['OUT'] ?? '/tmp';
double _e(String k, double d) =>
    double.tryParse(Platform.environment[k] ?? '') ?? d;
Quaternion _q(double x, double y, double z) =>
    Quaternion.axisAngle(Vector3(1, 0, 0), x * math.pi / 180) *
    Quaternion.axisAngle(Vector3(0, 1, 0), y * math.pi / 180) *
    Quaternion.axisAngle(Vector3(0, 0, 1), z * math.pi / 180);

Vector3 _at(Node root, Node n, [Vector3? local]) {
  Vector3? p;
  root.visit(Matrix4.identity(), (m, w) {
    if (identical(m, n)) p = w.transformed3(local ?? Vector3.zero());
  });
  return p!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('driver poster', (tester) async {
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      final who = Platform.environment['WHO'] ?? 'Redline';
      final d = [...facetBaseDesigns, ...castDesigns]
          .firstWhere((d) => d.name == who, orElse: () => junoDesign);
      final body = Platform.environment['BODY'] ?? 'hotHatch';
      final car = await buildCar(
        CarKit.repair(CarDesign(parts: {'body': body})),
      );
      final seat = car.model.seats.firstWhere((s) => s.driver);
      final side = Platform.environment['SIDE'] ?? 'R';
      final c = await instantiateFacet(
        FacetModel.holding(d.toSpec(), FacetLook.ps1,
            left: side != 'L', right: side == 'L'),
      );
      final pose = seatCharacter(c, car, seat);
      final armList = (Platform.environment['ARMS'] ??
              '${_e('UX', -150)}:${_e('UZ', 0)}:${_e('LX', -110)}')
          .split(';');
      final neck0 = c.joints['neck']!.rotation.clone();
      final head0 = c.joints['head']!.rotation.clone();
      for (final arm in armList) {
        final v = arm.split(':').map(double.parse).toList();
      // The window-side arm up by the face, the hand open.
      final s = side;
      c.joints['upperArm$s']!.rotation =
          _q(v[0], _e('UY', 0), v[1]);
      c.joints['lowerArm$s']!.rotation =
          _q(v[2], _e('LY', 0), _e('LZ', 0));
      c.joints['hand$s']!.rotation = _q(_e('HX', 0), _e('HY', 0), _e('HZ', 0));
      c.joints['neck']!.rotation = neck0 *
          _q(0, _e('NY', 25), 0);
      c.joints['head']!.rotation = head0 *
          _q(_e('HDX', 0), _e('HDY', 30), 0);
      c.animate(0);
      final cig = objectNode(
          tobaccoObjects.firstWhere((t) => t.id == 'tbCigLit'));
      cig.scale = Vector3.all(_e('CS', 1));
      c.animate(0);
      final scene = Scene(sky: 0xFFB9C2CC, ambient: 0xFFC4C2C0,
          sunDirection: Vector3(0.35, -0.75, -0.55), sunColor: 0xFF5E5A52);
      scene.root.add(car.root);
      final head = _at(scene.root, c.joints['head']!);
      // The driver's door side, out from the seat, in world space.
      final sx = seat.hip.z >= 0 ? 1.0 : -1.0;
      final hipW = _at(scene.root, car.root, seat.hip);
      final outW = (_at(scene.root, car.root, seat.hip + Vector3(0, 0, sx)) -
              hipW)
          .normalized();
      final fwdW = (_at(scene.root, car.root, seat.hip + Vector3(-1, 0, 0)) -
              hipW)
          .normalized();
      // The cigarette placed in the picture: at the raised hand's tip, on
      // the camera's side, standing up.
      final handW = _at(scene.root, c.joints['hand$s']!);
      final tipW = _at(scene.root, c.joints['hand$s']!, Vector3(0, -0.09, 0));
      print('hand $handW tip $tipW');
      final cigNode = Node(children: [cig])
        ..position = tipW +
            outW * _e('CO', 0.05) +
            fwdW * _e('CF', 0.0) +
            Vector3(0, _e('CU', 0.0), 0)
        ..rotation = _q(_e('CRX', 0), _e('CRY', 0), _e('CRZ', 90));
      scene.root.add(cigNode);
      final ups = (Platform.environment['UPS'] ?? '${_e('UP', 0.02)}').split(',').map(double.parse);
      final fwds = (Platform.environment['FWDS'] ?? '${_e('FWD', 0.15)}').split(',').map(double.parse);
      final dists = (Platform.environment['DISTS'] ?? '${_e('DIST', 1.1)}').split(',').map(double.parse);
      for (final up in ups) {
        for (final fw in fwds) {
          for (final di in dists) {
      final eye = head + outW * di + fwdW * fw + Vector3(0, up, 0);
      final cam = Camera(yaw: 0, pitch: 0, fov: _e('FOV', 34), near: 0.02);
      final aim = head + Vector3(0, _e('AIMY', -0.12), 0) - eye;
      cam.yaw = math.atan2(-aim.x, -aim.z);
      cam.pitch = math.atan2(aim.y, math.sqrt(aim.x * aim.x + aim.z * aim.z));
      cam.position = eye;
      print('hip ${seat.hip} head $head eye $eye out $outW');
      final img = await renderPicture(GpuRenderer(), scene, cam,
          posterRender(FacetLook.ps1, 480), int.parse(Platform.environment['W'] ?? '600'), int.parse(Platform.environment['H'] ?? '800'));
      Directory(_out).createSync(recursive: true);
      File('$_out/driver_${arm.replaceAll(':', '_')}_u${up}_f${fw}_d$di.png').writeAsBytesSync(await pngOf(img));
          }
        }
      }
        scene.root.children.remove(cigNode);
        scene.root.children.remove(car.root);
      }
      car.dispose();
      c.dispose();
    });
  });
}
