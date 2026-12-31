import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'fun_hats.dart';
import 'fun_hats2.dart';
import 'hats.dart';
import 'patterns.dart';

const _white = 0xFFFFFFFF;

/// Still more hats: a traffic cone, a burger, a striped stovepipe, a
/// captain's cap, a mushroom, a frog bucket hat, a denim sun hat, a brain
/// on a visor, a tall bowler and a slouchy leather hat.

/// The under side of a ring of quads from [inner] out to [outer] (seen
/// from below), from the texture row [v].
void _under(
  FacetBuilder b,
  HatBuilder h,
  List<int> inner,
  List<int> outer, {
  double v = hatVUnder,
}) {
  for (var k = 0; k < 8; k++) {
    final k1 = (k + 1) % 8;
    final q = [inner[k], inner[k1], outer[k1], outer[k]];
    b.polyFacing(q, [
      for (final _ in q) Tex.extra.at((k + 0.5) / 8, v),
    ], h.centre + Vector3(0, 0.6 * h.hh, 0));
  }
}

/// A brim's top from [inner] out to [outer], from the rows [v0]..[v1].
void _brimTop(
  FacetBuilder b,
  HatBuilder h,
  List<int> inner,
  List<int> outer,
  double v0,
  double v1,
) {
  for (var k = 0; k < 8; k++) {
    final k1 = (k + 1) % 8;
    final q = [inner[k], inner[k1], outer[k1], outer[k]];
    b.polyFacing(q, [
      Tex.extra.at(k / 8, v0),
      Tex.extra.at((k + 1) / 8, v0),
      Tex.extra.at((k + 1) / 8, v1),
      Tex.extra.at(k / 8, v1),
    ], h.centre - Vector3(0, 0.6 * h.hh, 0));
  }
}

/// Moves every point of [ring] by ([dx], [dy], [dz]) head heights.
void _shift(
  FacetBuilder b,
  HatBuilder h,
  List<int> ring,
  double dx,
  double dy, [
  double dz = 0,
]) {
  for (final i in ring) {
    b.pos(i).add(Vector3(dx * h.hh, dy * h.hh, dz * h.hh));
  }
}

/// A stiff peak out of the front of [band] (its points 2 to 5), [reach]
/// head heights long, [drop] lower at its edge: its top from the brim
/// rows, its under side from 0.9..0.99, an edge between.
void _peak(
  FacetBuilder b,
  HatBuilder h,
  List<int> band, {
  double reach = 0.34,
  double drop = 0.1,
}) {
  final hh = h.hh;
  final at = [
    for (final k in [2, 3, 4, 5]) b.pos(band[k]),
  ];
  final far = reach * hh, down = drop * hh;
  Vector3 out(Vector3 from, double x, double z) =>
      Vector3(x, from.y - down * z / far, from.z + z);
  final frontZ = math.max(at[1].z, at[2].z);
  final half = at[0].x.abs() * 1.02;
  final outer = [
    out(Vector3(0, at[1].y, frontZ), -half * 0.92, far * 0.84),
    out(Vector3(0, at[1].y, frontZ), -half * 0.55, far),
    out(Vector3(0, at[2].y, frontZ), half * 0.55, far),
    out(Vector3(0, at[2].y, frontZ), half * 0.92, far * 0.84),
  ];
  final poly = [
    for (final k in [2, 3, 4, 5]) band[k],
    for (final p in outer.reversed) b.vert(p, hatWt),
  ];
  (double, double) tx(int i, double v0, double v1) {
    final p = b.pos(i);
    final d = ((p.z - frontZ) / far).clamp(0.0, 1.0);
    return Tex.extra.at(
      (hatFront + p.x / (half * 2) * 0.36).clamp(0.0, 1.0),
      v0 + (v1 - v0) * d,
    );
  }

  final c = h.centre;
  b.polyFacing(poly, [
    for (final i in poly) tx(i, hatVBrim0, hatVBrim1),
  ], c - Vector3(0, 0.7 * hh, 0));
  final thick = Vector3(0, -0.026 * hh, 0);
  final below = [for (final i in poly) b.vert(b.pos(i) + thick, hatWt)];
  b.polyFacing(below, [
    for (final i in poly) tx(i, 0.9, 0.99),
  ], c + Vector3(0, 0.7 * hh, 0));
  for (var k = 3; k < poly.length; k++) {
    final k1 = (k + 1) % poly.length;
    b.polyFacing(
      [poly[k], poly[k1], below[k1], below[k]],
      [
        tx(poly[k], hatVBrim1 - 0.03, hatVBrim1 - 0.03),
        tx(poly[k1], hatVBrim1 - 0.03, hatVBrim1 - 0.03),
        tx(poly[k1], hatVBrim1, hatVBrim1),
        tx(poly[k], hatVBrim1, hatVBrim1),
      ],
      (b.pos(poly[1]) + b.pos(poly[2])) / 2.0 + thick / 2.0,
    );
  }
}

/// Felt: a few texels a little lighter or darker, over whatever is
/// painted there already.
void _felt(Painter p, double x0, double y0, double x1, double y1) {
  int at(double x, double y) => x.floor() * 7 + y.floor() * 13;
  p.tint(x0, y0, x1, y1, _white, (x, y) => at(x, y) % 5 == 0 ? 1 : 0, max: 0.1);
  p.tint(
    x0,
    y0,
    x1,
    y1,
    0xFF000000,
    (x, y) => at(x, y) % 7 == 3 ? 1 : 0,
    max: 0.1,
  );
}

// ---------------------------------------------------------------------------
// hat_traffic_cone

const _trafficLine = HatLine(0.9, tilt: 0.05, pad: 0.0);

