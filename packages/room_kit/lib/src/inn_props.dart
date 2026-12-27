/// An inn's furniture ([innObjects]), from the owner's JRPG pictures
/// (2026-12-26): a low button-quilted sofa, a single bed under a flowered
/// patchwork cover, a bedside table, a glass-front cabinet of crockery,
/// a round table under a long cloth and a three-panel folding screen;
/// with their colour slots and colourways ([innSlots],
/// [innColourways]).
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain. Every pattern (flowers, a
/// cloth's star, the screen's picture) is faces side by side, never a
/// layer. Each stands on y = 0, its footprint centred on the origin, its
/// front to +z; nothing runs through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _wood = 'np_boards', _cloth = 'ph_nylon_crinkle';
const _leather = 'ph_leather', _paint = 'ph_enamel';

typedef _Tones = ({int light, int mid, int dark});

// (The sofa's leather.)
const _Tones _hide = (light: 0xFFE08858, mid: 0xFFB85C3C, dark: 0xFF7C3434);
// (Brass: buttons, feet, knobs.)
const _Tones _brass = (light: 0xFFFFE08C, mid: 0xFFF2B43C, dark: 0xFFB8743C);
// (Furniture wood: warm, and a dark one.)
const _Tones _oak = (light: 0xFFE0A46C, mid: 0xFFB87848, dark: 0xFF784838);
const _Tones _plum = (light: 0xFF9C6070, mid: 0xFF74404C, dark: 0xFF4C2838);
// (Bed linen, crockery.)
const _Tones _linen = (light: 0xFFFFF6E4, mid: 0xFFECDCC4, dark: 0xFFB89C88);
// (The bed's cover, and its flowers.)
const _Tones _rose = (light: 0xFFF8A8A0, mid: 0xFFE0706C, dark: 0xFFA4444C);
// (The cabinet's painted panels, the screen's sky.)
const _Tones _teal = (light: 0xFF84DCCC, mid: 0xFF44B0A4, dark: 0xFF2C7078);
// (A table cloth.)
const _Tones _lilac = (light: 0xFFDCC8FC, mid: 0xFFAC90E0, dark: 0xFF7C60B4);
// (Crockery blue; the screen's hills.)
const _Tones _blue = (light: 0xFFA0CCF8, mid: 0xFF5C90DC, dark: 0xFF3C5CA0);
const _Tones _sun = (light: 0xFFFFB070, mid: 0xFFF47848, dark: 0xFFC04838);
const _glass = 0xFFC8ECF4;

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// What [make] builds, added to [k] as clear glass.
void _buildClear(ShapeKit k, void Function(NtKit n) make) {
  final own = ShapeKit();
  _build(own, make);
  for (final p in own.parts) {
    k.parts.add(ShapePart('clear', p.mesh, p.colour, p.transform));
  }
}

NtRing _r(
  double y,
  double r,
  int c,
  String? tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double square = 0,
  double turn = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  square: square,
  turn: turn,
  tex: tex,
);

/// A flat convex face through [p] (in order round it, either way),
/// seen from the side [out] points to; its texture laid flat on it.
void _face(NtKit n, List<Vector3> p, Vector3 out, int c, String? tex) {
  final flip = (p[1] - p[0]).cross(p[2] - p[0]).dot(out) < 0;
  final q = flip ? p.reversed.toList() : p;
  final ax = out.x.abs(), ay = out.y.abs(), az = out.z.abs();
  (double, double) uv(Vector3 v) => ay >= ax && ay >= az
      ? (v.x * 1.4, v.z * 1.4)
      : (ax >= az ? (v.z * 1.4, -v.y * 1.4) : (v.x * 1.4, -v.y * 1.4));
  for (var i = 1; i + 1 < q.length; i++) {
    n.tri(
      q[0],
      q[i],
      q[i + 1],
      c,
      tex: tex,
      ua: uv(q[0]),
      ub: uv(q[i]),
      uc: uv(q[i + 1]),
    );
  }
}

/// The tone of a face looking along [out]: light up, dark down.
int _shade(_Tones t, Vector3 out) {
  final y = out.y / out.length;
  return y > 0.4 ? t.light : (y < -0.4 ? t.dark : t.mid);
}

/// The outline [p] (its points (x, y), counter-clockwise) run along z
/// from [a0] to [a1] in [cuts] lengths; with [alongX] its points are
/// (z, y) and it runs along x. [ends]: its two ends closed (a convex
/// outline only) in [end] or the dark tone. Sides numbered in [skip]
/// (from point i to the next) are left out: they lie on something.
void _run(
  NtKit n,
  List<(double, double)> p,
  double a0,
  double a1,
  _Tones t,
  String? tex, {
  bool alongX = false,
  int cuts = 1,
  bool ends = true,
  int? end,
  Set<int> skip = const {},
}) {
  Vector3 at((double, double) h, double a) =>
      alongX ? Vector3(a, h.$2, h.$1) : Vector3(h.$1, h.$2, a);
  for (var i = 0; i < p.length; i++) {
    if (skip.contains(i)) continue;
    final a = p[i], b = p[(i + 1) % p.length];
    final out = at((b.$2 - a.$2, a.$1 - b.$1), 0);
    final c = _shade(t, out);
    for (var j = 0; j < cuts; j++) {
      final z0 = a0 + (a1 - a0) * j / cuts;
      final z1 = a0 + (a1 - a0) * (j + 1) / cuts;
      _face(n, [at(a, z0), at(b, z0), at(b, z1), at(a, z1)], out, c, tex);
    }
  }
  if (!ends) return;
  for (final (a, s) in [(a0, -1.0), (a1, 1.0)]) {
    _face(n, [for (final h in p) at(h, a)], at((0, 0), s), end ?? t.dark, tex);
  }
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]), cut along its
/// longest side in [cuts]; [under]: its underside too; without [ends],
/// open at the two ends of its run.
void _box(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  _Tones t,
  String? tex, {
  int cuts = 1,
  bool under = false,
  bool top = true,
  bool ends = true,
}) {
  final alongX = x1 - x0 > z1 - z0;
  final (h0, h1) = alongX ? (z0, z1) : (x0, x1);
  _run(
    n,
    [(h0, y0), (h1, y0), (h1, y1), (h0, y1)],
    alongX ? x0 : z0,
    alongX ? x1 : z1,
    t,
    tex,
    alongX: alongX,
    cuts: cuts,
    ends: ends,
    skip: {if (!under) 0, if (!top) 2},
  );
}

/// A flat upright face looking to +z at [z], from ([x0], [y0]) to
/// ([x1], [y1]).
void _front(
  NtKit n,
  double x0,
  double y0,
  double x1,
  double y1,
  double z,
  int c,
  String? tex, {
  double out = 1,
}) => _face(
  n,
  [
    Vector3(x0, y0, z),
    Vector3(x1, y0, z),
    Vector3(x1, y1, z),
    Vector3(x0, y1, z),
  ],
  Vector3(0, 0, out),
  c,
  tex,
);

