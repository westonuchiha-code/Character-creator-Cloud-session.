// A simple driver for tests: follows a line of points at a speed.
import 'dart:math' as math;

import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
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
