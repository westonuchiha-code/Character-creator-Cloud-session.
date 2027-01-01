part of 'ps2_paint.dart';

// The tops with no sleeves: how each is cut away round the neck and the
// arms, its straps, and what is tied, laced or hung on it.

// One side of such a top, seen from the front and from behind: points
// across from the middle and up from the chest's height (metres on her
// figure), and its straps (from, to, half as wide as they are).
class _Cut {
  const _Cut(this.front, this.back, {this.straps = const [], this.tie = 0});
  final List<double> front, back;
  final List<(bool, double, double, double, double, double)> straps;

  /// Tied behind the neck: how wide the band there is.
  final double tie;
}

const _down = [0.35, 0.045, 0.35, -9.0, -0.05, -9.0];

const _strapCuts = <LowTopLine, _Cut>{
  LowTopLine.waistcoat: _Cut(
    [
      -0.05, 0.128, 0, 0.128, 0.03, 0.135, 0.044, 0.152, 0.05, 0.2, //
      0.108, 0.2, 0.108, 0.13, 0.116, 0.078, 0.135, 0.045, ..._down,
    ],
    [
      -0.05, 0.2, 0, 0.2, 0.05, 0.2, 0.108, 0.2, 0.11, 0.12, //
      0.12, 0.072, 0.135, 0.045, ..._down,
    ],
  ),
  LowTopLine.cami: _Cut(
    [
      -0.05, 0.056, 0, 0.056, 0.05, 0.062, 0.08, 0.08, 0.091, 0.08, //
      0.112, 0.058, 0.135, 0.045, ..._down,
    ],
    [-0.05, 0.04, 0.06, 0.04, 0.135, 0.045, ..._down],
    straps: [
      (true, 0.0855, 0.07, 0.083, 0.17, 0.0042),
      (false, 0.075, 0.035, 0.083, 0.17, 0.0042),
    ],
  ),
  LowTopLine.sweetheart: _Cut(
    [
      -0.05, 0.03, 0, 0.03, 0.022, 0.05, 0.05, 0.068, 0.08, 0.082, //
      0.092, 0.082, 0.113, 0.06, 0.135, 0.045, ..._down,
    ],
    [-0.05, 0.02, 0.06, 0.022, 0.12, 0.04, 0.135, 0.045, ..._down],
    straps: [
      (true, 0.086, 0.07, 0.083, 0.17, 0.0048),
      (false, 0.072, 0.015, 0.083, 0.17, 0.0048),
    ],
  ),
  LowTopLine.heart: _Cut(
    [
      -0.05, 0.05, 0, 0.05, 0.022, 0.07, 0.05, 0.09, 0.076, 0.104, //
      0.092, 0.1, 0.113, 0.068, 0.135, 0.045, ..._down,
    ],
    [-0.05, 0.02, 0.06, 0.022, 0.12, 0.04, 0.135, 0.045, ..._down],
    straps: [
      (true, 0.084, 0.09, 0.083, 0.17, 0.008),
      (false, 0.072, 0.015, 0.083, 0.17, 0.008),
    ],
  ),
  LowTopLine.tank: _Cut(
    [
      -0.05, 0.062, 0, 0.062, 0.032, 0.07, 0.052, 0.096, 0.062, 0.14, //
      0.064, 0.2, 0.099, 0.2, 0.102, 0.13, 0.114, 0.08, 0.135, 0.045, ..._down,
    ],
    [
      -0.05, 0.07, 0, 0.07, 0.036, 0.08, 0.056, 0.112, 0.064, 0.2, //
      0.099, 0.2, 0.102, 0.12, 0.116, 0.072, 0.135, 0.045, ..._down,
    ],
  ),
  LowTopLine.square: _Cut(
    [
      -0.05, 0.05, 0, 0.05, 0.066, 0.05, 0.07, 0.058, 0.074, 0.2, //
      0.11, 0.2, 0.111, 0.13, 0.12, 0.075, 0.137, 0.04, ..._down,
    ],
    [
      -0.05, 0.062, 0, 0.062, 0.062, 0.062, 0.07, 0.072, 0.074, 0.2, //
      0.11, 0.2, 0.111, 0.12, 0.12, 0.072, 0.137, 0.04, ..._down,
    ],
  ),
  LowTopLine.oneShoulder: _Cut(
    [
      -0.05, 0.05, 0, 0.05, 0.026, 0.058, 0.05, 0.088, 0.062, 0.2, //
      0.108, 0.2, 0.108, 0.13, 0.116, 0.075, 0.135, 0.045, ..._down,
    ],
    [
      -0.05, 0.036, 0, 0.036, 0.034, 0.05, 0.054, 0.1, 0.062, 0.2, //
      0.108, 0.2, 0.108, 0.12, 0.118, 0.072, 0.135, 0.045, ..._down,
    ],
  ),
  LowTopLine.butterfly: _Cut(
    [
      -0.02, 0.016, 0, 0.02, 0.016, 0.02, 0.04, 0.052, 0.088, 0.092, //
      0.13, 0.088, 0.137, 0.045, 0.122, 0.006, 0.1, -0.012, 0.114, -0.04, //
      0.098, -0.078, 0.062, -0.092, 0.03, -0.08, 0.01, -0.05, 0, -0.058, //
      -0.02, -0.056,
    ],
    [9, 9, 9.1, 9, 9, 9.1],
    straps: [(true, 0.092, 0.08, 0.05, 0.203, 0.0055)],
    tie: 0.0055,
  ),
  LowTopLine.bat: _Cut(
    [
      -0.05, 0.046, 0, 0.046, 0.008, 0.066, 0.016, 0.05, 0.034, 0.062, //
      0.064, 0.076, 0.092, 0.1, 0.112, 0.074, 0.137, 0.052, 0.137, -0.05, //
      0.122, -0.064, 0.108, -0.05, 0.088, -0.082, 0.064, -0.058, 0.04, //
      -0.086, 0.02, -0.062, 0, -0.078, -0.05, -0.078,
    ],
    [9, 9, 9.1, 9, 9, 9.1],
    straps: [(true, 0.09, 0.085, 0.05, 0.203, 0.006)],
    tie: 0.006,
  ),
  LowTopLine.flames: _Cut(
    [
      -0.05, 0.02, 0, 0.02, 0.012, 0.03, 0.022, 0.066, 0.03, 0.042, //
      0.044, 0.1, 0.05, 0.062, 0.066, 0.132, 0.074, 0.076, 0.09, 0.142, //
      0.098, 0.07, 0.112, 0.1, 0.12, 0.054, 0.137, 0.04, 0.137, -0.066, //
      -0.05, -0.066,
    ],
    [9, 9, 9.1, 9, 9, 9.1],
    straps: [(true, 0.088, 0.12, 0.05, 0.203, 0.0058)],
    tie: 0.0058,
  ),
  LowTopLine.high: _Cut(
    [
      -0.05, 0.128, 0, 0.128, 0.03, 0.135, 0.048, 0.152, 0.056, 0.2, //
      0.1, 0.2, 0.1, 0.13, 0.112, 0.078, 0.135, 0.045, ..._down,
    ],
    [
      -0.05, 0.13, 0, 0.13, 0.03, 0.138, 0.048, 0.154, 0.057, 0.2, 0.1, 0.2, //
      0.102, 0.12, 0.116, 0.072, 0.135, 0.045, ..._down,
    ],
  ),
  LowTopLine.vest: _Cut(
    [
      -0.05, -0.045, 0.004, -0.045, 0.034, 0.05, 0.058, 0.15, 0.062, 0.2, //
      0.102, 0.2, 0.104, 0.13, 0.114, 0.08, 0.135, 0.045, ..._down,
    ],
    [
      -0.05,
      0.112,
      0,
      0.112,
      0.03,
      0.12,
      0.05,
      0.142,
      0.062,
      0.2,
      0.102,
      0.2, //
      0.104, 0.12, 0.116, 0.072, 0.135, 0.045, ..._down,
    ],
  ),
  LowTopLine.halter: _Cut(
    [
      -0.05, 0.022, 0, 0.022, 0.03, 0.09, 0.044, 0.2, 0.058, 0.2, //
      0.082, 0.11, 0.108, 0.06, 0.135, 0.03, 0.35, 0.03, 0.35, -9, -0.05, -9,
    ],
    [
      -0.05, -0.012, 0.07, -0.008, 0.12, 0.016, 0.135, 0.03, 0.35, 0.03, //
      0.35, -9, -0.05, -9,
    ],
    straps: [(true, 0.053, 0.16, 0.05, 0.203, 0.007)],
    tie: 0.007,
  ),
  LowTopLine.tieFront: _Cut(
    [
      -0.05, -0.04, 0.004, -0.04, 0.03, 0.04, 0.044, 0.2, 0.058, 0.2, //
      0.084, 0.1, 0.11, 0.045, 0.135, 0.018, 0.35, 0.018, 0.35, -9, -0.05, -9,
    ],
    [
      -0.05, -0.03, 0.07, -0.028, 0.12, 0, 0.135, 0.018, 0.35, 0.018, //
      0.35, -9, -0.05, -9,
    ],
    straps: [(true, 0.053, 0.16, 0.05, 0.203, 0.007)],
    tie: 0.007,
  ),
  LowTopLine.strings: _Cut(
    [
      0.01, -0.068, 0.022, -0.02, 0.044, 0.05, 0.059, 0.1, 0.068, 0.1, //
      0.09, 0.05, 0.118, 0.008, 0.134, -0.03, 0.136, -0.068,
    ],
    [9, 9, 9.1, 9, 9, 9.1],
    straps: [(true, 0.0635, 0.09, 0.05, 0.203, 0.0042)],
    tie: 0.0042,
  ),
  LowTopLine.disc: _Cut(
    [
      -0.05,
      -0.067,
      0,
      -0.067,
      0.0417,
      -0.0622,
      0.0784,
      -0.0485,
      0.1057,
      -0.0275,
      0.1201,
      -0.0017,
      0.1201,
      0.0257,
      0.1057,
      0.0515,
      0.0784,
      0.0725,
      0.0417,
      0.0862,
      0,
      0.091,
      -0.05,
      0.091,
    ],
    [9, 9, 9.1, 9, 9, 9.1],
    straps: [(true, 0.034, 0.085, 0.05, 0.203, 0.0075)],
    tie: 0.014,
  ),
  LowTopLine.strapless: _Cut(
    [
      -0.05, 0.05, 0, 0.05, 0.04, 0.058, 0.08, 0.066, 0.115, 0.056, //
      0.135, 0.045, ..._down,
    ],
    [-0.05, 0.036, 0.08, 0.038, 0.135, 0.045, ..._down],
  ),
};

