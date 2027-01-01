part of 'ps2_paint.dart';

// How underwear is painted: on the body's own skin, so it is as round as
// the body is and moves with every body slider. A [LowUnder] says how a
// pair is cut and what it is made of, a [LowBra] the same for a bra; the
// cut is a line round the figure (where the cloth ends), the same on the
// hips' picture and the legs', so nothing shows where they meet.
// (Loose boxers are cut as shorts are: `ps2_trousers.dart`.)

/// What underwear is made of. All of it is lined: nothing is seen through.
enum LowStuff { smooth, ribbed, marl, stripes, leopard, berries, flowers, lace }

/// How an edge is finished.
enum LowEdge { plain, bound, lace }

class LowUnder {
  const LowUnder({
    this.stuff = LowStuff.smooth,
    this.high = 0.0,
    this.dip = 0.0,
    this.band = 0.0,
    this.waist = LowEdge.plain,
    this.edge = LowEdge.plain,
    this.side = -0.05,
    this.front = 0.72,
    this.back = 1.3,
    this.leg,
    this.sides = false,
    this.fly = false,
    this.bow = false,
    this.curved = false,
  });
  final LowStuff stuff;

  /// How far over the hips' joint its waist is, how far that dips in
  /// front, how deep its waistband is (0: none).
  final double high, dip, band;
  final LowEdge waist, edge;

  /// The leg opening: how high it is at the side (off the hips' joint),
  /// and how it runs up to there in front and behind (1 straight; less
  /// climbs steeply by the thigh and levels off to the side; more stays
  /// low for longer, covering more).
  final double side, front, back;

  /// Cut straight round the thigh instead, this far down it.
  final double? leg;

  /// Lace at the sides; the seams of a fly; a small bow.
  final bool sides, fly, bow;

  /// Its waist's dip in front is one gentle curve, not a point, and its
  /// edges are laid soft on the skin.
  final bool curved;
}

enum LowCup { plunge, full, demi, triangle, scoop, racer, tshirt }

class LowBra {
  const LowBra(
    this.cup, {
    this.stuff = LowStuff.smooth,
    this.edge = LowEdge.plain,
    this.strap = 0.014,
    this.band = 0.0,
    this.wire = true,
    this.bow = false,
  });
  final LowCup cup;
  final LowStuff stuff;
  final LowEdge edge;

  /// How wide its straps are; how deep the band of the second colour
  /// under it is (0: none).
  final double strap, band;

  /// Whether its cups are seamed round under.
  final bool wire, bow;

  // Its upper edge in front, by how far out from the middle: metres off
  // the chest's joint.
  List<double> get _top => switch (cup) {
    LowCup.plunge => const [
      0, -0.030, 0.012, -0.022, 0.04, 0.012, 0.08, 0.052, 0.097, 0.05, //
      0.12, 0.022, 0.16, 0.0,
    ],
    LowCup.full => const [
      0, -0.012, 0.012, 0.0, 0.04, 0.036, 0.08, 0.064, 0.1, 0.06, //
      0.13, 0.03, 0.16, 0.006,
    ],
    LowCup.demi => const [
      0, -0.018, 0.014, -0.002, 0.04, 0.022, 0.085, 0.036, 0.107, 0.042, //
      0.13, 0.02, 0.16, 0.0,
    ],
    LowCup.triangle => const [
      0, -0.034, 0.012, -0.024, 0.045, 0.018, 0.078, 0.06, 0.088, 0.058, //
      0.112, 0.016, 0.15, -0.016,
    ],
    LowCup.scoop => const [
      0, 0.014, 0.04, 0.02, 0.068, 0.044, 0.08, 0.064, 0.1, 0.062, //
      0.13, 0.03, 0.16, 0.008,
    ],
    LowCup.tshirt => _tshirtTop,
    LowCup.racer => const [
      0, 0.03, 0.035, 0.036, 0.058, 0.066, 0.066, 0.09, 0.1, 0.09, //
      0.125, 0.045, 0.16, 0.015,
    ],
  };
}

// A T-shirt bra's upper edge: from the bridge low in the middle up and out
// to the strap, down to the thin band at the side.
const _tshirtTop = [
  0.0, -0.036, 0.007, -0.034, 0.055, 0.008, 0.1, 0.046, 0.11, 0.04, //
  0.128, 0.002, 0.14, -0.02, 0.16, -0.024,
];

// Where the crease under her chest is (off the middle of her chest's
// form, `ps2BustLift`): a bra's band runs level round the ribs there.
const _crease = -0.089;

