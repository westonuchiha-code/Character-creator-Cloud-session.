import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../fit.dart';
import '../mesh.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'socks.dart';

const _white = 0xFFFFFFFF;

/// `shoe_heel_low`: low-heeled pumps. A thin sole that rises to a short
/// block heel, a low-cut upper with a rounded toe, and the top of the
/// foot showing above it (in the skin, or in the tights if they are
/// worn).
ShoeFit _fit(BodyForm f) {
  final b = f.base;
  return (
    len: b.footLen * 0.98,
    width: b.footW * 0.86,
    sole: b.ankleY * 0.1,
    height: b.ankleY * 1.12,
  );
}

/// How high the heel lifts the back of the foot (of the shoe's height).
const _lift = 0.3;

/// The collar's height at the heel, the side and the toe (of the
/// shoe's height above the sole's top).
const _collar = (heel: 0.62, side: 0.48, toe: 0.66);

/// The band of the picture the foot is painted in (from its top).
const _footRows = 0.12;

void _build(FacetBuilder b, FacetSpec s, double side) {
  // Under wide trouser legs the shoe is built taller and wider (its
  // picture scales with it), so the hem has the instep to rest on as the
  // ankle bends; only the toe shows under the hem.
  final wide =
      trousersCoverShoe(s) ||
      s.leg.any((r) => r.t > 1.7 && r.rx > s.footW * 0.65);
  final len = s.footLen, hw = s.footW / 2 * (wide ? 1.3 : 1);
  final heelZ = -len * 0.3, toeZ = len * 0.7;
  const w = Wt(FJ.footL);
  final wt = side < 0 ? w.mirrored : w;
  List<int> ring(double k, List<double> ys, {double toeBack = 0}) {
    final tz = toeZ - toeBack;
    final pts = [
      (0.0, heelZ * (0.92 + 0.08 * k)),
      (hw * 0.8 * k, heelZ * 0.8),
      (hw * 0.96 * k, len * 0.22),
      (hw * 0.72 * k, tz * 0.93),
      (0.0, tz),
      (-hw * 0.72 * k, tz * 0.93),
      (-hw * 0.9 * k, len * 0.22),
      (-hw * 0.76 * k, heelZ * 0.8),
    ];
    return [
      for (var i = 0; i < 8; i++)
        b.vert(Vector3((s.footX + pts[i].$1) * side, ys[i], pts[i].$2), wt),
    ];
  }

  final sole = s.soleH, top = s.shoeH * (wide ? 1.4 : 1), lift = top * _lift;
  // Under the foot: high at the heel, down at the ball, the toe sprung.
  final under = [
    lift,
    lift,
    lift * 0.42,
    0.0,
    sole * 0.5,
    0.0,
    lift * 0.42,
    lift,
  ];
  final r0 = ring(0.92, under);
  final r1 = ring(1.0, [for (final y in under) y + sole]);
  double over(double y0, double k) => y0 + sole + (top - y0 - sole) * k;
  // (Cut higher under wide legs, where only the toe shows.)
  final cl = wide ? (heel: 0.88, side: 0.85, toe: 0.85) : _collar;
  final r2 = ring(0.94, [
    over(lift, cl.heel),
    over(lift, cl.heel * 0.92),
    over(lift * 0.42, cl.side),
    over(0, cl.toe),
    over(0, cl.toe * 0.96),
    over(0, cl.toe),
    over(lift * 0.42, cl.side),
    over(lift, cl.heel * 0.92),
  ], toeBack: len * 0.2);
  // The foot above it, up to the ankle.
  final ar = hw * (wide ? 0.9 : 0.66);
  final ay = top;
  final r3 = [
    for (var i = 0; i < 8; i++)
      () {
        final a = 2 * math.pi * i / 8;
        return b.vert(
          Vector3(
            (s.footX + math.sin(a) * ar) * side,
            ay,
            -0.004 - math.cos(a) * ar * 1.05,
          ),
          wt,
        );
      }(),
  ];
  (double, double) tx(int i) {
    final p = b.pos(i);
    return Tex.shoe.at(
      ((p.z - heelZ) / len).clamp(0.0, 1.0).toDouble(),
      (1 - p.y / (top * 1.18)).clamp(_footRows + 0.02, 1.0).toDouble(),
    );
  }

  (double, double) foot(int i) {
    final p = b.pos(i);
    return Tex.shoe.at(
      ((p.z - heelZ) / len).clamp(0.0, 1.0).toDouble(),
      _footRows * 0.5,
    );
  }

  final centre = Vector3(s.footX * side, sole + lift * 0.5, len * 0.2);
  void band(List<int> lo, List<int> up, (double, double) Function(int) uv) {
    for (var k = 0; k < 8; k++) {
      final q = [lo[k], lo[(k + 1) % 8], up[(k + 1) % 8], up[k]];
      b.polyFacing(q, [for (final i in q) uv(i)], centre);
    }
  }

  // The block heel under the back of the foot.
  final hz0 = heelZ * 0.86, hz1 = heelZ * 0.86 + len * 0.17;
  final hx = hw * 0.36;
  final heel = [
    for (final (x, z) in [
      (-hx, hz0),
      (hx, hz0),
      (hx * 0.9, hz1),
      (-hx * 0.9, hz1),
    ])
      for (final y in [0.0, lift])
        b.vert(Vector3((s.footX + x) * side, y, z), wt),
  ];
  final hc = Vector3(s.footX * side, lift * 0.5, (hz0 + hz1) / 2);
  final heelUv = Tex.shoe.at(0.1, 0.97);
  for (var k = 0; k < 4; k++) {
    final a = k * 2, c = ((k + 1) % 4) * 2;
    final q = [heel[a], heel[c], heel[c + 1], heel[a + 1]];
    b.polyFacing(q, [for (final _ in q) heelUv], hc);
  }
  final foot0 = [heel[0], heel[2], heel[4], heel[6]];
  b.polyFacing(foot0, [for (final _ in foot0) heelUv], hc);

  b.polyFacing(r0, [for (final i in r0) tx(i)], centre);
  band(r0, r1, tx);
  band(r1, r2, tx);
  band(r2, r3, foot);
  b.polyFacing(r3, [for (final i in r3) foot(i)], centre);
}