// What is only a piece in front, on a band round behind; what keeps its
// points.
const _backless = {LowTopLine.butterfly, LowTopLine.bat, LowTopLine.flames};
const _sharp = {LowTopLine.bat, LowTopLine.flames};

// The cuts with their corners rounded.
final _roundCuts = {
  for (final MapEntry(key: line, value: cut) in _strapCuts.entries)
    line: _Cut(
      _sharp.contains(line) ? cut.front : _rounded(cut.front),
      _rounded(cut.back),
      straps: cut.straps,
      tie: cut.tie,
    ),
};

List<double> _rounded(List<double> v) {
  var a = v;
  for (var k = 0; k < 2; k++) {
    final n = a.length ~/ 2;
    a = [
      for (var i = 0; i < n; i++)
        for (final t in const [0.25, 0.75])
          for (final o in const [0, 1])
            a[i * 2 + o] * (1 - t) + a[(i + 1) % n * 2 + o] * t,
    ];
  }
  return a;
}

extension _StrapPaint on _Ps2Painter {
  // A height over the chest on her figure, on this one.
  double _upTo(double v) => f.chestY + v * (f.shoulderY - f.chestY) / 0.149;

  // How far inside its edge a place on a sleeveless top is (outside it:
  // below 0), and whether that is a strap.
  (double, bool) _strapAt(LowTopLine line, _At p) {
    if (line == LowTopLine.oneShoulder && p.x > 0) {
      return _strapAt(LowTopLine.strapless, p);
    }
    final cut = _roundCuts[line]!;
    final front = p.nz > 0;
    final v = (p.y - f.chestY) / (f.shoulderY - f.chestY) * 0.149;
    // (Wide shoulders and a broad neck set its straps further out.)
    final broad = cut.tie > 0 ? 1.0 : f.shoulderX / (0.162 * s);
    final x = p.x.abs() / s / (1 + (broad - 1) * rSmooth(0.05, 0.14, v));
    // (Over the top of the shoulder it runs straight on, from the front's
    // edges to the back's; what is tied behind the neck ends below that.)
    final h = cut.tie > 0 ? v : math.min(v, 0.158);
    var body = -_poly(front ? cut.front : cut.back, x, h) * s;
    if (v > h) {
      final other = -_poly(front ? cut.back : cut.front, x, h) * s;
      final k = line == LowTopLine.waistcoat
          ? 0.0
          : 0.5 * rSmooth(0.158, 0.19, v);
      body = math.min(body + (other - body) * k, (p.row - 0.15) * 0.04);
    }
    var strap = -1.0;
    for (final (ahead, ax, ay, bx, by, w) in cut.straps) {
      if (ahead != front && (v < 0.155 || cut.tie > 0)) continue;
      strap = math.max(strap, (w - _seg(x, h, ax, ay, bx, by)) * s);
    }
    if (cut.tie > 0 && (!front || x > 0.046) && p.row < 1) {
      // (Round the foot of the neck: as wide on its slope as on the back.)
      final steep = math.max(0.3, math.sqrt(1 - p.ny * p.ny));
      strap = math.max(strap, (cut.tie - (v - 0.203).abs() / steep) * s);
    }
    if (line == LowTopLine.disc) {
      // (Its string round behind.)
      if (!front || x > 0.1) {
        strap = math.max(strap, (0.0055 - (v - 0.012).abs()) * s);
      }
    }
    if (_backless.contains(line) && (!front || x > 0.115)) {
      // (Its band round behind.)
      strap = math.max(strap, (0.008 - (v - 0.03).abs()) * s);
    }
    if (line == LowTopLine.strings) {
      // (Its string round the ribs.)
      strap = math.max(strap, (0.0045 - (v + 0.064).abs()) * s);
    }
    return body >= strap ? (body, false) : (strap, true);
  }