// Her band's upper edge at the side, and behind, by how far out from the
// spine: a soft dip between the straps, up to where each joins it.
const _bandSide = -0.043;
const _bandBack = [
  0.0, -0.052, 0.02, -0.05, 0.045, -0.038, 0.064, -0.024, 0.078, -0.024, //
  0.1, -0.036, 0.13, _bandSide,
];

extension _UnderPaint on _Ps2Painter {
  // A T-shirt bra: two smooth cups, each round under and rising to a
  // small bridge between them, a thin band round the sides and the back,
  // thin straps. The ribs are bare between and under the cups.
  (_Rgb?, double) _tshirtBraAt(LowBra w, _At p, double l) {
    final cloth = own(PartSlot.bra, ColorChannel.bra);
    // (On her the cups are where her chest is: `ps2BustLift`.)
    final ch = f.chestY + (f.female ? ps2BustLift * s : 0), sh = f.shoulderY;
    final ax = p.x.abs(), q = ax / s;
    final front = p.nz > 0, her = f.female;
    final over = 0.092 * s;
    final foot = front
        ? (0.1 * s, ch + 0.046 * s)
        : ((her ? 0.071 : 0.07) * s, ch - (her ? 0.018 : 0.026) * s);
    final ds = p.y > sh + 0.012
        ? (ax - over).abs()
        : _seg(ax, p.y, foot.$1, foot.$2, over, sh + 0.012);
    // (Hers wide enough that its soft edges leave a strap to see from the
    // side too, where it lies nearly edge-on over the shoulder.)
    final strap = (w.strap / 2 + (her ? 0.0025 : 0)) * s - ds;
    final strapOn = strap > 0 && p.y > foot.$2 - 0.004;
    final ex = (q - 0.063) / 0.058;
    // (Hers: the band is level round the ribs at the crease, as deep at the
    // side and behind as beside the cups.)
    final wing = her ? rSmooth(0.05 * s, -0.005 * s, p.z) : 0.0;
    final top =
        ch +
        (front
                ? rTab(_tshirtTop, q) * (1 - wing) + _bandSide * wing
                : her
                ? rTab(_bandBack, q)
                : -0.024) *
            s;
    final low =
        ch +
        (her
                ? (front && ex < 0
                      ? math.min(-0.052, _crease + 0.03 * ex * ex)
                      : _crease)
                : front
                ? math.min(-0.05, -0.08 + 0.03 * ex * ex)
                : -0.05) *
            s;
    final slope = front
        ? (rTab(_tshirtTop, q + 0.003) - rTab(_tshirtTop, q)) / 0.003
        : 0.0;
    final down = (top - p.y) / math.sqrt(1 + slope * slope);
    final up = p.y - low;
    final body = down > 0 && up > 0;
    if (!body && !strapOn) {
      return (null, math.min(math.max(-down, -up).abs(), -strap));
    }
    if (her && !front) {
      // (A small ring where each strap joins the band, a slider over it.)
      final ring = math.sqrt(
        math.pow(ax - foot.$1, 2) + math.pow(p.y - foot.$2, 2),
      );
      if (!body || down < 0.004 * s) {
        l -= 0.16 * rBell(ring - 0.005 * s, 0.003 * s);
      }
      l -= 0.2 * rBell(p.y - ch - 0.052 * s, 0.004 * s) * (body ? 0 : 1);
    }
    if (!body) return (_mul(cloth, l + 0.04), strap * (her ? 1.8 : 1));
    if (front) {
      final ey = her
          ? (p.y - ch + 0.022 * s) / (0.066 * s)
          : (p.y - ch + 0.018 * s) / (0.06 * s);
      final cup = rSmooth(1.25, 0.9, ex.abs());
      // Lit on its upper outer part, turning darker round under; the
      // bridge and the band flat and a little in shade.
      l += 0.1 * cup * rBell2(ex - 0.25, ey - 0.35, 0.7, 0.6);
      l -= 0.3 * cup * rSmooth(-0.05, -1.0, ey);
      l -= 0.1 * cup * rSmooth(-0.3, -0.95, ex);
      l -= 0.06 * (1 - cup);
    } else {
      // The small panel it hooks at.
      l += _Ps2Painter.crease((ax - 0.012).abs(), 0.0025, her ? 0.16 : 0.1);
      if (her) l -= 0.05 * rSmooth(0.012, 0.01, ax);
    }
    // (How far inside its edge: the edge is laid soft on the skin.)
    return (_stuff(w.stuff, p, cloth, cloth, cloth, l), math.min(down, up));
  }

