// The realistic bodies from the waist to the tops of the thighs, made
// as one piece: the pelvis's own mass, the two thighs coming up into it
// and the two halves of the seat are each a solid form, melted together
// into one skin (so its cross-sections are whatever closed curves those
// make: a round-cornered box at the hips, a figure of eight at the
// groin, two rounds below), and every corner of the trunk's low rows
// and the legs' top rows is put on that skin.
//
// The rows there are not level rings: they dip to the middle, front and
// back, so the trunk's last row is the two leg openings (low between
// the legs, higher over each hip), and a leg's first ring is one of
// them closed under the trunk by the seam's corner. Two thighs so leave
// one pelvis with a round saddle between them.
import 'dart:math' as math;

import 'body_figure.dart';
import 'body_shape.dart';

/// A figure's hips as measured: the forms the skin is melted from.
class RHips {
  const RHips({
    required this.core,
    required this.thigh,
    required this.cap,
    required this.seat,
    this.pouch = const [],
    this.melt = 0.22,
    this.seatMelt = 0.2,
    this.sideRise = 0.034,
    this.midRise = 0.007,
  });

  /// The pelvis's own mass, between the thighs and up into the trunk:
  /// rows of (y, half width, front, back, widest line's z, squareness),
  /// from its tip under the crotch up to a little over the hips' row
  /// (where it has turned into the trunk's own outline).
  final List<double> core;

  /// The thigh's rings above the leg's own: rows of (t, front, out,
  /// back, in, the middle's shift out, forward) as the figure's `leg`.
  final List<double> thigh;

  /// Where a thigh's top begins to round over inside the pelvis, and
  /// where it ends (heights).
  final (double, double) cap;

  /// One half of the seat: its middle (x, y, z), its half sizes (x,
  /// down, z) and how far it reaches up.
  final List<double> seat;

  /// (His) the front of his underwear: its middle (y, z), half sizes.
  final List<double> pouch;

  /// How softly the thighs melt into the pelvis, the seat into both.
  final double melt, seatMelt;

  /// How far a leg's opening stands above the crotch over the hip, and
  /// in the middle.
  final double sideRise, midRise;
}

/// The skin of a figure's hips.
class RPelvis {
  RPelvis(this.form) {
    final f = form.f;
    _leg = [...f.hips.thigh, ...f.leg];
    // The seam's corner: the skin's lowest point between the legs.
    var low = 9.0, zs = 0.0, n = 0;
    final hit = <V3>[];
    for (var z = -0.03; z <= 0.03; z += 0.002) {
      final p = _cast((0, f.crotchY - 0.08, z), (0, 1, 0), 0.2, near: true);
      hit.add(p);
      if (p.$2 < low) low = p.$2;
    }
    // (The middle of its flat.)
    for (final p in hit) {
      if (p.$2 < low + 0.0008) {
        zs += p.$3;
        n++;
      }
    }
    final low3 = (0.0, low, zs / n);
    seam = low3;
  }

  final RForm form;
  RFigure get f => form.f;
  RHips get h => f.hips;
  late final List<double> _leg;

  /// The seam's corner between the legs.
  late final V3 seam;

  /// The top of the piece: the trunk's own outline from here up.
  double get top => f.spineY;

  // The core's columns round the pelvis (true degrees from the front
  // about its middle line): evenly, so no column stands alone on the
  // hip's turn.
  static const _deg = <double>[
    0, 16, 32, 47, 61, 75, 90, 105, 119, 133, 148, 164, 180, //
  ];

  static const _far = 1e3;

  static double _smin(double a, double b, double k) {
    final d = math.max(k - (a - b).abs(), 0.0) / k;
    return math.min(a, b) - d * d * k / 4;
  }

  double _c(double y, int col) {
    final a = rTab(h.core, y, stride: 6, col: col);
    final m = rSmooth(f.hipsY - 0.02, f.hipsY + 0.05, y);
    if (m <= 0) return a;
    return a + (rTab(f.trunk, y, stride: 6, col: col) - a) * m;
  }

  /// The pelvis's middle line's z at [y].
  double midZ(double y) => _c(y, 4);

  double _core(double ax, double y, double z) {
    if (y <= h.core[0]) return _far;
    final w = _c(y, 1), zw = _c(y, 4), e = _c(y, 5);
    final d = z >= zw ? _c(y, 2) - zw : zw - _c(y, 3);
    if (w < 1e-5 || d < 1e-5) return _far;
    return math
        .pow(math.pow(ax / w, e) + math.pow((z - zw).abs() / d, e), 1 / e)
        .toDouble();
  }

  double _lv(double t, int col) => rTab(_leg, t, stride: 7, col: col);

  // The thigh's middle at [y] (x, z) and how far along the leg.
  (double, double, double) _thighMid(double y) {
    final t = (f.legTopY - y) / (f.legTopY - f.kneeY);
    final (x, _) = form.legLine(y);
    return (x + _lv(t, 5), _lv(t, 6), t);
  }

  double _thigh(double ax, double y, double z) {
    final (c0, c1) = h.cap;
    if (y >= c1) return _far;
    final (mx, mz, t) = _thighMid(y);
    var k = 1.0;
    if (y > c0) {
      // (Rounding over gently at both ends, so the thigh's top leaves
      // no ledge where it sinks into the pelvis.)
      k = rSmooth(c1, c0, y);
      if (k < 1e-4) return _far;
    }
    final dx = ax - mx, dz = z - mz;
    final rx = _lv(t, dx >= 0 ? 2 : 4), rz = _lv(t, dz >= 0 ? 1 : 3);
    return math.sqrt(dx * dx / (rx * rx) + dz * dz / (rz * rz)) / k;
  }

