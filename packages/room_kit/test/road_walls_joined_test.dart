// A bridge's walls in the road data (`parapets`) where its deck leans, is
// a viaduct or has a slip road or a fork joining it: each point is at the foot of a
// wall that is drawn, and no wall is listed where the deck is open.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

void main() {
  RoomDesign area(List<RoomStreet> streets) {
    const d = RoomDesign(
      name: 'Bridges',
      width: 200,
      depth: 200,
      floor: 'phGrass',
      outdoor: true,
    );
    return d.copyWith(terrain: () => RoomTerrain.flat(d), streets: streets);
  }

  RoomStreet road({double bank = 0, bool viaduct = false, double walk = 0}) =>
      RoomStreet(
        id: 'h',
        points: const [(100, 6)],
        walk: walk,
        crossings: false,
        edges: true,
        rails: StreetRails.none,
        viaduct: viaduct ? const ViaductLook() : null,
        pieces: [
          const RoadPiece(length: 30, rise: 5),
          const RoadPiece(length: 40, bridge: true),
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: 60,
            angle: 45,
            bank: bank,
            bridge: true,
          ),
        ],
      ).withLanes(forward: 2, backward: 2, lane: 3.5);
  final slip = RoomStreet(
    id: 'off',
    points: const [(10, 10)],
    walk: 0,
    crossings: false,
    edges: true,
    rails: StreetRails.none,
    slip: const RoadSlip(street: 'h', at: 34, beside: 20),
    pieces: const [
      RoadPiece(length: 10, bridge: true),
      RoadPiece(kind: RoadPieceKind.curve, radius: 40, angle: 45, bridge: true),
    ],
  ).withLanes(forward: 1, backward: 0, lane: 3.5).fitted;
  // (A fork off the deck's start, the street bending the other way.)
  RoomStreet fork({bool viaduct = false}) => RoomStreet(
    id: 'y',
    points: const [(0, 0)],
    walk: 0,
    crossings: false,
    edges: true,
    rails: StreetRails.none,
    fork: const RoadFork(street: 'h', at: 34, right: false),
    viaduct: viaduct ? const ViaductLook() : null,
    pieces: const [
      RoadPiece(
        kind: RoadPieceKind.curve,
        radius: 70,
        angle: -45,
        bridge: true,
      ),
    ],
  ).withLanes(forward: 2, backward: 2, lane: 3.5);
  final cases = <String, List<RoomStreet>>{
    'level': [road()],
    'banked, with pavements': [road(bank: 9, walk: 1.5)],
    'a viaduct': [road(viaduct: true)],
    'a slip road joining on the deck': [road(), slip],
    'a slip road joining on a viaduct': [road(viaduct: true), slip],
    'a fork on the deck': [road(), fork()],
    'a fork on a viaduct': [road(viaduct: true), fork(viaduct: true)],
  };
  test('a fork with only one of the two on a bridge is marked', () {
    List<Object?> marks(RoomStreet y) => [
      for (final m in streetGameData(area([road(), y])).last['marks']! as List)
        (m as Map)['kind'],
    ];
    expect(marks(fork()), isNot(contains('forkOffLand')));
    expect(
      marks(
        fork().copyWith(
          pieces: [for (final p in fork().pieces) p.copyWith(bridge: false)],
        ),
      ),
      contains('forkOffLand'),
    );
  });
  for (final e in cases.entries) {
    test('${e.key}: walls listed as drawn', () async {
      final d = area(e.value);
      final out = await exportedRoads(d);
      final net = streetNetOf(d);
      final all = RoadFaces(out.node, (n) => n.startsWith('street_bridge'));
      var opened = 0, seen = 0;
      for (final (i, r) in out.roads.indexed) {
        final st = net.streets[i];
        for (final b in ((r['bridges'] as List?) ?? const []).cast<Map>()) {
          final a0 = (b['from'] as num).toDouble();
          final b0 = (b['to'] as num).toDouble();
          final walls = (b['parapets'] as List).cast<Map>();
          bool listed(double s, bool right) => walls.any((w) {
            if ((w['side'] == 'right') != right) return false;
            final ss = (w['s'] as List).cast<num>();
            return s >= ss.first && s <= ss.last;
          });
          for (final right in const [false, true]) {
            for (var s = a0 + 1.5; s < b0 - 1.5; s += 0.5) {
              final open = deckOpen(d, net, i, s, right: right);
              // (They change at a whole metre near there.)
              if (deckOpen(d, net, i, s - 1.2, right: right) != open ||
                  deckOpen(d, net, i, s + 1.2, right: right) != open) {
                continue;
              }
              expect(listed(s, right), !open, reason: '${st.id} $s $right');
              if (open) opened++;
            }
          }
          for (final w in walls) {
            final side = w['side'] == 'right' ? 1.0 : -1.0;
            final h = (w['height'] as num).toDouble();
            final t = (w['thickness'] as num).toDouble();
            expect(h, parapetHigh(st));
            expect(t, parapetWide(st));
            final ss = (w['s'] as List).cast<num>();
            for (final (k, q) in (w['points'] as List).indexed) {
              if (k == 0 || k == ss.length - 1) continue;
              final [x, y, z] = [
                for (final v in q as List) (v as num).toDouble(),
              ];
              final (_, _, fx, fz) = net.frameAt(i, ss[k].toDouble());
              // (Its top, over the outer part of its foot.)
              final o = t * 0.75 * side;
              final top = all.top(x - fz * o, z + fx * o);
              expect(top, isNotNull, reason: '${st.id} at ${ss[k]}');
              expect(top! - y, closeTo(h, 0.08), reason: '${st.id} ${ss[k]}');
              seen++;
            }
          }
        }
      }
      expect(seen, greaterThan(40));
      expect(opened > 0, e.key.contains('slip') || e.key.contains('fork'));
    });
  }
}
