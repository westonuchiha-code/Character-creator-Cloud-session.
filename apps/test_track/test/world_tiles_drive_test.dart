// Driving over the big world's tiles (the real stand-in files): the
// ground, the walls, the surfaces and the safe spots across tile edges,
// with the car and the physics exactly as in a single area.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/sim/car_setup.dart';
import 'package:test_track/src/sim/controls.dart';
import 'package:test_track/src/sim/driving_sim.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/tuning.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/roads.dart';
import 'package:test_track/src/world/tiled/tiled_world.dart';

import 'support/driver.dart';
import 'support/exports.dart';
import 'support/standin.dart';

/// A lane that runs on into another lane over a tile's edge.
typedef _Join = ({Lane from, Lane to, Vec3 at});

void main() {
  late WorldMap map;
  late TiledWorld world;
  late List<Road> roads;
  late List<_Join> joins;
  final hit = GroundHit();

  setUpAll(() async {
    map = await standinMap();
    world = await standinGround();
    roads = readRoads({'roads': map.roads});
    final lanes = [for (final r in roads) ...r.lanes];
    joins = [
      for (final a in lanes)
        for (final b in lanes)
          if (!identical(a, b) &&
              a.points.last.distanceTo(b.points.first) < 0.6 &&
              map.tileAt(
                    map.columnOf(a.points[a.points.length - 3].x),
                    map.rowOf(a.points[a.points.length - 3].z),
                  ) !=
                  map.tileAt(
                    map.columnOf(b.points[2].x),
                    map.rowOf(b.points[2].z),
                  ))
            (from: a, to: b, at: a.points.last),
    ];
  });

  test('lanes run on from tile to tile all over the world', () {
    // ignore: avoid_print
    print('${joins.length} lanes cross a tile edge into the next lane');
    expect(joins.length, greaterThanOrEqualTo(40));
    // Both ways over every joined edge.
    final edges = <String>{};
    for (final j in joins) {
      final a = j.from.points[j.from.points.length - 3], b = j.to.points[2];
      edges.add(
        '${map.columnOf(a.x)}_${map.rowOf(a.z)}>'
        '${map.columnOf(b.x)}_${map.rowOf(b.z)}',
      );
    }
    for (final e in edges) {
      final parts = e.split('>');
      expect(edges, contains('${parts[1]}>${parts[0]}'), reason: e);
    }
    // ignore: avoid_print
    print('${edges.length ~/ 2} tile edges have a road across them');
  });

  test('every tile edge a lane crosses drives over without a bump, a gap '
      'or a wall, at town speed and flat out', () {
    const tuning = DrivingTuning();
    final spec = car('car_hotHatch');
    final top = CarSetup(spec, tuning).topSpeed;
    var worstStep = 0.0, worstFall = 0.0;
    var crests = 0;
    for (final fast in [false, true]) {
      for (final j in joins) {
        // The last 30 m of one lane and the first 30 m of the next.
        final line = <Vec3>[];
        for (final p in j.from.points) {
          if (p.distanceTo(j.at) < 30) line.add(p);
        }
        for (final p in j.to.points.skip(1)) {
          if (p.distanceTo(j.at) < 30) line.add(p);
        }
        final sim = DrivingSim(world);
        final c = sim.addCar(spec);
        final start = line.first, next = line[1];
        final yaw = math.atan2(next.x - start.x, next.z - start.z);
        c.placeOn(world, start.x, start.z, yaw, below: start.y + 0.5);
        final speed = fast ? top : 14.0;
        c.velocity = c.forward * speed;
        final d = LineDriver(line, speed: speed);
        final reason =
            '${j.from.id} > ${j.to.id} at ${speed.round()} m/s '
            '(${j.at.x.toStringAsFixed(1)}, ${j.at.z.toStringAsFixed(1)})';
        var low = double.infinity, high = double.negativeInfinity;
        final ys = line.map((p) => p.y);
        final level = ys.reduce(math.max) - ys.reduce(math.min) < 0.05;
        if (fast && !level) crests++;
        var crossed = false;
        var before = double.nan;
        for (var i = 0; i < 600 && !d.done; i++) {
          c.controls = d.drive(c);
          sim.step();
          final far = c.origin.distanceTo(j.at);
          if (far > 12) continue;
          crossed |= far < 2.5;
          // No wall, no gap (every wheel on the ground), no bump.
          // (A wall: what touches the ground is a ramp taken flat out.)
          expect(
            c.impacts
                .where((i) => i.kind != null)
                .map((i) => '${i.kind!.name} ${i.source} at ${c.origin}'),
            isEmpty,
            reason: reason,
          );
          expect(
            world.surfaceBelow(c.origin.x, c.origin.z, 1e9, hit),
            isTrue,
            reason: reason,
          );
          // (Flat out over a crest the car flies: two Interchanges in a
          // row make one where their highways meet. No seam's doing.)
          if (fast && !level) continue;
          expect(c.wheelsOnGround, 4, reason: reason);
          // (Its height over the lane's own: the highway dips toward
          // its bridge, and that is no bump.)
          final (off, laneY) = _offLine(line, c.origin);
          expect(off, lessThan(0.3), reason: reason);
          // (Just at the seam: farther off the road's own slope changes
          // and the car nods with it.)
          if (far > 4) continue;
          final over = c.origin.y - laneY;
          low = math.min(low, over);
          high = math.max(high, over);
          final rate = (over - before).abs() / sim.tuning.step;
          if (before.isFinite) worstFall = math.max(worstFall, rate);
          before = over;
        }
        expect(crossed, isTrue, reason: reason);
        if (fast && !level) continue;
        worstStep = math.max(worstStep, high - low);
        // (A slip road still flattening out at its end moves the car this
        // much by itself; the seam adds nothing: see the next test.)
        expect(high - low, lessThan(0.04), reason: reason);
        expect(c.speed, greaterThan(speed * 0.8), reason: reason);
      }
    }
    // ignore: avoid_print
    print(
      'over ${joins.length} joins at 14 m/s and at ${top.round()} m/s '
      '($crests of the fast ones over a road that is not level there, '
      'where only walls and missing ground are looked for): the car rises or falls at most '
      '${(worstStep * 1000).toStringAsFixed(1)} mm against the lane\'s own '
      'height, and never faster than ${worstFall.toStringAsFixed(3)} m/s',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the ground is whole along every shared edge', () {
    var points = 0, roadPoints = 0, kerbs = 0;
    var worstRoad = 0.0, worstLand = 0.0, worstLane = 0.0;
    var landOver = 0;
    final a = GroundHit(), b = GroundHit();
    void edge(double x0, double z0, double x1, double z1, bool alongZ) {
      final n = (map.tileSize / 0.25).round();
      for (var i = 1; i < n; i++) {
        final x = x0 + (x1 - x0) * i / n, z = z0 + (z1 - z0) * i / n;
        // Just this side and just that side of the edge.
        const e = 0.01;
        final ax = alongZ ? x - e : x, az = alongZ ? z : z - e;
        final bx = alongZ ? x + e : x, bz = alongZ ? z : z + e;
        final reason = 'at ${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)}';
        expect(world.surfaceBelow(ax, az, 1e9, a), isTrue, reason: reason);
        expect(world.surfaceBelow(bx, bz, 1e9, b), isTrue, reason: reason);
        // And on the seam itself.
        expect(world.surfaceBelow(x, z, 1e9, hit), isTrue, reason: reason);
        points++;
        // (The lowest ground: not a lamp's base or a bridge.)
        final ha = world.heightsAt(ax, az).first;
        final hb = world.heightsAt(bx, bz).first;
        final step = (ha - hb).abs();
        // Within a lane that runs on over the edge here?
        final inLane = joins.any(
          (j) => (j.at.x - x).abs() < 1.7 && (j.at.z - z).abs() < 1.7,
        );
        if (inLane) {
          worstLane = math.max(worstLane, step);
          expect(a.surface.road && b.surface.road, isTrue, reason: reason);
        }
        if (a.surface.road && b.surface.road) {
          roadPoints++;
          worstRoad = math.max(worstRoad, step);
          if (step > 0.005) kerbs++;
        } else {
          worstLand = math.max(worstLand, step);
          if (step > 0.3) landOver++;
        }
      }
    }

    final half = map.tileSize / 2;
    for (final t in map.tiles) {
      if (map.tileAt(t.column + 1, t.row) != null) {
        edge(t.atX + half, t.atZ - half, t.atX + half, t.atZ + half, true);
      }
      if (map.tileAt(t.column, t.row + 1) != null) {
        edge(t.atX - half, t.atZ + half, t.atX + half, t.atZ + half, false);
      }
    }
    // ignore: avoid_print
    print(
      '$points points on shared edges have ground on both sides and on '
      'the seam; across every lane that runs on, the two sides are '
      '${(worstLane * 1000).toStringAsFixed(2)} mm apart in height at '
      'most; road meets road at $roadPoints points, and at $kerbs of them '
      'beside the lanes one sample has a pavement where the other has '
      'none (a kerb\'s ${(worstRoad * 1000).round()} mm); '
      'elsewhere the stand-in\'s land differs by up to '
      '${worstLand.toStringAsFixed(2)} m ($landOver points over a step\'s '
      'height)',
    );
    expect(roadPoints, greaterThan(500));
    expect(worstLane, lessThan(0.001));
    // (The stand-in's samples: nothing taller than a kerb where their
    // roads' sides differ, and its land never a wall.)
    expect(worstRoad, lessThan(0.13));
    expect(landOver, 0);
  });

  test('the surfaces and their skid mark sets are the world\'s', () {
    final sets = (map.skidMarks!['sets']! as Json).keys.toSet();
    final kinds = <String, String?>{};
    for (final t in world.tiles) {
      for (final s in t.area.surfaces) {
        kinds[s.finish] = s.skidSet;
        if (s.skidSet != null) expect(sets, contains(s.skidSet));
      }
    }
    expect(kinds['phAsphalt'], 'rubber');
    expect(kinds['phGrass'], 'turf');
    expect(kinds['phGravel'], 'gravel');
    // On a town road, and beside it on the grass.
    final lane = roads.firstWhere((r) => r.id.endsWith('.north')).lanes.first;
    final p = lane.points[lane.points.length ~/ 2];
    expect(world.surfaceBelow(p.x, p.z, p.y + 1, hit), isTrue);
    expect(hit.surface.road, isTrue);
    expect(hit.surface.kind, SurfaceKind.hard);
  });

  test('a car is put back on the nearest road from anywhere, over tile '
      'edges too', () {
    final random = math.Random(5);
    final spec = car('car_keiVan');
    var spots = 0;
    for (final t in world.tiles) {
      spots += t.area.resetSpots.length;
    }
    expect(spots, greaterThan(2000));
    for (var n = 0; n < 200; n++) {
      // Anywhere on the map, and a little way off it.
      final x = (random.nextDouble() - 0.5) * (map.width + 60);
      final z = (random.nextDouble() - 0.5) * (map.depth + 60);
      final s = world.resetSpot(Vec3(x, 0, z))!;
      final sim = DrivingSim(world);
      final c = sim.addCar(spec);
      c.placeOn(
        world,
        s.position.x,
        s.position.z,
        s.yaw,
        below: s.position.y + 0.5,
      );
      for (var i = 0; i < 40; i++) {
        sim.step();
      }
      final reason = 'from ${x.round()}, ${z.round()} to ${s.spot.on}';
      expect(c.wheelsOnGround, 4, reason: reason);
      expect(c.impacts, isEmpty, reason: reason);
      expect(world.surfaceBelow(c.origin.x, c.origin.z, 1e9, hit), isTrue);
      expect(hit.surface.road, isTrue, reason: reason);
    }
    // At a joined edge there is a spot within a few metres on each side.
    for (final j in joins) {
      final s = world.resetSpot(j.at)!;
      expect(s.position.distanceTo(j.at), lessThan(8), reason: j.from.id);
    }
  });

  test('a guardrail of the world\'s roads stops a car in its tile', () {
    // (Town streets' west road has rails: the world's network carries
    // them, a tile's own file does not.)
    final road = roads.firstWhere(
      (r) => r.rails.isNotEmpty && r.id.endsWith('.west'),
    );
    final rail = road.rails.first;
    final p = rail.points[rail.points.length ~/ 2];
    final wall = WallHit();
    expect(
      world.deepestWall(
        p.x,
        p.z,
        p.x,
        p.z,
        0.9,
        p.y + 0.3,
        p.y + 1.2,
        0,
        0,
        wall,
      ),
      isTrue,
    );
    expect(wall.kind, WallKind.rail);
    expect(wall.source, road.id);
  });

  test('the ground holds everywhere on every tile, off the roads too', () {
    // Every 2.5 m over the whole map, and close along every tile's
    // edges: there is ground under every point. (A bank's face too
    // steep to stand on is there too, for a car's body: a wall to the
    // car from below, `AreaOptions.steepest`.)
    var points = 0, offRoad = 0, layered = 0, faces = 0;
    final holes = <String>[];
    void ask(double x, double z) {
      points++;
      if (!world.surfaceBelow(x, z, double.infinity, hit)) {
        if (holes.length < 12) {
          holes.add('(${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})');
        }
        return;
      }
      if (hit.surface.steep) faces++;
      if (!hit.surface.road) offRoad++;
      if (world.heightsAt(x, z).length > 1) layered++;
    }

    final x0 = -map.width / 2, z0 = -map.depth / 2;
    for (var z = z0 + 0.7; z < z0 + map.depth; z += 2.5) {
      for (var x = x0 + 0.7; x < x0 + map.width; x += 2.5) {
        ask(x, z);
      }
    }
    for (final t in map.tiles) {
      final half = map.tileSize / 2;
      for (var k = -half + 0.01; k < half; k += 0.83) {
        for (final e in [-half + 0.005, half - 0.005]) {
          ask(t.atX + e, t.atZ + k);
          ask(t.atX + k, t.atZ + e);
        }
      }
    }
    // ignore: avoid_print
    print(
      '$points points asked: ground under all but ${holes.length}, and '
      '$faces on a steep bank\'s face; $offRoad off the roads, $layered '
      'where one ground lies over another',
    );
    expect(holes, isEmpty, reason: 'no ground at $holes');
    expect(offRoad, greaterThan(points ~/ 4));
    expect(layered, greaterThan(0));
  });

  test('driven flat out across country, over tile edges and off the '
      'roads, a car never goes through the ground', () {
    const tuning = DrivingTuning();
    final random = math.Random(41);
    var runs = 0, edges = 0, offRoadSteps = 0, steps = 0;
    var deepest = 0.0;
    for (final spec in [car('car_hotHatch'), car('car_kei4x4')]) {
      final top = CarSetup(spec, tuning).topSpeed;
      for (var run = 0; run < 30; run++) {
        final x = (random.nextDouble() - 0.5) * (map.width - 30);
        final z = (random.nextDouble() - 0.5) * (map.depth - 30);
        final yaw = random.nextDouble() * math.pi * 2;
        final sim = DrivingSim(world);
        final c = sim.addCar(spec);
        if (!c.placeOn(world, x, z, yaw)) fail('no ground at ($x, $z)');
        c.velocity = c.forward * top;
        runs++;
        var tile = (map.columnOf(x), map.rowOf(z));
        for (var i = 0; i < 120 * 12; i++) {
          c.controls = CarControls(
            throttle: 1,
            steer: math.sin(i / 90 + run) * 0.5,
          );
          sim.step();
          final o = c.origin;
          if (!world.onMap(o.x, o.z)) break;
          steps++;
          final now = (map.columnOf(o.x), map.rowOf(o.z));
          if (now != tile) {
            edges++;
            tile = now;
          }
          // The ground it is over (the highest not above its roof), or
          // the lowest there is when it is under everything.
          final heights = world.heightsAt(o.x, o.z);
          expect(
            heights,
            isNotEmpty,
            reason: 'no ground at (${o.x}, ${o.z}) in run $run',
          );
          final under = world.surfaceBelow(o.x, o.z, o.y + 1.5, hit);
          if (under && !hit.surface.road) offRoadSteps++;
          final floor = under ? hit.y : heights.first;
          deepest = math.max(deepest, floor - o.y);
          expect(
            o.y,
            greaterThan(floor - 0.6),
            reason:
                'through the ground at (${o.x.toStringAsFixed(1)}, '
                '${o.z.toStringAsFixed(1)}) in run $run of ${spec.body}: '
                'at ${o.y.toStringAsFixed(2)}, the ground at '
                '${floor.toStringAsFixed(2)}',
          );
        }
      }
    }
    // ignore: avoid_print
    print(
      '$runs drives across country: $steps steps, $offRoadSteps of them '
      'off the roads, $edges tile edges crossed; the car\'s floor at most '
      '${(deepest * 100).toStringAsFixed(0)} cm under the ground',
    );
    expect(edges, greaterThan(40));
    expect(offRoadSteps, greaterThan(steps ~/ 5));
  });

  test('over the edge of a steep bank, slowly and fast, a car comes down '
      'on the ground below', () {
    // Every place where the ground stops at a steep face with lower
    // ground beyond it within a metre and a half: driven over the edge
    // from 12 m back on the upper side.
    final edges = <(double, double, double, double)>[];
    bool ground(double x, double z) =>
        world.surfaceBelow(x, z, double.infinity, hit);
    for (var z = -map.depth / 2 + 6; z < map.depth / 2 - 6; z += 1.5) {
      for (var x = -map.width / 2 + 6; x < map.width / 2 - 6; x += 0.25) {
        if (!ground(x, z) || !hit.surface.steep) continue;
        for (final (dx, dz) in const [(1.0, 0.0), (0.0, 1.0)]) {
          final ax = x - dx * 1.5, az = z - dz * 1.5;
          final bx = x + dx * 1.5, bz = z + dz * 1.5;
          final a = world.heightsAt(ax, az), b = world.heightsAt(bx, bz);
          if (a.length != 1 || b.length != 1) continue;
          if ((a.first - b.first).abs() < 1.0) continue;
          final up = a.first > b.first ? -1.0 : 1.0;
          // (From the high side toward the low.)
          if (edges.every((e) => (e.$1 - x).abs() + (e.$2 - z).abs() > 4)) {
            edges.add((x, z, -up * dx, -up * dz));
          }
        }
      }
    }
    expect(edges, isNotEmpty);
    final spec = car('car_hotHatch');
    var drives = 0, lowest = 0.0;
    for (final (x, z, dx, dz) in edges.take(24)) {
      for (final speed in [1.5, 6.0, 25.0]) {
        final sx = x - dx * 12, sz = z - dz * 12;
        if (world.heightsAt(sx, sz).length != 1) continue;
        final sim = DrivingSim(world);
        final c = sim.addCar(spec);
        if (!c.placeOn(world, sx, sz, math.atan2(dx, dz))) continue;
        c.velocity = c.forward * speed;
        drives++;
        for (var i = 0; i < 120 * 14; i++) {
          c.controls = CarControls(
            throttle: c.velocity.length < speed ? 0.6 : 0,
          );
          sim.step();
          final o = c.origin;
          if (!world.onMap(o.x, o.z)) break;
          final heights = world.heightsAt(o.x, o.z);
          final under = world.surfaceBelow(o.x, o.z, o.y + 1.5, hit);
          final floor = under ? hit.y : heights.first;
          lowest = math.max(lowest, floor - o.y);
          // (The car's middle may be under a sharp crest it straddles:
          // its body touches the ground at its corners and wheels. It
          // must never be a car's height under, and must end on top.)
          expect(
            o.y,
            greaterThan(floor - (i < 120 * 14 - 1 ? 1.2 : 0.6)),
            reason:
                'over the bank at (${x.toStringAsFixed(1)}, '
                '${z.toStringAsFixed(1)}) at $speed m/s: the car at '
                '(${o.x.toStringAsFixed(1)}, ${o.y.toStringAsFixed(2)}, '
                '${o.z.toStringAsFixed(1)}), the ground at '
                '${floor.toStringAsFixed(2)}',
          );
        }
      }
    }
    // ignore: avoid_print
    print(
      '${edges.length} steep banks found, $drives drives over their edges; '
      'the car\'s floor at most ${(lowest * 100).toStringAsFixed(0)} cm '
      'under the ground',
    );
    expect(drives, greaterThan(0));
  });

  test('a fall from several hundred feet stops on the ground: on land, on '
      'a road, and on the upper of two roads', () {
    // Where to drop: open land, a road, a tile's edge, and the middle
    // of a ground that lies over another (a bridge's deck).
    final spots = <(String, double, double)>[];
    final random = math.Random(9);
    (double, double)? find(bool Function(double x, double z) ok) {
      for (var i = 0; i < 20000; i++) {
        final x = (random.nextDouble() - 0.5) * (map.width - 20);
        final z = (random.nextDouble() - 0.5) * (map.depth - 20);
        if (ok(x, z)) return (x, z);
      }
      return null;
    }

    /// The same ground (within 30 cm) under a car's whole length and
    /// width there, with the same number of layers.
    bool level(double x, double z, int layers) {
      final top = world.heightsAt(x, z);
      if (top.length != layers) return false;
      for (final dx in const [-2.5, 0.0, 2.5]) {
        for (final dz in const [-2.5, 0.0, 2.5]) {
          final h = world.heightsAt(x + dx, z + dz);
          if (h.length != layers || (h.last - top.last).abs() > 0.3) {
            return false;
          }
        }
      }
      return true;
    }

    bool road(double x, double z) =>
        world.surfaceBelow(x, z, double.infinity, hit) && hit.surface.road;
    final land = find((x, z) => level(x, z, 1) && !road(x, z))!;
    final street = find((x, z) => level(x, z, 1) && road(x, z))!;
    final deck = find((x, z) => level(x, z, 2))!;
    final edge = find(
      (x, z) =>
          level(x, z, 1) &&
          ((x / map.tileSize) - (x / map.tileSize).roundToDouble()).abs() <
              0.004,
    )!;
    spots
      ..add(('land', land.$1, land.$2))
      ..add(('a road', street.$1, street.$2))
      ..add(('a tile edge', edge.$1, edge.$2))
      ..add(('a road over a road', deck.$1, deck.$2));
    // And onto a bank's steep face, where no wheel can stand: the car
    // comes down on it and slides to the ground beside it.
    final face = find(
      (x, z) =>
          world.surfaceBelow(x, z, double.infinity, hit) && hit.surface.steep,
    )!;
    spots.add(('a steep bank', face.$1, face.$2));
    final lines = <String>[];
    for (final spec in [car('car_hotHatch'), car('car_keiTruck')]) {
      for (final (name, x, z) in spots) {
        for (final height in [30.0, 100.0, 200.0, 300.0]) {
          final ground = world.heightsAt(x, z).last;
          final sim = DrivingSim(world);
          final c = sim.addCar(spec);
          c.place(Vec3(x, ground + height, z), 0.3);
          var fastest = 0.0, lowest = double.infinity;
          var landed = -1;
          for (var i = 0; i < 120 * 40; i++) {
            sim.step();
            fastest = math.max(fastest, -c.velocity.y);
            lowest = math.min(lowest, c.origin.y - ground);
            if (c.wheelsOnGround > 0 && landed < 0) landed = i;
            if (landed >= 0 && i > landed + 120 * 6) break;
          }
          final reason =
              '${spec.body} dropped ${height.round()} m onto $name at '
              '(${x.toStringAsFixed(1)}, ${z.toStringAsFixed(1)}): fell at '
              '${fastest.toStringAsFixed(1)} m/s, lowest '
              '${lowest.toStringAsFixed(2)} m from the ground';
          expect(landed, greaterThanOrEqualTo(0), reason: reason);
          // Never under the ground it fell on (by more than its springs
          // and tyres give), and it stays on it.
          if (name != 'a steep bank') {
            expect(lowest, greaterThan(-0.6), reason: reason);
          }
          final o = c.origin;
          final after = world.surfaceBelow(o.x, o.z, o.y + 1.5, hit);
          expect(after, isTrue, reason: reason);
          expect(o.y - hit.y, inInclusiveRange(-0.3, 2.0), reason: reason);
          if (name == 'a road over a road') {
            // (Still up on the deck, unless it rolled off its side.)
            final here = world.heightsAt(o.x, o.z);
            if (here.length == 2) {
              expect(o.y, greaterThan(here.last - 0.5), reason: reason);
            }
          }
          if (height == 300) lines.add(reason);
        }
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  });

  test('numbers are as exact at the far corner of a 2 km world as at its '
      'middle', () async {
    // The same tile's file standing at the middle and 1 km out each
    // way: every height asked through the world is the tile's own, to
    // the last digit a double holds at that distance.
    final dir = await bigWorld(20, 20);
    addTearDown(() => dir.deleteSync(recursive: true));
    final big = WorldMap.parse(
      File('${dir.path}/big.world.json').readAsStringSync(),
    );
    expect(big.width, 2000);
    final far = big.tileAt(19, 19)!, near = big.tileAt(10, 10)!;
    // (Both the same sample, by the way the stand-in repeats.)
    final same = big.tiles.firstWhere(
      (t) => t.file == far.file && (t.atX.abs() < 100) && t.atZ.abs() < 100,
      orElse: () => near,
    );
    final glb = GlbFile.parse(
      File('$standinFolder/${far.file}').readAsBytesSync(),
    );
    Area area(TileEntry t) => Area.tile(
      t.id,
      glb,
      worldRoads: const [],
      atX: t.atX,
      atZ: t.atZ,
      skidMarks: big.skidMarks,
    );
    final w = TiledWorld(big)
      ..add(far, area(far))
      ..add(same, area(same));
    expect(far.atX, 950);
    final random = math.Random(3);
    final a = GroundHit(), b = GroundHit();
    var worst = 0.0;
    for (var i = 0; i < 4000; i++) {
      final lx = (random.nextDouble() - 0.5) * 99.9;
      final lz = (random.nextDouble() - 0.5) * 99.9;
      final fa = w.surfaceBelow(far.atX + lx, far.atZ + lz, 1e9, a);
      final fb = w.surfaceBelow(same.atX + lx, same.atZ + lz, 1e9, b);
      expect(fa, fb);
      if (!fa) continue;
      worst = math.max(worst, (a.y - b.y).abs());
    }
    // ignore: avoid_print
    print('heights 1 km out differ from the middle\'s by at most $worst m');
    expect(worst, lessThan(1e-9));
    // A car let settle at each place stands the same to a hundredth of
    // a millimetre.
    final spec = car('car_hotHatch');
    final heights = <double>[];
    for (final t in [far, same]) {
      final sim = DrivingSim(w);
      final c = sim.addCar(spec);
      c.placeOn(w, t.atX + 10.3, t.atZ - 20.7, 0.4);
      for (var i = 0; i < 240; i++) {
        sim.step();
      }
      heights.add(c.origin.y);
      expect(c.wheelsOnGround, 4);
    }
    expect((heights[0] - heights[1]).abs(), lessThan(1e-5));
  });
}

/// How far [p] is from the line through [points], level, and the
/// line's height there.
(double, double) _offLine(List<Vec3> points, Vec3 p) {
  var best = double.infinity, y = 0.0;
  for (var i = 0; i + 1 < points.length; i++) {
    final a = points[i], b = points[i + 1];
    final ex = b.x - a.x, ez = b.z - a.z;
    final l2 = ex * ex + ez * ez;
    final t = l2 < 1e-12
        ? 0.0
        : (((p.x - a.x) * ex + (p.z - a.z) * ez) / l2).clamp(0.0, 1.0);
    final dx = p.x - a.x - ex * t, dz = p.z - a.z - ez * t;
    final d = math.sqrt(dx * dx + dz * dz);
    if (d < best) {
      best = d;
      y = a.y + (b.y - a.y) * t;
    }
  }
  return (best, y);
}
