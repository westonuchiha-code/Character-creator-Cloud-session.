import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../accessories.dart';
import '../body.dart';
import '../layer.dart' show torsoOutlineAt;
import '../mesh.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';

const _white = 0xFFFFFFFF, _black = 0xFF101014;

/// Where the blade's picture ends across [Tex.neckwear] (0..1): the knot's
/// is to the right of it.
const _bladeU = 0.66;

/// How many rows the blade is cut in down the chest (it follows the
/// clothes' surface: the chest, the belly).
const _rows = 9;

/// `neck_tie_skinny`: a long skinny necktie in fine stripes. A small
/// knot at the collar, the blade down the middle of the chest to the
/// waistband, cut to a point. It lies on whatever the torso wears (a
/// button shirt is buttoned to the top under it); its colour and its
/// stripes are its own.
void _build(FacetBuilder b, FacetSpec s) {
  final u = s.neckY - s.hipsY;
  // Off the cloth, so it sorts over it; the knot stands out further.
  const off = 0.013, knotOff = 0.026;
  final top = s.torso.last;
  // The knot: from just under the collar's fold to between its points.
  final shoulder = s.torso.length > 1 ? s.torso[s.torso.length - 2].y : top.y;
  final drop = math.max(top.y - shoulder, 0.06 * u);
  final kTop = top.y - drop * 0.2, kBot = top.y - drop * 0.95;
  final tipY = s.hipsY + 0.03 * u;
  Vector3 on(double x, double y, double lift) =>
      Vector3(x, y, chestSurface(s, x, y) + lift);
  int v(Vector3 p) => b.vert(p, torsoWeight(s, p.y));

  // The blade: two points a row, widening a little to the point.
  final y0 = kBot + 0.03 * u, y1 = tipY + 0.07 * u;
  // (Skinny: about a seventh of the chest across under the knot, a
  // fifth at the point.)
  final chestW = (torsoOutlineAt(s.torso, s.chestY) ?? top).w;
  double half(double t) => chestW * (0.15 + 0.06 * t);
  final rows = <(int, int, double)>[];
  for (var i = 0; i < _rows; i++) {
    final t = i / (_rows - 1);
    final y = y0 + (y1 - y0) * t;
    // (Over the highest of the surface here and halfway to the next row,
    // so the cloth never comes through between them.)
    final yn = y0 + (y1 - y0) * math.min(1, (i + 0.5) / (_rows - 1));
    final yp = y0 + (y1 - y0) * math.max(0, (i - 0.5) / (_rows - 1));
    final z =
        [
          chestSurface(s, 0, y),
          chestSurface(s, 0, yn),
          chestSurface(s, 0, yp),
        ].reduce(math.max) +
        off;
    final w = half(t);
    rows.add((v(Vector3(-w, y, z)), v(Vector3(w, y, z)), t));
  }
  final inside = Vector3(0, (y0 + y1) / 2, 0);
  // (Kept off the picture's last row: the page ends there.)
  const vEnd = 0.84;
  for (var i = 0; i + 1 < rows.length; i++) {
    final (l0, r0, t0) = rows[i];
    final (l1, r1, t1) = rows[i + 1];
    b.polyFacing(
      [l0, r0, r1, l1],
      [
        Tex.neckwear.at(0.02, t0 * vEnd),
        Tex.neckwear.at(_bladeU - 0.02, t0 * vEnd),
        Tex.neckwear.at(_bladeU - 0.02, t1 * vEnd),
        Tex.neckwear.at(0.02, t1 * vEnd),
      ],
      inside,
    );
  }
  // The point.
  final (l, r, _) = rows.last;
  final tip = v(on(0, tipY, off));
  b.polyFacing(
    [l, r, tip],
    [
      Tex.neckwear.at(0.02, vEnd),
      Tex.neckwear.at(_bladeU - 0.02, vEnd),
      Tex.neckwear.at(_bladeU / 2, 0.96),
    ],
    inside,
  );

  // The knot: wider at the top, a little fuller in the middle.
  final kw = chestW * 0.2, kb = chestW * 0.13;
  final ky = (kTop + kBot) / 2;
  final knot = [
    v(on(-kw, kTop, knotOff)),
    v(on(kw, kTop, knotOff)),
    v(on((kw + kb) / 2, ky, knotOff + 0.006)),
    v(on(kb, kBot, knotOff - 0.002)),
    v(on(-kb, kBot, knotOff - 0.002)),
    v(on(-(kw + kb) / 2, ky, knotOff + 0.006)),
  ];
  const ku = (_bladeU + 1) / 2, kh = (1 - _bladeU) / 2;
  b.polyFacing(knot, [
    Tex.neckwear.at(ku - kh * 0.9, 0.02),
    Tex.neckwear.at(ku + kh * 0.9, 0.02),
    Tex.neckwear.at(ku + kh * 0.62, 0.25),
    Tex.neckwear.at(ku + kh * 0.5, 0.48),
    Tex.neckwear.at(ku - kh * 0.5, 0.48),
    Tex.neckwear.at(ku - kh * 0.62, 0.25),
  ], Vector3(0, ky, 0));
}

