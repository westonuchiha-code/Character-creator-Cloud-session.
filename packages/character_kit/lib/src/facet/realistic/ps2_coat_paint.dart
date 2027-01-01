part of 'ps2_paint.dart';

// The jackets and open shirts: what is seen of the top under them, and
// what is sewn on a jacket. (Their cloth is painted as any top's.)

/// The top under a jacket, in its colour [ColorChannel.under].
class LowInner {
  const LowInner({
    this.neck = 0.122,
    this.round = 0.9,
    this.end = LowInnerEnd.hips,
    this.print = LowTopPrint.none,
    this.weave = LowTopWeave.plain,
    this.at = 0.05,
    this.laced = false,
    this.cords = false,
    this.tank = false,
    this.sleeves = 0,
    this.collar = false,
    this.bare = false,
  });

  /// Nothing under it on a man, his chest bare; on a woman this top.
  final bool bare;

  /// A shirt's, buttoned up: its collar's points, its buttons.
  final bool collar;

  /// (Seen through a clear top:) a vest with no sleeves; else how long its
  /// sleeves are (0 none, 1 the elbow, 2 the wrist).
  final bool tank;
  final double sleeves;

  /// Checked or striped, in the fourth and fifth colours, [at] so big.
  final LowTopWeave weave;
  final double at;

  /// Open at the neck and laced; a hood's two cords hanging on it.
  final bool laced, cords;

  /// How high over the chest its neckline is in the middle (metres on her
  /// figure), and how fast it climbs to the sides.
  final double neck, round;
  final LowInnerEnd end;
  final LowTopPrint print;
}

/// Where it ends: under the chest, in at the belt, or over it.
enum LowInnerEnd { chest, belt, hips }

extension _CoatPaint on _Ps2Painter {
  // Half as wide as the jacket is open at a place.
  double _coatGap(_At p) {
    final cut = m.top.shape;
    if (cut == null || cut.gap.isEmpty) return 0;
    if (openJacket) return 0.4;
    return cut.open((p.y - f.chestY) / (f.shoulderY - f.chestY) * 0.149) * s;
  }

  // The cloth of what is under it.
  _Rgb _innerInk(LowInner inner, double u, double v) {
    final c = _topColour(ColorChannel.under);
    if (inner.weave == LowTopWeave.plain) return c;
    final other = _topColour(ColorChannel.outer);
    return switch (inner.weave) {
      LowTopWeave.plaid => _flannel(
        c,
        other,
        _mix(c, other, 0.5),
        u,
        v,
        inner.at * s,
      ),
      LowTopWeave.gingham => () {
        final a = (u / (inner.at * s)) % 1.0 < 0.5;
        final b = (v / (inner.at * s)) % 1.0 < 0.5;
        return a == b ? (a ? c : other) : _mix(c, other, 0.5);
      }(),
      _ => _photoPrint(inner.weave, u, v, inner.at * s, [c, other, c, c]),
    };
  }

