// Every move whose hands are put somewhere (on the knees, folded, at the
// lips) really has them put there: the whole arm is keyed for it. The low
// squat named only its upper arms, so its arms hung behind the hips and
// nothing said so.
import 'package:character_creator/src/moves/hand_place.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: hands that are placed have their whole arm keyed', () {
      final rig = realisticRig(
        RealisticBody.build(RealisticDesign.dressed(sex: sex)),
      );
      var seen = 0;
      for (final m in moves) {
        final hands = placedHands(m.id);
        if (hands.isEmpty) continue;
        seen++;
        final clip = buildClip(m, rig);
        for (final hand in hands) {
          final s = hand.substring(hand.length - 1);
          for (final joint in ['upperArm$s', 'lowerArm$s', hand]) {
            expect(
              clip.channels.any(
                (c) =>
                    c.target == rig.joints[joint] &&
                    c.path == AnimPath.rotation,
              ),
              isTrue,
              reason: '${m.id}: $joint',
            );
          }
        }
      }
      expect(seen, greaterThan(20));

      // The low squat: both wrists over and in front of the knees.
      final clip = buildClip(moveById('squatLow')!, rig);
      for (final t in const [0.0, 1.0, 2.5]) {
        restPose(rig);
        clip.apply(t);
        final at = <String, Vector3>{};
        rig.root.visit(
          Matrix4.identity(),
          (n, w) => at[n.name] = w.getTranslation(),
        );
        for (final s in const ['L', 'R']) {
          final d = at['hand$s']! - at['lowerLeg$s']!;
          expect(d.length, lessThan(0.28), reason: 'squatLow $s at $t');
          expect(d.y, greaterThan(0), reason: 'squatLow $s at $t');
          expect(d.z, greaterThan(0), reason: 'squatLow $s at $t');
        }
      }
    });
  }
}
