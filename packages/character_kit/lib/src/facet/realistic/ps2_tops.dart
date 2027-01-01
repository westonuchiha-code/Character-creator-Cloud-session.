part of 'ps2_shape.dart';

// The tops made from the owner's photos: one way of hanging cloth from the
// shoulders, and a table for each cut. (Their pictures are in
// `ps2_top_paint.dart`; what is as tight as skin is painted on the bare
// trunk itself: `LowTopCut.bare`.)

/// What is round the neck.
enum LowNeck {
  /// Nothing: cut away, the skin runs on (the cut's line is painted).
  open,

  /// A narrow ribbed edge.
  crew,

  /// A band standing up the neck; a tall one, folded over.
  mock,
  roll,

  /// A shirt's collar, turned down.
  collar,
}

/// How a top ends.
enum LowTopHem {
  /// Hangs.
  open,

  /// Blouses over a band that draws it in.
  gathered,

  /// Goes into the trousers.
  tucked,
}

/// A top's cut.
class LowTop {
  const LowTop({
    this.neck = LowNeck.crew,
    this.hem = LowTopHem.open,
    this.end = 1,
    this.ease = 0.016,
    this.box = 0.6,
    this.sleeve = 0.62,
    this.wide = 0.018,
    this.cuffed = false,
    this.tail = false,
    this.longUnder = false,
    this.suit = false,
    this.swim = false,
    this.straight = false,
    this.gap = const [],
    this.hood = false,
    this.point = 0,
  });

  /// How much lower its hem is in the middle, front and back, than at the
  /// sides (a poncho's; metres on her figure).
  final double point;
  final LowNeck neck;

  /// A hood lying down its back.
  final bool hood;
  final LowTopHem hem;

  /// Where it ends: 1 the crotch, 0 the hips' joint, -1 the waist, -2 the
  /// chest.
  final double end;

  /// How far it is off the body (metres on a 1.7 m figure), and how
  /// straight it hangs (0 follows the body, 1 falls from the widest).
  final double ease, box;

  /// How long its sleeves are (0 none, 1 the elbow, 2 the wrist) and how
  /// far they are off the arm; whether long ones have a band at the wrist.
  final double sleeve, wide;
  final bool cuffed;

  /// Another shirt under it: its tail below the hem, its long sleeves.
  final bool tail, longUnder;

  /// A leotard: over close leggings or bare legs it goes on down between
  /// them; into anything else it is tucked.
  final bool suit;

  /// A swimsuit ([suit] too): on bare legs it is worn alone, in place of
  /// whatever underwear is chosen.
  final bool swim;

  /// It falls straight to a hem as wide as the hips are there, not in at
  /// the waist and out again.
  final bool straight;

  /// Worn open over another top: how high over the chest (metres on her
  /// figure, upwards) and half as wide as it is open there (0: shut).
  final List<double> gap;

  /// Half as wide as it is open at a height [v] over the chest.
  double open(double v) => gap.isEmpty ? 0 : math.max(0, rTab(gap, v));

  bool get long => sleeve >= 1.9 || longUnder;

  /// It worn inside dungarees: what hangs over the hips goes in at their
  /// waist (what is worn open goes on over them).
  LowTop get inside =>
      gap.isNotEmpty || !_Ps2Tops._overHips(this) ? this : tuckedIn();

  /// It gone in at the waist.
  LowTop tuckedIn({bool hood = false}) => LowTop(
    neck: neck,
    hem: LowTopHem.tucked,
    end: end,
    ease: ease,
    box: box,
    sleeve: sleeve,
    wide: wide,
    cuffed: cuffed,
    longUnder: longUnder,
    hood: hood,
  );
}

extension _Ps2Tops on Ps2Model {
  double _topHem(LowTop cut) => rTab([
    -2, f.chestY, -1, f.spineY, 0, f.hipsY, 1, f.crotchY + 0.006, //
  ], cut.end);

  // Whether it hangs over the trousers (else the waist is bare, or it is
  // in them).
  static bool _overHips(LowTop cut) =>
      cut.hem != LowTopHem.tucked && cut.end > -0.25;

