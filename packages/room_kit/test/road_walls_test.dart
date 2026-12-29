// What a game drives by in an area's file (`roads`): each bridge's
// parapets as walls, and where in a lane a whole car stands. Read back
// from the .glb of every area with streets.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'glb_reader.dart';

List<double> _nums(Object? l) => [
  for (final v in l! as List) (v as num).toDouble(),
];

void main() {
  final areas = [
    for (final d in roomSamples)
      if (d.streets.isNotEmpty) d,
  ];
  for (final d in areas) {
    test('${d.name}: its parapets are where they are drawn, and a car put in a '
        'lane stands on the road', () {
      final glb = exportRoomGlb(d);
      final json = glbJson(glb);
      final nodes = (json['nodes']! as List).cast<Map>();
      final root = (json['extras'] ?? (json['scenes']! as List).first) as Map;
      final extras = (root['extras'] ?? root) as Map;
      final roads = (extras['roads'] as List).cast<Map>();
      expect(roads, hasLength(d.streets.length));
      for (final r in roads) {
        for (final b in (r['bridges'] as List? ?? []).cast<Map>()) {
          final walls = (b['parapets'] as List).cast<Map>();
          expect(walls.map((w) => w['side']), ['left', 'right']);
          final width = ((b['deck'] as Map)['width'] as num).toDouble();
          final feet = [
            for (final w in walls)
              [for (final p in w['points'] as List) _nums(p)],
          ];
          for (final (k, l) in feet.first.indexed) {
            final q = feet.last[k];
            final w = math.sqrt(
              math.pow(l[0] - q[0], 2) + math.pow(l[2] - q[2], 2),
            );
            expect(w + 2 * bridgeParapetWidth, lessThan(width + 0.01));
          }
          // (The concrete at half each wall's height, near each point.)
          for (final (wi, w) in walls.indexed) {
            final h = (w['height'] as num).toDouble();
            final t = (w['thickness'] as num).toDouble();
            for (final (k, p) in feet[wi].indexed) {
              final o = feet[1 - wi][k];
              final dx = p[0] - o[0], dz = p[2] - o[2];
              final l = math.sqrt(dx * dx + dz * dz);
              var inner = 1e9, outer = 1e9;
              for (final (i, n) in nodes.indexed) {
                if (n['mesh'] == null || !'${n['name']}'.contains('concrete')) {
                  continue;
                }
                for (final (x, z, _) in glbCuts(glb, json, i, p[1] + h / 2)) {
                  double to(double by) => math.sqrt(
                    math.pow(x - p[0] - dx / l * by, 2) +
                        math.pow(z - p[2] - dz / l * by, 2),
                  );
                  inner = math.min(inner, to(0));
                  outer = math.min(outer, to(t));
                }
              }
              final why = '${b['id']} ${w['side']} at $p';
              expect(inner, lessThan(0.05), reason: why);
              expect(outer, lessThan(0.05), reason: why);
            }
          }
        }
        for (final l in (r['lanes'] as List).cast<Map>()) {
          final full = l['full'], cars = l['cars'];
          if (full == null) {
            expect(cars, isNull);
            continue;
          }
          if (cars == null) continue;
          final [f0, f1] = _nums(full);
          final [c0, c1] = _nums(cars);
          expect(c0, greaterThanOrEqualTo(f0 - 1e-3), reason: '${l['id']}');
          expect(c1, lessThanOrEqualTo(f1 + 1e-3), reason: '${l['id']}');
          if (l['loop'] != true) {
            final len = (r['length'] as num).toDouble();
            expect(c0, greaterThan(2.1), reason: '${l['id']}');
            expect(c1, lessThan(len - 2.1), reason: '${l['id']}');
          }
          // (A kei car, 3.4 m by 1.48, with its middle on any of the
          // lane's points in that stretch: all of it in the area.)
          final s = _nums(l['s']);
          final pts = [for (final p in l['points'] as List) _nums(p)];
          for (var k = 0; k < s.length; k++) {
            if (s[k] < c0 || s[k] > c1) continue;
            final a = pts[math.max(0, k - 1)];
            final b = pts[math.min(s.length - 1, k + 1)];
            final len = math.sqrt(
              math.pow(b[0] - a[0], 2) + math.pow(b[2] - a[2], 2),
            );
            final fx = (b[0] - a[0]) / len, fz = (b[2] - a[2]) / len;
            for (final (u, v) in const [
              (1.7, 0.74),
              (1.7, -0.74),
              (-1.7, 0.74),
              (-1.7, -0.74),
            ]) {
              final x = pts[k][0] + fx * u - fz * v;
              final z = pts[k][2] + fz * u + fx * v;
              expect(x.abs(), lessThan(d.widthM / 2), reason: '${l['id']}');
              expect(z.abs(), lessThan(d.depthM / 2), reason: '${l['id']}');
            }
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
