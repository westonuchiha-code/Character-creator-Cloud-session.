// The home computer's monitor is the size of a real one beside a grown-up
// (about 35 cm high), in the exported file: its drawn parts, its screen
// and its solids alike.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the monitor in the .glb: drawn, screen and solids at one size', () {
    var d = const RoomDesign(name: 'Room', width: 16, depth: 12);
    d = placeObject(d, 'desk', 8, 4, 0).$1!;
    d = placeObject(d, 'sgMonitor', 9, 5, 0).$1!;
    final json = glbJson(exportRoomGlb(d))!;
    final nodes = (json['nodes']! as List).cast<Map>();
    final o = nodes.firstWhere((n) => n['name'] == 'obj_sgMonitor1');
    // On the desk, on its one cell.
    expect((o['translation'] as List)[1], closeTo(0.76, 1e-6));
    expect((o['extras'] as Map)['standsOn'], 'desk1');
    expect((o['extras'] as Map)['footprint'], [1, 1]);
    // What is drawn: the least and the most of its meshes.
    (List<double>, List<double>) box(bool Function(String name) of) {
      final lo = List.filled(3, double.infinity);
      final hi = List.filled(3, double.negativeInfinity);
      for (final n in nodes) {
        final name = '${n['name']}';
        if (!name.startsWith('sgMonitor1_') || n['mesh'] == null) continue;
        if (!of(name)) continue;
        for (final p
            in ((json['meshes']! as List)[n['mesh'] as int]
                    as Map)['primitives']
                as List) {
          final a =
              (json['accessors']! as List)[((p as Map)['attributes']
                          as Map)['POSITION']
                      as int]
                  as Map;
          for (var k = 0; k < 3; k++) {
            lo[k] = math.min(lo[k], ((a['min'] as List)[k] as num).toDouble());
            hi[k] = math.max(hi[k], ((a['max'] as List)[k] as num).toDouble());
          }
        }
      }
      return (lo, hi);
    }

    final (lo, hi) = box((_) => true);
    expect(lo[1], closeTo(0, 1e-3));
    expect(hi[1], closeTo(0.351, 1e-3));
    expect(hi[0] - lo[0], closeTo(0.404, 5e-3));
    // Within its half-metre cell.
    for (final k in [0, 2]) {
      expect(lo[k], greaterThan(-0.25));
      expect(hi[k], lessThan(0.25));
    }
    // Both pictures' screens, 24 cm high.
    for (final s in ['sg_screenA', 'sg_screenB']) {
      final (a, b) = box((n) => n.endsWith(s));
      expect(b[1] - a[1], closeTo(0.239, 2e-3), reason: s);
    }
    final solids = ((o['extras'] as Map)['solids'] as List).cast<Map>();
    expect(
      solids.map((s) => s['top'] as num).reduce(math.max),
      closeTo(0.351, 2e-3),
    );
    final xs = [
      for (final s in solids)
        for (final p in s['outline'] as List) ((p as List)[0] as num),
    ];
    expect(xs.reduce(math.max) - xs.reduce(math.min), greaterThan(0.4));
  });
}
