part of 'ps2_paint.dart';

// Bare skin: the light on the muscle and bone under it, painted soft, as
// the games of that time painted a body. Everything is placed by where it
// is on the figure (not on its piece of the picture), so two pieces that
// meet are given the same light; what is placed along one limb fades out
// before the limb's end.
extension _SkinPaint on _Ps2Painter {
  /// How strongly a muscle shows: his well, hers softly.
  double get _fit => (f.female ? 0.5 : 1.0) * (1 + (tone > 0 ? 0.9 : 1) * tone);

  // (Degrees round a limb from [at].)
  static double _from(_At p, double at) => _Ps2Painter._wrap(p.col - at);

  // ------------------------------------------------------------ the trunk

  /// The light on the bare trunk.
  double skinLight(_At p) {
    var l = _Ps2Painter.lit(p);
    final own = p.row < 1 ? p.row : 1.0;
    final wide = m.form.trunkOutline(90, p.y).$1, ax = p.x.abs();
    // (Nothing jumps at the side, where front and back meet.)
    final fore = rSmooth(0.0, 0.3, p.nz), aft = rSmooth(0.0, -0.3, p.nz);
    var form = 0.0;
    if (fore > 0) form += fore * (f.female ? _herFront(p) : _hisFront(p));
    if (aft > 0) form += aft * _back(p);
    form -= 0.06 * rSmooth(0.72, 1.0, ax / wide);
    l += form * own * (1 - atCrotch(p.y));
    l += seatLight(p);
    // (The neck's own light comes down over its foot.)
    final h = (p.y - f.chinY) / f.headH, nk = f.neckY;
    l +=
        (underJaw(p, h) + neckFoot(p, h) - l) *
        rSmooth(nk - 0.045, nk + 0.014, p.y) *
        rSmooth(0.15 * s, 0.07 * s, ax);
    return _shoulderSkin(p, l);
  }

  /// What bare skin has over the light a cloth lying on it is given.
  double skinOver(_At p) => switch (p.sheet.name) {
    'trunk' => skinLight(p) - bareLight(p),
    'leg' => _legForm(p),
    _ => 0,
  };

  /// The light coming back at the neck's foot, on it and on the trunk
  /// (the same on both: which way is up changes there in a finger's width).
  static double neckFoot(_At p, double h) =>
      0.05 * rSmooth(-0.04, -0.16, h) -
      0.14 * math.max(0.0, p.ny) * rSmooth(-0.08, -0.14, h);

  // Where the arm meets the trunk, on either: the armpit's shade, the
  // furrow between the chest and the shoulder's cap, the cap's own light.
  double _shoulderSkin(_At p, double l) {
    final sh = f.shoulderY, ax = p.x.abs(), at = _Ps2Painter.atShoulder(p);
    final low = rSmooth(sh - 0.02, sh - 0.085, p.y);
    final there =
        _Ps2Painter.lit(p) - 0.16 * low * (1 - 0.6 * rSmooth(0.3, 0.9, p.nz));
    final v = l + (there - l) * at;
    final x = f.shoulderX, fore = rSmooth(0.0, 0.35, p.nz);
    final aft = rSmooth(0.0, -0.35, p.nz);
    final furrow = _seg(ax, p.y, x - 0.03, sh - 0.015, x - 0.012, sh - 0.07);
    final behind = _seg(ax, p.y, x - 0.02, sh - 0.03, x + 0.0, sh - 0.08);
    return v -
        0.07 * _fit * fore * rBell(furrow, 0.013) -
        0.05 * _fit * aft * rBell(behind, 0.014) +
        0.06 * _fit * rBell2(ax - x - 0.028, p.y - sh + 0.022, 0.03, 0.035);
  }

