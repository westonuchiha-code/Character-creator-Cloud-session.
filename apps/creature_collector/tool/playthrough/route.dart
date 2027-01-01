/// A way on foot, as somebody who can see the place finds it.
library;

import 'dart:math' as math;

import 'package:creature_collector/src/world/people.dart';
import 'package:creature_collector/src/world/walker.dart';
import 'package:creature_collector/src/world/world.dart';

/// From where you are to within [near] of ([x], [z]), past nobody: the
/// corners of the way, or null. Tall grass counts as far longer.
List<(double, double)>? routeTo(
  World w,
  double x,
  double z,
  double near, {
  double? y,
}) {
  final place = w.place, you = w.you;
  final step = place.outdoor ? 0.5 : 0.25;
  final folk = [
    for (final p in w.people)
      if (p.place == place.id) p,
  ];
  final x0 = you.x, z0 = you.z;
  // A step from one spot to the next: where it ends, or null.
  (double, double, double)? foot(
    double x,
    double high,
    double z,
    double tx,
    double tz,
  ) {
    final solids = place.solids;
    var y = high;
    var wx = x, wz = z;
    for (final k in const [0.25, 0.5, 0.75, 1.0]) {
      final px = x + (tx - x) * k, pz = z + (tz - z) * k;
      final floor = solids.floorBelow(px, pz, y + you.step)?.y;
      if (floor == null || floor < y - 0.6) return null;
      if (you.keepsOff?.call(px, floor, pz) ?? false) return null;
      final (ox, oz) = solids.pushOut(
        px,
        pz,
        Walker.radius + 0.03,
        floor + you.step,
        floor + Walker.tall, //
      );
      if ((ox - px).abs() + (oz - pz).abs() > 1e-6) return null;
      if (solids.within(px, pz, Walker.radius) != (px, pz)) return null;
      final low = y + you.step + 0.02;
      if (solids.clear(wx, low, wz, px, low, pz) < 1) return null;
      (wx, wz) = (px, pz);
      y = floor;
    }
    return (tx, y, tz);
  }

  double off(double px, double pz) =>
      math.sqrt(math.pow(px - x, 2) + math.pow(pz - z, 2));
  final at = {(0, 0): (x0, you.y, z0)}, cost = {(0, 0): 0.0};
  final from = <(int, int), (int, int)>{}, done = <(int, int)>{};
  // (By cost, in steps of a tenth of a metre.)
  final todo = <int, List<(int, int)>>{
    0: [(0, 0)],
  };
  (int, int)? end;
  for (var c = 0, left = 1; left > 0 && end == null;) {
    final now = todo.remove(c);
    if (now == null) {
      c++;
      continue;
    }
    for (final k in now) {
      left--;
      if (!done.add(k)) continue;
      final (px, py, pz) = at[k]!;
      if (off(px, pz) < near && (y == null || (py - y).abs() < 1.5)) {
        end = k;
        break;
      }
      for (final (dx, dz) in const [
        (1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1), //
      ]) {
        final to = (k.$1 + dx, k.$2 + dz);
        if (done.contains(to)) continue;
        final tx = x0 + to.$1 * step, tz = z0 + to.$2 * step;
        final spot = foot(px, py, pz, tx, tz);
        if (spot == null) continue;
        if (folk.any((Someone p) {
          final (sx, sz) = p.near(tx, tz);
          return math.pow(tx - sx, 2) + math.pow(tz - sz, 2) <
              math.pow(p.room + 0.1, 2);
        })) {
          continue;
        }
        final grass = w.wildAt(tx, tz) ? 6.0 : 1.0;
        final sum =
            cost[k]! + step * math.sqrt((dx * dx + dz * dz) * 1.0) * grass;
        if (sum >= (cost[to] ?? double.infinity)) continue;
        cost[to] = sum;
        at[to] = spot;
        from[to] = k;
        todo
            .putIfAbsent(
              math.max(c, ((sum + off(tx, tz) - off(x0, z0)) * 10).round()),
              () => [],
            )
            .add(to);
        left++;
      }
    }
  }
  if (end == null) return null;
  final way = <(int, int)>[end];
  while (from[way.last] != null) {
    way.add(from[way.last]!);
  }
  final on = way.reversed.toList();
  // (Only where it turns.)
  return [
    for (var i = 1; i < on.length; i++)
      if (i == on.length - 1 ||
          (on[i].$1 - on[i - 1].$1, on[i].$2 - on[i - 1].$2) !=
              (on[i + 1].$1 - on[i].$1, on[i + 1].$2 - on[i].$2))
        (at[on[i]]!.$1, at[on[i]]!.$3),
  ];
}
