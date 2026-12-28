part of 'armour_build.dart';

// Doors and bonnets made out of shields: a few of them, cut and hammered
// to the panel's own shape, butted edge to edge and welded. They are the
// panel: its outside is taken off the car. Outlines are as seen from the
// front, across and up, the shield one wide each side of its middle.

const _kiteLine = <_P2>[
  (-0.45, 0.98),
  (0, 1.05),
  (0.45, 0.98),
  (0.86, 0.72),
  (1, 0.3),
  (0.9, -0.2),
  (0.55, -0.85),
  (0, -1.4),
  (-0.55, -0.85),
  (-0.9, -0.2),
  (-1, 0.3),
  (-0.86, 0.72),
];
const _heaterLine = <_P2>[
  (-1, 1.0),
  (0, 1.08),
  (1, 1.0),
  (1, 0.1),
  (0.86, -0.45),
  (0.5, -0.95),
  (0, -1.35),
  (-0.5, -0.95),
  (-0.86, -0.45),
  (-1, 0.1),
];
final _roundLine = <_P2>[
  for (var i = 0; i < 12; i++)
    (math.sin((i + 0.5) * math.pi / 6), math.cos((i + 0.5) * math.pi / 6)),
];

/// A point of a shield on its panel: along it, up it, off its skin.
typedef _P3 = (double, double, double);

double _areaOf(List<_P2> q) {
  var a = 0.0;
  for (var i = 0; i < q.length; i++) {
    final (x0, y0) = q[i];
    final (x1, y1) = q[(i + 1) % q.length];
    a += x0 * y1 - x1 * y0;
  }
  return a / 2;
}

/// The convex hull of [points].
List<_P2> _hullOf(List<_P2> points) {
  final q = [
    ...points,
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  List<_P2> half(Iterable<_P2> ps) {
    final h = <_P2>[];
    for (final p in ps) {
      while (h.length > 1) {
        final (ax, ay) = h[h.length - 2];
        final (bx, by) = h.last;
        if ((bx - ax) * (p.$2 - ay) - (by - ay) * (p.$1 - ax) > 1e-7) break;
        h.removeLast();
      }
      h.add(p);
    }
    return h..removeLast();
  }

  return [...half(q), ...half(q.reversed)];
}

/// The convex [q] brought in by [d] all round.
List<_P2> _insetOf(List<_P2> q, double d) {
  final k = _areaOf(q) > 0 ? 1.0 : -1.0;
  _P2 normal(int i) {
    final (ax, ay) = q[i % q.length];
    final (bx, by) = q[(i + 1) % q.length];
    final l = math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2));
    return (-(by - ay) / l * k, (bx - ax) / l * k);
  }

  return [
    for (var i = 0; i < q.length; i++)
      () {
        final (mx, my) = normal(i + q.length - 1);
        final (nx, ny) = normal(i);
        final t = d / math.max(0.35, 1 + mx * nx + my * ny);
        return (q[i].$1 + (mx + nx) * t, q[i].$2 + (my + ny) * t);
      }(),
  ];
}

/// The convex [q] cut off along the line through ([au], [av]): what is on
/// the side its normal ([nu], [nv]) points away from.
List<_P3> _cutOff(List<_P3> q, double au, double av, double nu, double nv) {
  double over(_P3 p) => (p.$1 - au) * nu + (p.$2 - av) * nv;
  final out = <_P3>[];
  for (var i = 0; i < q.length; i++) {
    final p = q[i], e = q[(i + 1) % q.length];
    final x = over(p), y = over(e);
    if (x <= 1e-9) out.add(p);
    if (x < -1e-9 && y > 1e-9 || x > 1e-9 && y < -1e-9) {
      final t = x / (x - y);
      out.add((
        p.$1 + (e.$1 - p.$1) * t,
        p.$2 + (e.$2 - p.$2) * t,
        p.$3 + (e.$3 - p.$3) * t,
      ));
    }
  }
  return out;
}

double _sizeOf(List<_P3> q) =>
    q.length < 3 ? 0 : _areaOf([for (final (u, v, _) in q) (u, v)]).abs();

/// The sides of the convex [line]: a point of each and its normal, out.
List<(double, double, double, double)> _sidesOf(List<_P2> line) {
  final k = _areaOf(line) > 0 ? 1.0 : -1.0;
  return [
    for (var i = 0; i < line.length; i++)
      () {
        final (ax, ay) = line[i];
        final (bx, by) = line[(i + 1) % line.length];
        final l = math.max(
          1e-9,
          math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2)),
        );
        return (ax, ay, (by - ay) / l * k, (ax - bx) / l * k);
      }(),
  ];
}

bool _inOf(List<(double, double, double, double)> sides, double u, double v) =>
    sides.every((s) => (u - s.$1) * s.$3 + (v - s.$2) * s.$4 <= 1e-6);

/// What a shield is like: flat with the arms, hammered to a ridge down
/// its length, or domed.
enum _Field { arms, ridge, dome }

/// One of a panel's shields: where it lies, its outline, its faces.
class _Cut {
  _Cut(
    this.base,
    this.cu,
    this.cv,
    this.w,
    this.field,
    this.one,
    this.two, {
    this.wide = 1,
    this.turn = 0,
    required this.flip,
    required this.up,
  });
  final List<_P2> base;
  final double cu, cv, wide, turn, flip, up;
  double w;
  final _Field field;

  /// Its field's metal or old paint, one half and the other.
  final Fitted one, two;

  _P2 uv(double x, double y) {
    final c = math.cos(turn), s = math.sin(turn);
    x *= wide;
    return (cu + flip * w * (x * c - y * s), cv + up * w * (x * s + y * c));
  }

  List<_P2> get line => [for (final (x, y) in base) uv(x, y)];
  late List<(double, double, double, double)> sides = _sidesOf(line);
  bool has(double u, double v) => _inOf(sides, u, v);

  static const edge = 0.01, face = 0.026, foot = 0.013;
  double get rim => math.min(0.045, w * 0.2);
  late final faces = _faces();

