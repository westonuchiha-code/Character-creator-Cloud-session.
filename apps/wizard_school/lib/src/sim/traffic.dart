/// Cars going round on the streets' own lanes, and one coming out of its
/// drive. They keep their distance, sound the horn at someone on the road
/// and brake for them, but not at once. Pure Dart.
library;

import 'dart:math' as math;

import 'hero.dart' show wrap;
import 'moving.dart';

/// A way to drive: points and how far along each lies.
class CarPath {
  CarPath(this.points, {this.closed = false}) {
    var s = 0.0;
    for (var i = 0; i < points.length; i++) {
      if (i > 0) s += _apart(points[i - 1], points[i]);
      _at.add(s);
    }
    length = closed ? s + _apart(points.last, points.first) : s;
  }

  /// Round the corners where straight lanes cross ([lines]: each two
  /// points it goes through), [radius] wide.
  factory CarPath.round(
    List<((double, double), (double, double))> lines, {
    required double radius,
  }) {
    final out = <(double, double)>[];
    for (var i = 0; i < lines.length; i++) {
      final (a, b) = lines[i];
      final (c, d) = lines[(i + 1) % lines.length];
      final ux = b.$1 - a.$1, uz = b.$2 - a.$2;
      final vx = d.$1 - c.$1, vz = d.$2 - c.$2;
      final k = ((c.$1 - a.$1) * vz - (c.$2 - a.$2) * vx) / (ux * vz - uz * vx);
      final x = a.$1 + ux * k, z = a.$2 + uz * k;
      final ul = math.sqrt(ux * ux + uz * uz);
      final vl = math.sqrt(vx * vx + vz * vz);
      out.addAll(bend(x, z, ux / ul, uz / ul, vx / vl, vz / vl, radius));
    }
    return CarPath(out, closed: true);
  }

  /// A quarter turn at the corner ([x], [z]), from one way into another.
  static List<(double, double)> bend(
    double x,
    double z,
    double ux,
    double uz,
    double vx,
    double vz,
    double r,
  ) => [
    for (var k = 0; k <= 12; k++)
      () {
        final t = k / 12 * math.pi / 2;
        final back = r * (1 - math.sin(t)), on = r * (1 - math.cos(t));
        return (x - ux * back + vx * on, z - uz * back + vz * on);
      }(),
  ];

  final List<(double, double)> points;
  final bool closed;
  final _at = <double>[];
  late final double length;

  static double _apart((double, double) a, (double, double) b) =>
      math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));

  double whole(double s) => closed ? s % length : s.clamp(0.0, length);

  /// The place [s] along it.
  (double, double) at(double s) {
    s = whole(s);
    var i = _at.length - 1;
    while (i > 0 && _at[i] > s) {
      i--;
    }
    if (i == points.length - 1 && !closed) return points.last;
    final a = points[i], b = points[(i + 1) % points.length];
    final l = _apart(a, b);
    final k = l < 1e-9 ? 0.0 : (s - _at[i]) / l;
    return (a.$1 + (b.$1 - a.$1) * k, a.$2 + (b.$2 - a.$2) * k);
  }

  /// How far along it passes nearest to ([x], [z]).
  double nearest(double x, double z) {
    var best = 0.0, least = double.infinity;
    for (var s = 0.0; s < length; s += 0.25) {
      final d = _apart(at(s), (x, z));
      if (d < least) {
        least = d;
        best = s;
      }
    }
    return best;
  }
}

class StreetCar {
  StreetCar(this.path, this.s, {required double height})
    : box = MovingBox(halfX: 0.8, halfZ: long / 2, low: 0, high: height) {
    place();
    box.mark();
  }

  static const long = 3.4, cruise = 7.5;

  /// How hard it brakes for someone, and once it has hit them.
  static const brakes = 7.0, stops = 16.0;

  /// How long its driver takes to see someone.
  static const wakes = 0.25;

  CarPath path;
  double s, speed = 0;
  final MovingBox box;

  /// Its steering, and how far it has rolled (for the wheels).
  double steer = 0, rolled = 0;
  bool braking = false, hit = false;

  /// Coming out of a drive: waiting there, then this long till it goes.
  bool waiting = false;
  double? goesIn;
  (CarPath, double)? then;
  bool get signals => goesIn != null || then != null && !waiting;

  double _horn = 0, _sees = 0;
  double facing = 0;

  void place() {
    // (On its two axles.)
    const axle = 1.05;
    final ends = path.closed || s > axle && s < path.length - axle;
    final (bx, bz) = path.at(ends ? s - axle : s);
    final (fx, fz) = path.at(ends ? s + axle : s + 0.1);
    final (x, z) = path.at(s);
    if ((fx - bx).abs() + (fz - bz).abs() > 1e-6) {
      facing = math.atan2(fx - bx, fz - bz);
    }
    box
      ..x = ends ? (bx + fx) / 2 : x
      ..z = ends ? (bz + fz) / 2 : z
      ..turn = facing;
    final (ax, az) = path.at(s + 2.6);
    final (cx, cz) = path.at(s + 2.2);
    if ((ax - cx).abs() + (az - cz).abs() > 1e-6) {
      steer = (wrap(math.atan2(ax - cx, az - cz) - facing) * 1.1).clamp(
        -0.6,
        0.6,
      );
    }
  }