  // What is seen between its two sides, [into] the opening.
  _Rgb _coatOpen(LowTopLook w, _At p, double into) {
    final inner = w.over!, ax = p.x.abs();
    final ch = f.chestY;
    // (The jacket's shade on it.)
    final shade = 0.05 + 0.3 * rSmooth(0.026 * s, 0, into);
    if (inner.bare && !f.female) {
      // (Nothing under it: the jacket's lining, just inside its edge.)
      final skin = _mul(_behindFringe(p), 1 - shade);
      final lining = _mul(_topColour(ColorChannel.under), 0.8 - shade * 0.5);
      return _mix(lining, skin, rSmooth(0.009 * s, 0.014 * s, into));
    }
    final x = ax / s;
    final line = _upTo(inner.neck + inner.round * x * x * 9);
    if (p.y > line) {
      final near = rSmooth(0.01, 0, p.y - line);
      return skinLit(skinLight(p) - _skinMarks(p) - shade - 0.1 * near);
    }
    final end = switch (inner.end) {
      LowInnerEnd.chest => ch - 0.066 * s,
      LowInnerEnd.belt => f.hipsY - 0.004 + m.bottom.rise,
      LowInnerEnd.hips => f.hipsY - 0.03 * s,
    };
    if (p.y < end) {
      final near = 0.3 * rSmooth(0.02, 0, end - p.y);
      if (w.trims.contains(LowTopTrim.netHem) && p.y > end - 0.052 * s) {
        // (Straps crossing in wide diamonds, a band round their foot.)
        final v = (end - p.y) / s;
        final a = ((p.x / s + v) / 0.026) % 1.0;
        final b = ((p.x / s - v) / 0.026) % 1.0;
        final d = math.min(math.min(a, 1 - a), math.min(b, 1 - b)) * 0.026;
        if (d < 0.0032 || v > 0.043) {
          return _mul(_topColour(ColorChannel.under), 1 - shade);
        }
      }
      return _mul(_behindFringe(p), 1 - shade - near);
    }
    var c = _innerInk(inner, p.x, p.y);
    var l = _Ps2Painter.lit(p) + 0.05 - shade;
    l += 0.16 * (_fbm(p.x * 11 + 3, p.y * 4) - 0.5);
    if (f.female) {
      l += _herChest(p, 0.5);
    }
    if (inner.print != LowTopPrint.none) {
      final size = 0.052 * s;
      final ink = _topPrint(
        inner.print,
        p.x / size,
        (p.y - ch - 0.012 * s) / size,
      );
      if (ink != null) c = ink;
    }
    if (inner.laced) {
      // (A slit down from its neck, a cord crossing it.)
      final v = (line - p.y) / s;
      if (v < 0.075) {
        final cross = ((v / 0.017) % 1.0 - 0.5).abs() * 2;
        final cord = (x - 0.013 * cross).abs() < 0.0028;
        if (cord && v > 0.004) return _mul(_topColour(ColorChannel.trim), 1);
        if (x < 0.0085 * (1 - v / 0.09)) return skinLit(0.7 - shade);
        l += _Ps2Painter.crease((x - 0.019).abs() * s, 0.0022, 0.18);
      }
    }
    if (inner.collar) {
      final top = (f.neckY - _upTo(0)) / s, v = (p.y - ch) / s;
      final to = (p.y - _upTo(0)) / s;
      final wing = _poly(
        [
          0.003,
          top - 0.036,
          0.05,
          top + 0.02,
          0.062,
          top - 0.05,
          0.036,
          top - 0.084,
        ],
        x,
        to,
      );
      if (wing < 0) {
        return _mul(c, 1.04 - shade * 0.5 - 0.2 * rBell(wing + 0.0045, 0.0018));
      }
      l -= 0.22 * rSmooth(0.009, 0, wing);
      l += _Ps2Painter.crease((x - 0.009).abs() * s, 0.002, 0.12);
      final b = ((v - 0.06) / 0.05) % 1.0 - 0.5;
      if (math.sqrt(x * x + b * b * 0.0025) < 0.0042) return _mul(c, 0.72);
    }
    if (inner.cords) {
      for (final (cx, low) in const [(0.026, 0.0), (-0.026, 0.02)]) {
        final v = (p.y - ch) / s, d = (p.x / s - cx).abs();
        if (v > low && d < 0.0032) return _mul(c, 1.5);
        if (v > low - 0.012 && v <= low && d < 0.0045) return _mul(c, 0.4);
        if (v > low && d < 0.008) l -= 0.14;
      }
      final fold = (p.y - ch) / s - 0.105 + 1.4 * x;
      l += _Ps2Painter.crease(fold.abs() * s, 0.004, 0.22);
    }
    l += _Ps2Painter.crease((line - p.y - 0.011).abs(), 0.0022, 0.14);
    l += _Ps2Painter.crease((p.y - end - 0.012).abs(), 0.0022, 0.12);
    return _topCloth(const LowTopLook(), c, p.x, p.y, l);
  }

  // Its collar's own colour.
  _Rgb _coatRing(LowTopLook w, _At p) => w.sewn.contains(LowTopSewn.stripedRibs)
      ? _ribStripe(p.row / 2)
      : _topColour(w.ring!);

  // A rib [t] of the way across: two lines in it.
  _Rgb _ribStripe(double t) => _topColour(
    t > 0.24 && t < 0.42 || t > 0.58 && t < 0.76
        ? ColorChannel.accent
        : ColorChannel.trim,
  );

  // A sleeve's colour: the weave [c], or one of its own.
  _Rgb _coatSleeve(LowTopLook w, _At p, double psi, double t, _Rgb c) {
    if (w.sewn.contains(LowTopSewn.blocks)) {
      // (A broad stripe slanting down the outside.)
      final at = (psi - 90).abs() / 90;
      if (t > 0.16 + 0.5 * at && t < 0.62 + 0.5 * at && at < 0.8) {
        return _topColour(ColorChannel.trim);
      }
      return _topColour(ColorChannel.accent);
    }
    return w.sleeves == null ? c : _topColour(w.sleeves!);
  }

