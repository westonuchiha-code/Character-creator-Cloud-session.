part of 'face_parts.dart';

// The second batch of eye shapes (2026-12): drawn from the owner's
// reference batch, in our own manner. Like the first, each paints one
// eye on the PS1 face page from the emotion's gaze and pupil; the mood's
// lids, sparkles and tears go over it afterwards.

/// Where the lid of a straight-lidded eye is at [x]: 0 at the inner
/// corner, 1 at the outer.
double _along(double x, double ex, double rx, double d) =>
    (((x - ex) * d + rx) / (2 * rx)).clamp(0.0, 1.0);

// ---------------------------------------------------------------------------
// cel80s

/// 80s cel eyes: round, a flat two-tone iris with two round lights, a
/// thin rim under the eye and lashes drawn along it.
void _cel80s(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.02, ry = eh / 2;
  final r = math.min(rx, ry);
  final lash = s.head.lashOr(c.line);
  // (A middle eye keeps the upper lashes, a fan at each corner, and no
  // lower ones: mirrored, they would ring the whole eye.)
  void lowerLashes(double y0) {
    if (!s.head.ownLashes || p.middleEye) return;
    for (final k in [0.3, 0.62, 0.9]) {
      final x = ex + d * rx * k, y = y0 - k * k * ry * 0.25;
      p.line(x, y, x + d * 0.6, y + 1.9, lash);
    }
  }

  if (mode == EyeMode.shut) {
    p.path(
      [
        (ex - rx, ey + ry * 0.1),
        (ex - rx * 0.5, ey + ry * 0.45),
        (ex + rx * 0.5, ey + ry * 0.45),
        (ex + rx, ey + ry * 0.1),
      ],
      c.line,
      width: 1.6,
    );
    lowerLashes(ey + ry * 0.5);
    return;
  }
  bool white(double x, double y) =>
      _inEllipse(x, y, ex, ey + 0.4, rx - 0.2, ry - 0.4);
  // The upper lid: a thick flat arch; a thin rim round the lower half.
  p.shape(
    ex - rx - 1.5,
    ey - ry - 1.5,
    ex + rx + 1.5,
    ey + ry * 0.05,
    (x, y) => _inEllipse(x, y, ex, ey + 0.4, rx + 0.9, ry + 1.1),
    c.line,
  );
  p.shape(
    ex - rx - 1,
    ey,
    ex + rx + 1,
    ey + ry + 1.5,
    (x, y) =>
        _inEllipse(x, y, ex, ey + 0.4, rx + 0.5, ry + 0.5) &&
        !_inEllipse(x, y, ex, ey + 0.4, rx - 0.4, ry - 0.4),
    mixColor(c.line, c.skinShade, 0.25),
  );
  if (s.head.ownLashes && !_lidDown(eye)) {
    for (final (k, len) in [(0.7, 2.2), (0.98, 2.8)]) {
      p.poly([
        (ex + d * rx * (k - 0.15), ey - ry * (1.0 - k * 0.45)),
        (ex + d * (rx * k + len), ey - ry * (1.2 - k * 0.5) - 0.8),
        (ex + d * rx * (k + 0.1), ey - ry * (0.8 - k * 0.45)),
      ], lash);
    }
  }
  p.shape(ex - rx, ey - ry, ex + rx, ey + ry + 1, white, _white);
  p.shape(ex - rx, ey - ry, ex + rx, ey - ry * 0.4, white, _shade);
  // A big round iris in flat cel tones: a rim, the colour, a dark upper
  // crescent, the pupil.
  final ix = ex - d * 0.3 + look.gazeX, iy = ey + 0.6 + look.gazeY;
  final ir = r * 0.74 * eye.pupil, iry = ir * 1.04;
  bool rim(double x, double y) =>
      white(x, y) && _inEllipse(x, y, ix, iy, ir, iry);
  bool inner(double x, double y) =>
      white(x, y) && _inEllipse(x, y, ix, iy, ir - 0.9, iry - 0.9);
  final x0 = ix - ir - 1,
      x1 = ix + ir + 1,
      y0 = iy - iry - 1,
      y1 = iy + iry + 1;
  p.shape(x0, y0, x1, y1, rim, shadeColor(c.eye, 0.4));
  p.shape(x0, y0, x1, y1, inner, c.eye);
  p.shape(x0, y0, x1, iy - iry * 0.15, inner, shadeColor(c.eye, 0.62));
  final pupil = shadeColor(c.eye, 0.16);
  if (!paintPupil(p, s, inner, ix, iy, ir, iry, pupil)) {
    p.shape(
      x0,
      y0,
      x1,
      y1,
      (x, y) => inner(x, y) && _inEllipse(x, y, ix, iy, ir * 0.34, iry * 0.36),
      pupil,
    );
  }
  if (!paintHighlight(p, s, ix, iy, ir, iry)) {
    if (p.middleEye) {
      // (A middle eye: the big light, high on the middle line.)
      p.ellipse(ex + look.gazeX, iy - iry * 0.42, ir * 0.3, iry * 0.28, _white);
    } else {
      // Two round lights: a big one high on the inner side, a small one
      // low on the outer.
      p.ellipse(
        ix - d * ir * 0.38,
        iy - iry * 0.42,
        ir * 0.3,
        iry * 0.28,
        _white,
      );
      p.ellipse(ix + d * ir * 0.42, iy + iry * 0.45, 1.0, 1.0, _white);
    }
  }
  lowerLashes(ey + ry + 0.4);
  if (mode == EyeMode.cheeks) _cheeks(p, c, ex, ey, rx, ry);
}

