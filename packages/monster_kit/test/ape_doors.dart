// The junkyard ape's forearm doors against all the rest of it, by their
// own triangles: how much of a cut line shows where one goes through
// another piece. Shared by tool/junk_ape_doors_test.dart, which works
// out the doors' ways, and junk_ape_doors_test.dart, which checks them.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:monster_kit/monster_kit.dart';

/// Triangles as flat numbers (9 a triangle), and each one's box (6).
class Tris {
  Tris(this.p, [int? solid])
    : solid = solid ?? p.length ~/ 9,
      box = Float64List(p.length ~/ 9 * 6) {
    for (var t = 0; t < p.length ~/ 9; t++) {
      for (var a = 0; a < 3; a++) {
        final x = p[t * 9 + a], y = p[t * 9 + 3 + a], z = p[t * 9 + 6 + a];
        final lo = math.min(x, math.min(y, z)),
            hi = math.max(x, math.max(y, z));
        box[t * 6 + a] = lo;
        box[t * 6 + 3 + a] = hi;
        if (lo < all[a]) all[a] = lo;
        if (hi > all[3 + a]) all[3 + a] = hi;
      }
    }
  }

  /// Of [meshes], the first one solid and the rest glass.
  factory Tris.of(List<Mesh> meshes) => Tris(
    Float64List.fromList([
      for (final m in meshes)
        for (final i in m.indices)
          for (var a = 0; a < 3; a++) m.positions[i * 3 + a],
    ]),
    meshes.first.indices.length ~/ 3,
  );

  final Float64List p, box;

  /// How many of them, from the first, are solid (the rest are glass).
  final int solid;
  final all = Float64List.fromList([1e9, 1e9, 1e9, -1e9, -1e9, -1e9]);

  Tris under(Matrix4 m) {
    final s = m.storage, o = Float64List(p.length);
    for (var i = 0; i < p.length; i += 3) {
      final x = p[i], y = p[i + 1], z = p[i + 2];
      o[i] = s[0] * x + s[4] * y + s[8] * z + s[12];
      o[i + 1] = s[1] * x + s[5] * y + s[9] * z + s[13];
      o[i + 2] = s[2] * x + s[6] * y + s[10] * z + s[14];
    }
    return Tris(o, solid);
  }
}

bool _apart(Float64List a, int i, Float64List b, int j) =>
    a[i] > b[j + 3] ||
    b[j] > a[i + 3] ||
    a[i + 1] > b[j + 4] ||
    b[j + 1] > a[i + 4] ||
    a[i + 2] > b[j + 5] ||
    b[j + 2] > a[i + 5];

/// How deep the last [cutLine] went, glass left out (m), as apeClash measures it: an edge
/// of one beyond a face of the other.
double cutDepth = 0;

/// How long the line is where [a] and [b] go through each other (m).
double cutLine(Tris a, Tris b) {
  cutDepth = 0;
  if (_apart(a.all, 0, b.all, 0)) return 0;
  final hits = Float64List(18);
  var sum = 0.0;
  for (var i = 0; i < a.box.length; i += 6) {
    if (_apart(a.box, i, b.all, 0)) continue;
    for (var j = 0; j < b.box.length; j += 6) {
      if (_apart(a.box, i, b.box, j)) continue;
      final x = i ~/ 6 * 9, y = j ~/ 6 * 9;
      final was = cutDepth;
      var n = _edges(a.p, x, b.p, y, hits, 0);
      n = _edges(b.p, y, a.p, x, hits, n);
      if (i ~/ 6 >= a.solid || j ~/ 6 >= b.solid) cutDepth = was;
      var far = 0.0;
      for (var u = 0; u < n; u += 3) {
        for (var v = u + 3; v < n; v += 3) {
          final dx = hits[u] - hits[v],
              dy = hits[u + 1] - hits[v + 1],
              dz = hits[u + 2] - hits[v + 2];
          far = math.max(far, dx * dx + dy * dy + dz * dz);
        }
      }
      sum += math.sqrt(far);
    }
  }
  return sum;
}

/// Where the edges of the triangle at [x] in [e] go through the one at
/// [y] in [t], put into [out] from [n] on; how full it then is.
int _edges(Float64List e, int x, Float64List t, int y, Float64List out, int n) {
  final ax = t[y], ay = t[y + 1], az = t[y + 2];
  final ux = t[y + 3] - ax, uy = t[y + 4] - ay, uz = t[y + 5] - az;
  final vx = t[y + 6] - ax, vy = t[y + 7] - ay, vz = t[y + 8] - az;
  final nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
  final nn = nx * nx + ny * ny + nz * nz;
  if (nn < 1e-16) return n;
  for (var k = 0; k < 3; k++) {
    final i = x + k * 3, j = x + (k + 1) % 3 * 3;
    final da = (e[i] - ax) * nx + (e[i + 1] - ay) * ny + (e[i + 2] - az) * nz;
    final db = (e[j] - ax) * nx + (e[j + 1] - ay) * ny + (e[j + 2] - az) * nz;
    if (da * db >= 0) continue;
    final s = da / (da - db);
    final hx = e[i] + (e[j] - e[i]) * s,
        hy = e[i + 1] + (e[j + 1] - e[i + 1]) * s,
        hz = e[i + 2] + (e[j + 2] - e[i + 2]) * s;
    final wx = hx - ax, wy = hy - ay, wz = hz - az;
    // (Inside it, by its two sides.)
    final p =
        ((wy * vz - wz * vy) * nx +
            (wz * vx - wx * vz) * ny +
            (wx * vy - wy * vx) * nz) /
        nn;
    final q =
        ((uy * wz - uz * wy) * nx +
            (uz * wx - ux * wz) * ny +
            (ux * wy - uy * wx) * nz) /
        nn;
    if (p < 0 || q < 0 || p + q > 1) continue;
    cutDepth = math.max(cutDepth, math.min(da.abs(), db.abs()) / math.sqrt(nn));
    out[n] = hx;
    out[n + 1] = hy;
    out[n + 2] = hz;
    n += 3;
  }
  return n;
}

/// A piece of the ape: its name, its joint, its triangles (a door's with
/// its window).
typedef ApePart = ({String name, String joint, Tris tris});

/// Everything of [m] a door can be seen going through. (Not the cuffs,
/// which it is meant to go through, nor the lump of scrap in its chest.)
List<ApePart> apeParts(MonsterModel m) => [
  for (final p in m.pieces)
    if (!p.clear && !p.name.startsWith('wrist_band') && p.name != 'scrap_lump')
      (
        name: p.name,
        joint: p.joint,
        tris: Tris.of([
          p.mesh,
          for (final g in m.pieces)
            if (g.name == '${p.name}_glass') g.mesh,
        ]),
      ),
];

bool isForearmDoor(String name) => name.startsWith('forearm_door');
