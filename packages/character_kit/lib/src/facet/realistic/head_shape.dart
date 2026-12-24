// The realistic style's first head (master list 10n, a test): real human
// proportions, low-poly as the early 2000s built heads, with a nose, brow
// ridge, cheekbones and jaw in the mesh. Its face is a painted picture
// (head_paint.dart) laid round it like a label round a tin; the beard is
// a shell of its own standing off the jaw, the glasses a third piece.
//
// Everything here is in millimetres from the chin's level (y up, z out
// of the face, x to the figure's left), about the upright line through
// the ear holes. `head_glb.dart` sets it on the skeleton in metres.
import 'dart:math' as math;

/// A point (mm).
typedef P3 = (double x, double y, double z);

double _tab(List<double> t, double y) {
  if (y <= t[0]) return t[1];
  for (var i = 2; i < t.length; i += 2) {
    if (y <= t[i]) {
      final f = (y - t[i - 2]) / (t[i] - t[i - 2]);
      return t[i - 1] + (t[i + 1] - t[i - 1]) * f;
    }
  }
  return t[t.length - 1];
}

double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _g(double dx, double dy, double rx, double ry) =>
    math.exp(-(dx * dx) / (rx * rx) - (dy * dy) / (ry * ry));

/// Heights (mm above the chin) of the head's landmarks.
abstract final class RHead {
  static const crown = 232.0;
  static const hairline = 184.0;
  static const brow = 122.0;
  static const eyeY = 110.0, eyeX = 32.0;
  static const noseTip = 70.0, noseBase = 62.0;
  static const mouth = 41.0;
  static const neckBase = -105.0;

  /// Where the ear holes are across (the head's half width there).
  static const earX = 72.0;
}

// The skull's rings: half width, half depth in front and behind.
const _skullA = <double>[
  42,
  52,
  52,
  61,
  62,
  67,
  70,
  70,
  78,
  72,
  90,
  75,
  101,
  77,
  109,
  78,
  116,
  78,
  124,
  78,
  134,
  79,
  156,
  80,
  182,
  75,
  203,
  63,
  214,
  51,
  222,
  38,
  229,
  21,
  232,
  4,
];
const _skullF = <double>[
  42,
  101,
  52,
  101,
  62,
  98,
  70,
  96,
  78,
  95,
  90,
  94,
  101,
  93,
  109,
  93,
  116,
  95, //
  124,
  99,
  134,
  99,
  156,
  96,
  182,
  88,
  203,
  70,
  214,
  55,
  222,
  40,
  229,
  23,
  232,
  5,
];
const _skullB = <double>[
  42, 55, 52, 62, 62, 68, 70, 73, 78, 78, 90, 85, 101, 90, 109, 93, 116, 95, //
  124,
  97,
  134,
  99,
  156,
  99,
  182,
  94,
  203,
  79,
  214,
  65,
  222,
  48,
  229,
  27,
  232,
  6,
];

// The jaw: a U open to the back. Half width, its round front's middle,
// its front, and how far back its sides run.
const _jawA = <double>[-4, 22, 2, 36, 13, 48, 26, 57, 35, 62, 46, 65, 62, 67];
const _jawC = <double>[-4, 68, 2, 58, 13, 40, 26, 24, 35, 12, 46, 5, 62, 0];
const _jawF = <double>[
  -4, 78, 2, 90, 13, 99, 26, 96, 35, 101, 41, 101, 46, 103, 54, 101, 62, 98, //
];
const _jawBack = <double>[
  -4, 66, 2, 58, 13, 38, 26, 15, 35, -8, 62, -10, //
];

// The nose: how far it stands out of the face, and its half width.
const _noseH = <double>[
  54, 0, 56, 1, 62, 8, 66, 24, 70, 27, 78, 23, 90, 17, 101, 12, 109, 7.5, //
  116, 4, 124, 1.5, 136, 0,
];
const _noseW = <double>[62, 16, 70, 15, 78, 13, 90, 10, 109, 8, 124, 10];

// The hairline's height round the head, by degrees from the front.
const _hairline = <double>[
  0,
  181,
  20,
  184,
  36,
  188,
  46,
  178,
  54,
  160,
  62,
  145,
  70,
  132,
  76,
  126,
  88,
  128,
  100,
  118,
  112,
  80,
  125,
  52,
  180,
  44,
];

/// The hairline's height at [deg] degrees round from the front.
double hairlineAt(double deg) => _tab(_hairline, deg.abs());

double _ellipse(double s, double c, double a, double b, double zc) {
  final qa = s * s / (a * a) + c * c / (b * b);
  final qb = -2 * c * zc / (b * b);
  final qc = zc * zc / (b * b) - 1;
  final d = qb * qb - 4 * qa * qc;
  if (d < 0) return 0;
  final t = (-qb + math.sqrt(d)) / (2 * qa);
  return t > 0 ? t : 0;
}

