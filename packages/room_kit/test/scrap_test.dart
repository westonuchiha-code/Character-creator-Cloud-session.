// The scrapyard's junk (scrap_props.dart): each heap stands on the
// ground inside its own footprint, is as tall as it says, is made of
// solid faces turned outwards, and stays light enough for a yard full.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('every heap fits its footprint, stands on the ground, stays light', () {
    for (final t in scrapObjects) {
      final k = t.shape();
      var tris = 0;
      var x = 0.0, z = 0.0, lo = 1e9, hi = -1e9;
      for (final p in k.parts) {
        final m = p.mesh;
        tris += m.triangleCount;
        for (var i = 0; i < m.positions.length; i += 3) {
          x = x > m.positions[i].abs() ? x : m.positions[i].abs();
          z = z > m.positions[i + 2].abs() ? z : m.positions[i + 2].abs();
          final y = m.positions[i + 1];
          if (y < lo) lo = y;
          if (y > hi) hi = y;
        }
      }
      // ignore: avoid_print
      print('SCRAP ${t.id}: $tris tris, half $x x $z, $lo to $hi');
      expect(x, lessThanOrEqualTo(t.w * RoomDesign.cell / 2), reason: t.id);
      expect(z, lessThanOrEqualTo(t.d * RoomDesign.cell / 2), reason: t.id);
      expect(lo, inInclusiveRange(-0.001, 0.06), reason: t.id);
      expect(hi, closeTo(t.height, 0.08), reason: t.id);
      expect(tris, lessThan(6500), reason: t.id);
    }
  });
}
