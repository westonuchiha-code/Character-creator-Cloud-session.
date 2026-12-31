// Pictures of the people where they are in the game.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/people_view_test.dart --dart-define=OUT=<folder>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/insides.dart';
import 'package:export_assets/people.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/people');

void main() {
  test("the rival's sister at the table", () async {
    expect(await GpuRenderer.prepare(), isTrue);
    Directory(_out).createSync(recursive: true);
    final d = rivalHouse();
    final view = await instantiateRoom(
      buildRoomModel(d, look: FacetLook.clean),
    );
    const move = 'tableListen';
    final bytes = realisticGlbJob((
      rivalSister().toJson(),
      const [move],
      false,
      1024,
    ));
    final model = await loadGltfModel(bytes, name: 'sister');
    final clip = (glbJson(bytes)['animations']! as List).first as Map;
    final seat =
        ((((clip['extras']! as Map)['everyday']! as Map)['furniture']! as List)
                    .first
                as Map)['at']!
            as List;
    final npc = d.marks.firstWhere((m) => m.kind == MarkKind.npc);
    // (Her root stands where her seat is the chair's.)
    model.node.position = Vector3(npc.x, 0, npc.z - (seat[2] as num));
    Animator(model.animations)
      ..play(model.animations.keys.first, fade: 0)
      ..update(1.5);
    final s = Scene(
      sky: 0xFF101214,
      ambient: 0xFF6E6E70,
      sunDirection: Vector3(-0.4, -0.7, -0.6),
      sunColor: 0xFF55534E,
      fogNear: 200,
      fogFar: 400,
    )..root.add(view.root);
    s.lights.addAll(view.lights);
    s.root.add(model.node);
    for (final (i, (eye, at)) in [
      (Vector3(0.6, 2.0, 3.4), Vector3(-1.5, 0.9, -1.4)),
      (Vector3(-1.1, 1.5, 1.0), Vector3(-1.75, 0.95, -0.8)),
      (Vector3(0.6, 1.0, -0.7), Vector3(-1.75, 0.7, -0.75)),
    ].indexed) {
      final v = (at - eye).normalized();
      final cam = Camera(
        yaw: math.atan2(-v.x, -v.z),
        pitch: math.asin(v.y),
        fov: 55,
        near: 0.05,
      )..position = eye;
      late ui.Image img;
      for (var k = 0; k < 2; k++) {
        img = await GpuRenderer().renderImage(
          s,
          cam,
          RenderOptions.clean,
          width: 1280,
          height: 960,
        );
      }
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/sister_${i + 1}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
