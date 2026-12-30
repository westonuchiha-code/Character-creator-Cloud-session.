// Reading the exported areas: the ground, what is under a wheel, the
// walls, the roads and tracks, the spots to put a car back, and areas
// placed side by side. Checked against the exports' own data.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart'
    show PlacedObject, exportRoomGlb, roomSamples;
import 'package:test_track/src/exports/glb.dart';
import 'package:test_track/src/sim/ground.dart';
import 'package:test_track/src/sim/vec.dart';
import 'package:test_track/src/world/area.dart';
import 'package:test_track/src/world/tracks.dart';
import 'package:test_track/src/world/world.dart';

import 'support/exports.dart';

final hit = GroundHit();
final wall = WallHit();

/// Whether [s] metres along [t] is over a jump's gap (no surface).
bool inGap(Track t, double s) {
  for (final r in t.ramps) {
    final g = r.gap;
    if (g != null && s > g.$1 - 0.5 && s < g.$2 + 0.5) return true;
  }
  return false;
}

/// The wall a small circle at [p] (at car height over it) touches.
WallKind? wallAt(Area a, Vec3 p, {double radius = 0.4}) =>
    a.deepestWall(p.x, p.z, p.x, p.z, radius, p.y + 0.3, p.y + 1.3, 0, 0, wall)
    ? wall.kind
    : null;

/// The kinds of wall within [reach] of [p] at car height.
Set<WallKind> wallsNear(Area a, Vec3 p, double reach) {
  final out = <WallKind>{};
  final probe = WallHit();
  a.forEachWall((ax, az, bx, bz, yMin, yMax, half, kind, source) {
    probe.depth = 0;
    if (wallAgainstCircle(
      ax,
      az,
      bx,
      bz,
      half,
      yMin,
      yMax,
      p.y + 0.3,
      p.y + 1.3,
      0,
      0,
      p.x,
      p.z,
      p.x,
      p.z,
      reach,
      probe,
    )) {
      out.add(kind);
    }
  });
  return out;
}

