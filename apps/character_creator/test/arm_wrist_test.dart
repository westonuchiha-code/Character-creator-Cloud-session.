// The arm solve (hand_place.dart's _Arm.solve) says how far the wrist is
// bent, and the mic and vape wand moves choose how the fist is turned by
// it: what it says must be the bend of the arm it poses (the fore arm's
// line against the hand's, as the joints' matrices place them), on every
// base, for hands turned every way. It once read the hand's turn the
// other way round (Quaternion.rotated turns a vector by the inverse of
// the turn's matrix), so the fist's turn was chosen by a wrong bend.
import 'dart:math' as math;

import 'package:character_creator/src/moves/hand_place.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (name, d) in equipBases) {
    bodyTest(name, '$name: the solve says the wrist bend it poses', () async {
      final spec = d.toSpec();
      final c = await instantiateFacet(FacetModel.build(spec, FacetLook.ps1));
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      final clip = buildClip(moveById('rapMic')!, rig);
      final k = spec.foreArm / 0.235;
      restPose(rig);
      final w = <Node, Matrix4>{};
      c.root.visit(Matrix4.identity(), (n, x) => w[n] = x.clone());
      final shoulder = w[c.joints['upperArmR']!]!.getTranslation();
      final wrist = shoulder + Vector3(0.05, -0.12, 0.22) * k;
      final pole = Vector3(-1, -0.5, 0);
      var worst = 0.0;
      for (final axis in [
        Vector3(1, 0, 0),
        Vector3(0, 1, 0),
        Vector3(0, 0, 1),
        Vector3(1, 1, 0),
        Vector3(-1, 0.5, 1),
      ]) {
        for (final angle in [0.4, 1.0, 2.0]) {
          final (said, posed) = solvedWristBend(
            c.root,
            c.joints,
            clip,
            () => restPose(rig),
            'R',
            wrist,
            pole,
            Quaternion.axisAngle(axis.normalized(), angle),
          );
          worst = math.max(worst, (said - posed).abs() * 180 / math.pi);
        }
      }
      expect(worst, lessThan(1), reason: 'said vs posed, degrees');
      c.dispose();
    });
  }
}
