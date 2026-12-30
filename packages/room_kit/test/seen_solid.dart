// In a room's exported file: is what a game is told is solid
// ([roomSolids]) what is seen, no wall nobody sees and no hole anyone
// could see out through? [seenIsSolid] sends rays through its air.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

typedef RoomTri = (Vector3, Vector3, Vector3, String);

/// Every triangle of the room itself in its exported file, by node.
Future<List<RoomTri>> drawnRoom(RoomDesign d) async {
  final out = <RoomTri>[];
  void walk(Node n, Matrix4 at, String of) {
    // (Not the things standing in it or hung on its walls.)
    if (n.name.startsWith('obj_')) return;
    // (Nor mouldings, rails and light cast on it: no game stops at them.)
    if (n.name.contains('_trim') || n.name.contains('_cast')) return;
    final m = at * n.local;
    final name = n.name.startsWith(RegExp('floor|pit_|wall_|ceiling|deck_'))
        ? n.name
        : of;
    final mesh = n.mesh;
    if (mesh != null && !name.contains('_liquid') && name.isNotEmpty) {
      Vector3 v(int i) => m.transformed3(
        Vector3(
          mesh.positions[i * 3],
          mesh.positions[i * 3 + 1],
          mesh.positions[i * 3 + 2],
        ),
      );
      for (var i = 0; i < mesh.indices.length; i += 3) {
        out.add((
          v(mesh.indices[i]),
          v(mesh.indices[i + 1]),
          v(mesh.indices[i + 2]),
          name,
        ));
      }
    }
    for (final c in n.children) {
      walk(c, m, name);
    }
  }

  walk((await loadGltfModel(exportRoomGlb(d))).node, Matrix4.identity(), '');
  return out;
}

/// How far along [dir] from [o] triangle [t] is (null: missed).
double? rayHit(Vector3 o, Vector3 dir, RoomTri t) {
  final e1 = t.$2 - t.$1, e2 = t.$3 - t.$1;
  final p = dir.cross(e2);
  final det = e1.dot(p);
  if (det.abs() < 1e-12) return null;
  final s = o - t.$1;
  final u = s.dot(p) / det;
  if (u < -1e-7 || u > 1 + 1e-7) return null;
  final q = s.cross(e1);
  final v = dir.dot(q) / det;
  if (v < -1e-7 || u + v > 1 + 1e-7) return null;
  final k = e2.dot(q) / det;
  return k > 1e-6 ? k : null;
}

/// How far along [dir] from [o] the solid [s] starts (0: inside it;
/// null: missed). A wedge is its box cut by its slope.
double? _solid(Vector3 o, Vector3 dir, Map<String, Object?> s) {
  final lo = (s['min']! as List).cast<num>(),
      hi = (s['max']! as List).cast<num>();
  var a = 0.0, b = double.infinity;
  bool cut(double at, double by) {
    // (Inside where at + by·k <= 0.)
    if (by.abs() < 1e-12) return at <= 1e-9;
    final k = -at / by;
    by > 0 ? b = math.min(b, k) : a = math.max(a, k);
    return a <= b;
  }

  for (var i = 0; i < 3; i++) {
    if (!cut(o[i] - hi[i], dir[i]) || !cut(lo[i] - o[i], -dir[i])) return null;
  }
  if (s['shape'] == 'wedge') {
    // Height over the slope: the top on one side, the foot on the other.
    // `down` points from the top to the foot.
    final down = (s['down']! as List).cast<num>();
    final axis = down[0] != 0 ? 0 : 2;
    final up = down[axis] < 0;
    final run = hi[axis] - lo[axis], rise = hi[1] - lo[1];
    final g = (up ? 1 : -1) * rise / run;
    final from = up ? lo[axis] : hi[axis];
    if (!cut(o[1] - lo[1] - g * (o[axis] - from), dir[1] - g * dir[axis])) {
      return null;
    }
  }
  return a;
}

