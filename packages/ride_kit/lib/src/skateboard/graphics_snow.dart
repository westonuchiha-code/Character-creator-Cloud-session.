/// Graphics in the spirit of 80s and 90s snowboards (our own: no maker's
/// art, names or marks), on the same 40 by 128 page as every deck
/// graphic, so a street deck can wear them too. The twin-ski's stripes
/// run down each of its skis.
library;

import 'dart:math' as math;

import '../pix.dart';
import 'graphics.dart';

int? _zebra(GraphicInk k, double x, double y, String w) {
  // Wobbly stripes across the board, thick and thin.
  final pos =
      y + 4.5 * math.sin(x * 0.24 + y * 0.05) + 2.5 * math.sin(y * 0.13);
  final f = (pos / 7.5) % 1;
  if (f < 0.42 + 0.16 * math.sin(y * 0.27 + x * 0.11)) {
    return y < 18 || y > 112 ? k.b : k.a;
  }
  return null;
}

int? _boltGrid(GraphicInk k, double x, double y, String w) {
  // A zigzag bolt down a tiled board.
  final t = (y / 30) % 2;
  final zig = 20 + 13 * (t < 1 ? t * 2 - 1 : 3 - t * 2);
  final d = (x - zig).abs();
  if (d < 3.2) return k.b;
  if (d < 4.6) return k.c;
  final d2 = (x - (40 - zig)).abs();
  if (d2 < 1.2 && y > 20 && y < 108) return k.c;
  final gx = x % 5, gy = y % 5;
  if (gx < 1 || gy < 1) return k.deck;
  return gx < 2 && gy < 2 ? paperWhite : k.a;
}

int? _fade(GraphicInk k, double x, double y, String w) {
  // An airbrushed sunset down the board, speed lines at the tail.
  if (y > 100 && y < 124 && (y % 6) < 1.4 && x > 6 + (y - 100) * 0.3) {
    return k.deck;
  }
  final t = (y / 128 * 2).clamp(0.0, 1.999);
  final i = t.floor(), f = t - i;
  final stops = [k.a, k.b, k.c];
  return dither(x, y, f) ? stops[i + 1] : stops[i];
}

int? _peaks(GraphicInk k, double x, double y, String w) {
  // A range of peaks across the nose, snow on their tops.
  double top(double px) {
    var h = 0.0;
    for (final (cx, ch) in const [
      (5.0, 21.0),
      (16.0, 30.0),
      (28.0, 24.0),
      (38.0, 17.0),
    ]) {
      h = math.max(h, ch - (px - cx).abs() * 1.5);
    }
    return 44 - h;
  }

  if (y < 50) {
    final t = top(x);
    if (y >= t) {
      final cap = t + 5 + 1.5 * math.sin(x * 1.7);
      return y < cap ? paperWhite : k.a;
    }
    return k.b;
  }
  if (y >= 52 && y < 54.5) return k.a;
  if (y >= 56 && y < 57.5) return k.c;
  if (y > 116 && y < 121) return k.b;
  return null;
}

int? _veneer(GraphicInk k, double x, double y, String w) {
  // Wood grain over a dark tail, split by a chevron.
  final v = y - 72 - (x - 20).abs() * 0.9;
  if (v >= 0 && v < 2) return k.a;
  if (v >= 2) {
    // A row of little dots up the middle of the dark end.
    if ((x - 20).abs() < 0.8 && (y % 6) < 1.2 && y > 100) return k.b;
    return k.c;
  }
  final g = math.sin((x + 2.2 * math.sin(y * 0.045 + x * 0.21)) * 1.6);
  final knot = math.sin(y * 0.09 + x * 0.4) > 0.97;
  return g > 0.35 || knot ? k.b : k.a;
}

int? _arrows(GraphicInk k, double x, double y, String w) {
  // Big arrows to the nose, a fat dot, confetti.
  bool arrow(double tip, double size) {
    final dy = y - tip, dx = (x - 20).abs();
    return dy > dx * 0.8 && dy < dx * 0.8 + size && dx < 16;
  }

  if (arrow(10, 7)) return k.a;
  if (arrow(26, 5)) return k.c;
  if (inEllipse(x, y, 20, 62, 10, 10)) {
    return inEllipse(x, y, 17, 59, 3.5, 3.5) ? paperWhite : k.b;
  }
  if (arrow(88, 9)) return k.a;
  if (hash01((x / 3).floor(), (y / 3).floor(), 31) < 0.06) return k.c;
  return null;
}

int? _splatter(GraphicInk k, double x, double y, String w) {
  // Sprayed and splattered.
  if (softNoise(x * 0.16, y * 0.07, 41) > 0.66) return k.a;
  if (softNoise(x * 0.2, y * 0.09, 42) > 0.7) return k.b;
  if (hash01(x.floor(), y.floor(), 43) < 0.025) return k.c;
  return null;
}

