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

  // The crisp cloth in its yarns (finer denim), the pull under the seat
  // in it.
  _Rgb _fineCrisp(_At p, double fade, double l) {
    _fineHere = true;
    final (wl, wf) = fineWear(p, whiskers: false);
    final (yf, yl) = fineYarn(p);
    final k = fade + _FineDenim._yarnOn(_cloth) * (0.6 * yf + wf);
    final light = _mix(_cloth, (0.9, 0.95, 1), 0.6);
    final c = k >= 0
        ? _mix(_cloth, light, math.min(1, k))
        : _mix(_cloth, _mul(_cloth, 0.55), math.min(1, -k));
    return _mul(c, (l + wl) * (1 + yl));
  }

  _Rgb denimLeg(LowTrousers w, _At p) {
    final psi = p.col % 360, kn = f.kneeY;
    final fine = fineOf(w);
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
    if (fine) {
      // The cloth rubbed pale beside the seams, the knee's cap and folds.
      final (dl, df) = fineLegSeams(p, g: g, knee: 0.5);
      l += dl;
      fade += 0.7 * df;
    }
    // The hem: turned up and sewn.
    if (p.row > hem - 1) {
      final edge = (hem - p.row) * _lastRow;
      if (fine) {
        final (dl, df, sewn) = fineHem(p, edge);
        l += dl;
        fade += 0.7 * df;
        thread = sewn;
      } else {
        l -= 0.1 * rBell(edge - 0.02, 0.003);
        thread = rBell(edge - 0.015, 0.0024);
        fade += 0.25 * rSmooth(0.006, 0, edge);
      }
    }
    l = l.clamp(0.3, 1.14);
    final c = fine ? _fineCrisp(p, fade, l) : _denimCloth(fade, l, a * g, p.y);
    return _threaded(c, thread, l);
  }

  _Rgb denimHips(LowTrousers w, _At p, double top) {
    final fine = fineOf(w);
    final pucker = fine ? 0.5 + _noise(p.y * 85, 5) : 0.0;
    _Rgb? metal;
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
    if (fine) {
      fade +=
          0.12 *
          rBell((deg.abs() - 90).abs() * 0.0028 - 0.0085, 0.0036) *
          pucker;
    }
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
        if (fine) {
          // (Rubbed pale between its rows; a rivet where it meets the
          // band.)
          fade += 0.1 * rBell(e - 0.011, 0.005) * pucker;
          final dx = px - 0.0745, dy = py - 0.004;
          if (math.sqrt(dx * dx + dy * dy) < 0.0045) {
            metal = _mul(_third, 0.7 + 0.5 * l - 30 * dy);
          }
        }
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
        if (fine) {
          fade += 0.09 * rBell(yoke - 0.011, 0.005) * pucker;
          l -= 0.08 * rBell(pk - 0.003, 0.0042) * rSmooth(-0.004, 0.03, y);
        }
      } else {
        l += 0.03;
        thread = 0;
        sew(_row(-pk));
        if (fine) {
          // (Its top turned down and sewn again; its corners rubbed.)
          sew(0.85 * _row(y, 0.0165) * rSmooth(-0.003, -0.006, pk));
          for (final (cx, cy) in const [
            (0.0, 0.07),
            (0.042, 0.056),
            (-0.042, 0.056),
            (0.046, 0.0),
            (-0.046, 0.0),
          ]) {
            fade += 0.09 * rBell2(x - cx, y - cy, 0.009, 0.009);
          }
        }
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
      // (Tacked down at each end.)
      if (fine && loop < 0.0062) {
        l -= 0.2 * math.max(rBell(d - 0.003, 0.0026), rBell(d - band, 0.0026));
      }
    }
    l = l.clamp(0.3, 1.14);
    if (metal case final rivet?) {
      _fineHere = true;
      return rivet;
    }
    final c = _threaded(
      fine ? _fineCrisp(p, fade, l) : _denimCloth(fade, l, across, p.y),
      thread,
      l,
    );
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

