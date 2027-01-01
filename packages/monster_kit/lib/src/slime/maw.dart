/// A maw: a mouth cut right into a slime's front, whatever its shape. Its
/// skin is drawn round the hole (the body's own rings bent to it, so there is
/// no seam and no patch over it); from its edge a wet lip rolls in to the
/// gums and on down a throat; two rows of real teeth, bedded in the gums,
/// meet at rest; a tongue lies behind them. Its lower lip, gums, teeth and
/// tongue ride the jaw joint, its chin stretching after them.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show TexRect;
import 'package:engine3d/engine3d.dart';

import '../mesher.dart';
import 'paint.dart';
import 'spec.dart';

double _ease(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// [a] part way ([k]) to [b].
Map<String, double> mixWeights(
  Map<String, double> a,
  Map<String, double> b,
  double k,
) {
  if (k <= 0) return a;
  if (k >= 1) return b;
  return {
    for (final j in {...a.keys, ...b.keys})
      j: (a[j] ?? 0) * (1 - k) + (b[j] ?? 0) * k,
  };
}

/// How a body with a maw is cut: its rings at [ts] and its cells' edges at
/// [angles], the block of them from ([t0], [a0]) to ([t1], [a1]) left out.
class MawCut {
  MawCut(
    this.spec,
    List<double> Function(double from, double to, int n) rings,
    List<double> Function(double from, double to, int n) round,
    int around,
    int up,
  ) {
    final (x, y) = spec.mawHalf;
    final side = spec.mawAngle(x);
    final cells = math.max(6, (around * (spec.mawLies ? 0.3 : 0.24)).round());
    final wide = cells.isOdd ? cells + 1 : cells;
    final left = math.max(4, (around - wide) ~/ 2);
    final out = round(side, math.pi, left + 1);
    a0 = left;
    a1 = left + wide;
    angles = [
      for (final a in out.reversed) -a,
      for (var i = 1; i < wide; i++) spec.mawAngle(x * (2 * i / wide - 1)),
      ...out,
    ];
    final tall = math.max(4, (up * 0.28).round());
    final tl = spec.mawAt(0, -y).$1, th = spec.mawAt(0, y).$1;
    final far = tl + 1 - th;
    final under = math.max(3, ((up - tall) * tl / far * 1.1).round());
    final over = math.max(4, up - tall - under);
    final lowRings = rings(0.035, tl, under + 1);
    ts = [
      0.0,
      0.01,
      ...lowRings,
      for (var i = 1; i < tall; i++) spec.mawAt(0, y * (2 * i / tall - 1)).$1,
      ...rings(th, 0.997, over + 1),
      if (spec.isFlesh && around >= 18) ...spec.crownRings,
    ];
    t0 = 2 + under;
    t1 = t0 + tall;
  }

  final SlimeSpec spec;
  late final List<double> ts, angles;
  late final int t0, t1, a0, a1;

  /// Whether the cell up from ring [j], on from edge [i], is in the hole.
  bool hole(int j, int i) => j >= t0 && j < t1 && i >= a0 && i < a1;

  /// Where ring [j] crosses edge [i], drawn in to the lip near it.
  (double, double) at(int j, int i) => spec.mawBend(ts[j], angles[i]);

  /// The hole's edge, round from its left corner (the slime's right) over the
  /// top: each as (x, y), its lip being the line where |x, y| is 1.
  List<(double, double)> get rim {
    final n = a1 - a0, m = t1 - t0;
    final box = <(double, double)>[
      for (var i = 0; i < n; i++) (2 * i / n - 1, 1),
      for (var j = 0; j < m; j++) (1, 1 - 2 * j / m),
      for (var i = 0; i < n; i++) (1 - 2 * i / n, -1),
      for (var j = 0; j < m; j++) (-1, 2 * j / m - 1),
    ];
    return [for (final (x, y) in box) SlimeSpec.mawRound(x, y)];
  }
}

/// How one tooth stands: where along its row (a share of the mouth's half
/// width, 0 its middle), how wide and how long (shares of its full length),
/// and how pointed (0 an incisor's edge .. 1).
typedef _Tooth = (double at, double wide, double long, double point);

const _upper = <_Tooth>[
  (0.118, 0.225, 1.0, 0.0), (0.325, 0.18, 0.9, 0.12), //
  (0.515, 0.185, 1.12, 0.75), (0.695, 0.165, 0.84, 0.35),
  (0.85, 0.14, 0.7, 0.3),
];
const _lower = <_Tooth>[
  (0.078, 0.15, 0.86, 0.0), (0.235, 0.155, 0.88, 0.05), //
  (0.405, 0.17, 1.04, 0.7), (0.585, 0.165, 0.82, 0.3),
  (0.755, 0.155, 0.7, 0.3),
];

/// A row for a mouth twice as wide for its height: as many again on past it,
/// smaller and blunter to its corners.
List<_Tooth> _longRow(List<_Tooth> row) => [
  for (final (at, wide, long, point) in row)
    (at * 0.5, wide * 0.53, long, point),
  for (final (at, wide, long, point) in row)
    (0.475 + at * 0.46, wide * 0.5, long * (0.9 - 0.25 * at), point * 0.5),
];

/// The maw of [s] into [m] (a skinned piece), to meet the hole [cut] leaves.
/// [fine]: how finely its teeth are cut (4 and up).
void buildMaw(Mesher m, SlimeSpec s, MawCut cut, int fine) {
  final mw = s.mawSize;
  final (hx, hy) = s.mawHalf;
  final n = s.mouthNormal;
  // A place in the mouth: ([x], [y]) metres from its middle on the skin, and
  // [out] from it (the gums curving back to its corners, as jaws do).
  Vector3 on(double x, double y, double out, [double arch = 0]) {
    final (t, a) = s.mawAt(x, y);
    final back = arch * 0.3 * mw * math.pow(x / hx, 2);
    final p = s.point(t, a) + s.normal(t, a) * (out - back);
    // (A flat body's is no deeper than it is.)
    if (s.mawLies) p.y = math.max(p.y, 0.04 * s.height);
    return p;
  }

  // (And nothing in it is under its foot, however thick.)
  Vector3 over(Vector3 p) => s.mawLies && p.y < 0 ? Vector3(p.x, 0, p.z) : p;

  const jaw = {'jaw': 1.0};
  // (What is in it goes with the skin in front of it, as high as it is.)
  Map<String, double> deep(Vector3 p) =>
      s.weightsAt((p.y / s.height).clamp(0.0, 1.0), 0);

  // How what is at [p] under the skin at ([x], [y]) of the mouth goes: with the
  // skin there, but in a flat body as what is as low as it does, so as it
  // melts its gums never sink out through its foot. (Its jaw in one.)
  Map<String, double> hung(Vector3 p, double x, double y) {
    final own = s.mawWeights(x, y);
    if (!s.mawLies) return own;
    final (t, a) = s.mawAt(x * hx, y * hy);
    final under = (1 - p.y / s.point(t, a).y).clamp(0.0, 1.0);
    return mixWeights(
      own,
      s.weightsAt((p.y / s.height).clamp(0.0, 1.0), a),
      under * (1 - (own['jaw'] ?? 0)),
    );
  }

  // Lip, gums and throat: rings in from the hole's edge.
  final rim = cut.rim;
  final full = s.mawDepth;
  final rings = <(double, double, double, double, TexRect, double)>[
    // (in from the edge, out from the skin, arch, how much it goes with the
    // throat, its picture, where in it)
    (0.0, 0.0, 0, 0, SlimeTex.lip, 0.02),
    if (fine > 4) (0.022, 0.02, 0, 0, SlimeTex.lip, 0.16),
    (0.05, 0.016, 0, 0, SlimeTex.lip, 0.3),
    (0.064, -0.025, 0.1, 0, SlimeTex.lip, 0.46),
    (0.05, -0.07, 0.6, 0, SlimeTex.lip, 0.56),
    (0.12, -0.075, 1, 0, SlimeTex.lip, 0.84),
    if (fine > 4) (0.135, -0.15, 1, 0, SlimeTex.lip, 0.97),
    (0.075, -math.max(0.42 * full, 0.17), 0.6, 0.45, SlimeTex.mouth, 0.16),
    (0.13, -1.0 * full, 0.2, 1, SlimeTex.mouth, 0.02),
  ];
  final pts = <List<Vector3>>[], ws = <List<Map<String, double>>>[];
  for (final (inset, out, arch, back, _, _) in rings) {
    final x = hx - inset * mw, y = hy - inset * mw;
    pts.add([for (final (px, py) in rim) on(px * x, py * y, out * mw, arch)]);
    ws.add([
      for (final (i, (px, py)) in rim.indexed)
        mixWeights(hung(pts.last[i], px, py), deep(pts.last[i]), 0.85 * back),
    ]);
  }
  final k = rim.length;
  final throat = on(0, 0, -full * mw);
  // (Which way round its rim goes, seen from in front.)
  var area = 0.0;
  for (var i = 0; i < k; i++) {
    final (x0, y0) = rim[i];
    final (x1, y1) = rim[(i + 1) % k];
    area += x0 * y1 - x1 * y0;
  }
  final turn = area < 0 ? -1.0 : 1.0;
  for (var r = 0; r + 1 < rings.length; r++) {
    final (_, _, _, _, tex0, v0) = rings[r];
    final (_, _, _, _, tex1, v1) = rings[r + 1];
    final tex = tex1;
    final top = identical(tex0, tex1) ? v0 : 0.3;
    for (var i = 0; i < k; i++) {
      final i1 = (i + 1) % k;
      // (Its picture goes round it eight times, there and back.)
      double u(int q) {
        final f = (q / k * 4) % 2;
        return f > 1 ? 2 - f : f;
      }

      final four = [pts[r][i], pts[r][i1], pts[r + 1][i1], pts[r + 1][i]];
      final mid = (four[0] + four[1] + four[2] + four[3]) / 4;
      // (Each goes round the same way as the next, and as the skin does: a lip
      // rolls, but none of it is ever inside out.)
      final face = (four[2] - four[0]).cross(four[3] - four[1]) * turn;
      m.face(
        four,
        [
          tex.at(u(i), top),
          tex.at(u(i + 1), top),
          tex.at(u(i + 1), v1),
          tex.at(u(i), v1),
        ],
        inside: mid - face.normalized() * mw,
        weights: [ws[r][i], ws[r][i1], ws[r + 1][i1], ws[r + 1][i]],
      );
    }
  }
  for (var i = 0; i < k; i++) {
    final i1 = (i + 1) % k;
    final a = pts.last[i], b = pts.last[i1], c = over(throat - n * (0.05 * mw));
    m.face(
      [a, b, c],
      [for (var q = 0; q < 3; q++) SlimeTex.mouth.at(0.5, 0.02)],
      inside: (a + b + c) / 3 - (b - a).cross(c - a).normalized() * (turn * mw),
      weights: [ws.last[i], ws.last[i1], deep(throat)],
    );
  }

  // The teeth, out of the gums' edge: the upper row a little in front of the
  // lower and over it.
  final gx = hx - 0.115 * mw, gy = hy - 0.115 * mw;
  for (final lower in const [false, true]) {
    final up = lower ? -1.0 : 1.0;
    for (final (q, (at, wide, long, point))
        in (s.mawLies && fine > 4
                ? _longRow(lower ? _lower : _upper)
                : (lower ? _lower : _upper))
            .indexed) {
      for (final side in const [1.0, -1.0]) {
        final seed = q * 2 + (side > 0 ? 1 : 0) + (lower ? 20 : 0);
        double off(int i) => slimeHash(seed, i, 88) - 0.5;
        final x = side * at * gx * 1.04;
        // (Where the gum is there, on the mouth's own curve.)
        final bed = up * gy * SlimeSpec.mawEdge(x / gx);
        final len = gy * (1.04 + 0.1 * off(1)) * long * (lower ? 0.98 : 1.06);
        final half = wide * gx * 0.62 * (1 + 0.05 * off(2));
        final thick = half * 0.62 + 0.012 * mw;
        final set = lower ? -0.115 * mw : -0.08 * mw;
        final lean = 0.12 * off(3) * half;
        final weight = lower ? jaw : hung(on(x, bed, set, 1), x / hx, 0.6);
        m.defaultWeights = weight;
        // Its crown: rings from the gum to its biting edge.
        final steps = fine >= 6
            ? const [0.0, 0.3, 0.72, 0.94]
            : (fine > 4 ? const [0.0, 0.4, 0.9] : const [0.0, 0.88]);
        final sides = math.max(4, math.min(8, fine));
        List<Vector3> ring(double f) {
          // (Widest a third of the way from its edge, thinning to it; an
          // eye tooth runs to a point.)
          final w =
              half *
              (0.74 + 0.26 * math.sin(math.pi * math.min(1, f * 1.15) * 0.62)) *
              (1 - point * 0.72 * _ease((f - 0.35) / 0.65)) *
              (1 - 0.1 * _ease((f - 0.85) / 0.15));
          final d = thick * (1 - 0.72 * f * f);
          final y = bed - up * len * f;
          final c = on(
            x + lean * f,
            y,
            set - d * 0.5 + 0.035 * mw * math.sin(math.pi * f) - 0.01 * mw * f,
            1,
          );
          final (t, a) = s.mawAt(x, 0);
          final front = (s.normal(t, a) - Vector3(0.5 * x / hx, 0, 0) * -0.9)
              .normalized();
          final across = Vector3(0, 1, 0).cross(front).normalized();
          return [
            for (var j = 0; j < sides; j++)
              () {
                final g = 2 * math.pi * (j + 0.5) / sides - math.pi;
                // (Flat-faced: squarer than an oval.)
                double sq(double v) =>
                    v.sign * math.pow(v.abs(), 0.72).toDouble();
                return over(
                  c +
                      across * (w * sq(math.sin(g))) +
                      front * (d * 0.5 * sq(math.cos(g))),
                );
              }(),
          ];
        }

        final rows = [for (final f in steps) ring(f)];
        final last = rows.last;
        final tip = over(
          last.reduce((a, b) => a + b) / sides.toDouble() -
              Vector3(0, up * len * (1.0 - steps.last) * (1 + point), 0),
        );
        // (Under a face from [a] to [b] and on to [c], nearer its edge: every
        // one goes round it the same way.)
        Vector3 behind(Vector3 a, Vector3 b, Vector3 c) =>
            (a + b + c) / 3 + (b - a).cross(c - a).normalized() * (up * mw);
        for (var r = 0; r + 1 < rows.length; r++) {
          for (var j = 0; j < sides; j++) {
            final j1 = (j + 1) % sides;
            m.face(
              [rows[r][j], rows[r][j1], rows[r + 1][j1], rows[r + 1][j]],
              [
                SlimeTex.teeth.at(steps[r], (j + 0.5) / sides),
                SlimeTex.teeth.at(steps[r], math.min(1, (j + 1.5) / sides)),
                SlimeTex.teeth.at(steps[r + 1], math.min(1, (j + 1.5) / sides)),
                SlimeTex.teeth.at(steps[r + 1], (j + 0.5) / sides),
              ],
              inside: behind(
                rows[r][j],
                rows[r][j1],
                (rows[r + 1][j] + rows[r + 1][j1]) / 2,
              ),
              sort: n * (0.1 * mw),
            );
          }
        }
        for (var j = 0; j < sides; j++) {
          final j1 = (j + 1) % sides;
          m.face(
            [last[j], last[j1], tip],
            [
              SlimeTex.teeth.at(steps.last, (j + 0.5) / sides),
              SlimeTex.teeth.at(steps.last, math.min(1, (j + 1.5) / sides)),
              SlimeTex.teeth.at(1, 0.5),
            ],
            inside: behind(last[j], last[j1], tip),
            sort: n * (0.1 * mw),
          );
        }
      }
    }
  }
  m.defaultWeights = null;

  // The tongue: from the throat to behind the lower teeth.
  {
    final reach = math.min(0.62 * full, 0.5) * mw;
    const run = [0.0, 0.3, 0.6, 0.85, 1.0];
    const wide = [0.2, 0.235, 0.23, 0.17, 0.07];
    const high = [0.07, 0.075, 0.07, 0.055, 0.02];
    final sides = math.max(6, math.min(8, fine + 1));
    final floor = -hy + 0.17 * mw;
    Vector3 middle(int i) => on(
      0,
      floor + 0.05 * mw * math.sin(math.pi * run[i]) - 0.02 * mw * run[i],
      -0.17 * mw - reach * (1 - run[i]),
    );
    final right = Vector3(0, 1, 0).cross(n).normalized();
    final top = n.cross(right);
    final rows = [
      for (var i = 0; i < run.length; i++)
        [
          for (var j = 0; j < sides; j++)
            () {
              final g = 2 * math.pi * j / sides;
              // (A groove down its middle.)
              final y = math.cos(g);
              final dip = y > 0.9 ? 0.72 : 1.0;
              return over(
                middle(i) +
                    right * (math.sin(g) * wide[i] * mw) +
                    top * (y * dip * high[i] * mw),
              );
            }(),
        ],
    ];
    Map<String, double> w(int i) =>
        mixWeights(jaw, deep(middle(i)), 0.5 * (1 - run[i]) * (1 - run[i]));
    for (var i = 0; i + 1 < run.length; i++) {
      for (var j = 0; j < sides; j++) {
        final j1 = (j + 1) % sides;
        m.face(
          [rows[i][j], rows[i][j1], rows[i + 1][j1], rows[i + 1][j]],
          [
            SlimeTex.mouth.at(j / sides, 0.5 + 0.48 * run[i]),
            SlimeTex.mouth.at((j + 1) / sides, 0.5 + 0.48 * run[i]),
            SlimeTex.mouth.at((j + 1) / sides, 0.5 + 0.48 * run[i + 1]),
            SlimeTex.mouth.at(j / sides, 0.5 + 0.48 * run[i + 1]),
          ],
          inside: (middle(i) + middle(i + 1)) / 2,
          weights: [w(i), w(i), w(i + 1), w(i + 1)],
        );
      }
    }
    final end = rows.last;
    final tip = over(middle(run.length - 1) + n * (0.03 * mw));
    final ahead = tip - middle(run.length - 1);
    final round = right.cross(ahead).dot(top) < 0 ? -1.0 : 1.0;
    for (var j = 0; j < sides; j++) {
      final a = end[j], b = end[(j + 1) % sides];
      m.face(
        [a, b, tip],
        [for (var q = 0; q < 3; q++) SlimeTex.mouth.at(0.5, 0.96)],
        inside:
            (a + b + tip) / 3 -
            (b - a).cross(tip - a).normalized() * (round * mw),
        weights: [w(4), w(4), w(4)],
      );
    }
  }
}