/// A raised panel on a front at [z] (a door, a drawer): four slopes
/// [slope] wide up to a face [up] out.
void _panel(
  NtKit n,
  double x0,
  double y0,
  double x1,
  double y1,
  double z,
  _Tones t,
  String? tex, {
  double slope = 0.022,
  double up = 0.014,
}) {
  final o = [
    Vector3(x0, y0, z),
    Vector3(x1, y0, z),
    Vector3(x1, y1, z),
    Vector3(x0, y1, z),
  ];
  final i = [
    Vector3(x0 + slope, y0 + slope, z + up),
    Vector3(x1 - slope, y0 + slope, z + up),
    Vector3(x1 - slope, y1 - slope, z + up),
    Vector3(x0 + slope, y1 - slope, z + up),
  ];
  final c = [t.dark, t.dark, t.light, t.light];
  for (var k = 0; k < 4; k++) {
    final l = (k + 1) % 4;
    _face(n, [o[k], o[l], i[l], i[k]], Vector3(0, 0, 1), c[k], tex);
  }
  _face(n, i, Vector3(0, 0, 1), t.mid, tex);
}

/// A round knob standing on a front at ([x], [y], [z]).
void _knob(NtKit n, double x, double y, double z, double r) {
  n.bud(Vector3(x, y, z), Vector3(0, 0, 1), r, r * 0.8, 0, 5, _brass.mid);
}

// ----------------------------------------------------------------- sofa

/// Quilted leather: [cols] by [rows] padded squares, each [cw] by [ch],
/// from the corner [o] along [u] and [v], swelling [puff] out along
/// [w]; where four meet, a button sits in the dip.
void _quilt(
  NtKit n,
  Vector3 o,
  Vector3 u,
  Vector3 v,
  Vector3 w,
  int cols,
  int rows,
  double cw,
  double ch,
  double puff,
  _Tones t,
  _Tones button, {
  required int face,
  required int lower,
}) {
  Vector3 p(double a, double b, [double h = 0]) => o + u * a + v * b + w * h;
  const e = 0.05, d = 0.028;
  for (var i = 0; i < cols; i++) {
    for (var j = 0; j < rows; j++) {
      final x0 = i * cw, x1 = x0 + cw, y0 = j * ch, y1 = y0 + ch;
      // (Its corners in order; one that meets three others is cut off
      // for the button.)
      final corners = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)];
      final inner = [
        p(x0 + e, y0 + e, puff),
        p(x1 - e, y0 + e, puff),
        p(x1 - e, y1 - e, puff),
        p(x0 + e, y1 - e, puff),
      ];
      final from = <Vector3>[], to = <Vector3>[];
      for (var k = 0; k < 4; k++) {
        final (x, y) = corners[k];
        final (px, py) = corners[(k + 3) % 4];
        final (nx, ny) = corners[(k + 1) % 4];
        final met =
            x > 1e-6 &&
            x < cols * cw - 1e-6 &&
            y > 1e-6 &&
            y < rows * ch - 1e-6;
        if (met) {
          to.add(p(x + (px - x).sign * d, y + (py - y).sign * d));
          from.add(p(x + (nx - x).sign * d, y + (ny - y).sign * d));
          _face(n, [to.last, from.last, inner[k]], w, t.dark, _leather);
        } else {
          to.add(p(x, y));
          from.add(p(x, y));
        }
      }
      final shades = [lower, t.mid, t.light, t.mid];
      for (var k = 0; k < 4; k++) {
        final l = (k + 1) % 4;
        _face(n, [from[k], to[l], inner[l], inner[k]], w, shades[k], _leather);
      }
      _face(n, inner, w, face, _leather);
    }
  }
  for (var i = 1; i < cols; i++) {
    for (var j = 1; j < rows; j++) {
      final x = i * cw, y = j * ch;
      final q = [p(x + d, y), p(x, y + d), p(x - d, y), p(x, y - d)];
      final top = p(x, y, 0.016);
      for (var k = 0; k < 4; k++) {
        _face(
          n,
          [q[k], q[(k + 1) % 4], top],
          w,
          k < 2 ? button.light : button.mid,
          null,
        );
      }
    }
  }
}

/// A low quilted sofa, 2 m wide, 1 m deep and 0.81 m tall: a deep seat
/// and a leaning back in padded squares with brass buttons, two padded
/// arms piped at the front, on four short feet.
void _sofa(ShapeKit k) => _build(k, (n) {
  const t = _hide, g = _brass;
  const half = 0.82, cell = half * 2 / 5, foot = 0.09, seat = 0.4;
  // (The seat's front and the back's roll, between the arms.)
  const front = [(0.47, foot), (0.47, 0.34), (0.42, seat)];
  const back = [
    (-0.2, seat),
    (-0.31, 0.76),
    (-0.35, 0.81),
    (-0.43, 0.81),
    (-0.48, 0.74),
    (-0.48, foot),
  ];
  void bar((double, double) a, (double, double) b, int c, int cuts) {
    for (var i = 0; i < cuts; i++) {
      final x0 = -half + 2 * half * i / cuts;
      final x1 = -half + 2 * half * (i + 1) / cuts;
      _face(
        n,
        [
          Vector3(x0, a.$2, a.$1),
          Vector3(x1, a.$2, a.$1),
          Vector3(x1, b.$2, b.$1),
          Vector3(x0, b.$2, b.$1),
        ],
        Vector3(0, a.$1 - b.$1, b.$2 - a.$2),
        c,
        _leather,
      );
    }
  }

  bar(front[0], front[1], t.mid, 5);
  bar(front[1], front[2], t.light, 5);
  bar(back[1], back[2], t.light, 3);
  bar(back[2], back[3], t.light, 3);
  bar(back[3], back[4], t.mid, 3);
  bar(back[4], back[5], t.dark, 4);
  for (final s in const [-1.0, 1.0]) {
    _face(
      n,
      [for (final (z, y) in back.take(5)) Vector3(s * half, y, z)],
      Vector3(s, 0, 0),
      t.dark,
      _leather,
    );
  }
  _face(
    n,
    [
      for (final (x, z) in const [
        (-1.0, -0.48),
        (1.0, -0.48),
        (1.0, 0.47),
        (-1.0, 0.47),
      ])
        Vector3(x * half, foot, z),
    ],
    Vector3(0, -1, 0),
    t.dark,
    null,
  );
  _quilt(
    n,
    Vector3(-half, seat, 0.42),
    Vector3(1, 0, 0),
    Vector3(0, 0, -1),
    Vector3(0, 1, 0),
    5,
    2,
    cell,
    0.31,
    0.035,
    t,
    g,
    face: t.light,
    lower: t.mid,
  );
  final lean = Vector3(0, 0.36, -0.11);
  final up = lean.normalized();
  _quilt(
    n,
    Vector3(-half, seat, -0.2),
    Vector3(1, 0, 0),
    up,
    Vector3(0, -up.z, up.y),
    5,
    2,
    cell,
    lean.length / 2,
    0.035,
    t,
    g,
    face: t.mid,
    lower: t.dark,
  );
  // (The arms: a rounded outline run front to back; its front end piped
  // round a plain middle.)
  for (final s in const [-1.0, 1.0]) {
    final arm = [
      (s * half, foot),
      (s * 0.99, foot),
      (s * 0.99, 0.48),
      (s * 0.95, 0.56),
      (s * 0.86, 0.56),
      (s * half, 0.5),
    ];
    final line = s > 0 ? arm : arm.reversed.toList();
    _run(n, line, -0.49, 0.49, t, _leather, cuts: 2, ends: false);
    _face(
      n,
      [for (final (x, y) in line) Vector3(x, y, -0.49)],
      Vector3(0, 0, -1),
      t.dark,
      _leather,
    );
    const cx = 0.905, cy = 0.33;
    Vector3 at((double, double) h) => Vector3(h.$1, h.$2, 0.49);
    Vector3 inn((double, double) h) =>
        Vector3(s * cx + (h.$1 - s * cx) * 0.74, cy + (h.$2 - cy) * 0.91, 0.49);
    for (var i = 0; i < line.length; i++) {
      final a = line[i], b = line[(i + 1) % line.length];
      _face(n, [at(a), at(b), inn(b), inn(a)], Vector3(0, 0, 1), g.mid, null);
    }
    _face(n, [for (final h in line) inn(h)], Vector3(0, 0, 1), t.mid, _leather);
    for (final z in const [-0.4, 0.4]) {
      n.skin([
        _r(0, 0.028, g.dark, null, cx: s * 0.9, cz: z),
        _r(foot, 0.045, g.dark, null, cx: s * 0.9, cz: z),
      ], 4);
    }
  }
});

