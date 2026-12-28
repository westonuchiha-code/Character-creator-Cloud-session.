part of 'armour_build.dart';

// Doors, bonnets and bumpers of the made sets (junkyard, chainmail,
// knight, samurai, dragon, royal): the panel's own outside in metal, edge
// to edge, and what the set is made of in relief on it, cut where the
// panel folds and beaten down to its edges.

/// A panel to work in relief on, in metres from the middle of its top
/// (a bonnet's back): x across (a door's: to the car's front), y down it.
class _Relief {
  _Relief(this.on, this.f, this._sorts, {required this.lid})
    : wide = (on.u1 - on.u0) / 2,
      long = on.v1 - on.v0 {
    on.step = 0.1;
  }
  final _Shape on;
  final Facets f;
  final List<(int, Vector3)> _sorts;
  final bool lid;

  /// Half its width, its length.
  final double wide, long;

  Vector3 get out => on.panel.out;

  _P2 uv(double x, double y) =>
      ((on.u0 + on.u1) / 2 + x, lid ? on.v0 + y : on.v1 - y);

  Vector3 at(double x, double y, double h) {
    final (u, v) = uv(x, y);
    return on.at(u, v, on.low(u, v, h));
  }

  bool has(double x, double y) {
    final (u, v) = uv(x, y);
    return on.has(u, v);
  }

  double inside(double x, double y) {
    final (u, v) = uv(x, y);
    return on.inside(u, v);
  }

  /// The faces from here on lie on those before them.
  void layer(num n) => _sorts.add((f.triangleCount, out * (0.03 + 0.03 * n)));

  /// A face through [q] (x, y, how high), its [sides] down to [foot] (and
  /// [flare] further down the panel there: seen from straight before it).
  void tile(
    List<_P3> q,
    Fitted cover, {
    Fitted? sides,
    double foot = 0.002,
    double flare = 0,
    bool Function(int side)? only,
  }) {
    final p = <_P3>[];
    for (final (x, y, h) in q) {
      final (u, v) = uv(x, y);
      p.add((u, v, h));
    }
    // (Cut by the panel's edges: only its last bit is beaten down to them.)
    var all = [p];
    final high = p.fold(0.0, (a, b) => math.max(a, b.$3));
    final d = math.min(0.07, high * 1.4);
    for (final (au, av, nu, nv) in [
      (on.u0 + d, 0.0, 1.0, 0.0),
      (on.u1 - d, 0.0, 1.0, 0.0),
      (0.0, on.v0 + d, 0.0, 1.0),
      (0.0, on.v1 - d, 0.0, 1.0),
    ]) {
      all = [
        for (final q in all) ...[
          for (final k in [1.0, -1.0])
            if (_cutOff(q, au, av, nu * k, nv * k) case final c
                when c.length > 2 && _sizeOf(c) > 1e-6)
              c,
        ],
      ];
    }
    for (final q in all) {
      on.put(f, q, cover, out);
    }
    if (sides == null) return;
    final m = q.fold((0.0, 0.0), (a, b) => (a.$1 + b.$1, a.$2 + b.$2));
    final mid = (m.$1 / q.length, m.$2 / q.length);
    for (var i = 0; i < q.length; i++) {
      if (only != null && !only(i)) continue;
      final a = q[i], b = q[(i + 1) % q.length];
      _P3 on(double t) => (
        a.$1 + (b.$1 - a.$1) * t,
        a.$2 + (b.$2 - a.$2) * t,
        a.$3 + (b.$3 - a.$3) * t,
      );
      // (Only where the panel is, in a length for each of its folds.)
      const n = 12;
      // (A hair inside it: at the panel's edge its own edge is there.)
      final ex = b.$1 - a.$1, ey = b.$2 - a.$2;
      final el = math.max(1e-6, math.sqrt(ex * ex + ey * ey));
      final into = (mid.$1 - a.$1) * -ey + (mid.$2 - a.$2) * ex > 0
          ? 0.0012
          : -0.0012;
      final (ix, iy) = (-ey / el * into, ex / el * into);
      int? from;
      var flat = -1;
      void end(int k) {
        final s = from;
        from = null;
        if (s == null || k - s < 1) return;
        final (ax, ay, ah) = on(s / n);
        final (bx, by, bh) = on(k / n);
        final way = at((ax + bx) / 2, (ay + by) / 2, 0) - at(mid.$1, mid.$2, 0);
        way.addScaled(out, -way.dot(out));
        f.face(
          [
            at(ax + ix, ay + iy, ah),
            at(bx + ix, by + iy, bh),
            at(bx + ix, by + iy + flare, foot),
            at(ax + ix, ay + iy + flare, foot),
          ],
          sides,
          toward: flare > 0 ? out : way,
        );
      }

      for (var k = 0; k <= n; k++) {
        final (x, y, _) = on(k / n);
        final (u, v) = uv(x, y);
        final e = this.on.flatAt(u, v);
        if (e < 0) {
          end(k - 1);
        } else if (from == null) {
          from = k;
          flat = e;
        } else if (e != flat || k == 1 || k >= n - 1) {
          end(k);
          from = k;
          flat = e;
        }
      }
    }
  }

  /// A strip from [a] to [b], [w] wide, its top [h] high ([end]: at [b]).
  void strap(
    _P2 a,
    _P2 b,
    double w,
    double h,
    Fitted cover, {
    double foot = 0.002,
    double? end,
  }) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    if (l < 1e-6) return;
    final (nx, ny) = (-dy / l * w / 2, dx / l * w / 2);
    // (In short lengths: a long one sorts badly over what it crosses.)
    final n = (l / 0.3).ceil();
    _P3 on(int k, double e) {
      final t = k / n;
      return (
        a.$1 + dx * t + nx * e,
        a.$2 + dy * t + ny * e,
        h + ((end ?? h) - h) * t,
      );
    }

