import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../bare_body.dart' show Underclothes;
import '../body.dart';
import '../mesh.dart';
import '../parts.dart';
import '../spec.dart';

/// Points all over what [s] wears on its legs (bind pose, a couple of
/// centimetres apart): the legs as they are cut (skin, trousers, tights),
/// socks and greaves, and what hangs round them (a skirt, tassets). None
/// over bare legs: a coat's own cut is made for those.
List<Vector3> wornOnLegs(FacetSpec s) {
  final socks = FacetParts.sockOf(s)?.build;
  if (socks == null && Underclothes.values.any((u) => u.bottom == s.legPart)) {
    return const [];
  }
  final b = FacetBuilder(Tex.page.toDouble());
  for (final side in [1.0, -1.0]) {
    buildLeg(b, s, side);
    socks?.call(b, s, side);
  }
  FacetParts.bottomOf(s)?.buildExtra
      ?.call(b, FacetBuilder(Tex.page.toDouble()), s);
  return _pointsOn(b);
}

List<Vector3> _pointsOn(FacetBuilder b) {
  final out = <Vector3>[];
  b.eachPoly((c) {
    for (var k = 1; k + 1 < c.length; k++) {
      final e1 = c[k] - c[0], e2 = c[k + 1] - c[0];
      final long = math.max(
        (c[k + 1] - c[k]).length,
        math.max(e1.length, e2.length),
      );
      final n = (long / _apart).ceil().clamp(1, 12);
      for (var i = 0; i <= n; i++) {
        for (var j = 0; j <= n - i; j++) {
          out.add(c[0] + e1 * (i / n) + e2 * (j / n));
        }
      }
    }
  });
  return out;
}

const _apart = 0.02;

/// Lets hanging cloth out over what is under it: [net] is its grid (rows
/// from the hips down, each row level and round the same way) round the
/// upright line through z = [z]; every one of the points [under] beside it
/// is left at least [gap] inside it. The cloth falls as cloth does over
/// something wide: straight out from the hips to where that is widest and
/// straight down from there, evenly round. What stands further in than
/// that already is not moved, nor is the top row (it is joined to the
/// garment above). [closed]: its two edges meet in front (they stay
/// together), else it is open there.
void hangOver(
  List<List<Vector3>> net,
  List<Vector3> under,
  double z, {
  required double gap,
  required bool closed,
}) {
  final rows = net.length, cols = net.first.length;
  if (rows < 2) return;
  final start = [
    for (final row in net) [for (final p in row) p.clone()],
  ];
  final way = [
    for (final row in net)
      [
        for (final (c, p) in row.indexed)
          closed && (c == 0 || c == cols - 1)
              ? Vector3(0, 0, 1)
              : Vector3(p.x, 0, p.z - z).normalized(),
      ],
  ];
  final by = [
    for (final row in net) [for (final _ in row) 0.0],
  ];
  // Round the back, from the right front edge to the left one.
  double turn(double x, double dz) => math.atan2(x, -dz);
  for (var pass = 0; pass < 12; pass++) {
    var moved = false;
    for (final q in under) {
      var r = 0;
      while (r + 2 < rows && q.y < net[r + 1].first.y) {
        r++;
      }
      final y0 = net[r].first.y, y1 = net[r + 1].first.y;
      if (q.y > y0 || q.y < y1) continue;
      final f = (y0 - q.y) / (y0 - y1);
      final far = math.sqrt(q.x * q.x + (q.z - z) * (q.z - z));
      if (far < 1e-6) continue;
      final a = turn(q.x, q.z - z);
      Vector3 at(int c) => net[r][c] * (1 - f) + net[r + 1][c] * f;
      // (The two columns it is between; past the front edges of closed
      // cloth, the nearest edge.)
      var c = -1;
      for (var k = 0; k + 1 < cols; k++) {
        final p0 = at(k), p1 = at(k + 1);
        if (a >= turn(p0.x, p0.z - z) && a <= turn(p1.x, p1.z - z)) {
          c = k;
          break;
        }
      }
      final double here;
      if (c >= 0) {
        // (Where the way out through it meets the cloth between them.)
        final p0 = at(c), e = at(c + 1) - p0;
        final dx = q.x / far, dz = (q.z - z) / far;
        final den = dx * e.z - dz * e.x;
        if (den.abs() < 1e-9) continue;
        here = (p0.x * e.z - (p0.z - z) * e.x) / den;
      } else if (closed) {
        c = a < 0 ? 0 : cols - 2;
        here = at(a < 0 ? 0 : cols - 1).z - z;
      } else {
        continue;
      }
      final need = far + gap - here;
      if (need <= 1e-5) continue;
      moved = true;
      // (The top row stays: the one under it goes further for it.)
      final most = r == 0 ? need / math.max(f, 0.5) : need;
      for (final k in [c, c + 1]) {
        if (r > 0) by[r][k] = math.max(by[r][k], _out(net, start, r, k) + need);
        by[r + 1][k] = math.max(
          by[r + 1][k],
          _out(net, start, r + 1, k) + most,
        );
      }
    }
    if (!moved) break;
    // Evenly round (and the two sides alike)...
    for (final row in by.skip(1)) {
      for (var smooth = 0; smooth < 2; smooth++) {
        final was = [...row];
        for (var k = 1; k + 1 < cols; k++) {
          row[k] = math.max(was[k], (was[k - 1] + was[k + 1]) / 2);
        }
      }
      for (var k = 0; k < cols ~/ 2; k++) {
        row[k] = row[cols - 1 - k] = math.max(row[k], row[cols - 1 - k]);
      }
    }
    // ...straight out from the hips, and straight down from the widest.
    for (var k = 0; k < cols; k++) {
      for (var r = 2; r < rows; r++) {
        by[r][k] = math.max(by[r][k], by[r - 1][k]);
      }
      for (var r = rows - 1; r > 0; r--) {
        for (var up = 1; up < r; up++) {
          by[up][k] = math.max(by[up][k], by[r][k] * up / r);
        }
      }
      for (var r = 1; r < rows; r++) {
        net[r][k] = start[r][k] + way[r][k] * by[r][k];
      }
    }
  }
}

double _out(List<List<Vector3>> net, List<List<Vector3>> start, int r, int k) =>
    (net[r][k] - start[r][k]).length;
