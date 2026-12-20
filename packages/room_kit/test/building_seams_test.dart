// Building meshes have no open seams: no corner of one face lies along
// the side of another (a T-junction), on any building type, with its
// ground floor and upper floors of every kind. Where one did, the two
// faces were drawn along slightly different lines and a hairline crack
// of the sky showed between them (worst in the PS1 look). See
// building_build.dart's _closeSeams; sheet:
// apps/character_creator/tool/building_seams_sheet_test.dart.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// The T-junctions among [meshes] (one space): (where, how many).
(String, int) tJunctions(List<Mesh> meshes) {
  // (Corners on a side to within 0.02 mm: the float precision of the
  // file, well inside the 0.2 mm the builder closes to.)
  const cell = 1.0, eps = 2e-5;
  final cells = <(int, int, int), List<Vector3>>{};
  final seen = <(int, int, int)>{};
  for (final m in meshes) {
    final p = m.positions;
    for (var i = 0; i < p.length; i += 3) {
      final v = Vector3(p[i], p[i + 1], p[i + 2]);
      final k = ((v.x / eps).round(), (v.y / eps).round(), (v.z / eps).round());
      if (!seen.add(k)) continue;
      cells
          .putIfAbsent((
            (v.x / cell).floor(),
            (v.y / cell).floor(),
            (v.z / cell).floor(),
          ), () => [])
          .add(v);
    }
  }
  // (Each corner's neighbours along the sides of the faces it is on.)
  (int, int, int) key(Vector3 v) =>
      ((v.x / eps).round(), (v.y / eps).round(), (v.z / eps).round());
  final next = <(int, int, int), List<Vector3>>{};
  for (final m in meshes) {
    final p = m.positions, ix = m.indices;
    Vector3 at(int k) => Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]);
    for (var t = 0; t < ix.length; t += 3) {
      final c = [at(ix[t]), at(ix[t + 1]), at(ix[t + 2])];
      for (var e = 0; e < 3; e++) {
        next.putIfAbsent(key(c[e]), () => []).add(c[(e + 1) % 3]);
        next.putIfAbsent(key(c[(e + 1) % 3]), () => []).add(c[e]);
      }
    }
  }
  // (Each side's faces' normals: a side inside one flat surface, two
  // faces of it either side, can open no crack, wherever it lies.)
  ((int, int, int), (int, int, int)) side(Vector3 a, Vector3 b) {
    final ka = key(a), kb = key(b);
    return ka.$1 < kb.$1 ||
            (ka.$1 == kb.$1 &&
                (ka.$2 < kb.$2 || (ka.$2 == kb.$2 && ka.$3 < kb.$3)))
        ? (ka, kb)
        : (kb, ka);
  }

  final faces = <((int, int, int), (int, int, int)), List<Vector3>>{};
  for (final m in meshes) {
    final p = m.positions, ix = m.indices;
    Vector3 at(int k) => Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]);
    for (var t = 0; t < ix.length; t += 3) {
      final c = [at(ix[t]), at(ix[t + 1]), at(ix[t + 2])];
      final nm = (c[1] - c[0]).cross(c[2] - c[0]);
      if (nm.length2 < 1e-14) continue;
      nm.normalize();
      for (var e = 0; e < 3; e++) {
        faces.putIfAbsent(side(c[e], c[(e + 1) % 3]), () => []).add(nm);
      }
    }
  }
  bool inside(Vector3 a, Vector3 b) {
    final f = faces[side(a, b)];
    return f != null && f.length == 2 && f[0].dot(f[1]) > 0.9999;
  }

  var n = 0;
  var first = '';
  for (final m in meshes) {
    final p = m.positions, ix = m.indices;
    Vector3 at(int k) => Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]);
    for (var t = 0; t < ix.length; t += 3) {
      final a = at(ix[t]), b = at(ix[t + 1]), c = at(ix[t + 2]);
      if ((b - a).cross(c - a).length2 < 1e-14) continue;
      for (final (u, w) in [(a, b), (b, c), (c, a)]) {
        if (inside(u, w)) continue;
        final e = w - u;
        final l2 = e.length2, l = math.sqrt(l2);
        int lo(double x, double y) => ((math.min(x, y) - eps) / cell).floor();
        int hi(double x, double y) => ((math.max(x, y) + eps) / cell).floor();
        for (var cx = lo(u.x, w.x); cx <= hi(u.x, w.x); cx++) {
          for (var cy = lo(u.y, w.y); cy <= hi(u.y, w.y); cy++) {
            for (var cz = lo(u.z, w.z); cz <= hi(u.z, w.z); cz++) {
              for (final q in cells[(cx, cy, cz)] ?? const <Vector3>[]) {
                final s = (q - u).dot(e) / l2;
                if (s * l <= eps || (1 - s) * l <= eps) continue;
                if ((u + e * s - q).length > eps) continue;
                // (Only a seam when a face's side runs on from it along
                // this one: a corner merely touching a face is not.)
                final along = (next[key(q)] ?? const <Vector3>[]).any((x) {
                  final sx = (x - u).dot(e) / l2;
                  return (u + e * sx - x).length <= eps &&
                      (x - q).length > eps &&
                      !inside(q, x);
                });
                if (!along) continue;
                if (n == 0) {
                  first =
                      '$q on $u-$w in mesh ${meshes.indexOf(m)} of ${meshes.length}';
                }
                n++;
              }
            }
          }
        }
      }
    }
  }
  return (first, n);
}

