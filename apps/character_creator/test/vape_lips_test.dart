// A vape wand drawn on: in every vape spell, while the wand is at the lips
// (moves_vape.dart's vapeTiming), its mouthpiece end is on them, for the
// wands of the Weapon Creator from the smallest pen to a big box mod, on
// Juno and on the kid (Bo). The stage's clips are what the .glb bakes
// (glb_moves.dart measures the wand in the fist the same way), and
// export_clips_match_test.dart checks the exported clips play as these do.
//
//   flutter test test/vape_lips_test.dart
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/hand_place.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const wands = [
    WeaponDesign('steelPen'),
    WeaponDesign('steelPen', '', '', {}, {
      'body.size': 0.7,
      'body.length': 0.7,
    }),
    WeaponDesign('skullBox'),
  ];
  for (final who in ['Juno', 'Bo']) {
    for (final design in wands) {
      test(
        '$who, ${design.type} ${design.options}: the mouthpiece at the lips',
        () async {
          final base = facetBaseDesigns.firstWhere((d) => d.name == who);
          final c = await instantiateFacet(
            FacetModel.holding(base.toSpec(), FacetLook.ps1, right: true),
          );
          final w = await instantiateWeapon(buildWeaponModel(design)!);
          attachWeapon(c, w);
          final rig = Character(
            'human',
            c.root,
            c.joints,
            c.rest,
            c.hipsY,
            liftRef: FacetCharacter.liftRef,
          );
          final size = c.hipsY / FacetCharacter.liftRef;
          final head = c.joints['head']!, hand = c.joints['handR']!;
          final lips = lipsInHead(c.root, head, size, () => restPose(rig));
          // The mouthpiece: the wand's point furthest from the hand.
          restPose(rig);
          final worlds = <Node, Matrix4>{};
          c.root.visit(Matrix4.identity(), (n, x) => worlds[n] = x.clone());
          final inHand = Matrix4.inverted(worlds[hand]!);
          var far = -1.0;
          var tip = Vector3.zero();
          w.node.visit(Matrix4.identity(), (n, _) {
            final x = worlds[n]!;
            final p = n.mesh?.positions;
            if (p == null) return;
            for (var i = 0; i + 2 < p.length; i += 3) {
              final v = inHand.transformed3(
                x.transformed3(Vector3(p[i], p[i + 1], p[i + 2])),
              );
              if (v.length > far) {
                far = v.length;
                tip = v;
              }
            }
          });
          for (final id in vapeTiming.keys) {
            final m = gearMove(
              moveById(id)!,
              loadout: Loadout.vape,
              bigRight: gearBigness(w.model),
            );
            final clip = buildClip(m, rig);
            final v = vapeTiming[id]!;
            for (var k = 0; k <= 4; k++) {
              final t = v.mouthFrom + (v.mouthTo - v.mouthFrom) * k / 4;
              restPose(rig);
              clip.apply(t);
              final now = <Node, Matrix4>{};
              c.root.visit(Matrix4.identity(), (n, x) => now[n] = x.clone());
              final at = now[hand]!.transformed3(tip.clone());
              final mouth = now[head]!.transformed3(lips.clone());
              expect(
                (at - mouth).length,
                lessThan(0.02 * size),
                reason: '$id at $t: ${at - mouth}',
              );
            }
          }
        },
      );
    }
  }
}
