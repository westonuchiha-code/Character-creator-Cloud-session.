// The second town, walked with everything's own collision: to every open
// door and out west; not to the road north, nor past a small tree, while
// they are shut; and nowhere to be stuck.
import 'dart:math' as math;

import 'package:export_assets/town_2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _step = 0.25;

/// Half a person's width, and how high they are and can step.
const _body = 0.3, _tall = 1.75, _up = 0.4;

void main() {
  final d = secondTown();
  double land(double x, double u) =>
      walkSoilAtGrid(d, (x - town2West) * 2, (town2Deep - town2South - u) * 2);

  // The ground in small squares: who can stand in each.
  const x0 = -64.0, u0 = 0.0;
  const nx = 513, nu = 541;
  int cell(double x, double u) =>
      ((u - u0) / _step).round() * nx + ((x - x0) / _step).round();
  (double, double) spot(int c) => (x0 + c % nx * _step, u0 + c ~/ nx * _step);
  final solid = List.filled(nx * nu, false);
  final shut = <String, Set<int>>{};
  final bank = <int>{};

  /// Everywhere a body touches the shape [ring] (the exported file's own x
  /// and z).
  Set<int> touching(List<(double, double)> ring, {double by = _body}) {
    final plan = [
      for (final (x, z) in ring)
        (x + town2West + town2Wide / 2, town2Deep / 2 - town2South - z),
    ];
    final out = <int>{};
    final a = plan.map((p) => p.$1).reduce(math.min) - by;
    final b = plan.map((p) => p.$1).reduce(math.max) + by;
    final c = plan.map((p) => p.$2).reduce(math.min) - by;
    final e = plan.map((p) => p.$2).reduce(math.max) + by;
    for (var x = (a / _step).floor() * _step; x <= b; x += _step) {
      for (var u = (c / _step).floor() * _step; u <= e; u += _step) {
        if (x < x0 || x > x0 + (nx - 1) * _step) continue;
        if (u < u0 || u > u0 + (nu - 1) * _step) continue;
        var inside = false, near = double.infinity;
        for (var i = 0; i < plan.length; i++) {
          final p = plan[i], q = plan[(i + 1) % plan.length];
          if ((p.$2 > u) != (q.$2 > u) &&
              x < (q.$1 - p.$1) * (u - p.$2) / (q.$2 - p.$2) + p.$1) {
            inside = !inside;
          }
          if (p == q) continue;
          near = math.min(near, TownWay('', '', 0, [p, q]).outside(x, u));
        }
        if (inside || near < by) out.add(cell(x, u));
      }
    }
    return out;
  }

  // Things, but for the two small trees.
  for (final o in d.objects) {
    final (x, _, z, a) = objectPlacement(d, o);
    final s = math.sin(a), c = math.cos(a);
    for (final part in objectSolids(roomObjectType(o.type)!)) {
      if (part.bottom > _tall || part.top < _up) continue;
      final at = touching([
        for (final (px, pz) in part.outline)
          (x + px * c + pz * s, z - px * s + pz * c),
      ]);
      if (o.type == 'ntdPineYoung') {
        final u = town2Deep / 2 - town2South - z;
        (shut[u > 80 ? 'behind' : 'nook'] ??= {}).addAll(at);
      } else {
        for (final n in at) {
          solid[n] = true;
        }
      }
    }
  }
  // Buildings, their doors shut.
  for (final b in d.buildings) {
    for (final p in buildingPieces(b)) {
      if (p.onTop) continue;
      for (final part in buildingSolids(p.body, -0.5)) {
        if (part.bottom > _tall || part.top < _up || part.steps) continue;
        for (final n in touching([
          for (final (x, z) in part.outline)
            () {
              final (rx, _, rz) = buildingToRoom(d, p.body, 0, x, 0, z);
              return (rx, rz);
            }(),
        ])) {
          solid[n] = true;
        }
      }
    }
  }
  // The woods and the banks.
  for (final run in liningLayout(d)) {
    for (final s in run.spans) {
      if (run.lining.kind != LiningKind.bank) {
        for (var i = 0; i + 1 < s.line.length; i++) {
          final (ax, _, az) = s.line[i];
          final (bx, _, bz) = s.line[i + 1];
          for (final n in touching([(ax, az), (bx, bz)])) {
            solid[n] = true;
          }
        }
        continue;
      }
      for (var i = 0; i + 1 < s.points.length; i++) {
        final p = s.points[i], q = s.points[i + 1];
        for (var t = 0.0; t < 1; t += 0.1) {
          if ((p.y1 - p.y0) * (1 - t) + (q.y1 - q.y0) * t < 0.6) continue;
          for (var b = 0.0; b <= 1.2; b += 0.1) {
            final x = s.x + p.x + (q.x - p.x) * t + p.bx * b;
            final z = s.z + p.z + (q.z - p.z) * t + p.bz * b;
            final u = town2Deep / 2 - town2South - z;
            final px = x + town2West + town2Wide / 2;
            if (px > x0 && px < x0 + (nx - 1) * _step) bank.add(cell(px, u));
          }
        }
      }
    }
  }
  // The old man, right across the road (as long as he lies asleep: see
  // people_test.dart).
  final (manX, manU, _) = town2People.first;
  final (ma, mu) = inTown2(manX - 0.7, manU - 0.25);
  final (mb, mv) = inTown2(manX + 0.7, manU + 0.25);
  shut['north'] = touching([(ma, mu), (mb, mu), (mb, mv), (ma, mv)]);

  bool open(int c) {
    if (solid[c] || bank.contains(c)) return false;
    final (x, u) = spot(c);
    if (insideTown2(x, u) < _body || offCopses(x, u) < _body) return false;
    final (px, pz) = inTown2(x, u);
    return waterSurfaceAt(d, px, pz) == null;
  }

  final free = {
    for (var c = 0; c < nx * nu; c++)
      if (open(c)) c,
  };
  final high = {
    for (final c in {...free, ...bank}) c: land(spot(c).$1, spot(c).$2),
  };
  final all = {for (final s in shut.values) ...s};

  Iterable<int> from(int c, Set<int> not, {required bool jump}) sync* {
    for (final by in const [1, -1, nx, -nx]) {
      final n = c + by;
      if (free.contains(n) &&
          !not.contains(n) &&
          (high[n]! - high[c]!).abs() < 0.3) {
        yield n;
      }
    }
    if (!jump || !bank.contains(c - nx)) return;
    for (var n = c - nx, k = 0; k < 14; n -= nx, k++) {
      if (bank.contains(n)) continue;
      if (free.contains(n) && !not.contains(n) && high[n]! < high[c]!) yield n;
      return;
    }
  }

  Set<int> reach(int start, {Set<int> not = const {}, bool jump = true}) {
    final seen = {start}, todo = [start];
    while (todo.isNotEmpty) {
      for (final n in from(todo.removeLast(), not, jump: jump)) {
        if (seen.add(n)) todo.add(n);
      }
    }
    return seen;
  }

  bool near(Set<int> been, double x, double u, [double by = 1.2]) {
    for (var a = -by; a <= by; a += _step) {
      for (var b = -by; b <= by; b += _step) {
        if (been.contains(cell(x + a, u + b))) return true;
      }
    }
    return false;
  }

  final start = cell(0.25, 4.5);
  final first = reach(start, not: all, jump: false);

  test('everything is there, and kept', () {
    expect(
      {for (final b in d.buildings) b.id},
      {for (final s in town2Buildings) s.block.id},
    );
    final fixed = repairRoom(d);
    expect(fixed.buildings.length, d.buildings.length);
    expect(fixed.objects.length, d.objects.length);
    expect(fixed.linings.length, d.linings.length);
    for (final l in [...town2Woods.values, ...town2Copses.values]) {
      expect(l.length, lessThanOrEqualTo(RoomLining.maxPoints));
    }
    expect(fixed.paths.length, d.paths.length);
    expect(markNames(d.marks), [
      'start_0', 'start_1', 'start_2', 'exit_0', 'exit_1', 'exit_2', //
      'npc_0', 'npc_1', 'npc_2', 'npc_3', 'npc_4', 'npc_5',
    ]);
    expect(d.objects.where((o) => o.type == 'ntdPineYoung'), hasLength(2));
  });

  test('to every door, and out along the road west', () {
    for (final b in d.buildings) {
      final o = buildingDoors(b).first;
      final (x, _, z) = buildingToRoom(d, b, 0, o.x, 0, o.z + 0.6);
      expect(
        near(
          first,
          x + town2West + town2Wide / 2,
          town2Deep / 2 - town2South - z,
        ),
        isTrue,
        reason: b.id,
      );
      expect(b.rooms['door'], isNotEmpty);
    }
    expect(near(first, -60, 60), isTrue);
  });

  test('not to the road north or past a small tree while they are shut', () {
    // (By jumping down either.)
    final been = reach(start, not: all);
    for (final (x, u, what) in const [
      (0.0, 127.0, 'the road north'),
      (-22.0, 113.8, 'behind the wood'),
      (-53.0, 43.0, 'the nook'),
    ]) {
      // (Behind the wood is open from its other end: only the short way
      // is shut.)
      if (what == 'behind the wood') continue;
      expect(near(been, x, u, 0.5), isFalse, reason: what);
    }
  });

  test('the small tree behind the wood shuts a short way', () {
    final round = <int>{for (var x = -57.0; x < -40; x += _step) cell(x, 90)};
    final shutIt = {...shut['behind']!, ...round};
    expect(near(reach(start, not: shutIt), -22, 113.8, 0.5), isFalse);
    expect(near(reach(start, not: round), -22, 113.8, 0.5), isTrue);
  });

  test('each one gone, the way behind it is open', () {
    expect(
      near(reach(start, not: all.difference(shut['north']!)), 0, 127, 0.5),
      isTrue,
    );
    expect(
      near(reach(start, not: all.difference(shut['nook']!)), -53, 43, 0.5),
      isTrue,
    );
  });

  test('the banks: only the street goes up the first, both are jumped', () {
    final street = <int>{
      for (var x = -14.0; x <= 4; x += _step)
        for (var u = 19.0; u < 24; u += _step) cell(x, u),
    };
    expect(near(reach(start, not: street), 14, 28), isFalse);
    final down = reach(cell(46, 92), not: all);
    expect(near(down, 46, 80), isTrue);
    expect(near(reach(cell(14, 27), not: {...all, ...street}), 14, 10), isTrue);
  });

  test('nowhere to be stuck', () {
    final been = reach(start);
    final back = <int, List<int>>{};
    for (final c in been) {
      for (final n in from(c, const {}, jump: true)) {
        (back[n] ??= []).add(c);
      }
    }
    final can = {start}, todo = [start];
    while (todo.isNotEmpty) {
      for (final n in back[todo.removeLast()] ?? const <int>[]) {
        if (can.add(n)) todo.add(n);
      }
    }
    expect(been.difference(can).map(spot).take(5), isEmpty);
  });

  test('the people: each can be talked to (the one in the nook, later)', () {
    final open = reach(start);
    for (final (i, (x, u, _)) in town2People.indexed) {
      expect(near(i == 4 ? open : first, x, u, 1.5), isTrue, reason: 'npc_$i');
    }
  });

  test('nothing solid stands on a way', () {
    for (final o in d.objects) {
      if (o.type == 'ntdPineYoung') continue;
      if (objectSolids(roomObjectType(o.type)!).isEmpty) continue;
      final (x, _, z, _) = objectPlacement(d, o);
      for (final w in town2Ways) {
        expect(
          w.outside(
            x + town2West + town2Wide / 2,
            town2Deep / 2 - town2South - z,
          ),
          greaterThan(0.1),
          reason: '${o.id} ${o.type} ${w.id}',
        );
      }
    }
  });
}
