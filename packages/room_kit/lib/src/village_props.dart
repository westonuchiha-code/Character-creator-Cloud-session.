/// Village and market pieces ([villageObjects]), from the owner's second
/// set of JRPG pictures (2026-12-26): a wooden barrel, a crossroads
/// signpost, a hanging shop sign, a standing notice board, a market
/// stall under a striped awning, a stone arch and two gravestones, with
/// their colour slots and colourways ([villageSlots],
/// [villageColourways]). Boards are left blank: a game puts its own
/// picture or words on them.
///
/// Built from faceted skins and flat faces (nature_shapes.dart) in three
/// flat tones with the owner's photo grain (boards, stone, cloth). Each
/// stands on y = 0, its footprint centred on the origin; nothing runs
/// through anything else.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart';
import 'nature_shapes.dart';

const _wood = 'np_boards', _stone = 'nt_rock', _cloth = 'ph_nylon_crinkle';
const _iron = 'ph_gunmetal';

typedef _Tones = ({int light, int mid, int dark});

// (Oak staves and posts.)
const _Tones _oak = (light: 0xFFE0B078, mid: 0xFFB8804C, dark: 0xFF7C4C40);
// (Iron hoops and brackets.)
const _Tones _hoop = (light: 0xFF8C8CA0, mid: 0xFF5C5C74, dark: 0xFF3C3850);
// (A painted board.)
const _Tones _sign = (light: 0xFFF6E8C0, mid: 0xFFE4CC94, dark: 0xFFB09068);
// (An awning's two stripes.)
const _Tones _stripeA = (light: 0xFFF48C7C, mid: 0xFFDC5C54, dark: 0xFF943C4C);
const _Tones _stripeB = (light: 0xFFFFF6E0, mid: 0xFFF0E2C4, dark: 0xFFB8A894);
// (Cut stone, warm in the sun, violet in the shade.)
const _Tones _ash = (light: 0xFFDCD4C8, mid: 0xFFB4ACA8, dark: 0xFF7C748C);
// (Moss on old stone.)
const _Tones _moss = (light: 0xFFA8CC7C, mid: 0xFF7CA45C, dark: 0xFF4C6C4C);
// (Produce on a stall: three heaps.)
const _fruit = [0xFFF0A030, 0xFFD8443C, 0xFF8CC43C];

