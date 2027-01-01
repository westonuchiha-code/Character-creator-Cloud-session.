import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/town.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:room_kit/room_kit.dart';
const _in = String.fromEnvironment('IN', defaultValue: '../../assets/exports/town.glb');
const _out = String.fromEnvironment('OUT');
const _fog = bool.fromEnvironment('FOG', defaultValue: true);
// name: from (x, z) plan, heading degrees (0 = north, 90 = east), eye height
const views = <String, (double, double, double, double)>{
  'n1': (-3.0, -78.0, 0, 1.7), 'n2': (-3.0, -78.0, 50, 1.7), 'n3': (-3.0, -78.0, -50, 1.7),
  'n4': (-3.0, -74.0, 0, 3.2), 'n5': (-1.0, -58.0, 0, 1.7), 'n6': (1.0, -40.0, 0, 1.7),
  'w1': (-52.0, 1.0, -90, 1.7), 'w2': (-52.0, 1.0, -45, 1.7), 'w3': (-52.0, 1.0, -135, 1.7),
  'w4': (-40.0, 3.0, -90, 1.7),
  's1': (-23.0, 28.0, 180, 1.7), 's2': (-5.0, 28.0, 180, 1.7), 's3': (12.0, 34.0, 180, 1.7),
  's4': (28.0, 16.0, 160, 1.7), 's5': (28.0, 16.0, 120, 1.7),
  'e1': (40.0, 5.0, 90, 1.7), 'e2': (40.0, -10.0, 90, 1.7), 'e3': (40.0, -30.0, 60, 1.7),
  'e4': (20.0, -42.0, 30, 1.7), 'e5': (10.0, -60.0, 60, 1.7),
  'g1': (-36.0, -18.0, -60, 1.7), 'g2': (-22.0, -45.0, -60, 1.7), 'g3': (-14.0, -65.0, -45, 1.7), 'g4': (-44.0, -8.0, -60, 1.7),
};
void main() => test('edges', () async {
  expect(await GpuRenderer.prepare(), isTrue);
  Directory(_out).createSync(recursive: true);
  final d = firstTown();
  final root = await loadGltf(File(_in).readAsBytesSync(), name: 't');
  root.visit(Matrix4.identity(), (n, _) { if (_fog && (n.name == 'area_backdrop' || n.name.startsWith('sky_'))) n.visible = false; });
  final s = Scene(); applyLook(s, lightingLooks.firstWhere((l) => l.id == 'fog'));
  s..sky = 0xFF8E9698..skyHorizon = 0xFFA2A9A8..fogColor = 0xFFA2A9A8..ambient = 0xFF6E767C..sunColor = 0xFF45463F..fogNear = 9..fogFar = 85;
  s.root.add(root);
  final r = GpuRenderer();
  const w = 640, h = 400; const cols = 3; final rows = (views.length / cols).ceil();
  final rec = ui.PictureRecorder(); final c = ui.Canvas(rec); var i = 0;
  for (final e in views.entries) {
    final (x, z, deg, up) = e.value; final (px, pz) = placed(x, z);
    final a = deg * math.pi / 180;
    final cam = Camera(yaw: -a, pitch: -0.03, fov: 60, near: 0.1)..position = Vector3(px, walkSoilAtGrid(d, (x + 60) * 2, (z + 82) * 2) + up, pz);
    late ui.Image img; for (var q = 0; q < 2; q++) img = await r.renderImage(s, cam, RenderOptions.clean.copyWith(drawDistance: 85), width: w, height: h);
    c.drawImage(img, ui.Offset(i % cols * (w + 4.0), i ~/ cols * (h + 24.0)), ui.Paint());
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 16))..addText('${e.key}'); final p = b.build()..layout(const ui.ParagraphConstraints(width: 300));
    c.drawParagraph(p, ui.Offset(i % cols * (w + 4.0), i ~/ cols * (h + 24.0) + h)); i++;
    File('$_out/${e.key}.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  }
  final img = await rec.endRecording().toImage(cols * (w + 4), rows * (h + 24));
  File('$_out/all.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}, timeout: const Timeout(Duration(minutes: 9)));
