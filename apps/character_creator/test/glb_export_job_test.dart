// The Save menu's .glb export paints the face pictures and solves the
// cloth on several isolates first: its file is the same, byte for byte, as
// doing them one at a time while writing (export gap list: parallel faces,
// cloth exports slow).
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (what, design, look) in [
    ('plain', junoDesign, FacetLook.ps1),
    ('plain', junoDesign, FacetLook.clean),
    (
      'long coat',
      junoDesign.copyWith(outer: 'coat_long', outerOpen: false),
      FacetLook.ps1,
    ),
  ]) {
    test(
      '$what, ${look.name}: the export made ahead is the same file',
      () async {
        final d = design.toJson();
        final ahead = await facetGlbExportJob((
          d,
          look.index,
          false,
          FaceSets.standard.toJson(),
          false,
        ));
        expect(ahead, facetGlbJob((d, look.index)));
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }
}
