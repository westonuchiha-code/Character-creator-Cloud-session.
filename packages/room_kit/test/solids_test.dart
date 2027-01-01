// The simple collision shapes in a room's file (`solids`, solids.dart),
// read back from the .glb: every building form and every object.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'glb_reader.dart';

/// A node's solids: outline, bottom, top and the whole entry.
typedef _S = (List<(double, double)>, double, double, Map<String, Object?>);

List<_S> _solids(Object? node) => [
  for (final s in ((node as Map?)?['extras'] as Map?)?['solids'] as List? ?? [])
    (
      [
        for (final p in (s as Map)['outline'] as List)
          (((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()),
      ],
      (s['bottom'] as num).toDouble(),
      (s['top'] as num).toDouble(),
      s.cast<String, Object?>(),
    ),
];

/// How far ([x], [z]) is inside convex [o] (below 0: outside).
double _in(List<(double, double)> o, double x, double z) {
  var least = double.infinity;
  for (var i = 0; i < o.length; i++) {
    final (ax, az) = o[i];
    final (bx, bz) = o[(i + 1) % o.length];
    final l = math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2));
    if (l < 1e-9) continue;
    least = math.min(least, ((bx - ax) * (z - az) - (bz - az) * (x - ax)) / l);
  }
  return least;
}

void _wellMade(List<_S> solids, String why) {
  for (final (o, lo, hi, _) in solids) {
    expect(o.length, inInclusiveRange(3, 16), reason: why);
    expect(hi, greaterThan(lo), reason: why);
    // (Convex, each going round the same way.)
    for (final (x, z) in o) {
      expect(_in(o, x, z), greaterThan(-0.004), reason: '$why: not convex');
    }
  }
}

/// Objects whose way through or under takes more than eight solids.
const _withWays = {
  'rdTunnelMouth', 'rdTunnelBore', 'inPipeBridge', 'ntfCedarWall', //
  'ntdPineWall', 'ntdDeadClaw', 'ntdDeadForked',
  'spHeapBig', 'bcLifeguard', 'bcUmbrellaStraw', 'wnSkiRack', 'rdCarousel',
};

