import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'hats.dart';

const _white = 0xFFFFFFFF;

/// Hats for people who do magic (the head slot; our own designs): built
/// and painted as the other hats are ([HatBuilder], [Tex.extra]).

/// A four-pointed star.
void _star(Painter p, double x, double y, double r, int c) {
  p.poly([(x, y - r), (x + r * 0.35, y), (x, y + r), (x - r * 0.35, y)], c);
  p.poly([(x - r, y), (x, y - r * 0.35), (x + r, y), (x, y + r * 0.35)], c);
}

/// A ring of 8 [r] head heights wide round [at] (a hat's crown where it
/// has left the head behind), leaning [lean] radians to the figure's left.
List<int> _hoop(
  FacetBuilder b,
  FacetSpec s,
  Vector3 at,
  double r,
  double lean,
) {
  final hh = s.head.height;
  return [
    for (var k = 0; k < 8; k++)
      () {
        final a = 2 * math.pi * (k + 0.5) / 8;
        final x = math.sin(a) * r * hh;
        return b.vert(
          at +
              Vector3(
                x * math.cos(lean),
                -x * math.sin(lean),
                -math.cos(a) * r * hh,
              ),
          hatWt,
        );
      }(),
  ];
}

/// The last length of a floppy hat: from the hoop to its point.
void _point(FacetBuilder b, List<int> hoop, Vector3 at, Vector3 tip, double v) {
  final end = b.vert(tip, hatWt);
  for (var k = 0; k < 8; k++) {
    b.polyFacing(
      [hoop[k], hoop[(k + 1) % 8], end],
      [
        Tex.extra.at(k / 8, v),
        Tex.extra.at((k + 1) / 8, v),
        Tex.extra.at((k + 0.5) / 8, 0.01),
      ],
      at,
    );
  }
}

// ---------------------------------------------------------------------------
// hat_wizard_crumpled

const _crumpleLine = HatLine(0.82, tilt: 0.05, pad: 0.03);

(Vector3, Vector3) _crumpleEnds(FacetSpec s) {
  final hh = s.head.height;
  return (
    Vector3(-0.13 * hh, s.chinY + 1.56 * hh, -0.07 * hh),
    Vector3(-0.5 * hh, s.chinY + 1.6 * hh, -0.1 * hh),
  );
}

List<int> _crumpleNeck(FacetBuilder b, FacetSpec s) =>
    _hoop(b, s, _crumpleEnds(s).$1, 0.14, -0.75);

/// A wizard's hat that has been slept in and sat on: its cone sunk into
/// two fat folds, its point fallen over sideways; a wide brim, up at one
/// side.
void _buildCrumpled(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final hh = s.head.height;
  final t = _crumpleLine.tilt;
  final band = h.ring(0.84, 0.95, 0.035, tilt: t, square: 0);
  List<int> fold(double y, double k, double dx) {
    final r = h.ring(y, k, 0.035, tilt: t, square: 0);
    for (final i in r) {
      b.pos(i).x += dx * hh;
      b.pos(i).z -= 0.03 * hh;
    }
    return r;
  }

  final rings = [
    band,
    fold(1.02, 0.86, 0),
    fold(1.1, 0.92, 0.01),
    fold(1.16, 0.7, 0.02),
    fold(1.32, 0.6, 0.02),
    fold(1.38, 0.64, 0),
    fold(1.43, 0.45, -0.03),
    _crumpleNeck(b, s),
  ];
  b.tube(rings, Tex.extra, const [
    hatVBand,
    0.48,
    0.43,
    0.38,
    0.29,
    0.25,
    0.21,
    0.14,
  ]);
  final edge = h.ring(0.8, 1.78, 0.035, tilt: t, square: 0);
  for (final (k, lift) in [
    (0, -0.03),
    (1, 0.05),
    (2, 0.1),
    (3, 0.02),
    (4, -0.04),
    (6, 0.05),
    (7, 0.02),
  ]) {
    b.pos(edge[k]).y += lift * hh;
  }
  h.brim(band, edge);
  h.lining(band, _crumpleLine);
}