// Finer denim (`LowBottomPaint.fine`, where the design chooses it): the
// same cloth in the same light and shade as `leg` and `jeansHips` paint
// it, with what a pair of jeans
// has when it is looked at closely painted into it: the yarn's streaks,
// seams sewn in thread, pockets that lie on the cloth, creases where it
// pulls and paler cloth where it rubs. Nothing here makes its own light:
// every crease and edge is a little added to the figure's.
//
// A texel is three to four millimetres of cloth, so a row of stitches is
// one texel's line and two rows stand a good centimetre apart.
extension _FineDenim on _Ps2Painter {
  bool get fineDenim => m.wear.finer && jeans.fine;

  // The thread: a worn tan, some of the cloth's own colour in it (more on
  // a dark cloth, where a pale thread would be all that is seen from far).
  static const _tan = (0.74, 0.47, 0.2);
  _Rgb get _fineThread => _mix(_tan, denim, 0.34 - 0.2 * _yarnOn(denim));

  // A [LowTrousers] pair's: its own stitching colour where it has one.
  _Rgb fineInk(LowTrousers w) =>
      w.stitch ? _second : _mix(_tan, _cloth, 0.34 - 0.2 * _yarnOn(_cloth));

  // Whether a [LowTrousers] pair is painted finer now.
  bool fineOf(LowTrousers w) =>
      fineDenim && w.cloth == LowCloth.denim && !onSkirt;

  // How much the yarns show on a cloth of the colour [c]: less on a dark
  // one, where every pale yarn would stand out.
  static double _yarnOn(_Rgb c) =>
      0.35 + 0.65 * rSmooth(0.1, 0.42, 0.3 * c.$1 + 0.59 * c.$2 + 0.11 * c.$3);

  // The weave at a place: yarns down it and across it, each a short
  // length a little paler or darker than the next, a few long ones, and
  // the twill's slant. What it adds to the fade, and to the light (times).
  // (Seen from in front the yarns are spaced across the figure, from the
  // side along it: the same on every piece of the picture.)
  (double, double) fineYarn(_At p) {
    final wx = p.nz * p.nz, wz = p.nx * p.nx, sum = wx + wz + 1e-6;
    double yarn(double across, double down, double off) =>
        (wx * _noise(p.x * across + off, p.y * down) +
                wz * _noise(p.z * across + off + 31, p.y * down)) /
            sum -
        0.5;
    final warp = yarn(300, 52, 0), weft = yarn(64, 300, 17);
    final long = yarn(110, 9, 11);
    final twill =
        (wx * _noise((p.x + p.y) * 270 + 3, (p.x - p.y) * 80) +
                wz * _noise((p.z + p.y) * 270 + 41, (p.z - p.y) * 80)) /
            sum -
        0.5;
    return (
      0.075 * warp + 0.06 * weft + 0.04 * long,
      0.05 * twill + 0.03 * warp + 0.025 * weft,
    );
  }

  // A line of pale, rubbed cloth with its shade beside it, [d] from it
  // (the shade on the side where [d] is over 0).
  static (double, double) _rubbed(double d, double on, [double w = 0.0036]) =>
      (-0.3 * on * rBell(d - 1.7 * w, 1.3 * w), on * rBell(d, w));

  // Creases that are where they are on the figure (so they run on from
  // the hips' piece of the picture to the legs' with no line): the
  // whiskers out from the fork in front, the pull under the seat behind.
  // What they add to the light and to the fade.
  (double, double) fineWear(_At p, {bool whiskers = true}) {
    final ax = p.x.abs() / s;
    var l = 0.0, fade = 0.0;
    void line(
      double y,
      double from,
      double to,
      double on,
      double facing, [
      double w = 0.005,
    ]) {
      if (ax < from || ax > to || facing <= 0) return;
      final t = (ax - from) / (to - from);
      final (dl, df) = _rubbed(y * s, on * facing * math.sin(math.pi * t), w);
      l += dl * 0.2;
      fade += df * 0.22;
    }

    if (p.nz > 0.1 && whiskers) {
      final y = (p.y - m.crotchTop) / s, facing = rSmooth(0.1, 0.5, p.nz);
      for (final (at, rise, bow, from, to, on) in const [
        (0.026, 0.78, -1.2, 0.030, 0.128, 0.8),
        (0.004, 0.42, -0.6, 0.026, 0.140, 1.0),
        (-0.020, 0.17, 0.0, 0.030, 0.146, 0.9),
        (-0.046, -0.05, 0.5, 0.036, 0.140, 0.7),
        (-0.076, -0.24, 0.9, 0.046, 0.128, 0.5),
      ]) {
        final x = ax - 0.02;
        line(at + rise * x + bow * x * x - y, from, to, on, facing);
      }
    } else if (p.nz < -0.1) {
      final c = m.cheek;
      final y = (p.y - c.y + c.down * 0.9) / s;
      final facing = rSmooth(-0.1, -0.5, p.nz);
      for (final (at, rise, from, to, on) in const [
        (-0.014, -0.10, 0.026, 0.128, 0.9),
        (-0.036, -0.30, 0.032, 0.118, 0.6),
      ]) {
        // (Broad and faint: soft folds, not lines.)
        line(at + rise * (ax - 0.02) - y, from, to, 0.6 * on, facing, 0.0105);
      }
    }
    return (l, fade);
  }

