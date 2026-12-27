// Older heads' hair: the three styles (thinning on top, a bun at the
// back, short set curls) are parts every base can wear, the grey, salt
// and pepper, white and blue rinse colours are offered for hair (and so
// for brows), a steel grey for beards, and an exported .glb carries the
// style and colour: the design reads back and the hair mesh is in the
// file, painted in that colour.
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

const _styles = ['thinningTop', 'lowBun', 'setCurls'];
const _ways = ['Steel grey', 'Salt and pepper', 'Snow white', 'Blue rinse'];

void main() {
  test('the colours are offered', () {
    for (final n in _ways) {
      expect(hairColorways.where((w) => w.name == n), hasLength(1), reason: n);
    }
    expect(beardColors.map((c) => c.$1), contains('Steel grey'));
    expect(beardColors.map((c) => c.$1), contains('Salt and pepper'));
    expect(beardColors.map((c) => c.$1), contains('White'));
  });

  test('every base wears every style, and it exports', () {
    for (final id in _styles) {
      final part = FacetParts.hair(id);
      expect(part, isNotNull, reason: id);
      for (final (i, base) in facetBaseDesigns.indexed) {
        final way = hairColorways.firstWhere((w) => w.name == _ways[i]);
        final d = base.copyWith(hair: id).withColorway(way);
        expect(d.validate(), isEmpty, reason: '$id ${base.name}');
        final plain = FacetModel.build(base.toSpec(), FacetLook.ps1);
        final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
        final glb = exportFacetGlbInfo(model, design: d.toJson()).bytes;
        final back = CharacterDesign.fromJson(glbDesign(glb));
        expect(back.hair, id);
        expect(back.colors[ColorChannel.hair], way.colors[ColorChannel.hair]);
        // The hair is in the file: a material and triangles of its own.
        final json = glbJson(glb)!;
        final mats = [
          for (final m in (json['materials'] as List).cast<Map>()) m['name'],
        ];
        expect(mats, contains('hair'), reason: '$id ${base.name}');
        final hairAt = mats.indexOf('hair');
        final prims = [
          for (final m in (json['meshes'] as List).cast<Map>())
            for (final p in (m['primitives'] as List).cast<Map>())
              if (p['material'] == hairAt) p,
        ];
        expect(prims, isNotEmpty, reason: '$id ${base.name}');
        // (And not the base's own hair: the file differs.)
        expect(
          glb.length,
          isNot(exportFacetGlbInfo(plain, design: base.toJson()).bytes.length),
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