  _Rgb _stuff(LowStuff w, _At p, _Rgb cloth, _Rgb trim, _Rgb print, double l) {
    // (On the trunk the two sides are not each other's mirror.)
    final u =
            _TrouserPaint._across(p) *
            (p.sheet.name == 'trunk' && p.x < 0 ? -1 : 1),
        v = p.y;
    final lit = 0.08 + 0.93 * l;
    switch (w) {
      case LowStuff.smooth:
        // (A soft sheen where it is round.)
        final sheen = 0.1 * ((l - 0.85) / 0.2).clamp(0.0, 1.0);
        return _mul(_mix(cloth, (1, 1, 1), sheen), lit);
      case LowStuff.ribbed:
        return _mul(
          cloth,
          lit * (1 + 0.075 * math.sin(u * 2 * math.pi / 0.013)),
        );
      case LowStuff.marl:
        final n = _noise(u * 260, v * 90) - 0.5;
        return _mul(cloth, lit * (1 + 0.2 * n));
      case LowStuff.stripes:
        final t = (u / 0.02 + 0.25) % 1.0;
        return _mul(t < 0.5 ? cloth : print, lit);
      case LowStuff.leopard:
        return _mul(_spots(u, v, cloth, print), lit);
      case LowStuff.berries || LowStuff.flowers:
        return _mul(
          _posies(u, v, cloth, print, berries: w == LowStuff.berries),
          lit,
        );
      case LowStuff.lace:
        return _mul(_lace(u, v, cloth), lit);
    }
  }

  // Lace over its lining: open roses of all sizes with curling stems
  // between them, the same colour, lighter.
  _Rgb _lace(double u, double v, _Rgb cloth) {
    const cell = 0.026;
    var on = 0.0;
    // (Stems: the winding lines where two soft fields meet.)
    final stem = (_fbm(u * 62 + 5, v * 62) - 0.5).abs();
    on = 0.62 * rSmooth(0.035, 0.012, stem);
    final ci = (u / cell).floor(), cj = (v / cell).floor();
    for (var i = ci - 1; i <= ci + 1; i++) {
      for (var j = cj - 1; j <= cj + 1; j++) {
        final x = u - (i + 0.5 + 0.55 * (_hash(i, j) - 0.5)) * cell;
        final y = v - (j + 0.5 + 0.55 * (_hash(j + 3, i) - 0.5)) * cell;
        final size = 0.0072 + 0.0036 * _hash(i + 11, j + 5);
        final a = math.atan2(y, x) + 6 * _hash(i, j + 17);
        final d = math.sqrt(x * x + y * y) / size;
        if (d > 1.3) continue;
        // (Round, its edge barely scalloped; a darker ring inside.)
        final edge = 1 + 0.09 * math.cos(a * 6);
        final rose = rSmooth(edge + 0.12, edge - 0.12, d);
        final ring = 0.6 * rBell(d - 0.55, 0.14);
        on = math.max(on * rSmooth(1.0, 1.25, d), rose * (1 - ring));
      }
    }
    return _mix(_mul(cloth, 0.7), _mix(cloth, (1, 1, 1), 0.18), on);
  }

  _Rgb _spots(double u, double v, _Rgb ground, _Rgb ink) {
    const cell = 0.021;
    final y = v / cell, j = y.floor();
    final x = u / cell + 0.5 * (j % 2), i = x.floor();
    final dx = x - i - 0.5 - 0.3 * (_hash(i, j) - 0.5);
    final dy = y - j - 0.5 - 0.3 * (_hash(j, i + 9) - 0.5);
    final d = math.sqrt(dx * dx * (0.8 + 0.5 * _hash(i + 4, j)) + dy * dy);
    final gap = math.sin(math.atan2(dy, dx) * 2 + 7 * _hash(i + 3, j)) > 0.6;
    if (d > 0.2 && d < 0.42 && !gap) return ink;
    return d <= 0.2 ? _mix(ground, ink, 0.4) : ground;
  }

