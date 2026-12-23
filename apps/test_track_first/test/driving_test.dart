import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pad_input/pad_input.dart';
import 'package:test_track/src/controls.dart';
import 'package:test_track/src/driving.dart';
import 'package:test_track/src/laps.dart';
import 'package:test_track/src/track.dart';

import 'autopilot.dart';

void main() {
  const h = CarHandling();
  const dt = 1 / 60;

  void drive(DriveState s, DriveInput i, double seconds, {bool road = true}) {
    for (var t = 0.0; t < seconds; t += dt) {
      s.step(dt, i, h, onRoad: road);
    }
  }

  test('the throttle speeds up to the top speed and no further', () {
    final s = DriveState();
    drive(s, const DriveInput(throttle: 1), 2);
    expect(s.speed, greaterThan(8));
    expect(s.x, greaterThan(5)); // heading 0 drives along +X
    expect(s.z.abs(), lessThan(1e-9));
    drive(s, const DriveInput(throttle: 1), 60);
    expect(s.speed, closeTo(h.topSpeed, 0.5));
    expect(s.speed, lessThanOrEqualTo(h.topSpeed));
  });

  test('the brake stops it, then backs it up', () {
    final s = DriveState(speed: 20);
    drive(s, const DriveInput(brake: 1), 1.5);
    expect(s.speed, lessThanOrEqualTo(0.2));
    drive(s, const DriveInput(brake: 1), 5);
    expect(s.speed, closeTo(-h.reverseSpeed, 0.01));
  });

  test('with nothing pressed it coasts to a stop', () {
    final s = DriveState(speed: 10);
    drive(s, DriveInput.none, 30);
    expect(s.speed, 0);
  });

  test('the grass is slower', () {
    final road = DriveState(), grass = DriveState();
    drive(road, const DriveInput(throttle: 1), 20);
    drive(grass, const DriveInput(throttle: 1), 20, road: false);
    expect(grass.speed, lessThanOrEqualTo(h.offroadTop + 0.01));
    expect(road.speed, greaterThan(grass.speed + 10));
    // Driving onto the grass flat out slows it down.
    drive(road, const DriveInput(throttle: 1), 5, road: false);
    expect(road.speed, closeTo(h.offroadTop, 0.5));
  });

  test('steering turns the front wheels and the car, left and right', () {
    final left = DriveState(speed: 10), right = DriveState(speed: 10);
    left.step(dt, const DriveInput(throttle: 0.5, steer: -1), h);
    right.step(dt, const DriveInput(throttle: 0.5, steer: 1), h);
    expect(left.steer, greaterThan(0)); // left is positive, as car_kit's
    expect(right.steer, lessThan(0));
    drive(left, const DriveInput(throttle: 0.5, steer: -1), 1);
    drive(right, const DriveInput(throttle: 0.5, steer: 1), 1);
    expect(left.heading, greaterThan(0.3));
    expect(right.heading, lessThan(-0.3));
    // Turning left (toward -Z).
    expect(left.z, lessThan(0));
    expect(right.z, greaterThan(0));
    // Less lock at speed than standing still.
    final slow = DriveState(), fast = DriveState(speed: 35);
    drive(slow, const DriveInput(steer: 1), 1);
    drive(fast, const DriveInput(steer: 1), 0.2);
    expect(fast.steer.abs(), lessThan(slow.steer.abs()));
    expect(slow.steer, closeTo(-h.steerLock, 1e-6));
  });

  test('a standing car does not turn; the wheels roll with the distance', () {
    final s = DriveState();
    drive(s, const DriveInput(steer: 1), 1);
    expect(s.heading, 0);
    expect(s.roll, 0);
    final m = DriveState(speed: 1);
    m.step(0.1, const DriveInput(throttle: 0.01), h);
    // About 0.1 m driven forward: the wheels turned back (negative).
    final turned = (m.roll - 2 * math.pi) % (2 * math.pi) - 2 * math.pi;
    expect(turned, closeTo(-m.x / h.wheelRadius, 1e-3));
  });

  test('inputs merge: the stronger of each', () {
    final m = const DriveInput(
      throttle: 0.3,
      steer: -0.2,
    ).merge(const DriveInput(throttle: 1, brake: 0.5, steer: 0.1));
    expect(m.throttle, 1);
    expect(m.brake, 0.5);
    expect(m.steer, -0.2);
  });

  test('a controller: the d-pad over the stick, triggers as pedals', () {
    final i = padInput({PadButton.left}, const PadAxes(lx: 0.5, rt: 0.7));
    expect(i.steer, -1);
    expect(i.throttle, 0.7);
    final b = padInput({PadButton.south, PadButton.east}, PadAxes.zero);
    expect(b.throttle, 1);
    expect(b.brake, 1);
    expect(padInput({}, const PadAxes(lx: -0.4)).steer, -0.4);
  });

  test('the circuit can be driven: two laps on the road, timed', () {
    final t = Track.circuit();
    final (x, z) = t.at(-8);
    final s = DriveState(x: x, z: z, heading: t.heading(t.locate(x, z).index));
    final laps = LapTimer(t.length);
    var worst = 0.0;
    int? near;
    for (var i = 0; i < 60 * 200 && laps.laps < 2; i++) {
      final spot = t.locate(s.x, s.z, near: near);
      near = spot.index;
      worst = math.max(worst, spot.offset.abs());
      s.step(dt, autopilot(t, s), h, onRoad: t.onRoad(spot.offset));
      laps.update(t.locate(s.x, s.z, near: near).distance, dt);
    }
    expect(laps.laps, 2);
    expect(worst, lessThan(t.width / 2));
    // A kilometre at arcade speeds: well under two minutes a lap.
    expect(laps.best!, inInclusiveRange(25, 110));
    // ignore: avoid_print
    print(
      'lap ${t.length.round()} m: best ${lapText(laps.best)}, '
      'widest ${worst.toStringAsFixed(1)} m off the centre',
    );
  });
}
