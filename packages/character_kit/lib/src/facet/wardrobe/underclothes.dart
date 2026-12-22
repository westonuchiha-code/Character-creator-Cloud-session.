import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../body.dart';
import '../fit.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'crop_tops.dart' show paintMidriff, waistbandRow;
import 'legwear.dart';
import 'patterns.dart';

const _white = 0xFFFFFFFF;

/// Underclothes and bare feet: what a character has on under everything
/// (the bare body a game dresses, `bare_body.dart`), and normal options
/// on any character too (a beach, a bath, first thing in the morning).
///
/// Tops: a bra, a vest, or nothing (braless). Bottoms: underwear
/// (briefs) or boxer shorts. Shoes: barefoot. All of them on every body:
/// which a character wears is the maker's choice.
///
/// The skin of a bare torso is painted exactly as a crop top's bare
/// midriff is (`paintMidriff`: the same skin, the same shade down the
/// sides, the same light down the front), from the neck to the waist,
/// so a bare chest, a bare back and a midriff are one skin. The torso is
/// skin tight and joins the seat below it with no step (`TopPart
/// .joinsSeat`); its rings fall on the lines the bare body is cut into
/// zones along ([underChestLine], [underShoulderDrop]; the arm at its
/// middle and the elbow; the leg at the knee and half way down the shin).

/// Where a bare torso's chest ends and its belly begins (the bra's
/// band), in [BodyForm.y]'s landmarks (2 the waist, 3 the chest).
const underChestLine = 2.62;

/// How far under the shoulder joint (body units: hips to neck) the
/// shoulder ring of a bare torso is: above it are the tops of the
/// shoulders and the neck.
const underShoulderDrop = 0.012;

/// Where along the leg a pair of boxer shorts ends (1: the knee).
const _boxerHemT = 0.42;

/// The waistband's height of the underwear (briefs) and of the boxers,
/// above the hip joints (body units).
const _briefsRise = 0.05, _boxersRise = 0.1;

// ------------------------------------------------------------------ tops

TopFit _topFit(BodyForm f) {
  final b = f.base, u = f.unit;
  final sh = f.shoulders;
  return (
    torso: [
      // (The seat comes up to here: `TopPart.joinsSeat`.)
      f.ring(f.y(underChestLine), add: 0.002, square: 0.4),
      f.ring(f.y(3.05), add: 0.003),
      f.ring(f.y(3.5), add: 0.002),
      TorsoRing(b.shoulderY - underShoulderDrop * u, sh.w, sh.front, sh.back),
      TorsoRing(
        b.neckY + 0.035 * u,
        b.neckR * 1.8,
        b.neckR * 1.7,
        b.neckR * 1.65,
      ),
    ],
    arm: [
      LimbRing(-0.1, f.upperArmR * 0.72, x: -0.05 * u),
      LimbRing(0.12, f.upperArmR),
      // (Rings at the upper arm's middle and the elbow: zone lines.)
      ...bareArm(f, 0.5),
    ],
  );
}

/// The row of the torso picture of [s] at height [y].
double Function(double y) _rows(FacetSpec s, double h) {
  final top = s.torso.last.y, bottom = s.torso.first.y;
  return (y) => (top - y) / (top - bottom) * h;
}

/// The height on [s] of the landmark [k] ([BodyForm.y]'s, on the spec's
/// own joints: the same place its rings were cut at, sliders and all).
double underLandmarkY(FacetSpec s, double k) {
  final ys = [s.legTopY, s.hipsY, s.spineY, s.chestY, s.shoulderY, s.neckY];
  if (k <= 0) return ys[0] + k * (ys[1] - ys[0]);
  if (k >= 5) return ys[5] + (k - 5) * (ys[5] - ys[4]);
  final i = k.floor();
  return ys[i] + (k - i) * (ys[i + 1] - ys[i]);
}