    for (var k = 0; k < n; k++) {
      tile(
        [on(k, 1), on(k + 1, 1), on(k + 1, -1), on(k, -1)],
        cover,
        sides: cover,
        foot: foot,
        only: (i) => i.isEven || (i == 1 ? k == n - 1 : k == 0),
      );
    }
  }

  /// A flat round of [n] sides.
  void disc(
    _P2 c,
    double r,
    double h,
    Fitted cover, {
    int n = 10,
    Fitted? sides,
    double foot = 0.002,
    double turn = 0,
  }) => tile(
    [
      for (var i = 0; i < n; i++)
        (
          c.$1 + r * math.cos((i + 0.5 + turn) * 2 * math.pi / n),
          c.$2 + r * math.sin((i + 0.5 + turn) * 2 * math.pi / n),
          h,
        ),
    ],
    cover,
    sides: sides ?? cover,
    foot: foot,
  );

  /// A cone or a dome's cap: [n] faces from the ring at [h0] up to its
  /// middle at [h1] (its middle [lean] along).
  void cone(
    _P2 c,
    double r,
    double h0,
    double h1,
    Fitted cover, {
    int n = 8,
    double foot = 0.002,
    _P2 lean = (0, 0),
    double narrow = 1,
  }) {
    // (Free of the panel's own folds: it stands on it.)
    if (!has(c.$1, c.$2) || inside(c.$1, c.$2) < r * 0.8) return;
    Vector3 ring(int i, double h) => at(
      c.$1 + r * narrow * math.cos((i + 0.5) * 2 * math.pi / n),
      c.$2 + r * math.sin((i + 0.5) * 2 * math.pi / n),
      h,
    );
    final tip =
        at(c.$1, c.$2, 0) +
        out * h1 +
        (at(c.$1 + lean.$1, c.$2 + lean.$2, 0) - at(c.$1, c.$2, 0));
    final m = at(c.$1, c.$2, 0);
    for (var i = 0; i < n; i++) {
      final way = (ring(i, 0) + ring(i + 1, 0)) / 2.0 - m;
      f
        ..face(
          [ring(i, foot), ring(i + 1, foot), ring(i + 1, h0), ring(i, h0)],
          cover,
          toward: way,
        )
        ..face(
          [ring(i, h0), ring(i + 1, h0), tip],
          cover,
          toward: way + out * r,
        );
    }
  }

  /// Folds spread out from [c] to the points [far], every other one
  /// raised, in two metals by turns.
  void flutes(
    _P2 c,
    List<_P2> far,
    double low,
    double high,
    Fitted one,
    Fitted two, {
    double? middle,
  }) {
    for (var i = 0; i + 1 < far.length; i++) {
      tile([
        (c.$1, c.$2, middle ?? high),
        (far[i].$1, far[i].$2, i.isEven ? low : high),
        (far[i + 1].$1, far[i + 1].$2, i.isEven ? high : low),
      ], i.isEven ? one : two);
    }
  }

  /// A lame across it from [y0] down to [y1], its lower edge standing off
  /// and coming to a point [dip] lower in its middle ([keel]: raised
  /// there), a rim along it.
  void lame(
    double y0,
    double y1,
    double dip,
    Fitted cover, {
    double lo = 0.006,
    double hi = 0.03,
    double keel = 0,
    double rim = 0.02,
    Fitted edge = _trim,
  }) {
    final w = wide + 0.02;
    for (final k in [-1.0, 1.0]) {
      tile(
        [
          (0, y0, lo + keel),
          (w * k, y0, lo),
          (w * k, y1, hi),
          (0, y1 + dip, hi + keel),
        ],
        cover,
        sides: _dark,
        only: (i) => i == 2,
      );
      if (rim > 0) {
        tile(
          [
            (0, y1 + dip - rim, hi + keel + 0.006),
            (w * k, y1 - rim, hi + 0.006),
            (w * k, y1 + 0.003, hi + 0.007),
            (0, y1 + dip + 0.003, hi + keel + 0.007),
          ],
          edge,
          sides: edge,
          foot: 0.012,
          only: (i) => i.isEven,
        );
      }
    }
  }

  /// A raised border along the panel's whole edge, round its lamps too.
  void border(double w, double h, Fitted cover) {
    final (cu, cv) = uv(0, 0);
    for (final (i, (a, b, (nu, nv))) in on.edge.indexed) {
      final top = h + (i % 3) * 0.001;
      _P3 back(_P3 p, double d, double h) {
        final u = p.$1 - nu * d, v = p.$2 - nv * d;
        return (u - cu, lid ? v - cv : cv - v, h);
      }

      tile(
        [back(a, 0, top), back(b, 0, top), back(b, w, top), back(a, w, top)],
        cover,
        sides: cover,
        only: (i) => i == 2,
      );
    }
  }

  /// Chainmail from [y0] to [y1], hanging in soft folds.
  void mail(double y0, double y1, {double h = 0.016, double fold = 0.01}) {
    final cols = math.max(4, (wide * 2 / 0.125).round());
    final rows = math.max(1, ((y1 - y0) / 0.115).round());
    double high(double x) => h + fold * (0.5 + 0.5 * math.cos(x * 15));
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final xa = -wide + wide * 2 * c / cols;
        final xb = -wide + wide * 2 * (c + 1) / cols;
        final ya = y0 + (y1 - y0) * r / rows;
        final yb = y0 + (y1 - y0) * (r + 1) / rows;
        tile([
          (xa, ya, high(xa)),
          (xb, ya, high(xb)),
          (xb, yb, high(xb)),
          (xa, yb, high(xa)),
        ], _mail);
      }
    }
  }

  /// Its hem below [y]: points of chainmail, each on its own.
  void hem(double y, double deep, {double h = 0.02}) {
    final n = math.max(4, (wide * 2 / 0.14).round());
    final w = wide * 2 / n;
    for (var i = 0; i < n; i++) {
      final x = -wide + w * i;
      tile(
        [
          (x + 0.003, y, h),
          (x + w - 0.003, y, h),
          (x + w - 0.003, y + deep * 0.45, h),
          (x + w / 2, y + deep, h),
          (x + 0.003, y + deep * 0.45, h),
        ],
        _mail,
        sides: _dark,
        only: (i) => i > 0,
      );
    }
  }

  /// Corrugated iron from [x0] to [x1], [y0] to [y1].
  void ridged(double x0, double x1, double y0, double y1, Fitted cover) {
    final n = math.max(2, ((x1 - x0) / 0.1).round()) * 2;
    for (var i = 0; i < n; i++) {
      final a = x0 + (x1 - x0) * i / n, b = x0 + (x1 - x0) * (i + 1) / n;
      final (ha, hb) = i.isEven ? (0.006, 0.026) : (0.026, 0.006);
      tile([(a, y0, ha), (b, y0, hb), (b, y1, hb), (a, y1, ha)], cover);
    }
  }

  /// Scales over it from [y0] to [y1], each [size] across, pointed and
  /// keeled, every row laid on the one under it.
  void scales(double y0, double y1, double size, List<Fitted> covers) {
    final cols = math.max(3, (wide * 2 / size).round());
    final w = wide * 2 / cols, l = w * 0.92;
    final rows = ((y1 - y0) / l + 0.55).ceil();
    for (var r = rows - 1; r >= 0; r--) {
      final y = y0 + l * (r - 0.55);
      for (var c = r.isEven ? 0 : -1; c < cols; c++) {
        final x = -wide + w * (c + (r.isEven ? 0.5 : 1));
        final cover = covers[(r * 2 + c + 7) % covers.length];
        for (final k in [-1.0, 1.0]) {
          tile(
            [
              (x, y - l * 0.1, 0.014),
              (x + w * 0.52 * k, y - l * 0.1, 0.006),
              (x + w * 0.5 * k, y + l * 0.62, 0.02),
              (x, y + l * 1.24, 0.034),
            ],
            cover,
            sides: _dark,
            foot: 0.021,
            flare: 0.012,
            only: (i) => i == 2,
          );
        }
      }
    }
  }

  /// A cut jewel in a claw setting.
  void jewel(_P2 c, double r, double h, [Fitted stone = _paintA]) {
    disc(c, r * 1.28, h, _trim, n: 8);
    cone(c, r, h + r * 0.35, h + r * 0.75, stone, n: 6, foot: h - 0.001);
  }
}

