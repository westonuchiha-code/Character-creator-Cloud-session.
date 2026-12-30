// A simple driver for tests: follows a line of points at a speed.
import 'dart:math' as math;

import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/street_drift.dart';
import 'package:test_track/src/sim/vec.dart';

class LineDriver {
  LineDriver(this.points, {this.loop = false, this.speed = 12});

  /// The line to follow (world space) and whether it closes.
  final List<Vec3> points;
  final bool loop;

  /// The speed it holds, m/s.
  double speed;

  /// The point of the line the car is nearest, and how far round it
  /// has gone in all (points passed).
  int index = 0;
  int passed = 0;

  /// It has reached the end of an open line.
  bool get done => !loop && index >= points.length - 2;

  /// How far the car is from the line, metres (level).
  double offLine = 0;

  CarControls drive(CarBody car) {
    final o = car.origin;
    // The nearest point, looking a little ahead of the last one only
    // (a line that crosses itself or passes under itself is no trouble).
    var best = index;
    var bestD = double.infinity;
    for (var k = 0; k <= 8; k++) {
      final i = loop ? (index + k) % points.length : index + k;
      if (i >= points.length) break;
      final p = points[i];
      final d = (p.x - o.x) * (p.x - o.x) + (p.z - o.z) * (p.z - o.z);
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    passed += (best - index + points.length) % points.length;
    index = best;
    offLine = math.sqrt(bestD);
    final v = car.speed;
    final ahead = (1 + v.abs() * 0.22).round().clamp(2, 12);
    final ti = loop
        ? (index + ahead) % points.length
        : math.min(points.length - 1, index + ahead);
    final t = points[ti];
    final want = math.atan2(t.x - o.x, t.z - o.z);
    final turn = wrapAngle(want - car.yaw);
    return CarControls(
      throttle: v < speed ? (v < speed - 2 ? 1 : 0.5) : 0,
      brake: v > speed + 2.5 ? 0.6 : 0,
      // (A positive turn is to the left: a negative steer.)
      steer: (-turn * 2.5).clamp(-1.0, 1.0),
    );
  }
}

/// A player's hands: what they want reaches the stick a moment late, as
/// fast as a thumb moves and never quite exactly.
class Thumb {
  Thumb(int seed) : _random = math.Random(seed);

  final math.Random _random;
  final _late = <double>[];
  double stick = 0;
  double _shake = 0;
  int _n = 0;

  /// The stick now, [dt] on, the player wanting it at [want]: 0.12 s
  /// late, 7 a second at most, up to 0.08 off.
  double move(double want, double dt) {
    _late.add(want.clamp(-1.0, 1.0));
    if (_late.length > 0.12 / dt) _late.removeAt(0);
    if (_n++ % 24 == 0) _shake = (_random.nextDouble() - 0.5) * 0.16;
    final to = (_late.first + _shake).clamp(-1.0, 1.0);
    return stick += (to - stick).clamp(-7 * dt, 7 * dt);
  }
}

/// Drives a line as a player with a controller does: grips on the
/// straights and holds the drift button through the bends, steering by
/// where the car is going.
class DriftDriver {
  DriftDriver(this.points, {this.loop = false, this.speed = 12, int seed = 1})
    : _line = LineDriver(points, loop: loop, speed: speed),
      _thumb = Thumb(seed);

  final List<Vec3> points;
  final bool loop;

  /// The speed it goes for in the bends, m/s.
  final double speed;
  final LineDriver _line;
  final Thumb _thumb;

  bool button = false;
  double _since = 1, _throw = 0.8, _opens = 0, _angle = 0;
  int get index => _line.index;
  set index(int i) => _line.index = i;
  int get passed => _line.passed;
  double get offLine => _line.offLine;
  bool get done => _line.done;

  double get bend => _bend(0, 4);

  Vec3 _at(double metres) {
    var i = index;
    var left = metres;
    while (left > 0) {
      final j = loop ? (i + 1) % points.length : i + 1;
      if (j >= points.length) break;
      left -= (points[j] - points[i]).length;
      i = j;
    }
    return points[i];
  }

