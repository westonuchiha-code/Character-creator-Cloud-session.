// Every move whose hands are put somewhere (on the knees, folded, at the
// lips) really has them put there: the whole arm is keyed for it. A
// low squat (since taken out) named only its upper arms, so its arms hung
// behind the hips and nothing said so.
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
    });
  }
}