  // The collarbones: a soft ridge of light, a shade under it and in the
  // hollow over it; the throat's hollow between them.
  double _collar(double ax, double y) {
    final nk = f.neckY, k = f.female ? 0.75 : 1.0;
    final x0 = 0.018 * s, x1 = f.shoulderX - 0.062;
    double bone(double up) => _seg(ax, y - up, x0, nk - 0.036, x1, nk - 0.013);
    return k *
            (0.1 * rBell(bone(0), 0.0065) -
                0.07 * rBell(bone(-0.013), 0.009) -
                0.055 * rBell(bone(0.014), 0.01) * rSmooth(0.03, 0.06, ax)) -
        0.1 * rBell(ax, 0.012) * rBell(y - nk + 0.034, 0.013);
  }

  /// How deep the stomach's lines are cut, as [abs] says.
  double get _cut => 1 + (abs > 0 ? 0.8 : 1.0) * abs;

  double _hisFront(_At p) {
    final ax = p.x.abs() / s, y = p.y, ch = f.chestY, hp = f.hipsY;
    var l = _collar(p.x.abs(), y);
    // The chest: two broad plates, each lit over its upper half, turning
    // under into the shade it throws on the ribs; the breastbone between.
    final edge = ch - 0.03 * s + 4.2 * math.pow(ax - 0.07, 2);
    final d = (y - edge) / s;
    final side = rSmooth(0.158, 0.118, ax) * rSmooth(0.004, 0.028, ax);
    l +=
        (1 + 0.5 * tone) *
        side *
        (0.05 * rSmooth(0.0, 0.03, d) * rSmooth(0.13, 0.08, d) +
            0.1 * rBell2(ax - 0.066, d - 0.064, 0.044, 0.036) -
            0.05 * rBell(d - 0.006, 0.011));
    if (d < 0.004) l -= 0.15 * side * rBell(d - 0.004, 0.017);
    l -=
        0.1 *
        rBell(ax, 0.011) *
        rSmooth(-0.02, 0.015, d) *
        rSmooth(0.115, 0.08, d);
    // The stomach: the line down it, three rows of soft blocks, the long
    // edge of them beside the flank.
    final top = ch - 0.05 * s, ny = hp + 0.056 * s;
    final plain = l;
    final belly =
        rSmooth(ny - 0.03, ny + 0.02, y) * rSmooth(top + 0.02, top, y);
    l -=
        0.085 *
        rBell(ax, 0.009) *
        rSmooth(ny + 0.006, ny + 0.03, y) *
        rSmooth(top + 0.03, top, y);
    for (final (up, k) in const [(0.103, 1.0), (0.147, 1.0), (0.189, 0.85)]) {
      final row = y - hp - up * s - 0.1 * ax * s;
      l -= 0.065 * k * rBell(row, 0.009) * rBell(ax - 0.032, 0.026);
      l += 0.07 * k * rBell2(ax - 0.033, row - 0.021, 0.02, 0.015);
    }
    l += 0.05 * rBell2(ax - 0.03, y - hp - 0.08 * s, 0.022, 0.016);
    l -= 0.075 * belly * rBell(ax - 0.074, 0.016);
    // The ribs' arch, the flank's slips under the chest's outer corner.
    l -= 0.05 * rBell(_seg(ax, y, 0.03, top + 0.004, 0.09, top - 0.05), 0.012);
    for (final (x, up) in const [
      (0.118, -0.05),
      (0.122, -0.078),
      (0.12, -0.106),
    ]) {
      final e = y - ch - up * s - 0.5 * (ax - x) * s;
      l += 0.035 * rBell2(ax - x, e, 0.017, 0.012);
      l -= 0.03 * rBell2(ax - x + 0.002, e + 0.014 * s, 0.018, 0.009);
    }
    // (Their own slider: from a smooth stomach to a hard one.)
    if (abs != 0) l = plain + (l - plain) * _cut;
    if (abs < 0) l -= abs * 0.05 * rBell2(ax, y - hp - 0.11 * s, 0.1, 0.09);
    // Low down: the belly's own light, the two lines running in over the
    // hips.
    l += 0.045 * rBell(ax, 0.05) * rBell(y - ny + 0.028, 0.022);
    final v = _seg(ax, y, 0.128, hp + 0.062 * s, 0.075, hp - 0.01 * s);
    return l -
        0.08 * _cut * rBell(v, 0.01) +
        0.04 * rBell2(ax - 0.115, y - hp - 0.085 * s, 0.025, 0.03);
  }

