// The simple collision shapes in a room's file (`solids`, solids.dart),
// read back from the .glb: every building form and every object.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return (jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map).cast();
}

/// Where the drawn meshes of [nodes] under node [at] cross height [y] of
/// [at]'s own space: each triangle's cut (its ends
/// and middle), and its node.
List<(double, double, String)> _cuts(
  Uint8List glb,
  Map<String, Object?> json,
  int at,
  double y,
) {
  final data = ByteData.sublistView(glb);
  final bin = 20 + data.getUint32(12, Endian.little) + 8;
  final nodes = (json['nodes']! as List).cast<Map>();
  int start(Map a) {
    final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
    return bin +
        (v['byteOffset'] as int? ?? 0) +
        (a['byteOffset'] as int? ?? 0);
  }

  final out = <(double, double, String)>[];
  void walk(int n, double ox, double oy, double oz) {
    final node = nodes[n];
    if (n != at) {
      // (Placed only, not turned: a building's parts.)
      if (node['rotation'] != null) return;
      final t = (node['translation'] as List? ?? [0, 0, 0]).cast<num>();
      ox += t[0];
      oy += t[1];
      oz += t[2];
    }
    if (node['mesh'] case final int m) {
      for (final p
          in (((json['meshes']! as List)[m] as Map)['primitives'] as List)
              .cast<Map>()) {
        final acc = (json['accessors']! as List).cast<Map>();
        final pos = acc[(p['attributes'] as Map)['POSITION'] as int];
        final ix = acc[p['indices'] as int];
        expect(pos['componentType'], 5126);
        final p0 = start(pos),
            i0 = start(ix),
            wide = ix['componentType'] == 5125;
        (double, double, double) corner(int k) {
          final v = wide
              ? data.getUint32(i0 + k * 4, Endian.little)
              : data.getUint16(i0 + k * 2, Endian.little);
          double f(int c) =>
              data.getFloat32(p0 + v * 12 + c * 4, Endian.little);
          return (f(0) + ox, f(1) + oy, f(2) + oz);
        }

        for (var k = 0; k + 2 < (ix['count'] as int); k += 3) {
          final c = [corner(k), corner(k + 1), corner(k + 2)];
          final on = <(double, double)>[];
          for (var i = 0; i < 3; i++) {
            final a = c[i], b = c[(i + 1) % 3];
            if ((a.$2 < y) == (b.$2 < y)) continue;
            final f = (y - a.$2) / (b.$2 - a.$2);
            on.add((a.$1 + (b.$1 - a.$1) * f, a.$3 + (b.$3 - a.$3) * f));
          }
          if (on.length == 2) {
            for (final f in [0.0, 0.5, 1.0]) {
              out.add((
                on[0].$1 + (on[1].$1 - on[0].$1) * f,
                on[0].$2 + (on[1].$2 - on[0].$2) * f,
                '${node['name']}',
              ));
            }
          }
        }
      }
    }
    for (final c in node['children'] as List? ?? const []) {
      walk(c as int, ox, oy, oz);
    }
  }

  walk(at, 0, 0, 0);
  return out;
}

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
        final json = _json(glb);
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
            for (final (x, z, name) in _cuts(glb, json, i, y)) {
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
              ..._cuts(glb, json, i, y),
              ..._cuts(glb, json, i, lo + 0.03),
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
      expect(solids.length, lessThanOrEqualTo(maxObjectSolids), reason: t.id);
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
    final nodes = (_json(exportRoomGlb(d))['nodes']! as List).cast<Map>();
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