// ------------------------------------------------------------------ bed

/// A square of the cover from ([x], [z]), [s] across at height [y], with
/// a four-petalled flower in it.
void _flower(NtKit n, double x, double y, double z, double s) {
  const g = _rose, p = _linen;
  final cx = x + s / 2, cz = z + s / 2, h = s / 2;
  Vector3 at(double deg, double r) {
    final a = deg * math.pi / 180;
    return Vector3(cx + math.cos(a) * r, y, cz + math.sin(a) * r);
  }

  final up = Vector3(0, 1, 0);
  Vector3 eye(int i) => at(i * 90, s * 0.11);
  _face(n, [for (var i = 0; i < 4; i++) eye(i)], up, _brass.mid, null);
  for (var i = 0; i < 4; i++) {
    final d = i * 90.0;
    final a = at(d + 17, s * 0.42), b = at(d + 73, s * 0.42);
    final before = at(d - 17, s * 0.42);
    final corner = at(d + 45, h * math.sqrt2);
    final last = at(d - 45, h * math.sqrt2);
    // (A petal, the ground beyond it, the ground beside it.)
    _face(
      n,
      [eye(i), a, b, eye(i + 1)],
      up,
      i.isEven ? p.light : p.mid,
      _cloth,
    );
    _face(n, [a, corner, b], up, g.dark, _cloth);
    _face(n, [last, corner, a], up, g.dark, _cloth);
    _face(n, [last, a, before], up, g.dark, _cloth);
    _face(n, [before, a, eye(i)], up, g.dark, _cloth);
  }
}

/// A bed's end board between its posts, [z0] to [z1], from [low] up to
/// [side] at its ends and [mid] in the middle: a light rail along the
/// top, boards below it.
void _endBoard(
  NtKit n,
  double z0,
  double z1,
  double low,
  double side,
  double mid,
) {
  const t = _oak, half = 0.42, rail = 0.075;
  final xs = [-half, -0.17, 0.17, half], ys = [side, mid, mid, side];
  for (var i = 0; i < 3; i++) {
    final a = xs[i], b = xs[i + 1], ya = ys[i], yb = ys[i + 1];
    for (final (z, s) in [(z1, 1.0), (z0, -1.0)]) {
      final o = Vector3(0, 0, s);
      _face(
        n,
        [
          Vector3(a, ya - rail, z),
          Vector3(b, yb - rail, z),
          Vector3(b, yb, z),
          Vector3(a, ya, z),
        ],
        o,
        t.mid,
        _wood,
      );
      _face(
        n,
        [
          Vector3(a, low, z),
          Vector3(b, low, z),
          Vector3(b, yb - rail, z),
          Vector3(a, ya - rail, z),
        ],
        o,
        i == 1 ? _plum.mid : _plum.dark,
        _wood,
      );
    }
    _face(
      n,
      [
        Vector3(a, ya, z0),
        Vector3(b, yb, z0),
        Vector3(b, yb, z1),
        Vector3(a, ya, z1),
      ],
      Vector3(0, 1, 0),
      t.light,
      _wood,
    );
  }
}