/// Rays from the air of [d] in all directions: each meets something
/// drawn, and what a game is told is solid starts where it is seen to.
/// [over]: from over a yard's walls and outside them.
Future<void> seenIsSolid(
  RoomDesign d, {
  int rays = 2500,
  bool over = false,
}) async {
  final drawn = await drawnRoom(d);
  final solids = roomSolids(d);
  final rnd = math.Random(7);
  final wrong = <String>[];
  // Whether [p] is in a step, which stands up out of its flight's slope.
  bool inStep(Vector3 p) => solids.any((s) {
    if (s['shape'] != 'wedge') return false;
    final foot = (s['min']! as List<double>)[1];
    if (p.y < foot) return false;
    final low = Vector3(p.x, math.max(foot, p.y - 0.24), p.z);
    return _solid(low, Vector3(0, 1, 0), s) == 0;
  });
  var met = 0;
  for (var tries = 0; met < rays && tries < rays * 20; tries++) {
    final x = (rnd.nextDouble() - 0.5) * (d.widthM + (over ? 6 : 0));
    final z = (rnd.nextDouble() - 0.5) * (d.depthM + (over ? 6 : 0));
    final cx = ((x + d.widthM / 2) / RoomDesign.cell).floor();
    final cz = ((z + d.depthM / 2) / RoomDesign.cell).floor();
    if (!over && !d.isFloor(cx, cz)) continue;
    final low = d.pitAt(cx, cz)?.built ?? 0;
    // (Under where an arch springs from.)
    final top = d.height - vaultRise(d).$2;
    final y = over
        ? d.height + 0.05 + rnd.nextDouble() * 3
        : rnd.nextDouble() * (top + low) - low;
    final o = Vector3(x, y, z);
    final dir = Vector3(
      rnd.nextDouble() * 2 - 1,
      rnd.nextDouble() * 2 - 1,
      rnd.nextDouble() * 2 - 1,
    );
    if (dir.length < 0.1) continue;
    dir.normalize();
    double? solid;
    var of = '';
    for (final s in solids) {
      final k = _solid(o, dir, s);
      if (k != null && (solid == null || k < solid)) {
        solid = k;
        of = '${s['of']}${s['shape'] ?? ''}';
      }
    }
    // (In a step, which stands up out of its flight's slope.)
    if (solid == 0 || inStep(o)) continue;
    double? seen;
    var name = '';
    for (final t in drawn) {
      final k = rayHit(o, dir, t);
      if (k != null && (seen == null || k < seen)) {
        seen = k;
        name = t.$4;
      }
    }
    // (Round a yard, down past it: what is under its ground is not seen
    // from anywhere in it.)
    if (over && solid != null && dir.y < 0) {
      final p = o + dir * (o.y / -dir.y + 0.01);
      final fx = ((p.x + d.widthM / 2) / RoomDesign.cell).floor();
      final fz = ((p.z + d.depthM / 2) / RoomDesign.cell).floor();
      if (solid > (p - o).length && !d.isFloor(fx, fz)) continue;
    }
    // (Over the very edge of a flight's slope: it only just clips it.)
    if (of.endsWith('wedge') &&
        !solids.any(
          (s) =>
              '${s['of']}wedge' == of &&
              s['shape'] == 'wedge' &&
              _solid(o + Vector3(0, 0.02, 0), dir, s) != null,
        )) {
      continue;
    }
    // (A step's nose, up out of its flight's slope.)
    if (seen != null && name.endsWith('_build')) {
      final p = o + dir * seen;
      if (inStep(p + dir * 0.02) || inStep(p - dir * 0.02)) continue;
    }
    // (Up into a yard's sky, or past it.)
    if (d.openSky && solid == null && seen == null) continue;
    met++;
    String at() => 'from $o along $dir: solid $of $solid, seen $name $seen';
    // Out through a doorway?
    bool out() => d.openings.any((w) {
      final along = w.wall.alongX;
      final at = switch (w.wall) {
        RoomWall.back => -d.depthM / 2,
        RoomWall.front => d.depthM / 2,
        RoomWall.left => -d.widthM / 2,
        RoomWall.right => d.widthM / 2,
      };
      final k = (at - (along ? o.z : o.x)) / (along ? dir.z : dir.x);
      if (k <= 0) return false;
      final p = o + dir * k;
      final a =
          (along ? p.x + d.widthM / 2 : p.z + d.depthM / 2) / RoomDesign.cell;
      // (A tall window's surround stands out round it.)
      final m = w.styleInfo?.tall == null ? 0.1 : 0.4;
      return a > w.at - m &&
          a < w.at + w.width + m &&
          p.y < openingHole(d, w.id)!.top + math.max(0.1, m / 2);
    });
    if (solid == null || seen == null) {
      final dark = d.pits.any(
        (p) => p.bottomless && name == 'pit_${p.id}_floor',
      );
      if (!dark && !out()) wrong.add('open ${at()}');
      continue;
    }
    if ((seen - solid).abs() <= 0.02) continue;
    // (A broken wall's stones lean 3 cm either side of their edges: a ray
    // past one meets what the boxes have a hair to one side of it.)
    if (d.crumbled &&
        [(0.05, 0.0), (-0.05, 0.0), (0.0, 0.05), (0.0, -0.05)].any((m) {
          final hits = [
            for (final s in solids) ?_solid(o + Vector3(m.$1, 0, m.$2), dir, s),
          ];
          return hits.isNotEmpty &&
              (hits.reduce(math.min) - seen!).abs() <= 0.15;
        })) {
      continue;
    }
    if (d.pits.any((p) => p.bottomless && name == 'pit_${p.id}_floor')) {
      continue;
    }
    // (Steps stand up to a step over their slope, an arch a little under
    // its strips, a door's frame and leaf in its wall.)
    final p = o + dir * seen;
    double off(Map<String, Object?> s) {
      final lo = (s['min']! as List).cast<num>();
      final hi = (s['max']! as List).cast<num>();
      var sum = 0.0;
      for (var i = 0; i < 3; i++) {
        final v = math.max(0.0, math.max(lo[i] - p[i], p[i] - hi[i]));
        sum += v * v;
      }
      return math.sqrt(sum);
    }

    if (name == 'ceiling' && seen < solid && solids.any((s) => off(s) < 0.2)) {
      continue;
    }
    if (out()) continue;
    // (A window's surround and sill, round its hole.)
    if (name.startsWith('wall_') &&
        d.openings.any((w) {
          if (w.styleInfo?.tall == null) return false;
          final hole = openingHole(d, w.id)!;
          final along = w.wall.alongX;
          final off = switch (w.wall) {
            RoomWall.back => p.z + d.depthM / 2,
            RoomWall.front => d.depthM / 2 - p.z,
            RoomWall.left => p.x + d.widthM / 2,
            RoomWall.right => d.widthM / 2 - p.x,
          };
          final a = along ? p.x + d.widthM / 2 : p.z + d.depthM / 2;
          return off < 0.15 &&
              a > w.at / 2 - 0.05 &&
              a < (w.at + w.width) / 2 + 0.05 &&
              p.y > hole.bottom - 0.15 &&
              p.y < hole.top + 0.2;
        })) {
      continue;
    }
    wrong.add(at());
  }
  expect(met, rays);
  expect(wrong, isEmpty, reason: '${wrong.length} of $met rays');
}
