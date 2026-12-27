// The non-anime characters as a console of the early 2000s built them:
// one low-poly skin, dressed. The clothes ARE the skin (a hoodie's hem,
// a jeans leg's stack over the shoe, a crop top's edge are corners of
// the one mesh, so nothing worn can cut through anything), the hands
// are mittens (one simple shape, no fingers), and every detail is painted in
// one small picture (`ps2_paint.dart`).
//
// It is made from the same figures as the detailed bodies
// (`body_figure.dart`: the same proportions, the same skeleton, bound
// with the arms in the same A), sampled coarsely, so every move plays
// and the body sliders reshape it by the very same rule (`RFit`).
import 'dart:math' as math;

import '../body.dart' show swordSlant;
import '../design.dart' show BodyTweaks;
import '../mesh.dart' show FJ;
import '../spec.dart';
import 'body_figure.dart';
import 'body_shape.dart';
import 'body_spec.dart';
import 'ps2_reach.dart';

part 'ps2_block_hands.dart';
part 'ps2_hands.dart';

/// A piece of the picture (texels of a [PAtlas.size] picture).
class PRect {
  const PRect(this.x, this.y, this.w, this.h, [this.pad = 2]);
  final double x, y, w, h;

  /// How far inside its edges the figure's corners are: what is past
  /// them is the edge painted on, so nothing of the piece beside it shows
  /// where the skin is seen at a slant or from far off.
  final double pad;
}

/// Where the picture's pieces are.
abstract final class PAtlas {
  static const size = 512.0;
  static const trunk = PRect(0, 0, 256, 208, 5);
  static const head = PRect(256, 0, 256, 144);
  static const cap = PRect(256, 144, 256, 64);
  static const leg = PRect(0, 208, 160, 304);
  static const arm = PRect(160, 208, 112, 208);
  static const shoe = PRect(272, 208, 128, 112);
  static const neck = PRect(400, 208, 112, 56, 8);
  static const ear = PRect(448, 320, 64, 64);
  static const band = PRect(400, 272, 64, 16);
  static const hand = PRect(160, 416, 64, 96);
  static const pony = PRect(224, 464, 48, 48);
  static const fist = PRect(272, 320, 128, 112);
  static const thumb = PRect(400, 320, 48, 64);
  static const palm = PRect(400, 384, 112, 112);
  static const fingers = PRect(272, 432, 128, 80);
}

/// A grid of corners, [rows] by [cols]: a tube (or a tube closed to a
/// point at an end), laid out straight in its piece of the picture.
class PSheet {
  PSheet(
    this.name,
    this.rect,
    this.rows,
    this.cols,
    this.ids,
    this.us,
    this.vs, {
    required this.colP,
    required this.rowP,
    this.twin = false,
  });

  /// What it is: 'trunk', 'leg', 'arm', 'hand', 'shoe', 'neck',
  /// 'head', 'cap', 'pony', 'band'.
  final String name;
  final PRect rect;
  final int rows, cols;

  /// Its corners' numbers, row by row.
  final List<int> ids;

  /// Each column's place across its piece and each row's down it (0-1).
  final List<double> us, vs;

  /// What a column and a row are on the figure (a column: degrees round;
  /// a row: its height, or how far along a limb), for the painter.
  final List<double> colP, rowP;

  /// The right side's copy of a left piece (it shares the picture).
  final bool twin;

  /// Squares left out (where an arm leaves the trunk).
  bool Function(int i, int j)? hole;