void _build(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

NtRing _r(
  double y,
  double r,
  int c,
  String tex, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double rough = 0,
  double square = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  rough: rough,
  square: square,
  tex: tex,
);

void _quad(
  NtKit n,
  Vector3 a,
  Vector3 b,
  Vector3 c,
  Vector3 e,
  int col,
  String? tex,
) {
  n.tri(a, b, c, col, tex: tex, ua: (0, 0), ub: (1, 0), uc: (1, 1));
  n.tri(a, c, e, col, tex: tex, ua: (0, 0), ub: (1, 1), uc: (0, 1));
}

/// A box from ([x0], [y0], [z0]) to ([x1], [y1], [z1]): its four sides
/// in [side], its top in [top] and, with [under], its underside.
void _box(
  NtKit n,
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1,
  int side,
  int? top,
  String? tex, {
  bool under = false,
  int? ends,
}) {
  final e = ends ?? side;
  _quad(
    n,
    Vector3(x0, y0, z1),
    Vector3(x1, y0, z1),
    Vector3(x1, y1, z1),
    Vector3(x0, y1, z1),
    side,
    tex,
  );
  _quad(
    n,
    Vector3(x1, y0, z0),
    Vector3(x0, y0, z0),
    Vector3(x0, y1, z0),
    Vector3(x1, y1, z0),
    side,
    tex,
  );
  _quad(
    n,
    Vector3(x1, y0, z1),
    Vector3(x1, y0, z0),
    Vector3(x1, y1, z0),
    Vector3(x1, y1, z1),
    e,
    tex,
  );
  _quad(
    n,
    Vector3(x0, y0, z0),
    Vector3(x0, y0, z1),
    Vector3(x0, y1, z1),
    Vector3(x0, y1, z0),
    e,
    tex,
  );
  if (top != null) {
    _quad(
      n,
      Vector3(x0, y1, z1),
      Vector3(x1, y1, z1),
      Vector3(x1, y1, z0),
      Vector3(x0, y1, z0),
      top,
      tex,
    );
  }
  if (under) {
    _quad(
      n,
      Vector3(x0, y0, z0),
      Vector3(x1, y0, z0),
      Vector3(x1, y0, z1),
      Vector3(x0, y0, z1),
      side,
      tex,
    );
  }
}

/// A wooden barrel, 0.64 m across its belly and 0.9 m tall: staves
/// bulging between three iron hoops, a sunk head.
void _barrel(ShapeKit k) => _build(k, (n) {
  const t = _oak, h = _hoop;
  NtRing stave(double y, double r, int c) => _r(y, r, c, _wood);
  NtRing iron(double y, double r, int c) => _r(y, r, c, _iron);
  n.skin(
    [
      stave(0, 0.235, t.dark),
      iron(0.05, 0.262, h.dark),
      iron(0.11, 0.276, h.mid),
      stave(0.12, 0.27, t.dark),
      stave(0.3, 0.305, t.mid),
      iron(0.31, 0.317, h.mid),
      iron(0.37, 0.321, h.mid),
      stave(0.38, 0.312, t.mid),
      stave(0.52, 0.312, t.mid),
      iron(0.53, 0.321, h.mid),
      iron(0.59, 0.317, h.light),
      stave(0.6, 0.305, t.light),
      stave(0.78, 0.27, t.light),
      iron(0.79, 0.276, h.light),
      iron(0.85, 0.262, h.light),
      stave(0.9, 0.24, t.light),
      // (Over the chime and down to the head.)
      stave(0.9, 0.215, t.mid),
      stave(0.865, 0.21, t.dark),
    ],
    12,
    apex: 0.865,
    m: 0.5,
  );
});

/// A post [w] square from [y0] to [top], over ([x], [z]), in lengths of
/// at most 0.45 m (long faces beside small pieces sort badly).
void _post(
  NtKit n,
  double x,
  double z,
  double top, {
  double w = 0.09,
  double y0 = 0,
}) {
  const t = _oak;
  final count = ((top - y0) / 0.45).ceil();
  for (var i = 0; i < count; i++) {
    final a = y0 + (top - y0) * i / count,
        b = y0 + (top - y0) * (i + 1) / count;
    _box(
      n,
      x - w / 2,
      a,
      z - w / 2,
      x + w / 2,
      b,
      z + w / 2,
      t.mid,
      i == count - 1 ? t.light : null,
      _wood,
      ends: t.dark,
    );
  }
}

/// A crossroads signpost, 2.3 m tall: a post with three blank arrow
/// boards, each pointing its own way at its own height.
void _signpost(ShapeKit k) => _build(k, (n) {
  const t = _oak, s = _sign;
  _post(n, 0, 0, 2.3, w: 0.1);
  // (A stone collar at its foot.)
  n.skin(
    [
      _r(0, 0.22, _ash.dark, _stone, rough: 0.06),
      _r(0.14, 0.15, _ash.mid, _stone, rough: 0.06),
      _r(0.14, 0.085, _ash.light, _stone),
    ],
    6,
    seed: 5,
  );
  // (An arrow board along x: a plank with a pointed end, a face each
  // side, standing off the post.)
  void arrow(double y, double dir, {bool alongZ = false, int flip = 1}) {
    const len = 0.62, tip = 0.14, hh = 0.085, off = 0.09;
    Vector3 at(double along, double up, double out) => alongZ
        ? Vector3(out * flip, y + up, along * dir)
        : Vector3(along * dir, y + up, out * flip);
    final pts = [
      at(-0.16, -hh, off),
      at(len - tip, -hh, off),
      at(len, 0, off),
      at(len - tip, hh, off),
      at(-0.16, hh, off),
    ];
    final back = [for (final p in pts) _at0(p, alongZ, flip, off)];
    // (The front, as a fan; counter-clockwise from outside.)
    final ccw = (dir > 0) != alongZ ? flip > 0 : flip < 0;
    void face(List<Vector3> f, bool out, int col) {
      for (var i = 1; i + 1 < f.length; i++) {
        if (out) {
          n.tri(f[0], f[i], f[i + 1], col, tex: _wood);
        } else {
          n.tri(f[0], f[i + 1], f[i], col, tex: _wood);
        }
      }
    }

    face(pts, ccw, s.light);
    face(back, !ccw, s.mid);
    // (Its edge, all round.)
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      final a0 = back[i], b0 = back[(i + 1) % pts.length];
      if (ccw) {
        _quad(n, a, a0, b0, b, t.dark, _wood);
      } else {
        _quad(n, a0, a, b, b0, t.dark, _wood);
      }
    }
  }

  arrow(2.05, 1);
  arrow(1.8, -1, flip: -1);
  arrow(1.55, 1, alongZ: true);
});

