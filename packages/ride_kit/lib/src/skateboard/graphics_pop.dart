/// More deck graphics of our own: loud, playful pictures on the 40 x 128
/// deck (nose at the top), in the deck's colour and three of its own.
/// Faces and scenes stand nose-up; the tiling ones run along the deck.
library;

import 'dart:math' as math;

import '../pix.dart';
import 'graphics.dart';

/// Whether a thing [inside] has an edge within [g] of ([x], [y]).
bool _edge(
  bool Function(double x, double y) inside,
  double x,
  double y,
  double g,
) {
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    if (inside(x + math.cos(a) * g, y + math.sin(a) * g)) return true;
  }
  return false;
}

double _dist(double x, double y, double cx, double cy) =>
    math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));

/// Picks [a] over [b] by how far [t] (0..1) has gone, dithered.
int _blend(double x, double y, double t, int a, int b) =>
    dither(x, y, t.clamp(0.0, 1.0)) ? b : a;

// --- Heat-map handprints ---------------------------------------------------

const _hands = <(double, double, double, double)>[
  (14, 22, -0.5, 0.95),
  (26, 52, 0.6, 1.05),
  (13, 84, 2.7, 1.0),
  (27, 114, 2.9, 0.9),
];

/// A hand (fingers towards -v) round ([cx], [cy]), turned and scaled:
/// how hot a point on it is (0..1, hottest in the palm), or -1 off it.
double _hand(double x, double y, double cx, double cy, double turn, double sc) {
  final c = math.cos(turn), s = math.sin(turn);
  final u = ((x - cx) * c + (y - cy) * s) / sc;
  final v = (-(x - cx) * s + (y - cy) * c) / sc;
  var on = inEllipse(u, v, 0, 1, 4.6, 5.2);
  for (final (fx, len, ang) in const [
    (-3.4, 5.6, -0.42),
    (-1.3, 7.6, -0.14),
    (0.8, 8.0, 0.08),
    (2.8, 6.8, 0.3),
    (5.0, 4.4, 1.05),
  ]) {
    final by = -2.0 + fx.abs() * 0.3;
    final tx = fx + math.sin(ang) * len, ty = by - math.cos(ang) * len;
    if (toLine(u, v, fx, by, tx, ty) < 1.35) on = true;
  }
  if (!on) return -1;
  return (1 - _dist(u, v, 0, 1.5) / 11).clamp(0.0, 1.0);
}

int? _handprints(GraphicInk k, double x, double y, String w) {
  for (final (cx, cy, turn, sc) in _hands) {
    if ((x - cx).abs() > 14 * sc || (y - cy).abs() > 14 * sc) continue;
    final t = _hand(x, y, cx, cy, turn, sc);
    if (t < 0) continue;
    if (t > 0.72) return k.a;
    if (t > 0.5) return _blend(x, y, (t - 0.5) / 0.22, k.b, k.a);
    if (t > 0.34) return k.b;
    if (t > 0.18) return _blend(x, y, (t - 0.18) / 0.16, k.c, k.b);
    return k.c;
  }
  return null;
}

// --- Fingerprint whorl with a big star -------------------------------------

int? _whorl(GraphicInk k, double x, double y, String w) {
  final dx = x - 20, dy = (y - 64) * 0.55;
  final a = math.atan2(dy, dx), r = math.sqrt(dx * dx + dy * dy);
  if (inStar(x, y, 20, 64, 11, inner: 0.5)) return k.b;
  if (inStar(x, y, 20, 64, 12.8, inner: 0.52)) return k.c;
  final rw = r + 1.4 * math.sin(3 * a + r * 0.25) + 0.7 * math.sin(7 * a);
  final ridge = (rw / 3.2).floor();
  // Ridges, now and then one ending short like a print's.
  if ((rw % 3.2) < 1.35 &&
      hash01(ridge, (a * 5 + 16).floor(), 5) > 0.1 &&
      hash01(ridge, (a * 5 + 15).floor(), 5) > 0.1) {
    return k.a;
  }
  return null;
}

// --- Marbled paint ---------------------------------------------------------

