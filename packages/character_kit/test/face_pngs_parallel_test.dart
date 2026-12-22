// Face pictures made ahead on several isolates (paintFacePngs) are the
// same bytes as painting them one at a time: the same PNGs in the same
// order, and the same .glb when an export is handed them. Every base with
// the standard set; one base in each look with every set.
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (i, d) in facetBaseDesigns.indexed) {
    for (final look in [FacetLook.ps1, if (i == 0) FacetLook.clean]) {
      test(
        '${d.body}, ${look.name}: faces made ahead are the same bytes',
        () async {
          final model = FacetModel.build(d.toSpec(), look);
          for (final MapEntry(key: name, value: sets)
              in FaceSets.named.entries) {
            if (i > 0 && sets != FaceSets.standard) continue;
            final serial = facePngs(model, sets);
            final ahead = await paintFacePngs(model, sets, workers: 3);
            expect(ahead.fits(model, sets), isTrue);
            expect(
              [for (final (n, _) in ahead.pngs) '$n.png'],
              serial.keys.toList(),
              reason: '$name: the same pictures, in file order',
            );
            for (final (n, png) in ahead.pngs) {
              expect(png, serial['$n.png'], reason: '$name: $n');
            }
            // (the export with them is the same file, byte for byte)
            expect(
              exportFacetGlb(model, faceSets: sets, facePngs: ahead),
              exportFacetGlb(model, faceSets: sets),
              reason: '$name: the .glb',
            );
          }
          // Made for another face set, they are not used.
          final other = await paintFacePngs(model, FaceSets.small);
          expect(other.fits(model, FaceSets.full), isFalse);
          expect(exportFacetGlb(model, facePngs: other), exportFacetGlb(model));
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );
    }
  }
}
