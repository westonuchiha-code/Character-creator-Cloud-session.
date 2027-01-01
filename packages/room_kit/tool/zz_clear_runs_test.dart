import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('runs', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final s = roomSamples.firstWhere((r) => r.name == 'Town streets');
    final d = withTimeOfDay(s.copyWith(wet: 0.7), DayTime.night);
    final v = await instantiateRoom(buildRoomModel(d));
    final scene = Scene(sky: 0xFF101828, fogNear: 60, fogFar: 200)
      ..ambient = 0xFF606878;
    scene.root.add(v.root);
    final r = GpuRenderer();
    for (final (x, z, yaw) in [(0.0, 0.0, 0.0), (10.0, 5.0, 1.6), (-8.0, 12.0, 3.1), (0.0, 20.0, 0.0)]) {
      final cam = Camera(fov: 60)
        ..position = Vector3(x, 1.7, z)
        ..yaw = yaw;
      final pics = <Uint8List>[];
      for (final m in [false, true]) {
        GpuRenderer.mergeClear = m;
        final w = Stopwatch()..start();
        late ui.Image img;
        for (var i = 0; i < 8; i++) {
          img = await r.renderImage(scene, cam, const RenderOptions(), width: 640, height: 480);
          await img.toByteData();
        }
        print('merge $m: ${r.stats.drawCalls} draws ${r.stats.triangles} tris, ${w.elapsedMilliseconds / 8} ms, render ${r.stats.ms}, held ${r.frameBytes}');
        pics.add((await img.toByteData())!.buffer.asUint8List());
        if (m) File('/tmp/claude-0/s/458543304456/scratchpad/cr_$yaw$z.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      }
      var off = 0;
      for (var i = 0; i < pics[0].length; i++) { if (pics[0][i] != pics[1][i]) off++; }
      print('differ $off');
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
