import 'dart:math' as math;
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/realistic/body_shape.dart';
import 'package:character_kit/src/facet/realistic/body_spec.dart';
import 'package:character_kit/src/facet/realistic/ps2_shape.dart';
import 'package:character_kit/src/facet/realistic/body_figure.dart' show V3;

/// Breadths as a share of the height (%): breadth, and depth where useful.
Map<String, double> measure(RealisticDesign d) {
  final b = RealisticBody.build(d), low = b.ps2!, f = low.f, s = b.spec;
  final (at, _) = low.place(s, shape: d.shape, tweaks: d.tweaks);
  final own = RFit(f, realisticBase(d.sex), s);
  final tris = <List<int>>[], of = <String, List<List<int>>>{};
  for (final sh in low.sheets) {
    final t = low.triangles(sh, at);
    for (var i = 0; i + 2 < t.length; i += 3) (of[sh.name + (sh.twin ? '2' : '')] ??= []).add([for (var k = 0; k < 3; k++) sh.ids[t[i + k]]]);
  }
  List<V3> cut(double y, List<String> names) {
    final out = <V3>[];
    for (final t in [for (final n in names) ...?of[n]]) {
      for (var e = 0; e < 3; e++) {
        final a = at[t[e]], c = at[t[(e + 1) % 3]];
        if ((a.$2 - y) * (c.$2 - y) > 0 || a.$2 == c.$2) continue;
        final k = (y - a.$2) / (c.$2 - a.$2);
        out.add((a.$1 + (c.$1 - a.$1) * k, y, a.$3 + (c.$3 - a.$3) * k));
      }
    }
    return out;
  }
  const trunk = ['trunk', 'leg', 'leg2'], one = ['leg'];
  (double, double) span(double fy, List<String> ok) {
    final p = cut(own.height(fy), ok);
    if (p.isEmpty) return (0, 0);
    double r(double Function(V3) g) => p.map(g).reduce(math.max) - p.map(g).reduce(math.min);
    return (r((v) => v.$1), r((v) => v.$3));
  }
  (double, double) best(double a, double b, List<String> ok, {bool low = false}) {
    (double, double)? o;
    for (var y = a; y <= b; y += 0.008) {
      final v = span(y, ok);
      if (v.$1 == 0) continue;
      if (o == null || (low ? v.$1 < o.$1 : v.$1 > o.$1)) o = v;
    }
    return o ?? (0, 0);
  }
  double arm(double t0, double t1) {
    // Across the arm in front view, widest between t0 and t1 along it.
    final along = RForm.armAlong, out = RForm.armOut;
    final len = s.upperArm + s.foreArm;
    var o = 0.0;
    for (var t = t0; t <= t1; t += 0.02) {
      final q = <double>[];
      for (final tr in of['arm']!) {
        double al(int i) => (at[i].$1 - s.shoulderX) * along.$1 + (at[i].$2 - s.shoulderY) * along.$2 - t * len;
        double ou(int i) => (at[i].$1 - s.shoulderX) * out.$1 + (at[i].$2 - s.shoulderY) * out.$2;
        for (var e = 0; e < 3; e++) {
          final a = tr[e], c = tr[(e + 1) % 3];
          if (al(a) * al(c) > 0 || al(a) == al(c)) continue;
          q.add(ou(a) + (ou(c) - ou(a)) * al(a) / (al(a) - al(c)));
        }
      }
      if (q.length > 3) o = math.max(o, q.reduce(math.max) - q.reduce(math.min));
    }
    return o;
  }
  final h = s.height;
  final ch = best(f.chestY - 0.02, f.chestY + 0.05, trunk);
  final wa = best(f.spineY - 0.07, f.spineY + 0.07, trunk, low: true);
  final hi = best(f.hipsY - 0.14, f.hipsY - 0.02, trunk);
  final th = best(f.crotchY - 0.06, f.crotchY - 0.03, one);
  final ca = best(f.kneeY - 0.2, f.kneeY - 0.08, one);
  final kn = span(f.kneeY, one);
  final an = best(f.ankleY, f.ankleY + 0.08, one, low: true);
  final up = arm(0.2, 0.4), fo = arm(0.55, 0.75), de = arm(0.12, 0.24);
  final nk = best(f.neckY, f.neckY + 0.05, ['neck', 'trunk'], low: true);
  double p(double v) => v / h * 100;
  return {
    'heads': h / s.head.height, 'crotch': p(own.height(f.crotchY)),
    'joints': p(2 * s.shoulderX), 'deltoids': p(2 * s.shoulderX + de), 'chest': p(ch.$1), 'chestD': p(ch.$2),
    'waist': p(wa.$1), 'waistD': p(wa.$2), 'hips': p(hi.$1), 'hipsD': p(hi.$2),
    'thigh': p(th.$1), 'thighD': p(th.$2), 'knee': p(kn.$1), 'calf': p(ca.$1), 'ankle': p(an.$1),
    'upArm': p(up), 'foreArm': p(fo), 'neck': p(nk.$1), 'handL': p(s.handLen),
  };
}