  // What is sewn on the jacket's body.
  (_Rgb, double) _coatSewn(LowTopLook w, _At p, _Rgb c, double l) {
    final has = w.sewn.contains;
    final front = p.nz > 0, ax = p.x.abs();
    final v = (p.y - _upTo(0)) / s, x = ax / s;
    double line(double d, [double deep = 0.18]) =>
        _Ps2Painter.crease(d.abs(), 0.0026, deep);
    if (w.sleeves != null || has(LowTopSewn.blocks)) {
      // (Its sleeves are set in on a curve, a little in from the arm's
      // joint.)
      final out = f.shoulderX + 0.022;
      final ex = math.max(0.0, out - ax) / (out - 0.128 * s);
      final ey = math.min(0.0, (p.y - f.shoulderY + 0.012) / 0.098);
      final arm = math.sqrt(ex * ex + ey * ey);
      final blocks = has(LowTopSewn.blocks);
      if (blocks && arm < 1) l = math.max(l, 0.8);
      l += line((arm - 1) * 0.05, blocks ? 0.06 : 0.12);
      if (arm < 1) return (_topColour(w.sleeves ?? ColorChannel.accent), l);
    }
    if (has(LowTopSewn.blocks)) {
      // (The shoulders' colour, down to a slanting line.)
      final yoke = v - (front ? 0.045 + 0.35 * x : 0.07);
      if (yoke > 0) c = _topColour(ColorChannel.accent);
      l += line(yoke * s, 0.14);
    }
    if (has(LowTopSewn.tailored)) return _tailored(w, p, c, l);
    if (has(LowTopSewn.trucker)) return _trucker(p, c, l);
    if (!front) {
      if (w.cloth == LowTopCloth.cotton || w.cloth == LowTopCloth.leather) {
        l += line((v - 0.085) * s, 0.14);
      }
      return (c, l);
    }
    final gap = _coatGap(p), d = ax - gap;
    if (has(LowTopSewn.zip) && gap == 0) {
      if (ax < 0.0035) return ((0.1, 0.1, 0.11), 0.9);
      l += line(ax - 0.012, 0.12);
    }
    if (gap > 0) {
      // (Its edge: turned in and sewn, its buttons down one side.)
      l += 0.08 * rSmooth(0.004, 0.0, d);
      l += line(d - 0.017 * s, 0.16);
      if (has(LowTopSewn.buttons) && p.x > 0 && v < 0.1) {
        final step = 0.07 * s;
        final t = ((_upTo(0.1) - p.y) / step) % 1.0 - 0.5;
        final r = math.pow(d - 0.0085 * s, 2) + math.pow(t * step, 2);
        if (r < 0.000022) {
          return (_topColour(ColorChannel.trim), 1);
        }
      }
      if (has(LowTopSewn.zip) && d < 0.0035) return ((0.62, 0.62, 0.66), 0.9);
    }
    if (has(LowTopSewn.lapels)) {
      // (Notched, folded back over the chest to a point.)
      final fold = _poly(
        [
          0, 0.19, 0.075, 0.175, 0.094, 0.125, 0.078, 0.118, 0.098, 0.092, //
          0.03, -0.02, 0, -0.02,
        ],
        x,
        v,
      );
      if (fold < 0) {
        c = _topColour(w.ring ?? ColorChannel.top);
        l += 0.12 + 0.35 * rBell(fold + 0.002, 0.0016);
      } else {
        l -= 0.25 * rSmooth(0.014, 0, fold);
      }
    }
    if (has(LowTopSewn.flaps)) {
      final box = _poly(
        const [0.062, 0.05, 0.122, 0.05, 0.122, -0.022, 0.062, -0.022],
        x,
        v,
      );
      final flap = _poly(
        const [
          0.06, 0.052, 0.124, 0.052, 0.124, 0.032, 0.092, 0.022, 0.06, 0.032, //
        ],
        x,
        v,
      );
      if (flap < 0) {
        l += 0.05;
      } else {
        l += line(box * s, 0.15);
        l -= 0.16 * rSmooth(0.007, 0, flap);
      }
      final bx = x - 0.092, by = v - 0.03;
      if (bx * bx + by * by < 0.000014) {
        return (_topColour(ColorChannel.trim), 1);
      }
    }
    if (has(LowTopSewn.hipPockets)) {
      final h = (f.hipsY + 0.05 * s - _upTo(0)) / s;
      final slit = _seg(x, v, 0.085, h + 0.035, 0.112, h - 0.035);
      l += line((slit - 0.007) * s, 0.16);
      l -= 0.3 * rSmooth(0.004, 0.001, slit);
    }
    if (has(LowTopSewn.patch) && p.x > 0) {
      final star = _poly(
        [
          for (var i = 0; i < 10; i++) ...[
            0.092 + (i.isEven ? 0.034 : 0.016) * math.sin(i * math.pi / 5),
            0.022 + (i.isEven ? 0.034 : 0.016) * math.cos(i * math.pi / 5),
          ],
        ],
        x,
        v,
      );
      if (star < 0.004) {
        return (
          _topColour(star < -0.003 ? ColorChannel.accent : ColorChannel.trim),
          l + 0.05,
        );
      }
      l -= 0.12 * rSmooth(0.01, 0.004, star);
    }
    return (c, l);
  }