  List<(List<_P3>, Fitted)> _faces() {
    sides = _sidesOf(line);
    final n = base.length;
    // (In metres, so the rim is one width all round.)
    final flat = [for (final (x, y) in base) (x * wide * w, y * w)];
    _P3 at(_P2 p, double h) {
      final (u, v) = uv(p.$1 / wide / w, p.$2 / w);
      return (u, v, h);
    }

    final mid = _insetOf(flat, rim * 0.35), ring = _insetOf(flat, rim);
    final out = <(List<_P3>, Fitted)>[];
    void quad(_P3 a, _P3 b, _P3 c, _P3 d, Fitted cover) {
      final (u, v, h) = d;
      if ((_Shape._planeOf([a, b, c], u, v) - h).abs() < 0.0008) {
        out.add(([a, b, c, d], cover));
        return;
      }
      out
        ..add(([a, b, c], cover))
        ..add(([a, c, d], cover));
    }

    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      quad(
        at(flat[i], edge),
        at(flat[j], edge),
        at(mid[j], face),
        at(mid[i], face),
        _trim,
      );
      quad(
        at(mid[i], face),
        at(mid[j], face),
        at(ring[j], foot),
        at(ring[i], foot),
        _trim,
      );
    }
    final rise = math.min(0.05, w * 0.2);
    // (Beaten by hand: no two places quite as high.)
    double beat(int i) =>
        (damageNoise(i * 1.37 + cu * 9, cv * 7, w * 5, 4700) - 0.5) * 0.014;
    switch (field) {
      case _Field.arms:
        out.add(([for (final p in ring) at(p, foot)], one));
      case _Field.ridge:
        _P3 axis(_P2 p) => at((0, p.$2), foot + rise);
        for (var i = 0; i < n; i++) {
          final a = ring[i], b = ring[(i + 1) % n];
          final cover = a.$1 + b.$1 > 0 ? one : two;
          if (a.$1.abs() < 1e-6 || b.$1.abs() < 1e-6) {
            // (The ends come up to the ridge.)
            final (p, q) = a.$1.abs() < 1e-6 ? (a, b) : (b, a);
            out.add(([at(p, foot), at(q, foot), axis(q)], cover));
          } else if (a.$1 * b.$1 < 0) {
            out.add(([at(a, foot), at(b, foot), axis(b)], cover));
          } else {
            quad(at(a, foot), at(b, foot), axis(b), axis(a), cover);
          }
        }
      case _Field.dome:
        _P2 k(_P2 p) => (p.$1 * 0.6, p.$2 * 0.6);
        for (var i = 0; i < n; i++) {
          final j = (i + 1) % n;
          final a = ring[i], b = ring[j];
          final cover = (a.$1 + b.$1) * (a.$2 + b.$2) > 0 ? one : two;
          final p = at(k(a), foot + rise * 0.72 + beat(i));
          final q = at(k(b), foot + rise * 0.72 + beat(j));
          quad(at(a, foot), at(b, foot), q, p, cover);
          out.add(([p, q, at((0, 0), foot + rise)], cover));
        }
    }
    return out;
  }

  /// How far off the skin it is at ([u], [v]).
  double high(double u, double v) {
    for (final (q, _) in faces) {
      if (!_inOf(_sidesOf([for (final (a, b, _) in q) (a, b)]), u, v)) continue;
      final (au, av, ah) = q[0];
      final (bu, bv, bh) = q[1];
      final (du, dv, dh) = q[2];
      final d = (bu - au) * (dv - av) - (du - au) * (bv - av);
      if (d.abs() < 1e-12) continue;
      final s = ((u - au) * (dv - av) - (du - au) * (v - av)) / d;
      final t = ((bu - au) * (v - av) - (u - au) * (bv - av)) / d;
      return ah + (bh - ah) * s + (dh - ah) * t;
    }
    return foot;
  }
}

/// A panel's own outside, that the shields are cut and hammered to: its
/// flat pieces as seen from before it, and its edge.
class _Shape {
  _Shape(
    this.panel,
    Mesh skin, {
    double? top,
    List<CarPiece> plated = const [],
  }) {
    final all = <List<_P3>>[];
    for (var t = 0; t < skin.triangleCount; t++) {
      all.add([for (var k = 0; k < 3; k++) _of(skin, skin.indices[t * 3 + k])]);
    }
    all.removeWhere((q) => _sizeOf(q) < 1e-6);
    // Two triangles of one flat face: one piece.
    for (var i = 0; i < all.length; i++) {
      for (var j = i + 1; j < all.length; j++) {
        if (_one(all[i], all[j]) case final q?) {
          all[i] = q;
          all.removeAt(j);
          j = i;
        }
      }
    }
    if (top != null) {
      for (final q in all) {
        final low = _cutOff(q, 0, top, 0, 1), high = _cutOff(q, 0, top, 0, -1);
        if (_sizeOf(low) > 1e-6) flats.add(low);
        if (_sizeOf(high) > 1e-6) rest.add(high);
      }
    } else {
      flats.addAll(all);
    }
    _findEdge();
    // (A grille's opening is plated over: only the lamps' stay open.)
    for (final p in plated) {
      final b = p.mesh.bounds, o = p.position;
      final (u0, u1) = (b[2] + o.z - 0.035, b[5] + o.z + 0.035);
      final (v0, v1) = (b[1] + o.y - 0.035, b[4] + o.y + 0.035);
      final hole = <_P2, double>{
        for (final (a, _, _) in edge)
          if (a.$1 > u0 && a.$1 < u1 && a.$2 > v0 && a.$2 < v1)
            (a.$1, a.$2): a.$3,
      };
      if (hole.length < 3) continue;
      final line = _hullOf([...hole.keys]);
      if (line.length < 3) continue;
      flats.add([for (final p in line) (p.$1, p.$2, hole[p]!)]);
    }
    _findEdge();
    u0 = flats.expand((q) => q).map((p) => p.$1).reduce(math.min);
    u1 = flats.expand((q) => q).map((p) => p.$1).reduce(math.max);
    v0 = flats.expand((q) => q).map((p) => p.$2).reduce(math.min);
    v1 = flats.expand((q) => q).map((p) => p.$2).reduce(math.max);
  }
  final _Panel panel;
  final flats = <List<_P3>>[], rest = <List<_P3>>[];
  double u0 = 0, u1 = 0, v0 = 0, v1 = 0;