  // Sprigs: a round fruit or an open flower, two leaves (our own).
  _Rgb _posies(
    double u,
    double v,
    _Rgb ground,
    _Rgb print, {
    required bool berries,
  }) {
    const cell = 0.034, leaf = (0.33, 0.55, 0.27);
    var c = ground;
    final ci = (u / cell).floor(), cj = (v / cell).floor();
    for (var i = ci - 1; i <= ci + 1; i++) {
      for (var j = cj - 1; j <= cj + 1; j++) {
        final a = _hash(i, j) * 2 * math.pi, big = 0.8 + 0.4 * _hash(j, i);
        final x0 = (i + 0.5 + 0.4 * (_hash(i + 7, j) - 0.5)) * cell;
        final y0 = (j + 0.5 + 0.4 * (_hash(i, j + 7) - 0.5)) * cell;
        final x = (u - x0) / (0.0095 * big), y = (v - y0) / (0.0095 * big);
        final r = math.sqrt(x * x + y * y);
        for (final t in [a, a + 2.1]) {
          final d = _seg(x, y, 0, 0, 1.7 * math.cos(t), 1.7 * math.sin(t));
          if (r > 0.8 && d < 0.42) c = leaf;
        }
        if (berries) {
          if (r < 1) {
            final shine = rBell(x + 0.35, 0.3) * rBell(y - 0.4, 0.3);
            c = _mix(print, (1, 1, 1), 0.55 * shine);
          }
        } else {
          final edge = 0.85 + 0.3 * math.cos(math.atan2(y, x) * 5 + a);
          if (r < edge) c = r < 0.32 ? (0.96, 0.78, 0.3) : print;
        }
      }
    }
    return c;
  }

  // A trim [d] metres in from an edge (null: past it).
  _Rgb? _edging(
    LowEdge e,
    double d,
    double u,
    _Rgb cloth,
    _Rgb trim,
    double l,
  ) {
    switch (e) {
      case LowEdge.plain:
        return null;
      case LowEdge.bound:
        return d < 0.0065 ? _mul(trim, 0.1 + 0.92 * l) : null;
      case LowEdge.lace:
        if (d > 0.017) return null;
        // (Scallops, an eyelet in each.)
        final t = (u / 0.015) % 1.0 - 0.5;
        final hole = math.sqrt(t * t * 1.4 + math.pow((d - 0.0095) / 0.012, 2));
        final on =
            1 -
            0.55 * rSmooth(0.32, 0.18, hole) -
            0.3 * rSmooth(0.013, 0.016, d);
        return _mul(
          _mix(_mul(trim, 0.6), _mix(trim, (1, 1, 1), 0.12), on),
          0.1 + 0.92 * l,
        );
    }
  }

  static double _scallop(LowEdge e, double u) =>
      e == LowEdge.lace ? 0.0045 * math.cos(u * math.pi / 0.015).abs() : 0;

  // ------------------------------------------------ below

  // Where the leg opening is, at [ax] out from the middle; how much of it
  // is the front's ([fore]).
  // Where her legs part: lower than the bare figure's under a shirt that
  // hangs over the hips, and the pair goes down with it.
  double get _fork => m.overHips ? m.crotchTop : f.crotchY - 0.014;

  double _opening(LowUnder w, double ax, double fore) {
    final yc = _fork;
    if (w.leg case final leg?) return yc - leg * s;
    final half = m.form.trunkOutline(90, f.hipsY - 0.07).$1;
    final t = (ax / half).clamp(0.0, 1.0);
    const inner = 0.2;
    final k = ((t - inner) / (1 - inner)).clamp(0.0, 1.0);
    final side = f.hipsY + w.side * s;
    double run(double from, double q) =>
        yc -
        from * s +
        (side - yc + from * s) *
            (math.pow(k + 0.02, q) - math.pow(0.02, q)) /
            (math.pow(1.02, q) - math.pow(0.02, q));
    final y =
        run(0.03, w.back) + (run(0.012, w.front) - run(0.03, w.back)) * fore;
    // (Between the legs it goes right round.)
    return y - 0.012 * s * rSmooth(inner * 1.25, inner * 0.2, t);
  }

  // The pair [w] there, or null where the skin is bare; [l] the light.
  // Second: how close outside its edge, for its shade on the skin; on it,
  // how far inside.
  // How high the pair goes: one that would end about at a skirt's waist
  // ends a little lower, so its edge does not peep out over it.
  double _high(LowUnder w) {
    final cut = m.wear.skirt?.cut;
    if (cut is! LowBottomCut) return w.high;
    final waist = cut.skirt!.rise - 0.004 / s;
    return (w.high - waist).abs() < 0.015 ? waist - 0.015 : w.high;
  }

