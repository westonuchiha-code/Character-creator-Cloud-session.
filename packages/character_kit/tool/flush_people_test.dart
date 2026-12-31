// The draw-order check's numbers for the dressed characters: the whole
// cast (cast.dart) and the three base designs, each standing.
//
//   flutter test tool/flush_people_test.dart
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('people', () async {
    final all = [...facetBaseDesigns, ...castDesigns];
    for (var i = 0; i < all.length; i++) {
      final c = await instantiateFacet(
        FacetModel.build(all[i].toSpec(), FacetLook.ps1),
      );
      updateSkins(c.root);
      final r = flushCheck(
        'person $i',
        Scene(sky: 0xFF000000)..root.add(c.root),
        subject: c.root,
        size: 192,
      );
      // ignore: avoid_print
      print('$r ${r.wrongPx} of ${r.covered}');
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
