// The mouth point (EXPORTS.md, a vape clip's `events`): on every base (the
// three frames at three sizes and both extreme sliders), the point the
// exported cues give for the mouth is measured on the figure itself, and
// it is the very point a vape wand's mouthpiece is put to in the draw, so
// smoke blown from the mouth leaves the lips (not the chin or the neck).
// The exported clip's cue: `offset` on the `head` joint is that point
// ('mouth'), or the cast point ahead of it ('castPoint').
//
//   flutter test test/mouth_point_test.dart
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pen = WeaponDesign('steelPen');
  for (final (name, base) in equipBases) {
    test('$name: the mouth point is where the wand meets the lips', () {
      final d = base.withWeapon(WeaponCarry.rightHand, pen);
      final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final wand = buildWeaponModel(pen)!;
      final rig = facetRig(model, skinned: true, rightHand: wand);
      final size = rig.hipsY / rig.liftRef;
      final mouth = cuePoint('mouth', rig)!;
      final cast = cuePoint('castPoint', rig)!;
      expect(
        (cast - mouth - Vector3(0, 0, castForward * size)).length,
        lessThan(1e-9),
      );
      // On the face: ahead of the head joint, below the eyes.
      expect(mouth.z, greaterThan(0.05 * size), reason: '$mouth');
      expect(mouth.y.abs(), lessThan(0.08 * size), reason: '$mouth');

      // The wand's mouthpiece (its point furthest from the hand), as the
      // fist holds it.
      restPose(rig);
      final hand = rig.joints['handR']!, head = rig.joints['head']!;
      final held = hand.children.firstWhere((n) => n.mesh != null);
      var tip = Vector3.zero();
      var far = -1.0;
      final p = held.mesh!.positions;
      final m = Matrix4.compose(held.position, held.rotation, held.scale);
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = m.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        if (v.length > far) {
          far = v.length;
          tip = v;
        }
      }

      // In the draw the mouthpiece is on that point; at the exhale the
      // exported cue starts the smoke there.
      for (final id in ['vapeSummon', 'vapeCast']) {
        final v = vapeTiming[id]!;
        final clip = buildClip(
          gearMove(moveById(id)!, loadout: Loadout.vape),
          rig,
        );
        final t = (v.mouthFrom + v.mouthTo) / 2;
        restPose(rig);
        clip.apply(t);
        final w = <Node, Matrix4>{};
        rig.root.visit(Matrix4.identity(), (n, x) => w[n] = x.clone());
        final lips = w[head]!.transformed3(mouth.clone());
        final at = w[hand]!.transformed3(tip.clone());
        expect(
          (at - lips).length,
          lessThan(0.015 * size),
          reason: '$id at $t: ${at - lips}',
        );

        final baked = bakeGlbClip(id, rig, sword: true, loadout: Loadout.vape);
        final e = (baked.extras['events'] as List).single as Map;
        expect(e['at'], v.at, reason: id);
        final o = (e['offset'] as List).cast<num>();
        final want = v.at == 'mouth' ? mouth : cast;
        expect(
          (Vector3(o[0].toDouble(), o[1].toDouble(), o[2].toDouble()) - want)
              .length,
          lessThan(0.001),
          reason: '$id offset $o, the lips $want',
        );
      }
    });
  }
}
