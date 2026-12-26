// Large close views of the non-anime figures from every side, drawn
// from their exported .glb files read back, to look for faults.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_ps2_faults_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=SET=head,neck,torso,hips,feet,full]
//
// (The hips' side views hold the arms out, clear of the seat.)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/ps2');
const _set = String.fromEnvironment(
  'SET',
  defaultValue: 'head,torso,hips,feet,full',
);
const _bg = 0xFF9A9CA2;

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('close views from every side', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    // (Each figure is exported and read back once, then turned.)
    final made = <RealisticSex, (dynamic, dynamic)>{};
    for (final sex in RealisticSex.values) {
      final e = exportRealisticBody(
        RealisticDesign.dressed(name: sex.label, sex: sex),
      );
      final path = '$_out/faults_${sex.name}.glb';
      File(path).writeAsBytesSync(e.glb);
      made[sex] = (
        e,
        await loadGltfModel(File(path).readAsBytesSync(), name: sex.label),
      );
    }
    for (final set in _set.split(',')) {
      const n = 6;
      final w = set == 'full' ? 300 : 340, h = set == 'full' ? 620 : 400;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
      for (final (row, sex) in RealisticSex.values.indexed) {
        final (e, m) = made[sex]!;
        final sp = e.body.spec;
        final (at, span, pitch) = switch (set) {
          'head' => (Vector3(0, sp.height - 0.20, 0.0), 0.50, -0.05),
          'neck' => (Vector3(0, sp.height - 0.27, 0.0), 0.30, 0.0),
          'torso' => (Vector3(0, sp.chestY, 0), 0.78, -0.05),
          'hips' => (Vector3(0, sp.hipsY - 0.05, 0), 0.70, -0.05),
          'feet' => (Vector3(0, 0.14, 0.03), 0.46, -0.25),
          _ => (Vector3(0, sp.height / 2, 0), 1.98, -0.03),
        };
        for (var i = 0; i < n; i++) {
          final yaw = const [0, 45, 90, 135, 180, 270][i] * math.pi / 180;
          for (final (j, s) in const [
            ('upperArmL', 1.0),
            ('upperArmR', -1.0),
          ]) {
            _find(m.node, j)!.rotation = Quaternion.axisAngle(
              Vector3(0, 0, 1),
              s * (set == 'hips' && i % 4 != 0 ? 70 : 8) * math.pi / 180,
            );
          }
          const fov = 22.0;
          final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
          cam.position =
              at - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
          final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
            ..root.add(m.node);
          final img = await r.renderImage(
            scene,
            cam,
            FacetLook.clean.render.copyWith(fog: false),
            width: w,
            height: h,
          );
          canvas.drawImage(
            img,
            ui.Offset(i * (w + 4.0), row * (h + 4.0)),
            ui.Paint(),
          );
          r.clearCache();
        }
      }
      final out = await rec.endRecording().toImage(
        n * (w + 4),
        RealisticSex.values.length * (h + 4),
      );
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/faults_$set.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