  /// How much the line turns over the next [metres] from [from] ahead,
  /// radians a metre (left positive).
  double _bend(double from, double metres) {
    final a = _at(from), b = _at(from + metres / 2), c = _at(from + metres);
    if ((c - b).length < 0.5 || (b - a).length < 0.5) return 0;
    return wrapAngle(
          math.atan2(c.x - b.x, c.z - b.z) - math.atan2(b.x - a.x, b.z - a.z),
        ) /
        (metres / 2);
  }

  CarControls drive(CarBody car, double dt) {
    final grip = _line.drive(car); // (keeps its place on the line)
    final v = car.velocity.length;
    final g = car.tuning.gravity;
    final soon = _bend(v * 0.22, 4);
    // In at the bend, out when the road ahead has straightened.
    _since += dt;
    if (!button) {
      // (Worth it: a real bend, going on for a while. A quick kink is
      // steered round.)
      final on = _bend(v * 0.22 + 7, 4);
      button =
          _since > 0.4 &&
          v > 8.5 &&
          soon.abs() > 1 / 48 &&
          v * v * soon.abs() / g > 0.3 &&
          on * soon > 0 &&
          on.abs() > 1 / 48;
    } else if (soon.abs() < 1 / 90 ||
        v < 6 ||
        car.drifting && soon * car.drift.side > 1 / 90) {
      // (Straight again, or bending the other way.)
      button = false;
      _since = 0.2;
    }
    var want = grip.steer;
    if (button || car.slideAngle.abs() > 0.1) {
      // Where it is going against a point ahead: the pull that takes it
      // there, and the stick that asks for that pull.
      final reach = math.max(6.0, v * 0.6);
      final to = _at(reach) - car.origin;
      final along = math.atan2(car.velocity.x, car.velocity.z);
      final off = wrapAngle(math.atan2(to.x, to.z) - along);
      final pull = 2 * math.sin(off) / math.max(4.0, to.length) * v * v / g;
      final street = car.drift;
      final a = car.slideAngle * street.side;
      _opens += ((a - _angle) / dt - _opens) * math.min(1, dt * 15);
      _angle = a;
      if (car.drifting && street is StreetDrift) {
        final side = street.side;
        final deep = street.angleFor(-pull * side);
        want = side * ((deep - a) * 2.6 - _opens * 0.45);
      } else if (car.drifting) {
        final side = car.drift.side;
        final fresh = car.drift.time < 0.25;
        final t = car.tuning;
        final into = -pull * side / car.setup.drift.line;
        want =
            side *
            (fresh
                ? _throw * 0.75
                : into > t.lineMiddle
                ? (into - t.lineMiddle) / (t.lineTight - t.lineMiddle)
                : (into - t.lineMiddle) / (t.lineMiddle - t.lineWide));
      } else {
        want = -pull * 1.1;
      }
    }
    if (button && !car.drifting) {
      // Thrown in: the stick well over to the bend's side.
      final bend = soon;
      // (Less in a gentle one.)
      _throw = (v * v * bend.abs() / g).clamp(0.4, 0.8);
      want = -bend.sign * _throw;
    }
    final stick = _thumb.move(want, dt);
    // (Slower for a bend it could not take: it brakes before it.)
    var most = speed;
    for (var far = 0.0; far < v * 1.2; far += 4) {
      final k = _bend(far, 6).abs();
      if (k > 0) most = math.min(most, math.sqrt(0.75 * g / k) + far * 0.15);
    }
    final over = v - most;
    return CarControls(
      steer: stick,
      throttle: over > 1
          ? 0
          : over > -1.5
          ? 0.55
          : 1,
      brake: over > 1.5 ? (car.drifting ? 0.3 : 0.6) : 0,
      // (Pressed once the stick is on its way over to that side.)
      // (The street drift is only thrown in with it.)
      handbrake:
          button &&
              (car.drifting
                  ? car.drift.pushes || car.drift.time < 0.25
                  : stick * want > 0)
          ? 1
          : 0,
    );
  }
}
