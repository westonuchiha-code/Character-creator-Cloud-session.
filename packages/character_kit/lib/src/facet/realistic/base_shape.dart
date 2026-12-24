// The realistic style's base (master list 10n, a test): a bare head, a
// real neck and the top of the shoulders and chest, in a grown man's
// proportions. Hair sets, facial hair, glasses and clothes are layers of
// their own, built on it later; the base has only a close crop painted
// on the skull.
//
// Everything is in millimetres from the chin's level (y up, z out of the
// face, x to the figure's left), about the upright line through the ear
// holes. `base_glb.dart` sets it on the skeleton in metres.
import 'dart:math' as math;

import 'head_shape.dart' show P3, RMesh, smooth;

// A table of (height, value) pairs read at [y]: a smooth curve through
// them (straight between them would put a crease in the skin at each).
double _tab(List<double> t, double y) {
  if (y <= t[0]) return t[1];
  final n = t.length;
  if (y >= t[n - 2]) return t[n - 1];
  var i = 2;
  while (y > t[i]) {
    i += 2;
  }
  final x0 = t[i - 2], x1 = t[i], y0 = t[i - 1], y1 = t[i + 1];
  final h = x1 - x0, d = (y1 - y0) / h;
  // (Each point's slope: the mean of the two beside it, none past a
  // level stretch, so the curve never overshoots.)
  double slope(int k, double here) {
    if (k < 2 || k + 2 >= n) return here;
    final a = (t[k + 1] - t[k - 1]) / (t[k] - t[k - 2]);
    final b = (t[k + 3] - t[k + 1]) / (t[k + 2] - t[k]);
    if (a * b <= 0) return 0;
    final m = (a + b) / 2, lim = 3 * math.min(a.abs(), b.abs());
    return m.abs() > lim ? lim * m.sign : m;
  }

  final m0 = slope(i - 2, d), m1 = slope(i, d);
  final f = (y - x0) / h, f2 = f * f, f3 = f2 * f;
  return (2 * f3 - 3 * f2 + 1) * y0 +
      (f3 - 2 * f2 + f) * h * m0 +
      (-2 * f3 + 3 * f2) * y1 +
      (f3 - f2) * h * m1;
}

double _g(double dx, double dy, double rx, double ry) =>
    math.exp(-(dx * dx) / (rx * rx) - (dy * dy) / (ry * ry));