/// How far the neck's skin is from the line at height [y], toward [deg].
double neckRadius(double deg, double y) {
  final th = deg * math.pi / 180;
  return _ellipse(math.sin(th), math.cos(th), 50, 53, -16 + 0.1 * y);
}

/// The head's skin at height [y], [deg] degrees round from the front
/// (positive: the figure's left). [hair]: with the hair's thickness.
P3 headPoint(double deg, double y, {bool hair = true, bool detail = false}) {
  final th = deg * math.pi / 180;
  final s = math.sin(th), c = math.cos(th);
  var r = 0.0;
  if (y >= 42 && (y >= 62 || c <= 0)) {
    final a = _tab(_skullA, y);
    final b = c >= 0 ? _tab(_skullF, y) : _tab(_skullB, y);
    r = 1 / math.sqrt(s * s / (a * a) + c * c / (b * b));
  }
  if (y <= 62) {
    final a = _tab(_jawA, y), zc = _tab(_jawC, y);
    final b = _tab(_jawF, y) - zc, back = _tab(_jawBack, y);
    var t = _ellipse(s, c, a, b, zc);
    if (t * c < zc) {
      // Past the round front: the jaw's straight sides.
      t = s.abs() > 1e-6 ? a / s.abs() : 0;
      if (t * c < back) t = 0;
    }
    r = math.max(r, t);
  }
  if (y < 75) r = math.max(r, neckRadius(deg, y));
  var x = r * s, z = r * c;
  final ax = x.abs();
  if (z > 20) {
    // The nose.
    z += _tab(_noseH, y) * math.exp(-(x * x) / math.pow(_tab(_noseW, y), 2));
    // The brow ridge, the eye sockets and the eyes in them, the
    // cheekbones.
    z += 5 * math.exp(-math.pow((y - 123) / 6, 2)) * smooth(60, 40, ax);
    z -= 8 * _g(ax - 33, y - 110, 13, 8);
    z += 2.5 * _g(ax - 32, y - 109, 9, 6);
    z += 3.5 * _g(ax - 50, y - 90, 16, 12);
    // The lips (under the moustache) and the chin's ball.
    z += 1.5 * _g(x, y - 46, 18, 5) + 1.5 * _g(x, y - 12, 16, 9);
  }
  if (detail && z > 20) {
    // The small forms only the painting needs (the mesh is too coarse
    // for them): lids, the nose's wings, the lips, the folds.
    z +=
        1.6 * _g(ax - 32, y - 113.5, 12, 2.6) -
        1.2 * _g(ax - 30, y - 100, 12, 3);
    z +=
        4.2 * _g(ax - 13.5, y - 66.5, 4.6, 5) - 1.5 * _g(ax - 20, y - 62, 4, 8);
    z += 2.2 * _g(x, y - 46.5, 17, 3.2) - 2.4 * _g(x, y - 41, 19, 1.4);
    z += 3.2 * _g(x, y - 36, 13, 3.4) - 2.8 * _g(x, y - 28, 15, 4);
    z -= 1.1 * _g(x, y - 54, 3, 6);
    z += 1.2 * _g(ax - 22, y - 150, 16, 14);
  }
  if (hair && y > 20) {
    final k = 6 * smooth(0, 26, y - hairlineAt(deg));
    final rr = math.sqrt(x * x + z * z);
    if (rr > 1) {
      x += x / rr * k;
      z += z / rr * k;
    }
    if (y > 200) y += k * smooth(200, 232, y);
  }
  return (x, y, z);
}

/// The head's columns, in degrees round from the front (one side).
const headDegrees = <double>[0, 6, 13, 22, 33, 47, 64, 84, 108, 140, 180];

/// The head's rings, by height.
const headRings = <double>[
  229,
  222,
  213,
  203,
  190,
  176,
  156,
  134,
  124,
  116,
  109,
  101,
  90,
  78,
  70,
  62,
  52,
  42,
  34,
  24, //
  12, 2, -8, -45, -80, -105,
];

// Where a turn round the head lands across its picture (0: the front's
// middle, 1: the back's): the face gets more of it than the back.
const _uOf = <double>[
  0, 0, 6, 0.045, 13, 0.10, 22, 0.17, 33, 0.25, 47, 0.34, 64, 0.44, 84, 0.55, //
  108, 0.68, 140, 0.84, 180, 1,
];

// Where a height lands down the head's picture (0..1 of the picture).
const _vOf = <double>[
  -105, 210 / 256, -8, 178 / 256, 0, 172 / 256, 185, 31 / 256, //
  232, 2 / 256,
];

/// Across the head's picture (0..1) for [deg] round from the front.
double headU(double deg) => 0.5 + 0.5 * deg.sign * _tab(_uOf, deg.abs());

/// Down the head's picture (0..1) for height [y].
double headV(double y) => _tab(_vOf, y);

