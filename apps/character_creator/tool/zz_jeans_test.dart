import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../packages/character_kit/test/shown_bodies.dart';

// DIR, TAG, BOTTOM, COLORS (json), VIEWS, PIC (plain or empty), SIZE
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    const dir = String.fromEnvironment('DIR');
    const tag = String.fromEnvironment('TAG', defaultValue: 'now');
    const bottom = String.fromEnvironment('BOTTOM', defaultValue: 'low_jeans_bootcut');
    const colors = String.fromEnvironment('COLORS', defaultValue: '{}');
    const views = String.fromEnvironment('VIEWS', defaultValue: 'fqb');
    const pic = String.fromEnvironment('PIC', defaultValue: 'plain');
    const who = String.fromEnvironment('WHO', defaultValue: 'female');
    const topId = String.fromEnvironment('TOP', defaultValue: 'low_tank_ribbed');
    const size = int.fromEnvironment('SIZE', defaultValue: 1024);
    const hgt = int.fromEnvironment('H', defaultValue: 900);
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final j = <String, Object?>{
      'kind': 'character', 'version': 2, 'model': 'realistic', 'name': 'x',
      'body': who, 'outfit': 'cropTank', 'face': {'head': 0, 'age': 0.2},
      'hair': 'none', 'head': 'none', if (topId != '') 'top': topId,
      'bottom': bottom, 'shoes': 'low_shoe_canvas',
      'accessories': {'wrists': 'none', 'neck': 'none'},
      ...shownBodies[who == 'female' ? RealisticSex.female : RealisticSex.male]!,
      'colors': jsonDecode(colors),
      if (pic != '') 'pictures': {'bottom': pic == 'plain' && !const bool.fromEnvironment('OLD') ? 'finer_denim' : pic},
    };
    final glb = realisticGlbJob((j, const ['idle'], false, size));
    File('$dir/$tag.glb').writeAsBytesSync(glb);
    for (final (s, w, h, y, t, yaw) in [
      ('f', 500, hgt, 0.53, 1.12, 0.0),
      ('q', 500, hgt, 0.53, 1.12, 2.5),
      ('b', 500, hgt, 0.53, 1.12, 3.14159),
      ('s', 500, hgt, 0.53, 1.12, 1.5708),
      ('c', 700, 700, 0.93, 0.42, 3.14159),
      ('d', 700, 700, 0.93, 0.42, 0.0),
      ('e', 700, 700, 0.93, 0.42, 2.5),
      ('k', 700, 700, 0.28, 0.58, 2.5),
      ('F', 600, 1350, 0.53, 1.12, 0.0),
      ('Q', 600, 1350, 0.53, 1.12, 2.5),
      ('B', 600, 1350, 0.53, 1.12, 3.14159),
      ('X', 1000, 1350, 0.79, 0.62, 0.0),
      ('Y', 1000, 1350, 0.79, 0.62, 2.5),
      ('Z', 1000, 1350, 0.79, 0.62, 3.14159),
    ]) {
      if (!views.contains(s)) continue;
      final m = await loadGltfModel(glb, name: 'x');
      m.animations['idle']?.apply(0.2);
      const fov = 9.0;
      final cam = Camera(yaw: yaw, pitch: 0.0, fov: fov, near: 0.5);
      cam.position = Vector3(0, y, 0) - cam.forward * (t / 2 / math.tan(fov / 2 * math.pi / 180));
      final img = await r.renderImage(Scene(sky: 0xFF9A9CA2, fogNear: 500, fogFar: 900)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
      File('$dir/${tag}_$s.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      r.clearCache();
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
