import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../accessories.dart';
import '../body.dart';
import '../fit.dart';
import '../layer.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'shirt_button.dart' show buildShirtCollar;

const _white = 0xFFFFFFFF;

/// `shirt_flannel_tied`: a plaid flannel shirt worn open over a plain
/// top, its fronts pulled together and tied in a knot at the waist (the
/// tails hanging from it), the sleeves rolled up past the elbow. The
/// plaid is the shirt's colour, crossed by bands of its accent and dark
/// lines; the top under it is the second colour.
TopFit _fit(BodyForm f) {
  final b = f.base, u = f.unit;
  final sh = f.shoulders;
  // The top under it is tucked into the trousers: snug at the hem.
  final hem = f.ring(b.hipsY + 0.03 * u, ease: 1.06, add: 0.006, square: 0.45);
  return (
    torso: [
      hem,
      // Pulled in where the fronts are tied.
      f.ring(f.y(_knotAt), ease: 1.1, add: 0.01, square: 0.45),
      f.ring(f.y(3.1), ease: 1.2, add: 0.012),
      TorsoRing(
        b.shoulderY - 0.012 * u,
        sh.w * 1.13,
        sh.front * 1.13,
        sh.back * 1.13,
      ),
      TorsoRing(
        b.neckY + 0.035 * u,
        b.neckR * 1.75,
        b.neckR * 1.65,
        b.neckR * 1.55,
      ),
    ],
    arm: [
      LimbRing(-0.1, f.upperArmR * 0.72, x: -0.05 * u),
      LimbRing(0.12, f.upperArmR * 1.45),
      LimbRing(0.9, f.elbowR * 1.6),
      // The roll: a fat band of cuff turned up.
      LimbRing(_roll - 0.08, f.foreArmR * 1.62),
      LimbRing(_roll, f.foreArmR * 1.72),
      ...bareArm(f, _roll),
    ],
  );
}

/// Where the knot is (the body's landmarks: 1 the hips, 2 the waist).
const _knotAt = 1.6;

/// Where the rolled sleeve ends along the arm (1: the elbow).
const _roll = 1.22;

/// The knot's height on [s].
double _knotY(FacetSpec s) => s.hipsY + (_knotAt - 1) * (s.spineY - s.hipsY);

/// The plaid at texel ([x], [y]): the ground, broad bands of the accent,
/// a narrower dark band and a fine light line, woven across and down.
int _plaid(FacetSpec s, double x, double y, {bool inside = false}) {
  final c = s.palette;
  final dark = mixColor(c.topShade, c.line, 0.55);
  int band(double t) {
    final m = (t % 16 + 16) % 16;
    if (m < 5) return 3; // broad accent
    if (m >= 8 && m < 10.5) return 2; // dark
    if (m >= 12.5 && m < 13.3) return 1; // fine light line
    return 0;
  }

  final a = band(x), b = band(y);
  final col = switch ((a, b)) {
    (3, 3) => mixColor(c.accent, _white, 0.2),
    (3, 2) || (2, 3) => mixColor(c.accent, dark, 0.45),
    (3, _) || (_, 3) => mixColor(c.accent, c.top, 0.3),
    (2, 2) => dark,
    (2, _) || (_, 2) => mixColor(c.top, dark, 0.55),
    (1, _) || (_, 1) => mixColor(c.top, _white, 0.55),
    _ => c.top,
  };
  // (Its wrong side, rolled out: faded.)
  return inside ? mixColor(col, _white, 0.35) : col;
}

