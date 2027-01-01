import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('x', () {
  for (final sex in RealisticSex.values) for (final p in lowParts) {
    if (p.slot != PartSlot.hair) continue;
    final b = RealisticBody.build(RealisticDesign(sex: sex, outfit: ROutfit.of(sex), clothes: {'hair': p.id}));
    for (final q in b.headgear) { if (sex == RealisticSex.female) print('T ${p.id} ${q.triangles}'); }
  }
});
