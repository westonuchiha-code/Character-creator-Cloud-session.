// Size data in an item's .glb and sidecar (EXPORTS.md, "Size"): `size`
// and `bounds` as every creator writes them, and what the item (not its
// carton or opener) really reaches.
import 'package:character_kit/facet.dart'
    show exportSizeText, glbJson, glbMeshBox, readExportBounds;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

void main() {
  test('every item preset of every family states its real size', () {
    final rows = <String>[];
    for (final d in gameItemPresets) {
      final m = buildItemModel(d);
      final glb = exportItemGlb(m);
      final extras = glbJson(glb)!['extras'] as Map;
      // (The carton or opener beside it is not the item.)
      final real = glbMeshBox(glb, skip: (e) => e['carrier'] == true);
      final why = '${d.family} ${d.name}';
      for (final j in [extras, itemGameJson(m)]) {
        final (lo, hi) = readExportBounds(j['bounds'])!;
        final size = (j['size'] as List).cast<num>();
        for (var a = 0; a < 3; a++) {
          expect(lo[a], closeTo(real.min[a], 1e-3), reason: '$why min $a');
          expect(hi[a], closeTo(real.max[a], 1e-3), reason: '$why max $a');
          expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: why);
        }
      }
      rows.add('$why: ${exportSizeText(real)}');
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}
