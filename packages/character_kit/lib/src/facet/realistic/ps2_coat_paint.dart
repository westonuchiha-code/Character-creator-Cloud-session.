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
  });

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

  // What is seen between its two sides, [into] the opening.
  _Rgb _coatOpen(LowTopLook w, _At p, double into) {
    final inner = w.over!, ax = p.x.abs();
    final ch = f.chestY;
    // (The jacket's shade on it.)
    final shade = 0.05 + 0.3 * rSmooth(0.026 * s, 0, into);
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
      return _mul(_behindFringe(p), 1 - shade - near);
    }
    var c = _topColour(ColorChannel.under);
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
    if (has(LowTopSewn.labCoat)) return _labCoat(w, p, c, l);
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
    final gap = _coatGap(p) / s, d = x - gap;
    // Where the two sides cross, and the over one's edge from there: out to
    // his right and straight down.
    const low = -0.055, edge = 0.058;
    final to = -p.x / s;
    if (v < low) {
      final at = edge * rSmooth(low, low - 0.05, v);
      final e = to - at;
      l += line(e, 0.3);
      l -= 0.16 * rSmooth(0.016, 0, e) * (e > 0 ? 1 : 0);
      l += 0.05 * rBell(e + 0.006, 0.004);
    }
    // Two rows of buttons, the top pair wider apart and only for show.
    for (final (bx, by) in const [
      (0.072, low - 0.012),
      (0.05, low - 0.077),
      (0.05, low - 0.142),
    ]) {
      final r = math.sqrt(math.pow(x - bx, 2) + math.pow(v - by, 2));
      if (r < 0.0085) {
        return (_topColour(ColorChannel.trim), 1.12 - 32 * r);
      }
      if (r < 0.012) l -= 0.18;
    }
    // The lapels: from where it closes up to a peak on the chest, the
    // collar's end over it.
    final lapel = _poly(
      const [
        0,
        low,
        0.066,
        0.02,
        0.122,
        0.093,
        0.088,
        0.088,
        0.082,
        0.19,
        0,
        0.19, //
      ],
      x,
      v,
    );
    final collar = _poly(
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

  // A lab coat's front and back, down to where its tails hang on.
  // (Its buttons are at the same heights on both: [_labButtons].)
  static const _labLow = -0.02, _labEdge = 0.02, _labStep = 0.098;

  (_Rgb, double) _labCoat(LowTopLook w, _At p, _Rgb c, double l) {
    final v = (p.y - _upTo(0)) / s, ax = p.x.abs(), x = ax / s;
    double line(double d, [double deep = 0.18]) =>
        _Ps2Painter.crease(d.abs() * s, 0.0026, deep);
    if (p.nz <= 0) {
      // (The seam down its back; the half belt, a button at each end.)
      final belt = (f.spineY - 0.035 * s - _upTo(0)) / s;
      final d = _box(x, v, 0, belt, 0.088, 0.019);
      if (d < 0) {
        final r = math.sqrt(math.pow(x - 0.074, 2) + math.pow(v - belt, 2));
        if (r < 0.0085) return (_topColour(ColorChannel.trim), 1.12 - 32 * r);
        if (r < 0.012) l -= 0.16;
        return (c, l + 0.05 + line(d + 0.005, 0.12));
      }
      l -= 0.24 * rSmooth(0.013, 0, d) * (v < belt ? 1 : 0.4);
      return (c, l + line(x, 0.16));
    }
    final gap = _coatGap(p) / s, d = x - gap;
    // One front laid over the other, from where it closes down.
    if (v < _labLow) {
      final at = _labEdge * rSmooth(_labLow, _labLow - 0.03, v);
      l += _labFront(-p.x / s - at);
      if (_labButton(p.x / s, v) case final r?) {
        if (r < 0.0085) return (_topColour(ColorChannel.trim), 1.12 - 32 * r);
        l -= 0.16;
      }
    }
    // The collar and the lapels, notched.
    final lapel = _poly(
      const [
        0, _labLow, 0.05, 0.035, 0.1, 0.098, 0.082, 0.108, 0.082, 0.19, //
        0, 0.19,
      ],
      x,
      v,
    );
    final collar = _poly(
      const [0.076, 0.112, 0.112, 0.118, 0.104, 0.19, 0, 0.19, 0, 0.14],
      x,
      v,
    );
    if (lapel < 0 || collar < 0) {
      final near = math.min(lapel, collar);
      l += 0.1 + 0.16 * rBell(near + 0.0035, 0.0022);
      l += line(math.min(collar.abs(), 1), 0.26) * (lapel < 0 ? 1 : 0);
      l += 0.07 * rBell(d - 0.012, 0.01) - 0.1 * rSmooth(0.006, 0, d);
      return (_topColour(w.ring ?? ColorChannel.top), l);
    }
    l -= 0.3 * rSmooth(0.016, 0, math.min(lapel, collar));
    // The pocket on her left chest: a band along its top, square corners.
    if (p.x > 0) {
      final box = _box(x, v, 0.094, -0.012, 0.034, 0.04);
      if (box < 0) {
        l += 0.03 + line(v - 0.014, 0.16);
        l += line(box + 0.005, 0.08);
      } else {
        l -= 0.24 * rSmooth(0.009, 0, box);
      }
    }
    return (c, l);
  }

  // The light by the edge of the front laid over, [e] out from it.
  double _labFront(double e) =>
      _Ps2Painter.crease(e.abs() * s, 0.0026, 0.3) -
      0.15 * rSmooth(0.016, 0, e) * (e > 0 ? 1 : 0) +
      _Ps2Painter.crease((e + 0.036).abs() * s, 0.0022, 0.08);

  // How far a place is from the button nearest it, if by one (a size [s]).
  double? _labButton(double x, double v) {
    final t = (_labLow - 0.012 - v) / _labStep;
    if (t < -0.2) return null;
    final by = _labLow - 0.012 - t.roundToDouble() * _labStep;
    final r = math.sqrt(x * x + (v - by) * (v - by));
    return r < 0.012 ? r : null;
  }

  /// A coat's tails, laid out flat: one edge of the front at each end, the
  /// middle of the back in the middle; the lining under it.
  _Rgb tailsAt(LowSkirtBody tails, double tx, double ty) {
    final w = (m.wear.top.paint as LowTopPaint).look!;
    final (:u, :v, :d, x: _, :round, :lining) = _place(tails, tx, ty);
    final a = u * 2 * math.pi; // (0 the front, half way round the back)
    final from = u < 0.5 ? u : u - 1;
    // Metres round it from the middle of the front, her left more than 0.
    final x = from * round, ax = x.abs();
    final top = tails.strips.first.first.at.first.y, y = top - d;
    final up = (y - f.chestY) / s;
    // (As the figure's own light on its trunk: [_Ps2Painter.lit].)
    var l = 0.85 + 0.12 * math.cos(a).abs() - 0.08 * math.sin(a).abs();
    var c = _topColour(ColorChannel.top);
    if (lining) return _mul(c, 0.5 + 0.16 * v);
    double line(double d, [double deep = 0.18]) =>
        _Ps2Painter.crease(d.abs(), 0.0026, deep);
    // Long soft folds, from nothing at the hips.
    final soft =
        math.sin(a * 5 + 0.6) +
        0.6 * math.sin(a * 9 + 2 + 2 * _noise(u * 9, 1));
    l += 0.05 * w.folds * soft * (0.15 + 0.85 * v);
    l += 0.08 * (_fbm(x * 10 + 9, y * 2.6) - 0.5);
    final low = tails.deep - d;
    l += line(low - 0.022 * s, 0.14);
    l -= 0.12 * rSmooth(0.004, 0, low);
    // The edge laid over, its buttons to half way down the tails.
    final back = 0.5 * round - ax;
    if (ax < 0.06 * s) {
      // (The edge of the one on top is where the tails part.)
      if (x > 0) {
        l += line(ax - 0.036 * s, 0.09);
        if (v < 0.5) {
          // (On the middle line: the edge goes that far past it.)
          final mid = lowCoatLapped / (2 * math.pi) * round;
          final r = _labButton((x - mid) / s, up);
          if (r != null && r < 0.0085) {
            return _mul(_topColour(ColorChannel.trim), 1.12 - 32 * r);
          }
          if (r != null) l -= 0.16;
        }
      }
      l -= 0.14 * rSmooth(0.004, 0, ax);
    }
    // The patch pockets, a deep band along their tops.
    final px = ax / s - 0.128, py = (d / s) - 0.115;
    final box = _box(px, py, 0, 0, 0.062, 0.078);
    if (box < 0) {
      l += 0.03 + line((py + 0.05) * s, 0.16);
      l += line((box + 0.006) * s, 0.09);
      l -= 0.1 * rSmooth(0.004, 0, py + 0.078);
    } else {
      l -= 0.26 * rSmooth(0.01, 0, box) * (py > 0 ? 1 : 0.55);
    }
    // The seams at the sides; the back's, the slit it ends in.
    l += line((u - 0.5).abs() * round - 0.25 * round, 0.12);
    l += line(back, v > 0.45 ? 0.4 : 0.16);
    if (v > 0.45 && x > 0) l += 0.05 * rSmooth(0.014, 0.004, back);
    // (Its picture is finer than the figure's: the weave half as strong.)
    return _mix(_topCloth(w, c, x, y, l), _mul(c, l.clamp(0.3, 1.12)), 0.5);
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
