/// A small old general store's things in the realistic style
/// ([realStoreObjects]), beside the cartoon ones. Built like the house's
/// (real_home.dart): real sizes, [RealKit], pictures in real_art.dart
/// (labels and covers are drawn shapes, no words), with their colour
/// slots and calm colourways ([realStoreSlots], [realStoreColourways]).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'colourways.dart' show ColourSlot, RoomColourway;
import 'real_kit.dart';
import 'realistic_look.dart' show realNoise;

const _wood = 'rl_wood', _paint = 'rl_paintedMetal', _steel = 'rl_steel';
const _chrome = 'rl_cleanMetal', _plastic = 'rl_plastic', _cloth = 'rl_cloth';
const _enamel = 'rl_enamel', _veneer = 're_veneer';

const _black = 0xFF262422, _soot = 0xFF191716, _bright = 0xFFC2BEB6;

Vector3 _v(double x, double y, double z) => Vector3(x, y, z);
final _x = _v(1, 0, 0), _y = _v(0, 1, 0);

double _n(int i, int k) => realNoise(i * 3.7 + .5, k * 5.3 + .5, 97, 23);

// ----------------------------------------------------- the shop shelves

const _shelfPaint = 0xFF6E7668, _shelfWood = 0xFF80603F;
const _sackCloth = 0xFFB0A282;

/// Part [i] of the goods picture: tins 0..5 over boxes 6..11.
(double, double, double, double) _goods(int i) {
  final c = i % 6, w = i ~/ 6;
  return ((c + .03) / 6, w / 2 + .015, (c + .97) / 6, (w + 1) / 2 - .015);
}

/// A tin of [label] standing at ([x], [y], [z]), turned [turn]; [top]:
/// its lid seen.
void _tin(
  RealKit r,
  double x,
  double y,
  double z,
  double radius,
  double h,
  int label,
  double turn, {
  bool top = true,
}) {
  const n = 8;
  final (l, t, rr, b) = _goods(label);
  Vector3 at(int i, double up) {
    final a = turn + 2 * math.pi * i / n;
    return _v(x + math.sin(a) * radius, y + up, z + math.cos(a) * radius);
  }

  for (var i = 0; i < n; i++) {
    // (Its label twice round it; the back is never seen on a shelf.)
    if (math.cos(turn + 2 * math.pi * (i + .5) / n) < -.5) continue;
    final u0 = l + (rr - l) * ((i % 4) / 4), u1 = u0 + (rr - l) / 4;
    r.picture(
      're_goods',
      at(i, 0),
      at(i + 1, 0),
      at(i + 1, h),
      at(i, h),
      part: (u0, t, u1, b),
    );
  }
  if (top) {
    final c = _v(x, y + h - .003, z);
    for (var i = 0; i < n; i++) {
      r.tri(c, at(i, h), at(i + 1, h), _bright, _chrome);
    }
  }
}

/// A packet of picture [label], its front to +z, turned [turn] a little.
void _packet(
  RealKit r,
  double x,
  double y,
  double z,
  double w,
  double h,
  double d,
  int label,
  double turn,
  int side,
) {
  final c = math.cos(turn), s = math.sin(turn);
  Vector3 at(double a, double b, double e) =>
      _v(x + a * c + e * s, y + b, z - a * s + e * c);
  final p = w / 2, q = d / 2;
  r.picture(
    're_goods',
    at(-p, 0, q),
    at(p, 0, q),
    at(p, h, q),
    at(-p, h, q),
    part: _goods(label),
  );
  r.quad(at(p, 0, q), at(p, 0, -q), at(p, h, -q), at(p, h, q), side, _cloth);
  r.quad(
    at(-p, 0, -q),
    at(-p, 0, q),
    at(-p, h, q),
    at(-p, h, -q),
    side,
    _cloth,
  );
  r.quad(at(-p, h, q), at(p, h, q), at(p, h, -q), at(-p, h, -q), side, _cloth);
}

