// A mesh cut along a world's grid (world_cut.dart): every triangle is in
// one tile or cut between the tiles it lies over, nothing dropped and
// nothing doubled; the pieces on the two sides of a line share its
// points, value for value; a triangle lying in a line is in one tile.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

double _area(Mesh m) {
  var sum = 0.0;
  final p = m.positions, ix = m.indices;
  for (var t = 0; t + 2 < ix.length; t += 3) {
    final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
    final u = Vector3(p[b] - p[a], p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]);
    final v = Vector3(p[c] - p[a], p[c + 1] - p[a + 1], p[c + 2] - p[a + 2]);
    sum += u.cross(v).length / 2;
  }
  return sum;
}

/// A rolling sheet of [n] by [n] squares [step] a side from ([x0], [z0]),
/// its squares not on the grid's lines, with normals, picture places and
/// colours that change from corner to corner.
Mesh _sheet(int n, double step, double x0, double z0) {
  final p = <double>[], nn = <double>[], uv = <double>[];
  final c = <int>[], ix = <int>[];
  for (var j = 0; j <= n; j++) {
    for (var i = 0; i <= n; i++) {
      final x = x0 + i * step, z = z0 + j * step;
      p.addAll([x, math.sin(x * 0.7) + math.cos(z * 0.4), z]);
      final normal = Vector3(
        -0.7 * math.cos(x * 0.7),
        1,
        0.4 * math.sin(z * 0.4),
      )..normalize();
      nn.addAll([normal.x, normal.y, normal.z]);
      uv.addAll([x / 4, z / 4]);
      c.add(
        0xFF000000 | (i * 9 % 256) << 16 | (j * 7 % 256) << 8 | (i + j) % 256,
      );
    }
  }
  for (var j = 0; j < n; j++) {
    for (var i = 0; i < n; i++) {
      final a = j * (n + 1) + i;
      ix.addAll([a, a + n + 2, a + 1, a, a + n + 1, a + n + 2]);
    }
  }
  return Mesh(
    positions: Float32List.fromList(p),
    normals: Float32List.fromList(nn),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(ix),
    colors: Uint32List.fromList(c),
  );
}

/// The sides of [m]'s triangles lying in the line where [axis] is [at]:
/// each as its two ends, every value of them.
Set<String> _sides(Mesh m, int axis, double at) {
  String end(int i) => [
    m.positions[i * 3 + (axis == 0 ? 2 : 0)] + 0.0,
    m.positions[i * 3 + 1] + 0.0,
    for (var k = 0; k < 3; k++) m.normals[i * 3 + k] + 0.0,
    m.uvs[i * 2] + 0.0,
    m.uvs[i * 2 + 1] + 0.0,
    m.colors![i],
  ].join(',');
  final out = <String>{};
  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    for (var k = 0; k < 3; k++) {
      final a = m.indices[t + k], b = m.indices[t + (k + 1) % 3];
      if (m.positions[a * 3 + axis] != at || m.positions[b * 3 + axis] != at) {
        continue;
      }
      final ea = end(a), eb = end(b);
      out.add(ea.compareTo(eb) < 0 ? '$ea > $eb' : '$eb > $ea');
    }
  }
  return out;
}

