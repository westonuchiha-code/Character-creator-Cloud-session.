import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:room_kit/room_kit.dart';
void main() => test('x', () async {
  expect(await GpuRenderer.prepare(), isTrue);
  final rec = ui.PictureRecorder(); final c = ui.Canvas(rec);
  const ids = ['ntdGrassKnee', 'ntdGrassHead', 'ntdCattails', 'ntdPineTall', 'ntdDeadForked'];
  for (final (i, id) in ids.indexed) {
    var d = const RoomDesign(name: 'f', width: 24, depth: 24, floor: 'phGrass', outdoor: true, style: RoomStyle.realistic);
    d = placeObject(d, id, 11, 11, 0).$1!;
    final v = await instantiateRoom(buildRoomModel(d));
    final hi = roomObjectType(id)!.height;
    final s = Scene(sky: 0xFFB4B8B8, ambient: 0xFF90969A, sunDirection: Vector3(-0.5,-1,-0.6), sunColor: 0xFF706C60, fogNear: 200, fogFar: 400)..root.add(v.root);
    final cam = Camera(yaw: 0.4, pitch: -0.15, fov: 45, near: 0.1);
    cam.position = Vector3(0, hi * 0.5, 0) - cam.forward * math.max(2.6, hi * 1.5);
    for (final (j, r) in <dynamic>[Renderer(), GpuRenderer()].indexed) {
      final img = await r.renderImage(s, cam, RenderOptions.clean.copyWith(drawDistance: 300), width: 400, height: 440) as ui.Image;
      c.drawImage(img, ui.Offset(i * 404.0, j * 444.0), ui.Paint());
    }
  }
  final img = await rec.endRecording().toImage(404 * ids.length, 888);
  File(const String.fromEnvironment('OUT')).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}, timeout: const Timeout(Duration(minutes: 4)));
