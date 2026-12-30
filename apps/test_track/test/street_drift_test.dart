// The street drift, on all nine cars: thrown in with the handbrake, held
// by hand on the gas and the stick, lost when it is overdone, swung from
// one side into the other, and nothing given at its end. The stick here
// moves as a thumb moves one.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/drift.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';

import 'support/exports.dart';

const dt = 1 / 120, deg = 180 / math.pi;

class Drive {
  Drive(CarSpec spec, {double kmh = 80}) : car = CarBody(spec) {
    car.placeOn(ground, 0, 0, 0);
    for (var i = 0; i < 120; i++) {
      car.step(dt, ground);
    }
    car.velocity = car.forward * (kmh / 3.6);
  }

  final ground = FlatGround();
  final CarBody car;
  double stick = 0;
  double deepest = 0;
  bool spun = false;

  /// [seconds] with the thumb wanting [steer] (by the angle now).
  void go(
    double seconds,
    double Function(double angle) steer, {
    double gas = 1,
    double brake = 0,
    bool button = false,
  }) {
    for (var i = 0; i < (seconds / dt).round(); i++) {
      final to = steer(angle).clamp(-1.0, 1.0);
      stick += (to - stick).clamp(-7 * dt, 7 * dt);
      car.controls = CarControls(
        steer: stick,
        throttle: gas,
        brake: brake,
        handbrake: button ? 1 : 0,
      );
      car.step(dt, ground);
      deepest = math.max(deepest, angle.abs());
      spun |= car.drift.mode == DriftMode.spin;
      expect(car.drift.push, 0);
      expect(car.drift.built, 0);
    }
  }

  /// Thrown into a drift to [side], the button let go again.
  void throwIn(int side) => this
    ..go(0.1, (_) => side * 0.9)
    ..go(0.3, (_) => side * 0.9, button: true);

  double get angle => car.slideAngle * deg;
  double get kmh => car.velocity.length * 3.6;

  /// The radius it turns on now, metres.
  double radius(double Function(double) steer, {double gas = 1}) {
    double way() => math.atan2(car.velocity.x, car.velocity.z);
    final from = way();
    final v = car.velocity.length;
    go(0.3, steer, gas: gas);
    return v * 0.3 / wrapAngle(way() - from).abs();
  }
}