/// The turn (degrees) of a place [u] across the head's picture.
double headDegOf(double u) {
  final w = ((u - 0.5) * 2).abs().clamp(0.0, 1.0);
  for (var i = 2; i < _uOf.length; i += 2) {
    if (w <= _uOf[i + 1]) {
      final f = (w - _uOf[i - 1]) / (_uOf[i + 1] - _uOf[i - 1]);
      return (u < 0.5 ? -1 : 1) * (_uOf[i - 2] + (_uOf[i] - _uOf[i - 2]) * f);
    }
  }
  return u < 0.5 ? -180 : 180;
}

/// The height of a place [v] down the head's picture.
double headYOf(double v) {
  for (var i = _vOf.length - 4; i >= 0; i -= 2) {
    if (v <= _vOf[i + 1]) {
      final f = (v - _vOf[i + 3]) / (_vOf[i + 1] - _vOf[i + 3]);
      return _vOf[i + 2] + (_vOf[i] - _vOf[i + 2]) * f;
    }
  }
  return _vOf[0];
}

/// The beard's upper edge (the cheek line, under the nose in the middle)
/// by degrees round from the front.
double beardTop(double deg) => _tab(const [
  0, 60, 8, 61, 14, 60, 22, 60, 35, 70, 50, 84, 62, 100, 72, 118, 80, 124, //
  90, 124,
], deg.abs());

/// Where the beard leaves the jaw (its lower edge on the face).
double beardJaw(double deg) =>
    _tab(const [0, 2, 31, 4, 44, 8, 57, 16, 69, 26, 80, 34], deg.abs());

/// How low the beard hangs.
double beardEnd(double deg) => _tab(const [
  0,
  -66,
  16,
  -67,
  25,
  -65,
  34,
  -62,
  44,
  -57,
  54,
  -49,
  64,
  -38,
  73,
  -25,
  82,
  -8, //
], deg.abs());

/// One piece of the head: its corners, the picture's place at each, the
/// triangles, and which side counts as out (set by [RMesh.close]).
class RMesh {
  RMesh(this.name);
  final String name;
  final pos = <double>[], uv = <double>[], nor = <double>[];
  final idx = <int>[];

  /// Linear RGBA per corner (the lenses' tint), or empty.
  final col = <double>[];

  int get count => pos.length ~/ 3;
  int get triangles => idx.length ~/ 3;

  /// The piece being added (corners of different pieces never share a
  /// normal), and the place its triangles face away from (null: the one
  /// given to [close]).
  int piece = 0;
  P3? from;

  /// The triangles are already wound facing out (a mesh laid out as one
  /// grid knows which way it faces): [close] leaves them as they are.
  bool wound = false;
  final _pieceOf = <int>[];
  final _fromOf = <P3?>[];

  void next(P3? away) {
    piece++;
    from = away;
  }

  int add(P3 p, double u, double v) {
    pos.addAll([p.$1, p.$2, p.$3]);
    uv.addAll([u, v]);
    _pieceOf.add(piece);
    return count - 1;
  }

  void tri(int a, int b, int c) {
    idx.addAll([a, b, c]);
    _fromOf.add(from);
  }

  void quad(int a, int b, int c, int d) {
    tri(a, b, c);
    tri(a, c, d);
  }

  /// Paints the light on the corners (their colours): the same light
  /// from above and in front that the pictures are painted in, in a few
  /// flat steps, as the era lit its models once and kept it. [low]: how
  /// dark the unlit side goes.
  void bake({double low = 0.5}) {
    col.clear();
    const lx = -0.3, ly = 0.5, lz = 0.82;
    final ll = math.sqrt(lx * lx + ly * ly + lz * lz);
    for (var i = 0; i < count; i++) {
      final d =
          (nor[i * 3] * lx + nor[i * 3 + 1] * ly + nor[i * 3 + 2] * lz) / ll;
      var k = low + (1 - low) * smooth(-0.35, 0.8, d);
      k = (k * 10).round() / 10;
      final lin = math.pow(k.clamp(0.0, 1.0), 2.2).toDouble();
      col.addAll([lin, lin, lin, 1]);
    }
  }

