/// How a big outdoor area is cut into the tiles of a world file
/// (WORLD_FORMAT.md; world_export.dart writes them): the grid of tiles
/// ([WorldGrid]) and a mesh cut along its lines ([cutMesh]).
///
/// Every mesh is cut by the grid's lines themselves, each triangle the
/// same way whichever tile takes a piece: first by every line across X it
/// spans, lowest first, then each strip by every line across Z. A point
/// made on a line is worked out once, from the two ends of the edge it is
/// on taken lowest first, and both pieces it parts get that very point.
/// So the two sides of a tile's edge hold the same points, normals,
/// picture places and colours, value for value, and a line makes no
/// point on one side that the other side lacks (no T-shaped cracks).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

/// The tiles of a world [width] by [depth] metres (its middle at 0, 0),
/// each [tileSize] a side: columns along +X and rows along +Z, from 0 at
/// the lowest X and Z. A world that is not a whole number of tiles has a
/// narrower last column or row, or, where that would be a sliver (less
/// than a third of a tile), one that much wider; its tiles' middles
/// ([at]) are still a whole tile's.
class WorldGrid {
  WorldGrid(this.width, this.depth, this.tileSize)
    : assert(tileSize > 0),
      columns = _strips(width, tileSize),
      rows = _strips(depth, tileSize);

  /// [tiles] in squares of [n] by [n] of them, the last ones what is left.
  WorldGrid.over(WorldGrid tiles, int n)
    : width = tiles.width,
      depth = tiles.depth,
      tileSize = tiles.tileSize * n,
      columns = (tiles.columns / n).ceil(),
      rows = (tiles.rows / n).ceil();

  static int _strips(double length, double size) {
    final whole = (length / size + 1e-9).floor();
    final left = length - whole * size;
    return math.max(1, whole + (left >= size / 3 - 1e-9 ? 1 : 0));
  }

  final double width, depth, tileSize;
  final int columns, rows;

  int get count => columns * rows;

  /// The line across X before column [c] (and after column `c - 1`).
  double lineX(int c) => -width / 2 + c * tileSize;

  /// The line across Z before row [r].
  double lineZ(int r) => -depth / 2 + r * tileSize;

  /// The tile of column [c], row [r], as one number.
  int index(int c, int r) => r * columns + c;
  int columnOf(int index) => index % columns;
  int rowOf(int index) => index ~/ columns;

  /// A tile's name: `<column>_<row>`.
  String id(int index) => '${columnOf(index)}_${rowOf(index)}';

  /// A tile's middle at height 0: where its file's (0, 0, 0) is.
  Vector3 at(int index) => Vector3(
    lineX(columnOf(index)) + tileSize / 2,
    0,
    lineZ(rowOf(index)) + tileSize / 2,
  );

  /// The ground tile [index] has: x0, z0, x1, z1 (a narrower last one's
  /// as far as a whole tile's would be).
  (double, double, double, double) box(int index) {
    final c = columnOf(index), r = rowOf(index);
    final x1 = lineX(c + 1), z1 = lineZ(r + 1);
    return (
      lineX(c),
      lineZ(r),
      c == columns - 1 ? math.max(x1, width / 2) : x1,
      r == rows - 1 ? math.max(z1, depth / 2) : z1,
    );
  }

  /// The column a thing whose middle is at [x] is in (what is outside
  /// the world is in its outermost tiles).
  int columnAt(double x) => _cell(x, -width / 2, columns);
  int rowAt(double z) => _cell(z, -depth / 2, rows);

  /// The tile a thing whose middle is at [x], [z] is in.
  int tileAt(double x, double z) => index(columnAt(x), rowAt(z));

  int _cell(double v, double from, int n) {
    var k = ((v - from) / tileSize).floor().clamp(0, n - 1);
    // (By the lines themselves, so a point on a line is never a
    // rounding away from it.)
    while (k > 0 && v < from + k * tileSize) {
      k--;
    }
    while (k < n - 1 && v >= from + (k + 1) * tileSize) {
      k++;
    }
    return k;
  }

  /// The first and last of the [n] strips (from [from]) that something
  /// from [lo] to [hi] has a part in: a strip it only touches the line of
  /// is not one, and something lying in a line is in the strip above it.
  (int, int) _span(double lo, double hi, double from, int n) {
    final a = _cell(lo, from, n);
    var b = _cell(hi, from, n);
    if (b > a && hi <= from + b * tileSize) b--;
    return (a, b);
  }
}