void _torso(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final top = s.torso.last.y, bottom = s.torso.first.y;
  double row(double y) => (top - y) / (top - bottom) * h;
  const tf = Tex.torsoFront;
  final fx = tf * w;
  var hemY = s.hipsY;
  for (var i = 1; i < s.torso.length; i++) {
    if ((s.torso[i].y - s.torso[i - 1].y).abs() < 0.012) hemY = s.torso[i].y;
  }
  final hem = row(hemY), chest = row(s.chestY);
  final knot = row(_knotY(s));
  paintSeatOf(p, s, hem + 1.8);
  // The top under it: plain jersey, all the way down.
  final under = c.under;
  final underShade = mixColor(under, c.line, 0.18);
  p.rect(0, 0, w, hem, under);
  paintSideShade(p, tf, 0, hem, underShade);
  // How far the fronts stand apart at row [y]: a little at the collar,
  // wide over the chest, closing to the knot.
  double open(double y) {
    if (y <= chest) return 2.6 + (6.2 - 2.6) * (y / chest).clamp(0.0, 1.0);
    return 6.2 + (1.0 - 6.2) * ((y - chest) / (knot - chest)).clamp(0.0, 1.0);
  }

  double dist(double x) {
    final d = ((x - fx) % w + w) % w;
    return math.min(d, w - d);
  }

  p.texels(0, 0, w, knot, (tx, ty) {
    final x = tx + 0.5, y = ty + 0.5;
    if (dist(x) < open(y)) return null;
    return _plaid(s, tx.toDouble(), ty.toDouble());
  });
  paintSideShade(p, tf, 0, knot, c.topShade, max: 0.45);
  // The fronts' edges: a band of facing, buttons down the one, their
  // holes the other; and the gathered hem round the waist.
  final deep = mixColor(c.topShade, c.line, 0.5);
  for (var y = 0.0; y < knot; y += 0.5) {
    final o = open(y);
    p.rect(fx - o - 0.6, y, fx - o, y + 0.5, deep, opacity: 0.8);
    p.rect(fx + o, y, fx + o + 0.6, y + 0.5, deep, opacity: 0.8);
  }
  for (var y = 5.0; y < knot - 3; y += 6) {
    final o = open(y);
    p.ellipse(fx + o + 1.1, y, 0.5, 0.8, mixColor(c.top, _white, 0.5));
  }
  p.rect(0, knot - 1.2, w, knot, deep, opacity: 0.7);
  paintCast(p, knot, 2.2, underShade, max: 0.6);
  // The top's neckline in the open collar, its hem at the waistband.
  p.rect(fx - 2.6, 0, fx + 2.6, 1, mixColor(c.skin, c.line, 0.1));
  p.rect(fx - 2.4, 1, fx + 2.4, 2, c.skin);
  paintStitch(p, 0, hem - 1.6, w, hem - 1.6, underShade, on: 1.5);
  p.rect(0, hem - 0.6, w, hem, underShade);
  p.rect(0, hem, w, hem + 1.8, mixColor(underShade, c.line, 0.5));
}

void _arm(Painter p, FacetSpec s) {
  p.region(Tex.arm);
  final c = s.palette;
  final w = p.w, h = p.h;
  const af = Tex.armFront;
  final fx = af * w;
  final roll = _roll / 2 * h, band = (_roll - 0.08) / 2 * h - 2.4;
  paintArmSkin(p, s, roll);
  p.texels(
    0,
    0,
    w,
    roll,
    (tx, ty) =>
        _plaid(s, tx.toDouble(), ty.toDouble(), inside: ty + 0.5 > band),
  );
  final deep = mixColor(c.topShade, c.line, 0.5);
  paintSideShade(p, af, 0, roll, c.topShade, inner: true, both: false);
  paintWrapped(p, (o) {
    paintFold(
      p,
      o + fx + 3,
      5,
      o + fx + 5,
      band - 3,
      c.topShade,
      mixColor(c.top, _white, 0.3),
    );
  });
  // The roll's edges, and its shadow on the arm.
  p.rect(0, band - 0.6, w, band, deep);
  p.rect(0, roll - 0.6, w, roll, deep);
  paintCast(p, roll, 3, c.skinShade, max: 1);
  // (The collar is cut from the top rows: plaid, its fold dark.)
  p.rect(0, 0, w, 0.7, deep);
}