  /// The panel's edge (a lamp's opening too): from, to, which way is out.
  final edge = <(_P3, _P3, _P2)>[];

  _P3 _of(Mesh m, int i) {
    final x = m.positions[i * 3],
        y = m.positions[i * 3 + 1],
        z = m.positions[i * 3 + 2];
    return switch (panel.axis) {
      0 => (z, y, x * panel.sign),
      1 => (z, x, y * panel.sign),
      _ => (x, y, z * panel.sign),
    };
  }

  static bool _same(_P3 a, _P3 b) =>
      (a.$1 - b.$1).abs() < 2e-4 &&
      (a.$2 - b.$2).abs() < 2e-4 &&
      (a.$3 - b.$3).abs() < 2e-3;

  /// [a] and [b] as one flat convex piece (null: they are not).
  static List<_P3>? _one(List<_P3> a, List<_P3> b, [double slack = 2e-5]) {
    final shared = a.where((p) => b.any((q) => _same(p, q))).length;
    if (shared < 2) return null;
    for (final p in b) {
      if ((_planeOf(a, p.$1, p.$2) - p.$3).abs() > 0.002) return null;
    }
    final h = <_P2, double>{
      for (final p in [...a, ...b]) (p.$1, p.$2): p.$3,
    };
    final line = _hullOf([...h.keys]);
    if (line.length < 3) return null;
    if ((_areaOf(line).abs() - _sizeOf(a) - _sizeOf(b)).abs() > slack) {
      return null;
    }
    return [for (final p in line) (p.$1, p.$2, h[p]!)];
  }

  /// How far out the plane of [q] is at ([u], [v]).
  static double _planeOf(List<_P3> q, double u, double v) {
    final (au, av, ah) = q[0];
    var best = 0.0, h = ah;
    for (var i = 1; i + 1 < q.length; i++) {
      final (bu, bv, bh) = q[i];
      final (cu, cv, ch) = q[i + 1];
      final d = (bu - au) * (cv - av) - (cu - au) * (bv - av);
      if (d.abs() <= best) continue;
      best = d.abs();
      final s = ((u - au) * (cv - av) - (cu - au) * (v - av)) / d;
      final t = ((bu - au) * (v - av) - (u - au) * (bv - av)) / d;
      h = ah + (bh - ah) * s + (ch - ah) * t;
    }
    return h;
  }

  late List<List<(double, double, double, double)>> _sides;

  bool has(double u, double v) => _sides.any((s) => _inOf(s, u, v));

  /// Which of its flat pieces ([u], [v]) is on (-1: none).
  int flatAt(double u, double v) => _sides.indexWhere((s) => _inOf(s, u, v));

  /// Whether a lamp is there.
  bool lit(double u, double v) =>
      panel.lampsAt.any((l) => u > l.$1 && u < l.$2 && v > l.$3 && v < l.$4);

  void _findEdge() {
    _sides = [
      for (final q in flats) _sidesOf([for (final (u, v, _) in q) (u, v)]),
    ];
    edge.clear();
    for (final (n, q) in flats.indexed) {
      for (var i = 0; i < q.length; i++) {
        final a = q[i], b = q[(i + 1) % q.length];
        final (_, _, nu, nv) = _sides[n][i];
        // (In short lengths: only part of a side may be the edge.)
        final l = math.sqrt(
          math.pow(b.$1 - a.$1, 2) + math.pow(b.$2 - a.$2, 2),
        );
        if (l < 1e-4) continue;
        final parts = math.max(4, (l / 0.02).ceil());
        _P3 at(int k) => (
          a.$1 + (b.$1 - a.$1) * k / parts,
          a.$2 + (b.$2 - a.$2) * k / parts,
          a.$3 + (b.$3 - a.$3) * k / parts,
        );
        int? from;
        for (var k = 0; k <= parts; k++) {
          var open = false;
          if (k < parts) {
            final (u, v, _) = at(k);
            final (x, y, _) = at(k + 1);
            open = !has((u + x) / 2 + nu * 0.002, (v + y) / 2 + nv * 0.002);
          }
          if (open) {
            from ??= k;
          } else if (from case final f?) {
            edge.add((at(f), at(k), (nu, nv)));
            from = null;
          }
        }
      }
    }
  }

  /// How far ([u], [v]) is from the panel's edge.
  double inside(double u, double v) {
    var d = double.infinity;
    for (final ((au, av, _), (bu, bv, _), _) in edge) {
      final x = bu - au, y = bv - av;
      final t = (((u - au) * x + (v - av) * y) / math.max(1e-12, x * x + y * y))
          .clamp(0.0, 1.0);
      d = math.min(
        d,
        math.sqrt(math.pow(u - au - x * t, 2) + math.pow(v - av - y * t, 2)),
      );
    }
    return d;
  }

  /// How far out the skin is at ([u], [v]) (beside it: as its nearest
  /// piece goes on).
  double skin(double u, double v) {
    var best = double.infinity, h = 0.0;
    for (final (i, s) in _sides.indexed) {
      var off = 0.0;
      for (final e in s) {
        off = math.max(off, (u - e.$1) * e.$3 + (v - e.$2) * e.$4);
      }
      if (off < best) {
        best = off;
        h = _planeOf(flats[i], u, v);
        if (off <= 1e-6) break;
      }
    }
    return h;
  }

  /// ([u], [v]) standing [h] off the skin; down to the panel's own edge
  /// by it.
  Vector3 at(double u, double v, double h) => panel.at(u, v, skin(u, v) + h);

