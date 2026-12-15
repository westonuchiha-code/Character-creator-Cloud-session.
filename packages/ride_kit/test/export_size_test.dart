// Size data in a ride's .glb (EXPORTS.md, "Size"): `size` and `bounds`
// as every creator writes them, and what the ride really reaches.
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every ride type\'s presets state their real size', () {
    final rows = <String>[];
    for (final type in RideKit.types.values) {
      for (final d in type.presets) {
        final glb = exportRideGlb(buildRideModel(d, FacetLook.r480));
        final extras = glbJson(glb)!['extras'] as Map;
        final real = glbMeshBox(glb);
        final why = '${type.id} ${d.name}';
        final (lo, hi) = readExportBounds(extras['bounds'])!;
        final size = (extras['size'] as List).cast<num>();
        for (var a = 0; a < 3; a++) {
          expect(lo[a], closeTo(real.min[a], 1e-3), reason: '$why min $a');
          expect(hi[a], closeTo(real.max[a], 1e-3), reason: '$why max $a');
          expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: why);
        }
        // On the ground (its wheels on y = 0).
        expect(lo[1], closeTo(0, 0.01), reason: why);
        rows.add('$why: ${exportSizeText(real)}');
      }
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}
