// The driving physics on plain ground, with the nine exported cars'
// own numbers: each test runs every car.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/driving_sim.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';

import 'support/exports.dart';

const tuning = DrivingTuning();
final dt = tuning.step;
const deg = 180 / math.pi;

void run(CarBody c, DriveGround g, double seconds, CarControls k) {
  c.controls = k;
  for (var i = 0; i < (seconds / dt).round(); i++) {
    c.step(dt, g);
  }
}

/// A car standing settled on [g].
CarBody parked(
  CarSpec spec,
  DriveGround g, {
  double yaw = 0,
  DrivingTuning tuning = const DrivingTuning(),
}) {
  final c = CarBody(spec, tuning: tuning);
  expect(c.placeOn(g, 0, 0, yaw), isTrue);
  run(c, g, 3, CarControls.none);
  return c;
}

double pitchOf(CarBody c) => math.asin(c.forward.y.clamp(-1.0, 1.0)) * deg;
double leanOf(CarBody c) => math.asin(c.left.y.clamp(-1.0, 1.0)) * deg;

void main() {
  final flat = FlatGround();
  late List<CarSpec> cars;
  setUpAll(() => cars = allCars());

  test('every car settles on its wheels and stays still', () {
    for (final spec in cars) {
      final c = parked(spec, flat);
      final reason = spec.id;
      // Standing where its export stands: wheels on the ground, level.
      expect(c.origin.y.abs(), lessThan(0.004), reason: reason);
      expect(pitchOf(c).abs(), lessThan(0.2), reason: reason);
      expect(leanOf(c).abs(), lessThan(0.2), reason: reason);
      expect(c.wheelsOnGround, 4, reason: reason);
      // Its weight is on its wheels as the export says it is shared.
      var total = 0.0, front = 0.0;
      for (final w in c.wheels) {
        expect(w.contact, isTrue, reason: reason);
        expect(w.load / w.staticLoad, closeTo(1, 0.02), reason: reason);
        expect(w.compression.abs(), lessThan(0.004), reason: reason);
        expect(w.slip, WheelSlip.none, reason: reason);
        total += w.load;
        if (w.spec.front) front += w.load;
      }
      expect(total, closeTo(spec.massKg * tuning.gravity, 40), reason: reason);
      expect(front / total, closeTo(spec.frontShare, 0.015), reason: reason);
      // No jitter: nothing moves over the next two seconds.
      final at = c.origin, facing = c.forward;
      var most = 0.0, turning = 0.0;
      for (var i = 0; i < 240; i++) {
        c.step(dt, flat);
        most = math.max(most, c.velocity.length);
        turning = math.max(turning, c.angularVelocity.length);
      }
      expect(most, lessThan(1e-3), reason: reason);
      expect(turning, lessThan(1e-3), reason: reason);
      expect(c.origin.distanceTo(at), lessThan(1e-4), reason: reason);
      expect(c.forward.distanceTo(facing), lessThan(1e-4), reason: reason);
    }
  });

  test('every car drives: pulls away, tops out, brakes straight', () {
    for (final spec in cars) {
      final c = parked(spec, flat);
      final reason = spec.id;
      c.controls = const CarControls(throttle: 1);
      var squat = 0.0;
      var to100 = -1.0;
      for (var i = 0; i < 40 * 120; i++) {
        c.step(dt, flat);
        if (i < 240) squat = math.max(squat, pitchOf(c));
        if (to100 < 0 && c.speedKmh >= 100) to100 = i * dt;
      }
      // Quick, arcade quick, and a top speed the power and drag set.
      expect(to100, inInclusiveRange(3.5, 9), reason: reason);
      expect(c.speedKmh, inInclusiveRange(120, 180), reason: reason);
      expect(c.speed, closeTo(c.setup.topSpeed, 2), reason: reason);
      // Straight: over more than a kilometre it has not wandered off
      // its line (a car's weight is a few millimetres off its middle,
      // so spinning wheels pull a little).
      expect(c.origin.z, greaterThan(1000), reason: reason);
      expect(c.origin.x.abs(), lessThan(c.origin.z * 0.005), reason: reason);
      expect(c.yaw.abs() * deg, lessThan(0.5), reason: reason);
      // The nose lifts pulling away.
      expect(squat, greaterThan(0.5), reason: reason);

      final from = c.origin;
      c.controls = const CarControls(brake: 1);
      var dive = 0.0, time = 0.0;
      while (c.speed > 0.3 && time < 15) {
        c.step(dt, flat);
        time += dt;
        dive = math.min(dive, pitchOf(c));
      }
      // It stops within a sane distance, nose down, without turning.
      expect(
        c.origin.distanceTo(from),
        inInclusiveRange(35, 95),
        reason: reason,
      );
      expect(dive, lessThan(-1.5), reason: reason);
      expect(c.yaw.abs() * deg, lessThan(1), reason: reason);
      expect(c.wheels.every((w) => w.slip != WheelSlip.locked), isTrue);
      // Held on the brake it backs up (run on a little), and the
      // accelerator brings it forward again.
      run(c, flat, 0.3, CarControls.none);
      run(c, flat, 4, const CarControls(brake: 1));
      expect(c.reversing, isTrue, reason: reason);
      expect(c.speed, inInclusiveRange(-tuning.reverseSpeed - 1, -4));
      run(c, flat, 3, const CarControls(throttle: 1));
      expect(c.reversing, isFalse, reason: reason);
      expect(c.speed, greaterThan(5), reason: reason);
    }
  });

  test('every car steers, leans out of the corner and stays on its wheels', () {
    for (final spec in cars) {
      final reason = spec.id;
      for (final side in [1.0, -1.0]) {
        final c = parked(spec, flat);
        run(c, flat, 5, const CarControls(throttle: 0.6));
        var lean = 0.0, lift = 0;
        var g = 0.0;
        c.controls = CarControls(throttle: 0.6, steer: side);
        for (var i = 0; i < 4 * 120; i++) {
          final before = c.velocity;
          c.step(dt, flat);
          if (i > 200) {
            lean += leanOf(c) / (4 * 120 - 201);
            g = math.max(g, (c.velocity - before).length / dt / tuning.gravity);
            if (c.wheelsOnGround < 3) lift++;
          }
        }
        // Steering right turns right (toward -X from +Z) and the body
        // leans out, to the left: its left side goes down.
        expect(c.yaw * side, lessThan(-0.5), reason: reason);
        expect(lean * side, lessThan(-2), reason: reason);
        expect(lean.abs(), lessThan(12), reason: reason);
        expect(g, inInclusiveRange(0.7, 1.3), reason: reason);
        expect(lift, 0, reason: reason);
        expect(c.up.y, greaterThan(0.95), reason: reason);
        // The outside wheels carry more.
        final outside = c.wheels.where((w) => w.spec.left == (side > 0));
        final inside = c.wheels.where((w) => w.spec.left != (side > 0));
        expect(
          outside.fold(0.0, (a, w) => a + w.load),
          greaterThan(inside.fold(0.0, (a, w) => a + w.load) * 1.3),
          reason: reason,
        );
      }
    }
  });

  test(
    'the kart drift: every car drifts on the button, holds it and comes back',
    () {
      for (final spec in cars) {
        final reason = spec.id;
        for (final side in [1.0, -1.0]) {
          final c = parked(spec, flat, tuning: const KartTuning());
          run(c, flat, 8, const CarControls(throttle: 0.8));
          // The button with the stick over: the rear wheels lock for a
          // moment and the tail steps out.
          c.controls = CarControls(steer: side, handbrake: 1);
          var locked = false;
          for (var i = 0; i < 42; i++) {
            c.step(dt, flat);
            locked |= c.wheels
                .where((w) => !w.spec.steers)
                .every((w) => w.slip == WheelSlip.locked && w.spin == 0);
          }
          expect(locked, isTrue, reason: reason);
          expect(c.drifting, isTrue, reason: reason);
          // Held on the button and the power, the stick over: it stays in
          // the slide
          // at a steady angle, nose into the turn, and keeps its speed.
          c.controls = CarControls(steer: side, throttle: 1, handbrake: 1);
          final angles = <double>[];
          var sideways = 0;
          for (var i = 0; i < 4 * 120; i++) {
            c.step(dt, flat);
            if (i >= 240) {
              angles.add(c.slideAngle * deg * side);
              if (c.wheels.any((w) => w.slip == WheelSlip.sideways)) sideways++;
            }
          }
          final least = angles.reduce(math.min), most = angles.reduce(math.max);
          expect(c.drifting, isTrue, reason: reason);
          expect(least, greaterThan(18), reason: reason);
          expect(most, lessThan(50), reason: reason);
          expect(most - least, lessThan(8), reason: '$reason: a steady slide');
          expect(sideways, greaterThan(200), reason: reason);
          expect(c.velocity.length * 3.6, greaterThan(55), reason: reason);
          expect(c.up.y, greaterThan(0.95), reason: reason);
          // Less stick: a smaller angle (it is steered, not on or off).
          run(
            c,
            flat,
            2.5,
            CarControls(steer: side * 0.4, throttle: 1, handbrake: 1),
          );
          expect(
            c.slideAngle * deg * side,
            inInclusiveRange(5, least - 5),
            reason: reason,
          );
          // Let go: it straightens and grips again, without swinging the
          // other way or spinning.
          c.controls = const CarControls(throttle: 0.5);
          var swing = 0.0, back = -1.0;
          for (var i = 0; i < 3 * 120; i++) {
            c.step(dt, flat);
            swing = math.min(swing, c.slideAngle * deg * side);
            if (back < 0 && c.slideAngle.abs() * deg < 2 && !c.drifting) {
              back = i * dt;
            }
          }
          expect(back, inInclusiveRange(0, 1.5), reason: reason);
          expect(swing, greaterThan(-6), reason: reason);
          expect(c.drifting, isFalse, reason: reason);
          expect(c.slideAngle.abs() * deg, lessThan(1), reason: reason);
          expect(c.angularVelocity.length, lessThan(0.05), reason: reason);
          expect(
            c.wheels.every((w) => w.slip == WheelSlip.none),
            isTrue,
            reason: reason,
          );
        }
      }
    },
  );

  test('every car bounces on its springs and settles after a drop', () {
    for (final spec in cars) {
      final reason = spec.id;
      final c = CarBody(spec)..place(const Vec3(0, 0.6, 0), 0);
      var deepest = 0.0, rebound = 0.0, landed = false;
      var hardest = 0.0;
      c.controls = CarControls.none;
      for (var i = 0; i < 4 * 120; i++) {
        c.step(dt, flat);
        final y = c.origin.y;
        if (c.wheelsOnGround == 4) landed = true;
        if (landed) {
          deepest = math.min(deepest, y);
          if (deepest < -0.03) rebound = math.max(rebound, y - deepest);
          for (final w in c.wheels) {
            hardest = math.max(hardest, w.load / w.staticLoad);
          }
        }
      }
      // It squeezes its springs, comes back up past where it stands
      // (a bounce), never through the ground, and ends at rest.
      expect(deepest, inInclusiveRange(-0.22, -0.04), reason: reason);
      expect(rebound, greaterThan(-deepest * 1.05), reason: reason);
      expect(hardest, greaterThan(1.8), reason: reason);
      expect(c.origin.y.abs(), lessThan(0.004), reason: reason);
      expect(c.velocity.length, lessThan(1e-3), reason: reason);
    }
  });

  test('slopes: parked it holds, and it drives up and across', () {
    // Climbing 20% along +Z; and a bank climbing 20% toward +X.
    final hill = FlatGround(slopeZ: 0.2);
    final bank = FlatGround(slopeX: 0.2);
    for (final spec in cars) {
      final reason = spec.id;
      final c = parked(spec, hill);
      final at = c.origin;
      run(c, hill, 2, CarControls.none);
      expect(c.origin.distanceTo(at), lessThan(0.01), reason: reason);
      // (The tail sits a little lower on its soft springs uphill.)
      expect(pitchOf(c), closeTo(math.atan(0.2) * deg, 1.5), reason: reason);
      run(c, hill, 4, const CarControls(throttle: 1));
      expect(c.speed, greaterThan(10), reason: reason);
      expect(c.origin.y, greaterThan(at.y + 3), reason: reason);
      // Across the bank it does not slide down sideways.
      final b = parked(spec, bank);
      final x = b.origin.x;
      run(b, bank, 2, CarControls.none);
      expect((b.origin.x - x).abs(), lessThan(0.01), reason: reason);
      // (The body hangs a little further downhill on its soft springs: a
      // tall one up to 2 degrees.)
      expect(leanOf(b), closeTo(math.atan(0.2) * deg, 2.2), reason: reason);
      run(b, bank, 3, const CarControls(throttle: 0.5));
      expect(b.speed, greaterThan(8), reason: reason);
      expect((b.origin.x - x).abs(), lessThan(1.5), reason: reason);
    }
  });

  test('grass is slower than the road and gives way sideways, but pulls and '
      'brakes as well (offRoadPull); a road of it does not; and says so', () {
    const turf = SurfaceInfo(
      material: 'floor',
      finish: 'phGrass',
      skidSet: 'turf',
      kind: SurfaceKind.turf,
    );
    final grass = FlatGround(surface: turf);
    for (final spec in cars) {
      final reason = spec.id;
      final road = parked(spec, flat), field = parked(spec, grass);
      run(road, flat, 12, const CarControls(throttle: 1));
      run(field, grass, 12, const CarControls(throttle: 1));
      expect(field.speed, lessThan(road.speed * 0.85), reason: reason);
      expect(field.wheels.first.surface!.skidSet, 'turf');
      expect(road.wheels.first.surface!.skidSet, 'rubber');
      // From the same speed it stops about as soon on the grass, but on a
      // road of grass (a dirt track's kind) later: the table's grip.
      double stop(CarBody c, DriveGround g) {
        c.velocity = c.forward * 20;
        final from = c.origin;
        c.controls = const CarControls(brake: 1);
        for (var i = 0; i < 1200 && c.speed > 0.3; i++) {
          c.step(dt, g);
        }
        return c.origin.distanceTo(from);
      }

      final onRoad = stop(road, flat);
      expect(stop(field, grass), inInclusiveRange(onRoad * 0.8, onRoad * 1.1));
      final track = FlatGround(
        surface: const SurfaceInfo(
          material: 'floor',
          finish: 'phGrass',
          skidSet: 'turf',
          kind: SurfaceKind.turf,
          road: true,
        ),
      );
      expect(stop(parked(spec, track), track), greaterThan(onRoad * 1.2));
      // Turning hard it runs wider than on the road.
      double turned(DriveGround g) {
        final c = parked(spec, g)..velocity = Vec3.zero;
        c.velocity = c.forward * 18;
        run(c, g, 1.2, const CarControls(throttle: 0.4, steer: 1));
        return math.atan2(c.velocity.x, c.velocity.z).abs();
      }

      expect(turned(grass), lessThan(turned(flat) * 0.85), reason: reason);
    }
  });

  test('the wheels report what skid marks, sound and smoke need', () {
    for (final spec in cars) {
      final reason = spec.id;
      final c = parked(spec, flat);
      // A standing start: only driven wheels can spin, and a wheel that
      // spins turns faster than the road passes under it.
      c.controls = const CarControls(throttle: 1);
      final spun = <String>{};
      for (var i = 0; i < 120; i++) {
        c.step(dt, flat);
        for (final w in c.wheels) {
          if (w.slip == WheelSlip.spinning) {
            spun.add(w.spec.node);
            expect(w.spec.driven, isTrue, reason: reason);
            expect(w.slipLong, greaterThan(0.5), reason: reason);
            expect(w.slide, greaterThan(0), reason: reason);
          }
        }
      }
      run(c, flat, 3, const CarControls(throttle: 0.5));
      for (final w in c.wheels) {
        // Rolling: the wheel turns as fast as the road goes by.
        expect(w.spin * w.spec.radius, closeTo(c.speed, 0.3), reason: reason);
        expect(w.slipLong.abs(), lessThan(0.3), reason: reason);
        expect(w.contactPoint.y.abs(), lessThan(0.01), reason: reason);
        expect(w.contactNormal.y, closeTo(1, 1e-6), reason: reason);
        expect(w.surface, isNotNull, reason: reason);
        expect(w.travel.abs(), lessThan(0.6), reason: reason);
        expect(w.hub.y, closeTo(w.spec.hub.y + w.compression, 1e-9));
        expect(w.spec.tread, isNotEmpty, reason: reason);
      }
      // Steering turns the front wheels only, left positive.
      run(c, flat, 0.5, const CarControls(throttle: 0.5, steer: -1));
      for (final w in c.wheels) {
        if (w.spec.steers) {
          expect(w.steer, greaterThan(0.02), reason: reason);
        } else {
          expect(w.steer, 0, reason: reason);
        }
      }
      // In the air: no contact, no load, hanging at full drop.
      c.place(const Vec3(0, 3, 0), 0);
      c.step(dt, flat);
      for (final w in c.wheels) {
        expect(w.contact, isFalse);
        expect(w.load, 0);
        expect(w.travel, -1);
        expect(w.surface, isNull);
      }
      expect(c.airborne, isTrue);
    }
  });

  test('the cars really differ from each other', () {
    // What each car does with the same driving: how fast it gets to
    // 100, its top speed, how far it takes to stop, how hard it
    // corners, how much it leans there and whether its front or its
    // rear slides wider.
    final rows = <String, List<double>>{};
    for (final spec in cars) {
      final c = parked(spec, flat);
      c.controls = const CarControls(throttle: 1);
      var to100 = 0.0;
      var spunFront = false, spunRear = false;
      for (var i = 0; i < 40 * 120; i++) {
        c.step(dt, flat);
        if (c.speedKmh < 100) to100 = i * dt;
        for (final w in c.wheels) {
          if (w.slip == WheelSlip.spinning) {
            if (w.spec.front) {
              spunFront = true;
            } else {
              spunRear = true;
            }
          }
        }
      }
      final top = c.speedKmh;
      // Stopping from 100 km/h.
      run(c, flat, 0.5, CarControls.none);
      c.velocity = c.forward * (100 / 3.6);
      final from = c.origin;
      c.controls = const CarControls(brake: 1);
      for (var i = 0; i < 1200 && c.speed > 0.3; i++) {
        c.step(dt, flat);
      }
      final stop = c.origin.distanceTo(from);
      // The same corner for all: 80 km/h, half stick.
      final k = parked(spec, flat);
      run(k, flat, 2, const CarControls(throttle: 1));
      while (k.speedKmh < 80) {
        k.step(dt, flat);
      }
      var lean = 0.0, g = 0.0, frontSlip = 0.0, rearSlip = 0.0;
      k.controls = const CarControls(throttle: 0.5, steer: 1);
      const n = 3 * 120;
      for (var i = 0; i < n; i++) {
        final before = k.velocity;
        k.step(dt, flat);
        if (i < 120) continue;
        lean += leanOf(k).abs() / (n - 120);
        g += (k.velocity - before).length / dt / tuning.gravity / (n - 120);
        for (final w in k.wheels) {
          final slip = w.slipLat.abs() / 2 / (n - 120);
          if (w.spec.front) {
            frontSlip += slip;
          } else {
            rearSlip += slip;
          }
        }
      }
      // Flat out round a slow corner (from 45 km/h, full stick, 4 s):
      // how far the tail is out by the end, degrees. Rear drive
      // pushes the tail out on the power; front drive pulls straight.
      final p = parked(spec, flat);
      run(p, flat, 1, const CarControls(throttle: 1));
      while (p.speedKmh < 45) {
        p.step(dt, flat);
      }
      run(p, flat, 3.5, const CarControls(throttle: 1, steer: 1));
      var tailOut = 0.0;
      p.controls = const CarControls(throttle: 1, steer: 1);
      for (var i = 0; i < 60; i++) {
        p.step(dt, flat);
        tailOut += p.slideAngle * deg / 60;
      }
      // Flat out from a standstill with the stick over, 2.5 s: how far
      // round it has turned, degrees. Spinning front wheels push on;
      // spinning rear wheels bring the tail round.
      final l = parked(spec, flat);
      var launchTurn = 0.0;
      l.controls = const CarControls(throttle: 1, steer: 1);
      for (var i = 0; i < 300; i++) {
        l.step(dt, flat);
        launchTurn -= l.angularVelocity.y * dt * deg;
      }
      rows[spec.body] = [
        to100,
        top,
        stop,
        g,
        lean,
        frontSlip - rearSlip,
        tailOut,
        launchTurn,
      ];
      // ignore: avoid_print
      print(
        '${spec.body.padRight(14)} ${spec.layout.padRight(3)} '
        '${spec.massKg.round()} kg front ${(spec.frontShare * 100).round()}%'
        ' | 0-100 ${to100.toStringAsFixed(1)} s, top '
        '${top.toStringAsFixed(0)} km/h, from 100 stops in '
        '${stop.toStringAsFixed(0)} m, corners at ${g.toStringAsFixed(2)} g '
        'leaning ${lean.toStringAsFixed(1)} deg, front-rear slip '
        '${(frontSlip - rearSlip).toStringAsFixed(2)} m/s, tail out on the '
        'power ${tailOut.toStringAsFixed(1)} deg, turns '
        '${launchTurn.toStringAsFixed(0)} deg off the line, wheelspin '
        '${spunFront ? 'front' : ''}${spunRear ? 'rear' : ''}'
        '${spunFront || spunRear ? '' : 'none'}',
      );
      // Only the wheels the export says are driven can spin.
      if (spec.drivenWheels == 'front') expect(spunRear, isFalse);
      if (spec.drivenWheels == 'rear') expect(spunFront, isFalse);
    }
    // Cars drive apart from each other: a pair counts as apart when at
    // least two of the eight measures differ by a margin that can be
    // felt. Two pairs are near twins in their exports (the same engine
    // and layout, 15 kg apart, the same balance within a point), so
    // they are near twins on the road too: named here, and still not
    // the same.
    const feel = [0.3, 4.0, 1.5, 0.03, 0.6, 0.08, 4.0, 6.0];
    const twins = {'keiTruck/keiVan', 'roadster/gullwingCoupe'};
    final ids = rows.keys.toList();
    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        final a = rows[ids[i]]!, b = rows[ids[j]]!;
        var apart = 0;
        var same = true;
        for (var k = 0; k < feel.length; k++) {
          if ((a[k] - b[k]).abs() >= feel[k]) apart++;
          if ((a[k] - b[k]).abs() > 1e-6) same = false;
        }
        final pair = '${ids[i]}/${ids[j]}';
        expect(same, isFalse, reason: pair);
        if (!twins.contains(pair)) {
          expect(apart, greaterThanOrEqualTo(2), reason: pair);
        }
      }
    }
    // And they differ the way their numbers say they should.
    final roadster = rows['roadster']!, van = rows['keiVan']!;
    final hatch = rows['hotHatch']!, retro = rows['retroCoupe']!;
    expect(roadster[0], lessThan(van[0] - 1), reason: 'lighter: quicker');
    expect(roadster[1], greaterThan(van[1] + 10), reason: 'lower: faster');
    expect(van[4], greaterThan(roadster[4] + 1), reason: 'taller: leans more');
    expect(
      hatch[5],
      greaterThan(retro[5]),
      reason: 'nose-heavy pushes wide, tail-heavy swings its tail',
    );
  });

  test('a wall stops a car at any speed and lets it slide along', () {
    // A wall along X at z = 30, a wall along Z at x = 12.
    final walled = FlatGround(
      walls: [
        [-500, 30, 500, 30],
      ],
    );
    final beside = FlatGround(
      walls: [
        [12, -5000, 12, 5000],
      ],
    );
    for (final spec in cars) {
      final reason = spec.id;
      final half = spec.length / 2;
      for (final speed in [10.0, 45.0, 120.0]) {
        // Head on.
        final c = parked(spec, walled);
        c.velocity = Vec3(0, 0, speed);
        var hit = 0.0;
        c.controls = const CarControls(throttle: 1);
        for (var i = 0; i < 240; i++) {
          c.step(dt, walled);
          for (final k in c.impacts) {
            if (k.kind != null) hit = math.max(hit, k.speed);
          }
          expect(c.origin.z, lessThan(30 - half + 0.3), reason: reason);
        }
        expect(hit, greaterThan(speed * 0.8), reason: reason);
        expect(c.up.y, greaterThan(0.9), reason: reason);
        // A glancing blow at 15 degrees: it slides along the wall,
        // straightens and keeps most of its speed.
        final s = parked(spec, beside, yaw: 15 / deg);
        s.velocity = s.forward * speed;
        s.controls = const CarControls(throttle: 0.5);
        var touched = -1;
        var before = 0.0;
        for (var i = 0; i < 1200 && (touched < 0 || i < touched + 120); i++) {
          final v = s.velocity.length;
          s.step(dt, beside);
          if (touched < 0 && s.impacts.any((k) => k.kind != null)) {
            touched = i;
            before = v;
          }
          expect(
            s.origin.x,
            lessThan(12 - spec.width / 2 + 0.3),
            reason: reason,
          );
        }
        expect(touched, greaterThan(0), reason: reason);
        if (speed < 100) {
          // It glances off: most of its speed kept, still going the
          // way it was, turned off the wall and not spun round.
          expect(s.velocity.length, greaterThan(before * 0.85), reason: reason);
          expect(s.velocity.z, greaterThan(before * 0.8), reason: reason);
          expect(s.yaw * deg, inInclusiveRange(-40, 8), reason: reason);
        }
        expect(s.up.y, greaterThan(0.9), reason: reason);
      }
    }
  });

  test('the same drive twice is the same, step for step', () {
    List<double> drive(int chunk) {
      final sim = DrivingSim(flat);
      final a = sim.addCar(cars[0])..placeOn(flat, 0, 0, 0);
      final b = sim.addCar(cars[4])..placeOn(flat, 6, 0, 0.3);
      // 6 seconds of driving, fed to the clock in pieces of [chunk]
      // steps (a frame rate): the pieces must not matter.
      var step = 0;
      while (step < 720) {
        for (final c in [a, b]) {
          c.controls = CarControls(
            throttle: step < 500 ? 1 : 0,
            steer: math.sin(step / 37),
            handbrake: step > 300 && step < 340 ? 1 : 0,
            brake: step > 600 ? 1 : 0,
          );
        }
        // (The controls change every step, so run one step at a time
        // within the piece.)
        final ran = sim.advance(dt * 1.0000001);
        expect(ran, 1);
        step++;
        if (step % chunk == 0) expect(sim.alpha, lessThan(0.01));
      }
      expect(sim.tick, 720);
      return [
        for (final c in [a, b]) ...[
          c.position.x,
          c.position.y,
          c.position.z,
          c.orientation.w,
          c.orientation.y,
          c.velocity.x,
          c.velocity.z,
          c.wheels[0].rotation,
        ],
      ];
    }

    final one = drive(1), two = drive(7);
    expect(two, one); // exactly, bit for bit
    expect(one.every((v) => v.isFinite), isTrue);
    expect(one[2].abs(), greaterThan(5));
  });

  test('the clock runs fixed steps whatever the frame rate', () {
    final sim = DrivingSim(flat);
    final c = sim.addCar(cars.first)..placeOn(flat, 0, 0, 0);
    c.controls = const CarControls(throttle: 1);
    // A 60 Hz frame is two steps; a 144 Hz frame is one or none.
    expect(sim.advance(1 / 60 + 1e-9), 2);
    var ran = 0;
    for (var i = 0; i < 144; i++) {
      ran += sim.advance(1 / 144);
    }
    expect(ran, inInclusiveRange(119, 121));
    expect(sim.alpha, inInclusiveRange(0, 1));
    // A long stall runs a few steps and drops the rest.
    expect(sim.advance(3), tuning.maxStepsPerAdvance);
    expect(sim.advance(0), 0);
    // Drawing between two steps is between them.
    final (at, _) = c.drawn(0.5);
    final (now, _) = c.drawn(1);
    final (was, _) = c.drawn(0);
    expect(now.distanceTo(c.origin), lessThan(1e-9));
    expect(at.z, inInclusiveRange(was.z, now.z));
  });
}