EyeLids cel80sLids(double ew, double eh) {
  final rx = ew / 2 * 1.02, ry = eh / 2;
  return EyeLids(
    rx: rx + 0.6,
    inY: 0.1,
    topY: -ry - 1.0,
    outY: 0.1,
    lowY: ry + 0.5,
    shutIn: ry * 0.1,
    shutMid: ry * 0.45,
    shutOut: ry * 0.1,
  );
}

// ---------------------------------------------------------------------------
// fierce

/// Glossy fierce eyes: a heavy straight lid pressed down over the inner
/// corner, a big wet iris half under it with two hard lights, a wing
/// of lash at the outer corner.
void _fierce(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.06, ry = eh / 2 * 0.95;
  final inX = ex - d * rx, outX = ex + d * rx;
  double lidY(double x) {
    if (p.middleEye) {
      // (A middle eye: one flat heavy lid, a touch lower in the middle,
      // the same both sides, so it reads as one eye and not a V.)
      final u = ((x - ex).abs() / rx).clamp(0.0, 1.0);
      return ey - ry * (0.5 + 0.3 * u * u);
    }
    final t = _along(x, ex, rx, d);
    return ey - ry * (0.35 + 0.55 * t) - ry * 0.12 * math.sin(t * math.pi);
  }

  if (mode == EyeMode.shut) {
    p.path(
      [(inX, ey + ry * 0.3), (ex, ey + ry * 0.5), (outX, ey - ry * 0.05)],
      c.line,
      width: 1.8,
    );
    if (s.head.ownLashes) {
      p.line(outX, ey - ry * 0.05, outX + d * 2.4, ey + ry * 0.3, c.line);
    }
    return;
  }
  bool white(double x, double y) =>
      y >= lidY(x) && _inEllipse(x, y, ex, ey + 0.5, rx - 0.3, ry);
  // The lid: a heavy band along its straight edge, thickening to the
  // outer corner; the fold above it.
  p.shape(ex - rx - 1.5, ey - ry - 2.5, ex + rx + 2, ey + ry, (x, y) {
    final t = _along(x, ex, rx, d);
    return _inEllipse(x, y, ex, ey + 0.5, rx + 0.8, ry + 1.2) &&
        y < lidY(x) + 0.3 &&
        y > lidY(x) - (p.middleEye ? 2.2 : 1.6 + 1.2 * t);
  }, c.line);
  p.path(
    [
      (inX + d * 1, lidY(inX) - 2.2),
      (ex, lidY(ex) - 2.6),
      (outX + d * 0.5, lidY(outX) - 1.6),
    ],
    mixColor(c.skinShade, c.line, 0.45),
    width: 1,
  );
  if (s.head.ownLashes && !_lidDown(eye)) {
    final oy = lidY(outX);
    p.poly([
      (outX - d * 1, oy + 0.6),
      (outX + d * 3.2, oy - 2.2),
      (outX + d * 0.8, oy + 1.6),
    ], s.head.lashOr(c.line));
  }
  p.shape(ex - rx, ey - ry, ex + rx, ey + ry + 1, white, _white);
  p.shape(
    ex - rx,
    ey - ry,
    ex + rx,
    ey + ry,
    (x, y) => white(x, y) && y < lidY(x) + 1.6,
    _shade,
  );
  final ix = ex - d * 0.3 + look.gazeX, iy = ey + 0.6 + look.gazeY;
  final irx = ew * 0.36 * eye.pupil, iry = eh * 0.46 * eye.pupil;
  _iris(p, c.eye, white, ix, iy, irx, iry, glow: 0.28, spec: s);
  bool inner(double x, double y) =>
      white(x, y) && _inEllipse(x, y, ix, iy, irx - 0.9, iry - 0.9);
  // The wet band of light under the pupil.
  p.shape(
    ix - irx,
    iy + iry * 0.1,
    ix + irx,
    iy + iry * 0.28,
    inner,
    mixColor(c.eye, _white, 0.25),
  );
  if (!paintHighlight(p, s, ix, iy, irx, iry)) {
    if (p.middleEye) {
      // (A middle eye: one hard window of light, two texels square, high
      // on the middle line; the small round one low on it.)
      final mx = (ex + look.gazeX).roundToDouble(),
          hy = (iy - iry * 0.5).roundToDouble();
      p.shape(mx - 1, hy - 1, mx + 1, hy + 1, white, _white);
      p.ellipse(mx, iy + iry * 0.55, 0.9, 0.9, _white);
    } else {
      // A hard window of light high on the outer side, a small one low on
      // the inner, a speck between.
      final hx = (ix + d * irx * 0.2).roundToDouble(),
          hy = (iy - iry * 0.5).roundToDouble();
      p.shape(hx - 1, hy - 1, hx + 1, hy + 1, white, _white);
      p.ellipse(ix - d * irx * 0.42, iy + iry * 0.5, 0.9, 0.9, _white);
      p.rect(ix - d * 0.5, iy + 0.5, ix + d * 0.5, iy + 1.5, _white);
    }
  }
  p.path(
    [
      (ex - d * rx * 0.6, ey + ry + 0.5),
      (ex + d * rx * 0.3, ey + ry + 0.6),
      (outX, ey + ry * 0.55),
    ],
    mixColor(c.skinShade, c.line, 0.55),
    width: 1,
  );
  if (mode == EyeMode.cheeks) _cheeks(p, c, ex, ey, rx, ry);
}