  /// Where ([x], [z]) is from it: ahead of its middle, and to its left.
  (double, double) seen(double x, double z) {
    final dx = x - box.x, dz = z - box.z;
    final sn = math.sin(facing), cs = math.cos(facing);
    return (dx * sn + dz * cs, dx * cs - dz * sn);
  }
}

/// Somebody the cars look out for.
typedef Walking = ({double x, double y, double z, bool open});

class Traffic {
  Traffic(this.cars) : _start = [for (final c in cars) (c.path, c.s, c.then)];
  final List<StreetCar> cars;
  final List<(CarPath, double, (CarPath, double)?)> _start;

  void reset() {
    for (final (i, c) in cars.indexed) {
      final (path, s, then) = _start[i];
      c
        ..path = path
        ..s = s
        ..then = then
        ..waiting = then != null
        ..goesIn = null
        ..speed = 0
        ..hit = false
        ..place();
      c.box.mark();
    }
  }

  /// [dt] on. [tell]: `horn`, `start`, `brake`, `pass` with the car;
  /// [struck] when one runs into her.
  void advance(
    double dt,
    Walking her, {
    List<(double x, double z)> others = const [],
    required void Function(String what, StreetCar c) tell,
    required void Function(StreetCar c) struck,
  }) {
    for (final c in cars) {
      c.box.mark();
      c._horn -= dt;
      if (c.waiting) {
        c.speed = 0;
        if (c.goesIn == null) continue;
        c.goesIn = c.goesIn! - dt;
        // (Not right in front of another: who is further off lets it out.)
        final (path, s) = c.then!;
        final clear = cars.every((o) {
          if (o.path != path) return true;
          final gap = (s - o.s) % path.length;
          return gap > 12 && gap < path.length - 5;
        });
        if (c.goesIn! > 0 || !clear) continue;
        c
          ..waiting = false
          ..goesIn = null;
      }
      var want = c.then == null ? StreetCar.cruise : 4.0;
      // The one in front.
      for (final o in cars) {
        if (identical(o, c)) continue;
        // (Also the one just coming out in front.)
        final out = o.waiting ? null : o.then;
        if (o.path != c.path && out?.$1 != c.path) continue;
        var gap = (o.path == c.path ? o.s : out!.$2 - 2) - c.s;
        if (c.path.closed) gap %= c.path.length;
        if (gap < 0) continue;
        gap -= StreetCar.long + 1.6;
        want = math.min(want, math.max(0, gap * 0.9));
      }
      // Her: a horn from far off, the brakes nearer.
      final (ahead, side) = c.seen(her.x, her.z);
      final front = ahead - StreetCar.long / 2;
      final low = her.y < c.box.top - 0.2;
      final inWay = low && front > -0.3 && side.abs() < 1.35;
      if (low && front > 0 && front < 14 && side.abs() < 2.4 && c.speed > 2) {
        if (c._horn <= 0) {
          c._horn = 2.6;
          tell('horn', c);
        }
      }
      // (Anyone else in the way they stop for in good time.)
      for (final (x, z) in others) {
        final (a, l) = c.seen(x, z);
        final gap = a - StreetCar.long / 2 - 0.8;
        if (gap > -1.5 && gap < 12 && l.abs() < 1.35) {
          want = math.min(want, math.max(0, gap * 0.9));
        }
      }
      final stopIn = c.speed * c.speed / (2 * StreetCar.brakes);
      c._sees = inWay ? c._sees + dt : 0;
      final brake = inWay && c._sees > StreetCar.wakes && front < stopIn + 1.4;
      if (brake && !c.braking && c.speed > 4) tell('brake', c);
      c.braking = brake || c.hit;
      if (c.braking) {
        final hard = c.hit ? StreetCar.stops : StreetCar.brakes;
        c.speed = math.max(0, c.speed - hard * dt);
        if (c.speed == 0 && !(inWay && front < 4)) c.hit = false;
      } else if (c.speed > want) {
        c.speed = math.max(want, c.speed - StreetCar.brakes * dt);
      } else {
        c.speed = math.min(want, c.speed + 2.6 * dt);
      }
      c
        ..s = c.path.whole(c.s + c.speed * dt)
        ..rolled += c.speed * dt;
      if (c.then case (final path, final s) when c.s >= c.path.length - 0.01) {
        c
          ..path = path
          ..s = s
          ..then = null;
      }
      c.place();
      final (f, l) = c.seen(her.x, her.z);
      if (her.open &&
          !c.hit &&
          c.speed > 1.4 &&
          low &&
          f > 0.9 &&
          f < StreetCar.long / 2 + 0.42 &&
          l.abs() < 1.05) {
        c.hit = true;
        struck(c);
      }
    }
  }

  /// The one waiting in its drive gets going.
  void comeOut(StreetCar c, void Function(String, StreetCar) tell) {
    if (!c.waiting || c.goesIn != null) return;
    c.goesIn = 1.2;
    tell('start', c);
  }
}
