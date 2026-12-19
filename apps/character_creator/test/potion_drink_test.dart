// drinkPotion on every base: the bottle's mouth comes to the lips and the
// fist round it stays out by the cheek, below the eyes, so the face shows
// (it used to come across the face). Sheet: tool/potion_sheet_test.dart.
import 'package:character_creator/src/moves/hand_place.dart' show mouthInHead;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

Map<Node, Matrix4> _worlds(Node root) {
  final out = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => out[n] = w.clone());
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (name, d) in equipBases) {
    test('$name: the bottle at the lips, the fist off the face', () async {
      final c = await instantiateFacet(
        FacetModel.build(d.toSpec(), FacetLook.ps1),
      );
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      final lips = mouthInHead(c.root, c.joints, () => restPose(rig))!;
      // (the figure's size: its fore arm against Juno's)
      final k = c.model.spec.foreArm / 0.235;
      final clip = buildClip(moveById('drinkPotion')!, rig);
      final bottle = potionBottle();
      for (final t in [0.8, 1.0, 1.3]) {
        restPose(rig);
        clip.apply(t);
        holdPotion(c, bottle);
        final w = _worlds(c.root);
        final head = Matrix4.inverted(w[c.joints['head']!]!);
        // In the head's frame, from the lips (+x the figure's left, +y up).
        final mouth =
            head.transformed3(
              w[bottle]!.transformed3(Vector3(0, potionMouth, 0)),
            ) -
            lips;
        final fist = head.transformed3(w[bottle]!.getTranslation()) - lips;
        final at = 'at ${t}s';
        // The bottle's mouth is at the lips.
        expect(mouth.length, lessThan(0.01 * k), reason: at);
        // The fist (about 9 cm across at Juno's size) is out past the
        // cheek, not in front of the mouth and nose (it was 3 cm out, 8 cm
        // ahead), and below the lips, clear of the eyes.
        expect(fist.x, lessThan(-0.07 * k), reason: at);
        expect(fist.y, lessThan(-0.03 * k), reason: at);
        expect(fist.z, lessThan(0.05 * k), reason: at);
      }
      c.dispose();
    });
  }
}
