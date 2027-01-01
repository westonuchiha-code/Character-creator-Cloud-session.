// What is open stays open in the collision shapes (`solids`, solids.dart):
// driven and walked straight through every object and building, as drawn,
// wherever nothing drawn is in the way, no solid may be.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

typedef _P = (double, double, double);

/// Who goes through: how wide, from which height to which.
const _bodies = {
  'a walker': (0.7, 0.4, 1.8),
  'someone crawling': (0.7, 0.2, 0.6),
  'a car': (2.0, 0.4, 1.5),
  'a lorry': (2.7, 0.4, 3.9),
};

/// The part of [t] between two heights, as how far it reaches along
/// ([ux], [uz]) seen from above; null: none of it.
(double, double)? _across(
  List<_P> t,
  double low,
  double high,
  double ux,
  double uz,
) {
  var a = double.infinity, b = double.negativeInfinity;
  void on(double x, double z) {
    final v = x * ux + z * uz;
    a = math.min(a, v);
    b = math.max(b, v);
  }

  for (var i = 0; i < t.length; i++) {
    final (px, py, pz) = t[i];
    final (qx, qy, qz) = t[(i + 1) % t.length];
    if (py >= low && py <= high) on(px, pz);
    for (final y in [low, high]) {
      if ((py < y) == (qy < y)) continue;
      final f = (y - py) / (qy - py);
      on(px + (qx - px) * f, pz + (qz - pz) * f);
    }
  }
  return a > b ? null : (a, b);
}

/// How much [t] looks the way of ([ux], [uz]): 1 straight at it, -1 away.
double _looks(List<_P> t, double ux, double uz) {
  final [a, b, c] = t;
  final px = b.$1 - a.$1, py = b.$2 - a.$2, pz = b.$3 - a.$3;
  final qx = c.$1 - a.$1, qy = c.$2 - a.$2, qz = c.$3 - a.$3;
  final x = py * qz - pz * qy, y = pz * qx - px * qz, z = px * qy - py * qx;
  final l = math.sqrt(x * x + y * y + z * z);
  return l < 1e-12 ? 0 : (x * ux + z * uz) / l;
}