  /// Turns every triangle to face away from [from], and gives the
  /// corners their normals (corners at the same place share one, so the
  /// picture's seam does not show in the light).
  void close(P3 centre) {
    final n = List<double>.filled(pos.length, 0);
    P3 at(int i) => (pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]);
    for (var t = 0; t < idx.length; t += 3) {
      var a = idx[t], b = idx[t + 1], c = idx[t + 2];
      final pa = at(a), pb = at(b), pc = at(c);
      final ux = pb.$1 - pa.$1, uy = pb.$2 - pa.$2, uz = pb.$3 - pa.$3;
      final vx = pc.$1 - pa.$1, vy = pc.$2 - pa.$2, vz = pc.$3 - pa.$3;
      var nx = uy * vz - uz * vy, ny = uz * vx - ux * vz;
      var nz = ux * vy - uy * vx;
      final from = _fromOf[t ~/ 3] ?? centre;
      final ox = (pa.$1 + pb.$1 + pc.$1) / 3 - from.$1;
      final oy = (pa.$2 + pb.$2 + pc.$2) / 3 - from.$2;
      final oz = (pa.$3 + pb.$3 + pc.$3) / 3 - from.$3;
      if (!wound && nx * ox + ny * oy + nz * oz < 0) {
        idx[t + 1] = c;
        idx[t + 2] = b;
        (b, c) = (c, b);
        nx = -nx;
        ny = -ny;
        nz = -nz;
      }
      for (final i in [a, b, c]) {
        n[i * 3] += nx;
        n[i * 3 + 1] += ny;
        n[i * 3 + 2] += nz;
      }
    }
    final shared = <String, List<double>>{};
    String key(int i) =>
        '${_pieceOf[i]}:${(pos[i * 3] * 20).round()},${(pos[i * 3 + 1] * 20).round()},'
        '${(pos[i * 3 + 2] * 20).round()}';
    for (var i = 0; i < count; i++) {
      final s = shared.putIfAbsent(key(i), () => [0, 0, 0]);
      for (var k = 0; k < 3; k++) {
        s[k] += n[i * 3 + k];
      }
    }
    nor.clear();
    for (var i = 0; i < count; i++) {
      final s = shared[key(i)]!;
      final l = math.sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]);
      nor.addAll(l < 1e-9 ? [0, 1, 0] : [s[0] / l, s[1] / l, s[2] / l]);
    }
  }
}

/// The head and neck: rings of corners round the upright line, closed at
/// the crown.
RMesh buildHeadMesh() {
  final m = RMesh('head');
  final degs = <double>[
    for (final d in headDegrees.reversed) -d,
    ...headDegrees.skip(1),
  ];
  final rows = <List<int>>[];
  for (final y in headRings) {
    rows.add([
      for (final d in degs)
        m.add(headPoint(d, y, hair: false), headU(d), headV(y)),
    ]);
  }
  // The crown: one corner a column, all at the top.
  final top = headPoint(0, 231.9, hair: false);
  final crown = [
    for (final d in degs) m.add((0, top.$2, -6), headU(d), headV(232)),
  ];
  for (var j = 0; j + 1 < degs.length; j++) {
    m.tri(crown[j], rows[0][j], rows[0][j + 1]);
    for (var i = 0; i + 1 < rows.length; i++) {
      m.quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]);
    }
  }
  m.close((0, 110, -5));
  return m;
}

/// Where the ears' picture is in the head's picture (0..1).
const earRect = (0.0, 214 / 256, 40 / 256, 42 / 256);

/// Where the tied hair's picture is in the head's picture (0..1).
const tailRect = (48 / 256, 214 / 256, 64 / 256, 42 / 256);

/// The ears: two flat shells standing off the head's sides.
RMesh buildEarMesh() {
  final m = RMesh('ears');
  // (back from the ear's front edge, height, out from the head) and
  // where each is in the ear's picture.
  const rim = <(double, double, double, double, double)>[
    (0, 109, 0, 0.12, 0.14),
    (-8, 120, 7, 0.42, 0.02),
    (-22, 117, 12, 0.84, 0.10),
    (-29, 99, 13, 0.98, 0.42),
    (-25, 78, 9, 0.82, 0.74),
    (-13, 61, 4, 0.42, 0.98),
    (-2, 65, 0, 0.10, 0.90),
  ];
  for (final side in [1.0, -1.0]) {
    P3 at(double back, double y, double out) =>
        (side * (RHead.earX + out), y, -4 + back);
    double u(double p) => earRect.$1 + earRect.$3 * (0.04 + 0.92 * p);
    double v(double q) => earRect.$2 + earRect.$4 * (0.04 + 0.92 * q);
    for (final face in [0, 1]) {
      // (The side seen from beside the head, then the one behind it.)
      m.next(face == 0 ? (0, 100, -10) : (side * 300, 100, -60));
      final mid = m.add(at(-10, 92, face == 0 ? 2.5 : 1), u(0.38), v(0.5));
      final ring = [
        for (final (b, y, o, p, q) in rim) m.add(at(b, y, o), u(p), v(q)),
      ];
      for (var i = 0; i < ring.length; i++) {
        final a = ring[i], b = ring[(i + 1) % ring.length];
        m.tri(mid, a, b);
      }
    }
  }
  m.close((0, 100, 0));
  return m;
}

const _capDegs = <double>[
  0, 7, 14, 22, 30, 39, 48, 58, 68, 78, 88, 100, 116, 136, 158, 180, //
];

List<(double, int)> _both(List<double> half) => [
  for (var k = half.length - 1; k > 0; k--) (-half[k], k),
  for (var k = 0; k < half.length; k++) (half[k], k),
];

/// Where the hair's front edge lies, by degrees round from the front:
/// parted in the middle and falling to both sides over the brow's corners
/// and the temples, then back over the ears.
double hairEdgeAt(double deg) => _tab(const [
  0, 179, 7, 171, 14, 164, 22, 157, 30, 151, 39, 146, 48, 140, 58, 133, 68, //
  127, 78, 123, 88, 122, 100, 121, 116, 88, 136, 70, 180, 70,
], deg.abs());

