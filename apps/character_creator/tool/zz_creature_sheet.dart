// Scratch: close pictures of faces from the exported .glb, one for each
// (row, face picture) of a list given as JSON (D/rows.json):
// [{"name": .., "design": {..}, "faces": ["face_neutral", ..]}, ..]
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../packages/character_kit/test/shown_bodies.dart';

// [glb] with face picture [name] on its face material.
(Uint8List, double) withFace(Uint8List glb, String name) {
  final d = ByteData.sublistView(glb);
  final len = d.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  final faces = (j['extras'] as Map)['faces'] as Map;
  final t = (faces['textures'] as Map)[name] as int?;
  if (t == null) throw StateError('no face $name');
  final m = (j['materials'] as List).firstWhere((m) => m['name'] == 'face');
  ((m['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map)['index'] = t;
  final node = (j['nodes'] as List).firstWhere((n) => n['name'] == 'body_face');
  final prim = (((j['meshes'] as List)[node['mesh'] as int] as Map)['primitives'] as List)[0] as Map;
  final acc = (j['accessors'] as List)[(prim['attributes'] as Map)['POSITION'] as int] as Map;
  final y = (((acc['min'] as List)[1] as num) + ((acc['max'] as List)[1] as num)) / 2;
  var text = utf8.encode(jsonEncode(j));
  final pad = (4 - text.length % 4) % 4;
  final rest = glb.sublist(20 + len);
  final out = BytesBuilder()
    ..add(glb.sublist(0, 8))
    ..add((ByteData(4)..setUint32(0, 20 + text.length + pad + rest.length, Endian.little)).buffer.asUint8List())
    ..add((ByteData(4)..setUint32(0, text.length + pad, Endian.little)).buffer.asUint8List())
    ..add(glb.sublist(16, 20))
    ..add(text)
    ..add(List.filled(pad, 0x20))
    ..add(rest);
  return (out.toBytes(), y.toDouble());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    const dir = String.fromEnvironment('D');
    final rows = jsonDecode(File('$dir/rows.json').readAsStringSync()) as List;
    for (final (k, row) in rows.indexed) {
      final j = (row['design'] as Map).cast<String, Object?>();
      final d = onShown(RealisticDesign.fromJson(j));
      final glb = exportRealisticBody(d, picture: 512, faceSets: FaceSets.small).glb;
      if (k == 0) File('$dir/first.glb').writeAsBytesSync(glb);
      for (final (c, name) in (row['faces'] as List).cast<String>().indexed) {
        final (b, y) = withFace(glb, name);
        final m = await loadGltfModel(b, name: 'x');
        const fov = 18.0;
        final cam = Camera(yaw: (row['yaw'] as num?)?.toDouble() ?? 0.22, pitch: -0.03, fov: fov, near: 0.02);
        cam.position = Vector3(0, y - 0.012, 0) - cam.forward * (0.27 / 2 / math.tan(fov / 2 * math.pi / 180));
        final g = await r.renderImage(
          Scene(sky: 0xFF9A9CA2, fogNear: 50, fogFar: 90)..root.add(m.node),
          cam,
          FacetLook.clean.render.copyWith(fog: false),
          width: 400,
          height: 400,
        );
        File('$dir/o${k}_$c.png').writeAsBytesSync((await g.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        r.clearCache();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