  // A suit jacket's front and back.
  (_Rgb, double) _tailored(LowTopLook w, _At p, _Rgb c, double l) {
    final v = (p.y - _upTo(0)) / s, ax = p.x.abs(), x = ax / s;
    double line(double d, [double deep = 0.18]) =>
        _Ps2Painter.crease(d.abs() * s, 0.0026, deep);
    final hem = (_topHemY - _upTo(0)) / s;
    if (p.nz <= 0) {
      // (The seam down its back, the slit it ends in.)
      final slit = hem + 0.13;
      l += line(x, v < slit ? 0.4 : 0.16);
      if (v < slit && p.x > 0) l += 0.07 * rSmooth(0.014, 0.004, x);
      // (The seams shaping it, from the arms down.)
      l += line(x - 0.085 - 0.25 * math.max(0, v - 0.02), 0.1);
      return (c, l);
    }
    if (w.trims.contains(LowTopTrim.blazer)) return _blazerFront(w, p, c, l);
    final gap = _coatGap(p) / s, d = x - gap;
    // Where the two sides cross, and the over one's edge from there: out to
    // his right and straight down.
    const low = -0.055, edge = 0.058;
    final to = -p.x / s;
    final bare = w.over?.bare ?? false;
    if (bare) {
      // (Hanging open: its edges turned in, two buttons on the one.)
      l += 0.1 * rBell(d - 0.003, 0.003) - 0.1 * rSmooth(0.02, 0.006, d);
    } else if (v < low) {
      final at = edge * rSmooth(low, low - 0.05, v);
      final e = to - at;
      l += line(e, 0.3);
      l -= 0.16 * rSmooth(0.016, 0, e) * (e > 0 ? 1 : 0);
      l += 0.05 * rBell(e + 0.006, 0.004);
    }
    // Two rows of buttons, the top pair wider apart and only for show.
    for (final (bx, by) in [
      if (!bare) ...const [
        (0.072, low - 0.012),
        (0.05, low - 0.077),
        (0.05, low - 0.142),
      ] else if (p.x > 0) ...const [(0.014, low - 0.04), (0.014, low - 0.115)],
    ]) {
      final r = math.sqrt(
        math.pow((bare ? d : x) - bx, 2) + math.pow(v - by, 2),
      );
      if (r < 0.0085) {
        return (_topColour(ColorChannel.trim), 1.12 - 32 * r);
      }
      if (r < 0.012) l -= 0.18;
    }
    // The lapels: from where it closes up to a peak on the chest, the
    // collar's end over it.
    final lapel = bare
        ? _poly(
            const [
              0, low - 0.015, 0.034, 0.03, 0.054, 0.083, 0.03, 0.091, //
              0.03, 0.19, 0, 0.19,
            ],
            d,
            v,
          )
        : _poly(
            const [
              0, low, 0.066, 0.02, 0.122, 0.093, 0.088, 0.088, //
              0.082, 0.19, 0, 0.19,
            ],
            x,
            v,
          );
    final collar = bare
        ? _poly(
            const [0.028, 0.099, 0.05, 0.108, 0.046, 0.19, 0, 0.19, 0, 0.14],
            d,
            v,
          )
        : _poly(
            const [0.083, 0.097, 0.106, 0.115, 0.1, 0.19, 0, 0.19, 0, 0.14],
            x,
            v,
          );
    if (lapel < 0 || collar < 0) {
      final near = math.min(lapel, collar);
      l += 0.15 + 0.2 * rBell(near + 0.0035, 0.0022);
      l += line(math.min(collar.abs(), 1), 0.26) * (lapel < 0 ? 1 : 0);
      // (Rolling over at its fold.)
      l += 0.09 * rBell(d - 0.012, 0.01) - 0.1 * rSmooth(0.006, 0, d);
      if (w.collar case final own?) c = _topColour(own);
    } else {
      l -= 0.3 * rSmooth(0.017, 0, math.min(lapel, collar));
      // The breast pocket, on her left: a slanting welt, the silk in it.
      if (p.x > 0) {
        final y = v - 0.018 - 0.12 * (x - 0.105);
        final silk = _poly(
          const [0.094, 0.006, 0.101, 0.03, 0.119, 0.021, 0.122, 0.006],
          x,
          y,
        );
        if (silk < 0) return (_topColour(ColorChannel.outer), l + 0.08);
        final welt = _box(x, y, 0.108, 0, 0.022, 0.006);
        if (welt < 0) l += 0.07;
        l += line(welt, 0.2);
      }
    }
    // The hips' pockets, flaps over them; the long dart up from each.
    final h = (f.hipsY - _upTo(0)) / s + 0.012;
    final y = v - h + 0.1 * (x - 0.1);
    final flap = _box(x, y, 0.108, 0, 0.036, 0.0155);
    if (flap < 0) {
      l += 0.06 + 0.08 * rBell(flap + 0.004, 0.0022);
    } else {
      l -= 0.26 * rSmooth(0.012, 0, flap) * (y < 0 ? 1 : 0.35);
    }
    if (v < 0.0 && y > 0.016) l += line(x - 0.098, 0.12);
    return (c, l);
  }