  double _topCrotch(LowTop cut) => _overHips(cut)
      ? math.min(f.crotchY - 0.025, _topHem(cut) - (cut.tail ? 0.058 : 0.04))
      : f.crotchY - (loose ? 0.026 : 0.014);

  void _cutTrunk(
    _Row whole,
    V3 Function(double) Function(double, double) lower,
    LowTop cut,
  ) {
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY;
    final sp = f.spineY, hp = f.hipsY;
    final k = f.headH, s = _size;
    final nw = f.neck.$1 * k, nd = f.neck.$3 * k, nz = f.neck.$5 * k;
    final wBox = math.max(
      math.max(_body(hp).w, _body(ch + 0.03).w),
      cut.straight ? _body(math.max(_topHem(cut), f.crotchY)).w : 0.0,
    );
    final zfBox = _body(ch).zf, zbBox = _body(ch).zb;
    double front(double deg) => math.cos(deg * math.pi / 180);
    // (A hood: the same lump under the collar as the hoodie's.)
    final lump = [
      ch - 0.03, 0.0, ch, 0.02, sh - 0.082, 0.056, sh - 0.026, 0.074, //
      sh + 0.02, 0.066, nk - 0.012, 0.05, nk + 0.03, 0.012,
    ];
    // (Worn open, what is between its two sides lies deeper than they do:
    // under a thin close one, no deeper than the skin.)
    final sunk = _lerp(
      0.0025 + cut.ease * 0.2,
      0.013,
      cut.neck == LowNeck.open ? rSmooth(0.015, 0.022, cut.ease) : 1,
    );
    void row(
      double y,
      V3 Function(double) flat, {
      Map<int, double> Function(V3 p)? weight,
      String? mark,
    }) {
      final deep = cut.hood && y > ch - 0.03 && mark != 'under'
          ? rTab(lump, y) * s
          : 0.0;
      final at = deep == 0
          ? flat
          : (double deg) {
              final p = flat(deg);
              final d = deg < 0 ? deg + 360 : deg;
              return (p.$1, p.$2, p.$3 - deep * rBell(d - 180, 48));
            };
      final v = (y - ch) / (sh - ch) * 0.149;
      final gap = y > sh ? 0.0 : cut.open(v) * s;
      whole(
        y,
        gap < 0.012 || mark == 'under'
            ? at
            : (deg) {
                final p = at(deg);
                if (p.$3 <= 0) return p;
                final k = rSmooth(gap + 0.012, gap - 0.012, p.$1.abs());
                return (p.$1, p.$2, p.$3 - sunk * s * k);
              },
        weight: weight,
        mark: mark,
      );
    }

    final over = _overHips(cut);
    final hem = cut.hem == LowTopHem.tucked
        ? hp - 0.004 + bottom.rise
        : _topHem(cut);
    if (over) _over = hem - (cut.tail ? 0.026 * s : 0);

    // (Her chest is the body's own, `ps2ChestOn`, whatever is over it; how
    // near the cloth keeps to the round of her ribs is by how close it is.)
    final her = f.female;
    final close = cut.neck == LowNeck.open
        ? 1.0
        : rSmooth(0.017, 0.007, cut.ease);

    // (As the first tee's: from the shoulders and the chest down.)
    V3 Function(double) cloth(double y, double ease, {double? box}) {
      final b = her ? _herBody(y) : _body(math.max(y, f.crotchY));
      final to = box ?? cut.box;
      final hang = _lerp(b.zf, math.max(b.zf, zfBox), to);
      final full = 0.009 * rBell(y - ch - 0.002, 0.06);
      final square = her && y > hp + 0.02 ? _lerp(2.5, b.sq, close) : 2.5;
      return (deg) {
        final p = Ps2Model._ring(
          deg,
          y,
          _lerp(b.w, math.max(b.w, wBox), to) + ease,
          hang + ease * 0.8,
          _lerp(b.zb, math.min(b.zb, zbBox), to * 0.75) - ease * 0.8,
          b.zm,
          square,
        );
        if (her) return ps2ChestOn(p, f, drape: top.drape);
        final ahead = rSmooth(0, 0.08 * s, p.$3);
        final at = 0.45 + 0.75 * rBell(p.$1.abs() - 0.07 * s, 0.06 * s);
        return (p.$1, p.$2, p.$3 + ahead * full * at);
      };
    }

    // The neck's rows: how high, how far out at the sides and how deep in
    // front and behind.
    double dip(double deg) => s * rSmooth(0.1, 1, front(deg));
    void round(List<(double, double, double, double)> rows) {
      for (final (dy, out, deep, down) in rows) {
        row(
          nk + dy,
          (deg) => Ps2Model._ring(
            deg,
            nk + dy * s - down * dip(deg),
            nw + out * s,
            nz + nd + deep * s,
            nz - nd - deep * s,
            nz,
            2.1,
          ),
          weight: (_) => {FJ.chest: 1},
        );
      }
    }

    switch (cut.neck) {
      case LowNeck.open:
        // (The skin's own, as with no top on.)
        for (final (dy, wide) in [(0.02, 0.86), (-0.006, 0.8)]) {
          row(nk + dy, (deg) {
            final p = _skin(deg, nk + dy, 0);
            return (p.$1 * wide, p.$2, p.$3);
          }, weight: (_) => {FJ.chest: 1});
        }
      case LowNeck.crew:
        round(const [
          (0.008, 0.007, 0.008, 0.036),
          (0.013, 0.013, 0.015, 0.036),
          (-0.006, 0.026, 0.026, 0.036),
        ]);
      case LowNeck.mock:
        round(const [
          (0.026, 0.004, 0.005, 0.02),
          (0.031, 0.009, 0.011, 0.02),
          (-0.004, 0.017, 0.018, 0.026),
        ]);
      case LowNeck.roll:
        round(const [
          (0.042, 0.004, 0.005, 0.016),
          (0.047, 0.011, 0.013, 0.016),
          (-0.002, 0.018, 0.02, 0.022),
        ]);
      case LowNeck.collar:
        round(const [
          (0.014, 0.007, 0.008, 0.044),
          (0.03, 0.015, 0.016, 0.05),
          (-0.012, 0.034, 0.032, 0.034),
        ]);
    }
    final open = cut.neck == LowNeck.open;
    // (With no sleeves it lies close on the shoulders, whatever its neck.)
    final slim = open || cut.sleeve == 0;
    final e = cut.ease;
    // (The three rows an arm leaves the trunk between.)
    row(sh + 0.018 * s, (deg) {
      if (slim) {
        return _skin(deg, sh + 0.014, open ? 0.002 : 0.005, breasts: !her);
      }
      final p = cloth(sh + 0.018 * s, 0.006, box: 0)(deg);
      return (
        p.$1,
        p.$2 -
            0.014 * s * rSmooth(0.07 * s, 0.17 * s, p.$1.abs()) -
            0.03 * s * rSmooth(0.2, 1, front(deg)),
        p.$3,
      );
    }, mark: 'arm');
    row(sh - 0.026 * s, (deg) {
      if (slim) return _skin(deg, sh - 0.02, 0.003 + e * 0.1, breasts: !her);
      final p = cloth(sh - 0.026 * s, 0.005 + e * 0.25, box: 0.08)(deg);
      return (p.$1, p.$2 - 0.016 * s * rSmooth(0.2, 1, front(deg)), p.$3);
    });
    if (her) {
      final y = herUpper;
      row(
        y,
        open
            ? (deg) => ps2ChestOn(
                _skin(deg, y, 0.004 + e * 0.2, breasts: false),
                f,
                drape: top.drape,
              )
            : cloth(y, 0.004 + e * 0.45, box: cut.box * 0.26),
      );
    } else {
      row(
        sh - 0.076 * s,
        open
            ? (deg) => _skin(deg, sh - 0.06, 0.004 + e * 0.2)
            : cloth(sh - 0.076 * s, 0.004 + e * 0.55, box: cut.box * 0.33),
      );
      if (open) row(ch + 0.04 * s, cloth(ch + 0.04 * s, 0.002 + e * 0.5));
    }

    // Below the hips it goes with the thighs.
    V3 Function(double) hung(double y, double ease) {
      final at = cloth(y, ease, box: math.min(1, cut.box * 1.17));
      if (y > hp + 0.02) return at;
      // (Close cloth goes round the seat with the trousers under it.)
      final round = _lerp(1.15, 0.75, rSmooth(0.004, 0.02, e));
      return (deg) => _seat(at(Ps2Model._seatDeg(deg)), round);
    }

    final withLegs = _hipWeight;
    void at(double y, double ease, {String? mark}) => row(
      y,
      hung(y, ease),
      weight: y < hp + 0.02 ? withLegs : null,
      mark: mark,
    );
    // (How much of the cloth above its hem that hem needs to itself.)
    final need = switch (cut.hem) {
      LowTopHem.open => 0.03,
      LowTopHem.gathered => 0.1,
      LowTopHem.tucked => 0.065,
    };
    if (her) {
      _herRows(row, (y) {
        // (The widest come out to it more slowly: they fall from the chest,
        // and must not stand out under it.)
        final far = 0.12 + 3.3 * math.max(0, e - 0.036);
        final k = ((ch + 0.088 * s - y) / (far * s)).clamp(0.0, 1.0);
        final from = open ? 0.004 + e * 0.2 : 0.004 + e * 0.45;
        return cloth(y, _lerp(from, e, k), box: cut.box * _lerp(0.26, 0.75, k));
      }, keep: (y) => y > hem + 0.012);
    } else {
      row(ch, cloth(ch, e * 0.95, box: cut.box * 0.67));
    }
    final places = [
      if (her) ch - 0.07 * s else if (cut.end < -1) ch - 0.045 * s,
      if (!her || cut.end > -1) (ch + sp) / 2 - (her ? 0.018 * s : 0),
      sp,
      hp + 0.01 + (sp - hp) * 0.1,
      (hp + hem) / 2,
    ];
    for (final (i, y) in places.indexed) {
      if (y > hem + need * s && (i == 0 || y < places[i - 1] - 0.015)) {
        at(y, e * (1 + 0.25 * i / 3));
      }
    }
    switch (cut.hem) {
      case LowTopHem.open:
        // (A string's lies on the skin.)
        final out = e < 0.0035 ? 0.0005 : e * 1.35 + 0.002;
        if (cut.point == 0) {
          at(hem, out, mark: 'hem');
        } else {
          final flat = hung(hem, out);
          row(
            hem,
            (deg) {
              final p = flat(deg), k = front(deg).abs();
              return (p.$1, p.$2 - cut.point * s * k * k, p.$3);
            },
            weight: withLegs,
            mark: 'hem',
          );
        }
      case LowTopHem.gathered:
        at(hem + 0.068 * s, e * 1.4 + 0.004);
        at(hem + 0.034 * s, e * 0.75 + 0.003, mark: 'band');
        at(hem, e * 0.6 + 0.003, mark: 'hem');
      case LowTopHem.tucked:
        // (It blouses a little over the belt.)
        // (A leotard runs on down.)
        final y = hem + 0.034 * s;
        row(
          y,
          cut.suit && suited
              ? (deg) => _waistRound(_seat(_skin(deg, y, e)))
              : cloth(y, e * 0.8, box: 0.3),
        );
        row(
          hem,
          (deg) => _waistRound(
            _seat(
              _skin(
                Ps2Model._seatDeg(deg),
                hem,
                bottom.bare || cut.suit && suited ? 0.002 : 0,
              ),
            ),
          ),
          mark: 'hem',
        );
    }
    if (!over) {
      if (cut.hem == LowTopHem.open || cut.hem == LowTopHem.gathered) {
        row(
          hem + 0.008,
          (deg) => _waistRound(_skin(deg, hem + 0.008, 0)),
          mark: 'under',
        );
      }
      _bareWaist(row, from: hem, off: cut.suit && suited ? 0.004 : 0.01);
      return;
    }
    // Over the trousers: the shirt under it, then in to them.
    var low = hem;
    if (cut.tail) {
      low = hem - 0.026 * s;
      row(hem + 0.005, hung(hem + 0.005, e * 0.95), weight: withLegs);
      marks['in'] = marks['hem']! + 1;
      row(low, hung(low, e), weight: withLegs, mark: 'low');
    }
    // (A skirt's top is in under this hem, close to it: what is out of
    // sight there keeps in behind it.)
    final off = loose ? 0.0 : -0.005;
    final under = lower(low + 0.006, 0.008 + off);
    final skirt = wear.skirt != null;
    row(
      low + 0.006,
      (deg) {
        final p = under(deg);
        if (!skirt) return p;
        return (p.$1 * 0.9, p.$2, p.$3 * (p.$3 < 0 ? 0.72 : 0.88));
      },
      weight: withLegs,
      mark: 'under',
    );
    final gap = low - _crotchY;
    for (var i = 1; i < (gap / 0.06).ceil(); i++) {
      final y = low - gap * i / (gap / 0.06).ceil();
      row(y, lower(y, 0.012 + off), weight: withLegs);
    }
    row(_crotchY, lower(_crotchY, 0.014 + off), weight: withLegs);
  }

