// Banked hairpins on a slope, 15 metres round: every width of road, both
// ways, climbing and falling, on the land and in a hillside; measured on
// the exported .glb read back.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

const _g = RoomDesign(
  name: 'Hairpin',
  width: 320,
  depth: 320,
  floor: 'phGrass',
  outdoor: true,
);

/// Lanes each way and their width: 8, 11, 14 and 22 metres of road.
const _widths = [(1, 1, 4.0), (2, 1, 3.65), (2, 2, 3.5), (3, 3, 3.65)];

void main() {
  for (final (f, b, lane) in _widths) {
    test('${((f + b) * lane).round()} m of road round 15 m, banked, on a '
        'slope: smooth, whole, as steep as asked', () async {
      for (final (turn, rise, bank, hill) in const [
        (180.0, 5.0, 9.0, null),
        (-180.0, -5.0, 12.0, null),
        (-180.0, 5.0, 9.0, RoadHill()),
        (180.0, 4.0, 6.0, RoadHill(down: HillFace.wall)),
      ]) {
        final d = _g.copyWith(
          streets: [
            RoomStreet(
              id: 'h',
              points: [(turn > 0 ? 200 : 120, 100)],
              walk: 0,
              crossings: false,
              edges: true,
              pieces: [
                RoadPiece(length: 50, rise: rise, hill: hill),
                RoadPiece(
                  kind: RoadPieceKind.curve,
                  radius: 15,
                  angle: turn,
                  bank: bank,
                  rise: rise,
                  hill: hill,
                ),
                RoadPiece(length: 50, rise: rise, hill: hill),
              ],
            ).withLanes(forward: f, backward: b, lane: lane),
          ],
        );
        final why = '$turn, up $rise, banked $bank, hill ${hill != null}';
        final (:node, :roads, json: _) = await exportedRoads(d);
        final net = streetNetOf(d);
        expect(net.streets.single.pieces[1].radius, 15, reason: why);
        final all = RoadFaces(
          node,
          (n) => !n.endsWith('_shine') && !n.startsWith('sky'),
        );
        final side = net.sectionAt(0, 60);
        const from = 50.0, to = 50 + 15 * math.pi;
        expect(((roads.single['bank'] as Map)['most'] as num), bank);
        var roughest = 0.0, off = 0.0;
        for (var o = 0.3 - side.left; o <= side.right - 0.3; o += 0.7) {
          double? before, slope;
          for (var s = from - 20; s <= to + 20; s += 0.5) {
            final (x, z, fx, fz) = net.frameAt(0, s);
            final y = all.top(x - fz * o, z + fx * o);
            expect(y, isNotNull, reason: 'a hole at $s, $o: $why');
            off = math.max(off, (y! - streetSurfaceAt(d, net, 0, s, o)).abs());
            if (before != null) {
              // (How far it is along here at this distance from the middle.)
              final on = s > from && s < to;
              final step = 0.5 * (on ? 1 - o * turn.sign / 15 : 1);
              final g = (y - before) / step;
              if (slope != null) {
                roughest = math.max(roughest, (g - slope).abs() * step);
              }
              slope = g;
            }
            before = y;
          }
        }
        // (The road and the next leg's land never a wheel's width out of
        // the shape the game is told.)
        expect(off, lessThan(0.07), reason: why);
        expect(roughest, lessThan(0.1), reason: why);
      }
    });
  }

  test('a road that climbs has its land under it, terrain or not', () async {
    RoomDesign at(double rise, {List<GroundArea> areas = const []}) =>
        _g.copyWith(
          areas: areas,
          streets: [
            RoomStreet(
              id: 'h',
              points: const [(160, 100)],
              pieces: [RoadPiece(length: 60, rise: rise)],
            ),
          ],
        );
    for (final rise in const [6.0, -6.0]) {
      final d = at(rise);
      final (:node, roads: _, json: _) = await exportedRoads(d);
      final all = RoadFaces(node, (n) => !n.startsWith('sky'));
      final road = streetSurfaceAt(d, streetNetOf(d), 0, 40);
      expect(road.abs(), greaterThan(3.5));
      expect(all.top(0, 10), closeTo(road, 0.1), reason: '$rise');
      // (And the land beside it comes up or down to it.)
      final land = RoadFaces(
        node,
        (n) => n.startsWith('terrain') || n == 'floor',
      );
      expect(land.top(7.5, 10), closeTo(road, 1));
      expect(land.top(40, 9.9), closeTo(0, 0.01));
    }
    // (A level one is left as it is.)
    final level = at(0);
    expect(withRoadLand(level), same(level));
    expect(repairRoom(at(6)).terrain, isNotNull);
    expect(repairRoom(level).terrain, isNull);
  });
}