/// The knot at the waist, to the wearer's right of the middle, and its
/// two tails hanging from it, splayed. They lie on the clothes,
/// textured from the plaid at the back of the shirt.
void _knot(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  final y = _knotY(s);
  final chestW = (torsoOutlineAt(s.torso, s.chestY) ?? s.torso.last).w;
  final kx = -0.16 * chestW, kw = 0.3 * chestW, kh = 0.075 * u;
  final lowest = s.torso.first.y + 0.005;
  Vector3 on(double x, double yy, double lift) =>
      Vector3(x, yy, chestSurface(s, x, math.max(yy, lowest)) + lift);
  int v(Vector3 p) => b.vert(p, torsoWeight(s, p.y));
  // (The plaid behind: the back of the shirt, between chest and knot.)
  const bu = (Tex.torsoFront + 0.5) % 1;
  (double, double) tx(double du, double dv) =>
      Tex.torso.at(bu + du * 0.12, 0.12 + dv * 0.16);
  final inside = Vector3(0, y, 0);
  // The tails first (the knot is over their tops).
  for (final (side, splay) in [(1.0, 0.35), (-1.0, 0.5)]) {
    final top0 = on(kx + side * kw * 0.1, y, 0.014);
    final top1 = on(kx + side * kw * 0.75, y, 0.014);
    final dy = 0.2 * u * (side > 0 ? 1 : 0.85);
    final x0 = kx + side * kw * (0.1 + splay);
    final x1 = kx + side * kw * (0.75 + splay * 1.4);
    b.polyFacing(
      [
        v(top0),
        v(top1),
        v(on(x1, y - dy * 0.92, 0.014)),
        v(on(x0, y - dy, 0.014)),
      ],
      [tx(0, 0), tx(1, 0), tx(1, 1), tx(0, 1)],
      inside,
    );
  }
  // The knot: a squashed six-sided bulge.
  final rim = [
    for (var k = 0; k < 6; k++)
      () {
        final a = 2 * math.pi * k / 6;
        return v(on(kx + math.cos(a) * kw * 0.55, y + math.sin(a) * kh, 0.024));
      }(),
  ];
  b.polyFacing(rim, [
    for (var k = 0; k < 6; k++)
      tx(
        0.5 + 0.5 * math.cos(2 * math.pi * k / 6),
        0.5 + 0.5 * math.sin(2 * math.pi * k / 6),
      ),
  ], inside);
}

void _build(FacetBuilder b, FacetSpec s) {
  buildShirtCollar(b, s);
  _knot(b, s);
}

const shirtFlannelTied = TopPart(
  id: 'shirt_flannel_tied',
  label: 'Tied flannel shirt',
  fit: _fit,
  paintTorso: _torso,
  paintArm: _arm,
  buildExtra: _build,
  channels: [ColorChannel.top, ColorChannel.accent, ColorChannel.under],
  colorways: [
    Colorway('Red and cream over white', {
      ColorChannel.top: 0xFFB82030,
      ColorChannel.accent: 0xFFEADCC0,
      ColorChannel.under: 0xFFF6F4EE,
    }),
    Colorway('Teal and mustard over lilac', {
      ColorChannel.top: 0xFF1F8F8F,
      ColorChannel.accent: 0xFFD9A441,
      ColorChannel.under: 0xFFC8B4E8,
    }),
    Colorway('Hot pink and black over lemon', {
      ColorChannel.top: 0xFFFF4FA3,
      ColorChannel.accent: 0xFF2A2A34,
      ColorChannel.under: 0xFFF2E82C,
    }),
    Colorway('Cobalt and orange over white', {
      ColorChannel.top: 0xFF2E6CF0,
      ColorChannel.accent: 0xFFFF7A1A,
      ColorChannel.under: 0xFFF6F4EE,
    }),
  ],
);