EyeLids fierceLids(double ew, double eh) {
  final rx = ew / 2 * 1.06, ry = eh / 2 * 0.95;
  return EyeLids(
    rx: rx + 1,
    inY: -ry * 0.35 - 0.8,
    topY: -ry * 0.7 - 1.4,
    outY: -ry * 0.9 - 1.2,
    lowY: ry + 0.5,
    shutIn: ry * 0.3,
    shutMid: ry * 0.5,
    shutOut: -ry * 0.05,
  );
}

// ---------------------------------------------------------------------------
// smugLid

/// Half-lid smug eyes: the upper lid a flat bar nearly half way down,
/// the iris peeping from under it, a sly flick at the corner and the
/// lower lid lifted a little.
void _smugLid(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.08, ry = eh / 2 * 0.9;
  final inX = ex - d * rx, outX = ex + d * rx;
  final lid = (ey - ry * 0.1).roundToDouble();
  void crease() => p.path(
    [
      (inX + d * 0.5, lid - ry * 0.55),
      (ex, lid - ry * 0.75),
      (outX + d * 1.2, lid - ry * 0.45),
    ],
    mixColor(c.skinShade, c.line, 0.4),
    width: 1,
  );
  if (mode == EyeMode.shut) {
    p.path(
      [(inX, lid + ry * 0.55), (ex, lid + ry * 0.7), (outX, lid + ry * 0.4)],
      c.line,
      width: 1.6,
    );
    crease();
    return;
  }
  bool white(double x, double y) =>
      y > lid && _inEllipse(x, y, ex, ey + 0.3, rx - 0.2, ry);
  p.shape(
    ex - rx - 1,
    lid - ry * 0.9,
    ex + rx + 1.5,
    lid,
    (x, y) => _inEllipse(x, y, ex, ey + 0.3, rx + 0.5, ry + 1.2),
    mixColor(c.skin, c.skinShade, 0.5),
  );
  crease();
  p.shape(ex - rx, lid, ex + rx, ey + ry + 1.5, white, _white);
  p.shape(ex - rx, lid, ex + rx, lid + 1.4, white, _shade);
  final ix = ex - d * 0.2 + look.gazeX, iy = ey + 0.2 + look.gazeY;
  final irx = ew * 0.33 * eye.pupil, iry = eh * 0.42 * eye.pupil;
  _iris(p, c.eye, white, ix, iy, irx, iry, glow: 0.4, spec: s);
  if (!paintHighlight(p, s, ix, iy + iry * 0.3, irx, iry)) {
    final hx = (ix - d * irx * 0.5).roundToDouble(),
        hy = (iy + iry * 0.05).roundToDouble();
    p.rect(hx, hy, hx + 1.5, hy + 1.2, _white);
  }
  // The lid's edge: a flat heavy bar; a sly flick up at the outer corner.
  final flick = s.head.ownLashes && !_lidDown(eye);
  p.poly([
    (inX - d * 0.8, lid - 1.5),
    (outX + d * 1.0, lid - 1.7),
    if (flick) ...[(outX + d * 2.6, lid - 3.0), (outX + d * 2.2, lid - 1.2)],
    (outX + d * 1.2, lid + 0.5),
    (inX, lid + 0.7),
  ], flick ? s.head.lashOr(c.line) : c.line);
  p.path(
    [
      (ex - d * rx * 0.5, ey + ry + 0.7),
      (ex + d * rx * 0.3, ey + ry + 0.3),
      (ex + d * rx * 0.95, ey + ry * 0.45),
    ],
    mixColor(c.skinShade, c.line, 0.45),
    width: 1,
  );
  if (mode == EyeMode.cheeks) _cheeks(p, c, ex, ey, rx, ry);
}

