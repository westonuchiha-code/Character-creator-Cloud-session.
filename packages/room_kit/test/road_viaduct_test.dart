// Viaducts (road_viaduct.dart, viaduct_build.dart): a street's bridges on
// round piers with solid barriers, lamps in them and under the deck,
// measured on the exported .glb read back, and its data for a game.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Node, Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_faces.dart';

const _bend = RoadPieceKind.curve;

RoomDesign _area(ViaductLook? look, {double bank = 6, List<RoomStreet>? more}) {
  const g = RoomDesign(
    name: 'Viaduct',
    width: 300,
    depth: 300,
    floor: 'phGrass',
    outdoor: true,
  );
  return g.copyWith(
    terrain: () => RoomTerrain.flat(g),
    streets: [
      RoomStreet(
        id: 'v',
        points: const [(90, 4)],
        walk: 0,
        crossings: false,
        edges: true,
        viaduct: look,
        pieces: [
          const RoadPiece(length: 40, rise: 6.4),
          const RoadPiece(length: 30, bridge: true, rise: 1),
          RoadPiece(
            kind: _bend,
            radius: 60,
            angle: -80,
            bank: bank,
            bridge: true,
          ),
          const RoadPiece(length: 30, bridge: true),
        ],
      ).withLanes(forward: 2, backward: 2, lane: 3.5),
      const RoomStreet(
        id: 'under',
        points: [(4, 118)],
        heading: 90,
        walk: 1.5,
        pieces: [RoadPiece(length: 140)],
      ).withLanes(forward: 1, backward: 1, lane: 3.5),
      ...?more,
    ],
  );
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

void main() {
  test('saved with the design; a street with none saves as it did', () {
    const v = ViaductLook(
      underLamps: false,
      light: TunnelLight.blue,
      lit: true,
    );
    final s = _area(v).streets.first;
    expect(RoomStreet.fromJson(s.toJson()), s);
    expect(s == s.copyWith(viaduct: () => null), isFalse);
    expect(_area(null).streets.first.toJson().containsKey('viaduct'), isFalse);
  });

  test('its road is whole, a barrier each side, the piers under it', () async {
    final d = _area(const ViaductLook());
    final g = await exportedRoads(d);
    final net = streetNetOf(d);
    final (a, b) = net.bridges(0).single;
    final deck = RoadFaces(
      g.node,
      (n) =>
          n.startsWith('street_bridge_v_0') &&
          !n.contains('lamp') &&
          !n.endsWith('_shine'),
    );
    for (var s = a + 0.2; s < b - 0.2; s += 0.37) {
      final (x, z, fx, fz) = net.frameAt(0, s);
      double? top(double o) => deck.top(x - fz * o, z + fx * o);
      final (lo, hi) = roadEdges(net, 0, s);
      for (var o = lo + 0.06; o < hi - 0.06; o += 0.4) {
        expect(
          top(o),
          closeTo(streetSurfaceAt(d, net, 0, s, o), 0.02),
          reason: '$s $o',
        );
      }
      final (l, r) = bridgeEdges(net, 0, s);
      for (final o in [0.1 - l, r - 0.1]) {
        expect(
          top(o),
          closeTo(streetSurfaceAt(d, net, 0, s, o) + viaductBarrier, 0.03),
          reason: 'barrier at $s',
        );
      }
    }
    // The data: round piers, none on the road below, none too far apart.
    final road = g.roads.firstWhere((r) => r['id'] == 'v');
    final bridge = (road['bridges'] as List).single as Map;
    expect((bridge['deck'] as Map)['parapet'], viaductBarrier);
    expect((bridge['deck'] as Map)['depth'], closeTo(1.3, 1e-6));
    expect(bridge['longestSpan'] as num, lessThan(bridgeMaxSpan + 1e-6));
    final piers = (bridge['piers'] as List).cast<Map>();
    expect(piers.length, greaterThanOrEqualTo(10));
    final all = RoadFaces(g.node, (n) => n == 'street_bridge_v_0_concrete');
    for (final p in piers) {
      expect(p['round'], isTrue);
      final [x, y, z] = (p['position'] as List).cast<num>();
      expect(
        net.roadOf(1, x.toDouble(), z.toDouble()),
        greaterThan(1.5 + viaductPier / 2),
      );
      final sp = net.spot(0, x.toDouble(), z.toDouble());
      final under = streetSurfaceAt(d, net, 0, sp.s, sp.o) - 1.3;
      expect(y + (p['height'] as num), closeTo(under, 0.05));
      // (The deck's underside over it is where its head reaches.)
      expect(
        all
            .all(x.toDouble(), z.toDouble())
            .any((h) => (h - under).abs() < 0.06),
        isTrue,
      );
    }
    // Traffic below clears it.
    final over = (bridge['over'] as List).cast<Map>().single;
    expect(over['street'], 'under');
    expect(over['clearance'] as num, greaterThan(bridgeClearance));
    expect(bridge['marks'], isEmpty);
  });

  test('its lamps: on at night, off by day, one over the road below', () async {
    final base = _area(const ViaductLook(light: TunnelLight.blue));
    final ground = <double>[];
    for (final (t, on) in [
      (DayTime.day, false),
      (DayTime.night, false),
      (DayTime.night, true),
    ]) {
      final d = withTimeOfDay(base, t, lightsOn: on);
      final g = await exportedRoads(d);
      final net = streetNetOf(d);
      final lit = _find(g.node, 'street_bridge_v_0_lamps')!;
      final dark = _find(g.node, 'street_bridge_v_0_lamps_off')!;
      expect((lit.visible, dark.visible), (on, !on));
      final bridge =
          (g.roads.firstWhere((r) => r['id'] == 'v')['bridges'] as List).single
              as Map;
      final v = bridge['viaduct'] as Map;
      expect(v['lit'], on);
      expect(v['colour'], '#86B8FF');
      expect((v['nodes'] as Map)['lit'], lit.name);
      final low = ((v['barrierLamps'] as Map)['positions'] as List);
      final under = ((v['underLamps'] as Map)['positions'] as List)
          .cast<List>();
      expect(low.length, greaterThan(25));
      expect(
        [
          for (final [x, _, z] in under)
            net.roadOf(1, (x as num).toDouble(), (z as num).toDouble()),
        ].reduce(math.min),
        lessThan(-2),
      );
      // The road below, under its lamp: lit by it in the file's colours.
      final [
        lx,
        _,
        lz,
      ] = (under.toList()..sort(
            (p, q) => net
                .roadOf(1, (p[0] as num).toDouble(), (p[2] as num).toDouble())
                .compareTo(
                  net.roadOf(
                    1,
                    (q[0] as num).toDouble(),
                    (q[2] as num).toDouble(),
                  ),
                ),
          ))
          .first;
      final at = Vector3((lx as num).toDouble(), 0, (lz as num).toDouble());
      var best = double.infinity, bright = 0.0;
      void walk(Node n) {
        final m = n.mesh;
        if (m != null &&
            n.name.startsWith('street_ground_phAsphalt') &&
            !n.name.endsWith('_shine')) {
          for (var i = 0; i < m.vertexCount; i++) {
            final p = Vector3(m.positions[i * 3], 0, m.positions[i * 3 + 2]);
            final q = (p - at).length;
            if (q < best && m.colors != null) {
              best = q;
              bright = (m.colors![i] & 255).toDouble();
            }
          }
        }
        n.children.forEach(walk);
      }

      walk(g.node);
      expect(best, lessThan(2));
      ground.add(bright);
      if (on) {
        final ex = glbJson(exportRoomGlb(d))['extras']! as Map;
        expect((ex['lightPools'] as Map)['lights'], [lit.name]);
      }
    }
    // (Night, its lamps off and on.)
    expect(ground[2], greaterThan(ground[1] * 1.5));
    expect(ground[0], greaterThan(ground[1]));
  });

  test('the times of day know it has lights', () {
    final d = withTimeOfDay(_area(const ViaductLook()), DayTime.dawn);
    final ex = glbJson(exportRoomGlb(d))['extras']! as Map;
    final t = ex['timeOfDay'] as Map;
    expect(t['lightsOn'], isTrue);
    expect(
      (t['looks'] as List).cast<Map>().firstWhere(
        (l) => l['name'] == 'dawn',
      )['lightsEitherWay'],
      isTrue,
    );
  });

  test('open to a slip road beside it, its barrier not across the way', () {
    final d = _area(
      const ViaductLook(),
      bank: 0,
      more: [
        const RoomStreet(
          id: 'off',
          points: [(10, 10)],
          walk: 0,
          crossings: false,
          viaduct: ViaductLook(),
          slip: RoadSlip(street: 'v', at: 74, beside: 24),
          pieces: [RoadPiece(length: 24, bridge: true)],
        ).withLanes(forward: 1, backward: 0, lane: 3.5).fitted,
      ],
    );
    final net = streetNetOf(d);
    return exportedRoads(d).then((g) {
      final f = RoadFaces(
        g.node,
        (n) =>
            n.startsWith('street_bridge_') &&
            !n.contains('lamp') &&
            !n.endsWith('_shine'),
      );
      final off = <String>[];
      for (var i = 0; i < 3; i += 2) {
        for (final (a, b) in net.bridges(i)) {
          for (var s = a + 0.3; s < b - 0.3; s += 0.5) {
            final (x, z, fx, fz) = net.frameAt(i, s);
            final (lo, hi) = roadEdges(net, i, s);
            for (var o = lo + 0.15; o < hi - 0.15; o += 0.5) {
              final px = x - fz * o, pz = z + fx * o;
              if (px.abs() > 74 || pz.abs() > 74) continue;
              final top = f.top(px, pz);
              final e = top == null
                  ? 9.0
                  : (top - streetSurfaceAt(d, net, i, s, o)).abs();
              if (e > 0.03) off.add('$i $s $o $e');
            }
          }
        }
      }
      expect(off, isEmpty);
    });
  });
}
