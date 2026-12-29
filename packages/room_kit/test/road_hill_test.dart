// Mountain roads (road_hill.dart, hill_build.dart): a street's pieces cut
// into a hillside, rock or a wall above, a rail and a solid drop below,
// legs above one another; measured on the exported .glb read back.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Node;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

const _bend = RoadPieceKind.curve;
const _g = RoomDesign(
  name: 'Mountain',
  width: 360,
  depth: 360,
  floor: 'phGrass',
  outdoor: true,
);

RoomStreet _road(List<RoadPiece> pieces, (int, int) start) => RoomStreet(
  id: 'm',
  points: [start],
  walk: 0,
  crossings: false,
  edges: true,
  pieces: pieces,
).withLanes(forward: 1, backward: 1, lane: 3.75);

/// A road round a real hillside, higher to its left.
RoomDesign _side(RoadHill h) => _g.copyWith(
  terrain: () => terrainFrom(
    _g,
    (x, z) => 0.55 * (x + 90) + 2 * math.sin(z / 14),
    (x, z) => 'phGrass',
  ),
  streets: [
    _road(
      [
        RoadPiece(length: 30, hill: h),
        RoadPiece(kind: _bend, radius: 45, angle: 35, bank: 6, hill: h),
        RoadPiece(kind: _bend, radius: 45, angle: -60, bank: 6, hill: h),
        RoadPiece(length: 30, hill: h),
      ],
      (190, 40),
    ),
  ],
);

/// Two legs above one another on flat land, a hairpin between.
RoomDesign _legs({HillFace down = HillFace.earth, double climb = 9}) =>
    _g.copyWith(
      terrain: () => RoomTerrain.flat(_g),
      streets: [
        _road(
          [
            RoadPiece(
              length: 90,
              rise: climb,
              hill: RoadHill(side: HillSide.left, high: 7, down: down),
            ),
            RoadPiece(
              kind: _bend,
              radius: 15,
              angle: -180,
              bank: 8,
              rise: 3,
              hill: RoadHill(down: down),
            ),
            RoadPiece(
              length: 90,
              rise: climb,
              hill: RoadHill(side: HillSide.right, high: 6, down: down),
            ),
          ],
          (160, 80),
        ),
      ],
    );

