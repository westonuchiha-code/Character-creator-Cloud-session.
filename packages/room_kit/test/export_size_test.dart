// Size data in a room's .glb (EXPORTS.md, "Size"): `size` and `bounds`
// as every creator writes them, and what the room (walls, decks and
// everything in it) really reaches.
import 'package:character_kit/facet.dart'
    show exportSizeText, glbMeshBox, readExportBounds;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('every sample room states its real size', () {
    final rows = <String>[];
    for (final d in [startRoom, ...roomSamples]) {
      final glb = exportRoomGlb(d);
      final extras = glbJson(glb)['extras'] as Map;
      // (The looks an object does not show now are hidden: not in it.
      // Nor is the sky over an outdoor area: its dome is no part of the
      // place.)
      final real = glbMeshBox(
        glb,
        skip: (x) => x['visible'] == false || x['sky'] != null,
      );
      final why = d.name;
      final (lo, hi) = readExportBounds(extras['bounds'])!;
      final size = (extras['size'] as List).cast<num>();
      for (var a = 0; a < 3; a++) {
        expect(lo[a], closeTo(real.min[a], 1e-3), reason: '$why min $a');
        expect(hi[a], closeTo(real.max[a], 1e-3), reason: '$why max $a');
        expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: why);
      }
      // At least its floor plan, and its walls' height indoors.
      expect(size[0], greaterThanOrEqualTo(d.widthM - 1e-3), reason: why);
      expect(size[2], greaterThanOrEqualTo(d.depthM - 1e-3), reason: why);
      if (!d.outdoor) {
        expect(hi[1], greaterThanOrEqualTo(d.height - 1e-3), reason: why);
      }
      rows.add(
        '$why (${d.widthM} x ${d.depthM} m plan): ${exportSizeText(real)}',
      );
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}