int? _marble(GraphicInk k, double x, double y, String w) {
  final wx = softNoise(x / 11, y / 17, 61),
      wy = softNoise(x / 9 + 7, y / 13, 62);
  final t = softNoise(x / 7 + 3.5 * wx, y / 9 + 3.5 * wy, 63);
  final v = 0.5 + 0.5 * math.sin(t * 9 + x * 0.12 + y * 0.05);
  final f = v * 3.999, i = f.floor();
  // The paint folds back on itself: a, b, c, the deck, c, b, a.
  final stops = [k.a, k.b, k.c, k.deck];
  // A thin vein of white where two colours meet.
  if (f - i < 0.09 && i.isOdd) return paperWhite;
  return stops[i];
}

// --- A dizzy face ----------------------------------------------------------

int? _dizzy(GraphicInk k, double x, double y, String w) {
  bool face(double px, double py) => inEllipse(px, py, 20, 66, 16, 19);
  if (face(x, y)) {
    for (final ex in [12.5, 27.5]) {
      if (toLine(x, y, ex - 3, 58, ex + 3, 64) < 0.9 ||
          toLine(x, y, ex + 3, 58, ex - 3, 64) < 0.9) {
        return inkBlack;
      }
    }
    if (inEllipse(x, y, 8.5, 68, 2.8, 1.8) ||
        inEllipse(x, y, 31.5, 68, 2.8, 1.8)) {
      return k.b;
    }
    // A wobbly grin, corners up.
    final my = 77 - 0.03 * (x - 20) * (x - 20) + 1.5 * math.sin((x - 20) * 1.1);
    if (x > 7.5 && x < 32.5 && (y - my).abs() < 1.1) return inkBlack;
    return k.a;
  }
  if (_edge(face, x, y, 1.4)) return inkBlack;
  // Stars going round the head on a dashed ring.
  for (final (sx, sy, r) in const [
    (8.0, 36.0, 3.2),
    (31.0, 30.0, 3.8),
    (20.0, 24.0, 2.6),
    (34.0, 44.0, 2.4),
    (6.0, 48.0, 2.2),
  ]) {
    if (inStar(x, y, sx, sy, r, points: 4, inner: 0.35)) return k.c;
  }
  final dx = (x - 20) / 17.5, dy = (y - 38) / 9;
  final rr = math.sqrt(dx * dx + dy * dy);
  if ((rr - 1).abs() < 0.07 && (math.atan2(dy, dx) * 4).floor().isEven) {
    return k.c;
  }
  return null;
}

// --- A 70s cartoon frog at the beach ---------------------------------------

// (The scene sits between the trucks: sun and gulls at the nose, the
// frog on the sand in the middle, the palm leaning in from one rail.)
bool _frog(double x, double y) =>
    inEllipse(x, y, 20, 82, 9, 7) ||
    inEllipse(x, y, 20, 70, 11, 8) ||
    inEllipse(x, y, 14, 62.5, 3.4, 3.2) ||
    inEllipse(x, y, 26, 62.5, 3.4, 3.2) ||
    inEllipse(x, y, 10.5, 88, 4.2, 2.6) ||
    inEllipse(x, y, 29.5, 88, 4.2, 2.6);

const _trunk = <(double, double)>[(2, 92), (3.5, 72), (5.5, 54), (8, 40)];
const _fronds = <(double, double)>[
  (-7, -3),
  (-6, 3),
  (7, -4),
  (8, 2),
  (1, -7),
  (-2, 6),
];

bool _palm(double x, double y) {
  for (var i = 0; i + 1 < _trunk.length; i++) {
    final (ax, ay) = _trunk[i];
    final (bx, by) = _trunk[i + 1];
    if (toLine(x, y, ax, ay, bx, by) < 1.5 - i * 0.2) return true;
  }
  for (final (fx, fy) in _fronds) {
    if (toLine(x, y, 8, 40, 8 + fx, 40 + fy) < 1.5) return true;
  }
  return false;
}