void main() {
  test('saved with the design; a piece not in a hillside saves as it did', () {
    const h = RoadHill(
      up: HillFace.wall,
      down: HillFace.rock,
      slope: 45,
      rail: false,
      side: HillSide.right,
      high: 9,
      colourway: 'slate',
    );
    const p = RoadPiece(length: 40, hill: h);
    expect(RoadPiece.fromJson(p.toJson()), p);
    expect(p.copyWith(hill: () => null).toJson().containsKey('hill'), isFalse);
    expect(p == p.copyWith(hill: () => null), isFalse);
    // (Not on a bridge or in a tunnel: those have their own sides.)
    expect(p.copyWith(bridge: true).fitted.hill, isNull);
    expect(p.copyWith(tunnel: true).fitted.hill, isNull);
  });

  for (final (what, d) in [
    ('a hillside', _side(const RoadHill())),
    ('two legs', _legs()),
    ('a wall above, rock below', _legs(down: HillFace.rock)),
  ]) {
    test('$what: its road is clear, whole and railed at the drop', () async {
      final (:roads, :node, json: _) = await exportedRoads(d);
      final r = roads.single;
      final all = RoadFaces(node, _solid);
      final land = RoadFaces(
        node,
        (n) => n.startsWith('terrain') || n == 'floor',
      );
      final net = streetNetOf(d);
      // (Every half metre along it, right across: its surface on top,
      // nothing over it.)
      for (var s = 1.0; s < net.length(0) - 1; s += 0.5) {
        final (x, z, fx, fz) = net.frameAt(0, s);
        for (var o = -3.9; o <= 3.91; o += 1.3) {
          final px = x - fz * o, pz = z + fx * o;
          final y = streetSurfaceAt(d, net, 0, s, o);
          final top = all.top(px, pz);
          expect(top, isNotNull, reason: 'a hole at $s, $o');
          expect(top, closeTo(y, 0.12), reason: '$what at $s, $o');
        }
      }
      // The faces it says it has stand there, and the land stays behind.
      final faces = (r['faces'] as List).cast<Map>();
      expect(faces, isNotEmpty);
      final names = <String>{};
      void walk(Node n) {
        names.add(n.name);
        n.children.forEach(walk);
      }

      walk(node);
      for (final f in faces) {
        expect(f['solid'], isTrue);
        expect(names, containsAll((f['nodes'] as List).cast<String>()));
      }
      var seen = 0;
      for (final run in hillLandOf(d)!.runs) {
        for (final p in run.points) {
          for (final part in const [0.25, 0.5, 0.75]) {
            final h = p.height * part, out = h / run.face.tan;
            final y = land.top(p.x + p.bx * out, p.z + p.bz * out);
            if (y == null) continue;
            seen++;
            expect(
              y,
              lessThan(run.up ? p.y + h : p.y - h + 0.02),
              reason: 'the land comes through a face at ${p.s}',
            );
          }
        }
      }
      expect(seen, greaterThan(100));
      // A rail along the drop, none against the rock.
      final rails = (r['rails'] as List).cast<Map>();
      expect(rails, isNotEmpty);
      for (final f in faces.where((f) => f['where'] == 'uphill')) {
        final mid = ((f['from'] as num) + (f['to'] as num)) / 2;
        bool at(Map q, String side) =>
            q['side'] == side && q['from'] as num < mid && q['to'] as num > mid;
        final other = f['side'] == 'left' ? 'right' : 'left';
        expect(rails.any((q) => at(q, other)), isTrue);
        expect(rails.any((q) => at(q, f['side'] as String)), isFalse);
      }
    });
  }

  test('its drop is solid all the way down onto the leg below', () async {
    for (final climb in const [6.0, 12.0]) {
      final d = _legs(climb: climb);
      final (:node, roads: _, json: _) = await exportedRoads(d);
      final all = RoadFaces(node, _solid, flat: 0);
      final net = streetNetOf(d);
      final len = net.length(0);
      // (Off the upper leg's outside edge, straight at the lower leg.)
      for (var s = len - 80; s < len - 10; s += 5) {
        final (x, z, fx, fz) = net.frameAt(0, s);
        final y0 = streetSurfaceAt(d, net, 0, s);
        var last = y0;
        double? lowest;
        for (var o = 4.0; o < 34; o += 0.5) {
          final px = x + fz * o, pz = z - fx * o;
          final y = all.top(px, pz);
          expect(y, isNotNull, reason: 'a hole beside $s, $o m out');
          // (Never up again but over the lower leg's own rock's top.)
          expect(y! - last, lessThan(3.5));
          last = y;
          lowest = math.min(lowest ?? y, y);
        }
        // It got down to the road below.
        final sp = net.spot(0, x + fz * 30, z - fx * 30);
        expect(
          lowest,
          lessThan(streetSurfaceAt(d, net, 0, sp.s) + 0.5),
          reason: 'from $s, legs ${climb + 3} m apart and more',
        );
      }
    }
  });

  test('a street with none has the same land as ever', () {
    final d = _legs();
    final plain = d.copyWith(
      streets: [
        d.streets.single.copyWith(
          pieces: [
            for (final p in d.streets.single.pieces)
              p.copyWith(hill: () => null),
          ],
        ),
      ],
    );
    expect(hillLandOf(plain), isNull);
    expect(streetGameData(plain).single.containsKey('hills'), isFalse);
    expect(streetGameData(d).single['hills'], hasLength(3));
  });
}

bool _solid(String n) => !n.endsWith('_shine') && !n.startsWith('sky');