  (_Rgb?, double) _pair(LowUnder w, _At p, double l) {
    final cloth = own(PartSlot.underpants, ColorChannel.underpants);
    final has = m.wear.at(PartSlot.underpants)!.own;
    _Rgb or(String ch) =>
        has.containsKey(ch) ? own(PartSlot.underpants, ch) : cloth;
    final trim = or(ColorChannel.underpantsTrim);
    final print = or(ColorChannel.underpantsPrint);
    final ax = p.x.abs(), u = _TrouserPaint._across(p);
    final fore = rSmooth(-0.035, 0.035, p.z);
    final line = _opening(w, ax, fore);
    final slope = (_opening(w, ax + 0.004, fore) - line) / 0.004;
    final up =
        (p.y - line) / math.sqrt(1 + slope * slope) -
        _scallop(w.edge, u) * rSmooth(0.02, 0.04, ax);
    final half = m.form.trunkOutline(90, f.hipsY).$1;
    final top =
        f.hipsY +
        _high(w) * s +
        0.006 * (1 - fore) -
        w.dip *
            s *
            fore *
            (w.curved
                ? 1 - math.pow((ax / half).clamp(0.0, 1.0), 2.0)
                : math.pow(1 - (ax / half).clamp(0.0, 1.0), 1.3));
    final down = top - p.y - _scallop(w.waist, u);
    if (up < 0 || down < 0) return (null, math.max(-up, -down));
    final inside = math.min(up, down);

    // Seams and the folds of cloth pulled round a body.
    final yc = _fork;
    if (w.fly && fore > 0.5) {
      // Two seams from the waistband, bowed out and in again to meet low.
      final y = (p.y - yc - 0.012 * s) / (top - w.band - yc - 0.012 * s);
      if (y > 0) {
        final bow = 0.036 * s * math.pow(y.clamp(0.0, 1.0), 0.55);
        l += _Ps2Painter.crease((ax - bow).abs(), 0.003, 0.15);
      }
    }
    if (!f.female) {
      // (His sit fuller in front.)
      l +=
          fore *
          (0.07 * rBell(ax, 0.034) * rBell(p.y - yc - 0.04 * s, 0.034 * s) -
              0.1 * rBell(ax, 0.036) * rBell(p.y - yc - 0.002 * s, 0.014 * s));
    }
    // (Soft folds in front, from the crease of the thigh.)
    l +=
        0.05 *
        fore *
        (_fbm(ax * 16 - (p.y - yc) * 13, (p.y - yc) * 22 + ax * 14) - 0.5) *
        rBell(p.y - yc - 0.03 * s, 0.05 * s);
    if (w.waist != LowEdge.lace) {
      l += _Ps2Painter.crease((down - w.band).abs(), 0.003, 0.16);
    }
    // (Its trim follows the thigh and goes under with it: none across the
    // bottom, where the cloth turns in between the legs.)
    final under = w.leg == null
        ? rSmooth(0.034 * s, 0.022 * s, ax) *
              rSmooth(0.03 * s, 0.012 * s, p.y - yc)
        : 0.0;
    if (w.edge == LowEdge.plain) {
      l += _Ps2Painter.crease((up - 0.008).abs(), 0.0028, 0.13) * (1 - under);
    }

    if (w.bow && fore > 0.5) {
      final x = ax / 0.013, y = (down - 0.012) / 0.0075;
      if (x < 1 && y.abs() < 0.3 + 0.7 * x) {
        return (_mul(_mix(trim, (1, 1, 1), 0.18), 0.75 + 0.3 * x), inside);
      }
    }
    if (down < w.band) {
      final edge = math.min(down, w.band - down);
      final rib = 0.04 * math.sin(down * 2 * math.pi / 0.009);
      return (_mul(trim, l * (0.98 + rib) - (edge < 0.003 ? 0.1 : 0)), inside);
    }
    final a = _edging(w.waist, down, u, cloth, trim, l);
    if (a != null) return (a, inside);
    l -= 0.1 * under * rSmooth(0.02 * s, -0.012 * s, p.y - yc);
    final b = _edging(w.edge, up + 0.02 * under, u, cloth, trim, l);
    if (b != null) return (b, inside);
    if (w.sides && ax > 0.066 * s && fore > 0.4) {
      final seam = rSmooth(0.004, 0.0, ax - 0.066 * s);
      return (_mul(_lace(u, p.y, trim), 0.08 + 0.93 * l - 0.16 * seam), inside);
    }
    return (_stuff(w.stuff, p, cloth, trim, print, l), inside);
  }