/// A wall of shelves: painted steel ends and back, wooden boards, plain
/// goods with gaps where they have sold: sacks low, tins, packets, jars.
void _shelves(RealKit r) {
  const w = .72, z0 = -.225, z1 = .2, h = 1.72;
  for (final s in [-1.0, 1.0]) {
    r.block(
      s < 0 ? -w : w - .025,
      0,
      z0,
      s < 0 ? -w + .025 : w,
      h,
      z1,
      _shelfPaint,
      _paint,
      r: .005,
      but: {'y-'},
      cell: .6,
    );
  }
  r.block(
    -w + .0255,
    .06,
    z0 + .004,
    w - .0255,
    h - .03,
    z0 + .016,
    _shelfPaint,
    _paint,
    r: .002,
    but: {'x-', 'x+', 'z-', 'y-'},
    cell: .5,
  );
  // (From behind.)
  r.quad(
    _v(w - .0255, 0, z0 + .004),
    _v(-w + .0255, 0, z0 + .004),
    _v(-w + .0255, h - .03, z0 + .004),
    _v(w - .0255, h - .03, z0 + .004),
    _shelfPaint,
    _paint,
  );
  const levels = [.1, .53, .91, 1.29];
  for (final y in levels) {
    r.block(
      -w + .0255,
      y - .024,
      z0 + .0165,
      w - .0255,
      y,
      z1 - .012,
      _shelfWood,
      _wood,
      r: .004,
      but: {'x-', 'x+', 'z-'},
      cell: .7,
    );
    r.block(
      -w + .0255,
      y - .03,
      z1 - .0115,
      w - .0255,
      y + .008,
      z1 - .003,
      _bright,
      _steel,
      r: .002,
      but: {'x-', 'x+'},
      cell: 1.4,
    );
  }
  r.block(
    -w + .0255,
    0,
    z1 - .06,
    w - .0255,
    .069,
    z1 - .045,
    _soot,
    _steel,
    r: .001,
    but: {'x-', 'x+', 'y-', 'z-'},
    cell: 1.4,
  );
  // (Sacks: slumped, one on two.)
  for (final (i, x, y, t) in const [
    (0, -.52, 0.0, .1),
    (1, -.22, 0.0, -.12),
    (2, -.38, .125, .05),
    (3, .5, 0.0, .2),
  ]) {
    r.stuffed(
      x,
      levels[0] + .066 + y,
      -.02,
      .28,
      .125,
      .32,
      _sackCloth,
      _cloth,
      r: .055,
      puff: .012,
      cut: 1,
      dent: (u, v) => .012 * _n(i, 4),
      turn: Matrix4.rotationY(t),
    );
  }
  for (final (i, x) in const [(0, .07), (1, .25)]) {
    _tin(r, x, levels[0] + .001, .03, .085, .21, i == 0 ? 4 : 2, .3 + i * .5);
  }
  // (Tins: rows of a kind, some two high, gaps between.)
  for (var k = 0; k < 13; k++) {
    final x = -.63 + k * .105;
    final kind = k < 4 ? 0 : (k < 8 ? 1 : 3);
    if (k == 6 || k == 11) continue;
    final z = .09 + .02 * _n(k, 1);
    final two = _n(k, 2) > .45 && k != 3;
    _tin(r, x, levels[1] + .001, z, .042, .115, kind, _n(k, 3), top: !two);
    if (two) {
      _tin(r, x, levels[1] + .1165, z, .042, .115, kind, _n(k, 5) * 2);
    } else if (_n(k, 6) > .4) {
      _tin(r, x, levels[1] + .001, z - .105, .042, .115, kind, _n(k, 7));
    }
  }
  // (Packets, one fallen against the next.)
  const sides = [0xFFA8966E, 0xFF7E8C86, 0xFF8C5A44, 0xFF9C8E5A];
  for (var k = 0; k < 9; k++) {
    if (k == 3 || k == 7) continue;
    final kind = k < 3 ? 0 : (k < 6 ? 1 : 2 + k % 2);
    _packet(
      r,
      -.6 + k * .15,
      levels[2] + .001,
      .06 + .03 * _n(k, 8),
      .125,
      .2 + .03 * (kind % 2),
      .055,
      6 + kind,
      (_n(k, 9) - .5) * .35,
      sides[kind],
    );
  }
  // (Top: jars with what is in them, two tins, a carton.)
  const inJar = [0xFF6A7440, 0xFF8E4A36, 0xFFB08A48, 0xFF5A3C2C];
  for (var k = 0; k < 6; k++) {
    final x = -.6 + k * .13;
    if (k == 4) continue;
    final at = _v(x, levels[3] + .001, .05 + .02 * _n(k, 10));
    r.turned(
      at + _y * .004,
      _y,
      const [(0, .036), (.01, .042), (.1, .042), (.112, .03)],
      inJar[k % 4],
      _plastic,
      sides: 8,
      first: false,
    );
    r.as('clear', () {
      r.turned(
        at,
        _y,
        const [(0, .046), (.13, .046), (.145, .034)],
        0xFFCFD8D0,
        _plastic,
        sides: 8,
        first: false,
        last: false,
      );
    });
    r.turned(
      at + _y * .146,
      _y,
      const [(0, .037), (.018, .037)],
      k.isEven ? 0xFF7E3B2E : _bright,
      _steel,
      sides: 8,
      first: false,
    );
  }
  _packet(r, .33, levels[3] + .001, 0, .2, .17, .2, 10, .12, sides[0]);
  _packet(r, .56, levels[3] + .001, .03, .17, .24, .15, 11, -.2, sides[2]);
}