/// An inn's single bed, 1 m wide and 2 m long: arched head and foot
/// boards between posts with round knobs, a plump pillow, the sheet
/// turned down over a patchwork cover of flowers that hangs over the
/// sides.
void _bed(ShapeKit k) => _build(k, (n) {
  const t = _oak, c = _rose, l = _linen;
  const s = 0.3, side = 0.45, hang = 0.485, top = 0.54, hem = 0.24;
  // (The frame under it all.)
  for (final x in const [-1.0, 1.0]) {
    for (final z0 in const [-0.91, 0.0]) {
      _face(
        n,
        [
          Vector3(x * 0.44, 0.15, z0),
          Vector3(x * 0.44, 0.15, z0 + 0.91),
          Vector3(x * 0.44, 0.31, z0 + 0.91),
          Vector3(x * 0.44, 0.31, z0),
        ],
        Vector3(x, 0, 0),
        t.mid,
        _wood,
      );
    }
  }
  _face(
    n,
    [
      Vector3(-0.44, 0.15, -0.91),
      Vector3(0.44, 0.15, -0.91),
      Vector3(0.44, 0.15, 0.91),
      Vector3(-0.44, 0.15, 0.91),
    ],
    Vector3(0, -1, 0),
    t.dark,
    null,
  );
  _endBoard(n, -0.97, -0.925, 0.13, 0.82, 0.96);
  _endBoard(n, 0.925, 0.97, 0.13, 0.55, 0.66);
  for (final x in const [-0.455, 0.455]) {
    for (final (z, h, cuts) in const [(-0.9475, 0.9, 2), (0.9475, 0.64, 1)]) {
      for (var j = 0; j < cuts; j++) {
        _box(
          n,
          x - 0.035,
          h * j / cuts,
          z - 0.035,
          x + 0.035,
          h * (j + 1) / cuts,
          z + 0.035,
          t,
          _wood,
          top: j == cuts - 1,
        );
      }
      n.bud(
        Vector3(x, h + 0.035, z),
        Vector3(0, 1, 0),
        0.042,
        0.04,
        0.035,
        5,
        _brass.mid,
        under: _brass.dark,
      );
    }
  }
  // (The cover: three squares across and four along, flowers and plain
  // in turn, a plain strip at the foot.)
  for (var j = 0; j < 4; j++) {
    for (var i = 0; i < 3; i++) {
      final x = -side + i * s, z = -0.36 + j * s;
      if ((i + j).isEven) {
        _flower(n, x, top, z, s);
      } else {
        _face(
          n,
          [
            Vector3(x, top, z),
            Vector3(x + s, top, z),
            Vector3(x + s, top, z + s),
            Vector3(x, top, z + s),
          ],
          Vector3(0, 1, 0),
          c.mid,
          _cloth,
        );
      }
    }
  }
  _face(
    n,
    [
      Vector3(-side, top, 0.84),
      Vector3(side, top, 0.84),
      Vector3(side, top, 0.9),
      Vector3(-side, top, 0.9),
    ],
    Vector3(0, 1, 0),
    c.mid,
    _cloth,
  );
  _front(n, -0.44, 0.31, 0.44, top, 0.9, c.dark, _cloth);
  // (Its sides: a rounded edge, then folds down to the hem, a border
  // along it.)
  for (final x in const [-1.0, 1.0]) {
    Vector3 p(double a, double y, double z) => Vector3(x * a, y, z);
    final o = Vector3(x, 0, 0);
    const zs = [-0.36, -0.06, 0.24, 0.54, 0.9];
    for (var j = 0; j < 4; j++) {
      final a = zs[j], b = zs[j + 1];
      _face(
        n,
        [
          p(side, top, a),
          p(side, top, b),
          p(hang, top - 0.04, b),
          p(hang, top - 0.04, a),
        ],
        Vector3(x, 1, 0),
        c.light,
        _cloth,
      );
      _face(
        n,
        [
          p(hang, hem + 0.06, a),
          p(hang, hem + 0.06, b),
          p(hang, top - 0.04, b),
          p(hang, top - 0.04, a),
        ],
        o,
        j.isEven ? c.mid : c.dark,
        _cloth,
      );
    }
    for (final (a, b) in const [(-0.36, 0.24), (0.24, 0.9)]) {
      _face(
        n,
        [
          p(hang, hem, a),
          p(hang, hem, b),
          p(hang, hem + 0.06, b),
          p(hang, hem + 0.06, a),
        ],
        o,
        l.mid,
        _cloth,
      );
    }
    _face(
      n,
      [
        p(0.44, hem, -0.52),
        p(hang, hem, -0.52),
        p(hang, hem, 0.9),
        p(0.44, hem, 0.9),
      ],
      Vector3(0, -1, 0),
      c.dark,
      null,
    );
    _face(
      n,
      [
        p(0.44, hem, 0.9),
        p(hang, hem, 0.9),
        p(hang, top - 0.04, 0.9),
        p(side, top, 0.9),
        p(0.44, top, 0.9),
      ],
      Vector3(0, 0, 1),
      c.dark,
      _cloth,
    );
  }
  // (The sheet's turned-down band, a finger thicker than the cover.)
  const fold = [
    (-hang, hem),
    (hang, hem),
    (hang, top - 0.02),
    (side, top + 0.02),
    (-side, top + 0.02),
    (-hang, top - 0.02),
  ];
  _run(n, fold, -0.52, -0.36, l, _cloth, ends: false, skip: const {0});
  // (Only its rim shows: over the cover in front, round the mattress
  // behind.)
  void rim(List<(double, double)> p, double z, double out) => _face(
    n,
    [for (final (x, y) in p) Vector3(x, y, z)],
    Vector3(0, 0, out),
    out > 0 ? l.mid : l.dark,
    _cloth,
  );
  rim(
    const [(-side, top), (side, top), (side, top + 0.02), (-side, top + 0.02)],
    -0.36,
    1,
  );
  rim(
    const [
      (-0.44, 0.51),
      (0.44, 0.51),
      (0.44, top + 0.02),
      (-0.44, top + 0.02),
    ],
    -0.52,
    -1,
  );
  for (final x in const [-1.0, 1.0]) {
    rim(
      [
        (x * side, top),
        (x * hang, top - 0.04),
        (x * hang, top - 0.02),
        (x * side, top + 0.02),
      ],
      -0.36,
      1,
    );
    rim(
      [
        (x * 0.44, hem),
        (x * hang, hem),
        (x * hang, top - 0.02),
        (x * side, top + 0.02),
        (x * 0.44, top + 0.02),
      ],
      -0.52,
      -1,
    );
  }
  // (The mattress in its sheet behind it, and the pillow.)
  _run(
    n,
    const [
      (-0.44, 0.31),
      (0.44, 0.31),
      (0.44, 0.49),
      (0.41, 0.51),
      (-0.41, 0.51),
      (-0.44, 0.49),
    ],
    -0.91,
    -0.52,
    l,
    _cloth,
    ends: false,
    skip: const {0},
  );
  n.skin(
    [
      _r(0.512, 0.29, l.dark, _cloth, rz: 0.13, cz: -0.725, square: 0.85),
      _r(0.57, 0.36, l.mid, _cloth, rz: 0.18, cz: -0.725, square: 0.85),
      _r(0.625, 0.28, l.light, _cloth, rz: 0.12, cz: -0.725, square: 0.7),
    ],
    8,
    apex: 0.65,
  );
});

// -------------------------------------------------------- bedside table

/// A bedside table, 0.48 m wide and 0.52 m tall: two raised drawers with
/// brass knobs in a cabinet on four splayed legs, a thick top with
/// sloped edges.
void _bedside(ShapeKit k) => _build(k, (n) {
  const t = _oak, p = _teal, g = _plum;
  const w = 0.215, z0 = -0.21, z1 = 0.2, low = 0.16, high = 0.475;
  for (final x in const [-1.0, 1.0]) {
    for (final z in const [-1.0, 1.0]) {
      n.skin([
        _r(0, 0.018, _brass.mid, null, cx: x * 0.205, cz: z * 0.195),
        _r(0.035, 0.022, g.mid, _wood, cx: x * 0.198, cz: z * 0.188),
        _r(low, 0.036, g.mid, _wood, cx: x * 0.165, cz: z * 0.155),
      ], 5);
    }
  }
  // (The cabinet's sides, back and underside.)
  for (final x in const [-1.0, 1.0]) {
    _face(
      n,
      [
        Vector3(x * w, low, z0),
        Vector3(x * w, low, z1),
        Vector3(x * w, high, z1),
        Vector3(x * w, high, z0),
      ],
      Vector3(x, 0, 0),
      t.mid,
      _wood,
    );
  }
  _front(n, -w, low, w, high, z0, t.dark, _wood, out: -1);
  _face(
    n,
    [
      Vector3(-w, low, z0),
      Vector3(w, low, z0),
      Vector3(w, low, z1),
      Vector3(-w, low, z1),
    ],
    Vector3(0, -1, 0),
    t.dark,
    _wood,
  );
  // (Its front: a frame, the two drawers standing out of it.)
  const e = 0.025, m0 = 0.305, m1 = 0.325;
  _front(n, -w, low, -w + e, high, z1, t.light, _wood);
  _front(n, w - e, low, w, high, z1, t.light, _wood);
  _front(n, -w + e, low, w - e, low + e, z1, t.light, _wood);
  _front(n, -w + e, m0, w - e, m1, z1, t.dark, _wood);
  _front(n, -w + e, high - e, w - e, high, z1, t.dark, _wood);
  for (final (a, b) in const [(low + e, m0), (m1, high - e)]) {
    _panel(n, -w + e, a, w - e, b, z1, p, _paint, slope: 0.018, up: 0.016);
    _knob(n, 0, (a + b) / 2, z1 + 0.016, 0.02);
  }
  // (The top.)
  n.skin(
    [
      _r(high, 0.225, g.dark, _wood, rz: 0.22, square: 1.3333, turn: 0.5),
      _r(high + 0.02, 0.24, g.mid, _wood, rz: 0.235, square: 1.3333, turn: 0.5),
      _r(0.52, 0.225, g.light, _wood, rz: 0.22, square: 1.3333, turn: 0.5),
    ],
    4,
    apex: 0.52,
  );
  _face(
    n,
    [
      Vector3(-0.225, high, -0.22),
      Vector3(0.225, high, -0.22),
      Vector3(0.225, high, 0.22),
      Vector3(-0.225, high, 0.22),
    ],
    Vector3(0, -1, 0),
    g.dark,
    null,
  );
});

