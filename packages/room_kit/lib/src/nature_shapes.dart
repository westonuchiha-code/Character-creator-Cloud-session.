/// Shape helpers for the outdoor plants and rocks (nature_objects.dart).
///
/// Everything grown is one skin: rings of points from the ground up,
/// trunk into crown, so nothing cuts through anything (no depth
/// buffer). A skin's rings may sit off centre (a leaning trunk, a
/// bending blade), turn against each other, bulge in lobes and be
/// roughened point by point, always the same way for the same seed.
/// Fronds and long leaves are flat strips with a face each side; flower
/// heads and berries are small closed shapes standing clear of what
/// they grow from.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'nature_photos.dart' show naturePhotoOf;

/// A ring of a skin: its height [y], radii ([r]; [rz] along z if not
/// round) and middle ([cx], [cz]); turned [turn] steps of a side
/// against a ring with none; each point moved in or out by up to
/// [rough] of its radius and up or down by up to [lift] metres; [lobe]
/// of its radius more or less in [lobes] waves round it; squared off by
/// [square] (0 round .. 1 a rectangle). The band from it up to the next
/// ring (and a cap over the last) is drawn in [c] with [tex].
class NtRing {
  const NtRing(
    this.y,
    this.r,
    this.c, {
    this.rz,
    this.cx = 0,
    this.cz = 0,
    this.turn = 0,
    this.rough = 0,
    this.lift = 0,
    this.lobes = 0,
    this.lobe = 0,
    this.square = 0,
    this.tex,
  });
  final double y, r, cx, cz, turn, rough, lift, lobe, square;
  final double? rz;
  final int c, lobes;
  final String? tex;
}

/// Collects triangles by colour and texture and hands them to a
/// [ShapeKit] as one mesh each ([done]).
class NtKit {
  NtKit(this.k);
  final ShapeKit k;
  final _meshes = <(int, String?), MeshBuilder>{};

  /// The (colour, texture) that is a sheet lying on the ground under the
  /// rest ([ShapePart.lying]).
  (int, String?)? lying;

  /// A flat triangle [a], [b], [c] (counter-clockwise from outside) in
  /// [colour], its texture coordinates [ua], [ub], [uc].
  void tri(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    int colour, {
    String? tex,
    (double, double) ua = (0, 0),
    (double, double) ub = (0, 0),
    (double, double) uc = (0, 0),
  }) {
    final n = (b - a).cross(c - a);
    if (n.length < 1e-9) return;
    n.normalize();
    _put(a, b, c, n, n, n, colour, tex, ua, ub, uc);
  }

  /// A triangle with a normal at each corner ([na], [nb], [nc]): lit
  /// smoothly across, so a round thing looks round.
  void _put(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 na,
    Vector3 nb,
    Vector3 nc,
    int colour,
    String? tex,
    (double, double) ua,
    (double, double) ub,
    (double, double) uc,
  ) {
    final m = _meshes[(colour, tex)] ??= MeshBuilder();
    final i = m.vertex(a.x, a.y, a.z, na.x, na.y, na.z, ua.$1, ua.$2);
    m.vertex(b.x, b.y, b.z, nb.x, nb.y, nb.z, ub.$1, ub.$2);
    m.vertex(c.x, c.y, c.z, nc.x, nc.y, nc.z, uc.$1, uc.$2);
    m.triangle(i, i + 1, i + 2);
  }

  /// Hands every mesh to the kit.
  void done() {
    for (final e in _meshes.entries) {
      k.mesh(
        e.value.build(),
        e.key.$1,
        tex: e.key.$2,
        // (The Photo look: the owner's photo grain in its place.)
        alt: e.key.$2 == null ? null : naturePhotoOf(e.key.$2!),
        map: const TexMap.mesh(),
        lying: e.key == lying,
      );
    }
    _meshes.clear();
  }

  static double _hash(int seed, int a, int b) {
    var x = (seed * 374761393 + a * 668265263 + b * 2147483647) & 0x7FFFFFFF;
    x = ((x ^ (x >> 13)) * 1274126177) & 0x7FFFFFFF;
    x ^= x >> 16;
    return (x % 2001) / 1000 - 1;
  }

  /// Point [j] of ring [i] of [rings] ([sides] round, roughened by
  /// [seed]).
  static Vector3 point(List<NtRing> rings, int sides, int seed, int i, int j) {
    final g = rings[i];
    final t = (j + g.turn) * 2 * math.pi / sides;
    final jj = j % sides;
    var f = 1 + g.rough * _hash(seed, i, jj);
    if (g.lobes > 0) f += g.lobe * math.cos(g.lobes * t + seed);
    var sx = math.sin(t), sz = math.cos(t);
    if (g.square > 0) {
      final e = 1 - g.square * 0.75;
      sx = sx.sign * math.pow(sx.abs(), e);
      sz = sz.sign * math.pow(sz.abs(), e);
    }
    return Vector3(
      g.cx + g.r * f * sx,
      g.y + g.lift * _hash(seed + 77, i, jj),
      g.cz + (g.rz ?? g.r) * f * sz,
    );
  }

