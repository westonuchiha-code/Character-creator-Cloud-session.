// A long coat hangs over what is worn under it, in the exported files: its
// skirt is as wide as wide trousers, tassets and full skirts need
// (`hang_over.dart`), so they do not come through it. Read back from the
// character's own .glb, and from an equip set's (EXPORTS.md, Equip set:
// the coat's `overBottoms` file for the bottoms worn), put together as a
// game does and playing the body's clip with the pieces' cloth clips of
// that name; on every base.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// What is worn under it: the widest trousers, plates, a short and a long
/// full skirt, and straight and slim trousers.
const _bottoms = [
  'pants_parachute_shiny',
  'pants_cargo_baggy',
  'armour_tassets',
  'skirt_skater_floral',
  'skirt_long_flowy',
  'pants_track_sidestripe',
  'jeans_skinny',
];

/// How the coat is worn: (its piece's slot, the character).
final _worn = <String, (String, CharacterDesign Function(CharacterDesign))>{
  'open': (pieceOuter, (d) => d.copyWith(outer: 'coat_long', outerOpen: true)),
  'buttoned': (
    pieceOuter,
    (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  ),
  'as the top': (pieceTop, (d) => d.copyWith(top: 'coat_long', outer: null)),
};

/// How far (metres) and how much (share of the points under the coat) may
/// come through: equip_fit_test's everyday poses.
const _deep = 0.005, _share = 0.05;

/// Moments of the walk, besides standing (its clip not played).
const _moments = <double?>[null, 0.0, 0.25, 0.5, 0.75];

/// The triangles of [root]'s skinned meshes [want] (by their corners'
/// bones, most followed first), as they are posed now: one surface, all on
/// one bone (they are looked through whichever leg is under them). [plates]:
/// a piece's last triangles, the dark undersides of its hems, are no cloth
/// (its extras' `shadeTriangles`).
({Float32List at, Float32List normals}) _posed(
  Node root,
  bool Function(String bone, double bindY) want, {
  int plates = 0,
}) {
  final at = <double>[], normals = <double>[];
  root.visit(Matrix4.identity(), (n, _) {
    final skin = n.skin, mesh = n.mesh;
    if (skin == null || mesh == null) return;
    String bone(int i) {
      var best = 0;
      for (var k = 1; k < 4; k++) {
        if (skin.weights[i * 4 + k] > skin.weights[i * 4 + best]) best = k;
      }
      return skin.joints[skin.jointIndices[i * 4 + best]].name;
    }

    for (var t = 0; t < mesh.triangleCount - plates; t++) {
      final c = [for (var k = 0; k < 3; k++) mesh.indices[t * 3 + k]];
      if (!c.every((i) => want(bone(i), skin.bindPositions[i * 3 + 1]))) {
        continue;
      }
      for (final i in c) {
        for (var k = 0; k < 3; k++) {
          at.add(mesh.positions[i * 3 + k]);
          normals.add(mesh.normals[i * 3 + k]);
        }
      }
    }
  });
  return (at: Float32List.fromList(at), normals: Float32List.fromList(normals));
}

PokeResult _through(
  ({Float32List at, Float32List normals}) coat,
  ({Float32List at, Float32List normals}) under,
) {
  final n = coat.at.length ~/ 3, m = under.at.length ~/ 3;
  Float32List one(int count) => Float32List(count * 4)
    ..setAll(0, [for (var i = 0; i < count * 4; i++) i % 4 == 0 ? 1.0 : 0.0]);
  return pokeThrough(
    PosedSurface(
      coat.at,
      coat.normals,
      Uint32List.fromList([for (var i = 0; i < n; i++) i]),
      Uint16List(n * 4),
      one(n),
      rimWithin: 0.02,
    ),
    PosedPoints(under.at, Uint16List(m * 4), one(m), under.normals),
  );
}

Map<String, Node> _named(Node root) {
  final out = <String, Node>{};
  root.visit(Matrix4.identity(), (n, _) {
    if (n.name.isNotEmpty) out.putIfAbsent(n.name, () => n);
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (name, base) in equipBases) {
    test('$name: nothing worn under a long coat comes through it', () async {
      final bad = <String>[];
      final report = StringBuffer();
      List<FacetClip> walk(FacetModel body) => [
        bakeGlbClip('walk', facetRig(body, skinned: true)),
      ];
      void look(
        String what,
        ({Float32List at, Float32List normals}) Function() coat,
        ({Float32List at, Float32List normals}) Function() under,
        void Function(double? at) pose,
      ) {
        for (final at in _moments) {
          pose(at);
          final c = coat(), u = under();
          expect(c.at, isNotEmpty, reason: '$what: no coat');
          expect(u.at, isNotEmpty, reason: '$what: nothing under it');
          final r = _through(c, u);
          final line =
              '$what, ${at == null ? 'standing' : 'walk $at'}: '
              '${(r.deepest * 1000).toStringAsFixed(1)} mm, '
              '${r.poked} of ${r.points}';
          report.writeln(line);
          if (r.deepest > _deep &&
              r.poked >= 3 &&
              r.poked > _share * r.points) {
            bad.add(line);
          }
        }
      }

      for (final MapEntry(key: how, value: (slot, dress)) in _worn.entries) {
        // ---- each as a character's own file.
        for (final b in _bottoms) {
          final model = FacetModel.build(
            dress(base.copyWith(bottom: b)).toSpec(),
            FacetLook.ps1,
          );
          final glb = await loadGltfModel(
            exportFacetGlb(model, clips: walk(model)),
            name: 'character',
          );
          final clip = glb.animations['walk']!;
          final rest = _rest(glb.node);
          look(
            'character, $how over $b',
            () => _posed(glb.node, (j, _) => j.startsWith('cloth_coat')),
            () => _posed(
              glb.node,
              (j, _) =>
                  j.contains('Leg') ||
                  (j.startsWith('cloth_') && !j.startsWith('cloth_coat')),
            ),
            (at) {
              rest();
              if (at != null) clip.apply(clip.duration * at);
              updateSkins(glb.node);
            },
          );
        }
        // ---- and as an equip set's pieces.
        final player = dress(base.copyWith(bottom: _bottoms.first));
        final set = exportEquipSet(
          player,
          outfits: [
            for (final b in _bottoms.skip(1))
              base.copyWith(
                name: b,
                bottom: b,
                outer: null,
                top: 'top_crop_tank',
              ),
          ],
          clips: walk,
        );
        final index = jsonDecode(utf8.decode(set.files[equipSetFile]!)) as Map;
        final items = (index['items']! as List).cast<Map>();
        final coat = items.firstWhere((i) => i['part'] == 'coat_long');
        expect(coat['slot'], slot);
        final body = await loadGltfModel(
          set.files[(index['body']! as Map)['file']]!,
          name: 'body',
        );
        // (What the coat covers all over is hidden under it: EXPORTS.md,
        // `covers`; the bottoms' waistband.)
        final covers = (coat['covers']! as List).toSet();
        final spec = player.toSpec();
        for (final b in items.where((i) => i['slot'] == pieceBottoms)) {
          final over = (coat['overBottoms']! as Map)[b['id']] as Map?;
          expect(over, isNotNull, reason: 'no coat over ${b['id']}');
          final files = [
            for (final f in [over!['file'], b['file']])
              await loadGltfModel(set.files[f]!, name: '$f'),
          ];
          final plates = [
            for (final f in [over['file'], b['file']])
              (glbJson(set.files[f]!)!['extras']! as Map)['shadeTriangles']
                      as int? ??
                  0,
          ];
          final rests = [
            _rest(body.node),
            for (final f in files) _rest(f.node),
          ];
          look(
            'equip set, $how over ${b['part']}',
            // (Not its sleeves: they hang beside the hips.)
            () => _posed(
              files[0].node,
              (j, _) => !j.contains('Arm'),
              plates: plates[0],
            ),
            () => _posed(
              files[1].node,
              (_, y) => !covers.contains(bareTrunkZoneAt(spec, y)),
              plates: plates[1],
            ),
            (at) {
              for (final r in rests) {
                r();
              }
              if (at != null) {
                final clip = body.animations['walk']!;
                clip.apply(clip.duration * at);
                for (final f in files) {
                  f.animations['walk']?.apply(clip.duration * at);
                }
              }
              // (On the body's skeleton: its joints where the body's are.)
              final joints = _named(body.node);
              for (final f in files) {
                final mine = _named(f.node);
                for (final j in facetJoints) {
                  mine[j]!
                    ..position = joints[j]!.position.clone()
                    ..rotation = joints[j]!.rotation.clone();
                }
                updateSkins(f.node);
              }
            },
          );
        }
      }
      // ignore: avoid_print
      print('$name\n$report');
      expect(bad, isEmpty, reason: bad.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 30)));
  }
}

/// Puts every node of [root] back as it is now.
void Function() _rest(Node root) {
  final was = <Node, (Vector3, Quaternion, Vector3)>{};
  root.visit(Matrix4.identity(), (n, _) {
    was[n] = (n.position.clone(), n.rotation.clone(), n.scale.clone());
  });
  return () {
    for (final e in was.entries) {
      e.key
        ..position = e.value.$1.clone()
        ..rotation = e.value.$2.clone()
        ..scale = e.value.$3.clone();
    }
  };
}