  // What hangs from its front, over it and over what is under it: the
  // colour there, or null.
  _Rgb? _hanging(LowTopLook w, _At p) {
    if (_harnessOver(w, p) case final on?) return on;
    final has = w.sewn.contains;
    if (p.nz <= 0 || p.x.abs() > 0.09 * s) return null;
    final x = p.x / s, v = (p.y - _upTo(0)) / s;
    final main = _topColour(ColorChannel.top);
    final l = _Ps2Painter.lit(p) + 0.05;
    if (has(LowTopSewn.knot)) {
      // (Two ends, one longer, out of a knot.)
      for (final (end, k) in const [
        ([-0.007, -0.05, 0.009, -0.052, -0.02, -0.168, -0.044, -0.152], 1.0),
        ([-0.005, -0.052, 0.01, -0.048, 0.05, -0.134, 0.026, -0.148], 0.9),
      ]) {
        final d = _poly(end, x, v);
        if (d < 0) {
          final fold = 0.09 * math.sin((x + v * 0.25) * 620);
          final edge = 0.2 * rSmooth(-0.004, 0, d);
          return _topCloth(w, main, x, v, l * k + fold - edge);
        }
      }
      final kx = x / 0.0175, ky = (v + 0.046) / 0.015;
      final r = kx * kx + ky * ky;
      if (r < 1) {
        return _topCloth(w, main, x, v, l + 0.08 + 0.12 * ky - 0.36 * r * r);
      }
    }
    if (has(LowTopSewn.bow)) {
      // (Two loops and two strings.)
      final c = _topColour(ColorChannel.trim);
      final ax = x.abs();
      final lx = (ax - 0.017) / 0.0155, ly = (v + 0.061 + 0.18 * ax) / 0.0075;
      final loop = (math.sqrt(lx * lx + ly * ly) - 0.8).abs();
      final d = math.min(
        _seg(x, v, -0.002, -0.066, -0.014, -0.125),
        _seg(x, v, 0.002, -0.066, 0.011, -0.138),
      );
      if (loop < 0.24 || d < 0.0028) {
        return _mul(c, l);
      }
    }
    return null;
  }

