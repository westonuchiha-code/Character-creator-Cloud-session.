/// What every monster's builder shares: a piece built face by face (each
/// face flat, the light baked into it, as the characters are), rounded
/// sections, tubes, knuckles, spikes and eye domes. A piece is rigid on
/// its joint, or skinned ([Mesher.skinned]: each corner follows up to
/// four joints by weight, as a bat's wing membrane follows its fingers).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show TexRect, facetShade;
import 'package:engine3d/engine3d.dart';

import 'model.dart';

/// A rounded section: its surface at [point] (s from -1, the back, to 1,
/// the front; a round it from 0, the top, toward +X at pi/2).
abstract interface class SectionShape {
  Vector3 point(double s, double a);
}

/// Builds one piece face by face, in its joint's space (from [origin],
/// the joint's rest place), on a texture page [texels] square.
class Mesher {
  Mesher(this.origin, {this.texels = 128, this.joint});
  final Vector3 origin;
  final double texels;

  /// The joint a skinned piece's faces follow when given no weights
  /// (null: the piece is rigid and takes no weights).
  final String? joint;

  /// The weights a skinned piece's faces take when given none (null:
  /// [joint] alone).
  Map<String, double>? defaultWeights;
  final _p = <double>[], _n = <double>[], _uv = <double>[];
  final _c = <int>[], _i = <int>[], _s = <double>[];
  final _j = <int>[], _w = <double>[];
  final _names = <String>[];
  var _sorted = false;

  int get triangles => _i.length ~/ 3;
  bool get skinned => joint != null;

  int _jointNo(String name) {
    final i = _names.indexOf(name);
    if (i >= 0) return i;
    _names.add(name);
    return _names.length - 1;
  }

  void _weigh(Map<String, double>? w) {
    final list = (w == null || w.isEmpty)
        ? [MapEntry(joint!, 1.0)]
        : (w.entries.where((e) => e.value > 1e-4).toList()
            ..sort((a, b) => b.value.compareTo(a.value)));
    final top = list.take(4).toList();
    var sum = 0.0;
    for (final e in top) {
      sum += e.value;
    }
    if (sum <= 0) {
      top
        ..clear()
        ..add(MapEntry(joint!, 1.0));
      sum = 1;
    }
    for (var k = 0; k < 4; k++) {
      if (k < top.length) {
        _j.add(_jointNo(top[k].key));
        _w.add(top[k].value / sum);
      } else {
        _j.add(0);
        _w.add(0);
      }
    }
  }

  /// A flat face through [pts] (texels [uv] of the page), facing away
  /// from [inside]; it sorts as if [sort] further along it (world). A
  /// skinned piece's corners follow [weights] (joint name to weight, one
  /// map a corner; none: [joint]). [light]: how light each corner is, for
  /// the light that is baked into every face.
  void face(
    List<Vector3> pts,
    List<(double, double)> uv, {
    required Vector3 inside,
    Vector3? sort,
    List<Map<String, double>>? weights,
    List<double>? light,
  }) {
    final n = Vector3.zero(), mid = Vector3.zero();
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      n.x += (a.y - b.y) * (a.z + b.z);
      n.y += (a.z - b.z) * (a.x + b.x);
      n.z += (a.x - b.x) * (a.y + b.y);
      mid.add(a);
    }
    if (n.length < 1e-14) return;
    n.normalize();
    mid.scale(1 / pts.length);
    var order = [for (var i = 0; i < pts.length; i++) i];
    if (n.dot(mid - inside) < 0) {
      n.negate();
      order = order.reversed.toList();
    }
    final first = _p.length ~/ 3;
    final shade = (facetShade(n).clamp(0.0, 1.0) * 255).round();
    for (final i in order) {
      final q = pts[i] - origin;
      _p.addAll([q.x, q.y, q.z]);
      _n.addAll([n.x, n.y, n.z]);
      _uv.addAll([uv[i].$1 / texels, uv[i].$2 / texels]);
      final c = light == null
          ? shade
          : (light[i].clamp(0.0, 1.0) * 255).round();
      _c.add(0xFF000000 | (c << 16) | (c << 8) | c);
      if (skinned) _weigh(weights?[i] ?? defaultWeights);
    }
    for (var k = 1; k + 1 < pts.length; k++) {
      _i.addAll([first, first + k, first + k + 1]);
      if (sort != null) _sorted = true;
      _s.addAll(sort == null ? const [0, 0, 0] : [sort.x, sort.y, sort.z]);
    }
  }

  Mesh build() => Mesh(
    positions: Float32List.fromList(_p),
    normals: Float32List.fromList(_n),
    uvs: Float32List.fromList(_uv),
    indices: Uint32List.fromList(_i),
    colors: Uint32List.fromList(_c),
    sortOffsets: _sorted ? Float32List.fromList(_s) : null,
  );

  /// A skinned piece's weights (null: rigid).
  MonsterSkin? skin() => skinned
      ? MonsterSkin(
          List.of(_names),
          Uint16List.fromList(_j),
          Float32List.fromList(_w),
        )
      : null;
}