/// A corner of a piece being cut: where it is (the world's), its normal,
/// its place in its picture, its colour, and the mesh's own corner it is
/// (-1: one made on a line).
class _Corner {
  _Corner(
    this.x,
    this.y,
    this.z,
    this.nx,
    this.ny,
    this.nz,
    this.u,
    this.v,
    this.a,
    this.r,
    this.g,
    this.b,
    this.source,
  );
  final double x, y, z, nx, ny, nz, u, v, a, r, g, b;
  final int source;

  double along(int axis) => axis == 0 ? x : z;
}

/// The point of the edge from [p] to [q] on the line [c] across [axis]
/// (0: X, 2: Z): worked out from the end lower along the axis, so the
/// edge gives the same point whichever way round it is met.
_Corner _onLine(_Corner p, _Corner q, int axis, double c) {
  if (p.along(axis) > q.along(axis)) (p, q) = (q, p);
  final t = (c - p.along(axis)) / (q.along(axis) - p.along(axis));
  double mix(double a, double b) => a + (b - a) * t;
  var nx = mix(p.nx, q.nx), ny = mix(p.ny, q.ny), nz = mix(p.nz, q.nz);
  final len = math.sqrt(nx * nx + ny * ny + nz * nz);
  if (len > 1e-12) {
    nx /= len;
    ny /= len;
    nz /= len;
  }
  return _Corner(
    axis == 0 ? c : mix(p.x, q.x),
    mix(p.y, q.y),
    axis == 2 ? c : mix(p.z, q.z),
    nx,
    ny,
    nz,
    mix(p.u, q.u),
    mix(p.v, q.v),
    mix(p.a, q.a),
    mix(p.r, q.r),
    mix(p.g, q.g),
    mix(p.b, q.b),
    -1,
  );
}

/// [poly] parted along the line [c] across [axis]: what is below it and
/// what is above (either empty when nothing of it is there; a piece that
/// lies in the line itself is above).
(List<_Corner>, List<_Corner>) _part(List<_Corner> poly, int axis, double c) {
  var below = false, above = false;
  for (final p in poly) {
    final v = p.along(axis);
    if (v < c) below = true;
    if (v > c) above = true;
  }
  if (!below) return (const [], poly);
  if (!above) return (poly, const []);
  final lo = <_Corner>[], hi = <_Corner>[];
  for (var i = 0; i < poly.length; i++) {
    final p = poly[i], q = poly[(i + 1) % poly.length];
    final pv = p.along(axis), qv = q.along(axis);
    if (pv <= c) lo.add(p);
    if (pv >= c) hi.add(p);
    if ((pv < c && qv > c) || (pv > c && qv < c)) {
      final m = _onLine(p, q, axis, c);
      lo.add(m);
      hi.add(m);
    }
  }
  return (lo.length < 3 ? const [] : lo, hi.length < 3 ? const [] : hi);
}

