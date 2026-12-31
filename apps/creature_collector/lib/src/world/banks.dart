/// The earth banks across a road: jumped down, never climbed. Pure Dart.
library;

import 'dart:math' as math;

import 'solids.dart';

/// A stretch of a bank's foot, a metre or so: its two ends, the way back
/// (uphill) from it, and how high the land behind it is.
class Bank {
  Bank(this.a, this.b, this.back, this.depth);

  /// Its foot at either end, and the top there: x, y, z, top.
  final (double, double, double, double) a, b;
  final (double, double) back;

  /// How far behind its foot the land is up at its full height, metres.
  final double depth;

  /// Lower than this it is only a slope, and walked.
  static const least = 0.35;

  /// Every bank in a file's `linings`, and [solids] with what holds one
  /// back at its foot.
  static List<Bank> of(Map<String, Object?> extras, Solids solids) {
    final all = <Bank>[];
    double n(Object? v) => (v! as num).toDouble();
    for (final l
        in (extras['linings'] as List? ?? const [])
            .cast<Map<String, Object?>>()) {
      if (l['kind'] != 'bank') continue;
      final depth = n(l['depth']);
      final feet = <(double, double, double, double)>[];
      final backs = <(double, double)>[];
      for (final s in (l['spans']! as List).cast<Map<String, Object?>>()) {
        final line = s['line']! as List, top = s['top']! as List;
        final back = s['back']! as List;
        for (final (i, p) in line.cast<List<Object?>>().indexed) {
          final b = back[i] as List,
              w = math.sqrt(n(b[0]) * n(b[0]) + n(b[1]) * n(b[1]));
          feet.add((n(p[0]), n(p[1]), n(p[2]), n(top[i])));
          backs.add((n(b[0]) / w, n(b[1]) / w));
        }
      }
      // (Where it stands high enough: that much is solid, closed at its ends.)
      bool stands(int i) => feet[i].$4 - feet[i].$2 >= least;
      void wall((double, double, double, double) p, (double, double) to) {
        final low = p.$2 - 0.5, top = p.$4 - 0.05;
        solids
          ..add(p.$1, low, p.$3, to.$1, low, to.$2, to.$1, top, to.$2)
          ..add(p.$1, low, p.$3, to.$1, top, to.$2, p.$1, top, p.$3);
      }

      for (var i = 0; i < feet.length; i++) {
        if (!stands(i)) continue;
        final p = feet[i];
        final (bx, bz) = backs[i];
        final next = i + 1 < feet.length && stands(i + 1) ? feet[i + 1] : null;
        final last = i > 0 && stands(i - 1);
        if (next == null || !last) {
          wall(p, (p.$1 + bx * depth, p.$3 + bz * depth));
        }
        if (next == null) continue;
        final dx = next.$1 - p.$1, dz = next.$3 - p.$3;
        // (Two spans share the point they meet in.)
        if (dx * dx + dz * dz < 1e-6) continue;
        wall(p, (next.$1, next.$3));
        all.add(Bank(p, next, backs[i], depth));
      }
    }
    return all;
  }

  /// How far before its foot someone below it stands (null: not below it).
  double? before(double x, double y, double z) {
    final ux = b.$1 - a.$1, uz = b.$3 - a.$3;
    final t = ((x - a.$1) * ux + (z - a.$3) * uz) / (ux * ux + uz * uz);
    if (t < -0.02 || t > 1.02) return null;
    final far = (a.$1 + ux * t - x) * back.$1 + (a.$3 + uz * t - z) * back.$2;
    return far < 0 || y > a.$4 - 0.6 || y < a.$2 - 1 ? null : far;
  }

  /// Where someone at ([x], [y], [z]) going ([dx], [dz]) comes down over it:
  /// the way down (a unit vector) and the foot (null: they are not at its
  /// edge, or below it, or not going down).
  ({double x, double y, double z, double dx, double dz})? under(
    double x,
    double y,
    double z,
    double dx,
    double dz,
  ) {
    if (dx * back.$1 + dz * back.$2 > -0.15) return null;
    final ux = b.$1 - a.$1, uz = b.$3 - a.$3;
    final t = ((x - a.$1) * ux + (z - a.$3) * uz) / (ux * ux + uz * uz);
    if (t < -0.02 || t > 1.02) return null;
    final fx = a.$1 + ux * t, fz = a.$3 + uz * t;
    final foot = a.$2 + (b.$2 - a.$2) * t, top = a.$4 + (b.$4 - a.$4) * t;
    final far = (x - fx) * back.$1 + (z - fz) * back.$2;
    if (far < 0 || far > depth || y < foot + (top - foot) * 0.6) return null;
    if (y > top + 0.9) return null;
    return (x: fx, y: foot, z: fz, dx: -back.$1, dz: -back.$2);
  }
}

/// Coming down over a bank: bent knees, through the air, and landed.
class Leap {
  Leap(this.x, this.y, this.z, this.toX, this.toY, this.toZ)
    : facing = math.atan2(toX - x, toZ - z);
  final double x, y, z, toX, toY, toZ, facing;

  /// Seconds gone.
  double t = 0;

  /// The jump in your file (`jumpBigForward`, its own seconds): off the
  /// ground, down again, and standing.
  static const _off = 0.5, _down = 1.46, _end = 2.3;

  /// Bending, in the air, and up again.
  static const bend = 0.28, air = 0.72, land = 0.42;

  bool get over => t >= bend + air + land;

  /// How much of the way through the air, 0 to 1.
  double get gone => ((t - bend) / air).clamp(0, 1);

  /// How fast the jump plays now.
  double get pace => t < bend
      ? _off / bend
      : t < bend + air
      ? (_down - _off) / air
      : (_end - _down) / land;

  /// Where you are now. (The jump itself lifts you; this is the falling.)
  (double, double, double) get at {
    final k = gone;
    return (x + (toX - x) * k, y + (toY - y) * k * k, z + (toZ - z) * k);
  }
}
