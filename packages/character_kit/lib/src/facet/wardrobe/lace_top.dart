import 'dart:math' as math;

import '../body.dart';
import '../fit.dart';
import '../layer.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'crop_tops.dart' show paintMidriff, waistbandRow;
import 'fabric.dart';

const _white = 0xFFFFFFFF;

/// `top_lace_vneck`: a fitted top tucked in at the waist, a V neck edged
/// in lace, sleeves gathered a little at the shoulder and ending at the
/// elbow.
TopFit _fit(BodyForm f) {
  final b = f.base, u = f.unit;
  final hemY = f.y(1.55);
  final sh = f.shoulders;
  final chest = f.ring(f.y(3.05), ease: 1.06, add: 0.008);
  final under = f.outline(hemY);
  final hem = TorsoRing(
    hemY,
    under.w * 1.06 + 0.008 * u,
    under.front * 1.06 + 0.008 * u,
    under.back * 1.06 + 0.008 * u,
    square: 0.42,
  );
  return (
    torso: [
      hem,
      chest,
      TorsoRing(
        b.shoulderY - 0.012 * u,
        sh.w * 1.1,
        sh.front * 1.1,
        sh.back * 1.1,
      ),
      TorsoRing(
        b.neckY + 0.035 * u,
        b.neckR * 1.85,
        b.neckR * 1.75,
        b.neckR * 1.7,
      ),
    ],
    arm: [
      LimbRing(-0.1, f.upperArmR * 0.72, x: -0.05 * u),
      LimbRing(0.12, f.upperArmR * 1.42),
      LimbRing(0.5, f.upperArmR * 1.4),
      LimbRing(_sleeve, f.elbowR * 1.28),
      ...bareArm(f, _sleeve),
    ],
  );
}

/// Where the sleeve ends along the arm (1: the elbow).
const _sleeve = 0.92;

void _torso(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final top = s.torso.last.y, bottom = s.torso.first.y;
  double row(double y) => (top - y) / (top - bottom) * h;
  const tf = Tex.torsoFront;
  final fx = tf * w, bx = ((tf + 0.5) % 1) * w;
  final hem = row(topHemOf(s, s.spineY)), chest = row(s.chestY);
  final band = waistbandRow(s, row);
  paintSeatOf(p, s, math.max(hem + 1.8, band));
  paintMidriff(p, s, hem, band);
  final light = mixColor(c.top, _white, 0.42);
  final deep = mixColor(c.topShade, c.line, 0.35);
  p.rect(0, 0, w, hem, c.top);
  clothOver(
    p,
    s,
    'top',
    'jersey_dark_b',
    0,
    0,
    w,
    hem,
    c.top,
    c.topShade,
    light,
    strength: 0.25,
  );
  paintSideShade(p, tf, 0, hem, c.topShade);
  // Close to the body: soft pulls from the arms, gathering at the waist.
  paintWrapped(p, (o) {
    for (final d in [-1.0, 1.0]) {
      paintFold(
        p,
        o + fx + d * 12,
        chest - 1,
        o + fx + d * 8,
        chest + 3,
        c.topShade,
        light,
      );
      paintFold(
        p,
        o + fx + d * 6,
        hem - 6,
        o + fx + d * 4,
        hem - 1,
        c.topShade,
        light,
      );
      paintFold(
        p,
        o + bx + d * 7,
        hem - 7,
        o + bx + d * 5,
        hem - 1,
        c.topShade,
        light,
      );
    }
  });
  // The V at the front, edged in lace: a band of it either side,
  // scalloped where it meets the skin, the holes of its pattern in it.
  final vd = math.min(row(s.chestY + 0.45 * (s.shoulderY - s.chestY)), hem - 6);
  const half = 5.0;
  final lace = c.accent;
  final hole = mixColor(lace, c.top == lace ? c.topShade : c.top, 0.55);
  final skinLight = mixColor(c.skin, _white, 0.3);
  paintWrapped(p, (o) {
    p.poly([(o + fx - half, 0), (o + fx + half, 0), (o + fx, vd)], c.skin);
    // The collar bones, and shade at the V's point.
    p.line(o + fx - 3.6, 1.6, o + fx - 1, 2.4, skinLight);
    p.line(o + fx + 3.6, 1.6, o + fx + 1, 2.4, skinLight);
    p.ellipse(o + fx, vd - 2, 1.2, 2, c.skinShade, opacity: 0.6);
    for (final d in [-1.0, 1.0]) {
      final x0 = o + fx + d * half;
      final x1 = o + fx;
      p.poly([
        (x0, 0),
        (x0 + d * 2.6, 0),
        (x1 + d * 1.6, vd + 2.2),
        (x1, vd),
      ], lace);
      // Scallops into the skin and holes along the band.
      const n = 6;
      for (var i = 0; i <= n; i++) {
        final t = i / n;
        final x = x0 + (x1 - x0) * t, y = vd * t;
        p.ellipse(x - d * 0.5, y, 0.8, 0.7, lace);
        if (i < n) {
          p.rect(x + d * 1.2 - 0.4, y + 0.6, x + d * 1.2 + 0.4, y + 1.2, hole);
        }
      }
      p.line(x0 + d * 2.6, 0, x1 + d * 1.6, vd + 2.2, c.topShade);
    }
  });
  // A plain scoop at the back.
  paintWrapped(p, (o) {
    p.ellipse(o + bx, 0, 6, 1.4, c.skin);
    p.line(o + bx - 6, 0.4, o + bx + 6, 0.4, c.topShade);
  });
  paintCast(p, 0, 1.4, c.topShade, max: 0.4);
  // The hem, tucked in.
  p.rect(0, hem - 1, w, hem, c.topShade);
  p.rect(0, hem, w, hem + 0.8, deep);
}