  // The shade beside what hangs there.
  double _hangShade(LowTopLook w, _At p) {
    if (p.nz <= 0 || !w.sewn.contains(LowTopSewn.knot)) return 0;
    final x = p.x / s, v = (p.y - _upTo(0)) / s;
    final d = math.min(
      _seg(x, v, 0, -0.05, -0.03, -0.158),
      _seg(x, v, 0.002, -0.05, 0.037, -0.138),
    );
    return 0.16 * rSmooth(0.024, 0.008, d);
  }

  // The skin or the trousers seen between a fringe's strands.
  _Rgb _behindFringe(_At p) {
    if (m.wear.skirt != null && p.y < f.hipsY + 0.045) {
      // (The skirt it hangs over.)
      return _mul(
        own(PartSlot.bottom, ColorChannel.bottom),
        _Ps2Painter.lit(p) * 0.85,
      );
    }
    if (jeans._under case final under?) {
      return _mul(_wearing(under, p, bareLight(p)), 0.86);
    }
    final belt = f.hipsY - 0.004 + m.bottom.rise;
    if (p.y > belt) return skinLit(skinLight(p) - _skinMarks(p) - 0.08);
    return _mul(jeansHips(p, f.hipsY - 0.004, belt: true), 0.86);
  }

  // A fringe hanging from [from] down to a ragged end round [to], [u]
  // round: its colour, [behind] between its strands.
  _Rgb _fringe(
    _Rgb c,
    _At p,
    double u,
    double from,
    double to,
    double l,
    _Rgb Function() behind,
  ) {
    final cell = from < f.chestY ? 0.026 : 0.017;
    final i = (u / cell).floor(), t = u / cell - i;
    final h = _hash(i, 5), swing = 0.16 * math.sin(p.y * 26 + h * 9);
    final end = rSmooth(-0.002, 0.002, p.y - to - h * 0.07);
    final gap = (t - 0.5 - swing * rSmooth(from, to, p.y)).abs();
    final open = 0.42 - 0.18 * rSmooth(from, to, p.y);
    final on = p.y > from - 0.006
        ? 1.0
        : end * rSmooth(open + 0.07, open - 0.07, gap);
    if (on == 0) return behind();
    final lit = l + 0.22 - 0.9 * gap - 0.16 * h;
    final strand = _topCloth(
      const LowTopLook(),
      c,
      u,
      p.y,
      lit.clamp(0.35, 1.15),
    );
    return on == 1 ? strand : _mix(behind(), strand, on);
  }