  // Skin or the pair on it.
  _Rgb _wearing(LowUnder w, _At p, double l) {
    if (_clearShorts(p) case final shorts?) return shorts;
    // (No cloth is darker than her skin beside it is ever painted, and
    // between the legs, facing down, it is only in a soft shade: the seat's
    // deep shades add up there to a black patch under a raised thigh.)
    final (c, off) = _pair(
      w,
      p,
      f.female ? math.max(l, 0.55 + 0.21 * rSmooth(-0.2, -0.7, p.ny)) : l,
    );
    _Rgb skin(double off) => skinLit(
      l + skinOver(p) - _skinMarks(p) - 0.13 * rSmooth(0.007, 0.0, off),
    );
    if (c == null) return skin(off);
    // (Its edge soft on the skin, not a stair of the picture's squares.)
    final t = w.curved ? rSmooth(0.0, 0.0045, off) : 1.0;
    return t < 1 ? _mix(skin(0), c, t) : c;
  }

  _Rgb underHips(LowUnder w, _At p) => _wearing(w, p, bareLight(p));

  _Rgb underLeg(LowUnder w, _At p) {
    final psi = p.col % 360, kn = f.kneeY;
    final own = 1 - atCrotch(p.y);
    final front = rBell(psi > 180 ? psi - 360 : psi, 45);
    var l = 0.05 * front * rBell(p.y - kn - 0.004, 0.03);
    l -= 0.07 * front * rBell(p.y - kn + 0.045, 0.018);
    l -= 0.07 * rBell(psi - 180, 40) * rBell(p.y - kn, 0.04);
    l += 0.04 * front * rBell(p.y - kn * 0.55, 0.13);
    l += 0.03 * front * rBell(p.y - kn - 0.2 * s, 0.12);
    l -= 0.09 * rBell(psi - 270, 45);
    // (The cloth's own; bare skin's is `_legForm`.)
    if (_pair(w, p, 1).$1 == null) l = 0;
    return _wearing(w, p, _Ps2Painter.lit(p) + l * own + seatLight(p));
  }

  // ------------------------------------------------ the bare trunk

  // The marks on bare skin alone (cloth over them lies smooth): the
  // navel, the dimples low on the back.
  double _skinMarks(_At p) {
    if (p.sheet.name != 'trunk') return 0;
    final ax = p.x.abs(), hp = f.hipsY, ny = hp + 0.056 * s;
    if (p.nz <= 0) {
      return 0.06 * rBell(ax - 0.035, 0.012) * rBell(p.y - (hp + 0.01), 0.014);
    }
    final d = math.sqrt(
      ax * ax / (0.0045 * 0.0045) + (p.y - ny) * (p.y - ny) / (0.0085 * 0.0085),
    );
    return 0.26 * (1 - rSmooth(0.4, 1.5, d));
  }

  // The light on a bare trunk, from the collarbones to the thighs.
  double bareLight(_At p) {
    final nk = f.neckY, ch = f.chestY, hp = f.hipsY;
    final ax = p.x.abs();
    final front = p.nz > 0;
    var l = _Ps2Painter.lit(p);
    if (p.row < 1) return l;
    final wide = m.form.trunkOutline(90, p.y).$1;
    if (front) {
      l += _Ps2Painter.crease(
        _seg(ax, p.y, 0.02, nk - 0.032, 0.12, nk - 0.012),
        0.006,
        0.07,
      );
      l -= 0.07 * rBell(ax, 0.014) * rBell(p.y - (nk - 0.03), 0.014);
      final ny = hp + 0.056 * s;
      l += 0.055 * rBell(ax / wide, 0.62) * rSmooth(ch, ch - 0.06, p.y);
      final above =
          rSmooth(ny + 0.012, ny + 0.05, p.y) * rSmooth(ch, ch - 0.05, p.y);
      final fit = f.female ? 1.0 : 1.7;
      l -= 0.03 * fit * rBell(ax, 0.011) * above;
      l -= 0.022 * fit * rBell(ax - 0.62 * wide, 0.022) * above;
      l += 0.045 * rBell(ax, 0.05) * rBell(p.y - (ny - 0.026), 0.024);
      if (f.female) {
        // The shade of the valley between the two and under each.
        final dy = p.y - ch;
        l -= 0.1 * rBell(ax, 0.013 * s) * rBell(dy - 0.012 * s, 0.045 * s);
        l -=
            0.1 *
            rBell(ax - 0.073 * s, 0.045 * s) *
            rBell(dy + 0.064 * s, 0.01 * s);
      }
      if (!f.female) {
        // The chest: two broad flat plates, a soft shade under them; two
        // faint rows down the stomach.
        final under = ch - 0.03 * s + 5 * math.pow(ax - 0.072 * s, 2);
        l +=
            _Ps2Painter.crease((p.y - under).abs(), 0.0085, 0.11) *
            rSmooth(0.15 * s, 0.11 * s, ax) *
            rSmooth(0.012, 0.05, ax);
        l -= 0.06 * rBell(ax, 0.008) * rBell(p.y - ch - 0.035 * s, 0.05 * s);
        l +=
            0.05 *
            rBell(ax - 0.07 * s, 0.05 * s) *
            rBell(p.y - ch - 0.03 * s, 0.035 * s);
        for (final y in const [0.105, 0.152]) {
          l -=
              0.035 *
              rBell(p.y - hp - y * s, 0.007) *
              rBell(ax - 0.034 * s, 0.02 * s);
        }
      }
    } else {
      l -= 0.09 * rBell(ax, 0.009) * rSmooth(hp - 0.01, hp + 0.03, p.y);
      // The shoulder blades' lower edges.
      final d = _seg(ax, p.y, 0.045 * s, ch - 0.005, 0.11 * s, ch + 0.03 * s);
      l += _Ps2Painter.crease(d, 0.014, 0.035);
    }
    l -= 0.07 * rSmooth(0.7, 1.0, ax / wide) * rSmooth(hp - 0.04, hp, p.y);
    l += (_Ps2Painter.lit(p) - l) * atCrotch(p.y);
    l += seatLight(p);
    return l + (shoulderLight(p) - l) * _Ps2Painter.atShoulder(p);
  }

