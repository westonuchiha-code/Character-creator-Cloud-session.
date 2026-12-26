// Kneeling in long clothes, as a game gets it: the character is exported
// (.glb), the file read back, and its clips played with nothing but its
// own joints and plain linear skinning. The long coat, the long skirt and
// the tassets lie down on the legs folded under them and on the floor,
// none of it standing off in the air behind, on every base
// (character_kit cloth_fold.dart; docs/cloth_design.md, Kneeling).
import 'dart:math' as math;

import 'package:character_creator/src/cloth_markers.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

const _moves = ['kneel', 'seizaBow', 'dogeza'];

const _onlyBases = String.fromEnvironment('BASES');

final _wear = <String, CharacterDesign Function(CharacterDesign)>{
  'long coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'open long coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
  'long skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
};

/// The most cloth may stand off (mm at the reference height):
/// manners_moves_test's 55 for the plain Small and Large frames, a little
/// over it on the figures round them, and what the short legs reach.
int _most(String name, String wear, String move) => switch (name) {
  'Small frame' || 'Large frame' => 55,
  'Extreme sliders, short' => _short[wear]![_moves.indexOf(move)],
  _ when name.startsWith('Mini') => move == 'kneel' ? 70 : 110,
  _ => 70,
};

/// The shortest sliders, by [_moves]: bowing, the hips are pitched up over
/// the heels and a coat's back lies high over the floor on them (all of
/// them 24 mm to 180 mm under what they were before the cloth was let
/// fall over the legs).
const _short = {
  'long coat': [30, 170, 210],
  'open long coat': [30, 200, 249],
  'long skirt': [35, 120, 150],
  'tassets': [50, 70, 55],
};

/// The nodes under [root], by name.
Map<String, Node> _named(Node root) {
  final out = <String, Node>{};
  root.visit(Matrix4.identity(), (n, _) {
    if (n.name.isNotEmpty) out.putIfAbsent(n.name, () => n);
  });
  return out;
}

/// The worst standing off of [design]'s clothes (metres at the reference
/// height), by move, in its own file.
Future<Map<String, double>> _standsOff(CharacterDesign design) async {
  final model = buildModelJob((design.toJson(), FacetLook.ps1.index));
  final baker = facetRig(model, skinned: true);
  final glb = exportFacetGlb(
    model,
    clips: [for (final id in _moves) bakeGlbClip(id, baker)],
    faces: false,
  );
  final file = await loadGltfModel(glb, name: 'export');
  final nodes = _named(file.node);
  final rest = {
    for (final n in nodes.values)
      n: (n.position.clone(), n.rotation.clone(), n.scale.clone()),
  };
  // (the figure measured: its joints and its skins' corners are put where
  // the file's joints put them)
  final figure = facetRig(model, skinned: true);
  final check = ClothCheck(figure.root, model);
  final rig = ClothRig.of(model);
  final names = [...facetJoints, ...rig.extraNames];
  final bind = [
    for (final n in facetJoints) model.bindJoints[n]!,
    ...rig.extraBind,
  ];
  final out = <String, double>{};
  for (final id in _moves) {
    final clip = file.animations[id]!;
    for (var t = 0.0; t < clip.duration; t += 0.25) {
      for (final MapEntry(key: n, value: r) in rest.entries) {
        n
          ..position = r.$1.clone()
          ..rotation = r.$2.clone()
          ..scale = r.$3.clone();
      }
      clip.apply(t);
      final worlds = <String, Matrix4>{};
      file.node.visit(Matrix4.identity(), (n, w) {
        if (n.name.isNotEmpty) worlds.putIfAbsent(n.name, () => w.clone());
      });
      for (final n in names) {
        expect(worlds[n], isNotNull, reason: '$n is not in the file');
      }
      for (final n in facetJoints) {
        figure.joints[n]!
          ..position = nodes[n]!.position.clone()
          ..rotation = nodes[n]!.rotation.clone();
      }
      for (final (_, node, _, _) in check.parts) {
        final skin = node.skin!, p = node.mesh!.positions;
        for (var v = 0; v < node.mesh!.vertexCount; v++) {
          final at = Vector3.zero();
          for (var k = v * 4; k < v * 4 + 4; k++) {
            final w = skin.weights[k];
            if (w <= 0) continue;
            final j = skin.jointIndices[k];
            final from =
                Vector3(
                  skin.bindPositions[v * 3],
                  skin.bindPositions[v * 3 + 1],
                  skin.bindPositions[v * 3 + 2],
                ) -
                bind[j];
            at.add(worlds[names[j]]!.transformed3(from) * w);
          }
          p.setAll(v * 3, at.storage);
        }
      }
      out[id] = math.max(out[id] ?? 0, check.standsOff() / check.size);
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (bi, (name, base)) in equipBases.indexed) {
    if (_onlyBases.isNotEmpty && !_onlyBases.split(',').contains('$bi')) {
      continue;
    }
    test('$name: kneeling, long clothes lie down in the file', () async {
      for (final MapEntry(key: wear, value: dress) in _wear.entries) {
        for (final e in (await _standsOff(dress(base))).entries) {
          final mm = (e.value * 1000).round();
          // ignore: avoid_print
          print('$name, $wear, ${e.key}: $mm mm');
          expect(
            mm,
            lessThan(_most(name, wear, e.key)),
            reason: '$name, $wear, ${e.key}: stands off',
          );
        }
      }
    }, timeout: const Timeout(Duration(minutes: 6)));
  }
}
