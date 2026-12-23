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

  // A thumb on the stick: it takes about a sixth of a second across.
  test('drifts', () {
    for (final s in allCars()) {
      final out = StringBuffer(s.body.padRight(14));
      var stick = 0.0;
      void go(
        CarBody c,
        double seconds,
        double to, {
        double gas = 1,
        double brake = 0,
        bool button = true,
        void Function()? each,
      }) {
        for (var i = 0; i < seconds * 120; i++) {
          stick += (to - stick).clamp(-6 * dt, 6 * dt);
          c.controls = CarControls(
            steer: stick,
            throttle: gas,
            brake: brake,
            handbrake: button ? 1 : 0,
          );
          c.step(dt, flat);
          each?.call();
        }
      }

      // Into a drift: from a turn already held, and thrown in.
      for (final flick in [false, true]) {
        final c = at(s, flat, 17);
        stick = 0;
        go(c, 0.6, flick ? -0.5 : 0.7, button: false);
        var t = 0.0, in15 = -1.0, most = 0.0;
        go(
          c,
          1.5,
          0.7,
          each: () {
            t += dt;
            most = math.max(most, c.slideAngle * deg);
            if (in15 < 0 && c.slideAngle * deg > 15) in15 = t;
          },
        );
        final now = c.slideAngle * deg;
        go(c, 1.5, 0.7);
        out.write(
          '| ${flick ? 'thrown' : 'pressed'} 15 deg in ${n(in15, 2)} s, '
          'peak ${n(most)} then ${n(now)} ${n(c.slideAngle * deg)} ',
        );
      }
      // The stick's three lines.
      out.write('\n    ');
      for (final to in [-1.0, 0.0, 1.0]) {
        final c = at(s, flat, 17);
        stick = 0;
        go(c, 0.5, 1);
        go(c, 1.5, to);
        final yaw = c.velocity;
        go(c, 0.5, to);
        final turn = wrapAngle(
          math.atan2(c.velocity.x, c.velocity.z) - math.atan2(yaw.x, yaw.z),
        ).abs();
        out.write(
          '| stick ${to.round()}: ${n(c.slideAngle * deg)} deg, radius '
          '${n(c.velocity.length * 0.5 / turn)} m, '
          '${n(c.velocity.length * 3.6, 0)} km/h ',
        );
      }
      // The push, after drifts of so long, against the same with none.
      out.write('\n    | push km/h:');
      for (final (long, to) in [
        (0.4, 0.0), (1.0, 0.0), (2.0, 0.0), (3.0, 0.0), (2.0, 1.0),
        (5.0, 1.0), //
      ]) {
        final c = at(s, flat, 17);
        stick = 0;
        go(c, 0.2, 1);
        go(c, long - 0.2, to);
        final built = c.drift.built;
        final v = c.velocity.length;
        var back = 0.0, swing = 0.0, straight = -1.0;
        go(
          c,
          1.2,
          0,
          gas: 0,
          button: false,
          each: () {
            back += dt;
            swing = math.min(swing, c.slideAngle * deg);
            if (straight < 0 && c.slideAngle.abs() * deg < 3) straight = back;
          },
        );
        out.write(
          ' ${long}s${to > 0 ? ' deep' : ''} (${n(built, 2)}) '
          '${n((c.velocity.length - v) * 3.6)}'
          ' straight ${n(straight, 2)}s swing ${n(swing)};',
        );
      }
      // Without the button.
      out.write('\n    ');
      for (final (what, stickTo, gas, brake, gas2) in [
        ('lift', 1.0, 0.0, 0.0, 0.0),
        ('gentle lift', 0.35, 0.0, 0.0, 0.0),
        ('brake tap', 1.0, 0.0, 0.7, 0.5),
        ('lift, half gas', 1.0, 0.0, 0.0, 0.5),
        ('lift, full gas', 1.0, 0.0, 0.0, 1.0),
      ]) {
        final c = at(s, flat, 22);
        stick = 0;
        go(c, 0.7, stickTo, button: false);
        var most = 0.0;
        var spun = false;
        void look() {
          most = math.max(most, c.slideAngle.abs() * deg);
          spun |= c.drift.mode.name == 'spin';
        }

        go(c, 0.4, stickTo, gas: gas, brake: brake, button: false, each: look);
        go(c, 2.6, stickTo, gas: gas2, button: false, each: look);
        out.write(
          '| $what: ${n(most)} deg, 3 s on ${n(c.slideAngle * deg)}'
          '${spun ? ' SPUN' : ''} ',
        );
      }
      // Gripping: the gas flat down, every speed, every stick.
      var most = 0.0;
      var drifted = false;
      for (final v in [10.0, 17.0, 25.0, 33.0]) {
        for (final to in [0.4, 0.7, 1.0]) {
          final c = at(s, flat, v);
          stick = 0;
          void look() {
            most = math.max(most, c.slideAngle.abs() * deg);
            drifted |= c.drifting;
          }

          go(c, 1, to, button: false, each: look);
          go(c, 0.4, -to, button: false, each: look);
          go(c, 1, to, button: false, each: look);
        }
      }
      out.write('| gripping: most ${n(most)} deg${drifted ? ' DRIFT' : ''}');
      // ignore: avoid_print
      print(out);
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
