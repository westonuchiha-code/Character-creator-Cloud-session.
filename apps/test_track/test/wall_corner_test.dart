// A car against a wall: whichever way it is turned, its body stays out of
// it, corners and all.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';

import 'support/exports.dart';

/// The sharpest corner any of the bodies has (the Kei 4x4's), metres.
const round = 0.17;

void main() {
  test('every car, turned any way, slid into a wall: its corners '
      'stay out of it', () {
    // (A wall along Z; the car comes from its left, -X.)
    final wall = FlatGround(
      walls: [
        [0, -200, 0, 200],
      ],
    );
    final cm = <String, int>{};
    for (final spec in allCars()) {
      final a = spec.boundsMin, b = spec.boundsMax;
      var worst = 0.0, at = 0;
      for (var degrees = 0; degrees < 360; degrees += 15) {
        for (final speed in [1.5, 6.0, 14.0]) {
          final c = CarBody(spec)
            ..placeOn(wall, -3.2, 0, degrees * math.pi / 180);
          for (var i = 0; i < 30; i++) {
            c.step(1 / 120, wall);
          }
          // Along the wall and into it, sideways as it stands.
          c.velocity = Vec3(speed, 0, speed);
          for (var i = 0; i < 240; i++) {
            c.controls = CarControls.none;
            c.step(1 / 120, wall);
            for (final x in [a.x + round, b.x - round]) {
              for (final z in [a.z + round, b.z - round]) {
                final deep = c.toWorld(Vec3(x, 0.5, z)).x + round;
                if (deep > worst) {
                  worst = deep;
                  at = degrees;
                }
              }
            }
          }
        }
      }
      // ignore: avoid_print
      print(
        '${spec.body.padRight(14)} at most ${(worst * 100).round()} cm in, '
        'turned $at degrees',
      );
      cm[spec.id] = (worst * 100).round();
    }
    // (As it leans over; with round ends only it was over 30.)
    expect(cm.values.every((d) => d <= 10), isTrue, reason: '$cm');
  });
}
