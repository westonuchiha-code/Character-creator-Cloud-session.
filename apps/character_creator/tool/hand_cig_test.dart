// A close-up: a character's hand raised by the face holding the Room
// Creator's burning cigarette (attached to the hand's bone).
//   OUT=<dir> flutter test tool/hand_cig_test.dart --enable-impeller --enable-flutter-gpu
import 'dart:io';
import 'dart:math' as math;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('hand with cigarette', (tester) async {
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      final d = [...facetBaseDesigns, ...castDesigns]
          .firstWhere((d) => d.name == (Platform.environment['WHO'] ?? 'Redline'), orElse: () => junoDesign);
      final models = PosterModels(inline: true);
      final model = await models.character(d, FacetLook.values.first);
      final c = await instantiateFacet(model);
      holdPose(c, Platform.environment['POSE'] ?? 'drawVape');
      final cig = objectNode(tobaccoObjects.firstWhere((t) => t.id == 'tbCigLit'));
      final holder = Node(children: [cig])
        ..position = Vector3(_e('X', 0), _e('Y', -0.07), _e('Z', 0.02))
        ..rotation = Quaternion.euler(_e('RY', 0) * math.pi / 180,
            _e('RX', 0) * math.pi / 180, _e('RZ', 90) * math.pi / 180);
      c.joints['handR']!.add(holder);
      c.animate(0);
      final scene = Scene(sky: 0xFF8A9AA8, ambient: 0xFFB8B6B4,
          sunDirection: Vector3(0.35, -0.75, -0.55), sunColor: 0xFF5E5A52);
      scene.root.add(c.root);
      Vector3? hand;
      c.root.visit(Matrix4.identity(), (n, w) {
        if (identical(n, c.joints['handR'])) hand = w.transformed3(Vector3.zero());
      });
      final cam = Camera(yaw: _e('YAW', 0.4), pitch: -0.05, fov: 18, near: 0.02);
      cam.position = hand! - cam.forward * _e('DIST', 0.9);
      final img = await renderPicture(GpuRenderer(), scene, cam,
          posterRender(FacetLook.values.first, 480), 700, 700);
      Directory(_out).createSync(recursive: true);
      File('$_out/hand_cig.png').writeAsBytesSync(await pngOf(img));
      c.dispose();
    });
  });
}