void main() {
  const lot = RoomDesign(
    name: 'Lot',
    width: 160,
    depth: 160,
    floor: 'phConcrete',
    outdoor: true,
  );

  // Each building's groups of meshes in one space: a part's own pieces
  // (its sign, screen and ground slab are apart from its walls).
  List<List<Mesh>> groups(RoomPart root) {
    final out = <List<Mesh>>[];
    void walk(RoomPart p) {
      final ms = [
        for (final c in p.children)
          if (c.mesh != null &&
              !c.name.endsWith('_ground') &&
              !c.name.contains('_sign') &&
              !c.name.contains('_screen'))
            c.mesh!,
      ];
      if (ms.isNotEmpty) out.add(ms);
      p.children.forEach(walk);
    }

    walk(root);
    return out;
  }

  void check(AreaBuilding b0, String what) {
    final (cx, cz) = b0.cells;
    final b = b0.copyWith(x: (160 - cx) ~/ 2, z: (160 - cz) ~/ 2);
    final d = repairRoom(lot.copyWith(buildings: [b]));
    if (d.buildings.isEmpty) return;
    final m = buildRoomModel(d);
    final part = m.root.all.firstWhere((p) => p.name == 'building_b');
    for (final g in groups(part)) {
      final (where, n) = tJunctions(g);
      expect(n, 0, reason: '$what: $n T-junctions, e.g. $where');
    }
  }

  test('every building type: no T-junctions', () {
    for (final t in BuildingType.values) {
      check(t.make('b', 0, 0), t.name);
    }
  });

  test('the exported .glb keeps every building seam-free', () async {
    for (final t in BuildingType.values) {
      final b0 = t.make('b', 0, 0);
      final (cx, cz) = b0.cells;
      final b = b0.copyWith(x: (160 - cx) ~/ 2, z: (160 - cz) ~/ 2);
      final d = repairRoom(lot.copyWith(buildings: [b]));
      if (d.buildings.isEmpty) continue;
      final root = await loadGltf(exportRoomGlb(d));
      Node? find(Node n) {
        if (n.name == 'building_b') return n;
        for (final c in n.children) {
          final f = find(c);
          if (f != null) return f;
        }
        return null;
      }

      final part = find(root);
      expect(part, isNotNull, reason: t.name);
      // (Each finish a node, its mesh in a node under it; a part's
      // finishes one group, in its own space: a terrace's houses each.)
      final groups = <List<Mesh>>[];
      void walk(Node p) {
        final ms = [
          for (final c in p.children)
            if (!c.name.endsWith('_ground') &&
                !c.name.contains('_sign') &&
                !c.name.contains('_screen'))
              for (final m in c.children)
                if (m.mesh != null) m.mesh!,
        ];
        if (ms.isNotEmpty) groups.add(ms);
        p.children.forEach(walk);
      }

      walk(part!);
      expect(groups, isNotEmpty, reason: t.name);
      for (final ms in groups) {
        final (where, n) = tJunctions(ms);
        expect(n, 0, reason: '${t.name} (.glb): $n T-junctions, e.g. $where');
      }
    }
  });

  test('every ground floor and upper floor kind: no T-junctions', () {
    for (final t in [BuildingType.house, BuildingType.cityBlock]) {
      final b = t.make('b', 0, 0);
      for (final g in GroundFloor.values) {
        check(b.copyWith(ground: g), '${t.name} ${g.name}');
      }
      for (final u in UpperFloors.values) {
        check(b.copyWith(upper: u), '${t.name} ${u.name}');
      }
    }
  });
}