extension _Remade on _Armour {
  void _remadeDoor(CarPiece door) {
    final b = door.mesh.bounds;
    final k = b[2] + b[5] + 2 * door.position.z >= 0 ? 1.0 : -1.0;
    final (panel, top, handleY) = _doorPanel(door, k);
    final (skin, left) = _outside(door, (n) => n.z * k > 0.12);
    replaced[door] = left;
    final on = _Shape(panel, skin, top: top + 0.012);
    final f = Facets(page: _page)..sortBy = Vector3(0, 0, k * 0.03);
    _skirt(f, on);
    final r = _Relief(on, f, _sorts, lid: false);
    switch (a.doors) {
      case DoorArmour.junkyard:
        _junkDoor(r);
      case DoorArmour.mail:
        _mailDoor(r);
      case DoorArmour.knight:
        _knightDoor(r);
      case DoorArmour.samurai:
        _samuraiDoor(r);
      case DoorArmour.dragon:
        _dragonDoor(r);
      default:
        _royalDoor(r);
    }
    _leverOver(f, panel, handleY, k);
    add('armour.whole.${door.name}', _over(skin, f), door.mover);
  }

  /// [f]'s faces with the panel's own [skin] under them, sorted.
  Mesh _over(Mesh skin, Facets f) => _Whole._joined([_sorted(f.build()), skin]);

  void _remadeBonnet() {
    final (:under, :panel, :lid, :f) = _bonnetPanel(0.03);
    if (under == null || panel == null) return;
    final (skin, left) = _outside(under, (n) => lid ? n.y > 0.1 : n.x > 0.1);
    replaced[under] = left;
    final on = _Shape(panel, skin);
    _skirt(f, on);
    final r = _Relief(on, f, _sorts, lid: lid);
    switch (a.bonnet) {
      case BonnetArmour.junkyard:
        _junkBonnet(r);
      case BonnetArmour.mail:
        _mailBonnet(r);
      case BonnetArmour.knight:
        _knightBonnet(r);
      case BonnetArmour.samurai:
        _samuraiBonnet(r);
      case BonnetArmour.dragon:
        _dragonBonnet(r);
      default:
        _royalBonnet(r);
    }
    add('armour.whole.bonnet', _over(skin, f), lid ? under.mover : null);
  }

  /// Rivets from [a] to [b], about [gap] apart, on what is [h] high.
  void _row(
    _Relief r,
    _P2 a,
    _P2 b,
    double h, {
    double gap = 0.13,
    double size = 0.014,
  }) {
    final l = math.sqrt(math.pow(b.$1 - a.$1, 2) + math.pow(b.$2 - a.$2, 2));
    final n = math.max(1, (l / gap).round());
    for (var i = 0; i <= n; i++) {
      final x = a.$1 + (b.$1 - a.$1) * i / n, y = a.$2 + (b.$2 - a.$2) * i / n;
      if (!r.has(x, y) || r.inside(x, y) < size * 1.3) continue;
      rivet(r.f, r.at(x, y, h), r.out, size, _boss);
    }
  }

  // ---- Junkyard.

  /// An old road sign: a plate of [n] sides, a rim, an arrow on it.
  void _sign(
    _Relief r,
    _P2 c,
    double s,
    int n,
    double h,
    double turn,
    Fitted paint,
  ) {
    r
      ..disc(c, s, h, _trim, n: n, turn: turn, sides: _dark)
      ..layer(2.5)
      ..disc(c, s * 0.86, h + 0.004, paint, n: n, turn: turn, foot: h);
    r.layer(3);
    final top = h + 0.009;
    r.strap(
      (c.$1 - s * 0.05, c.$2 + s * 0.45),
      (c.$1 - s * 0.05, c.$2 - s * 0.05),
      s * 0.24,
      top,
      _dark,
      foot: h + 0.004,
    );
    r.tile(
      [
        (c.$1 - s * 0.38, c.$2 - s * 0.05, top),
        (c.$1 - s * 0.05, c.$2 - s * 0.55, top),
        (c.$1 + s * 0.28, c.$2 - s * 0.05, top),
      ],
      _dark,
      sides: _dark,
      foot: h + 0.004,
    );
  }

  void _junkDoor(_Relief r) {
    final w = r.wide, l = r.long;
    r
      ..layer(0)
      ..ridged(-w, -w * 0.12, 0, l, _plate)
      ..tile([
        (-w * 0.12, 0, 0.012),
        (w, 0, 0.012),
        (w, l, 0.012),
        (-w * 0.12, l, 0.012),
      ], _patch);
    // Tread plate along its foot, a weld up the join.
    r
      ..layer(1)
      ..tile(
        [
          (-w * 0.55, l * 0.72, 0.034),
          (w * 0.9, l * 0.66, 0.034),
          (w * 0.94, l, 0.034),
          (-w * 0.5, l, 0.034),
        ],
        _other,
        sides: _dark,
      )
      ..strap((-w * 0.12, 0), (-w * 0.12, l * 0.7), 0.03, 0.032, _weld);
    _row(r, (-w * 0.46, l * 0.78), (w * 0.84, l * 0.73), 0.034);
    // A washing machine's round door.
    final c = (w * 0.42, l * 0.36);
    final s = math.min(l * 0.31, w * 0.4);
    r
      ..layer(2)
      ..disc(c, s, 0.034, _trim, n: 12, sides: _dark)
      ..layer(3)
      ..disc(c, s * 0.72, 0.038, _dark, n: 12, foot: 0.034)
      ..layer(3.5)
      ..cone(c, s * 0.6, 0.04, 0.062, _paintA, n: 10, foot: 0.038)
      ..layer(4)
      ..strap(
        (c.$1 - s * 0.98, c.$2 - s * 0.2),
        (c.$1 - s * 0.98, c.$2 + s * 0.2),
        s * 0.2,
        0.05,
        _other,
      );
    r.layer(2);
    _sign(
      r,
      (-w * 0.52, l * 0.55),
      math.min(l * 0.3, w * 0.36),
      8,
      0.04,
      0.12,
      _paintB,
    );
  }

