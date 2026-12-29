// The vape puffs and summons (moves_vape.dart: [vapePuffIds],
// [vapeSummonIds]) on every base (the three frames at three sizes and both
// extreme sliders), with a vape wand held, as the stage plays them:
//  * the wand's mouthpiece is on the lips through the draw;
//  * the feet stay on the floor (nothing goes under it, and the figure
//    does not float off it);
//  * the free hand and fore arm stay out of the torso and the head;
// and in the character's export: each is one of the game clips of a vape
// wand's .glb, its cue at the exhale with the effect, the way it is blown
// and the offset of where it starts measured on that figure, and any
// later cue (the ground summon's fog) with its place (EXPORTS.md).
//
//   flutter test test/vape_moves_test.dart [--dart-define=ONLY=vapePuffLean]
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const only = String.fromEnvironment('ONLY');
  const pen = WeaponDesign('steelPen');
  final ids = [
    for (final id in [...vapePuffIds, ...vapeSummonIds])
      if (only.isEmpty || only.split(',').contains(id)) id,
  ];

  test('every puff and summon is a vape wand\'s game clip', () {
    final vape = glbMoveIds(loadout: Loadout.vape);
    final bare = glbMoveIds();
    for (final id in ids) {
      expect(vapeTiming, contains(id));
      expect(moveById(id), isNotNull, reason: id);
      expect(gearPlays(id, Loadout.vape), isTrue, reason: id);
      expect(gearPlays(id, Loadout.unarmed), isFalse, reason: id);
      expect(vape, contains(id), reason: '$id: not in the vape .glb');
      expect(bare, isNot(contains(id)), reason: id);
    }
  });

  for (final (name, base) in equipBases) {
    bodyTest(name, '$name: the puffs and summons', () {
      final d = base.withWeapon(WeaponCarry.rightHand, pen);
      final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final wand = buildWeaponModel(pen)!;
      final rig = facetRig(model, skinned: true, rightHand: wand);
      final size = rig.hipsY / rig.liftRef;
      final k = model.spec.height / juno.height;
      final h = model.spec.head.height;
      final mouth = cuePoint('mouth', rig)!;

      // The mouthpiece: the wand's point furthest from the hand.
      restPose(rig);
      final hand = rig.joints['handR']!, head = rig.joints['head']!;
      final held = hand.children.firstWhere((n) => n.mesh != null);
      var tip = Vector3.zero();
      var far = -1.0;
      final p = held.mesh!.positions;
      final hm = Matrix4.compose(held.position, held.rotation, held.scale);
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = hm.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        if (v.length > far) {
          far = v.length;
          tip = v;
        }
      }

      for (final id in ids) {
        final v = vapeTiming[id]!;
        final m = gearMove(moveById(id)!, loadout: Loadout.vape);
        final clip = buildClip(m, rig);
        final n = (m.duration * 30).round();
        for (var i = 0; i <= n; i++) {
          final t = m.duration * i / n;
          restPose(rig);
          clip.apply(t);
          updateSkins(rig.root);
          final w = <Node, Matrix4>{};
          rig.root.visit(Matrix4.identity(), (nd, x) => w[nd] = x.clone());
          Vector3 at(String j) => w[rig.joints[j]]!.getTranslation();

          // The wand on the lips through the draw (after the blend in).
          if (t >= v.mouthFrom + 0.05 && t <= v.mouthTo - 0.05) {
            final lips = w[head]!.transformed3(mouth.clone());
            final end = w[hand]!.transformed3(tip.clone());
            expect(
              (end - lips).length,
              lessThan(0.02 * size),
              reason: '$name, $id at ${t.toStringAsFixed(2)}: ${end - lips}',
            );
          }

          // On the floor, not under it and not off it.
          var low = double.infinity;
          for (final nd in rig.root.children) {
            if (nd.skin == null || nd.mesh == null) continue;
            final ps = nd.mesh!.positions;
            for (var j = 1; j < ps.length; j += 3) {
              low = math.min(low, ps[j]);
            }
          }
          expect(
            low,
            inInclusiveRange(-0.015 * size, 0.03 * size),
            reason: '$name, $id at ${t.toStringAsFixed(2)}: lowest $low',
          );

          // The free arm out of the torso and the head.
          final torsoA = at('spine'), torsoB = at('neck');
          final chest = w[rig.joints['chest']]!.getRotation();
          final side = chest.transform(Vector3(1, 0, 0));
          final front = chest.transform(Vector3(0, 0, 1));
          const torsoW = 0.11, torsoD = 0.075;
          double inTorso(Vector3 q) {
            final ab = torsoB - torsoA;
            final u = (q - torsoA).dot(ab) / ab.length2;
            if (u < 0 || u > 1) return -1;
            final e = q - (torsoA + ab * u);
            final x = e.dot(side) / (torsoW * k),
                z = e.dot(front) / (torsoD * k);
            return (1 - math.sqrt(x * x + z * z)) * torsoD * k;
          }

          final hw = w[head]!;
          final up = (hw.transformed3(Vector3(0, 1, 0)) - hw.getTranslation())
              .normalized();
          final headC = hw.getTranslation() + up * (h * 0.45);
          final elbow = at('lowerArmL'), wrist = at('handL');
          for (final (what, q) in [
            ('wrist', wrist),
            ('fore arm', (elbow + wrist) * 0.5),
          ]) {
            expect(
              inTorso(q),
              lessThan(0.01),
              reason: '$name, $id at ${t.toStringAsFixed(2)}: $what in torso',
            );
            expect(
              (q - headC).length,
              greaterThan(h * 0.4),
              reason: '$name, $id at ${t.toStringAsFixed(2)}: $what in head',
            );
          }
        }

        // The export: the cue at the exhale, where it starts measured on
        // this figure.
        final baked = bakeGlbClip(id, rig, sword: true, loadout: Loadout.vape);
        final events = (baked.extras['events'] as List).cast<Map>();
        final e = events.first;
        expect(e['t'], v.exhale, reason: id);
        expect(e['effect'], v.effect, reason: id);
        expect(e['at'], v.at, reason: id);
        expect(e['dir'], v.dir, reason: id);
        final o = (e['offset'] as List).cast<num>();
        final want = cuePoint(v.at, rig)!;
        expect(
          (Vector3(o[0].toDouble(), o[1].toDouble(), o[2].toDouble()) - want)
              .length,
          lessThan(0.001),
          reason: '$name, $id offset $o, want $want',
        );
        expect(events.length, vapeEvents(id)!.length, reason: id);
        // Every later cue (the ground summon's fog: on the floor ahead of
        // the feet) carries its place too.
        for (final x in events.skip(1)) {
          final at = cuePoint(x['at'] as String?, rig)!;
          final o = (x['offset'] as List).cast<num>();
          expect(
            (Vector3(o[0].toDouble(), o[1].toDouble(), o[2].toDouble()) - at)
                .length,
            lessThan(0.001),
            reason: '$name, $id: ${x['effect']} offset $o, want $at',
          );
          expect((x['t'] as num) > v.exhale, isTrue, reason: id);
        }
      }
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}