void _arm(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.arm);
  final w = p.w, h = p.h;
  const af = Tex.armFront;
  final fx = af * w;
  final light = mixColor(c.top, _white, 0.42);
  final end = _sleeve / 2 * h;
  paintArmSkin(p, s, end);
  p.rect(0, 0, w, end, c.top);
  clothOver(
    p,
    s,
    'top',
    'jersey_dark_b',
    0,
    0,
    w,
    end,
    c.top,
    c.topShade,
    light,
    strength: 0.25,
  );
  paintSideShade(p, af, 0, end, c.topShade, inner: true, both: false);
  // Gathered at the shoulder: little tucks, the puff lit below them.
  for (var x = 0.0; x < w; x += 2.4) {
    p.line(x, 0, x + 0.3, 3, c.topShade);
  }
  paintWrapped(p, (o) {
    p.rect(o + fx - 3, 3.5, o + fx - 1.6, end - 3, light, opacity: 0.6);
  });
  // A turned hem at the elbow, the lace's edge peeping under it.
  p.rect(0, end - 2.2, w, end - 1.6, c.topShade);
  p.rect(0, end - 1.2, w, end, c.accent);
  for (var x = 0.6; x < w; x += 1.8) {
    p.rect(x, end - 0.8, x + 0.6, end - 0.3, c.topShade, opacity: 0.6);
  }
  p.tint(
    0,
    end,
    w,
    end + 2.5,
    c.skinShade,
    (x, y) => 1 - (y - end) / 2.5,
    max: 0.6,
  );
}

const topLaceVneck = TopPart(
  id: 'top_lace_vneck',
  label: 'Lace V-neck top',
  fit: _fit,
  paintTorso: _torso,
  paintArm: _arm,
  channels: [ColorChannel.top, ColorChannel.accent],
  defaultFinish: FabricFinish.redraw,
  colorways: [
    Colorway('White, white lace', {
      ColorChannel.top: 0xFFF4F2EE,
      ColorChannel.accent: 0xFFFFFFFF,
    }),
    Colorway('Butter, lilac lace', {
      ColorChannel.top: 0xFFF6E08A,
      ColorChannel.accent: 0xFFC8B0F0,
    }),
    Colorway('Sea glass, cream lace', {
      ColorChannel.top: 0xFF9ED8C8,
      ColorChannel.accent: 0xFFF6EEDC,
    }),
    Colorway('Black, red lace', {
      ColorChannel.top: 0xFF1E1E24,
      ColorChannel.accent: 0xFFC8202E,
    }),
  ],
);
