import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';

import 'equip_fit_common.dart' show equipBases;

int get zzCount => equipBases.length + RealisticSex.values.length;
(String, Character) zzBase(int n) {
  if (n < equipBases.length) {
    final (name, d) = equipBases[n];
    return (
      name,
      facetRig(FacetModel.build(d.toSpec(), FacetLook.ps1), skinned: true),
    );
  }
  final sex = RealisticSex.values[n - equipBases.length];
  return (
    'Realistic ${sex.name}',
    realisticRig(RealisticBody.build(RealisticDesign(name: 'r', sex: sex))),
  );
}