// ------------------------------------------------------ the magazine rack

const _rackWood = 0xFF6B4C32, _rackWire = 0xFF8A867C;

/// A wooden magazine rack: tiers leaning back behind wires, old covers,
/// some faded, some places bare.
void _magRack(RealKit r) {
  const w = .46, h = 1.62;
  // (Its sides: deep at the foot, narrow at the top.)
  for (final s in [-1.0, 1.0]) {
    List<Vector3> side(double x) => [
      _v(x, 0, .21),
      _v(x, 0, -.22),
      _v(x, h, -.22),
      _v(x, h, -.13),
    ];
    r.loft(
      [side(s < 0 ? -w + .022 : w), side(s < 0 ? -w : w - .022)],
      _rackWood,
      _veneer,
      first: true,
      last: true,
    );
  }
  r.block(
    -w + .0225,
    .05,
    -.215,
    w - .0225,
    h - .01,
    -.203,
    _rackWood,
    _veneer,
    r: .002,
    but: {'x-', 'x+'},
    cell: .8,
  );
  const tiers = 5;
  for (var t = 0; t < tiers; t++) {
    final y = .14 + t * .29;
    // (The side's front edge at this height, a little behind it.)
    double front(double yy) => .21 - .34 * yy / h - .012;
    final z = front(y);
    r.block(
      -w + .0225,
      y - .016,
      math.max(-.2025, z - .09),
      w - .0225,
      y,
      z,
      _rackWood,
      _veneer,
      r: .003,
      but: {'x-', 'x+'},
      cell: .8,
    );
    r.pipe(
      [_v(-w + .021, y + .075, z + .003), _v(w - .021, y + .075, z + .003)],
      .004,
      _rackWire,
      _chrome,
      sides: 5,
      ends: false,
    );
    // (The leaning board behind the covers.)
    const lean = .2, tall = .268;
    final bz = z - .07;
    Vector3 on(double x, double up, double off) => _v(
      x,
      y + up * math.cos(lean) + off * math.sin(lean),
      bz - up * math.sin(lean) + off * math.cos(lean),
    );
    if (bz - tall * math.sin(lean) > -.2) {
      r.quad(
        on(-w + .0225, .002, 0),
        on(w - .0225, .002, 0),
        on(w - .0225, tall, 0),
        on(-w + .0225, tall, 0),
        _rackWood,
        _veneer,
      );
    }
    for (var k = 0; k < 4; k++) {
      final i = t * 4 + k;
      if (i == 6 || i == 13 || i == 16) continue;
      final x = -.325 + k * .2165 + (_n(i, 1) - .5) * .02;
      final tip = (_n(i, 2) - .5) * .09;
      final cover = (i * 5 + t) % 8;
      const cw = .095, ch = .262;
      // (A little stack: the pages' edge, the cover.)
      final thick = .008 + .012 * _n(i, 3);
      Vector3 p(double a, double b, double off) => on(
        x + a * math.cos(tip) - b * math.sin(tip),
        .012 + b * math.cos(tip) + a * math.sin(tip),
        off,
      );
      final u = (cover % 4) / 4, v = (cover ~/ 4) / 2;
      r.picture(
        're_covers',
        p(-cw, 0, thick + .003),
        p(cw, 0, thick + .003),
        p(cw, ch, thick + .003),
        p(-cw, ch, thick + .003),
        part: (u + .004, v + .006, u + .246, v + .494),
      );
      const paper = 0xFFB9AF96;
      for (final (a, b, c, d) in [
        (-cw, ch, cw, ch),
        (cw, ch, cw, 0.0),
        (-cw, 0.0, -cw, ch),
      ]) {
        r.quad(
          p(a, b, .002),
          p(a, b, thick + .003),
          p(c, d, thick + .003),
          p(c, d, .002),
          paper,
          _cloth,
        );
      }
    }
  }
  r.block(
    -w - .008,
    h + .0005,
    -.222,
    w + .008,
    h + .022,
    -.115,
    _rackWood,
    _veneer,
    r: .004,
    cell: .8,
  );
}