// -------------------------------------------------------------- cabinet

/// A plate standing on its edge at ([x], [y]), leaning back on [z]: a
/// coloured rim round a pale middle.
void _plate(NtKit n, double x, double y, double z, double r, _Tones rim) {
  Vector3 p(double f, int j, double out) {
    final a = (j + 0.5) * math.pi / 3;
    final h = r * math.cos(math.pi / 6) + math.cos(a) * r * f;
    return Vector3(x + math.sin(a) * r * f, y + h, z + 0.05 - h * 0.16 + out);
  }

  final out = Vector3(0, 0.16, 1);
  for (var j = 0; j < 6; j++) {
    _face(
      n,
      [p(1, j, 0.012), p(1, j + 1, 0.012), p(0.6, j + 1, 0), p(0.6, j, 0)],
      out,
      j > 1 && j < 5 ? rim.light : rim.mid,
      null,
    );
  }
  _face(n, [for (var j = 0; j < 6; j++) p(0.6, j, 0)], out, _linen.light, null);
}

/// A cup or a pot: straight up from [r] to [rim], an open dark top.
void _cup(
  NtKit n,
  double x,
  double y,
  double z,
  double r,
  double rim,
  double h,
  _Tones t,
) {
  n.skin(
    [
      _r(y, r, t.mid, null, cx: x, cz: z),
      _r(y + h, rim, t.dark, null, cx: x, cz: z),
    ],
    5,
    apex: y + h - 0.01,
  );
}

/// A glass-front cabinet, 1.5 m wide, 0.5 m deep and 2 m tall: a
/// cupboard with two painted doors and two drawers, a worktop, and set
/// back on it three shelves of plates, cups and pots behind two glazed
/// doors, under an arched crown.
void _cabinet(ShapeKit k) {
  const t = _oak, p = _teal, g = _plum;
  const w = 0.7, z0 = -0.24, z1 = 0.2, u1 = 0.06;
  const low = 0.08, desk = 0.82, top = 0.86, head = 1.82;
  const shelf = [top, 1.2, 1.52], thick = 0.03;
  // (The glazed doors' bars: up at the sides and either side of the
  // middle, across level with the shelves.)
  const bars = [(-w, -0.63), (-0.045, 0.0), (0.0, 0.045), (0.63, w)];
  const rows = [
    (top, top + 0.05),
    (1.2 - thick - 0.005, 1.2 + 0.005),
    (1.52 - thick - 0.005, 1.52 + 0.005),
    (head - 0.05, head),
  ];
  _build(k, (n) {
    // (The plinth and the cupboard.)
    _box(
      n,
      -w + 0.03,
      0,
      z0,
      w - 0.03,
      low,
      z1 - 0.03,
      g,
      _wood,
      cuts: 2,
      top: false,
    );
    for (final x in const [-1.0, 1.0]) {
      _face(
        n,
        [
          Vector3(x * w, low, z0),
          Vector3(x * w, low, z1),
          Vector3(x * w, desk, z1),
          Vector3(x * w, desk, z0),
        ],
        Vector3(x, 0, 0),
        t.dark,
        _wood,
      );
    }
    for (var i = 0; i < 3; i++) {
      final a = -w + i * w * 2 / 3;
      _front(n, a, low, a + w * 2 / 3, desk, z0, t.dark, _wood, out: -1);
    }
    _front(n, -w, low, -0.65, desk, z1, t.light, _wood);
    _front(n, -0.025, low, 0.025, desk, z1, t.light, _wood);
    _front(n, 0.65, low, w, desk, z1, t.light, _wood);
    for (final s in const [-1.0, 1.0]) {
      final a = s < 0 ? -0.65 : 0.025, b = s < 0 ? -0.025 : 0.65;
      _front(n, a, low, b, 0.13, z1, t.mid, _wood);
      _front(n, a, 0.58, b, 0.62, z1, t.mid, _wood);
      _front(n, a, 0.78, b, desk, z1, t.mid, _wood);
      _panel(n, a, 0.13, b, 0.58, z1, p, _paint, slope: 0.045, up: 0.018);
      _panel(n, a, 0.62, b, 0.78, z1, p, _paint, slope: 0.025, up: 0.018);
      _knob(n, s * 0.1, 0.38, z1 + 0.018, 0.02);
      _knob(n, s * 0.3375, 0.7, z1 + 0.018, 0.02);
    }
    _box(
      n,
      -0.735,
      desk,
      z0,
      0.735,
      top,
      0.235,
      g,
      _wood,
      cuts: 2,
      under: true,
    );
    // (The upper case: its sides out and in, its back out and in.)
    for (final x in const [-1.0, 1.0]) {
      for (final (y0, y1) in const [(top, 1.34), (1.34, head)]) {
        for (final (a, o) in [(w, x), (0.66, -x)]) {
          _face(
            n,
            [
              Vector3(x * a, y0, a == w ? z0 : z0 + 0.03),
              Vector3(x * a, y0, u1),
              Vector3(x * a, y1, u1),
              Vector3(x * a, y1, a == w ? z0 : z0 + 0.03),
            ],
            Vector3(o, 0, 0),
            a == w ? t.dark : t.mid,
            _wood,
          );
        }
      }
    }
    for (var i = 0; i < 2; i++) {
      final a = -w + i * w, b = a + w;
      _front(n, a, top, b, head, z0, t.dark, _wood, out: -1);
      final c = -0.66 + i * 0.66;
      for (var j = 0; j < 3; j++) {
        _front(
          n,
          c,
          shelf[j],
          c + 0.66,
          j == 2 ? head : shelf[j + 1] - thick,
          z0 + 0.03,
          p.dark,
          _paint,
        );
      }
      for (final y in const [1.2, 1.52]) {
        _face(
          n,
          [
            Vector3(c, y, z0 + 0.03),
            Vector3(c + 0.66, y, z0 + 0.03),
            Vector3(c + 0.66, y, u1 - 0.03),
            Vector3(c, y, u1 - 0.03),
          ],
          Vector3(0, 1, 0),
          t.light,
          _wood,
        );
        _front(n, c, y - thick, c + 0.66, y, u1 - 0.03, t.mid, _wood);
      }
    }
    // (The doors' bars, side by side in one plane with the glass.)
    for (final (i, (a, b)) in bars.indexed) {
      for (final (y0, y1) in const [(top, 1.34), (1.34, head)]) {
        _front(n, a, y0, b, y1, u1, i.isEven ? t.light : t.mid, _wood);
      }
    }
    for (final (a, b) in const [(-0.63, -0.045), (0.045, 0.63)]) {
      for (final (y0, y1) in rows) {
        _front(n, a, y0, b, y1, u1, t.light, _wood);
      }
    }
    for (final x in const [-0.0225, 0.0225]) {
      _knob(n, x, 1.3, u1, 0.016);
    }
    // (The crown: a moulding, then an arched board.)
    _run(
      n,
      const [
        (z0, head),
        (u1, head),
        (u1 + 0.05, head + 0.05),
        (u1 + 0.05, head + 0.07),
        (z0, head + 0.07),
      ],
      -0.735,
      0.735,
      g,
      _wood,
      alongX: true,
      cuts: 2,
    );
    const arch = [
      (-0.6, 1.89),
      (0.6, 1.89),
      (0.5, 1.93),
      (0.2, 2.0),
      (-0.2, 2.0),
      (-0.5, 1.93),
    ];
    _run(n, arch, 0.02, 0.07, t, _wood, skip: const {0}, end: t.mid);
    // (The crockery.)
    final zb = z0 + 0.035, zc = -0.08;
    _plate(n, -0.48, shelf[1], zb, 0.115, _blue);
    _plate(n, -0.2, shelf[1], zb, 0.115, _blue);
    _plate(n, 0.2, shelf[2], zb, 0.105, _blue);
    _plate(n, 0.48, shelf[2], zb, 0.105, _blue);
    _cup(n, 0.2, shelf[1], zc, 0.04, 0.06, 0.11, _linen);
    _cup(n, 0.36, shelf[1], zc, 0.04, 0.06, 0.11, _blue);
    _cup(n, 0.52, shelf[1], zc, 0.04, 0.06, 0.11, _linen);
    _cup(n, -0.48, shelf[2], zc, 0.05, 0.08, 0.17, _blue);
    _cup(n, -0.24, shelf[2], zc, 0.07, 0.09, 0.09, _linen);
    _cup(n, -0.44, shelf[0], zc, 0.09, 0.12, 0.13, _linen);
    _cup(n, 0.2, shelf[0], zc, 0.07, 0.05, 0.22, _blue);
    _cup(n, 0.45, shelf[0], zc, 0.08, 0.11, 0.12, _blue);
  });
  _buildClear(k, (n) {
    for (final (a, b) in const [(-0.63, -0.045), (0.045, 0.63)]) {
      for (var j = 0; j < 3; j++) {
        _front(n, a, rows[j].$2, b, rows[j + 1].$1, u1, _glass, null);
      }
    }
  });
}