void main() {
  test(
    'the grid: columns along +X, rows along +Z, the last one what is left',
    () {
      final g = WorldGrid(112, 60, 32);
      expect([g.columns, g.rows, g.count], [4, 2, 8]);
      expect(g.id(g.index(3, 1)), '3_1');
      expect(g.at(g.index(0, 0)), Vector3(-40, 0, -14));
      expect(g.at(g.index(3, 1)), Vector3(56, 0, 18));
      expect(g.lineX(1), -24);
      // (A thing on a line is in the tile above it; outside, the nearest.)
      expect(g.tileAt(-24, -30), g.index(1, 0));
      expect(g.tileAt(-24.001, 2), g.index(0, 1));
      expect(g.tileAt(-500, 500), g.index(0, 1));
      expect(g.tileAt(49.9, 0), g.index(3, 0));
      expect(g.box(g.index(3, 1)), (40, 2, 72, 34));
      expect(WorldGrid(96, 96, 96).count, 1);
      // (Less than a third of a tile left over: no sliver, the last one is
      // that much wider. 200 m is two tiles and 8 m.)
      final w = WorldGrid(200, 224, 96);
      expect([w.columns, w.rows], [2, 3]);
      expect(w.box(w.index(1, 0)), (-4, -112, 100, -16));
      expect(w.at(w.index(1, 0)), Vector3(44, 0, -64));
      expect(w.tileAt(99, 0), w.index(1, 1));
      expect(WorldGrid(40, 40, 96).count, 1);
      // (A far block has its tiles, however wide the last are.)
      final b = WorldGrid.over(WorldGrid(400, 500, 96), 4);
      expect([b.columns, b.rows], [1, 2]);
      expect(WorldGrid(2000, 2000, 96).columns, 21);
    },
  );

  test('a sheet cut in tiles: all of it, once, the lines shared', () {
    final grid = WorldGrid(40, 40, 8);
    // (Squares of 0.7 m from an odd corner: the lines cut nearly all of
    // those they cross, and some corners of tiles fall inside triangles.)
    final sheet = _sheet(60, 0.7, -20.3, -20.9);
    final cut = cutMesh(sheet, grid);
    expect(cut.keys.toSet(), {for (var i = 0; i < grid.count; i++) i});
    var area = 0.0, triangles = 0;
    for (final e in cut.entries) {
      final at = grid.at(e.key);
      final m = e.value;
      area += _area(m);
      triangles += m.triangleCount;
      // (In its own tile, in the tile's own metres; what is outside the
      // world is in the outermost tiles.)
      final c = grid.columnOf(e.key), r = grid.rowOf(e.key);
      for (var i = 0; i < m.positions.length; i += 3) {
        final x = m.positions[i], z = m.positions[i + 2];
        if (c > 0) expect(x, greaterThanOrEqualTo(-4));
        if (c < grid.columns - 1) expect(x, lessThanOrEqualTo(4));
        if (r > 0) expect(z, greaterThanOrEqualTo(-4));
        if (r < grid.rows - 1) expect(z, lessThanOrEqualTo(4));
        // (On the sheet: its height is the sheet's there, to the cut's
        // straight line across a square.)
        final wx = x + at.x, wz = z + at.z;
        expect(
          m.positions[i + 1],
          closeTo(math.sin(wx * 0.7) + math.cos(wz * 0.4), 0.05),
        );
      }
      // (No triangle of no size, and none turned over.)
      for (var t = 0; t < m.indices.length; t += 3) {
        final a = m.indices[t] * 3, b = m.indices[t + 1] * 3;
        final k = m.indices[t + 2] * 3;
        final p = m.positions;
        final up = Vector3(
          p[b] - p[a],
          p[b + 1] - p[a + 1],
          p[b + 2] - p[a + 2],
        ).cross(Vector3(p[k] - p[a], p[k + 1] - p[a + 1], p[k + 2] - p[a + 2]));
        expect(up.y, greaterThanOrEqualTo(0));
      }
    }
    expect(area, closeTo(_area(sheet), _area(sheet) * 1e-6));
    expect(triangles, greaterThan(sheet.triangleCount));
    var shared = 0;
    for (var i = 0; i < grid.count; i++) {
      final c = grid.columnOf(i), r = grid.rowOf(i);
      if (c < grid.columns - 1) {
        final a = _sides(cut[i]!, 0, 4),
            b = _sides(cut[grid.index(c + 1, r)]!, 0, -4);
        expect(a, b, reason: '${grid.id(i)} right');
        expect(a, isNotEmpty);
        shared += a.length;
      }
      if (r < grid.rows - 1) {
        final a = _sides(cut[i]!, 2, 4),
            b = _sides(cut[grid.index(c, r + 1)]!, 2, -4);
        expect(a, b, reason: '${grid.id(i)} front');
        shared += a.length;
      }
    }
    expect(shared, greaterThan(600));
  });

  test('triangles in one tile stay as they are, their corners shared', () {
    final grid = WorldGrid(16, 16, 8);
    // (Squares of 1 m on the lines: none is cut.)
    final sheet = _sheet(16, 1, -8, -8);
    final cut = cutMesh(sheet, grid);
    expect(cut, hasLength(4));
    for (final m in cut.values) {
      expect(m.triangleCount, sheet.triangleCount ~/ 4);
      expect(m.vertexCount, 81);
    }
  });

  test('a triangle lying in a line is in one tile, the one above', () {
    final grid = WorldGrid(16, 16, 8);
    // (A wall's face standing in the line x = 0, and one in z = 0.)
    final wall = Mesh(
      positions: Float32List.fromList([
        0, 0, -3, 0, 0, -1, 0, 2, -1, //
        2, 0, 0, 4, 0, 0, 4, 2, 0,
      ]),
      normals: Float32List.fromList([
        1, 0, 0, 1, 0, 0, 1, 0, 0, //
        0, 0, 1, 0, 0, 1, 0, 0, 1,
      ]),
      uvs: Float32List(12),
      indices: Uint32List.fromList([0, 1, 2, 3, 4, 5]),
    );
    final cut = cutMesh(wall, grid);
    expect(cut.keys.toSet(), {grid.index(1, 0), grid.index(1, 1)});
    expect(cut[grid.index(1, 0)]!.triangleCount, 1);
    expect(cut[grid.index(1, 1)]!.triangleCount, 1);
    // (A mesh moved into the world by its part: cut where it lands.)
    final moved = cutMesh(wall, grid, dx: -5, dz: 1);
    expect(moved.keys.toSet(), {grid.index(0, 0), grid.index(0, 1)});
    expect(moved[grid.index(0, 0)]!.positions.sublist(0, 3), [-1, 0, 2]);
  });
}