  void _junkBonnet(_Relief r) {
    final w = r.wide, l = r.long;
    r
      ..layer(0)
      ..ridged(-w, -w * 0.25, 0, l, _plate)
      ..tile([
        (-w * 0.25, 0, 0.012),
        (w, 0, 0.012),
        (w, l * 0.5, 0.012),
        (-w * 0.25, l * 0.62, 0.012),
      ], _paintA)
      ..tile([
        (-w * 0.25, l * 0.62, 0.016),
        (w, l * 0.5, 0.016),
        (w, l, 0.016),
        (-w * 0.25, l, 0.016),
      ], _patch)
      ..layer(1)
      ..strap((-w * 0.25, 0), (-w * 0.25, l), 0.034, 0.034, _weld)
      ..strap((-w * 0.25, l * 0.62), (w, l * 0.5), 0.034, 0.032, _weld)
      ..tile(
        [
          (-w * 0.95, l * 0.62, 0.036),
          (-w * 0.35, l * 0.7, 0.036),
          (-w * 0.4, l * 0.98, 0.036),
          (-w * 0.98, l * 0.94, 0.036),
        ],
        _other,
        sides: _dark,
      );
    _row(r, (-w * 0.88, l * 0.68), (-w * 0.42, l * 0.74), 0.036);
    // An oil drum's lid.
    final c = (w * 0.62, l * 0.3), s = math.min(l * 0.24, w * 0.28);
    r
      ..layer(2)
      ..disc(c, s, 0.034, _trim, n: 12, sides: _dark)
      ..layer(2.5)
      ..disc(c, s * 0.84, 0.028 + 0.01, _other, n: 12, foot: 0.034)
      ..layer(3)
      ..disc((c.$1 + s * 0.45, c.$2), s * 0.17, 0.05, _boss, n: 6)
      ..layer(2);
    _sign(
      r,
      (w * 0.08, l * (r.lid ? 0.6 : 0.27)),
      // (Over a nose's grille.)
      r.lid ? math.min(l * 0.34, w * 0.4) : l * 0.25,
      4,
      0.04,
      -0.42,
      _paintB,
    );
  }

  // ---- Chainmail.

  void _mailDoor(_Relief r) {
    final w = r.wide, l = r.long;
    r
      ..layer(0)
      ..mail(0, l * 0.78)
      ..layer(1)
      ..hem(l * 0.76, l * 0.2, h: 0.03);
    r.layer(2);
    for (final x in [-0.62, 0.0, 0.62]) {
      r.strap((w * x, 0), (w * x, l * 0.76), 0.05, 0.036, _trim);
    }
    r
      ..layer(2.5)
      ..strap((-w, l * 0.045), (w, l * 0.045), 0.06, 0.042, _trim)
      ..strap((-w, l * 0.76), (w, l * 0.76), 0.05, 0.042, _trim)
      ..layer(3);
    for (final x in [-0.62, 0.0, 0.62]) {
      for (final y in [0.045, 0.76]) {
        r.cone((w * x, l * y), 0.034, 0.052, 0.066, _boss, n: 6);
      }
    }
    for (final x in [-0.31, 0.31]) {
      _row(r, (w * x - 0.07, l * 0.76), (w * x + 0.07, l * 0.76), 0.042);
    }
    final c = (0.0, l * 0.4), s = math.min(l * 0.18, 0.1);
    r
      ..disc(c, s, 0.046, _other, n: 10, sides: _dark)
      ..layer(3.5)
      ..cone(c, s * 0.62, 0.052, 0.078, _boss, n: 8, foot: 0.046);
  }

  void _mailBonnet(_Relief r) {
    final w = r.wide, l = r.long;
    r
      ..layer(0)
      ..mail(0, l * 0.8, fold: 0.007)
      ..layer(1)
      ..hem(l * 0.78, l * 0.2, h: 0.03)
      ..layer(2);
    // Ribs off its spine.
    for (final k in [-1.0, 1.0]) {
      for (final (y0, y1) in const [(0.12, 0.3), (0.42, 0.62)]) {
        r.strap((0, l * y0), (w * 1.02 * k, l * y1), 0.05, 0.034, _trim);
        _row(
          r,
          (w * 0.25 * k, l * (y0 + (y1 - y0) * 0.25)),
          (w * 0.9 * k, l * (y0 + (y1 - y0) * 0.9)),
          0.034,
          gap: 0.16,
        );
      }
    }
    r
      ..strap((-w, l * 0.79), (w, l * 0.79), 0.05, 0.036, _trim)
      ..layer(3);
    // The spine: a keel, wide at the back.
    for (final k in [-1.0, 1.0]) {
      r.tile(
        [
          (0, 0, 0.055),
          (w * 0.2 * k, 0, 0.04),
          (w * 0.07 * k, l * 0.95, 0.04),
          (0, l * 0.99, 0.058),
        ],
        _other,
        sides: _dark,
        only: (i) => i == 1 || i == 2,
      );
    }
    for (final k in [-1.0, 1.0]) {
      _row(r, (w * 0.13 * k, l * 0.1), (w * 0.065 * k, l * 0.86), 0.047);
    }
  }

  // ---- Knight.

