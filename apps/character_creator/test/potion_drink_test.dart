// drinkPotion on every base, through the whole sip (the owner's four
// points): the bottle's lip touches the lips; the bottle sits in the
// fist's grip (along it, through its middle, held by its body), never
// through the hand; the wrist bends within a natural range; the elbow is
// bent, never stretched straight, and comes up and out; and, held by its
// base, the fist stays off the eye seen from the front. The stage's
// placement is the export's (held_props.dart writes potionInHand; the
// clips are the same solve). Sheet: tool/potion_sheet_test.dart.
import 'dart:math' as math;

import 'package:character_creator/src/moves/hand_place.dart' show mouthInHead;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'npc_bodies.dart';
import 'equip_fit_common.dart' show equipBases;

Map<Node, Matrix4> _worlds(Node root) {
  final out = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) => out[n] = w.clone());
  return out;
}

double _deg(Vector3 a, Vector3 b) =>
    math.acos(a.normalized().dot(b.normalized()).clamp(-1.0, 1.0)) *
    180 /
    math.pi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // (the sip: from when the bottle reaches the lips to when it leaves)
  final times = [for (var t = 0.6; t <= 1.55; t += 0.05) t];
  for (final (name, d) in equipBases) {
    bodyTest(
      name,
      '$name: lip on the lips, bottle in the fist, wrist and elbow '
      'natural, through the sip',
      () async {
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
        final lips = mouthInHead(c.root, c.joints, () => restPose(rig))!;
        final k = spec.foreArm / 0.235;
        // (the bottle's size: by the hand that holds it)
        final kb = potionScale(spec);
        // (the right eye in the head's frame: the bridge of the nose, out
        // two fifths of the head's half width at the eyes)
        final eye =
            facetAttachPoints(spec).firstWhere((p) => p.name == 'face').offset +
            Vector3(-0.4 * headOutline(spec, spec.head.eyeY).$1, 0, 0);
        final clip = buildClip(moveById('drinkPotion')!, rig);
        final bottle = potionBottle();
        final j = c.joints;
        final grip = swordGripOffset(spec);
        final seat = Vector3(0, -math.sin(swordSeat), math.cos(swordSeat));
        final worst = <String, double>{};
        void note(String what, double v) =>
            worst[what] = math.max(worst[what] ?? -1e9, v);
        for (final t in times) {
          restPose(rig);
          clip.apply(t);
          holdPotion(c, bottle);
          final w = _worlds(c.root);
          Vector3 at(String n) => w[j[n]!]!.getTranslation();
          final hand = w[j['handR']!]!, bw = w[bottle]!;
          final at_ = 'at ${t.toStringAsFixed(2)}s';
          // 1) The bottle's lip on the lips.
          final mouth = bw.transformed3(Vector3(0, potionMouth, 0));
          final lipsW = w[j['head']!]!.transformed3(lips.clone());
          final gap = (mouth - lipsW).length / k;
          note('lip gap', gap);
          expect(gap, lessThan(0.006), reason: '1) lip gap $at_');
          // (and into the mouth from in front, not lying along the cheek: the
          // bottle within 55 degrees of straight in)
          final hw = w[j['head']!]!;
          final back = hw.transformed3(Vector3(0, 0, -1)) - hw.getTranslation();
          final axisW = bw.transformed3(Vector3(0, 1, 0)) - bw.getTranslation();
          final inward = _deg(axisW, back);
          note('into mouth', inward);
          expect(
            inward,
            lessThan(55),
            reason: '1) bottle not into the mouth $at_',
          );
          // 2) In the fist's grip: along it, through its middle, by the body.
          final axis = bw.transformed3(Vector3(0, 1, 0)) - bw.getTranslation();
          final fistAxis =
              hand.transformed3(grip + seat) - hand.transformed3(grip.clone());
          final g = hand.transformed3(grip.clone());
          final along = (g - bw.getTranslation()).dot(axis.normalized());
          final off =
              (g - bw.getTranslation() - axis.normalized() * along).length / k;
          final slant = _deg(axis, fistAxis);
          note('grip off axis', off);
          note('grip slant', slant);
          expect(off, lessThan(0.004), reason: '2) grip off the axis $at_');
          expect(slant, lessThan(6), reason: '2) bottle across the fist $at_');
          expect(
            along / kb,
            inInclusiveRange(potionBody.$1, potionBody.$2),
            reason: '2) the fist on the body, not the neck $at_',
          );
          // 3) The wrist: the hand within 45 degrees of the fore arm's line.
          final fore = at('handR') - at('lowerArmR');
          final handDown =
              hand.transformed3(Vector3(0, -1, 0)) - hand.getTranslation();
          final wrist = _deg(fore, handDown);
          note('wrist', wrist);
          expect(wrist, lessThan(45), reason: '3) wrist bent $wrist $at_');
          // 4) The elbow bent (not straight, not folded shut), the upper arm
          // raised from hanging and out to the side.
          final s = at('upperArmR'), e = at('lowerArmR');
          final elbow = _deg(s - e, at('handR') - e);
          final hips = w[j['hips']!]!;
          final down =
              hips.transformed3(Vector3(0, -1, 0)) - hips.getTranslation();
          final right =
              hips.transformed3(Vector3(-1, 0, 0)) - hips.getTranslation();
          final raised = _deg(e - s, down);
          // (seen from above: the elbow's way from the shoulder, turned from
          // straight ahead towards the side)
          final ua = (e - s).normalized(), dn = down.normalized();
          final flat = ua - dn * ua.dot(dn);
          final out = flat.normalized().dot(right.normalized());
          note('elbow', elbow);
          note('-raised', -raised);
          note('-out', -out);
          expect(elbow, inInclusiveRange(50, 140), reason: '4) elbow $at_');
          expect(raised, greaterThan(40), reason: '4) upper arm hangs $at_');
          expect(out, greaterThan(0.2), reason: '4) elbow not out $at_');
          // 5) Seen from the front, the fist (about as wide as the hand) is
          // off the eye: a swig, not a fist in the face.
          final fwd =
              hips.transformed3(Vector3(0, 0, 1)) - hips.getTranslation();
          final eyeW = w[j['head']!]!.transformed3(eye.clone());
          var across = g - eyeW;
          across -= fwd.normalized() * across.dot(fwd.normalized());
          final clear = across.length - 0.5 * spec.handW;
          note('-eye clear', -clear / k);
          expect(
            clear,
            greaterThan(0),
            reason: '5) the fist over the eye $at_',
          );
        }
        c.dispose();
      },
    );
  }
}
