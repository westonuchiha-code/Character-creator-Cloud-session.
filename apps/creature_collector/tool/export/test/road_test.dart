// The first road, walked: up it by the ways through the banks only, down it
// by jumping, the tall grass that cannot be got round, the choice near the
// top, and nowhere to be stuck.
import 'dart:math' as math;

import 'package:export_assets/road.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _step = 0.5;

void main() {
  final d = firstRoad();
  double land(double x, double u) =>
      walkSoilAtGrid(d, (x + roadWide / 2) * 2, (roadDeep - roadSouth - u) * 2);
  // A thing's middle on the plan, and half its width and depth.
  (double, double, double, double) at(PlacedObject o) {
    final t = roomObjectType(o.type)!;
    final (w, deep) = o.turn.isEven ? (t.w, t.d) : (t.d, t.w);
    return (
      (o.x + w / 2) / 2 - roadWide / 2,
      roadDeep - roadSouth - (o.z + deep / 2) / 2,
      w / 4,
      deep / 4,
    );
  }

  // The ground in half-metre squares: what stands in each.
  const x0 = -52.0, u0 = 0.0;
  const nx = 209, nu = 381;
  int cell(double x, double u) =>
      ((u - u0) / _step).round() * nx + ((x - x0) / _step).round();
  (double, double) spot(int c) => (x0 + c % nx * _step, u0 + c ~/ nx * _step);
  final bank = <int>{}, solid = <int>{}, grass = <String, Set<int>>{};
  void over(double x, double u, double hx, double hu, Set<int> to) {
    for (var a = x - hx; a <= x + hx + 1e-6; a += _step / 2) {
      for (var b = u - hu; b <= u + hu + 1e-6; b += _step / 2) {
        if (b < 0 || b > 190 || a.abs() > 51) continue;
        to.add(cell(a, b));
      }
    }
  }

  for (final run in liningLayout(d)) {
    if (run.lining.kind != LiningKind.bank) continue;
    for (final s in run.spans) {
      for (var i = 0; i + 1 < s.points.length; i++) {
        final p = s.points[i], q = s.points[i + 1];
        for (var t = 0.0; t < 1; t += 0.2) {
          if ((p.y1 - p.y0) * (1 - t) + (q.y1 - q.y0) * t < 0.6) continue;
          for (var b = 0.0; b <= 1.2; b += 0.2) {
            final x = s.x + p.x + (q.x - p.x) * t + p.bx * b;
            final z = s.z + p.z + (q.z - p.z) * t + p.bz * b;
            over(x, roadDeep / 2 - roadSouth - z, 0, 0, bank);
          }
        }
      }
    }
  }
  for (final o in d.objects) {
    final (x, u, hx, hu) = at(o);
    if (o.type.startsWith('ntdGrass')) {
      over(x, u, hx, hu, grass[o.type.substring(8, 12)] ??= {});
    } else if (objectSolids(roomObjectType(o.type)!).isNotEmpty) {
      over(x, u, hx, hu, solid);
    }
  }
  final open = {
    for (var c = 0; c < nx * nu; c++)
      if (!bank.contains(c) &&
          !solid.contains(c) &&
          insideRoad(spot(c).$1, spot(c).$2) > 0.5)
        c,
  };
  final high = {
    for (final c in {...open, ...bank}) c: land(spot(c).$1, spot(c).$2),
  };

  /// Where you can go from [c]: a step, or down over a bank.
  Iterable<int> from(int c, Set<int> not, {required bool jump}) sync* {
    for (final by in const [1, -1, nx, -nx]) {
      final n = c + by;
      if (open.contains(n) &&
          !not.contains(n) &&
          (high[n]! - high[c]!).abs() < 0.45) {
        yield n;
      }
    }
    if (!jump || !bank.contains(c - nx)) return;
    for (var n = c - nx, k = 0; k < 8; n -= nx, k++) {
      if (bank.contains(n)) continue;
      if (open.contains(n) && !not.contains(n) && high[n]! < high[c]!) yield n;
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

  final low = cell(0, 5), top = cell(0, 187);

  test('up to the second town by the ways through the banks', () {
    expect(reach(low, jump: false), contains(top));
    // Each bank is really in the way: with its way up filled in, no.
    for (final b in banks) {
      final way = <int>{};
      for (var x = b.up - 9; x <= b.up + 9; x += 0.25) {
        over(x, b.at(x), 0, 1, way);
      }
      expect(reach(low, not: way), isNot(contains(top)), reason: b.id);
    }
  });

  test('down again by jumping, and no bank is climbed', () {
    // Straight down from the top: each bank jumped away from its way up.
    final ups = <int>{};
    for (final b in banks) {
      for (var x = b.up - 9; x <= b.up + 9; x += 0.25) {
        over(x, b.at(x), 0, 1, ups);
      }
    }
    expect(reach(top, not: ups), contains(low));
  });

  test('the grass across the fourth shelf cannot be got round', () {
    expect(reach(low, not: grass['Deep']!), isNot(contains(top)));
    // (And it is the only grass that cannot.)
    expect(reach(low, not: grass['Knee']!), contains(top));
    expect(reach(low, not: grass['Head']!), contains(top));
  });

  test('near the top, through the high grass or round it', () {
    final round = <int>{};
    over(-16, 153, 24, 9, round);
    expect(reach(low, not: round), contains(top));
  });

  test('nowhere to be stuck: both towns from everywhere you can get to', () {
    final all = reach(low);
    final back = <int, List<int>>{};
    for (final c in all) {
      for (final n in from(c, const {}, jump: true)) {
        (back[n] ??= []).add(c);
      }
    }
    for (final town in [low, top]) {
      final can = {town}, todo = [town];
      while (todo.isNotEmpty) {
        for (final n in back[todo.removeLast()] ?? const <int>[]) {
          if (can.add(n)) todo.add(n);
        }
      }
      final stuck = all.difference(can);
      expect(stuck.map(spot).take(5), isEmpty);
    }
  });

  test('the people and the finds are reached, and named in the file', () {
    final all = reach(low, jump: false);
    for (final (x, u, _) in [...roadPeople, ...roadFinds]) {
      final near = [
        for (var a = -1.5; a <= 1.5; a += _step)
          for (var b = -1.5; b <= 1.5; b += _step) cell(x + a, u + b),
      ];
      expect(near.any(all.contains), isTrue, reason: '$x, $u');
    }
    expect(markNames(d.marks), [
      'start_0', 'start_1', 'exit_0', 'exit_1', //
      'npc_0', 'npc_1', 'chest_0', 'chest_1',
    ]);
    final names = {for (final l in d.linings) l.id};
    for (final b in banks) {
      expect(names, containsAll(['${b.id}_left', '${b.id}_right']));
    }
  });

  test('nothing solid stands on the track', () {
    for (final o in d.objects) {
      if (objectSolids(roomObjectType(o.type)!).isEmpty) continue;
      final (x, u, _, _) = at(o);
      for (final w in roadWays) {
        expect(w.outside(x, u), greaterThan(0.2), reason: '${o.id} ${w.id}');
      }
    }
  });

  test('woods close the view on every side', () {
    final fixed = repairRoom(d);
    expect(fixed.objects.length, d.objects.length);
    expect(fixed.linings.length, roadWoods.length + banks.length * 2);
    for (final (x, u) in const [(0.0, 2.0), (0.0, 100.0), (0.0, 189.0)]) {
      for (var deg = 0; deg < 360; deg += 2) {
        final a = deg * math.pi / 180;
        var r = 0.0;
        while (insideRoad(x + math.cos(a) * r, u + math.sin(a) * r) > 0) {
          r += 1;
        }
        final ex = x + math.cos(a) * r, eu = u + math.sin(a) * r;
        expect(ex.abs(), lessThan(roadWide / 2 - 6));
        expect(eu, inInclusiveRange(-roadSouth + 5, roadDeep - roadSouth - 5));
      }
    }
  });
}
