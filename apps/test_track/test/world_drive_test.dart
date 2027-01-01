// The nine exported cars driving on the four exported areas: standing,
// over and under the bridge, round the track with its jump and banked
// curves, into every kind of wall at top speed, and put back on the
// road from anywhere.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/car_body.dart';
import 'package:test_track/src/sim/car_spec.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/world.dart';

import 'support/driver.dart';
import 'support/exports.dart';

const tuning = DrivingTuning();
final dt = tuning.step;
const deg = 180 / math.pi;
final hit = GroundHit();

/// Watches a drive for the two things that must never happen: the car
/// through a wall, the car through the ground. Its own check, apart
/// from the driving's: the walls are tested one by one against the
/// path of the car's middle.
class Watch {
  Watch(this.area, this.world, this.car) : _last = car.origin {
    area.forEachWall((ax, az, bx, bz, yMin, yMax, half, kind, source) {
      _walls.add([ax, az, bx, bz, yMin, yMax]);
      _kinds.add(kind);
    });
  }

  final Area area;
  final World world;
  final CarBody car;
  final _walls = <List<double>>[];
  final _kinds = <WallKind>[];
  Vec3 _last;

  /// The kinds of wall the car has touched, and the hardest hit, m/s.
  final touched = <WallKind>{};
  double hardest = 0;

  /// The deepest the car's middle has been under the ground, metres.
  double sunk = 0;

  void restart() => _last = car.origin;

  /// Call after each step. Fails the test if the car's middle went
  /// through a wall that stands at its height.
  void check(String reason) {
    final o = car.origin;
    for (final i in car.impacts) {
      if (i.kind != null) {
        touched.add(i.kind!);
        hardest = math.max(hardest, i.speed);
      }
    }
    final low = math.min(o.y, _last.y) + tuning.stepHeight + 0.02;
    // (Tumbling on its side it is lower than it stands: then what is over
    // the highest of its body's corners is passed under.)
    final top = car.setup.bodyCorners
        .map((c) => car.toWorld(c).y)
        .reduce(math.max);
    final high = math.min(math.max(o.y, _last.y) + car.spec.height, top + 0.05);
    final px = _last.x, pz = _last.z, qx = o.x, qz = o.z;
    for (var k = 0; k < _walls.length; k++) {
      final w = _walls[k];
      if (w[5] <= low || w[4] >= high) continue;
      final ex = w[2] - w[0], ez = w[3] - w[1];
      final d1 = ex * (pz - w[1]) - ez * (px - w[0]);
      final d2 = ex * (qz - w[1]) - ez * (qx - w[0]);
      if ((d1 > 0) == (d2 > 0)) continue;
      final mx = qx - px, mz = qz - pz;
      final c1 = mx * (w[1] - pz) - mz * (w[0] - px);
      final c2 = mx * (w[3] - pz) - mz * (w[2] - px);
      if ((c1 > 0) == (c2 > 0)) continue;
      fail(
        '$reason: ${car.spec.id} went through a ${_kinds[k].name} at '
        '$o (wall ${w.map((v) => v.toStringAsFixed(2)).join(', ')})',
      );
    }
    _last = o;
    // Under the ground: a surface over the car's middle that it should
    // be standing on.
    // (Hung over the area's edge, half of it over nothing, it tips and its
    // middle dips: the game puts a car back there.)
    final a = area.boundsMin, b = area.boundsMax;
    const edge = 1.5;
    final inside =
        o.x > a.x + edge &&
        o.x < b.x - edge &&
        o.z > a.z + edge &&
        o.z < b.z - edge;
    if (inside && world.surfaceBelow(o.x, o.z, o.y + 0.7, hit) && hit.y > o.y) {
      sunk = math.max(sunk, hit.y - o.y);
    }
    expect(o.isFinite, isTrue, reason: reason);
  }
}