EyeLids smugLids(double ew, double eh) {
  final rx = ew / 2 * 1.08, ry = eh / 2 * 0.9;
  final lid = -ry * 0.1;
  return EyeLids(
    rx: rx + 1,
    inY: lid - 1.2,
    topY: lid - 1.4,
    outY: lid - 1.4,
    lowY: ry + 0.5,
    shutIn: lid + ry * 0.55,
    shutMid: lid + ry * 0.7,
    shutOut: lid + ry * 0.4,
  );
}

// ---------------------------------------------------------------------------
// round00s

/// Simple round 00s eyes: a wide oval in a thin ring, heavier over the
/// top, a big flat iris with one square light, no lashes.
void _round00s(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex0,
  double ey0,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  // (On whole texels, like the round family: the ring stays whole.)
  final ex = ex0.roundToDouble(), ey = ey0.roundToDouble();
  final rx = (ew * 0.5).roundToDouble(), ry = (eh * 0.42).roundToDouble();
  if (mode == EyeMode.shut || mode == EyeMode.cheeks) {
    final up = mode == EyeMode.cheeks ? -1.0 : 1.0;
    p.path(
      [
        (ex - rx, ey + up * ry * 0.3),
        (ex - rx * 0.5, ey - up * ry * 0.12),
        (ex + rx * 0.5, ey - up * ry * 0.12),
        (ex + rx, ey + up * ry * 0.3),
      ],
      c.line,
      width: 1.6,
    );
    return;
  }
  bool white(double x, double y) => _inEllipse(x, y, ex, ey + 0.5, rx, ry);
  p.shape(
    ex - rx - 2,
    ey - ry - 2,
    ex + rx + 2,
    ey + ry + 2,
    (x, y) => _inEllipse(x, y, ex, ey + 0.5, rx + 1, ry + 1) && !white(x, y),
    c.line,
  );
  p.shape(
    ex - rx - 2,
    ey - ry - 2.5,
    ex + rx + 2,
    ey - ry * 0.3,
    (x, y) => _inEllipse(x, y, ex, ey + 0.5, rx + 1.4, ry + 1.9),
    c.line,
  );
  p.shape(ex - rx, ey - ry, ex + rx, ey + ry + 1, white, _white);
  p.shape(ex - rx, ey - ry, ex + rx, ey - ry * 0.5, white, _shade);
  final ix = ex - d * 0.5 + look.gazeX, iy = ey + 0.6 + look.gazeY;
  final irx = rx * 0.68 * eye.pupil, iry = ry * 0.86 * eye.pupil;
  bool rim(double x, double y) =>
      white(x, y) && _inEllipse(x, y, ix, iy, irx, iry);
  bool inner(double x, double y) =>
      white(x, y) && _inEllipse(x, y, ix, iy, irx - 0.8, iry - 0.8);
  final x0 = ex - rx, x1 = ex + rx, y0 = ey - ry, y1 = ey + ry + 1;
  p.shape(x0, y0, x1, y1, rim, shadeColor(c.eye, 0.4));
  p.shape(x0, y0, x1, y1, inner, c.eye);
  p.shape(x0, y0, x1, iy - iry * 0.3, inner, shadeColor(c.eye, 0.6));
  final pupil = shadeColor(c.eye, 0.16);
  if (!paintPupil(p, s, inner, ix, iy, irx, iry, pupil)) {
    p.shape(
      x0,
      y0,
      x1,
      y1,
      (x, y) => inner(x, y) && _inEllipse(x, y, ix, iy, irx * 0.42, iry * 0.46),
      pupil,
    );
  }
  if (!paintHighlight(p, s, ix, iy, irx, iry)) {
    final hx = (ix - d * irx * 0.7).roundToDouble(),
        hy = (iy - iry * 0.75).roundToDouble();
    p.rect(hx - 1, hy, hx + 1, hy + 2, _white);
  }
}