/// Which lock of the hair a place [deg] round is in, as a number that
/// is whole on a lock's back and a half in the gap between two.
double hairLockAt(double deg) {
  final a = deg.abs();
  for (var k = 1; k < _capDegs.length; k++) {
    if (a <= _capDegs[k]) {
      return (k - 1 + (a - _capDegs[k - 1]) / (_capDegs[k] - _capDegs[k - 1])) /
          2;
    }
  }
  return (_capDegs.length - 1) / 2;
}

/// How far down the hair's picture its cap ends and its long part begins.
const hairCapV = 0.56, hairLongV = 0.62;

/// The cap's rows, from its front edge (0) to the crown (1).
const hairRows = <double>[0, 0.12, 0.3, 0.52, 0.74, 0.9];

/// The hair on the head: a solid mass over the skull, parted in the
/// middle and falling to both sides in locks. The parting and the locks
/// are in the mesh itself (a groove, ridges, a stepped edge that turns
/// under), so the hair's shape carries the hairline.
RMesh buildHairMesh() {
  final m = RMesh('hair');
  final cols = _both(_capDegs);
  P3 cap(double d, int k, double s, {bool under = false}) {
    final lock = k.isEven, front = d.abs() < 95;
    var edge = hairEdgeAt(d);
    // (Each lock ends at its own length.)
    if (front && k > 0) {
      edge +=
          (lock ? -4 : 3) + 6 * (((k * 37 + (d < 0 ? 11 : 0)) % 7) / 6 - 0.5);
    }
    final y = under ? edge + 8 : edge + (229 - edge) * s;
    final p = headPoint(d, y, hair: false);
    var t = 5 + 4.5 * smooth(0, 0.3, s);
    if (d.abs() < 112) t += (lock ? 1.6 : -1.8) * smooth(0.8, 0.15, s);
    if (k == 0) t -= 4.5 * smooth(0.02, 0.3, s) + 2.5 * smooth(0.2, 0, s);
    if (under) t = 0.6;
    final r = math.sqrt(p.$1 * p.$1 + p.$3 * p.$3);
    final f = r < 1 ? 1.0 : 1 + t / r;
    return (p.$1 * f, y + t * smooth(196, 232, y), p.$3 * f);
  }

  final rows = <List<int>>[
    [
      for (final (d, k) in cols)
        m.add(cap(d, k, 0, under: true), headU(d), hairCapV + 0.02),
    ],
    for (final s in hairRows)
      [
        for (final (d, k) in cols)
          m.add(cap(d, k, s), headU(d), hairCapV * (1 - 0.97 * s)),
      ],
  ];
  final top = cap(0, 2, 1);
  final crown = [
    for (final (d, _) in cols) m.add((0, top.$2 + 1, -6), headU(d), 0.004),
  ];
  for (var j = 0; j + 1 < cols.length; j++) {
    m.tri(crown[j], rows.last[j], rows.last[j + 1]);
    for (var i = 0; i + 1 < rows.length; i++) {
      m.quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]);
    }
  }
  m.close((0, 110, -5));
  m.bake(low: 0.55);
  return m;
}

/// The hair's length: it hangs from the back of the head down over the
/// neck, behind the ears, in locks that end at their own lengths.
RMesh buildLongHairMesh() {
  final m = RMesh('hair_long');
  const degs = <double>[
    -100, -114, -130, -147, -164, 180, 164, 147, 130, 114, 100, //
  ];
  // (height, how far off the neck's middle line it hangs; 0: on the head)
  const longRows = <(double, double)>[
    (112, 0),
    (74, 0),
    (38, 71),
    (-4, 75),
    (-48, 77),
    (-92, 76),
    (-116, 70),
    (-104, 50),
  ];
  final grid = <List<int>>[];
  for (final (i, (y0, off)) in longRows.indexed) {
    grid.add([
      for (final (j, d) in degs.indexed)
        () {
          P3 p;
          final lock = j.isOdd;
          var y = y0;
          if (off == 0) {
            final h = headPoint(d, y, hair: false);
            final r = math.sqrt(h.$1 * h.$1 + h.$3 * h.$3);
            final k = 1 + (i == 0 ? 9.0 : 11.5) / r;
            p = (h.$1 * k, y, h.$3 * k);
          } else {
            final th = d * math.pi / 180;
            var r = off * (0.86 + 0.14 * math.cos(th + math.pi).abs());
            if (i < longRows.length - 1) r += lock ? 2.5 : -2.5;
            if (i >= longRows.length - 2) y += lock ? -8 : 9;
            p = (r * math.sin(th) * 0.98, y, -14 + r * math.cos(th) * 1.02);
          }
          return m.add(
            p,
            0.03 + 0.94 * j / (degs.length - 1),
            hairLongV +
                (1 - hairLongV) *
                    (0.02 +
                        0.96 *
                            math.min(i, longRows.length - 2) /
                            (longRows.length - 2)),
          );
        }(),
    ]);
  }
  for (var i = 0; i + 1 < grid.length; i++) {
    for (var j = 0; j + 1 < degs.length; j++) {
      m.quad(grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]);
    }
  }
  m.close((0, 0, -10));
  m.bake(low: 0.5);
  return m;
}