  // The bones, laces and busk of a corset in the colour [c]: that colour
  // and its light with them.
  (_Rgb, double) _corset(LowTopLook w, _At p, double u, _Rgb c, double l) {
    final has = w.sewn.contains;
    final front = p.nz > 0, ax = p.x.abs() / s;
    final metal = _topColour(ColorChannel.trim);
    final v = p.y / s;
    // (Bones: up from the waist, fanning out over the chest.)
    final wide = 0.72 + 0.28 * rSmooth(f.spineY, f.chestY, p.y);
    for (final b in const [0.045, 0.088, 0.13]) {
      final d = (u.abs() / s - b * wide).abs();
      l += _Ps2Painter.crease((d - 0.0035).abs(), 0.0018, 0.13);
      l += 0.05 * rBell(d, 0.003);
    }
    if (has(LowTopSewn.laces) ? true : !front) {
      // Two rows of eyelets with a lace crossing between them.
      const step = 0.032;
      final half = 0.02 + (front ? 0 : 0.004);
      final t = (v / step) % 1.0;
      final e = math.sqrt(
        math.pow(ax - half, 2) + math.pow((t - 0.5) * step, 2),
      );
      if (ax < half + 0.006) l -= 0.1;
      final cross = ((t * 2 - 1).abs() - ax / half).abs() * step * 0.4;
      if (ax < half && cross < 0.0028) {
        c = metal;
        l += 0.12;
      }
      if (e < 0.005) {
        c = metal;
        l = e < 0.002 ? 0.4 : 1.0;
      }
    }
    if (front && has(LowTopSewn.busk)) {
      l += _Ps2Painter.crease((p.x / s).abs(), 0.002, 0.25);
      l += _Ps2Painter.crease((ax - 0.012).abs(), 0.002, 0.12);
      final t = (v / 0.034) % 1.0 - 0.5;
      if (ax < 0.0075 && (t * 0.034).abs() < 0.0034) {
        c = metal;
        l = 1.05 - 40 * ax;
      }
    }
    return (c, l);
  }

