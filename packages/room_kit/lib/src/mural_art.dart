/// Murals for a mountain road's walls (road_mural.dart): the kit's own
/// graffiti, tags, stickers and posters (skater_graphics.dart,
/// kg_graphics.dart, surface_art.dart) drawn again from their shapes at a
/// wall's size, never blown up: each picture is composed for the length and
/// height it is painted at, in big flat shapes that read from a passing
/// car. Clear (0) where the wall shows.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'skater_graphics.dart';

/// What can be painted on a road's wall.
enum MuralArt {
  zap('Graffiti: ZAP'),
  bam('Graffiti: BAM'),
  neo('Graffiti: NEO'),
  sk8('Graffiti: SK8, a burst behind it'),
  skater('Skater over the city'),
  skyline('City and a long bridge'),
  cats('Cat faces'),
  flames('Flames'),
  bolts('Bolts'),
  stars('Stars'),
  stickers('Giant stickers'),
  drips('Dripping paint');

  const MuralArt(this.label);
  final String label;

  static MuralArt? byName(Object? v) {
    for (final a in values) {
      if (a.name == v) return a;
    }
    return null;
  }
}

/// A mural's colours: the picture's own, or its colours changed for others.
enum MuralColours {
  original('Original', {}),
  sunset('Sunset', {
    pink: 0xFFFF8A2A,
    hotPink: 0xFFE8483A,
    pinkDark: 0xFFA82E3C,
    _petal: 0xFFFFB45A,
    lime: 0xFFFFD84A,
    limeDark: 0xFFE89A28,
    cyan: 0xFFFF6A4A,
    blue: 0xFFB83A5C,
    purple: 0xFFC83E78,
    plum: 0xFF5C2148,
    plumDark: 0xFF3C1636,
    yellow: 0xFFFFF0A8,
    orange: 0xFFF25A38,
  }),
  sea('Sea', {
    pink: 0xFF2EB8E8,
    hotPink: 0xFF1E7CD0,
    pinkDark: 0xFF1A4E9C,
    _petal: 0xFF7ADCF4,
    lime: 0xFF5CF0C0,
    limeDark: 0xFF22AE98,
    cyan: 0xFF8CF0F4,
    blue: 0xFF2A62C0,
    purple: 0xFF2E8CA8,
    plum: 0xFF16406E,
    plumDark: 0xFF0E2A50,
    yellow: 0xFFF6F2A0,
    orange: 0xFFFF9A5A,
  }),
  acid('Acid', {
    pink: 0xFFB8F028,
    hotPink: 0xFF5CC82E,
    pinkDark: 0xFF2C8A3C,
    _petal: 0xFFD8FA7A,
    lime: 0xFFFF5AA8,
    limeDark: 0xFFC83088,
    cyan: 0xFFF8F040,
    blue: 0xFFE89A20,
    purple: 0xFF2C9C7C,
    plum: 0xFF1C4A4A,
    plumDark: 0xFF123234,
    yellow: 0xFFFF8CC8,
    orange: 0xFF8C5CE8,
  });

  const MuralColours(this.label, this._map);
  final String label;
  final Map<int, int> _map;

  int of(int c) => _map[c] ?? c;

  static MuralColours? byName(Object? v) {
    for (final a in values) {
      if (a.name == v) return a;
    }
    return null;
  }
}

const _petal = 0xFFFF8CC4;

/// The most texels a mural is across, and how many a metre it has where
/// that is enough.
const muralMostTexels = 640, muralTexelsPerMetre = 40;

/// The texels of a mural [long] by [high] metres (4 a step).
(int, int) muralTexels(double long, double high) {
  final k = math.min(
    muralTexelsPerMetre.toDouble(),
    muralMostTexels / math.max(1, long),
  );
  int step(double v) => math.max(32, (v * k / 4).round() * 4);
  return (step(long), step(high));
}

/// A mural's picture, [w] by [h] texels (ARGB, 0: the wall shows): [art] in
/// [colours], on a coat of [back] rolled over the wall first (null: none).
Uint32List muralPicture(
  MuralArt art,
  MuralColours colours,
  int w,
  int h, {
  int? back,
}) {
  final p = _Wall(w, h, colours);
  if (back != null) p.coat(back);
  switch (art) {
    case MuralArt.zap:
      p.trails([pink, hotPink, plum], 0.34, 0.86);
      p.piece('ZAP', [paper, pink, hotPink], plumDark, rim: pink, drip: lime);
    case MuralArt.bam:
      p.spikes(pink);
      p.piece(
        'BAM',
        [0xFFF4F0B0, lime, lime],
        pinkDark,
        rim: pink,
        drip: pinkDark,
      );
    case MuralArt.neo:
      p.trails([cyan, purple, plum], 0.4, 0.8);
      p.piece(
        'NEO',
        [0xFFB8F4FC, cyan, cyan],
        plumDark,
        rim: purple,
        drip: purple,
      );
      for (final (f, y, r) in const [(0.94, 0.16, 0.13), (0.05, 0.8, 0.1)]) {
        p.star(p.wide * f, 60 * y, 60 * r * 1.35, 60 * r * 0.4, purple, n: 4);
        p.star(p.wide * f, 60 * y, 60 * r, 60 * r * 0.24, paper, n: 4);
      }
    case MuralArt.sk8:
      p.burst();
      p.piece('SK8', [paper, pink, hotPink], plumDark, rim: pink, drip: lime);
    case MuralArt.skater:
      p.skater();
    case MuralArt.skyline:
      p.skyline();
    case MuralArt.cats:
      p.row(1.15, [plum, hotPink, blue], p.cat);
    case MuralArt.flames:
      p.flames();
    case MuralArt.bolts:
      p.row(1.0, [plum, blue, hotPink], p.bolt);
    case MuralArt.stars:
      p.stars();
    case MuralArt.stickers:
      p.stickers();
    case MuralArt.drips:
      p.drips();
  }
  p.flake();
  return p.px;
}