// ---------------------------------------------------------- the checkout

const _counterWood = 0xFF6A4A30, _counterTop = 0xFF8A6A48;
const _brass = 0xFF8E7440, _regBody = 0xFF4A3C2A;

/// An old shop counter: panelled front to the customer (+z), an old
/// crank cash register facing whoever serves (its drawer opens), a bell,
/// a jar of sweets, a roll of paper.
void _checkout(RealKit r) {
  const w = .9, z0 = -.32, z1 = .32, top = .94;
  r.block(
    -w + .03,
    0,
    z0 + .05,
    w - .03,
    .09,
    z1 - .04,
    _soot,
    _wood,
    r: .003,
    but: {'y-', 'y+'},
    cell: .9,
  );
  // (The front and the ends; the back is open, a shelf in it.)
  r.block(
    -w,
    .0905,
    z1 - .025,
    w,
    top - .0405,
    z1,
    _counterWood,
    _veneer,
    r: .004,
    cell: .6,
  );
  for (final s in [-1.0, 1.0]) {
    r.block(
      s < 0 ? -w : w - .025,
      .0905,
      z0,
      s < 0 ? -w + .025 : w,
      top - .0405,
      z1 - .0255,
      _counterWood,
      _veneer,
      r: .004,
      cell: .6,
    );
  }
  for (final y in [.1, .5]) {
    r.block(
      -w + .0255,
      y,
      z0 + .02,
      w - .0255,
      y + .018,
      z1 - .0255,
      _counterWood,
      _veneer,
      r: .002,
      but: {'x-', 'x+', 'z+'},
      cell: .9,
    );
  }
  for (var i = 0; i < 4; i++) {
    final a = -w + .05 + i * .4375, b = a + .3875;
    List<Vector3> panel(double z, double q) => [
      _v(b - q, .2 + q, z),
      _v(b - q, .82 - q, z),
      _v(a + q, .82 - q, z),
      _v(a + q, .2 + q, z),
    ];
    r.loft(
      [
        panel(z1 + .0005, 0),
        panel(z1 + .012, .004),
        panel(z1 + .012, .016),
        panel(z1 + .003, .026),
        panel(z1 + .01, .07),
      ],
      _counterWood,
      _veneer,
      last: true,
    );
  }
  r.block(
    -w - .03,
    top - .04,
    z0 - .03,
    w + .03,
    top,
    z1 + .04,
    _counterTop,
    _veneer,
    r: .01,
    cell: .5,
  );

  // (The register: a drawer base, a stepped, curved body, keys, a crank,
  // a glass-topped window with number flags.)
  const cx = .42, rw = .21, rf = -.27, rb = .14, y0 = top + .001;
  r.block(
    cx - rw - .015,
    y0,
    rf + .012,
    cx + rw + .015,
    y0 + .1,
    rb + .015,
    _regBody,
    _enamel,
    r: .008,
    cell: .6,
  );
  List<Vector3> cut(double x) => [
    for (final (z, y) in const [
      (rb, .1005),
      (rb - .01, .3),
      (rb - .06, .36),
      (rf + .2, .36),
      (rf + .17, .3),
      (rf + .1, .2),
      (rf + .035, .14),
      (rf + .03, .1005),
    ])
      _v(x, y0 + y, z),
  ];
  r.loft(
    [cut(cx + rw), cut(cx - rw)],
    _regBody,
    _enamel,
    first: true,
    last: true,
  );
  for (final s in [-1.0, 1.0]) {
    // (Brass bands at its two ends.)
    r.loft(
      [
        for (final off in s < 0 ? [.024, .002] : [-.002, -.024])
          [
            for (final p in cut(cx + s * rw + off * 1))
              _v(
                p.x,
                p.y + (p.y > y0 + .11 ? .004 : 0),
                p.z * 1.0 + (p.z < -.06 ? -.004 : .004),
              ),
          ],
      ],
      _brass,
      _chrome,
    );
  }
  // (Keys: four rows up the slope, facing whoever serves.)
  final slope = _v(0, .1, .07).normalized();
  final out = _v(0, .07, -.1).normalized();
  for (var row = 0; row < 4; row++) {
    for (var k = 0; k < 6; k++) {
      final at =
          _v(cx - .14 + k * .056, y0 + .2, rf + .1) +
          slope * (.012 + row * .03);
      r.turned(
        at,
        out,
        const [(0, .004), (.02, .0105), (.026, .0105)],
        k == 5 ? 0xFF7E3B2E : 0xFFC9C0A6,
        _plastic,
        sides: 6,
        first: false,
      );
    }
  }
  // (The window on top, seen from both sides, flags up in it.)
  r.block(
    cx - .15,
    y0 + .361,
    -.055,
    cx + .15,
    y0 + .385,
    .035,
    _brass,
    _chrome,
    r: .004,
  );
  for (final x in [cx - .145, cx + .125]) {
    r.block(
      x,
      y0 + .3855,
      -.045,
      x + .02,
      y0 + .462,
      .025,
      _brass,
      _chrome,
      r: .003,
      but: {'y-', 'y+'},
    );
  }
  r.block(
    cx - .15,
    y0 + .4625,
    -.055,
    cx + .15,
    y0 + .485,
    .035,
    _brass,
    _chrome,
    r: .008,
  );
  for (final (i, up) in const [(0, 0.0), (1, .006), (2, 0.0)]) {
    final a = cx - .1 + i * .068, b = a + .056, y = y0 + .388 + up;
    // (Read the same way from either side.)
    (double, double, double, double) flag(int n) =>
        ((n + 1) / 4, 0.0, (n + 2) / 4, 1.0);
    r.pictureZ('re_flags', a, y, b, y + .066, -.006, part: flag(i));
    r.picture(
      're_flags',
      _v(b, y, -.012),
      _v(a, y, -.012),
      _v(a, y + .066, -.012),
      _v(b, y + .066, -.012),
      part: flag(2 - i),
    );
  }
  // (The crank on the side whoever serves has at the right hand.)
  r.turned(
    _v(cx - rw, y0 + .2, .0),
    _x * -1,
    const [(0, .024), (.012, .024), (.014, .01), (.03, .01)],
    _bright,
    _chrome,
    sides: 9,
    first: false,
  );
  r.pipe(
    [
      _v(cx - rw - .024, y0 + .2, 0),
      _v(cx - rw - .026, y0 + .13, -.05),
      _v(cx - rw - .03, y0 + .115, -.06),
      _v(cx - rw - .075, y0 + .115, -.06),
    ],
    .006,
    _bright,
    _chrome,
    sides: 6,
  );
  r.turned(
    _v(cx - rw - .04, y0 + .115, -.06),
    _x * -1,
    const [(0, .01), (.01, .015), (.035, .015), (.042, .009)],
    _black,
    _wood,
    sides: 8,
  );
  // (Its drawer, with notes and coins to see when it is open.)
  r.k.movable(
    'drawer',
    Movable(_v(cx, y0 + .05, rf + .01), slide: _v(0, 0, -.24)),
  );
  r.as('drawer', () {
    r.block(
      cx - rw,
      y0 + .012,
      rf,
      cx + rw,
      y0 + .088,
      rf + .0115,
      _regBody,
      _enamel,
      r: .004,
    );
    _knobOut(r, _v(cx, y0 + .05, rf));
    const zb = rf + .25, lo = y0 + .016, hi = y0 + .07;
    r.quad(
      _v(cx - rw + .01, lo, zb),
      _v(cx + rw - .01, lo, zb),
      _v(cx + rw - .01, lo, rf + .012),
      _v(cx - rw + .01, lo, rf + .012),
      _counterTop,
      _wood,
    );
    for (var i = 0; i <= 4; i++) {
      final x = cx - rw + .01 + i * (rw * 2 - .02) / 4;
      r.block(
        x - .003,
        lo + .0005,
        rf + .012,
        x + .003,
        hi,
        zb,
        _counterTop,
        _wood,
        r: .001,
        but: {'y-', 'z-'},
      );
    }
    for (var i = 0; i < 4; i++) {
      final x = cx - rw + .01 + (i + .5) * (rw * 2 - .02) / 4;
      if (i.isEven) {
        r.block(
          x - .035,
          lo + .001,
          rf + .06,
          x + .035,
          lo + .008 + .006 * i,
          rf + .2,
          0xFF8C9478,
          _cloth,
          r: .001,
          but: {'y-'},
        );
      } else {
        for (var c = 0; c < 4; c++) {
          r.turned(
            _v(x - .015 + .025 * _n(c, i), lo + .001, rf + .05 + c * .035),
            _y,
            [(0, .011), (.004 + .008 * _n(c, 4), .011)],
            c.isEven ? _bright : 0xFF8A6A3E,
            _chrome,
            sides: 7,
            first: false,
          );
        }
      }
    }
  });

  // (A bell for the customer.)
  r.turned(
    _v(-.12, top + .001, .2),
    _y,
    const [
      (0, .045),
      (.01, .045),
      (.012, .038),
      (.03, .034),
      (.045, .018),
      (.048, .005),
      (.06, .005),
      (.062, .009),
      (.068, .006),
    ],
    _bright,
    _chrome,
    sides: 12,
    first: false,
  );
  // (A jar of boiled sweets.)
  final jar = _v(-.42, top + .001, .08);
  r.turned(
    jar + _y * .004,
    _y,
    const [(0, .06), (.02, .072), (.13, .072), (.142, .05), (.146, .02)],
    0xFFB08A54,
    're_sweets',
    sides: 12,
    first: false,
  );
  r.as('clear', () {
    r.turned(
      jar,
      _y,
      const [(0, .078), (.2, .078), (.225, .055), (.24, .055)],
      0xFFCFD8D0,
      _plastic,
      sides: 12,
      first: false,
      last: false,
    );
  });
  r.turned(
    jar + _y * .241,
    _y,
    const [
      (0, .062),
      (.012, .062),
      (.02, .03),
      (.024, .012),
      (.04, .015),
      (.045, .008),
    ],
    _bright,
    _chrome,
    sides: 12,
  );
  // (Brown paper on its roll, a torn end hanging.)
  for (final x in [-.84, -.545]) {
    r.block(
      x - .008,
      top + .001,
      -.23,
      x + .008,
      top + .11,
      -.13,
      _soot,
      _steel,
      r: .003,
      but: {'y-'},
    );
  }
  r.turned(
    _v(-.825, top + .075, -.18),
    _x,
    const [(0, .056), (.265, .056)],
    0xFF9A7B52,
    _cloth,
    sides: 14,
  );
  r.sheet(
    4,
    2,
    (i, j) => _v(
      -.82 + .255 * i / 4,
      top + .024 - .021 * (1 - j / 2),
      -.122 + .11 * (1 - j / 2) + .008 * _n(i, 11) * (1 - j / 2),
    ),
    0xFF9A7B52,
    _cloth,
  );
}