  void _knightDoor(_Relief r) {
    final w = r.wide, l = r.long;
    r
      ..layer(0)
      ..lame(l * 0.76, l * 1.0, 0, _other, rim: 0.016)
      ..layer(1)
      ..lame(l * 0.62, l * 0.8, l * 0.06, _plate)
      ..layer(2)
      ..lame(l * 0.46, l * 0.62, l * 0.07, _other)
      ..layer(3);
    // The breast: flutes spread from its top, over the lames.
    const n = 10;
    r.flutes(
      (0, -l * 0.16),
      [
        for (var i = 0; i <= n; i++)
          (
            (w + 0.02) * (i / (n / 2) - 1),
            l * (0.46 + 0.1 * (1 - (i / (n / 2) - 1).abs())),
          ),
      ],
      0.022,
      0.05,
      _plate,
      _other,
      middle: 0.034,
    );
    r.layer(3.5);
    for (final k in [-1.0, 1.0]) {
      r.strap((0, l * 0.565), ((w + 0.02) * k, l * 0.465), 0.03, 0.054, _trim);
    }
    r
      ..strap((-w, l * 0.03), (w, l * 0.03), 0.045, 0.046, _trim)
      ..layer(4);
    // A rondel at the shoulder.
    final c = (w * 0.66, l * 0.24), s = math.min(l * 0.17, 0.085);
    r
      ..disc(c, s, 0.06, _trim, n: 10, sides: _dark)
      ..layer(4.5)
      ..cone(c, s * 0.7, 0.062, 0.088, _plate, n: 10, foot: 0.06);
  }

  void _knightBonnet(_Relief r) {
    final w = r.wide, l = r.long;
    // The flutes from its brow, then the keel, the face plate at its front.
    const n = 12;
    r
      ..layer(0)
      ..flutes(
        (0, -l * 0.35),
        [
          for (var i = 0; i <= n; i++)
            ((w * 1.25) * (i / (n / 2) - 1), l * 0.7),
        ],
        0.012,
        0.034,
        _plate,
        _other,
        middle: 0.02,
      )
      ..layer(1)
      ..lame(
        l * 0.56,
        l * 1.02,
        0,
        _plate,
        lo: 0.036,
        hi: 0.02,
        keel: 0.026,
        rim: 0,
      )
      ..layer(2);
    for (final k in [-1.0, 1.0]) {
      r.strap((0, l * 0.5), ((w + 0.02) * k, l * 0.6), 0.045, 0.06, _trim);
      // The slots to breathe through.
      for (var i = 0; i < 5; i++) {
        final x = w * (0.22 + 0.13 * i) * k;
        r.strap(
          (x, l * (0.7 + 0.015 * i)),
          (x + 0.012 * k, l * (0.9 - 0.01 * i)),
          0.026,
          0.058 - 0.003 * i,
          _dark,
        );
      }
    }
    r.layer(3);
    for (final k in [-1.0, 1.0]) {
      r.tile(
        [
          (0, 0, 0.075),
          (w * 0.12 * k, 0, 0.03),
          (w * 0.1 * k, l * 0.99, 0.04),
          (0, l * 0.99, 0.085),
        ],
        _other,
        sides: _dark,
        only: (i) => i == 1,
      );
    }
    r.layer(4);
    for (final k in [-1.0, 1.0]) {
      r.cone((w * 0.7 * k, l * 0.585), 0.036, 0.07, 0.085, _boss, n: 8);
    }
  }

  // ---- Samurai.

  /// The cords from one lame to the next, across it at [y].
  void _cords(_Relief r, double y, double deep, double h) {
    final n = math.max(3, (r.wide * 2 / 0.13).round());
    for (var i = 0; i < n; i++) {
      final x = -r.wide + r.wide * 2 * (i + 0.5) / n;
      final q = (x - 0.012, x + 0.012);
      r.tile(
        [(q.$1, y - deep, h), (q.$2, y - deep, h), (q.$2, y, h), (q.$1, y, h)],
        _paintB,
        sides: _paintB,
        foot: h - 0.012,
        only: (i) => i.isOdd,
      );
    }
  }

  void _samuraiDoor(_Relief r) {
    final w = r.wide, l = r.long;
    const n = 5;
    final top = l * 0.17, step = (l - top) / n;
    for (var i = n - 1; i >= 0; i--) {
      final y = top + step * i;
      r
        ..layer((n - 1 - i) * 0.5)
        ..lame(
          y - 0.02,
          y + step,
          0,
          i.isEven ? _plate : _other,
          hi: 0.034,
          rim: 0.013,
        );
      _cords(r, y + step * 0.86, step * 0.5, 0.043);
    }
    // Its top plate: gold, with three flowers.
    r
      ..layer(3)
      ..tile(
        [
          (-w - 0.02, 0, 0.03),
          (w + 0.02, 0, 0.03),
          (w + 0.02, top, 0.044),
          (-w - 0.02, top, 0.044),
        ],
        _trim,
        sides: _dark,
        only: (i) => i == 2,
      )
      ..layer(3.5);
    for (final x in [-0.1, 0.35, 0.8]) {
      final c = (w * x, top * 0.55), s = top * 0.3;
      r
        ..disc(c, s, 0.05, _plate, n: 6)
        ..cone(c, s * 0.5, 0.056, 0.066, _boss, n: 6);
    }
  }