/// A soft traffic cone: banded, standing tall on a square felt base.
void _buildTraffic(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final hh = s.head.height;
  final t = _trafficLine.tilt;
  // The square base: a felt board with a thick edge.
  final inner = h.ring(0.91, 0.62, 0, tilt: t, square: 0);
  final edge = h.ring(0.91, 1.3, 0, tilt: t, square: 1);
  final edgeLow = h.ring(0.86, 1.3, 0, tilt: t, square: 1);
  final innerLow = h.ring(0.86, 0.62, 0, tilt: t, square: 0);
  _brimTop(b, h, inner, edge, hatVBrim0, hatVBrim1);
  b.tube([edgeLow, edge], Tex.extra, [0.9, 0.87]);
  _under(b, h, innerLow, edgeLow);
  // The cone.
  final base = h.ring(0.91, 0.6, 0, tilt: t, square: 0);
  final mid = h.ring(1.5, 0.3, 0, tilt: t, square: 0);
  final tip = b.vert(Vector3(0, s.chinY + 2.08 * hh, -0.02 * hh), hatWt);
  b.tube([base, mid], Tex.extra, [hatVBand, 0.28]);
  final c = ringMid(b, mid);
  for (var k = 0; k < 8; k++) {
    final k1 = (k + 1) % 8;
    b.polyFacing(
      [mid[k], mid[k1], tip],
      [
        Tex.extra.at(k / 8, 0.28),
        Tex.extra.at((k + 1) / 8, 0.28),
        Tex.extra.at((k + 0.5) / 8, 0.01),
      ],
      c,
    );
  }
  h.lining(innerLow, _trafficLine, v: hatVUnder);
}

/// The picture row of a height (head heights over the chin) up the cone.
double _coneRow(double y, double h) {
  final v = y < 1.5
      ? hatVBand + (0.28 - hatVBand) * (y - 0.91) / (1.5 - 0.91)
      : 0.28 + (0.01 - 0.28) * (y - 1.5) / (2.08 - 1.5);
  return v * h;
}

void _paintTraffic(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  p.fill(c.hat);
  // Bands up the cone: base colour, stripe, base, stripe, base to the tip.
  for (final (y0, y1) in [(1.07, 1.27), (1.45, 1.68)]) {
    final r0 = _coneRow(y1, h), r1 = _coneRow(y0, h);
    p.rect(0, r0, w, r1, c.hatAccent);
    p.rect(0, r1 - 0.8, w, r1, shadeColor(c.hatAccent, 0.8));
  }
  _felt(p, 0, 0, w, hatVBand * h);
  paintSideShade(p, hatFront, 0, hatVBand * h, c.hatShade);
  // The base: felt, a darker edge, darker beneath.
  final y0 = hatVBrim0 * h, y1 = hatVBrim1 * h;
  _felt(p, 0, y0, w, y1);
  paintCast(p, y0, 3, c.hatShade, max: 0.6);
  p.rect(0, h * 0.86, w, h * 0.92, mixColor(c.hat, c.hatShade, 0.6));
  p.rect(0, h * 0.92, w, h, mixColor(c.hatShade, c.line, 0.4));
}