  double low(double u, double v, double h) =>
      math.min(h, _Cut.edge + h * step + inside(u, v) * 0.7);

  /// How much higher a higher piece stands at the edge, so two of them
  /// beaten down to it never share a plane.
  double step = 0;

  /// The face [q], cut where the panel folds and at its edge. [free]: it
  /// lies on the shields, not one of them.
  void put(
    Facets f,
    List<_P3> q,
    Fitted cover,
    Vector3 toward, {
    bool free = false,
  }) {
    for (final (i, flat) in flats.indexed) {
      var p = q;
      for (final (au, av, nu, nv) in _sides[i]) {
        p = _cutOff(p, au, av, nu, nv);
        if (p.length < 3) break;
      }
      if (!free && _sizeOf(p) < 2e-6 || p.length < 3) continue;
      final pts = [
        for (final (u, v, h) in p)
          panel.at(u, v, _planeOf(flat, u, v) + (free ? h : low(u, v, h))),
      ];
      // (Points along a straight side are none of its corners.)
      for (var k = 0; k < pts.length && pts.length > 3; k++) {
        final a = pts[(k + pts.length - 1) % pts.length];
        final b = pts[(k + 1) % pts.length];
        final way = b - a, off = pts[k] - a;
        if (way.length < 1e-6) continue;
        if (way.cross(off).length / way.length < 1e-4) {
          pts.removeAt(k);
          k--;
        }
      }
      // (Bent down to the edge it may no longer be flat.)
      var even = true;
      if (pts.length > 3) {
        final n = (pts[1] - pts[0]).cross(pts[2] - pts[0]);
        if (n.length > 1e-9) {
          n.normalize();
          even = pts.every((x) => (x - pts[0]).dot(n).abs() < 0.0015);
        }
      }
      if (even) {
        f.face(pts, cover, toward: toward);
      } else {
        for (var k = 1; k + 1 < pts.length; k++) {
          f.face([pts[0], pts[k], pts[k + 1]], cover, toward: toward);
        }
      }
    }
  }
}

extension _Shields on _Armour {
  /// [q] without what is in the convex shape of [sides].
  static List<List<_P3>> _minus(
    List<_P3> q,
    List<(double, double, double, double)> sides,
  ) {
    for (final (au, av, nu, nv) in sides) {
      if (q.every((p) => (p.$1 - au) * nu + (p.$2 - av) * nv >= -1e-6)) {
        return [q];
      }
    }
    final out = <List<_P3>>[];
    var left = q;
    for (final (au, av, nu, nv) in sides) {
      final off = _cutOff(left, au, av, -nu, -nv);
      if (_sizeOf(off) > 2e-6) out.add(off);
      left = _cutOff(left, au, av, nu, nv);
      if (_sizeOf(left) < 2e-6) break;
    }
    // (What the cuts split for nothing, in one piece again.)
    for (var i = 0; i < out.length; i++) {
      for (var j = i + 1; j < out.length; j++) {
        if (_Shape._one(out[i], out[j], 5e-7) case final q?) {
          out[i] = q;
          out.removeAt(j);
          j = i;
        }
      }
    }
    return out;
  }