  void _samuraiBonnet(_Relief r) {
    final w = r.wide, l = r.long;
    // The bowl's plates from its crown, a gold rib on every join.
    const n = 10;
    final c = (0.0, l * 0.12);
    final far = [
      for (var i = 0; i <= n; i++)
        (
          -math.cos(i * math.pi / n) * w * 1.9,
          l * 0.12 + math.sin(i * math.pi / n) * l * 1.6,
        ),
    ];
    r
      ..layer(0)
      ..tile([
        (-w, 0, 0.012),
        (w, 0, 0.012),
        (w, l * 0.12, 0.012),
        (-w, l * 0.12, 0.012),
      ], _other)
      ..flutes(c, far, 0.014, 0.03, _plate, _other, middle: 0.034)
      ..layer(1);
    for (var i = 1; i < n; i++) {
      r.strap(
        c,
        far[i],
        0.016,
        0.044 + i % 3 * 0.001,
        _trim,
        end: i.isEven ? 0.024 : 0.04,
      );
    }
    // Its neck guard's lames across the front.
    r
      ..layer(2)
      ..lame(
        l * 0.72,
        l * 0.88,
        l * 0.03,
        _plate,
        lo: 0.044,
        hi: 0.056,
        rim: 0.016,
      );
    _cords(r, l * 0.86, l * 0.07, 0.068);
    r
      ..layer(3)
      ..disc(c, math.min(0.09, l * 0.14), 0.05, _trim, n: 12, sides: _dark)
      ..layer(3.5)
      ..cone(
        c,
        math.min(0.055, l * 0.09),
        0.055,
        0.075,
        _boss,
        n: 8,
        foot: 0.05,
      );
    // The brow: two horns curling back from a flower.
    // (A nose's: between its lamps, over its grille.)
    final up = r.lid ? 1.0 : 0.6;
    final b = (0.0, l * (r.lid ? 0.68 : 0.4));
    final horn = <(_P2, double)>[
      ((0.05, 0.03), 0.075),
      ((w * 0.36, -l * 0.02 * up), 0.09),
      ((w * 0.62, -l * 0.2 * up), 0.078),
      ((w * 0.7, -l * 0.42 * up), 0.05),
      ((w * 0.6, -l * 0.58 * up), 0.012),
    ];
    for (final k in [-1.0, 1.0]) {
      for (var i = 0; i + 1 < horn.length; i++) {
        final ((ax, ay), wa) = horn[i];
        final ((bx, by), wb) = horn[i + 1];
        final (px, py) = i == 0 ? horn[0].$1 : horn[i - 1].$1;
        final (nx, ny) = i + 2 < horn.length ? horn[i + 2].$1 : horn.last.$1;
        _P2 side(double x, double y) {
          final d = math.sqrt(x * x + y * y);
          return (-y / d, x / d);
        }

        final sa = side(bx - px, by - py), sb = side(nx - ax, ny - ay);
        r.tile(
          [
            (
              b.$1 + (ax + sa.$1 * wa / 2) * k,
              b.$2 + ay + sa.$2 * wa / 2,
              0.078,
            ),
            (
              b.$1 + (bx + sb.$1 * wb / 2) * k,
              b.$2 + by + sb.$2 * wb / 2,
              0.078,
            ),
            (
              b.$1 + (bx - sb.$1 * wb / 2) * k,
              b.$2 + by - sb.$2 * wb / 2,
              0.078,
            ),
            (
              b.$1 + (ax - sa.$1 * wa / 2) * k,
              b.$2 + ay - sa.$2 * wa / 2,
              0.078,
            ),
          ],
          _trim,
          sides: _boss,
          foot: 0.03,
          only: (i) => i.isEven,
        );
      }
    }
    final s = math.min(0.1, l * 0.15);
    r.layer(4);
    for (var i = 0; i < 6; i++) {
      final t = i * math.pi / 3;
      r.disc(
        (b.$1 + math.cos(t) * s * 0.66, b.$2 + math.sin(t) * s * 0.66),
        s * 0.42,
        0.086 + (i % 2) * 0.002,
        _trim,
        n: 6,
        foot: 0.05,
      );
    }
    r
      ..layer(4.5)
      ..cone(b, s * 0.5, 0.094, 0.115, _plate, n: 8, foot: 0.08);
  }

  // ---- Dragon.

  void _dragonDoor(_Relief r) {
    final w = r.wide, l = r.long;
    r
      ..layer(0)
      ..scales(0, l, 0.17, const [_plate, _patch, _other])
      ..layer(2);
    // Three claws raked back across it.
    for (final (i, y) in const [0.2, 0.46, 0.72].indexed) {
      final x0 = w * (0.96 - i * 0.05), long = w * (0.95 + i * 0.12);
      _claw(r, (x0, l * y), (x0 - long * 0.5, l * (y - 0.02)), (
        x0 - long,
        l * (y + 0.14),
      ), 0.075);
    }
  }

  /// A claw from its root [a] over [b] to its point [c].
  void _claw(_Relief r, _P2 a, _P2 b, _P2 c, double w) {
    for (final k in [-1.0, 1.0]) {
      r
        ..tile(
          [
            (a.$1, a.$2, 0.075),
            (a.$1, a.$2 + w / 2 * k, 0.045),
            (b.$1, b.$2 + w * 0.42 * k, 0.045),
            (b.$1, b.$2, 0.08),
          ],
          _trim,
          sides: _trim,
          only: (i) => i < 2,
        )
        ..tile(
          [
            (b.$1, b.$2, 0.08),
            (b.$1, b.$2 + w * 0.42 * k, 0.045),
            (c.$1, c.$2, 0.044),
          ],
          _trim,
          sides: _trim,
          only: (i) => i == 1,
        );
    }
  }

  void _dragonBonnet(_Relief r) {
    final w = r.wide, l = r.long;
    r
      ..layer(0)
      ..scales(0, l, 0.19, const [_plate, _patch, _other])
      ..layer(2);
    // Eyes under heavy brows at its front.
    // (A nose's: over its lamps.)
    final s = math.min(l * (r.lid ? 0.2 : 0.17), w * 0.3);
    for (final k in [-1.0, 1.0]) {
      final x = w * 0.56 * k, y = l * (r.lid ? 0.74 : 0.3);
      r
        ..tile(
          [
            (x - s * 0.95 * k, y + s * 0.45, 0.044),
            (x - s * 0.1 * k, y - s * 0.35, 0.044),
            (x + s * 0.9 * k, y - s * 0.3, 0.044),
            (x + s * 0.55 * k, y + s * 0.3, 0.044),
            (x - s * 0.1 * k, y + s * 0.55, 0.044),
          ],
          _dark,
          sides: _dark,
        )
        ..layer(2.5)
        ..disc((x + s * 0.08 * k, y + s * 0.07), s * 0.3, 0.052, _paintB, n: 8)
        ..layer(3)
        ..strap(
          (x + s * 0.12 * k, y - s * 0.17),
          (x + s * 0.02 * k, y + s * 0.32),
          s * 0.12,
          0.057,
          _dark,
          foot: 0.05,
        );
      _claw(
        r,
        (x + s * 1.0 * k, y - s * 0.75),
        (x + s * 0.1 * k, y - s * 0.5),
        (x - s * 1.15 * k, y + s * 0.5),
        s * 0.42,
      );
      r.layer(2);
    }
    // Spines down its middle, bigger to the back.
    r.layer(3);
    const n = 5;
    for (var i = 0; i < n; i++) {
      final y = l * (0.12 + 0.72 * i / (n - 1)), t = 1 - i * 0.12;
      r.cone(
        (0, y),
        math.min(0.075, l * 0.09) * t,
        0.036,
        0.036 + 0.085 * t,
        _trim,
        n: 4,
        lean: (0, -0.05 * t),
        narrow: 0.55,
      );
    }
  }

  // ---- Royal.