/// [mesh] (its points moved by [dx], [dz] into the world) cut along
/// [grid]'s lines: each tile's piece by the tile's number, in the tile's
/// own metres (the world's less the tile's [WorldGrid.at]), the mesh's
/// own corners kept shared as they were. A tile with nothing of it has
/// no entry. Every triangle is in one tile or cut between the tiles it
/// lies over; none is dropped and none is in two.
///
/// [only]: only that tile's piece (the same piece, value for value, as
/// when every tile's is cut).
Map<int, Mesh> cutMesh(
  Mesh mesh,
  WorldGrid grid, {
  double dx = 0,
  double dz = 0,
  int? only,
}) {
  final pos = mesh.positions, ix = mesh.indices;
  final x0 = -grid.width / 2, z0 = -grid.depth / 2;
  // (A triangle wholly in one tile goes there as it is; the rest are cut.)
  final whole = <int, List<int>>{};
  final pieces = <int, List<List<_Corner>>>{};
  final cols = mesh.colors;

  _Corner corner(int i) {
    final c = cols == null ? 0xFFFFFFFF : cols[i];
    return _Corner(
      pos[i * 3] + dx,
      pos[i * 3 + 1],
      pos[i * 3 + 2] + dz,
      mesh.normals[i * 3],
      mesh.normals[i * 3 + 1],
      mesh.normals[i * 3 + 2],
      mesh.uvs[i * 2],
      mesh.uvs[i * 2 + 1],
      (c >> 24 & 0xFF).toDouble(),
      (c >> 16 & 0xFF).toDouble(),
      (c >> 8 & 0xFF).toDouble(),
      (c & 0xFF).toDouble(),
      i,
    );
  }

  for (var t = 0; t + 2 < ix.length; t += 3) {
    final a = ix[t], b = ix[t + 1], c = ix[t + 2];
    final ax = pos[a * 3] + dx, bx = pos[b * 3] + dx, cx = pos[c * 3] + dx;
    final az = pos[a * 3 + 2] + dz,
        bz = pos[b * 3 + 2] + dz,
        cz = pos[c * 3 + 2] + dz;
    final (c0, c1) = grid._span(
      math.min(ax, math.min(bx, cx)),
      math.max(ax, math.max(bx, cx)),
      x0,
      grid.columns,
    );
    final (r0, r1) = grid._span(
      math.min(az, math.min(bz, cz)),
      math.max(az, math.max(bz, cz)),
      z0,
      grid.rows,
    );
    if (c0 == c1 && r0 == r1) {
      if (only == null || only == grid.index(c0, r0)) {
        (whole[grid.index(c0, r0)] ??= []).add(t);
      }
      continue;
    }
    if (only != null) {
      final oc = grid.columnOf(only), or = grid.rowOf(only);
      if (oc < c0 || oc > c1 || or < r0 || or > r1) continue;
    }
    var rest = [corner(a), corner(b), corner(c)];
    for (var col = c0; col <= c1 && rest.isNotEmpty; col++) {
      var strip = rest;
      if (col < c1) (strip, rest) = _part(rest, 0, grid.lineX(col + 1));
      for (var row = r0; row <= r1 && strip.isNotEmpty; row++) {
        var piece = strip;
        if (row < r1) (piece, strip) = _part(strip, 2, grid.lineZ(row + 1));
        if (piece.length >= 3 &&
            (only == null || only == grid.index(col, row))) {
          (pieces[grid.index(col, row)] ??= []).add(piece);
        }
      }
    }
  }

  // (Which of the mesh's corners a tile has already, and where: one
  // list for every tile, each marking its own.)
  final n = mesh.vertexCount;
  final owner = Int32List(n)..fillRange(0, n, -1);
  final place = Int32List(n);
  final bits = Float32List(8);
  final asInts = Uint32List.sublistView(bits);
  final out = <int, Mesh>{};
  for (final tile in {...whole.keys, ...pieces.keys}.toList()..sort()) {
    final at = grid.at(tile);
    final p = <double>[], nn = <double>[], uv = <double>[];
    final cc = <int>[], ii = <int>[];
    final made = <String, int>{};
    int own(int i) {
      if (owner[i] == tile) return place[i];
      owner[i] = tile;
      place[i] = p.length ~/ 3;
      p
        ..add(pos[i * 3] + dx - at.x)
        ..add(pos[i * 3 + 1])
        ..add(pos[i * 3 + 2] + dz - at.z);
      nn
        ..add(mesh.normals[i * 3])
        ..add(mesh.normals[i * 3 + 1])
        ..add(mesh.normals[i * 3 + 2]);
      uv
        ..add(mesh.uvs[i * 2])
        ..add(mesh.uvs[i * 2 + 1]);
      if (cols != null) cc.add(cols[i]);
      return place[i];
    }

    int put(_Corner c) {
      if (c.source >= 0) return own(c.source);
      final colour =
          c.a.round() << 24 |
          c.r.round() << 16 |
          c.g.round() << 8 |
          c.b.round();
      bits
        ..[0] = c.x - at.x
        ..[1] = c.y
        ..[2] = c.z - at.z
        ..[3] = c.nx
        ..[4] = c.ny
        ..[5] = c.nz
        ..[6] = c.u
        ..[7] = c.v;
      final key = '${asInts.join(',')},$colour';
      return made[key] ??= () {
        p
          ..add(c.x - at.x)
          ..add(c.y)
          ..add(c.z - at.z);
        nn
          ..add(c.nx)
          ..add(c.ny)
          ..add(c.nz);
        uv
          ..add(c.u)
          ..add(c.v);
        if (cols != null) cc.add(colour);
        return p.length ~/ 3 - 1;
      }();
    }

    for (final t in whole[tile] ?? const <int>[]) {
      ii
        ..add(own(ix[t]))
        ..add(own(ix[t + 1]))
        ..add(own(ix[t + 2]));
    }
    for (final piece in pieces[tile] ?? const <List<_Corner>>[]) {
      final first = put(piece[0]);
      for (var k = 1; k + 1 < piece.length; k++) {
        final b = put(piece[k]), c = put(piece[k + 1]);
        // (A sliver with two corners the same point: nothing to draw.)
        if (first == b || b == c || first == c) continue;
        ii
          ..add(first)
          ..add(b)
          ..add(c);
      }
    }
    if (ii.isEmpty) continue;
    out[tile] = Mesh(
      positions: Float32List.fromList(p),
      normals: Float32List.fromList(nn),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList(ii),
      colors: cols == null ? null : Uint32List.fromList(cc),
    );
  }
  return out;
}
