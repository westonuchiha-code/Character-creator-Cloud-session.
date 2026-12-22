// The shoreline (water.dart's dig, terrain_build.dart's water): the water
// drawn follows each lake's and river's edge smoothly, with no jogs where
// the terrain's 1 m squares happen to cross it. Round every edge, a point
// every 25 cm: where the water drawn ends along the way out there may bend
// in or out smoothly (land a street graded higher reaches into it) but
// never jump. The lakeside town's lake as it is and made a beach with a
// flat shore, a lake and a river on rolling land (bank and flat beach),
// and a big flat beach.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'walk_height_test.dart' show slope;

/// The water part `water_<id>` of [m] (null: none).
RoomPart? _water(RoomPart p, String id) {
  if (p.name == 'water_$id') return p;
  for (final c in p.children) {
    final f = _water(c, id);
    if (f != null) return f;
  }
  return null;
}

/// Whether ([x], [z]) lies under a triangle of [p]'s mesh (seen from
/// above; its positions are room space).
bool _covered(RoomPart p, double x, double z) {
  final m = p.mesh!;
  final pos = m.positions, ix = m.indices;
  for (var t = 0; t < ix.length; t += 3) {
    final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
    final ax = pos[a], az = pos[a + 2];
    final bx = pos[b], bz = pos[b + 2];
    final cx = pos[c], cz = pos[c + 2];
    double side(double px, double pz, double qx, double qz) =>
        (qx - px) * (z - pz) - (qz - pz) * (x - px);
    final s1 = side(ax, az, bx, bz);
    final s2 = side(bx, bz, cx, cz);
    final s3 = side(cx, cz, ax, az);
    if ((s1 >= 0 && s2 >= 0 && s3 >= 0) || (s1 <= 0 && s2 <= 0 && s3 <= 0)) {
      return true;
    }
  }
  return false;
}

/// Where the water drawn ends along the way out of the water at [e]
/// (metres from the edge, out positive; null: not found within 1.2 m).
double? _drawnEdge(RoomPart p, WaterEdgePoint e) {
  double? last;
  for (var k = -24; k <= 24; k++) {
    final o = k * 0.05;
    final wet = _covered(p, e.x + e.nx * o, e.z + e.nz * o);
    if (wet) {
      last = o;
    } else if (last != null) {
      return last;
    }
  }
  return last;
}

/// The jogs in [d]'s shorelines: where, between two points of an edge
/// 25 cm apart, the water drawn ends more than [jump] metres further in
/// or out (a smooth bend in or out is not one; the 1 m squares' own
/// corners make up to a quarter metre: measured 2026-12-21, the step the
/// land used to take at the edge made jumps of 0.3 to 0.6 m on a flat
/// beach).
List<String> shoreJogs(RoomDesign d, {double jump = 0.3}) {
  final m = buildRoomModel(d);
  final bad = <String>[];
  for (final ws in waterShapesOf(d)) {
    final p = _water(m.root, ws.water.id)!;
    for (final run in ws.edgeRuns(0.25)) {
      double? before;
      for (final e in run) {
        // (Not where the room ends.)
        if (e.x.abs() > d.widthM / 2 - 1.5 || e.z.abs() > d.depthM / 2 - 1.5) {
          before = null;
          continue;
        }
        final o = _drawnEdge(p, e);
        if (o != null && before != null && (o - before).abs() > jump) {
          bad.add(
            '${ws.water.id}: at (${_f(e.x)}, ${_f(e.z)}) the water drawn '
            'ends ${_f(before)} then ${_f(o)} m out',
          );
        }
        before = o;
      }
    }
  }
  return bad;
}

String _f(double v) => v.toStringAsFixed(2);

void main() {
  test('the lakeside town: its lake as it is, and made a beach', () {
    expect(shoreJogs(townEdgeSample), isEmpty);
    final beach = townEdgeSample.copyWith(
      waters: [
        for (final w in townEdgeSample.waters)
          w.copyWith(shore: 'phSandWhite', beach: 5, wet: 1, flat: true),
      ],
    );
    expect(shoreJogs(beach), isEmpty);
  });

  test('a lake and a river on rolling land; a big flat beach', () {
    const base = RoomDesign(
      name: 'Valley',
      width: 80,
      depth: 80,
      floor: 'phGrass',
      outdoor: true,
    );
    final land = slope(
      base,
      (i, j) => math.sin(i * 0.25) * 0.8 + math.cos(j * 0.3) * 0.6 - j * 0.12,
    );
    for (final flat in [false, true]) {
      final d = repairRoom(
        base.copyWith(
          terrain: () => land,
          waters: [
            RoomWater(
              id: 'pond',
              points: const [(30, 24)],
              width: 12,
              length: 9,
              flat: flat,
            ),
            RoomWater(
              id: 'brook',
              kind: WaterKind.river,
              points: const [(4, 40), (24, 52), (48, 60), (76, 74)],
              width: 3,
              depth: 0.8,
              beach: 2,
              flat: flat,
            ),
          ],
        ),
      );
      expect(shoreJogs(d), isEmpty, reason: 'flat: $flat');
    }
    var cove = const RoomDesign(
      name: 'Cove',
      width: 60,
      depth: 60,
      floor: 'phSandWhite',
      outdoor: true,
    );
    cove = repairRoom(
      cove.copyWith(
        terrain: () => RoomTerrain.flat(cove),
        waters: const [
          RoomWater(
            id: 'sea',
            points: [(30, 46)],
            width: 26,
            length: 12,
            beach: 5,
            flat: true,
          ),
        ],
      ),
    );
    expect(shoreJogs(cove), isEmpty);
  });
}
