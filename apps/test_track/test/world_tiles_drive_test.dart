// Driving over the big world's tiles (the real stand-in files): the
// ground, the walls, the surfaces and the safe spots across tile edges,
// with the car and the physics exactly as in a single area.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/exports/world_files.dart';
import 'package:test_track/src/sim/car_setup.dart';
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