void _paintCrumpled(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  p.fill(c.hat);
  paintSideShade(p, hatFront, 0, h * hatVBrim1, c.hatShade);
  // Under each fold, its shadow; along its top, the light.
  for (final v in [0.38, 0.21]) {
    p.tint(
      0,
      v * h,
      w,
      v * h + 2.6,
      c.hatShade,
      (x, y) => 1 - (y - v * h).abs() / 2.6,
      max: 0.75,
    );
  }
  for (final v in [0.445, 0.262]) {
    p.rect(0, v * h, w, v * h + 1, mixColor(c.hat, _white, 0.35), opacity: 0.6);
  }
  // Patches: sewn on in big stitches, one plain, one checked, one dotted.
  final a = c.hatAccent, t = c.hatTrim;
  final thread = mixColor(a, _white, 0.7);
  void patch(double x, double y, double pw, double ph, int kind) {
    final base = kind == 1 ? t : a;
    p.rect(x, y, x + pw, y + ph, base);
    if (kind == 1) {
      for (var i = 0.0; i < pw; i += 2) {
        for (var j = 0.0; j < ph; j += 2) {
          if (((i + j) / 2).round().isEven) {
            p.rect(x + i, y + j, x + i + 2, y + j + 2, a);
          }
        }
      }
    }
    if (kind == 2) {
      for (final (i, j) in [(1.5, 1.5), (4.5, 1.5), (3.0, 3.5)]) {
        p.rect(x + i, y + j, x + i + 1, y + j + 1, t);
      }
    }
    for (var i = 0.0; i < pw; i += 2) {
      p.rect(x + i, y - 0.6, x + i + 1, y + 0.4, thread);
      p.rect(x + i, y + ph - 0.4, x + i + 1, y + ph + 0.6, thread);
    }
  }

  paintWrapped(p, (o) {
    final fx = o + hatFront * w;
    patch(fx + 4, 13, 7, 5, 0);
    patch(fx - 13, 6.5, 6, 4, 1);
    patch(fx + 24, 12, 8, 6, 2);
    patch(fx + 36, 6, 6, 4, 0);
  });
  // A cord tied round it, a knot at the front.
  p.rect(0, band - 3.6, w, band, c.hatShade);
  for (var x = 0.0; x < w; x += 2) {
    p.rect(x, band - 3, x + 1.2, band - 1, t);
  }
  final fx = hatFront * w;
  p.ellipse(fx - 6, band - 2, 2, 1.8, t);
  p.ellipse(fx - 6, band - 2, 0.8, 0.8, c.hatShade);
  paintCast(p, band, 3, c.hatShade, max: 0.7);
  // The brim: a running stitch, a worn edge.
  for (var x = 0.0; x < w; x += 3) {
    p.rect(x, h * 0.81, x + 1.6, h * 0.81 + 0.8, thread, opacity: 0.8);
  }
  p.rect(0, h * hatVBrim1 - 1, w, h * hatVBrim1, mixColor(c.hat, _white, 0.3));
  p.rect(0, h * hatVBrim1, w, h, mixColor(c.hat, c.hatShade, 0.7));
}

