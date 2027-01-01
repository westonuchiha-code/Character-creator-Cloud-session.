/// A solid thing that moves: a platform, a crumbling tile, a block that is
/// pushed, a gate. A box (or a round plate) that slides anywhere and turns
/// about its own upright. Pure Dart.
library;

import 'dart:math' as math;

class MovingBox {
  MovingBox({
    required this.halfX,
    required this.halfZ,
    required this.low,
    required this.high,
    this.round = false,
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.turn = 0,
  }) : _wasX = x,
       _wasY = y,
       _wasZ = z,
       _wasTurn = turn;

  /// Half its size each way ([round]: [halfX] is its radius), its
  /// underside and its top over where it stands.
  final double halfX, halfZ, low, high;
  final bool round;

  double x, y, z, turn;
  double _wasX, _wasY, _wasZ, _wasTurn;

  /// Not there to stand on or run into (a fallen tile, an open gate).
  bool gone = false;

  double get top => y + high;
  double get bottom => y + low;

  /// To be called before it is moved for a step: where it stands now is
  /// where it was.
  void mark() {
    _wasX = x;
    _wasY = y;
    _wasZ = z;
    _wasTurn = turn;
  }

  /// How far it went in this step.
  double get movedY => y - _wasY;
  double get turned => turn - _wasTurn;

  /// Where a point that stood on it is now.
  (double, double) carry(double px, double pz) {
    final (lx, lz) = _in(px, pz, _wasX, _wasZ, _wasTurn);
    return _out(lx, lz);
  }

  static (double, double) _in(
    double px,
    double pz,
    double x,
    double z,
    double turn,
  ) {
    final dx = px - x, dz = pz - z, c = math.cos(turn), s = math.sin(turn);
    return (dx * c - dz * s, dx * s + dz * c);
  }

  (double, double) _out(double lx, double lz) {
    final c = math.cos(turn), s = math.sin(turn);
    return (x + lx * c + lz * s, z - lx * s + lz * c);
  }

  bool covers(double px, double pz) {
    final (lx, lz) = _in(px, pz, x, z, turn);
    return round
        ? lx * lx + lz * lz <= halfX * halfX
        : lx.abs() <= halfX && lz.abs() <= halfZ;
  }

  /// ([px], [pz]) moved clear of its sides by [radius], or null when it is
  /// clear already.
  (double, double)? pushed(double px, double pz, double radius) {
    final (lx, lz) = _in(px, pz, x, z, turn);
    if (round) {
      final d = math.sqrt(lx * lx + lz * lz), apart = halfX + radius;
      if (d >= apart - 1e-9) return null;
      return d < 1e-6 ? _out(apart, 0) : _out(lx / d * apart, lz / d * apart);
    }
    final nx = lx.clamp(-halfX, halfX), nz = lz.clamp(-halfZ, halfZ);
    final dx = lx - nx, dz = lz - nz;
    final d = math.sqrt(dx * dx + dz * dz);
    if (d >= radius - 1e-9) return null;
    if (d > 1e-6) return _out(nx + dx / d * radius, nz + dz / d * radius);
    // Inside: out by the nearest side.
    final outX = halfX - lx.abs(), outZ = halfZ - lz.abs();
    return outX < outZ
        ? _out((lx < 0 ? -1 : 1) * (halfX + radius), lz)
        : _out(lx, (lz < 0 ? -1 : 1) * (halfZ + radius));
  }

  /// How much of the way from a to b is clear of it (1: all).
  double clear(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz,
  ) {
    final (lx, lz) = _in(ax, az, x, z, turn);
    final (mx, mz) = _in(bx, bz, x, z, turn);
    var from = 0.0, to = 1.0;
    for (final (a, b, lo, hi) in [
      (lx, mx, -halfX, halfX),
      (ay, by, bottom, top),
      (lz, mz, round ? -halfX : -halfZ, round ? halfX : halfZ),
    ]) {
      final d = b - a;
      if (d.abs() < 1e-12) {
        if (a < lo || a > hi) return 1;
        continue;
      }
      var s = (lo - a) / d, e = (hi - a) / d;
      if (s > e) (s, e) = (e, s);
      from = math.max(from, s);
      to = math.min(to, e);
      if (from > to) return 1;
    }
    // (Starting inside it blocks nothing, as with a wall's back.)
    return from <= 0 ? 1 : from;
  }
}