  // The trunk with no top on: a bra, if one is worn.
  _Rgb trunkBare(_At p, LowBra? bra) {
    final under = jeans._under;
    if (under == null) {
      final top = m.marks['jeans']! + 0.0;
      if (p.row >= top) return jeansHips(p, f.hipsY - 0.012, belt: true);
      if (p.row >= top - 0.5) return _mul(skinLit(skinLight(p)), 0.6);
    }
    var l = bareLight(p);
    if (under != null && p.y < f.spineY) return _wearing(under, p, l);
    l -= _skinMarks(p);
    final bare = skinOver(p);
    if (bra == null) {
      final skin = skinLit(l + bare);
      if (f.female || p.nz <= 0) return skin;
      final d = math.sqrt(
        math.pow(p.x.abs() - 0.088 * s, 2) +
            math.pow(p.y - f.chestY - 0.004 * s, 2),
      );
      return _mix(skin, _mul(skin, 0.74), 0.7 * rSmooth(0.0095, 0.005, d));
    }
    final (c, off) = _braAt(bra, p, l);
    if (c == null) {
      // (The shade it throws on the skin; in cups, the short soft line
      // between the two above the bridge.)
      final cups = bra.cup == LowCup.tshirt;
      l -= (cups ? 0.16 : 0.12) * rSmooth(cups ? 0.011 : 0.007, 0.0, off);
      if (cups && p.nz > 0 && !f.female) {
        l -=
            0.07 *
            rBell(p.x, 0.008 * s) *
            rSmooth(0.012, -0.012, (p.y - f.chestY) / s - ps2BustLift) *
            rSmooth(-0.045, -0.03, (p.y - f.chestY) / s - ps2BustLift);
      }
    } else if (bra.cup == LowCup.tshirt) {
      // (Its edge soft on the skin, not a stair of the picture's squares.)
      final t = rSmooth(0.0, 0.0045, off);
      if (t < 1) return _mix(skinLit(l - 0.16 + bare), c, t);
    }
    return c ?? skinLit(l + bare);
  }

