// The dances' and tiptoe moves' shoes on the floor (feetOnFloor), read
// back from the exported .glb: no shoe under the floor, between the keys
// either, and none tipped into the other leg to get there (it was, on
// its way in and out of the tip, by up to 22 mm).
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'move_fit_common.dart' show moveFitSpread;

/// Who, the move, and how deep (mm) one leg may be in the other: what
/// the move itself has (knees that brush each other, the round knees
/// thicker than the flat ones they were first measured on).
const _legs = {
  'tallest': {
    'fila': 92,
    'riverKnees': 65,
    'mixWings': 68,
    'breakPop': 52,
    'energyFire': 2,
  },
  'shortest': {'clubCall': 45, 'fieldKnees': 35},
  'juno': {'riverSweep': 20, 'energyFire': 2, 'breakPop': 2},
  'belly': {'riverSweep': 2, 'energyFire': 2, 'breakPop': 2},
};

void main() {
  for (final MapEntry(key: name, value: moves) in _legs.entries) {
    test('$name: shoes on the floor, not in the other leg', () async {
      final d = moveFitSpread.firstWhere((c) => c.$1 == name).$2;
      final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final rig = facetRig(model, skinned: true);
      final back = await loadGltfModel(
        exportFacetGlb(
          model,
          clips: [for (final id in moves.keys) bakeGlbClip(id, rig)],
          design: d.toJson(),
        ),
        name: name,
      );
      final body = MoveFitBody(
        back.node,
        size: d.toSpec().hipsY / FacetCharacter.liftRef,
      );
      for (final MapEntry(key: id, value: most) in moves.entries) {
        final c = back.animations[id]!;
        final n = (c.duration * 60).ceil();
        var floor = 0.0, legs = 0.0;
        for (var i = 0; i <= n; i++) {
          c.apply(c.duration * i / n - (i == n ? 1e-5 : 0));
          final hits = body.measure();
          final f = hits[moveFitKinds.indexOf('floor')].depth;
          final l = hits[moveFitKinds.indexOf('legLeg')].depth;
          if (f > floor) floor = f;
          if (l > legs) legs = l;
        }
        expect(floor * 1000, lessThan(2), reason: '$id: under the floor');
        expect(legs * 1000, lessThan(most), reason: '$id: leg in leg');
      }
    });
  }
}
