part of 'ps2_paint.dart';

// Denim as it is on a new pair: dark and even, a soft fade down the middle
// of each thigh, every seam sharp with its two rows of lighter stitches.
//
// The hips and the legs are two pieces of the picture. Whatever is near
// where they meet is painted from the place on the figure alone
// (`_denimLight`, `_whisker`), so the cloth runs on from the one to the
// other with no line, and nothing dark marks the fork.
extension _DenimPaint on _Ps2Painter {
  // Its light there: the figure's own, the cheeks behind, and softly darker
  // cloth where the thighs face each other.
  double _denimLight(_At p) {
    var l = _Ps2Painter.lit(p) + 0.04;
    if (p.nz <= 0.12) l += 0.6 * seatLight(p);
    final under = rSmooth(m.crotchTop - 0.02, m.crotchTop - 0.16, p.y);
    final inside = -p.nx * (p.x < 0 ? -1 : 1);
    return l - 0.09 * under * rSmooth(0.1, 0.9, inside);
  }

  // The creases where the hip bends: a few short thin lines, nearly level,
  // rising a little to the outside.
  double _whisker(_At p) {
    if (p.nz <= 0) return 0;
    final x = p.x.abs() / s, y = (p.y - m.crotchTop) / s;
    var on = 0.0;
    for (final (at, from, to, rise) in const [
      (0.040, 0.075, 0.128, 0.24),
      (0.018, 0.050, 0.120, 0.20),
      (-0.006, 0.040, 0.105, 0.14),
      (-0.030, 0.050, 0.110, 0.08),
    ]) {
      final d = y - at - rise * (x - from);
      final mid = (from + to) / 2, half = (to - from) / 2;
      final here = (1 - math.pow((x - mid) / half, 2)).clamp(0.0, 1.0);
      on += here * (rBell(d, 0.003) - 0.35 * rBell(d + 0.007, 0.004));
    }
    return on * rSmooth(0.1, 0.5, p.nz);
  }

  // The cloth, [fade] rubbed (0 not, 1 nearly white) and [l] lit. [across]
  // is metres round it: the weave runs slanting over it, seen close up.
  _Rgb _denimCloth(double fade, double l, double across, double y) {
    final along = across + y, over = across - y;
    final weave =
        0.6 * (_noise(along * 330, over * 60) - 0.5) +
        0.4 * (_noise(across * 420, y * 420) - 0.5);
    final light = _mix(_cloth, (0.9, 0.95, 1), 0.6);
    final c = fade >= 0
        ? _mix(_cloth, light, math.min(1, fade))
        : _mix(_cloth, _mul(_cloth, 0.55), math.min(1, -fade));
    return _mul(c, l * (1 + 0.1 * weave));
  }

  // Stitches beside a seam, [d] metres from it: a row, or two far enough
  // apart that the picture's dots keep them two.
  static double _row(double d, [double near = 0.006]) =>
      rBell(d - near, 0.0019);
  static double _rows(double d) => math.max(_row(d), _row(d, 0.0165));

  _Rgb _threaded(_Rgb c, double on, double l) =>
      on <= 0 ? c : _mix(c, _mul(_second, l), math.min(1, 1.15 * on));

  _Rgb denimLeg(LowTrousers w, _At p) {
    final psi = p.col % 360, kn = f.kneeY;
    final a = psi > 180 ? psi - 360 : psi;
    final hem = m.marks['legHem']! + 0.0;
    if (p.row > hem) {
      if (p.row < hem + 1) return _mul(_cloth, 0.32);
      return _shin(p, rSmooth(hem + 1.6, hem + 1, p.row));
    }
    final top = m.crotchTop;
    // (How far a degree round it is.)
    final g = (0.001 + 0.0006 * rSmooth(kn - 0.05, top, p.y)) * s;
    var l = _denimLight(p);
    // One fade down the middle of the thigh, a fainter one down the shin.
    final thigh =
        rSmooth(top - 0.035 * s, top - 0.16 * s, p.y) *
        rSmooth(kn - 0.05 * s, kn + 0.1 * s, p.y);
    final shin =
        rSmooth(kn + 0.03 * s, kn - 0.08 * s, p.y) *
        rSmooth(0.08 * s, 0.24 * s, p.y);
    final down = rBell(a - 4, 38);
    var fade = down * (0.42 * thigh + 0.18 * shin) + 0.3 * _whisker(p);
    fade += 0.12 * rBell(psi - 180, 50) * thigh;
    // The knee's give, behind it.
    for (final (dy, deep) in const [(0.03, 0.06), (-0.015, 0.08)]) {
      l -=
          deep *
          rBell(p.y - kn - dy - 0.01 * math.sin(a * math.pi / 90), 0.008) *
          rBell(psi - 180, 45);
    }
    // The seam down the side: a sharp line, the cloth rising beside it.
    final side = (a - 90) * g;
    l += _Ps2Painter.crease(side.abs(), 0.0028, 0.38);
    var thread = 0.0;
    // The hem: turned up and sewn.
    if (p.row > hem - 1) {
      final edge = (hem - p.row) * _lastRow;
      l -= 0.1 * rBell(edge - 0.02, 0.003);
      thread = rBell(edge - 0.015, 0.0024);
      fade += 0.25 * rSmooth(0.006, 0, edge);
    }
    l = l.clamp(0.3, 1.14);
    return _threaded(_denimCloth(fade, l, a * g, p.y), thread, l);
  }

