/// What makes a slime round: smooth shading over its faces, and the round
/// shapes that sit on it (thorns, eyes), each closer to its true curve
/// than the hard faces the other monsters are cut from.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show TexRect, facetShade;
import 'package:engine3d/engine3d.dart';

import '../mesher.dart';
import '../model.dart';

/// How finely a slime is cut: [around] and [rings] its body, [arm] the
/// sides of a tendril, [eye] those of an eye, [thorn] those of a spike,
/// [small] those of a small ball. [things]: the most it shows of what it has
/// swallowed.
typedef SlimeCut = ({
  int around,
  int rings,
  int arm,
  int eye,
  int thorn,
  int small,
  int things,
});

/// The cuts a slime is tried at, finest first: one carrying a lot takes the
/// first that leaves it within [slimeBudget] triangles.
const slimeCuts = <SlimeCut>[
  (around: 48, rings: 20, arm: 10, eye: 14, thorn: 7, small: 10, things: 6),
  (around: 40, rings: 17, arm: 8, eye: 12, thorn: 6, small: 8, things: 6),
  (around: 36, rings: 14, arm: 8, eye: 10, thorn: 5, small: 8, things: 6),
  (around: 32, rings: 12, arm: 7, eye: 8, thorn: 4, small: 6, things: 6),
  (around: 28, rings: 11, arm: 6, eye: 7, thorn: 4, small: 6, things: 6),
  (around: 24, rings: 10, arm: 5, eye: 6, thorn: 4, small: 5, things: 6),
  (around: 22, rings: 8, arm: 5, eye: 6, thorn: 3, small: 5, things: 6),
  (around: 22, rings: 8, arm: 5, eye: 6, thorn: 3, small: 5, things: 5),
  (around: 22, rings: 8, arm: 5, eye: 6, thorn: 3, small: 5, things: 4),
  (around: 22, rings: 8, arm: 5, eye: 6, thorn: 3, small: 5, things: 3),
  (around: 22, rings: 8, arm: 5, eye: 6, thorn: 3, small: 5, things: 2),
  (around: 22, rings: 8, arm: 5, eye: 6, thorn: 3, small: 5, things: 1),
  (around: 22, rings: 7, arm: 5, eye: 6, thorn: 3, small: 4, things: 1),
  (around: 20, rings: 6, arm: 4, eye: 6, thorn: 3, small: 4, things: 1),
  (around: 18, rings: 6, arm: 4, eye: 5, thorn: 3, small: 3, things: 1),
  (around: 16, rings: 5, arm: 3, eye: 5, thorn: 3, small: 3, things: 1),
];

/// A brain's, tried before the rest: its folds need it.
const brainCut = (
  around: 60,
  rings: 22,
  arm: 8,
  eye: 12,
  thorn: 6,
  small: 8,
  things: 6,
);

/// The most triangles a slime has, its element's lights and all.
const slimeBudget = 3150;

/// [m] built with smooth shading: each corner's normal is shared by the
/// faces that meet there, unless they meet at more than [crease] radians (a
/// blade's edge stays an edge), and the light baked in follows it. Corners
/// that come out the same are one.
(Mesh, MonsterSkin?) roundOff(Mesher m, {double crease = 1.25}) {
  final mesh = m.build(), skin = m.skin();
  final p = mesh.positions, idx = mesh.indices;
  final n = p.length ~/ 3;
  Vector3 at(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
  // (Which corners are at one place, to a share of the piece's size.)
  var big = 1e-6;
  for (final v in p) {
    big = math.max(big, v.abs());
  }
  final grid = 2e5 / big;
  (int, int, int) place(int i) => (
    (p[i * 3] * grid).round(),
    (p[i * 3 + 1] * grid).round(),
    (p[i * 3 + 2] * grid).round(),
  );
  final flat = List.generate(n, (_) => Vector3.zero());
  final faces = <(int, int, int), List<(Vector3, double)>>{};
  for (var t = 0; t + 2 < idx.length; t += 3) {
    for (var c = 0; c < 3; c++) {
      final i = idx[t + c];
      final a = at(idx[t + (c + 1) % 3]) - at(i);
      final b = at(idx[t + (c + 2) % 3]) - at(i);
      final area = a.cross(b).length;
      final la = a.length, lb = b.length;
      if (area < 1e-16 || la < 1e-9 || lb < 1e-9) continue;
      flat[i] = Vector3(
        mesh.normals[i * 3],
        mesh.normals[i * 3 + 1],
        mesh.normals[i * 3 + 2],
      );
      final turn = math.acos((a.dot(b) / (la * lb)).clamp(-1.0, 1.0));
      faces.putIfAbsent(place(i), () => []).add((flat[i], turn));
    }
  }
  final least = math.cos(crease);
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final col = <int>[], joints = <int>[], weight = <double>[];
  final to = List.filled(n, 0);
  final seen = <Object, int>{};
  for (var i = 0; i < n; i++) {
    final own = flat[i];
    var s = Vector3.zero();
    for (final (f, turn) in faces[place(i)] ?? const <(Vector3, double)>[]) {
      if (f.dot(own) >= least) s += f * turn;
    }
    s = s.length < 1e-6 ? own : s.normalized();
    final u = mesh.uvs[i * 2], v = mesh.uvs[i * 2 + 1];
    final key = (
      place(i),
      (s.x * 500).round(),
      (s.y * 500).round(),
      (s.z * 500).round(),
      (u * 8192).round(),
      (v * 8192).round(),
      // (Two at one place that follow different joints stay two.)
      skin == null
          ? ''
          : [
              for (var q = 0; q < 4; q++)
                '${skin.index[i * 4 + q]}:'
                    '${(skin.weight[i * 4 + q] * 1000).round()}',
            ].join(','),
    );
    to[i] = seen.putIfAbsent(key, () {
      pos.addAll([p[i * 3], p[i * 3 + 1], p[i * 3 + 2]]);
      nor.addAll([s.x, s.y, s.z]);
      uv.addAll([u, v]);
      final shade = (facetShade(s).clamp(0.0, 1.0) * 255).round();
      col.add(0xFF000000 | (shade << 16) | (shade << 8) | shade);
      if (skin != null) {
        for (var q = 0; q < 4; q++) {
          joints.add(skin.index[i * 4 + q]);
          weight.add(skin.weight[i * 4 + q]);
        }
      }
      return col.length - 1;
    });
  }
  return (
    Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nor),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList([for (final i in idx) to[i]]),
      colors: Uint32List.fromList(col),
      sortOffsets: mesh.sortOffsets,
    ),
    skin == null
        ? null
        : MonsterSkin(
            skin.joints,
            Uint16List.fromList(joints),
            Float32List.fromList(weight),
          ),
  );
}