  double _herFront(_At p) {
    final ax = p.x.abs() / s, y = p.y, ch = f.chestY, hp = f.hipsY;
    var l = _collar(p.x.abs(), y);
    // The upper chest is one smooth surface, no line down the breastbone.
    // Each of the two is lit over its upper curve, softly in to the
    // middle; between them only a short soft shade low down where they
    // meet, gone a few centimetres up, more of it the bigger they are.
    // (They are on the top of the chest: `ps2BustLift`.)
    final dy = (y - ch) / s - ps2BustLift;
    l +=
        0.05 *
        rBell(math.max(0.0, (ax - 0.066).abs() - 0.01), 0.05) *
        rBell(dy - 0.012, 0.032);
    l -=
        (0.06 + 0.1 * bust).clamp(0.0, 0.16) *
        rBell(ax, 0.011) *
        rSmooth(0.024, -0.02, dy) *
        rSmooth(-0.062, -0.042, dy);
    l -= 0.12 * rBell(ax - 0.066, 0.045) * rBell(dy + 0.079, 0.012);
    // The stomach, soft: a broad light down it, the line above the navel
    // you only just see, the flanks turning away; no rows of muscle.
    final ny = hp + 0.056 * s;
    final wide = m.form.trunkOutline(90, y).$1 / s;
    final up =
        rSmooth(ny + 0.01, ny + 0.05, y) * rSmooth(ch - 0.05, ch - 0.08, y);
    final waist = rSmooth(ch - 0.06, ch - 0.1, y);
    l += 0.055 * waist * rBell(ax / wide, 0.5);
    l -= 0.045 * _cut * up * rBell(ax, 0.0095);
    l -= 0.04 * _cut * up * rBell(ax - 0.6 * wide, 0.018);
    // (Rows only as their slider brings them out.)
    if (abs > 0) {
      for (final h in const [0.1, 0.135, 0.17]) {
        final row = y - hp - h * s - 0.1 * ax * s;
        l -= 0.055 * abs * up * rBell(row, 0.008) * rBell(ax - 0.026, 0.02);
        l += 0.05 * abs * up * rBell2(ax - 0.027, row - 0.017, 0.016, 0.012);
      }
    }
    // (The ribs' soft edge.)
    l -=
        0.03 *
        rBell(_seg(ax, y, 0.02, ch - 0.07 * s, 0.085, ch - 0.115 * s), 0.013);
    l += 0.05 * rBell(ax, 0.05) * rBell(y - ny + 0.028, 0.024);
    final v = _seg(ax, y, 0.13, hp + 0.045 * s, 0.075, hp - 0.02 * s);
    return l - 0.045 * rBell(v, 0.014);
  }

  double _back(_At p) {
    final ax = p.x.abs() / s, y = p.y, ch = f.chestY, hp = f.hipsY;
    final nk = f.neckY, k = _fit;
    // The spine's furrow, the long muscles beside it.
    final run =
        rSmooth(hp - 0.01, hp + 0.04, y) * rSmooth(nk - 0.01, nk - 0.07, y);
    var l = -(0.06 + 0.05 * k) * rBell(ax, 0.0095) * run;
    l +=
        0.055 *
        (0.4 + 0.6 * k) *
        rBell(ax - 0.032, 0.017) *
        rBell(y - hp - 0.1 * s, 0.09 * s);
    l -=
        0.045 *
        k *
        rBell(ax - 0.066, 0.014) *
        rBell(y - hp - 0.11 * s, 0.07 * s);
    // The shoulder blades: each a soft plate, its inner edge and its
    // lower corner in shade.
    final up = (y - ch) / s;
    final inner = _seg(ax, up, 0.05, 0.105, 0.058, 0.012);
    final under = _seg(ax, up, 0.058, 0.012, 0.125, 0.045);
    l -= (0.02 + 0.045 * k) * rBell(inner, 0.02);
    l -= (0.025 + 0.045 * k) * rBell(under, 0.021);
    l += (0.035 + 0.055 * k) * rBell2(ax - 0.095, up - 0.066, 0.032, 0.03);
    // The neck's muscle down between them; the broad ones under them,
    // drawing in to the waist.
    l += 0.05 * (0.4 + 0.6 * k) * rBell2(ax - 0.026, up - 0.115, 0.02, 0.06);
    l += 0.05 * k * rBell2(ax - 0.105, up + 0.045, 0.028, 0.05);
    return l - 0.05 * k * rBell(_seg(ax, up, 0.115, -0.09, 0.05, -0.17), 0.016);
  }

