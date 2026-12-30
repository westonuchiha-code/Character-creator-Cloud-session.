// Lit lamps' halos on every body at night, as exported (each .glb read
// back, switched by CarGlbSwitches, drawn by the GPU renderer): from in
// front, off its corner, behind and far down the road, each without and
// with them. One PNG a body (halo_<body>[_<name>].png).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/lamp_halo_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=PARTS=headlights:popUp,noseStrip:lightStrip] \
//     [--dart-define=NAME=popup] [--dart-define=BODIES=hotHatch]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _parts = String.fromEnvironment('PARTS');
const _name = String.fromEnvironment('NAME');
const _bodies = String.fromEnvironment('BODIES');
final _renderer = GpuRenderer();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test('lit lamps', timeout: const Timeout(Duration(minutes: 20)), () async {
    Directory(_out).createSync(recursive: true);
    for (final b in carBodies) {
      if (_bodies.isNotEmpty && !_bodies.split(',').contains(b.id)) continue;
      final d = CarKit.repair(
        CarDesign(
          parts: {
            'body': b.id,
            for (final p in _parts.split(','))
              if (p.contains(':')) p.split(':')[0]: p.split(':')[1],
          },
        ),
      );
      final glb = exportCarGlb(buildCarModel(d), look: FacetLook.clean);
      final root = (await loadGltfModel(glb, name: d.body)).node;
      final sw = CarGlbSwitches(root, glb);
      root.visit(Matrix4.identity(), (n, w) {
        final m = n.material;
        if (m == null || m.clear != null || n.name.endsWith('.lit')) return;
        m.lit = true;
      });
      sw.lights = const CarLights(
        beam: Beam.high,
        brake: true,
        reverse: true,
        indicate: Indicate.hazard,
        fogs: true,
        roof: true,
      );
      const cw = 420, ch = 300;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      final views = [
        (Vector3(0, 1.1, 5.2), Vector3(0, 0.7, 1.4)),
        (Vector3(-3.6, 1.3, 4.6), Vector3(-0.2, 0.7, 0.9)),
        (Vector3(1.4, 1.2, -5.0), Vector3(0, 0.8, -1.2)),
        (Vector3(-2.5, 1.4, 26), Vector3(0, 0.8, 1.4)),
      ];
      for (final (row, (from, at)) in views.indexed) {
        for (final (col, on) in [false, true].indexed) {
          sw.halos = on;
          final s = Scene(
            sky: 0xFF0A0D18,
            ambient: 0xFF3A4050,
            sunColor: 0xFF303848,
            sunDirection: Vector3(-0.4, -1, -0.5),
            fogNear: 200,
            fogFar: 300,
          )..root.add(root);
          final dd = at - from;
          final cam = Camera(
            yaw: math.atan2(-dd.x, -dd.z),
            pitch: math.asin(dd.y / dd.length),
            fov: row == 3 ? 12 : 34,
            near: 0.05,
          )..position = from;
          final img = await _renderer.renderImage(
            s,
            cam,
            RenderOptions.clean,
            width: cw,
            height: ch,
          );
          canvas.drawImage(
            img,
            ui.Offset(col * cw + 0.0, row * ch + 0.0),
            ui.Paint(),
          );
          s.root.children.clear();
        }
      }
      final sheet = await rec.endRecording().toImage(cw * 2, ch * views.length);
      final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/halo_${b.id}${_name.isEmpty ? '' : '_$_name'}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}