void _paint(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.shoe);
  final w = p.w, h = p.h;
  final top = s.shoeH, sole = s.soleH, lift = top * _lift;
  double row(double y) => h * (1 - y / (top * 1.18));
  // The foot: skin, or the tights over it.
  final (skin, skinShade) = tightsOf(s) ?? (c.skin, c.skinShade);
  final footEnd = h * (_footRows + 0.02);
  p.rect(0, 0, w, footEnd, skin);
  p.rect(0, footEnd * 0.6, w, footEnd, skinShade, opacity: 0.6);
  p.rect(w * 0.55, 0, w * 0.8, footEnd * 0.45, mixColor(skin, _white, 0.15));
  // The upper: glossy leather, a long light along its side, deep at the
  // collar's edge and down at the welt.
  final light = mixColor(c.shoe, _white, 0.55);
  final deep = mixColor(c.shoeShade, c.line, 0.4);
  p.rect(0, footEnd, w, h, c.shoe);
  // The collar's edge (its height along the foot, as built).
  final heelRow = row(lift + sole + (top - lift - sole) * _collar.heel);
  final sideRow = row(
    lift * 0.42 + sole + (top - lift * 0.42 - sole) * _collar.side,
  );
  final toeRow = row(sole + (top - sole) * _collar.toe);
  p.rect(0, footEnd, w, heelRow, deep);
  p.path([
    (0, heelRow),
    (w * 0.52, sideRow),
    (w * 0.94, toeRow),
    (w, toeRow),
  ], deep);
  final welt = row(sole + lift * 0.2);
  p.tint(
    0,
    heelRow,
    w,
    welt,
    c.shoeShade,
    (x, y) => (y - (welt - 4)) / 4,
    max: 0.7,
  );
  p.path([
    (w * 0.04, heelRow + 2),
    (w * 0.5, sideRow + 2.2),
    (w * 0.86, toeRow + 2),
  ], light);
  p.path([
    (w * 0.6, sideRow + 3.6),
    (w * 0.8, toeRow + 3.4),
  ], mixColor(c.shoe, _white, 0.3));
  // The sole and the heel, a line of shade where they meet the upper.
  final soleRow = row(sole + lift * 0.1);
  p.rect(0, soleRow, w, h, c.sole);
  p.rect(0, soleRow, w, soleRow + 0.8, mixColor(c.sole, c.line, 0.45));
  p.rect(0, h - 1.2, w, h, shadeColor(c.sole, 0.6));
}

const shoeHeelLow = ShoePart(
  id: 'shoe_heel_low',
  label: 'Low heels',
  fit: _fit,
  build: _build,
  paintShoe: _paint,
  triangles: 140,
  channels: [ColorChannel.shoe, ColorChannel.sole],
  colorways: [
    Colorway('Black patent', {
      ColorChannel.shoe: 0xFF1C1C22,
      ColorChannel.sole: 0xFF2A2A30,
    }),
    Colorway('Cherry, black heel', {
      ColorChannel.shoe: 0xFFC0202E,
      ColorChannel.sole: 0xFF1E1E24,
    }),
    Colorway('Lilac, white heel', {
      ColorChannel.shoe: 0xFFB49AE8,
      ColorChannel.sole: 0xFFF2F0EA,
    }),
    Colorway('Teal, tan heel', {
      ColorChannel.shoe: 0xFF1E8C8C,
      ColorChannel.sole: 0xFFC08A50,
    }),
  ],
);