  /// The panel [on] made of [cuts] (the first on top: each next one is
  /// cut where it meets those before it), welded where they meet.
  /// [backs]: their backs too, for a panel seen from inside. [beaten]: how
  /// many of the last are beaten out until there is no gap.
  void _welded(
    Facets f,
    _Shape on,
    List<_Cut> cuts, {
    bool backs = false,
    int beaten = 2,
  }) {
    final low = cuts.sublist(cuts.length - beaten);
    for (var i = 0; i < 60; i++) {
      final short = <_Cut>{};
      for (var a = 0; a <= 24; a++) {
        for (var b = 0; b <= 16; b++) {
          // (Near its edges too: a corner is easily missed.)
          final u = (on.u0 + (on.u1 - on.u0) * a / 24).clamp(
            on.u0 + 0.025,
            on.u1 - 0.025,
          );
          final v = (on.v0 + (on.v1 - on.v0) * b / 16).clamp(
            on.v0 + 0.025,
            on.v1 - 0.025,
          );
          if (!on.has(u, v) || cuts.any((c) => c.has(u, v))) continue;
          double far(_Cut c) =>
              (c.cu - u) * (c.cu - u) + (c.cv - v) * (c.cv - v);
          short.add(low.reduce((x, y) => far(x) < far(y) ? x : y));
        }
      }
      if (short.isEmpty) break;
      for (final c in short) {
        c
          ..w *= 1.04
          ..sides = _sidesOf(c.line);
      }
    }
    final out = on.panel.out;
    _sorts.add((f.triangleCount, out * 0.03));
    for (final (i, c) in cuts.indexed) {
      for (final (q, cover) in c.faces) {
        var left = [q];
        for (final over in cuts.take(i)) {
          left = [for (final p in left) ..._minus(p, over.sides)];
        }
        for (final p in left) {
          on.put(f, p, cover, out);
        }
      }
    }
    _skirt(f, on);
    double high(double u, double v) {
      for (final c in cuts) {
        if (c.has(u, v)) return on.low(u, v, c.high(u, v));
      }
      return _Cut.edge;
    }

    // The seams.
    _sorts.add((f.triangleCount, out * 0.09));
    for (final (i, c) in cuts.indexed) {
      final line = c.line;
      for (var e = 0; e < line.length; e++) {
        final (au, av) = line[e];
        final (bu, bv) = line[(e + 1) % line.length];
        final (_, _, nu, nv) = c.sides[e];
        final l = math.sqrt(math.pow(bu - au, 2) + math.pow(bv - av, 2));
        final n = math.max(2, (l / 0.006).round());
        _P2 at(double t) => (au + (bu - au) * t, av + (bv - av) * t);
        int? from;
        for (var k = 0; k <= n + 1; k++) {
          var open = false;
          if (k <= n) {
            final (u, v) = at(k / n);
            open =
                on.has(u, v) &&
                on.inside(u, v) > 0.003 &&
                !cuts.take(i).any((o) => o.has(u, v)) &&
                cuts
                    .skip(i + 1)
                    .any((o) => o.has(u + nu * 0.01, v + nv * 0.01));
          }
          if (open) {
            from ??= k;
            continue;
          }
          final start = from;
          from = null;
          if (start == null || k - 1 <= start) continue;
          final t0 = start / n, t1 = (k - 1) / n;
          final beads = math.max(1, ((t1 - t0) * l / 0.06).round());
          List<Vector3> ring(int j) {
            final (u, v) = at(t0 + (t1 - t0) * j / beads);
            final x = damageNoise(u * 21, v * 21, i * 3.0, 4800);
            var w = 0.016 + 0.014 * x;
            // (Thinner beside a lamp's opening.)
            while (w > 0.002 &&
                (on.lit(u - nu * w, v - nv * w) ||
                    on.lit(u + nu * w, v + nv * w))) {
              w -= 0.002;
            }
            final (iu, iv) = (u - nu * w, v - nv * w);
            final (ou, ov) = (u + nu * w, v + nv * w);
            final hi = high(iu, iv), ho = high(ou, ov);
            // (Where two runs cross, one a hair over the other.)
            final over = 0.002 + (i * 2 + e % 2) * 0.001;
            final top = math.max(math.max(hi, ho), high(u, v)) + 0.01;
            return [
              on.at(iu, iv, hi + over),
              on.at(u, v, math.min(top + 0.01 * x, on.low(u, v, 1) + 0.012)),
              on.at(ou, ov, ho + over),
            ];
          }

          for (var j = 0; j < beads; j++) {
            final a = ring(j), b = ring(j + 1);
            f
              ..face([a[0], b[0], b[1], a[1]], _weld, toward: out)
              ..face([a[1], b[1], b[2], a[2]], _weld, toward: out);
          }
        }
      }
    }
    // Rivets round what is left of each rim, bosses.
    _sorts.add((f.triangleCount, out * 0.12));
    bool mine(int i, double u, double v, double room) {
      if (!on.has(u, v) || on.inside(u, v) < room) return false;
      for (final o in cuts.take(i)) {
        final d = o.sides.fold(
          -9.0,
          (a, s) => math.max(a, (u - s.$1) * s.$3 + (v - s.$2) * s.$4),
        );
        if (d < room) return false;
      }
      return true;
    }

    for (final (i, c) in cuts.indexed) {
      final mid = _insetOf(c.line, c.rim * 0.5);
      var gone = 0.1;
      for (var e = 0; e < mid.length; e++) {
        final (au, av) = mid[e];
        final (bu, bv) = mid[(e + 1) % mid.length];
        final l = math.sqrt(math.pow(bu - au, 2) + math.pow(bv - av, 2));
        for (var t = 0.0; t < l; t += 0.01) {
          gone += 0.01;
          if (gone < 0.14) continue;
          final u = au + (bu - au) * t / l, v = av + (bv - av) * t / l;
          if (!mine(i, u, v, 0.022)) continue;
          gone = 0;
          rivet(f, on.at(u, v, c.high(u, v) - 0.004), out, 0.014, _boss);
        }
      }
      if (c.field == _Field.arms) continue;
      var r = math.min(0.085, c.w * 0.3);
      if (!mine(i, c.cu, c.cv, r + 0.012)) r *= 0.7;
      if (!mine(i, c.cu, c.cv, r + 0.012)) continue;
      const g = 8;
      final h0 = c.high(c.cu, c.cv);
      Vector3 at(int j, double k, double h) {
        final a = (j + 0.5) * 2 * math.pi / g;
        return on.at(c.cu + k * math.cos(a), c.cv + k * math.sin(a), h);
      }

      final m = on.at(c.cu, c.cv, h0);
      for (var j = 0; j < g; j++) {
        final way = (at(j, r, 0) + at(j + 1, r, 0)) / 2.0 - m;
        f
          ..face(
            [
              at(j, r, h0 - 0.03),
              at(j + 1, r, h0 - 0.03),
              at(j + 1, r * 0.75, h0 + r * 0.35),
              at(j, r * 0.75, h0 + r * 0.35),
            ],
            _boss,
            toward: way + out * 0.05,
          )
          ..face(
            [
              at(j, r * 0.75, h0 + r * 0.35),
              at(j + 1, r * 0.75, h0 + r * 0.35),
              on.at(c.cu, c.cv, h0 + r * 0.6),
            ],
            _boss,
            toward: out,
          );
      }
    }
    // What is left of the rims of those the panel's own sides are made of.
    _sorts.add((f.triangleCount, out * 0.06));
    for (final (a, b, (nu, nv)) in on.edge) {
      if (nu.abs() < 0.8) continue;
      final (mu, mv) = ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
      if (mu > on.u0 + 0.12 && mu < on.u1 - 0.12) continue;
      final c = cuts.indexWhere((c) => c.has(mu - nu * 0.004, mv - nv * 0.004));
      if (c < cuts.length - beaten) continue;
      _P3 at(_P3 p, double d, double h) => (p.$1 - nu * d, p.$2 - nv * d, h);
      // (Narrower where a lamp's opening is nearer than its width.)
      bool lit(double d) {
        for (var k = 0; k <= 8; k++) {
          final t = k / 8;
          final (u, v, _) = at(
            (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t, 0),
            d,
            0,
          );
          if (on.lit(u, v)) return true;
        }
        return false;
      }

      var wide = 0.042;
      while (wide > 0.02 && lit(wide)) {
        wide -= 0.002;
      }
      for (final (d0, h0, d1, h1) in [
        (0.0, 0.012, 0.014, 0.036),
        (0.014, 0.036, wide, 0.034),
      ]) {
        f.face(
          [
            for (final (u, v, h) in [
              at(a, d0, h0),
              at(b, d0, h0),
              at(b, d1, h1),
              at(a, d1, h1),
            ])
              on.at(u, v, h),
          ],
          _trim,
          toward: out,
        );
      }
    }
    // Each one's back, the seams run through between them (seen when the
    // panel opens; the metal's other side is what is behind a seam).
    for (final (i, c) in cuts.indexed) {
      var left = [
        [for (final (u, v) in c.line) (u, v, -0.008)],
      ];
      for (final over in cuts.take(i)) {
        left = [for (final p in left) ..._minus(p, over.sides)];
      }
      final cover = i.isEven ? _other : _patch;
      _sorts.add((f.triangleCount, out * -0.03));
      for (final p in left) {
        on.put(f, p, cover, out, free: true);
      }
      if (!backs) continue;
      _sorts.add((f.triangleCount, out * -0.04));
      for (final p in left) {
        on.put(
          f,
          [for (final (u, v, h) in p) (u, v, h - 0.003)],
          cover,
          -out,
          free: true,
        );
      }
    }
    if (!backs) return;
    _sorts.add((f.triangleCount, out * -0.07));
    for (final (i, c) in cuts.indexed) {
      final line = c.line;
      for (var e = 0; e < line.length; e++) {
        final (au, av) = line[e];
        final (bu, bv) = line[(e + 1) % line.length];
        final (_, _, nu, nv) = c.sides[e];
        // (No two that cross at one height.)
        const w = 0.016;
        final step = e == line.length - 1 ? 2 : e % 2;
        final h = -0.0145 - 0.001 * (i * 3 + step);
        var left = <List<_P3>>[
          [
            (au - nu * w, av - nv * w, h),
            (bu - nu * w, bv - nv * w, h),
            (bu + nu * w, bv + nv * w, h),
            (au + nu * w, av + nv * w, h),
          ],
        ];
        for (final over in cuts.take(i)) {
          left = [for (final p in left) ..._minus(p, over.sides)];
        }
        for (final p in left) {
          on.put(f, p, _weld, -out, free: true);
        }
      }
    }
  }

