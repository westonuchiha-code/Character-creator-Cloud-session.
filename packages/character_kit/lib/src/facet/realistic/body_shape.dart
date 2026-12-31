// The realistic style's whole body (master list 10n), built from the
// ground up: one welded skin for each figure (`body_figure.dart`), as
// the early 2000s built people.
//
// How it is put together:
//  - the core is one sheet of corners from the crown down the head, the
//    neck and the trunk to the crotch;
//  - each arm grows out of an opening in the trunk's side (its first
//    ring IS the opening's edge), the skin bound with the arms held out
//    in an A ([realisticBindArm]), so the shoulder's cap, the armpit and
//    the hips are each modelled whole;
//  - from the waist to the thighs' tops the skin is one piece
//    (`body_pelvis.dart`): the trunk's last row is the two legs'
//    openings, and each leg's first ring is one of them, closed under
//    the trunk by the seam's corner;
//  - the palm carries on from the wrist; the fingers, the feet and the
//    ears are small closed pieces of their own.
//
// A figure is modelled once, as drawn; the body sliders then move its
// corners (every part by the rule of the spec's own rings), so the
// skin's layout and its picture never change.
import 'dart:math' as math;
import 'dart:typed_data';

import '../body.dart' show facetBindJoints;
import '../mesh.dart' show facetJoints;
import '../parts.dart' show PartSlot;
import '../spec.dart';
import 'body_figure.dart';
import 'body_pelvis.dart';
import 'body_spec.dart';
import 'body_wear.dart';
import 'low_cloths.dart';
import 'low_panels.dart';
import 'low_shoe_panels.dart';
import 'low_top_panels.dart';
import 'low_skirt.dart' show LowSkirtBody;
import 'face_light.dart';
import 'face_heads_shape.g.dart';
import 'face_art.dart';
import 'body_accessories.dart';
import 'face_paint.dart' show RFaceMap;
import 'ps2_shape.dart';

/// The pictures a body's pieces are drawn with: its skin, and what its
/// underwear is painted on (laid out exactly as the skin's, see-through
/// where there is no cloth), and the face's (the front of the head seen
/// from in front: the picture a game swaps for another expression).
enum RPage {
  skin,
  under,
  face,
  glasses,
  accessory,
  skirt,
  hair,
  hat,
  frame,
  lens,
  gear,
  panel,
  top,
  shoe,
}

/// One piece of a body: a mesh of its own in the file.
class RPart {
  RPart(this.name, this.page, {this.zone, this.slot});

  /// Its node's name: `body_<zone>` for the skin (the bare-body zones'
  /// own names), `wear_<what>` for what is worn.
  final String name;
  final RPage page;

  /// The skin zone it is (a game hides the zones a garment covers).
  final String? zone;

  /// For what is worn: its slot ('top', 'bottom').
  final String? slot;

  final pos = <double>[], nor = <double>[], uv = <double>[];
  final joints = <int>[];
  final weights = <double>[];
  final idx = <int>[];

  int get count => pos.length ~/ 3;
  int get triangles => idx.length ~/ 3;

  int add(V3 p, V3 n, double u, double v, Map<int, double> w) {
    pos.addAll([p.$1, p.$2, p.$3]);
    nor.addAll([n.$1, n.$2, n.$3]);
    uv.addAll([u, v]);
    // (The four strongest joints, their shares adding up to one.)
    final e = w.entries.where((e) => e.value > 1e-4).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = e.take(4).toList();
    final sum = top.fold(0.0, (a, b) => a + b.value);
    for (var k = 0; k < 4; k++) {
      joints.add(k < top.length ? top[k].key : 0);
      weights.add(k < top.length ? top[k].value / sum : 0);
    }
    return count - 1;
  }
}

int _j(String name) => facetJoints.indexOf(name);