/// [p] moved back through a board's thickness (to the far side of the
/// post's face it stands off).
Vector3 _at0(Vector3 p, bool alongZ, int flip, double off) => alongZ
    ? Vector3(p.x - flip * 0.03, p.y, p.z)
    : Vector3(p.x, p.y, p.z - flip * 0.03);

/// A blank board from ([x0], [y0]) to ([x1], [y1]) at [z], [th] thick:
/// a painted face each side in a darker frame.
void _board(
  NtKit n,
  double x0,
  double y0,
  double x1,
  double y1,
  double z, {
  double th = 0.04,
  double frame = 0.035,
}) {
  const t = _oak, s = _sign;
  final zf = z + th / 2, zb = z - th / 2;
  // (Its edge all round: top, underside, two ends.)
  _quad(
    n,
    Vector3(x0, y1, zf),
    Vector3(x1, y1, zf),
    Vector3(x1, y1, zb),
    Vector3(x0, y1, zb),
    t.light,
    _wood,
  );
  _quad(
    n,
    Vector3(x0, y0, zb),
    Vector3(x1, y0, zb),
    Vector3(x1, y0, zf),
    Vector3(x0, y0, zf),
    t.dark,
    _wood,
  );
  _quad(
    n,
    Vector3(x1, y0, zf),
    Vector3(x1, y0, zb),
    Vector3(x1, y1, zb),
    Vector3(x1, y1, zf),
    t.dark,
    _wood,
  );
  _quad(
    n,
    Vector3(x0, y0, zb),
    Vector3(x0, y0, zf),
    Vector3(x0, y1, zf),
    Vector3(x0, y1, zb),
    t.dark,
    _wood,
  );
  // (Each face: the painted panel with the frame's four strips round
  // it, side by side in one plane, no layer on a layer.)
  final xa = x0 + frame, xb = x1 - frame, ya = y0 + frame, yb = y1 - frame;
  for (final f in const [1.0, -1.0]) {
    final zz = f > 0 ? zf : zb;
    void face(double u0, double v0, double u1, double v1, int col) {
      final a = Vector3(u0, v0, zz), b = Vector3(u1, v0, zz);
      final c = Vector3(u1, v1, zz), e = Vector3(u0, v1, zz);
      if (f > 0) {
        _quad(n, a, b, c, e, col, _wood);
      } else {
        _quad(n, b, a, e, c, col, _wood);
      }
    }

    face(xa, ya, xb, yb, f > 0 ? s.light : s.mid);
    face(x0, y0, x1, ya, t.mid);
    face(x0, yb, x1, y1, t.mid);
    face(x0, ya, xa, yb, t.mid);
    face(xb, ya, x1, yb, t.mid);
  }
}

/// A hanging shop sign, 2.5 m tall: a post, an iron arm with a brace
/// under it, and a blank board hung from the arm on two links.
void _hangSign(ShapeKit k) => _build(k, (n) {
  const h = _hoop;
  _post(n, -0.42, 0, 2.5, w: 0.11);
  // (The arm in three lengths, and its brace as two short steps clear
  // of the board: no slanted box.)
  for (var i = 0; i < 3; i++) {
    _box(
      n,
      -0.365 + i * 0.295,
      2.2,
      -0.02,
      -0.365 + (i + 1) * 0.295,
      2.24,
      0.02,
      h.mid,
      h.light,
      _iron,
      under: true,
      ends: i == 2 ? h.dark : null,
    );
  }
  _box(
    n,
    -0.365,
    1.98,
    -0.015,
    -0.23,
    2.01,
    0.015,
    h.dark,
    h.mid,
    _iron,
    under: true,
  );
  _box(n, -0.26, 2.01, -0.015, -0.23, 2.2, 0.015, h.dark, null, _iron);
  // (Two links, then the board.)
  for (final x in const [-0.02, 0.4]) {
    _box(
      n,
      x - 0.012,
      2.064,
      -0.012,
      x + 0.012,
      2.2,
      0.012,
      h.dark,
      null,
      _iron,
    );
  }
  _board(n, -0.14, 1.5, 0.52, 2.06, 0);
});

