/// What is solid: triangles read from a creator's exported file, asked
/// for the floor under a point, walls round a body and what stands
/// between two points. Pure Dart.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'moving.dart';

/// A floor found: how high, and how much its face points up (1: level).
class Floor {
  Floor(this.y, this.nx, this.ny, this.nz, [this.on]);
  final double y, nx, ny, nz;

  /// The moving thing it is the top of, or null.
  final MovingBox? on;
}

class Solids {
  Solids({this.cell = 2});

  /// The size of the squares triangles are looked up by.
  final double cell;
  // (Packed: a town has a quarter of a million of them.)
  var _t = Float64List(9 * 64); // 9 a triangle
  var _n = Float64List(3 * 64); // 3 a triangle
  final _grid = <(int, int), List<int>>{};
  final _seen = <int>{};

  /// What the triangles added now belong to (0: the place itself), and
  /// whose are gone (a broken crate's).
  int part = 0;
  final _parts = <int>[];
  final gone = <int>{};
  double lowest = double.infinity;

  /// How far from the middle anyone walks, across and along (null: as far as
  /// there is ground). What lies past it is only looked at.
  (double, double)? most;

  /// ([x], [z]), or the nearest to it where someone [r] round may be.
  (double, double) within(double x, double z, double r) {
    final m = most;
    if (m == null) return (x, z);
    return (x.clamp(r - m.$1, m.$1 - r), z.clamp(r - m.$2, m.$2 - r));
  }

  /// What moves about among the rest.
  final moving = <MovingBox>[];

  int get count => _parts.length;

  void add(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz,
    double cx,
    double cy,
    double cz,
  ) {
    final ux = bx - ax, uy = by - ay, uz = bz - az;
    final vx = cx - ax, vy = cy - ay, vz = cz - az;
    var nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    final l = math.sqrt(nx * nx + ny * ny + nz * nz);
    if (l < 1e-9) return;
    nx /= l;
    ny /= l;
    nz /= l;
    final id = count;
    if (id * 3 == _n.length) {
      final more = math.max(64, id * 2);
      _t = Float64List(more * 9)..setAll(0, _t);
      _n = Float64List(more * 3)..setAll(0, _n);
    }
    final t = id * 9, n = id * 3;
    _t[t] = ax;
    _t[t + 1] = ay;
    _t[t + 2] = az;
    _t[t + 3] = bx;
    _t[t + 4] = by;
    _t[t + 5] = bz;
    _t[t + 6] = cx;
    _t[t + 7] = cy;
    _t[t + 8] = cz;
    _n[n] = nx;
    _n[n + 1] = ny;
    _n[n + 2] = nz;
    _parts.add(part);
    lowest = math.min(lowest, math.min(ay, math.min(by, cy)));
    int at(double v) => (v / cell).floor();
    final x0 = at(math.min(ax, math.min(bx, cx)) - 1e-6);
    final x1 = at(math.max(ax, math.max(bx, cx)) + 1e-6);
    final z0 = at(math.min(az, math.min(bz, cz)) - 1e-6);
    final z1 = at(math.max(az, math.max(bz, cz)) + 1e-6);
    for (var i = x0; i <= x1; i++) {
      for (var j = z0; j <= z1; j++) {
        (_grid[(i, j)] ??= []).add(id);
      }
    }
  }

  /// All is added that will be: no room is kept for more. (It grows by
  /// doubling, so up to half of it was empty.)
  void packed() {
    _t = Float64List.fromList(Float64List.sublistView(_t, 0, count * 9));
    _n = Float64List.fromList(Float64List.sublistView(_n, 0, count * 3));
  }

  /// Every triangle's nine numbers, from [at] on in [all].
  void forEach(void Function(List<double> all, int at) each) {
    for (var i = 0; i < count * 9; i += 9) {
      each(_t, i);
    }
  }

  /// An upright shape: [outline] round, from [bottom] to [top].
  void prism(List<(double, double)> outline, double bottom, double top) {
    for (var i = 0; i < outline.length; i++) {
      final (ax, az) = outline[i];
      final (bx, bz) = outline[(i + 1) % outline.length];
      add(ax, bottom, az, bx, bottom, bz, bx, top, bz);
      add(ax, bottom, az, bx, top, bz, ax, top, az);
      if (i < 2) continue;
      // (Lids, facing up and down.)
      final (cx, cz) = outline[0];
      final (dx, dz) = outline[i - 1];
      final up = (dx - cx) * (az - cz) - (dz - cz) * (ax - cx) < 0;
      if (up) {
        add(cx, top, cz, dx, top, dz, ax, top, az);
      } else {
        add(cx, top, cz, ax, top, az, dx, top, dz);
      }
    }
  }