void main() {
  test('every area reads: ground, walls, roads, spots', () {
    for (final id in areaIds) {
      final t = Stopwatch()..start();
      final a = area(id);
      // ignore: avoid_print
      print(
        '$id: read in ${t.elapsedMilliseconds} ms, ${a.groundTriangles} '
        'ground triangles, ${a.wallPieces} wall pieces, ${a.roads.length} '
        'roads, ${a.tracks.length} tracks, ${a.resetSpots.length} spots, '
        '${a.breakables.length} breakables, grounds ${a.surfaces}',
      );
      expect(a.groundTriangles, greaterThan(10000));
      expect(a.resetSpots, isNotEmpty);
      expect(a.roads.length + a.tracks.length, greaterThan(0));
      expect(a.boundsMax.x - a.boundsMin.x, closeTo(100, 0.01));
      expect(a.extras['skidMarks'], isNotNull);
    }
    expect(area('town_streets').roads.map((r) => r.id), [
      'ring',
      'north',
      'east',
      'west',
      'south',
    ]);
    expect(area('interchange').roads, hasLength(6));
    expect(area('track_circuit').tracks.single.id, 'circuit');
  });

  test('the ground is where the road data says the roads are', () {
    // Every lane point and middle line point of every street, at its
    // real height (on a ramp, in a cutting, on a bridge's deck), is on
    // a hard road surface of the ground read from the meshes.
    for (final id in areaIds) {
      final a = area(id);
      var checked = 0;
      for (final r in a.roads) {
        final lines = [
          r.centreLine,
          for (final l in r.lanes)
            [
              for (var i = 0; i < l.points.length; i++)
                if (l.fullAt(i)) l.points[i],
            ],
        ];
        for (final line in lines) {
          for (final p in line) {
            // (A ring's middle and a divided road's median are not
            // lanes: only the height is asked there.)
            if (!a.surfaceBelow(p.x, p.z, p.y + 0.5, hit)) {
              fail('$id ${r.id}: no ground at $p');
            }
            final median = identical(line, r.centreLine);
            expect(
              hit.y,
              closeTo(p.y, median ? 0.3 : 0.04),
              reason: '$id ${r.id} at $p',
            );
            if (!median) {
              expect(hit.surface.road, isTrue, reason: '$id ${r.id} at $p');
              expect(hit.surface.kind, SurfaceKind.hard);
              expect(hit.surface.skidSet, 'rubber');
            }
            checked++;
          }
        }
      }
      for (final t in a.tracks) {
        for (final (i, p) in t.centreLine.indexed) {
          if (inGap(t, i * 2.0)) continue;
          expect(a.surfaceBelow(p.x, p.z, p.y + 0.5, hit), isTrue);
          expect(hit.y, closeTo(p.y, 0.04), reason: '$id track at $p');
          // (The asphalt, or a line painted in it.)
          expect(hit.surface.finish, anyOf('phAsphalt', startsWith('street:')));
          expect(hit.surface.kind, SurfaceKind.hard);
          expect(hit.surface.road, isTrue);
          checked++;
        }
      }
      expect(checked, greaterThan(100), reason: id);
    }
  });

  test('off the road is the land: grass, softer, not a road', () {
    final a = area('road_network');
    // Find land: a point no lane comes near.
    var found = 0;
    for (var x = -45.0; x <= 45; x += 6) {
      for (var z = -45.0; z <= 45; z += 6) {
        var near = double.infinity;
        for (final r in a.roads) {
          for (final p in r.centreLine) {
            near = math.min(
              near,
              math.sqrt(math.pow(p.x - x, 2) + math.pow(p.z - z, 2)),
            );
          }
        }
        if (near < 22) continue;
        expect(a.surfaceBelow(x, z, 50, hit), isTrue);
        expect(hit.surface.finish, 'phGrass');
        expect(hit.surface.kind, SurfaceKind.turf);
        expect(hit.surface.skidSet, 'turf');
        expect(hit.surface.road, isFalse);
        expect(hit.ny, greaterThan(0.9));
        found++;
      }
    }
    expect(found, greaterThan(3));
    // Outside the area there is no ground.
    expect(a.surfaceBelow(80, 0, 50, hit), isFalse);
  });

  test('a bridge is two grounds: the deck, and the road under it', () {
    final a = area('interchange');
    final cross = a.road('cross')!, hw = a.road('hw')!;
    final bridge = cross.bridges.single;
    final over = bridge.over.single;
    expect(over['street'], 'hw');
    final clearance = (over['clearance']! as num).toDouble();
    // Where each of the highway's lanes passes under the deck.
    var checked = 0;
    for (final l in hw.lanes) {
      for (final p in l.points) {
        if (p.z.abs() > 2) continue;
        final heights = a.heightsAt(p.x, p.z);
        expect(heights, hasLength(2), reason: 'under the bridge at $p');
        expect(heights[0], closeTo(p.y, 0.04));
        expect(heights[1], closeTo(bridge.deckLowest, 0.2));
        // The room under it: the export's clearance and the deck's
        // 0.6 m of depth.
        expect(heights[1] - heights[0], closeTo(clearance + 0.6, 0.25));
        // A wheel down on the highway finds the highway; a wheel up on
        // the deck finds the deck.
        expect(a.surfaceBelow(p.x, p.z, p.y + 0.5, hit), isTrue);
        expect(hit.y, closeTo(p.y, 0.04));
        expect(a.surfaceBelow(p.x, p.z, bridge.deckLowest + 0.5, hit), isTrue);
        expect(hit.y, closeTo(bridge.deckLowest, 0.2));
        expect(hit.surface.road, isTrue);
        checked++;
      }
    }
    expect(checked, greaterThanOrEqualTo(4));
    // Away from the bridge there is one ground.
    expect(a.heightsAt(-3, -40), hasLength(1));
  });

  test('normals: level road, a climbing ramp, a banked curve', () {
    final a = area('track_circuit');
    final t = a.tracks.single;
    double tilt(Vec3 p) {
      expect(a.surfaceBelow(p.x, p.z, p.y + 0.5, hit), isTrue);
      expect(
        hit.nx * hit.nx + hit.ny * hit.ny + hit.nz * hit.nz,
        closeTo(1, 1e-6),
      );
      return math.acos(hit.ny) * 180 / math.pi;
    }

    Vec3 at(double s) => t.centreLine[(s / 2).round()];
    for (final p in t.pieces) {
      final from = (p['from']! as num).toDouble();
      final to = (p['to']! as num).toDouble();
      final mid = at((from + to) / 2);
      final bank = (p['bankLaid']! as num).toDouble();
      final rise = ((p['rise'] as num?) ?? 0).toDouble();
      if (p['kind'] == 'jump') continue;
      if (bank != 0) {
        // Banked: tilted across the track by its banking.
        expect(tilt(mid), closeTo(bank.abs(), 2.5), reason: 'piece $p');
      } else if (rise != 0) {
        // A ramp is steepest at its middle: at most 12 degrees.
        expect(tilt(mid), inInclusiveRange(4, 12.5), reason: 'piece $p');
      } else {
        expect(tilt(mid), lessThan(0.6), reason: 'piece $p');
      }
    }
    // The banked curves lean the right way: their outside is up. Piece
    // 3 turns right, so the ground rises to the left of the way round.
    final banked = t.pieces.firstWhere((p) => p['bankLaid'] != 0);
    final s = ((banked['from']! as num) + (banked['to']! as num)) / 2;
    final i = (s / 2).round();
    final p = t.centreLine[i], q = t.centreLine[i + 1];
    final ahead = Vec3(q.x - p.x, 0, q.z - p.z).normalized();
    final left = Vec3.unitY.cross(ahead);
    expect(a.surfaceBelow(p.x + left.x * 3, p.z + left.z * 3, 50, hit), isTrue);
    final high = hit.y;
    expect(a.surfaceBelow(p.x - left.x * 3, p.z - left.z * 3, 50, hit), isTrue);
    expect(high, greaterThan(hit.y + 0.8));
  });

  test('walls: guardrails and track barriers from the export\'s lines', () {
    final town = area('town_streets');
    var rails = 0;
    for (final r in town.roads) {
      for (final rail in r.rails) {
        for (final p in rail.points) {
          expect(wallAt(town, p), WallKind.rail, reason: '${r.id} rail at $p');
          rails++;
        }
      }
      // The lanes themselves are clear of every wall.
      for (final l in r.lanes) {
        for (var i = 0; i < l.points.length; i++) {
          if (!l.fullAt(i)) continue;
          expect(wallAt(town, l.points[i], radius: 0.9), isNull);
        }
      }
    }
    expect(rails, greaterThan(80));
    // A rail that runs to the area's edge still stops a car whose
    // middle is just past the edge (in the next area, when areas are
    // joined).
    final edge = town
        .road('west')!
        .rails
        .first
        .points
        .reduce((x, y) => x.x < y.x ? x : y);
    expect(edge.x, lessThan(-49));
    expect(
      wallAt(town, Vec3(-50.6, edge.y, edge.z), radius: 1.6),
      WallKind.rail,
    );

    final a = area('track_circuit');
    final t = a.tracks.single;
    final styles = <String>{};
    for (final b in t.barriers) {
      for (final p in b.points) {
        final kind = wallAt(a, p);
        if (!b.solid) {
          // Marker posts are driven through.
          expect(kind, isNot(WallKind.barrier), reason: 'posts at $p');
          continue;
        }
        final own = b.style == 'guardrail' ? WallKind.rail : WallKind.barrier;
        // (Where one kind of barrier runs into another, either is there.)
        final joint = t.barriers.any(
          (o) => o.solid && o != b && o.points.any((q) => (q - p).length < 0.5),
        );
        expect(
          kind,
          joint ? anyOf(own, WallKind.rail, WallKind.barrier) : own,
          reason: '${b.style} at $p',
        );
        expect(wall.source, 'circuit');
        styles.add(b.style);
      }
    }
    expect(styles, {'concrete', 'guardrail', 'tyres', 'fence'});
    // The track itself is clear, all the way round.
    for (final (i, p) in t.centreLine.indexed) {
      if (inGap(t, i * 2.0)) continue;
      // (Under the gantry its legs stand outside the track.)
      expect(wallAt(a, p, radius: 1.5), isNull, reason: 'track at $p');
    }
    // The gantry's legs are solid.
    final legs = (t.raw['start']! as Map)['gantry'] as Map;
    for (final leg in legs['legs'] as List) {
      final p = Vec3(
        (leg[0] as num).toDouble(),
        (leg[1] as num).toDouble(),
        (leg[2] as num).toDouble(),
      );
      expect(wallAt(a, p), WallKind.gantry);
    }
  });

  test('walls: bridge parapets and piers, a cutting, buildings, objects', () {
    final a = area('interchange');
    final cross = a.road('cross')!;
    final bridge = cross.bridges.single;
    // Along the deck, a little way out from its middle line, both
    // sides: a parapet, at the deck's height (and not down on the
    // highway under it).
    for (final (i, p) in cross.centreLine.indexed) {
      final s = cross.centreS[i];
      if (s < bridge.from + 1 || s > bridge.to - 1) continue;
      for (final side in [-1.0, 1.0]) {
        Vec3? found;
        for (var out = 2.0; out < 9; out += 0.25) {
          final q = Vec3(p.x, bridge.deckLowest, p.z + side * out);
          if (wallAt(a, q, radius: 0.2) == WallKind.bridge) {
            found = q;
            break;
          }
        }
        expect(found, isNotNull, reason: 'parapet beside $p');
        // The lanes fit between the parapets.
        expect((found!.z - p.z).abs(), greaterThan(cross.width / 2));
        final below = Vec3(found.x, bridge.deckLowest - 3.5, found.z);
        expect(wallAt(a, below, radius: 0.2), isNot(WallKind.bridge));
      }
    }
    // Each pier stands solid from its foot.
    final piers = (bridge.raw['piers']! as List).cast<Map<String, Object?>>();
    expect(piers, hasLength(4));
    for (final pier in piers) {
      final at = pier['position']! as List;
      final p = Vec3(
        (at[0] as num).toDouble(),
        (at[1] as num).toDouble(),
        (at[2] as num).toDouble(),
      );
      expect(wallsNear(a, p, 0.6), contains(WallKind.bridge), reason: '$p');
    }
    // Under the bridge's ends the crossing road's embankment stops
    // short in a face too steep to be ground: a wall.
    for (final side in [-1.0, 1.0]) {
      WallKind? found;
      for (var out = 9.0; out < 20 && found == null; out += 0.25) {
        found = wallAt(a, Vec3(side * out, 0.2, 6));
        // (A street lamp stands on the way: past it.)
        if (found == WallKind.object) found = null;
      }
      expect(found, WallKind.ground, reason: 'the embankment, side $side');
    }

    // Buildings: solid all round their walls.
    final town = area('town_streets');
    final glb =
        town.extras; // (their rects are on the nodes; the design has them)
    final buildings = ((glb['design']! as Map)['buildings']! as List)
        .cast<Map>();
    expect(buildings, hasLength(4));
    var solid = 0;
    town.forEachWall((ax, az, bx, bz, yMin, yMax, half, kind, source) {
      if (kind == WallKind.building) solid++;
    });
    // (Four plain blocks, four sides each: the export's own shapes.)
    expect(solid, 16);
    for (final b in buildings) {
      final x0 = (b['x']! as num) * 0.5 - 50, z0 = (b['z']! as num) * 0.5 - 50;
      final w = (b['width']! as num) * 0.5, d = (b['depth']! as num) * 0.5;
      // Walking in from outside toward its middle, a wall is met at
      // its footprint's edge, from each of its four sides.
      final cx = x0 + w / 2, cz = z0 + d / 2;
      for (final (dx, dz, reach) in [
        (1.0, 0.0, w / 2),
        (-1.0, 0.0, w / 2),
        (0.0, 1.0, d / 2),
        (0.0, -1.0, d / 2),
      ]) {
        double? met;
        for (var out = reach + 3; out > 0; out -= 0.1) {
          final p = Vec3(cx + dx * out, 0.12, cz + dz * out);
          if (wallAt(town, p, radius: 0.15) == WallKind.building &&
              wall.source == b['id']) {
            met = out;
            break;
          }
        }
        expect(met, isNotNull, reason: 'building ${b['id']} side $dx $dz');
        expect(met!, closeTo(reach, 0.9), reason: 'building ${b['id']}');
        expect(wall.source, b['id']);
      }
    }
    // Objects that do not break are solid (a lamp post, a hydrant);
    // those that break (cones) are listed, and not solid.
    final objects = ((glb['design']! as Map)['objects']! as List).cast<Map>();
    expect(town.breakables.map((b) => b.object).toSet(), {
      'sfBarricade',
      'sfCone',
    });
    var posts = 0;
    town.forEachWall((ax, az, bx, bz, yMin, yMax, half, kind, source) {
      if (kind != WallKind.object) return;
      posts++;
      expect(source, isNot(startsWith('sfCone')));
      expect(source, isNot(startsWith('sfBarricade')));
    });
    expect(posts, greaterThan(50));
    expect(objects.length, greaterThan(20));
    for (final b in town.breakables) {
      expect(wallAt(town, b.at, radius: 0.1), isNot(WallKind.object));
      expect(b.speed, greaterThan(0));
    }
  });

  test('a bridge\'s parapet in several runs a side: each is a wall, the '
      'way between them is open', () {
    // (A file from before `railRuns`: its walls are the roads' own lines.
    // rails_test has the sections.)
    final glb = GlbFile.parse(exportBytes('interchange'))
      ..extras.remove('railRuns');
    final bridge =
        ((((glb.extras['roads']! as List).cast<Json>().firstWhere(
                      (r) => r['id'] == 'cross',
                    )['bridges']!
                    as List)
                .single
            as Json));
    final runs = (bridge['parapets']! as List).cast<Json>();
    final left = runs.firstWhere((p) => p['side'] == 'left');
    final points = left['points']! as List, s = left['s']! as List;
    bridge['parapets'] = [
      {...left, 'points': points.sublist(0, 11), 's': s.sublist(0, 11)},
      {...left, 'points': points.sublist(18), 's': s.sublist(18)},
      ...runs.where((p) => p != left),
    ];
    final a = Area.fromGlb('two runs', glb);
    for (final (i, p) in points.indexed) {
      final (x, y, z) = jsonXyz(p, 'point');
      final there = wallAt(a, Vec3(x, y, z), radius: 0.2);
      if (i <= 10 || i >= 18) {
        expect(there, WallKind.bridge, reason: 'point $i');
      } else if (i > 11 && i < 17) {
        expect(there, isNull, reason: 'point $i, in the gap');
      }
    }
    // Both faces of the wall are where the export's thickness says.
    final (x, y, z) = jsonXyz(points[4], 'point');
    final t = (left['thickness']! as num).toDouble();
    expect(wallAt(a, Vec3(x, y, z + 0.12), radius: 0.1), isNull);
    expect(wallAt(a, Vec3(x, y, z + 0.08), radius: 0.1), WallKind.bridge);
    expect(wallAt(a, Vec3(x, y, z - t - 0.08), radius: 0.1), WallKind.bridge);
    expect(wallAt(a, Vec3(x, y, z - t - 0.12), radius: 0.1), isNull);
  });

  test('a ramp is driven up: its mesh is ground, not a thing in the way', () {
    final town = roomSamples.firstWhere((s) => s.name == 'Town streets');
    final design = town.copyWith(
      objects: [
        PlacedObject.fromJson({
          'id': 'jump',
          'type': 'rpDirt',
          'x': 160,
          'z': 160,
          'turn': 0,
        })!,
      ],
    );
    final a = Area.read('ramp', exportRoomGlb(design));
    final ramp = (a.extras['ramps']! as List).single as Json;
    final (x, y, z) = jsonXyz(ramp['lip'], 'lip');
    expect((ramp['lipHeight']! as num).toDouble(), greaterThan(0.5));
    var top = double.negativeInfinity;
    for (var d = -0.6; d <= 0.6; d += 0.05) {
      if (a.surfaceBelow(x, z + d, y + 1, hit)) top = math.max(top, hit.y);
    }
    expect(top, closeTo(y, 0.08));
    final (fx, _, fz) = jsonXyz(ramp['foot'], 'foot');
    // Up it from its foot there is no wall at a car's height.
    for (var i = 0; i <= 8; i++) {
      final px = fx + (x - fx) * i / 10, pz = fz + (z - fz) * i / 10;
      expect(a.surfaceBelow(px, pz, y + 0.2, hit), isTrue);
      expect(wallAt(a, Vec3(px, hit.y, pz), radius: 0.2), isNull);
    }
  });

  test('the road data: lanes, ends, joins, the track\'s lines', () {
    final a = area('interchange');
    final hw = a.road('hw')!;
    expect(hw.speedKmh, 100);
    expect(hw.rightHand, isTrue);
    expect(hw.lanes.map((l) => l.id), ['hw_f0', 'hw_f1', 'hw_b0', 'hw_b1']);
    expect(hw.ends.every((e) => e.open), isTrue);
    expect(hw.ends.first.across, hasLength(4));
    // A backward lane's points run the way its traffic drives.
    final back = hw.lanes.firstWhere((l) => !l.forward);
    expect(back.directionAt(3).z, lessThan(-0.9));
    expect(hw.lanes.first.directionAt(3).z, greaterThan(0.9));
    // A slip road leaves from a lane of the highway and joins the
    // crossing road.
    final off = a.road('nb_off')!;
    expect(off.slip, isNotNull);
    expect(off.lanes.single.divergesFrom, 'hw_f1');
    expect(off.ends.last.joinsStreet, 'cross');
    expect(off.lanes.single.fullFrom, 12);
    // The roundabout is a ring.
    final ring = area('town_streets').road('ring')!;
    expect(ring.loop, isTrue);
    expect(ring.ends, isEmpty);
    expect(ring.joined, hasLength(4));

    final t = area('track_circuit').tracks.single;
    expect(t.closed, isTrue);
    expect(t.length, closeTo(257.6, 0.1));
    expect(t.grid, hasLength(greaterThan(3)));
    expect(t.checkpoints.first.s, 0);
    expect(t.respawns, hasLength(greaterThan(15)));
    expect(t.ramps.where((r) => r.jump), hasLength(1));
    expect(t.ramps.firstWhere((r) => r.jump).gap, isNotNull);
    expect(t.racingLine.length, greaterThan(100));
    expect(t.boostZones, hasLength(2));
    expect(t.barriers.where((b) => !b.solid).map((b) => b.style).toSet(), {
      'posts',
    });
  });

  test('the spots to put a car back are on roads, clear, facing along', () {
    for (final id in areaIds) {
      final a = area(id);
      for (final s in a.resetSpots) {
        expect(
          a.surfaceBelow(s.position.x, s.position.z, s.position.y + 0.4, hit),
          isTrue,
        );
        expect(hit.surface.road, isTrue, reason: '$id ${s.on}');
        expect(hit.surface.kind, SurfaceKind.hard);
        expect(hit.y, closeTo(s.position.y, 0.05));
        expect(
          wallAt(a, s.position, radius: 1.2),
          isNull,
          reason: '$id ${s.on}',
        );
        expect(s.forward.length, closeTo(1, 1e-6));
        expect(s.forward.y, 0);
      }
      // Every street and track has some, all along it.
      for (final r in a.roads) {
        final mine = a.resetSpots.where((s) => s.on == r.id).toList();
        expect(
          mine.length,
          greaterThan(r.length / 2 * 0.5),
          reason: '$id ${r.id}',
        );
      }
      for (final t in a.tracks) {
        final mine = a.resetSpots.where((s) => s.on == t.id).toList();
        expect(mine.length, greaterThan(t.respawns.length - 3), reason: id);
        expect(mine.every((s) => s.track), isTrue);
      }
    }
  });

  test('areas sit side by side, moved and turned, each in its own space', () {
    final inter = area('interchange'), track = area('track_circuit');
    // The interchange where it is; the track 100 m to the east, 5 m
    // higher and turned a quarter.
    final east = PlacedArea(
      track,
      offset: const Vec3(100, 5, 0),
      yaw: math.pi / 2,
    );
    final world = World([PlacedArea(inter), east]);
    final alone = GroundHit();
    var checked = 0;
    for (final (i, p) in track.tracks.single.centreLine.indexed) {
      if (inGap(track.tracks.single, i * 2.0)) continue;
      final w = east.toWorld(p);
      expect(east.toArea(w).distanceTo(p), lessThan(1e-9));
      expect(world.surfaceBelow(w.x, w.z, w.y + 0.5, hit), isTrue);
      expect(track.surfaceBelow(p.x, p.z, p.y + 0.5, alone), isTrue);
      expect(hit.y, closeTo(alone.y + 5, 1e-6));
      // The normal turns with the area.
      final n = east.directionToWorld(Vec3(alone.nx, alone.ny, alone.nz));
      expect(Vec3(hit.nx, hit.ny, hit.nz).distanceTo(n), lessThan(1e-6));
      expect(hit.surface.finish, alone.surface.finish);
      expect(world.areasAt(w.x, w.z).single, same(east));
      checked++;
    }
    expect(checked, greaterThan(100));
    // The interchange is still itself, bridge and all.
    expect(world.heightsAt(-3, 0), hasLength(2));
    // A barrier of the moved track is where the track now is, and
    // pushes the way it now faces.
    final b = track.tracks.single.barriers.first;
    final foot = b.points[3];
    final w = east.toWorld(foot);
    expect(
      world.deepestWall(
        w.x,
        w.z,
        w.x,
        w.z,
        0.4,
        w.y + 0.3,
        w.y + 1,
        0,
        0,
        wall,
      ),
      isTrue,
    );
    final inside = east.toWorld(Vec3(foot.x + 1.0, foot.y, foot.z));
    final here = WallHit();
    expect(
      world.deepestWall(
        inside.x,
        inside.z,
        inside.x,
        inside.z,
        1.0,
        w.y + 0.3,
        w.y + 1,
        0,
        0,
        here,
      ),
      isTrue,
    );
    final local = WallHit();
    expect(
      track.deepestWall(
        foot.x + 1.0,
        foot.z,
        foot.x + 1.0,
        foot.z,
        1.0,
        foot.y + 0.3,
        foot.y + 1,
        0,
        0,
        local,
      ),
      isTrue,
    );
    final turned = east.directionToWorld(Vec3(local.nx, 0, local.nz));
    expect(here.nx, closeTo(turned.x, 1e-6));
    expect(here.nz, closeTo(turned.z, 1e-6));
    expect(here.depth, closeTo(local.depth, 1e-6));
    // A car lost on the track's side goes back to the track; one on the
    // interchange's side to a road there.
    final lost = world.resetSpot(const Vec3(110, 5, 10))!;
    expect(lost.placed, same(east));
    expect(lost.spot.track, isTrue);
    expect(
      world.surfaceBelow(
        lost.position.x,
        lost.position.z,
        lost.position.y + 0.4,
        hit,
      ),
      isTrue,
    );
    expect(hit.y, closeTo(lost.position.y, 0.05));
    expect(world.resetSpot(const Vec3(-20, 0, 30))!.placed.area, same(inter));
  });

  test('all nine cars read from their exports', () {
    final cars = allCars();
    expect(cars.map((c) => c.body).toSet(), {
      'hotHatch',
      'keiTruck',
      'keiVan',
      'tallWagon',
      'roadster',
      'gullwingCoupe',
      'microVan',
      'retroCoupe',
      'kei4x4',
    });
    for (final c in cars) {
      final reason = c.id;
      expect(c.wheels, hasLength(4), reason: reason);
      expect(c.wheels.map((w) => w.node), [
        'wheel.front.left',
        'wheel.front.right',
        'wheel.rear.left',
        'wheel.rear.right',
      ]);
      for (final w in c.wheels) {
        // On the ground, where its name says, the front ones steering.
        expect(w.hub.y, closeTo(w.radius, 1e-6), reason: reason);
        expect(w.left, w.node.endsWith('left'), reason: reason);
        expect(w.front, w.node.contains('front'), reason: reason);
        expect(w.steers, w.front, reason: reason);
        expect(w.radius, inInclusiveRange(0.2, 0.4), reason: reason);
        expect(w.width, inInclusiveRange(0.1, 0.25), reason: reason);
        expect(w.tread, isNotEmpty, reason: reason);
      }
      // The driven wheels are the layout's.
      expect(c.drivenWheels, switch (c.layout) {
        'FF' => 'front',
        '4WD' => 'all',
        _ => 'rear',
      }, reason: reason);
      expect(c.massKg, inInclusiveRange(500, 1300), reason: reason);
      expect(c.powerKw, greaterThan(20), reason: reason);
      expect(c.length, closeTo(3.395, 0.01), reason: reason);
      // The weight's centre agrees with the share on the front wheels.
      final front = c.wheels.first.hub.z, rear = c.wheels.last.hub.z;
      expect(
        (c.centreOfMass.z - rear) / (front - rear),
        closeTo(c.frontShare, 0.01),
        reason: reason,
      );
      expect(c.centreOfMass.y, inInclusiveRange(0.3, 0.8), reason: reason);
    }
  });
}