int? _skiStripes(GraphicInk k, double x, double y, String w) {
  // Down the middle of each ski (a single board: down both sides): a
  // racing pinstripe, a tip band with chevrons, a band at the tail.
  final ski = (x - 20).abs() - 11.8, a = ski.abs();
  if (y < 22) {
    final v = y - 4 - a * 0.9;
    if (v > 6 && v < 8) return k.c;
    if (v > 11 && v < 12.5) return k.c;
    return k.b;
  }
  if (y > 104 && y < 112) return k.b;
  if (y > 113 && y < 114.5) return k.c;
  if (a < 0.9 && y < 104) return k.a;
  if (a > 2 && a < 2.8 && y > 26 && y < 100) return k.c;
  return null;
}

const _k = inkBlack, _w = paperWhite;

/// The snowboard graphics, each in three bold colourways.
const snowGraphics = <DeckGraphic>[
  DeckGraphic('zebraWave', 'Wavy zebra', _zebra, [
    ('Pipe night', GraphicInk(_w, _k, 0xFFFF3B6B, _k)),
    ('Sherbet', GraphicInk(0xFFFFD21F, 0xFF7A3FE0, 0xFFFF7ACB, _k)),
    ('Glacier', GraphicInk(0xFF9EE6D8, 0xFF2447D6, 0xFFFF7A1A, _k)),
  ]),
  DeckGraphic('boltGrid', 'Grid and bolt', _boltGrid, [
    ('Volt', GraphicInk(_w, 0xFF2447D6, 0xFFFFD21F, 0xFFFF3B6B)),
    ('Arcade', GraphicInk(_k, 0xFF7A3FE0, 0xFFB6F032, 0xFFFF7ACB)),
    ('Coral', GraphicInk(0xFF19B5C8, 0xFFFF5A4F, _w, 0xFF2447D6)),
  ]),
  DeckGraphic('fade', 'Sunset fade', _fade, [
    ('Sunset', GraphicInk(_k, 0xFFFFD21F, 0xFFFF7A1A, 0xFFE2261C)),
    ('Ice lolly', GraphicInk(_w, 0xFF19B5C8, 0xFFFF7ACB, 0xFF7A3FE0)),
    ('Toxic', GraphicInk(_k, 0xFFB6F032, 0xFF1FCB8B, 0xFF2447D6)),
  ], note: 'Airbrushed nose to tail.'),
  DeckGraphic('peaks', 'Mountain peaks', _peaks, [
    ('Alpine', GraphicInk(_w, 0xFF2447D6, 0xFFFF3B6B, 0xFFFFD21F)),
    ('Dusk', GraphicInk(0xFF1A1440, 0xFF7A3FE0, 0xFFFF7A1A, 0xFFFF7ACB)),
    ('Lime', GraphicInk(0xFFB6F032, _k, 0xFF19B5C8, 0xFFFF3B6B)),
  ]),
  DeckGraphic('veneer', 'Wood and chevron', _veneer, [
    ('Oak', GraphicInk(_k, 0xFFD9A066, 0xFF9A6234, 0xFF1F2A3A)),
    ('Cherry', GraphicInk(_k, 0xFFFF9A6A, 0xFFC8503A, 0xFF19B5C8)),
    ('Mint', GraphicInk(_k, 0xFFB8F0D8, 0xFF6ACBA8, 0xFF7A3FE0)),
  ], note: 'The first colourway is the expected one.'),
  DeckGraphic('arrows', 'Arrows and dots', _arrows, [
    ('Loud', GraphicInk(_k, 0xFFFF3B6B, 0xFFFFD21F, 0xFF19B5C8)),
    ('Milk', GraphicInk(_w, 0xFF2447D6, 0xFFFF7A1A, 0xFFFF7ACB)),
    ('Grape', GraphicInk(0xFF7A3FE0, 0xFFB6F032, 0xFFFF7A1A, _w)),
  ]),
  DeckGraphic('splatter', 'Spray splatter', _splatter, [
    ('Grape', GraphicInk(0xFF3A1458, 0xFF7A3FE0, 0xFF19B5C8, _w)),
    ('Paintball', GraphicInk(_w, 0xFFFF3B6B, 0xFF2447D6, 0xFFFFD21F)),
    ('Acid', GraphicInk(_k, 0xFFB6F032, 0xFFFF7ACB, 0xFFFF7A1A)),
  ]),
  DeckGraphic(
    'skiStripes',
    'Vintage ski stripes',
    _skiStripes,
    [
      ('Varnish', GraphicInk(0xFFD9A066, _k, 0xFFB8442A, 0xFFF4E3B8)),
      ('Candy racer', GraphicInk(0xFFFF7ACB, _w, 0xFFE2261C, 0xFFFFD21F)),
      ('Glacier pop', GraphicInk(0xFF9EE6D8, 0xFF2447D6, 0xFF7A3FE0, _w)),
      ('Lava', GraphicInk(_k, 0xFFFF7A1A, 0xFFE2261C, 0xFFFFD21F)),
      ('Lime soda', GraphicInk(0xFFB6F032, 0xFF1A1440, 0xFF19B5C8, 0xFFFF3B6B)),
    ],
    note: 'Made for the twin-ski: down each ski; the first is its period one.',
  ),
];