  // A denim jacket's sewing.
  (_Rgb, double) _trucker(_At p, _Rgb c, double l) {
    final v = (p.y - _upTo(0)) / s, x = p.x.abs() / s;
    final hem = (_topHemY - _upTo(0)) / s, band = hem + 0.042;
    var thread = 0.0;
    void sew(double d, {bool twice = true, double deep = 0.22}) {
      l += _Ps2Painter.crease(d.abs() * s, 0.0028, deep);
      thread = math.max(thread, rBell((d.abs() - 0.0055) * s, 0.0016));
      if (!twice) return;
      thread = math.max(thread, 0.6 * rBell((d - 0.013) * s, 0.0016));
    }

    (_Rgb, double) done() =>
        (_mix(c, _topColour(ColorChannel.accent), 0.85 * thread), l);
    // The waistband.
    sew(v - band, twice: false, deep: 0.28);
    if (v < band) {
      l -= 0.03;
      thread = math.max(thread, rBell((v - hem - 0.008) * s, 0.0016));
    }
    if (p.nz <= 0) {
      if (v > band) {
        sew(v - 0.075);
        // (Two seams in from the yoke to the band.)
        if (v < 0.075) {
          sew(x - 0.045 - 0.055 * (v - band) / (0.075 - band), twice: false);
        }
      }
      return done();
    }
    final d = x - _coatGap(p) / s;
    // Its edge, and its buttons down one side.
    l += 0.08 * rSmooth(0.004, 0.0, d);
    thread = math.max(thread, rBell((d - 0.027) * s, 0.0016));
    l += _Ps2Painter.crease((d - 0.0285).abs() * s, 0.0026, 0.14);
    if (p.x > 0) {
      final t = ((0.12 - v) / 0.068) % 1.0 - 0.5;
      final r = math.sqrt(math.pow(d - 0.0135, 2) + math.pow(t * 0.068, 2));
      if (r < 0.0066) return (_topColour(ColorChannel.trim), 1.12 - 45 * r);
      if (r < 0.01) l -= 0.18;
    }
    if (v < band) return done();
    // The yoke, level with the flaps' tops; a flap with a point to it.
    sew(v - 0.052, twice: false);
    if (v < 0.052) {
      final flap = _poly(
        const [
          0.062,
          0.052,
          0.128,
          0.052,
          0.128,
          0.024,
          0.095,
          0.01,
          0.062,
          0.024,
        ],
        x,
        v,
      );
      if (flap < 0) {
        l += 0.07;
        thread = math.max(thread, rBell((flap + 0.006) * s, 0.0016));
        final r = math.sqrt(math.pow(x - 0.095, 2) + math.pow(v - 0.021, 2));
        if (r < 0.006) return (_topColour(ColorChannel.trim), 1.12 - 45 * r);
      } else {
        l -= 0.26 * rSmooth(0.011, 0, flap);
        // Two seams from it, slanting in to the band.
        final k = (0.02 - v) / (0.02 - band);
        if (k > 0) {
          sew(x - 0.074 + 0.012 * k, twice: false);
          sew(x - 0.118 + 0.03 * k, twice: false);
        }
      }
    }
    return done();
  }