/// The beard's columns (degrees) and rows.
const beardDegrees = <double>[0, 8, 16, 25, 34, 44, 54, 64, 73, 82];

/// Rows on the face, from the cheek line (0) to the jaw (1).
const beardOn = <double>[0, 0.14, 0.34, 0.5, 0.75, 1];

/// Rows hanging off the jaw, from the jaw (0) to the beard's end (1).
const beardOff = <double>[0.3, 0.6, 0.85, 1];

/// The beard, with how its picture is laid on it: [width] and [length]
/// mm of beard across and down the whole picture, [mouthV] where the
/// mouth's line is down it, and [lockU] where each of its locks' backs is
/// across it.
class BeardMesh {
  BeardMesh(this.mesh, this.width, this.length, this.mouthV, this.lockU);
  final RMesh mesh;
  final double width, length, mouthV;
  final List<double> lockU;
}

P3 _beardPoint(double deg, int k, int row) {
  final top = beardTop(deg), jaw = beardJaw(deg);
  final thick = _tab(const [0, 20, 34, 23, 54, 25, 73, 18, 82, 9], deg.abs());
  final lock = k.isEven;
  P3 on(double s) {
    final y = top + (jaw - top) * s;
    final p = headPoint(deg, y, hair: false);
    var t = 0.4 + (thick - 0.4) * math.pow(s, 0.7);
    // The moustache stands out over the mouth; the mouth sits in.
    t +=
        4.5 *
        math.exp(-math.pow((s - 0.15) / 0.1, 2)) *
        smooth(34, 12, deg.abs());
    t -=
        5 *
        math.exp(-math.pow((s - 0.36) / 0.07, 2)) *
        smooth(16, 6, deg.abs());
    // Its locks: ridges and gaps down it, deeper as it leaves the face.
    t += (lock ? 2.0 : -2.0) * smooth(0.3, 1, s);
    final r = math.sqrt(p.$1 * p.$1 + p.$3 * p.$3);
    return (p.$1 * (1 + t / r), y, p.$3 * (1 + t / r));
  }

  if (row < beardOn.length) return on(beardOn[row]);
  final under = row >= beardOn.length + beardOff.length;
  final f = under ? 1.0 : beardOff[row - beardOn.length];
  final p = on(1);
  var end = beardEnd(deg) + (lock ? -5 : 4);
  // Broad and square: it keeps its width nearly to its end.
  final kx = 1.04 - 0.2 * math.pow(f, 3);
  const axis = 48.0;
  var x = p.$1 * kx, z = axis + (p.$3 - axis) * (1 - 0.16 * f * f);
  var y = jaw + (end - jaw) * f;
  if (under) {
    x *= 0.72;
    z = axis + (z - axis) * 0.42;
    y += 12;
  }
  return (x, y, z);
}

/// The beard: a mass of its own that grows out of the cheeks and jaw
/// (flush with them at the cheek line, full at the chin), broad and
/// square, its locks and its turned-under end in the mesh.
BeardMesh buildBeardMesh() {
  final m = RMesh('beard');
  final cols = _both(beardDegrees);
  final rowsN = beardOn.length + beardOff.length + 1;
  final shown = rowsN - 1;
  double dist(P3 a, P3 b) => math.sqrt(
    math.pow(a.$1 - b.$1, 2) +
        math.pow(a.$2 - b.$2, 2) +
        math.pow(a.$3 - b.$3, 2),
  );
  // Across: the way round at the jaw. Down: the middle's own length.
  final across = <double>[0];
  for (var j = 1; j < cols.length; j++) {
    across.add(
      across.last +
          dist(
            _beardPoint(cols[j - 1].$1, 0, beardOn.length - 1),
            _beardPoint(cols[j].$1, 0, beardOn.length - 1),
          ),
    );
  }
  final down = <double>[0];
  for (var i = 1; i < shown; i++) {
    down.add(down.last + dist(_beardPoint(0, 0, i - 1), _beardPoint(0, 0, i)));
  }
  down.add(down.last);
  final width = across.last / 0.94, length = down.last / 0.94;
  final rows = <List<int>>[
    for (var i = 0; i < rowsN; i++)
      [
        for (var j = 0; j < cols.length; j++)
          m.add(
            _beardPoint(cols[j].$1, cols[j].$2, i),
            0.03 + across[j] / width,
            0.03 + down[i] / length,
          ),
      ],
  ];
  for (var i = 0; i + 1 < rowsN; i++) {
    for (var j = 0; j + 1 < cols.length; j++) {
      m.quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]);
    }
  }
  m.close((0, 20, 10));
  m.bake(low: 0.55);
  return BeardMesh(m, width, length, 0.03 + down[2] / length, [
    for (var j = 0; j < cols.length; j++)
      if (cols[j].$2.isEven) 0.03 + across[j] / width,
  ]);
}