/// Bare skin on the torso picture from row [from] to [to], as the
/// midriff is painted ([paintMidriff], without its navel and the hem's
/// shadow): the skin, the shade down the sides and the light down the
/// front.
void paintBareTorsoSkin(Painter p, FacetSpec s, double from, double to) {
  if (to <= from) return;
  final c = s.palette;
  final w = p.w;
  const tf = Tex.torsoFront;
  final fx = tf * w;
  p.rect(0, from, w, to, c.skin);
  paintSideShade(p, tf, from, to, c.skinShade);
  final skinLight = mixColor(c.skin, _white, 0.3);
  paintWrapped(p, (o) {
    p.rect(o + fx - 2.6, from, o + fx - 1.2, to, skinLight);
  });
}

void _torso(Painter p, FacetSpec s, {required bool bra}) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final row = _rows(s, h);
  const tf = Tex.torsoFront;
  final fx = tf * w;
  final line = row(underLandmarkY(s, underChestLine));
  final chest = row(underLandmarkY(s, 3.0));
  final shoulder = row(s.shoulderY - underShoulderDrop * (s.neckY - s.hipsY));
  final band = waistbandRow(s, row);
  paintSeatOf(p, s, band);
  // The skin, neck to waistband: the chest as the midriff, the midriff
  // itself (navel and all) the very same as under a crop top.
  paintBareTorsoSkin(p, s, 0, line + 1.5);
  paintMidriff(p, s, line, band, cast: bra);
  final skinLight = mixColor(c.skin, _white, 0.35);
  final skinSoft = mixColor(c.skin, c.skinShade, 0.6);
  // Collar bones, the hollows under the arms, the neck's shadow.
  paintWrapped(p, (o) {
    p.rect(
      o + fx - 4,
      shoulder * 0.45,
      o + fx - 1,
      shoulder * 0.45 + 0.8,
      skinLight,
    );
    p.rect(
      o + fx + 1,
      shoulder * 0.45,
      o + fx + 4,
      shoulder * 0.45 + 0.8,
      skinLight,
    );
    for (final d in [-1.0, 1.0]) {
      p.ellipse(
        o + fx + d * w / 4,
        (shoulder + chest) / 2,
        2.4,
        math.max(1.5, (chest - shoulder) * 0.45),
        c.skinShade,
        opacity: 0.6,
      );
    }
  });
  paintCast(p, 0, 1.6, c.skinShade, max: 0.6);
  if (!bra) {
    // A bare chest: the soft edge under each side of it, and the shoulder
    // blades behind.
    final bx = ((tf + 0.5) % 1) * w;
    paintWrapped(p, (o) {
      for (final d in [-1.0, 1.0]) {
        p.path([
          (o + fx + d * 1.2, chest + 3.2),
          (o + fx + d * 4.5, chest + 3.8),
          (o + fx + d * 8, chest + 2.6),
        ], skinSoft);
        p.path([
          (o + bx + d * 3, shoulder + 3),
          (o + bx + d * 4.5, chest + 1),
          (o + bx + d * 7.5, chest + 2.5),
        ], skinSoft);
      }
    });
    return;
  }
  // The bra: a band round under the chest, two cups, straps over the
  // shoulders, hooks at the back. (Its edges run along the picture's
  // rows and columns, or round in the cups: no slanting lines to step.)
  final cup = c.top;
  final cupShade = c.topShade;
  final cupLight = mixColor(c.top, _white, 0.4);
  final trim = c.accent;
  final bandTop = (line - 2.6).roundToDouble();
  final ry = math.max(2.6, (line - chest) * 0.75);
  final cupY = bandTop - ry * 0.4;
  // Where the straps cross the tops of the shoulders.
  final over = (shoulder * 0.4).roundToDouble();
  final bx = fx + w / 2;
  double col(double x) => x.roundToDouble();
  paintWrapped(p, (o) {
    for (final d in [-1.0, 1.0]) {
      final cx = o + fx + d * 4.4;
      // The cup, bound in the trim (the band covers its lower half).
      p.ellipse(cx, cupY, 4.6, ry + 0.7, trim);
      p.ellipse(cx, cupY + 0.3, 3.8, ry, cup);
      p.ellipse(
        cx + d * 0.9,
        cupY + ry * 0.4,
        2.6,
        ry * 0.5,
        cupShade,
        opacity: 0.5,
      );
      p.ellipse(
        cx - d * 0.9,
        cupY - ry * 0.25,
        1.4,
        ry * 0.3,
        cupLight,
        opacity: 0.6,
      );
      // The strap: up from the cup, over the shoulder, down the back.
      final front = col(o + fx + d * 7);
      final back = col(o + fx + d * 25);
      final top = cupY - ry * 0.6;
      p.rect(front - 0.5, over, front + 0.5, top, trim);
      p.rect(
        math.min(front, back) - 0.5,
        over - 0.5,
        math.max(front, back) + 0.5,
        over + 0.5,
        trim,
      );
      p.rect(back - 0.5, over, back + 0.5, bandTop, trim);
    }
    // The hooks.
    p.rect(
      col(o + bx) - 1,
      bandTop + 0.6,
      col(o + bx) + 1,
      line - 0.6,
      shadeColor(trim, 0.8),
    );
  });
  p.rect(0, bandTop, w, line, cup);
  paintSideShade(p, tf, bandTop, line, cupShade, max: 0.7);
  p.rect(0, bandTop, w, bandTop + 0.6, trim);
  p.rect(0, line - 0.6, w, line, trim);
  // A little bow between the cups.
  paintWrapped(p, (o) {
    p.rect(col(o + fx) - 1, bandTop - 1, col(o + fx) + 1, bandTop, trim);
  });
}

