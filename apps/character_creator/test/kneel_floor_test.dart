// Kneeling down ('kneel') on every base of the Character Creator, both
// extreme sliders and the low-poly realistic bodies: the figure is on the
// floor the whole way down (never in the air, never under it), with its
// knees on it once they bear, and nothing jumps from picture to picture.
// Read off the figure's own skins, and off the .glb a game gets.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart' show facetGlbJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// The lowest of the figure under [model], and of its knees: the shins'
/// and the thighs' own corners within a hand of a knee joint.
({double all, double knees}) _lows(Node model) {
  final world = <Node, Matrix4>{};
  model.visit(Matrix4.identity(), (n, m) => world[n] = m.clone());
  final knees = [
    for (final e in world.entries)
      if (e.key.name.startsWith('lowerLeg')) e.value.getTranslation(),
  ];
  var all = double.infinity, knee = double.infinity;
  for (final n in world.keys.toList()) {
    final skin = n.skin, mesh = n.mesh;
    if (skin == null || mesh == null || !n.visible) continue;
    skin.update(mesh, world[n]!, world);
    final m = world[n]!, p = mesh.positions;
    for (var v = 0; v < p.length; v += 3) {
      final at = m.transformed3(Vector3(p[v], p[v + 1], p[v + 2]));
      all = math.min(all, at.y);
      if (knees.any((k) => (k - at).length < 0.16)) knee = math.min(knee, at.y);
    }
  }
  return (all: all, knees: knee);
}

/// [size]: how tall the figure is beside an ordinary one (the tallest
/// slider's knees are let stand as much higher).
void _check(
  String name,
  Node node,
  AnimationClip clip, {
  double size = 1,
  double seated = 0.08,
}) {
  final hips = <Node>[];
  node.visit(Matrix4.identity(), (n, _) {
    if (n.name == 'hips') hips.add(n);
  });
  double? before;
  for (var k = 0; k <= 72; k++) {
    final t = math.min(k / 60, clip.duration - 1e-6);
    clip.apply(t);
    final y = hips.first.position.y;
    if (before != null) {
      expect((y - before).abs(), lessThan(0.06 * size), reason: '$name $t');
    }
    before = y;
    if (k % 3 != 0) continue;
    final low = _lows(node);
    final why = '$name at ${t.toStringAsFixed(2)} s';
    expect(low.all, greaterThan(-0.012), reason: 'under the floor: $why');
    expect(low.all, lessThan(0.012), reason: 'in the air: $why');
    if (t >= 0.65) {
      // (as the feet are laid back it rolls over its shins; the bases sit
      // on thick shoes with their knees a little up)
      final most = t > 0.8 ? (t < 1.1 ? 0.08 : seated) : 0.045;
      expect(low.knees, lessThan(most * size), reason: 'knees up: $why');
    }
  }
}

void main() {
  test('kneel stays on the floor on every base', () {
    for (final (name, design) in equipBases) {
      final rig = facetRig(
        FacetModel.build(design.toSpec(), FacetLook.ps1),
        skinned: true,
      );
      _check(
        name,
        rig.root,
        buildClip(moveById('kneel')!, rig),
        size: math.max(1, rig.joints['hips']!.position.y / 0.95),
      );
    }
  });

  for (final sex in RealisticSex.values) {
    test('kneel stays on the floor in the .glb: ${sex.label}', () async {
      final file = await loadGltfModel(
        realisticGlbJob((
          RealisticDesign.dressed(sex: sex).toJson(),
          const ['kneel'],
          false,
          64,
        )),
        name: sex.name,
      );
      _check(sex.name, file.node, file.animations['kneel']!, seated: 0.045);
    });
  }

  test(
    'kneel stays on the floor in a base\'s .glb',
    timeout: const Timeout(Duration(minutes: 5)),
    () async {
      final (name, design) = equipBases.first;
      final file = await loadGltfModel(
        facetGlbJob((design.toJson(), FacetLook.ps1.index)),
        name: 'base',
      );
      _check('$name .glb', file.node, file.animations['kneel']!);
    },
  );
}