// ---------------------------------------------------------- cloth table

/// A round table, 1 m across and 0.74 m tall, under a cloth that hangs
/// in folds almost to the floor: a star worked into its top, a border
/// round the hem, four carved feet peeping out below.
void _clothTable(ShapeKit k) => _build(k, (n) {
  const t = _lilac, a = _sun, g = _oak;
  const folds = 10, sides = folds * 2, y = 0.74;
  // (The rings of the hanging cloth: height, radius, how deep a fold.)
  const rings = [
    (y - 0.025, 0.43, 0.0),
    (0.52, 0.442, 0.012),
    (0.2, 0.458, 0.028),
    (0.13, 0.46, 0.032),
  ];
  Vector3 at(double r, double h, int j) {
    final f = j * 2 * math.pi / sides;
    return Vector3(math.sin(f) * r, h, math.cos(f) * r);
  }

  Vector3 p(int i, int j) {
    final (h, r, d) = rings[i];
    final peak = j.isEven;
    return at(r + (peak ? d : -d), i == 3 ? h + (peak ? -0.02 : 0.02) : h, j);
  }

  final up = Vector3(0, 1, 0);
  for (var j = 0; j < sides; j++) {
    final mid = (at(1, 0, j) + at(1, 0, j + 1)) * 0.5;
    for (var i = 0; i < 3; i++) {
      final hem = i == 2;
      final c = hem ? a : t;
      _face(
        n,
        [p(i, j), p(i, j + 1), p(i + 1, j + 1), p(i + 1, j)],
        mid,
        j.isEven ? c.dark : c.mid,
        _cloth,
      );
    }
    // (The rounded edge, then the top: plain, the star's points, its
    // heart.)
    _face(
      n,
      [p(0, j), p(0, j + 1), at(0.4, y, j + 1), at(0.4, y, j)],
      mid + up,
      t.light,
      _cloth,
    );
    final tip = j.isEven ? j : j + 1, dip = j.isEven ? j + 1 : j;
    _face(
      n,
      [at(0.4, y, j), at(0.4, y, j + 1), at(0.33, y, tip)],
      up,
      t.mid,
      _cloth,
    );
    _face(
      n,
      [at(0.4, y, dip), at(0.33, y, tip), at(0.19, y, dip)],
      up,
      t.mid,
      _cloth,
    );
    _face(
      n,
      [Vector3(0, y, 0), at(0.33, y, tip), at(0.19, y, dip)],
      up,
      j.isEven ? a.light : a.mid,
      _cloth,
    );
  }
  // (The feet: a post under the cloth, four toes from it.)
  _box(n, -0.05, 0.1, -0.05, 0.05, 0.4, 0.05, g, _wood);
  for (var i = 0; i < 4; i++) {
    final q = Quaternion.axisAngle(up, (i + 0.5) * math.pi / 2);
    Vector3 v(double x, double h, double z) => q.rotated(Vector3(x, h, z));
    const line = [(0.08, 0.0), (0.4, 0.0), (0.42, 0.04), (0.08, 0.1)];
    for (var e = 1; e < 4; e++) {
      final (za, ya) = line[e];
      final (zb, yb) = line[(e + 1) % 4];
      final out = q.rotated(Vector3(0, za - zb, yb - ya));
      _face(
        n,
        [
          v(-0.035, ya, za),
          v(0.035, ya, za),
          v(0.035, yb, zb),
          v(-0.035, yb, zb),
        ],
        out,
        _shade(g, out),
        _wood,
      );
    }
    for (final s in const [-1.0, 1.0]) {
      _face(
        n,
        [for (final (z, h) in line) v(s * 0.035, h, z)],
        q.rotated(Vector3(s, 0, 0)),
        g.dark,
        _wood,
      );
    }
  }
});

// --------------------------------------------------------------- screen