/// A cup handle facing -z at [at].
void _knobOut(RealKit r, Vector3 at) => r.pipe(
  [
    at + _v(-.05, 0, .001),
    at + _v(-.045, 0, -.018),
    at + _v(.045, 0, -.018),
    at + _v(.05, 0, .001),
  ],
  .006,
  _brass,
  _chrome,
  sides: 6,
  ends: false,
);

// -------------------------------------------------------- the fruit crate

const _crateWood = 0xFF94754E, _fruit = 0xFF8C3B2C, _fruitOld = 0xFF7C6A34;

/// A slatted crate of apples, tipped toward the customer on a block; a
/// few have gone.
void _crate(RealKit r) {
  // (Built level, then leaned back on its prop.)
  final k = RealKit(ShapeKit());
  const w = .4, d = .27, h = .2;
  for (var i = 0; i < 5; i++) {
    final z = -d + .055 + i * .1075;
    k.block(
      -w + .013,
      0,
      z - .046,
      w - .013,
      .01,
      z + .046,
      _crateWood,
      _wood,
      r: .002,
      cell: .5,
    );
  }
  for (final s in [-1.0, 1.0]) {
    k.block(
      s < 0 ? -w : w - .0125,
      0,
      -d,
      s < 0 ? -w + .0125 : w,
      h + .02,
      d,
      _crateWood,
      _wood,
      r: .002,
      cell: .6,
    );
    for (final (a, b) in const [(.012, .095), (.115, .198)]) {
      k.block(
        -w - .002,
        a,
        s < 0 ? -d - .0105 : d + .0005,
        w + .002,
        b,
        s < 0 ? -d - .0005 : d + .0105,
        _crateWood,
        _wood,
        r: .002,
        cell: .5,
      );
    }
  }
  // (The apples: a full bed seen from above, a few heaped on it.)
  void apple(int i, double x, double y, double z) {
    final size = .037 + .006 * _n(i, 12);
    final tilt = _v(_n(i, 13) - .5, 1.1, _n(i, 14) - .5).normalized();
    final gone = i % 7 == 4;
    k.turned(
      _v(x, y, z) - tilt * size,
      tilt,
      [
        (size * .4, size * .78),
        (size * 1.05, size * 1.04),
        (size * 1.6, size * .82),
        (size * 1.82, size * .42),
        (size * 1.68, size * .08),
      ],
      gone ? _fruitOld : _fruit,
      'rl_leather',
      sides: 6,
      first: false,
    );
  }

  var i = 0;
  for (var a = 0; a < 8; a++) {
    for (var b = 0; b < 5; b++) {
      apple(
        i++,
        -.335 + a * .0955 + (b.isOdd ? .012 : -.012),
        .125 + .02 * _n(i, 15),
        -.205 + b * .1025,
      );
    }
  }
  // (The dark under them.)
  k.quad(
    _v(-w + .014, .1, d - .001),
    _v(w - .014, .1, d - .001),
    _v(w - .014, .1, -d + .001),
    _v(-w + .014, .1, -d + .001),
    0xFF3A2A1C,
    _wood,
  );
  k.done();
  const lean = .16;
  final at =
      Matrix4.translation(_v(0, .046 + .0035, .0)) * Matrix4.rotationX(lean);
  for (final p in k.k.parts) {
    r.k.parts.add(
      ShapePart(
        p.group,
        p.mesh,
        p.colour,
        at * p.transform,
        tex: p.tex,
        map: p.map,
      ),
    );
  }
  // (The prop at the back.)
  r.block(
    -.3,
    0,
    -.23,
    .3,
    .079,
    -.17,
    _crateWood,
    _wood,
    r: .004,
    but: {'y-'},
    cell: .7,
  );
}

