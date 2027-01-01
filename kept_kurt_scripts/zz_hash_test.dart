import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('x', () {
  for (final sex in RealisticSex.values) for (final p in lowParts) {
    if (p.slot != PartSlot.hair || p.id == 'low_hair_swept_pixie') continue;
    final b = RealisticBody.build(RealisticDesign(sex: sex, outfit: ROutfit.of(sex), clothes: {'hair': p.id}));
    var h = 0; for (final q in b.headgear) { h = Object.hashAll([h, ...q.pos, ...q.idx, ...q.uv]); var s = 0.0; for (var i = 0; i < q.pos.length; i++) s += q.pos[i] * (i % 97 + 1); print('H ${sex.name} ${p.id} ${q.triangles} ${s.toStringAsFixed(6)}'); }
  }
});
