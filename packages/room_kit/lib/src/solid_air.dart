/// The open ways through and under a thing (an arch, a gate, the room
/// between a table's legs), so that its collision shapes leave them open
/// (solids.dart).
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// A flat piece of a mesh: its corners in order, (x, height, z) each.
typedef AirFace = List<(double, double, double)>;

/// Who goes through an opening: how wide it is, and from what height (it
/// goes over what is lower: a kerb, a sill) up to what height it needs
/// clear. The ones that matter most first ([SolidAir.blockedBy]).
const airBodies = {
  'walker': (wide: 0.5, low: 0.35, high: 1.85),
  'car': (wide: 1.8, low: 0.35, high: 1.6),
  'crawler': (wide: 0.5, low: 0.16, high: 0.66),
  'lorry': (wide: 2.5, low: 0.35, high: 4.0),
};

/// How far a shape may stand out from what is drawn (metres): under it,
/// and beside it.
const slackUnder = 0.1, slackBeside = 0.3;

/// [face] cut to the heights (or places) from [lo] to [hi] along axis [k]
/// (0 x, 1 height, 2 z).
AirFace clipFace(AirFace face, int k, double lo, double hi) {
  double at((double, double, double) p) => k == 0
      ? p.$1
      : k == 1
      ? p.$2
      : p.$3;
  AirFace half(AirFace f, double v, double side) {
    final out = <(double, double, double)>[];
    for (var i = 0; i < f.length; i++) {
      final a = f[i], b = f[(i + 1) % f.length];
      final da = (at(a) - v) * side, db = (at(b) - v) * side;
      if (da >= 0) out.add(a);
      if ((da > 0 && db < 0) || (da < 0 && db > 0)) {
        final t = da / (da - db);
        out.add((
          a.$1 + (b.$1 - a.$1) * t,
          a.$2 + (b.$2 - a.$2) * t,
          a.$3 + (b.$3 - a.$3) * t,
        ));
      }
    }
    return out;
  }

  final up = half(face, lo, 1);
  return up.isEmpty ? up : half(up, hi, -1);
}

/// Where the bodies of [airBodies] can be, among a thing's [faces]: all
/// the ground a body reaches from outside it.
class SolidAir {
  SolidAir(List<AirFace> faces) {
    var x0 = 1e9, z0 = 1e9, x1 = -1e9, z1 = -1e9;
    for (final f in faces) {
      for (final (x, _, z) in f) {
        x0 = math.min(x0, x);
        x1 = math.max(x1, x);
        z0 = math.min(z0, z);
        z1 = math.max(z1, z);
      }
    }
    final size = math.max(x1 - x0, z1 - z0);
    cell = size > 24 ? 0.1 * size / 24 : (size < 3 ? 0.05 : 0.1);
    const round = 3.0;
    _x = x0 - round;
    _z = z0 - round;
    nx = ((x1 - x0 + 2 * round) / cell).ceil();
    nz = ((z1 - z0 + 2 * round) / cell).ceil();
    // (What of it is overhead or on the ground there, at any height.)
    final over = Uint8List(nx * nz);
    _mark(faces, over);
    for (final b in airBodies.values) {
      final open = _reached(faces, b.wide, b.low, b.high, over);
      _open.add(open == null ? null : (b.low, b.high, open.$1, open.$2));
    }
  }

  late final double cell, _x, _z;
  late final int nx, nz;

  /// By body: the heights it needs, all it is over, and where its middle
  /// can be.
  final _open = <(double, double, Uint8List, Uint8List)?>[];

  /// The cells [faces] are over, marked in [shut].
  void _mark(Iterable<AirFace> faces, Uint8List shut) {
    for (final p in faces) {
      var a = 1e9, b = -1e9;
      for (final (_, _, z) in p) {
        a = math.min(a, z);
        b = math.max(b, z);
      }
      final j0 = ((a - _z) / cell).floor(), j1 = ((b - _z) / cell).floor();
      for (var j = j0; j <= j1; j++) {
        final row = j0 == j1
            ? p
            : clipFace(p, 2, _z + j * cell, _z + (j + 1) * cell);
        if (row.isEmpty) continue;
        var l = 1e9, r = -1e9;
        for (final (x, _, _) in row) {
          l = math.min(l, x);
          r = math.max(r, x);
        }
        final i1 = ((r - _x) / cell).floor();
        for (var i = ((l - _x) / cell).floor(); i <= i1; i++) {
          shut[j * nx + i] = 1;
        }
      }
    }
  }

