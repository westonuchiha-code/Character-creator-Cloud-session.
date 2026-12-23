// The feel in numbers, for tuning (lib/src/sim/tuning.dart): how far
// each car leans, nods and bounces, how it leaves a wall it brushes,
// what a kerb does to it, how a drift comes and goes. Printed; nothing
// is judged here (the tests do that).
//
//   flutter test tool/feel_test.dart
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/world.dart';

import '../test/support/exports.dart';

const deg = 180 / math.pi;
const dt = 1 / 120;

String n(double v, [int d = 1]) => v.toStringAsFixed(d).padLeft(6);

CarBody at(CarSpec s, DriveGround g, double speed, {double yaw = 0}) {
  final c = CarBody(s)..placeOn(g, 0, 0, yaw);
  for (var i = 0; i < 240; i++) {
    c.step(dt, g);
  }
  c.velocity = c.forward * speed;
  return c;
}

void main() {
  final flat = FlatGround();

  test('body: lean, nod, bounce', () {
    for (final s in allCars()) {
      double lean(CarBody c) => math.asin(c.left.y) * deg;
      double nod(CarBody c) => math.asin(c.forward.y) * deg;
      final c = at(s, flat, 17);
      var peak = 0.0, steady = 0.0, over = 0.0;
      c.controls = const CarControls(throttle: 0.6, steer: 1);
      for (var i = 0; i < 300; i++) {
        c.step(dt, flat);
        peak = math.max(peak, lean(c).abs());
        if (i >= 180) steady += lean(c).abs() / 120;
      }
      // Flicked over to the other side.
      c.controls = const CarControls(throttle: 0.6, steer: -1);
      for (var i = 0; i < 200; i++) {
        c.step(dt, flat);
        over = math.max(over, lean(c).abs());
      }
      final l = at(s, flat, 0)..controls = const CarControls(throttle: 1);
      var squat = 0.0;
      for (var i = 0; i < 240; i++) {
        l.step(dt, flat);
        squat = math.max(squat, nod(l));
      }
      final b = at(s, flat, 25)..controls = const CarControls(brake: 1);
      var dive = 0.0;
      for (var i = 0; i < 200; i++) {
        b.step(dt, flat);
        dive = math.min(dive, nod(b));
      }
      // Dropped 1 m: how deep it goes, and each swing after.
      final d = CarBody(s)..place(const Vec3(0, 1, 0), 0);
      final swings = <double>[];
      var last = d.origin.y, before = last;
      for (var i = 0; i < 360; i++) {
        d.step(dt, flat);
        final y = d.origin.y;
        if (i > 20 && (last - before) * (y - last) < 0) swings.add(last * 100);
        before = last;
        last = y;
      }
      // ignore: avoid_print
      print(
        '${s.body.padRight(14)} lean ${n(steady)} peak ${n(peak)} flick '
        '${n(over)} | squat ${n(squat)} dive ${n(dive)} | 1 m drop, cm: '
        '${swings.take(6).map((v) => v.toStringAsFixed(1)).join(' ')}',
      );
    }
  });

  test('walls brushed', () {
    final wall = FlatGround(
      walls: [
        [6, -5000, 6, 5000],
      ],
    );
    for (final s in allCars()) {
      final out = StringBuffer(s.body.padRight(14));
      for (final speed in [22.0, 28.0, 34.0]) {
        for (final angle in [5.0, 15.0, 30.0]) {
          final c = at(s, wall, speed, yaw: angle / deg);
          var i = 0;
          while (i++ < 1800 && !c.impacts.any((k) => k.kind != null)) {
            c.step(dt, wall);
          }
          final v0 = speed;
          var leaves = -90.0, nose = 0.0, away = 0.0;
          for (var k = 0; k < 90; k++) {
            c.step(dt, wall);
            final v = c.velocity;
            leaves = math.max(leaves, math.atan2(-v.x, v.z) * deg);
            nose = math.min(nose, c.yaw * deg);
            away = math.max(away, 6 - s.width / 2 - c.origin.x);
          }
          out.write(
            ' | ${angle.round()} at ${(speed * 3.6).round()}: leaves '
            '${n(leaves)} nose ${n(nose)} ${n(away)} m off, '
            '${(c.velocity.length / v0 * 100).round()}%',
          );
        }
      }
      // ignore: avoid_print
      print(out);
    }
  });

  test('kerbs in the town', () {
    final a = area('town_streets');
    final w = World.single(a);
    for (final s in allCars()) {
      final out = StringBuffer(s.body.padRight(14));
      for (final speed in [12.0, 22.0, 32.0]) {
        var air = 0.0, up = 0.0, tilt = 0.0, long = 0;
        final random = math.Random(3);
        for (var k = 0; k < 40; k++) {
          final spot = a.resetSpots[random.nextInt(a.resetSpots.length)];
          final c = CarBody(s);
          final yaw =
              spot.yaw +
              (random.nextBool() ? 1 : -1) * (0.35 + random.nextDouble() * 1.2);
          c.placeOn(
            w,
            spot.position.x,
            spot.position.z,
            yaw,
            below: spot.position.y + 0.5,
          );
          for (var i = 0; i < 60; i++) {
            c.step(dt, w);
          }
          c.velocity = c.forward * speed;
          var most = 0.0;
          for (var i = 0; i < 90; i++) {
            c.step(dt, w);
            if (w.areasAt(c.origin.x, c.origin.z).isEmpty) break;
            if (c.impacts.any((h) => h.kind != null)) break;
            most = math.max(most, c.airTime);
            up = math.max(up, c.velocity.y);
            tilt = math.max(tilt, math.acos(c.up.y.clamp(-1, 1)) * deg);
          }
          air = math.max(air, most);
          if (most > 0.25) long++;
        }
        out.write(
          ' | ${(speed * 3.6).round()} km/h: air ${n(air, 2)} s '
          '($long of 40 over 0.25), up ${n(up)} m/s, tilt ${n(tilt)}',
        );
      }
      // ignore: avoid_print
      print(out);
    }
  });

  test('drifts', () {
    for (final s in allCars()) {
      final c = at(s, flat, 20);
      c.controls = const CarControls(steer: 1, handbrake: 1);
      var out = -1.0;
      for (var i = 0; i < 60; i++) {
        c.step(dt, flat);
        if (out < 0 && c.slideAngle * deg > 12) out = i * dt;
      }
      c.controls = const CarControls(steer: 1, throttle: 1);
      var angle = 0.0;
      final v0 = c.velocity.length;
      for (var i = 0; i < 300; i++) {
        c.step(dt, flat);
        if (i >= 180) angle += c.slideAngle * deg / 120;
      }
      final v1 = c.velocity.length;
      final radius = v1 / c.angularVelocity.y.abs();
      c.controls = const CarControls(throttle: 1);
      var back = 0.0;
      while (back < 3 && c.slideAngle.abs() * deg > 3) {
        c.step(dt, flat);
        back += dt;
      }
      // Without the handbrake: does a full stick on the power slide it?
      final p = at(s, flat, 17)
        ..controls = const CarControls(steer: 1, throttle: 1);
      for (var i = 0; i < 240; i++) {
        p.step(dt, flat);
      }
      // ignore: avoid_print
      print(
        '${s.body.padRight(14)} tail out in ${n(out, 2)} s, holds '
        '${n(angle)} deg, ${(v0 * 3.6).round()} -> ${(v1 * 3.6).round()} '
        'km/h, radius ${n(radius)} m, straight in ${n(back, 2)} s; power '
        'alone: ${n(p.slideAngle * deg)} deg ${p.drifting ? 'drift' : ''}',
      );
    }
  });

  test('landings', () {
    for (final s in allCars()) {
      final out = StringBuffer(s.body.padRight(14));
      for (final (up, nose) in [(4.0, 0.0), (6.0, 0.0), (6.0, 14.0)]) {
        // Thrown into the air at 60 km/h, its nose [nose] degrees up.
        final c = at(s, flat, 16.7);
        c.place(
          const Vec3(0, 0.3, 0),
          0,
          up: Vec3(0, math.cos(nose / deg), -math.sin(nose / deg)),
        );
        c.velocity = Vec3(0, up, 16.7);
        c.controls = const CarControls(throttle: 1);
        var i = 0, scraped = 0, deepest = 0.0, slowest = 99.0;
        while (i++ < 400) {
          c.step(dt, flat);
          if (c.impacts.isNotEmpty) scraped++;
          for (final w in c.wheels) {
            deepest = math.max(deepest, w.compression);
          }
          if (c.wheelsOnGround > 0) {
            slowest = math.min(slowest, c.velocity.z);
          }
        }
        out.write(
          ' | up ${up.round()} nose ${nose.round()}: slowest '
          '${n(slowest * 3.6)} km/h, squeezed ${n(deepest * 100)} cm, '
          'scrapes $scraped',
        );
      }
      // ignore: avoid_print
      print(out);
    }
  });
}