/// A vest (a plain sleeveless undershirt): the cloth from a round
/// neck down over the waistband, wide straps, round armholes, ribbed
/// edges; bare arms.
void _vest(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final row = _rows(s, h);
  const tf = Tex.torsoFront;
  final fx = tf * w, bx = fx + w / 2;
  final u = s.neckY - s.hipsY;
  final chest = row(underLandmarkY(s, 3.0));
  final shoulder = row(s.shoulderY - underShoulderDrop * u);
  // The hem: over the top of the waistband (lower over underwear's).
  final briefs = FacetParts.bottomOf(s)?.id == 'under_briefs';
  final hem = row(s.hipsY + (briefs ? 0.035 : 0.07) * u).roundToDouble();
  paintSeatOf(p, s, hem);
  final rib = shadeColor(c.top, 0.9);
  // (Its own shade: plain cloth, whatever shade the character's top had.)
  final shade = shadeColor(c.top, 0.8);
  final skinSoft = mixColor(c.skin, c.skinShade, 0.5);
  p.rect(0, 0, w, hem, c.top);
  paintSideShade(p, tf, 0, hem, shade);
  paintWrapped(p, (o) {
    p.rect(
      o + fx - 2.6,
      0,
      o + fx - 1.2,
      hem,
      mixColor(c.top, _white, 0.3),
      opacity: 0.6,
    );
  });
  // The ribbed hem, and its shadow on the waistband.
  p.rect(0, hem - 2, w, hem, rib);
  ribKnit(p, hem - 2, hem, shadeColor(rib, 0.85), max: 0.4);
  // The neck (lower in front) and the armholes, bare and bound.
  final armDepth = shoulder + (chest - shoulder) * 0.9;
  paintWrapped(p, (o) {
    void hole(double cx, double rx, double ry) {
      p.ellipse(cx, 0, rx + 1, ry + 1, rib);
      p.ellipse(cx, 0, rx, ry, c.skin);
      p.ellipse(cx, 0, rx, ry * 0.5, skinSoft, opacity: 0.35);
    }

    hole(o + fx, 4.6, shoulder + (chest - shoulder) * 0.3);
    hole(o + bx, 4, shoulder + 1);
    for (final d in [-1.0, 1.0]) {
      hole(o + fx + d * w / 4, 6.6, armDepth);
    }
  });
  paintCast(p, 0, 1.6, c.skinShade, max: 0.6);
}

void _arm(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.arm);
  final w = p.w;
  paintArmSkin(p, s, 0);
  p.rect(0, 0, w, 2.2, mixColor(c.skin, _white, 0.35), opacity: 0.5);
}

// --------------------------------------------------------------- bottoms

