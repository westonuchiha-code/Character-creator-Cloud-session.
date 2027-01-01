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
  final grounds = const String.fromEnvironment('G').split(',');
  for (final (i, g) in grounds.indexed) {
    final d = RoomDesign(name: 'f', width: 40, depth: 40, floor: 'phGrass', outdoor: true, style: RoomStyle.realistic,
      paths: [RoomPath(id: 'p', ground: g, width: 6, points: const [(6, 34), (10, 22), (22, 16), (24, 4)])]);
    final v = await instantiateRoom(buildRoomModel(d));
    final s = Scene(sky: 0xFFB4B8B8, ambient: 0xFF90969A, sunDirection: Vector3(-0.5,-1,-0.6), sunColor: 0xFF706C60, fogNear: 200, fogFar: 400)..root.add(v.root);
    for (final (j, (pos, pitch, yaw)) in [(Vector3(-3, 11, 1), -math.pi / 2 + 0.001, 0.0), (Vector3(-6.5, 1.6, 6), -0.35, -0.5)].indexed) {
      final cam = Camera(yaw: yaw, pitch: pitch, fov: 60, near: 0.1)..position = pos;
      final img = await GpuRenderer().renderImage(s, cam, RenderOptions.clean.copyWith(drawDistance: 300), width: 800, height: 640);
      c.drawImage(img, ui.Offset(i * 804.0, j * 644.0), ui.Paint());
    }
  }
  final img = await rec.endRecording().toImage(804 * grounds.length, 1288);
  File(const String.fromEnvironment('OUT')).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}, timeout: const Timeout(Duration(minutes: 4)));
