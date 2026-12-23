// How fast the world reading and the driving are: the numbers a game
// with many cars (traffic, rivals, police) will lean on. Printed, with
// loose limits so a real slowdown fails.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/driving_sim.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/world.dart';

import 'support/driver.dart';
import 'support/exports.dart';

void main() {
  test('reading an area, asking the ground, asking the walls', () {
    for (final id in areaIds) {
      final bytes = exportBytes(id);
      final read = Stopwatch()..start();
      final a = Area.read(id, bytes);
      read.stop();
      final w = World.single(a);
      // Points on and beside the roads, at wheel height.
      final random = math.Random(1);
      final xs = <double>[], ys = <double>[], zs = <double>[];
      for (var i = 0; i < 4096; i++) {
        final s = a.resetSpots[random.nextInt(a.resetSpots.length)];
        xs.add(s.position.x + random.nextDouble() * 8 - 4);
        zs.add(s.position.z + random.nextDouble() * 8 - 4);
        ys.add(s.position.y + 0.4);
      }
      final hit = GroundHit();
      final wall = WallHit();
      const rounds = 250;
      var found = 0;
      // (Once round first: the timing is of warmed-up code.)
      for (var i = 0; i < 4096; i++) {
        w.surfaceBelow(xs[i], zs[i], ys[i], hit);
        w.deepestWall(
          xs[i],
          zs[i],
          xs[i],
          zs[i],
          0.85,
          ys[i],
          ys[i] + 1,
          0,
          0,
          wall,
        );
      }
      final ground = Stopwatch()..start();
      for (var r = 0; r < rounds; r++) {
        for (var i = 0; i < 4096; i++) {
          if (w.surfaceBelow(xs[i], zs[i], ys[i], hit)) found++;
        }
      }
      ground.stop();
      var touching = 0;
      final walls = Stopwatch()..start();
      for (var r = 0; r < rounds; r++) {
        for (var i = 0; i < 4096; i++) {
          if (w.deepestWall(
            xs[i] - 0.2,
            zs[i],
            xs[i],
            zs[i],
            0.85,
            ys[i],
            ys[i] + 1,
            0,
            0,
            wall,
          )) {
            touching++;
          }
        }
      }
      walls.stop();
      const asked = rounds * 4096;
      final groundNs = ground.elapsedMicroseconds * 1000 / asked;
      final wallNs = walls.elapsedMicroseconds * 1000 / asked;
      // ignore: avoid_print
      print(
        '$id: read in ${read.elapsedMilliseconds} ms '
        '(${(bytes.length / 1048576).toStringAsFixed(1)} MB file, '
        '${a.groundTriangles} ground triangles, ${a.wallPieces} wall '
        'pieces); ground ${groundNs.toStringAsFixed(0)} ns a question '
        '(${(found * 100 / asked).round()}% over ground); walls '
        '${wallNs.toStringAsFixed(0)} ns a question '
        '(${(touching * 100 / asked).round()}% touching)',
      );
      expect(read.elapsedMilliseconds, lessThan(4000));
      expect(groundNs, lessThan(3000));
      expect(wallNs, lessThan(6000));
      expect(found, greaterThan(asked ~/ 2));
    }
  });

  test('a hundred cars driving at once', () {
    const tuning = DrivingTuning();
    for (final id in ['town_streets', 'track_circuit']) {
      final a = area(id);
      final w = World.single(a);
      final sim = DrivingSim(w);
      final cars = allCars();
      final drivers = <LineDriver>[];
      // A hundred cars spread over the lanes (or round the track),
      // each following its line. (Cars do not meet each other yet, so
      // they may share a spot.)
      final lines = [
        for (final r in a.roads)
          for (final l in r.lanes) (l.points, l.loop),
        for (final t in a.tracks) (t.racingLine, true),
      ];
      for (var i = 0; i < 100; i++) {
        final (line, loop) = lines[i % lines.length];
        final at = 2 + (i * 7) % (line.length - 6);
        final c = sim.addCar(cars[i % cars.length]);
        final p = line[at], q = line[at + 1];
        expect(
          c.placeOn(
            w,
            p.x,
            p.z,
            math.atan2(q.x - p.x, q.z - p.z),
            below: p.y + 0.5,
          ),
          isTrue,
        );
        drivers.add(LineDriver(line, loop: loop, speed: 9 + i % 5)..index = at);
      }
      void second() {
        for (var k = 0; k < 120; k++) {
          for (final (i, c) in sim.cars.indexed) {
            c.controls = drivers[i].done
                ? const CarControls(brake: 1)
                : drivers[i].drive(c);
          }
          sim.step();
        }
      }

      second(); // warmed up
      const seconds = 8;
      final clock = Stopwatch()..start();
      for (var s = 0; s < seconds; s++) {
        second();
      }
      clock.stop();
      final perStep =
          clock.elapsedMicroseconds / (seconds * 120 * sim.cars.length);
      final load = clock.elapsedMicroseconds / (seconds * 1e6) * 100;
      var moving = 0;
      for (final c in sim.cars) {
        if (c.velocity.length > 2) moving++;
        expect(c.position.isFinite, isTrue);
      }
      // ignore: avoid_print
      print(
        '$id: 100 cars, ${tuning.step * 1000} ms steps: '
        '${perStep.toStringAsFixed(1)} microseconds a car a step (with its '
        'test driver), ${load.toStringAsFixed(1)}% of one core to run them '
        'in real time; $moving still on the move',
      );
      // Well inside real time on one core.
      expect(load, lessThan(60));
    }
  });
}