/// A standing notice board, 1 m wide and 1.5 m tall: two posts, a blank
/// board between them under a little roof.
void _notice(ShapeKit k) => _build(k, (n) {
  const t = _oak;
  for (final x in const [-0.46, 0.46]) {
    _post(n, x, 0, 1.36, w: 0.08);
  }
  _board(n, -0.42, 0.62, 0.42, 1.3, 0);
  // (The roof: two slopes off a ridge, a face under each.)
  const y0 = 1.36, y1 = 1.5, hx = 0.56, hz = 0.16;
  for (final z in const [1.0, -1.0]) {
    final a = Vector3(-hx, y0, hz * z), b = Vector3(hx, y0, hz * z);
    final r0 = Vector3(-hx, y1, 0), r1 = Vector3(hx, y1, 0);
    if (z > 0) {
      _quad(n, a, b, r1, r0, t.light, _wood);
      _quad(n, b, a, r0, r1, t.dark, _wood);
    } else {
      _quad(n, b, a, r0, r1, t.mid, _wood);
      _quad(n, a, b, r1, r0, t.dark, _wood);
    }
  }
});

/// A market stall, 2.4 m wide, 1.5 m deep and 2.3 m tall: four posts, a
/// striped awning sloping to the front with a scalloped edge, a counter
/// of boards and three crates of produce on it.
void _stall(ShapeKit k) => _build(k, (n) {
  const t = _oak;
  const hx = 1.12, zf = 0.62, zb = -0.62;
  for (final x in const [-hx, hx]) {
    _post(n, x, zf, 1.9);
    _post(n, x, zb, 2.2);
  }
  // (The awning: eight stripes, each a slope with a hanging flap at
  // the front; a face underneath.)
  const x0 = -1.2, x1 = 1.2, yb = 2.3, yf = 1.98, ob = -0.72, of = 0.75;
  const count = 8;
  for (var i = 0; i < count; i++) {
    final s = i.isEven ? _stripeA : _stripeB;
    final a = x0 + (x1 - x0) * i / count, b = x0 + (x1 - x0) * (i + 1) / count;
    _quad(
      n,
      Vector3(a, yf, of),
      Vector3(b, yf, of),
      Vector3(b, yb, ob),
      Vector3(a, yb, ob),
      s.light,
      _cloth,
    );
    _quad(
      n,
      Vector3(b, yf - 0.012, of),
      Vector3(a, yf - 0.012, of),
      Vector3(a, yb - 0.012, ob),
      Vector3(b, yb - 0.012, ob),
      s.dark,
      _cloth,
    );
    // (The flap: a pointed tongue.)
    final m = (a + b) / 2;
    final top0 = Vector3(a, yf, of), top1 = Vector3(b, yf, of);
    final low0 = Vector3(a, yf - 0.12, of + 0.01);
    final low1 = Vector3(b, yf - 0.12, of + 0.01);
    final tip = Vector3(m, yf - 0.22, of + 0.012);
    _quad(n, low0, low1, top1, top0, s.mid, _cloth);
    n.tri(low0, tip, low1, s.mid, tex: _cloth);
    _quad(n, low1, low0, top0, top1, s.dark, _cloth);
    n.tri(low1, tip, low0, s.dark, tex: _cloth);
  }
  // (The counter: a top on a boarded front and sides, between the
  // posts.)
  _box(n, -1.05, 0, -0.5, 1.05, 0.8, 0.5, t.mid, t.dark, _wood, ends: t.dark);
  _box(
    n,
    -1.1,
    0.8,
    -0.56,
    1.1,
    0.86,
    0.56,
    t.dark,
    t.light,
    _wood,
    under: true,
  );
  // (Three crates, tipped up at the back on a rail so the goods show:
  // each a tray with a heap in it.)
  for (final (i, x) in const [-0.7, 0.0, 0.7].indexed) {
    const hw = 0.28, y = 0.86;
    _box(n, x - hw, y, -0.3, x + hw, y + 0.16, 0.3, t.mid, t.dark, _wood);
    final c = _fruit[i];
    n.skin(
      [
        _r(
          y + 0.16,
          0.25,
          c,
          _stone,
          rz: 0.27,
          cx: x,
          rough: 0.12,
          square: 0.5,
        ),
        _r(y + 0.24, 0.17, c, _stone, rz: 0.18, cx: x, rough: 0.2),
      ],
      7,
      seed: 31 + i,
      apex: y + 0.29,
      m: 0.3,
    );
  }
});