  /// The panel's edge, all round: from its faces down past the skin.
  void _skirt(Facets f, _Shape on) {
    for (final (a, b, (nu, nv)) in on.edge) {
      final p = on.panel;
      // (Below the skin just inside the panel's own sides.)
      for (final (d, h0, h1) in const [
        (0.0, _Cut.edge, 0.0),
        (0.002, 0.0, -0.016),
      ]) {
        f.face(
          [
            for (final (q, h) in [(a, h0), (b, h0), (b, h1), (a, h1)])
              p.at(q.$1 - nu * d, q.$2 - nv * d, q.$3 + h),
          ],
          _other,
          toward: p.at(nu, nv, 0) - p.at(0, 0, 0),
        );
      }
    }
  }

  /// A door of three shields: a heater, a round one cut to it, and what
  /// a kite fills in round them.
  void _shieldDoor(CarPiece door) {
    final b = door.mesh.bounds;
    final k = b[2] + b[5] + 2 * door.position.z >= 0 ? 1.0 : -1.0;
    final (panel, top, handleY) = _doorPanel(door, k);
    final (skin, left0) = _outside(door, (n) => n.z * k > 0.12);
    replaced[door] = left0;
    final on = _Shape(panel, skin, top: top + 0.012);
    final f = Facets(page: _page)..sortBy = Vector3(0, 0, k * 0.03);
    // (Round the window: the frame's own outside, in the rims' metal.)
    for (final q in on.rest) {
      f.face(
        [for (final (u, v, h) in q) panel.at(u, v, h)],
        _other,
        toward: panel.out,
      );
    }
    final long = on.u1 - on.u0, tall = on.v1 - on.v0;
    // (x: from its front to its back.)
    _Cut cut(
      List<_P2> line,
      double x,
      double y,
      double w,
      _Field field,
      Fitted one,
      Fitted two, {
      double wide = 1,
      double turn = 0,
    }) => _Cut(
      line,
      on.u1 - x * long,
      on.v0 + y * tall,
      w,
      field,
      one,
      two,
      wide: wide,
      turn: turn,
      flip: -1,
      up: 1,
    );
    final w = tall / 2.3;
    _welded(f, on, [
      cut(
        _heaterLine,
        0.7,
        1 - w * 1.04 / tall,
        w,
        _Field.ridge,
        _paintB,
        _patch,
        wide: (long * 0.27 / w).clamp(0.9, 1.6),
        turn: 0.06,
      ),
      cut(
        _roundLine,
        0.27,
        0.52,
        math.min(tall * 0.53, long * 0.25),
        _Field.dome,
        _paintA,
        _plate,
      ),
      cut(
        _kiteLine,
        0.12,
        0.35,
        tall * 0.6,
        _Field.ridge,
        _other,
        _plate,
        turn: 0.8,
      ),
    ], beaten: 1);
    _leverOver(f, panel, handleY, k);
    add('armour.whole.${door.name}', f.build(), door.mover);
  }

  /// A door's lever, clear of everything under it.
  void _leverOver(Facets f, _Panel panel, double handleY, double k) {
    _sorts.add((f.triangleCount, panel.out * 0.2));
    final u0 = panel.span(handleY, 0.03).$1 + 0.02, u1 = u0 + 0.17;
    var h = -double.infinity;
    for (final t in f.triangles) {
      final lo = Vector3.copy(t[0]), hi = Vector3.copy(t[0]);
      for (final p in t) {
        Vector3.min(lo, p, lo);
        Vector3.max(hi, p, hi);
      }
      if (hi.x < u0 || lo.x > u1) continue;
      if (hi.y < handleY - 0.02 || lo.y > handleY + 0.02) continue;
      h = math.max(h, k > 0 ? hi.z : -lo.z);
    }
    if (h.isFinite) _leverAt(f, panel, u0, u1, handleY, h + 0.002);
  }

