// The export standard (apps/character_creator/EXPORTS.md): what other
// games and tools can count on in a character's .glb. Change that file
// with this test.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show Matrix4, loadGltfModel;
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  expect(bd.getUint32(0, Endian.little), 0x46546C67, reason: 'glTF magic');
  expect(bd.getUint32(4, Endian.little), 2, reason: 'glTF 2');
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  test('a character .glb keeps the export standard', () {
    expect(facetJoints, [
      'hips', 'spine', 'chest', 'neck', 'head', //
      'upperArmL', 'lowerArmL', 'handL', 'upperArmR', 'lowerArmR', 'handR',
      'upperLegL', 'lowerLegL', 'footL', 'upperLegR', 'lowerLegR', 'footR',
    ]);
    for (final spec in facetBaseSet) {
      for (final look in FacetLook.values) {
        final model = FacetModel.build(spec, look);
        final whole = _json(exportFacetGlb(model));
        final why = '${spec.name} ${look.name}';
        // Its shadow on the ground is the file's last node, unskinned;
        // the rest is the character.
        final shadow = (whole['nodes'] as List).last as Map;
        expect(shadow['name'], endsWith('_shadow'), reason: why);
        expect(shadow['skin'], isNull, reason: why);
        final json = glbJsonWithoutShadow(whole);
        expect((json['asset'] as Map)['version'], '2.0');
        final extras = json['extras'] as Map;
        expect(extras['units'], 'metres', reason: why);
        expect(extras['up'], '+Y', reason: why);
        expect(extras['forward'], '+Z', reason: why);
        expect(extras['look'], look.name, reason: why);
        expect(extras['joints'], facetJoints, reason: why);
        expect(extras['faceMaterial'], 'face', reason: why);
        expect(extras['animationFps'], 30, reason: why);
        expect(
          extras['textureFilter'],
          // Unfiltered pixels up to 720; filtered for 1080 and Clean.
          {FacetLook.r1080, FacetLook.clean}.contains(look)
              ? 'linear'
              : 'nearest',
          reason: why,
        );
        expect(extras['height'] as num, inInclusiveRange(1.0, 2.2));
        for (final k in [
          'character',
          'hipsY',
          'triangles',
          'vertices',
          'textureSize',
          'textureSizes',
          'vertexColors',
        ]) {
          expect(extras.containsKey(k), isTrue, reason: '$why: $k');
        }
        expect(json['extensionsUsed'], contains('KHR_materials_unlit'));

        final nodes = (json['nodes'] as List).cast<Map>();
        final names = [for (final n in nodes) n['name']];
        // The root, then the joints by name, hips on top.
        expect(names.sublist(1, 1 + facetJoints.length), facetJoints);
        // Under the root: the hips, then the mesh nodes.
        final top = (nodes.first['children'] as List).cast<int>();
        expect(top.first, 1, reason: '$why: hips on top');
        for (final i in top.skip(1)) {
          expect(nodes[i]['mesh'], isNotNull, reason: why);
        }
        // Skin 0 is the character's; skin 1 only carries the hand
        // shapes it is not built with (hand_export.dart). Moving parts
        // are plain nodes on their joints (mover_export.dart).
        final skins = json['skins'] as List;
        expect(skins, hasLength(2));
        for (final n in nodes.where((n) => n['mesh'] != null)) {
          final name = n['name'] as String;
          final ex = (n['extras'] as Map?) ?? const {};
          if (name.startsWith('mover_')) {
            expect(n['skin'], isNull, reason: '$why: $name unskinned');
            continue;
          }
          final hiddenHand = ex['part'] == 'hand' && ex['visible'] == false;
          expect(n['skin'], hiddenHand ? 1 : 0, reason: '$why: $name skinned');
          expect(name, startsWith('mesh_'));
        }
        final materials = [
          for (final m in json['materials'] as List) (m as Map)['name'],
        ];
        expect(materials, containsAll(['body', 'face', 'hair']), reason: why);
        expect(json['animations'], isNull, reason: '$why: no clips');
        // Collision: a capsule standing on y = 0 round the middle.
        final r = extras['capsuleRadius'] as num;
        final h = extras['capsuleHeight'] as num;
        expect(r, inInclusiveRange(0.12, 0.45), reason: why);
        expect(h, greaterThanOrEqualTo(2 * r - 1e-4), reason: why);
        expect(h, closeTo(extras['height'] as num, 1e-4), reason: why);
      }
    }
  });

  test('a character .glb carries its design and loads back', () {
    for (final d in [junoDesign, keiDesign]) {
      final json = d.toJson();
      final glb = exportFacetGlb(FacetModel.build(d.toSpec()), design: json);
      final back = glbDesign(glb);
      expect(back, isNotNull, reason: d.name);
      // The same JSON as its .character.json, and the same design.
      expect(jsonEncode(back), jsonEncode(json), reason: d.name);
      expect(
        jsonEncode(CharacterDesign.fromJson(back!).toJson()),
        jsonEncode(json),
        reason: d.name,
      );
      // (Without a design, there is none to read; not a .glb: null.)
      expect(glbDesign(exportFacetGlb(FacetModel.build(d.toSpec()))), isNull);
      expect(glbDesign(Uint8List.fromList(utf8.encode('{}'))), isNull);
    }
  });

  test('the design in the extras leaves the model as it was', () {
    final model = FacetModel.build(junoDesign.toSpec());
    final plain = exportFacetGlbInfo(model).json;
    final withDesign = exportFacetGlbInfo(
      model,
      design: junoDesign.toJson(),
    ).json;
    for (final k in ['nodes', 'meshes', 'accessors', 'bufferViews', 'skins']) {
      expect(jsonEncode(withDesign[k]), jsonEncode(plain[k]), reason: k);
    }
  });

  test('gear names say no word twice', () {
    expect(gearName(const WeaponDesign('steelPen', 'steel')), 'Steel pen');
    for (final kind in WeaponKind.values) {
      for (final t in weaponTypesOf(kind)) {
        for (final cw in t.colourways) {
          final d = WeaponDesign(t.id, cw.id);
          final name = gearName(d);
          final words = name.toLowerCase().split(' ');
          for (var i = 1; i < words.length; i++) {
            expect(words[i], isNot(words[i - 1]), reason: name);
          }
          final json = _json(exportGearGlb(d)!);
          expect((json['nodes'] as List).first['name'], name);
          expect((json['extras'] as Map)['gear'], name);
        }
      }
    }
  });

  test('clips: a sidecar for engines that drop extras; attach tracks', () {
    final model = FacetModel.build(facetBaseSet.first, FacetLook.ps1);
    FacetClip clip(String name, bool loop) {
      final times = Float32List.fromList([0, 0.5]);
      return FacetClip(
        name: name,
        times: times,
        rotations: {
          for (final j in facetJoints)
            j: Float32List.fromList([0, 0, 0, 1, 0, 0, 0, 1]),
        },
        hips: Float32List.fromList([0, 1, 0, 0, 1, 0]),
        attachRotations: {
          'shield_L': Float32List.fromList([
            0,
            0,
            0,
            1,
            0.3826834,
            0,
            0,
            0.9238795,
          ]),
        },
        extras: {
          'moveId': name,
          'loop': loop,
          'duration': 0.5,
          'group': 'idle',
        },
      );
    }

    final glb = exportFacetGlb(
      model,
      clips: [clip('idle', true), clip('hit', false)],
      extras: {
        'clipSet': {'set': 'game'},
      },
    );
    final side = glbClipsSidecar(glb)!;
    expect(side['kind'], 'clips');
    expect(side['clipSet'], {'set': 'game'});
    final clips = (side['clips'] as List).cast<Map>();
    expect([for (final c in clips) c['name']], ['idle', 'hit']);
    expect([for (final c in clips) c['loop']], [true, false]);
    expect(clips.first['group'], 'idle');
    expect(jsonDecode(utf8.decode(glbClipsSidecarBytes(glb)!)), side);
    // No clips, no sidecar.
    expect(glbClipsSidecar(exportFacetGlb(model)), isNull);
    // The attach rotation is keyed on the shield_L node.
    final json = _json(glb);
    final nodes = (json['nodes'] as List).cast<Map>();
    final anim = (json['animations'] as List).first as Map;
    final shield = [
      for (final ch in (anim['channels'] as List).cast<Map>())
        if (nodes[ch['target']['node'] as int]['name'] == 'shield_L')
          ch['target']['path'],
    ];
    expect(shield, ['rotation']);
  });

  test('weapons and shields export as their own .glb', () async {
    for (final kind in WeaponKind.values) {
      for (final t in weaponTypesOf(kind)) {
        final design = WeaponDesign(t.id);
        final glb = exportGearGlb(design)!;
        final json = _json(glb);
        final why = t.id;
        final extras = json['extras'] as Map;
        expect(extras['kind'], 'weapon', reason: why);
        expect(extras['weaponKind'], kind.name, reason: why);
        expect(extras['units'], 'metres', reason: why);
        expect(extras['up'], '+Y', reason: why);
        expect(extras['textureFilter'], 'nearest', reason: why);
        expect(json['extensionsUsed'], contains('KHR_materials_unlit'));
        final hold = kind == WeaponKind.shield ? 'strap' : 'grip';
        expect(extras['holdNode'], hold, reason: why);
        final nodes = (json['nodes'] as List).cast<Map>();
        final root = nodes.first;
        final kids = [
          for (final i in (root['children'] as List).cast<int>()) nodes[i],
        ];
        // One mesh; a gun's parts that move are one each, all listed.
        final parts = ((extras['gun'] as Map?)?['parts'] as Map?)?.keys ?? [];
        expect(parts.isNotEmpty, kind == WeaponKind.gun, reason: why);
        expect(
          [
            for (final n in kids)
              if (n['mesh'] != null) n['name'],
          ],
          [kind == WeaponKind.shield ? 'mesh_shield' : 'mesh_weapon', ...parts],
          reason: why,
        );
        final grip = kids.singleWhere((n) => n['name'] == hold);
        // An empty node at the origin: where it is held (or strapped on).
        expect(grip['mesh'], isNull, reason: why);
        expect(grip['translation'], isNull, reason: why);
        final meshes = (json['meshes'] as List).cast<Map>();
        expect(meshes, hasLength(1 + parts.length), reason: why);
        for (final p in meshes.expand((m) => m['primitives'] as List)) {
          final a = (p as Map)['attributes'] as Map;
          expect(a.keys, containsAll(['POSITION', 'COLOR_0', 'TEXCOORD_0']));
        }
        expect(json['images'], hasLength(1), reason: why);
        // It can be rebuilt from the .glb alone.
        final back = WeaponDesign.fromJson(glbDesign(glb))!;
        expect(jsonEncode(back.toJson()), jsonEncode(design.toJson()));
        // It opens (engine3d's glTF reader), every triangle there.
        final loaded = await loadGltfModel(glb, name: why);
        var tris = 0;
        loaded.node.visit(Matrix4.identity(), (n, _) {
          tris += n.mesh?.triangleCount ?? 0;
        });
        expect(tris, extras['triangles'], reason: why);
        // A sword's grip is within its handle; a shield's strap behind
        // its face.
        final (lo, hi) = readExportBounds(extras['bounds'])!;
        for (var a = 0; a < 3; a++) {
          expect(lo[a], lessThanOrEqualTo(0.06), reason: '$why axis $a');
          expect(hi[a], greaterThanOrEqualTo(-0.06), reason: '$why $a');
        }
      }
    }
  });
}
