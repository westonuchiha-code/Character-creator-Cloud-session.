import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../packages/character_kit/test/shown_bodies.dart';

// DIR, LIST (ids, comma; id:male for him), MODES (p plain, f finer), VIEWS, COLORS
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    const dir = String.fromEnvironment('DIR');
    const list = String.fromEnvironment('LIST');
    const modes = String.fromEnvironment('MODES', defaultValue: 'pf');
    const views = String.fromEnvironment('VIEWS', defaultValue: 'fq');
    const colors = String.fromEnvironment('COLORS', defaultValue: '{}');
    const tagx = String.fromEnvironment('TAG', defaultValue: '');
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final labels = <String, String>{
      for (final p in FacetParts.lowIn(PartSlot.bottom)) p.id: p.label,
    };
    File('$dir/labels.json').writeAsStringSync(jsonEncode(labels));
    for (final item in list.split(',')) {
      final id = item.split(':').first;
      final who = item.contains(':') ? item.split(':')[1] : 'female';
      for (final mode in modes.split('')) {
        final j = <String, Object?>{
          'kind': 'character', 'version': 2, 'model': 'realistic', 'name': 'x',
          'body': who, 'outfit': 'cropTank', 'face': {'head': 0, 'age': 0.2},
          'hair': 'none', 'head': 'none', 'top': 'low_tank_ribbed',
          'bottom': id, 'shoes': 'low_shoe_canvas',
          'accessories': {'wrists': 'none', 'neck': 'none'},
          ...shownBodies[who == 'female' ? RealisticSex.female : RealisticSex.male]!,
          'colors': jsonDecode(colors),
          'pictures': {'bottom': mode == 'f' ? 'finer_denim' : 'plain'},
        };
        final sw = Stopwatch()..start();
        final glb = realisticGlbJob((j, const ['idle'], false, 1024));
        // ignore: avoid_print
        print('$id $who $mode: ${sw.elapsedMilliseconds} ms, ${glb.length} bytes');
        final tag = '${id}_$who${tagx}_$mode';
        // The body's picture.
        final d = ByteData.sublistView(glb);
        final len = d.getUint32(12, Endian.little);
        final js = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
        final bin = Uint8List.sublistView(glb, 20 + len + 8);
        final im = (js['images'] as List).cast<Map>().firstWhere((m) => m['name'] == 'body');
        final v = (js['bufferViews'] as List)[im['bufferView'] as int] as Map;
        final at = v['byteOffset'] as int? ?? 0;
        File('$dir/${tag}_tex.png').writeAsBytesSync(Uint8List.sublistView(bin, at, at + (v['byteLength'] as int)));
        for (final (s, w, h, y, t, yaw) in [
          ('f', 500, 900, 0.53, 1.12, 0.0),
          ('q', 500, 900, 0.53, 1.12, 2.5),
          ('b', 500, 900, 0.53, 1.12, 3.14159),
          ('s', 500, 900, 0.53, 1.12, 1.5708),
          ('X', 800, 1000, 0.79, 0.62, 0.0),
          ('Y', 800, 1000, 0.79, 0.62, 2.5),
          ('K', 800, 1000, 0.33, 0.62, 0.6),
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
      }
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
