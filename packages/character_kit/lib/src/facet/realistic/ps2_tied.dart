// Over everything round the waist: a shirt tied on by its sleeves, and a
// bum bag. Built from slices of whatever the figure has on.
part of 'ps2_shape.dart';

/// A shirt tied round the waist by its sleeves, [length] metres down
/// behind; checked in tartan, or in two-colour squares.
class LowTiedCut extends LowGearCut {
  const LowTiedCut({this.length = 0.36, this.squares = false});
  final double length;
  final bool squares;

  @override
  void build(Ps2Model m) => m._tied(this);
}

/// A bag on a strap round the waist, worn in front.
class LowBumBagCut extends LowGearCut {
  const LowBumBagCut({this.wide = 0.25, this.high = 0.112, this.deep = 0.05});
  final double wide, high, deep;

  @override
  void build(Ps2Model m) => m._bumBag(this);
}

/// A flat bag behind the left hip, its strap over the right shoulder.
class LowSatchelCut extends LowGearCut {
  const LowSatchelCut({this.wide = 0.235, this.high = 0.175, this.deep = 0.06});
  final double wide, high, deep;

  @override
  void build(Ps2Model m) => m._satchel(this);
}

extension Ps2Tied on Ps2Model {
  LowSkirt? get _skirtWorn => switch (wear.skirt?.cut) {
    final LowBottomCut c => c.skirt,
    _ => null,
  };

  /// The top of what is round the hips.
  double get waistTop => _waistTop;

  double get _waistTop =>
      f.hipsY -
      0.004 +
      switch (_skirtWorn) {
        final k? => k.rise * _size,
        _ => bottom.rise,
      };