/// A folding screen, 1.45 m wide zig-zagged and 1.7 m tall: three
/// leaves in dark frames on short feet, and across all three one
/// picture, a big sun going down behind hills and a lake.
void _screen(ShapeKit k) => _build(k, (n) {
  const f = _plum, sky = _teal, hill = _blue, sun = _sun;
  const thick = 0.016, stile = 0.045, foot = 0.1, rail = 0.05;
  const joints = [(-0.735, -0.13), (-0.25, 0.13), (0.25, -0.13), (0.735, 0.13)];
  for (var i = 0; i < 3; i++) {
    final (x0, z0) = joints[i];
    final (x1, z1) = joints[i + 1];
    final a = Vector3(x0, 0, z0), b = Vector3(x1, 0, z1);
    final along = (b - a).normalized();
    final o = along.cross(Vector3(0, 1, 0));
    final face = o.z > 0 ? o : -o;
    final mid = (a + b) * 0.5, half = (b - a).length / 2 - 0.0145;
    final wide = half - stile;
    Vector3 p(double u, double y, double s) =>
        mid + along * u + face * (s * thick) + Vector3(0, y, 0);
    double top(double u) => 1.7 - 0.1 * (u / half) * (u / half);

    void quad(
      double u0,
      double u1,
      (double, double) low,
      (double, double) high,
      double s,
      int c,
      String? tex,
    ) => _face(
      n,
      [
        p(u0, low.$1, s),
        p(u1, low.$2, s),
        p(u1, high.$2, s),
        p(u0, high.$1, s),
      ],
      face * s,
      c,
      tex,
    );

    // (The frame, both sides: two uprights, a rail at the foot, an
    // arched one at the head in four lengths.)
    const us = 4;
    double at(int j) => -wide + 2 * wide * j / us;
    double lip(int j) => top(at(j)) - rail;
    for (final s in const [1.0, -1.0]) {
      for (final e in const [-1.0, 1.0]) {
        final u0 = e < 0 ? -half : wide, u1 = e < 0 ? -wide : half;
        const cut = [0.0, 0.55, 1.1];
        for (var j = 0; j < 3; j++) {
          final y0 = cut[j];
          quad(
            u0,
            u1,
            (y0, y0),
            j == 2 ? (top(u0), top(u1)) : (cut[j + 1], cut[j + 1]),
            s,
            s > 0 ? f.mid : f.dark,
            _wood,
          );
        }
      }
      quad(
        -wide,
        wide,
        (foot, foot),
        (foot + rail, foot + rail),
        s,
        f.mid,
        _wood,
      );
      for (var j = 0; j < us; j++) {
        quad(
          at(j),
          at(j + 1),
          (lip(j), lip(j + 1)),
          (top(at(j)), top(at(j + 1))),
          s,
          f.light,
          _wood,
        );
      }
    }
    // (Its edges: outer sides, the arched top, the rail's underside and
    // the feet's inner sides.)
    void edge(double u0, double y0, double u1, double y1, Vector3 out, int c) =>
        _face(
          n,
          [p(u0, y0, -1), p(u0, y0, 1), p(u1, y1, 1), p(u1, y1, -1)],
          out,
          c,
          _wood,
        );
    for (final e in const [-1.0, 1.0]) {
      final h = top(half);
      for (var j = 0; j < 3; j++) {
        edge(e * half, h * j / 3, e * half, h * (j + 1) / 3, along * e, f.dark);
      }
      edge(e * wide, 0, e * wide, foot, along * -e, f.dark);
      edge(e * half, h, e * wide, top(wide), Vector3(0, 1, 0), f.light);
    }
    for (var j = 0; j < us; j++) {
      edge(
        at(j),
        top(at(j)),
        at(j + 1),
        top(at(j + 1)),
        Vector3(0, 1, 0),
        f.light,
      );
    }
    edge(-wide, foot, wide, foot, Vector3(0, -1, 0), f.dark);

    // (The picture: bands between lines across the leaf, each line a
    // height at its five points.)
    const low = foot + rail;
    final lines = <(List<double>, int)>[
      ([for (var j = 0; j <= us; j++) low], sky.dark),
      (
        const [
          [0.34, 0.36, 0.33, 0.29, 0.3],
          [0.3, 0.27, 0.25, 0.27, 0.3],
          [0.3, 0.29, 0.33, 0.37, 0.35],
        ][i],
        hill.dark,
      ),
      (
        const [
          [0.72, 0.8, 0.74, 0.6, 0.52],
          [0.52, 0.45, 0.42, 0.46, 0.55],
          [0.55, 0.66, 0.78, 0.82, 0.7],
        ][i],
        hill.mid,
      ),
      (
        const [
          [0.92, 1.0, 1.08, 0.92, 0.78],
          [0.78, 0.68, 0.62, 0.68, 0.8],
          [0.8, 0.98, 1.12, 1.02, 0.96],
        ][i],
        sky.light,
      ),
      if (i != 1)
        (
          const <List<double>>[
            [1.3, 1.34, 1.32, 1.36, 1.34],
            [],
            [1.34, 1.36, 1.3, 1.33, 1.3],
          ][i],
          sky.mid,
        ),
      ([for (var j = 0; j <= us; j++) lip(j)], 0),
    ];
    for (var m = 0; m + 1 < lines.length; m++) {
      if (i == 1 && m == 3) continue;
      final (lo, c) = lines[m];
      final hi = lines[m + 1].$1;
      for (var j = 0; j < us; j++) {
        quad(
          at(j),
          at(j + 1),
          (lo[j], lo[j + 1]),
          (hi[j], hi[j + 1]),
          1,
          c,
          _cloth,
        );
      }
    }
    // (The middle leaf's sky: the sun half down behind the hills, two
    // bands of glow round it, the sky beyond.)
    if (i == 1) {
      final ground = lines[3].$1;
      const deg = [0.0, 45.0, 90.0, 135.0, 180.0];
      Vector3 ray(double d, double r) {
        final e = d * math.pi / 180;
        return p(-math.cos(e) * r, 0.7 + 0.02 + math.sin(e) * r * 1.5, 1);
      }

      final edgeOf = [for (var j = 0; j <= us; j++) p(at(j), ground[j], 1)];
      final rim = [
        p(-wide, 1.14, 1),
        p(-wide, lip(0), 1),
        p(0, lip(2), 1),
        p(wide, lip(4), 1),
        p(wide, 1.14, 1),
      ];
      // (Heart of the sun down to the hills' line.)
      final sunRim = [
        edgeOf[1],
        for (final d in deg.skip(1).take(3)) ray(d, 0.15),
        edgeOf[3],
      ];
      final glow = [
        edgeOf[0],
        for (final d in deg.skip(1).take(3)) ray(d, 0.225),
        edgeOf[4],
      ];
      for (var j = 0; j < 4; j++) {
        _face(n, [edgeOf[2], sunRim[j], sunRim[j + 1]], face, sun.mid, _cloth);
        _face(
          n,
          [sunRim[j], glow[j], glow[j + 1], sunRim[j + 1]],
          face,
          sun.light,
          _cloth,
        );
      }
      _face(n, [glow[0], rim[0], glow[1]], face, sky.light, _cloth);
      _face(n, [glow[1], rim[0], rim[1]], face, sky.mid, _cloth);
      _face(n, [glow[1], rim[1], rim[2], glow[2]], face, sky.mid, _cloth);
      _face(n, [glow[2], rim[2], rim[3], glow[3]], face, sky.mid, _cloth);
      _face(n, [glow[3], rim[3], rim[4]], face, sky.mid, _cloth);
      _face(n, [glow[4], glow[3], rim[4]], face, sky.light, _cloth);
    }
    // (The back: plain cloth, darker below.)
    for (var j = 0; j < us; j++) {
      for (final (lo, hi, c) in [
        ((low, low), (0.6, 0.6), sky.dark),
        ((0.6, 0.6), (lip(j), lip(j + 1)), sky.mid),
      ]) {
        quad(at(j), at(j + 1), lo, hi, -1, c, _cloth);
      }
    }
  }
});