/// [n] places from [from] to [to] (both in), closest together where the
/// line [at] draws turns most ([corners]: how much that counts, against how
/// far it runs), so its corners come out round.
List<double> placesAlong(
  (double, double) Function(double) at,
  double from,
  double to,
  int n, {
  double corners = 0.5,
}) {
  const steps = 600;
  final pts = [
    for (var i = 0; i <= steps; i++) at(from + (to - from) * i / steps),
  ];
  double way(int i) =>
      math.atan2(pts[i + 1].$2 - pts[i].$2, pts[i + 1].$1 - pts[i].$1);
  final far = <double>[], bend = <double>[];
  var length = 0.0, turned = 0.0;
  for (var i = 0; i < steps; i++) {
    final dx = pts[i + 1].$1 - pts[i].$1, dy = pts[i + 1].$2 - pts[i].$2;
    far.add(math.sqrt(dx * dx + dy * dy));
    var b = i == 0 ? 0.0 : (way(i) - way(i - 1)).abs();
    if (b > math.pi) b = 2 * math.pi - b;
    bend.add(b);
    length += far.last;
    turned += b;
  }
  final sum = <double>[0];
  for (var i = 0; i < steps; i++) {
    sum.add(
      sum.last +
          (1 - corners) * far[i] / math.max(1e-9, length) +
          corners * (turned < 1e-6 ? 1 / steps : bend[i] / turned),
    );
  }
  final out = <double>[from];
  var i = 0;
  for (var k = 1; k < n - 1; k++) {
    final want = sum.last * k / (n - 1);
    while (i + 1 < steps && sum[i + 1] < want) {
      i++;
    }
    final f = (want - sum[i]) / math.max(1e-12, sum[i + 1] - sum[i]);
    out.add(from + (to - from) * (i + f.clamp(0.0, 1.0)) / steps);
  }
  return out..add(to);
}

/// A curve through [pts], [each] steps from one to the next.
List<Vector3> curveThrough(List<Vector3> pts, int each) {
  Vector3 at(int i) => i < 0
      ? pts[0] * 2 - pts[1]
      : i >= pts.length
      ? pts.last * 2 - pts[pts.length - 2]
      : pts[i];
  return [
    for (var s = 0; s + 1 < pts.length; s++)
      for (var q = 0; q < each; q++)
        () {
          final f = q / each, f2 = f * f, f3 = f2 * f;
          final a = at(s - 1), b = at(s), c = at(s + 1), d = at(s + 2);
          return (b * 2 +
                  (c - a) * f +
                  (a * 2 - b * 5 + c * 4 - d) * f2 +
                  (b * 3 - a - c * 3 + d) * f3) *
              0.5;
        }(),
    pts.last,
  ];
}

/// [r] at each of [each] steps between its own, to go with [curveThrough].
List<double> stepsBetween(List<double> r, int each) => [
  for (var s = 0; s + 1 < r.length; s++)
    for (var q = 0; q < each; q++) r[s] + (r[s + 1] - r[s]) * q / each,
  r.last,
];