EyeLids round00sLids(double ew, double eh) {
  final rx = (ew * 0.5).roundToDouble(), ry = (eh * 0.42).roundToDouble();
  return EyeLids(
    rx: rx + 0.8,
    inY: 0.2,
    topY: -ry - 1.4,
    outY: 0.2,
    lowY: ry + 0.5,
    shutIn: ry * 0.3,
    shutMid: -ry * 0.12,
    shutOut: ry * 0.3,
    smileShut: true,
  );
}

// ---------------------------------------------------------------------------
// gleamOval

/// Tall oval eyes with a coloured gleam: a slim lid over a tall white, a
/// tall iris with a warm crescent of light low in it, one fine flick.
void _gleamOval(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 0.82, ry = eh / 2 * 1.12;
  if (mode == EyeMode.shut) {
    p.path(
      [
        (ex - rx, ey + ry * 0.1),
        (ex - rx * 0.5, ey + ry * 0.4),
        (ex + rx * 0.5, ey + ry * 0.4),
        (ex + rx, ey + ry * 0.1),
      ],
      c.line,
      width: 1.5,
    );
    if (s.head.ownLashes) {
      p.line(
        ex + d * rx,
        ey + ry * 0.1,
        ex + d * (rx + 1.8),
        ey + ry * 0.4,
        c.line,
      );
    }
    return;
  }
  bool white(double x, double y) =>
      _inEllipse(x, y, ex, ey + 0.5, rx - 0.2, ry - 0.5);
  // A slim dark lid over the top, a fine rim round the rest.
  p.shape(
    ex - rx - 1.5,
    ey - ry - 1.5,
    ex + rx + 1.5,
    ey + ry + 1.5,
    (x, y) =>
        _inEllipse(x, y, ex, ey + 0.5, rx + 0.5, ry + 0.3) && !white(x, y),
    mixColor(c.line, c.skinShade, 0.3),
  );
  p.shape(
    ex - rx - 1.5,
    ey - ry - 1.5,
    ex + rx + 1.5,
    ey - ry * 0.15,
    (x, y) => _inEllipse(x, y, ex, ey + 0.5, rx + 0.8, ry + 1.0),
    c.line,
  );
  if (s.head.ownLashes && !_lidDown(eye)) {
    p.poly([
      (ex + d * rx * 0.6, ey - ry * 0.78),
      (ex + d * (rx + 2.4), ey - ry * 1.0),
      (ex + d * (rx + 0.4), ey - ry * 0.3),
    ], s.head.lashOr(c.line));
  }
  p.shape(ex - rx, ey - ry, ex + rx, ey + ry + 1, white, _white);
  p.shape(ex - rx, ey - ry, ex + rx, ey - ry * 0.45, white, _shade);
  final ix = ex - d * 0.25 + look.gazeX, iy = ey + 0.8 + look.gazeY;
  final irx = ew * 0.3 * eye.pupil, iry = eh * 0.5 * eye.pupil;
  bool rim(double x, double y) =>
      white(x, y) && _inEllipse(x, y, ix, iy, irx, iry);
  bool inner(double x, double y) =>
      white(x, y) && _inEllipse(x, y, ix, iy, irx - 0.9, iry - 0.9);
  final x0 = ex - rx, x1 = ex + rx, y0 = ey - ry, y1 = ey + ry + 1;
  p.shape(x0, y0, x1, y1, rim, shadeColor(c.eye, 0.36));
  p.shape(x0, y0, x1, y1, inner, c.eye);
  p.shape(x0, y0, x1, iy - iry * 0.1, inner, shadeColor(c.eye, 0.6));
  // The gleam: a crescent of another colour low in the iris.
  final gleam = mixColor(c.eye, 0xFFFFF0A0, 0.72);
  p.shape(
    x0,
    iy + iry * 0.15,
    x1,
    y1,
    (x, y) =>
        inner(x, y) &&
        _inEllipse(x, y, ix, iy + iry * 0.55, irx * 0.8, iry * 0.42),
    gleam,
  );
  final pupil = shadeColor(c.eye, 0.16);
  if (!paintPupil(p, s, inner, ix, iy - iry * 0.1, irx, iry, pupil)) {
    p.shape(
      x0,
      y0,
      x1,
      y1,
      (x, y) =>
          inner(x, y) &&
          _inEllipse(x, y, ix, iy - iry * 0.1, irx * 0.34, iry * 0.38),
      pupil,
    );
  }
  if (!paintHighlight(p, s, ix, iy, irx, iry)) {
    if (p.middleEye) {
      // (A middle eye: the one light, high on the middle line.)
      p.ellipse(ex + look.gazeX, iy - iry * 0.5, 1.2, 1.4, _white);
    } else {
      p.ellipse(ix + d * irx * 0.35, iy - iry * 0.5, 1.1, 1.3, _white);
      p.rect(
        ix - d * irx * 0.3 - 0.5,
        iy + iry * 0.55,
        ix - d * irx * 0.3 + 0.5,
        iy + iry * 0.55 + 1,
        _white,
      );
    }
  }
  p.line(
    ex + d * rx * 0.1,
    ey + ry + 0.5,
    ex + d * rx * 0.85,
    ey + ry * 0.7,
    mixColor(c.skinShade, c.line, 0.4),
    width: 0.9,
  );
  if (mode == EyeMode.cheeks) _cheeks(p, c, ex, ey, rx, ry);
}