/// A rounded section ([body], placed at [at] in the world) as rings at
/// [ss] (between -1 and 1) of [k] facets, closed to a point at each end.
void loftSection(
  Mesher m,
  SectionShape body,
  Vector3 at,
  List<double> ss,
  int k,
  TexRect r,
) {
  Vector3 pt(double s, double a) => body.point(s, a) + at;
  Vector3 axis(double s) => (pt(s, 0) + pt(s, math.pi)) / 2;
  double ang(int i) => -math.pi + 2 * math.pi * i / k;
  double v(double s) => (1 - s) / 2;
  for (var j = 0; j + 1 < ss.length; j++) {
    final s0 = ss[j], s1 = ss[j + 1];
    final inside = axis((s0 + s1) / 2);
    for (var i = 0; i < k; i++) {
      final a0 = ang(i), a1 = ang(i + 1);
      m.face(
        [pt(s0, a0), pt(s0, a1), pt(s1, a1), pt(s1, a0)],
        [
          r.at(i / k, v(s0)),
          r.at((i + 1) / k, v(s0)),
          r.at((i + 1) / k, v(s1)),
          r.at(i / k, v(s1)),
        ],
        inside: inside,
      );
    }
  }
  for (final (end, s, tip) in [
    (ss.first, ss.first, -1.0),
    (ss.last, ss.last, 1.0),
  ]) {
    final p = pt(tip, 0);
    final inside = axis(end);
    for (var i = 0; i < k; i++) {
      final a0 = ang(i), a1 = ang(i + 1);
      m.face(
        [pt(s, a0), pt(s, a1), p],
        [
          r.at(i / k, v(s)),
          r.at((i + 1) / k, v(s)),
          r.at((i + 0.5) / k, v(tip)),
        ],
        inside: inside,
      );
    }
  }
}

/// A tube along [path] (world) with [radii] at its points, [k] sides,
/// its first side toward [up] (flattened by [flatUp] that way and
/// [flatSide] across; [flatUps], if given, each ring more); closed to a point at its end if [pointed], else
/// with a flat end. Texels along [r] (u along it, v round).
void tubeAlong(
  Mesher m,
  List<Vector3> path,
  List<double> radii,
  Vector3 up,
  int k,
  TexRect r, {
  bool pointed = true,
  double flatUp = 1,
  double flatSide = 1,
  List<double>? flatUps,
}) {
  final n = path.length;
  final lens = <double>[0];
  for (var i = 1; i < n; i++) {
    lens.add(lens.last + (path[i] - path[i - 1]).length);
  }
  final total = math.max(lens.last, 1e-9);
  List<Vector3> ring(int i) {
    final t =
        (i == 0
                ? path[1] - path[0]
                : i == n - 1
                ? path[i] - path[i - 1]
                : path[i + 1] - path[i - 1])
            .normalized();
    var a = up - t * up.dot(t);
    if (a.length < 1e-6) a = Vector3(1, 0, 0) - t * t.x;
    a.normalize();
    final b = t.cross(a);
    return [
      for (var j = 0; j < k; j++)
        path[i] +
            a *
                (math.cos(2 * math.pi * (j + 0.5) / k) *
                    radii[i] *
                    flatUp *
                    (flatUps?[i] ?? 1)) +
            b * (math.sin(2 * math.pi * (j + 0.5) / k) * radii[i] * flatSide),
    ];
  }

  final rings = [for (var i = 0; i < n; i++) ring(i)];
  final last = pointed ? n - 1 : n;
  for (var i = 0; i + 1 < last; i++) {
    final inside = (path[i] + path[i + 1]) / 2;
    for (var j = 0; j < k; j++) {
      final j1 = (j + 1) % k;
      final u0 = lens[i] / total, u1 = lens[i + 1] / total;
      m.face(
        [rings[i][j], rings[i][j1], rings[i + 1][j1], rings[i + 1][j]],
        [
          r.at(u0, j / k),
          r.at(u0, (j + 1) / k),
          r.at(u1, (j + 1) / k),
          r.at(u1, j / k),
        ],
        inside: inside,
      );
    }
  }
  if (pointed) {
    final tip = path[n - 1];
    final inside = (path[n - 2] + tip) / 2 - (tip - path[n - 2]) * 0.4;
    for (var j = 0; j < k; j++) {
      final j1 = (j + 1) % k;
      m.face(
        [rings[n - 2][j], rings[n - 2][j1], tip],
        [
          r.at(lens[n - 2] / total, j / k),
          r.at(lens[n - 2] / total, (j + 1) / k),
          r.at(1, (j + 0.5) / k),
        ],
        inside: inside,
      );
    }
  } else {
    final end = rings[n - 1];
    m.face(
      end,
      [for (var j = 0; j < k; j++) r.at(0.98, j / k)],
      inside:
          path[n - 1] - (path[n - 1] - path[n - 2]).normalized() * radii[n - 1],
    );
  }
}

