// Size data in a ride's .glb (EXPORTS.md, "Size"): `size` and `bounds`
// as every creator writes them, and what the ride really reaches.
import 'dart:typed_data';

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
        _colour16(glb, '${type.id} ${d.name}');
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
        // On the ground (its wheels, or a snowboard's base, on y = 0; a
        // snowboard's fins reach down into the snow below it).
        final finned =
            type == skateboardType && BoardSpec(d).extras.contains('fins');
        expect(lo[1], closeTo(finned ? -0.035 : 0, 0.01), reason: why);
        rows.add('$why: ${exportSizeText(real)}');
      }
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}

/// Baked light (`COLOR_0`) in 16 bits, as every export: linear light in
/// 8 rounds the dark shades to a few sRGB steps.
void _colour16(Uint8List glb, String why) {
  final json = glbJson(glb)!;
  final accessors = (json['accessors'] as List).cast<Map>();
  var seen = 0;
  for (final mesh in (json['meshes'] as List).cast<Map>()) {
    for (final p in (mesh['primitives'] as List).cast<Map>()) {
      final i = (p['attributes'] as Map)['COLOR_0'] as int?;
      if (i == null) continue;
      seen++;
      expect(accessors[i]['componentType'], 5123, reason: why);
      expect(accessors[i]['normalized'], isTrue, reason: why);
    }
  }
  expect(seen, greaterThan(0), reason: why);
}