/// A stone arch, 2.6 m wide and 3 m tall: two piers of three blocks, a
/// round arch of seven stones, the keystone standing proud; an opening
/// 1.5 m wide to walk through.
void _arch(ShapeKit k) => _build(k, (n) {
  const t = _ash, m = _moss;
  const hz = 0.3;
  // (The piers.)
  for (final sx in const [-1.0, 1.0]) {
    final xa = sx * 0.75, xb = sx * 1.25;
    final x0 = math.min(xa, xb), x1 = math.max(xa, xb);
    for (var i = 0; i < 3; i++) {
      final inset = i == 1 ? 0.03 : 0.0;
      _box(
        n,
        x0 + inset,
        i * 0.6,
        -hz + inset,
        x1 - inset,
        (i + 1) * 0.6,
        hz - inset,
        i == 0 ? m.mid : (i == 1 ? t.mid : t.light),
        t.light,
        _stone,
        ends: i == 0 ? m.dark : t.mid,
      );
    }
  }
  // (The arch: seven stones round a half circle from pier to pier.)
  const count = 7;
  const ri = 0.75, ro = 1.25, yc = 1.8;
  for (var i = 0; i < count; i++) {
    final a0 = math.pi * i / count, a1 = math.pi * (i + 1) / count;
    final key = i == count ~/ 2;
    final o = ro + (key ? 0.1 : 0.0), z = hz + (key ? 0.04 : 0.0);
    Vector3 p(double a, double r, double zz) =>
        Vector3(-math.cos(a) * r, yc + math.sin(a) * r, zz);
    final col = key ? t.light : (i.isEven ? t.mid : t.light);
    // (Front and back.)
    _quad(n, p(a0, ri, z), p(a0, o, z), p(a1, o, z), p(a1, ri, z), col, _stone);
    _quad(
      n,
      p(a0, o, -z),
      p(a0, ri, -z),
      p(a1, ri, -z),
      p(a1, o, -z),
      col,
      _stone,
    );
    // (Outside, on top; inside, under.)
    _quad(
      n,
      p(a0, o, z),
      p(a0, o, -z),
      p(a1, o, -z),
      p(a1, o, z),
      key ? t.light : t.mid,
      _stone,
    );
    _quad(
      n,
      p(a0, ri, -z),
      p(a0, ri, z),
      p(a1, ri, z),
      p(a1, ri, -z),
      t.dark,
      _stone,
    );
    if (key) {
      // (Its two cheeks, standing proud of its neighbours.)
      _quad(
        n,
        p(a0, ri, -z),
        p(a0, o, -z),
        p(a0, o, z),
        p(a0, ri, z),
        t.mid,
        _stone,
      );
      _quad(
        n,
        p(a1, ri, z),
        p(a1, o, z),
        p(a1, o, -z),
        p(a1, ri, -z),
        t.mid,
        _stone,
      );
    }
  }
});

