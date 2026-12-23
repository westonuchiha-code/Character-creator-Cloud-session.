// The tail lamps of every body from behind, as exported (each .glb read
// back, switched by CarGlbSwitches, drawn by the GPU renderer): off, the
// lights on (tails dim) and on the brakes, by day and at night. One PNG a
// view (<body>_<state>_<day|night>.png); run it on two checkouts to
// compare.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/brake_light_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
final _renderer = GpuRenderer();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test(
    'tail lamps from behind',
    timeout: const Timeout(Duration(minutes: 20)),
    () async {
      Directory(_out).createSync(recursive: true);
      for (final d in CarKit.presets) {
        final glb = exportCarGlb(buildCarModel(d), look: FacetLook.clean);
        final root = (await loadGltfModel(glb, name: d.body)).node;
        final sw = CarGlbSwitches(root, glb);
        // (The car's own pages carry the sun baked in: at night a game
        // lights them by the scene; the lit lamps stay unlit.)
        final baked = <Surface>{};
        root.visit(Matrix4.identity(), (n, w) {
          final m = n.material;
          if (m != null && !m.lit && !n.name.endsWith('.lit')) baked.add(m);
        });
        var lo = 1e9, hi = -1e9, top = 0.0;
        root.visit(Matrix4.identity(), (n, w) {
          final p = n.mesh?.positions;
          if (p == null) return;
          for (var i = 0; i + 2 < p.length; i += 3) {
            final v = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
            lo = math.min(lo, v.z);
            hi = math.max(hi, v.z);
            top = math.max(top, v.y);
          }
        });
        for (final (state, lights) in [
          ('off', CarLights.off),
          ('tails', CarLights.night),
          ('brake', const CarLights(beam: Beam.low, brake: true)),
        ]) {
          sw.lights = lights;
          for (final night in [false, true]) {
            for (final m in baked) {
              m.lit = night;
            }
            final s = Scene(
              sky: night ? 0xFF0A0D18 : 0xFF9CB4CC,
              ambient: night ? 0xFF262A36 : 0xFFB0B4BC,
              sunColor: night ? 0xFF283040 : 0xFFE8E0D0,
              sunDirection: Vector3(-0.4, -1, 0.5),
              fogNear: 200,
              fogFar: 300,
            )..root.add(root);
            final at = Vector3(0, top * 0.45, lo);
            final from = at + Vector3(0.9, 0.6, -4.2);
            final dd = at - from;
            final cam = Camera(
              yaw: math.atan2(-dd.x, -dd.z),
              pitch: math.asin(dd.y / dd.length),
              fov: 34,
              near: 0.05,
            )..position = from;
            final img = await _renderer.renderImage(
              s,
              cam,
              RenderOptions.clean,
              width: 360,
              height: 270,
            );
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$_out/${d.body}_${state}_${night ? 'night' : 'day'}.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
            s.root.children.clear();
          }
        }
      }
    },
  );
}
