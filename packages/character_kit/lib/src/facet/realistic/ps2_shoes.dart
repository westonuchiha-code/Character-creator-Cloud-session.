part of 'ps2_shape.dart';

// The shoes and socks made from the owner's photos. A shoe is one way of
// lofting a foot and a table for each cut; what stands up round the leg (a
// boot's shaft, a sock) is the leg's own rings let out, so it bends with
// the leg and goes under a trouser as it should. (Their pictures are in
// `ps2_shoe_paint.dart`.)

/// The shape of a shoe's toe, seen from over it.
enum LowToe { round, pointed, square }

/// A shoe's cut. Metres are on a foot 26.4 cm long.
class LowShoe {
  const LowShoe({
    this.toe = LowToe.round,
    this.long = 1.13,
    this.wide = 0.6,
    this.sole = 0.02,
    double? heel,
    this.welt = 0.003,
    this.full = 1,
    this.puff = 0,
    this.post,
    this.foot = false,
    this.shaft,
    this.off = 0.009,
    this.least = 0,
  }) : heel = heel ?? sole;

  final LowToe toe;

  /// How long and wide it is against the foot.
  final double long, wide;

  /// How thick it is under the toes and under the heel.
  final double sole, heel;

  /// How far the sole stands out round the upper.
  final double welt;

  /// How high the upper is, and how padded (0-1).
  final double full, puff;

  /// A heel of its own, hollow in front of it: half its width at the top
  /// and at the ground. (Null: the sole is solid to the heel.)
  final (double, double)? post;

  /// Whether it is the bare foot itself that is seen on the sole.
  final bool foot;

  /// How high it stands round the leg (metres on a 1.7 m figure; null: a
  /// low shoe), how far off it, and how wide at the least (a straight
  /// shaft past a thin ankle).
  final double? shaft;
  final double off, least;

  static const _over = [
    -0.3, 0.03, -0.275, 0.044, -0.18, 0.058, 0.0, 0.069, 0.1, 0.071, //
    0.2, 0.063, 0.3, 0.052, 0.4, 0.043, 0.56, 0.028, 0.655, 0.02, 0.7, 0.014,
  ];
  static const _skin = [
    -0.3, 0.026, -0.275, 0.042, -0.18, 0.06, 0.0, 0.07, 0.1, 0.069, //
    0.2, 0.058, 0.3, 0.045, 0.4, 0.035, 0.56, 0.023, 0.655, 0.018, 0.7, 0.01,
  ];

  /// How far the foot stands off the ground [z] along the shoe.
  double bed(double z) => sole + (heel - sole) * rSmooth(0.38, -0.04, z);

  /// How high its top is there.
  /// ([shown]: a boot's shaft is, not hidden in a trouser.)
  double top(double z, {bool shown = true}) =>
      bed(z) +
      rTab(foot ? _skin : _over, z) * (foot ? 1 : full) +
      // (Up round the ankle, into a boot's shaft; a little where the
      // ankle itself is seen.)
      (shaft == null || !shown ? 0.009 : 0.036) *
          rSmooth(-0.31, -0.2, z) *
          rSmooth(0.24, 0.06, z);

  // Along it: where and how wide.
  List<(double, double)> get _stations => switch (toe) {
    LowToe.round => const [
      (-0.3, 0.0), (-0.275, 0.52), (-0.18, 0.75), (0.0, 0.8), (0.2, 0.93), //
      (0.4, 1.03), (0.56, 0.95), (0.655, 0.7), (0.69, 0.0),
    ],
    LowToe.pointed => const [
      (-0.3, 0.0), (-0.275, 0.5), (-0.18, 0.72), (0.0, 0.76), (0.2, 0.9), //
      (0.4, 0.98), (0.56, 0.72), (0.69, 0.32), (0.76, 0.0),
    ],
    LowToe.square => const [
      (-0.3, 0.0), (-0.275, 0.55), (-0.18, 0.76), (0.0, 0.8), (0.2, 0.93), //
      (0.4, 1.02), (0.56, 1.0), (0.665, 0.84), (0.685, 0.0),
    ],
  };
}

