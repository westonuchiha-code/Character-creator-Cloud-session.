// Crests and jumps (road_crest.dart): a piece of road with a hump, whole
// all along, smooth enough for a slow car and steep enough for a fast one
// to fly; measured on the exported .glb read back.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

const _g = RoomDesign(
  name: 'Jumps',
  width: 320,
  depth: 500,
  floor: 'phGrass',
  outdoor: true,
);

RoomDesign _road(RoadPiece mid, {int lanes = 1, double after = 60}) =>
    _g.copyWith(
      streets: [
        RoomStreet(
          id: 'j',
          points: const [(160, 40)],
          walk: 0,
          crossings: false,
          edges: true,
          pieces: [
            const RoadPiece(length: 30),
            mid,
            RoadPiece(length: after),
          ],
        ).withLanes(forward: lanes, backward: lanes, lane: 3.75),
      ],
    );

void main() {
  test('saved with the design, its height kept to its length', () {
    const p = RoadPiece(length: 60, crest: RoadCrest.jump(height: 3));
    expect(RoadPiece.fromJson(p.toJson()), p);
    expect(const RoadPiece(length: 60).toJson().containsKey('crest'), isFalse);
    const tall = RoadPiece(length: 40, crest: RoadCrest.jump(height: 6));
    expect(tall.fitted.crest!.height, closeTo(2.8, 1e-9));
    expect(
      const RoadPiece(
        length: 100,
        crest: RoadCrest.jump(height: 9),
      ).fitted.crest!.height,
      6,
    );
    expect(p.copyWith(tunnel: true).fitted.crest, isNull);
    expect(p.copyWith(kind: RoadPieceKind.curve).fitted.crest, isNull);
    expect(p.copyWith(length: 8).fitted.crest, isNull);
  });

  for (final (name, p) in const [
    ('a crest', RoadPiece(length: 50, crest: RoadCrest(height: 2.5))),
    ('a jump', RoadPiece(length: 60, crest: RoadCrest.jump())),
    (
      'a big jump falling away',
      RoadPiece(length: 100, rise: -6, crest: RoadCrest.jump(height: 6)),
    ),
    (
      'a jump the other way, on a bridge',
      RoadPiece(
        length: 60,
        bridge: true,
        crest: RoadCrest.jump(height: 3, back: true),
      ),
    ),
    (
      'a crest on a banked curve',
      RoadPiece(
        kind: RoadPieceKind.curve,
        radius: 60,
        angle: 45,
        bank: 5,
        crest: RoadCrest(height: 1.5),
      ),
    ),
  ]) {
    test('$name: whole, in its shape, and its flights true', () async {
      for (final lanes in const [1, 2]) {
        final d = _road(p, lanes: lanes);
        final (:node, :roads, json: _) = await exportedRoads(d);
        final all = RoadFaces(
          node,
          (n) => !n.endsWith('_shine') && !n.startsWith('sky'),
        );
        final net = streetNetOf(d);
        final len = net.length(0);
        final side = net.sectionAt(0, 0);
        var off = 0.0;
        for (var s = 1.0; s < len - 1; s += 0.25) {
          final (x, z, fx, fz) = net.frameAt(0, s);
          for (var o = 0.3 - side.left; o < side.right - 0.2; o += 0.9) {
            final y = all.top(x - fz * o, z + fx * o);
            expect(y, isNotNull, reason: 'a hole at $s, $o');
            off = math.max(off, (y! - streetSurfaceAt(d, net, 0, s, o)).abs());
          }
        }
        expect(off, lessThan(0.08), reason: name);
        // The data: where it is, and a flight ends on the road it says.
        final c = (roads.single['crests'] as List).single as Map;
        expect((c['from'], c['kind']), (30, p.crest!.kind.name));
        final ways = (c['ways'] as List).cast<Map>();
        expect(ways, hasLength(p.crest!.kind == CrestKind.crest ? 2 : 1));
        for (final w in ways) {
          final flights = (w['flights'] as List).cast<Map>();
          expect(flights, isNotEmpty, reason: name);
          // (Slower than it says, no flight; well over it, always.)
          for (final v in crestSpeeds) {
            final air = (w['airKmh'] as num) / 3.6;
            if (v > air && v < air * 1.1) continue; // (Only just light.)
            expect(
              flights.any((f) => f['speed'] == v),
              v > air,
              reason: '$name at $v: ${w['airKmh']}',
            );
          }
          var before = 0.0;
          for (final f in flights) {
            final far = (f['distance'] as num).toDouble();
            expect(far, greaterThan(before));
            before = far;
            if (f['onRoad'] == true && p.kind == RoadPieceKind.straight) {
              final [x, y, z] = (f['at'] as List).cast<num>();
              expect(
                all.top(x.toDouble(), z.toDouble()),
                closeTo(y, 0.15),
                reason: '$name at ${f['speedKmh']}',
              );
            }
          }
          // ignore: avoid_print
          if (lanes == 1)
            print(
              '$name ${w['way']}: ${w['angle']} deg, from '
              '${w['airKmh']} km/h: ${[for (final f in flights) '${f['speedKmh']}: ${f['distance']} m ${f['airtime']} s hits ${f['impact']}'].join('; ')}',
            );
        }
      }
    });
  }
}