EyeLids gleamLids(double ew, double eh) {
  final rx = ew / 2 * 0.82, ry = eh / 2 * 1.12;
  return EyeLids(
    rx: rx + 0.6,
    inY: 0,
    topY: -ry - 0.8,
    outY: 0,
    lowY: ry + 0.5,
    shutIn: ry * 0.1,
    shutMid: ry * 0.4,
    shutOut: ry * 0.1,
  );
}

// ---------------------------------------------------------------------------
// wingLash

/// Wing-lash eyes: a thick black wing swept out from the outer corner, a
/// wash of colour on the lid above, a plain iris with one light.
void _wingLash(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.02, ry = eh / 2 * 0.9;
  final inX = ex - d * rx, outX = ex + d * rx;
  final ink = s.head.lashOr(c.line);
  void wing(double oy) => p.poly([
    (ex + d * rx * 0.3, oy - 0.2),
    (outX + d * 4.2, oy - ry * 0.3 - 1.4),
    (outX + d * 4.6, oy - ry * 0.05),
    (outX + d * 0.9, oy + 1.2),
  ], ink);
  // The lid's colour, above the eye (the mark colour, else violet).
  final tint = mixColor(s.head.markColor ?? 0xFF9A6AE8, c.skin, 0.4);
  if (mode == EyeMode.shut) {
    // (Shut, the colour lies on the lid, right down to its line.)
    double lineY(double x) {
      final u = ((x - ex) / (d * rx)).clamp(-1.0, 1.0);
      return u < 0
          ? ey + 0.1 + (ry * 0.45 - 0.1) * (1 + u)
          : ey + ry * 0.45 - (ry * 0.45 + 0.1) * u;
    }

    p.shape(
      ex - rx - 1,
      ey - ry,
      ex + rx + 2,
      ey + ry * 0.5,
      (x, y) =>
          y < lineY(x) &&
          _inEllipse(x, y, ex + d * 0.6, ey + ry * 0.1, rx * 0.9, ry * 0.6),
      tint,
    );
    p.path(
      [(inX, ey + 0.1), (ex, ey + ry * 0.45), (outX, ey - 0.1)],
      c.line,
      width: 1.8,
    );
    if (s.head.ownLashes) wing(ey - 0.1);
    return;
  }
  p.shape(
    ex - rx - 1,
    ey - ry * 1.7,
    ex + rx + 2,
    ey - ry * 0.35,
    (x, y) =>
        _inEllipse(x, y, ex + d * 0.6, ey - ry * 0.3, rx * 0.95, ry * 1.0),
    tint,
  );
  bool white(double x, double y) =>
      _inEllipse(x, y, ex, ey + 0.4, rx - 0.2, ry - 0.3);
  p.shape(
    ex - rx - 1.5,
    ey - ry - 2,
    ex + rx + 1.5,
    ey - ry * 0.1,
    (x, y) => _inEllipse(x, y, ex, ey + 0.4, rx + 0.9, ry + 1.2),
    c.line,
  );
  if (s.head.ownLashes && !_lidDown(eye)) wing(ey - ry * 0.75);
  p.shape(ex - rx, ey - ry, ex + rx, ey + ry + 1, white, _white);
  p.shape(ex - rx, ey - ry, ex + rx, ey - ry * 0.4, white, _shade);
  final ix = ex - d * 0.3 + look.gazeX, iy = ey + 0.6 + look.gazeY;
  final irx = ew * 0.33 * eye.pupil, iry = eh * 0.42 * eye.pupil;
  _iris(p, c.eye, white, ix, iy, irx, iry, glow: 0.4, spec: s);
  if (!paintHighlight(p, s, ix, iy, irx, iry)) {
    final hx = (ix - d * irx * 0.65).roundToDouble(),
        hy = (iy - iry * 0.55).roundToDouble();
    p.rect(hx, hy, hx + 2, hy + 1.5, _white);
  }
  p.path(
    [
      (ex - d * rx * 0.2, ey + ry + 0.5),
      (ex + d * rx * 0.5, ey + ry + 0.6),
      (outX, ey + ry * 0.5),
    ],
    mixColor(c.line, c.skinShade, 0.4),
    width: 1,
  );
  if (mode == EyeMode.cheeks) _cheeks(p, c, ex, ey, rx, ry);
}