  // The cloth [fade] rubbed and [l] lit, as [denimAt] has it, in yarns:
  // long streaks down it, some thick, and the weave's grain; then what is
  // sewn on it in [thread] (0-1).
  _Rgb fineDenimAt(_At p, double fade, double l, [double thread = 0]) {
    _fineHere = true;
    final (wl, wf) = fineWear(p);
    final worn = m.loose ? 0.55 : 1.0;
    l += worn * wl;
    fade += worn * wf * _yarnOn(denim);
    final (yf, yl) = fineYarn(p);
    final f = (fade + _yarnOn(denim) * yf).clamp(-1.0, 1.0);
    var c = f >= 0 ? _mix(denim, denimLight, f) : _mix(denim, denimDark, -f);
    c = _mul(c, l * (1 + yl));
    if (thread <= 0) return c;
    return _mix(c, _mul(_fineThread, 0.3 + 0.62 * l), math.min(0.9, thread));
  }

  // The same for a [LowTrousers] pair's denim, as `_woven` washes it
  // ([base]: another colour of cloth there, plain); what is sewn on it in
  // [thread] (0-1).
  _Rgb fineWoven(
    LowTrousers w,
    _At p,
    double fade,
    double l, {
    _Rgb? base,
    double thread = 0,
    bool whiskers = true,
  }) {
    _fineHere = true;
    final cloth = base ?? _cloth;
    final (wl, wf) = fineWear(p, whiskers: whiskers);
    final worn = m.loose ? 0.55 : 1.0;
    l += worn * wl;
    final (yf, yl) = fineYarn(p);
    final yarns = _yarnOn(cloth) * yf * (0.3 + 0.7 * math.min(1.0, w.fade));
    var k = yarns + worn * wf * _yarnOn(cloth) * math.min(1.0, 0.4 + w.fade);
    if (base == null) {
      // (Both legs share one picture: `_woven`.)
      final join = p.x < 0 ? atCrotch(p.y) : 0.0;
      var wash = _fbm(p.x * 34 + p.z * 27, p.y * 21) - 0.5;
      if (join > 0) {
        wash += (_fbm(-p.x * 34 + p.z * 27, p.y * 21) - 0.5 - wash) * join;
      }
      k += (fade + 0.45 * wash) * w.fade;
    }
    final light = _mix(cloth, (0.97, 0.985, 1), 0.62);
    var c = k >= 0
        ? _mix(cloth, light, k.clamp(0.0, 1.0))
        : _mix(cloth, _mul(cloth, 0.5), (-k).clamp(0.0, 1.0));
    c = _mul(c, l * (1 + yl));
    if (thread <= 0) return c;
    final ink = fineInk(w);
    return _mix(
      c,
      _mul(ink, w.stitch ? l : 0.3 + 0.62 * l),
      math.min(0.9, thread),
    );
  }