List<LimbRing> _legFit(BodyForm f, {required bool boxers}) {
  LimbRing ring(double t, double r) =>
      legRing(f, t, r, v: (t / 2).clamp(0.0, 1.0));
  // (Rings at the knee and half way down the shin: zone lines.)
  List<LimbRing> bare(List<double> ts) => [
    for (final t in ts) ring(t, bareLegR(f, t)),
  ];
  if (!boxers) return bare(const [-0.12, 0.3, 0.7, 1.0, 1.32, 1.5, 1.7, 2.0]);
  return [
    ring(-0.12, f.thighR * 0.96),
    ring(0.2, f.thighR * 1.1),
    ring(_boxerHemT, bareLegR(f, _boxerHemT) * 1.16),
    ring(_boxerHemT, bareLegR(f, _boxerHemT)),
    ...bare(const [0.7, 1.0, 1.32, 1.5, 1.7, 2.0]),
  ];
}

SeatLook _seatLook(bool boxers) => SeatLook(
  cloth: boxers ? Cloth.twill : Cloth.lycra,
  waist: Waist.elastic,
  fly: boxers,
  pockets: false,
  backPockets: false,
  ridge: false,
  // (The waistband's row is worked out here: [_bandRow].)
  rise: -1,
);

/// The underwear's waistband row on the torso picture.
double _bandRow(FacetSpec s, double h, bool boxers) {
  final u = s.neckY - s.hipsY;
  return _rows(s, h)(s.hipsY + (boxers ? _boxersRise : _briefsRise) * u);
}

void _seat(Painter p, FacetSpec s, double from, {required bool boxers}) {
  final c = s.palette;
  final w = p.w, h = p.h;
  const tf = Tex.torsoFront;
  final fx = tf * w;
  final band = math.max(from, _bandRow(s, h, boxers));
  // Bare skin down to the waistband (the midriff going on).
  paintBareTorsoSkin(p, s, from, band);
  paintBottomSeat(p, s, band, _seatLook(boxers));
  final trim = bottomTrimOf(s, mixColor(c.bottom, _white, 0.75));
  // The elastic: the trim colour, ribbed.
  p.rect(0, band, w, band + 2.4, trim);
  ribKnit(p, band, band + 2.4, shadeColor(trim, 0.8), max: 0.4);
  p.rect(0, band + 2.4, w, band + 2.9, mixColor(c.bottomShade, c.line, 0.3));
  final row = _rows(s, h);
  if (boxers) {
    // Stripes down, between the waistband and the legs.
    for (var x = 1.0; x < w; x += 4) {
      p.rect(x, band + 2.9, x + 1.1, h, trim, opacity: 0.8);
    }
    // A button on the fly.
    paintWrapped(p, (o) {
      p.ellipse(o + fx + 1, band + 5, 0.7, 0.7, bottomMetalOf(s, _white));
    });
    return;
  }
  // Briefs: the leg openings rise from the crotch to the hips at the
  // sides (the skin under them), bound in the trim.
  final side = row(s.hipsY - 0.02 * (s.neckY - s.hipsY));
  final skinSoft = mixColor(c.skin, c.skinShade, 0.5);
  paintWrapped(p, (o) {
    for (final d in [-1.0, 1.0]) {
      final sx = fx + d * w / 4;
      final open = [
        (o + fx + d * 3, h),
        (o + sx - d * 2, side + 2),
        (o + sx, side),
        (o + sx + d * 2, side + 2),
        (o + fx + d * 28, h),
      ];
      p.poly([...open], c.skin);
      p.poly([...open], skinSoft, opacity: 0.4);
      p.path(open, trim, width: 0.9);
    }
  });
}