/// The letters the graffiti are written in (the ones the kit's own pieces
/// are): the strokes of each, 4 by 4.
const _font = <String, List<List<_Pt>>>{
  'A': [
    [(-0.1, 4), (1.3, 0), (2.7, 0), (4.1, 4)],
    [(0.7, 2.7), (3.3, 2.7)],
  ],
  'B': [
    [(0, 0), (2.9, 0), (3.8, 0.7), (3.1, 1.9), (0, 1.9)],
    [(3.1, 1.9), (4, 3), (3, 4), (0, 4), (0, 0)],
  ],
  'E': [
    [(4, 0), (0, 0), (0, 4), (4, 4)],
    [(0, 2), (3.3, 2)],
  ],
  'K': [
    [(0, 0), (0, 4)],
    [(3.9, 0), (0.6, 2.2)],
    [(1.5, 1.7), (4.1, 4)],
  ],
  'M': [
    [(0, 4), (0, 0), (2, 2.3), (4, 0), (4, 4)],
  ],
  'N': [
    [(0, 4), (0, 0), (4, 4), (4, 0)],
  ],
  'O': [
    [
      (1.1, 0),
      (2.9, 0),
      (4, 1.1),
      (4, 2.9),
      (2.9, 4),
      (1.1, 4),
      (0, 2.9),
      (0, 1.1),
      (1.1, 0),
    ],
  ],
  'P': [
    [(0, 4), (0, 0), (3, 0), (4, 0.8), (4, 1.6), (3, 2.4), (0, 2.4)],
  ],
  'S': [
    [
      (4, 0),
      (0.9, 0),
      (0, 0.8),
      (0.9, 1.9),
      (3.1, 2.1),
      (4, 3.2),
      (3.1, 4),
      (0, 4),
    ],
  ],
  'Z': [
    [(0, 0), (4, 0), (0, 4), (4, 4)],
  ],
  '8': [
    [(1, 0), (3, 0), (3.7, 0.9), (3, 1.8), (1, 1.8), (0.3, 0.9), (1, 0)],
    [(1, 1.8), (0, 2.9), (1, 4), (3, 4), (4, 2.9), (3, 1.8)],
  ],
};

typedef _Pt = (double, double);

/// A wall being painted: 60 units high, [wide] long, whatever its texels.
class _Wall {
  _Wall(this.w, this.h, this.colours)
    : px = Uint32List(w * h),
      k = h / 60,
      wide = w / (h / 60);
  final int w, h;
  final MuralColours colours;
  final Uint32List px;

  /// Texels a unit.
  final double k;
  final double wide;
  int _seed = 11;

  double next() {
    _seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF;
    return (_seed >> 8 & 0xFFFF) / 0x10000;
  }

  // ------------------------------------------------------------ shapes

  Uint8List mask() => Uint8List(w * h);

