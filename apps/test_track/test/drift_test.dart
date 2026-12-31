// The kart drift (KartTuning), on all nine cars: how it starts, how the stick shapes it,
// what it gives back, how the cars differ, and how it goes on the real
// roads. The sticks here move as a thumb moves one.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/drift.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';

import 'support/driver.dart';
import 'support/exports.dart';

const tuning = KartTuning();
final dt = tuning.step;
const deg = 180 / math.pi;

/// A car on [ground] and the thumb that drives it.
class Drive {
  Drive(CarSpec spec, double kmh, {DriveGround? on})
    : ground = on ?? FlatGround(),
      car = CarBody(spec, tuning: tuning) {
    car.placeOn(ground, 0, 0, 0);
    for (var i = 0; i < 120; i++) {
      car.step(dt, ground);
    }
    car.velocity = car.forward * (kmh / 3.6);
  }

  final DriveGround ground;
  final CarBody car;
  double stick = 0;

  /// [seconds] with the stick on its way to [steer] (a sixth of a second
  /// from the middle to the end); [each] step.
  void go(
    double seconds,
    double steer, {
    double gas = 1,
    double brake = 0,
    bool button = false,
    void Function()? each,
  }) {
    for (var i = 0; i < (seconds / dt).round(); i++) {
      stick += (steer - stick).clamp(-6 * dt, 6 * dt);
      car.controls = CarControls(
        steer: stick,
        throttle: gas,
        brake: brake,
        handbrake: button ? 1 : 0,
      );
      car.step(dt, ground);
      each?.call();
    }
  }

  double get angle => car.slideAngle * deg;
  double get kmh => car.velocity.length * 3.6;
  double get heading => math.atan2(car.velocity.x, car.velocity.z);

  /// The radius of its path over the next half a second.
  double radius(double steer, {bool button = true}) {
    var turned = 0.0, far = 0.0, last = heading;
    go(
      0.5,
      steer,
      button: button,
      each: () {
        turned += wrapAngle(heading - last);
        far += car.velocity.length * dt;
        last = heading;
      },
    );
    return far / math.max(turned.abs(), 1e-6);
  }
}