void _leg(Painter p, FacetSpec s, {required bool boxers}) {
  final c = s.palette;
  p.region(Tex.leg);
  final w = p.w, h = p.h;
  double row(double t) => t / 2 * h;
  if (!boxers) {
    paintLegSkin(p, s, 0, h, kneeRow: row(1));
    return;
  }
  const lf = Tex.legFront;
  final outer = (lf - 0.25) * w;
  final hem = row(_boxerHemT);
  final trim = bottomTrimOf(s, mixColor(c.bottom, _white, 0.75));
  paintLegSkin(p, s, hem + 1.7, h, kneeRow: row(1));
  p.rect(0, 0, w, hem, c.bottom);
  paintCloth(p, s, Cloth.twill, 0, 0, w, hem);
  paintSideShade(p, lf, 0, hem, c.bottomShade);
  for (var x = 1.0; x < w; x += 4) {
    p.rect(x, 0, x + 1.1, hem, trim, opacity: 0.8);
  }
  paintWrapped(p, (o) {
    // The side seam, and a fold from the crotch.
    p.rect(o + outer - 0.4, 0, o + outer + 0.4, hem, c.bottomShade);
    paintFold(
      p,
      o + lf * w + 2,
      1,
      o + lf * w + 4,
      hem - 2,
      c.bottomShade,
      mixColor(c.bottom, _white, 0.3),
    );
  });
  // A turned hem.
  p.rect(0, hem - 1.8, w, hem, shadeColor(c.bottom, 1.08));
  paintStitch(p, 0, hem - 2.1, w, hem - 2.1, c.bottomShade, on: 1.5);
  paintHemUnder(p, s, hem);
  paintCast(p, 0, 4, mixColor(c.bottomShade, c.line, 0.45), max: 0.6);
}

// ------------------------------------------------------------------ feet

ShoeFit _footFit(BodyForm f) {
  final b = f.base;
  return (
    len: b.footLen * 0.8,
    width: b.footW * 0.7,
    sole: b.ankleY * 0.1,
    height: b.ankleY * 1.15,
  );
}

/// A bare foot ([side] 1: the left): heel, arch and ball, the toes
/// slanting back from the big one on the inside, up to the ankle inside
/// the shin.
void _buildFoot(FacetBuilder b, FacetSpec s, double side) {
  final len = s.footLen, hw = s.footW / 2;
  final heelZ = -len * 0.24, toeZ = len * 0.76;
  const w = Wt(FJ.footL);
  final wt = side < 0 ? w.mirrored : w;
  // (+x: the outside of the left foot.)
  List<int> ring(double k, List<double> ys) {
    final pts = [
      (0.0, heelZ * (0.9 + 0.1 * k)),
      (hw * 0.72 * k, heelZ * 0.72),
      (hw * 0.96 * k, len * 0.3),
      (hw * 0.72 * k, toeZ * 0.86),
      (-hw * 0.2 * k, toeZ),
      (-hw * 0.82 * k, toeZ * 0.95),
      (-hw * 0.94 * k, len * 0.3),
      (-hw * 0.66 * k, heelZ * 0.72),
    ];
    return [
      for (var i = 0; i < 8; i++)
        b.vert(Vector3((s.footX + pts[i].$1) * side, ys[i], pts[i].$2), wt),
    ];
  }

  final sole = s.soleH, top = s.shoeH;
  final r0 = ring(0.9, List.filled(8, 0.0));
  final r1 = ring(1.0, List.filled(8, sole));
  // The top of the foot: high at the heel and the arch, low at the toes.
  final r2 = ring(0.84, [
    top * 0.56,
    top * 0.5,
    top * 0.34,
    top * 0.2,
    top * 0.24,
    top * 0.26,
    top * 0.46,
    top * 0.52,
  ]);
  // The ankle, inside the shin's last ring.
  final ankle = s.leg.isNotEmpty && s.leg.last.t > 1.9
      ? s.leg.last.rx * 0.9
      : hw * 0.55;
  final r3 = [
    for (var i = 0; i < 8; i++)
      () {
        final a = 2 * math.pi * i / 8;
        return b.vert(
          Vector3(
            (s.footX + math.sin(a) * ankle) * side,
            top,
            -0.004 - math.cos(a) * ankle,
          ),
          wt,
        );
      }(),
  ];
  (double, double) tx(int i) {
    final p = b.pos(i);
    return Tex.shoe.at(
      ((p.z - heelZ) / (toeZ - heelZ)).clamp(0.0, 1.0).toDouble(),
      (1 - p.y / (top * 1.18)).clamp(0.0, 1.0).toDouble(),
    );
  }

  final centre = Vector3(s.footX * side, top * 0.35, len * 0.2);
  void band(List<int> lo, List<int> up) {
    for (var k = 0; k < 8; k++) {
      final q = [lo[k], lo[(k + 1) % 8], up[(k + 1) % 8], up[k]];
      b.polyFacing(q, [for (final i in q) tx(i)], centre);
    }
  }

  b.polyFacing(r0, [for (final i in r0) tx(i)], centre);
  band(r0, r1);
  band(r1, r2);
  band(r2, r3);
  b.polyFacing(r3, [for (final i in r3) tx(i)], centre);
}