  /// Marks the inside of [pts] (units; even-odd) in [m].
  void polyIn(Uint8List m, List<_Pt> pts, [int v = 1]) {
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final p in pts) {
      lo = math.min(lo, p.$2);
      hi = math.max(hi, p.$2);
    }
    for (
      var y = math.max(0, (lo * k).floor());
      y < math.min(h, (hi * k).ceil() + 1);
      y++
    ) {
      final py = (y + 0.5) / k;
      final xs = <double>[];
      for (var i = 0; i < pts.length; i++) {
        final (x0, y0) = pts[i];
        final (x1, y1) = pts[(i + 1) % pts.length];
        if ((y0 <= py) != (y1 <= py)) {
          xs.add((x0 + (py - y0) / (y1 - y0) * (x1 - x0)) * k);
        }
      }
      xs.sort();
      for (var i = 0; i + 1 < xs.length; i += 2) {
        final from = math.max(0, (xs[i] - 0.5).ceil());
        final to = math.min(w, (xs[i + 1] - 0.5).ceil());
        for (var x = from; x < to; x++) {
          m[y * w + x] = v;
        }
      }
    }
  }

  void discIn(Uint8List m, double cx, double cy, double rx, double ry) =>
      polyIn(m, [
        for (var i = 0; i < 40; i++)
          (
            cx + math.cos(i * math.pi / 20) * rx,
            cy + math.sin(i * math.pi / 20) * ry,
          ),
      ]);

  void paint(Uint8List m, int c) => shade(m, (_) => c);

  /// Paints [m], each row's colour by how far down it is (units).
  void shade(Uint8List m, int Function(double y) c) {
    for (var y = 0; y < h; y++) {
      final now = colours.of(c((y + 0.5) / k));
      for (var x = 0; x < w; x++) {
        if (m[y * w + x] != 0) px[y * w + x] = now;
      }
    }
  }

  void poly(List<_Pt> pts, int c) {
    final m = mask();
    polyIn(m, pts);
    paint(m, c);
  }

  void disc(double cx, double cy, double rx, double ry, int c) {
    final m = mask();
    discIn(m, cx, cy, rx, ry);
    paint(m, c);
  }

  List<_Pt> _star(double cx, double cy, double rOut, double rIn, int n) => [
    for (var i = 0; i < n * 2; i++)
      (
        cx + math.sin(i * math.pi / n) * (i.isEven ? rOut : rIn),
        cy - math.cos(i * math.pi / n) * (i.isEven ? rOut : rIn),
      ),
  ];

  void star(
    double cx,
    double cy,
    double rOut,
    double rIn,
    int c, {
    int n = 5,
  }) => poly(_star(cx, cy, rOut, rIn, n), c);

  /// How far each texel is from [m] (squared, texels).
  Float64List _far(Uint8List m, {bool out = true}) {
    const inf = 1e12;
    final d = Float64List(w * h);
    for (var i = 0; i < d.length; i++) {
      d[i] = (m[i] != 0) == out ? 0 : inf;
    }
    void line(int n, int at, int step) {
      final f = Float64List(n), v = Int32List(n), z = Float64List(n + 1);
      for (var q = 0; q < n; q++) {
        f[q] = d[at + q * step];
      }
      var j = 0;
      z[0] = -inf;
      z[1] = inf;
      for (var q = 1; q < n; q++) {
        double cross() =>
            ((f[q] + q * q) - (f[v[j]] + v[j] * v[j])) / (2 * (q - v[j]));
        var s = cross();
        while (j > 0 && s <= z[j]) {
          j--;
          s = cross();
        }
        if (s > z[j]) j++;
        v[j] = q;
        z[j] = s;
        z[j + 1] = inf;
      }
      j = 0;
      for (var q = 0; q < n; q++) {
        while (z[j + 1] < q) {
          j++;
        }
        final e = q - v[j];
        d[at + q * step] = e * e + f[v[j]];
      }
    }

    for (var x = 0; x < w; x++) {
      line(h, x, w);
    }
    for (var y = 0; y < h; y++) {
      line(w, y * w, 1);
    }
    return d;
  }

  /// [m] and [r] units round it.
  Uint8List grown(Uint8List m, double r) {
    final d = _far(m), most = r * k * r * k;
    return Uint8List.fromList([for (final v in d) v <= most ? 1 : 0]);
  }

  Uint8List shrunk(Uint8List m, double r) {
    final d = _far(m, out: false), most = r * k * r * k;
    return Uint8List.fromList([for (final v in d) v > most ? 1 : 0]);
  }

  /// [m] with its stairs and corners rounded.
  Uint8List rounded(Uint8List m, double r) =>
      grown(shrunk(shrunk(grown(m, r), r), r * 0.7), r * 0.7);

  Uint8List shifted(Uint8List m, double dx, double dy) {
    final ix = (dx * k).round(), iy = (dy * k).round();
    final out = mask();
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final fx = x - ix, fy = y - iy;
        if (fx < 0 || fy < 0 || fx >= w || fy >= h) continue;
        out[y * w + x] = m[fy * w + fx];
      }
    }
    return out;
  }

  // ------------------------------------------------------------- parts

  /// A coat rolled on: all of it but its edges, which run a little.
  void coat(int c) {
    final m = mask();
    final pts = <_Pt>[];
    void side(
      double x0,
      double y0,
      double x1,
      double y1,
      double nx,
      double ny,
    ) {
      final n = math.max(3, ((x1 - x0).abs() + (y1 - y0).abs()) ~/ 5);
      for (var i = 0; i < n; i++) {
        final t = i / n, off = 0.4 + next() * 1.6;
        pts.add((x0 + (x1 - x0) * t + nx * off, y0 + (y1 - y0) * t + ny * off));
      }
    }

    side(0, 0, wide, 0, 0, 1);
    side(wide, 0, wide, 60, -1, 0);
    side(wide, 60, 0, 60, 0, -1);
    side(0, 60, 0, 0, 1, 0);
    polyIn(m, pts);
    for (var i = 0; i < px.length; i++) {
      if (m[i] != 0) px[i] = 0xFF000000 | c;
    }
  }

  /// [word] in fat leaning letters across the wall: a block shadow
  /// ([block]), an ink line, a sprayed [rim], its bands of colour [fill],
  /// drips off it.
  void piece(
    String word,
    List<int> fill,
    int block, {
    required int rim,
    required int drip,
  }) {
    // (As wide as the wall lets it, up to letters half as wide again.)
    const cellY = 7.4, top = 12.5, lean = 0.2, bottom = top + 4 * cellY;
    const half = 3.5;
    final n = word.length;
    final cells = n * 4 + (n - 1) * 1.6;
    final room = wide - 34;
    final cellX = math.min(cellY * 1.6, room / cells);
    final x0 = (wide - cells * cellX) / 2 - 1.5;
    final fats = <Uint8List>[], deeps = <Uint8List>[];
    final line = mask();
    for (final (i, ch) in word.split('').indexed) {
      final at = x0 + i * 5.6 * cellX;
      // (Now and then a letter stands a little higher.)
      final hop = i.isOdd ? -1.6 : 0.6;
      final fat = mask();
      for (final stroke in _font[ch]!) {
        final pts = [
          for (final (x, y) in stroke)
            (at + x * cellX + (2 - y) * cellY * lean, top + hop + y * cellY),
        ];
        for (var q = 0; q + 1 < pts.length; q++) {
          _limb(fat, pts[q], pts[q + 1], half);
        }
      }
      // The block shadow: the letter drawn on down to the right.
      final deep = mask();
      for (var s = 0; s <= 8; s++) {
        final b = shifted(fat, s * 0.4, s * 0.4);
        for (var i = 0; i < b.length; i++) {
          deep[i] |= b[i];
        }
      }
      fats.add(fat);
      deeps.add(deep);
      final round = grown(deep, 1);
      for (var i = 0; i < line.length; i++) {
        line[i] |= round[i];
      }
    }
    final runs = mask();
    // Drips, down from its underside.
    final drops = math.max(3, (wide / 26).round());
    for (var i = 0; i < drops; i++) {
      final x = (wide * (i + 0.3 + next() * 0.4) / drops);
      final long = 5 + next() * 6;
      final col = (x * k).round().clamp(0, w - 1);
      var y = h - 1;
      while (y > 0 && line[y * w + col] == 0) {
        y--;
      }
      if (y <= 0) continue;
      final from = y / k - 1, to = math.min(57.5, y / k + long);
      polyIn(runs, [
        (x - 0.8, from),
        (x + 0.8, from),
        (x + 0.8, to),
        (x - 0.8, to),
      ]);
      discIn(runs, x, to, 1.4, 1.7);
    }
    paint(grown(line, 1.7), rim);
    paint(runs, drip);
    paint(line, ink);
    for (final (i, fat) in fats.indexed) {
      paint(grown(deeps[i], 1), ink);
      paint(deeps[i], block);
      paint(grown(fat, 0.9), ink);
      shade(fat, (y) {
        final t = (y - top + half) / (bottom - top + half * 2);
        return t < 0.36 ? fill[0] : (t < 0.64 ? fill[1] : fill[2]);
      });
      // Shine: a dash along the top of it.
      final shine = mask(), inner = shrunk(fat, 1.1);
      final x = x0 + (i * 5.6 + 1.2) * cellX + 2 * cellY * lean;
      final y = top + (i.isOdd ? -1.6 : 0.6) - half + 1.4;
      polyIn(shine, [
        (x, y),
        (x + cellX * 1.5, y),
        (x + cellX * 1.5 - 0.4, y + 1.7),
        (x - 0.4, y + 1.7),
      ]);
      for (var q = 0; q < shine.length; q++) {
        shine[q] &= inner[q];
      }
      paint(shine, 0xFFFFFFFF);
    }
  }

  /// A stroke from [a] to [b], [r] units to each side, its ends round.
  void _limb(Uint8List m, _Pt a, _Pt b, double r) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final d = math.max(1e-6, math.sqrt(dx * dx + dy * dy));
    final nx = -dy / d * r, ny = dx / d * r;
    polyIn(m, [
      (a.$1 + nx, a.$2 + ny),
      (b.$1 + nx, b.$2 + ny),
      (b.$1 - nx, b.$2 - ny),
      (a.$1 - nx, a.$2 - ny),
    ]);
    discIn(m, a.$1, a.$2, r, r);
    discIn(m, b.$1, b.$2, r, r);
  }

  /// Bands trailing out to both ends behind a piece, tapering.
  void trails(List<int> cols, double from, double to) {
    final n = cols.length, each = (to - from) * 60 / n;
    final mid = wide / 2;
    for (final (i, c) in cols.indexed) {
      final y = from * 60 + i * each;
      final short = 3 + i * 5.0 + next() * 3;
      poly([
        (short, y + each * 0.62),
        (mid, y),
        (wide - short * 1.3, y + each * 0.2),
        (wide - short * 1.3 - 6, y + each * 0.55),
        (mid, y + each + 0.2),
        (short + 7, y + each * 0.9),
      ], c);
    }
  }

  /// Spikes thrown off from behind a piece.
  void spikes(int c) {
    final n = math.max(9, (wide / 11).round());
    for (var i = 0; i < n; i++) {
      final x = wide * (0.04 + 0.92 * (i + 0.5) / n);
      final up = i.isEven, side = (x / wide - 0.5) * 2;
      final tip = up ? 1.0 + next() * 3 : 55.0 + next() * 3;
      poly([
        (x - 5 - side * 4, 30),
        (x + 5 - side * 4, 30),
        (x + side * 7, tip),
      ], c);
    }
    for (final s in const [-1.0, 1.0]) {
      final x = wide / 2 + s * (wide / 2 - 1.5);
      poly([
        (x, 27),
        (wide / 2 + s * wide * 0.2, 12),
        (wide / 2 + s * wide * 0.2, 46),
      ], c);
    }
  }

  /// A burst of long shards from the middle.
  void burst() {
    final cx = wide / 2;
    const cy = 29.0, n = 16;
    for (var i = 0; i < n; i++) {
      final t = i * 2 * math.pi / n + 0.2;
      final s = math.sin(t), c = math.cos(t);
      final reach = i.isEven ? 1.0 : 0.82;
      // (To the wall's edge that way.)
      final to =
          reach *
          math.min(
            (wide / 2 - 1.5) / math.max(1e-3, s.abs()),
            28 / math.max(1e-3, c.abs()),
          );
      final half = 6.5;
      poly([
        (cx + s * 4 - c * half, cy - c * 4 - s * half),
        (cx + s * to, cy - c * to),
        (cx + s * 4 + c * half, cy - c * 4 + s * half),
      ], i.isEven ? hotPink : lime);
    }
    disc(cx, cy, wide * 0.3, 19, hotPink);
  }

  /// The whole wall in [cols] by turns, a panel for each picture [draw]n
  /// about [each] times as wide as it is high.
  void row(
    double each,
    List<int> cols,
    void Function(double cx, double half, int i) draw,
  ) {
    final n = math.max(1, (wide / (60 * each)).round());
    final long = wide / n;
    for (var i = 0; i < n; i++) {
      // (Slanted joins between them.)
      poly([
        (i == 0 ? 0 : i * long + 4, 0),
        (i == n - 1 ? wide : (i + 1) * long + 4, 0),
        (i == n - 1 ? wide : (i + 1) * long - 4, 60),
        (i == 0 ? 0 : i * long - 4, 60),
      ], cols[i % cols.length]);
    }
    for (var i = 0; i < n; i++) {
      draw((i + 0.5) * long, long / 2, i);
    }
  }

  void cat(double cx, double half, int i) {
    final c = const [lime, cyan, yellow][i % 3];
    final dark = const [limeDark, blue, orange][i % 3];
    final s = math.min(1.0, half / 33);
    List<_Pt> at(List<_Pt> p, [double m = 1]) => [
      for (final (x, y) in p) (cx + x * s * m, 31 + (y - 31) * s),
    ];
    const head = [
      (-27.0, 5.0),
      (-14.0, 15.0),
      (14.0, 15.0),
      (27.0, 5.0),
      (25.0, 34.0),
      (12.0, 50.0),
      (0.0, 56.0),
      (-12.0, 50.0),
      (-25.0, 34.0),
    ];
    final m = mask();
    polyIn(m, at(head));
    final face = rounded(m, 1.6);
    paint(shifted(grown(face, 1.4), 2, 2), plumDark);
    paint(grown(face, 1.4), ink);
    paint(face, dark);
    paint(shifted(shrunk(face, 1.2), -0.8, -1), c);
    for (final e in const [-1.0, 1.0]) {
      // The inside of its ears, its eyes, a glint in each.
      poly(at(const [(23.5, 11.0), (15.0, 17.5), (22.5, 22.0)], e), pink);
      poly(at(const [(3.5, 32.0), (20.0, 24.0), (16.0, 36.0)], e), ink);
      poly(at(const [(11.0, 29.8), (15.0, 27.8), (14.0, 31.5)], e), paper);
      for (final dy in const [0.0, 4.5]) {
        poly(
          at([(12.0, 42 + dy), (30.0, 39 + dy * 1.8), (12.0, 43.4 + dy)], e),
          ink,
        );
      }
    }
    poly(at(const [(-3.5, 40.5), (3.5, 40.5), (0.0, 45.0)]), hotPink);
  }

  static const _boltShape = <_Pt>[
    (9.0, 4.0),
    (-15.0, 33.0),
    (-2.0, 33.0),
    (-9.0, 57.0),
    (15.0, 24.0),
    (2.0, 24.0),
  ];

  void bolt(double cx, double half, int i) {
    final c = const [pink, yellow, lime][i % 3];
    final dark = const [pinkDark, orange, limeDark][i % 3];
    // Rays behind it.
    final rays = mask();
    for (var r = 0; r < 12; r += 2) {
      final a = r * math.pi / 6 + 0.2, b = a + math.pi / 6;
      polyIn(rays, [
        (cx, 30),
        (cx + math.sin(a) * 90, 30 - math.cos(a) * 90),
        (cx + math.sin(b) * 90, 30 - math.cos(b) * 90),
      ]);
    }
    // (In its own panel.)
    final own = mask();
    final first = cx - half < 1, last = cx + half > wide - 1;
    polyIn(own, [
      (first ? 0 : cx - half + 4, 0),
      (last ? wide : cx + half + 4, 0),
      (last ? wide : cx + half - 4, 60),
      (first ? 0 : cx - half - 4, 60),
    ]);
    for (var q = 0; q < rays.length; q++) {
      rays[q] &= own[q];
    }
    paint(rays, const [purple, 0xFF5A8CE0, _petal][i % 3]);
    final m = mask();
    polyIn(m, [for (final (x, y) in _boltShape) (cx + x, y)]);
    paint(shifted(grown(m, 1.5), 2, 1.6), plumDark);
    paint(grown(m, 1.5), ink);
    paint(m, dark);
    paint(shifted(shrunk(m, 0.9), -0.8, -0.8), c);
  }

  /// The rider over the city, rays behind.
  void skater() {
    final all = mask()..fillRange(0, w * h, 1);
    paint(all, pink);
    final cx = wide / 2;
    const cy = 26.0;
    for (var r = 0; r < 20; r += 2) {
      final a = r * math.pi / 10, b = a + math.pi / 10;
      final far = wide + 60;
      poly([
        (cx, cy),
        (cx + math.sin(a) * far, cy - math.cos(a) * far),
        (cx + math.sin(b) * far, cy - math.cos(b) * far),
      ], _petal);
    }
    // The city along the bottom, lower under the rider.
    var x = -2.0;
    for (var i = 0; x < wide; i++) {
      final across = 7 + next() * 5;
      final near = 1 - math.min(1.0, (x + across / 2 - cx).abs() / 40);
      final top = 36 + next() * 9 + near * 9;
      _house(x, across, top, plum);
      x += across + (i % 3 == 2 ? 1.2 : 0);
    }
    // The rider, bigger than the houses: the poster's own pose.
    _Pt at(double px, double py) =>
        (cx + (px - 20) * 1.62, 3.5 + (py - 5.5) * 1.62);
    final m = mask();
    void limb(double ax, double ay, double bx, double by, double r) =>
        _limb(m, at(ax, ay), at(bx, by), r);

    final (hx, hy) = at(21.6, 8.6);
    discIn(m, hx, hy, 4.4, 4.6);
    polyIn(m, [
      for (final (px, py) in const [
        (18.6, 11.8),
        (23.6, 11.8),
        (24.2, 20.5),
        (18.4, 21.2),
      ])
        at(px, py),
    ]);
    limb(19.2, 13, 14.6, 12.4, 1.7);
    limb(14.6, 12.4, 10.6, 9.6, 1.5);
    limb(23.4, 13.2, 27, 16, 1.7);
    limb(27, 16, 31, 15.6, 1.5);
    limb(19.6, 20.6, 14.6, 20.6, 2.3);
    limb(14.6, 20.6, 14.2, 26, 2);
    limb(23, 20.4, 27, 20.2, 2.3);
    limb(27, 20.2, 26, 24.8, 2);
    final (ax, ay) = at(9, 28.4);
    final (bx, by) = at(31.4, 25.4);
    final board = mask();
    polyIn(board, [
      (ax - 1.5, ay - 3),
      (ax + 2, ay - 0.6),
      (bx - 2, by - 0.6),
      (bx + 2.5, by - 3),
      (bx + 1.6, by + 1.6),
      (ax - 0.6, ay + 1.8),
    ]);
    for (final t in const [0.22, 0.78]) {
      discIn(board, ax + (bx - ax) * t, ay + (by - ay) * t + 3, 1.7, 1.7);
    }
    final edge = grown(m, 1.2), under = grown(board, 1.2);
    paint(edge, paper);
    paint(under, paper);
    paint(m, plumDark);
    paint(board, ink);
  }

  void _house(double x, double across, double top, int c) {
    poly([(x, top), (x + across, top), (x + across, 60), (x, 60)], c);
    for (var y = top + 2.4; y < 57; y += 4.6) {
      for (var q = x + 1.5; q + 1.6 < x + across; q += 3.2) {
        if (next() > 0.34) continue;
        poly([(q, y), (q + 1.6, y), (q + 1.6, y + 2.2), (q, y + 2.2)], yellow);
      }
    }
  }

  /// The city at night over a long bridge.
  void skyline() {
    final all = mask()..fillRange(0, w * h, 1);
    shade(all, (y) => y < 13 ? plum : (y < 24 ? purple : hotPink));
    final moon = wide * 0.72;
    disc(moon, 15, 10, 10, yellow);
    disc(moon, 15, 7.6, 7.6, paper);
    for (var i = 0; i < wide / 9; i++) {
      star(next() * wide, 2 + next() * 12, 1.5, 0.5, paper, n: 4);
    }
    var x = -3.0;
    while (x < wide) {
      final across = 7 + next() * 6;
      _house(x, across, 15 + next() * 14, plumDark);
      x += across + (next() < 0.3 ? 2 : 0);
    }
    // The bridge: its towers and cables, its deck, arches under it.
    final n = math.max(1, (wide / 78).round()), span = wide / n;
    final m = mask();
    for (var i = 0; i < n; i++) {
      final a = i * span + span * 0.2, b = (i + 1) * span - span * 0.2;
      for (final t in [a, b]) {
        polyIn(m, [(t - 1.6, 21), (t + 1.6, 21), (t + 2.2, 60), (t - 2.2, 60)]);
      }
      double hang(double x) {
        final t = (x - (a + b) / 2) / (b - a) * 2;
        return t.abs() <= 1
            ? 40 - 18 * t * t
            : 22 + (t.abs() - 1) / (span * 0.4 / (b - a)) * 18;
      }

      const steps = 24;
      for (var s = 0; s < steps; s++) {
        final x0 = i * span + span * s / steps;
        final x1 = i * span + span * (s + 1) / steps;
        polyIn(m, [
          (x0, hang(x0) - 0.7),
          (x1, hang(x1) - 0.7),
          (x1, hang(x1) + 0.7),
          (x0, hang(x0) + 0.7),
        ]);
        polyIn(m, [
          (x0, hang(x0)),
          (x0 + 0.7, hang(x0)),
          (x0 + 0.7, 44),
          (x0, 44),
        ]);
      }
    }
    polyIn(m, [(0, 43), (wide, 43), (wide, 48), (0, 48)]);
    paint(shifted(m, 0.8, 0.8), ink);
    paint(m, cyan);
    poly([(0, 45.4), (wide, 45.4), (wide, 46.4), (0, 46.4)], paper);
    poly([(0, 54), (wide, 54), (wide, 60), (0, 60)], blue);
    for (var i = 0; i < wide / 8; i++) {
      final x = next() * wide, y = 55.2 + next() * 3.6;
      poly([(x, y), (x + 6, y), (x + 5, y + 0.8), (x + 1, y + 0.8)], cyan);
    }
  }

  /// Flames along the foot of the wall.
  void flames() {
    for (final (c, tall, wide0, dy) in [
      (hotPink, 54.0, 17.0, 0.0),
      (orange, 42.0, 13.0, 0.4),
      (yellow, 29.0, 9.5, 0.9),
      (paper, 15.0, 6.0, 1.3),
    ]) {
      final m = mask();
      final n = math.max(3, (wide / 15).round()), step = wide / n;
      _seed = 77;
      for (var i = 0; i < n; i++) {
        final x = (i + 0.5) * step;
        final high = tall * (0.62 + next() * 0.38);
        final bend = 3 + next() * 5;
        final r = wide0 * step / 15 * 0.62;
        final top = 60 - high;
        // (One tongue: fat at its foot, bending over to its tip.)
        final left = <_Pt>[], right = <_Pt>[];
        for (var q = 0; q <= 14; q++) {
          final t = q / 14;
          final y = 60 + (top - 60) * t;
          final sway = bend * t * t + math.sin(t * 5 + i) * 1.6 * t;
          final half = r * math.pow(1 - t, 0.8) * (1 + 0.25 * math.sin(t * 6));
          left.add((x + sway - half, y));
          right.add((x + sway + half, y));
        }
        polyIn(m, [...left, ...right.reversed]);
      }
      polyIn(m, [
        (0, 60 - tall * 0.16),
        (wide, 60 - tall * 0.16),
        (wide, 60),
        (0, 60),
      ]);
      final f = rounded(m, 1);
      if (dy == 0) paint(grown(f, 1.2), ink);
      paint(f, c);
    }
  }

  void stars() {
    final all = mask()..fillRange(0, w * h, 1);
    paint(all, plum);
    // A wide ribbon through them.
    for (final (c, off) in const [
      (purple, 0.0),
      (hotPink, 7.0),
      (cyan, 14.0),
    ]) {
      final up = <_Pt>[], down = <_Pt>[];
      for (var i = 0; i <= 40; i++) {
        final x = wide * i / 40;
        final y = 23 + math.sin(x / 60 * 2.4) * 12 + off;
        up.add((x, y));
        down.add((x, y + 7.2));
      }
      poly([...up, ...down.reversed], c);
    }
    final n = math.max(2, (wide / 42).round());
    for (var i = 0; i < n; i++) {
      final cx = wide * (i + 0.5) / n;
      final big = i.isEven;
      final r = math.min(wide / n * 0.52, big ? 26.0 : 18.0),
          cy = big ? 31.0 : (i % 4 == 1 ? 24.0 : 38.0);
      final m = mask();
      polyIn(m, _star(cx, cy + 1, r, r * 0.45, 5));
      final f = rounded(m, 0.8);
      paint(shifted(grown(f, 1.3), 1.8, 1.8), plumDark);
      paint(grown(f, 1.3), ink);
      paint(f, const [yellow, paper, pink, lime][i % 4]);
      poly(
        _star(cx, cy + 1, r * 0.55, r * 0.25, 5),
        const [orange, pink, paper, limeDark][i % 4],
      );
    }
    for (var i = 0; i < wide / 14; i++) {
      final x = next() * wide,
          y = next() < 0.5 ? 4 + next() * 5 : 51 + next() * 6;
      star(x, y, 2.6, 0.8, paper, n: 4);
    }
  }

  /// Stickers as big as the wall, slapped along it.
  void stickers() {
    final n = math.max(3, (wide / 38).round());
    for (var i = 0; i < n; i++) {
      final cx = 4 + (wide - 8) * (i + 0.5) / n, cy = i.isEven ? 27.0 : 34.0;
      final m = mask();
      final kind = i % 5;
      final s = math.min(1.0, wide / n / 40) * 0.92;
      double r(double v) => v * s;
      final shape = switch (kind) {
        0 => _star(cx, cy + 2, r(25), r(11.5), 5),
        1 => [
          for (final (x, y) in const [
            (-21.0, -6.0),
            (-12.0, -23.0),
            (12.0, -23.0),
            (21.0, -6.0),
            (8.0, 18.0),
            (0.0, 23.0),
            (-8.0, 18.0),
          ])
            (cx + r(x), cy + r(y)),
        ],
        2 => [
          for (final (x, y) in _boltShape) (cx + r(x), cy + r(y - 30) * 0.9),
        ],
        3 => _star(cx, cy, r(24), r(15), 9),
        _ => [
          for (var q = 0; q < 36; q++)
            (
              cx + math.cos(q * math.pi / 18) * r(21),
              cy + math.sin(q * math.pi / 18) * r(21),
            ),
        ],
      };
      polyIn(m, shape);
      final f = rounded(m, 0.8);
      paint(shifted(grown(f, 3), 1.4, 1.6), ink);
      paint(grown(f, 3), paper);
      final (c, dark) = const [
        (pink, pinkDark),
        (lime, limeDark),
        (yellow, orange),
        (orange, yellow),
        (cyan, blue),
      ][kind];
      paint(f, dark);
      paint(shifted(shrunk(f, 1), -0.6, -0.7), c);
      switch (kind) {
        case 0:
          poly(_star(cx, cy + 2, r(11), r(5), 5), paper);
        case 1:
          for (final e in const [-1.0, 1.0]) {
            poly([
              (cx + e * r(17), cy - r(7)),
              (cx + e * r(3), cy - r(1)),
              (cx + e * r(6), cy + r(8)),
            ], ink);
          }
        case 3:
          disc(cx, cy, r(11), r(11), yellow);
          for (final e in const [-1.0, 1.0]) {
            disc(cx + e * r(4), cy - r(2), r(1.4), r(2.4), ink);
          }
        case 4:
          // A wave rolling over.
          final wave = mask();
          discIn(wave, cx - r(2), cy + r(2), r(17), r(15));
          final hole = mask();
          discIn(hole, cx + r(3), cy - r(1), r(10), r(8.5));
          polyIn(hole, [
            (cx + r(3), cy - r(9)),
            (cx + r(22), cy - r(9)),
            (cx + r(22), cy + r(7)),
            (cx + r(3), cy + r(7)),
          ]);
          for (var q = 0; q < wave.length; q++) {
            if (hole[q] != 0) wave[q] = 0;
          }
          paint(wave, blue);
      }
    }
  }

  /// Paint run down from the top of the wall.
  void drips() {
    for (final (c, lip, long, seed) in const [
      (hotPink, 15.0, 42.0, 5),
      (cyan, 9.0, 27.0, 9),
      (paper, 4.0, 13.0, 21),
    ]) {
      _seed = seed;
      final m = mask();
      final top = <_Pt>[(0, 0), (wide, 0)];
      for (var x = wide; x > 0; x -= 4) {
        top.add((x, lip + math.sin(x / 9 + seed) * lip * 0.2));
      }
      top.add((0, lip));
      polyIn(m, top);
      final n = math.max(4, (wide / 11).round());
      for (var i = 0; i < n; i++) {
        final x = wide * (i + 0.2 + next() * 0.6) / n;
        final to = lip + long * (0.25 + next() * 0.75), r = 1.5 + next() * 1.7;
        polyIn(m, [
          (x - r, 0),
          (x + r, 0),
          (x + r * 0.8, to),
          (x - r * 0.8, to),
        ]);
        discIn(m, x, to, r * 1.25, r * 1.7);
      }
      final f = rounded(m, 1.1);
      paint(shifted(f, 0.9, 1), ink);
      paint(f, c);
    }
  }

  /// A few places the paint has come off, low down and at its ends.
  void flake() {
    final m = mask();
    final n = (wide / 16).round();
    for (var i = 0; i < n; i++) {
      final x = next() * wide;
      final y = i % 3 == 0 ? next() * 60 : 50 + next() * 9;
      final r = 0.5 + next() * 0.9;
      polyIn(m, [
        for (var q = 0; q < 7; q++)
          (
            x + math.cos(q * 0.9) * r * (0.7 + next() * 0.9),
            y + math.sin(q * 0.9) * r * (0.6 + next() * 0.6),
          ),
      ]);
    }
    for (var i = 0; i < m.length; i++) {
      if (m[i] != 0) px[i] = 0;
    }
  }
}