int? _beach(GraphicInk k, double x, double y, String w) {
  if (_frog(x, y)) {
    if (x > 9.5 && x < 30.5 && y > 60.5 && y < 65) return inkBlack; // shades
    if (inEllipse(x, y, 20, 84, 5, 4)) return paperWhite;
    final grin = 73 + 0.04 * (x - 20) * (x - 20);
    if (x > 13 && x < 27 && (y - grin).abs() < 0.8) return inkBlack;
    return k.a;
  }
  if (_edge(_frog, x, y, 1.3)) return inkBlack;
  if (_palm(x, y)) return k.c;
  if (_edge(_palm, x, y, 1.2)) return inkBlack;
  if (inEllipse(x, y, 29, 13, 5, 5)) return k.b;
  if (inEllipse(x, y, 29, 13, 6.2, 6.2)) return inkBlack;
  if (inEllipse(x, y, 29, 13, 8.5, 8.5) &&
      (math.atan2(y - 13, x - 29) * 6 / math.pi).floor().isEven) {
    return k.b;
  }
  if (y > 56) return _blend(x, y, 0.35, k.b, paperWhite); // sand
  if (y > 46) {
    // The sea, white where the waves break.
    final wave =
        ((x + y * 0.3 + 2 * math.sin(y * 0.8)) % 9) < 3 && (y % 4) < 1.4;
    return wave ? paperWhite : k.c;
  }
  // A gull or two.
  for (final (gx, gy) in const [(15.0, 20.0), (22.0, 10.0)]) {
    if ((x - gx).abs() < 3.4 && (y - gy - (x - gx).abs() * 0.5).abs() < 0.6) {
      return inkBlack;
    }
  }
  return null;
}

// --- Pastel stars ----------------------------------------------------------

const _pastelStars = <(double, double, double, int, double)>[
  (9, 10, 4.4, 0, 0.2),
  (29, 8, 3.0, 1, 0.5),
  (33, 24, 4.8, 2, 0.1),
  (12, 30, 3.2, 1, 0.6),
  (22, 42, 5.2, 0, 0.3),
  (7, 52, 3.6, 2, 0.0),
  (33, 58, 3.4, 1, 0.4),
  (17, 66, 2.6, 2, 0.2),
  (28, 76, 5.0, 0, 0.6),
  (9, 84, 4.2, 1, 0.1),
  (31, 96, 3.2, 2, 0.3),
  (15, 102, 5.4, 0, 0.5),
  (33, 114, 4.0, 1, 0.0),
  (10, 120, 3.0, 2, 0.4),
  (21, 90, 2.4, 2, 0.0),
  (24, 18, 2.2, 0, 0.3),
];

int? _stars(GraphicInk k, double x, double y, String w) {
  for (final (cx, cy, r, i, turn) in _pastelStars) {
    if ((x - cx).abs() > r || (y - cy).abs() > r) continue;
    if (inStar(x, y, cx, cy, r, inner: 0.5, turn: turn)) {
      return [k.a, k.b, k.c][i];
    }
  }
  return null;
}

// --- Bokeh watercolour bubbles ---------------------------------------------

const _bubbles = <(double, double, double, int)>[
  (8, 12, 8, 0),
  (30, 10, 7, 1),
  (22, 28, 10, 2),
  (6, 40, 7, 1),
  (34, 38, 8, 0),
  (16, 54, 9, 1),
  (33, 60, 6, 2),
  (8, 70, 8, 0),
  (26, 78, 11, 1),
  (5, 92, 6, 2),
  (18, 100, 8, 0),
  (35, 98, 7, 1),
  (12, 118, 9, 2),
  (30, 120, 6, 0),
  (24, 64, 4, 2),
  (20, 12, 4, 2),
];

int? _bokeh(GraphicInk k, double x, double y, String w) {
  for (final (cx, cy, r, i) in _bubbles) {
    final d = _dist(x, y, cx, cy);
    if (d > r) continue;
    final t = 1 - d / r;
    // A soft edge, and a paler heart where the water pooled.
    if (t < 0.38 && !dither(x, y, t / 0.38)) continue;
    final ink = [k.a, k.b, k.c][i];
    if (t > 0.72) return _blend(x, y, (t - 0.72) * 2.2, ink, paperWhite);
    return ink;
  }
  return null;
}

