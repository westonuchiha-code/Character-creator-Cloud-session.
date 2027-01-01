// Streets at different heights meeting at any angle: their pavements are
// one whole surface, no steps and no holes, measured on the exported .glb.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

const _g = RoomDesign(
  name: 'Corners',
  width: 200,
  depth: 200,
  floor: 'phGrass',
  outdoor: true,
);

void main() {
  for (final way in const ['turn', 'ends', 'end on middle', 'cross']) {
    test('$way, 25 to 120 degrees, on slopes: no steps, no holes', () async {
      for (final (sx, sz) in const [(0.1, 0.1), (0.0, 0.12), (-0.12, 0.05)]) {
        for (final deg in const [25, 30, 45, 60, 90, 120]) {
          final a = deg * math.pi / 180;
          (int, int) at(double r, double t) => (
            100 + (r * math.sin(t)).round(),
            100 + (r * math.cos(t)).round(),
          );
          const mid = (100, 100);
          final d = _g.copyWith(
            terrain: () =>
                terrainFrom(_g, (x, z) => sx * x + sz * z, (x, z) => 'phGrass'),
            streets: way == 'turn'
                ? [
                    RoomStreet(id: 'a', points: [at(90, 0), mid, at(90, a)]),
                  ]
                : [
                    RoomStreet(
                      id: 'a',
                      points: [
                        way == 'ends' ? mid : at(90, math.pi),
                        at(90, 0),
                      ],
                    ),
                    RoomStreet(
                      id: 'b',
                      points: [
                        way == 'cross' ? at(90, a + math.pi) : mid,
                        at(90, a),
                      ],
                    ),
                  ],
          );
          final (:node, roads: _, json: _) = await exportedRoads(d);
          final all = RoadFaces(
            node,
            (n) => !n.endsWith('_shine') && !n.startsWith('sky'),
            flat: 0,
          );
          final pave = RoadFaces(
            node,
            (n) => n.contains('street') && !n.endsWith('_shine'),
            flat: 0,
          );
          const by = 0.21;
          for (var x = -26.0; x < 26; x += by) {
            for (var z = -26.0; z < 26; z += by) {
              final why = '$way $deg, slope $sx $sz, at $x $z';
              expect(all.top(x, z), isNotNull, reason: 'hole: $why');
              final p = pave.top(x, z);
              if (p == null) continue;
              for (final q in [pave.top(x + by, z), pave.top(x, z + by)]) {
                // (A kerb is 0.1 and the slope a few centimetres.)
                if (q != null) {
                  expect((p - q).abs(), lessThan(0.26), reason: 'step: $why');
                }
              }
            }
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