  void _royalDoor(_Relief r) {
    final w = r.wide, l = r.long;
    final c = (0.0, l * 0.5);
    final s = math.min(l * 0.3, w * 0.34);
    r
      ..layer(1)
      ..border(0.036, 0.03, _trim);
    // Fluted columns at its ends.
    for (final k in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final x = (w - 0.075 - i * 0.05) * k;
        for (final e in [-1.0, 1.0]) {
          r.tile([
            (x, l * 0.2, 0.032),
            (x + 0.021 * e, l * 0.2, 0.013),
            (x + 0.021 * e, l * 0.82, 0.013),
            (x, l * 0.82, 0.032),
          ], _other);
        }
      }
      for (final y in [0.17, 0.85]) {
        r.strap(
          ((w - 0.045) * k, l * y),
          ((w - 0.205) * k, l * y),
          0.034,
          0.036,
          _trim,
        );
      }
    }
    _burst(r, c, s, 12);
    r
      ..layer(3)
      ..jewel(c, s * 0.34, 0.05);
    r.layer(2);
    for (final k in [-1.0, 1.0]) {
      r.jewel(((w - 0.125) * k, l * 0.5), 0.024, 0.04, _paintB);
    }
  }

  /// A sun of [n] rays, long and short by turns.
  void _burst(_Relief r, _P2 c, double s, int n) {
    r.layer(2);
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n, d = math.pi / n;
      final long = i.isEven ? s : s * 0.72;
      _P3 at(double a, double k, double h) =>
          (c.$1 + math.cos(a) * k, c.$2 + math.sin(a) * k, h);
      for (final e in [-1.0, 1.0]) {
        r.tile(
          [
            at(a, s * 0.2, 0.046),
            at(a + d * e, s * 0.36, 0.02),
            at(a, long, 0.026),
          ],
          _trim,
          sides: _boss,
          only: (i) => i == 1,
        );
      }
    }
  }

  void _royalBonnet(_Relief r) {
    final w = r.wide, l = r.long;
    // Rays from its back over the whole of it, a border round it.
    const n = 14;
    r
      ..layer(0)
      ..flutes(
        (0, -l * 0.5),
        [for (var i = 0; i <= n; i++) (w * 1.6 * (i / (n / 2) - 1), l * 1.05)],
        0.01,
        0.026,
        _plate,
        _other,
        middle: 0.016,
      )
      ..layer(1)
      ..border(0.04, 0.034, _trim)
      ..layer(2);
    // The crown: a band, five points with a ball on each, jewels.
    // (A nose's: over its grille.)
    final s = math.min(w * 0.62, l * (r.lid ? 0.7 : 0.42));
    final y0 = l * (r.lid ? 0.5 : 0.28) + s * 0.42;
    r.tile(
      [
        (-s * 0.72, y0 - s * 0.26, 0.05),
        (s * 0.72, y0 - s * 0.26, 0.05),
        (s * 0.66, y0, 0.05),
        (-s * 0.66, y0, 0.05),
      ],
      _trim,
      sides: _boss,
    );
    final tips = <_P2>[];
    for (var i = 0; i < 5; i++) {
      final k = i - 2.0;
      final x = s * 0.288 * k, high = s * (0.78 - 0.07 * k.abs());
      final tip = (x * 1.22, y0 - s * 0.26 - high + s * 0.12);
      tips.add(tip);
      for (final e in [-1.0, 1.0]) {
        r.tile(
          [
            (x, y0 - s * 0.255, 0.06),
            (x + s * 0.142 * e, y0 - s * 0.255, 0.046),
            (tip.$1, tip.$2, 0.05),
          ],
          i.isEven ? _trim : _boss,
          sides: _boss,
          only: (i) => i == 1,
        );
      }
    }
    r.layer(3);
    for (final t in tips) {
      r.cone(t, s * 0.075, 0.056, 0.074, _boss, n: 6);
    }
    for (final (i, x) in const [-0.5, -0.25, 0.0, 0.25, 0.5].indexed) {
      r.cone(
        (s * x, y0 - s * 0.13),
        s * (i == 2 ? 0.1 : 0.066),
        0.06,
        0.08,
        i.isEven ? _paintA : _paintB,
        n: 6,
        foot: 0.05,
      );
    }
    r.strap(
      (-s * 0.7, y0 - s * 0.015),
      (s * 0.7, y0 - s * 0.015),
      s * 0.06,
      0.058,
      _boss,
    );
  }

  // ---- Bumpers.

  CarPiece? _remadeBumper(
    Facets f,
    double way,
    double w,
    double y0,
    double y1,
  ) {
    final rail = _railOf(way, w, y0, y1);
    if (rail == null) return null;
    final _Rail(:lo, :hi, :on) = rail;
    final tall = hi - lo;
    final n = Vector3(way, 0, 0);
    // Every [gap] across it, clear of the number plate's middle or not.
    List<double> across(double gap) => [
      for (var i = 0, c = math.max(2, (w * 2 / gap).round()); i < c; i++)
        -w + w * 2 * (i + 0.5) / c,
    ];
    void bolt(double z, double t, double d, [double r = 0.016]) =>
        rivet(f, on(z, lo + tall * t, d), n, r, _boss);
    var deep = 0.05;
    switch (a.bumpers) {
      case BumperArmour.junkyard:
        rail.run(
          f,
          const [
            (0, 0),
            (0, 0.018),
            (0.12, 0.018),
            (0.24, 0.05),
            (0.38, 0.05),
            (0.5, 0.014),
            (0.62, 0.05),
            (0.76, 0.05),
            (0.88, 0.018),
            (1, 0.018),
            (1, 0),
          ],
          const [_other, _plate, _plate, _patch, _plate],
        );
        f.sortBy = Vector3(way * 0.06, 0, 0);
        for (final z in across(0.3)) {
          bolt(z, 0.5, 0.014, 0.02);
        }
      case BumperArmour.mail:
        rail.run(
          f,
          const [
            (0.6, 0),
            (0.6, 0.03),
            (0.7, 0.048),
            (0.9, 0.048),
            (1, 0.03),
            (1, 0),
          ],
          const [_other, _trim, _trim, _trim, _other],
        );
        // Points of mail from it, in two rows.
        for (final (r, d) in const [(0, 0.02), (1, 0.032)]) {
          final c = math.max(6, (w * 2 / 0.13).round());
          final step = (w * 2 - 0.02) / c;
          for (var i = 0; i < c - r; i++) {
            final a = -w + 0.01 + step * (i + r * 0.5), b = a + step;
            final q = [
              on(a, lo + tall * 0.66, d),
              on(b, lo + tall * 0.66, d),
              on(b, lo + tall * (0.3 + r * 0.1), d),
              on((a + b) / 2, lo + tall * r * 0.12, d),
              on(a, lo + tall * (0.3 + r * 0.1), d),
            ];
            f
              ..face(q, _mail, toward: n)
              ..face(q, _dark, toward: -n);
          }
        }
        f.sortBy = Vector3(way * 0.07, 0, 0);
        for (final z in across(0.26)) {
          bolt(z, 0.8, 0.048);
        }
      case BumperArmour.knight:
        rail.run(
          f,
          const [
            (0, 0),
            (0, 0.03),
            (0.05, 0.034),
            (0.36, 0.016),
            (0.36, 0.044),
            (0.41, 0.048),
            (0.7, 0.026),
            (0.7, 0.054),
            (0.76, 0.056),
            (1, 0.03),
            (1, 0),
          ],
          const [
            _dark,
            _trim,
            _other,
            _dark,
            _trim,
            _plate,
            _dark,
            _trim,
            _other,
            _other,
          ],
        );
        deep = 0.056;
        f.sortBy = Vector3(way * 0.07, 0, 0);
        for (final z in [-0.62, 0.62]) {
          if (z.abs() + 0.06 > w) continue;
          _stub(
            f,
            on(z * w / 0.74, lo + tall / 2, 0.054),
            n,
            tall * 0.46,
            _trim,
            _plate,
          );
        }
      case BumperArmour.samurai:
        rail.run(
          f,
          const [
            (0, 0),
            (0, 0.03),
            (0.3, 0.018),
            (0.3, 0.038),
            (0.6, 0.024),
            (0.6, 0.046),
            (0.86, 0.034),
            (0.86, 0.052),
            (1, 0.05),
            (1, 0),
          ],
          const [
            _dark,
            _plate,
            _dark,
            _other,
            _dark,
            _plate,
            _dark,
            _trim,
            _trim,
          ],
        );
        deep = 0.052;
        f.sortBy = Vector3(way * 0.07, 0, 0);
        for (final z in across(0.12)) {
          for (final (t0, t1, d0, d1) in const [
            (0.14, 0.36, 0.028, 0.037),
            (0.44, 0.68, 0.035, 0.044),
          ]) {
            f.face(
              [
                on(z - 0.011, lo + tall * t0, d0 + 0.006),
                on(z + 0.011, lo + tall * t0, d0 + 0.006),
                on(z + 0.011, lo + tall * t1, d1 + 0.006),
                on(z - 0.011, lo + tall * t1, d1 + 0.006),
              ],
              _paintB,
              toward: n,
            );
          }
        }
      case BumperArmour.dragon:
        rail.run(
          f,
          const [
            (0, 0),
            (0, 0.03),
            (0.2, 0.05),
            (0.28, 0.04),
            (0.28, 0.008),
            (0.72, 0.008),
            (0.72, 0.046),
            (0.8, 0.056),
            (1, 0.03),
            (1, 0),
          ],
          const [
            _other,
            _plate,
            _trim,
            _dark,
            _dark,
            _dark,
            _trim,
            _plate,
            _other,
          ],
        );
        deep = 0.056;
        // Teeth from both jaws, set between each other.
        f.sortBy = Vector3(way * 0.06, 0, 0);
        final z = across(0.105);
        for (final (i, x) in z.indexed) {
          final up = i.isEven;
          final (t0, t1) = up ? (0.3, 0.68) : (0.7, 0.32);
          const half = 0.034;
          final a = on(x - half, lo + tall * t0, 0.03);
          final b = on(x + half, lo + tall * t0, 0.03);
          final c = on(x, lo + tall * t0, 0.052);
          final tip = on(x, lo + tall * t1, 0.036);
          f
            ..face([a, c, tip], _boss, toward: n + Vector3(0, 0, -0.6))
            ..face([c, b, tip], _boss, toward: n + Vector3(0, 0, 0.6));
        }
      default:
        rail.run(
          f,
          const [
            (0, 0),
            (0, 0.04),
            (0.08, 0.052),
            (0.2, 0.04),
            (0.24, 0.018),
            (0.76, 0.018),
            (0.8, 0.04),
            (0.92, 0.052),
            (1, 0.04),
            (1, 0),
          ],
          const [
            _trim,
            _trim,
            _trim,
            _other,
            _plate,
            _other,
            _trim,
            _trim,
            _trim,
          ],
        );
        deep = 0.052;
        f.sortBy = Vector3(way * 0.07, 0, 0);
        for (final (i, z) in across(0.2).indexed) {
          _stub(
            f,
            on(z, lo + tall / 2, 0.018),
            n,
            tall * 0.2,
            _trim,
            i.isEven ? _paintA : _paintB,
          );
        }
    }
    return _plateOn(rail, deep);
  }

  /// A round boss of radius [r] at [c] standing out along [n]: a ring and
  /// a cap of its own metal.
  void _stub(
    Facets f,
    Vector3 c,
    Vector3 n,
    double r,
    Fitted ring,
    Fitted cap,
  ) {
    final s = Vector3(0, 1, 0).cross(n).normalized(), t = Vector3(0, 1, 0);
    const k = 8;
    Vector3 at(int i, double r, double h) {
      final a = (i + 0.5) * 2 * math.pi / k;
      return c + s * (r * math.cos(a)) + t * (r * math.sin(a)) + n * h;
    }

    for (var i = 0; i < k; i++) {
      final way = (at(i, r, 0) + at(i + 1, r, 0)) / 2.0 - c;
      f
        ..face(
          [
            at(i, r, -0.012),
            at(i + 1, r, -0.012),
            at(i + 1, r * 0.9, 0.012),
            at(i, r * 0.9, 0.012),
          ],
          ring,
          toward: way,
        )
        ..face(
          [
            at(i, r * 0.9, 0.012),
            at(i + 1, r * 0.9, 0.012),
            at(i + 1, r * 0.62, 0.012),
            at(i, r * 0.62, 0.012),
          ],
          ring,
          toward: n,
        )
        ..face(
          [
            at(i, r * 0.62, 0.012),
            at(i + 1, r * 0.62, 0.012),
            c + n * (0.012 + r * 0.4),
          ],
          cap,
          toward: n * r + way * 0.5,
        );
    }
  }
}