  /// Every cell a body [wide] is over somewhere it can be, but those hard
  /// by the thing: a shape may stand out from what is drawn by
  /// [slackUnder] where some of it is overhead (an arch, a table), by
  /// [slackBeside] beside it. Null: nothing of it at that height.
  (Uint8List, Uint8List)? _reached(
    List<AirFace> faces,
    double wide,
    double low,
    double high,
    Uint8List over,
  ) {
    final shut = Uint8List(nx * nz);
    final at = [
      for (final f in faces)
        if (clipFace(f, 1, low, high) case final p when p.isNotEmpty) p,
    ];
    if (at.isEmpty) return null;
    _mark(at, shut);
    // (Where its middle can be, as far as it gets from outside.)
    final r = wide / 2;
    final far = _distance(shut, 1);
    final least = math.pow(r / cell, 2);
    final seen = Uint8List(nx * nz);
    final next = <int>[0];
    seen[0] = 1;
    while (next.isNotEmpty) {
      final c = next.removeLast();
      final i = c % nx, j = c ~/ nx;
      void go(int i, int j) {
        if (i < 0 || j < 0 || i >= nx || j >= nz) return;
        final n = j * nx + i;
        if (seen[n] == 1 || far[n] <= least) return;
        seen[n] = 1;
        next.add(n);
      }

      go(i - 1, j);
      go(i + 1, j);
      go(i, j - 1);
      go(i, j + 1);
    }
    final near = _distance(seen, 1);
    double slack(double m) => math.pow(m / cell + 0.5, 2).toDouble();
    final under = slack(slackUnder), beside = slack(slackBeside);
    final all = Uint8List.fromList([
      for (var c = 0; c < near.length; c++)
        near[c] <= least && far[c] > (over[c] == 1 ? under : beside) ? 1 : 0,
    ]);
    return (all, seen);
  }

  /// How far each cell is from the nearest that is [what], squared, in
  /// cells.
  Float64List _distance(Uint8List of, int what) {
    const none = 1e12;
    final g = Float64List(nx * nz);
    for (var i = 0; i < nx; i++) {
      var d = 1e6;
      for (var j = 0; j < nz; j++) {
        d = of[j * nx + i] == what ? 0 : d + 1;
        g[j * nx + i] = d;
      }
      d = 1e6;
      for (var j = nz - 1; j >= 0; j--) {
        d = of[j * nx + i] == what ? 0 : d + 1;
        if (d < g[j * nx + i]) g[j * nx + i] = d;
      }
    }
    final out = Float64List(nx * nz);
    final v = Int32List(nx), t = Float64List(nx + 1);
    for (var j = 0; j < nz; j++) {
      double f(int i) => math.min(none, g[j * nx + i] * g[j * nx + i]);
      var k = 0;
      v[0] = 0;
      t[0] = double.negativeInfinity;
      t[1] = double.infinity;
      for (var q = 1; q < nx; q++) {
        double meet() =>
            ((f(q) + q * q) - (f(v[k]) + v[k] * v[k])) / (2 * q - 2 * v[k]);
        var s = meet();
        while (s <= t[k]) {
          k--;
          s = meet();
        }
        k++;
        v[k] = q;
        t[k] = s;
        t[k + 1] = double.infinity;
      }
      k = 0;
      for (var q = 0; q < nx; q++) {
        while (t[k + 1] < q) {
          k++;
        }
        final e = (q - v[k]).toDouble();
        out[j * nx + q] = e * e + f(v[k]);
      }
    }
    return out;
  }

  /// Whether an upright block ([outline], convex, from [bottom] to [top])
  /// stands in any of it, or ([middles]) shuts a way: a body's middle
  /// could be where it is. Asked of the first [bodies] of [airBodies].
  bool blockedBy(
    List<(double, double)> outline,
    double bottom,
    double top, {
    bool middles = false,
    int bodies = 4,
  }) {
    final n = outline.length;
    if (n < 3) return false;
    final at = [
      for (final (low, high, all, middle) in _open.take(bodies).nonNulls)
        if (bottom < high - 0.05 && top > low + 0.05) middles ? middle : all,
    ];
    if (at.isEmpty) return false;
    bool open(int i, int j) =>
        i >= 0 &&
        j >= 0 &&
        i < nx &&
        j < nz &&
        at.any((o) => o[j * nx + i] == 1);
    // (Along its sides, however thin it is.)
    var x0 = 1e9, z0 = 1e9, x1 = -1e9, z1 = -1e9;
    for (var i = 0; i < n; i++) {
      final (ax, az) = outline[i];
      final (bx, bz) = outline[(i + 1) % n];
      x0 = math.min(x0, ax);
      x1 = math.max(x1, ax);
      z0 = math.min(z0, az);
      z1 = math.max(z1, az);
      final long = math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2));
      final m = (long / cell * 2).ceil();
      for (var k = 0; k < m; k++) {
        final x = ax + (bx - ax) * k / m, z = az + (bz - az) * k / m;
        if (open(((x - _x) / cell).floor(), ((z - _z) / cell).floor())) {
          return true;
        }
      }
    }
    // (And inside: row by row, from side to side.)
    for (
      var j = ((z0 - _z) / cell).ceil();
      j < ((z1 - _z) / cell).floor();
      j++
    ) {
      final z = _z + (j + 0.5) * cell;
      var l = 1e9, r = -1e9;
      for (var i = 0; i < n; i++) {
        final (ax, az) = outline[i];
        final (bx, bz) = outline[(i + 1) % n];
        if ((az < z) == (bz < z)) continue;
        final x = ax + (bx - ax) * (z - az) / (bz - az);
        l = math.min(l, x);
        r = math.max(r, x);
      }
      final i1 = ((r - _x) / cell).floor();
      for (var i = ((l - _x) / cell).ceil(); i < i1; i++) {
        if (open(i, j)) return true;
      }
    }
    return false;
  }
}