void main() {
  late final cars = allCars();

  test('a pull of the handbrake throws the tail out, and the slide goes on '
      'without it, either way', () {
    for (final spec in cars) {
      for (final side in [1, -1]) {
        final d = Drive(spec)..throwIn(side);
        d.go(1.2, (_) => 0);
        expect(d.car.drifting, isTrue, reason: spec.id);
        expect(d.angle * side, inInclusiveRange(12, 60), reason: spec.id);
        expect(d.kmh, greaterThan(68), reason: '${spec.id} keeps its speed');
      }
    }
  });

  test('the gas holds it out; with none it comes straight and slows', () {
    for (final spec in cars) {
      final on = Drive(spec)
        ..throwIn(1)
        ..go(3, (_) => 0, gas: 0.7);
      expect(on.car.drifting, isTrue, reason: spec.id);
      expect(on.angle, greaterThan(9), reason: spec.id);
      expect(on.spun, isFalse, reason: spec.id);
      final off = Drive(spec)
        ..throwIn(1)
        ..go(3, (_) => 0, gas: 0);
      expect(off.car.drifting, isFalse, reason: spec.id);
      expect(off.angle.abs(), lessThan(3), reason: spec.id);
      expect(off.kmh, lessThan(on.kmh - 5), reason: spec.id);
    }
  });

  test('a hand on the stick holds it shallow or deep, and deeper turns '
      'tighter', () {
    for (final spec in cars) {
      final at = <double, (double, double)>{};
      for (final want in [20.0, 38.0]) {
        // (As a player does it: more stick the further it is off.)
        double hand(double a) => (want - a) / 22;
        final d = Drive(spec)
          ..throwIn(1)
          ..go(3.5, hand);
        expect(d.spun, isFalse, reason: '${spec.id} at $want');
        expect(d.car.drifting, isTrue, reason: '${spec.id} at $want');
        var sum = 0.0, r = 0.0;
        for (var i = 0; i < 8; i++) {
          r += d.radius(hand) / 8;
          sum += d.angle / 8;
        }
        at[want] = (sum, r);
      }
      final (shallow, wide) = at[20.0]!;
      final (deep, tight) = at[38.0]!;
      expect(deep, greaterThan(shallow + 7), reason: '${spec.id} $at');
      expect(tight, lessThan(wide * 0.92), reason: '${spec.id} $at');
      // ignore: avoid_print
      print(
        '${spec.body.padRight(14)} shallow ${shallow.round()} deg '
        '${wide.round()} m, deep ${deep.round()} deg ${tight.round()} m',
      );
    }
  });

  test('in a drift it turns tighter than gripping', () {
    for (final spec in cars) {
      final grip = Drive(spec, kmh: 70)..go(1, (_) => 1);
      final v = grip.kmh, r = grip.radius((_) => 1);
      final d = Drive(spec, kmh: 70)
        ..throwIn(1)
        ..go(1.2, (a) => (42 - a) / 22);
      // (At the same pull across it, whatever the speed.)
      final g = d.kmh * d.kmh / d.radius((a) => (42 - a) / 22);
      expect(g, greaterThan(v * v / r * 1.05), reason: spec.id);
    }
  });

  test('overdone it is lost: the stick kept in spins a rear-driven car; '
      'caught in time it does not', () {
    for (final spec in cars) {
      final d = Drive(spec)
        ..throwIn(1)
        ..go(3.5, (_) => 1);
      if (spec.drivenWheels == 'rear') {
        expect(d.spun, isTrue, reason: spec.id);
      }
      // As deep as it goes before that, then steered against.
      final c = Drive(spec)..throwIn(1);
      for (var i = 0; i < 400 && c.angle < 45; i++) {
        c.go(dt, (_) => 1);
      }
      c.go(2.5, (a) => (20 - a) / 15, gas: 0.6);
      expect(c.spun, isFalse, reason: spec.id);
      expect(c.angle.abs(), lessThan(35), reason: spec.id);
    }
  });

  test('swung across on the gas it goes into a drift the other way, '
      'without the button', () {
    for (final spec in cars) {
      final d = Drive(spec)
        ..throwIn(1)
        ..go(0.8, (_) => 0);
      expect(d.angle, greaterThan(8), reason: spec.id);
      var time = 0.0;
      while (d.angle > -12 && time < 4) {
        d.go(dt, (_) => -1);
        time += dt;
      }
      expect(d.angle, lessThan(-11), reason: spec.id);
      expect(d.car.drift.side, -1, reason: spec.id);
      expect(d.car.drifting, isTrue, reason: spec.id);
      expect(d.kmh, greaterThan(60), reason: spec.id);
      // ignore: avoid_print
      print('${spec.body.padRight(14)} across in ${time.toStringAsFixed(1)} s');
    }
  });

  test('held on, the handbrake keeps it sliding and slows it; on a straight '
      'or slowly it is only a brake', () {
    for (final spec in cars) {
      final d = Drive(spec)
        ..throwIn(1)
        ..go(1.5, (_) => 0, button: true);
      expect(d.car.drifting, isTrue, reason: spec.id);
      expect(d.spun, isFalse, reason: spec.id);
      expect(d.kmh, lessThan(72), reason: spec.id);
      final straight = Drive(spec, kmh: 60)
        ..go(1.5, (_) => 0, gas: 0, button: true);
      expect(straight.car.drifting, isFalse, reason: spec.id);
      expect(straight.kmh, lessThan(45), reason: spec.id);
      expect(straight.angle.abs(), lessThan(2), reason: spec.id);
      final slow = Drive(spec, kmh: 20)
        ..go(0.5, (_) => 1, gas: 0, button: true);
      expect(slow.car.drifting, isFalse, reason: spec.id);
    }
  });

  test('without the button: lifting off or braking in a hard turn at speed '
      'throws it out; the gas, a gentle turn or a slow one never', () {
    for (final spec in cars) {
      double most(
        double kmh,
        double steer, {
        double gas = 0,
        double brake = 0,
      }) {
        final d = Drive(spec, kmh: kmh)..go(0.8, (_) => steer, gas: 1);
        expect(d.car.drifting, isFalse, reason: spec.id);
        d.deepest = 0;
        var slid = false;
        for (var i = 0; i < 80; i++) {
          d.go(dt, (_) => steer, gas: gas, brake: brake);
          slid |= d.car.drifting;
        }
        return slid ? d.deepest : 0;
      }

      expect(most(85, 1), greaterThan(5), reason: spec.id);
      expect(most(85, 1, brake: 0.5), greaterThan(5), reason: spec.id);
      expect(most(85, 1, gas: 1), 0, reason: spec.id);
      expect(most(85, 0.35), 0, reason: spec.id);
      expect(most(15, 1), 0, reason: spec.id);
    }
  });

  test('straightened out it grips again, without a swing back', () {
    for (final spec in cars) {
      final d = Drive(spec)
        ..throwIn(1)
        ..go(1, (_) => 0);
      // Steered against until it is nearly straight, then let go.
      var time = 0.0;
      while (d.angle > 6 && time < 4) {
        d.go(dt, (a) => -a / 15, gas: 0.6);
        time += dt;
      }
      expect(time, lessThan(3), reason: spec.id);
      d.go(2.6, (_) => 0, gas: 0.6);
      expect(d.car.drifting, isFalse, reason: spec.id);
      expect(d.angle.abs(), lessThan(2), reason: spec.id);
      expect(d.car.angularVelocity.length, lessThan(0.1), reason: spec.id);
    }
  });

  test('a wall ends it', () {
    for (final spec in cars) {
      final d = Drive(spec)..throwIn(1);
      expect(d.car.drifting, isTrue, reason: spec.id);
      d.car.drift.knocked(5);
      expect(d.car.drifting, isFalse, reason: spec.id);
    }
  });
}