/// How far down the cloth's picture the hood ends and the collar begins.
const clothHoodV = 0.62, clothCollarV = 0.66;

/// The hood, up: a thick shell round the head with its brim standing
/// forward over the brow, open in front down to the chest.
RMesh buildHoodMesh() {
  final m = RMesh('hood');
  const half = <double>[0, 18, 36, 50, 60, 68, 80, 96, 116, 138, 160, 180];
  final cols = _both(half);
  double edgeAt(double a) => _tab(const [
    0,
    144,
    18,
    147,
    36,
    141,
    50,
    116,
    60,
    64,
    68,
    -30,
    80,
    -128,
    180,
    -128,
  ], a);
  P3 at(double d, double s, {bool lining = false}) {
    final a = d.abs();
    final edge = edgeAt(a);
    var y = edge + (236 - edge) * s;
    if (lining) y += a < 70 ? 4 : 0;
    final p = headPoint(d, y, hair: false);
    var r = math.sqrt(p.$1 * p.$1 + p.$3 * p.$3);
    // Thick cloth standing off the hair; the brim forward of the brow;
    // slack behind the head; loose round the jaw and neck.
    var t = 21.0 + 12 * smooth(0.4, 0, s) * smooth(74, 40, a);
    t += 7 * smooth(0.5, 1, s);
    t += 9 * smooth(100, 180, a) * smooth(40, 110, y) * smooth(215, 150, y);
    if (lining) t -= 8;
    var want = r + t;
    if (y < 70) {
      final loose = 86 + 12 * smooth(-50, -128, y) - (lining ? 8 : 0);
      want = math.max(
        want,
        loose * smooth(80, 30, y) + want * smooth(30, 80, y),
      );
    }
    r = math.max(r, 1);
    return (p.$1 * want / r, y + t * smooth(196, 236, y), p.$3 * want / r);
  }

  double u(int j) => 0.02 + 0.96 * j / (cols.length - 1);
  const rowsS = <double>[0, 0.15, 0.35, 0.6, 0.82, 0.95];
  final rows = <List<int>>[
    [
      for (final (j, (d, _)) in cols.indexed)
        m.add(at(d, 0.03, lining: true), u(j), clothHoodV),
    ],
    for (final s in rowsS)
      [
        for (final (j, (d, _)) in cols.indexed)
          m.add(at(d, s), u(j), 0.02 + (clothHoodV - 0.06) * (1 - s)),
      ],
  ];
  final top = at(0, 1);
  final crown = [
    for (var j = 0; j < cols.length; j++)
      m.add((0, top.$2 + 2, -8), u(j), 0.01),
  ];
  for (var j = 0; j + 1 < cols.length; j++) {
    m.tri(crown[j], rows.last[j], rows.last[j + 1]);
    for (var i = 0; i + 1 < rows.length; i++) {
      m.quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]);
    }
  }
  m.close((0, 110, -5));
  m.bake(low: 0.45);
  return m;
}

/// The top of a hooded top: its collar round the neck and the slope of
/// the shoulders, so the head sits on something (the body is another
/// job).
RMesh buildCollarMesh() {
  final m = RMesh('collar');
  // (height, half width, half depth, middle)
  const rings = <(double, double, double, double)>[
    (-60, 50, 48, -18),
    (-70, 64, 60, -18),
    (-94, 76, 68, -18),
    (-114, 116, 82, -17),
    (-134, 170, 96, -15),
    (-152, 198, 104, -14),
  ];
  const sides = 14;
  final rows = <List<int>>[
    for (final (i, (y, rx, rz, zc)) in rings.indexed)
      [
        for (var k = 0; k <= sides; k++)
          m.add(
            (
              rx * math.sin(k * 2 * math.pi / sides + math.pi),
              y,
              zc + rz * math.cos(k * 2 * math.pi / sides + math.pi),
            ),
            0.02 + 0.96 * k / sides,
            clothCollarV + (0.98 - clothCollarV) * i / (rings.length - 1),
          ),
      ],
  ];
  for (var i = 0; i + 1 < rows.length; i++) {
    for (var k = 0; k < sides; k++) {
      m.quad(rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]);
    }
  }
  m.close((0, -160, -15));
  m.bake(low: 0.45);
  return m;
}

/// Where the glasses sit: each lens's middle, and the rims' sizes.
abstract final class RGlasses {
  static const x = 34.0, y = 106.5, z = 99.0;
  static const outer = 28.0, inner = 23.2, deep = 4.5;
  static const sides = 20;
}

