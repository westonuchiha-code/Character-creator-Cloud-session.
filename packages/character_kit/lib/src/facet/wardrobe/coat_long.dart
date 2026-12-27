import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../fit.dart';
import '../layer.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'fabric.dart';
import 'jacket_paint.dart';
import 'legwear.dart';

const _white = 0xFFFFFFFF;

/// `coat_long`: a wool coat to the hips, as long as the other jackets: an
/// open collar with lapels, set-in sleeves to the wrist. Worn open it is a
/// shell over another top; buttoned, the front edges meet.
TopFit _fit(BodyForm f) {
  final b = f.base, u = f.unit;
  final hemY = b.hipsY - 0.02 * u;
  final hip = f.hips, sh = f.shoulders;
  final hem = TorsoRing(
    hemY,
    math.max(hip.w * 1.22, b.legX + f.thighR * 1.15),
    math.max(hip.front * 1.25, f.thighR * 1.2),
    math.max(hip.back * 1.25, f.thighR * 1.2),
    square: 0.5,
  );
  return (
    torso: [
      hem,
      TorsoRing(
        hemY + 0.12 * u,
        hem.w * 1.04,
        hem.front * 1.04,
        hem.back * 1.04,
        square: 0.5,
      ),
      f.ring(f.y(3.1), ease: 1.4, add: 0.014, square: 0.45),
      TorsoRing(
        b.shoulderY - 0.01 * u,
        sh.w * 1.3,
        sh.front * 1.3,
        sh.back * 1.3,
        square: 0.3,
      ),
      TorsoRing(
        b.neckY + 0.025 * u,
        b.neckR * 2.3,
        b.neckR * 2.15,
        b.neckR * 2.05,
      ),
      // The collar, turned up a little at the back of the neck.
      TorsoRing(
        math.max(
          b.neckY + 0.07 * u,
          math.min(b.neckY + 0.11 * u, b.chinY + 0.004),
        ),
        b.neckR * 2.4,
        b.neckR * 2.2,
        b.neckR * 2.15,
      ),
    ],
    arm: [
      LimbRing(-0.1, f.upperArmR * 0.8, x: -0.05 * u),
      LimbRing(0.12, f.upperArmR * 1.7),
      LimbRing(1, f.elbowR * 1.85),
      LimbRing(1.6, f.foreArmR * 1.95),
      LimbRing(_cuff, f.wristR * 2.0),
      LimbRing(_cuff + 0.02, f.wristR * 1.4),
      LimbRing(2, f.wristR * 1.3),
    ],
  );
}

/// Where the sleeve ends along the arm (2: the wrist).
const _cuff = 1.9;

/// The cloth, collar to hem, on either picture.
void _body(JacketLay l, FacetSpec s, List<TorsoRing> rings) {
  final c = s.palette, p = l.p;
  // (By the body's own heights: the torso may have more rings than the
  // coat's own under it.)
  final hem = l.row(rings.first.y), top = l.row(rings.last.y);
  final chest = l.row(s.chestY), sh = l.row(s.shoulderY);
  final base = l.row(s.neckY);
  final light = mixColor(c.outer, _white, 0.3);
  final deep = mixColor(c.outerShade, c.line, 0.5);
  p.rect(0, top, p.w, hem, c.outer);
  clothOver(
    p,
    s,
    'outer',
    'wool_flannel',
    0,
    top,
    p.w,
    hem,
    c.outer,
    c.outerShade,
    light,
    strength: 0.7,
  );
  l.backPrint(s, (sh + chest) / 2 + 2, c.outer);
  // Shade down the sides; the back seam; the shoulders' seams.
  l.tint(
    top,
    hem,
    c.outerShade,
    (a, y) => 1 - ((a - 0.25).abs() - 0.04) / 0.09,
    max: 0.8,
  );
  l.line(0.5, base + 1, 0.5, hem, c.outerShade, width: 0.8);
  l.line(0.16, base + 1, 0.24, sh + 1, c.outerShade, width: 0.8);
  l.line(0.34, base + 1, 0.26, sh + 1, c.outerShade, width: 0.8);
  // The lapels: wide at the chest, narrowing to the top button.
  final waist = chest + (hem - chest) * 0.35;
  l.each((x) {
    p.poly([
      (x(0), base),
      (x(0.09), base),
      (x(0.08), (base + chest) / 2),
      (x(0.02), waist),
      (x(0), waist),
    ], c.trim);
    p.line(x(0.09), base, x(0.02), waist, deep);
    p.line(x(0.08), base + 0.5, x(0.01), waist - 1, light);
    // The notch between collar and lapel.
    p.line(x(0.07), base, x(0.085), base + 2.2, deep);
  });
  // Inside the collar.
  p.rect(0, top, p.w, top + 0.8, deep);
}

