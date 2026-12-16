/// Arcade driving as plain data: a car's position, heading and speed,
/// moved a step at a time by the throttle, the brake and the steering.
/// The front wheels steer (a bicycle model: the car turns about its
/// rear axle line), the wheels roll by the distance driven. World space:
/// metres, x and z on the ground; heading 0 drives along +X, turning
/// left (toward -Z) is positive, as car_kit's cars steer.
library;

import 'dart:math' as math;

/// What the driver asks for this moment: [throttle] and [brake] 0..1,
/// [steer] -1 (full left) .. 1 (full right).
class DriveInput {
  const DriveInput({this.throttle = 0, this.brake = 0, this.steer = 0});
  final double throttle, brake, steer;

  static const none = DriveInput();

  /// The stronger of each of the two (keyboard and controller held at
  /// once, say).
  DriveInput merge(DriveInput o) => DriveInput(
    throttle: math.max(throttle, o.throttle),
    brake: math.max(brake, o.brake),
    steer: (steer.abs() >= o.steer.abs() ? steer : o.steer),
  );
}

/// How a car drives: arcade numbers, the same for every body but its
/// size ([wheelbase], [wheelRadius]) and steering lock.
class CarHandling {
  const CarHandling({
    this.wheelbase = 2.3,
    this.wheelRadius = 0.28,
    this.steerLock = 0.55,
    this.topSpeed = 38,
    this.reverseSpeed = 8,
    this.accel = 7.5,
    this.braking = 16,
    this.offroadTop = 14,
  });

  /// Metres between the front and rear axles.
  final double wheelbase;

  /// The tyres' outer radius, metres.
  final double wheelRadius;

  /// The front wheels' most steer, radians (at a standstill; less at
  /// speed).
  final double steerLock;

  /// Metres a second: forward flat out on the road, backward, and the
  /// most on grass.
  final double topSpeed, reverseSpeed, offroadTop;

  /// Metres a second, per second: speeding up, braking.
  final double accel, braking;
}

class DriveState {
  DriveState({
    this.x = 0,
    this.z = 0,
    this.heading = 0,
    this.speed = 0,
    this.steer = 0,
    this.roll = 0,
  });

  /// Where the car's middle is on the ground.
  double x, z;

  /// Which way it points (radians).
  double heading;

  /// Metres a second along [heading] (backward: below 0).
  double speed;

  /// How far the front wheels are turned (radians; left positive).
  double steer;

  /// How far the wheels have turned round their axles (radians; rolling
  /// forward is negative, as car_kit's `Car.roll`).
  double roll;

  /// The way it points as a unit x, z.
  (double, double) get forward => (math.cos(heading), -math.sin(heading));

  /// Moves the car on by [dt] seconds. [onRoad] false: it is on the
  /// grass (slower, more drag).
  void step(double dt, DriveInput input, CarHandling h, {bool onRoad = true}) {
    // The steering: the wheels turn toward what is asked, at a steady
    // rate, and less far the faster the car goes.
    final lock = h.steerLock / (1 + speed.abs() / 14);
    final want = -input.steer.clamp(-1.0, 1.0) * lock;
    final rate = 2.6 * dt;
    steer += (want - steer).clamp(-rate, rate);

    // Speed: the throttle drives forward; the brake slows a car rolling
    // forward, then (held at a standstill) backs it up.
    final throttle = input.throttle.clamp(0.0, 1.0);
    final brake = input.brake.clamp(0.0, 1.0);
    final top = onRoad ? h.topSpeed : h.offroadTop;
    if (throttle > 0) {
      if (speed < -0.2) {
        speed += h.braking * throttle * dt;
      } else {
        // Less push near the top speed.
        final room = (1 - speed / top).clamp(0.0, 1.0);
        speed += h.accel * throttle * (0.35 + 0.65 * room) * dt;
      }
    }
    if (brake > 0) {
      if (speed > 0.2) {
        speed = math.max(0, speed - h.braking * brake * dt);
      } else if (speed > -h.reverseSpeed) {
        speed = math.max(-h.reverseSpeed, speed - h.accel * 0.6 * brake * dt);
      }
    }
    // Drag and rolling: it coasts down when nothing is pressed, faster
    // on the grass, which also holds it under its own top speed.
    final drag = (onRoad ? 0.9 : 3.5) + speed.abs() * (onRoad ? 0.012 : 0.08);
    if (throttle == 0 && brake == 0) {
      final d = math.min(speed.abs(), drag * dt);
      speed -= speed.sign * d;
    }
    if (speed.abs() > top && !onRoad) {
      speed -= speed.sign * math.min(speed.abs() - top, 10 * dt);
    }
    if (speed > h.topSpeed) speed = h.topSpeed;

    // Turning: about the rear axle line, by the steering.
    heading += speed * math.tan(steer) / h.wheelbase * dt;
    if (heading > math.pi) heading -= 2 * math.pi;
    if (heading < -math.pi) heading += 2 * math.pi;
    final (fx, fz) = forward;
    x += fx * speed * dt;
    z += fz * speed * dt;
    roll -= speed * dt / h.wheelRadius;
    roll %= 2 * math.pi;
  }

  /// Kilometres an hour (forward).
  double get kmh => speed * 3.6;
}
