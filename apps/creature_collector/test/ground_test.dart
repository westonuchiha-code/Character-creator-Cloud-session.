// Out of doors there is ground wherever ground is seen.
import 'package:creature_collector/src/exports/glb.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/walker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  test('what something lights is walked on like the rest', () async {
    if (!haveExports) return markTestSkipped(noExports);
    final bytes = await exported('town.glb');
    final glb = GlbFile.parse(bytes), town = Place.read('town', bytes);
    var lit = 0;
    for (var n = 0; n < glb.nodes.length; n++) {
      final e = glb.extrasOf(n);
      if (e['litOf'] == null || e['layer'] == null) continue;
      glb.forEachTriangle(n, (_, ax, ay, az, bx, by, bz, cx, cy, cz) {
        final x = (ax + bx + cx) / 3, z = (az + bz + cz) / 3;
        final high = (ay + by + cy) / 3;
        if (town.solids.within(x, z, Walker.radius) != (x, z)) return;
        lit++;
        final y = town.solids.floorBelow(x, z, high + 0.01)?.y;
        expect(y, closeTo(high, 0.02), reason: '$x $z');
      });
    }
    expect(lit, greaterThan(20));
    // Past the glowing flowers, by the old couple's.
    final you = Walker(town.solids, x: 9, y: 0.2, z: 6.5);
    for (var i = 0; i < 60; i++) {
      you.advance(1 / 60, 0, -1);
    }
    expect(you.z, lessThan(5.2));
  });
}