/// The straight ways through [drawn] for a body, going at right angles to
/// ([ux], [uz]): each as the two sides nothing drawn is between.
List<(double, double)> _ways(
  List<List<_P>> drawn,
  double wide,
  double low,
  double high,
  double ux,
  double uz,
) {
  // (Each with how it looks along that way: a triangle's front.)
  final shut = [
    for (final t in drawn)
      if (_across(t, low, high, ux, uz) case (final a, final b))
        (a, b, _looks(t, ux, uz)),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  final out = <(double, double)>[];
  var to = double.infinity, look = 0.0;
  for (final (a, b, l) in shut) {
    // (Not the hollow behind a wall drawn on one side: a tunnel's lining,
    // seen from inside the hill, looks away from it.)
    if (to != double.infinity && a - to >= wide && look > -0.5 && l < 0.5) {
      out.add((to, a));
    }
    if (to == double.infinity || b > to) (to, look) = (b, l);
  }
  return out;
}

/// The ways through [drawn], each checked against [solids]; how many.
int _check(String what, List<List<_P>> drawn, List<Solid> solids) {
  var ways = 0;
  for (final MapEntry(key: who, value: (wide, low, high)) in _bodies.entries) {
    for (var k = 0; k < 8; k++) {
      final ux = math.cos(k * math.pi / 8), uz = math.sin(k * math.pi / 8);
      for (final (a, b) in _ways(drawn, wide, low, high, ux, uz)) {
        ways++;
        for (final s in solids) {
          if (s.bottom > high - 0.06 || s.top < low + 0.06) continue;
          var lo = double.infinity, hi = double.negativeInfinity;
          for (final (x, z) in s.outline) {
            lo = math.min(lo, x * ux + z * uz);
            hi = math.max(hi, x * ux + z * uz);
          }
          // (A shape may stand out a hand or two beside what is drawn; the
          // way left must do.)
          final left = lo - a, right = b - hi;
          expect(
            hi <= a + 0.32 || lo >= b - 0.32,
            isTrue,
            reason:
                '$what: $who has ${(b - a).toStringAsFixed(2)} m to go '
                'through (${k * 22.5} degrees), shut by ${s.toJson()} '
                '($left, $right)',
          );
        }
      }
    }
  }
  return ways;
}

const _pines = {'ntdPineTall', 'ntdPineBroad', 'ntdPineLean'};

List<List<_P>> _drawn(RoomObjectType t) {
  final start = t.tags.startValue;
  final out = <List<_P>>[];
  for (final p in t.shape().parts) {
    if (p.inStates case final s? when !s.contains(start)) continue;
    // (A dark pine's hanging boughs give way: walked through, its trunk
    // not. dark_woods_test.dart.)
    if (p.tex == 'nt_needle' && _pines.contains(t.id)) continue;
    if (p.inLooks case final l? when !l.contains(0)) continue;
    final m = p.mesh.positions, e = p.transform.storage;
    _P at(int i) {
      double v(int r) =>
          e[r] * m[i * 3] +
          e[4 + r] * m[i * 3 + 1] +
          e[8 + r] * m[i * 3 + 2] +
          e[12 + r];
      return (v(0), v(1), v(2));
    }

    final ix = p.mesh.indices;
    for (var k = 0; k + 2 < ix.length; k += 3) {
      final [a, b, c] = [at(ix[k]), at(ix[k + 1]), at(ix[k + 2])];
      final n = p.mesh.normals, i = ix[k] * 3;
      double v(int r) =>
          e[r] * n[i] + e[4 + r] * n[i + 1] + e[8 + r] * n[i + 2];
      // (Its corners the way round that has its front where its light is.)
      final t = [a, b, c];
      final front =
          _looks(t, v(0), v(2)) +
          ((b.$3 - a.$3) * (c.$1 - a.$1) - (b.$1 - a.$1) * (c.$3 - a.$3)) *
              v(1);
      out.add(front < 0 ? [a, c, b] : t);
    }
  }
  return out;
}

/// Every triangle drawn under node [at], in its own space.
List<List<_P>> _under(Uint8List glb, Map<String, Object?> json, int at) {
  final data = ByteData.sublistView(glb);
  final bin = 20 + data.getUint32(12, Endian.little) + 8;
  final nodes = (json['nodes']! as List).cast<Map>();
  final acc = (json['accessors']! as List).cast<Map>();
  int start(Map a) =>
      bin +
      (((json['bufferViews']! as List)[a['bufferView'] as int]
                  as Map)['byteOffset']
              as int? ??
          0) +
      (a['byteOffset'] as int? ?? 0);
  final out = <List<_P>>[];
  void walk(int n, _P Function(_P) to) {
    final node = nodes[n];
    if ((node['extras'] as Map?)?['visible'] == false) return;
    var place = to;
    if (n != at) {
      final t = (node['translation'] as List? ?? [0, 0, 0]).cast<num>();
      final q = (node['rotation'] as List? ?? [0, 0, 0, 1]).cast<num>();
      final a = 2 * math.atan2(q[1].toDouble(), q[3].toDouble());
      final c = math.cos(a), s = math.sin(a);
      place = (p) => to((
        p.$1 * c + p.$3 * s + t[0],
        p.$2 + t[1],
        p.$3 * c - p.$1 * s + t[2],
      ));
    }
    if (node['mesh'] case final int m) {
      for (final p
          in (((json['meshes']! as List)[m] as Map)['primitives'] as List)
              .cast<Map>()) {
        final pos = acc[(p['attributes'] as Map)['POSITION'] as int];
        final ix = acc[p['indices'] as int];
        final p0 = start(pos), i0 = start(ix);
        final wide = ix['componentType'] == 5125;
        _P corner(int k) {
          final v = wide
              ? data.getUint32(i0 + k * 4, Endian.little)
              : data.getUint16(i0 + k * 2, Endian.little);
          double f(int c) =>
              data.getFloat32(p0 + v * 12 + c * 4, Endian.little);
          return place((f(0), f(1), f(2)));
        }

        for (var k = 0; k + 2 < (ix['count'] as int); k += 3) {
          out.add([corner(k), corner(k + 1), corner(k + 2)]);
        }
      }
    }
    for (final c in node['children'] as List? ?? const []) {
      walk(c as int, place);
    }
  }

  walk(at, (p) => p);
  return out;
}

void main() {
  test('through every object: where it is drawn open it is open', () {
    var ways = 0;
    final open = <String>{};
    for (final t in roomObjects) {
      final solids = objectSolids(t);
      if (solids.isEmpty) continue;
      // (A fairground ride goes round where it stands.)
      if (t.tags.ride != null) continue;
      final n = _check(t.id, _drawn(t), solids);
      if (n > 0) open.add(t.id);
      ways += n;
    }
    expect(open, containsAll(['rdTunnelMouth', 'rdTunnelBore']));
    expect(open, containsAll(['inPipeBridge', 'vgArch']));
    // ignore: avoid_print
    print(open);
    // ignore: avoid_print
    print('$ways ways through ${open.length} objects');
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('a tunnel takes a car and a lorry; its walls stop them', () {
    for (final id in ['rdTunnelMouth', 'rdTunnelBore']) {
      final solids = objectSolids(roomObjectType(id)!);
      bool hit(double x, double y) => solids.any((s) {
        if (s.bottom > y || s.top < y) return false;
        final xs = [for (final p in s.outline) p.$1];
        return xs.reduce(math.min) <= x && xs.reduce(math.max) >= x;
      });
      for (var x = -3.6; x <= 3.6; x += 0.2) {
        expect(hit(x, 1.0), isFalse, reason: '$id at $x');
      }
      for (final x in [-4.7, 4.7]) {
        expect(hit(x, 1.0), isTrue, reason: '$id: its wall at $x');
      }
      expect(hit(0, 6.5), isTrue, reason: '$id: what is over it');
    }
  });

  test('what has a way through is still solid where it is drawn', () {
    var some = 0;
    for (final t in roomObjects) {
      final solids = objectSolids(t);
      final drawn = _drawn(t);
      if (solids.isEmpty || t.tags.ride != null) continue;
      if (_check(t.id, drawn, solids) == 0) continue;
      some++;
      for (final tri in drawn) {
        for (final (x, y, z) in tri) {
          if (y < 0.3 || y > 1.8) continue;
          final near = solids.any((s) {
            if (s.bottom > y + 0.1 || s.top < y - 0.1) return false;
            return _out(s.outline, x, z) < 0.25;
          });
          expect(near, isTrue, reason: '${t.id}: nothing at $x, $y, $z');
        }
      }
    }
    expect(some, greaterThan(10));
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('a wire fence stops a walker; a sticker on a wall has no shape', () {
    for (final id in ['fcChainSection', 'fcChain']) {
      expect(
        objectSolids(roomObjectType(id)!).any(
          (s) => s.bottom < 0.5 && s.top > 1.2 && _out(s.outline, 0.1, 0) < 0.1,
        ),
        isTrue,
        reason: id,
      );
    }
    for (final id in ['skSticker_star', 'grMural', 'skGraffiti']) {
      expect(objectSolids(roomObjectType(id)!), isEmpty, reason: id);
    }
  });

  test('a compound is driven into through its open gate, not a shut one', () {
    for (final type in BuildingType.values) {
      final b = type.make('b', 20, 20);
      if (b.form != BuildingForm.walled) continue;
      final p = BuildingPlan(b);
      for (final shutter in [ShutterState.open, ShutterState.closed]) {
        final solids = buildingSolids(b.copyWith(shutter: shutter), 0);
        for (var x = -p.gate / 2 + 0.2; x < p.gate / 2 - 0.2; x += 0.1) {
          final hit = solids.any(
            (s) =>
                s.bottom < 1.5 &&
                s.top > 0.5 &&
                _out(s.outline, x, p.dz / 2 - 0.05) == 0,
          );
          expect(hit, shutter == ShutterState.closed, reason: type.name);
        }
      }
    }
  });

  test('no shape stands in a road, a track or a path where nothing is '
      'drawn', () {
    var points = 0, hits = 0;
    final had = <String>[];
    for (final d in roomSamples) {
      if (!d.outdoor ||
          d.streets.isEmpty && d.tracks.isEmpty && d.paths.isEmpty) {
        continue;
      }
      had.add(d.name);
      final glb = exportRoomGlb(d);
      final json = glbJson(glb);
      final extras = json['extras'] as Map;
      // (Where a car drives, and a walker on a path; the way it goes.)
      final way = <(num, num, num)>[];
      for (final r in (extras['roads'] as List? ?? const []).cast<Map>()) {
        for (final l in (r['lanes'] as List? ?? const []).cast<Map>()) {
          for (final p in (l['points'] as List).cast<List>()) {
            way.add((p[0] as num, p[1] as num, p[2] as num));
          }
        }
      }
      for (final l in trackLinesOf(d)) {
        for (final s in l.samples) {
          way.add((s.x, s.y(0), s.z));
        }
      }
      for (final p in d.paths) {
        for (final (cx, cz) in p.points) {
          final (x, z) = d.cellCentre(cx, cz);
          way.add((x, groundHeight(d, x, z), z));
        }
      }
      points += way.length;
      for (final (i, n) in (json['nodes']! as List).cast<Map>().indexed) {
        final own = (n['extras'] as Map?)?['solids'] as List?;
        if (own == null || own.isEmpty) continue;
        final t = (n['translation'] as List? ?? [0, 0, 0]).cast<num>();
        final q = (n['rotation'] as List? ?? [0, 0, 0, 1]).cast<num>();
        final a = 2 * math.atan2(q[1].toDouble(), q[3].toDouble());
        final c = math.cos(a), s = math.sin(a);
        List<List<_P>>? drawn;
        for (final (wx, wy, wz) in way) {
          final dx = wx - t[0], dz = wz - t[2];
          if (dx * dx + dz * dz > 40 * 40) continue;
          final x = dx * c - dz * s, z = dx * s + dz * c, y = wy - t[1];
          for (final e in own.cast<Map>()) {
            if ((e['bottom'] as num) > y + 1.5 || (e['top'] as num) < y + 0.4) {
              continue;
            }
            final o = [
              for (final p in e['outline'] as List)
                (((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()),
            ];
            if (_out(o, x.toDouble(), z.toDouble()) > 0) continue;
            hits++;
            // (Something is there, a cone in the road: it is drawn there.)
            drawn ??= _under(glb, json, i);
            final there = drawn.any((t) {
              final ys = [for (final p in t) p.$2];
              if (ys.reduce(math.min) > y + 1.8) return false;
              if (ys.reduce(math.max) < y + 0.1) return false;
              final xs = [for (final p in t) p.$1],
                  zs = [for (final p in t) p.$3];
              return xs.reduce(math.min) < x + 0.6 &&
                  xs.reduce(math.max) > x - 0.6 &&
                  zs.reduce(math.min) < z + 0.6 &&
                  zs.reduce(math.max) > z - 0.6;
            });
            expect(
              there,
              isTrue,
              reason: '${d.name}: ${n['name']} shuts the way at $wx, $wz: $e',
            );
          }
        }
      }
    }
    expect(points, greaterThan(2000));
    // ignore: avoid_print
    print('$points places on the ways of $had, $hits with a thing on them');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('through every type of building, its gate open', () {
    final open = <String>{};
    for (final type in BuildingType.values) {
      final b = type.make('b', 20, 20).copyWith(shutter: ShutterState.open);
      final d = RoomDesign(
        name: 'ways',
        width: 128,
        depth: 128,
        outdoor: true,
        buildings: [b],
      );
      final glb = exportRoomGlb(d);
      final json = glbJson(glb);
      for (final (i, n) in (json['nodes']! as List).cast<Map>().indexed) {
        final own = (n['extras'] as Map?)?['solids'] as List?;
        if (own == null || !'${n['name']}'.startsWith('building_')) continue;
        final solids = [
          for (final s in own.cast<Map>())
            // (Steps: a walker goes up them.)
            if (s['steps'] != true)
              Solid(
                [
                  for (final p in s['outline'] as List)
                    (
                      ((p as List)[0] as num).toDouble(),
                      (p[1] as num).toDouble(),
                    ),
                ],
                (s['bottom'] as num).toDouble(),
                (s['top'] as num).toDouble(),
              ),
        ];
        if (_check('${type.name} ${n['name']}', _under(glb, json, i), solids) >
            0) {
          open.add(type.name);
        }
      }
    }
    // ignore: avoid_print
    print('buildings with a way through: $open');
  }, timeout: const Timeout(Duration(minutes: 4)));
}

/// How far ([x], [z]) is outside convex [o] (0: inside).
double _out(List<(double, double)> o, double x, double z) {
  var inside = true;
  var least = double.infinity;
  double? way;
  for (var i = 0; i < o.length; i++) {
    final (ax, az) = o[i];
    final (bx, bz) = o[(i + 1) % o.length];
    final ux = bx - ax, uz = bz - az;
    final l = ux * ux + uz * uz;
    final f = l < 1e-12
        ? 0.0
        : (((x - ax) * ux + (z - az) * uz) / l).clamp(0.0, 1.0);
    least = math.min(
      least,
      math.sqrt(math.pow(ax + ux * f - x, 2) + math.pow(az + uz * f - z, 2)),
    );
    final turn = ux * (z - az) - uz * (x - ax);
    if (turn.abs() < 1e-9) continue;
    if (way != null && way * turn < 0) inside = false;
    way ??= turn;
  }
  return inside ? 0 : least;
}