/// A headstone, 0.6 m wide and 0.95 m tall, on a low plinth: a slab
/// with a round top, a blank sunk panel on its face.
void _headstone(ShapeKit k) => _build(k, (n) {
  const t = _ash, m = _moss;
  _box(n, -0.38, 0, -0.16, 0.38, 0.1, 0.16, m.mid, t.mid, _stone, ends: m.dark);
  const hw = 0.3, hz = 0.07, straight = 0.62;
  // (Its outline: up one side, round the top, down the other.)
  final pts = <(double, double)>[(-hw, 0.1), (-hw, straight)];
  for (var i = 1; i < 6; i++) {
    final a = math.pi * i / 6;
    pts.add((-math.cos(a) * hw, straight + math.sin(a) * hw * 1.05));
  }
  pts.addAll([(hw, straight), (hw, 0.1)]);
  final mid = (0.0, 0.5);
  for (var i = 0; i + 1 < pts.length; i++) {
    final (ax, ay) = pts[i];
    final (bx, by) = pts[i + 1];
    // (Front, back, and the edge between.)
    n.tri(
      Vector3(mid.$1, mid.$2, hz),
      Vector3(bx, by, hz),
      Vector3(ax, ay, hz),
      t.light,
      tex: _stone,
    );
    n.tri(
      Vector3(mid.$1, mid.$2, -hz),
      Vector3(ax, ay, -hz),
      Vector3(bx, by, -hz),
      t.mid,
      tex: _stone,
    );
    _quad(
      n,
      Vector3(ax, ay, hz),
      Vector3(bx, by, hz),
      Vector3(bx, by, -hz),
      Vector3(ax, ay, -hz),
      i < 2 ? t.dark : t.mid,
      _stone,
    );
  }
  // (The panel, a hair proud of the face so it sorts with it.)
  _quad(
    n,
    Vector3(-0.19, 0.24, hz + 0.004),
    Vector3(0.19, 0.24, hz + 0.004),
    Vector3(0.19, 0.62, hz + 0.004),
    Vector3(-0.19, 0.62, hz + 0.004),
    t.mid,
    _stone,
  );
});

/// A broken gravestone, 0.9 m long: a slab snapped off its stump, the
/// top lying tipped against it, moss on both.
void _brokenStone(ShapeKit k) => _build(k, (n) {
  const t = _ash, m = _moss;
  // (The stump, its break a slope.)
  const hw = 0.26, hz = 0.07;
  final top = [
    Vector3(-hw, 0.52, hz),
    Vector3(hw, 0.36, hz),
    Vector3(hw, 0.36, -hz),
    Vector3(-hw, 0.52, -hz),
  ];
  final foot = [
    Vector3(-hw, 0, hz),
    Vector3(hw, 0, hz),
    Vector3(hw, 0, -hz),
    Vector3(-hw, 0, -hz),
  ];
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    _quad(
      n,
      foot[i],
      foot[j],
      top[j],
      top[i],
      i == 0 ? t.light : (i.isOdd ? t.dark : t.mid),
      _stone,
    );
  }
  _quad(n, top[0], top[1], top[2], top[3], t.light, _stone);
  // (Moss along its foot, a hair proud of its face.)
  _quad(
    n,
    Vector3(-hw, 0, hz + 0.004),
    Vector3(hw, 0, hz + 0.004),
    Vector3(hw, 0.1, hz + 0.004),
    Vector3(-hw, 0.14, hz + 0.004),
    m.mid,
    _stone,
  );
  // (The fallen top: a slab lying flat beside the stump, one end
  // rounded, raised a little on its far edge.)
  const x0 = 0.34, x1 = 0.86, y = 0.0, th = 0.12;
  final out = <Vector3>[
    Vector3(x0, y + th, 0.28),
    Vector3(x1 - 0.12, y + th + 0.03, 0.3),
    Vector3(x1, y + th + 0.04, 0.16),
    Vector3(x1, y + th + 0.04, -0.14),
    Vector3(x1 - 0.12, y + th + 0.03, -0.28),
    Vector3(x0, y + th, -0.26),
  ];
  final c = Vector3((x0 + x1) / 2, y + th + 0.02, 0);
  for (var i = 0; i < out.length; i++) {
    final a = out[i], b = out[(i + 1) % out.length];
    n.tri(c, a, b, i.isEven ? t.light : t.mid, tex: _stone);
    _quad(
      n,
      Vector3(a.x, 0, a.z),
      Vector3(b.x, 0, b.z),
      b,
      a,
      i < 2 ? m.mid : t.dark,
      _stone,
    );
  }
});