  double _ball(double dx, double dy, double dz, List<double> r, int i) =>
      math.sqrt(
        dx * dx / (r[i] * r[i]) +
            dy * dy / (r[i + 1] * r[i + 1]) +
            dz * dz / (r[i + 2] * r[i + 2]),
      );

  /// The forms melted: under 1 inside the skin, 1 on it.
  double field(double x, double y, double z) {
    final ax = x.abs();
    var v = _smin(_core(ax, y, z), _thigh(ax, y, z), h.melt);
    final s = h.seat;
    // (The seat is an egg: it slopes away long into the small of the
    // back, and rounds under short.)
    final dy = y - s[1];
    final sy = dy > 0 ? dy * s[4] / s[6] : dy;
    v = _smin(v, _ball(ax - s[0], sy, z - s[2], s, 3), h.seatMelt);
    final p = h.pouch;
    if (p.isNotEmpty) {
      v = _smin(v, _ball(ax, y - p[0], z - p[1], p, 2), 0.3);
    }
    return v;
  }

  // The skin's far crossing with the ray from [o] along [d] (a unit),
  // looked for out to [reach] ([near]: its first crossing coming in
  // from the ray's start, for a ray that starts outside).
  V3 _cast(V3 o, V3 d, double reach, {bool near = false}) {
    V3 at(double t) => (o.$1 + d.$1 * t, o.$2 + d.$2 * t, o.$3 + d.$3 * t);
    bool inside(double t) {
      final p = at(t);
      return field(p.$1, p.$2, p.$3) < 1;
    }

    const step = 0.002;
    var a = near ? 0.0 : reach, b = a;
    var found = false;
    while (near ? b < reach : b > 0) {
      b = near ? a + step : a - step;
      if (inside(b)) {
        found = true;
        break;
      }
      a = b;
    }
    if (!found) return near ? (o.$1, 9.0, o.$3) : o;
    // (a outside, b inside.)
    for (var i = 0; i < 26; i++) {
      final m = (a + b) / 2;
      if (inside(m)) {
        b = m;
      } else {
        a = m;
      }
    }
    return at((a + b) / 2);
  }

  /// How far above the crotch a leg's opening stands, [deg] round the
  /// pelvis from the front.
  double _loop(double deg) {
    final a = deg.abs();
    final up = a <= 90 ? rSmooth(14, 80, a) : rSmooth(166, 100, a);
    return h.midRise + (h.sideRise - h.midRise) * up;
  }

  /// The height of the trunk's corner in column [m] (0 the front's
  /// middle, 12 the back's) of the row drawn at [y].
  double rowHeight(int m, double y) {
    final u = ((f.hipsY - y) / (f.hipsY - f.crotchY)).clamp(0.0, 1.0);
    return y + u * _loop(_deg[m]);
  }

  /// The trunk's corner in column [m], on the side [sign], of the row
  /// drawn at height [y] (under [top]).
  V3 corePoint(int m, double sign, double y) {
    final yy = rowHeight(m, y);
    final zc = midZ(yy);
    // The turn about the middle line: the trunk's own columns at the
    // waist, even ones by the hips.
    final old = form.trunkOutline(RForm.trunkDeg[m], yy);
    final a0 = math.atan2(old.$1, old.$3 - zc) * 180 / math.pi;
    final g = rSmooth(top, f.hipsY, y);
    final deg = m == 0 ? 0.0 : (m == 12 ? 180.0 : a0 + (_deg[m] - a0) * g);
    final th = deg * math.pi / 180;
    final s = math.sin(th), c = math.cos(th);
    final p = _cast((0, yy, zc), (s, 0, c), 0.4);
    final (ax, z) = form.trunkForms(m == 0 || m == 12 ? 0 : p.$1, yy, p.$3, c);
    return (sign * ax, yy, z);
  }

  /// The height of a leg's corner on the ring [t], [psi] degrees round
  /// the leg (0 the front, 90 out, 180 the back, 270 in). The leg's
  /// first ring ([legFirst]) lies close under its opening: under the
  /// seam inside, along the fold under the seat behind, level with the
  /// crotch outside; the rings under it are level.
  double legRowHeight(double t, double psi) {
    final r = psi * math.pi / 180;
    final s = math.sin(r), c = math.cos(r);
    final y3 = form.legHeight(0.3);
    if (t > legFirst + 1e-9) {
      return form.legHeight(t);
    }
    final d = seam.$2 - y3;
    // (Round the leg: in, front, out, back.)
    final inn = seam.$2 - 0.42 * d, front = seam.$2 - 0.3 * d;
    final out = f.crotchY + 0.004, back = seam.$2 - 0.2 * d;
    final fb = c >= 0 ? front : back;
    final io = s >= 0 ? out : inn;
    return fb * c * c + io * s * s;
  }

  /// The left leg's skin on the ring [t] (above [legEnd]), [psi]
  /// degrees round it.
  V3 legPoint(double t, double psi) {
    final r = psi * math.pi / 180;
    final y = legRowHeight(t, psi);
    final (mx, mz, tt) = _thighMid(y);
    final s = math.sin(r), c = math.cos(r);
    final dx = s * _lv(tt, s >= 0 ? 2 : 4), dz = c * _lv(tt, c >= 0 ? 1 : 3);
    final l = math.sqrt(dx * dx + dz * dz);
    final d = (dx / l, 0.0, dz / l);
    // (Never past the figure's middle.)
    final reach = d.$1 < -1e-6 ? math.min(0.3, mx / -d.$1) : 0.3;
    return _cast((mx, y, mz), d, reach);
  }

  /// The leg's first ring (its place along the leg, for the picture).
  static const legFirst = 0.22;

  /// The leg's rings from here down are the leg's own.
  static const legEnd = 0.6;
}