double _seg(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final t = (((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)).clamp(
    0.0,
    1.0,
  );
  final ex = px - ax - dx * t, ey = py - ay - dy * t;
  return math.sqrt(ex * ex + ey * ey);
}

/// Whose face and neck: a grown man's (the first, approved base) or a
/// grown woman's (the same head, on the same principles: a lighter jaw
/// and brow, a smaller nose, fuller lips, a slimmer neck).
class RPerson {
  const RPerson({this.female = false});
  final bool female;
  static const man = RPerson(), woman = RPerson(female: true);
}

/// Heights (mm above the chin) of the base's landmarks: a grown man's.
abstract final class RBase {
  static const crown = 232.0;
  static const brow = 126.0;
  static const eyeY = 113.0, eyeX = 32.0;
  static const noseTip = 71.0, noseBase = 65.5;
  static const mouth = 45.5;

  /// Where the bust is cut off.
  static const cut = -150.0;

  /// The head's half width at the ear holes.
  static const earX = 71.0;
}

// The skull's rings by height: half width, half depth in front, behind.
const _skullA = <double>[
  42, 51, 52, 55.5, 62, 58.5, 66, 59.5, 76, 62, 86, 65.5, 96, 68.5, 105, 70, //
  113, 70.5,
  120, 71.5, 127, 72, 134, 73, 145, 75, 160, 76, 176, 74, 190, 69, 203, 61, //
  213, 51, 222, 38, 229, 22, 232, 4,
];
const _skullF = <double>[
  42,
  100,
  56,
  99,
  62,
  98.4,
  66,
  98,
  76,
  97,
  86,
  96,
  96,
  95,
  105,
  93.5,
  113,
  93.5, //
  120, 96, 127, 99, 134, 98.5, 145, 98, 160, 96, 176, 91, 190, 83, 203, 71, //
  213, 57, 222, 41, 229, 24, 232, 5,
];
const _skullB = <double>[
  42, 58, 56, 67, 66, 71, 76, 75, 86, 80, 96, 85, 105, 89, 113, 92, //
  120, 94, 127, 96, 134, 98, 145, 100, 160, 100, 176, 97, 190, 91, 203, 80, //
  213, 66, 222, 49, 229, 28, 232, 6,
];

// The jaw: a U open to the back. Half width, its round front's middle,
// its front, and how far back its sides run (the jaw's lower edge rises
// from the chin to its corner under the ear).
const _jawA = <double>[
  -3, 10, 0, 17, 6, 26, 14, 35, 24, 44, 32, 50, 40, 52.5, 45.5, 54, 52, 56, //
  62, 58.5,
];
const _jawC = <double>[
  -3, 68, 0, 62, 6, 50, 14, 37, 24, 25, 32, 16, 40, 12, 45.5, 8, 52, 5, //
  62, 0,
];
const _jawF = <double>[
  -3,
  81,
  0,
  87,
  6,
  94.5,
  14,
  97.5,
  24,
  95.5,
  32,
  94,
  40,
  98,
  45.5,
  99,
  52,
  100, //
  62, 98.4,
];
const _jawBack = <double>[
  -3, 64, 0, 56, 6, 40, 14, 23, 24, 8, 32, -3, 40, -7, 62, -10, //
];

// The nose: how far it stands out of the face, and its half width.
const _noseH = <double>[
  58, 1, 62, 4.5, 65.5, 14.5, 68, 21.5, 71, 24, 76, 22.4, 86, 17, 96, 13, //
  105, 9.5,
  113, 6.5, 120, 4.5, 127, 3, 138, 0,
];
const _noseW = <double>[62, 17, 68, 17, 76, 14, 90, 10.5, 110, 8.5, 127, 11];

// The neck's rings by height: half width, half depth, its middle.
const _neckA = <double>[-150, 61, -80, 61, -40, 55, 0, 49, 30, 48, 75, 45];
const _neckD = <double>[-150, 58, -80, 58, -40, 56, 0, 54, 30, 52, 75, 46];
const _neckC = <double>[-150, -34, -80, -34, -40, -22, 0, -11, 75, -10];

// The shoulders' upper edge, out from the neck to the shoulder's point
// and round its end: its height, and how far the body's top reaches in
// front of and behind it there.
const _ridge = <double>[
  0, -44, 45, -44, 62, -48, 80, -56, 110, -70, 150, -86, 180, -96, 195, -105, //
  206, -124, 214, -158, 230, -260,
];
const _ridgeF = <double>[0, 126, 100, 118, 150, 98, 190, 72, 215, 48, 240, 34];
const _ridgeB = <double>[0, 74, 100, 78, 150, 76, 190, 60, 215, 44, 240, 32];

// (The edge lies further back by the neck than out at the shoulder.)
double _ridgeZ(double ax) => -42 + 17 * smooth(60, 170, ax);

double _ellipse(double s, double c, double a, double b, double zc) {
  final qa = s * s / (a * a) + c * c / (b * b);
  final qb = -2 * c * zc / (b * b);
  final qc = zc * zc / (b * b) - 1;
  final d = qb * qb - 4 * qa * qc;
  if (d < 0) return 0;
  final t = (-qb + math.sqrt(d)) / (2 * qa);
  return t > 0 ? t : 0;
}

// How far inside the neck-and-shoulders a place is (mm, roughly; below
// zero: outside). The neck and the body's top melt into each other, as
// the muscle from the neck's back to the shoulders makes them.
double _bustField(double x, double y, double z) {
  final a = _tab(_neckA, y), d = _tab(_neckD, y), zc = _tab(_neckC, y);
  final neck =
      (1 - math.sqrt(x * x / (a * a) + (z - zc) * (z - zc) / (d * d))) * 55;
  final ax = x.abs();
  final top = _tab(_ridge, ax);
  final dz = z - _ridgeZ(ax);
  final fall = dz >= 0
      ? math.pow(dz / _tab(_ridgeF, ax), 2.4)
      : math.pow(-dz / _tab(_ridgeB, ax), 2.2);
  final body = (top - math.max(180 + top, 40.0) * fall - y) * 0.75;
  const k = 16.0;
  final h = math.max(k - (neck - body).abs(), 0.0) / k;
  return math.max(neck, body) + h * h * k / 4;
}

// Below the neck's top the rings no longer lie level: they fan out
// from a place deep in the chest, so they meet the shoulders' tops and
// the chest squarely. [bustTurn]: where that begins, and the fan's
// angle from straight up (degrees) by the ring's number.
const bustTurn = -30.0;
const _fan = <double>[
  -150, 90, -128, 77, -110, 66, -94, 56, -80, 48, -66, 41, -54, 35, -42, 30, //
  -30, 25.5,
];
const _fanFrom = (0.0, -150.0, -22.0);

// The neck's skin from the head's upright line at height [y], toward
// (s, c).
double _neckR(double s, double c, double y, [double k = 1]) =>
    _ellipse(s, c, _tab(_neckA, y) * k, _tab(_neckD, y) * k, _tab(_neckC, y));

// The bust's skin on ring [q] (below [bustTurn]), toward [deg].
P3 _fanPoint(double deg, double q) {
  final th = deg * math.pi / 180, ph = _tab(_fan, q) * math.pi / 180;
  final dx = math.sin(ph) * math.sin(th), dy = math.cos(ph);
  final dz = math.sin(ph) * math.cos(th);
  bool inside(double r) =>
      _bustField(
        _fanFrom.$1 + r * dx,
        _fanFrom.$2 + r * dy,
        _fanFrom.$3 + r * dz,
      ) >
      0;
  var out = 330.0;
  while (out > 0 && !inside(out)) {
    out -= 8;
  }
  var lo = math.max(out, 0.0), hi = out + 8;
  for (var i = 0; i < 12; i++) {
    final m = (lo + hi) / 2;
    if (inside(m)) {
      lo = m;
    } else {
      hi = m;
    }
  }
  final a = deg.abs() > 180 ? 360 - deg.abs() : deg.abs();
  lo += _neckForms(a, _fanFrom.$2 + lo * dy);
  return (_fanFrom.$1 + lo * dx, _fanFrom.$2 + lo * dy, _fanFrom.$3 + lo * dz);
}

// The neck's own forms (mm out of its round): the two muscles from behind
// the ears to the pit of the neck, the throat, the pit, the hollows over
// the collarbones, the collarbones, the nape.
double _neckForms(double a, double y, [RPerson face = RPerson.man]) {
  if (y > 45) return 0;
  var d = 0.0;
  final cord = _seg(a, y, 100, 36, 13, -78);
  d +=
      (face.female ? 1.3 : 3.0) *
      math.exp(-cord * cord / 140) *
      smooth(44, 20, y);
  if (!face.female) d += 3.4 * _g(a, y + 30, 10, 10);
  d -= 5.5 * _g(a, y + 80, 12, 9);
  d -= 4.5 * _g(a - 52, y + 67, 17, 10);
  final bone = _seg(a, y, 12, -86, 85, -90);
  d += 4.2 * math.exp(-bone * bone / 30);
  d -= 2.5 * _g(a - 180, y + 5, 9, 34);
  d += 1.8 * _g(a - 160, y + 10, 9, 34);
  return d;
}

/// The close crop's edge on the skin, by degrees round from the front:
/// across the brow, back at the temples' corners, down in front of the
/// ear as a short sideburn, over the ear, down behind it to the nape.
double cropLine(double deg) => _tab(const [
  0, 180, 20, 181, 36, 181, 48, 172, 57, 157, 65, 141, 71, 128, 75, 106, //
  84, 104, 87, 129, 104, 129, 111, 100, 120, 66, 135, 51, 180, 46,
], deg.abs());

/// The base's skin on ring [y], [deg] degrees round from the front
/// (positive: the figure's left). A ring is level at height [y] down to
/// [bustTurn]; below it, it fans out over the shoulders and chest (the
/// point's own height is in what is returned). [detail]: with the small
/// forms only the painting needs (lids, the nose's wings, the lips, the
/// folds).
///
/// [who]: whose; [neck]: how thick the neck is (1: as measured). With
/// either, the base is the body's (`body_shape.dart`) and has no bust
/// of its own: the rings stay level below [bustTurn] too.
P3 basePoint(
  double deg,
  double y, {
  bool detail = false,
  RPerson who = RPerson.man,
  double? neck,
}) {
  final fem = who.female;
  final body = fem || neck != null;
  final nk = neck ?? 1.0;
  if (y < bustTurn && !body) return _fanPoint(deg, y);
  final th = deg * math.pi / 180;
  final s = math.sin(th), c = math.cos(th);
  final a = deg.abs() > 180 ? 360 - deg.abs() : deg.abs();
  var r = 0.0;
  if (y >= 42 && (y >= 62 || c <= 0)) {
    final wa = _tab(_skullA, y);
    final b = c >= 0 ? _tab(_skullF, y) : _tab(_skullB, y);
    r = 1 / math.sqrt(s * s / (wa * wa) + c * c / (b * b));
  }
  if (y <= 62 && y >= -3) {
    // (Hers: a narrower jaw, its corner softer, the chin drawn in.)
    final wa =
        _tab(_jawA, y) * (fem ? 0.83 + 0.17 * smooth(6, 62, y) : 1.0) +
        (fem ? 0.0 : 2.5 * smooth(16, 2, y));
    final zc = _tab(_jawC, y);
    final b = _tab(_jawF, y) - zc - (fem ? 2.2 * smooth(26, 4, y) : 0);
    final back = _tab(_jawBack, y) + (fem ? 5 : 0);
    var t = _ellipse(s, c, wa, b, zc);
    if (t * c < zc) {
      // Past the round front: the jaw's straight sides.
      // (They end in a slope into the neck, not a cliff.)
      t = s.abs() > 1e-6 ? wa / s.abs() : 0;
      t *= smooth(back - 7, back, t * c);
    }
    r = math.max(r, t);
  }
  var face = r > 0;
  if (y < 75) {
    final n = _neckR(s, c, y, nk) + _neckForms(a, y, who) * nk;
    if (n > r) {
      r = n;
      face = false;
    }
  }
  var x = r * s, z = r * c;
  final ax = x.abs();
  if (face && z > 20) {
    // The nose.
    final w = _tab(_noseW, y) * (fem ? 0.9 : 1);
    z += _tab(_noseH, y) * (fem ? 0.82 : 1) * math.exp(-(x * x) / (w * w));
    // The brow ridge, the eye sockets and the eyes in them, the
    // cheekbones.
    z +=
        (fem ? 1.0 : 4.5) *
        math.exp(-math.pow((y - 127) / 6.5, 2)) *
        smooth(62, 38, ax);
    if (fem) z -= 2.2 * _g(x, y - 126, 60, 9);
    z -= (fem ? 6.8 : 8.5) * _g(ax - 33, y - 113.5, 14, 8.5);
    z += 3.2 * _g(ax - 32, y - 112.5, 9.5, 6);
    z += (fem ? 3.2 : 3.6) * _g(ax - 50, y - 93, 16, 12);
    if (fem) z += 1.6 * _g(ax - 42, y - 72, 18, 16);
    // The lips, the fold under them and the chin's ball.
    z +=
        (fem ? 3.2 : 2.4) * _g(x, y - 50, 19, 5) +
        (fem ? 2.9 : 2.0) * _g(x, y - 40.5, 15, 4);
    z -= 2.6 * _g(x, y - 31, 17, 5);
    z += (fem ? 1.5 : 2.2) * _g(x, y - 14, 15, 9);
    if (detail) {
      // The upper lid's roll and the hollow under the lower one.
      z +=
          1.5 * _g(ax - 32, y - 118, 12, 2.4) -
          1.3 * _g(ax - 30, y - 103.5, 12, 3);
      // The nose's wings and the folds from them past the mouth.
      z +=
          (fem ? 3.6 : 4.6) * _g(ax - (fem ? 12.5 : 13.5), y - 68.5, 4.8, 5) -
          1.6 * _g(ax - 21, y - 64, 4, 9);
      final fold = _seg(ax, y, 19, 69, 30, 48);
      z -= (fem ? 0.5 : 1.3) * math.exp(-fold * fold / 9);
      // The lips' own shapes: the upper's edge, the line between them,
      // the lower's roll; the groove under the nose.
      z += 1.4 * _g(x, y - 49.5, 17, 2.2) - 2.2 * _g(x, y - 45.5, 21, 1.3);
      z += 2.2 * _g(x, y - 41, 13, 2.8);
      z -= 1.0 * _g(x, y - 58, 3, 6);
      // The brow's two bosses.
      z += 1.2 * _g(ax - 22, y - 156, 16, 14);
    }
  }
  // The crop's little thickness.
  if (y > 40) {
    final k = 2.5 * smooth(0, 12, y - cropLine(deg));
    final rr = math.sqrt(x * x + z * z);
    if (rr > 1) {
      x += x / rr * k;
      z += z / rr * k;
    }
  }
  return (x, y, z);
}

/// The base's columns, in degrees round from the front (one side).
const baseDegrees = <double>[
  0, 6, 13, 22, 33, 47, 64, 82, 98, 116, 145, 180, //
];

/// The base's rings, by height.
const baseRings = <double>[
  229, 222, 213, 203, 190, 176, 160, 145, 134, 127, 120, 113, 105, 96, 86, //
  76, 71, 65.5, 58, 51, 45.5, 40, 32, 24, 14, 6, 0, -5, -16, -30.01, -42, //
  -54, -66, -80, -94, -110, -128, -150,
];

// Where a turn round the head lands across the picture (0: the front's
// middle, 1: the back's): the face gets most of it.
const _uOf = <double>[
  0, 0, 6, 0.06, 13, 0.13, 22, 0.22, 33, 0.33, 47, 0.46, 64, 0.60, 82, 0.71, //
  98, 0.79, 116, 0.86, 145, 0.94, 180, 1,
];

// Where a height lands down the picture (0..1 of it).
const _vOf = <double>[-150, 436 / 512, 0, 330 / 512, 232, 6 / 512];

/// Across the base's picture (0..1) for [deg] round from the front.
double baseU(double deg) => 0.5 + 0.5 * deg.sign * _tab(_uOf, deg.abs());

/// Down the base's picture (0..1) for height [y].
double baseV(double y) => _tab(_vOf, y);

/// The turn (degrees) of a place [u] across the base's picture.
double baseDegOf(double u) {
  final w = ((u - 0.5) * 2).abs().clamp(0.0, 1.0);
  for (var i = 2; i < _uOf.length; i += 2) {
    if (w <= _uOf[i + 1]) {
      final f = (w - _uOf[i - 1]) / (_uOf[i + 1] - _uOf[i - 1]);
      return (u < 0.5 ? -1 : 1) * (_uOf[i - 2] + (_uOf[i] - _uOf[i - 2]) * f);
    }
  }
  return u < 0.5 ? -180 : 180;
}

/// The height of a place [v] down the base's picture.
double baseYOf(double v) {
  for (var i = _vOf.length - 4; i >= 0; i -= 2) {
    if (v <= _vOf[i + 1]) {
      final f = (v - _vOf[i + 3]) / (_vOf[i + 1] - _vOf[i + 3]);
      return _vOf[i + 2] + (_vOf[i] - _vOf[i + 2]) * f;
    }
  }
  return _vOf[0];
}

/// The base: rings of corners round the upright line from the crown to
/// the bust's cut, closed at the crown.
RMesh buildBaseMesh() {
  final m = RMesh('base');
  final degs = <double>[
    for (final d in baseDegrees.reversed) -d,
    ...baseDegrees.skip(1),
  ];
  final rows = <List<int>>[];
  for (final y in baseRings) {
    rows.add([
      for (final d in degs) m.add(basePoint(d, y), baseU(d), baseV(y)),
    ]);
  }
  // The crown: one corner a column, all at the top.
  final crown = [
    for (final d in degs) m.add((0, 232.5, -6), baseU(d), baseV(232)),
  ];
  // (Laid out as one grid, wound facing out.)
  m.wound = true;
  for (var j = 0; j + 1 < degs.length; j++) {
    m.tri(crown[j], rows[0][j], rows[0][j + 1]);
    for (var i = 0; i + 1 < rows.length; i++) {
      final a = rows[i][j], b = rows[i + 1][j];
      final c = rows[i + 1][j + 1], d = rows[i][j + 1];
      // (Each side's squares are cut the mirror way of the other's.)
      if (degs[j] < 0) {
        m.tri(a, b, d);
        m.tri(b, c, d);
      } else {
        m.quad(a, b, c, d);
      }
    }
  }
  m.close((0, 110, -5));
  return m;
}

/// Where the ears' picture is in the base's picture (0..1): the ear as
/// seen from beside the head, and the plain skin of its back.
const baseEarRect = (4 / 512, 444 / 512, 56 / 512, 64 / 512);
const baseEarBackRect = (68 / 512, 444 / 512, 24 / 512, 64 / 512);

/// The ears: two shallow shells standing off the head's sides, from the
/// brow's level to the nose's base.
RMesh buildBaseEarMesh() {
  final m = RMesh('ears');
  // (back from the ear's front edge, height, out from the head).
  const rim = <(double, double, double)>[
    (0, 118, 0),
    (-6, 127, 3.5),
    (-16, 130, 7),
    (-26, 124, 9.5),
    (-31, 110, 10.5),
    (-29, 94, 8.5),
    (-22, 80, 5.5),
    (-13, 69, 2.5),
    (-5, 67, 0.5),
    (0, 77, 0),
  ];
  for (final side in [1.0, -1.0]) {
    // (They stand on the head's side, which narrows toward the jaw.)
    P3 at(double back, double y, double out) => (
      side * (basePoint(90 - back * 0.92, y).$1 - 1.8 + out * 1.15),
      y,
      back,
    );
    for (final face in [0, 1]) {
      // (The side seen from beside the head, then the one behind it.)
      final e = face == 0 ? baseEarRect : baseEarBackRect;
      double u(double back) => e.$1 + e.$3 * (0.04 + 0.92 * (-back / 31));
      double v(double y) => e.$2 + e.$4 * (0.03 + 0.94 * (130 - y) / 63);
      m.next(face == 0 ? (0, 100, -10) : (side * 300, 100, -70));
      final mid = m.add(at(-13, 99, face == 0 ? 1.5 : 4.5), u(-13), v(99));
      final ring = [
        for (final (b, y, o) in rim) m.add(at(b, y, o), u(b), v(y)),
      ];
      for (var i = 0; i < ring.length; i++) {
        m.tri(mid, ring[i], ring[(i + 1) % ring.length]);
      }
    }
  }
  m.close((0, 100, 0));
  return m;
}
