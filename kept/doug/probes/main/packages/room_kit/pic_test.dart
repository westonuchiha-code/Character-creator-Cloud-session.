import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main() { TestWidgetsFlutterBinding.ensureInitialized(); test('p', () async {
  final rec = ui.PictureRecorder(); final c = ui.Canvas(rec); const w = 640.0;
  final r = Renderer();
  for (final (i, (id, yaw)) in [('spHeapBig', 0.5), ('spHeap', 2.4)].indexed) {
    final n = objectNode(roomObjectType(id)!); final b = visibleBounds(n)!;
    final s = Scene(sky: 0xFF8FB4CC, ambient: 0xFF8A8C98, sunDirection: Vector3(-0.3, -1, -0.5), sunColor: 0xFFF0E8DA, fogNear: 60, fogFar: 90)
      ..root.add(Node(mesh: planeMesh(30, 30), material: Surface(color: 0xFF7A6248, lit: false), layer: -2))..root.add(n);
    final cam = flushCamera(b, yaw, -0.3);
    cam.position = cam.position + cam.forward * ((Vector3((b[0]+b[3])/2,(b[1]+b[4])/2,(b[2]+b[5])/2) - cam.position).length * 0.32);
    c.save(); c.translate(i * w, 0); c.clipRect(const ui.Rect.fromLTWH(0, 0, w, w)); await Future<void>.delayed(const Duration(milliseconds: 300));
    r.draw(c, w, w, s, cam, RenderOptions.clean); c.restore();
  }
  await TestWidgetsFlutterBinding.instance.runAsync(() async { final img = await rec.endRecording().toImage((w * 2).toInt(), w.toInt());
  File(Platform.environment['PIC']!).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); });
}); }
