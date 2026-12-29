// The arms of the energy moves against the body, read back from the
// exported .glb at sixty frames a second: on the spread of figures the
// moves are fitted to, every base, and the realistic bodies.
//  * the hands go from the hip to the thrust round the front of the
//    body, never up over the head and down through the face (they did,
//    50 to 164 mm deep, while the arms had no key on the way between);
//  * a hand cupped at the hip stays out of the thigh;
//  * the body winds towards the ball at its right hip, so the left arm
//    gets there in front of the chest: clear of it on the realistic
//    bodies (it went 12 to 16 cm through it, wound the other way);
//  * short arms that do not get to the hip hold the ball further round to
//    the front (they went through the chest), and thick sleeves lie side
//    by side in the thrust. Both against the figure's own size: what is
//    little on a tall figure is a whole arm on the shortest;
//  * what a move leaves off in, the next takes up: the charge, the
//    thrust, the hold and the recoil run on from each other.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;
import 'move_fit_common.dart' show moveFitSpread;

const _ids = [
  'energyCharge',
  'energyFire',
  'energyHold',
  'energyRecoil',
  'energyHand',
];

Uint8List _cartoon(CharacterDesign d) {
  final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
  final rig = facetRig(model, skinned: true);
  return exportFacetGlb(
    model,
    clips: [
      for (final id in _ids)
        bakeGlbClip(id, rig, sword: false, use: gameClips[id]),
    ],
    design: d.toJson(),
  );
}

void main() {
  final bodies = <(String, double, Uint8List Function())>[
    for (final (name, d) in [
      for (final c in moveFitSpread) (c.$1, c.$2),
      for (final c in equipBases) (c.$1, c.$2),
    ])
      (name, d.toSpec().hipsY / FacetCharacter.liftRef, () => _cartoon(d)),
    for (final sex in RealisticSex.values)
      for (final (name, p) in const [
        ('plain', Proportions()),
        (
          'short',
          Proportions(height: 0.85, head: 1.15, legs: 0.85, build: 1.15),
        ),
        ('tall', Proportions(height: 1.15, head: 0.85, legs: 1.15)),
        ('wide', Proportions(shoulders: 1.15, build: 1.15)),
      ])
        () {
          final d = RealisticDesign(sex: sex, proportions: p);
          return (
            'realistic ${sex.name}, $name',
            RealisticBody.build(d).spec.hipsY / FacetCharacter.liftRef,
            () => realisticGlbJob((d.toJson(), _ids, false, 64)),
          );
        }(),
  ];

  for (final (name, size, export) in bodies) {
    bodyTest(
      name,
      '$name: the arms go round the body, from its .glb',
      () async {
        final back = await loadGltfModel(export(), name: name);
        final body = MoveFitBody(back.node, size: size);
        final kinds = [for (final k in moveFitKinds) k];
        Map<String, Vector3> hands(String id, double t) {
          final c = back.animations[id]!;
          c.apply(t < 0 ? c.duration - 1e-5 : t);
          final at = <String, Vector3>{};
          back.node.visit(Matrix4.identity(), (n, w) {
            if (n.name == 'handL' || n.name == 'handR') {
              at.putIfAbsent(n.name, w.getTranslation);
            }
          });
          return at;
        }

        for (final id in _ids) {
          final c = back.animations[id]!;
          final frames = (c.duration * 60).round();
          var head = 0.0, leg = 0.0, headAt = 0.0, legAt = 0.0;
          var chest = 0.0, chestAt = 0.0, arms = 0.0, armsAt = 0.0;
          for (var i = 0; i <= frames; i++) {
            final t = c.duration * i / frames - (i == frames ? 1e-5 : 0);
            c.apply(t);
            final hits = body.measure();
            final h = hits[kinds.indexOf('armHead')].depth;
            final l = hits[kinds.indexOf('armLeg')].depth;
            final b = hits[kinds.indexOf('armTrunk')].depth;
            final a = hits[kinds.indexOf('hands')].depth;
            if (a > arms) (arms, armsAt) = (a, t);
            if (b > chest) (chest, chestAt) = (b, t);
            if (h > head) (head, headAt) = (h, t);
            if (l > leg) (leg, legAt) = (l, t);
          }
          // (what is left is the shortest figure's: arms hardly longer than
          // its head is wide)
          expect(head, lessThan(0.032), reason: '$id: in the head at $headAt');
          expect(leg, lessThan(0.018), reason: '$id: in a thigh at $legAt');
          // (the base set's thick clothes and big hands leave some)
          expect(
            chest,
            lessThan(
              name.startsWith('realistic')
                  ? 0.005
                  : (id == 'energyHand'
                        ? 0.095
                        : math.min(0.095, 0.121 * size)),
            ),
            reason: '$id: in the trunk at $chestAt',
          );
          expect(
            arms,
            lessThan(size < 0.7 ? 0.03 * size : 0.037),
            reason: '$id: in each other at $armsAt',
          );
        }
        for (final (a, b) in const [
          ('energyCharge', 'energyFire'),
          ('energyFire', 'energyHold'),
          ('energyHold', 'energyRecoil'),
        ]) {
          final end = hands(a, -1), start = hands(b, 0);
          for (final h in end.keys) {
            expect(
              (end[h]! - start[h]!).length,
              lessThan(0.02 * size),
              reason: '$h from $a to $b',
            );
          }
        }
      },
    );
  }
}