  /// The bonnet (a cab-over's nose) of five shields: the biggest, with
  /// the arms, in its middle; a round one and a kite on one side of it, a
  /// heater and a kite on the other.
  void _shieldBonnet() {
    final (:under, :panel, :lid, :f) = _bonnetPanel(0.09);
    if (under == null || panel == null) return;
    final (skin, left0) = _outside(under, (n) => lid ? n.y > 0.1 : n.x > 0.1);
    // (A nose keeps its lamps' openings; a bonnet is all shields.)
    replaced[under] = lid ? null : left0;
    final on = _Shape(
      panel,
      skin,
      plated: [
        if (!lid)
          for (final p in _fittings)
            if (p.name.startsWith('grille')) p,
      ],
    );
    final half = (on.u1 - on.u0) / 2, long = on.v1 - on.v0;
    // (x: across, as seen from before the car; y: from the nose up to
    // the windscreen.)
    _Cut cut(
      List<_P2> line,
      double x,
      double y,
      double w,
      _Field field,
      Fitted one,
      Fitted two, {
      double wide = 1,
      double turn = 0,
    }) => _Cut(
      line,
      -x * half,
      lid ? on.v1 - y * long : on.v0 + y * long,
      w,
      field,
      one,
      two,
      wide: wide,
      turn: turn,
      flip: -1,
      up: lid ? -1 : 1,
    );
    final w = math.min(long / 2.36, half * 0.52);
    final arms = cut(
      _heaterLine,
      -0.04,
      1 - w * 1.05 / long,
      w,
      a.arms == CoatOfArms.plain ? _Field.dome : _Field.arms,
      _plate,
      _other,
      wide: math.min(1.35, half * 0.52 / w),
      turn: 0.05,
    );
    final cuts = [
      arms,
      cut(
        _roundLine,
        -0.69,
        0.72,
        math.min(half * 0.4, long * 0.4),
        _Field.dome,
        _paintA,
        _patch,
      ),
      cut(
        _heaterLine,
        0.62,
        0.36,
        math.min(half * 0.38, long * 0.36),
        _Field.ridge,
        _other,
        _paintB,
        turn: 0.7,
      ),
      cut(
        _kiteLine,
        -0.6,
        0.3,
        math.min(half, long) * 0.5,
        _Field.ridge,
        _other,
        _plate,
        turn: -0.75,
      ),
      cut(
        _kiteLine,
        0.66,
        0.62,
        math.min(half, long) * 0.55,
        _Field.ridge,
        _patch,
        _paintA,
        turn: 2.2,
      ),
    ];
    _welded(f, on, cuts, backs: lid);
    if (arms.field == _Field.arms) {
      _sorts.add((f.triangleCount, panel.out * 0.15));
      _arms(f, on, arms, a.arms);
    }
    add('armour.whole.bonnet', f.build(), lid ? under.mover : null);
  }

  // ---- The arms: flat pieces of scrap welded one on the other.