// --- A row of swirl skulls -------------------------------------------------

int? _skullRow(GraphicInk k, double x, double y, String w) {
  for (final cy in [41.0, 64.0, 87.0]) {
    if ((y - cy).abs() > 14) continue;
    bool skull(double px, double py) =>
        inEllipse(px, py, 20, cy - 2, 10, 8.5) ||
        (px > 14 && px < 26 && py > cy + 2 && py < cy + 11.5);
    if (skull(x, y)) {
      if (inEllipse(x, y, 16, cy - 2, 3, 3.3) ||
          inEllipse(x, y, 24, cy - 2, 3, 3.3)) {
        return null;
      }
      if (inPoly(x, y, [(20, cy + 2), (18.6, cy + 5.5), (21.4, cy + 5.5)])) {
        return null;
      }
      if (y > cy + 6.3 && ((y < cy + 7) || ((x - 14) % 3) < 0.6)) {
        return null;
      }
      // The swirl in the bone.
      final dx = x - 20, dy = y - (cy - 1);
      final r = math.sqrt(dx * dx + dy * dy);
      final v = math.log(r + 1.2) * 2.4 + math.atan2(dy, dx) / math.pi;
      return v.floor().isEven ? k.a : k.b;
    }
    if (_edge(skull, x, y, 1.2)) return k.c;
  }
  return null;
}

// --- Swirls and starbursts -------------------------------------------------

bool _curl(double x, double y, double cx, double cy, double size, double turn) {
  final dx = x - cx, dy = y - cy;
  final r = math.sqrt(dx * dx + dy * dy);
  if (r > size) return false;
  const tau = 2 * math.pi;
  final a = ((math.atan2(dy, dx) + turn) % tau + tau) % tau;
  final p = size / (tau * 1.75);
  for (var n = 0; n < 3; n++) {
    if ((r - p * (a + tau * n)).abs() < 0.75) return true;
  }
  return false;
}

const _curls = <(double, double, double, double)>[
  (10, 12, 7, 0.0),
  (31, 34, 8, 1.2),
  (8, 60, 7, 2.5),
  (30, 84, 8, 0.6),
  (11, 110, 7, 1.8),
  (26, 122, 5, 0.0),
];
const _bursts = <(double, double, double)>[
  (30, 12, 5.5),
  (10, 36, 5),
  (31, 60, 4.5),
  (10, 86, 6),
  (32, 108, 5),
  (20, 48, 3),
  (20, 98, 3),
];

int? _swirlBurst(GraphicInk k, double x, double y, String w) {
  for (final (cx, cy, r) in _bursts) {
    if (inStar(x, y, cx, cy, r, points: 8, inner: 0.28)) return k.b;
  }
  for (final (cx, cy, size, turn) in _curls) {
    if (_curl(x, y, cx, cy, size, turn)) return k.a;
  }
  for (final (cx, cy) in const [
    (20.0, 24.0),
    (4.0, 48.0),
    (36.0, 72.0),
    (20.0, 72.0),
    (5.0, 98.0),
    (36.0, 122.0),
    (20.0, 6.0),
  ]) {
    if (inStar(x, y, cx, cy, 2.2, points: 4, inner: 0.3)) return k.c;
  }
  return null;
}

// --- A painted landscape ---------------------------------------------------

double _tri(double v) => ((v % 2) - 1).abs();