/// A sock, stocking or legwarmer's cut (metres on a 1.7 m figure).
class LowSock {
  const LowSock(
    this.top, {
    this.off = 0.0015,
    this.slouch = false,
    this.over = false,
  });

  /// How high it comes up, and how far off the leg it is.
  final double top, off;

  /// Pushed down into folds.
  final bool slouch;

  /// Worn over the shoe's top and a tight trouser (a legwarmer), with no
  /// foot.
  final bool over;
}

/// A ring of the leg as a bottom has it made.
class _LegRow {
  _LegRow(
    this.y,
    this.r, {
    this.shift = 0,
    this.cz,
    this.rise = 0,
    this.weight,
  });
  final double y, shift, rise;
  final double? cz;
  final Map<int, double>? weight;
  final ({double front, double out, double back, double inn}) r;
}

/// Where on the leg's picture something worn over it is: from which row
/// down, how high (a thin sock has no row of its own at its top), and
/// whether its top edge is seen.
typedef LegLayer = ({int from, double top, bool lip});

extension _Ps2Shoes on Ps2Model {
  // ------------------------------------------------ round the leg

  void _footedLegs(_LegRing ring) {
    final sock = wear.at(PartSlot.socks)?.cut as LowSockCut?;
    final shoe = shoes.shape;
    if (sock == null && shoe == null) {
      bottom.legs(this, ring);
      return;
    }
    final s = _size, hk = f.footLen / 0.264;
    var rows = <_LegRow>[];
    bottom.legs(
      this,
      (y, r, {double shift = 0, cz, double rise = 0, weight}) => rows.add(
        _LegRow(y, r, shift: shift, cz: cz, rise: rise, weight: weight),
      ),
    );
    final shape = bottom.shape;
    final tight =
        identical(shape, LowLegCuts.skinny) ||
        identical(shape, LowLegCuts.leggings);
    // The first ring of the bare leg.
    final hem = marks['legHem'];
    var from = bottom.bare ? 0 : math.min((hem ?? 1000) + 1, rows.length);
    // A hem lying on the shoe rides up on one that is higher.
    final lift = shoe == null
        ? 0.0
        : math.max(0.0, shoe.top(0.12, shown: false) - 0.09) * hk;
    if (shoe != null && !bottom.bare) {
      // (And hangs out over its heel and its sides, or they come through
      // a narrow leg.)
      final heel = 0.3 * f.footLen * shoe.long - 0.014 + shoe.welt * hk;
      final side = f.footW * shoe.wide * 0.88 + 0.006;
      rows = [
        for (final (i, r) in rows.indexed)
          i >= from
              ? r
              : () {
                  final k = rSmooth(0.2 * s, 0.09 * s, r.y);
                  final cz = r.cz ?? _legBody(r.y).cz;
                  double over(double v, double need) =>
                      math.max(v, _lerp(v, need, k));
                  return _LegRow(
                    r.y + lift * rSmooth(0.24 * s, 0.05 * s, r.y),
                    (
                      front: r.r.front,
                      out: over(r.r.out, side),
                      back: over(r.r.back, cz + heel + 0.014),
                      inn: over(r.r.inn, side),
                    ),
                    shift: r.shift,
                    cz: r.cz,
                    rise: r.rise,
                    weight: r.weight,
                  );
                }(),
      ];
    }

    ({double front, double out, double back, double inn}) at(double y) {
      final b = _legBody(math.max(y, 0.085 * s));
      if (!bottom.bare) {
        final e = tight ? 0.004 : 0.0;
        return (
          front: b.front + e,
          out: b.out + e,
          back: b.back + e,
          inn: b.inn + e,
        );
      }
      for (var i = from; i + 1 < rows.length; i++) {
        final a = rows[i], c = rows[i + 1];
        if (y <= a.y && y >= c.y && a.y > c.y) {
          final k = (a.y - y) / (a.y - c.y);
          return (
            front: _lerp(a.r.front, c.r.front, k),
            out: _lerp(a.r.out, c.r.out, k),
            back: _lerp(a.r.back, c.r.back, k),
            inn: _lerp(a.r.inn, c.r.inn, k),
          );
        }
      }
      return rows.last.r;
    }

    void layer(
      String name,
      double top,
      double off, {
      double least = 0,
      bool slouch = false,
      bool over = false,
    }) {
      // (Over a tight trouser it hides its hem.)
      final all = tight && over && top > shape!.end + 0.02;
      final start = all ? 0 : from;
      if (start >= rows.length) return;
      final cap = start == 0 ? 10.0 : rows[start - 2].y / s;
      final hidden = top > cap;
      final t = math.min(top, cap) * s;
      if (off < 0.004) {
        rows = [
          for (final (i, r) in rows.indexed)
            i < start || r.y > t
                ? r
                : _LegRow(r.y, (
                    front: r.r.front + off,
                    out: r.r.out + off,
                    back: r.r.back + off,
                    inn: r.r.inn + off,
                  )),
        ];
        legLayers[name] = (from: start, top: t, lip: false);
        return;
      }
      final most = hidden ? rows[start - 2].r : null;
      _LegRow out(double y, double share) {
        final b = at(y);
        // (In at the ankle, down into the shoe.)
        final low = name == 'boot' ? rSmooth(0.045 * s, 0.11 * s, y) : 1.0;
        final e = off * share * low;
        final n = least * s * low;
        double one(double v, double? most) {
          final w = math.max(v + e, n);
          return most == null ? w : math.min(w, math.max(v, most - 0.004));
        }

        return _LegRow(y, (
          front: one(b.front, most?.front),
          out: one(b.out, most?.out),
          back: one(b.back, most?.back),
          inn: one(b.inn, most?.inn),
        ));
      }

      final kn = f.kneeY;
      final ys = slouch
          ? [
              for (
                var y = t - 0.03 * s;
                y > 0.085 * s;
                y -= math.max(0.033 * s, (t - 0.1 * s) / 5)
              )
                y,
            ]
          : [
              for (final y in [
                kn + 0.055,
                kn,
                kn - 0.055,
                kn - 0.14 * s,
                kn - 0.24 * s,
                0.14 * s,
              ])
                if (y < t - 0.02 * s) y,
            ];
      final under = at(t);
      final kept = [
        for (final (i, r) in rows.indexed)
          if (i < start || !hidden && r.y > t + 0.016 * s && r.y > 0) r,
      ];
      // (Over a hem, only what is over its top is kept.)
      if (all) kept.removeWhere((r) => r.y <= t + 0.016 * s);
      if (!hidden) kept.add(_LegRow(t + 0.003 * s, under));
      legLayers[name] = (from: kept.length + 1, top: t, lip: !hidden);
      kept.add(out(t, slouch ? 0.8 : 1));
      for (final (i, y) in ys.indexed) {
        kept.add(out(y, slouch ? (i.isEven ? 1.25 : 0.7) : 1));
      }
      if (over && name == 'over') {
        // Out over the shoe, and closed in under.
        for (final (y, share) in const [(0.068, 1.3), (0.074, 0.2)]) {
          kept.add(_LegRow(y * s, out(y * s, share).r, rise: 0.034 * s));
        }
      } else {
        kept.add(out(0.095 * s, 1));
        kept.add(out(0.05 * s, 0.4));
      }
      rows = kept;
      if (all) {
        marks['legHem'] = 1000;
        from = 0;
      }
    }

    if (sock case LowSockCut(shape: final c) when !c.over) {
      layer('sock', c.top, c.off, slouch: c.slouch);
    }
    if (shoe?.shaft case final top?) {
      layer('boot', top, shoe!.off, least: shoe.least, over: true);
    }
    if (sock case LowSockCut(shape: final c) when c.over) {
      layer('over', c.top, c.off, slouch: c.slouch, over: true);
    }
    // (The bare leg's end is well inside the foot.)
    if (from < rows.length && rows.last.y < 0.07 * s) {
      final r = rows.removeLast();
      rows.add(
        _LegRow(r.y, (
          front: r.r.front * 0.6,
          out: r.r.out * 0.6,
          back: r.r.back * 0.6,
          inn: r.r.inn * 0.6,
        )),
      );
    }
    for (final r in rows) {
      ring(r.y, r.r, shift: r.shift, cz: r.cz, rise: r.rise, weight: r.weight);
    }
  }

