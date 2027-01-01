// Colour variants in one monster file (master list step 5; EXPORTS.md,
// Colour variants): every kind of monster with its type's colourways as
// other colour sets (KHR_materials_variants), each variant's picture the
// same bytes its own export has, every primitive mapped to a material on
// it, engine3d reads it back.
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, glbJsonWithoutShadow;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

/// The bytes of texture [t]'s picture in [glb].
Uint8List _texture(Uint8List glb, Map<String, Object?> json, int t) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final bin = 20 + len + 8;
  final src = ((json['textures']! as List)[t] as Map)['source']! as int;
  final img = (json['images']! as List)[src] as Map;
  final v = (json['bufferViews']! as List)[img['bufferView']! as int] as Map;
  final at = bin + (v['byteOffset'] as int? ?? 0);
  return glb.sublist(at, at + (v['byteLength']! as int));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final type in MonsterKit.types.values) {
    test('${type.id}: its colourways in one file', () async {
      final d = type.start;
      final look = FacetLook.ps1;
      final m = buildMonsterModel(d, look);
      final variants = [
        for (final (name, v) in monsterColourwayVariants(d))
          (name, buildMonsterModel(v, look)),
      ];
      expect(variants, isNotEmpty, reason: 'it has colourways');
      final glb = exportMonsterGlb(m, colourVariants: variants);
      final json = glbJson(glb)!;
      expect(json['extensionsUsed'], contains('KHR_materials_variants'));
      final list = ((json['extras']! as Map)['colourVariants']! as List)
          .cast<Map>();
      expect(list.length, variants.length + 1);
      expect(list.first['texture'], 0);
      for (final (k, (name, v)) in variants.indexed) {
        expect(list[k + 1]['name'], name);
        final own = exportMonsterGlb(v);
        expect(
          _texture(glb, json, list[k + 1]['texture']! as int),
          _texture(own, glbJson(own)!, 0),
          reason: '$name: its own picture',
        );
      }
      final materials = (json['materials']! as List).cast<Map>();
      // (The shadow under it is the same in every one.)
      for (final mesh
          in (glbJsonWithoutShadow(json)['meshes']! as List).cast<Map>()) {
        for (final p in (mesh['primitives']! as List).cast<Map>()) {
          final maps =
              (((p['extensions']! as Map)['KHR_materials_variants']!
                          as Map)['mappings']!
                      as List)
                  .cast<Map>();
          expect(maps.length, variants.length + 1);
          expect(maps.first['material'], p['material']);
          for (final (k, map) in maps.indexed) {
            final mat = materials[map['material']! as int];
            final tex =
                ((mat['pbrMetallicRoughness']! as Map)['baseColorTexture']!
                    as Map)['index'];
            expect(tex, list[k]['texture'], reason: 'variant $k');
          }
        }
      }
      final loaded = await loadGltfModel(glb, name: 'variants');
      expect(loaded.animations, isNotEmpty);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('without variants: no extension', () {
    final glb = exportMonsterGlb(
      buildMonsterModel(spiderType.start, FacetLook.ps1),
    );
    final json = glbJson(glb)!;
    expect(json['extensionsUsed'], isNot(contains('KHR_materials_variants')));
  });
}