V3 _add(V3 a, V3 b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
V3 _sub(V3 a, V3 b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
V3 _mul(V3 a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);
V3 _lerp(V3 a, V3 b, double t) => (
  a.$1 + (b.$1 - a.$1) * t,
  a.$2 + (b.$2 - a.$2) * t,
  a.$3 + (b.$3 - a.$3) * t,
);
V3 _cross(V3 a, V3 b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
double _dot(V3 a, V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
V3 _unit(V3 a) {
  final l = math.sqrt(_dot(a, a));
  return l < 1e-12 ? (0, 1, 0) : (a.$1 / l, a.$2 / l, a.$3 / l);
}

/// Where the pictures' pieces are (texels of a 1024 picture: x, y, w, h).
abstract final class RAtlas {
  static const size = 1024.0;

  /// The margin inside each piece (its edge texels are painted on out
  /// into it, so a blurred or shrunken picture shows no seam).
  static const pad = 3.0;
  static const head = (0.0, 0.0, 512.0, 352.0);
  static const trunk = (0.0, 352.0, 512.0, 672.0);
  static const leg = (512.0, 352.0, 240.0, 672.0);
  static const arm = (752.0, 352.0, 160.0, 448.0);
  static const palm = (912.0, 352.0, 112.0, 112.0);
  static const finger = (912.0, 464.0, 56.0, 128.0);
  static const thumb = (968.0, 464.0, 56.0, 128.0);
  static const foot = (752.0, 800.0, 272.0, 224.0);
  static const earFront = (512.0, 0.0, 64.0, 96.0);
  static const earBack = (576.0, 0.0, 64.0, 96.0);
}

/// One corner of the figure as modelled.
class RCorner {
  RCorner(this.at, this.weight);

  /// Where it is on the figure as drawn (the skin's bind: arms in an A).
  V3 at;

  /// The joints it follows ([facetJoints]' numbers).
  Map<int, double> weight;

  /// How much it belongs to the head, an arm and a leg when the body
  /// sliders move it (the rest: the trunk); [side] +1 the figure's left.
  double head = 0, arm = 0, leg = 0;
  int side = 0;

  /// Part of a hand or a foot (scaled as one).
  bool hand = false, foot = false;
}

/// A sheet of corners: [rows] by [cols], each a corner of the figure
/// (sheets share the corners where they are joined). Its picture is laid
/// out straight: a column's place across ([u]) and a row's down ([v])
/// its piece of the picture ([rect]).
class RSheet {
  RSheet(this.name, this.rows, this.cols, this.rect, {this.sided = false})
    : corner = List.filled(rows * cols, 0),
      u = List.filled(cols, 0),
      v = List.filled(rows, 0);
  final String name;
  final int rows, cols;
  final (double, double, double, double) rect;

  /// One a side (modelled on the left, mirrored for the right).
  final bool sided;
  final List<int> corner;
  final List<double> u, v;

  /// Squares left out (an arm's opening).
  bool Function(int i, int j)? hole;

  /// The skin zones: a name and the rows it runs between.
  final zones = <(String, int, int)>[];

  /// Its triangles are wound the other way.
  bool flip = false;

  /// Its picture, where it is not the skin's.
  RPage page = RPage.skin;

  /// Where a corner is in its picture, where that is not laid out by
  /// rows and columns (the face: seen from in front).
  (double, double) Function(int i, int j)? place;

  /// Where the corner ([i], [j]) is in its picture.
  (double, double) uv(int i, int j) => place?.call(i, j) ?? (uAt(j), vAt(i));

  int at(int i, int j) => corner[i * cols + j];

  double uAt(int j) =>
      (rect.$1 + RAtlas.pad + (rect.$3 - 2 * RAtlas.pad) * u[j]) / RAtlas.size;
  double vAt(int i) =>
      (rect.$2 + RAtlas.pad + (rect.$4 - 2 * RAtlas.pad) * v[i]) / RAtlas.size;
}

// ------------------------------------------------------------ the core

/// The core's columns round the head (degrees from the front, one side:
/// crowded to the face) and round the trunk (a turn of its outline).
const _headDeg = <double>[
  0, 5.5, 11.5, 18.5, 27, 38, 52, 68, 86, 106, 130, 155, 180, //
];
const _trunkDeg = <double>[
  0, 14, 28, 42, 55, 68, 90, 112, 125, 138, 152, 166, 180, //
];

/// The head's rows (shares of its height above the chin).
const _headRows = <double>[
  0.985, 0.95, 0.905, 0.85, 0.78, 0.7, 0.62, 0.565, 0.52, 0.475, 0.43, //
  0.39, 0.36, 0.335, 0.31, 0.288, 0.26, 0.23, 0.195, 0.165, 0.13, 0.095,
  0.06, 0.025, 0, -0.035, -0.075,
];

/// The first and last columns of an arm's opening (one side), and how
/// many rows it is tall.
const _holeFront = 5, _holeBack = 7, _holeRows = 3;

// The far crossing of a ray from the origin toward (s, c) with an
// ellipse (half width a, half depth d, its middle at z = zc).
double _ellipse(double s, double c, double a, double d, double zc) {
  final qa = s * s / (a * a) + c * c / (d * d);
  final qb = -2 * c * zc / (d * d);
  final qc = zc * zc / (d * d) - 1;
  final disc = qb * qb - 4 * qa * qc;
  if (disc < 0) return 0;
  final t = (-qb + math.sqrt(disc)) / (2 * qa);
  return t > 0 ? t : 0;
}

/// A figure's shape as drawn: every corner of its sheets.
class RForm {
  RForm(this.f);
  final RFigure f;

  static final _forms = <(RealisticSex, int?), RForm>{};

  /// A figure's shape, with its own head or whole head [head] (as that
  /// head's pictures have it: its width by height, its jaw and chin,
  /// how deep its skull is in front and behind, how far its nose
  /// stands out).
  static RForm of(RealisticSex sex, [int? head]) => _forms[(sex, head)] ??=
      head == null ? RForm(sex.figure) : RForm(_headed(RForm.of(sex), head));

  static const _wideAt = [
    0.9, 0.84, 0.78, 0.72, 0.68, 0.26, 0.22, 0.18, 0.14, 0.1, 0.06, 0.03, //
  ];
  static const _frontAt = [0.9, 0.8, 0.7, 0.62, 0.2, 0.12, 0.05];
  static const _backAt = [0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3];

  static RFigure _headed(RForm base, int head) {
    final m = rFaceHeadShapes[head];
    final f = base.f;
    var o = 2;
    final kw = <double>[], kf = <double>[], kb = <double>[];
    for (final h in _wideAt) {
      final a = h >= 0.23
          ? rTab(f.head, h, stride: 4)
          : rTab(f.jaw, h, stride: 3);
      kw
        ..add(h)
        ..add((m[o++] / a).clamp(0.8, 1.7));
    }
    for (final h in _frontAt) {
      kf
        ..add(h)
        ..add((m[o++] / base.profile(h).$1).clamp(0.85, 1.3));
    }
    var out = 0.0;
    for (var h = 0.3; h <= 0.42; h += 0.01) {
      out = math.max(out, base.profile(h).$1);
    }
    out -= (base.profile(0.62).$1 + base.profile(0.2).$1) / 2;
    final noseOut = m[o++];
    var nose = (noseOut / out).clamp(0.5, 1.3);
    for (final h in _backAt) {
      kb
        ..add(h)
        ..add((m[o++] / base.profile(h).$2).clamp(0.85, 1.25));
    }
    final thick = rTab(kw, 0.14);
    final (na, nd0, nd1, nz0, nz1) = f.neck;
    final nw = (1 + 0.7 * (thick - 1)).clamp(0.95, 1.35);
    final nd = (1 + 0.45 * (thick - 1)).clamp(0.95, 1.25);
    RFigure made() => f.withHead(
      head: [
        for (var i = 0; i < f.head.length; i += 4) ...[
          f.head[i],
          f.head[i + 1] * rTab(kw, f.head[i]),
          f.head[i + 2] * rTab(kf, f.head[i]),
          f.head[i + 3] * rTab(kb, f.head[i]),
        ],
      ],
      jaw: [
        for (var i = 0; i < f.jaw.length; i += 3) ...[
          f.jaw[i],
          // (Under the chin the floor keeps its own flat run back to
          // the throat: a broad jaw is no double chin.)
          f.jaw[i + 1] *
              (f.jaw[i] < 0
                  ? rTab(kw, f.jaw[i]).clamp(0.9, 1.12)
                  : rTab(kw, f.jaw[i])),
          f.jaw[i + 2] *
              (f.jaw[i] < 0
                  ? rTab(kf, f.jaw[i]).clamp(0.9, 1.06)
                  : rTab(kf, f.jaw[i])),
        ],
      ],
      neck: (na * nw, nd0 * nd, nd1 * nd, nz0, nz1),
      nose: nose,
      faceWide: m[0],
      faceDeep: m[1],
    );
    // The head as built is then measured as its pictures were, and
    // brought to them: its outline from the side (with the nose, the
    // lips and the chin on it) is the picture's own.
    for (var pass = 0; pass < 3; pass++) {
      final form = RForm(made());
      for (final (i, h) in _frontAt.indexed) {
        final want = m[14 + i];
        kf[i * 2 + 1] = (kf[i * 2 + 1] * want / form.profile(h).$1).clamp(
          0.7,
          1.4,
        );
      }
      for (final (i, h) in _backAt.indexed) {
        final want = m[22 + i];
        kb[i * 2 + 1] = (kb[i * 2 + 1] * want / form.profile(h).$2).clamp(
          0.7,
          1.35,
        );
      }
      var now = 0.0;
      for (var h = 0.3; h <= 0.42; h += 0.01) {
        now = math.max(now, form.profile(h).$1);
      }
      // (The nose stands out of the line from the brow to the mouth.)
      final under = (form.profile(0.62).$1 + form.profile(0.2).$1) / 2;
      final wantTip = (m[17] + m[18]) / 2 + noseOut;
      nose = (nose * (1 + (wantTip - now) / math.max(now - under, 0.03))).clamp(
        0.35,
        1.4,
      );
    }
    return made();
  }

  static final _turnCos = math.cos(RFaceArt.sideTurn * math.pi / 180);
  static final _turnSin = math.sin(RFaceArt.sideTurn * math.pi / 180);

  /// How far the head stands to the front and to the back of its
  /// upright line at height [h], seen from the side as the whole
  /// heads' side pictures are ([RFaceArt.sideTurn]).
  (double, double) profile(double h) {
    var hi = -9.0, lo = 9.0;
    for (var deg = 0.0; deg <= 180; deg += 3) {
      final (x, z) = headShare(deg, h);
      final v = z * _turnCos - x.abs() * _turnSin;
      if (v > hi) hi = v;
      if (v < lo) lo = v;
    }
    return (hi, -lo);
  }

  bool get female => f.female;

  /// The one light the whole head and neck are painted in.
  late final RHeadLight light = RHeadLight(this);

  // ---- the head (shares of its height; z from its upright line)

  /// The head's skin: how far from its upright line at height [h],
  /// [deg] round from the front, and how much of that is face or skull
  /// (0: neck).
  (double, double) headRadius(double deg, double h) {
    final th = deg * math.pi / 180;
    final s = math.sin(th).abs(), c = math.cos(th);
    final ad = math.acos(c.clamp(-1.0, 1.0)) * 180 / math.pi;
    final j = jawLine(ad);
    if (h >= j) return (_skull(s, c, h), 1);
    // Under the jaw and the skull's base the head runs into the neck:
    // one smooth curve from the head's own edge (at its own slope) in
    // to the neck's round, with no bump or fold on the way.
    final span = jawSpan(ad);
    final n = _neckRound(s, c, h);
    if (h <= j - span) return (n, 0);
    const e = 0.004;
    final rj = _skull(s, c, j);
    final d0 = rj - _neckRound(s, c, j);
    // (The head's slope at its edge, less the neck's: never so steep
    // that the curve would turn back on itself.)
    var m =
        -((_skull(s, c, j + e) - rj) / e -
            (_neckRound(s, c, j) - _neckRound(s, c, j - e)) / e) *
        span;
    m = d0 > 0 ? m.clamp(-3 * d0, 0.0) : m.clamp(0.0, -3 * d0);
    final t = (j - h) / span;
    final d =
        d0 * (2 * t * t * t - 3 * t * t + 1) + m * (t * t * t - 2 * t * t + t);
    return (n + d, rSmooth(1, 0, t));
  }

  /// Where the head ends and the neck begins, [deg] round from the
  /// front (0 to 180): under the chin, up the jaw to under the ear,
  /// along the skull's base to the nape.
  static double jawLine(double deg) =>
      0.13 * rSmooth(45, 85, deg) + 0.1 * rSmooth(85, 125, deg);

  /// How far down from [jawLine] the head takes to run into the neck.
  static double jawSpan(double deg) =>
      0.04 + 0.085 * rSmooth(40, 85, deg) + 0.105 * rSmooth(80, 120, deg);

  // The face and skull's own round at a height (no neck).
  double _skull(double s, double c, double h) {
    // (The skull's table above and the jaw's below are one outline:
    // each runs into the other about where they meet.)
    final up = rSmooth(0.2, 0.26, h);
    double of(int col) {
      final skull = rTab(f.head, h, stride: 4, col: col);
      if (up >= 1) return skull;
      final jaw = rTab(f.jaw, h, stride: 3, col: col);
      return jaw + (skull - jaw) * up;
    }

    final a = of(1);
    if (c >= 0) {
      final d = of(2);
      const n = 2.3;
      return 1 / math.pow(math.pow(s / a, n) + math.pow(c / d, n), 1 / n);
    }
    final d =
        rTab(f.head, h, stride: 4, col: 3) * rSmooth(-0.04, 0.07, h) + 1e-4;
    final aa = math.min(a, rTab(f.head, h, stride: 4));
    const n = 2.1;
    return 1 / math.pow(math.pow(s / aa, n) + math.pow(-c / d, n), 1 / n);
  }

  // The neck's round at a height: set back from the head's upright
  // line, tapering up from its foot.
  double _neckRound(double s, double c, double h) {
    final (na, nd0, nd1, nz0, nz1) = f.neck;
    final low = rSmooth(0.24, -0.08, h);
    final wide = 0.95 + 0.13 * rSmooth(0.12, -0.09, h);
    return _ellipse(
      s,
      c,
      na * wide,
      (nd0 + (nd1 - nd0) * low) * wide,
      nz0 + (nz1 - nz0) * low,
    );
  }

  /// The face's own forms (out of the head's round, shares of its
  /// height) at [x] from its middle, height [h].
  double faceForms(double x, double h) {
    x /= f.faceWide;
    final ax = x.abs();
    final fem = female;
    var z = 0.0;
    // (Every form is where the face's picture has it: `RFaceMap`.)
    // The nose: its ridge from the dip between the eyes out to the tip,
    // the wings beside it, the nostrils' underside cut back to the lip.
    final nh = rTab(const [
      0.61, 0, 0.575, 0.004, 0.54, 0.018, 0.5, 0.04, 0.455, 0.062, 0.405, //
      0.082, 0.365, 0.094, 0.335, 0.096, 0.31, 0.084, 0.288, 0.058, 0.272,
      0.03, 0.258, 0.008, 0.245, 0,
    ], h);
    final nw = rTab(const [
      0.6, 0.045, 0.54, 0.036, 0.47, 0.042, 0.405, 0.054, 0.36, 0.07, //
      0.32, 0.074, 0.29, 0.06,
    ], h);
    z += nh * f.nose * (fem ? 0.8 : 0.94) * rBell(x, nw * (fem ? 0.86 : 1));
    // The dip between the eyes, under the brow.
    z -= (fem ? 0.008 : 0.014) * rBell2(x, h - 0.555, 0.06, 0.03);
    // The brow's ridge, the eye sockets and the eyes in them, the
    // cheekbones.
    z +=
        (fem ? 0.012 : 0.034) *
        rBell(h - 0.618, 0.034) *
        rSmooth(0.31, 0.16, ax);
    z -= (fem ? 0.034 : 0.046) * rBell2(ax - 0.144, h - 0.528, 0.07, 0.04);
    z += 0.016 * rBell2(ax - 0.142, h - 0.526, 0.042, 0.026);
    z += (fem ? 0.022 : 0.024) * rBell2(ax - 0.21, h - 0.43, 0.075, 0.055);
    // (The cheeks fall away under the cheekbones toward the mouth.)
    z -= (fem ? 0.008 : 0.014) * rBell2(ax - 0.2, h - 0.25, 0.07, 0.07);
    if (fem) z += 0.008 * rBell2(ax - 0.16, h - 0.33, 0.085, 0.06);
    // The lips, the fold under them and the chin's ball.
    z += (fem ? 0.017 : 0.026) * rBell2(x, h - 0.232, 0.085, 0.022);
    z += (fem ? 0.016 : 0.024) * rBell2(x, h - 0.178, 0.07, 0.02);
    z -= 0.006 * rBell2(x, h - 0.205, 0.095, 0.006);
    z -= 0.018 * rBell2(x, h - 0.135, 0.075, 0.022);
    z += (fem ? 0.03 : 0.032) * rBell2(x, h - 0.062, 0.07, 0.042);
    return z;
  }

  /// The head's skin, [h] of its height above the chin, [deg] round
  /// from the front (positive: the figure's left), and how much of it
  /// is face or skull.
  (V3, double) headPoint(double deg, double h) {
    final (r, face) = headRadius(deg, h);
    final (x, z) = headShare(deg, h);
    final k = f.headH;
    return ((x * k, f.chinY + h * k, f.headZ + z * k), face);
  }

  /// The same from the head's upright line, in shares of its height:
  /// to the figure's left, and to the front.
  (double, double) headShare(double deg, double h) {
    final th = deg * math.pi / 180;
    final (r, face) = headRadius(deg, h);
    var x = r * math.sin(th), z = r * math.cos(th);
    if (z > 0.12 && face > 0) {
      z += faceForms(x, h) * face * rSmooth(0.12, 0.2, z);
    }
    return (x, z);
  }

  // ---- the trunk

  double _t(double y, int col) => rTab(f.trunk, y, stride: 6, col: col);

  /// The trunk's outline at height [y], [deg] of a turn round it from
  /// the front (one side: x from the middle), before its own forms.
  V3 trunkOutline(double deg, double y) {
    final th = deg * math.pi / 180;
    final s = math.sin(th).abs(), c = math.cos(th);
    final w = _t(y, 1), zf = _t(y, 2), zb = _t(y, 3), zw = _t(y, 4);
    final e = 2 / _t(y, 5);
    final ax = w * math.pow(s, e);
    final z = c >= 0
        ? zw + (zf - zw) * math.pow(c, e)
        : zw - (zw - zb) * math.pow(-c, e);
    return (ax, y, z);
  }

  /// The trunk's own forms, out of its round (muscles, breasts, the
  /// furrows: the figure's list), on the skin [x0] from the middle at
  /// height [y], facing [c] (1 the front, -1 the back): its place from
  /// the middle and its z with them.
  (double, double) trunkForms(
    double x0,
    double y,
    double z,
    double c, {
    bool breasts = true,
  }) {
    final front = rSmooth(-0.1, 0.35, c), back = rSmooth(0.1, -0.35, c);
    var ax = x0;
    final side = (1 - front) * (1 - back);
    for (var i = 0; i < f.forms.length; i += 8) {
      final kind = f.forms[i];
      if (kind == 3 && !breasts) continue;
      final dx = x0 - f.forms[i + 2], dy = y - f.forms[i + 3];
      final up = rBell(dy, f.forms[i + (dy >= 0 ? 6 : 7)]);
      if (kind == 2) {
        ax += f.forms[i + 1] * side * up;
        continue;
      }
      final d = f.forms[i + 1] * up * rBell(dx, f.forms[i + (dx < 0 ? 4 : 5)]);
      if (kind == 1) {
        z -= d * back;
      } else {
        z += d * front;
        // (A breast also stands out to the side a little.)
        if (kind == 3) ax += 0.2 * d * front * rSmooth(0.06, 0.12, x0);
      }
    }
    return (ax, z);
  }

  /// The trunk's skin at height [y] (the waist and up: the hips are
  /// [pelvis]'s), [deg] of a turn round its outline from the front
  /// (positive: the figure's left).
  ///
  /// Without [breasts]: her ribs alone (the low-poly figure's chest is a
  /// form of its own on them, `ps2BareBust`).
  V3 trunkPoint(double deg, double y, {bool breasts = true}) {
    final o = trunkOutline(deg, y);
    final (ax, z) = trunkForms(
      o.$1,
      y,
      o.$3,
      math.cos(deg * math.pi / 180),
      breasts: breasts,
    );
    return (deg.sign * ax, y, z);
  }

  /// The hips: the waist down to the thighs' tops, one piece.
  late final pelvis = RPelvis(this);

  /// The trunk's columns (a turn of its outline, one side).
  static const trunkDeg = _trunkDeg;

  // ---- the limbs

  /// The left arm's own directions with the skin bound: along it (down
  /// and out) and across it (up and out).
  static final armAlong = (
    math.sin(realisticBindArm * math.pi / 180),
    -math.cos(realisticBindArm * math.pi / 180),
    0.0,
  );
  static final armOut = (
    math.cos(realisticBindArm * math.pi / 180),
    math.sin(realisticBindArm * math.pi / 180),
    0.0,
  );

  V3 get shoulder => (f.shoulderX, f.shoulderY, 0);

  /// How far down the arm [t] is from the shoulder joint (metres).
  double armLength(double t) =>
      t <= 1 ? t * f.upperArm : f.upperArm + (t - 1) * f.foreArm;

  // A ring's radius toward [psi] (degrees: 0 the front, 90 out, 180 the
  // back, 270 in), from its four.
  static (double, double) _ring(
    double psi,
    double out,
    double inn,
    double front,
    double back,
  ) {
    final r = psi * math.pi / 180;
    final s = math.sin(r), c = math.cos(r);
    return (s * (s >= 0 ? out : inn), c * (c >= 0 ? front : back));
  }

  /// The left arm's skin at [t] (0.34 and on), [psi] degrees round it.
  V3 armPoint(double t, double psi) {
    double v(int col) => rTab(f.arm, t, stride: 7, col: col);
    final (o, z) = _ring(psi, v(1), v(2), v(3), v(4));
    final mid = _add(shoulder, _mul(armAlong, armLength(t)));
    return _add(_add(mid, _mul(armOut, o + v(5))), (0, 0, z + v(6)));
  }

  /// The edge of the arm's opening in the trunk's side, [psi] degrees
  /// round it (90 its top, 270 the armpit).
  V3 armRoot(double psi) {
    final a = f.armRoot;
    final top = (f.shoulderX + a[0], f.shoulderY + a[1]);
    final bot = (f.shoulderX + a[2], f.shoulderY + a[3]);
    final r = psi * math.pi / 180;
    final s = math.sin(r), c = math.cos(r);
    return (
      (top.$1 + bot.$1) / 2 + (top.$1 - bot.$1) / 2 * s,
      (top.$2 + bot.$2) / 2 + (top.$2 - bot.$2) / 2 * s,
      a[6] + c * (c >= 0 ? a[4] : a[5]),
    );
  }

  /// The heights of the rows of the trunk the opening spans.
  List<double> get holeRows {
    final a = f.armRoot;
    final mid = f.shoulderY + (a[1] + a[3]) / 2, half = (a[1] - a[3]) / 2;
    return [
      for (final k in const [0.9, 0.31, -0.31, -0.9]) mid + half * k,
    ];
  }

  /// Where the leg's middle is at height [y] (the line hip, knee,
  /// ankle), for the left leg, and how far along it (0, 1, 2).
  (double, double) legLine(double y) {
    final kx = f.legX + f.stance / 2, ax = f.legX + f.stance;
    if (y >= f.kneeY) {
      final t = (f.legTopY - y) / (f.legTopY - f.kneeY);
      return (f.legX + (kx - f.legX) * math.max(t, 0.0), t);
    }
    final t = (f.kneeY - y) / (f.kneeY - f.ankleY);
    return (kx + (ax - kx) * t, 1 + t);
  }

  double legHeight(double t) => t <= 1
      ? f.legTopY + (f.kneeY - f.legTopY) * t
      : f.kneeY + (f.ankleY - f.kneeY) * (t - 1);

  /// The left leg's skin at [t] (0.3 and on), [psi] degrees round it.
  V3 legPoint(double t, double psi) {
    double v(int col) => rTab(f.leg, t, stride: 7, col: col);
    final (o, z) = _ring(psi, v(2), v(4), v(1), v(3));
    final y = legHeight(t);
    final (x, _) = legLine(y);
    return (x + o + v(5), y, z + v(6));
  }
}

// -------------------------------------------------------- the figure

/// A figure's sheets and corners as modelled (the same for a body
/// however its sliders stand): made once for each of the two.
class RModel {
  RModel._(this.sex, this.head) : form = RForm.of(sex, head) {
    _core();
    _legs();
    _arms();
    _hands();
    _feet();
    _ears();
    _mirror();
  }

  static final _made = <(RealisticSex, int?), RModel>{};

  /// The figure of [sex], with its own head or whole head [head]
  /// ([RForm.of]).
  static RModel of(RealisticSex sex, [int? head]) {
    final had = _made[(sex, head)];
    if (had != null) return had;
    // (A few heads at a time are kept.)
    final heads = _made.keys.where((k) => k.$2 != null).toList();
    if (heads.length >= 4) _made.remove(heads.first);
    return _made[(sex, head)] = RModel._(sex, head);
  }

  final RealisticSex sex;
  final int? head;
  final RForm form;
  RFigure get f => form.f;

  final corners = <RCorner>[];
  final sheets = <RSheet>[];

  /// Each corner's twin on the other side (itself, on the middle).
  late final List<int> twin;

  late final RSheet core;
  late final int coreRows, headEnd, holeTop, chestEnd, hipsRow;

  /// The core's rows' heights (head rows: of the figure, metres).
  final coreY = <double>[];

  int _new(V3 at, Map<int, double> w, {int side = 0}) {
    corners.add(RCorner(at, w)..side = side);
    return corners.length - 1;
  }

  // ---- weights

  Map<int, double> _trunkWeight(V3 p, {double face = 0, double h = -1}) {
    final y = p.$2, ax = p.$1.abs();
    final headY = f.chinY + 0.08 * f.headH;
    // (The face and skull follow the head whole; the neck under them
    // turns part of the way.)
    final head = math.max(
      face * rSmooth(-0.09, 0.02, h),
      rSmooth(f.neckY + 0.012, headY + 0.03, y),
    );
    final neckShare =
        rSmooth(f.neckY - 0.03, f.neckY + 0.018, y) *
        rSmooth(f.neckR * 1.9, f.neckR * 1.15, ax);
    final w = <int, double>{
      _j('head'): head,
      _j('neck'): (1 - head) * neckShare,
    };
    var body = (1 - head) * (1 - neckShare);
    if (body <= 0) return w;
    final side = p.$1 >= 0 ? 'L' : 'R';
    final leg =
        0.8 *
        rSmooth(f.legTopY + 0.035, f.crotchY - 0.01, y) *
        rSmooth(0.012, 0.075, ax);
    w[_j('upperLeg$side')] = body * leg;
    body *= 1 - leg;
    if (y >= f.chestY) {
      w[_j('chest')] = body;
    } else if (y >= f.spineY) {
      final t = rSmooth(f.spineY, f.chestY, y);
      w[_j('chest')] = body * t;
      w[_j('spine')] = body * (1 - t);
    } else if (y >= f.hipsY) {
      final t = rSmooth(f.hipsY, f.spineY, y);
      w[_j('spine')] = body * t;
      w[_j('hips')] = body * (1 - t);
    } else {
      w[_j('hips')] = body;
    }
    return w;
  }

  // ---- the core

  void _core() {
    final hole = form.holeRows;
    final rows = <(int, double)>[
      (0, 1.0),
      for (final h in _headRows) (1, h),
      (2, hole[0] + 0.025),
      (2, hole[0] + 0.012),
      for (final y in hole) (2, y),
      for (final y in f.trunkRows) (2, y),
    ];
    coreRows = rows.length;
    headEnd = _headRows.length;
    holeTop = headEnd + 3;
    const cols = 25;
    final s = core = RSheet('core', coreRows, cols, RAtlas.trunk);
    sheets.add(s);
    final crown = _new(
      (0, f.height, f.headZ - 0.02 * f.headH),
      {_j('head'): 1},
    );
    corners[crown].head = 1;
    for (var i = 0; i < coreRows; i++) {
      final (kind, v) = rows[i];
      coreY.add(kind == 2 ? v : f.chinY + v * f.headH);
      for (var j = 0; j < cols; j++) {
        if (kind == 0) {
          s.corner[i * cols + j] = crown;
          continue;
        }
        if (j == cols - 1) {
          s.corner[i * cols + j] = s.corner[i * cols];
          continue;
        }
        final m = (j - 12).abs(), sign = (j - 12).sign.toDouble();
        // (The columns turn from the head's spread to the trunk's down
        // the neck.)
        final mix = kind == 2 ? 1.0 : rSmooth(0.16, -0.12, v);
        final deg = sign * (_headDeg[m] + (_trunkDeg[m] - _headDeg[m]) * mix);
        late V3 p;
        var face = 0.0;
        if (kind == 1) {
          (p, face) = form.headPoint(deg, v);
        } else if (v < form.pelvis.top) {
          p = form.pelvis.corePoint(m, sign, v);
        } else {
          p = form.trunkPoint(deg, v);
        }
        final n = _new(
          p,
          _trunkWeight(p, face: face, h: kind == 1 ? v : -1),
          side: m == 0 || m == 12 ? 0 : sign.toInt(),
        );
        corners[n].head = kind == 1 ? math.max(face, rSmooth(0.0, 0.2, v)) : 0;
        s.corner[i * cols + j] = n;
      }
    }
    // The arms' openings.
    s.hole = (i, j) =>
        i >= holeTop &&
        i < holeTop + _holeRows &&
        ((j >= 12 + _holeFront && j < 12 + _holeBack) ||
            (j >= 12 - _holeBack && j < 12 - _holeFront));
    chestEnd = coreY.indexWhere((y) => (y - f.chestCut).abs() < 1e-6);
    hipsRow = coreY.indexWhere((y) => (y - f.hipsY).abs() < 1e-6);
    assert(chestEnd > 0 && hipsRow > 0);
    s.zones.addAll([
      ('neck', headEnd, holeTop),
      ('chest', holeTop, chestEnd),
      ('belly', chestEnd, hipsRow),
      ('hips', hipsRow, coreRows - 1),
    ]);
    // The head is a sheet of its own on the same corners (its own piece
    // of the picture).
    final hs = RSheet('head', headEnd + 1, cols, RAtlas.head);
    for (var i = 0; i <= headEnd; i++) {
      for (var j = 0; j < cols; j++) {
        hs.corner[i * cols + j] = s.corner[i * cols + j];
      }
    }
    hs.zones.add(('head', 0, headEnd));
    sheets.add(hs);
    // The face is a sheet of its own on the same corners again, cut out
    // of the head's: its picture is the front of the head seen from in
    // front (`RFaceMap`), the one a game swaps for another expression.
    hs.hole = (i, j) =>
        i >= faceRows.$1 &&
        i < faceRows.$2 &&
        j >= faceCols.$1 &&
        j < faceCols.$2;
    final fs = RSheet(
      'face',
      faceRows.$2 - faceRows.$1 + 1,
      faceCols.$2 - faceCols.$1 + 1,
      RAtlas.head,
    )..page = RPage.face;
    for (var i = 0; i < fs.rows; i++) {
      for (var j = 0; j < fs.cols; j++) {
        fs.corner[i * fs.cols + j] =
            s.corner[(i + faceRows.$1) * cols + j + faceCols.$1];
      }
    }
    fs.place = (i, j) {
      final at = corners[fs.at(i, j)].at;
      return (
        RFaceMap.x(at.$1 / f.headH / f.faceWide) / RFaceArt.tile,
        RFaceMap.y((at.$2 - f.chinY) / f.headH) / RFaceArt.tile,
      );
    };
    fs.zones.add(('face', 0, fs.rows - 1));
    sheets.add(fs);
    // Across the pictures: the face gets the most of the head's; the
    // trunk's columns as far apart as they are on the chest.
    for (var j = 0; j < cols; j++) {
      hs.u[j] = j / (cols - 1);
    }
    _spread(
      s,
      headEnd,
      coreRows - 1,
      byColumn: true,
      rowsFor: (holeTop + 5, chestEnd),
    );
    _spread(hs, 0, headEnd, byColumn: false);
    hs.v[0] = 0;
  }

  /// The head's rows and columns the face is (first, and one past the
  /// last square): from over the brows to the chin, round to before the
  /// ears.
  static const faceRows = (4, 23), faceCols = (6, 18);

  // Lays a sheet's rows down its picture as far apart as they are on
  // the skin (and, [byColumn], its columns across it likewise, measured
  // on the rows [rowsFor]).
  void _spread(
    RSheet s,
    int r0,
    int r1, {
    bool byColumn = false,
    (int, int)? rowsFor,
  }) {
    double gap(int a, int b) {
      final d = _sub(corners[a].at, corners[b].at);
      return math.sqrt(_dot(d, d));
    }

    final cum = <double>[0];
    for (var i = r0; i < r1; i++) {
      var d = 0.0;
      for (var j = 0; j < s.cols; j++) {
        d += gap(s.at(i, j), s.at(i + 1, j));
      }
      cum.add(cum.last + d / s.cols);
    }
    for (var i = r0; i <= r1; i++) {
      s.v[i] = cum[i - r0] / cum.last;
    }
    if (!byColumn) return;
    final (a, b) = rowsFor ?? (r0, r1);
    final across = <double>[0];
    for (var j = 0; j + 1 < s.cols; j++) {
      var d = 0.0;
      for (var i = a; i <= b; i++) {
        d += gap(s.at(i, j), s.at(i, j + 1));
      }
      across.add(across.last + d);
    }
    for (var j = 0; j < s.cols; j++) {
      s.u[j] = across[j] / across.last;
    }
  }

  // ---- the legs (the left; mirrored after)

  static const legT = <double>[
    RPelvis.legFirst, 0.3, 0.46, 0.63, 0.8, 0.92, 1.0, 1.08, 1.2, 1.36, 1.55, //
    1.75, 1.9, 2.0, 2.05, 2.1,
  ];
  static const legCols = 15;
  late final RSheet leg;

  void _legs() {
    const cols = legCols;
    final s = leg = RSheet(
      'leg',
      legT.length + 1,
      cols,
      RAtlas.leg,
      sided: true,
    );
    sheets.add(s);
    final hips = _j('hips'), up = _j('upperLegL'), low = _j('lowerLegL');
    final foot = _j('footL');
    // The seam between the legs: one corner under the trunk's middle,
    // the saddle's lowest.
    final seam = _new(form.pelvis.seam, {hips: 1});
    final last = coreRows - 1;
    for (var k = 0; k < cols; k++) {
      s.corner[k] = k == 0 || k == cols - 1 ? seam : core.at(last, 11 + k);
    }
    for (final (r, t) in legT.indexed) {
      for (var k = 0; k < cols; k++) {
        if (k == cols - 1) {
          s.corner[(r + 1) * cols + k] = s.corner[(r + 1) * cols];
          continue;
        }
        final psi = 270 + k * 360 / (cols - 1);
        final p = t < RPelvis.legEnd
            ? form.pelvis.legPoint(t, psi)
            : form.legPoint(t, psi);
        final knee = rSmooth(0.86, 1.14, t), ankle = rSmooth(1.9, 2.05, t);
        // (The thigh's top still gives a little to the hips on its
        // inside.)
        final in0 = r == 0 ? 0.12 * rSmooth(0.03, 0.0, p.$1) + 0.06 : 0.0;
        final n = _new(p, {
          hips: in0,
          up: (1 - in0) * (1 - knee),
          low: (1 - in0) * knee * (1 - ankle),
          foot: knee * ankle,
        }, side: 1);
        corners[n].leg = 1;
        s.corner[(r + 1) * cols + k] = n;
      }
    }
    corners[seam].leg = 0;
    // (How much of the leg the trunk's low corners are, for the sliders.)
    for (var i = hipsRow; i < coreRows; i++) {
      for (var j = 0; j < core.cols - 1; j++) {
        final c = corners[core.at(i, j)];
        c.leg =
            0.75 *
            rSmooth(f.legTopY + 0.03, f.crotchY, c.at.$2) *
            rSmooth(0.0, 0.06, c.at.$1.abs());
      }
    }
    for (var k = 0; k < cols; k++) {
      s.u[k] = k / (cols - 1);
    }
    _spread(s, 0, s.rows - 1);
    final knee = 1 + legT.indexOf(1.0), mid = 1 + legT.indexOf(1.55);
    s.zones.addAll([
      ('thigh', 0, knee),
      ('shinTop', knee, mid),
      ('shinBottom', mid, s.rows - 1),
    ]);
  }

  // ---- the arms

  static const armT = <double>[
    0.34, 0.55, 0.78, 0.93, 1.0, 1.1, 1.28, 1.6, 1.88, 2.0, //
  ];
  static const armCols = 11;
  late final RSheet arm;

  /// The turn round the arm of column [k] (degrees).
  static double armPsi(int k) => 270 + k * 36.0;

  void _arms() {
    const cols = armCols;
    final s = arm = RSheet(
      'arm',
      armT.length + 3,
      cols,
      RAtlas.arm,
      sided: true,
    );
    sheets.add(s);
    final chest = _j('chest'), up = _j('upperArmL'), low = _j('lowerArmL');
    final hand = _j('handL');
    // The opening's edge: the trunk's own corners, set on the arm's
    // first ring.
    final loop = <int>[
      core.at(holeTop + 3, 18),
      core.at(holeTop + 3, 17),
      core.at(holeTop + 2, 17),
      core.at(holeTop + 1, 17),
      core.at(holeTop, 17),
      core.at(holeTop, 18),
      core.at(holeTop, 19),
      core.at(holeTop + 1, 19),
      core.at(holeTop + 2, 19),
      core.at(holeTop + 3, 19),
    ];
    for (var k = 0; k < cols; k++) {
      final n = loop[k % 10];
      s.corner[k] = n;
      if (k == 10) continue;
      final psi = armPsi(k);
      final c = corners[n];
      c.at = form.armRoot(psi);
      // (The armpit gives more to the arm than the shoulder's top.)
      final share =
          0.3 + 0.12 * rSmooth(0.2, -0.8, math.sin(psi * math.pi / 180));
      c.weight = {chest: 1 - share, up: share};
      c.arm = 0.5;
    }
    // The shoulder's cap: two rings between the opening and the arm,
    // swelling out over the joint.
    final cap = f.female ? 0.004 : 0.019;
    for (var r = 1; r <= 2; r++) {
      for (var k = 0; k < cols; k++) {
        if (k == cols - 1) {
          s.corner[r * cols + k] = s.corner[r * cols];
          continue;
        }
        final psi = armPsi(k), rad = psi * math.pi / 180;
        final a = form.armRoot(psi), b = form.armPoint(armT[0], psi);
        final t = r / 3;
        var p = _lerp(a, b, t);
        final top = math.max(0.0, math.sin(rad));
        final swell = cap * (r == 1 ? 0.85 : 1.0) * (0.25 + 0.75 * top);
        p = _add(p, (
          swell * (0.75 * top + 0.1),
          swell * 0.35 * top,
          swell * 1.0 * math.cos(rad),
        ));
        final share = r == 1 ? 0.68 : 0.93;
        final n = _new(p, {chest: 1 - share, up: share}, side: 1);
        corners[n].arm = r == 1 ? 0.85 : 1;
        s.corner[r * cols + k] = n;
      }
    }
    for (final (r, t) in armT.indexed) {
      for (var k = 0; k < cols; k++) {
        if (k == cols - 1) {
          s.corner[(r + 3) * cols + k] = s.corner[(r + 3) * cols];
          continue;
        }
        final p = form.armPoint(t, armPsi(k));
        final elbow = rSmooth(0.86, 1.14, t), wrist = rSmooth(1.9, 2.08, t);
        final n = _new(p, {
          up: 1 - elbow,
          low: elbow * (1 - wrist),
          hand: elbow * wrist,
        }, side: 1);
        corners[n].arm = 1;
        s.corner[(r + 3) * cols + k] = n;
      }
    }
    for (var k = 0; k < cols; k++) {
      s.u[k] = k / (cols - 1);
    }
    _spread(s, 0, s.rows - 1);
    final mid = 3 + armT.indexOf(0.55), elbow = 3 + armT.indexOf(1.0);
    s.zones.addAll([
      ('upperArmTop', 0, mid),
      ('upperArmBottom', mid, elbow),
      ('foreArm', elbow, s.rows - 1),
    ]);
  }

  // ---- the hands

  void _hands() {
    final hand = {_j('handL'): 1.0};
    final len = f.handLen, wd = f.handW / 0.09;
    final wrist = _add(
      form.shoulder,
      _mul(RForm.armAlong, f.upperArm + f.foreArm),
    );
    // A place in the hand: [s] down it from the wrist, [o] toward its
    // back (out), [z] toward the thumb's side (the front).
    V3 at(double s, double o, double z) => _add(
      _add(wrist, _mul(RForm.armAlong, s)),
      _add(_mul(RForm.armOut, o), (0, 0, z)),
    );
    int corner(V3 p) {
      final n = _new(p, hand, side: 1);
      corners[n]
        ..arm = 1
        ..hand = true;
      return n;
    }

    // The palm: on from the wrist's ring, flat and wide, closed at the
    // knuckles.
    const cols = RModel.armCols;
    // (down the hand, thumb side, little finger's side, back, palm,
    // shift toward the palm)
    final rings = <(double, double, double, double, double, double)>[
      (0.13, 0.04, 0.031, 0.0155, 0.017, 0),
      (0.31, 0.045, 0.039, 0.0145, 0.018, 0.001),
      (0.47, 0.044, 0.04, 0.013, 0.013, 0.004),
    ];
    final p = RSheet('palm', rings.length + 2, cols, RAtlas.palm, sided: true);
    sheets.add(p);
    for (var k = 0; k < cols; k++) {
      p.corner[k] = arm.at(arm.rows - 1, k);
    }
    for (final (r, (s, zf, zb, ob, op, shift)) in rings.indexed) {
      for (var k = 0; k < cols; k++) {
        if (k == cols - 1) {
          p.corner[(r + 1) * cols + k] = p.corner[(r + 1) * cols];
          continue;
        }
        final (o, z) = RForm._ring(armPsi(k), ob, op, zf, zb);
        p.corner[(r + 1) * cols + k] = corner(
          at(s * len, (o - shift) * wd, z * wd),
        );
      }
    }
    final end = corner(at(0.5 * len, -0.004 * wd, 0));
    for (var k = 0; k < cols; k++) {
      p.corner[(rings.length + 1) * cols + k] = end;
      p.u[k] = k / (cols - 1);
    }
    _spread(p, 0, p.rows - 1);
    p.zones.add(('hand', 0, p.rows - 1));

    // A finger: four rings of four corners and its tip, curling toward
    // the palm.
    void finger(
      String name,
      (double, double, double, double) rect,
      V3 from,
      V3 along,
      V3 back,
      double length,
      double wide,
      double thick,
      List<double> curl,
    ) {
      final rows = curl.length + 2;
      final s = RSheet(name, rows, 5, rect, sided: true);
      sheets.add(s);
      var mid = from, dir = _unit(along), up = _unit(back);
      final side = _unit(_cross(up, dir));
      final seg = length / curl.length;
      for (var r = 0; r <= curl.length; r++) {
        // (Each narrows to its tip, the last joint the most.)
        final q = r / curl.length;
        final taper = 1 - 0.2 * q - 0.14 * q * q;
        for (var k = 0; k < 5; k++) {
          if (k == 4) {
            s.corner[r * 5 + k] = s.corner[r * 5];
            continue;
          }
          // (Round it: palm side, a side, the back, the other side.)
          final a = (k * 90 + 225) * math.pi / 180;
          s.corner[r * 5 + k] = corner(
            _add(
              mid,
              _add(
                _mul(up, math.sin(a) * thick / 2 * taper * 1.62),
                _mul(side, math.cos(a) * wide / 2 * taper * 1.62),
              ),
            ),
          );
        }
        if (r == curl.length) break;
        // (Turn toward the palm about the finger's own side.)
        final c = curl[r] * math.pi / 180;
        final nd = _add(_mul(dir, math.cos(c)), _mul(up, -math.sin(c)));
        up = _add(_mul(up, math.cos(c)), _mul(dir, math.sin(c)));
        dir = nd;
        mid = _add(mid, _mul(dir, seg));
      }
      final tip = corner(_add(mid, _mul(dir, thick * 0.42)));
      for (var k = 0; k < 5; k++) {
        s.corner[(rows - 1) * 5 + k] = tip;
        s.u[k] = k / 4;
      }
      for (var r = 0; r < rows; r++) {
        s.v[r] = r / (rows - 1);
      }
      s.zones.add(('hand', 0, rows - 1));
    }

    final along = RForm.armAlong, out = RForm.armOut;
    const fz = [0.0305, 0.0105, -0.0098, -0.029];
    const fl = [0.39, 0.435, 0.405, 0.32];
    const fs = [0.455, 0.47, 0.46, 0.43];
    const fc = <double>[17, 20, 24, 29];
    // (They spread a little from the knuckles.)
    const fan = [0.07, 0.02, -0.03, -0.085];
    for (var i = 0; i < 4; i++) {
      finger(
        'finger$i',
        RAtlas.finger,
        at(fs[i] * len, -0.003 * wd, fz[i] * wd),
        _add(_add(along, _mul(out, -0.14)), (0, 0, fan[i])),
        out,
        fl[i] * len,
        0.0198 * wd,
        0.0165 * wd,
        [fc[i], fc[i] + 9, fc[i] + 3],
      );
    }
    // The thumb, from the palm's side by the wrist, forward and down.
    finger(
      'thumb',
      RAtlas.thumb,
      at(0.13 * len, -0.003 * wd, 0.036 * wd),
      _add(_add(_mul(along, 0.92), (0, 0, 0.34)), _mul(out, -0.26)),
      _add(_mul(out, 0.5), (0.0, 0.0, 0.7)),
      0.36 * len,
      0.0225 * wd,
      0.0205 * wd,
      [8, 22],
    );
  }

  // ---- the feet

  void _feet() {
    final foot = {_j('footL'): 1.0};
    final len = f.footLen, wd = f.footW / 0.1;
    final x0 = f.legX + f.stance, top = f.ankleY / 0.086;
    // Rings down the foot's length, heel to toes: (share of its length,
    // half width in, half width out, the top's height, how high the
    // sole's edge is rounded, a shift out, how far up its sides stand
    // before they round over). The leg's own last rings are the ankle,
    // the heel's back and the instep (the figure's list), laid over
    // this: the sole, the foot's sides and its front.
    const rings = <(double, double, double, double, double, double, double)>[
      (0.03, 0.021, 0.021, 0.04, 0.008, 0, 0.6),
      (0.09, 0.032, 0.032, 0.05, 0.006, 0, 0.66),
      (0.2, 0.037, 0.041, 0.056, 0.005, 0, 0.68),
      (0.33, 0.036, 0.042, 0.06, 0.004, 0.001, 0.64),
      (0.43, 0.035, 0.043, 0.06, 0.004, 0.001, 0.6),
      (0.56, 0.038, 0.046, 0.05, 0.004, 0.002, 0.6),
      (0.74, 0.042, 0.05, 0.034, 0.006, 0.003, 0.62),
      (0.92, 0.04, 0.044, 0.023, 0.007, 0.002, 0.62),
    ];
    const cols = 11;
    final s = RSheet('foot', rings.length + 2, cols, RAtlas.foot, sided: true);
    sheets.add(s);
    final heel = -0.235 * len;
    int corner(V3 p) {
      final n = _new(p, foot, side: 1);
      corners[n]
        ..leg = 1
        ..foot = true;
      return n;
    }

    final back = corner((x0, 0.026 * top, heel + 0.003));
    for (var k = 0; k < cols; k++) {
      s.corner[k] = back;
    }
    for (final (r, (u, wi, wo, h, lift, shift, sh)) in rings.indexed) {
      for (var k = 0; k < cols; k++) {
        if (k == cols - 1) {
          s.corner[(r + 1) * cols + k] = s.corner[(r + 1) * cols];
          continue;
        }
        // (Round it from under the middle: out, over the top, in.)
        final round = <(double, double)>[
          (0, 0), (0.62, 0), (1, 0.14), (0.9, sh), (0.55, 0.97), (0, 1), //
          (-0.55, 0.97), (-0.9, sh), (-1, 0.14), (-0.62, 0),
        ];
        final (cx, cy) = round[k];
        var z = heel + u * len;
        // (The toes' line: the big toe furthest forward.)
        if (u > 0.85) {
          z -= 0.05 * len * rSmooth(-0.3, 1.0, cx) * (cx > -0.3 ? 1 : 0);
        }
        final edge = cy < 0.2 ? lift * (1 - cy / 0.2) * cx.abs() : 0.0;
        s.corner[(r + 1) * cols + k] = corner((
          x0 + (cx >= 0 ? cx * wo : cx * wi) * wd + shift,
          (edge + cy * h) * (cy > 0.5 ? top : 1),
          z,
        ));
      }
    }
    final tip = corner((x0 - 0.008 * wd, 0.011, heel + len));
    for (var k = 0; k < cols; k++) {
      s.corner[(rings.length + 1) * cols + k] = tip;
      s.u[k] = k / (cols - 1);
    }
    _spread(s, 0, s.rows - 1);
    s.zones.add(('foot', 0, s.rows - 1));
  }

  // ---- the ears

  /// The ear's front edge, out of the head's upright line (to the
  /// front), a share of the head's height.
  static const earFront = 0.066;

  void _ears() {
    final head = {_j('head'): 1.0};
    final k = f.headH;
    // The rim: (back from the ear's front edge, height, out from the
    // head), shares of the head's height.
    // (Where the whole heads' side pictures have the ear: about the
    // head's upright line, from the brow's height to the mouth's.)
    const rim = <(double, double, double)>[
      (0, 0.495, 0),
      (-0.033, 0.543, 0.012),
      (-0.082, 0.557, 0.024),
      (-0.145, 0.53, 0.04),
      (-0.17, 0.465, 0.05),
      (-0.154, 0.395, 0.047),
      (-0.101, 0.335, 0.036),
      (-0.055, 0.293, 0.022),
      (-0.018, 0.287, 0.006),
      (0, 0.335, 0),
    ];
    V3 at(double back, double h, double out) {
      // (It stands on the head's skin where the head has it that far
      // back, whatever the head's own depth.)
      final z = back + earFront;
      var lo = 40.0, hi = 150.0;
      for (var i = 0; i < 18; i++) {
        final mid = (lo + hi) / 2;
        if (form.headShare(mid, h).$2 > z) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      final x = form.headShare((lo + hi) / 2, h).$1;
      return (x * k - 0.004 + out * k * 1.6, f.chinY + h * k, f.headZ + z * k);
    }

    for (final face in [0, 1]) {
      final s = RSheet(
        face == 0 ? 'earFront' : 'earBack',
        2,
        rim.length + 1,
        face == 0 ? RAtlas.earFront : RAtlas.earBack,
        sided: true,
      );
      sheets.add(s);
      s.flip = face == 1;
      final mid = _new(
        at(-0.06, 0.485, face == 0 ? 0.014 : 0.004),
        head,
        side: 1,
      );
      corners[mid].head = 1;
      for (var j = 0; j <= rim.length; j++) {
        s.corner[j] = mid;
        s.u[j] = j / rim.length;
      }
      for (final (j, (b, h, o)) in rim.indexed) {
        // (The two faces share the rim's corners.)
        final n = face == 0
            ? _new(at(b, h, o), head, side: 1)
            : sheets[sheets.length - 2].at(1, j);
        corners[n].head = 1;
        s.corner[s.cols + j] = n;
      }
      s.corner[s.cols + rim.length] = s.corner[s.cols];
      s.v[0] = 0;
      s.v[1] = 1;
      s.zones.add(('head', 0, 1));
    }
  }

  // ---- the other side

  /// How many corners the left side and the middle have (the right's
  /// follow them).
  late final int leftCount;

  void _mirror() {
    leftCount = corners.length;
    twin = List.generate(leftCount, (i) => i);
    // The core's columns pair off about its front's middle.
    for (var i = 1; i < coreRows; i++) {
      for (var j = 0; j < 12; j++) {
        final a = core.at(i, j), b = core.at(i, 24 - j);
        twin[a] = b;
        twin[b] = a;
      }
    }
    const swap = {'L': 'R'};
    for (var i = 0; i < leftCount; i++) {
      final c = corners[i];
      if (twin[i] != i || c.side != 1 || c.at.$1.abs() < 1e-9) continue;
      final w = <int, double>{
        for (final e in c.weight.entries)
          () {
            final n = facetJoints[e.key];
            final last = n.substring(n.length - 1);
            return swap.containsKey(last)
                ? _j(n.substring(0, n.length - 1) + swap[last]!)
                : e.key;
          }(): e.value,
      };
      corners.add(
        RCorner((-c.at.$1, c.at.$2, c.at.$3), w)
          ..side = -1
          ..head = c.head
          ..arm = c.arm
          ..leg = c.leg
          ..hand = c.hand
          ..foot = c.foot,
      );
      twin[i] = corners.length - 1;
    }
    // (The core's right-hand corners follow the right limbs' joints.)
    for (var i = 1; i < coreRows; i++) {
      for (var j = 0; j < 12; j++) {
        final r = corners[core.at(i, j)], l = corners[core.at(i, 24 - j)];
        r
          ..at = (-l.at.$1, l.at.$2, l.at.$3)
          ..arm = l.arm
          ..leg = l.leg
          ..head = l.head
          ..weight = {
            for (final e in l.weight.entries)
              () {
                final n = facetJoints[e.key];
                return n.endsWith('L')
                    ? _j('${n.substring(0, n.length - 1)}R')
                    : e.key;
              }(): e.value,
          };
      }
    }
  }
}

// ------------------------------------------------------- the sliders

/// Moves a figure's corners from where they were modelled to where a
/// body's sliders put them: each part by the rule of the spec's own
/// rings (the trunk's widths and depths by height, a limb's thickness
/// along it, the joints' places), blended where the parts meet.
class RFit {
  RFit(this.fig, this.base, this.spec) {
    for (final (rings, was, out) in [
      (spec.arm, base.arm, _armK),
      (spec.leg, base.leg, _legK),
    ]) {
      for (var i = 0; i < rings.length; i++) {
        out.addAll([rings[i].t, rings[i].rx / was[i].rx]);
      }
    }
    for (var i = 0; i < base.torso.length; i++) {
      final a = base.torso[i], b = spec.torso[i];
      _wide.addAll([a.y, b.w / a.w]);
      _deep.addAll([a.y, b.front / a.front]);
      _back.addAll([a.y, b.back / a.back]);
    }
    // (Above the shoulders, the neck's own thickness.)
    final nk = spec.neckR / base.neckR;
    _wide.addAll([base.neckY + 0.02, nk]);
    _deep.addAll([base.neckY + 0.02, nk]);
    _back.addAll([base.neckY + 0.02, nk]);
    identity = identical(spec, base);
  }

  final RFigure fig;
  final FacetSpec base, spec;
  // (By height: the width, the front's depth and the back's.)
  final _wide = <double>[], _deep = <double>[], _back = <double>[];
  final _armK = <double>[], _legK = <double>[];
  late final bool identity;

  List<(double, double)> get _marks => [
    (0, 0),
    (base.ankleY, spec.ankleY),
    (base.kneeY, spec.kneeY),
    (base.legTopY, spec.legTopY),
    (base.hipsY, spec.hipsY),
    (base.spineY, spec.spineY),
    (base.chestY, spec.chestY),
    (base.shoulderY, spec.shoulderY),
    (base.neckY, spec.neckY),
    (base.chinY, spec.chinY),
    (base.height, spec.height),
  ];

  /// The height on the body of what is at [y] on the figure.
  double height(double y) {
    final m = _marks;
    for (var i = 1; i < m.length; i++) {
      if (y <= m[i].$1 || i == m.length - 1) {
        final t = (y - m[i - 1].$1) / (m[i].$1 - m[i - 1].$1);
        return m[i - 1].$2 + (m[i].$2 - m[i - 1].$2) * t;
      }
    }
    return y;
  }

  V3 _trunk(V3 p) {
    // (The front and the back each by its own rule, eased across the
    // body's middle.)
    final f = rTab(_deep, p.$2), b = rTab(_back, p.$2);
    final k = f == b ? f : b + (f - b) * rSmooth(-0.02, 0.03, p.$3);
    return (p.$1 * rTab(_wide, p.$2), height(p.$2), p.$3 * k);
  }

  V3 _head(V3 p) {
    final k = spec.head.height / base.head.height;
    return (p.$1 * k, spec.chinY + (p.$2 - base.chinY) * k, p.$3 * k);
  }

  V3 _arm(V3 p, int side, bool hand) {
    final along = (side * RForm.armAlong.$1, RForm.armAlong.$2, 0.0);
    final out = (side * RForm.armOut.$1, RForm.armOut.$2, 0.0);
    final from = (side * base.shoulderX, base.shoulderY, 0.0);
    final d = _sub(p, from);
    final s = _dot(d, along), o = _dot(d, out), z = d.$3;
    final u = base.upperArm, fo = base.foreArm;
    late double s2, t;
    final hk = spec.handLen / base.handLen;
    if (s <= u) {
      s2 = s * spec.upperArm / u;
      t = s / u;
    } else if (s <= u + fo) {
      s2 = spec.upperArm + (s - u) * spec.foreArm / fo;
      t = 1 + (s - u) / fo;
    } else {
      s2 = spec.upperArm + spec.foreArm + (s - u - fo) * hk;
      t = 2;
    }
    var k = rTab(_armK, t.clamp(0.0, 2.0));
    if (hand) {
      final g = rSmooth(0, 0.25 * base.handLen, s - u - fo);
      k += (spec.handW / base.handW - k) * g;
    }
    final to = (side * spec.shoulderX, spec.shoulderY, 0.0);
    return _add(
      _add(to, _mul(along, s2)),
      _add(_mul(out, o * k), (0, 0, z * k)),
    );
  }

  (double, double) _legLine(FacetSpec s, double t) {
    final kx = s.legX + s.stance / 2;
    return t <= 1
        ? (s.legX + (kx - s.legX) * math.max(t, 0.0), 0)
        : (kx + (s.footX - kx) * math.min(t - 1, 1.0), 0);
  }

  V3 _leg(V3 p, int side, bool foot) {
    if (foot) {
      return (
        side * spec.footX +
            (p.$1 - side * base.footX) * spec.footW / base.footW,
        p.$2 * spec.ankleY / base.ankleY,
        p.$3 * spec.footLen / base.footLen,
      );
    }
    final y = p.$2;
    final t = y >= base.kneeY
        ? (base.legTopY - y) / (base.legTopY - base.kneeY)
        : 1 + (base.kneeY - y) / (base.kneeY - base.ankleY);
    final k = rTab(_legK, t.clamp(0.0, 2.0));
    final x0 = _legLine(base, t).$1, x1 = _legLine(spec, t).$1;
    return (side * x1 + (p.$1 - side * x0) * k, height(y), p.$3 * k);
  }

  /// Where the corner [c] is on the body.
  /// ([from]: from there instead of where it was modelled.)
  V3 place(RCorner c, [V3? from]) {
    final p = from ?? c.at;
    if (identity) return p;
    final side = c.side != 0 ? c.side : (p.$1 >= 0 ? 1 : -1);
    var out = _trunk(p);
    if (c.head > 0) out = _lerp(out, _head(p), c.head);
    if (c.arm > 0) out = _lerp(out, _arm(p, side, c.hand), c.arm);
    if (c.leg > 0) out = _lerp(out, _leg(p, side, c.foot), c.leg);
    return out;
  }
}

// ----------------------------------------------------------- a body

/// A body's skin: its corners' places, normals and picture places, its
/// triangles, and each corner's joints and weights (four a corner).
typedef RealisticSkin = ({
  Float32List pos,
  Float32List nor,
  Float32List uv,
  Uint32List idx,
  Uint16List joints,
  Float32List weights,
});

/// A realistic body, built: its pieces, each skinned to the skeleton's
/// joints (`facetJoints`' numbers), bound with the arms in an A.
class RealisticBody {
  RealisticBody._(this.design, this.model, this.spec, this.parts, this.worn);

  /// The low-poly figure, when the design is one ([RealisticDesign
  /// .outfit]): the one piece it is, is [parts]' only one.
  Ps2Model? ps2;

  final RealisticDesign design;
  final RModel model;

  /// Its measurements, the sliders applied.
  final FacetSpec spec;
  final List<RPart> parts;

  /// What it wears, in the order of its pieces.
  final List<RWear> worn;

  /// What it wears in its accessory slots, each a part of [parts].
  List<RWornAccessory> accessories = const [];

  RealisticSex get sex => design.sex;
  int get triangles => [
    ...parts,
    ...headgear,
    ...[for (final h in hung) h.mesh],
  ].fold(0, (a, p) => a + p.triangles);

  /// The hair and the hat that are pieces of their own (`ps2_hair.dart`).
  late final List<RPart> headgear =
      ps2?.headParts(spec, shape: design.shape, tweaks: design.tweaks) ??
      const [];

  /// Whether its skirt ends in under a coat buttoned over it: not built,
  /// as nothing of it is seen.
  bool get skirtCovered =>
      ps2?.top.shape?.tails != null &&
      switch (ps2!.wear.skirt?.cut) {
        final LowBottomCut c => !c.skirt!.long,
        _ => false,
      };

  /// The skirt it wears, if any, cut to this very body: a piece of its own
  /// on cloth bones of its own (`low_skirt.dart`), not one of [parts].
  late final LowSkirtBody? skirt = () {
    final low = ps2, part = low?.wear.skirt;
    if (low == null || part == null || skirtCovered) return null;
    // (A top that hangs over trousers hangs over a skirt too.)
    double? under;
    if (low.overHips) {
      final trunk = low.sheets.firstWhere((s) => s.name == 'trunk');
      final (at, _) = low.place(
        spec,
        shape: design.shape,
        tweaks: design.tweaks,
      );
      // (And so does the tail of a shirt under it.)
      final tail = low.top.shape?.tail ?? false;
      final row = low.marks[tail ? 'low' : 'hem']!;
      under = [for (var j = 0; j < trunk.cols; j++) at[trunk.at(row, j)].$2]
          .reduce(math.min);
    }
    return LowSkirtBody.build(
      part,
      (part.cut as LowBottomCut).skirt!,
      low.part(
        spec,
        face: false,
        whole: true,
        shape: design.shape,
        tweaks: design.tweaks,
      ),
      spec,
      facetBindJoints(spec),
      size: spec.height / (sex == RealisticSex.female ? 1.66 : 1.78),
      under: under,
      painted: skirtPicture != null,
      thin:
          under != null &&
          low.f.female &&
          low.triangleCount + LowSkirtBody.most > Ps2Model.most,
    );
  }();

  /// The tails of the coat it wears, if any ([LowTop.tails]): the same, over
  /// all that is on the hips and the legs, a skirt too.
  late final LowSkirtBody? tails = () {
    final low = ps2, cut = low?.top.shape?.tails;
    if (low == null || cut == null) return null;
    final trunk = low.sheets.firstWhere((s) => s.name == 'trunk');
    final (at, _) = low.place(spec, shape: design.shape, tweaks: design.tweaks);
    final row = low.marks['hem']!;
    return LowSkirtBody.build(
      low.wear.top,
      cut,
      low.part(
        spec,
        face: false,
        whole: true,
        shape: design.shape,
        tweaks: design.tweaks,
      ),
      spec,
      facetBindJoints(spec),
      size: spec.height / (sex == RealisticSex.female ? 1.66 : 1.78),
      under: [for (var j = 0; j < trunk.cols; j++) at[trunk.at(row, j)].$2]
          .reduce(math.max),
      over: skirt?.mesh,
    );
  }();

  /// What hangs on cloth bones of its own: the skirt, the coat's tails.
  late final List<LowSkirtBody> hung = [?skirt, ?tails];

  /// The painted picture on its skirt (`LowSkirtStrip`): the design's, or
  /// the one it is made of; null: the skirt's own paint.
  String? get skirtPicture {
    final part = ps2?.wear.skirt;
    if (part == null) return null;
    return LowCloths.of(design.pictures[LowCloths.skirt] ?? part.picture);
  }

  /// The trousers it wears in a picture of the design's own
  /// (`low_panels.dart`), a piece of its own, not one of [parts] (which
  /// have the trousers in them); null: they are painted on the figure's
  /// picture.
  late final RPart? trousers = panelPicture == null
      ? null
      : ps2!.trousersPart(spec, shape: design.shape, tweaks: design.tweaks);

  /// The picture on them: the design's, or the one they are made of.
  String? get panelPicture {
    final part = ps2?.wear.at(PartSlot.bottom);
    if (!lowTakesPicture(part)) return null;
    return LowCloths.of(design.pictures[PartSlot.bottom.name] ?? part!.picture);
  }

  /// The top it wears in a picture (`low_top_panels.dart`), as [trousers]
  /// are; null: it is painted on the figure's picture.
  late final RPart? topPiece = topPicture == null
      ? null
      : ps2!.topPart(
          spec,
          LowTopStrip.of(topPicture!),
          shape: design.shape,
          tweaks: design.tweaks,
        );

  /// The picture on it: the design's, or the one it is made of.
  String? get topPicture {
    final part = ps2?.wear.at(PartSlot.top);
    if (!lowTopTakesPicture(part)) return null;
    return LowCloths.of(design.pictures[PartSlot.top.name] ?? part!.picture);
  }

  /// The shoes it wears in a picture (`low_shoe_panels.dart`), the same.
  late final RPart? shoePiece = shoePicture == null
      ? null
      : ps2!.shoePart(
          spec,
          LowShoeStrip.of(shoePicture!),
          shape: design.shape,
          tweaks: design.tweaks,
        );

  /// The picture on them: the design's, or the one they are made of.
  String? get shoePicture {
    final part = ps2?.wear.at(PartSlot.shoes);
    if (!lowShoeTakesPicture(part)) return null;
    return LowCloths.of(design.pictures[PartSlot.shoes.name] ?? part!.picture);
  }

  /// The skin zones, in the order they are written.
  List<String> get zones => [
    for (final p in parts)
      if (p.zone != null) p.zone!,
  ];

  /// Where every corner of [model] is on [spec]'s body, and its normal.
  static (List<V3>, List<V3>) place(RModel model, FacetSpec spec) {
    final fit = RFit(model.f, realisticBase(model.sex), spec);
    final at = [for (final c in model.corners) fit.place(c)];
    final nor = List<V3>.filled(at.length, (0.0, 0.0, 0.0));
    for (final s in model.sheets) {
      for (final side in s.sided ? const [1, -1] : const [1]) {
        _triangles(model, s, side, (a, b, c) {
          final n = _cross(_sub(at[b], at[a]), _sub(at[c], at[a]));
          for (final i in [a, b, c]) {
            nor[i] = _add(nor[i], n);
          }
        });
      }
    }
    return (at, [for (final n in nor) _unit(n)]);
  }

  // A sheet's triangles, wound facing out, as corner numbers ([side]
  // -1: the right's twins).
  static void _triangles(
    RModel model,
    RSheet s,
    int side,
    void Function(int a, int b, int c) out,
  ) {
    int c(int i, int j) {
      final n = s.at(i, j);
      return side < 0 ? model.twin[n] : n;
    }

    final flip = (s.flip != (side < 0)) != _inward(model, s);
    for (var i = 0; i + 1 < s.rows; i++) {
      for (var j = 0; j + 1 < s.cols; j++) {
        if (s.hole?.call(i, j) ?? false) continue;
        final a = c(i, j), b = c(i + 1, j);
        final cc = c(i + 1, j + 1), d = c(i, j + 1);
        final left = s.sided ? side > 0 : j >= s.cols ~/ 2;
        for (final (p, q, r)
            in left ? [(a, b, cc), (a, cc, d)] : [(a, b, d), (b, cc, d)]) {
          if (p == q || q == r || p == r) continue;
          flip ? out(p, r, q) : out(p, q, r);
        }
      }
    }
  }

  // Whether a sheet's own winding faces in (worked out once from where
  // it lies about its own middle).
  static final _facing = <RSheet, bool>{};
  static bool _inward(RModel model, RSheet s) => _facing.putIfAbsent(s, () {
    // (Ears' faces are flat fans: by which way the side face looks.)
    if (s.name.startsWith('ear')) {
      final a = model.corners[s.at(0, 0)].at;
      final b = model.corners[s.at(1, 0)].at;
      final c = model.corners[s.at(1, 1)].at;
      return _cross(_sub(b, a), _sub(c, a)).$1 < 0;
    }
    // The sheet's middle line, row by row, and its triangles' normals
    // against the way out from it.
    var sum = 0.0;
    for (var i = 0; i + 1 < s.rows; i++) {
      var mid = (0.0, 0.0, 0.0);
      for (var j = 0; j + 1 < s.cols; j++) {
        mid = _add(
          mid,
          _add(model.corners[s.at(i, j)].at, model.corners[s.at(i + 1, j)].at),
        );
      }
      mid = _mul(mid, 1 / (2 * (s.cols - 1)));
      for (var j = 0; j + 1 < s.cols; j++) {
        if (s.hole?.call(i, j) ?? false) continue;
        final a = model.corners[s.at(i, j)].at;
        final b = model.corners[s.at(i + 1, j)].at;
        final c = model.corners[s.at(i + 1, j + 1)].at;
        final n = _cross(_sub(b, a), _sub(c, a));
        sum += _dot(n, _sub(_mul(_add(_add(a, b), c), 1 / 3), mid));
      }
    }
    return sum < 0;
  });

  factory RealisticBody.build(RealisticDesign design) {
    final model = RModel.of(design.sex, design.face.outline);
    final spec = design.spec;
    if (design.outfit != null) {
      final low = Ps2Model.of(
        design.sex,
        design.outfit!,
        design.face.outline,
        design.wear,
      );
      return RealisticBody._(design, model, spec, [
        low.part(spec, face: false, shape: design.shape, tweaks: design.tweaks),
        low.facePart(spec, shape: design.shape, tweaks: design.tweaks),
      ], const [])..ps2 = low;
    }
    final (at, nor) = place(model, spec);
    final parts = <RPart>[];
    final byZone = <String, RPart>{};
    final worn = design.underwear
        ? RWear.underwear(design.sex)
        : const <RWear>[];
    final wear = {
      for (final w in worn) w: RPart('wear_${w.id}', RPage.under, slot: w.slot),
    };
    // (The cloth stands a little off the skin.)
    final off =
        0.0028 *
        (spec.torso[4].w / realisticBase(design.sex).torso[4].w).clamp(
          0.8,
          1.3,
        );
    final wearSeen = {for (final w in worn) w: <(RSheet, int, int), int>{}};

    for (final s in model.sheets) {
      for (final side in s.sided ? const [1, -1] : const [1]) {
        for (final (zone, r0, r1) in s.zones) {
          final name = s.sided && zone != 'head'
              ? '$zone${side > 0 ? 'L' : 'R'}'
              : zone;
          final part = byZone.putIfAbsent(name, () {
            final p = RPart('body_$name', s.page, zone: name);
            parts.add(p);
            return p;
          });
          // (A corner is written once for each sheet and side it is in:
          // its place in the picture is the sheet's.)
          final seen = <int, int>{};
          int corner(int i, int j) {
            final n = side < 0 ? model.twin[s.at(i, j)] : s.at(i, j);
            return seen.putIfAbsent(i * s.cols + j, () {
              final (u, v) = s.uv(i, j);
              return part.add(at[n], nor[n], u, v, model.corners[n].weight);
            });
          }

          _emit(model, s, side, r0, r1, null, corner, part);
          // What is worn over these squares.
          for (final w in worn) {
            final wp = wear[w]!;
            final ws = wearSeen[w]!;
            int shell(int i, int j) {
              final n = side < 0 ? model.twin[s.at(i, j)] : s.at(i, j);
              return ws.putIfAbsent((s, side * (i * s.cols + j + 1), 0), () {
                final p = at[n], nn = nor[n];
                return wp.add(
                  (p.$1 + nn.$1 * off, p.$2 + nn.$2 * off, p.$3 + nn.$3 * off),
                  nn,
                  s.uAt(j),
                  s.vAt(i),
                  model.corners[n].weight,
                );
              });
            }

            _emit(
              model,
              s,
              side,
              r0,
              r1,
              (i, j) => w.covers(model, s, i, j),
              shell,
              wp,
            );
          }
        }
      }
    }
    parts.addAll(wear.values);
    if (design.face.glasses) parts.add(_glasses(model, spec));
    final accessories = buildRealisticAccessories(design, model, spec, [
      ...parts,
    ]);
    parts.addAll([for (final a in accessories) a.part]);
    return RealisticBody._(design, model, spec, parts, worn)
      ..accessories = accessories;
  }

  // The glasses: the frame as a card standing before the eyes (its
  // picture the glasses' own tile, see-through round the wire), bent
  // back a little at each lens as a real frame wraps the face, and an
  // arm from each end back along the temple, over the ear and down
  // behind it. The arms follow the head's own skin, so they neither
  // cut through a wide head nor stand off a narrow one.
  /// The glasses' frame and arms on a head (what sunglasses are made
  /// on too).
  static RPart glassesFrame(RModel model, FacetSpec spec) =>
      _glasses(model, spec);

  static RPart _glasses(RModel model, FacetSpec spec) {
    final f = model.f;
    final fit = RFit(f, realisticBase(model.sex), spec);
    final part = RPart('gear_glasses', RPage.glasses, slot: 'face');
    final head = {_j('head'): 1.0};
    V3 at(double hx, double h, double z) => fit.place(
      RCorner((hx * f.headH, f.chinY + h * f.headH, z), head)..head = 1,
    );
    double hx(double tx) => (tx - RFaceMap.midX) / RFaceMap.scale;
    double hy(double ty) => (RFaceMap.chinY - ty) / RFaceMap.scale;
    const n = RFaceArt.tile;
    // (It rests on the nose between the eyes.)
    final z = model.form.headPoint(0, 0.545).$1.$3 + 0.007;
    // The frame: the bridge flat, each lens turned back from its inner
    // edge.
    const x0 = 31.0, x1 = 129.0, y0 = 60.0, y1 = 98.0;
    const in0 = 68.0, in1 = 92.0;
    const wrap = 6 * math.pi / 180;
    final cw = math.cos(wrap), sw = math.sin(wrap);
    // (A place on the frame: across by the tile's x, turned back past
    // the lens's inner edge.)
    (double, double) across(double tx) {
      final past = tx < in0 ? tx - in0 : (tx > in1 ? tx - in1 : 0.0);
      final edge = tx < in0 ? in0 : (tx > in1 ? in1 : tx);
      final d = past / RFaceMap.scale;
      return (hx(edge) + d * cw, z - d.abs() * sw * f.headH);
    }

    final cols = <(int, int)>[];
    for (final tx in const [x0, in0, in1, x1]) {
      final (ax, az) = across(tx);
      final nx = tx < in0 ? -sw : (tx > in1 ? sw : 0.0);
      final nz = tx < in0 || tx > in1 ? cw : 1.0;
      cols.add((
        part.add(at(ax, hy(y0), az), (nx, 0, nz), tx / n, y0 / n, head),
        part.add(at(ax, hy(y1), az), (nx, 0, nz), tx / n, y1 / n, head),
      ));
    }
    for (var i = 0; i + 1 < cols.length; i++) {
      final (a, b) = cols[i];
      final (d, c) = cols[i + 1];
      part.idx.addAll([a, b, c, a, c, d]);
    }
    // The arms (their picture a texel of the wire).
    const wire = (55.5 / n, 67.5 / n);
    // (The head's skin, a share of its height out from the middle, at
    // [zs] of its height before its upright line and [h] above the
    // chin.)
    double skin(double zs, double h) {
      var lo = 0.0, hi = 150.0;
      for (var i = 0; i < 18; i++) {
        final mid = (lo + hi) / 2;
        if (model.form.headShare(mid, h).$2 > zs) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      return model.form.headShare((lo + hi) / 2, h).$1;
    }

    const t = 0.0045, clear = 0.012;
    final (endX, endZ) = across(124.5);
    final z0 = (endZ - f.headZ) / f.headH;
    // (Over the ear: where its rim leaves the head at the top.)
    const earZ = RModel.earFront - 0.045, earH = 0.566;
    const hookZ = RModel.earFront - 0.105, hookH = 0.5;
    final h0 = hy(76);
    final path = <(double, double, double)>[];
    const steps = 7;
    for (var i = 0; i <= steps; i++) {
      final u = i / steps;
      final zs = z0 + (earZ - z0) * u, h = h0 + (earH - h0) * u;
      // (Straight back from the frame's end, pushed out where the
      // temple is wider than that.)
      final x = math.max(endX, skin(zs, h) + clear * rSmooth(0, 0.35, u));
      path.add((x, h, zs));
    }
    path.add((skin(hookZ, hookH) + clear, hookH, hookZ));
    for (final side in const [1.0, -1.0]) {
      final rows = <(int, int)>[
        for (final (x, h, zs) in path)
          (
            part.add(
              at(side * x, h + t, f.headZ + zs * f.headH),
              (side, 0, 0),
              wire.$1,
              wire.$2,
              head,
            ),
            part.add(
              at(side * x, h - t, f.headZ + zs * f.headH),
              (side, 0, 0),
              wire.$1,
              wire.$2,
              head,
            ),
          ),
      ];
      for (var i = 0; i + 1 < rows.length; i++) {
        final (a, b) = rows[i];
        final (d, c) = rows[i + 1];
        part.idx.addAll([a, b, c, a, c, d]);
      }
    }
    return part;
  }

  static void _emit(
    RModel model,
    RSheet s,
    int side,
    int r0,
    int r1,
    bool Function(int i, int j)? only,
    int Function(int i, int j) corner,
    RPart part,
  ) {
    final flip = (s.flip != (side < 0)) != _inward(model, s);
    for (var i = r0; i < r1; i++) {
      for (var j = 0; j + 1 < s.cols; j++) {
        if (s.hole?.call(i, j) ?? false) continue;
        if (only != null && !only(i, j)) continue;
        final ga = s.at(i, j), gb = s.at(i + 1, j);
        final gc = s.at(i + 1, j + 1), gd = s.at(i, j + 1);
        final left = s.sided ? side > 0 : j >= s.cols ~/ 2;
        final tris = left
            ? [(ga, gb, gc, 0, 1, 2), (ga, gc, gd, 0, 2, 3)]
            : [(ga, gb, gd, 0, 1, 3), (gb, gc, gd, 1, 2, 3)];
        final at = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)];
        for (final (p, q, r, x, y, z) in tris) {
          if (p == q || q == r || p == r) continue;
          final a = corner(at[x].$1, at[x].$2);
          final b = corner(at[y].$1, at[y].$2);
          final c = corner(at[z].$1, at[z].$2);
          part.idx.addAll(flip ? [a, c, b] : [a, b, c]);
        }
      }
    }
  }

  /// The skin's corners as one list (for the moves to be measured on):
  /// places, normals, joints and weights, and the triangles.
  RealisticSkin get skin => skinWith(const {});

  /// [skin] with other hands: on side `L` or `R` the shape of that name
  /// (`ps2HandShapes`) in place of the straight one it is built with (a
  /// low-poly figure only; the earlier bodies have the one).
  RealisticSkin skinWith(Map<String, String> hands) {
    final low = ps2;
    final parts = low == null || hands.values.every((h) => h == 'open')
        ? this.parts
        : [
            for (final p in this.parts)
              if (p.zone == 'body')
                low.part(
                  spec,
                  hands: false,
                  face: false,
                  shape: design.shape,
                  tweaks: design.tweaks,
                )
              else
                p,
            for (final h in low.handParts(spec))
              if (h.shape.name == (hands[h.side] ?? 'open')) h.part,
          ];
    final pos = <double>[], nor = <double>[], uv = <double>[];
    final idx = <int>[], ji = <int>[], jw = <double>[];
    for (final p in parts) {
      if (p.zone == null) continue;
      final base = pos.length ~/ 3;
      pos.addAll(p.pos);
      nor.addAll(p.nor);
      uv.addAll(p.uv);
      ji.addAll(p.joints);
      jw.addAll(p.weights);
      idx.addAll([for (final i in p.idx) base + i]);
    }
    return (
      pos: Float32List.fromList(pos),
      nor: Float32List.fromList(nor),
      uv: Float32List.fromList(uv),
      idx: Uint32List.fromList(idx),
      joints: Uint16List.fromList(ji),
      weights: Float32List.fromList(jw),
    );
  }
}
