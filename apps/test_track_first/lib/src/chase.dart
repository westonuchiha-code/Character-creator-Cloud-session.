/// The camera behind the car: it swings round after the car's heading a
/// moment late (so a turn shows the car's side a little) and looks at a
/// point just ahead of it.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'driving.dart';

class ChaseRig extends CameraRig {
  ChaseRig({this.distance = 5.6, this.height = 2.0, this.lookAhead = 3});

  @override
  final camera = Camera(fov: 55, near: 0.3);

  /// Metres behind the car, above the ground, and ahead of the car the
  /// camera looks at.
  double distance, height, lookAhead;

  double? _yaw;

  /// The camera's heading, following the car's (radians).
  double get heading => _yaw ?? 0;

  /// Puts the camera behind [car], [dt] seconds after the last time
  /// (0: straight there).
  void follow(DriveState car, double dt) {
    final want = car.heading;
    final was = _yaw;
    if (was == null || dt <= 0) {
      _yaw = want;
    } else {
      var d = want - was;
      while (d > math.pi) {
        d -= 2 * math.pi;
      }
      while (d < -math.pi) {
        d += 2 * math.pi;
      }
      _yaw = was + d * (1 - math.exp(-dt * 4));
    }
    final h = _yaw!;
    final fx = math.cos(h), fz = -math.sin(h);
    final eye = Vector3(car.x - fx * distance, height, car.z - fz * distance);
    final at = Vector3(car.x + fx * lookAhead, 0.7, car.z + fz * lookAhead);
    final d = at - eye;
    camera
      ..position = eye
      // (Yaw 0 looks along -Z: a car heading h is looked along at
      // h - pi/2.)
      ..yaw = math.atan2(-d.x, -d.z)
      ..pitch = math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z));
  }

  // The player drives; the camera only follows.
  @override
  void drag(double dx, double dy) {}

  @override
  void zoom(double factor) {}

  @override
  void move(double forward, double strafe, double dt) {}
}