/// A knuckle: a small faceted ball (an octahedron) at [at] along [along].
void knuckleAt(
  Mesher m,
  Vector3 at,
  Vector3 along,
  double r,
  TexRect t, {
  Vector3? sort,
}) {
  final a = along.normalized();
  var b = Vector3(0, 1, 0) - a * a.y;
  if (b.length < 1e-6) b = Vector3(1, 0, 0) - a * a.x;
  b.normalize();
  final c = a.cross(b);
  final pts = [
    at + a * r,
    at - a * r,
    at + b * r,
    at - b * r,
    at + c * r,
    at - c * r,
  ];
  final uv = t.at(0.9, 0.5);
  for (final (i, j, k) in const [
    (0, 2, 4), (0, 4, 3), (0, 3, 5), (0, 5, 2), //
    (1, 4, 2), (1, 3, 4), (1, 5, 3), (1, 2, 5),
  ]) {
    m.face(
      [pts[i], pts[j], pts[k]],
      [uv, t.at(0.86, 0.3), t.at(0.95, 0.7)],
      inside: at,
      sort: sort,
    );
  }
}

/// A spike from [at] out along [out], leaning toward [lean].
void spikeAt(
  Mesher m,
  Vector3 at,
  Vector3 out,
  Vector3 lean,
  double len,
  double w,
  TexRect t,
) {
  final n = out.normalized();
  var a = lean - n * lean.dot(n);
  if (a.length < 1e-6) a = Vector3(n.y, n.z, n.x);
  a.normalize();
  final b = n.cross(a);
  final tip = at + n * (len * 0.85) + a * (len * 0.55);
  final base = [
    at + a * w - n * (w * 0.5),
    at + (b * 0.87 - a * 0.5) * w - n * (w * 0.5),
    at + (-b * 0.87 - a * 0.5) * w - n * (w * 0.5),
  ];
  final sort = n * (len * 0.4);
  for (var i = 0; i < 3; i++) {
    m.face(
      [base[i], base[(i + 1) % 3], tip],
      [t.at(0.1, 0.2), t.at(0.1, 0.8), t.at(0.9, 0.5)],
      inside: at - n * w,
      sort: sort,
    );
  }
}

/// An eye: a dome of [radius] on a body at [at] (world), looking along
/// [normal], painted from [t] (its middle the pupil).
void eyeDome(
  Mesher m,
  Vector3 at,
  Vector3 normal,
  double radius,
  TexRect t, {
  double sink = 0.22,
}) {
  final n = normal.normalized();
  var a = Vector3(0, 1, 0) - n * n.y;
  if (a.length < 1e-6) a = Vector3(0, 0, 1) - n * n.z;
  a.normalize();
  final b = n.cross(a);
  final r = radius;
  final k = r > 0.03 && radius > 0 ? 8 : 6;
  final c = at - n * (r * sink);
  List<Vector3> ring(double rad, double h) => [
    for (var j = 0; j < k; j++)
      c +
          n * h +
          a * (math.cos(2 * math.pi * j / k) * rad) +
          b * (math.sin(2 * math.pi * j / k) * rad),
  ];
  (double, double) uv(double rad, int j) => t.at(
    0.5 + 0.5 * rad * math.sin(2 * math.pi * j / k),
    0.5 - 0.5 * rad * math.cos(2 * math.pi * j / k),
  );
  final base = ring(r, 0), mid = ring(r * 0.74, r * 0.55);
  final apex = c + n * (r * 0.82);
  final sort = n * r;
  for (var j = 0; j < k; j++) {
    final j1 = (j + 1) % k;
    m.face(
      [base[j], base[j1], mid[j1], mid[j]],
      [uv(1, j), uv(1, j1), uv(0.66, j1), uv(0.66, j)],
      inside: c,
      sort: sort,
    );
    m.face(
      [mid[j], mid[j1], apex],
      [uv(0.66, j), uv(0.66, j1), t.at(0.5, 0.5)],
      inside: c,
      sort: sort,
    );
  }
}
