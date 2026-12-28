// The low-poly (PS2 look) figures on the floor: in the .glb a game gets,
// nothing of the figure goes under it in the moves that used to put a
// hand, a shoe, a back or a head through it (`keptOnFloor`).
import 'dart:math' as math;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _moves = [
  'idle', 'walk', 'bow', 'crouch', 'sit', 'lie', 'pushUp', 'sadKneel', //
  'getUp', 'mixGroove', 'energyCharge', 'emoSulk', 'emoTerror', 'emoStrain',
];

/// The lowest corner of everything of [model] that shows, as it stands.
double _lowest(Node model) {
  final world = <Node, Matrix4>{};
  model.visit(Matrix4.identity(), (n, m) => world[n] = m.clone());
  var low = double.infinity;
  for (final n in world.keys) {
    final skin = n.skin, mesh = n.mesh;
    if (skin == null || mesh == null || !n.visible) continue;
    skin.update(mesh, world[n]!, world);
    final m = world[n]!, p = mesh.positions;
    for (var v = 0; v < p.length; v += 3) {
      low = math.min(low, m.transformed3(Vector3(p[v], p[v + 1], p[v + 2])).y);
    }
  }
  return low;
}

void main() {
  for (final (sex, wears, bottom) in [
    for (final sex in RealisticSex.values) ...[
      (sex, ROutfit.of(sex), null),
      (sex, ROutfit.stripedTee, null),
      // (The hems that lie lowest and widest, and a gathered one.)
      (sex, ROutfit.stripedTee, 'low_jeans_puddle'),
      (sex, ROutfit.stripedTee, 'low_jeans_barrel'),
      (sex, ROutfit.stripedTee, 'low_jeans_seventies'),
      (sex, ROutfit.stripedTee, 'low_jeans_balloon'),
    ],
  ]) {
    test(
      '${sex.label}, ${bottom ?? wears.label}: no move goes through the floor',
      timeout: const Timeout(Duration(minutes: 5)),
      () async {
        final all = realisticMoveIds(all: true);
        for (final id in _moves) {
          expect(all, contains(id));
        }
        final glb = realisticGlbJob((
          RealisticDesign(
            sex: sex,
            outfit: wears,
            clothes: {'bottom': ?bottom},
          ).toJson(),
          _moves,
          false,
          64,
        ));
        final file = await loadGltfModel(glb, name: sex.name);
        for (final id in _moves) {
          final clip = file.animations[id]!;
          final n = math.max(4, (clip.duration * 6).ceil());
          for (var k = 0; k <= n; k++) {
            final t = math.min(clip.duration * k / n, clip.duration - 1e-6);
            clip.apply(t);
            expect(
              _lowest(file.node),
              greaterThan(-0.012),
              reason: '${sex.name}: $id at ${t.toStringAsFixed(2)} s',
            );
          }
        }
      },
    );
  }
}