void main() {
  late List<CarSpec> cars;
  setUpAll(() => cars = allCars());

  test('every car stands still on every road and on the track', () {
    for (final id in areaIds) {
      final a = area(id);
      final w = World.single(a);
      // One spot on each street (its middle one) and the track's first
      // grid slots.
      final spots = <(double, double, double, double)>[];
      for (final r in a.roads) {
        final mine = a.resetSpots.where((s) => s.on == r.id).toList();
        final s = mine[mine.length ~/ 2];
        spots.add((s.position.x, s.position.z, s.position.y, s.yaw));
      }
      for (final t in a.tracks) {
        for (final g in t.grid.take(4)) {
          spots.add((
            g.position.x,
            g.position.z,
            g.position.y,
            g.yawDegrees / deg,
          ));
        }
      }
      for (final (i, (x, z, y, yaw)) in spots.indexed) {
        final spec = cars[i % cars.length];
        final c = CarBody(spec);
        final reason = '$id spot $i ${spec.id}';
        expect(c.placeOn(w, x, z, yaw, below: y + 0.5), isTrue, reason: reason);
        for (var k = 0; k < 360; k++) {
          c.step(dt, w);
          expect(c.impacts, isEmpty, reason: reason);
        }
        final at = c.origin, facing = c.forward;
        var most = 0.0;
        for (var k = 0; k < 240; k++) {
          c.step(dt, w);
          most = math.max(most, c.velocity.length);
        }
        expect(c.wheelsOnGround, 4, reason: reason);
        expect(most, lessThan(2e-3), reason: reason);
        expect(c.origin.distanceTo(at), lessThan(2e-4), reason: reason);
        expect(c.forward.distanceTo(facing), lessThan(2e-4), reason: reason);
        expect(c.origin.y, closeTo(y, 0.03), reason: reason);
        expect(Vec3(x, at.y, z).distanceTo(at), lessThan(0.1), reason: reason);
        for (final wh in c.wheels) {
          expect(wh.surface!.road, isTrue, reason: reason);
          expect(wh.load / wh.staticLoad, closeTo(1, 0.12), reason: reason);
        }
      }
    }
  });

  test('every car drives over the Interchange bridge and under it', () {
    final a = area('interchange');
    final w = World.single(a);
    final cross = a.road('cross')!, hw = a.road('hw')!;
    final bridge = cross.bridges.single;
    for (final spec in cars) {
      // Over: along the crossing road's lane, up the embankment, across
      // the deck, down the other side.
      for (final lane in cross.lanes) {
        final reason = '${spec.id} over on ${lane.id}';
        final c = CarBody(spec);
        final p = lane.points[2];
        expect(
          c.placeOn(
            w,
            p.x,
            p.z,
            math.atan2(lane.directionAt(2).x, lane.directionAt(2).z),
            below: p.y + 0.5,
          ),
          isTrue,
        );
        final d = LineDriver(lane.points, speed: 13)..index = 2;
        final watch = Watch(a, w, c);
        var onDeck = 0, highest = 0.0, air = 0.0, off = 0.0;
        for (var k = 0; k < 20 * 120 && d.index < lane.points.length - 4; k++) {
          c.controls = d.drive(c);
          c.step(dt, w);
          watch.check(reason);
          air = math.max(air, c.airTime);
          off = math.max(off, d.offLine);
          final o = c.origin;
          if (o.x.abs() < 12) {
            // Over the highway: on the deck, at the deck's height, every
            // wheel on its road.
            onDeck++;
            expect(o.y, closeTo(bridge.deckLowest, 0.12), reason: reason);
            expect(c.wheelsOnGround, 4, reason: reason);
            expect(c.wheels.every((x) => x.surface!.road), isTrue);
          }
          highest = math.max(highest, o.y);
        }
        expect(
          d.index,
          greaterThanOrEqualTo(lane.points.length - 4),
          reason: reason,
        );
        expect(onDeck, greaterThan(100), reason: reason);
        expect(highest, closeTo(bridge.deckLowest, 0.2), reason: reason);
        expect(air, lessThan(0.05), reason: reason);
        expect(off, lessThan(1), reason: reason);
        expect(watch.touched, isEmpty, reason: reason);
        expect(watch.sunk, lessThan(0.2), reason: reason);
      }
      // Under: along the highway's lanes, down into the cutting, under
      // the deck, up again, at the highway's speed.
      for (final lane in hw.lanes) {
        final reason = '${spec.id} under on ${lane.id}';
        final c = CarBody(spec);
        final p = lane.points[2];
        expect(
          c.placeOn(
            w,
            p.x,
            p.z,
            math.atan2(lane.directionAt(2).x, lane.directionAt(2).z),
            below: p.y + 0.5,
          ),
          isTrue,
        );
        final d = LineDriver(lane.points, speed: 27)..index = 2;
        final watch = Watch(a, w, c);
        var under = 0, lowest = 0.0, off = 0.0;
        for (var k = 0; k < 15 * 120 && d.index < lane.points.length - 4; k++) {
          c.controls = d.drive(c);
          c.step(dt, w);
          watch.check(reason);
          off = math.max(off, d.offLine);
          final o = c.origin;
          if (o.z.abs() < 3) {
            // Under the deck: down on the highway, the deck well over
            // its roof.
            under++;
            expect(o.y, lessThan(bridge.deckLowest - 4.5), reason: reason);
            expect(c.wheelsOnGround, 4, reason: reason);
          }
          lowest = math.min(lowest, o.y);
        }
        expect(
          d.index,
          greaterThanOrEqualTo(lane.points.length - 4),
          reason: reason,
        );
        expect(under, greaterThan(10), reason: reason);
        expect(lowest, closeTo(-2.58, 0.15), reason: reason);
        expect(off, lessThan(1), reason: reason);
        expect(watch.touched, isEmpty, reason: reason);
        expect(watch.sunk, lessThan(0.2), reason: reason);
        expect(c.speed, greaterThan(15), reason: reason);
      }
    }
    // And the way between them: up a slip road from the highway to the
    // crossing road.
    final slip = a.road('nb_off')!.lanes.single;
    final c = CarBody(cars.first);
    final p = slip.points[7];
    expect(c.placeOn(w, p.x, p.z, 0, below: p.y + 0.5), isTrue);
    final d = LineDriver(slip.points, speed: 10)..index = 7;
    final watch = Watch(a, w, c);
    for (var k = 0; k < 12 * 120 && !d.done; k++) {
      c.controls = d.drive(c);
      c.step(dt, w);
      watch.check('slip road');
    }
    expect(d.done, isTrue);
    expect(c.origin.y, greaterThan(2.2));
    expect(watch.touched, isEmpty);
  });

  test('every car laps the track: banked curves, ramps and the jump', () {
    final a = area('track_circuit');
    final w = World.single(a);
    final t = a.tracks.single;
    final jump = t.ramps.firstWhere((r) => r.jump);
    final banked = [
      for (final p in t.pieces)
        if (p['bankLaid'] != 0)
          (
            (p['from']! as num).toDouble(),
            (p['to']! as num).toDouble(),
            (p['bankLaid']! as num).toDouble(),
          ),
    ];
    expect(banked, hasLength(2));
    for (final spec in cars) {
      final reason = spec.id;
      final c = CarBody(spec);
      final g = t.grid.first;
      expect(
        c.placeOn(w, g.position.x, g.position.z, g.yawDegrees / deg),
        isTrue,
      );
      final d = LineDriver(t.racingLine, loop: true, speed: 12);
      // (Start at the line's point beside the grid slot.)
      var near = double.infinity;
      for (final (i, p) in t.racingLine.indexed) {
        final dd = p.distanceTo(g.position);
        if (dd < near) {
          near = dd;
          d.index = i;
        }
      }
      final watch = Watch(a, w, c);
      final n = t.racingLine.length;
      var time = 0.0, longestAir = 0.0, airAt = 0.0, flights = 0;
      var lastAir = 0.0;
      final leans = List.filled(banked.length, 0.0);
      final onBank = List.filled(banked.length, 0);
      while (d.passed < n + 6 && time < 90) {
        c.controls = d.drive(c);
        c.step(dt, w);
        time += dt;
        watch.check(reason);
        final s = d.index / n * t.length;
        if (c.airTime > longestAir) {
          longestAir = c.airTime;
          airAt = s;
        }
        if (c.airTime == 0 && lastAir > 0.25) flights++;
        lastAir = c.airTime;
        for (final (i, (from, to, _)) in banked.indexed) {
          if (s > from + 8 && s < to - 8) {
            leans[i] = math.max(leans[i], math.asin(c.left.y.abs()) * deg);
            if (c.wheelsOnGround == 4) onBank[i]++;
          }
        }
        expect(c.up.y, greaterThan(0.75), reason: '$reason at $s m');
      }
      // ignore: avoid_print
      print(
        '${spec.body.padRight(14)} lap ${time.toStringAsFixed(1)} s, in the '
        'air ${longestAir.toStringAsFixed(2)} s from ${airAt.round()} m, '
        'leans on the banks ${leans.map((l) => l.toStringAsFixed(0)).join(' / ')} deg, '
        'deepest under the ground ${(watch.sunk * 100).round()} cm, '
        'walls touched ${watch.touched.map((k) => k.name).toList()}',
      );
      // All the way round and past the line again.
      expect(d.passed, greaterThanOrEqualTo(n + 6), reason: reason);
      expect(time, lessThan(45), reason: reason);
      // The jump: off the kicker, over the gap, down on the far side,
      // once a lap, and on its wheels after.
      expect(longestAir, inInclusiveRange(0.35, 1.6), reason: reason);
      expect(airAt, inInclusiveRange(jump.from, jump.to + 14), reason: reason);
      expect(flights, 1, reason: reason);
      // The banked curves: driven on all four wheels, leaning with the
      // banking (less what the body leans out of the curve).
      for (final (i, (_, _, bank)) in banked.indexed) {
        expect(leans[i], greaterThan(bank.abs() - 3.8), reason: reason);
        expect(onBank[i], greaterThan(40), reason: reason);
      }
      // Never through the ground (springs and the body's floor take a
      // landing), never through or into a barrier.
      expect(watch.sunk, lessThan(0.2), reason: reason);
      expect(watch.touched, isEmpty, reason: reason);
      expect(c.up.y, greaterThan(0.97), reason: reason);
    }
  });

  test('the same drive on the same road is the same, step for step', () {
    final a = area('track_circuit');
    final t = a.tracks.single;
    List<double> lap() {
      final w = World.single(a);
      final c = CarBody(cars[4]);
      final g = t.grid[1];
      c.placeOn(w, g.position.x, g.position.z, g.yawDegrees / deg);
      final d = LineDriver(t.centreLine, loop: true, speed: 15)
        ..index = t.centreLine.length - 4;
      for (var k = 0; k < 14 * 120; k++) {
        c.controls = d.drive(c);
        c.step(dt, w);
      }
      return [
        c.position.x,
        c.position.y,
        c.position.z,
        c.orientation.w,
        c.orientation.x,
        c.orientation.y,
        c.orientation.z,
        c.velocity.x,
        c.velocity.z,
        for (final wheel in c.wheels) wheel.rotation,
      ];
    }

    final one = lap();
    expect(lap(), one); // exactly
    expect(one.every((v) => v.isFinite), isTrue);
  });

  /// [spec] put at [from] and sent flat out toward [toward] at [speed]:
  /// what it touched. Fails if it went through anything.
  Watch ram(
    String id,
    CarSpec spec,
    Vec3 from,
    Vec3 toward,
    double speed,
    String reason, {
    double seconds = 2,
  }) {
    final a = area(id);
    final w = World.single(a);
    final c = CarBody(spec);
    final yaw = math.atan2(toward.x - from.x, toward.z - from.z);
    expect(
      c.placeOn(w, from.x, from.z, yaw, below: from.y + 0.6),
      isTrue,
      reason: '$reason: no ground to start from at $from',
    );
    final watch = Watch(a, w, c);
    c.velocity = c.forward * speed;
    c.controls = const CarControls(throttle: 1);
    for (var k = 0; k < seconds * 120; k++) {
      c.step(dt, w);
      watch.check('$reason at ${(speed * 3.6).round()} km/h');
    }
    return watch;
  }

  Vec3 toward(Vec3 from, Vec3 to, double metres) =>
      from + Vec3(to.x - from.x, 0, to.z - from.z).normalized() * metres;

  test('rails, barriers, parapets, piers, walls and posts stop every car '
      'at its top speed', () {
    final hits = <String, Set<WallKind>>{};
    var runs = 0;
    for (final (n, spec) in cars.indexed) {
      final top = CarBody(spec).setup.topSpeed;
      // Its top speed, and half as fast again (a boost, a downhill).
      for (final speed in [top, top * 1.5]) {
        void expectHit(
          String what,
          Watch watch,
          WallKind kind, [
          WallKind? or,
        ]) {
          final reason = '${spec.id} into $what at ${(speed * 3.6).round()}';
          expect(
            watch.touched,
            or == null ? contains(kind) : anyOf(contains(kind), contains(or)),
            reason: reason,
          );
          expect(watch.hardest, greaterThan(3), reason: reason);
          (hits[what] ??= {}).addAll(watch.touched);
          runs++;
        }

        // --- the town: guardrails, a building, a lamp post.
        final town = area('town_streets');
        for (final r in town.roads) {
          for (final rail in r.rails) {
            final at = rail.points[rail.points.length ~/ 2 + n % 5];
            // From the road's middle beside it, straight at it and at a
            // slant.
            final mid = r.centreLine.reduce(
              (x, y) => x.distanceTo(at) < y.distanceTo(at) ? x : y,
            );
            final from = toward(at, mid, 3.2);
            expectHit(
              'the ${r.id} guardrail',
              ram('town_streets', spec, from, at, speed, 'rail'),
              WallKind.rail,
            );
            final along = rail.points[rail.points.length ~/ 2 + 6];
            expectHit(
              'the ${r.id} guardrail at a slant',
              ram('town_streets', spec, from, along, speed, 'rail slant'),
              WallKind.rail,
            );
          }
        }
        final design = town.extras['design']! as Map;
        final b = (design['buildings']! as List)[n % 4] as Map;
        final bx = (b['x']! as num) * 0.5 - 50 + (b['width']! as num) * 0.25;
        final bz = (b['z']! as num) * 0.5 - 50 + (b['depth']! as num) * 0.25;
        // From the street in front of it (the east street runs along
        // z = 0 between the buildings).
        expectHit(
          'building ${b['id']}',
          ram(
            'town_streets',
            spec,
            Vec3(bx + 1.5 - n % 3, 0.02, 0.5),
            Vec3(bx, 0, bz),
            speed,
            'building',
          ),
          WallKind.building,
        );
        final post = (design['objects']! as List).cast<Map>().firstWhere(
          (o) => o['id'] == 'sfLampPost${1 + n % 6}',
        );
        final px = (post['x']! as num) * 0.5 - 50 + 0.25;
        final pz = (post['z']! as num) * 0.5 - 50 + 0.25;
        expectHit(
          'a lamp post',
          ram(
            'town_streets',
            spec,
            Vec3(px - 6, 0.02, pz > 0 ? pz - 3 : pz + 3),
            Vec3(px, 0, pz),
            speed,
            'lamp post',
          ),
          WallKind.object,
        );

        // --- the interchange: the bridge's parapets from its deck,
        // its piers from the highway under it.
        final inter = area('interchange');
        final bridge = inter.road('cross')!.bridges.single;
        for (final side in [-1.0, 1.0]) {
          final from = Vec3(-6.0 + n, bridge.deckLowest, 0.25);
          expectHit(
            'the parapet',
            ram(
              'interchange',
              spec,
              from,
              Vec3(from.x + 2, 0, side * 10),
              speed,
              'parapet',
            ),
            WallKind.bridge,
          );
        }
        final pier =
            ((bridge.raw['piers']! as List)[n % 4] as Map)['position'] as List;
        final pierAt = Vec3(
          (pier[0] as num).toDouble(),
          (pier[1] as num).toDouble(),
          (pier[2] as num).toDouble(),
        );
        final lane = inter.road('hw')!.lanes[pierAt.x < 0 ? 1 : 3];
        final start = lane.points.firstWhere(
          (p) => (p.z - pierAt.z).abs() > 9 && (p.z - pierAt.z).abs() < 13,
        );
        // (The piers stand up the cutting's bank, beside the faces
        // where the embankment ends: it meets one or the other.)
        expectHit(
          'a pier',
          ram('interchange', spec, start, pierAt, speed, 'pier'),
          WallKind.bridge,
          WallKind.ground,
        );

        // --- the track: every kind of barrier, and the gantry.
        final track = area('track_circuit').tracks.single;
        final done = <String>{};
        for (final bar in track.barriers) {
          if (!bar.solid || !done.add('${bar.style}${bar.left}')) continue;
          final at =
              bar.points[(bar.points.length ~/ 2 + n) % bar.points.length];
          final mid = track.centreLine.reduce(
            (x, y) => x.distanceTo(at) < y.distanceTo(at) ? x : y,
          );
          expectHit(
            'the ${bar.style} barrier',
            ram(
              'track_circuit',
              spec,
              toward(at, mid, 3.4),
              at,
              speed,
              bar.style,
            ),
            bar.style == 'guardrail' ? WallKind.rail : WallKind.barrier,
          );
        }
        final leg =
            ((track.raw['start']! as Map)['gantry'] as Map)['legs'][n % 2]
                as List;
        final legAt = Vec3(
          (leg[0] as num).toDouble(),
          (leg[1] as num).toDouble(),
          (leg[2] as num).toDouble(),
        );
        // (The legs stand outside the barriers: from the grass, on the
        // side where no yard light is in the way.)
        final outside = Vec3(
          legAt.x + (legAt.x < -33.75 ? -4 : 4),
          0,
          legAt.z - 5,
        );
        expectHit(
          'a gantry leg',
          ram('track_circuit', spec, outside, legAt, speed, 'gantry'),
          WallKind.gantry,
        );
      }
    }
    // ignore: avoid_print
    print(
      '$runs rams: ${hits.entries.map((e) => '${e.key} (${e.value.map((k) => k.name).join('/')})').join(', ')}',
    );
    expect(hits.keys, hasLength(greaterThan(12)));
    expect(hits['a pier'], contains(WallKind.bridge));
  });

  test('driven wild from anywhere, nothing goes through a wall or the '
      'ground', () {
    final random = math.Random(20261223);
    var launches = 0, touches = 0, flown = 0;
    for (final id in areaIds) {
      final a = area(id);
      final w = World.single(a);
      for (var n = 0; n < 54; n++) {
        final spec = cars[n % cars.length];
        final spot = a.resetSpots[random.nextInt(a.resetSpots.length)];
        final c = CarBody(spec);
        final yaw = random.nextDouble() * 2 * math.pi;
        expect(
          c.placeOn(
            w,
            spot.position.x,
            spot.position.z,
            yaw,
            below: spot.position.y + 0.5,
          ),
          isTrue,
        );
        final speed = c.setup.topSpeed * (0.4 + random.nextDouble());
        c.velocity = c.forward * speed;
        final watch = Watch(a, w, c);
        var steer = 0.0, hand = 0.0, throttle = 1.0;
        final reason = '$id launch $n';
        for (var k = 0; k < 5 * 120; k++) {
          if (k % 40 == 0) {
            steer = random.nextDouble() * 2 - 1;
            hand = random.nextInt(5) == 0 ? 1 : 0;
            throttle = random.nextInt(4) == 0 ? 0 : 1;
          }
          c.controls = CarControls(
            throttle: throttle,
            steer: steer,
            handbrake: hand,
            brake: throttle == 0 && random.nextBool() ? 1 : 0,
          );
          c.step(dt, w);
          watch.check(reason);
          if (c.airTime > 0.5) flown++;
        }
        // Wherever it ended up (in a field, against a wall, on its
        // roof, off the edge of the area) it never sank into the
        // ground it was over.
        expect(watch.sunk, lessThan(0.45), reason: reason);
        launches++;
        if (watch.touched.isNotEmpty) touches++;
      }
    }
    // ignore: avoid_print
    print('$launches launches, $touches met a wall, $flown steps in the air');
    expect(touches, greaterThan(30));
  });

  test('one button puts any car back on a road, from anywhere', () {
    final random = math.Random(7);
    for (final id in areaIds) {
      final a = area(id);
      final w = World.single(a);
      for (var n = 0; n < 45; n++) {
        final spec = cars[n % cars.length];
        // Anywhere: in the fields, in a building, under the bridge,
        // high in the air, under the ground, off the area's edge.
        final lost = Vec3(
          random.nextDouble() * 140 - 70,
          random.nextDouble() * 25 - 10,
          random.nextDouble() * 140 - 70,
        );
        final facingYaw = random.nextDouble() * 2 * math.pi;
        final facing = Vec3(math.sin(facingYaw), 0, math.cos(facingYaw));
        final spot = w.resetSpot(lost, facing: facing)!;
        final reason = '$id from $lost to ${spot.spot.on}';
        final c = CarBody(spec);
        expect(
          c.placeOn(
            w,
            spot.position.x,
            spot.position.z,
            spot.yaw,
            below: spot.position.y + 0.5,
          ),
          isTrue,
          reason: reason,
        );
        final watch = Watch(a, w, c);
        for (var k = 0; k < 300; k++) {
          c.step(dt, w);
          watch.check(reason);
        }
        // On its wheels on the road, upright, touching nothing, still.
        expect(c.wheelsOnGround, 4, reason: reason);
        for (final wheel in c.wheels) {
          expect(wheel.surface!.road, isTrue, reason: reason);
          expect(wheel.surface!.kind, SurfaceKind.hard, reason: reason);
        }
        expect(c.up.y, greaterThan(0.96), reason: reason);
        expect(watch.touched, isEmpty, reason: reason);
        expect(c.velocity.length, lessThan(0.01), reason: reason);
        expect(
          c.origin.distanceTo(spot.position),
          lessThan(0.15),
          reason: reason,
        );
        // Facing the way that road's traffic drives.
        expect(c.forward.dot(spot.forward), greaterThan(0.97), reason: reason);
        // And it can drive off.
        c.controls = const CarControls(throttle: 1);
        for (var k = 0; k < 120; k++) {
          c.step(dt, w);
          watch.check(reason);
        }
        expect(c.speed, greaterThan(3), reason: reason);
        expect(watch.touched, isEmpty, reason: reason);
      }
    }
    // Under the bridge it goes back to the highway, on the deck to the
    // crossing road; and to the side of the road going its way.
    final w = worldOf('interchange');
    final under = w.resetSpot(const Vec3(-4, -2.4, 0.5), facing: Vec3.unitZ)!;
    expect(under.spot.on, 'hw');
    expect(under.position.y, lessThan(-2));
    expect(under.forward.z, greaterThan(0.9));
    // (Facing the wrong way on a divided road it is turned to go with
    // its own side's traffic, not carried over the median.)
    final wrong = w.resetSpot(const Vec3(-4, -2.4, 0.5), facing: -Vec3.unitZ)!;
    expect(wrong.spot.on, 'hw');
    expect(wrong.forward.z, greaterThan(0.9));
    final back = w.resetSpot(const Vec3(4, -2.4, 0.5), facing: -Vec3.unitZ)!;
    expect(back.forward.z, lessThan(-0.9));
    final over = w.resetSpot(const Vec3(-4, 2.6, 0.5), facing: Vec3.unitX)!;
    expect(over.spot.on, 'cross');
    expect(over.position.y, greaterThan(2.3));
    expect(over.forward.x, greaterThan(0.9));
    // (On a two-lane road it is the lane going its way.)
    final west = w.resetSpot(const Vec3(-4, 2.6, 0.5), facing: -Vec3.unitX)!;
    expect(west.spot.on, 'cross');
    expect(west.forward.x, lessThan(-0.9));
    // On the track it is the track's own respawn.
    final t = worldOf('track_circuit');
    final spot = t.resetSpot(const Vec3(30, 0, -14))!;
    expect(spot.spot.track, isTrue);
    expect(spot.position.distanceTo(const Vec3(30, 0, -14)), lessThan(8));
  });
}