/// The realistic things of a store.
final realStoreObjects = <RoomObjectType>[
  RoomObjectType(
    'reShelves',
    'Old store shelves',
    'Shop',
    3,
    1,
    1.72,
    realShape(_shelves),
    style: ObjectStyle.realistic,
    versionOf: 'twGondola',
  ),
  RoomObjectType(
    'reMagRack',
    'Wooden magazine rack',
    'Shop',
    2,
    1,
    1.64,
    realShape(_magRack),
    style: ObjectStyle.realistic,
    versionOf: 'twMagRack',
  ),
  RoomObjectType(
    'reCheckout',
    'Old shop counter',
    'Shop',
    4,
    2,
    1.43,
    realShape(_checkout),
    tags: const RoomTags(surfaceTop: 0.94, container: 'drawer'),
    style: ObjectStyle.realistic,
    versionOf: 'twCheckout',
  ),
  RoomObjectType(
    'reCrate',
    'Old fruit crate',
    'Shop',
    2,
    2,
    0.34,
    realShape(_crate),
    style: ObjectStyle.realistic,
    versionOf: 'hlFruitCrate',
  ),
];

/// Their colour slots.
const realStoreSlots = <String, List<ColourSlot>>{
  'reShelves': [
    ColourSlot('body', [_shelfPaint]),
    ColourSlot('trim', [_shelfWood]),
    ColourSlot('fabric', [_sackCloth]),
  ],
  'reMagRack': [
    ColourSlot('body', [_rackWood]),
    ColourSlot('metal', [_rackWire]),
  ],
  'reCheckout': [
    ColourSlot('body', [_counterWood]),
    ColourSlot('trim', [_counterTop]),
    ColourSlot('accent', [_regBody]),
    ColourSlot('metal', [_brass]),
  ],
  'reCrate': [
    ColourSlot('body', [_crateWood]),
    ColourSlot('accent', [_fruit]),
    ColourSlot('trim', [_fruitOld]),
  ],
};