/// The glasses' frame: two round rims, the bar between them and the two
/// arms back to the ears.
RMesh buildGlassesFrame() {
  final m = RMesh('glasses');
  void box(P3 a, P3 b, double w, double h) {
    // A bar from a to b, w across and h tall.
    final dx = b.$1 - a.$1, dz = b.$3 - a.$3;
    final l = math.sqrt(dx * dx + dz * dz);
    final px = l < 1e-6 ? 1.0 : dz / l * w / 2,
        pz = l < 1e-6 ? 0.0 : -dx / l * w / 2;
    final c = <int>[];
    m.next(((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2, (a.$3 + b.$3) / 2));
    for (final e in [a, b]) {
      for (final (sx, sy) in [(-1, -1), (1, -1), (1, 1), (-1, 1)]) {
        c.add(
          m.add((e.$1 + px * sx, e.$2 + h / 2 * sy, e.$3 + pz * sx), 0.5, 0.5),
        );
      }
    }
    for (var k = 0; k < 4; k++) {
      final n = (k + 1) % 4;
      m.quad(c[k], c[n], c[4 + n], c[4 + k]);
    }
    m.quad(c[0], c[1], c[2], c[3]);
    m.quad(c[4], c[5], c[6], c[7]);
  }

  const n = RGlasses.sides;
  for (final side in [1.0, -1.0]) {
    final cx = side * RGlasses.x;
    final ring = <List<int>>[];
    m.next(null);
    for (var k = 0; k < n; k++) {
      final a = k * 2 * math.pi / n;
      final s = math.sin(a), c = math.cos(a);
      // (The rims wrap a little round the face.)
      P3 at(double r, double z) =>
          (cx + r * s, RGlasses.y + r * c, z - 0.12 * (r * s * side + 8).abs());
      ring.add([
        m.add(at(RGlasses.inner, RGlasses.z), 0.5, 0.5),
        m.add(at(RGlasses.inner, RGlasses.z + RGlasses.deep), 0.5, 0.5),
        m.add(at(RGlasses.outer, RGlasses.z + RGlasses.deep), 0.5, 0.5),
        m.add(at(RGlasses.outer, RGlasses.z), 0.5, 0.5),
      ]);
    }
    for (var k = 0; k < n; k++) {
      final a = ring[k], b = ring[(k + 1) % n];
      final am = (k + 0.5) * 2 * math.pi / n;
      const rm = (RGlasses.inner + RGlasses.outer) / 2;
      m.from = (
        cx + rm * math.sin(am),
        RGlasses.y + rm * math.cos(am),
        RGlasses.z +
            RGlasses.deep / 2 -
            0.12 * (rm * math.sin(am) * side + 8).abs(),
      );
      for (var e = 0; e < 4; e++) {
        final f = (e + 1) % 4;
        m.quad(a[e], a[f], b[f], b[e]);
      }
    }
    // The arm, from the rim's outer edge back over the ear.
    final hinge = (
      side * (RGlasses.x + RGlasses.outer - 1),
      114.0,
      RGlasses.z - 1,
    );
    final bend = (side * (RHead.earX + 3.5), 118.0, 2.0);
    box(hinge, bend, 2.2, 4.5);
    box(bend, (side * (RHead.earX + 2.5), 104.0, -15.0), 2.2, 3.5);
  }
  // The bar between the rims.
  box(
    (-(RGlasses.x - RGlasses.inner - 1), 116, RGlasses.z + 2),
    (RGlasses.x - RGlasses.inner - 1, 116, RGlasses.z + 2),
    2.4,
    2.6,
  );
  m.close((0, 0, 0));
  m.bake(low: 0.4);
  return m;
}

/// The lenses: two discs, tinted darker at the top (their colour is the
/// corners': what shows through them is filtered by it).
RMesh buildLensMesh() {
  final m = RMesh('lenses');
  const n = RGlasses.sides;
  const r = RGlasses.inner + 0.6;
  List<double> tint(double up) {
    // (Linear light.) Rose-brown at the top, nearly clear below.
    final t = smooth(-1, 1, up);
    return [0.80 - 0.42 * t, 0.74 - 0.52 * t, 0.62 - 0.44 * t, 1];
  }

  for (final side in [1.0, -1.0]) {
    final cx = side * RGlasses.x;
    final z = RGlasses.z + RGlasses.deep / 2;
    final mid = m.add((cx, RGlasses.y, z - 0.12 * 8), 0.5, 0.5);
    m.col.addAll(tint(0));
    final rim = <int>[];
    for (var k = 0; k < n; k++) {
      final a = k * 2 * math.pi / n;
      final s = math.sin(a), c = math.cos(a);
      rim.add(
        m.add(
          (cx + r * s, RGlasses.y + r * c, z - 0.12 * (r * s * side + 8).abs()),
          0.5,
          0.5,
        ),
      );
      m.col.addAll(tint(c));
    }
    for (var k = 0; k < n; k++) {
      m.tri(mid, rim[k], rim[(k + 1) % n]);
    }
  }
  m.close((0, 100, -200));
  return m;
}