/// A round thorn from [at] out along [out], bending over toward [lean]:
/// its tip where [spikeAt]'s would be. [seat]: where a corner of its foot
/// lands on the body, so none of it shows through clear jelly.
void thornAt(
  Mesher m,
  Vector3 at,
  Vector3 out,
  Vector3 lean,
  double len,
  double w,
  TexRect t, {
  int k = 6,
  Vector3 Function(Vector3 p, Vector3 out)? seat,
}) {
  final n = out.normalized();
  var a = lean - n * lean.dot(n);
  if (a.length < 1e-6) a = Vector3(n.y, n.z, n.x);
  a.normalize();
  final b = n.cross(a);
  final steps = k > 4 ? const [0.0, 0.3, 0.65, 0.9] : const [0.0, 0.45, 0.85];
  Vector3 mid(double f) =>
      at +
      n * (len * 0.85 * f - (1 - f) * w * 0.5) +
      a * (len * 0.55 * math.pow(f, 1.7));
  Vector3 rim(double f, int j) {
    final g = 2 * math.pi * j / k;
    final r = w * (f == 0 ? 1 : math.pow(1 - f, 0.8));
    final p = mid(f) + a * (math.cos(g) * r) + b * (math.sin(g) * r);
    return f == 0 && seat != null ? seat(p, n) : p;
  }

  final sort = n * (len * 0.4);
  for (var i = 0; i < steps.length; i++) {
    final f0 = steps[i], last = i + 1 == steps.length;
    final f1 = last ? 1.0 : steps[i + 1];
    final inside = last ? mid(f0 - 0.1) : mid((f0 + f1) / 2);
    for (var j = 0; j < k; j++) {
      m.face(
        [
          rim(f0, j),
          rim(f0, j + 1),
          if (last) mid(1) else ...[rim(f1, j + 1), rim(f1, j)],
        ],
        [
          t.at(0.1 + 0.8 * f0, 0.1 + 0.8 * j / k),
          t.at(0.1 + 0.8 * f0, 0.1 + 0.8 * (j + 1) / k),
          if (last)
            t.at(0.9, 0.5)
          else ...[
            t.at(0.1 + 0.8 * f1, 0.1 + 0.8 * (j + 1) / k),
            t.at(0.1 + 0.8 * f1, 0.1 + 0.8 * j / k),
          ],
        ],
        inside: inside,
        sort: sort,
      );
    }
  }
}

/// A round dome of [radius] on a body at [at], looking along [normal]: as
/// [eyeDome], its picture lying on it the same way, on [k] sides. It starts
/// where it comes out of the body ([round]: how round that is there, a
/// radius), so none of it shows through clear jelly.
void roundDome(
  Mesher m,
  Vector3 at,
  Vector3 normal,
  double radius,
  TexRect t, {
  double sink = 0.22,
  double round = double.infinity,
  int k = 12,
}) {
  final n = normal.normalized();
  var a = Vector3(0, 1, 0) - n * n.y;
  if (a.length < 1e-6) a = Vector3(0, 0, 1) - n * n.z;
  a.normalize();
  final b = n.cross(a);
  final c = at - n * (radius * sink);
  // (The body falls away from under its rim.)
  final up0 = math.asin(
    ((sink - 0.5 * radius / round - 0.05) / 0.82).clamp(0.0, 0.7),
  );
  final n0 = k >= 12 ? 4 : 3;
  final ups = [for (var i = 0; i < n0; i++) up0 + (math.pi / 2 - up0) * i / n0];
  Vector3 on(double up, int j) {
    final g = 2 * math.pi * j / k, r = radius * math.cos(up);
    return c +
        n * (radius * 0.82 * math.sin(up)) +
        a * (math.cos(g) * r) +
        b * (math.sin(g) * r);
  }

  (double, double) uv(double up, int j) {
    final r = math.cos(up);
    final q = r < 0.74 ? r * 0.66 / 0.74 : 0.66 + (r - 0.74) * 0.34 / 0.26;
    final g = 2 * math.pi * j / k;
    return t.at(0.5 + 0.5 * q * math.sin(g), 0.5 - 0.5 * q * math.cos(g));
  }

  final apex = c + n * (radius * 0.82), sort = n * radius;
  for (var i = 0; i < ups.length; i++) {
    final last = i + 1 == ups.length;
    for (var j = 0; j < k; j++) {
      m.face(
        [
          on(ups[i], j),
          on(ups[i], j + 1),
          if (last) apex else ...[on(ups[i + 1], j + 1), on(ups[i + 1], j)],
        ],
        [
          uv(ups[i], j),
          uv(ups[i], j + 1),
          if (last)
            t.at(0.5, 0.5)
          else ...[
            uv(ups[i + 1], j + 1),
            uv(ups[i + 1], j),
          ],
        ],
        inside: c,
        sort: sort,
      );
    }
  }
}