  _Rgb denimHips(LowTrousers w, _At p, double top) {
    final d = top - p.y, tall = top - m.crotchTop;
    final front = p.nz > 0, ax = p.x.abs();
    final deg = _Ps2Painter._wrap(p.col);
    final across = deg * 0.0027;
    var l = _denimLight(p), thread = 0.0;
    const band = 0.036;
    void seam(double x, [double deep = 0.24]) =>
        l += _Ps2Painter.crease(x.abs(), 0.0026, deep);
    void sew(double on) => thread = math.max(thread, on);

    var fade = 0.3 * _whisker(p);
    // The seam down the side.
    seam((deg.abs() - 90) * 0.0028, 0.38);
    if (front) {
      // The fly: its edge down the middle, the J sewn beside it.
      final end = 0.76 * tall, wide = 0.03;
      if (d < end) seam(p.x - 0.003, 0.2 * rSmooth(end, end - 0.02, d));
      if (d > end) seam(p.x - 0.003, 0.05);
      final bend = end - wide * 1.25;
      final x = p.x - 0.003;
      if (x > -0.004) {
        final j = d < bend
            ? x - wide
            : (math.sqrt(x * x + math.pow((d - bend) / 1.25, 2)) - wide);
        sew(_row(-j, 0));
      }
      // The pockets: a flat curve from the band out to the side seam.
      final px = pocketOut(p), py = d - band;
      if (px > 0) {
        final e = (pocketRound(px, py) - 1) * 0.072;
        seam(e, 0.3);
        if (e < 0) l -= 0.07 * rSmooth(-0.02, 0, e);
        sew(_rows(e));
      }
    } else {
      // The yoke, the seam down the back, the pockets on the cheeks.
      final yoke = d - band - 0.018 - 0.03 * (1 - ax / 0.16).clamp(0.0, 1.0);
      seam(yoke, 0.2);
      final low = rSmooth(tall, tall - 0.03, d);
      seam(p.x, 0.16 * low);
      if (d < tall - 0.03) sew(_row(p.x));
      final x = ax - 0.08;
      final y =
          d - (m.overHips ? 0.085 : 0.052) - m.bottom.rise * 0.6 - 0.1 * x;
      final pk = _poly(
        const [-0.046, 0, 0.046, 0, 0.042, 0.056, 0, 0.07, -0.042, 0.056],
        x,
        y,
      );
      if (pk > 0) {
        sew(_row(yoke));
      } else {
        l += 0.03;
        thread = 0;
        sew(_row(-pk));
      }
      seam(pk, 0.22);
    }
    if (d < band) {
      // The waistband: its own strip of cloth, sewn along both edges.
      l = _denimLight(p) + 0.05;
      l -= 0.12 * rSmooth(band - 0.004, band, d) + 0.1 * rSmooth(0.004, 0, d);
      fade = 0.06;
      thread = math.max(
        rBell(d - 0.007, 0.002),
        rBell(d - band + 0.007, 0.002),
      );
      if (front) seam(p.x - 0.022, 0.2);
    } else {
      l -= 0.16 * rBell(d - band - 0.001, 0.004);
    }
    // The belt loops, a little past the band.
    if (d < band + 0.006) {
      final loop = math.min(
        (ax - (front ? 0.072 : 0.064) * s).abs(),
        (deg.abs() - 90).abs() * 0.0027,
      );
      if (loop < 0.0062) {
        l = _denimLight(p) + 0.1;
        fade = 0.12;
        thread = 0;
      } else if (loop < 0.0105) {
        l -= 0.22;
        thread *= 0.3;
      }
    }
    l = l.clamp(0.3, 1.14);
    final c = _threaded(_denimCloth(fade, l, across, p.y), thread, l);
    if (front && !m.beltWorn) {
      final r = math.sqrt(p.x * p.x + math.pow(d - band / 2, 2));
      if (r < 0.0082) {
        return _mul(_third, 1.15 - 45 * r + 16 * (band / 2 - d));
      }
      if (r < 0.0115) return _mul(c, 0.6);
    }
    return c;
  }
}
