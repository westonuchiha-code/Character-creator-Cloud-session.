import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_ground.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'equip_fit_common.dart' show equipBases;
void main() {
  test('fit', () {
    final rigs = {
      for (final (n, d) in equipBases) if (!n.startsWith('Mini') && !n.startsWith('Extreme')) n: facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true),
      for (final x in RealisticSex.values) x.name: realisticRig(RealisticBody.build(RealisticDesign(name: 'r', sex: x))),
    };
    bakeGlbClip('runDownStairs', rigs.values.first);
    for (final id in groundGaits.keys) {
      final o = <String>[];
      for (final e in rigs.entries) { worstKnee = 0; bakeGlbClip(id, e.value); o.add('${worstKnee.round()}'); }
      print('DBG $id ${o.join(' ')}');
    }
  });
}
