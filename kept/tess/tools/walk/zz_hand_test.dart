import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:creature_collector/src/scene/person_view.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/scene/held_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/files.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('n', () async {
    await GpuRenderer.prepare();
    for (final who in ['road_walker', 'shop_clerk']) {
      final p = await PersonView.load(await exported('$who.glb'), rest: who == 'shop_clerk' ? 'standEasy' : 'benchIdle');
      final held = await HeldView.load(await exported(who == 'road_walker' ? 'item_potion.glb' : 'item_parcel.glb'));
      final r = GpuRenderer(), scene = Scene()..root.add(p.root);
      p.stand(0, 0, 0, 0);
      p.advance(.5);
      for (var i = 0; i <= 66; i++) {
        p.advance(1 / 60, move: 'giveItem');
        held.show(p);
        if (i % 11 != 0) continue;
        for (final side in [0, 1]) {
          final cam = Camera()
            ..position = side == 0 ? Vector3(-1.1, 1.45, 1.5) : Vector3(1.0, 1.5, 1.5);
          final to = Vector3(-.15, 1.15, .35) - cam.position; cam..yaw = math.atan2(-to.x, -to.z)..pitch = math.asin(to.y / to.length)..fov = 35;
          final img = await r.renderImage(scene, cam, worldOptions, width: 480, height: 480);
          File('/tmp/scratch/hand/${who}_${i.toString().padLeft(2, '0')}_$side.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        }
      }
    }
  });
}
