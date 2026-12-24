// The realistic head's export (master list 10n, a test): a .glb a game
// loads, with the skeleton's own neck and head joints.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/realistic/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  expect(d.getUint32(0, Endian.little), 0x46546C67);
  expect(d.getUint32(8, Endian.little), glb.length);
  final len = d.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  test('the realistic head exports with the skeleton\'s joints', () {
    final e = exportRealisticHead();
    final j = _json(e.glb);
    final nodes = (j['nodes'] as List).cast<Map>();
    final skin = (j['skins'] as List).first as Map;
    final joints = [
      for (final n in skin['joints'] as List) nodes[n as int]['name'],
    ];
    expect(joints, ['chest', 'neck', 'head']);
    for (final n in joints) {
      expect(facetJoints, contains(n));
    }
    final meshes = [for (final m in j['meshes'] as List) (m as Map)['name']];
    expect(
      meshes,
      containsAll([
        'mesh_head',
        'mesh_ears',
        'mesh_hair',
        'mesh_hair_long',
        'mesh_hood',
        'mesh_collar',
        'mesh_beard',
        'mesh_glasses',
        'mesh_lenses',
      ]),
    );
    // Every mesh is skinned.
    for (final m in j['meshes'] as List) {
      final a =
          (((m as Map)['primitives'] as List).first as Map)['attributes']
              as Map;
      expect(
        a.keys,
        containsAll(['POSITION', 'NORMAL', 'JOINTS_0', 'WEIGHTS_0']),
      );
    }
    expect((j['images'] as List).length, 4);
    expect(e.triangles.values.reduce((a, b) => a + b), lessThan(4000));
  });

  test('the same file every time; pieces can be left out', () {
    expect(exportRealisticHead().glb, exportRealisticHead().glb);
    final bare = exportRealisticHead(
      glasses: false,
      beard: false,
      hair: false,
      hood: false,
      collar: false,
    );
    expect(bare.triangles.keys, ['mesh_head', 'mesh_ears']);
  });

  test('the realistic base exports on the skeleton\'s joints', () {
    final e = exportRealisticBase(picture: 64, fine: 1);
    final j = _json(e.glb);
    final nodes = (j['nodes'] as List).cast<Map<String, Object?>>();
    final names = [for (final n in nodes) n['name']];
    for (final joint in const ['chest', 'neck', 'head']) {
      expect(facetJoints, contains(joint));
      expect(names, contains(joint));
    }
    final meshes = (j['meshes'] as List).cast<Map<String, Object?>>();
    expect([for (final m in meshes) m['name']], ['mesh_base', 'mesh_ears']);
    for (final m in meshes) {
      final a = ((m['primitives'] as List).first as Map)['attributes'] as Map;
      for (final k in const [
        'POSITION',
        'NORMAL',
        'TEXCOORD_0',
        'JOINTS_0',
        'WEIGHTS_0',
      ]) {
        expect(a, contains(k));
      }
    }
    expect((j['images'] as List).length, 1);
    expect(e.triangles.values.fold(0, (a, b) => a + b), lessThan(2000));
    // The same file every time.
    expect(exportRealisticBase(picture: 64, fine: 1).glb, e.glb);
    // The bust reaches out to the shoulders.
    final m = buildBaseMesh();
    var wide = 0.0;
    for (var i = 0; i < m.count; i++) {
      wide = wide > m.pos[i * 3].abs() ? wide : m.pos[i * 3].abs();
    }
    expect(wide, inInclusiveRange(170, 230));
  });
}