final hatWizardCrumpled = AccessoryPart(
  id: 'hat_wizard_crumpled',
  slot: PartSlot.head,
  label: "Crumpled wizard's hat",
  build: _buildCrumpled,
  paint: _paintCrumpled,
  movers: (s) {
    final (at, tip) = _crumpleEnds(s);
    return [
      FacetMover(
        name: 'crumpledTip',
        pivot: at,
        axis: tip - at,
        kind: MoverKind.spring,
        rate: 1.5,
        length: (tip - at).length,
        build: (b) => _point(b, _crumpleNeck(b, s), at, tip, 0.14),
      ),
    ];
  },
  hatLine: _crumpleLine,
  channels: const [
    ColorChannel.hat,
    ColorChannel.hatAccent,
    ColorChannel.hatTrim,
  ],
  colorways: const [
    Colorway('Rust, teal patches', {
      ColorChannel.hat: 0xFFB8502A,
      ColorChannel.hatAccent: 0xFF1F9A94,
      ColorChannel.hatTrim: 0xFFF2C850,
    }),
    Colorway('Violet, lime patches', {
      ColorChannel.hat: 0xFF5B3AA8,
      ColorChannel.hatAccent: 0xFFA6D832,
      ColorChannel.hatTrim: 0xFFFF7AB0,
    }),
    Colorway('Petrol, coral patches', {
      ColorChannel.hat: 0xFF1E5468,
      ColorChannel.hatAccent: 0xFFFF7A5A,
      ColorChannel.hatTrim: 0xFFF4EAD0,
    }),
    Colorway('Mustard, plum patches', {
      ColorChannel.hat: 0xFFD8A028,
      ColorChannel.hatAccent: 0xFF6A2A6E,
      ColorChannel.hatTrim: 0xFF8FE0D8,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_night_cap

const _nightLine = HatLine(0.8, tilt: 0.08, pad: 0.035);

(Vector3, Vector3) _nightEnds(FacetSpec s) {
  final hh = s.head.height;
  return (
    Vector3(0.22 * hh, s.chinY + 1.32 * hh, -0.12 * hh),
    Vector3(0.74 * hh, s.chinY + 0.98 * hh, -0.16 * hh),
  );
}

List<int> _nightNeck(FacetBuilder b, FacetSpec s) =>
    _hoop(b, s, _nightEnds(s).$1, 0.2, 1.05);

/// A stargazer's floppy cap: a fat cuff, a long end that falls over to
/// one side with a big star on it.
void _buildNight(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final hh = s.head.height;
  final t = _nightLine.tilt;
  final rim = h.ring(0.8, 1.02, 0.05, tilt: t);
  final cuff0 = h.ring(0.83, 1.05, 0.06, tilt: t);
  final cuff1 = h.ring(0.95, 1.03, 0.06, tilt: t);
  final body = h.ring(0.97, 0.95, 0.045, tilt: t);
  final crown = h.ring(1.17, 0.7, 0.045, tilt: t);
  for (final i in crown) {
    b.pos(i).x += 0.06 * hh;
  }
  b.tube([rim, cuff0, cuff1, body], Tex.extra, const [0.86, 0.83, 0.66, 0.64]);
  b.tube(
    [body, crown, _nightNeck(b, s)],
    Tex.extra,
    const [hatVBand, 0.34, 0.16],
  );
  h.lining(rim, _nightLine, v: 0.85);
}

void _nightEnd(FacetBuilder b, FacetSpec s) {
  final hh = s.head.height;
  final (at, tip) = _nightEnds(s);
  _point(b, _nightNeck(b, s), at, tip, 0.16);
  // A padded star on its end, facing the front and the back.
  final r = 0.21 * hh, c = tip + Vector3(0.03, -0.1, 0.02) * hh;
  final rim = [
    for (var k = 0; k < 10; k++)
      b.vert(
        c +
            Vector3(
              math.sin(math.pi * k / 5) * r * (k.isEven ? 1 : 0.5),
              math.cos(math.pi * k / 5) * r * (k.isEven ? 1 : 0.5),
              0,
            ),
        hatWt,
      ),
  ];
  for (final z in [1.0, -1.0]) {
    final mid = b.vert(c + Vector3(0, 0, z * r * 0.42), hatWt);
    for (var k = 0; k < 10; k++) {
      final lit = k.isEven ? 0.9 : 0.97;
      b.polyFacing(
        [rim[k], rim[(k + 1) % 10], mid],
        [
          Tex.extra.at(0.1, lit),
          Tex.extra.at(0.2, lit),
          Tex.extra.at(0.15, lit),
        ],
        c,
      );
    }
  }
}

void _paintNight(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  p.fill(c.hat);
  paintSideShade(p, hatFront, 0, band, c.hatShade);
  // The night sky getting lighter towards the cuff.
  p.tint(0, 0, w, band, c.hatShade, (x, y) => 1 - y / band, max: 0.55);
  final a = c.hatAccent;
  // A constellation joined up with fine lines, small stars about it.
  paintWrapped(p, (o) {
    const at = [
      (3.0, 20.0),
      (11.0, 12.0),
      (20.0, 18.0),
      (27.0, 10.0),
      (36.0, 16.0),
      (45.0, 9.0),
      (54.0, 17.0),
      (67.0, 20.0),
    ];
    for (var i = 0; i + 1 < at.length; i++) {
      p.line(
        o + at[i].$1,
        at[i].$2,
        o + at[i + 1].$1,
        at[i + 1].$2,
        a,
        width: 0.6,
        opacity: 0.5,
      );
    }
    for (final (i, (x, y)) in at.take(7).indexed) {
      _star(p, o + x, y, i.isEven ? 2.8 : 2.0, a);
    }
    for (final (x, y) in [(7, 5), (16, 7), (31, 21), (40, 5), (50, 20)]) {
      p.rect(o + x - 0.5, y - 0.5, o + x + 0.5, y + 0.5, a);
    }
  });
  paintCast(p, band - 2.4, 2.4, c.hatShade, max: 0.6);
  // The cuff, turned back: the third colour, chevrons round it. The star:
  // its facets light and dark by turns.
  final t = c.hatTrim;
  final y0 = hatVBrim0 * h, y1 = h * hatVBrim1;
  p.rect(0, y0, w, y1, t);
  for (var x = 0.0; x < w; x += 8) {
    p.poly([
      (x, y1 - 1),
      (x + 4, y0 + 2),
      (x + 8, y1 - 1),
      (x + 5.6, y1 - 1),
      (x + 4, y0 + 5),
      (x + 2.4, y1 - 1),
    ], c.hat);
  }
  p.rect(0, y0, w, y0 + 0.8, mixColor(t, _white, 0.5));
  p.rect(0, y1 - 0.8, w, y1, mixColor(t, c.hatShade, 0.5));
  p.rect(0, y1, w * 0.4, h * 0.935, mixColor(a, _white, 0.3));
  p.rect(0, h * 0.935, w * 0.4, h, mixColor(a, c.hatShade, 0.25));
  p.rect(w * 0.4, y1, w, h, mixColor(c.hat, c.hatShade, 0.7));
}

final hatNightCap = AccessoryPart(
  id: 'hat_night_cap',
  slot: PartSlot.head,
  label: "Stargazer's floppy cap",
  build: _buildNight,
  paint: _paintNight,
  movers: (s) {
    final (at, tip) = _nightEnds(s);
    return [
      FacetMover(
        name: 'nightCapEnd',
        pivot: at,
        axis: tip - at,
        kind: MoverKind.spring,
        rate: 1.3,
        length: (tip - at).length,
        build: (b) => _nightEnd(b, s),
      ),
    ];
  },
  hatLine: _nightLine,
  channels: const [
    ColorChannel.hat,
    ColorChannel.hatAccent,
    ColorChannel.hatTrim,
  ],
  colorways: const [
    Colorway('Cobalt and peach', {
      ColorChannel.hat: 0xFF2A48C8,
      ColorChannel.hatAccent: 0xFFFFF0A8,
      ColorChannel.hatTrim: 0xFFFFB48A,
    }),
    Colorway('Lagoon and coral', {
      ColorChannel.hat: 0xFF128A9A,
      ColorChannel.hatAccent: 0xFFFFF2B0,
      ColorChannel.hatTrim: 0xFFFF7A6A,
    }),
    Colorway('Forest and orange', {
      ColorChannel.hat: 0xFF1F6A4A,
      ColorChannel.hatAccent: 0xFFF6E27A,
      ColorChannel.hatTrim: 0xFFFF8A2A,
    }),
    Colorway('Ink and lilac', {
      ColorChannel.hat: 0xFF26243E,
      ColorChannel.hatAccent: 0xFF8AF0FF,
      ColorChannel.hatTrim: 0xFFC8A8F0,
    }),
  ],
);

// ---------------------------------------------------------------------------
// hat_scholar

const _scholarLine = HatLine(0.84, tilt: 0.06, pad: 0.03);

/// The board of the scholar's cap: its middle, and how far to a corner.
(Vector3, double) _board(FacetSpec s) {
  final hh = s.head.height;
  return (Vector3(0, s.chinY + 1.16 * hh, -0.02 * hh), 0.82 * hh);
}

/// Where the tassel hangs from: over the board's edge at the figure's
/// left, towards the front.
Vector3 _tasselAt(FacetSpec s) {
  final (mid, r) = _board(s);
  return mid + Vector3(r * 0.52, r * 0.52 * _scholarLine.tilt, r * 0.52);
}

/// A scholar's cap: a snug crown under a flat square board, corner to
/// the front, a cord from its button and a tassel swinging off the edge.
void _buildScholar(FacetBuilder b, FacetSpec s) {
  final h = HatBuilder(b, s);
  final hh = s.head.height;
  final t = _scholarLine.tilt;
  final band = h.ring(0.84, 1, 0.035, tilt: t);
  final top = h.ring(1.13, 0.8, 0.035, tilt: t);
  b.tube([band, top], Tex.extra, const [hatVBand, 0.34]);
  h.lining(band, _scholarLine);
  final (mid, r) = _board(s);
  final thick = Vector3(0, 0.035 * hh, 0);
  Vector3 at(double x, double z) => mid + Vector3(x * r, z * r * t, z * r);
  const ends = [(0.0, 1.0), (1.0, 0.0), (0.0, -1.0), (-1.0, 0.0)];
  final low = [for (final (x, z) in ends) b.vert(at(x, z), hatWt)];
  final high = [for (final (x, z) in ends) b.vert(at(x, z) + thick, hatWt)];
  const uv = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)];
  // (Its top is the crown's upper rows, a square of them.)
  b.polyFacing(high, [
    for (final (x, y) in uv) Tex.extra.at(0.02 + x * 0.3, 0.02 + y * 0.28),
  ], mid - Vector3(0, hh, 0));
  b.polyFacing(low, [
    for (final (x, y) in uv) Tex.extra.at(x * 0.3, 0.9 + y * 0.09),
  ], mid + Vector3(0, hh, 0));
  for (var k = 0; k < 4; k++) {
    final j = (k + 1) % 4;
    b.polyFacing(
      [high[k], high[j], low[j], low[k]],
      [
        Tex.extra.at(0, 0.66),
        Tex.extra.at(0.5, 0.66),
        Tex.extra.at(0.5, 0.72),
        Tex.extra.at(0, 0.72),
      ],
      mid,
    );
  }
  // The button and the cord over to the tassel.
  final c = mid + thick;
  final foot = [
    for (final (x, z) in ends)
      b.vert(c + Vector3(x, 0, z) * (0.06 * hh), hatWt),
  ];
  final tip = b.vert(c + Vector3(0, 0.04 * hh, 0), hatWt);
  (double, double) gold(double u) => Tex.extra.at(0.7 + u * 0.05, 0.8);
  for (var k = 0; k < 4; k++) {
    b.polyFacing(
      [foot[k], foot[(k + 1) % 4], tip],
      [gold(0), gold(1), gold(0.5)],
      c - Vector3(0, hh, 0),
    );
  }
  final e = _tasselAt(s) + thick + Vector3(0, 0.004 * hh, 0);
  final side = Vector3(1, 0, -1).normalized() * (0.018 * hh);
  final lift = Vector3(0, 0.006 * hh, 0);
  b.polyFacing(
    [
      b.vert(c + lift - side, hatWt),
      b.vert(c + lift + side, hatWt),
      b.vert(e + side, hatWt),
      b.vert(e - side, hatWt),
    ],
    [gold(0), gold(1), gold(1), gold(0)],
    c - Vector3(0, hh, 0),
  );
}

void _tassel(FacetBuilder b, FacetSpec s) {
  final hh = s.head.height;
  final at = _tasselAt(s) + Vector3(0, 0.035 * hh, 0);
  // (Out past the edge, so it hangs clear of the board.)
  final o = at + Vector3(0.02, 0, 0.02) * hh;
  List<int> sq(double y, double r) => [
    for (final (x, z) in const [
      (1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
      (-1.0, 1.0),
    ])
      b.vert(o + Vector3(x * r, y, z * r) * hh, hatWt),
  ];
  final rows = [
    (sq(0, 0.018), 0.0),
    (sq(-0.17, 0.018), 0.3),
    (sq(-0.19, 0.06), 0.36),
    (sq(-0.25, 0.045), 0.5),
    (sq(-0.5, 0.085), 1.0),
  ];
  (double, double) tx(int k, double v) =>
      Tex.extra.at(0.8 + k * 0.045, 0.66 + v * 0.19);
  for (var i = 0; i + 1 < rows.length; i++) {
    final (a, v0) = rows[i];
    final (c, v1) = rows[i + 1];
    for (var k = 0; k < 4; k++) {
      final j = (k + 1) % 4;
      b.polyFacing(
        [a[k], a[j], c[j], c[k]],
        [tx(k, v0), tx(k + 1, v0), tx(k + 1, v1), tx(k, v1)],
        o - Vector3(0, 0.2 * hh, 0),
      );
    }
  }
  b.polyFacing(rows.last.$1, [for (var k = 0; k < 4; k++) tx(k, 1)], o);
}

void _paintScholar(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.extra);
  final w = p.w, h = p.h;
  final band = hatVBand * h;
  final a = c.hatAccent, t = c.hatTrim;
  p.fill(c.hat);
  paintSideShade(p, hatFront, h * 0.34, band, c.hatShade);
  // The board's top: a border and a big star in the second colour.
  final x0 = w * 0.02, x1 = w * 0.32, y1 = h * 0.3;
  p.rect(x0, 0, x1, y1 + 0.6, mixColor(c.hat, _white, 0.1));
  for (final d in [1.6]) {
    p.rect(x0 + d, d * 0.8, x1 - d, d * 0.8 + 0.9, a);
    p.rect(x0 + d, y1 - d * 0.6 - 0.9, x1 - d, y1 - d * 0.6, a);
    p.rect(x0 + d, d * 0.8, x0 + d + 0.9, y1 - d * 0.6, a);
    p.rect(x1 - d - 0.9, d * 0.8, x1 - d, y1 - d * 0.6, a);
  }
  _star(p, (x0 + x1) / 2, y1 / 2, 4, a);
  // The crown: a zigzag of the second colour round its foot.
  p.tint(0, h * 0.34, w, h * 0.34 + 4, c.hatShade, (x, y) => 1, max: 0.6);
  for (var x = 0.0; x < w; x += 4) {
    p.poly([(x, band - 1), (x + 2, band - 5), (x + 4, band - 1)], a);
  }
  p.rect(0, band - 1.2, w, band, a);
  // The board's edge, its under side; the tassel's threads.
  p.rect(0, h * hatVBrim0, w * 0.6, h * 0.76, mixColor(c.hat, _white, 0.22));
  p.rect(0, h * 0.88, w, h, mixColor(c.hat, c.hatShade, 0.8));
  p.texels(
    (w * 0.66).floorToDouble(),
    (h * 0.65).floorToDouble(),
    w,
    (h * 0.87).ceilToDouble(),
    (x, y) {
      if (x.isEven) return mixColor(t, _white, 0.3);
      return mixColor(t, 0xFF101014, 0.2);
    },
  );
}

final hatScholar = AccessoryPart(
  id: 'hat_scholar',
  slot: PartSlot.head,
  label: "Scholar's square cap",
  build: _buildScholar,
  paint: _paintScholar,
  movers: (s) => [
    FacetMover(
      name: 'scholarTassel',
      pivot: _tasselAt(s) + Vector3(0.02, 0.035, 0.02) * s.head.height,
      axis: Vector3(0, -1, 0),
      kind: MoverKind.spring,
      rate: 1.4,
      length: 0.5 * s.head.height,
      build: (b) => _tassel(b, s),
    ),
  ],
  hatLine: _scholarLine,
  channels: const [
    ColorChannel.hat,
    ColorChannel.hatAccent,
    ColorChannel.hatTrim,
  ],
  colorways: const [
    Colorway('Teal and tangerine', {
      ColorChannel.hat: 0xFF157A80,
      ColorChannel.hatAccent: 0xFFFFA040,
      ColorChannel.hatTrim: 0xFFFFD24A,
    }),
    Colorway('Aubergine and lime', {
      ColorChannel.hat: 0xFF4A2458,
      ColorChannel.hatAccent: 0xFFB8E03A,
      ColorChannel.hatTrim: 0xFFFF6FA8,
    }),
    Colorway('Brick and sky', {
      ColorChannel.hat: 0xFFA83A2E,
      ColorChannel.hatAccent: 0xFF8AD0F2,
      ColorChannel.hatTrim: 0xFFF6EFD8,
    }),
    Colorway('Charcoal and rose', {
      ColorChannel.hat: 0xFF2E3038,
      ColorChannel.hatAccent: 0xFFF08AA0,
      ColorChannel.hatTrim: 0xFFE8C050,
    }),
  ],
);

final List<AccessoryPart> funHats4 = [
  hatWizardCrumpled,
  hatNightCap,
  hatScholar,
];
