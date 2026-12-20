// The Save menu's .glb export paints the face pictures on several isolates
// first: its file is the same, byte for byte, as painting them one at a
// time (export gap list: parallel faces).
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final look in [FacetLook.ps1, FacetLook.clean]) {
    test(
      '${look.name}: the export with faces made ahead is the same file',
      () async {
        final d = junoDesign.toJson();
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