/// The inn's furniture.
final innObjects = <RoomObjectType>[
  RoomObjectType(
    'inSofa',
    'Quilted sofa',
    'Inn',
    4,
    2,
    0.81,
    _sofa,
    tags: const RoomTags(
      seats: [
        SeatSpot(-0.52, 0.44, 0.04),
        SeatSpot(0, 0.44, 0.04),
        SeatSpot(0.52, 0.44, 0.04),
      ],
    ),
  ),
  RoomObjectType(
    'inBed',
    'Inn bed',
    'Inn',
    2,
    4,
    0.98,
    _bed,
    // (On its side, clear of the foot board.)
    tags: const RoomTags(
      seats: [SeatSpot(0.3, 0.55, 0.2, facing: math.pi / 2)],
    ),
  ),
  RoomObjectType(
    'inBedside',
    'Bedside table',
    'Inn',
    1,
    1,
    0.52,
    _bedside,
    tags: const RoomTags(surfaceTop: 0.52),
  ),
  RoomObjectType(
    'inGlassCabinet',
    'Glass-front cabinet',
    'Inn',
    3,
    1,
    2.0,
    _cabinet,
  ),
  RoomObjectType(
    'inClothTable',
    'Round table with a cloth',
    'Inn',
    2,
    2,
    0.74,
    _clothTable,
    tags: const RoomTags(surfaceTop: 0.74),
  ),
  RoomObjectType('inScreen', 'Folding screen', 'Inn', 3, 1, 1.7, _screen),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the leather, cover, wood or cloth it is
/// mostly made of, `trim` what is set against it (buttons and piping,
/// painted panels, dark wood, a sky), `accent` a second colour (petals
/// and linen, crockery, a star, a sun), `metal` the brass, the glass or
/// the screen's hills.
final innSlots = <String, List<ColourSlot>>{
  'inSofa': [
    ColourSlot('body', _all(_hide)),
    ColourSlot('metal', _all(_brass)),
  ],
  'inBed': [
    ColourSlot('body', _all(_rose)),
    ColourSlot('trim', [..._all(_oak), ..._all(_plum)]),
    ColourSlot('accent', _all(_linen)),
    ColourSlot('metal', _all(_brass)),
  ],
  'inBedside': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_plum)),
    ColourSlot('accent', _all(_teal)),
    ColourSlot('metal', _all(_brass)),
  ],
  'inGlassCabinet': [
    ColourSlot('body', [..._all(_oak), ..._all(_plum)]),
    ColourSlot('trim', _all(_teal)),
    ColourSlot('accent', [..._all(_blue), ..._all(_linen)]),
    ColourSlot('metal', [..._all(_brass), _glass]),
  ],
  'inClothTable': [
    ColourSlot('body', _all(_lilac)),
    ColourSlot('trim', _all(_oak)),
    ColourSlot('accent', _all(_sun)),
  ],
  'inScreen': [
    ColourSlot('body', _all(_plum)),
    ColourSlot('trim', _all(_teal)),
    ColourSlot('accent', _all(_sun)),
    ColourSlot('metal', _all(_blue)),
  ],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
  bool muted = false,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
  muted: muted,
);

/// Their colourways.
final innColourways = <String, List<RoomColourway>>{
  'inSofa': [
    _way('teal', 'Teal and gold', 0xFF2C9C9C, metal: 0xFFF2C040),
    _way('grape', 'Grape and lime', 0xFF7C4CB0, metal: 0xFFB8E048),
    _way('bubblegum', 'Bubblegum and chrome', 0xFFF078A8, metal: 0xFFD0D4E4),
    _way('ink', 'Ink and orange', 0xFF3C3C5C, metal: 0xFFF88840),
  ],
  'inBed': [
    _way(
      'mint',
      'Mint, violet and lemon',
      0xFF3CB494,
      trim: 0xFF7850A8,
      accent: 0xFFF8ECA8,
      metal: 0xFFF07C50,
    ),
    _way(
      'sky',
      'Sky, white and coral',
      0xFF4C90E0,
      trim: 0xFFECE4D8,
      accent: 0xFFFFD8CC,
      metal: 0xFFF46C58,
    ),
    _way(
      'mustard',
      'Mustard, teal and pink',
      0xFFE8A828,
      trim: 0xFF28848C,
      accent: 0xFFFFC8DC,
      metal: 0xFFE04C80,
    ),
    _way(
      'midnight',
      'Midnight, cherry and aqua',
      0xFF4C4C9C,
      trim: 0xFFC04048,
      accent: 0xFFB4F0E8,
      metal: 0xFFF8D048,
    ),
  ],
  'inBedside': [
    _way(
      'mint',
      'Mint, violet and orange',
      0xFF6CCCB0,
      trim: 0xFF7850A8,
      accent: 0xFFF48C48,
      metal: 0xFFFFE070,
    ),
    _way(
      'sky',
      'White, coral and sky',
      0xFFECE4D8,
      trim: 0xFFF07060,
      accent: 0xFF4C90E0,
      metal: 0xFFD0D4E4,
    ),
    _way(
      'mustard',
      'Teal, mustard and pink',
      0xFF28848C,
      trim: 0xFFE8A828,
      accent: 0xFFF088B0,
      metal: 0xFFFFF0C8,
    ),
    _way(
      'midnight',
      'Cherry, midnight and aqua',
      0xFFC04048,
      trim: 0xFF3C3C7C,
      accent: 0xFF68D8D8,
      metal: 0xFFF8D048,
    ),
  ],
  'inGlassCabinet': [
    _way(
      'mint',
      'Mint, violet and orange china',
      0xFF5CBCA0,
      trim: 0xFF8458B8,
      accent: 0xFFF48C48,
      metal: 0xFFF8D870,
    ),
    _way(
      'sky',
      'White, sky and coral china',
      0xFFE8DCCC,
      trim: 0xFF5898E4,
      accent: 0xFFF46C64,
      metal: 0xFFF2B848,
    ),
    _way(
      'mustard',
      'Teal, mustard and pink china',
      0xFF287C88,
      trim: 0xFFECB038,
      accent: 0xFFF07CA8,
      metal: 0xFFF0C878,
    ),
    _way(
      'midnight',
      'Cherry, midnight and lime china',
      0xFFB83C48,
      trim: 0xFF44448C,
      accent: 0xFFA0D848,
      metal: 0xFFF8D048,
    ),
  ],
  'inClothTable': [
    _way(
      'lemon',
      'Lemon and hot pink',
      0xFFF4D858,
      trim: 0xFF6C4438,
      accent: 0xFFE84888,
    ),
    _way(
      'aqua',
      'Aqua and navy',
      0xFF70D8D4,
      trim: 0xFFD89858,
      accent: 0xFF3C48A0,
    ),
    _way(
      'cherry',
      'Cherry and cream',
      0xFFD84C50,
      trim: 0xFF483048,
      accent: 0xFFF8E4B8,
    ),
    _way(
      'inkwell',
      'Night blue and lime',
      0xFF50508C,
      trim: 0xFFB87848,
      accent: 0xFFB8E048,
    ),
  ],
  'inScreen': [
    _way(
      'dusk',
      'Gold, violet dusk and pink sun',
      0xFFD89C38,
      trim: 0xFF8C64C8,
      accent: 0xFFF46C9C,
      metal: 0xFF4048A0,
    ),
    _way(
      'peach',
      'Teal, peach sky and red sun',
      0xFF287C88,
      trim: 0xFFF8B088,
      accent: 0xFFD83C48,
      metal: 0xFF6C4C94,
    ),
    _way(
      'lime',
      'Black, lime sky and yellow sun',
      0xFF3C3848,
      trim: 0xFFA0D85C,
      accent: 0xFFFFC830,
      metal: 0xFF208C80,
    ),
    _way(
      'snow',
      'Cherry, pale sky and orange sun',
      0xFFC03C48,
      trim: 0xFFA8D4EC,
      accent: 0xFFF88C38,
      metal: 0xFFE890B8,
    ),
  ],
};