void _paint(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.neckwear);
  final w = p.w, h = p.h;
  final tie = c.gearColor(ColorChannel.necklace, _ways.first.$2);
  final stripe = c.gearColor(ColorChannel.pendant, _ways.first.$3);
  final deep = mixColor(tie, _black, 0.35);
  final light = mixColor(tie, _white, 0.3);
  final bw = _bladeU * w;
  // The blade: fine stripes all the way down, the edges rolled under.
  p.rect(0, 0, bw, h, tie);
  for (var x = 1.5; x < bw - 1; x += 2.5) {
    p.rect(x, 0, x + 0.8, h, stripe);
    p.rect(x + 0.8, 0, x + 1.2, h, deep, opacity: 0.35);
  }
  p.rect(0, 0, 1.4, h, deep, opacity: 0.6);
  p.rect(bw - 1.4, 0, bw, h, deep, opacity: 0.6);
  p.rect(bw * 0.3, 0, bw * 0.42, h, light, opacity: 0.25);
  // Under the knot it is in its shadow.
  p.rect(0, 0, bw, 2.2, deep, opacity: 0.55);
  // The knot (its top half of the picture): the stripes slanting round
  // it, a dimple under it, shade at its sides.
  final kx = bw, kw = w - bw, kh = h * 0.5;
  p.rect(kx, 0, w, kh, tie);
  for (var d = -kh; d < kw; d += 2.5) {
    p.line(kx + d, kh, kx + d + kh * 0.7, 0, stripe, width: 0.8);
  }
  p.rect(kx, 0, w, 1, light, opacity: 0.6);
  p.rect(kx, 0, kx + 1.2, kh, deep, opacity: 0.5);
  p.rect(w - 1.2, 0, w, kh, deep, opacity: 0.5);
  p.rect(kx + kw * 0.42, kh - 3, kx + kw * 0.58, kh, deep, opacity: 0.6);
  p.rect(kx, kh - 0.8, w, kh, deep);
  p.rect(kx, kh, w, h, deep);
}

/// The colourways: name, the tie, its stripes.
const _ways = [
  ('Tangerine pinstripe', 0xFFE8782A, 0xFFF6A860),
  ('Teal, mustard stripes', 0xFF1F8F8F, 0xFFD9A441),
  ('Cherry, navy stripes', 0xFFC8203A, 0xFF1F2B8A),
  ('Lilac, mint stripes', 0xFFA888E0, 0xFFB8F0D0),
];

final neckTieSkinny = AccessoryPart(
  id: 'neck_tie_skinny',
  slot: PartSlot.neck,
  label: 'Skinny tie',
  build: _build,
  paint: _paint,
  channels: const [ColorChannel.necklace, ColorChannel.pendant],
  colorways: [
    for (final (name, tie, stripe) in _ways)
      Colorway(name, {
        ColorChannel.necklace: tie,
        ColorChannel.pendant: stripe,
      }),
  ],
);