  // Its opening for the arm: a dropped shoulder where it is loose.
  List<double> _topRoot(LowTop cut) {
    if (cut.sleeve == 0) return f.armRoot;
    final a = _teeRoot, b = f.armRoot;
    final k = rSmooth(0.004, 0.016, cut.ease);
    return [for (var i = 0; i < a.length; i++) _lerp(b[i], a[i], k)];
  }

  void _cutSleeves(_ArmRing ring, void Function() hem, LowTop cut) {
    final end = cut.sleeve, w = cut.wide;
    // The bare arm below [from] (as `_bareArms`).
    void bare(double from) {
      for (final (t, e) in const [
        (0.6, -0.004),
        (0.86, -0.0045),
        (1.0, -0.0035),
        (1.15, 0.001),
        (1.32, 0.0005),
        (1.8, -0.002),
      ]) {
        if (t > from + 0.11) ring(t, e);
      }
    }

    if (end == 0) {
      ring(0.34, -0.0005);
      bare(0.34);
      return;
    }
    if (end < 1.9) {
      ring(0.34, w * 0.8);
      if (end > 0.66) ring(0.52, w * 0.95);
      // (A poncho's, on over the elbow.)
      if (end > 1.05) ring(0.98, w * 1.05);
      hem();
      ring(end, w * 1.15);
      if (cut.longUnder) {
        ring(end - 0.01, 0.005);
        for (final (t, e) in const [
          (0.9, 0.0035),
          (1.0, 0.0045),
          (1.14, 0.0065),
          (1.46, 0.0055),
          (1.74, 0.0095),
          (1.9, 0.0055),
          (2.0, 0.0055),
          (1.985, -0.004),
        ]) {
          if (t > end + 0.05) ring(t, e);
        }
        return;
      }
      ring(end - 0.01, -0.003);
      bare(end);
      return;
    }
    // Long: close to the upper arm, breaking at the elbow, full over the
    // fore arm, and a band or a loose end at the wrist.
    ring(0.34, w * 0.9);
    ring(0.6, w * 0.75);
    ring(0.86, w * 0.6);
    ring(1.0, w * 0.65);
    ring(1.16, w * 0.85);
    ring(1.5, w * 0.9);
    ring(1.76, cut.cuffed ? w * 1.15 + 0.004 : w * 0.85);
    if (cut.cuffed) {
      ring(1.89, 0.0065);
      ring(2.0, 0.006);
    } else {
      ring(2.0, math.max(0.0055, w * 0.8));
    }
    ring(1.985, -0.004);
  }
}