  /// A skin through [rings] (bottom to top, [sides] round, faces
  /// outward), closed by a fan to [apex] over the last ring's middle if
  /// given; open underneath (it stands on the ground). Its textures
  /// repeat every [m] metres. A [smooth] skin is lit smoothly across its
  /// faces (a bush's leafy dome) rather than facet by facet (a rock).
  void skin(
    List<NtRing> rings,
    int sides, {
    int seed = 1,
    double? apex,
    double m = 0.8,
    bool smooth = false,
  }) {
    // (Its triangles, then drawn with a normal per corner: each face's
    // own, or for a smooth skin the faces' round each point summed.)
    final faces =
        <
          (
            List<Vector3>,
            List<(int, int)>,
            int,
            String?,
            List<(double, double)>,
          )
        >[];
    void face(
      Vector3 a,
      Vector3 b,
      Vector3 c,
      (int, int) ka,
      (int, int) kb,
      (int, int) kc,
      int colour,
      String? tex,
      (double, double) ua,
      (double, double) ub,
      (double, double) uc,
    ) => faces.add(([a, b, c], [ka, kb, kc], colour, tex, [ua, ub, uc]));

    var widest = 0.0;
    for (final g in rings) {
      widest = math.max(widest, math.max(g.r, g.rz ?? g.r));
    }
    final around = math.max(1, (2 * math.pi * widest / m).round());
    (double, double) uv(int i, int j, double v) =>
        ((j + rings[i].turn) / sides * around, -v);
    var v = 0.0;
    for (var i = 0; i + 1 < rings.length; i++) {
      final lo = rings[i], hi = rings[i + 1];
      final step =
          math.sqrt(
            math.pow(hi.r - lo.r, 2) +
                math.pow(hi.y - lo.y, 2) +
                math.pow(hi.cx - lo.cx, 2) +
                math.pow(hi.cz - lo.cz, 2),
          ) /
          m;
      for (var j = 0; j < sides; j++) {
        final l0 = point(rings, sides, seed, i, j);
        final l1 = point(rings, sides, seed, i, j + 1);
        final h0 = point(rings, sides, seed, i + 1, j);
        final h1 = point(rings, sides, seed, i + 1, j + 1);
        final ul0 = uv(i, j, v), ul1 = uv(i, j + 1, v);
        final uh0 = uv(i + 1, j, v + step), uh1 = uv(i + 1, j + 1, v + step);
        // (Cut along the shorter diagonal: turned rings make a band of
        // triangles pointing up and down in turn.)
        final kl0 = (i, j), kl1 = (i, (j + 1) % sides);
        final kh0 = (i + 1, j), kh1 = (i + 1, (j + 1) % sides);
        if ((l0 - h1).length <= (l1 - h0).length) {
          face(l0, l1, h1, kl0, kl1, kh1, lo.c, lo.tex, ul0, ul1, uh1);
          face(l0, h1, h0, kl0, kh1, kh0, lo.c, lo.tex, ul0, uh1, uh0);
        } else {
          face(l0, l1, h0, kl0, kl1, kh0, lo.c, lo.tex, ul0, ul1, uh0);
          face(l1, h1, h0, kl1, kh1, kh0, lo.c, lo.tex, ul1, uh1, uh0);
        }
      }
      v += step;
    }
    if (apex != null) {
      final top = rings.last, i = rings.length - 1;
      final c = Vector3(top.cx, apex, top.cz);
      for (var j = 0; j < sides; j++) {
        final a = point(rings, sides, seed, i, j);
        final d = point(rings, sides, seed, i, j + 1);
        face(
          c,
          a,
          d,
          (-1, 0),
          (i, j),
          (i, (j + 1) % sides),
          top.c,
          top.tex,
          (c.x / m, c.z / m),
          (a.x / m, a.z / m),
          (d.x / m, d.z / m),
        );
      }
    }
    final sums = <(int, int), Vector3>{};
    if (smooth) {
      for (final f in faces) {
        final p = f.$1;
        final n = (p[1] - p[0]).cross(p[2] - p[0]);
        for (final key in f.$2) {
          (sums[key] ??= Vector3.zero()).add(n);
        }
      }
      // (The top stays straight up.)
      sums[(-1, 0)] = Vector3(0, 1, 0);
    }
    for (final f in faces) {
      final p = f.$1, uv = f.$5;
      final flat = (p[1] - p[0]).cross(p[2] - p[0]);
      if (flat.length < 1e-9) continue;
      flat.normalize();
      Vector3 normal(int k) {
        final s = sums[f.$2[k]];
        if (s == null || s.length < 1e-9) return flat;
        return s.normalized();
      }

      _put(
        p[0],
        p[1],
        p[2],
        normal(0),
        normal(1),
        normal(2),
        f.$3,
        f.$4,
        uv[0],
        uv[1],
        uv[2],
      );
    }
  }