  (_Rgb?, double) _braAt(LowBra w, _At p, double l) {
    if (w.cup == LowCup.tshirt) return _tshirtBraAt(w, p, l);
    final cloth = own(PartSlot.bra, ColorChannel.bra);
    final has = m.wear.at(PartSlot.bra)!.own;
    _Rgb or(String ch) => has.containsKey(ch) ? own(PartSlot.bra, ch) : cloth;
    final trim = or(ColorChannel.braTrim), print = or(ColorChannel.braPrint);
    // (On her the cups are where her chest is: `ps2BustLift`.)
    final ch = f.chestY + (f.female ? ps2BustLift * s : 0), sh = f.shoulderY;
    final ax = p.x.abs(), q = ax / s, u = _TrouserPaint._across(p);
    final front = p.nz > 0;
    final racer = w.cup == LowCup.racer;
    final soft = racer || w.cup == LowCup.scoop;

    // Its straps: up from the cups, over the shoulder and down to the band
    // behind (a racer's meet between the blades).
    final over = (racer ? 0.082 : 0.09) * s;
    final foot = front
        ? ((racer ? 0.082 : 0.088) * s, ch + rTab(w._top, 0.088) * s)
        : ((racer ? 0.012 : 0.068) * s, ch - (f.female ? 0.034 : 0.012) * s);
    final ds = p.y > sh + 0.012
        ? (ax - over).abs()
        : _seg(ax, p.y, foot.$1, foot.$2, over, sh + 0.012);
    final strap = w.strap / 2 * s - ds;
    final strapOn = strap > 0 && p.y > foot.$2 - 0.004;

    // The cups and the band.
    // (Hers reach down to the crease, the band as deep as it was.)
    final drop = f.female ? 0.022 * s : 0.0;
    final top = front
        ? ch + rTab(w._top, q) * s - drop * rSmooth(0.05 * s, -0.005 * s, p.z)
        : ch -
              drop +
              (soft ? 0.004 : -0.014) * s +
              (racer ? 0.05 * s * rBell(q, 0.022) : 0);
    final low = ch - drop - (soft ? 0.068 : 0.06) * s - w.band * s;
    final slope = front
        ? (rTab(w._top, q + 0.003) - rTab(w._top, q)) / 0.003
        : 0.0;
    final down =
        (top - p.y) / math.sqrt(1 + slope * slope) - _scallop(w.edge, u);
    final up = p.y - low - (soft ? 0 : _scallop(w.edge, u));
    final body = down > 0 && up > 0;
    if (!body && !strapOn) {
      return (null, math.min(math.max(-down, -up).abs(), -strap));
    }
    if (!body) {
      final c = racer || w.band == 0 ? cloth : trim;
      return (_mul(c, (l + 0.05) * (strap < 0.002 ? 0.86 : 1)), 0);
    }
    if (front) {
      // Each side round in the light from above, the shade between them
      // and under them.
      final ex = (ax - 0.072 * s) / (0.062 * s);
      // (Hers are as tall as her chest is.)
      final tall = f.female ? 0.069 : 0.058;
      final ey = (p.y - (ch + (f.female ? -0.009 * s : 0.002))) / (tall * s);
      final r = math.sqrt(ex * ex + ey * ey);
      final k = f.female ? 1.0 : 0.35;
      l +=
          (f.female ? 0.16 : 0.11) *
          k *
          rBell(math.sqrt(ex * ex * 1.1 + (ey - 0.4) * (ey - 0.4)), 0.8);
      l -= 0.17 * k * rBell(ax, 0.02 * s) * rBell(ey, 0.9);
      if (ey < 0) {
        // (Fading out to the side, where the band runs round flat.)
        final side = rSmooth(0.85, 0.35, ex);
        l -= 0.2 * k * side * rBell(r - 1.05, 0.28) * rSmooth(-0.2, -0.7, ey);
        if (w.wire) {
          l +=
              _Ps2Painter.crease((r - 0.93).abs() * tall, 0.0032, 0.2) *
              (0.25 + 0.75 * side);
        }
      }
      if (w.cup == LowCup.full && w.stuff == LowStuff.lace) {
        // (The cup's own seam: lace over smooth.)
        final seam = p.y - ch - 0.004 * s - 0.1 * (ax - 0.068 * s);
        l += _Ps2Painter.crease(seam.abs(), 0.003, 0.14);
        if (seam < 0) {
          final e = _edging(w.edge, down, u, cloth, trim, l);
          return (e ?? _stuff(LowStuff.smooth, p, cloth, trim, print, l), 0);
        }
      }
      if (w.bow) {
        final x = ax / 0.01, y = (p.y - ch + 0.03 * s) / 0.0065;
        if (x < 1 && y.abs() < 0.3 + 0.7 * x) {
          return (_mul(_mix(trim, (1, 1, 1), 0.18), 0.75 + 0.3 * x), 0);
        }
      }
    } else if (!soft) {
      // The hooks.
      l += _Ps2Painter.crease((ax - 0.012).abs(), 0.0025, 0.14);
    }
    if (up < w.band * s) {
      final edge = math.min(up, w.band * s - up);
      return (_mul(trim, l * (edge < 0.003 ? 0.86 : 1)), 0);
    }
    final e = _edging(
      w.edge,
      math.min(down, soft ? down : up),
      u,
      cloth,
      trim,
      l,
    );
    if (e != null) return (e, 0);
    if (w.edge == LowEdge.plain) {
      l += _Ps2Painter.crease((math.min(down, up) - 0.007).abs(), 0.0026, 0.1);
    }
    return (_stuff(w.stuff, p, cloth, trim, print, l), 0);
  }
}
