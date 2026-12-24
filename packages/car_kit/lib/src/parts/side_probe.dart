/// The body's side as built, seen from one side: how far out its panels
/// come at a point of the side (parts that stand on the side are laid
/// against what is really there, on every body).
library;

import 'dart:math' as math;

import '../model.dart';

class SideProbe {
  /// [pieces] seen from the side [k] (1 right, -1 left).
  SideProbe(Iterable<CarPiece> pieces, this.k, {bool glass = true}) {
    for (final p in pieces) {
      if (p.wheel || p.cabin || p.engine || p.ground || p.extra) continue;
      if (!glass && p.glass) continue;
      final q = p.mesh.positions, ix = p.mesh.indices;
      final o = p.position;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
        final za = k * (q[a + 2] + o.z);
        final zb = k * (q[b + 2] + o.z), zc = k * (q[c + 2] + o.z);
        if (math.max(za, math.max(zb, zc)) < 0.2) continue;
        _t.add([
          q[a] + o.x, q[a + 1] + o.y, za, //
          q[b] + o.x, q[b + 1] + o.y, zb,
          q[c] + o.x, q[c + 1] + o.y, zc,
        ]);
      }
    }
  }
  final double k;
  final _t = <List<double>>[];

  /// How far out the side is at ([x], [y]) (null: nothing there).
  double? at(double x, double y) {
    double? out;
    for (final t in _t) {
      final d = (t[4] - t[7]) * (t[0] - t[6]) + (t[6] - t[3]) * (t[1] - t[7]);
      if (d.abs() < 1e-12) continue;
      final u = ((t[4] - t[7]) * (x - t[6]) + (t[6] - t[3]) * (y - t[7])) / d;
      final v = ((t[7] - t[1]) * (x - t[6]) + (t[0] - t[6]) * (y - t[7])) / d;
      final w = 1 - u - v;
      if (u < 0 || v < 0 || w < 0) continue;
      final z = u * t[2] + v * t[5] + w * t[8];
      if (out == null || z > out) out = z;
    }
    return out;
  }
}