  /// The arms [c] on the flat field of [s].
  void _arms(Facets f, _Shape on, _Cut s, CoatOfArms c) {
    // (Drawn about a middle a little above the shield's own.)
    const k = 0.86, dy = 0.02;
    void piece(num level, List<_P2> q, Fitted cover) {
      final h0 = _Cut.foot + 0.003 + level * 0.0125, h1 = h0 + 0.01;
      _P3 at(_P2 p, double h) {
        final (u, v) = s.uv(p.$1 * k, p.$2 * k + dy);
        return (u, v, h);
      }

      Vector3 mid(_P2 a, _P2 b) {
        final (u, v, h) = at(((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2), h0);
        return on.at(u, v, h);
      }

      final m =
          q.fold(Vector3.zero(), (a, p) => a + mid(p, p)) / q.length.toDouble();
      on.put(
        f,
        [for (final p in q) at(p, h1)],
        cover,
        on.panel.out,
        free: true,
      );
      for (var i = 0; i < q.length; i++) {
        final a = q[i], b = q[(i + 1) % q.length];
        final (p, r) = (at(a, h0), at(b, h0));
        f.face(
          [
            on.at(p.$1, p.$2, h0),
            on.at(r.$1, r.$2, h0),
            on.at(r.$1, r.$2, h1),
            on.at(p.$1, p.$2, h1),
          ],
          _other,
          toward: mid(a, b) - m,
        );
      }
    }

    void both(num level, List<_P2> q, Fitted cover) {
      piece(level, q, cover);
      piece(level, [for (final (x, y) in q) (-x, y)], cover);
    }

    void bar(num level, _P2 a, _P2 b, double w, Fitted cover) {
      final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
      final l = math.sqrt(dx * dx + dy * dy);
      final (nx, ny) = (-dy / l * w / 2, dx / l * w / 2);
      piece(level, [
        (a.$1 + nx, a.$2 + ny),
        (b.$1 + nx, b.$2 + ny),
        (b.$1 - nx, b.$2 - ny),
        (a.$1 - nx, a.$2 - ny),
      ], cover);
    }

    void disc(num level, _P2 c, double r, int n, Fitted cover) => piece(level, [
      for (var i = 0; i < n; i++)
        (
          c.$1 + r * math.cos((i + 0.5) * 2 * math.pi / n),
          c.$2 + r * math.sin((i + 0.5) * 2 * math.pi / n),
        ),
    ], cover);

    switch (c) {
      case CoatOfArms.plain:
        break;
      case CoatOfArms.spanners:
        for (final (l, e) in const [(0, 1.0), (1, -1.0)]) {
          // A shaft, an open jaw at its top, a ring end at its foot.
          bar(l, (-0.5 * e, -0.62), (0.38 * e, 0.4), 0.24, _trim);
          disc(l + 1, (-0.52 * e, -0.66), 0.23, 6, _trim);
          disc(l + 2, (-0.52 * e, -0.66), 0.09, 6, _dark);
          disc(l + 1, (0.45 * e, 0.48), 0.25, 6, _trim);
          bar(l + 2, (0.34 * e, 0.6), (0.44 * e, 0.94), 0.19, _trim);
          bar(l + 2, (0.6 * e, 0.4), (0.88 * e, 0.6), 0.19, _trim);
        }
        for (var i = 0; i < 4; i++) {
          final a = i * math.pi / 4;
          final (x, y) = (math.cos(a) * 0.42, math.sin(a) * 0.42);
          // (Each a hair over the last, where they cross under the hub.)
          bar(3 + i * 0.08, (-x, -y), (x, y), 0.16, _boss);
        }
        disc(4, (0, 0), 0.31, 8, _boss);
        disc(5, (0, 0), 0.12, 6, _dark);
      case CoatOfArms.pistons:
        for (final (l, e) in const [(0, 1.0), (1, -1.0)]) {
          bar(l, (-0.42 * e, -0.62), (0.3 * e, 0.28), 0.22, _boss);
          disc(l + 1, (-0.45 * e, -0.66), 0.24, 8, _trim);
          disc(l + 2, (-0.45 * e, -0.66), 0.09, 6, _dark);
          // The crown: a block square to its rod, two grooves round it.
          const dx = 0.624, dy = 0.781;
          _P2 on(double t, double w) =>
              (e * (0.3 + dx * t - dy * w), 0.28 + dy * t + dx * w);
          piece(l + 1, [
            on(0, -0.26),
            on(0, 0.26),
            on(0.5, 0.26),
            on(0.5, -0.26),
          ], _trim);
          for (final t in const [0.27, 0.38]) {
            piece(l + 2, [
              on(t, -0.24),
              on(t, 0.24),
              on(t + 0.05, 0.24),
              on(t + 0.05, -0.24),
            ], _dark);
          }
        }
        disc(3, (0, -0.1), 0.2, 6, _trim);
        disc(4, (0, -0.1), 0.1, 6, _dark);
      case CoatOfArms.wheel:
        // Three feathers a side, the longest at the top.
        for (final (l, x, y, w) in const [
          (0, 0.8, 0.0, 0.2),
          (1, 0.98, 0.3, 0.22),
          (2, 1.05, 0.66, 0.24),
        ]) {
          both(l, [
            (0.22, y * 0.35 - 0.16),
            (x * 0.75, y - w * 0.6),
            (x, y + w * 0.35),
            (x * 0.7, y + w * 0.5),
            (0.22, y * 0.35 + 0.08),
          ], l == 1 ? _boss : _trim);
        }
        disc(3, (0, -0.1), 0.46, 10, _trim);
        disc(4, (0, -0.1), 0.35, 10, _dark);
        for (var i = 0; i < 3; i++) {
          final a = math.pi / 6 + i * math.pi / 3;
          final (x, y) = (math.cos(a) * 0.34, math.sin(a) * 0.34);
          bar(5 + i * 0.08, (-x, -y - 0.1), (x, y - 0.1), 0.09, _trim);
        }
        disc(6, (0, -0.1), 0.13, 6, _trim);
      case CoatOfArms.ram:
        // Horns out, down and in again, each piece over the last.
        const curl = <_P2>[
          (0.12, 0.52),
          (0.46, 0.68),
          (0.82, 0.46),
          (0.88, 0.04),
          (0.62, -0.2),
          (0.42, -0.02),
        ];
        const wide = [0.3, 0.3, 0.27, 0.22, 0.16, 0.08];
        for (var i = 0; i + 1 < curl.length; i++) {
          final (ax, ay) = curl[i];
          final (bx, by) = curl[i + 1];
          final l = math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2));
          final (nx, ny) = (-(by - ay) / l, (bx - ax) / l);
          both(i.isEven ? 0 : 1, [
            (ax + nx * wide[i] / 2, ay + ny * wide[i] / 2),
            (bx + nx * wide[i + 1] / 2, by + ny * wide[i + 1] / 2),
            (bx - nx * wide[i + 1] / 2, by - ny * wide[i + 1] / 2),
            (ax - nx * wide[i] / 2, ay - ny * wide[i] / 2),
          ], _trim);
        }
        both(2, const [(0.2, 0.26), (0.56, 0.2), (0.24, 0.08)], _boss);
        piece(3, const [
          (-0.3, 0.42),
          (0, 0.56),
          (0.3, 0.42),
          (0.27, 0.08),
          (0.15, -0.5),
          (0, -0.62),
          (-0.15, -0.5),
          (-0.27, 0.08),
        ], _boss);
        both(4, const [(0.08, 0.1), (0.24, 0.2), (0.2, 0.06)], _dark);
        both(4, const [(0.02, -0.5), (0.1, -0.4), (0.09, -0.48)], _dark);
      case CoatOfArms.hound:
        // A ruff, ears, the head, a long jaw.
        both(0, const [(0.2, 0.3), (0.78, 0.28), (0.4, -0.02)], _trim);
        both(1, const [(0.15, 0.1), (0.74, -0.1), (0.28, -0.3)], _trim);
        both(0, const [(0.05, -0.25), (0.52, -0.46), (0.02, -0.62)], _trim);
        both(1, const [(0.1, 0.4), (0.5, 0.98), (0.44, 0.3)], _boss);
        both(2, const [(0.2, 0.46), (0.42, 0.78), (0.38, 0.4)], _dark);
        piece(3, const [
          (-0.42, 0.32),
          (-0.16, 0.5),
          (0.16, 0.5),
          (0.42, 0.32),
          (0.34, 0.0),
          (0.18, -0.2),
          (-0.18, -0.2),
          (-0.34, 0.0),
        ], _boss);
        piece(4, const [
          (-0.14, 0.24),
          (0.14, 0.24),
          (0.17, -0.42),
          (0, -0.54),
          (-0.17, -0.42),
        ], _trim);
        both(4, const [(0.17, 0.12), (0.36, 0.24), (0.3, 0.08)], _dark);
        piece(5, const [
          (-0.1, -0.3),
          (0.1, -0.3),
          (0.06, -0.42),
          (-0.06, -0.42),
        ], _dark);
    }
  }
}