void main() {
  late List<CarSpec> cars;
  setUpAll(() => cars = allCars());

  test('gripping: the gas flat down, any corner, any flick: no drift', () {
    for (final spec in cars) {
      for (final kmh in [30.0, 60.0, 90.0, 120.0]) {
        for (final steer in [0.25, 0.6, 1.0]) {
          final d = Drive(spec, kmh);
          var most = 0.0;
          void look() {
            most = math.max(most, d.angle.abs());
            expect(
              d.car.drift.sliding,
              isFalse,
              reason: '${spec.id} $kmh km/h, stick $steer',
            );
          }

          d
            ..go(2, steer, each: look)
            // Flicks, one side to the other.
            ..go(0.25, -steer, each: look)
            ..go(0.25, steer, each: look)
            ..go(0.2, 0, each: look)
            ..go(0.15, -steer, each: look)
            ..go(1, 0, each: look);
          expect(most, lessThan(10), reason: '${spec.id} $kmh $steer');
          expect(d.angle.abs(), lessThan(1), reason: spec.id);
        }
      }
    }
  });

  test('the button starts a drift the way it is steered, and it stays '
      'that way', () {
    for (final spec in cars) {
      for (final side in [1, -1]) {
        final d = Drive(spec, 60)..go(0.3, side * 0.6);
        var least = 99.0;
        d.go(0.8, side * 0.6, button: true);
        void look() {
          expect(d.car.drift.side, side, reason: spec.id);
          expect(d.car.drift.mode, DriftMode.button, reason: spec.id);
          least = math.min(least, d.angle * side);
        }

        // Whatever the stick does after that: all the way over and back.
        d
          ..go(0.8, side * 1, button: true, each: look)
          ..go(1.2, side * -1, button: true, each: look)
          ..go(0.6, 0, button: true, each: look)
          ..go(0.2, side * -1, button: true, each: look)
          ..go(0.5, side * 1, button: true, each: look);
        expect(least, greaterThan(6), reason: spec.id);
      }
      // Slow, or with the stick straight, it is a handbrake.
      final slow = Drive(spec, 20)..go(0.5, 1, gas: 0, button: true);
      expect(slow.car.drift.sliding, isFalse);
      final straight = Drive(spec, 60)..go(1.5, 0, gas: 0, button: true);
      expect(straight.car.drift.sliding, isFalse);
      expect(straight.kmh, lessThan(45), reason: spec.id);
      expect(straight.angle.abs(), lessThan(2), reason: spec.id);
    }
  });

  test('a thumb still on its way over: the drift goes where it ends', () {
    for (final spec in cars) {
      final d = Drive(spec, 60)..go(0.5, -0.6);
      // The button and the stick at the same moment.
      d.go(0.8, 0.8, button: true);
      expect(d.car.drift.side, 1, reason: spec.id);
      expect(d.angle, greaterThan(10), reason: spec.id);
    }
  });

  test('into the turn tightens it, away widens it, let go is between', () {
    for (final spec in cars) {
      final at = <double, (double, double)>{};
      for (final s in [-1.0, -0.5, 0.0, 0.5, 1.0]) {
        final d = Drive(spec, 60)
          ..go(0.4, 0.8, button: true)
          ..go(1.4, s, button: true);
        at[s] = (d.angle, d.radius(s));
      }
      final order = at.keys.toList();
      for (var i = 1; i < order.length; i++) {
        // Half a stick more: a deeper angle and a tighter line.
        expect(at[order[i]]!.$1, greaterThan(at[order[i - 1]]!.$1 + 2));
        expect(at[order[i]]!.$2, lessThan(at[order[i - 1]]!.$2 * 0.95));
      }
      final wide = at[-1.0]!, middle = at[0.0]!, tight = at[1.0]!;
      expect(wide.$2, greaterThan(middle.$2 * 1.4), reason: spec.id);
      expect(tight.$2, lessThan(middle.$2 * 0.8), reason: spec.id);
      expect(wide.$1, inInclusiveRange(7, 22), reason: spec.id);
      expect(tight.$1, inInclusiveRange(24, 48), reason: spec.id);
      // ignore: avoid_print
      print(
        '${spec.body.padRight(14)} wide ${wide.$1.round()} deg '
        '${wide.$2.round()} m, middle ${middle.$1.round()} deg '
        '${middle.$2.round()} m, tight ${tight.$1.round()} deg '
        '${tight.$2.round()} m',
      );
    }
  });

  test('held round a full circle, linked into the next corner, ended '
      'straight', () {
    for (final spec in cars) {
      final d = Drive(spec, 55)..go(0.6, 0.8, button: true);
      // Right round, with a middling stick and enough gas to hold it.
      var turned = 0.0, last = d.heading, time = 0.0;
      while (turned > -2 * math.pi && time < 20) {
        time += dt;
        d.go(
          dt,
          0.5,
          gas: d.kmh < 50 ? 1 : 0.5,
          button: true,
          each: () {
            turned += wrapAngle(d.heading - last);
            last = d.heading;
          },
        );
        expect(d.car.drift.mode, DriftMode.button, reason: spec.id);
        expect(d.angle, inInclusiveRange(10, 50), reason: spec.id);
      }
      expect(time, lessThan(18), reason: spec.id);
      expect(d.kmh, greaterThan(40), reason: spec.id);
      // Let go, over to the other side, and in again.
      d
        ..go(0.3, -0.8)
        ..go(1.2, -0.7, button: true);
      expect(d.car.drift.side, -1, reason: spec.id);
      expect(d.angle, lessThan(-12), reason: spec.id);
      // And out: straight, soon, without swinging the other way.
      var back = 0.0, straight = -1.0, swing = 0.0;
      d.go(
        1.5,
        0,
        each: () {
          back += dt;
          swing = math.max(swing, d.angle);
          if (straight < 0 && d.angle.abs() < 3) straight = back;
        },
      );
      expect(straight, inInclusiveRange(0, 0.8), reason: spec.id);
      expect(swing, lessThan(4), reason: spec.id);
      expect(d.angle.abs(), lessThan(1), reason: spec.id);
      expect(d.car.angularVelocity.length, lessThan(0.08), reason: spec.id);
    }
  });

  test('without the button: lift or brake in a hard turn at speed and the '
      'tail steps out; in a gentle one, or slowly, it does not', () {
    for (final spec in cars) {
      double most(
        double kmh,
        double steer, {
        double gas = 0,
        double brake = 0,
        double before = 1,
      }) {
        final d = Drive(spec, kmh)..go(0.8, steer, gas: before);
        expect(d.car.drift.sliding, isFalse, reason: spec.id);
        var out = 0.0;
        d.go(
          0.6,
          steer,
          gas: gas,
          brake: brake,
          each: () {
            if (d.car.drift.sliding) out = math.max(out, d.angle);
          },
        );
        return out;
      }

      final steady = spec.drivenWheels == 'all';
      expect(most(80, 1), greaterThan(steady ? 6 : 11), reason: spec.id);
      expect(most(80, 1, brake: 0.5), greaterThan(steady ? 6 : 11));
      expect(most(80, 0.35), 0, reason: '${spec.id}: a gentle turn');
      expect(most(80, 0.35, brake: 0.5), 0, reason: spec.id);
      expect(most(80, 0), 0, reason: spec.id);
      expect(most(26, 1, before: 0.3), 0, reason: '${spec.id}: slowly');
      expect(most(80, 1, gas: 1), 0, reason: '${spec.id}: on the gas');
    }
  });

  test('the gas balances a tail that stepped out; none lets it back; too '
      'much loses it', () {
    for (final spec in cars) {
      (double, bool) after(double gas, double steer) {
        final d = Drive(spec, 85)
          ..go(0.8, 1)
          ..go(0.35, 1, gas: 0);
        expect(d.car.drift.mode, DriftMode.slide, reason: spec.id);
        var spun = false;
        d.go(
          2.6,
          steer,
          gas: gas,
          each: () => spun |= d.car.drift.mode == DriftMode.spin,
        );
        return (d.angle.abs(), spun);
      }

      final steady = spec.drivenWheels == 'all';
      final (held, spun) = after(0.5, 0.8);
      expect(held, greaterThan(steady ? 6 : 10), reason: spec.id);
      expect(spun, isFalse, reason: spec.id);
      final (none, _) = after(0, 0.8);
      expect(none, lessThan(5), reason: spec.id);
      // Flat down with the stick still in: a rear-driven car goes round,
      // a front-driven one pulls straight, a 4x4 holds on.
      final (much, lost) = after(1, 1);
      expect(lost, spec.drivenWheels == 'rear', reason: spec.id);
      if (spec.drivenWheels == 'front') expect(much, lessThan(5));
      if (steady) expect(much, lessThan(15));
      // Steered against, it is caught.
      final (caught, gone) = after(1, -0.6);
      expect(caught, lessThan(5), reason: spec.id);
      expect(gone, isFalse, reason: spec.id);
    }
  });

  test('the push out of a drift grows with it, has a top, and is nothing '
      'after a tiny drift, a wall or a spin', () {
    for (final spec in cars) {
      /// What a drift of [seconds] gives: km/h more, a second after, than
      /// the same car let go with nothing built.
      double push(double seconds, double steer) {
        double after({required bool with_}) {
          final d = Drive(spec, 60)..go(0.2, 1, button: true);
          d.go(seconds - 0.2, steer, button: true);
          final v = d.kmh;
          d.go(dt, 0, gas: 0);
          if (!with_) d.car.drift.pushLeft = 0;
          d.go(1, 0, gas: 0);
          return d.kmh - v;
        }

        return after(with_: true) - after(with_: false);
      }

      final short = push(1.6, 0), longer = push(2.6, 0), long = push(4, 0);
      final deep = push(1.6, 1), top = push(9, 1);
      expect(push(0.4, 0), 0, reason: spec.id);
      expect(short, greaterThan(1), reason: spec.id);
      expect(longer, greaterThan(short + 1.5), reason: spec.id);
      expect(deep, greaterThan(short + 0.4), reason: '${spec.id}: deeper');
      // The top: twice as long gives no more, and it is a push, not a
      // rocket.
      expect(top, closeTo(long, 1), reason: spec.id);
      expect(top, inInclusiveRange(6, 13), reason: spec.id);
      // ignore: avoid_print
      print(
        '${spec.body.padRight(14)} push: 1.6 s ${short.toStringAsFixed(1)}, '
        '2.6 s ${longer.toStringAsFixed(1)}, 1.6 s deep '
        '${deep.toStringAsFixed(1)}, top ${top.toStringAsFixed(1)} km/h',
      );

      // Into a wall: it is over, with nothing for it, and does not start
      // again until the button is let go.
      final wall = FlatGround(
        walls: [
          [-34, -500, -34, 500],
        ],
      );
      final d = Drive(spec, 60, on: wall)..go(0.3, 1, button: true);
      var hit = false;
      for (var i = 0; i < 700 && !hit; i++) {
        d.go(dt, 0, button: true);
        hit = d.car.impacts.any((k) => k.kind != null && k.speed > 2);
        if (!hit) expect(d.car.drift.mode, DriftMode.button);
      }
      expect(hit, isTrue, reason: spec.id);
      d.go(0.4, 0.8, button: true);
      expect(d.car.drift.sliding, isFalse, reason: spec.id);
      d.go(0.1, 0);
      expect(d.car.drift.push, 0, reason: spec.id);
      expect(d.car.drift.built, 0, reason: spec.id);
      // A spin gives nothing either.
      if (spec.drivenWheels == 'rear') {
        final s = Drive(spec, 85)
          ..go(0.8, 1)
          ..go(0.35, 1, gas: 0);
        for (var i = 0; i < 500; i++) {
          s.go(dt, 1);
          expect(s.car.drift.push, 0, reason: spec.id);
        }
      }
    }
  });

  test('the car leans over as the tail goes, and settles', () {
    for (final spec in cars) {
      final d = Drive(spec, 60)..go(0.4, 0);
      double lean() => math.asin(d.car.left.y) * deg;
      var peak = 0.0;
      d.go(0.8, 0.7, button: true, each: () => peak = math.min(peak, lean()));
      d.go(1.2, 0.7, button: true);
      final settled = lean();
      expect(settled, lessThan(-2), reason: spec.id); // out of the turn
      expect(peak, lessThan(settled - 0.8), reason: spec.id);
      expect(d.car.wheelsOnGround, greaterThan(2), reason: spec.id);
    }
  });

  test('each car drifts its own way', () {
    final quick = <String, double>{}, late_ = <String, double>{};
    final angle = <String, double>{}, past = <String, double>{};
    final lift = <String, double>{}, over = <String, double>{};
    final back = <String, double>{}, radius = <String, double>{};
    for (final spec in cars) {
      double to15(double from) {
        final d = Drive(spec, 60)..go(0.5, from);
        // (From when the button goes down; a flick has the stick moving
        // first, a sixteenth of a second.)
        if (from <= 0) d.go(0.06, 0.8);
        var t = 0.0, at = -1.0, most = 0.0;
        d.go(
          2,
          0.8,
          button: true,
          each: () {
            t += dt;
            most = math.max(most, d.angle);
            if (at < 0 && d.angle > 15) at = t;
          },
        );
        if (from <= 0) {
          angle[spec.body] = d.angle;
          past[spec.body] = most - d.angle;
        }
        return at;
      }

      late_[spec.body] = to15(0.8);
      quick[spec.body] = to15(0);
      final l = Drive(spec, 80)
        ..go(0.8, 1)
        ..go(0.7, 1, gas: 0);
      lift[spec.body] = l.angle;
      // Held in the middle: how wide it runs.
      final m = Drive(spec, 60)
        ..go(0.4, 0.8, button: true)
        ..go(1.4, 0, button: true);
      radius[spec.body] = m.radius(0);
      // Let go: how long to straight.
      var t = 0.0, straight = -1.0;
      m.go(
        1.5,
        0,
        each: () {
          t += dt;
          if (straight < 0 && m.angle < 3) straight = t;
        },
      );
      back[spec.body] = straight;
      // From one side to the other: 15 degrees to 15 degrees.
      final o = Drive(spec, 60)
        ..go(1.2, 0.7, button: true)
        ..go(0.12, -0.8);
      t = 0;
      var across = -1.0;
      o.go(
        2,
        -0.8,
        button: true,
        each: () {
          t += dt;
          if (across < 0 && o.angle < -15) across = t + 0.12;
        },
      );
      over[spec.body] = across;
      // ignore: avoid_print
      print(
        '${spec.body.padRight(14)} 15 deg in '
        '${quick[spec.body]!.toStringAsFixed(2)} s thrown, '
        '${late_[spec.body]!.toStringAsFixed(2)} s from a steady stick; '
        'holds ${angle[spec.body]!.round()} deg, swings '
        '${past[spec.body]!.toStringAsFixed(1)} past it; lift-off '
        '${lift[spec.body]!.round()} deg; middle line '
        '${radius[spec.body]!.round()} m; side to side '
        '${over[spec.body]!.toStringAsFixed(2)} s; straight in '
        '${back[spec.body]!.toStringAsFixed(2)} s',
      );
    }
    const heavy = ['keiTruck', 'keiVan', 'microVan'];
    const light = ['roadster', 'gullwingCoupe', 'retroCoupe'];
    for (final h in heavy) {
      for (final l in light) {
        // The truck and the vans: slower to come round, and they swing
        // past where they settle.
        expect(quick[h]!, greaterThan(quick[l]! * 1.35), reason: '$h $l');
        expect(past[h]!, greaterThan(past[l]! + 1), reason: '$h $l');
      }
    }
    // Felt, not measured: from one side to the other a light car is there
    // in half the time a heavy one takes, it is straight again sooner, and
    // the vans run wide where the Roadster does not.
    for (final h in heavy) {
      for (final l in light) {
        expect(over[h]!, greaterThan(over[l]! * 1.7), reason: '$h $l');
        expect(back[h]!, greaterThan(back[l]! * 1.5), reason: '$h $l');
      }
    }
    expect(radius['keiVan'], greaterThan(radius['roadster']! * 1.3));
    expect(radius['tallWagon'], greaterThan(radius['hotHatch']! * 1.2));
    expect(angle['gullwingCoupe'], greaterThan(angle['tallWagon']! * 1.8));
    // No two are alike: every pair is well apart in two of these at least.
    for (final a in angle.keys) {
      for (final b in angle.keys) {
        if (a.compareTo(b) >= 0) continue;
        final apart = [
          (angle[a]! - angle[b]!).abs() > 4,
          (radius[a]! / radius[b]! - 1).abs() > 0.08,
          (late_[a]! / late_[b]! - 1).abs() > 0.2,
          (over[a]! / over[b]! - 1).abs() > 0.15,
          (back[a]! / back[b]! - 1).abs() > 0.2,
          (lift[a]! - lift[b]!).abs() > 3,
        ].where((x) => x).length;
        expect(apart, greaterThanOrEqualTo(2), reason: '$a and $b');
      }
    }
    // The Hot Hatch wants a flick: thrown it comes round far sooner than
    // from a stick held still; the Roadster hardly cares.
    double wants(String b) => late_[b]! - quick[b]!;
    expect(wants('hotHatch'), greaterThan(0.2));
    expect(wants('hotHatch'), greaterThan(wants('tallWagon') + 0.05));
    expect(wants('roadster').abs(), lessThan(0.1));
    // The 4x4 is the steady one: the smallest angle but the Tall
    // Wagon's, and by far the least upset by a lift of the gas.
    for (final b in lift.keys) {
      if (b == 'kei4x4') continue;
      expect(lift['kei4x4'], lessThan(lift[b]! - 3), reason: b);
      if (b != 'tallWagon' && b != 'hotHatch') {
        expect(angle['kei4x4'], lessThan(angle[b]! - 5), reason: b);
      }
    }
    // The near twins are told apart: the Gullwing shows more angle than
    // the Roadster, the Kei Truck's empty tail goes further than the
    // van's.
    expect(angle['gullwingCoupe'], greaterThan(angle['roadster']! + 2));
    expect(angle['keiTruck'], greaterThan(angle['keiVan']! + 2));
    expect(quick['keiVan'], greaterThan(quick['keiTruck']! + 0.02));
  });

  test('on the real roads: a player drifts every bend with every car and '
      'stays on the road', () {
    for (final (id, road, kmh, room) in [
      // The road, how fast, and how far to the side of its lane's middle
      // there is road (or its kerb).
      ('town_streets', 'ring', 38.0, 2.6),
      // (Driven the other way: a street lamp stands 0.4 m past the kerb
      // on the outside of the bend this way.)
      ('road_network', 'main', 48.0, 4.8),
      ('road_network', 'hw', 66.0, 5.0),
      // (The slip road's edge wanders: its hard ground ends 2.0 to 3.1 m
      // from its middle. So the car's own middle is held to it below.)
      ('interchange', 'nb_off', 60.0, 2.6),
      // (The track's bends, each run into from a straight; its quick
      // left-right between them is steered round, not drifted.)
      ('track_circuit', '62-85', 46.0, 4.6),
      ('track_circuit', '104-126', 46.0, 4.6),
    ]) {
      final w = worldOf(id);
      final a = area(id);
      final track = a.tracks.isNotEmpty;
      final piece = track ? road.split('-').map(int.parse).toList() : [1, 0];
      final loop = !track && a.road(road)!.lanes.first.loop;
      final line = track
          ? a.tracks.first.centreLine
          : a
                .road(road)!
                .lanes
                .firstWhere((l) => road != 'main' || !l.forward)
                .points;
      for (final spec in cars) {
        final c = CarBody(spec, tuning: tuning);
        final p = line[piece[0]], q = line[piece[0] + 1];
        c.placeOn(
          w,
          p.x,
          p.z,
          math.atan2(q.x - p.x, q.z - p.z),
          below: p.y + 0.5,
        );
        for (var i = 0; i < 60; i++) {
          c.step(dt, w);
        }
        c.velocity = c.forward * (kmh / 3.6);
        final d = DriftDriver(line, loop: loop, speed: kmh / 3.6)
          ..index = piece[0];
        // (The slip road's bend, before it runs into the highway.)
        final end = road == 'nb_off'
            ? 19
            : track
            ? piece[1]
            : line.length;
        var off = 0.0, drifted = 0.0, pushes = 0, time = 0.0, deepest = 0.0;
        var pushing = false;
        var left = 0, tipped = 0, middleOff = 0;
        final under = GroundHit();
        final hits = <String>{};
        while (time < 45 &&
            !d.done &&
            d.passed < line.length &&
            (loop || d.index < end)) {
          c.controls = d.drive(c, dt);
          c.step(dt, w);
          time += dt;
          off = math.max(off, d.offLine);
          if (c.drift.sliding) {
            drifted += dt;
            deepest = math.max(deepest, c.slideAngle.abs() * deg);
          }
          if (c.drift.push > 0 && !pushing) pushes++;
          pushing = c.drift.push > 0;
          // (A tail may brush the verge; the car stays on the road.)
          final out = c.wheels.where(
            (w) => w.surface != null && w.surface!.kind != SurfaceKind.hard,
          );
          if (out.length > 2) left++;
          final o = c.origin;
          if (w.surfaceBelow(o.x, o.z, o.y + 0.6, under) &&
              under.surface.kind != SurfaceKind.hard) {
            middleOff++;
          }
          if (c.wheelsOnGround == 2) tipped++;
          for (final k in c.impacts) {
            if (k.kind != null) hits.add('${k.kind!.name} ${k.source}');
          }
          expect(c.drift.mode, isNot(DriftMode.spin), reason: '$id ${spec.id}');
        }
        // ignore: avoid_print
        print(
          '${track ? 'track $road' : road} ${spec.body.padRight(14)} '
          '${time.toStringAsFixed(1)} s, drifting '
          '${drifted.toStringAsFixed(1)} s up to ${deepest.round()} deg, '
          '$pushes pushes, at most ${off.toStringAsFixed(1)} m off the '
          'line, off the road $left steps, on two wheels '
          '${(tipped * dt).toStringAsFixed(1)} s $hits',
        );
        expect(
          drifted,
          greaterThan(road == 'nb_off' ? 0.4 : 1),
          reason: '$id ${spec.id}',
        );
        expect(off, lessThan(room), reason: '$id $road ${spec.id}');
        expect(left, 0, reason: '$id $road ${spec.id}');
        if (road == 'nb_off') {
          expect(middleOff, 0, reason: '$id $road ${spec.id}');
        }
        expect(hits, isEmpty, reason: '$id $road ${spec.id}');
      }
    }
  });
}