EyeLids wingLids(double ew, double eh) {
  final rx = ew / 2 * 1.02, ry = eh / 2 * 0.9;
  return EyeLids(
    rx: rx + 0.8,
    inY: 0.1,
    topY: -ry - 1.2,
    outY: -0.1,
    lowY: ry + 0.5,
    shutIn: 0.1,
    shutMid: ry * 0.45,
    shutOut: -0.1,
  );
}

/// The second batch of eye shapes.
const faceEyeParts2 = <EyePart>[
  EyePart(
    id: 'cel80s',
    label: 'Round cel (80s)',
    style: EyeStyle.tall,
    paint: _cel80s,
    lids: cel80sLids,
  ),
  EyePart(
    id: 'fierce',
    label: 'Glossy and fierce',
    style: EyeStyle.sharp,
    paint: _fierce,
    lids: fierceLids,
  ),
  EyePart(
    id: 'smugLid',
    label: 'Half-lid smug',
    style: EyeStyle.tall,
    paint: _smugLid,
    lids: smugLids,
  ),
  EyePart(
    id: 'round00s',
    label: 'Simple round (00s)',
    style: EyeStyle.round,
    paint: _round00s,
    lids: round00sLids,
  ),
  EyePart(
    id: 'gleamOval',
    label: 'Tall oval, coloured gleam',
    style: EyeStyle.tall,
    paint: _gleamOval,
    lids: gleamLids,
  ),
  EyePart(
    id: 'wingLash',
    label: 'Wing lash',
    style: EyeStyle.sharp,
    paint: _wingLash,
    lids: wingLids,
  ),
];