  /// A flat strip through [pts] (a frond from its root to its tip),
  /// [half] wide either side of each point (0: it ends in a point),
  /// lying across [side], a face each side. Its picture runs across it
  /// once and along it every [m] metres.
  void strip(
    List<Vector3> pts,
    List<double> half,
    Vector3 side,
    int c, {
    String? tex,
    double m = 0.4,
  }) {
    final widest = half.reduce(math.max);
    var v = 0.0;
    for (var i = 0; i + 1 < pts.length; i++) {
      final a0 = pts[i] - side * half[i], a1 = pts[i] + side * half[i];
      final b0 = pts[i + 1] - side * half[i + 1];
      final b1 = pts[i + 1] + side * half[i + 1];
      final w = v + (pts[i + 1] - pts[i]).length / m;
      (double, double) u(double h, double sign, double at) =>
          (0.5 + sign * 0.5 * h / widest, -at);
      final ua0 = u(half[i], -1, v), ua1 = u(half[i], 1, v);
      final ub0 = u(half[i + 1], -1, w), ub1 = u(half[i + 1], 1, w);
      tri(a0, a1, b1, c, tex: tex, ua: ua0, ub: ua1, uc: ub1);
      tri(a0, b1, b0, c, tex: tex, ua: ua0, ub: ub1, uc: ub0);
      tri(a1, a0, b1, c, tex: tex, ua: ua1, ub: ua0, uc: ub1);
      tri(b1, a0, b0, c, tex: tex, ua: ub1, ub: ua0, uc: ub0);
      v = w;
    }
  }

  /// Two unit vectors square to [axis] and to each other.
  static (Vector3, Vector3) _across(Vector3 axis) {
    final ref = axis.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0);
    final u = axis.cross(ref)..normalize();
    final w = u.cross(axis)..normalize();
    return (u, w);
  }

  /// A closed bud at [at] along [axis]: a ring of [sides] points [r]
  /// out, a point [up] ahead of it and one [down] behind (0: open behind): a
  /// berry, a tulip's cup, a seed head; lit like a ball if [smooth].
  void bud(
    Vector3 at,
    Vector3 axis,
    double r,
    double up,
    double down,
    int sides,
    int c, {
    int? under,
    double turn = 0,
    bool smooth = false,
  }) {
    final n = axis.normalized();
    final (u, w) = _across(n);
    Vector3 p(int j) {
      final t = (j + turn) * 2 * math.pi / sides;
      return at + u * (r * math.sin(t)) + w * (r * math.cos(t));
    }

    final top = at + n * up, bottom = at - n * down;
    for (var j = 0; j < sides; j++) {
      if (smooth) {
        // (Round: each corner lit as if on a ball.)
        final a = p(j), b = p(j + 1);
        final na = (a - at).normalized(), nb = (b - at).normalized();
        _put(top, a, b, n, na, nb, c, null, (0, 0), (0, 0), (0, 0));
        if (down > 0) {
          _put(bottom, b, a, -n, nb, na, under ?? c, null, (0, 0), (0, 0), (
            0,
            0,
          ));
        }
        continue;
      }
      tri(top, p(j), p(j + 1), c);
      if (down > 0) tri(bottom, p(j + 1), p(j), under ?? c);
    }
  }

  /// A flower's open face at [at] looking along [axis]: [petals] petals
  /// [r] long (the notches between them [notch] of that) in [c], its
  /// back a shallow cone [dish] of [r] deep in [under], and a raised
  /// middle [eye] of [r] across in [eyeColour], standing just off the
  /// petals.
  void bloom(
    Vector3 at,
    Vector3 axis,
    double r,
    int petals,
    int c,
    int under,
    int eyeColour, {
    double notch = 0.45,
    double dish = 0.3,
    double eye = 0.34,
    double turn = 0,
  }) {
    final n = axis.normalized();
    final (u, w) = _across(n);
    final count = petals * 2;
    Vector3 p(int j) {
      final t = (j + turn) * 2 * math.pi / count;
      final rr = r * (j.isEven ? 1 : notch);
      return at + u * (rr * math.sin(t)) + w * (rr * math.cos(t));
    }

    final back = at - n * (r * dish);
    for (var j = 0; j < count; j++) {
      tri(at, p(j), p(j + 1), c);
      tri(back, p(j + 1), p(j), under);
    }
    bud(at + n * 0.004, n, r * eye, r * eye * 0.4, 0, 4, eyeColour);
  }
}
