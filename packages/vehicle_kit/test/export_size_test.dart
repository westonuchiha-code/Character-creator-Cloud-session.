// Size data in a vehicle's .glb and sidecar (EXPORTS.md, "Size"): `size`
// and `bounds` as every creator writes them, and what the vehicle really
// reaches.
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show exportSizeText, glbJson, glbMeshBox, readExportBounds;
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

void main() {
  test('every chassis with every body states its real size', () {
    final rows = <String>[];
    for (final c in chassisIds) {
      for (final b in bodyIds) {
        final d = VehicleKit.repair(
          VehicleDesign(parts: {'chassis': c, 'body': b, 'motor': 'outboard'}),
        );
        final m = buildVehicleModel(d);
        final glb = exportVehicleGlb(m);
        _colour16(glb, '$c+$b');
        final extras = glbJson(glb)!['extras'] as Map;
        final real = glbMeshBox(glb);
        final why = '$c+$b';
        for (final j in [extras, vehicleGameJson(m)]) {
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
