// Colour variants in one file (master list step 5; EXPORTS.md, Colour
// variants): a character's .glb with other colour sets of it
// (KHR_materials_variants), on every base and both looks. Each variant's
// pictures are the same bytes its own export has, every primitive maps
// to a material on them, and engine3d reads the file back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The bytes of image [i] of [glb] (its BIN chunk after the JSON).
Uint8List _image(Uint8List glb, Map<String, Object?> json, int i) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final bin = 20 + len + 8;
  final img = (json['images']! as List)[i] as Map;
  final v = (json['bufferViews']! as List)[img['bufferView']! as int] as Map;
  final at = bin + (v['byteOffset'] as int? ?? 0);
  return glb.sublist(at, at + (v['byteLength']! as int));
}

Uint8List _textureBytes(Uint8List glb, Map<String, Object?> json, int t) =>
    _image(
      glb,
      json,
      ((json['textures']! as List)[t] as Map)['source']! as int,
    );

void main() {
  for (final look in [FacetLook.ps1, FacetLook.clean]) {
    for (final base in facetBaseDesigns) {
      test('${base.name} ${look.name}: colour variants in one file', () async {
        // (with a see-through jacket's tint too, on one of them)
        final d = base.body == 'slim'
            ? base.copyWith(outer: 'jacket_clear_vinyl')
            : base;
        final model = FacetModel.build(d.toSpec(), look);
        final variants = [
          for (final s in [11, 23]) colourVariantOf(d, s, name: '${d.name} $s'),
        ];
        final vModels = [
          for (final v in variants) FacetModel.build(v.toSpec(), look),
        ];
        for (final m in vModels) {
          expect(facetSameShape(model, m), isTrue, reason: 'same shape');
        }
        final glb = exportFacetGlb(
          model,
          colourVariants: [
            for (final (i, v) in variants.indexed)
              FacetColourVariant(v.name, vModels[i], design: v.toJson()),
          ],
        );
        final json = _json(glb);
        expect(json['extensionsUsed'], contains('KHR_materials_variants'));
        final names = [
          for (final v
              in ((json['extensions']! as Map)['KHR_materials_variants']!
                      as Map)['variants']!
                  as List)
            (v as Map)['name'],
        ];
        expect(names, [d.name, ...variants.map((v) => v.name)]);
        final list = ((json['extras']! as Map)['colourVariants']! as List)
            .cast<Map>();
        expect(list.length, 3);
        final materials = (json['materials']! as List).cast<Map>();

        // Each variant's pictures: the bytes its own export has.
        for (final (i, vm) in vModels.indexed) {
          final own = exportFacetGlb(vm);
          final ownJson = _json(own);
          final tex = (list[i + 1]['textures']! as Map).cast<String, int>();
          for (final (name, ownTex) in [('body', 0), ('face_neutral', 1)]) {
            expect(
              _textureBytes(glb, json, tex[name]!),
              _textureBytes(own, ownJson, ownTex),
              reason: '${variants[i].name}: $name',
            );
          }
          // (every face picture its own export has, by name)
          final ownFaces =
              (((ownJson['extras']! as Map)['faces']! as Map)['textures']!
                      as Map)
                  .cast<String, int>();
          for (final e in ownFaces.entries) {
            expect(
              _textureBytes(glb, json, tex[e.key]!),
              _textureBytes(own, ownJson, e.value),
              reason: '${variants[i].name}: ${e.key}',
            );
          }
          // (and its body page differs from the file's own: other colours)
          expect(
            _textureBytes(glb, json, tex['body']!),
            isNot(_textureBytes(glb, json, 0)),
          );
        }

        // Every primitive: a material per variant, on that variant's
        // pictures. (The shadow under it is the same in every one.)
        for (final mesh
            in (glbJsonWithoutShadow(json)['meshes']! as List).cast<Map>()) {
          for (final p in (mesh['primitives']! as List).cast<Map>()) {
            final maps =
                (((p['extensions']! as Map)['KHR_materials_variants']!
                            as Map)['mappings']!
                        as List)
                    .cast<Map>();
            expect(maps.length, 3, reason: '${mesh['name']}');
            expect(maps[0]['material'], p['material']);
            for (var v = 1; v < 3; v++) {
              final m = materials[maps[v]['material']! as int];
              final t =
                  ((m['pbrMetallicRoughness']! as Map)['baseColorTexture']
                          as Map?)?['index']
                      as int?;
              if (t == null) continue;
              final tex = (list[v]['textures']! as Map).cast<String, int>();
              expect(
                [tex['body'], tex['face_neutral'], tex['gear']],
                contains(t),
                reason: '${mesh['name']} variant $v',
              );
            }
          }
        }
        // (a see-through jacket's tint: each variant's own)
        if (d.outer == 'jacket_clear_vinyl') {
          for (final (i, vm) in vModels.indexed) {
            final m = materials.firstWhere(
              (m) => m['name'] == 'v${i + 1}_$clearLayerPart',
            );
            final c = (m['extras']! as Map)['clear']! as Map;
            expect(c['tintId'], clearLayerTint(vm.spec).id);
          }
        }
        // engine3d reads it back.
        final loaded = await loadGltfModel(glb, name: 'variants');
        expect(loaded.node.children, isNotEmpty);
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }

  test('a variant keeps the person and none of the old clothes\' colours', () {
    for (final d in facetBaseDesigns) {
      for (final seed in [1, 2, 3, 77]) {
        final v = colourVariantOf(d, seed);
        final other = CharacterDesign.random(seed);
        for (final k in colourVariantKeeps) {
          expect(v.colors[k], d.colors[k], reason: '${d.name} $k');
        }
        // (Every other colour is the random design's, and a shade it
        // leaves out is worked out from the new colour, not kept from
        // the old: a green top never keeps an orange top's shade.)
        for (final k in v.colors.keys) {
          if (colourVariantKeeps.contains(k)) continue;
          expect(v.colors[k], other.colors[k], reason: '${d.name} $k');
        }
        for (final k in d.colors.keys) {
          if (colourVariantKeeps.contains(k)) continue;
          expect(v.colors[k], other.colors[k], reason: '${d.name} $k');
        }
      }
    }
  });

  test('a variant of another shape is refused', () {
    final a = FacetModel.build(junoDesign.toSpec());
    final b = FacetModel.build(keiDesign.toSpec());
    expect(facetSameShape(a, b), isFalse);
    expect(
      () => exportFacetGlb(a, colourVariants: [FacetColourVariant('kei', b)]),
      throwsArgumentError,
    );
  });

  test('without variants the file is as before (no extension)', () {
    final m = FacetModel.build(junoDesign.toSpec());
    final json = _json(exportFacetGlb(m));
    expect(json['extensionsUsed'], isNot(contains('KHR_materials_variants')));
    expect((json['extras']! as Map).containsKey('colourVariants'), isFalse);
  });
}