int? _landscape(GraphicInk k, double x, double y, String w) {
  final tx = x.floor(), ty = y.floor();
  // (Sun and stars at the nose, peaks and hills between the trucks, the
  // road running out under the tail.)
  final ridge = 40 + 8 * _tri(x / 9 + 0.3);
  if (y < ridge) {
    if (inEllipse(x, y, 27, 12, 5.5, 5.5)) return paperWhite;
    if (y < 20 && hash01(tx, ty, 71) < 0.025) return paperWhite;
    if (y > 24) return _blend(x, y, (y - 24) / 24 * 0.5, k.deck, k.b);
    return null;
  }
  if (y > 78) {
    // The valley floor: a road winding away, a bare tree, brush marks.
    for (final (ax, ay, bx, by) in const [
      (34.0, 96.0, 33.0, 80.0),
      (33.0, 83.0, 28.0, 76.0),
      (33.0, 82.0, 38.0, 73.0),
      (33.5, 88.0, 37.5, 82.0),
    ]) {
      if (toLine(x, y, ax, ay, bx, by) < 1.0) return inkBlack;
    }
    final xr = 17 + 7 * math.sin((y - 78) * 0.14);
    if ((x - xr).abs() < 1.6 + (y - 78) * 0.13) return k.b;
    if (((x - y * 0.7) % 5).abs() < 1) return inkBlack;
    return k.c;
  }
  final hill = 58 + 5 * math.sin(x * 0.35 + 2) + 3 * math.sin(x * 0.9);
  if (y > hill) {
    for (final (ax, ay, bx, by) in const [
      (33.0, 83.0, 28.0, 76.0),
      (33.0, 82.0, 38.0, 73.0),
      (33.0, 80.0, 32.0, 70.0),
    ]) {
      if (toLine(x, y, ax, ay, bx, by) < 1.0) return inkBlack;
    }
    // Brush strokes down the hillside.
    if (y > hill + 8 && ((x + y * 0.5) % 4) < 1) return k.c;
    return k.a;
  }
  if (y < ridge + 3.5) return paperWhite; // snow on the peaks
  return k.c;
}

// --- A marker-doodle monster with stars ------------------------------------

bool _monster(double x, double y) =>
    inStar(x, y, 20, 62, 15, points: 11, inner: 0.8) ||
    toLine(x, y, 7, 64, 2.5, 57) < 1.6 ||
    toLine(x, y, 33, 64, 37.5, 57) < 1.6 ||
    toLine(x, y, 15, 75, 13, 82) < 1.6 ||
    toLine(x, y, 25, 75, 27, 82) < 1.6;

const _doodleStars = <(double, double, double, int)>[
  (8, 22, 5, 1),
  (32, 30, 4, 2),
  (33, 100, 5.5, 1),
  (8, 108, 4.5, 2),
  (20, 14, 3, 2),
  (20, 118, 3.2, 1),
  (35, 46, 2.6, 2),
];

int? _doodleMonster(GraphicInk k, double x, double y, String w) {
  if (_monster(x, y)) {
    for (final ex in [15.0, 25.0]) {
      if (inEllipse(x, y, ex + 0.9, 56.8, 1.6, 1.6)) return inkBlack;
      if (inEllipse(x, y, ex, 56, 3.6, 3.6)) return paperWhite;
      if (inEllipse(x, y, ex, 56, 4.6, 4.6)) return inkBlack;
    }
    if (inEllipse(x, y, 20, 68, 8.5, 4.2)) {
      for (var i = 0; i < 5; i++) {
        final x0 = 12.0 + i * 3.4;
        if (inPoly(x, y, [(x0, 64), (x0 + 1.7, 69), (x0 + 3.4, 64)])) {
          return paperWhite;
        }
      }
      return inkBlack;
    }
    if (inEllipse(x, y, 20, 68, 9.5, 5.2)) return inkBlack;
    if (inEllipse(x, y, 20, 77, 4.5, 2.4)) return k.b;
    return k.a;
  }
  if (_edge(_monster, x, y, 1.8)) return inkBlack;
  for (final (cx, cy, r, i) in _doodleStars) {
    if (inStar(x, y, cx, cy, r, inner: 0.48)) return i == 1 ? k.b : k.c;
    if (inStar(x, y, cx, cy, r + 1.5, inner: 0.52)) return inkBlack;
  }
  // Marker scribbles: short dashes flying off the monster.
  for (final (ax, ay, bx, by) in const [
    (4.0, 40.0, 8.0, 44.0),
    (36.0, 38.0, 32.0, 42.0),
    (3.0, 84.0, 7.0, 80.0),
    (37.0, 86.0, 33.0, 82.0),
    (14.0, 96.0, 15.0, 102.0),
    (26.0, 96.0, 25.0, 102.0),
  ]) {
    if (toLine(x, y, ax, ay, bx, by) < 0.8) return inkBlack;
  }
  return null;
}