  // The outline of what is worn at height [y], pulled tight round it all
  // (both legs too): x and z, in order.
  List<(double, double)> _outline(double y) {
    final pts = <(double, double)>[];
    for (final s in sheets) {
      if (s.name != 'trunk' && s.name != 'leg') continue;
      void edge(int p, int q) {
        final a = corners[p].at, b = corners[q].at;
        if ((a.$2 - y) * (b.$2 - y) > 0 || a.$2 == b.$2) return;
        final t = (y - a.$2) / (b.$2 - a.$2);
        pts.add((_lerp(a.$1, b.$1, t), _lerp(a.$3, b.$3, t)));
      }

      for (var i = 0; i + 1 < s.rows; i++) {
        for (var j = 0; j < s.cols; j++) {
          edge(s.at(i, j), s.at(i + 1, j));
          if (j + 1 < s.cols) edge(s.at(i, j), s.at(i + 1, j + 1));
        }
      }
    }
    pts.sort(
      (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
    );
    final hull = <(double, double)>[];
    void half(Iterable<(double, double)> all) {
      final from = hull.length;
      for (final p in all) {
        while (hull.length - from >= 2) {
          final a = hull[hull.length - 2], b = hull.last;
          final turn =
              (b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1);
          if (turn > 0) break;
          hull.removeLast();
        }
        hull.add(p);
      }
      if (hull.isNotEmpty) hull.removeLast();
    }

    half(pts);
    half(pts.reversed);
    return hull;
  }

  // How far out that outline is from (0, [zm]) the way [a] (0 the front).
  static double _reach(List<(double, double)> hull, double zm, double a) {
    final dx = math.sin(a), dz = math.cos(a);
    var best = 0.0;
    for (var i = 0; i < hull.length; i++) {
      final (ax, az) = hull[i];
      final (bx, bz) = hull[(i + 1) % hull.length];
      final ex = bx - ax, ez = bz - az, d = dx * ez - dz * ex;
      if (d.abs() < 1e-12) continue;
      final t = (ax * ez - (az - zm) * ex) / d;
      final u = (ax * dz - (az - zm) * dx) / d;
      if (t > 0 && u >= -1e-6 && u <= 1 + 1e-6) best = math.max(best, t);
    }
    return best;
  }

  // What cloth hanging there goes with: the hips, and further down the
  // legs, passing from one to the other over the middle.
  int _hung(V3 p) {
    final y = p.$2, down = rSmooth(f.hipsY - 0.02, _crotchY - 0.1, y);
    final left = rSmooth(-0.09, 0.09, p.$1), k = 0.85 * down;
    final l = k * left > 0.004 ? k * left : 0.0;
    final r = k * (1 - left) > 0.004 ? k * (1 - left) : 0.0;
    return _c(
      p,
      {
        FJ.hips: 1 - l - r,
        if (l > 0) FJ.upperLegL: l,
        if (r > 0) FJ.mirror(FJ.upperLegL): r,
      },
      leg: down * rSmooth(0, 0.07, p.$1.abs()),
      side: p.$1 >= 0 ? 1 : -1,
    );
  }

  // A skirt stands this much further out, [down] metres under its waist.
  double _skirtOut(double down) => switch (_skirtWorn) {
    final k? =>
      k.ease * _size +
          k.wave +
          k.soft +
          0.004 +
          // (Its folds swing out a little; its ruffles stand out more, each
          // from under the last.)
          (0.013 + (k.tiers.isEmpty ? 0.0 : k.ruffle * 1.7 + k.dip * 0.12)) *
              _size *
              rSmooth(0.01, 0.07, down) +
          k.flare * math.max(0.0, down - k.hug * _size) +
          // (A long one falls straight from what stands out over it.)
          (k.long ? 0.022 * _size * rSmooth(0.03, 0.12, down) : 0),
    _ => 0,
  };

  void _tied(LowTiedCut cut) {
    final s = _size, waist = _waistTop, zm = _body(waist).zm;
    const cols = 22, rows = 7;
    final deep = cut.length * s;
    // The shirt: from one hip round behind to the other, open in front.
    final grid = <List<int>>[];
    final out = List.filled(cols + 1, 0.0);
    var last = waist;
    for (var i = 0; i <= rows; i++) {
      final v = i / rows, y0 = waist - 0.004 - v * deep;
      final hull = _outline(y0);
      final from = _lerp(38, 50, v), row = <int>[];
      for (var j = 0; j <= cols; j++) {
        final u = j / cols;
        final a = _lerp(from, 360 - from, u) * math.pi / 180;
        // Folds from the knot, deeper further down; it hangs straight from
        // what stands out furthest.
        final fold = math.sin(j * math.pi / 1.5 + math.sin(j * 2.1));
        out[j] = math.max(
          _reach(hull, zm, a) + _skirtOut(waist - y0),
          // (A long skirt never comes in again further down.)
          out[j] +
              (_skirtWorn?.long ?? false ? _skirtWorn!.flare : -0.12) *
                  (last - y0),
        );
        final edge = math.min(u, 1 - u);
        final r =
            out[j] +
            0.008 +
            v * (0.011 + 0.014 * fold * (1 - 0.6 * math.sin(a).abs()));
        // (Its fronts hang lower at the sides, in points.)
        final y =
            y0 -
            v *
                s *
                (0.055 * rBell(edge - 0.09, 0.07) + 0.03 * rBell(u - 0.5, 0.2));
        row.add(_hung((math.sin(a) * r, y, zm + math.cos(a) * r)));
      }
      last = y0;
      grid.add(row);
    }
    _sheet(
      'tail',
      WAtlas.shirt,
      grid,
      colP: [for (var j = 0; j <= cols; j++) j / cols],
      rowP: [for (var i = 0; i <= rows; i++) i / rows],
      into: gearSheets,
    ).built = true;

    // Rolled up round the waist.
    final high = 0.052 * s, mid = waist - 0.012 * s;
    final hull = _outline(mid);
    const around = 28;
    final roll = [for (var i = 0; i < 4; i++) <int>[]];
    for (var j = 0; j <= around; j++) {
      final a = 2 * math.pi * j / around - math.pi;
      final lump = 1 + 0.16 * math.sin(j * 2.3) + 0.1 * math.sin(j * 4.1 + 1);
      final r = _reach(hull, zm, a) + _skirtOut(waist - mid);
      for (final (i, (up, o)) in const [
        (0.5, -0.006), (0.27, 0.017), (-0.27, 0.02), (-0.5, 0.002), //
      ].indexed) {
        if (j == around) {
          roll[i].add(roll[i].first);
          continue;
        }
        final q = r + (o > 0.01 ? o * lump : o) * s;
        roll[i].add(
          _hung((
            math.sin(a) * q,
            mid + up * high * lump,
            zm + math.cos(a) * q,
          )),
        );
      }
    }
    _sheet(
      'roll',
      WAtlas.roll,
      roll,
      colP: [for (var j = 0; j <= around; j++) j / around],
      rowP: const [0, 0.3, 0.7, 1],
      us: [for (var j = 0; j <= around; j++) j / around],
      into: gearSheets,
    ).built = true;

    // The sleeves, hanging from the knot, and the knot over them.
    double front(double x, double y) {
      final way = math.atan2(x, 0.12 * s), h = _outline(y);
      return zm + _reach(h, zm, way) * math.cos(way) + _skirtOut(waist - y);
    }

    for (final side in const [1, -1]) {
      final long = (side > 0 ? 0.3 : 0.25) * s;
      final arm = <List<int>>[];
      double? z;
      for (var i = 0; i <= 5; i++) {
        final t = i / 5;
        final x = side * s * (0.012 + 0.062 * math.pow(t, 0.8));
        final y = mid - 0.012 * s - long * t;
        final w = s * (t == 1 ? 0.029 : _lerp(0.017, 0.032, math.sqrt(t)));
        final base = math.max(front(x, y) + 0.004, (z ?? -9) - 0.35 * long / 5);
        z = base;
        final slant = side * 0.012 * s;
        arm.add([
          for (final (u, o) in const [
            (-1.0, 0.0), (-0.45, 0.019), (0.4, 0.016), (1.0, 0.0), //
          ])
            _hung((
              x + u * w,
              y + u * slant,
              base + (o * (t == 0 ? 0.6 : 1) + (side > 0 ? 0.004 : 0)) * s,
            )),
        ]);
      }
      _sheet(
        'sleeve${side > 0 ? 0 : 1}',
        WAtlas.tiedSleeve(side > 0 ? 0 : 1),
        arm,
        colP: const [-1, -0.45, 0.4, 1],
        rowP: [for (var i = 0; i <= 5; i++) i / 5],
        into: gearSheets,
      ).built = true;
    }
    final z0 = front(0, mid);
    _sheet(
      'knot',
      WAtlas.knot,
      [
        for (final (v, k) in const [
          (0.74, 0.1), (0.5, 0.85), (-0.35, 1.0), (-1.0, 0.1), //
        ])
          [
            for (final (u, o) in const [
              (-1.0, 0.0),
              (-0.55, 0.8),
              (0.1, 1.0),
              (0.65, 0.75),
              (1.0, 0.0), //
            ])
              _hung((
                u * 0.036 * s * (0.42 + 0.58 * k),
                mid + (v * 0.037 + u * 0.006) * s,
                z0 + (0.006 + 0.036 * o * k) * s,
              )),
          ],
      ],
      colP: const [-1, -0.55, 0.1, 0.65, 1],
      rowP: const [-1, -0.55, 0.35, 1],
      into: gearSheets,
    ).built = true;
  }

  void _satchel(LowSatchelCut cut) {
    final s = _size, waist = _waistTop, zm = _body(waist).zm;
    // The bag: a stiff box facing out, behind the hip where the hand
    // swings past it.
    const turn = 142 * math.pi / 180;
    final out = (math.sin(turn), 0.0, math.cos(turn));
    final along = (-math.cos(turn), 0.0, math.sin(turn));
    final top = waist - 0.035 * s, high = cut.high * s, half = cut.wide * s / 2;
    var back = 0.0;
    for (final v in const [0.0, 0.33, 0.66, 1.0]) {
      final y = top - v * high;
      for (final (x, z) in _outline(y)) {
        final p = (x, 0.0, z - zm);
        if (_dot(p, along).abs() > half) continue;
        back = math.max(back, _dot(p, out) + _skirtOut(waist - y));
      }
    }
    V3 at(double u, double v, double d) => _add(
      (0, top - v * high, zm),
      _add(_mul(out, back + 0.003 + d * cut.deep * s), _mul(along, -u * half)),
    );
    int c(V3 p) => _c(p, const {FJ.hips: 1});
    const rows = [
      (0.0, 1.0, 0.0), (0.02, 1.0, 0.82), (0.07, 0.99, 1.0), //
      (0.93, 1.0, 1.0), (0.99, 0.97, 0.8), (1.0, 0.95, 0.0),
    ];
    const cols = [
      (-1.0, 0.0),
      (-0.97, 0.9),
      (0.0, 1.0),
      (0.97, 0.9),
      (1.0, 0.0),
    ];
    _sheet(
      'satchel',
      WAtlas.pouch,
      [
        for (final (v, w, d) in rows)
          [for (final (u, e) in cols) c(at(u * w, v, d * e))],
      ],
      colP: const [-1.3, -1, 0, 1, 1.3],
      rowP: [for (final (v, _, _) in rows) v],
      us: const [0, 0.12, 0.5, 0.88, 1],
      into: gearSheets,
    ).built = true;
    _slung(
      [at(0.86, 0.06, 0.5), at(-0.86, 0.06, 0.5)]
        ..sort((a, b) => b.$3.compareTo(a.$3)),
      out,
      0.017 * s,
      'strap',
      WAtlas.belt,
    );
  }

  // A bag's strap over the right shoulder, between its [ends] (the front
  // one first), out from the body [out] there.
  void _slung(List<V3> ends, V3 out, double web, String name, PRect rect) {
    final s = _size, zm = _body(_waistTop).zm;
    // The strap: from the bag's front corner up over the chest and the
    // shoulder, and down the back to its other corner.
    final on = _under(), sx = -0.1 * s;
    final line = <(V3, V3, RCorner)>[];
    final tip = _meet(on, (sx, f.neckY + 0.1, f.neck.$5 * f.headH), (0, -1, 0));
    if (tip == null) return;
    const steps = 11;
    void side(bool front) {
      final to = front ? ends.first : ends.last;
      // (It goes down to the hip's side there, then across to the bag.)
      final low = to.$2 + 0.1 * s;
      final wide = _outline(low).map((p) => p.$1).reduce(math.max);
      final end = (front ? wide * 0.97 : math.min(wide * 0.9, to.$1), low);
      final part = <(V3, V3, RCorner)>[];
      for (var i = 1; i < steps; i++) {
        final t = i / steps;
        final x = _lerp(sx, end.$1, t), y = _lerp(tip.$1.$2, end.$2, t);
        // (Round the side it is met from where it goes round.)
        final way = _unit((
          -0.9 * (x / (0.16 * s)).clamp(0.0, 1.0),
          0.0,
          front ? -1.0 : 1.0,
        ));
        final hit = _meet(on, _add((x, y, zm), _mul(way, -0.6)), way);
        if (hit == null || _dot(hit.$2, way) > -0.05) continue;
        part.add(hit);
      }
      line.addAll(front ? part.reversed : part);
    }

    side(true);
    line.add(tip);
    side(false);
    if (line.length < 8) return;
    final pts = <(V3, V3, RCorner)>[
      (ends.first, out, RCorner((0, 0, 0), const {FJ.hips: 1})),
      for (final p in line) (_add(p.$1, _mul(p.$2, 0.005)), p.$2, p.$3),
      (ends.last, out, RCorner((0, 0, 0), const {FJ.hips: 1})),
    ];
    _webbing(_pulled(pts), web, name, rect);
  }

  // [pts] pulled tight: over a hollow, never down into it.
  List<(V3, V3, RCorner)> _pulled(List<(V3, V3, RCorner)> pts) {
    for (var pass = 0; pass < 3; pass++) {
      for (var i = 1; i + 1 < pts.length; i++) {
        final mid = _mul(_add(pts[i - 1].$1, pts[i + 1].$1), 0.5);
        final up = _dot(_sub(mid, pts[i].$1), pts[i].$2);
        if (up <= 0) continue;
        pts[i] = (_add(pts[i].$1, _mul(pts[i].$2, up)), pts[i].$2, pts[i].$3);
      }
    }
    return pts;
  }

  // A strap along [pts], [web] metres either side of them.
  void _webbing(
    List<(V3, V3, RCorner)> pts,
    double web,
    String name,
    PRect rect,
  ) {
    final a = <int>[], b = <int>[], far = <double>[0];
    for (var i = 0; i < pts.length; i++) {
      final before = pts[math.max(0, i - 1)].$1;
      final after = pts[math.min(pts.length - 1, i + 1)].$1;
      final across = _mul(
        _unit(_cross(_unit(_sub(after, before)), pts[i].$2)),
        web,
      );
      a.add(_like(pts[i].$3, _add(pts[i].$1, across)));
      b.add(_like(pts[i].$3, _sub(pts[i].$1, across)));
      if (i > 0) far.add(far.last + _len(_sub(pts[i].$1, pts[i - 1].$1)));
    }
    _sheet(
      name,
      rect,
      [a, b],
      colP: far,
      rowP: const [0, 1],
      us: [for (final d in far) d / far.last],
      into: gearSheets,
    ).built = true;
  }

  void _bumBag(LowBumBagCut cut) {
    final s = _size, waist = _waistTop, zm = _body(waist).zm;
    final top = waist + 0.006 * s, high = cut.high * s;
    // The strap.
    const around = 32;
    final strap = [for (var i = 0; i < 4; i++) <int>[]];
    final web = 0.026 * s, y1 = top - 0.012 * s;
    final hull = _outline(y1 - web / 2);
    final along = <double>[0];
    V3? before;
    for (var j = 0; j <= around; j++) {
      final a = 2 * math.pi * j / around - math.pi;
      final r = _reach(hull, zm, a) + _skirtOut(waist - y1) + 0.004;
      for (final (i, (v, o)) in const [
        (0.0, -0.006), (0.06, 0.0), (0.94, 0.0), (1.0, -0.006), //
      ].indexed) {
        final p = (
          math.sin(a) * (r + o),
          y1 - v * web,
          zm + math.cos(a) * (r + o),
        );
        if (i == 1) {
          if (before != null) along.add(along.last + _len(_sub(p, before)));
          before = p;
        }
        strap[i].add(j == around ? strap[i].first : _c(p, const {FJ.hips: 1}));
      }
    }
    _sheet(
      'strap',
      WAtlas.belt,
      strap,
      colP: along,
      rowP: const [0, 0.06, 0.94, 1],
      us: [for (final a in along) a / along.last],
      into: gearSheets,
    ).built = true;
    // The bag: round below, standing out most a little under its middle.
    const us = [-1.0, -0.8, -0.45, 0.0, 0.45, 0.8, 1.0];
    const rows = [
      (0.0, 0.9, 0.05), (0.08, 0.97, 0.62), (0.4, 1.0, 1.0), //
      (0.72, 0.86, 0.86), (0.93, 0.62, 0.45), (1.0, 0.52, 0.0),
    ];
    final bag = <List<int>>[];
    for (final (v, w, d) in rows) {
      final y = top - v * high;
      final row = <int>[];
      for (final u in us) {
        final way = u * w * cut.wide * s / 2;
        final a = way / _reach(hull, zm, 0);
        // (Its ends curve up to the strap.)
        final lift = 0.012 * s * u * u * v;
        final r =
            _reach(_outline(y + lift), zm, a) +
            _skirtOut(waist - y) +
            0.004 +
            cut.deep * s * d * math.sqrt(1 - u * u * 0.94) * (1 - u * u * 0.3);
        row.add(
          _c(
            (math.sin(a) * r, y + lift, zm + math.cos(a) * r),
            const {FJ.hips: 1},
          ),
        );
      }
      bag.add(row);
    }
    _sheet(
      'pouch',
      WAtlas.pouch,
      bag,
      colP: us,
      rowP: [for (final (v, _, _) in rows) v],
      into: gearSheets,
    ).built = true;
  }
}