  // The soft brush every piece gets (`finish`) would take a row of
  // stitches away: where a piece [x0], [y0], [w] by [h] is this cloth it
  // keeps most of what was painted. [fineKept]: the piece before the
  // brush (null: none of it is); [fineSharp]: put back after it.
  Float32List? fineKept(
    Float32List px,
    int size,
    int x0,
    int y0,
    int w,
    int h,
  ) {
    final on = size * size * 3;
    var any = false;
    final was = Float32List(w * h * 3);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y0 + y) * size + x0 + x;
        if (px[on + i] > 0) any = true;
        for (var ch = 0; ch < 3; ch++) {
          was[(y * w + x) * 3 + ch] = px[i * 3 + ch];
        }
      }
    }
    return any ? was : null;
  }

  void fineSharp(
    Float32List px,
    Float32List was,
    int size,
    int x0,
    int y0,
    int w,
    int h,
  ) {
    final on = size * size * 3;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y0 + y) * size + x0 + x;
        final keep = 0.85 * px[on + i];
        if (keep <= 0) continue;
        for (var ch = 0; ch < 3; ch++) {
          final o = i * 3 + ch;
          px[o] += (was[(y * w + x) * 3 + ch] - px[o]) * keep;
        }
      }
    }
  }

  // The legs' seams and the knee's folds: what they add to the light and
  // to the fade. ([g]: metres a degree round the leg; [beside]: how far
  // from the outside seam its rubbed lines are, under 0 for none; [knee]:
  // how much of the knee's own folds.)
  (double, double) fineLegSeams(
    _At p, {
    double g = 0.0018,
    double beside = 0.0082,
    double knee = 1,
  }) {
    final psi = p.col % 360, kn = f.kneeY;
    final a = psi > 180 ? psi - 360 : psi;
    var l = 0.0, fade = 0.0;
    // The seam down the outside: the cloth beside it stands up on the
    // seam's turnings and is rubbed pale in two lines, puckered.
    final pucker = 0.5 + _noise(p.y * 85, 5);
    final out = (psi - 90).abs() * g;
    if (beside > 0) fade += 0.17 * rBell(out - beside, 0.0034) * pucker;
    // The seam down the inside: felled, a paler ridge.
    final inside = (psi - 270).abs() * g;
    l += _Ps2Painter.crease(inside, 0.003, 0.12);
    fade += 0.2 * rBell(inside - 0.0075, 0.0034) * pucker;
    // The knee: rubbed pale on the cap, a short soft crease over and
    // under it.
    fade += 0.1 * rBell2(a, p.y - kn - 0.005, 34, 0.045);
    for (final (dy, on) in const [(0.052, 0.8), (-0.034, 0.6)]) {
      final d = p.y - kn - dy - 0.004 * math.cos(a * math.pi / 60);
      final (dl, df) = _rubbed(
        dy > 0 ? d : -d,
        knee * on * rBell(a, 30),
        0.004,
      );
      l += 0.14 * dl;
      fade += 0.16 * df;
    }
    // Behind it the cloth folds as it bends: a few short creases, each
    // a shallow curve of its own, pale under it.
    final b = psi - 180;
    for (final (dy, mid, wide, bow, on) in const [
      (0.05, -14.0, 30.0, 0.006, 0.6),
      (0.02, 8.0, 40.0, -0.005, 1.0),
      (-0.012, -6.0, 34.0, 0.005, 0.8),
    ]) {
      final t = (b - mid) / wide;
      final here = knee * on * rBell(t, 1);
      final d = p.y - kn - dy - bow * t * t;
      l -= 0.12 * here * rBell(d, 0.005);
      fade += 0.2 * here * rBell(d + 0.009, 0.006);
    }
    return (l, fade);
  }

  // The hem, [e] up from its edge: turned up and sewn, the turn-up
  // twisted in slanting ridges as it shrinks, its edge worn pale. What it
  // adds to the light and the fade, and its row of stitches.
  (double, double, double) fineHem(_At p, double e) {
    final psi = p.col % 360;
    var l = 0.0, fade = 0.0;
    final sewn = rBell(e - 0.0185, 0.0017);
    l -= 0.08 * rBell(e - 0.024, 0.003);
    final turn = rSmooth(0.0185, 0.013, e) * rSmooth(-0.004, 0.002, e);
    final rope = math.sin((psi * 0.0015 + 0.9 * e) * 2 * math.pi / 0.017);
    fade += 0.3 * turn * math.max(0.0, rope);
    l -= 0.09 * turn * math.max(0.0, -rope);
    fade += 0.42 * rSmooth(0.007, 0, e) + 0.08 * rSmooth(0.07, 0.02, e);
    return (l, fade, sewn);
  }

  // The jeans' top ([top]: the waistband's upper edge), as `jeansHips`
  // has it.
  _Rgb fineHips(_At p, double top, {required bool belt}) {
    final d = top - p.y;
    final front = p.nz > 0;
    final ax = p.x.abs();
    final deg = _Ps2Painter._wrap(p.col);
    var fade =
        (front ? 0.2 * rBell(deg, 60) : 0.5 * rBell(deg.abs() - 150, 30)) -
        (front ? 0 : 0.25) * rBell(ax, 0.02);
    var l = _Ps2Painter.lit(p);
    var thread = 0.0;
    void sew(double on) => thread = math.max(thread, on);
    double row(double d) => rBell(d, 0.0017);
    _Rgb? metal;
    // A rivet: a copper dot, lit from above.
    void rivet(double dx, double dy) {
      final r = math.sqrt(dx * dx + dy * dy);
      if (r < 0.0045) {
        metal = _mul(const (0.78, 0.5, 0.3), 0.75 + 0.5 * l - 30 * dy);
      }
    }

    final pucker = 0.5 + _noise(p.y * 85, 5);
    // (The back pockets: how far a place is from the nearer one's edge,
    // under 0 in it.)
    final px = ax - 0.08;
    final py = d - (m.overHips ? 0.085 : 0.052) - 0.1 * px;
    final pk = front
        ? 1.0
        : _poly(
            const [-0.04, 0, 0.04, 0, 0.037, 0.052, 0, 0.066, -0.037, 0.052],
            px,
            py,
          );
    // The side seams, the cloth rubbed pale beside them.
    final side = (deg.abs() - 90).abs() * 0.0028;
    l += _Ps2Painter.crease(side, 0.0035, 0.2);
    fade += 0.15 * rBell(side - 0.0088, 0.0036) * pucker;
    if (front) {
      // The fly: its edge down the middle, and the J sewn beside it in
      // two rows.
      l += _Ps2Painter.crease(
        (p.x - 0.004).abs(),
        0.003,
        0.05 + 0.13 * rSmooth(0.115, 0.095, d),
      );
      if (d > 0.03 && d < 0.125) {
        double out(double d) =>
            0.034 * math.sqrt(math.max(0, 1 - math.pow((d - 0.03) / 0.095, 4)));
        // (How far from the curve, not only across to it: its end turns
        // in level.)
        final turn = (out(d + 0.001) - out(d - 0.001)) / 0.002;
        final j = (p.x - 0.004 - out(d)) / math.sqrt(1 + turn * turn);
        l -= 0.05 * rBell(j + 0.004, 0.005);
        sew(row(j));
        sew(0.5 * row(j + 0.0095) * rSmooth(0.1, 0.08, d));
      }
      // The front pockets: a curve from the waistband out to the seam,
      // sewn in two rows, the cloth inside its mouth in its shade; a
      // rivet where it meets the band.
      final mx = pocketOut(p), my = d - 0.03;
      if (mx > 0 && my > -0.005) {
        final r = pocketRound(mx, my);
        final e = (r - 1) * 0.07;
        l += _Ps2Painter.crease(e.abs(), 0.0034, 0.2);
        if (r < 1) {
          fade -= 0.12;
          l -= 0.07 * rSmooth(-0.022, 0, e);
        } else {
          sew(row(e - 0.0055));
          sew(0.45 * row(e - 0.0155));
          fade += 0.08 * rBell(e - 0.01, 0.006) * pucker;
        }
        rivet(mx - 0.0745, my - 0.004);
      }
    } else {
      // The yoke: its seam, two rows of stitches under it, the cloth on
      // the seam's turnings rubbed pale (the pockets are sewn on over it).
      final yoke = d - 0.045 - 0.035 * (1 - ax / 0.16).clamp(0.0, 1.0);
      final bare = rSmooth(-0.002, 0.002, pk);
      l += bare * _Ps2Painter.crease(yoke.abs(), 0.003, 0.2);
      sew(row(yoke - 0.005));
      sew(0.4 * row(yoke - 0.0145));
      fade += 0.06 * bare * rBell(yoke - 0.009, 0.006) * pucker;
      // The seam down the back, sewn either side as far as the seat.
      l += _Ps2Painter.crease(ax, 0.003, 0.18);
      sew(0.9 * row(ax - 0.0056) * rSmooth(0.12, 0.09, d));
    }
    final join = atCrotch(p.y);
    fade += (crotchFade(p) - fade) * join;
    l += (_Ps2Painter.lit(p) - l) * join;
    thread *= 1 - join;
    if (!front) {
      // The back pockets, on the cheeks: each a patch with its top
      // turned down and sewn twice, sewn on round its edge; its shade on
      // the cloth under its lower edges, its corners and edges rubbed.
      final x = px, y = py;
      l += _Ps2Painter.crease(pk.abs(), 0.0026, 0.1);
      if (pk > 0) {
        l -= 0.1 * rBell(pk - 0.003, 0.0042) * rSmooth(-0.004, 0.03, y);
      } else {
        fade += 0.03 + 0.06 * rBell(pk + 0.0015, 0.004) * pucker;
        for (final (cx, cy) in const [
          (0.0, 0.066),
          (0.037, 0.052),
          (-0.037, 0.052),
          (0.04, 0.0),
          (-0.04, 0.0),
        ]) {
          fade += 0.07 * rBell2(x - cx, y - cy, 0.009, 0.009);
        }
        l += 0.04 * rBell(y - 0.002, 0.004);
        thread = 0;
        if (y > 0.016) sew(row(pk + 0.0062));
        sew(row(y - 0.0045) * rSmooth(-0.003, -0.006, pk));
        sew(0.5 * row(y - 0.0135) * rSmooth(-0.003, -0.006, pk));
      }
    }
    final seat = seatLight(p);
    l += seat;
    fade += 0.6 * math.max(0.0, seat);
    var c = fineDenimAt(p, fade, l, thread);
    if (metal case final rivet?) c = rivet;
    // The waistband: a strip of its own, sewn along both edges, its top
    // edge worn.
    const band = 0.034;
    if (d < band) {
      final worn = 0.1 + 0.3 * rSmooth(0.006, 0, d);
      final lb = l * (0.92 + 0.1 * rBell(d - band / 2, 0.012));
      c = fineDenimAt(
        p,
        worn,
        lb,
        math.max(row(d - 0.0058), row(d - band + 0.0062)),
      );
      if (belt && !m.beltWorn) {
        c = _beltOn(c, p, l, d, band);
      } else if (front) {
        // Where it laps over at the fly, and its button: brass, round,
        // lit from above, its shade under it.
        c = _mul(c, 1 + _Ps2Painter.crease((p.x - 0.03).abs(), 0.0026, 0.2));
        final bx = p.x - 0.012, by = d - band / 2;
        final r = math.sqrt(bx * bx + by * by);
        if (r < 0.0078) {
          c = _mul(const (
            0.74,
            0.62,
            0.4,
          ), (0.72 + 0.5 * l - 26 * by) * (r > 0.0055 ? 0.8 : 1));
        } else if (r < 0.012) {
          c = _mul(c, 1 - 0.3 * rSmooth(0.012, 0.0078, r) * (by > 0 ? 1 : 0.5));
        }
      }
      c = _mul(c, 1 + _Ps2Painter.crease((d - band).abs(), 0.0025, 0.3));
    }
    // The belt loops: narrow strips over the band and a little past it,
    // tacked down at each end.
    if (!(belt && !m.beltWorn) && d < band + 0.007) {
      final at = [
        22.0,
        80.0,
        150.0,
      ].map((a) => (deg.abs() - a).abs()).reduce(math.min);
      final w = at * 0.0027;
      final here = !front && ax < 0.008 ? ax : w;
      if (here < 0.0058) {
        final tack = math.max(
          rBell(d - 0.003, 0.0026),
          rBell(d - band - 0.003, 0.0026),
        );
        c = fineDenimAt(p, 0.22 + 0.2 * rBell(d - band / 2, 0.01), l * 1.05);
        c = _mul(c, 1 - 0.3 * tack);
      } else if (here < 0.0098) {
        c = _mul(c, 0.74);
      }
    }
    return c;
  }
}