// --- Moustache tiling ------------------------------------------------------

/// A handlebar moustache: [u] along it, [v] across (down positive).
bool _stache(double u, double v) =>
    (inEllipse(u, v, -2.8, 0.3, 3.4, 1.5) ||
        inEllipse(u, v, 2.8, 0.3, 3.4, 1.5) ||
        inEllipse(u, v, -5.7, -1.2, 1.5, 0.9) ||
        inEllipse(u, v, 5.7, -1.2, 1.5, 0.9)) &&
    !inEllipse(u, v, 0, -1.8, 1.3, 1.1);

int? _moustaches(GraphicInk k, double x, double y, String w) {
  for (var col = 0; col < 4; col++) {
    final cx = 6.0 + col * 9.5;
    if ((x - cx).abs() > 3) continue;
    final shift = col.isOdd ? 8.0 : 0.0;
    final row = ((y - shift) / 16).floor();
    final cy = row * 16 + 8 + shift;
    if (_stache(y - cy, x - cx)) return [k.a, k.b, k.c][(col + row) % 3];
  }
  return null;
}

// --- A toothy blob face ----------------------------------------------------

bool _blob(double x, double y) =>
    inEllipse(x, y, 20, 66, 17, 40) ||
    inEllipse(x, y, 8, 34, 6, 7) ||
    inEllipse(x, y, 31, 29, 7, 8) ||
    inEllipse(x, y, 19, 22, 7, 6) ||
    inEllipse(x, y, 12, 108, 4, 7) ||
    inEllipse(x, y, 26, 112, 4, 9);

int? _blobFace(GraphicInk k, double x, double y, String w) {
  if (_blob(x, y)) {
    if (inEllipse(x, y, 12.4, 47, 0.9, 0.9) ||
        inEllipse(x, y, 26.4, 47, 0.9, 0.9)) {
      return paperWhite;
    }
    if (inEllipse(x, y, 13, 48, 2.2, 3) || inEllipse(x, y, 27, 48, 2.2, 3)) {
      return inkBlack;
    }
    if (inEllipse(x, y, 20, 69, 15, 11)) {
      for (var i = 0; i < 6; i++) {
        final x0 = 6.0 + i * 4.6;
        if (inPoly(x, y, [(x0, 59), (x0 + 2.3, 66), (x0 + 4.6, 59)]) ||
            inPoly(x, y, [(x0 + 2.3, 79), (x0 + 4.6, 72), (x0 + 6.9, 79)])) {
          return paperWhite;
        }
      }
      if (inEllipse(x, y, 20, 76, 5, 3)) return k.b;
      return inkBlack;
    }
    if (inEllipse(x, y, 6, 56, 3, 2) || inEllipse(x, y, 34, 56, 3, 2)) {
      return k.c;
    }
    return k.a;
  }
  if (_edge(_blob, x, y, 1.6)) return inkBlack;
  return null;
}

// --- Big daisies -----------------------------------------------------------

const _daisyHeads = <(double, double, double, double)>[
  (10, 18, 9, 0),
  (31, 40, 10, 0.4),
  (8, 66, 9.5, 0.2),
  (30, 90, 10.5, 0.6),
  (11, 112, 9, 0.3),
  (34, 12, 6, 0.1),
  (33, 122, 6, 0.5),
];
const _leaves = <(double, double, double, double)>[
  (22, 54, 3, 7.5),
  (17, 80, 3, 7),
  (22, 104, 3, 6.5),
  (21, 30, 2.6, 6),
];