void _paintFoot(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.shoe);
  final w = p.w, h = p.h;
  final top = s.shoeH;
  double row(double y) => h * (1 - y / (top * 1.18));
  final skinLight = mixColor(c.skin, _white, 0.3);
  final skinSoft = mixColor(c.skin, c.skinShade, 0.6);
  p.fill(c.skin);
  // Lit along the top of the foot, shaded down its sides to the sole.
  p.tint(0, row(top * 0.5), w, h, c.skinShade, (x, y) {
    return (y - row(top * 0.5)) / (h - row(top * 0.5));
  }, max: 0.7);
  p.rect(
    w * 0.3,
    row(top * 0.62),
    w * 0.72,
    row(top * 0.5),
    skinLight,
    opacity: 0.6,
  );
  // The ankle bone, and the heel's curve.
  p.ellipse(w * 0.2, row(top * 0.85), 2.2, 1.6, skinLight, opacity: 0.7);
  p.rect(0, row(top * 0.4), w * 0.08, h, skinSoft, opacity: 0.5);
  // The sole: paler, with the edge where it turns under.
  final soleRow = row(s.soleH * 1.4);
  p.rect(0, soleRow, w, h, mixColor(c.skin, _white, 0.12));
  p.rect(0, soleRow, w, soleRow + 0.7, skinSoft);
  // The toes: their creases, and the nails at the tips.
  final toes = w * 0.84;
  for (var k = 0; k < 4; k++) {
    final x = toes + k * (w - toes) / 4;
    p.line(x, row(top * 0.3), x, soleRow, skinSoft);
  }
  p.line(toes - 1, row(top * 0.34), toes - 1, soleRow, c.skinShade);
  for (var k = 0; k < 4; k++) {
    final x = toes + (k + 0.5) * (w - toes) / 4;
    p.rect(
      x - 0.6,
      row(top * 0.3),
      x + 0.6,
      row(top * 0.2),
      mixColor(c.skin, _white, 0.5),
    );
  }
}

// ----------------------------------------------------------------- parts

/// The bra: a band under the chest, two cups, thin straps; the rest of
/// the torso bare.
final underBra = TopPart(
  id: 'under_bra',
  label: 'Underclothes: bra',
  fit: _topFit,
  joinsSeat: true,
  paintTorso: (p, s) => _torso(p, s, bra: true),
  paintArm: _arm,
  channels: const [ColorChannel.top, ColorChannel.accent],
  colorways: const [
    Colorway('Peach, plum trim', {
      ColorChannel.top: 0xFFFFB494,
      ColorChannel.accent: 0xFF6A2A5A,
    }),
    Colorway('Mint, raspberry trim', {
      ColorChannel.top: 0xFFA8EAD0,
      ColorChannel.accent: 0xFFD8306A,
    }),
    Colorway('Lemon, sky trim', {
      ColorChannel.top: 0xFFF6E46A,
      ColorChannel.accent: 0xFF5AB4F0,
    }),
    Colorway('White', {
      ColorChannel.top: 0xFFF4F2EE,
      ColorChannel.accent: 0xFFDCD8D2,
    }),
  ],
);

