import 'dart:math' as math;

import 'package:test_track/src/driving.dart';
import 'package:test_track/src/track.dart';

/// Steers toward the centre line a little ahead, at [throttle] (lifting
/// for the bends): for tests and screenshots.
DriveInput autopilot(Track t, DriveState s, {double throttle = 1}) {
  final spot = t.locate(s.x, s.z);
  final ahead = 6 + s.speed.abs() * 0.6;
  final (tx, tz) = t.at(spot.distance + ahead);
  final want = math.atan2(-(tz - s.z), tx - s.x);
  var d = want - s.heading;
  while (d > math.pi) {
    d -= 2 * math.pi;
  }
  while (d < -math.pi) {
    d += 2 * math.pi;
  }
  // Slower into the bends.
  var bend = 0.0;
  for (var k = 0; k < 30; k += 3) {
    bend = math.max(bend, t.curvature((spot.index + k) % t.points).abs());
  }
  final limit = math.sqrt(4.5 / math.max(bend, 1e-3));
  return DriveInput(
    throttle: s.speed < limit ? throttle : 0,
    brake: s.speed > limit + 3 ? 1 : 0,
    // (Left is a positive heading change, and a negative steer.)
    steer: (-d * 3).clamp(-1.0, 1.0),
  );
}
