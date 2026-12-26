// The cloth solver (character_kit cloth.dart) moves the cloth smoothly
// with the pose: the stage and the exported file reach a pose by
// different sums (the file in single precision), a hair apart, and must
// place the cloth the same. Each case is a pose where an earlier solver
// jumped (a link just touching the floor or a seat, passes see-sawing
// between the legs, a push read from the wrong leg): nudged by a few thousandths of a millimetre, the
// cloth may move only a hair.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show gearMove;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// Metres a cloth point may move for the nudge.
const _most = 0.0005;

CharacterDesign coat(CharacterDesign d) => d.copyWith(outer: 'coat_long');
CharacterDesign open(CharacterDesign d) =>
    d.copyWith(outer: 'coat_long', outerOpen: true);
CharacterDesign skirt(CharacterDesign d) =>
    d.copyWith(bottom: 'skirt_long_flowy');
CharacterDesign tassets(CharacterDesign d) =>
    d.copyWith(bottom: 'armour_tassets');

void main() {
  final cases = [
    (8, 'long coat', coat, 'fieldKnees', 2.37),
    (10, 'open long coat', open, 'squatLow', 3.20),
    (10, 'long skirt', skirt, 'sit', 0.80),
    (0, 'tassets', tassets, 'lie', 0.57),
    (0, 'long skirt', skirt, 'getUp', 1.07),
    (5, 'long coat', coat, 'sleep', 3.20),
    // (deep squats that jumped 34 to 269 mm)
    (10, 'long coat', coat, 'squatLow', 1.40),
    (10, 'long coat', coat, 'squatLow', 2.20),
    (6, 'long coat', coat, 'squatLow', 3.40),
    (6, 'open long coat', open, 'squatLow', 1.00),
    (7, 'long coat', coat, 'squatLow', 0.00),
    (9, 'long skirt', skirt, 'squatLow', 0.20),
    // (the kneels, laid over the folded legs)
    (9, 'long skirt', skirt, 'seizaBow', 1.40),
    (10, 'open long coat', open, 'dogeza', 3.00),
    (7, 'tassets', tassets, 'kneel', 1.00),
  ];
  for (final (bi, wear, dress, id, t) in cases) {
    test('${equipBases[bi].$1}, $wear, $id at $t s: nudged, the cloth '
        'moves a hair', () async {
      final d = dress(equipBases[bi].$2);
      final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final rig = ClothRig.of(model);
      final c = await instantiateFacet(model);
      final stage = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      buildClip(gearMove(moveById(id)!, loadout: designLoadout(d)), stage)
        ..apply(0)
        ..apply(t);
      updateSkins(c.root);
      FacetSkin? skin;
      c.root.visit(Matrix4.identity(), (n, _) {
        if (n.skin is FacetSkin) skin ??= n.skin as FacetSkin;
      });
      final state = skin!.cloth;
      final joints = state.lastJoints;
      List<Vector3> points(List<Matrix4> j) {
        rig.solve(j, floorY: state.floorY);
        return [
          for (final g in rig.lastPoints)
            for (final chain in g)
              for (final v in chain) v.clone(),
        ];
      }

      final base = points(joints);
      final r = math.Random(1);
      var worst = 0.0;
      for (var trial = 0; trial < 40; trial++) {
        final nudged = [
          for (final m in joints)
            m.clone()..setTranslation(
              m.getTranslation() +
                  Vector3(
                        r.nextDouble() - .5,
                        r.nextDouble() - .5,
                        r.nextDouble() - .5,
                      ) *
                      2e-6,
            ),
        ];
        final p = points(nudged);
        for (var i = 0; i < p.length; i++) {
          worst = math.max(worst, (p[i] - base[i]).length);
        }
      }
      c.dispose();
      expect(worst, lessThan(_most), reason: 'moved ${worst * 1000} mm');
    });
  }
}