/// Buttoned: the whole coat on the torso picture.
void _torso(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final top = s.torso.last.y, bottom = s.torso.first.y;
  double row(double y) => (top - y) / (top - bottom) * h;
  final rings = jacketTopRings(s);
  final hem = row(rings.first.y);
  paintSeatOf(p, s, hem + 1.8);
  final l = JacketLay(p, false, row);
  _body(l, s, rings);
  final chest = row(s.chestY);
  final waist = chest + (hem - chest) * 0.35;
  // The edge of the front, and buttons beside it.
  l.line(0, waist, 0, hem, mixColor(c.outerShade, c.line, 0.5), width: 0.8);
  for (var k = 0; k < 3; k++) {
    final y = chest + (waist - chest) * (0.1 + 0.4 * k);
    l.band(0.1, 0.125, y, y + 1.4, c.trimShade);
  }
  final dark = mixColor(c.outerShade, c.line, 0.6);
  p.rect(0, 0, w, 0.9, dark);
  p.rect(0, hem, w, hem + 1.8, dark);
}

/// Open: half the coat on the shell's picture, and the facing inside its
/// front edge.
void _shell(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.outer);
  final rings = s.outer;
  final top = rings.last.y, bottom = rings.first.y;
  final l = JacketLay(p, true, (y) => (top - y) / (top - bottom) * p.h);
  _body(l, s, rings);
  final edge = shellEdgeU * p.w;
  p.rect(edge, 0, p.w, p.h, mixColor(c.outerShade, c.line, 0.4));
  p.rect(edge - 0.8, 0, edge + 0.2, p.h, mixColor(c.outerShade, c.line, 0.6));
}

void _arm(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.arm);
  final w = p.w, h = p.h;
  const af = Tex.armFront;
  final fx = af * w, back = (af + 0.5) * w;
  final light = mixColor(c.outer, _white, 0.3);
  final cuff = _cuff / 2 * h;
  p.fill(c.outer);
  clothOver(
    p,
    s,
    'outer',
    'wool_flannel',
    0,
    0,
    w,
    h,
    c.outer,
    c.outerShade,
    light,
    strength: 0.7,
  );
  paintSideShade(p, af, 0, h, c.outerShade, inner: true, both: false);
  paintWrapped(p, (o) {
    paintFold(
      p,
      o + fx - 4,
      h * 0.46,
      o + fx + 3,
      h * 0.5,
      c.outerShade,
      light,
    );
    p.line(o + back - 3, h * 0.47, o + back + 3, h * 0.5, c.outerShade);
    // A strap round the cuff, buckled at the outside.
    final y = cuff - 5;
    p.rect(o, y, o + w, y + 1.6, c.trim);
    p.rect(o + fx - 9, y - 0.3, o + fx - 7, y + 1.9, c.trimShade);
  });
  p.rect(0, 0, w, 1, c.outerShade);
  // The sleeve's end, and the dark inside it.
  p.rect(0, cuff - 0.8, w, cuff, mixColor(c.outerShade, c.line, 0.4));
  p.rect(0, cuff, w, h, mixColor(c.outerShade, c.line, 0.6));
}

const coatLong = TopPart(
  defaultFinish: FabricFinish.redraw,
  id: 'coat_long',
  label: 'Wool coat',
  fit: _fit,
  paintTorso: _torso,
  paintArm: _arm,
  paintShell: _shell,
  channels: [ColorChannel.outer, ColorChannel.trim],
  colorways: [
    Colorway('Black', {
      ColorChannel.outer: 0xFF1C1B20,
      ColorChannel.trim: 0xFF26252C,
    }),
    Colorway('Oxblood, plum lapels', {
      ColorChannel.outer: 0xFF5A1A22,
      ColorChannel.trim: 0xFF3A1A3A,
    }),
    Colorway('Moss, mustard lapels', {
      ColorChannel.outer: 0xFF4A5A2A,
      ColorChannel.trim: 0xFFC8962A,
    }),
    Colorway('Storm blue, rust lapels', {
      ColorChannel.outer: 0xFF2A3A5A,
      ColorChannel.trim: 0xFFB0502A,
    }),
  ],
);