int? _daisies(GraphicInk k, double x, double y, String w) {
  for (final (cx, cy, r, turn) in _daisyHeads) {
    if ((x - cx).abs() > r + 1 || (y - cy).abs() > r + 1) continue;
    if (inEllipse(x, y, cx, cy, r * 0.32, r * 0.32)) return k.b;
    for (var p = 0; p < 6; p++) {
      final a = turn + p * math.pi / 3;
      if (inEllipse(
        x,
        y,
        cx + math.sin(a) * r * 0.6,
        cy - math.cos(a) * r * 0.6,
        r * 0.42,
        r * 0.42,
      )) {
        return k.a;
      }
    }
  }
  for (final (cx, cy, rx, ry) in _leaves) {
    if (inEllipse(x, y, cx, cy, rx, ry)) {
      return (x - cx).abs() < 0.45 ? null : k.c;
    }
  }
  return null;
}

const _k = inkBlack, _w = paperWhite;

/// The graphics of this file, each in three bold colourways.
const popGraphics = <DeckGraphic>[
  DeckGraphic('handprints', 'Heat-map handprints', _handprints, [
    ('Thermal', GraphicInk(0xFF1A1440, 0xFFFFD21F, 0xFFFF3B6B, 0xFF7A3FE0)),
    ('Infrared', GraphicInk(_k, _w, 0xFFFF7A1A, 0xFFE2261C)),
    ('Cold snap', GraphicInk(0xFF0C2238, 0xFFB6F032, 0xFF1FCB8B, 0xFF19B5C8)),
  ]),
  DeckGraphic('whorl', 'Fingerprint star', _whorl, [
    ('Crimson', GraphicInk(0xFFE2261C, _k, 0xFFFFD21F, _k)),
    ('Lagoon', GraphicInk(0xFF19B5C8, _w, 0xFFFF3B6B, _w)),
    ('Grape', GraphicInk(0xFF7A3FE0, 0xFFB6F032, 0xFFFF7A1A, _k)),
  ]),
  DeckGraphic('marble', 'Marbled paint', _marble, [
    ('Pour', GraphicInk(0xFFFF3B6B, 0xFF19B5C8, 0xFFFFD21F, 0xFF7A3FE0)),
    ('Lava', GraphicInk(_k, 0xFFE2261C, 0xFFFF7A1A, 0xFFFFD21F)),
    ('Sea glass', GraphicInk(_w, 0xFF1FCB8B, 0xFF2447D6, 0xFFB6F032)),
  ]),
  DeckGraphic('dizzy', 'Dizzy face', _dizzy, [
    ('Woozy', GraphicInk(0xFF2447D6, 0xFFFFD21F, 0xFFFF7ACB, _w)),
    ('Seasick', GraphicInk(0xFFFF7ACB, 0xFFB6F032, 0xFFFF3B6B, 0xFFFFD21F)),
    ('Knocked out', GraphicInk(_k, 0xFFFF7A1A, 0xFFFF3B6B, 0xFFFFD21F)),
  ], note: 'Ours: X eyes and a wobbly grin, stars going round.'),
  DeckGraphic('beach', 'Frog at the beach', _beach, [
    ('Saturday', GraphicInk(0xFF9BDDF0, 0xFF5FCB3A, 0xFFFFD21F, 0xFF1FA7B0)),
    ('Sunset', GraphicInk(0xFFFF7ACB, 0xFFB6F032, 0xFFFF7A1A, 0xFF7A3FE0)),
    ('Postcard', GraphicInk(0xFFF4E3B8, 0xFFFF5A4F, 0xFFFFD21F, 0xFF2447D6)),
  ], note: 'A 70s cartoon frog in shades, our own.'),
  DeckGraphic('pastelStars', 'Pastel stars', _stars, [
    ('Sherbet', GraphicInk(0xFFFFB3D1, 0xFFFFE680, 0xFFB8E8FF, 0xFFC8B4FF)),
    ('Mint', GraphicInk(0xFF9EE6D8, 0xFFFFB3D1, 0xFFFFE680, _w)),
    ('Sky', GraphicInk(0xFFB8E8FF, 0xFFFF7ACB, 0xFFFFD21F, 0xFFB6F032)),
  ]),
  DeckGraphic('bokeh', 'Watercolour bubbles', _bokeh, [
    ('Blossom', GraphicInk(_w, 0xFFFF7ACB, 0xFFFFD21F, 0xFF19B5C8)),
    ('Dusk', GraphicInk(0xFF1A1440, 0xFFFF3B6B, 0xFF7A3FE0, 0xFF19B5C8)),
    ('Lemonade', GraphicInk(0xFFFFE680, 0xFFFF5A4F, 0xFF1FCB8B, 0xFFFF7ACB)),
  ]),
  DeckGraphic('skullRow', 'Swirl skulls', _skullRow, [
    ('Candy', GraphicInk(_k, 0xFFFF7ACB, 0xFFFF3B6B, 0xFFFF7ACB)),
    ('Toxic', GraphicInk(0xFF7A3FE0, 0xFFB6F032, 0xFF1FCB8B, _w)),
    ('Bone', GraphicInk(0xFFE2261C, _w, 0xFFFFD21F, _k)),
  ]),
  DeckGraphic('swirlBurst', 'Swirls and starbursts', _swirlBurst, [
    ('Grape', GraphicInk(0xFF7A3FE0, _w, 0xFFFFD21F, 0xFFFF7ACB)),
    ('Tangerine', GraphicInk(0xFFFF7A1A, 0xFF2447D6, _w, 0xFFFFD21F)),
    ('Deep', GraphicInk(0xFF0C2238, 0xFF19B5C8, 0xFFFF3B6B, 0xFFB6F032)),
  ]),
  DeckGraphic('landscape', 'Painted valley', _landscape, [
    ('Dawn', GraphicInk(0xFF2447D6, 0xFFFF5A4F, 0xFFFF7A1A, 0xFF7A3FE0)),
    ('Noon', GraphicInk(0xFF19B5C8, 0xFF1FCB8B, 0xFFFFD21F, 0xFF2447D6)),
    ('Dusk', GraphicInk(0xFF40102A, 0xFFFF3B6B, 0xFFFFD21F, 0xFF7A3FE0)),
  ]),
  DeckGraphic('doodleMonster', 'Doodle monster', _doodleMonster, [
    ('Marker', GraphicInk(_w, 0xFFFF7ACB, 0xFFFFD21F, 0xFF19B5C8)),
    ('Blacklight', GraphicInk(_k, 0xFFB6F032, 0xFFFF3B6B, 0xFF19B5C8)),
    ('Grape soda', GraphicInk(0xFF7A3FE0, 0xFFFF7A1A, 0xFFFFD21F, 0xFFB6F032)),
  ], note: 'Our own furry thing, stars flying off it.'),
  DeckGraphic('moustaches', 'Moustaches', _moustaches, [
    ('Barber', GraphicInk(0xFFF4EFE2, _k, 0xFFFF3B6B, 0xFF19B5C8)),
    ('Glitter', GraphicInk(_w, 0xFF7A3FE0, 0xFFFF7ACB, 0xFF2447D6)),
    ('Mustard', GraphicInk(0xFFFFD21F, _k, 0xFFE2261C, 0xFF2447D6)),
  ]),
  DeckGraphic('blobFace', 'Toothy blob', _blobFace, [
    ('Bubblegum', GraphicInk(0xFFFFD21F, 0xFFFF7ACB, 0xFFFF3B6B, 0xFFB6F032)),
    ('Slime', GraphicInk(0xFF7A3FE0, 0xFFB6F032, 0xFFFF3B6B, 0xFF19B5C8)),
    ('Ghost', GraphicInk(0xFF2447D6, _w, 0xFFFF3B6B, 0xFF19B5C8)),
  ], note: 'Our own lumpy blob, all teeth.'),
  DeckGraphic('daisies', 'Big daisies', _daisies, [
    ('Meadow', GraphicInk(0xFF1FCB8B, _w, 0xFFFFD21F, 0xFF0E8F5A)),
    ('Blush', GraphicInk(0xFFFFB3D1, _w, 0xFFFF7A1A, 0xFF1FCB8B)),
    ('Pop', GraphicInk(0xFF2447D6, 0xFFFFD21F, 0xFFFF3B6B, 0xFFB6F032)),
  ]),
];