RoomColourway _way(String id, String label, Map<String, int> c) =>
    RoomColourway(id, label, colours: c);

/// Their colourways.
final realStoreColourways = <String, List<RoomColourway>>{
  'reShelves': [
    _way('cream', 'Cream, dark boards', {
      'body': 0xFFB3A98E,
      'trim': 0xFF5A4030,
      'fabric': 0xFFA39478,
    }),
    _way('grey', 'Grey, pale boards', {
      'body': 0xFF62676A,
      'trim': 0xFF9C8058,
      'fabric': 0xFFB9AE94,
    }),
    _way('maroon', 'Maroon', {
      'body': 0xFF5E332C,
      'trim': 0xFF74553A,
      'fabric': 0xFF9E8E6C,
    }),
  ],
  'reMagRack': [
    _way('black', 'Black paint', {'body': 0xFF35322E, 'metal': 0xFFA39E92}),
    _way('pine', 'Pine', {'body': 0xFF94744E, 'metal': 0xFF7C786E}),
    _way('green', 'Old green paint', {'body': 0xFF5A6A56, 'metal': 0xFF8E8060}),
  ],
  'reCheckout': [
    _way('dark', 'Dark oak, nickel', {
      'body': 0xFF43332A,
      'trim': 0xFF5E4632,
      'accent': 0xFF2E2D2B,
      'metal': 0xFF9C988E,
    }),
    _way('green', 'Green paint, red register', {
      'body': 0xFF5A6A56,
      'trim': 0xFF8E6E48,
      'accent': 0xFF6A342A,
      'metal': 0xFF8E7440,
    }),
    _way('cream', 'Cream paint, green register', {
      'body': 0xFFB2A88C,
      'trim': 0xFF6E5038,
      'accent': 0xFF43564A,
      'metal': 0xFF94804E,
    }),
  ],
  'reCrate': [
    _way('green', 'Green apples', {
      'body': 0xFF8A7048,
      'accent': 0xFF76823C,
      'trim': 0xFF6E5030,
    }),
    _way('orange', 'Oranges', {
      'body': 0xFF9C8058,
      'accent': 0xFFB4682A,
      'trim': 0xFF6C6E50,
    }),
    _way('plum', 'Plums', {
      'body': 0xFF74583A,
      'accent': 0xFF4E2C40,
      'trim': 0xFF6A4234,
    }),
  ],
};