  // ------------------------------------------------ the shoe

  void _cutShoe(LowShoe cut) {
    final len = f.footLen * cut.long, hw = f.footW * cut.wide;
    final hk = f.footLen / 0.264;
    final cx = f.legX + f.stance;
    int c(V3 p) => _c(p, const {FJ.footL: 1.0}, leg: 1, side: 1, foot: true);
    final grid = <List<int>>[];
    final rowP = <double>[];
    final post = cut.post;
    // (How thick the sole is where it leaves the ground for its heel.)
    double thick(double z) {
      final b = cut.bed(z);
      return post == null
          ? b
          : _lerp(b, math.min(b, 0.007), rSmooth(0.36, 0.14, z));
    }

    final stations = cut._stations;
    for (final (i, (z, wide)) in stations.indexed) {
      final end = i == 0 || i == stations.length - 1;
      final bed = cut.bed(z) * hk;
      final under =
          bed -
          thick(z) * hk +
          0.005 * hk * rSmooth(0.5, 0.7, z) * (post == null ? 1 : 0.3);
      final up =
          hw * wide * (cut.foot ? 0.9 - 0.13 * rSmooth(-0.1, -0.25, z) : 1);
      final edge = end ? 0.0 : up + cut.welt * hk;
      final h = cut.top(z, shown: legLayers.containsKey('boot')) * hk - bed;
      // (A foot leans in to its big toe.)
      final x = cx - 0.12 * hw * rSmooth(0.35, 0.7, z);
      final zz =
          z * len + 0.014 + (end ? cut.welt * hk * (i == 0 ? -1 : 1) : 0);
      final p = cut.puff;
      final sides = [
        (edge * 0.97, under),
        (edge, bed),
        (up * (1 + 0.03 * p), bed + h * (cut.foot ? 0.32 : 0.4 + 0.12 * p)),
        (up * (0.66 + 0.1 * p), bed + h * (0.84 + 0.1 * p)),
      ];
      final one = [for (final (dx, y) in sides) c((x + dx, y, zz))];
      // (At its two ends the sides meet: the same corners.)
      final row = <int>[
        ...one,
        c((x, bed + h, zz)),
        if (end)
          ...one.reversed
        else
          for (final (dx, y) in sides.reversed) c((x - dx, y, zz)),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(z);
    }
    _sheet(
      'shoe',
      PAtlas.shoe,
      grid,
      colP: const [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
      rowP: rowP,
      us: const [0, 0.085, 0.2, 0.335, 0.48, 0.625, 0.76, 0.875, 0.96, 1],
      both: true,
    );
    if (post == null) return;
    final z = -0.2 * len + 0.014, y = (cut.bed(-0.2) - 0.003) * hk;
    List<int> square(double r, double y, double back) => [
      for (final (dx, dz) in const [(1, 1), (-1, 1), (-1, -1), (1, -1)])
        c((cx + dx * r * hk, y, z + (dz * r * 1.05 - back) * hk)),
    ];
    final a = square(post.$1, y, 0), b = square(post.$2, 0, 0.006);
    final foot = c((cx, 0, z - 0.006 * hk));
    _sheet(
      'heel',
      PAtlas.heel,
      [
        [...a, a.first],
        [...b, b.first],
        [for (var j = 0; j < 5; j++) foot],
      ],
      colP: const [0, 1, 2, 3, 4],
      rowP: const [0, 1, 2],
      both: true,
    );
  }
}