  // ------------------------------------------------------------ the arms

  double armSkin(_At p) {
    final t = p.rowP, k = _fit;
    double at(double deg, double w) => rBell(_from(p, deg), w);
    // (In degrees round and along it, for the furrows running round.)
    double line(double a, double t0, double b, double t1) =>
        _seg(_from(p, 90) / 130, t, (a - 90) / 130, t0, (b - 90) / 130, t1);
    var l = _Ps2Painter.lit(p);
    l -= 0.09 * at(270, 60) * rSmooth(1.9, 1.3, t);
    l -= 0.1 * at(270, 70) * rSmooth(0.5, 0.05, t);
    // The shoulder's cap, coming to a point between the arm's two muscles.
    var v = 0.075 * at(85, 48) * rBell(t - 0.28, 0.17);
    v -= 0.075 * rBell(line(15, 0.3, 84, 0.57), 0.085);
    v -= 0.07 * rBell(line(168, 0.3, 96, 0.57), 0.085);
    // In front, behind, and the lines between them.
    v += 0.1 * at(-4, 36) * rBell(t - 0.66, 0.16);
    v += 0.075 * at(182, 40) * rBell(t - 0.52, 0.18);
    v -= 0.05 * at(184, 24) * rBell(t - 0.82, 0.06);
    v -= 0.07 * at(64, 15) * rBell(t - 0.76, 0.13);
    v -= 0.06 * at(304, 17) * rBell(t - 0.66, 0.2);
    // The forearm: thick under the elbow, running out to the wrist.
    v += 0.085 * at(52, 30) * rBell(t - 1.2, 0.15);
    v += 0.055 * at(-52, 30) * rBell(t - 1.24, 0.15);
    v -= 0.07 * at(6, 14) * rBell(t - 1.26, 0.17);
    v -= 0.055 * at(128, 15) * rBell(t - 1.32, 0.2);
    v += 0.045 * at(165, 20) * rBell(t - 1.3, 0.2);
    l += v * k;
    // The crook of the elbow and its point behind.
    l -= 0.055 * at(-2, 36) * rBell(t - 0.985, 0.03);
    l += 0.05 * at(180, 22) * rBell(t - 1.0, 0.035);
    l -= 0.06 * at(180, 30) * rBell(t - 1.07, 0.035);
    return _shoulderSkin(p, l);
  }

  // ------------------------------------------------------------ the legs