/// A vest: a plain sleeveless undershirt down over the waistband.
final underVest = TopPart(
  id: 'under_vest',
  label: 'Underclothes: vest',
  fit: _topFit,
  joinsSeat: true,
  paintTorso: _vest,
  paintArm: _arm,
  channels: const [ColorChannel.top],
  colorways: const [
    Colorway('White', {ColorChannel.top: 0xFFF4F2EE}),
    Colorway('Sky', {ColorChannel.top: 0xFF8CCBF2}),
    Colorway('Lemon', {ColorChannel.top: 0xFFF6E46A}),
    Colorway('Mint', {ColorChannel.top: 0xFFA8EAD0}),
  ],
);

/// No top: a bare chest (the torso and arms bare, skin to the
/// waistband).
final underBareChest = TopPart(
  id: 'under_bare_chest',
  label: 'Underclothes: bare chest',
  fit: _topFit,
  joinsSeat: true,
  paintTorso: (p, s) => _torso(p, s, bra: false),
  paintArm: _arm,
);

/// Underwear (briefs): cut high at the sides, an elastic waistband in
/// the trim colour; bare legs.
final underBriefs = BottomPart(
  id: 'under_briefs',
  label: 'Underclothes: underwear',
  fit: (f) => _legFit(f, boxers: false),
  seatEase: 1.02,
  paintLeg: (p, s) => _leg(p, s, boxers: false),
  paintSeat: (p, s, from) => _seat(p, s, from, boxers: false),
  channels: const [ColorChannel.bottom, ColorChannel.bottomTrim],
  colorways: const [
    Colorway('Peach, plum band', {
      ColorChannel.bottom: 0xFFFFB494,
      ColorChannel.bottomTrim: 0xFF6A2A5A,
    }),
    Colorway('Mint, raspberry band', {
      ColorChannel.bottom: 0xFFA8EAD0,
      ColorChannel.bottomTrim: 0xFFD8306A,
    }),
    Colorway('Lemon, sky band', {
      ColorChannel.bottom: 0xFFF6E46A,
      ColorChannel.bottomTrim: 0xFF5AB4F0,
    }),
    Colorway('White', {
      ColorChannel.bottom: 0xFFF4F2EE,
      ColorChannel.bottomTrim: 0xFFDCD8D2,
    }),
  ],
);

/// Boxer shorts: loose striped cotton legs to a third of the thigh, a
/// buttoned fly, an elastic waistband in the stripes' colour.
final underBoxers = BottomPart(
  id: 'under_boxers',
  label: 'Underclothes: boxer shorts',
  fit: (f) => _legFit(f, boxers: true),
  seatEase: 1.06,
  paintLeg: (p, s) => _leg(p, s, boxers: true),
  paintSeat: (p, s, from) => _seat(p, s, from, boxers: true),
  channels: const [ColorChannel.bottom, ColorChannel.bottomTrim],
  colorways: const [
    Colorway('Cobalt, tangerine stripe', {
      ColorChannel.bottom: 0xFF2A4AC8,
      ColorChannel.bottomTrim: 0xFFFF9A3A,
    }),
    Colorway('Cherry, cream stripe', {
      ColorChannel.bottom: 0xFFC8283A,
      ColorChannel.bottomTrim: 0xFFF6ECD4,
    }),
    Colorway('Lime, navy stripe', {
      ColorChannel.bottom: 0xFFB4E04A,
      ColorChannel.bottomTrim: 0xFF1E2A5A,
    }),
    Colorway('Grey marl, white stripe', {
      ColorChannel.bottom: 0xFFA4A6AE,
      ColorChannel.bottomTrim: 0xFFF2F2F2,
    }),
  ],
);

/// Bare feet.
const shoeBarefoot = ShoePart(
  id: 'shoe_barefoot',
  label: 'Barefoot',
  fit: _footFit,
  build: _buildFoot,
  paintShoe: _paintFoot,
  // (Painted in the skin: nothing of its own to colour.)
  channels: [ColorChannel.skin],
);

/// The underclothes (garments of the wardrobe), in the order the creator
/// lists them.
final List<FacetPart> underclothes = [
  underBra,
  underVest,
  underBriefs,
  underBoxers,
];

/// Nothing worn: a bare chest and bare feet (skin only: no colours or
/// colourways of their own, so not garments of the wardrobe).
final List<FacetPart> bareParts = [underBareChest, shoeBarefoot];