  /// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]).
  void box(double x0, double y0, double z0, double x1, double y1, double z1) {
    void quad(List<double> a, List<double> b, List<double> c, List<double> d) {
      add(a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2]);
      add(a[0], a[1], a[2], c[0], c[1], c[2], d[0], d[1], d[2]);
    }

    quad([x0, y1, z0], [x0, y1, z1], [x1, y1, z1], [x1, y1, z0]);
    quad([x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1]);
    quad([x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1]);
    quad([x1, y0, z0], [x0, y0, z0], [x0, y1, z0], [x1, y1, z0]);
    quad([x1, y0, z1], [x1, y0, z0], [x1, y1, z0], [x1, y1, z1]);
    quad([x0, y0, z0], [x0, y0, z1], [x0, y1, z1], [x0, y1, z0]);
  }

  Iterable<int> _near(double x0, double z0, double x1, double z1) sync* {
    _seen.clear();
    final i0 = (x0 / cell).floor(), i1 = (x1 / cell).floor();
    final j0 = (z0 / cell).floor(), j1 = (z1 / cell).floor();
    for (var i = i0; i <= i1; i++) {
      for (var j = j0; j <= j1; j++) {
        final l = _grid[(i, j)];
        if (l == null) continue;
        for (final t in l) {
          if (_seen.add(t) && !gone.contains(_parts[t])) yield t;
        }
      }
    }
  }

  /// The highest ground under ([x], [z]) that is not over [from].
  Floor? floorBelow(double x, double z, double from) {
    final l = _grid[((x / cell).floor(), (z / cell).floor())];
    int? best;
    var bestY = double.negativeInfinity;
    for (final t in l ?? const <int>[]) {
      if (_n[t * 3 + 1] <= 0.05 || gone.contains(_parts[t])) continue;
      final y = _heightAt(t, x, z);
      if (y != null && y <= from && y > bestY) {
        bestY = y;
        best = t;
      }
    }
    MovingBox? on;
    for (final m in moving) {
      if (m.gone || m.top > from || m.top <= bestY || !m.covers(x, z)) continue;
      bestY = m.top;
      on = m;
    }
    if (on != null) return Floor(bestY, 0, 1, 0, on);
    return best == null
        ? null
        : Floor(bestY, _n[best * 3], _n[best * 3 + 1], _n[best * 3 + 2]);
  }

  double? _heightAt(int t, double x, double z) {
    final o = t * 9;
    final ax = _t[o], az = _t[o + 2], bx = _t[o + 3], bz = _t[o + 5];
    final cx = _t[o + 6], cz = _t[o + 8];
    final d = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
    if (d.abs() < 1e-12) return null;
    final u = ((bz - cz) * (x - cx) + (cx - bx) * (z - cz)) / d;
    final v = ((cz - az) * (x - cx) + (ax - cx) * (z - cz)) / d;
    final w = 1 - u - v;
    const e = -1e-6;
    if (u < e || v < e || w < e) return null;
    return u * _t[o + 1] + v * _t[o + 4] + w * _t[o + 7];
  }

  /// Pushes an upright body ([radius] round ([x], [z]), solid from [low]
  /// to [high]) out of what it stands in, by at most [most]. Ground she
  /// can stand on (facing up more than [steepest]) is not a wall.
  (double, double) pushOut(
    double x,
    double z,
    double radius,
    double low,
    double high, {
    double steepest = 0.72,
    double most = 0.06,
  }) {
    var px = x, pz = z;
    for (var pass = 0; pass < 3; pass++) {
      var moved = false;
      for (final t in _near(
        px - radius,
        pz - radius,
        px + radius,
        pz + radius,
      )) {
        if (_n[t * 3 + 1] > steepest) continue;
        final near = _nearestInBand(t, px, pz, low, high);
        if (near == null) continue;
        var dx = px - near.$1, dz = pz - near.$2;
        final d = math.sqrt(dx * dx + dz * dz);
        if (d >= radius - 1e-9) continue;
        if (d < 1e-6) {
          dx = _n[t * 3];
          dz = _n[t * 3 + 2];
          final l = math.sqrt(dx * dx + dz * dz);
          if (l < 1e-6) continue;
          dx /= l;
          dz /= l;
        } else {
          dx /= d;
          dz /= d;
        }
        px += dx * (radius - d);
        pz += dz * (radius - d);
        moved = true;
      }
      for (final m in moving) {
        if (m.gone || m.top <= low || m.bottom >= high) continue;
        final out = m.pushed(px, pz, radius);
        if (out == null) continue;
        (px, pz) = out;
        moved = true;
      }
      if (!moved) break;
    }
    final mx = px - x, mz = pz - z;
    final m = math.sqrt(mx * mx + mz * mz);
    return m <= most ? (px, pz) : (x + mx / m * most, z + mz / m * most);
  }

  /// The point of triangle [t] between [low] and [high] nearest to the
  /// upright line at ([x], [z]) (null: none of it is that high).
  (double, double)? _nearestInBand(
    int t,
    double x,
    double z,
    double low,
    double high,
  ) {
    final o = t * 9;
    var p = [for (var i = 0; i < 9; i++) _t[o + i]];
    p = _cut(_cut(p, low, 1), high, -1);
    final n = p.length ~/ 3;
    if (n == 0) return null;
    double? best;
    var bx = 0.0, bz = 0.0;
    for (var i = 0; i < n; i++) {
      final k = (i + 1) % n;
      final ax = p[i * 3], az = p[i * 3 + 2];
      final ux = p[k * 3] - ax, uz = p[k * 3 + 2] - az;
      final l = ux * ux + uz * uz;
      final s = l < 1e-12
          ? 0.0
          : (((x - ax) * ux + (z - az) * uz) / l).clamp(0.0, 1.0);
      final qx = ax + ux * s, qz = az + uz * s;
      final d = (x - qx) * (x - qx) + (z - qz) * (z - qz);
      if (best == null || d < best) {
        best = d;
        bx = qx;
        bz = qz;
      }
    }
    return (bx, bz);
  }

  static List<double> _cut(List<double> p, double at, int side) {
    final out = <double>[];
    final n = p.length ~/ 3;
    for (var i = 0; i < n; i++) {
      final k = (i + 1) % n;
      final da = (p[i * 3 + 1] - at) * side, db = (p[k * 3 + 1] - at) * side;
      if (da >= 0) out.addAll([p[i * 3], p[i * 3 + 1], p[i * 3 + 2]]);
      if ((da < 0) != (db < 0)) {
        final s = da / (da - db);
        for (var c = 0; c < 3; c++) {
          out.add(p[i * 3 + c] + (p[k * 3 + c] - p[i * 3 + c]) * s);
        }
      }
    }
    return out;
  }

  /// The [part] of open bars: solid to walk against, but seen through.
  static const bars = -1;

  /// The same as [clear], but past open [bars].
  double sight(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz,
  ) => clear(ax, ay, az, bx, by, bz, null, bars);

  /// How much of the way from a to b is clear (1: all of it). Into [parts] go
  /// those that stand in it; those of part [past] do not count.
  double clear(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz, [
    Set<int>? parts,
    int? past,
  ]) {
    final dx = bx - ax, dy = by - ay, dz = bz - az;
    var best = 1.0;
    for (final m in moving) {
      if (!m.gone) best = math.min(best, m.clear(ax, ay, az, bx, by, bz));
    }
    for (final t in _near(
      math.min(ax, bx),
      math.min(az, bz),
      math.max(ax, bx),
      math.max(az, bz),
    )) {
      final o = t * 9, m = t * 3;
      final d = _n[m] * dx + _n[m + 1] * dy + _n[m + 2] * dz;
      if (d.abs() < 1e-12 || (past != null && _parts[t] == past)) continue;
      final s =
          (_n[m] * (_t[o] - ax) +
              _n[m + 1] * (_t[o + 1] - ay) +
              _n[m + 2] * (_t[o + 2] - az)) /
          d;
      if (s < 0 || s >= (parts == null ? best : 1)) continue;
      final x = ax + dx * s, y = ay + dy * s, z = az + dz * s;
      var inside = true;
      for (var e = 0; e < 3 && inside; e++) {
        final i = o + e * 3, k = o + (e + 1) % 3 * 3;
        final ex = _t[k] - _t[i], ey = _t[k + 1] - _t[i + 1];
        final ez = _t[k + 2] - _t[i + 2];
        final wx = x - _t[i], wy = y - _t[i + 1], wz = z - _t[i + 2];
        final side =
            (ey * wz - ez * wy) * _n[m] +
            (ez * wx - ex * wz) * _n[m + 1] +
            (ex * wy - ey * wx) * _n[m + 2];
        if (side < -1e-9) inside = false;
      }
      if (!inside) continue;
      best = math.min(best, s);
      parts?.add(_parts[t]);
    }
    return best;
  }
}