  // A swimsuit from the hips down, its print and its edges running on, and
  // the bare skin beside it.
  _Rgb _swimsuit(_At p) {
    final look = (m.wear.at(PartSlot.top)!.paint as LowTopPaint).look!;
    const pair = LowUnder(high: 0.3, side: -0.028, curved: true);
    final ax = p.x.abs(), fore = rSmooth(-0.035, 0.035, p.z);
    final line = _opening(pair, ax, fore);
    final slope = (_opening(pair, ax + 0.004, fore) - line) / 0.004;
    final up = (p.y - line) / math.sqrt(1 + slope * slope);
    final l = p.sheet.name == 'trunk'
        ? bareLight(p)
        : _Ps2Painter.lit(p) + seatLight(p);
    _Rgb skin(double off) => skinLit(
      l + skinOver(p) - _skinMarks(p) - 0.13 * rSmooth(0.007, 0.0, off),
    );
    if (up < 0) return skin(-up);
    final u = _TrouserPaint._across(p) * (p.x < 0 ? -1 : 1);
    var c = _topWeave(look, u, f.neckY - p.y);
    var k = f.female ? math.max(l, 0.55 + 0.21 * rSmooth(-0.2, -0.7, p.ny)) : l;
    if (look.trims.contains(LowTopTrim.bodyBands)) {
      c = _topColour(ColorChannel.accent);
    }
    // (None across the bottom, between the legs.)
    final open = rSmooth(0.024 * s, 0.036 * s, ax);
    final near = up / s;
    if (look.trims.contains(LowTopTrim.zigEdge)) {
      final tooth = 0.0085 * ((u / s / 0.017) % 1.0 - 0.5).abs() * 2;
      if (near < (0.0095 + tooth) * open) {
        c = _topColour(near < 0.0045 ? ColorChannel.trim : ColorChannel.accent);
      }
    } else if (near < look.bound * open) {
      c = _topColour(ColorChannel.trim);
    }
    k -= 0.13 * rBell(near - math.max(look.bound, 0.007), 0.0025) * open;
    final cloth = _topCloth(look, c, p.x, p.y, k + 0.03);
    return _mix(skin(0), cloth, rSmooth(0.0, 0.0045, up));
  }

  /// A leotard over close leggings or bare legs: high at the hip, down to
  /// between the legs. Null outside it.
  _Rgb? suit(_At p) {
    final cut = m.top.shape;
    if (cut == null || !cut.suit || !m.suited) return null;
    if (cut.swim && m.bottom.bare) return _swimsuit(p);
    final ax = p.x.abs() / s, low = m.crotchTop;
    final top = f.hipsY + 0.012 * s;
    final v = ((p.y - low) / (top - low));
    final wide = p.nz > 0
        ? rTab(const [-0.3, 0.022, 0, 0.024, 0.3, 0.05, 0.7, 0.115, 1, 0.19], v)
        : rTab(const [-0.3, 0.03, 0, 0.05, 0.3, 0.095, 0.7, 0.145, 1, 0.19], v);
    final d = wide - ax;
    if (d < 0 || v < -0.4) return null;
    var l = p.sheet.name == 'trunk'
        ? bareLight(p) + seatLight(p) * 0.35
        : _Ps2Painter.lit(p) + seatLight(p) * 0.35;
    if (d < 0.006) l -= 0.1;
    return _topCloth(
      const LowTopLook(),
      _topColour(ColorChannel.top),
      p.x,
      p.y,
      l + 0.03,
    );
  }
}