const hatTrafficCone = AccessoryPart(
  id: 'hat_traffic_cone',
  slot: PartSlot.head,
  label: 'Traffic cone hat',
  build: _buildTraffic,
  paint: _paintTraffic,
  hatLine: _trafficLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent],
  colorways: [
    Colorway('Black, yellow bands', {
      ColorChannel.hat: 0xFF222226,
      ColorChannel.hatAccent: 0xFFF2CC1E,
    }),
    Colorway('Orange, white bands', {
      ColorChannel.hat: 0xFFF26A1E,
      ColorChannel.hatAccent: 0xFFF4F2EA,
    }),
    Colorway('Violet, lime bands', {
      ColorChannel.hat: 0xFF5A2A9A,
      ColorChannel.hatAccent: 0xFFB8F23A,
    }),
    Colorway('Teal, coral bands', {
      ColorChannel.hat: 0xFF1E7A80,
      ColorChannel.hatAccent: 0xFFFF7A6A,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_burger

const _burgerLine = HatLine(0.84, tilt: 0.06, pad: 0.04);
const _lettuce = 0xFF5AB83A;

/// A soft burger: a bun, a frill of lettuce, the patty, a slice of cheese
/// with its corners hanging, and a domed top bun with seeds.
const _burgerRows = [0.62, 0.57, 0.52, 0.47, 0.42, 0.38, 0.34, 0.2, 0.04];

void _buildBurger(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final t = _burgerLine.tilt;
  List<int> ring(double y, double k, {double square = 0.05}) =>
      h.ring(y, k, 0.045, tilt: t, square: square);
  final bun0 = ring(0.8, 1.02);
  final bun1 = ring(0.88, 1.16);
  final leaf = ring(0.9, 1.42);
  for (var k = 0; k < 8; k += 2) {
    b.pos(leaf[k]).y -= 0.04 * h.hh;
  }
  final patty0 = ring(0.93, 1.24);
  final patty1 = ring(1.01, 1.26);
  final cheese = ring(1.03, 1.42, square: 0.9);
  for (var k = 1; k < 8; k += 2) {
    b.pos(cheese[k]).y -= 0.06 * h.hh;
  }
  final top0 = ring(1.07, 1.22);
  final swell = ring(1.26, 1.18);
  final top = ring(1.42, 0.76);
  b.tube(
    [bun0, bun1, leaf, patty0, patty1, cheese, top0, swell, top],
    Tex.extra,
    _burgerRows,
    capEnd: true,
    skip: (band, _) => band == 1 || band == 4,
  );
  // The under sides of the lettuce and the cheese: down, also where
  // their edges hang lower than what they lie on.
  for (final (lo, up, row) in [(bun1, leaf, 1), (patty1, cheese, 4)]) {
    for (var k = 0; k < 8; k++) {
      final k1 = (k + 1) % 8;
      b.polyFacing(
        [lo[k1], lo[k], up[k], up[k1]],
        [
          Tex.extra.at((k + 1) / 8, _burgerRows[row]),
          Tex.extra.at(k / 8, _burgerRows[row]),
          Tex.extra.at(k / 8, _burgerRows[row + 1]),
          Tex.extra.at((k + 1) / 8, _burgerRows[row + 1]),
        ],
        ringMid(b, up) + Vector3(0, h.hh, 0),
      );
    }
  }
  h.lining(bun0, _burgerLine, v: _burgerRows.first);
}

void _paintBurger(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  double r(int i) => _burgerRows[i] * h;
  p.fill(c.hat);
  // The bottom bun.
  p.rect(0, r(1), w, r(0) + 1, mixColor(c.hat, c.hatShade, 0.4));
  // The lettuce: its under side darker, its top frilled.
  p.rect(0, r(2), w, r(1), shadeColor(_lettuce, 0.7));
  p.rect(0, r(3), w, r(2), _lettuce);
  for (var x = 0.0; x < w; x += 3) {
    p.rect(x, r(3), x + 1.5, r(3) + 1, mixColor(_lettuce, _white, 0.35));
  }
  // The patty, and the cheese.
  p.rect(0, r(4), w, r(3), c.hatAccent);
  p.shape(
    0,
    r(4),
    w,
    r(3),
    (x, y) => (x * 5 + y * 3) % 4 == 0,
    shadeColor(c.hatAccent, 0.7),
  );
  p.rect(0, r(5), w, r(4), shadeColor(c.hatTrim, 0.8));
  p.rect(0, r(6), w, r(5), c.hatTrim);
  // The top bun: lighter at its shoulder, a crust, seeds.
  p.rect(0, r(6), w, r(6) + 1.2, mixColor(c.hat, _white, 0.35));
  p.rect(0, 0, w, r(7), mixColor(c.hat, c.hatShade, 0.25));
  paintSideShade(p, hatFront, r(6), r(7) + 4, c.hatShade, max: 0.7);
  final seed = mixColor(c.hat, _white, 0.82);
  for (var row = 0; row < 3; row++) {
    final y = 2.5 + row * (r(7) - 2) / 3;
    for (var x = (row * 3.0) % 7; x < w; x += 7) {
      p.rect(x, y, x + 1.4, y + 0.8, seed);
    }
  }
  p.rect(0, r(8) - 1, w, r(8) + 0.6, mixColor(c.hat, _white, 0.3));
}

const hatBurger = AccessoryPart(
  id: 'hat_burger',
  slot: PartSlot.head,
  label: 'Burger hat',
  build: _buildBurger,
  paint: _paintBurger,
  hatLine: _burgerLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent, ColorChannel.hatTrim],
  colorways: [
    Colorway('Classic', {
      ColorChannel.hat: 0xFFD8913A,
      ColorChannel.hatAccent: 0xFF5A2E1E,
      ColorChannel.hatTrim: 0xFFF2C21E,
    }),
    Colorway('Charcoal bun', {
      ColorChannel.hat: 0xFF3A3436,
      ColorChannel.hatAccent: 0xFF8A3A2A,
      ColorChannel.hatTrim: 0xFFFF8A1E,
    }),
    Colorway('Candy bun', {
      ColorChannel.hat: 0xFFF2A0C0,
      ColorChannel.hatAccent: 0xFF4A2418,
      ColorChannel.hatTrim: 0xFFF8E65A,
    }),
    Colorway('Blue moon bun', {
      ColorChannel.hat: 0xFF6A8AE0,
      ColorChannel.hatAccent: 0xFF3A1E2E,
      ColorChannel.hatTrim: 0xFFFFB0E0,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_stovepipe_striped

const _stoveLine = HatLine(0.86, tilt: 0.05, pad: 0.02);

/// A tall, soft striped stovepipe: it leans and wobbles a little, its
/// brim floppy.
void _buildStove(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final t = _stoveLine.tilt;
  final band = h.ring(0.87, 0.8, 0.02, tilt: t, square: 0.05);
  final r1 = h.ring(1.22, 0.83, 0.02, tilt: t, square: 0.05);
  final r2 = h.ring(1.56, 0.87, 0.02, tilt: t, square: 0.05);
  final top = h.ring(1.9, 0.92, 0.02, tilt: t, square: 0.05);
  _shift(b, h, r1, 0.015, 0);
  _shift(b, h, r2, 0.045, 0, -0.02);
  _shift(b, h, top, 0.08, 0, -0.03);
  // (Soft felt: the sides give a little; the top sits askew.)
  for (final (ring, d) in [(r1, 0.03), (r2, -0.03)]) {
    for (var k = 0; k < 8; k += 2) {
      final p = b.pos(ring[k]);
      p
        ..x *= 1 + d
        ..z *= 1 + d;
    }
  }
  for (var k = 0; k < 4; k++) {
    b.pos(top[k]).y -= 0.05 * h.hh;
  }
  final edge = h.ring(0.86, 1.34, 0.02, tilt: t, square: 0.05);
  for (var k = 0; k < 8; k++) {
    b.pos(edge[k]).y += (k.isEven ? 0.025 : -0.02) * h.hh;
  }
  b.tube(
    [band, r1, r2, top],
    Tex.extra,
    [hatVBand, 0.44, 0.24, 0.04],
    capEnd: true,
  );
  h.brim(band, edge);
  h.lining(band, _stoveLine);
}

void _paintStove(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  p.fill(c.hat);
  // Six wavy stripes, the base colour at the bottom.
  final step = (band - 1.5) / 6;
  for (var i = 1; i < 6; i += 2) {
    final y0 = band - (i + 1) * step, y1 = band - i * step;
    p.shape(0, y0 - 1, w, y1 + 1, (x, y) {
      final wob = 0.8 * math.sin(x * 2 * math.pi / w * 3 + i);
      return y >= y0 + wob && y < y1 + wob;
    }, c.hatAccent);
  }
  p.rect(0, 0, w, 1.6, mixColor(c.hat, _white, 0.2));
  _felt(p, 0, 0, w, h * hatVBrim1);
  paintSideShade(p, hatFront, 0, h * hatVBrim1, c.hatShade, max: 0.8);
  paintCast(p, band, 3, c.hatShade, max: 0.6);
  p.rect(0, h * hatVBrim1, w, h, mixColor(c.hat, c.hatShade, 0.7));
}

const hatStovepipe = AccessoryPart(
  id: 'hat_stovepipe_striped',
  slot: PartSlot.head,
  label: 'Striped stovepipe',
  build: _buildStove,
  paint: _paintStove,
  hatLine: _stoveLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent],
  colorways: [
    Colorway('Blue, white stripes', {
      ColorChannel.hat: 0xFF1E4EB0,
      ColorChannel.hatAccent: 0xFFF2F2F4,
    }),
    Colorway('Green, pink stripes', {
      ColorChannel.hat: 0xFF2E9A4A,
      ColorChannel.hatAccent: 0xFFF7A6C8,
    }),
    Colorway('Purple, orange stripes', {
      ColorChannel.hat: 0xFF6A2AA8,
      ColorChannel.hatAccent: 0xFFFF9A2A,
    }),
    Colorway('Black, lime stripes', {
      ColorChannel.hat: 0xFF222228,
      ColorChannel.hatAccent: 0xFFB8F23A,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_captain

const _captainLine = HatLine(0.79, tilt: 0.1, pad: 0.04);

/// A captain's cap: a dark band, a crown flaring out to a wide top that
/// lifts at the front, a glossy peak with leaves on it, a gold cord and a
/// plain badge.
void _buildCaptain(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final t = _captainLine.tilt;
  final band = h.ring(0.79, 1, 0.045, tilt: t);
  final bandTop = h.ring(0.9, 1.0, 0.045, tilt: t);
  final flare = h.ring(1.04, 1.2, 0.045, tilt: t, square: 0.1);
  final top = h.ring(1.1, 0.95, 0.045, tilt: t, square: 0.1);
  for (final ring in [flare, top]) {
    for (final k in [2, 3, 4, 5]) {
      b.pos(ring[k]).y += (k == 3 || k == 4 ? 0.07 : 0.04) * h.hh;
    }
  }
  b.tube(
    [band, bandTop, flare, top],
    Tex.extra,
    [hatVBand, 0.5, 0.2, 0.06],
    capEnd: true,
  );
  _peak(b, h, band, reach: 0.32, drop: 0.12);
  h.lining(band, _captainLine);
}

void _paintCaptain(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final fx = hatFront * w;
  final gold = c.hatTrim, goldDark = shadeColor(c.hatTrim, 0.65);
  p.fill(c.hat);
  // The crown: its flare lit on top, a seam round it.
  p.rect(0, 0.2 * h - 1, w, 0.2 * h + 0.6, mixColor(c.hat, _white, 0.35));
  p.rect(0, 0.06 * h, w, 0.2 * h - 1, mixColor(c.hat, _white, 0.15));
  paintSideShade(p, hatFront, 0, 0.5 * h, c.hatShade);
  // The band, with a gold cord across the front and its buttons.
  final b0 = 0.5 * h, b1 = hatVBand * h;
  p.rect(0, b0, w, b1 + 1, c.hatAccent);
  p.rect(0, b0, w, b0 + 0.8, c.hatAccentShade);
  paintWrapped(p, (o) {
    final x = o + fx;
    p.rect(x - 9, b0 + 2, x + 9, b0 + 3.4, gold);
    p.rect(x - 9, b0 + 3.4, x + 9, b0 + 4, goldDark);
    for (final d in [-9.5, 9.5]) {
      p.ellipse(x + d, b0 + 2.8, 1.2, 1.2, gold);
    }
    // The badge: a gold wreath round a dark middle, a gold point in it.
    final by = b0 - 4.5;
    p.ellipse(x, by, 4.2, 3.6, gold);
    p.ellipse(x, by, 2.8, 2.3, c.hatAccent);
    p.ellipse(x, by, 1, 1.2, gold);
    for (final d in [-1.0, 1.0]) {
      p.line(x + d * 3.6, by + 2.6, x + d * 5.2, by - 1.4, goldDark);
    }
  });
  // The peak: glossy, gold leaves along its front.
  final y0 = hatVBrim0 * h, y1 = hatVBrim1 * h;
  p.rect(0, y0, w, h, c.hatAccent);
  p.rect(0, y0 + 1, w, y0 + 1.8, mixColor(c.hatAccent, _white, 0.4));
  paintWrapped(p, (o) {
    final x = o + fx;
    for (var i = -4; i <= 4; i++) {
      if (i == 0) continue;
      final lx = x + i * 1.7, ly = y1 - 3 - (i.abs() < 2 ? 0 : 0.4);
      p.ellipse(lx, ly, 0.9, 1.4, gold);
    }
    p.rect(x - 7.5, y1 - 1.6, x + 7.5, y1 - 1, goldDark);
  });
  p.rect(0, h * 0.9, w, h, shadeColor(c.hatAccent, 0.6));
}

const hatCaptain = AccessoryPart(
  id: 'hat_captain',
  slot: PartSlot.head,
  label: "Captain's cap",
  build: _buildCaptain,
  paint: _paintCaptain,
  hatLine: _captainLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent, ColorChannel.hatTrim],
  colorways: [
    Colorway('Purple, gold', {
      ColorChannel.hat: 0xFF6A2AB8,
      ColorChannel.hatAccent: 0xFF1E1E24,
      ColorChannel.hatTrim: 0xFFE8B83A,
    }),
    Colorway('Cream, navy, gold', {
      ColorChannel.hat: 0xFFF2EAD8,
      ColorChannel.hatAccent: 0xFF22285E,
      ColorChannel.hatTrim: 0xFFE8B83A,
    }),
    Colorway('Teal, silver', {
      ColorChannel.hat: 0xFF1E8A8A,
      ColorChannel.hatAccent: 0xFF24242A,
      ColorChannel.hatTrim: 0xFFD8DCE2,
    }),
    Colorway('Hot pink, gold', {
      ColorChannel.hat: 0xFFF0408A,
      ColorChannel.hatAccent: 0xFF3A1430,
      ColorChannel.hatTrim: 0xFFF2CC4A,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_mushroom

const _mushLine = HatLine(0.84, tilt: 0.04, pad: 0.04);

/// A mushroom cap: a wide spotted dome, its rim curled down, gills under
/// it.
void _buildMushroom(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final t = _mushLine.tilt;
  final inner = h.ring(0.86, 0.98, 0.045, tilt: t, square: 0);
  final rim = h.ring(0.76, 1.62, 0.045, tilt: t, square: 0);
  final swell = h.ring(0.98, 1.52, 0.045, tilt: t, square: 0);
  final shoulder = h.ring(1.2, 1.14, 0.045, tilt: t, square: 0);
  final top = h.ring(1.33, 0.56, 0.045, tilt: t, square: 0);
  b.tube(
    [rim, swell, shoulder, top],
    Tex.extra,
    [hatVBand, 0.46, 0.24, 0.06],
    capEnd: true,
  );
  // The gills: from round the head out to the rim, seen from below.
  for (var k = 0; k < 8; k++) {
    final k1 = (k + 1) % 8;
    final q = [inner[k], inner[k1], rim[k1], rim[k]];
    b.polyFacing(q, [
      Tex.extra.at(k / 8, hatVBrim0),
      Tex.extra.at((k + 1) / 8, hatVBrim0),
      Tex.extra.at((k + 1) / 8, hatVBrim1),
      Tex.extra.at(k / 8, hatVBrim1),
    ], h.centre + Vector3(0, 0.6 * h.hh, 0));
  }
  h.lining(inner, _mushLine, v: hatVUnder);
}

void _paintMushroom(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  p.fill(c.hat);
  p.rect(0, 0, w, 0.24 * h, mixColor(c.hat, _white, 0.15));
  paintSideShade(p, hatFront, 0, band, c.hatShade);
  // Spots, round and of every size.
  const spots = [
    (0.06, 0.5, 2.4),
    (0.2, 0.3, 3.2),
    (0.33, 0.52, 2.2),
    (0.44, 0.28, 3.6),
    (0.47, 0.5, 1.8),
    (0.58, 0.44, 2.8),
    (0.7, 0.24, 2.4),
    (0.78, 0.52, 2.6),
    (0.9, 0.34, 3.0),
    (0.3, 0.12, 2.0),
    (0.62, 0.1, 2.2),
    (0.95, 0.08, 1.8),
  ];
  paintWrapped(p, (o) {
    for (final (u, v, r) in spots) {
      p.ellipse(o + u * w, v * h, r * 1.2, r * 0.8, c.hatAccent);
      p.rect(
        o + u * w - r * 0.6,
        v * h - r * 0.6,
        o + u * w,
        v * h - r * 0.3,
        mixColor(c.hatAccent, _white, 0.6),
      );
    }
  });
  // The rim, curled under; the gills.
  p.rect(0, band - 1.4, w, band + 1, c.hatShade);
  final y0 = hatVBrim0 * h, y1 = hatVBrim1 * h;
  final gill = mixColor(c.hatAccent, c.hat, 0.12);
  p.rect(0, y0, w, h, gill);
  for (var x = 0.0; x < w; x += 2) {
    p.rect(x, y0, x + 0.7, y1, shadeColor(gill, 0.75));
  }
  paintCast(p, y0, 3, shadeColor(gill, 0.6), max: 0.8);
}

const hatMushroom = AccessoryPart(
  id: 'hat_mushroom',
  slot: PartSlot.head,
  label: 'Mushroom cap',
  build: _buildMushroom,
  paint: _paintMushroom,
  hatLine: _mushLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent],
  colorways: [
    Colorway('Red, white spots', {
      ColorChannel.hat: 0xFFD8262A,
      ColorChannel.hatAccent: 0xFFF6F2EA,
    }),
    Colorway('Violet, lime spots', {
      ColorChannel.hat: 0xFF6A2AA8,
      ColorChannel.hatAccent: 0xFFC8F24A,
    }),
    Colorway('Sky, butter spots', {
      ColorChannel.hat: 0xFF4AA8E8,
      ColorChannel.hatAccent: 0xFFFFE680,
    }),
    Colorway('Black, pink spots', {
      ColorChannel.hat: 0xFF222228,
      ColorChannel.hatAccent: 0xFFFF8AC8,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_frog_bucket

const _frogLine = HatLine(0.8, tilt: 0.04, pad: 0.04);

/// The row of the hat picture the frog's eyes are drawn from: rim, white,
/// pupil, along it.
const _eyeRow = 0.89;

/// A bucket hat that is a frog: two eyes up on its crown, a stitched
/// smile across the front.
void _buildFrog(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final hh = s.head.height;
  final t = _frogLine.tilt;
  final band = h.ring(0.8, 1, 0.045, tilt: t);
  final crown = h.ring(1.0, 0.9, 0.045, tilt: t);
  final top = h.ring(1.09, 0.62, 0.045, tilt: t);
  final edge = h.ring(0.69, 1.46, 0.045, tilt: t + 0.04, square: 0.05);
  b.tube([band, crown, top], Tex.extra, [hatVBand, 0.24, 0.04], capEnd: true);
  h.brim(band, edge);
  // The eyes: a bump each, looking forward and up.
  for (final k in [3, 4]) {
    final side = b.pos(top[k]).x.sign;
    final at = b.pos(top[k]) * 0.55 + b.pos(crown[k]) * 0.45;
    final axis = Vector3(side * 0.25, 0.75, 0.62).normalized();
    final u = axis.cross(Vector3(1, 0, 0))..normalize();
    final v = axis.cross(u)..normalize();
    final r = 0.18 * hh;
    List<int> loop(double back, double k) => [
      for (var i = 0; i < 6; i++)
        b.vert(
          at +
              axis * (back * hh) +
              u * (math.cos(2 * math.pi * i / 6) * r * k) +
              v * (math.sin(2 * math.pi * i / 6) * r * k),
          hatWt,
        ),
    ];
    final foot = loop(-0.03, 0.85);
    final ring = loop(0.07, 1.0);
    final apex = b.vert(at + axis * (0.15 * hh), hatWt);
    for (var i = 0; i < 6; i++) {
      final i1 = (i + 1) % 6;
      b.polyFacing(
        [foot[i], foot[i1], ring[i1], ring[i]],
        [for (var q = 0; q < 4; q++) Tex.extra.at(0.005, _eyeRow)],
        at,
      );
      b.polyFacing(
        [ring[i], ring[i1], apex],
        [
          Tex.extra.at(0.022, _eyeRow),
          Tex.extra.at(0.022, _eyeRow),
          Tex.extra.at(0.11, _eyeRow),
        ],
        at,
      );
    }
  }
  h.lining(band, _frogLine);
}

void _paintFrog(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final fx = hatFront * w, band = hatVBand * h;
  paintCrownBase(p, c);
  // The smile: a long stitched curve, a tick at each end.
  paintWrapped(p, (o) {
    final x = o + fx;
    final pts = [
      for (var i = -5; i <= 5; i++)
        (x + i * 1.9, band - 10 + 2.2 * (1 - (i / 5) * (i / 5))),
    ];
    p.path(pts, c.hatAccent, width: 1.4);
    for (final d in [-1.0, 1.0]) {
      p.line(x + d * 9.5, band - 11.5, x + d * 9.5, band - 8.5, c.hatAccent);
    }
  });
  // The brim: rows of stitching; under it, darker.
  final y0 = hatVBrim0 * h, y1 = hatVBrim1 * h;
  for (var y = y0 + 2; y < y1; y += 3) {
    paintStitch(p, 0, y, w, y, mixColor(c.hat, c.hatShade, 0.6), on: 1.5);
  }
  p.rect(0, h * hatVUnder - 1, w, h, mixColor(c.hat, c.hatShade, 0.7));
  // The eyes, along one row: the crown's colour, a dark rim, white, the
  // pupil.
  final ey = _eyeRow * h;
  double x(double u) => 0.3 + u * (w - 0.6);
  p.rect(0, ey - 1, x(0.02), ey + 1, c.hat);
  p.rect(x(0.02), ey - 1, x(0.035), ey + 1, c.hatAccent);
  p.rect(x(0.035), ey - 1, x(0.08), ey + 1, 0xFFF4F2EA);
  p.rect(x(0.08), ey - 1, x(0.13), ey + 1, mixColor(c.hatAccent, c.line, 0.6));
}

const hatFrogBucket = AccessoryPart(
  id: 'hat_frog_bucket',
  slot: PartSlot.head,
  label: 'Frog bucket hat',
  build: _buildFrog,
  paint: _paintFrog,
  hatLine: _frogLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent],
  colorways: [
    Colorway('Frog green', {
      ColorChannel.hat: 0xFF5CC83A,
      ColorChannel.hatAccent: 0xFF24461A,
    }),
    Colorway('Poison blue', {
      ColorChannel.hat: 0xFF2A7AE0,
      ColorChannel.hatAccent: 0xFF101830,
    }),
    Colorway('Strawberry', {
      ColorChannel.hat: 0xFFE03A3A,
      ColorChannel.hatAccent: 0xFF1E2A7A,
    }),
    Colorway('Golden', {
      ColorChannel.hat: 0xFFF2C21E,
      ColorChannel.hatAccent: 0xFF3A2A10,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_denim_sun

const _sunLine = HatLine(0.8, tilt: 0.02, pad: 0.05);

/// A denim sun hat: a round crown and a very wide, soft brim that hangs
/// low all round and longest at the back, rows of stitching round it.
void _buildSun(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final t = _sunLine.tilt;
  final band = h.ring(0.8, 1.0, 0.05, tilt: t);
  final crown = h.ring(1.04, 0.92, 0.05, tilt: t);
  final top = h.ring(1.15, 0.58, 0.05, tilt: t);
  b.tube([band, crown, top], Tex.extra, [hatVBand, 0.22, 0.04], capEnd: true);
  final mid = h.ring(0.68, 1.5, 0.05, tilt: t, square: 0);
  final edge = h.ring(0.46, 1.95, 0.05, tilt: t, square: 0);
  // (Longer behind, over the neck; a soft wave all round.)
  for (final (k, d) in [(0, -0.12), (7, -0.12), (1, -0.06), (6, -0.06)]) {
    b.pos(edge[k]).y += d * h.hh;
    b.pos(mid[k]).y += d * 0.4 * h.hh;
  }
  for (var k = 0; k < 8; k++) {
    b.pos(edge[k]).y += (k.isEven ? 0.02 : -0.02) * h.hh;
  }
  // (Lifted in front, so the eyes show under it.)
  for (final (k, d) in [(3, 0.16), (4, 0.16), (2, 0.08), (5, 0.08)]) {
    b.pos(edge[k]).y += d * h.hh;
    b.pos(mid[k]).y += d * 0.4 * h.hh;
  }
  const half = (hatVBrim0 + hatVBrim1) / 2;
  _brimTop(b, h, band, mid, hatVBrim0, half);
  _brimTop(b, h, mid, edge, half, hatVBrim1);
  _under(b, h, band, mid);
  _under(b, h, mid, edge);
  h.lining(band, _sunLine);
}

void _paintSun(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  final thread = mixColor(c.hatAccent, c.hat, 0.4);
  p.fill(c.hat);
  denimSpeckle(p, 0, 0, w, h, mixColor(c.hat, _white, 0.4));
  paintSideShade(p, hatFront, 0, band, c.hatShade);
  // The crown: six stitched seams, a stitched ring above the brim.
  for (var i = 0; i < 6; i++) {
    final x = (hatFront * w + (i + 0.5) * w / 6) % w;
    p.rect(x - 0.4, 0, x + 0.4, band, c.hatShade);
    paintStitch(p, x + 1, 1, x + 1, band - 1, thread, on: 1, off: 1.2);
  }
  paintStitch(p, 0, band - 2, w, band - 2, thread, on: 1.2);
  // The brim: rows of stitching all the way out; a bound edge.
  final y0 = hatVBrim0 * h, y1 = hatVBrim1 * h;
  paintCast(p, y0, 2.5, c.hatShade, max: 0.6);
  for (var y = y0 + 2; y < y1 - 1; y += 2.2) {
    paintStitch(p, 0, y, w, y, thread, on: 1.2, off: 1);
  }
  p.rect(0, y1 - 1, w, y1 + 1, mixColor(c.hat, c.hatShade, 0.5));
  p.rect(0, h * 0.92, w, h, mixColor(c.hat, c.hatShade, 0.6));
}

const hatDenimSun = AccessoryPart(
  id: 'hat_denim_sun',
  slot: PartSlot.head,
  label: 'Denim sun hat',
  build: _buildSun,
  paint: _paintSun,
  hatLine: _sunLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent],
  colorways: [
    Colorway('Mid denim, tan thread', {
      ColorChannel.hat: 0xFF4A6EA8,
      ColorChannel.hatAccent: 0xFFD8A048,
    }),
    Colorway('Black denim, red thread', {
      ColorChannel.hat: 0xFF2A2A30,
      ColorChannel.hatAccent: 0xFFD83A3A,
    }),
    Colorway('Pink denim, white thread', {
      ColorChannel.hat: 0xFFE88AB0,
      ColorChannel.hatAccent: 0xFFF4F2EA,
    }),
    Colorway('Bleached mint, navy thread', {
      ColorChannel.hat: 0xFFA8DCC8,
      ColorChannel.hatAccent: 0xFF22285E,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_brain_visor

const _visorLine = HatLine(0.8, tilt: 0.04, pad: 0.03);

/// The brain, worn on a sun visor: a plastic band round the head, a peak,
/// and the brain wobbling where the crown would be.
void _buildBrainVisor(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final t = _visorLine.tilt;
  final band = h.ring(0.8, 1.0, 0.03, tilt: t);
  final bandTop = h.ring(0.94, 1.0, 0.03, tilt: t);
  final lip = h.ring(0.94, 0.86, 0, tilt: t);
  // (The band is plain plastic: one row of the peak's colour.)
  b.tube([band, bandTop, lip], Tex.extra, [0.76, 0.76, 0.76]);
  _peak(b, h, band, reach: 0.36, drop: 0.12);
  h.lining(band, _visorLine, v: 0.76);
}

void _paintBrainVisor(Painter p, FacetSpec s) {
  paintBrain(p, s);
  final c = s.palette;
  final w = p.w, h = p.h;
  final visor = c.hatTrim;
  final y0 = hatVBrim0 * h, y1 = hatVBrim1 * h;
  p.rect(0, y0, w, h, visor);
  // Shiny plastic: a long glint across the peak, its edge darker.
  p.rect(0, y0 + 1.5, w, y0 + 2.4, mixColor(visor, _white, 0.55));
  p.rect(0, y1 - 1, w, y1 + 0.5, shadeColor(visor, 0.75));
  // Under the peak, in its shadow.
  p.rect(0, h * 0.9, w, h, shadeColor(visor, 0.6));
}

final hatBrainVisor = AccessoryPart(
  id: 'hat_brain_visor',
  slot: PartSlot.head,
  label: 'Brain visor',
  build: _buildBrainVisor,
  paint: _paintBrainVisor,
  movers: brainMovers,
  hatLine: _visorLine,
  channels: const [ColorChannel.hat, ColorChannel.hatTrim],
  colorways: const [
    Colorway('Pink, red visor', {
      ColorChannel.hat: 0xFFF2A6B8,
      ColorChannel.hatTrim: 0xFFE0281E,
    }),
    Colorway('Zombie green, black visor', {
      ColorChannel.hat: 0xFFA8D878,
      ColorChannel.hatTrim: 0xFF26262C,
    }),
    Colorway('Electric blue, yellow visor', {
      ColorChannel.hat: 0xFF7AB8F2,
      ColorChannel.hatTrim: 0xFFF2D21E,
    }),
    Colorway('Lilac, mint visor', {
      ColorChannel.hat: 0xFFC8A8F0,
      ColorChannel.hatTrim: 0xFF6ADCB0,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_bowler_tall

const _bowlerLine = HatLine(0.85, tilt: 0.03, pad: 0.02);

/// A tall-crowned bowler: a high round-topped crown, a striped band with
/// a few studs, a brim curled up at the sides.
void _buildBowler(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final t = _bowlerLine.tilt;
  final band = h.ring(0.86, 0.84, 0.02, tilt: t, square: 0.05);
  final wall = h.ring(1.45, 0.86, 0.02, tilt: t, square: 0.05);
  final shoulder = h.ring(1.66, 0.82, 0.02, tilt: t, square: 0.05);
  final dome = h.ring(1.8, 0.62, 0.02, tilt: t, square: 0.05);
  final crest = h.ring(1.86, 0.3, 0.02, tilt: t, square: 0.05);
  b.tube(
    [band, wall, shoulder, dome, crest],
    Tex.extra,
    [hatVBand, 0.3, 0.16, 0.08, 0.03],
    capEnd: true,
  );
  final edge = h.ring(0.85, 1.36, 0.02, tilt: t, square: 0.05);
  for (final k in [1, 2, 5, 6]) {
    b.pos(edge[k]).y += 0.05 * s.head.height;
  }
  for (final k in [0, 7, 3, 4]) {
    b.pos(edge[k]).y -= 0.01 * s.head.height;
  }
  h.brim(band, edge);
  h.lining(band, _bowlerLine);
}

void _paintBowler(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  p.fill(c.hat);
  _felt(p, 0, 0, w, h * hatVBrim1);
  paintSideShade(p, hatFront, 0, h * hatVBrim1, c.hatShade);
  // Light on the dome.
  p.rect(0, 0.1 * h, w, 0.15 * h, mixColor(c.hat, _white, 0.3), opacity: 0.6);
  p.rect(0, 0, w, 1.4, mixColor(c.hat, _white, 0.2));
  // The band: stripe, thin stripe, stripe.
  final bh = 0.2 * h, b0 = band - bh;
  p.rect(0, b0, w, band, c.hatAccent);
  p.rect(0, b0 + bh * 0.38, w, b0 + bh * 0.62, c.hatTrim);
  p.rect(0, b0, w, b0 + 0.6, mixColor(c.hatAccent, _white, 0.3));
  p.rect(0, band - 0.8, w, band, c.hatAccentShade);
  // Studs: little columns of three, round the band.
  for (var i = 0; i < 6; i++) {
    final x = (hatFront * w + (i + 0.5) * w / 6) % w;
    for (var j = 0; j < 3; j++) {
      final y = b0 + bh * (0.2 + 0.3 * j);
      p.rect(x - 0.5, y - 0.5, x + 0.5, y + 0.5, 0xFFDADCE0);
      p.rect(x - 0.5, y + 0.5, x + 0.5, y + 0.9, 0xFF6A6A72);
    }
  }
  // The brim, and its under side.
  paintCast(p, band, 3, c.hatShade, max: 0.6);
  p.rect(0, h * hatVBrim1 - 1, w, h * hatVBrim1, mixColor(c.hat, _white, 0.25));
  p.rect(0, h * hatVBrim1, w, h, mixColor(c.hat, c.hatShade, 0.7));
}

const hatBowlerTall = AccessoryPart(
  id: 'hat_bowler_tall',
  slot: PartSlot.head,
  label: 'Tall bowler',
  build: _buildBowler,
  paint: _paintBowler,
  hatLine: _bowlerLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent, ColorChannel.hatTrim],
  colorways: [
    Colorway('Teal, plum and moss', {
      ColorChannel.hat: 0xFF4FA3A0,
      ColorChannel.hatAccent: 0xFF6A2050,
      ColorChannel.hatTrim: 0xFF4A7A3A,
    }),
    Colorway('Berry, navy and mustard', {
      ColorChannel.hat: 0xFFA02A5A,
      ColorChannel.hatAccent: 0xFF22285E,
      ColorChannel.hatTrim: 0xFFE0B030,
    }),
    Colorway('Black, cream and orange', {
      ColorChannel.hat: 0xFF222228,
      ColorChannel.hatAccent: 0xFFF2E6C8,
      ColorChannel.hatTrim: 0xFFE8742A,
    }),
    Colorway('Mustard, ink and sky', {
      ColorChannel.hat: 0xFFD8A83A,
      ColorChannel.hatAccent: 0xFF1E2030,
      ColorChannel.hatTrim: 0xFF7AC8F0,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_slouch_leather

const _slouchLine = HatLine(0.8, tilt: 0.04, pad: 0.05);

/// A slouchy leather hat: a big soft crown that slumps to one side, a
/// wide brim in loose waves, dipping over one eye.
void _buildSlouch(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final hh = s.head.height;
  final t = _slouchLine.tilt;
  final band = h.ring(0.8, 1.02, 0.05, tilt: t);
  final c1 = h.ring(1.0, 1.24, 0.05, tilt: t);
  final c2 = h.ring(1.2, 1.16, 0.05, tilt: t);
  final top = h.ring(1.32, 0.7, 0.05, tilt: t);
  _shift(b, h, c1, 0.04, 0);
  _shift(b, h, c2, 0.1, 0);
  _shift(b, h, top, 0.15, 0);
  // (It slumps: the far side of the crown sinks.)
  for (final ring in [c2, top]) {
    for (final k in [0, 1, 2, 3]) {
      b.pos(ring[k]).y -= 0.06 * hh;
    }
  }
  for (var k = 1; k < 8; k += 2) {
    final p = b.pos(c1[k]);
    p
      ..x *= 1.04
      ..z *= 1.04;
  }
  b.tube([band, c1, c2, top], Tex.extra, [hatVBand, 0.4, 0.2, 0.06]);
  // A crumpled top: it sags to a point a little off the middle.
  final mid = b.vert(ringMid(b, top) - Vector3(0, 0.05 * hh, 0), hatWt);
  for (var k = 0; k < 8; k++) {
    b.polyFacing(
      [top[k], top[(k + 1) % 8], mid],
      [
        Tex.extra.at(k / 8, 0.06),
        Tex.extra.at((k + 1) / 8, 0.06),
        Tex.extra.at((k + 0.5) / 8, 0.01),
      ],
      h.centre,
    );
  }
  final edge = h.ring(0.7, 1.7, 0.05, tilt: t, square: 0);
  const waves = [0.06, -0.04, 0.05, -0.1, -0.02, 0.07, -0.05, 0.04];
  for (var k = 0; k < 8; k++) {
    b.pos(edge[k]).y += waves[k] * hh;
  }
  h.brim(band, edge);
  h.lining(band, _slouchLine);
}

void _paintSlouch(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  final shine = mixColor(c.hat, _white, 0.55);
  p.fill(c.hat);
  paintSideShade(p, hatFront, 0, h * hatVBrim1, c.hatShade);
  // Creases running down and across, each with a shine along its edge.
  const creases = [
    (0.05, 0.1, 0.14, 0.55),
    (0.22, 0.05, 0.3, 0.5),
    (0.38, 0.15, 0.36, 0.6),
    (0.55, 0.05, 0.62, 0.45),
    (0.7, 0.2, 0.8, 0.58),
    (0.86, 0.08, 0.92, 0.5),
  ];
  paintWrapped(p, (o) {
    for (final (u0, v0, u1, v1) in creases) {
      p.line(o + u0 * w, v0 * h, o + u1 * w, v1 * h, c.hatShade);
      p.line(
        o + u0 * w + 1,
        v0 * h,
        o + u1 * w + 1,
        v1 * h,
        shine,
        opacity: 0.7,
      );
    }
  });
  p.rect(0, 0, w, 1.4, c.hatShade);
  paintCast(p, band, 2, c.hatShade, max: 0.5);
  // The brim: a soft shine in waves; its lining under it.
  final y0 = hatVBrim0 * h, y1 = hatVBrim1 * h;
  paintWrapped(p, (o) {
    for (var x = 0.0; x < w; x += 9) {
      p.line(o + x, y0 + 2, o + x + 4, y1 - 2, shine, opacity: 0.6);
    }
  });
  p.rect(0, y1 - 0.8, w, y1, c.hatShade);
  p.rect(0, y1, w, h, c.hatAccent);
}

const hatSlouchLeather = AccessoryPart(
  id: 'hat_slouch_leather',
  slot: PartSlot.head,
  label: 'Slouchy leather hat',
  build: _buildSlouch,
  paint: _paintSlouch,
  hatLine: _slouchLine,
  channels: [ColorChannel.hat, ColorChannel.hatAccent],
  colorways: [
    Colorway('Cherry red', {
      ColorChannel.hat: 0xFFB0182A,
      ColorChannel.hatAccent: 0xFF3A0A12,
    }),
    Colorway('Ink black', {
      ColorChannel.hat: 0xFF1E1E24,
      ColorChannel.hatAccent: 0xFF5A1E2E,
    }),
    Colorway('Lilac', {
      ColorChannel.hat: 0xFFB89AE0,
      ColorChannel.hatAccent: 0xFF4A2A6A,
    }),
    Colorway('Lime', {
      ColorChannel.hat: 0xFF9AD83A,
      ColorChannel.hatAccent: 0xFF2A4A1E,
    }),
  ],
);

/// The third set of fun hats.
final List<FacetPart> funHats3 = [
  hatTrafficCone,
  hatBurger,
  hatStovepipe,
  hatCaptain,
  hatMushroom,
  hatFrogBucket,
  hatDenimSun,
  hatBrainVisor,
  hatBowlerTall,
  hatSlouchLeather,
];