void main() {
  test('every type of building: solid where it stands, open where it is '
      'open', () {
    for (final type in BuildingType.values) {
      for (final facing in BuildingFacing.values) {
        final b = type.make('b', 20, 20).copyWith(facing: facing);
        final d = RoomDesign(
          name: 'solids',
          width: 128,
          depth: 128,
          outdoor: true,
          buildings: [b],
        );
        final placed = d.buildings.single;
        final glb = exportRoomGlb(d);
        final json = glbJson(glb);
        final nodes = (json['nodes']! as List).cast<Map>();
        // (Each piece's solids in the room: its node's place and turn.)
        final all = <_S>[];
        for (final (i, n) in nodes.indexed) {
          final own = _solids(n);
          if (own.isEmpty || !'${n['name']}'.startsWith('building_')) continue;
          _wellMade(own, '${type.name} ${facing.name}');
          // Whatever is drawn at the height of a car's middle or a
          // walker's chest is on a solid (a wall's trim stands out some).
          for (final y in [0.6, 1.3]) {
            for (final (x, z, name) in glbCuts(glb, json, i, y)) {
              final near = own.fold(-1e9, (v, s) {
                if (s.$2 > y || s.$3 < y) return v;
                return math.max(v, _in(s.$1, x, z));
              });
              expect(
                near,
                greaterThan(-0.4),
                reason: '${type.name}: $name at $x, $y, $z',
              );
            }
          }
          // And no solid is where nothing is drawn: something is at each
          // of its corners, at its foot or halfway up it.
          for (final (o, lo, hi, e) in own) {
            final y = (math.max(lo, 0.0) + hi) / 2 + 0.013;
            if (hi < 0.05) continue;
            final cuts = [
              ...glbCuts(glb, json, i, y),
              ...glbCuts(glb, json, i, lo + 0.03),
            ];
            for (final (x, z) in o) {
              // (Hidden inside the building, against another.)
              if (own.any(
                (s) =>
                    s.$4 != e &&
                    s.$2 < y &&
                    s.$3 > y &&
                    _in(s.$1, x, z) > -0.01,
              )) {
                continue;
              }
              final gap = cuts.fold(
                1e9,
                (v, c) => math.min(
                  v,
                  math.sqrt(math.pow(c.$1 - x, 2) + math.pow(c.$2 - z, 2)),
                ),
              );
              expect(
                gap,
                // (Flights of steps: open round them.)
                lessThan(e['steps'] == true ? 1.8 : 0.6),
                reason: '${type.name}: nothing drawn at $x, $y, $z of $e',
              );
            }
          }
          final t = (n['translation'] as List? ?? [0, 0, 0]).cast<num>();
          final q = (n['rotation'] as List? ?? [0, 0, 0, 1]).cast<num>();
          final a = 2 * math.atan2(q[1].toDouble(), q[3].toDouble());
          final c = math.cos(a), s = math.sin(a);
          for (final (o, lo, hi, e) in own) {
            all.add((
              [
                for (final (x, z) in o)
                  (x * c + z * s + t[0], z * c - x * s + t[2]),
              ],
              lo + t[1],
              hi + t[1],
              e,
            ));
          }
        }
        expect(all, isNotEmpty, reason: type.name);
        // At the height of a car's middle, over its footprint and round it.
        final bays = placed.ground == GroundFloor.bays;
        for (var x = -58.0; x <= -10; x += 0.4) {
          for (var z = -58.0; z <= -10; z += 0.4) {
            final inside = buildingInsideAny(d, placed, x, z);
            final hit = [
              for (final (o, lo, hi, e) in all)
                if (lo < 0.6 && hi > 0.6 && _in(o, x, z) > 0) e,
            ];
            final why =
                '${type.name} ${facing.name} at $x, $z: '
                '${inside.toStringAsFixed(2)} inside';
            // (Under an outside walkway: open between its posts, on its
            // low slab.)
            final walk = all.any(
              (e) => e.$4['steps'] == true && _in(e.$1, x, z) > -0.01,
            );
            if (inside > 0.5 && !bays) {
              expect(hit.isNotEmpty || walk, isTrue, reason: why);
            }
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('a service bay is open floor behind its door', () {
    final b = BuildingType.values
        .map((t) => t.make('b', 20, 20))
        .firstWhere((b) => b.ground == GroundFloor.bays);
    final solids = buildingSolids(b, -0.15);
    final p = BuildingPlan(b);
    final (x0, _, _, zf) = p.body(0);
    for (final (k, m) in p.serviceBays.$2.indexed) {
      List<Solid> at(double z) => [
        for (final s in solids)
          if (s.bottom < 1 && s.top > 1 && _in(s.outline, x0 + m, z) > 0) s,
      ];
      expect(at(zf - 0.1).single.door, 'bay_${k + 1}');
      expect(at(zf - 2), isEmpty);
      expect(at(-p.dz / 2 + 0.5), hasLength(1));
    }
  });

  test('every object: few and simple, inside what is drawn, a pole no '
      'wider than a pole', () {
    var some = 0;
    for (final t in roomObjects) {
      final solids = objectSolids(t);
      if (solids.isNotEmpty) some++;
      // (More only where a way through or under it takes more: these.)
      expect(
        solids.length,
        lessThanOrEqualTo(
          _withWays.contains(t.id) ? maxOpenSolids : maxObjectSolids,
        ),
        reason: t.id,
      );
      _wellMade([
        for (final s in solids) (s.outline, s.bottom, s.top, const {}),
      ], t.id);
      // (Its whole size, from its blocks.)
      var x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9, y1 = -1e9;
      for (final p in t.shape().parts) {
        final m = p.mesh.positions, e = p.transform.storage;
        for (var i = 0; i < m.length; i += 3) {
          double at(int r) =>
              e[r] * m[i] +
              e[4 + r] * m[i + 1] +
              e[8 + r] * m[i + 2] +
              e[12 + r];
          x0 = math.min(x0, at(0));
          x1 = math.max(x1, at(0));
          y1 = math.max(y1, at(1));
          z0 = math.min(z0, at(2));
          z1 = math.max(z1, at(2));
        }
      }
      // (A corner cut down to eight stands out a little.)
      final slack = 0.02 + math.max(x1 - x0, z1 - z0) * 0.12;
      for (final s in solids) {
        expect(s.top, lessThan(y1 + 0.01), reason: t.id);
        for (final (x, z) in s.outline) {
          expect(x, inInclusiveRange(x0 - slack, x1 + slack), reason: t.id);
          expect(z, inInclusiveRange(z0 - slack, z1 + slack), reason: t.id);
        }
      }
      if (t.cover || rampSpecOf(t.id) != null) expect(solids, isEmpty);
    }
    expect(some, greaterThan(500));
    for (final (id, wide) in [('sfLampTall', 0.1), ('ntTreeRound', 0.5)]) {
      final at1m = [
        for (final s in objectSolids(roomObjectType(id)!))
          if (s.bottom < 1.2 && s.top > 1.2) s,
      ];
      expect(at1m, hasLength(1), reason: id);
      expect(at1m.single.area, lessThan(wide), reason: id);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('Town streets: a few hundred solids say what thousands of triangles '
      'did', () {
    final d = townStreetsSample;
    final nodes = (glbJson(exportRoomGlb(d))['nodes']! as List).cast<Map>();
    var count = 0;
    for (final n in nodes) {
      final extras = n['extras'] as Map?;
      final solids = _solids(n);
      count += solids.length;
      _wellMade(solids, '${n['name']}');
      if (extras?['object'] case final String id
          when roomObjectType(id) != null) {
        expect(
          solids.length,
          objectSolids(roomObjectType(id)!).length,
          reason: '${n['name']}',
        );
      }
    }
    expect(count, inInclusiveRange(40, 600));
    // ignore: avoid_print
    print('Town streets: $count solids');
  });
}