  // What a bare leg has over the plain light on it.
  double _legForm(_At p) {
    final kn = f.kneeY, y = p.y, k = _fit;
    final q = (y - kn) / (m.crotchTop - kn), c = (kn - y) / kn;
    double at(double deg, double w) => rBell(_from(p, deg), w);
    // (Both sides of a line down it.)
    double both(double mid, double off, double w) =>
        rBell(_from(p, mid).abs() - off, w);
    final dy = (y - kn) / s;
    // The thigh: the long light down its front, the muscles either side
    // coming down over the knee, the inner one lower.
    var v = 0.065 * at(4, 30) * rBell(q - 0.6, 0.34);
    v -= 0.05 * at(50, 13) * rBell(q - 0.42, 0.26);
    v -= 0.055 * at(-38, 13) * rBell(q - 0.52, 0.26);
    v += 0.075 * at(-34, 18) * rBell(q - 0.18, 0.1);
    v += 0.05 * at(42, 18) * rBell(q - 0.27, 0.14);
    v -= 0.04 * at(4, 12) * rBell(q - 0.17, 0.09);
    // Behind: the two hamstrings.
    v += 0.06 * both(180, 24, 18) * rBell(q - 0.52, 0.28);
    v -= 0.055 * at(180, 9) * rBell(q - 0.32, 0.2);
    v -= 0.045 * at(108, 15) * rBell(q - 0.45, 0.28);
    // The calf's two heads, ending over the long tendon.
    v += 0.09 * both(180, 25, 20) * rBell(c - 0.3, 0.13);
    v -= 0.06 * at(180, 7) * rBell(c - 0.32, 0.12);
    v -= 0.06 * at(180, 42) * rBell(c - 0.53, 0.05);
    v += 0.04 * at(-66, 20) * rBell(c - 0.32, 0.14);
    v -= 0.05 * at(26, 13) * rBell(c - 0.38, 0.22);
    v += 0.035 * at(62, 18) * rBell(c - 0.34, 0.18);
    v *= 1.3 * k;
    v += 0.045 * at(180, 11) * rBell(c - 0.76, 0.1);
    v -= 0.045 * both(180, 28, 10) * rBell(c - 0.78, 0.1);
    // The shin's long edge.
    v += 0.05 * at(-8, 13) * rSmooth(0.12, 0.25, c) * rSmooth(0.88, 0.66, c);
    // The knee: the cap's light, the dips round it, the knob under it;
    // the hollow behind with a tendon each side.
    final g = f.female ? 0.75 : 1.0;
    v += 0.085 * g * at(0, 25) * rBell(dy - 0.004, 0.028);
    v -= 0.065 * g * both(0, 33, 11) * rBell(dy, 0.034);
    v -= 0.055 * g * at(0, 26) * rBell(dy - 0.046, 0.013);
    v -= 0.085 * g * at(0, 24) * rBell(dy + 0.04, 0.012);
    v += 0.05 * g * at(-2, 14) * rBell(dy + 0.068, 0.015);
    v -= 0.09 * g * at(180, 25) * rBell(dy, 0.03);
    v += 0.045 * g * both(180, 32, 10) * rBell(dy - 0.02, 0.05);
    v -= 0.08 * at(270, 45);
    return v * (1 - atCrotch(y));
  }

  // ------------------------------------------------------ a shaved head

  // Where the hair begins, by degrees round from the front: level over the
  // brow, back at the temples, a short point before the ear, round the ear
  // and down to the nape (shares of the head's height).
  static const _shavedLine = <double>[
    0, 0.79, 22, 0.795, 40, 0.8, 52, 0.75, 62, 0.65, 72, 0.53, 82, 0.45, //
    88, 0.47, 94, 0.57, 108, 0.6, 121, 0.55, 131, 0.38, 146, 0.24, 180, 0.17,
  ];

  /// Hair clipped to the scalp, on the skin [c] there: fades in from its
  /// line, the skin showing through. The head's piece and the scalp's are
  /// both painted by it.
  _Rgb shaved(_At p, _Rgb c, double l) {
    final line = rTab(_shavedLine, _Ps2Painter._wrap(p.col).abs());
    // (Just as soft where the line runs down as where it runs across.)
    double at(double d) => rTab(_shavedLine, d.abs());
    final deg = _Ps2Painter._wrap(p.col);
    final steep = (at(deg + 2) - at(deg - 2)) / 4 / 0.0075;
    final into = (p.rowP - line) / math.sqrt(1 + steep * steep);
    final fine =
        (_noise(p.x * 340 + p.y * 230, p.y * 330 - p.z * 260) +
            _noise(p.z * 350 - p.y * 210, p.y * 340 + p.x * 250)) /
        2;
    final grow = rSmooth(-0.03, 0.065, into + 0.03 * (fine - 0.5));
    if (grow <= 0) return c;
    return _mix(
      c,
      _mul(hairBrown, 0.55 + 0.6 * l),
      grow * (0.56 + 0.3 * (fine - 0.5)),
    );
  }
}