  int at(int i, int j) => ids[i * cols + j];
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

V3 _add(V3 a, V3 b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
V3 _sub(V3 a, V3 b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
V3 _mul(V3 a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);
V3 _cross(V3 a, V3 b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
double _dot(V3 a, V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
double _len(V3 a) => math.sqrt(_dot(a, a));
V3 _unit(V3 a) {
  final l = _len(a);
  return l < 1e-12 ? (0, 1, 0) : (a.$1 / l, a.$2 / l, a.$3 / l);
}

/// A dressed figure as modelled (the same however its sliders stand):
/// made once for each body, outfit and head.
class Ps2Model {
  Ps2Model._(this.sex, this.outfit, this.form) {
    _build();
  }

  static final _made = <(RealisticSex, ROutfit, int?), Ps2Model>{};

  static Ps2Model of(RealisticSex sex, ROutfit outfit, [int? head]) =>
      _made[(sex, outfit, head)] ??= Ps2Model._(
        sex,
        outfit,
        RForm.of(sex, head),
      );

  final RealisticSex sex;
  final ROutfit outfit;
  final RForm form;
  RFigure get f => form.f;

  final corners = <RCorner>[];
  final sheets = <PSheet>[];

  /// Every hand shape but the open one (which is the 'hand' sheets): its
  /// sheets, the left hand's then the right's (`ps2_hands.dart`).
  final handSheets = <String, List<PSheet>>{};

  /// What the hand shapes' pieces of the picture are painted from.
  final handPaint = <PSheet>[];

  /// The point a holding hand is closed round, in the left hand's own
  /// frame (metres: along the hand from the wrist, out of its back,
  /// toward the thumb's side): where every character's fist closes
  /// (`fistGrip`), so what is held sits the same.
  V3 get handGrip => (0.56 * f.handLen, -0.24 * f.handW, 0.003);

  final _twins = <int, int>{};

  /// How many columns go round the trunk, a leg, an arm and the head.
  static const trunkCols = 16, armCols = 8, headCols = 16;

  bool get hoodie => outfit == ROutfit.hoodie;

  // ------------------------------------------------------------ corners

  int _c(
    V3 p,
    Map<int, double> w, {
    double head = 0,
    double arm = 0,
    double leg = 0,
    int side = 0,
    bool hand = false,
    bool foot = false,
  }) {
    corners.add(
      RCorner(p, w)
        ..head = head
        ..arm = arm
        ..leg = leg
        ..side = side
        ..hand = hand
        ..foot = foot,
    );
    return corners.length - 1;
  }

  // The right side's copy of a corner (itself, on the middle line).
  int _twin(int id) => _twins.putIfAbsent(id, () {
    final c = corners[id];
    if (c.at.$1.abs() < 1e-9 && c.side == 0) return id;
    final t = _c(
      (-c.at.$1, c.at.$2, c.at.$3),
      {for (final e in c.weight.entries) FJ.mirror(e.key): e.value},
      head: c.head,
      arm: c.arm,
      leg: c.leg,
      side: -c.side,
      hand: c.hand,
      foot: c.foot,
    );
    _twins[t] = id;
    return t;
  });

  PSheet _sheet(
    String name,
    PRect rect,
    List<List<int>> grid, {
    required List<double> colP,
    required List<double> rowP,
    List<double>? us,
    bool both = false,
  }) {
    final rows = grid.length, cols = grid.first.length;
    // Rows are set down the picture by how far apart they are on the
    // figure (a hem's under side still gets a few texels of its own).
    final d = <double>[0];
    for (var i = 1; i < rows; i++) {
      var sum = 0.0, most = 0.0;
      for (var j = 0; j < cols; j++) {
        final l = _len(
          _sub(corners[grid[i][j]].at, corners[grid[i - 1][j]].at),
        );
        sum += l;
        most = math.max(most, l);
      }
      // (Over the shoulders the rows run far out to the side but hardly
      // down in front: by the middle of them a strap there would be
      // painted on two texels.)
      final mean = sum / cols;
      d.add(name == 'trunk' && i <= 4 ? (mean + most) / 2 : mean);
    }
    final total = d.fold(0.0, (a, b) => a + b);
    var run = 0.0;
    final vs = <double>[];
    final least = total * 0.014;
    final all = d.skip(1).fold(0.0, (a, b) => a + math.max(b, least));
    for (var i = 0; i < rows; i++) {
      if (i > 0) run += math.max(d[i], least);
      vs.add(run / all);
    }
    final s = PSheet(
      name,
      rect,
      rows,
      cols,
      [for (final r in grid) ...r],
      us ?? [for (var j = 0; j < cols; j++) j / (cols - 1)],
      vs,
      colP: colP,
      rowP: rowP,
    );
    sheets.add(s);
    if (both) {
      sheets.add(
        PSheet(
          name,
          rect,
          rows,
          cols,
          [for (final id in s.ids) _twin(id)],
          s.us,
          vs,
          colP: colP,
          rowP: rowP,
          twin: true,
        ),
      );
    }
    return s;
  }

  // ------------------------------------------------------------ the trunk

  static double trunkDeg(int j) => -90 + 360 * j / trunkCols;

  ({double w, double zf, double zb, double zm, double sq}) _body(double y) => (
    w: form.trunkOutline(90, y).$1,
    zf: form.trunkOutline(0, y).$3,
    zb: form.trunkOutline(180, y).$3,
    zm: form.trunkOutline(90, y).$3,
    sq: rTab(f.trunk, y, stride: 6, col: 5),
  );

  static V3 _ring(
    double deg,
    double y,
    double w,
    double zf,
    double zb,
    double zm,
    double sq,
  ) {
    final th = deg * math.pi / 180;
    final s = math.sin(th), c = math.cos(th);
    final e = 2 / sq;
    final ax = w * math.pow(s.abs(), e);
    final z = c >= 0
        ? zm + (zf - zm) * math.pow(c, e)
        : zm - (zm - zb) * math.pow(-c, e);
    return ((s.abs() < 1e-9 ? 0.0 : s.sign) * ax, y, z);
  }

  // The skin itself, [off] out from it.
  V3 _skin(double deg, double y, double off) {
    var d = deg;
    while (d > 180) {
      d -= 360;
    }
    if ((d.abs() - 180).abs() < 1e-9) d = 180;
    var p = form.trunkPoint(d, y);
    if (d == 0 || d == 180) p = (0, p.$2, p.$3);
    if (off == 0) return p;
    final zm = form.trunkOutline(90, y).$3;
    final n = _unit((p.$1, 0, p.$3 - zm));
    return _add(p, _mul(n, off));
  }

  Map<int, double> _trunkWeight(double y) {
    final w = <int, double>{};
    if (y <= f.hipsY) {
      w[FJ.hips] = 1;
    } else if (y <= f.spineY) {
      final t = (y - f.hipsY) / (f.spineY - f.hipsY);
      w[FJ.hips] = 1 - t;
      w[FJ.spine] = t;
    } else if (y <= f.chestY) {
      final t = (y - f.spineY) / (f.chestY - f.spineY);
      w[FJ.spine] = 1 - t;
      w[FJ.chest] = t;
    } else {
      w[FJ.chest] = 1;
    }
    return w;
  }

  /// The seat's cheeks: how far each one's middle is from the figure's,
  /// how high it is, and how far it runs to the side, up and down.
  ({double x, double y, double wide, double up, double down}) get cheek => (
    x: f.female ? 0.072 : 0.07,
    y: _crotchY + (f.female ? 0.026 : 0.03),
    wide: f.female ? 0.066 : 0.064,
    up: f.female ? 0.108 : 0.105,
    down: f.female ? 0.056 : 0.055,
  );

  // The seat: two round cheeks standing out behind, each its own, fullest
  // low down and rounded under into the thigh, a dip between them.
  V3 _seat(V3 p, [double k = 1]) {
    if (p.$3 > 0) return p;
    final c = cheek;
    final dy = p.$2 - c.y;
    final high = rBell(dy, dy > 0 ? c.up : c.down);
    final round = rBell(p.$1.abs() - c.x, c.wide);
    final out =
        (f.female ? 0.043 : 0.027) * k * high * round -
        (f.female ? 0.01 : 0.005) * k * high * rBell(p.$1, 0.02);
    return (p.$1, p.$2, p.$3 - out * rSmooth(0, -0.05, p.$3));
  }

  // A trunk column's degrees over the seat: the ones behind drawn in, so
  // each cheek has corners of its own on both sides of its middle.
  static double _seatDeg(double deg) {
    var d = deg;
    while (d > 180) {
      d -= 360;
    }
    final a = d.abs();
    final to = rTab(const [
      0,
      0,
      90,
      90,
      112.5,
      116,
      135,
      145,
      157.5,
      165,
      180,
      180,
    ], a);
    return d < 0 ? -to : to;
  }

  // The seat and the hips' sides go with the thigh, more the lower they
  // are, down through the ring the legs begin at to the thigh itself
  // (`_legWeight`): a ring that stayed with the hips between two that
  // turn with the leg stood in or out of the outline as a notch.
  Map<int, double> _hipWeight(double y, double x) {
    final k = 0.5 * rSmooth(f.hipsY, _crotchY, y) * rSmooth(0.03, 0.1, x.abs());
    if (k <= 0) return {FJ.hips: 1};
    return {FJ.hips: 1 - k, (x > 0 ? FJ.upperLegL : FJ.upperLegL + 3): k};
  }

  // How much narrower than the figure her hips are drawn, by the height
  // over the hips' joint.
  static const _hipIn = [
    -0.14, 0.965, -0.099, 0.96, -0.073, 0.95, -0.043, 0.945, //
    -0.012, 0.92, 0.022, 1.0, 0.045, 1.035, 0.08, 1.06, 0.13, 1.07, 0.18, //
    1.05, 0.23, 1.0,
  ];

  late double _crotchY;
  late List<int> _crotchRing, _neckRing, _armLoop;

  /// The height the legs part from the trunk at.
  double get crotchTop => _crotchY;

  /// The trunk's rows a painter needs to know: where a hem, its under
  /// side and the jeans' top are.
  final marks = <String, int>{};

  /// The hoodie's hem.
  double get hoodieHem => f.hipsY - 0.075;

  void _trunk() {
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY;
    final sp = f.spineY, hp = f.hipsY, cr = f.crotchY;
    final grid = <List<int>>[];
    final rowP = <double>[];
    void row(
      double y,
      V3 Function(double deg) at, {
      Map<int, double> Function(V3 p)? weight,
      String? mark,
    }) {
      if (mark != null) marks[mark] = grid.length;
      final r = <int>[];
      for (var j = 0; j < trunkCols; j++) {
        final p = at(trunkDeg(j));
        r.add(_c(p, weight?.call(p) ?? _trunkWeight(p.$2)));
      }
      r.add(r.first);
      grid.add(r);
      rowP.add(y);
    }

    // How much a place faces the front (1) or the back (-1).
    double front(double deg) => math.cos(deg * math.pi / 180);
    // (Where the legs part, which the seat hangs from.)
    _crotchY = hoodie ? math.min(cr - 0.025, hoodieHem - 0.04) : cr - 0.014;

    if (hoodie) {
      final wBox = math.max(_body(hp).w, _body(ch + 0.05).w);
      final zfBox = _body(ch).zf, zbBox = _body(ch).zb;
      V3 Function(double) cloth(double y, double ease, {double box = 0.3}) {
        final b = _body(y);
        // (From the side the cloth hangs off the chest, falls in under it
        // and bags out over its band; without, a board from the collar to
        // the hem.)
        final full = 0.013 * rBell(y - ch - 0.004, 0.062);
        final fall =
            0.008 * rBell(y - hoodieHem - 0.08, 0.058) -
            0.006 * rBell(y - sp - 0.005, 0.062);
        return (deg) {
          final p = _ring(
            deg,
            y,
            _lerp(b.w, wBox, box) + ease,
            _lerp(b.zf, math.max(b.zf, zfBox), box * 0.7) + ease,
            _lerp(b.zb, math.min(b.zb, zbBox), box * 0.7) - ease * 0.9,
            b.zm,
            2.7,
          );
          final ahead = rSmooth(0, 0.09, p.$3);
          // (each side of the chest its own, a little flatter between)
          final chest = 0.7 + 0.55 * rBell(p.$1.abs() - 0.085, 0.07);
          return (p.$1, p.$2, p.$3 + ahead * (full * chest + fall));
        };
      }

      // The hood, lying on the back: a lump under the collar.
      V3 hood(V3 p, double deg, double deep, [double wide = 62]) {
        var d = deg;
        if (d < 0) d += 360;
        return (p.$1, p.$2, p.$3 - deep * rBell(d - 180, wide));
      }

      final k = f.headH;
      final nw = f.neck.$1 * k, nd = f.neck.$3 * k, nz = f.neck.$5 * k;
      // The collar: the hood's rim round the neck, standing off it,
      // lower in front.
      row(
        nk + 0.03,
        (deg) => _ring(
          deg,
          nk + 0.034 - 0.045 * rSmooth(0.2, 1, front(deg)),
          nw + 0.013,
          nz + nd + 0.012,
          nz - nd - 0.014,
          nz,
          2,
        ),
        weight: (_) => {FJ.chest: 1},
      );
      row(
        nk + 0.035,
        (deg) => hood(
          _ring(
            deg,
            nk + 0.042 - 0.05 * rSmooth(0.2, 1, front(deg)),
            nw + 0.034,
            nz + nd + 0.034,
            nz - nd - 0.04,
            nz,
            2.1,
          ),
          deg,
          0.012,
        ),
        weight: (_) => {FJ.chest: 1},
      );
      row(
        nk - 0.012,
        (deg) => hood(
          _ring(
            deg,
            nk - 0.008 - 0.03 * rSmooth(0.2, 1, front(deg)),
            nw + 0.046,
            _body(nk - 0.03).zf + 0.006,
            _body(nk - 0.03).zb - 0.02,
            nz,
            2.2,
          ),
          deg,
          0.052,
        ),
        weight: (_) => {FJ.chest: 1},
      );
      // (The three rows an arm leaves the trunk between.)
      row(sh + 0.02, (deg) {
        // (The shoulders slope away from the neck.)
        final p = hood(cloth(sh + 0.02, 0.008, box: 0)(deg), deg, 0.07, 44);
        return (
          p.$1,
          p.$2 -
              0.016 * rSmooth(0.07, 0.17, p.$1.abs()) -
              0.036 * rSmooth(0.2, 1, front(deg)),
          p.$3,
        );
      }, mark: 'arm');
      row(sh - 0.028, (deg) {
        final p = hood(cloth(sh - 0.028, 0.014, box: 0.1)(deg), deg, 0.08, 44);
        return (p.$1, p.$2 - 0.016 * rSmooth(0.2, 1, front(deg)), p.$3);
      });
      row(
        sh - 0.082,
        (deg) => hood(cloth(sh - 0.082, 0.022, box: 0.2)(deg), deg, 0.062, 50),
      );
      row(ch - 0.01, (deg) => hood(cloth(ch - 0.01, 0.026)(deg), deg, 0.02));
      row((ch + sp) / 2, cloth((ch + sp) / 2, 0.026));
      row(sp, cloth(sp, 0.024));
      // (It blouses over its ribbed band.)
      final hem = hoodieHem;
      row(hem + 0.115, cloth(hem + 0.115, 0.03));
      row(
        hem + 0.055,
        (deg) => _seat(cloth(hem + 0.055, 0.03)(_seatDeg(deg)), 1.1),
        weight: (_) => {FJ.hips: 1},
        mark: 'band',
      );
      row(
        hem,
        (deg) => _seat(cloth(hem, 0.022)(_seatDeg(deg)), 1.12),
        weight: (_) => {FJ.hips: 1},
        mark: 'hem',
      );
      // The band's under side, in to the jeans.
      V3 Function(double) jeans(double y, double ease) {
        final b = _body(math.max(y, cr));
        return (deg) => _seat(
          _ring(
            _seatDeg(deg),
            y,
            b.w + ease,
            b.zf + ease,
            b.zb - ease,
            b.zm,
            2.6,
          ),
        );
      }

      row(
        hem + 0.012,
        jeans(hem + 0.012, 0.016),
        weight: (_) => {FJ.hips: 1},
        mark: 'under',
      );
      for (final (y, ease) in [(hem - 0.045, 0.02), (_crotchY, 0.024)]) {
        row(y, jeans(y, ease), weight: (p) => _hipWeight(p.$2, p.$1));
      }
    } else {
      // The crop tank: the skin itself, a little off it, its hem
      // standing off; a bare waist; low jeans.
      // (Her neck is slim and runs out into the shoulders in a slope: as
      // wide as measured at so few corners it was a stump on a shelf.)
      V3 slope(V3 p, double wide) => (p.$1 * wide, p.$2, p.$3);
      row(
        nk + 0.02,
        (deg) => slope(_skin(deg, nk + 0.02, 0), 0.86),
        weight: (_) => {FJ.chest: 1},
      );
      row(
        nk - 0.006,
        (deg) => slope(_skin(deg, nk - 0.006, 0), 0.8),
        weight: (_) => {FJ.chest: 1},
      );
      // (The three rows an arm leaves the trunk between.)
      row(sh + 0.014, (deg) => _skin(deg, sh + 0.014, 0.002), mark: 'arm');
      row(sh - 0.018, (deg) => _skin(deg, sh - 0.018, 0.004));
      row(sh - 0.052, (deg) => _skin(deg, sh - 0.052, 0.005));
      // (The cloth over the chest: smoother than the skin under it.)
      V3 Function(double) over(double y, double off) => (deg) {
        var p = (0.0, 0.0, 0.0);
        for (final d in const [-0.024, -0.012, 0.0, 0.012, 0.024]) {
          p = _add(p, _mul(_skin(deg, y + d, off), 0.2));
        }
        // (Round in front, not a point at its one fullest row.)
        final by =
            rBell(y - ch + 0.012, 0.018) * 0.007 -
            rBell(y - ch - 0.022, 0.014) * 0.003;
        final at = rBell(p.$1.abs() - 0.07, 0.05);
        return (p.$1, p.$2, p.$3 > 0 ? p.$3 + by * at : p.$3);
      };
      row(ch + 0.052, over(ch + 0.052, 0.005));
      row(ch + 0.022, over(ch + 0.022, 0.007));
      row(ch - 0.01, over(ch - 0.01, 0.009));
      row(ch - 0.04, over(ch - 0.04, 0.014));
      row(ch - 0.072, (deg) => _skin(deg, ch - 0.072, 0.013), mark: 'hem');
      row(ch - 0.064, (deg) => _skin(deg, ch - 0.064, 0), mark: 'under');
      // (The hip bones round the waist out into the hips, not a cone, and
      // she is widest at the top of her thighs, not at her belt.)
      // (Her belly is a little round, not hollow under the ribs.)
      V3 hip(V3 p) => (
        p.$1 * rTab(_hipIn, p.$2 - hp),
        p.$2,
        p.$3 +
            (p.$3 > 0
                ? 0.007 * rBell(p.$2 - hp - 0.045, 0.07) * rBell(p.$1, 0.09)
                : 0),
      );
      for (final y in [
        sp + 0.052,
        sp + 0.01,
        sp - 0.022,
        (sp + hp) / 2 - 0.005,
        hp + 0.022,
      ]) {
        row(y, (deg) => hip(_seat(_skin(deg, y, 0))));
      }
      row(
        hp - 0.004,
        (deg) => hip(_seat(_skin(_seatDeg(deg), hp - 0.004, 0))),
        mark: 'waist',
      );
      // (The jeans' top stands a little off the hip.)
      row(
        hp - 0.012,
        (deg) => hip(_seat(_skin(_seatDeg(deg), hp - 0.012, 0.01))),
        weight: (_) => {FJ.hips: 1},
        mark: 'jeans',
      );
      // (Towards the thighs the hips fill out at their corners, front and
      // back, to where the two thighs are: an oval there is thinner than
      // the legs under it and leaves a step in the outline.)
      V3 thigh(V3 p, double ahead, double behind) {
        final a = math.atan2(p.$1.abs(), p.$3) * 180 / math.pi;
        final k = 1 + ahead * rBell(a - 47, 22) + behind * rBell(a - 143, 18);
        return (p.$1 * k, p.$2, p.$3 * k);
      }

      for (final (y, ahead, behind) in [
        (hp - 0.043, 0.0, 0.0),
        (hp - 0.073, 0.015, 0.0),
        (hp - 0.099, 0.045, 0.012),
      ]) {
        row(
          y,
          (deg) =>
              thigh(hip(_seat(_skin(_seatDeg(deg), y, 0.008))), ahead, behind),
          weight: (p) => _hipWeight(p.$2, p.$1),
        );
      }
      final b = _body(cr);
      row(
        _crotchY,
        (deg) => thigh(
          hip(
            _seat(
              _ring(
                _seatDeg(deg),
                _crotchY,
                b.w + 0.006,
                b.zf + 0.004,
                b.zb - 0.011,
                b.zm,
                2.5,
              ),
            ),
          ),
          0.082,
          0.025,
        ),
        weight: (p) => _hipWeight(p.$2, p.$1),
      );
    }
    // (Each side's corner is the other's twin.)
    for (final r in grid) {
      for (var j = 0; j < trunkCols; j++) {
        _twins[r[j]] = r[(trunkCols ~/ 2 - j) % trunkCols];
      }
    }
    _crotchRing = grid.last;
    _neckRing = grid.first;
    // The arms' openings: the corners round each are the arm's own first
    // ring, so the shoulder is one skin with no seam in it.
    final r0 = marks['arm']!;
    _armLoop = [
      grid[r0 + 2][8], grid[r0 + 2][7], grid[r0 + 1][7], grid[r0][7], //
      grid[r0][8], grid[r0][9], grid[r0 + 1][9], grid[r0 + 2][9],
    ];
    for (final (k, id) in _armLoop.indexed) {
      final psi = armPsi[k];
      final share =
          0.3 + 0.14 * rSmooth(0.2, -0.8, math.sin(psi * math.pi / 180));
      final t = _twin(id);
      corners[id]
        ..at = _armRoot(psi)
        ..weight = {FJ.chest: 1 - share, FJ.upperArmL: share}
        ..arm = 0.5
        ..side = 1;
      final p = corners[id].at;
      corners[t]
        ..at = (-p.$1, p.$2, p.$3)
        ..weight = {FJ.chest: 1 - share, FJ.upperArmL + 3: share}
        ..arm = 0.5
        ..side = -1;
    }
    _sheet(
      'trunk',
      PAtlas.trunk,
      grid,
      colP: [for (var j = 0; j <= trunkCols; j++) trunkDeg(j)],
      rowP: rowP,
    ).hole = (i, j) =>
        i >= r0 &&
        i < r0 + 2 &&
        (j == 7 || j == 8 || j == 0 || j == trunkCols - 1);
  }

  // ------------------------------------------------------------ the legs

  /// A leg's columns: degrees round it (0 the front, 90 out, 180 the
  /// back, 270 in, where the picture's seam is).
  static const legPsi = <double>[
    270, 292.5, 315, 337.5, 365, 405, 450, 495, 535, 562.5, 585, 607.5, 630, //
  ];

  // The bare leg at height [y]: its middle and how far its skin is from
  // it to the front, out, the back and in.
  ({double cx, double cz, double front, double out, double back, double inn})
  _legBody(double y) {
    final t = math.max(form.legLine(y).$2, 0.3);
    final yy = form.legHeight(t);
    final a = form.legPoint(t, 0), b = form.legPoint(t, 90);
    final c = form.legPoint(t, 180), d = form.legPoint(t, 270);
    final cx = form.legLine(y).$1 + (a.$1 - form.legLine(yy).$1);
    return (
      cx: cx,
      cz: (b.$3 + d.$3) / 2,
      front: a.$3 - (b.$3 + d.$3) / 2,
      out: b.$1 - a.$1,
      back: (b.$3 + d.$3) / 2 - c.$3,
      inn: a.$1 - d.$1,
    );
  }

  Map<int, double> _legWeight(double y) {
    const up = FJ.upperLegL, low = FJ.lowerLegL;
    if (y < f.kneeY - 0.07) return {low: 1};
    final k = rSmooth(f.kneeY - 0.07, f.kneeY + 0.07, y);
    final h = 0.3 * rSmooth(_crotchY - 0.11, _crotchY, y);
    return {
      if (h > 0) FJ.hips: h,
      up: k * (1 - h),
      if (k < 1) low: (1 - k) * (1 - h),
    };
  }

  void _legs() {
    final kn = f.kneeY, yc = _crotchY;
    final s = f.height / (f.female ? 1.66 : 1.78);
    final b0 = _body(math.max(yc, f.crotchY));
    final grid = <List<int>>[];
    final rowP = <double>[];
    // The top ring is the trunk's last, one side of it, closed under
    // the body by three corners both legs share.
    final under = [
      _c((0, yc - 0.012, b0.zb * 0.55), {FJ.hips: 1}),
      _c((0, yc - 0.03, b0.zm), {FJ.hips: 1}),
      _c((0, yc - 0.012, b0.zf * 0.55), {FJ.hips: 1}),
    ];
    const q = trunkCols ~/ 4;
    grid.add([
      under[1],
      under[2],
      for (var j = q; j <= 3 * q; j++) _crotchRing[j],
      under[0],
      under[1],
    ]);
    rowP.add(yc);

    void ring(
      double y,
      ({double front, double out, double back, double inn}) r, {
      double shift = 0,
      double? cz,
      double rise = 0,
      Map<int, double>? weight,
    }) {
      final b = _legBody(y);
      final cx = b.cx + shift;
      // (The two legs never run into each other.)
      final inn = math.min(r.inn, cx - 0.0006);
      final row = <int>[];
      for (var j = 0; j + 1 < legPsi.length; j++) {
        final psi = legPsi[j] * math.pi / 180;
        final sn = math.sin(psi), cs = math.cos(psi);
        // (In front a hem lies up on the shoe's laces, [rise] over where
        // it hangs at the sides: level all round, the shoe's tongue comes
        // out through the cloth. His shoe is wide across them, so his lies
        // up further round.)
        final up = rise * math.pow(math.max(0.0, cs), hoodie ? 0.75 : 1.4);
        final p = _seat((
          cx + sn * (sn >= 0 ? r.out : inn),
          y + up,
          (cz ?? b.cz) +
              cs * (cs >= 0 ? r.front : r.back) +
              up * (hoodie ? 0.0 : 0.16),
        ), 0.8);
        row.add(
          _c(
            p,
            weight ?? _legWeight(y),
            leg: rSmooth(yc, yc - 0.08, y),
            side: 1,
          ),
        );
      }
      row.add(row.first);
      grid.add(row);
      rowP.add(y);
    }

    ({double front, double out, double back, double inn}) slim(
      double y,
      double ease, [
      double flare = 0,
    ]) {
      final b = _legBody(y);
      // (A leg has a shape through its jeans: the thigh full in front, the
      // knee narrow with the cloth in behind it, the calf standing out
      // behind below it. One width all the way down is a column.)
      final k = s * (f.female ? 1.0 : 0.8);
      final front = 0.009 * k * rBell(y - (yc + kn) / 2 - 0.03 * s, 0.13 * s);
      final behind =
          0.013 * k * rBell(y - kn + 0.135 * s, 0.085 * s) -
          0.010 * k * rBell(y - kn - 0.01 * s, 0.07 * s);
      final side = -0.007 * k * rBell(y - kn, 0.1 * s);
      return (
        front: b.front + ease + front + flare * 0.058 * s,
        out:
            b.out +
            ease +
            side +
            flare * 0.04 * s -
            (f.female ? 0.006 * rSmooth(f.kneeY, _crotchY, y) : 0),
        // (The thigh is full right under the seat.)
        back:
            b.back +
            ease +
            behind +
            flare * 0.042 * s +
            (f.female ? 0.014 : 0.009) * s * rBell(y - yc + 0.05 * s, 0.1 * s),
        inn: b.inn + ease + side * 0.7 + flare * 0.03 * s,
      );
    }

    if (hoodie) {
      // Relaxed and straight: it follows the leg, a little loose, and
      // stacks a little on the shoe.
      final top = yc - 0.06;
      ring(top, slim(top, 0.016));
      ring((top + kn) / 2 + 0.03, slim((top + kn) / 2 + 0.03, 0.018));
      // (Above, at and under the knee: three to go round its bend.)
      ring(kn + 0.055, slim(kn + 0.055, 0.022));
      ring(kn, slim(kn, 0.0245));
      ring(kn - 0.055, slim(kn - 0.055, 0.0265));
      ring(kn - 0.15, slim(kn - 0.15, 0.028, 0.1));
      ring(0.2 * s, slim(0.2 * s, 0.03, 0.3));
      ring(0.125 * s, slim(0.125 * s, 0.03, 0.46));
      ring(0.08 * s, slim(0.1 * s, 0.026, 0.4), cz: 0.006, rise: 0.042 * s);
      ring(0.03 * s, slim(0.08 * s, 0.03, 0.56), cz: 0.012, rise: 0.074 * s);
      ring(0.045 * s, slim(0.08 * s, 0.004, 0.2), cz: 0.004, rise: 0.07 * s);
    } else {
      // Slim to the knee, flared from it to the ground.
      final top = yc - 0.06;
      ring(yc - 0.026, slim(yc - 0.026, 0.0065));
      ring(top, slim(top, 0.007));
      ring((top + kn) / 2 + 0.03, slim((top + kn) / 2 + 0.03, 0.007));
      // (Above, at and under the knee: three to go round its bend.)
      ring(kn + 0.055, slim(kn + 0.055, 0.007));
      ring(kn, slim(kn, 0.0085));
      ring(kn - 0.055, slim(kn - 0.055, 0.0095));
      ring(kn - 0.15, slim(kn - 0.15, 0.012, 0.12));
      ring(0.2 * s, slim(0.2 * s, 0.012, 0.5));
      ring(0.1 * s, slim(0.1 * s, 0.012, 0.85), cz: 0.004, rise: 0.014 * s);
      ring(0.022 * s, slim(0.08 * s, 0.012, 1.12), cz: 0.01, rise: 0.05 * s);
      ring(0.036 * s, slim(0.08 * s, 0.004, 0.2), cz: 0.004, rise: 0.05 * s);
    }
    _sheet(
      'leg',
      PAtlas.leg,
      grid,
      colP: legPsi,
      rowP: rowP,
      us: [for (final p in legPsi) (p - 270) / 360],
      both: true,
    );
  }

  // ------------------------------------------------------------ the arms

  static const armPsi = <double>[270, 315, 360, 405, 450, 495, 540, 585, 630];

  V3 get _shoulder => (f.shoulderX, f.shoulderY, 0.0);

  // The left arm's skin [t] along it, [psi] round it, [ease] off it.
  V3 _armPoint(double t, double psi, double ease) {
    double v(int col) => rTab(f.arm, math.max(t, 0.34), stride: 7, col: col);
    final r = psi * math.pi / 180;
    final s = math.sin(r), c = math.cos(r);
    final o = s * ((s >= 0 ? v(1) : v(2)) + ease);
    final z = c * ((c >= 0 ? v(3) : v(4)) + ease);
    final mid = _add(_shoulder, _mul(RForm.armAlong, form.armLength(t)));
    return _add(_add(mid, _mul(RForm.armOut, o + v(5))), (0, 0, z + v(6)));
  }

  // The edge of the arm's opening in the trunk's side, [psi] round it
  // (90 its top, 270 the armpit).
  V3 _armRoot(double psi) {
    final a = hoodie
        ? const [-0.012, 0.012, 0.006, -0.084, 0.066, 0.064, -0.008]
        : f.armRoot;
    final r = psi * math.pi / 180;
    final s = math.sin(r), c = math.cos(r);
    return (
      f.shoulderX + (a[0] + a[2]) / 2 + (a[0] - a[2]) / 2 * s,
      f.shoulderY + (a[1] + a[3]) / 2 + (a[1] - a[3]) / 2 * s,
      a[6] + c * (c >= 0 ? a[4] : a[5]),
    );
  }

  Map<int, double> _armWeight(double t) {
    const up = FJ.upperArmL, low = FJ.lowerArmL;
    final k = rSmooth(0.84, 1.16, t);
    if (t > _wristFrom) {
      // (Skin runs over the wrist: the arm's end goes with the hand, as
      // much as the hand's own first corners there do.)
      final h = rSmooth(_wristFrom, 2.06, t);
      return {if (h < 1) low: 1 - h, FJ.handL: h};
    }
    return {if (k < 1) up: 1 - k, if (k > 0) low: k};
  }

  // Where along the arm (2 the wrist) the skin starts to go with the hand,
  // and where the hand's own skin begins.
  static const _wristFrom = 1.7;
  // (Up the arm where it is bare; at the very mouth of a sleeve, or the
  // hand has widened before it is out of the cuff and stands through it.)
  double get _handStart => hoodie ? -0.003 : -0.02;
  double get _handFrom => 2 + _handStart / f.foreArm;

  // The arm where the hand begins: half how thick and half how wide the
  // hand is there (metres), just over the arm's own skin (in the sleeve,
  // under the cuff).
  ({double out, double z, double zc}) get _wristSize {
    double v(int col) => rTab(f.arm, _handFrom, stride: 7, col: col);
    final e = hoodie ? -0.001 : 0.0005;
    return (
      out: (v(1) + v(2)) / 2 + e,
      z: (v(3) + v(4)) / 2 + e,
      zc: v(6) + (v(3) - v(4)) / 2,
    );
  }

  void _arms() {
    final grid = <List<int>>[];
    final rowP = <double>[];
    void ring(double t, double ease) {
      final row = <int>[];
      for (var j = 0; j + 1 < armPsi.length; j++) {
        row.add(
          _c(_armPoint(t, armPsi[j], ease), _armWeight(t), arm: 1, side: 1),
        );
      }
      row.add(row.first);
      grid.add(row);
      rowP.add(t);
    }

    // The arm grows out of the trunk's opening: its first ring is that
    // opening's own corners, then two more round the shoulder's cap.
    final ease = hoodie ? 0.01 : -0.002;
    grid.add([..._armLoop, _armLoop.first]);
    rowP.add(0);
    final swell = f.female ? 0.005 : 0.007;
    for (var r = 1; r <= 2; r++) {
      final row = <int>[];
      for (var j = 0; j + 1 < armPsi.length; j++) {
        final rad = armPsi[j] * math.pi / 180;
        final a = _armRoot(armPsi[j]), b = _armPoint(0.34, armPsi[j], ease);
        final k = r / 3, top = math.max(0.0, math.sin(rad));
        final out = swell * (r == 1 ? 0.8 : 1.0) * (0.25 + 0.75 * top);
        row.add(
          _c(
            (
              _lerp(a.$1, b.$1, k) + out * (0.75 * top + 0.1),
              _lerp(a.$2, b.$2, k) + out * 0.35 * top,
              _lerp(a.$3, b.$3, k) + out * 0.8 * math.cos(rad),
            ),
            r == 1
                ? {FJ.chest: 0.36, FJ.upperArmL: 0.64}
                : {FJ.chest: 0.1, FJ.upperArmL: 0.9},
            arm: r == 1 ? 0.85 : 1,
            side: 1,
          ),
        );
      }
      row.add(row.first);
      grid.add(row);
      rowP.add(0.11 * r);
    }

    if (hoodie) {
      // (The sleeve hangs close to the upper arm, breaks at the elbow,
      // fills again over the fore arm and bunches above the cuff.)
      ring(0.34, 0.009);
      ring(0.55, 0.005);
      ring(0.85, 0.003);
      ring(1.0, 0.004);
      ring(1.18, 0.008);
      ring(1.5, 0.007);
      ring(1.77, 0.018);
      ring(1.9, 0.0075);
      ring(2.0, 0.006);
      // (Turned in against the skin: no gap to see into, bent or not.)
      ring(1.985, -0.004);
    } else {
      // (Slim: under the figure's own arm.)
      // (The shoulder's cap, in under it, the elbow narrow and the fore
      // arm full below it, down to a slim wrist: a straight taper is a
      // tube.)
      ring(0.34, -0.0005);
      ring(0.6, -0.004);
      ring(0.86, -0.0045);
      ring(1.0, -0.0035);
      ring(1.15, 0.001);
      ring(1.32, 0.0005);
      ring(1.6, -0.0025);
      ring(1.8, -0.002);
      // (The very corners the hand's own skin begins with.)
      final cuff = _wristSize;
      final end = _add(
        _shoulder,
        _mul(RForm.armAlong, f.upperArm + f.foreArm + _handStart),
      );
      final last = <int>[
        for (var j = 0; j + 1 < armPsi.length; j++)
          () {
            final a = armPsi[j] * math.pi / 180;
            final s = math.sin(a), c = math.cos(a);
            return _c(
              _add(
                _add(
                  end,
                  _mul(RForm.armOut, s.abs() < 0.5 ? 0 : s.sign * cuff.out),
                ),
                (0, 0, cuff.zc + (s.abs() < 0.5 ? c.sign : c * 1.03) * cuff.z),
              ),
              _armWeight(_handFrom),
              arm: 1,
              side: 1,
            );
          }(),
      ];
      last.add(last.first);
      grid.add(last);
      rowP.add(_handFrom);
      // (In under the hand's own skin.)
      ring(2.04, -0.008);
    }
    _sheet('arm', PAtlas.arm, grid, colP: armPsi, rowP: rowP, both: true);
    if (!hoodie) {
      // Her wristband: a band of its own round the left arm, just above
      // the wrist's bend (over it, it folded flat).
      final band = <List<int>>[];
      for (final (t, ease) in const [
        (1.63, -0.006),
        (1.635, 0.001),
        (1.735, 0.0025),
        (1.74, -0.005),
      ]) {
        final row = <int>[
          for (var j = 0; j + 1 < armPsi.length; j++)
            _c(
              _armPoint(t, armPsi[j], ease),
              {FJ.lowerArmL: 1},
              arm: 1,
              side: 1,
            ),
        ];
        row.add(row.first);
        band.add(row);
      }
      _sheet(
        'band',
        PAtlas.band,
        band,
        colP: armPsi,
        rowP: const [1.63, 1.635, 1.735, 1.74],
      );
    }
    _hands();
  }

  // A mitten: the palm and the fingers one simple shape, a little
  // curled.
  /// How big the hands are drawn on the figure as measured: thick
  /// blocks, as the consoles of that time built them. (The size they
  /// start at on a character is [realisticHands], through its
  /// measurements, so what is held goes with them.)
  double get handScale => f.handW / 0.09 * (f.female ? 1.62 : 1.34);

  /// How wide a hand is for its length (owner, 2026-12-26: too big for
  /// the body, odd at the wrist): about half as wide again as the wrist,
  /// not a paddle on a stick.
  double get handSlim => f.female ? 0.9 : 0.94;

  void _hands() {
    final wrist = _add(_shoulder, _mul(RForm.armAlong, f.upperArm + f.foreArm));
    final a = RForm.armAlong, o = RForm.armOut;
    // (Hers of the same build as his, a little slimmer.)
    final len = f.handLen * (f.female ? 1.3 : 1.12);
    final k = handScale;
    V3 at(double s, double out, double z) => _add(
      _add(wrist, _mul(a, s * len)),
      _add(_mul(o, out * k), (0.0, 0.0, z * k * handSlim)),
    );
    int c(V3 p, [Map<int, double> w = const {FJ.handL: 1.0}]) =>
        _c(p, w, arm: 1, side: 1, hand: true);
    final cuff = _wristSize;
    final grid = <List<int>>[];
    final rowP = <double>[];
    const angles = <double>[180, 240, 300, 360, 420, 480];
    // A rough model of a hand, as the consoles of that time built it:
    // one simple closed shape. The palm is a flat block, a little
    // thicker along its front edge where the thumb lies against it; the
    // fingers are one piece, curling in toward the thigh. The thumb, the
    // fingers and the knuckles themselves are painted.
    // (It begins as wide as the arm it runs on from, and widens evenly to
    // the knuckles.)
    for (final (n, (s, ho, hz, curl, zc, tb)) in [
      (
        _handStart / len,
        cuff.out / k,
        cuff.z / k / handSlim,
        0.0,
        cuff.zc / k / handSlim,
        0.0,
      ),
      (0.13, 0.0205, 0.031, 0.0005, 0.0, 0.004),
      (0.44, 0.0245, 0.045, -0.004, 0.0, 0.007),
      (0.72, 0.0195, 0.043, -0.02, -0.004, 0.0),
      (0.93, 0.013, 0.033, -0.044, -0.007, 0.0),
    ].indexed) {
      final row = <int>[
        for (final deg in angles)
          () {
            final r = deg * math.pi / 180;
            // (Flat on the back of the hand, rounder in the palm.)
            final sn = math.sin(r), cs = math.cos(r);
            if (n == 0) {
              final flat = sn.abs() < 0.5;
              return c(
                at(
                  s,
                  flat ? 0 : sn.sign * ho * 1.02,
                  zc + cs.sign * hz * (flat ? 1.02 : 0.76),
                ),
                _armWeight(_handFrom),
              );
            }
            return c(
              at(
                s,
                curl + ho * sn,
                zc +
                    hz * cs * (sn.abs() > 0.5 ? 0.82 : 1) +
                    tb * (cs > 0 ? cs * cs : 0),
              ),
            );
          }(),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(s);
    }
    final tip = c(at(1.0, -0.056, -0.011));
    grid.add([for (var j = 0; j <= angles.length; j++) tip]);
    rowP.add(1.02);
    _sheet(
      'hand',
      PAtlas.hand,
      grid,
      colP: [...angles, 540],
      rowP: rowP,
      both: true,
    );
  }

  // ------------------------------------------------------------ the shoes

  // A sneaker: lofted heel to toe, its sole flat on the ground. The
  // hoodie's are chunky skate shoes; the other's are slimmer.
  void _shoes() {
    final chunky = hoodie;
    final len = f.footLen * (chunky ? 1.2 : 1.16);
    final hw = f.footW * (chunky ? 0.66 : 0.62);
    final hk = (chunky ? 1.12 : 0.94) * f.footLen / 0.264;
    final cx = f.legX + f.stance;
    const w = {FJ.footL: 1.0};
    int c(V3 p) => _c(p, w, leg: 1, side: 1, foot: true);
    final grid = <List<int>>[];
    final rowP = <double>[];
    // (Along it: where, how wide, how high, the sole's lift.)
    final stations = <(double, double, double, double)>[
      (-0.3, 0.44, 0.046, 0.002),
      (-0.26, 0.6, 0.06, 0),
      (-0.08, 0.74, 0.088, 0),
      // (Narrow at the ankle: it goes up into the jeans.)
      (0.1, 0.84, 0.108, 0),
      (0.3, 1.02, 0.086, 0),
      (0.5, 1.06, 0.064, 0.002),
      (0.65, 0.82, 0.05, 0.007),
    ];
    V3 at(double z, double x, double y) =>
        (cx + x, y, z * len + (chunky ? 0.02 : 0.012));
    final heel = c(at(-0.312, 0, 0.026 * hk));
    grid.add([for (var j = 0; j <= 8; j++) heel]);
    rowP.add(-0.312);
    for (final (z, wide, high, lift) in stations) {
      final ww = hw * wide, h = high * hk;
      // (Its shoulders round off toward the ankle: square there, their
      // corners stand out through the hem over them.)
      final round = 0.93 - (chunky ? 0.13 : 0.05) * rSmooth(0.45, 0.1, z);
      final row = <int>[
        c(at(z, 0, lift)),
        c(at(z, ww * 0.94, lift)),
        c(at(z, ww, lift + (h - lift) * 0.36)),
        c(at(z, ww * 0.66, lift + (h - lift) * round)),
        c(at(z, 0, h)),
        c(at(z, -ww * 0.66, lift + (h - lift) * round)),
        c(at(z, -ww, lift + (h - lift) * 0.36)),
        c(at(z, -ww * 0.94, lift)),
      ];
      row.add(row.first);
      grid.add(row);
      rowP.add(z);
    }
    final toe = c(at(0.705, 0, 0.024 * hk));
    grid.add([for (var j = 0; j <= 8; j++) toe]);
    rowP.add(0.705);
    _sheet(
      'shoe',
      PAtlas.shoe,
      grid,
      colP: const [0, 1, 2, 3, 4, 5, 6, 7, 8],
      rowP: rowP,
      both: true,
    );
  }

  // ------------------------------------------------------------ the head

  static double headDeg(int j) => -180 + 360 * j / headCols;

  /// The heights of the head's rows (shares of its height above the
  /// chin).
  static const headRows = <double>[
    0, 0.07, 0.16, 0.26, 0.335, 0.4, 0.47, 0.545, 0.64, 0.76, 0.87, //
  ];

  /// Where what is on the head (the beanie, the hair) begins, by how far
  /// round from the front (shares of the head's height).
  double capLine(double deg) => rTab(
    hoodie
        ? const [0, 0.665, 45, 0.655, 90, 0.6, 135, 0.45, 180, 0.38]
        : const [
            0, 0.845, 22.5, 0.842, 45, 0.805, 67.5, 0.73, 90, 0.61, //
            112.5, 0.42, 135, 0.22, 180, 0.12,
          ],
    deg.abs(),
  );

  V3 _headAt(double deg, double h, [double off = 0]) {
    var d = deg;
    if (d <= -180) d += 360;
    final (x, z) = form.headShare(d, math.min(h, 1.0));
    final k = f.headH;
    final r = math.sqrt(x * x + z * z);
    final g = r < 1e-6 ? 1.0 : 1 + off / k / r;
    final mid = d == 0 || d == 180;
    // (Her face a little rounder than the head as measured: at this size
    // a lean face reads as gaunt.)
    final full = f.female
        ? 1 + (0.03 + 0.06 * rBell(h - 0.24, 0.2)) * rSmooth(-0.05, 0.08, h)
        // (His jaw comes in from its corners to the chin: straight down
        // to a level chin the front view is a box.)
        : 1 -
              0.13 *
                  rBell(h - 0.03, 0.13) *
                  rSmooth(8, 35, d.abs()) *
                  rSmooth(125, 85, d.abs());
    // (Her chin comes forward to under the lips and her jaw climbs from
    // it to the ear: level all the way back, with the chin behind the
    // mouth, the side view is one heavy block.)
    // (And both chins keep their front edge down to the underside: drawn
    // back under it, the side view has hardly a chin at all.)
    final chin =
        (f.female ? 0.026 * rBell(h - 0.05, 0.075) * rBell(d, 32) : 0.0) +
        0.035 * rBell(h, 0.045) * rBell(d, 30);
    final jaw = f.female
        ? 0.055 * rSmooth(25, 80, d.abs()) * rSmooth(150, 110, d.abs())
        : 0.045 * rSmooth(20, 75, d.abs()) * rSmooth(150, 110, d.abs());
    return (
      mid ? 0.0 : x * g * k * full,
      f.chinY + (h + jaw * rBell(h - 0.03, 0.11)) * k,
      f.headZ +
          z * g * k * (z > 0 ? 1 + (full - 1) * 0.4 : 1) +
          chin * k -
          (d == 0 ? 0.02 * k * rBell(h - 0.35, 0.07) : 0),
    );
  }

  /// The height (as [headRows]) the neck's piece of the picture ends at:
  /// the crease under the chin.
  static const neckTop = -0.045;

  // The ears: each a flap of its own standing off the head, as every
  // character's (`body.dart`), with a rim, a hollow and a lobe. Rows top
  // to lobe; columns from its front edge over the hollow and the rim to
  // its back, both edges inside the head.
  void _ears() {
    final k = f.headH;
    int c(double back, double h, double out) {
      // (Where the head's skin is that far back at that height.)
      final z = back + 0.055;
      var lo = 30.0, hi = 150.0;
      for (var i = 0; i < 18; i++) {
        final mid = (lo + hi) / 2;
        if ((_headAt(mid, h).$3 - f.headZ) / k > z) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      return _c(
        (
          _headAt((lo + hi) / 2, h).$1 + out * k,
          f.chinY + h * k,
          f.headZ + z * k,
        ),
        const {FJ.head: 1},
        head: 1,
        side: 1,
      );
    }

    const rows = <List<(double, double, double)>>[
      [
        (-0.03, 0.535, -0.02),
        (-0.06, 0.552, 0.014),
        (-0.1, 0.558, 0.024),
        (-0.12, 0.53, -0.03),
      ],
      [
        (-0.004, 0.5, -0.02),
        (-0.055, 0.51, 0.018),
        (-0.152, 0.528, 0.052),
        (-0.125, 0.51, -0.03),
      ],
      [
        (0.0, 0.45, -0.02),
        (-0.055, 0.455, 0.018),
        (-0.168, 0.468, 0.066),
        (-0.125, 0.46, -0.03),
      ],
      [
        (-0.002, 0.39, -0.02),
        (-0.05, 0.395, 0.016),
        (-0.145, 0.395, 0.056),
        (-0.11, 0.4, -0.03),
      ],
      [
        (-0.012, 0.335, -0.02),
        (-0.045, 0.335, 0.018),
        (-0.095, 0.332, 0.036),
        (-0.09, 0.345, -0.03),
      ],
      [
        (-0.03, 0.315, -0.02),
        (-0.045, 0.302, 0.006),
        (-0.065, 0.306, 0.012),
        (-0.07, 0.325, -0.03),
      ],
    ];
    _sheet(
      'ear',
      PAtlas.ear,
      [
        for (final r in rows) [for (final (b, h, o) in r) c(b, h, o)],
      ],
      colP: const [0, 1, 2, 3],
      rowP: const [0, 1, 2, 3, 4, 5],
      us: const [0, 0.3, 0.8, 1],
      both: true,
    );
  }

  void _head() {
    final k = f.headH;
    const w = {FJ.head: 1.0};
    int c(V3 p) => _c(p, w, head: 1);
    // The neck and the head are one skin: the jaw's under side and the
    // skull's base run down into the neck, the neck spreads into the
    // shoulders.
    int skin(double deg, double h, [double wide = 1, double deep = 1]) {
      var p = _headAt(deg, h);
      // (The throat meets the jaw's underside level with the chin: any
      // lower and the line from the chin runs down to it, a double chin.)
      if (h == neckTop) {
        p = (
          p.$1,
          p.$2 - neckTop * 1.15 * k * rSmooth(75, 25, deg.abs()),
          p.$3,
        );
      }
      final zm = f.headZ + f.neck.$5 * k;
      final (_, face) = form.headRadius(deg, h);
      final turn = math.max(face, rSmooth(-0.08, 0.16, h));
      final low = rSmooth(-0.16, -0.36, h);
      return _c(
        (p.$1 * wide, p.$2, zm + (p.$3 - zm) * deep),
        {
          if (turn > 0) FJ.head: turn,
          if (turn < 1) FJ.neck: (1 - turn) * (1 - 0.6 * low),
          if (low > 0 && turn < 1) FJ.chest: (1 - turn) * 0.6 * low,
        },
        head: math.max(turn, rSmooth(-0.25, 0.05, h)),
      );
    }

    final colP = [for (var j = 0; j <= headCols; j++) headDeg(j)];
    List<int> ring(double h, [double wide = 1, double deep = 1]) {
      final row = <int>[
        for (var j = 0; j < headCols; j++) skin(headDeg(j), h, wide, deep),
      ];
      return row..add(row.first);
    }

    final join = hoodie ? ring(neckTop) : ring(neckTop, 0.94, 0.98);
    {
      final foot = (f.neckY - 0.035 - f.chinY) / k;
      final grid = <List<int>>[
        if (hoodie)
          ring(foot, 1.2, 1.12)
        else
          [
            // (The trunk's own top corners.)
            for (var j = 0; j <= headCols; j++)
              _neckRing[(j + 3 * trunkCols ~/ 4) % trunkCols],
          ],
        hoodie ? ring(-0.2, 1.03, 1.02) : ring(-0.13, 0.9, 0.96),
        join,
      ];
      _sheet(
        'neck',
        PAtlas.neck,
        grid,
        colP: colP,
        rowP: [
          hoodie ? foot : (f.neckY + 0.02 - f.chinY) / k,
          hoodie ? -0.2 : -0.13,
          neckTop,
        ],
      );
    }
    // The head, up to under what is on it.
    _sheet(
      'head',
      PAtlas.head,
      [join, for (final h in headRows) ring(h)],
      colP: colP,
      rowP: [neckTop, ...headRows],
    );
    _ears();
    // What is on it: a shell from its line up over the crown.
    {
      final grid = <List<int>>[];
      final rowP = <double>[];
      void ring(double s, double off, {double lift = 0}) {
        final row = <int>[
          for (var j = 0; j < headCols; j++)
            () {
              final deg = headDeg(j);
              final h = _lerp(capLine(deg), 0.965, s) + lift;
              // (Hair combed back lies flat over the brow and the
              // temples and is full behind.)
              // (Higher up it fills out all round, so the crown is one
              // dome and no knob on a band.)
              final flat =
                  0.08 +
                  0.28 * rSmooth(25, 90, deg.abs()) +
                  0.64 * rSmooth(85, 150, deg.abs());
              final full = hoodie || off < 0
                  ? 1.0
                  : _lerp(
                      flat,
                      // (Less over the brow: as full as the sides there,
                      // it stood out past its own front edge, a peak.)
                      0.6 + 0.4 * rSmooth(20, 90, deg.abs()),
                      0.8 * rSmooth(0.15, 0.75, s),
                    );
              return c(_headAt(deg, h, off * full));
            }(),
        ];
        row.add(row.first);
        grid.add(row);
        rowP.add(s);
      }

      // The crown's last ring, rounded over: the ring before it drawn in.
      void crown(double at, double wide, double h, double z) {
        final last = grid.last, zm = f.headZ + z * k;
        final row = <int>[
          for (var j = 0; j < headCols; j++)
            () {
              final p = corners[last[j]].at;
              return c((p.$1 * wide, f.chinY + h * k, zm + (p.$3 - zm) * wide));
            }(),
        ];
        row.add(row.first);
        grid.add(row);
        rowP.add(at);
      }

      late final int top;
      if (hoodie) {
        // The beanie: a turned-up band, then the knit up to a slouchy
        // crown.
        ring(0, 0.001);
        ring(0, 0.017);
        ring(0, 0.02, lift: 0.105);
        ring(0, 0.011, lift: 0.112);
        ring(0.55, 0.015, lift: 0.05);
        ring(0.9, 0.026, lift: 0.02);
        crown(1.1, 0.62, 1.055, -0.05);
        top = c((0, f.chinY + 1.085 * k, f.headZ - 0.07 * k));
      } else {
        // Her hair: drawn back off the face. It starts flat on the skin
        // (an edge standing off the brow reads as a cap's brim) and
        // fills out over the head.
        ring(0, -0.014);
        ring(0, 0.004);
        ring(0.25, 0.016);
        ring(0.62, 0.03);
        ring(0.95, 0.036);
        crown(1.04, 0.84, 1.018, -0.06);
        crown(1.12, 0.62, 1.066, -0.07);
        top = c((0, f.chinY + 1.09 * k, f.headZ - 0.08 * k));
      }
      grid.add([for (var j = 0; j <= headCols; j++) top]);
      rowP.add(1.2);
      _sheet(
        'cap',
        PAtlas.cap,
        grid,
        colP: [for (var j = 0; j <= headCols; j++) headDeg(j)],
        rowP: rowP,
      );
    }
    if (!hoodie) {
      // Her ponytail, from the back of the head down to the shoulders.
      double back(double h) => f.headZ + form.headShare(180, h).$2 * k;
      final grid = <List<int>>[];
      final rowP = <double>[];
      // (Its root is inside the hair, so it comes out of it gathered.)
      final root = c((0, f.chinY + 0.72 * k, back(0.72) + 0.01));
      grid.add([for (var j = 0; j <= 5; j++) root]);
      rowP.add(0.74);
      for (final (h, zc, r) in [
        (0.69, back(0.7) - 0.03, 0.032),
        (0.59, back(0.6) - 0.066, 0.043),
        (0.4, back(0.5) - 0.094, 0.05),
        (0.12, back(0.5) - 0.084, 0.043),
        (-0.1, back(0.45) - 0.058, 0.026),
      ]) {
        final row = <int>[
          for (var j = 0; j < 5; j++)
            c((
              r * 1.1 * math.sin(j * 2 * math.pi / 5),
              f.chinY + h * k,
              zc - r * 0.8 * math.cos(j * 2 * math.pi / 5),
            )),
        ];
        row.add(row.first);
        grid.add(row);
        rowP.add(h);
      }
      final tip = c((0, f.chinY - 0.26 * k, back(0.45) - 0.045));
      grid.add([for (var j = 0; j <= 5; j++) tip]);
      rowP.add(-0.2);
      _sheet(
        'pony',
        PAtlas.pony,
        grid,
        colP: const [0, 72, 144, 216, 288, 360],
        rowP: rowP,
      );
    }
  }

  void _build() {
    _trunk();
    _legs();
    _arms();
    _shoes();
    _head();

    _buildHandShapes();
  }

  /// A sheet's triangles, wound facing out, as numbers into [s.ids].
  List<int> triangles(PSheet s, List<V3> at) {
    // Which way round faces out: by the faces' normals against the way
    // out from each row's middle (a tube is wound one way throughout).
    V3 p(int i, int j) => at[s.at(i, j)];
    var sum = 0.0;
    final tris = <int>[];
    for (var i = 0; i + 1 < s.rows; i++) {
      var mid = (0.0, 0.0, 0.0);
      for (var j = 0; j + 1 < s.cols; j++) {
        mid = _add(mid, _add(p(i, j), p(i + 1, j)));
      }
      mid = _mul(mid, 1 / (2 * (s.cols - 1)));
      for (var j = 0; j + 1 < s.cols; j++) {
        if (s.hole?.call(i, j) ?? false) continue;
        final a = i * s.cols + j, b = a + s.cols, c = b + 1, d = a + 1;
        for (final (x, y, z) in [(a, b, c), (a, c, d)]) {
          final ix = s.ids[x], iy = s.ids[y], iz = s.ids[z];
          if (ix == iy || iy == iz || ix == iz) continue;
          final n = _cross(_sub(at[iy], at[ix]), _sub(at[iz], at[ix]));
          final m = _mul(_add(_add(at[ix], at[iy]), at[iz]), 1 / 3);
          sum += _dot(n, _sub(m, mid));
          tris.addAll([x, y, z]);
        }
      }
    }
    if (sum < 0) {
      for (var i = 0; i < tris.length; i += 3) {
        final t = tris[i + 1];
        tris[i + 1] = tris[i + 2];
        tris[i + 2] = t;
      }
    }
    return tris;
  }

  /// How many triangles it is.
  late final int triangleCount = () {
    final at = [for (final c in corners) c.at];
    return sheets.fold(0, (a, s) => a + triangles(s, at).length ~/ 3);
  }();

  /// Where every corner is on [spec]'s body, and its normal.
  /// [shape] and [tweaks]: the figure's own sliders (`ps2_reach.dart`).
  (List<V3>, List<V3>) place(
    FacetSpec spec, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final fit = RFit(f, realisticBase(sex), spec);
    final at = <V3>[];
    for (final c in corners) {
      var p = fit.place(c, ps2Shaped(c, f, cheek, shape, tweaks));
      // (However thick the legs are made, each stays on its own side.)
      if (c.leg > 0 && c.side != 0 && !c.foot && p.$1 * c.side < 0.0006) {
        p = (0.0006 * c.side, p.$2, p.$3);
      }
      at.add(p);
    }
    final nor = List<V3>.filled(at.length, (0.0, 0.0, 0.0));
    for (final s in [...sheets, ...handSheets.values.expand((l) => l)]) {
      final t = triangles(s, at);
      for (var i = 0; i < t.length; i += 3) {
        final a = s.ids[t[i]], b = s.ids[t[i + 1]], c = s.ids[t[i + 2]];
        final n = _cross(_sub(at[b], at[a]), _sub(at[c], at[a]));
        for (final v in [a, b, c]) {
          nor[v] = _add(nor[v], n);
        }
      }
    }
    return (at, [for (final n in nor) _unit(n)]);
  }

  /// The one piece a body of [spec] is: every sheet, each corner written
  /// once for each sheet it is in (its place in the picture is the
  /// sheet's).
  ///
  /// Without [hands] it has none: they are pieces of their own
  /// ([handParts]). Without [face] it has a gap where the face goes, a
  /// piece of its own too ([facePart]).
  RPart part(
    FacetSpec spec, {
    bool hands = true,
    bool face = true,
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final (at, nor) = place(spec, shape: shape, tweaks: tweaks);
    final part = RPart('body', RPage.skin, zone: 'body');
    for (final s in sheets) {
      if (!hands && s.name == 'hand') continue;
      _write(
        part,
        s,
        at,
        nor,
        keep: face || s.name != 'head' ? null : (i, j) => !_inFace(i, j),
      );
    }
    return part;
  }

  /// The part of the picture the face's own picture is of (texels of the
  /// whole one): the same texels, so the face runs into the head with no
  /// line round it.
  static const faceBox = PRect(320, 0, 128, 128, 0);

  // The head's squares that are the face: the front, chin to brow.
  static bool _inFace(int i, int j) =>
      i < 10 && j >= headCols ~/ 2 - 3 && j < headCols ~/ 2 + 3;

  /// The face, a piece of its own (`body_face`) on its own picture, as
  /// on every character: another picture put there changes the face.
  RPart facePart(
    FacetSpec spec, {
    RBodyShape shape = const RBodyShape(),
    BodyTweaks tweaks = const BodyTweaks(),
  }) {
    final (at, nor) = place(spec, shape: shape, tweaks: tweaks);
    final part = RPart('body_face', RPage.face, zone: 'face');
    _write(
      part,
      sheets.firstWhere((s) => s.name == 'head'),
      at,
      nor,
      keep: _inFace,
      box: faceBox,
    );
    return part;
  }

  /// Every hand shape on each side, each a piece of its own
  /// (`mesh_hand_<L|R>_<shape>`), in [ps2HandShapes]' order.
  List<({String side, PHandShape shape, RPart part})> handParts(
    FacetSpec spec,
  ) {
    final (at, nor) = place(spec);
    return [
      for (final side in const ['L', 'R'])
        for (final shape in ps2HandShapes)
          () {
            final part = RPart(
              'mesh_hand_${side}_${shape.name}',
              RPage.skin,
              zone: 'hand',
            );
            final all = shape.name == 'open'
                ? sheets.where((s) => s.name == 'hand')
                : handSheets[shape.name]!;
            for (final s in all) {
              if (s.twin == (side == 'R')) _write(part, s, at, nor);
            }
            return (side: side, shape: shape, part: part);
          }(),
    ];
  }

  // Only the squares [keep] says (all of them without it), on the
  // picture that is the part [box] of the whole one.
  void _write(
    RPart part,
    PSheet s,
    List<V3> at,
    List<V3> nor, {
    bool Function(int i, int j)? keep,
    PRect box = const PRect(0, 0, PAtlas.size, PAtlas.size, 0),
  }) {
    final tris = triangles(s, at);
    // (A triangle's first corner is its square's.)
    final use = [
      for (var t = 0; t < tris.length; t += 3)
        if (keep?.call(tris[t] ~/ s.cols, tris[t] % s.cols) ?? true)
          for (var k = 0; k < 3; k++) tris[t + k],
    ];
    final used = keep == null ? null : use.toSet();
    final to = <int, int>{};
    for (var i = 0; i < s.rows; i++) {
      for (var j = 0; j < s.cols; j++) {
        final c = i * s.cols + j;
        if (used != null && !used.contains(c)) continue;
        final n = s.ids[c];
        to[c] = part.add(
          at[n],
          nor[n],
          (s.rect.x +
                  s.rect.pad +
                  s.us[j] * (s.rect.w - 2 * s.rect.pad) -
                  box.x) /
              box.w,
          (s.rect.y +
                  s.rect.pad +
                  s.vs[i] * (s.rect.h - 2 * s.rect.pad) -
                  box.y) /
              box.h,
          corners[n].weight,
        );
      }
    }
    part.idx.addAll([for (final t in use) to[t]!]);
  }
}