  // A sports shirt's panels, on its body and on its sleeves.
  // (A strip along the top of the shoulder and on down the sleeve.)
  double _onShoulder(_At p) => (p.z + 0.008 * s).abs() - 0.03 * s;

  (_Rgb, double) _sporty(LowTopLook w, _At p, _Rgb c, double l) {
    final second = _topColour(ColorChannel.accent);
    final deg = _Ps2Painter._wrap(p.col).abs();
    final down = ((f.chestY - p.y) / (0.4 * s)).clamp(0.0, 1.0);
    final side = (deg - 90).abs() - 17 - 12 * down;
    if (p.y < f.shoulderY - 0.06 * s) {
      if (side < 0) c = second;
      l += _Ps2Painter.crease(side.abs() * 0.0028, 0.0026, 0.16);
    } else {
      final strip = _onShoulder(p);
      if (strip < 0) c = second;
      l += _Ps2Painter.crease(strip.abs(), 0.0024, 0.12);
    }
    if (p.nz > 0) {
      final y = f.neckY - 0.05 * s - p.y;
      final wedge = p.x.abs() - 0.034 * s + 1.1 * y;
      if (wedge < 0) c = second;
      if (y > -0.02) l += _Ps2Painter.crease(wedge.abs(), 0.0024, 0.16);
    }
    return (c, l);
  }

  (_Rgb, double) _sportySleeve(_At p, double t, _Rgb c, double l) {
    final end = m.top.shape!.sleeve;
    final second = _topColour(ColorChannel.accent);
    final up = (end - t) * f.upperArm;
    if (up < 0.05 * s) {
      c = second;
    } else if (up < 0.062 * s) {
      c = _topColour(ColorChannel.top);
    } else if (up < 0.074 * s) {
      c = _topColour(ColorChannel.trim);
    } else if (p.col % 360 < 180) {
      final strip = _onShoulder(p);
      if (strip < 0) c = second;
      l += _Ps2Painter.crease(strip.abs(), 0.0024, 0.12);
    }
    l += _Ps2Painter.crease((up - 0.05 * s).abs(), 0.0026, 0.14);
    return (c, l);
  }

  // The jackets' cloths, [u] round and [v] down, [at] their size.
  _Rgb _coatWeave(LowTopWeave weave, double u, double v, double at) {
    final main = _topColour(ColorChannel.top);
    final second = _topColour(ColorChannel.accent);
    final third = _topColour(ColorChannel.trim);
    if (weave == LowTopWeave.swirl) {
      final a = _fbm(u * 26 + 5, v * 26), b = _fbm(u * 26 + 40, v * 26 + 9);
      final t = (a * 5 + b * 3) % 1.0;
      return t < 0.42
          ? main
          : t < 0.74
          ? second
          : third;
    }
    if (weave == LowTopWeave.diamonds) {
      final a = u / at, b = v / (at * 1.45);
      final i = (a + b).floor(), j = (a - b).floor();
      return switch ((i + 3 * j) % 5) {
        0 => main,
        1 => second,
        2 => third,
        3 => _topColour(ColorChannel.outer),
        _ => _mul(main, 0.45),
      };
    }
    return _flannel(main, second, third, u, v, at);
  }

  static _Rgb _flannel(
    _Rgb main,
    _Rgb second,
    _Rgb third,
    double u,
    double v,
    double at,
  ) {
    // Flannel: broad bands both ways, half of each where only one runs,
    // and thin lines between them.
    double band(double t, double mid, double w) {
      final d = (t % 1.0 - mid).abs();
      return rSmooth(w + 0.03, w - 0.03, math.min(d, 1 - d));
    }

    final a = u / at + 0.25, b = v / at;
    final broad = (band(a, 0.5, 0.17) + band(b, 0.5, 0.17)) / 2;
    final thin = math.max(band(a, 0, 0.03), band(b, 0, 0.03));
    final twill = 1 + 0.04 * math.sin((u + v) * 2 * math.pi / 0.006);
    return _mul(_mix(_mix(main, second, broad), third, thin * 0.75), twill);
  }
}