/// The village and market pieces.
final villageObjects = <RoomObjectType>[
  RoomObjectType(
    'vgBarrel',
    'Wooden barrel',
    'Village',
    2,
    2,
    0.9,
    _barrel,
    tags: const RoomTags(
      surfaceTop: 0.9,
      breaks: BreakTag('smashes', speed: 3.5),
    ),
  ),
  RoomObjectType(
    'vgSignpost',
    'Crossroads signpost',
    'Village',
    3,
    3,
    2.3,
    _signpost,
  ),
  RoomObjectType('vgHangSign', 'Hanging sign', 'Village', 3, 1, 2.5, _hangSign),
  RoomObjectType('vgNotice', 'Notice board', 'Village', 3, 1, 1.5, _notice),
  RoomObjectType('vgStall', 'Market stall', 'Village', 5, 4, 2.3, _stall),
  RoomObjectType('vgArch', 'Stone arch', 'Village', 6, 2, 3.15, _arch),
  RoomObjectType('vgHeadstone', 'Headstone', 'Village', 2, 1, 0.95, _headstone),
  RoomObjectType(
    'vgBrokenStone',
    'Broken gravestone',
    'Village',
    4,
    2,
    0.53,
    _brokenStone,
  ),
];

List<int> _all(_Tones t) => [t.mid, t.light, t.dark];

/// Their colour slots: `body` the wood or stone, `trim` the iron or
/// moss, `accent` a board's paint or an awning's bold stripe, `metal`
/// an awning's pale stripe.
final villageSlots = <String, List<ColourSlot>>{
  'vgBarrel': [ColourSlot('body', _all(_oak)), ColourSlot('trim', _all(_hoop))],
  'vgSignpost': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_sign)),
  ],
  'vgHangSign': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('trim', _all(_hoop)),
    ColourSlot('accent', _all(_sign)),
  ],
  'vgNotice': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_sign)),
  ],
  'vgStall': [
    ColourSlot('body', _all(_oak)),
    ColourSlot('accent', _all(_stripeA)),
    ColourSlot('metal', _all(_stripeB)),
  ],
  for (final id in const ['vgArch', 'vgHeadstone', 'vgBrokenStone'])
    id: [ColourSlot('body', _all(_ash)), ColourSlot('trim', _all(_moss))],
};

RoomColourway _way(
  String id,
  String label,
  int body, {
  int? trim,
  int? accent,
  int? metal,
}) => RoomColourway(
  id,
  label,
  colours: {'body': body, 'trim': ?trim, 'accent': ?accent, 'metal': ?metal},
);

final _woodWays = [
  _way('wine', 'Wine red', 0xFFA8484C, trim: 0xFFD8B46C, accent: 0xFFF6E8C0),
  _way('sea', 'Sea green', 0xFF4CA894, trim: 0xFF3C4460, accent: 0xFFFFF0C8),
  _way('ink', 'Ink blue', 0xFF4C5C9C, trim: 0xFFC8C8D8, accent: 0xFFF2D06C),
  _way('tar', 'Tarred black', 0xFF4C4450, trim: 0xFFC08850, accent: 0xFFE4744C),
];

final _stallWays = [
  _way(
    'sky',
    'Blue and white',
    0xFFC08850,
    accent: 0xFF4C8CD8,
    metal: 0xFFF4F0E4,
  ),
  _way(
    'lime',
    'Lime and pink',
    0xFFC8A06C,
    accent: 0xFF9CCC4C,
    metal: 0xFFF4A4B8,
  ),
  _way(
    'sun',
    'Yellow and plum',
    0xFF8C5C4C,
    accent: 0xFFF2C43C,
    metal: 0xFF8C5CA8,
  ),
  _way(
    'teal',
    'Teal and orange',
    0xFFD8C4A0,
    accent: 0xFF3CA8A4,
    metal: 0xFFF09C4C,
  ),
];

final _stoneWays = [
  _way('sand', 'Sandstone', 0xFFDCC08C, trim: 0xFFB8A05C),
  _way('rose', 'Rose granite', 0xFFD4A0A0, trim: 0xFF8CA47C),
  _way('slate', 'Blue slate', 0xFF7C8CA8, trim: 0xFF5CA48C),
  _way('jade', 'Jade', 0xFF7CB49C, trim: 0xFFD8C478),
];

/// Their colourways (each piece's own colours come first, as drawn).
final villageColourways = <String, List<RoomColourway>>{
  'vgBarrel': _woodWays,
  'vgSignpost': _woodWays,
  'vgHangSign': _woodWays,
  'vgNotice': _woodWays,
  'vgStall': _stallWays,
  'vgArch': _stoneWays,
  'vgHeadstone': _stoneWays,
  'vgBrokenStone': _stoneWays,
};
