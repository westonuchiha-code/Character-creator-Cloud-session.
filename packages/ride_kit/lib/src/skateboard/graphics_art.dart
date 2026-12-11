/// Deck graphics of our prints, drawn for a
/// deck: tall, nose up, the main picture between the trucks (which sit
/// about rows 28 and 102 of the 128).
library;

import 'dart:math' as math;

import '../pix.dart';
import 'graphics.dart';

/// How far ([x], [y]) is from the line through [p].
double _toPath(double x, double y, List<(double, double)> p) {
  var best = 1e9;
  for (var i = 0; i + 1 < p.length; i++) {
    final d = toLine(x, y, p[i].$1, p[i].$2, p[i + 1].$1, p[i + 1].$2);
    if (d < best) best = d;
  }
  return best;
}

/// A cross with arms [r] long, [t] thick.
bool _cross(double x, double y, double cx, double cy, double r, double t) =>
    toLine(x, y, cx - r, cy - r, cx + r, cy + r) < t ||
    toLine(x, y, cx - r, cy + r, cx + r, cy - r) < t;

/// A run of paint down from [y0] to a blob at [y1].
bool _drip(double x, double y, double cx, double y0, double y1, double t) =>
    toLine(x, y, cx, y0, cx, y1) < t ||
    inEllipse(x, y, cx, y1, t + 0.9, t + 1.6);

/// Whether a thing [inside] has an edge within [g] of ([x], [y]).
bool _near(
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

/// The sprayed frown: struck-out eyes in blots, a wide frown, paint
/// running to the tail, over a haze of spray dots.
int? ownerSprayArt(GraphicInk k, double x, double y, String w) {
  // The brow in one stroke, hair ticks over it.
  if (_toPath(x, y, [(4, 43), (11, 38.5), (22, 36.5), (36, 40.5)]) < 1.5) {
    return k.c;
  }
  for (final cx in [10.0, 16.0, 22.0, 28.0]) {
    if (toLine(x, y, cx, 26 + (cx - 19).abs() * 0.3, cx - 1, 32) < 0.7) {
      return k.c;
    }
  }
  for (final (cx, run) in [(10.5, 108.0), (29.5, 92.0)]) {
    if (_cross(x, y, cx, 53, 5.4, 1.3)) return k.c;
    if (_drip(x, y, cx, 57, run, 0.8)) return k.c;
  }
  if (_toPath(x, y, [(15, 62), (17, 66.5), (20, 63), (23, 66.5), (25, 62)]) <
      0.85) {
    return k.c;
  }
  if (_toPath(x, y, [(7, 87), (12, 79), (20, 76.5), (28, 79), (33, 87)]) <
      1.5) {
    return k.c;
  }
  if (_drip(x, y, 33, 87, 118, 0.7) || _drip(x, y, 7, 87, 97, 0.7)) return k.c;
  // A scrape of another colour.
  if (x > 26 && x < 37 && y > 68 && y < 71) return k.b;
  // Blots of spray behind the eyes, then the haze, in dots.
  final gx = (x / 2.5).floor() * 2.5 + 1.25,
      gy = (y / 2.5).floor() * 2.5 + 1.25;
  final dd = (x - gx) * (x - gx) + (y - gy) * (y - gy);
  for (final cx in [10.5, 29.5]) {
    if (inEllipse(gx, gy, cx, 53, 9, 9) && dd < 1.1) return k.b;
  }
  final hx = (gx - 20) / 21, hy = (gy - 60) / 46;
  final tone = 1.1 - 1.2 * (hx * hx + hy * hy);
  if (tone > 0.1 && dd < tone.clamp(0.0, 1.0) * 1.9) return k.a;
  if (hash01(x.floor(), y.floor(), 31) < 0.012) return k.c;
  return null;
}

// Deck versions of character_kit's `street_*` prints (ideas from the
// owner's street photos from Japan; every drawing, word and sign ours).

/// A sprayed oni on speckled concrete: horns, a scowl, tusks, paint
/// running a long way to the tail. The same on both sides, but for the
/// runs.
int? streetOniArt(GraphicInk k, double x, double y, String w) {
  final ax = (x - 20).abs();
  bool face(double px, double py) {
    final a = (px - 20).abs();
    return inEllipse(a, py, 0, 60, 15.5, 13) ||
        inPoly(a, py, [(0, 58), (14.6, 62), (9, 79), (0, 82)]);
  }

  // Brows, eyes, the mark on the brow.
  if (toLine(ax, y, 2.6, 58.2, 12, 52.6) < 1.3) return inkBlack;
  if (inEllipse(ax, y, 7.4, 60.6, 3.7, 2.5)) {
    if (inEllipse(ax, y, 6.3, 60.8, 1.2, 1.5)) return inkBlack;
    return y < 59.2 + (ax - 4) * -0.25 ? inkBlack : paperWhite;
  }
  if (inEllipse(ax, y, 7.4, 60.6, 4.6, 3.4)) return inkBlack;
  if (inPoly(ax, y, [(0, 47.5), (2.2, 51), (0, 54.5)])) return k.b;
  if (inEllipse(ax, y, 2, 66.4, 1.2, 0.9)) return inkBlack;
  // The mouth: bars of teeth, tusks up from the corners.
  if (inPoly(ax, y, [(7.2, 71.5), (11, 71.5), (9.6, 64.5)])) return paperWhite;
  if (inPoly(ax, y, [(6.2, 72.4), (12, 72.4), (9.6, 63)])) return inkBlack;
  if (ax < 10.5 && y > 70 && y < 77.5) {
    if (y > 71.2 && y < 76.3 && ax < 9.4 && (ax + 1.2) % 3.4 > 1) {
      return paperWhite;
    }
    return inkBlack;
  }
  // Horns.
  if (inPoly(ax, y, [(6.5, 50), (12.4, 37), (13.6, 51.5)])) {
    return y > 46.5 ? k.b : paperWhite;
  }
  if (inPoly(ax, y, [(5, 51.5), (12.4, 34.5), (15.2, 53)])) return inkBlack;
  // Runs of paint from the jaw.
  for (final (cx, y0, y1) in [
    (9.5, 74.0, 95.0),
    (15.0, 78.0, 114.0),
    (21.5, 80.0, 104.0),
    (27.0, 78.0, 121.0),
    (32.5, 68.0, 88.0),
    (6.0, 64.0, 80.0),
  ]) {
    if (_drip(x, y, cx, y0, y1, 0.85)) return k.a;
  }
  if (face(x, y)) {
    // A darker spray down the cheeks.
    return ax > 9.5 && dither(x, y, (ax - 9.5) / 7) ? k.b : k.a;
  }
  if (_near(face, x, y, 1.5)) return inkBlack;
  // The haze of the can round it, then the concrete's speckle.
  final hx = (x - 20) / 22, hy = (y - 62) / 34;
  final tone = 1 - (hx * hx + hy * hy);
  if (tone > 0 && dither(x, y, tone * 0.5)) return k.c;
  if (hash01(x.floor(), y.floor(), 17) < 0.035) return k.c;
  // Somebody's marks by the nose and the tail.
  for (final (cx, cy) in [(11.0, 12.0), (28.0, 17.0), (20.0, 122.0)]) {
    if (_cross(x, y, cx, cy, 2.2, 0.6)) return k.b;
  }
  return null;
}

/// The one-eyed calico on its wall under a big moon, its tail hanging
/// all the way down the deck, paw prints beside it.
int? streetCatArt(GraphicInk k, double x, double y, String w) {
  bool cat(double px, double py) =>
      inEllipse(px, py, 19, 69, 9, 11.5) ||
      inEllipse(px, py, 19, 53, 8, 6.8) ||
      inPoly(px, py, [(11.4, 52), (11.6, 42.5), (17.5, 47.5)]) ||
      inPoly(px, py, [(26.6, 52), (26.4, 42.5), (20.5, 47.5)]);
  final tailPath = [
    (26.0, 78.0),
    (30.5, 86.0),
    (28.0, 96.0),
    (23.0, 104.0),
    (25.0, 113.0),
    (30.0, 118.0),
  ];
  // The face: one eye shut for good, one wide open.
  if (toLine(x, y, 13.4, 53.2, 17, 54.4) < 0.7 ||
      toLine(x, y, 14.6, 51.6, 15.6, 56) < 0.45) {
    return inkBlack;
  }
  if (inEllipse(x, y, 23, 53.8, 2, 2.3)) {
    return (x - 23).abs() < 0.6 ? inkBlack : k.b;
  }
  if (inEllipse(x, y, 23, 53.8, 2.8, 3.1)) return inkBlack;
  if (inPoly(x, y, [(18, 56.4), (20, 56.4), (19, 57.8)])) return k.a;
  if (toLine(x, y, 19, 57.8, 17.4, 59.2) < 0.45 ||
      toLine(x, y, 19, 57.8, 20.6, 59.2) < 0.45) {
    return inkBlack;
  }
  // The wall: a cap, then courses of brick.
  final onWall = y > 80 && y < 93;
  if (cat(x, y) && !(onWall && y > 82)) {
    // Front legs.
    if (y > 70 && ((x - 16.6).abs() < 0.5 || (x - 21.4).abs() < 0.5)) {
      return inkBlack;
    }
    // Patches.
    if (inEllipse(x, y, 12.5, 47.5, 6, 6.5) ||
        inEllipse(x, y, 24.5, 70, 4.2, 5.6)) {
      return k.a;
    }
    if (inEllipse(x, y, 26, 47, 5.5, 5.5) ||
        inEllipse(x, y, 13, 74, 3.6, 4.4)) {
      return inkBlack;
    }
    return paperWhite;
  }
  if (y < 81.5 && _near(cat, x, y, 1.4)) return inkBlack;
  final t = _toPath(x, y, tailPath);
  if (y > 79 && t < 2) {
    return ((y - 79) / 5).floor() % 3 == 1 ? inkBlack : k.a;
  }
  if (y > 79 && t < 3) return inkBlack;
  if (onWall) {
    if (y < 82.5) return inkBlack;
    final row = ((y - 82.5) / 3.5).floor();
    if ((y - 82.5) % 3.5 < 0.8) return inkBlack;
    if ((x + (row.isOdd ? 4 : 0)) % 8 < 0.9) return inkBlack;
    return k.c;
  }
  // The moon at the nose, a wire across it, paws walking to the tail.
  final md = math.sqrt((x - 24) * (x - 24) + (y - 13) * (y - 13));
  if (md < 8.5) {
    return inEllipse(x, y, 27.5, 10.5, 6.6, 6.6) ? null : k.b;
  }
  if (toLine(x, y, 0, 33, 40, 38) < 0.6 || toLine(x, y, 0, 36, 40, 43) < 0.6) {
    return inkBlack;
  }
  for (final (cx, cy) in [(9.0, 100.0), (14.0, 109.0), (8.0, 118.0)]) {
    if (inEllipse(x, y, cx, cy + 1, 1.7, 1.4)) return k.c;
    for (final dx in [-1.8, 0.0, 1.8]) {
      if (inEllipse(x, y, cx + dx, cy - 1.2 + dx.abs() * 0.4, 0.8, 0.8)) {
        return k.c;
      }
    }
  }
  return null;
}

/// One of our stickers round (0, 0): the die-cut white rim and its line
/// included.
int? _sticker(GraphicInk k, int kind, double dx, double dy) {
  final d = math.sqrt(dx * dx + dy * dy);
  switch (kind) {
    case 0: // an eye
      if (d < 1.4) return inkBlack;
      if (d < 2.7) return paperWhite;
      if (d < 4.7) return k.a;
      if (d < 5.7) return paperWhite;
      return d < 6.3 ? inkBlack : null;
    case 1: // a burst with a !
      if (dx.abs() < 0.7 && ((dy > -3 && dy < 0.8) || (dy > 1.6 && dy < 3))) {
        return inkBlack;
      }
      if (inStar(dx, dy, 0, 0, 5.2, points: 10, inner: 0.72)) return k.b;
      if (inStar(dx, dy, 0, 0, 6.3, points: 10, inner: 0.76)) {
        return paperWhite;
      }
      return inStar(dx, dy, 0, 0, 7, points: 10, inner: 0.8) ? inkBlack : null;
    case 2: // a heart
      if (inHeart(dx, dy, 0, 0, 3.5)) return k.c;
      if (inHeart(dx, dy, 0, 0, 4.6)) return paperWhite;
      return inHeart(dx, dy, 0, 0, 5.2) ? inkBlack : null;
    case 3: // a sign of nothing in particular
      if (d < 5 && (d > 3.5 || toLine(dx, dy, -2.7, -2.7, 2.7, 2.7) < 0.8)) {
        return k.c;
      }
      if (d < 5) return paperWhite;
      return d < 5.7 ? inkBlack : null;
    case 4: // a little ghost
      bool body(double g) =>
          inEllipse(dx, dy, 0, -1, 3.6 + g, 3.6 + g) ||
          (dx.abs() < 3.6 + g && dy > -1 && dy < 3.8 + g);
      if (inEllipse(dx.abs(), dy, 1.4, -1.2, 0.8, 1)) return inkBlack;
      if (body(0)) {
        return dy > 2.6 && (dx + 3.6) % 2.4 < 1.2 ? paperWhite : k.a;
      }
      if (body(1)) return paperWhite;
      return body(1.6) ? inkBlack : null;
    default: // a made-up word
      if (textInk('ZUBO', (dx + 5.4) / 0.48, (dy + 1.5) / 0.6)) {
        return inkBlack;
      }
      if (dx.abs() < 6.2 && dy.abs() < 2.6) return k.b;
      if (dx.abs() < 7 && dy.abs() < 3.4) return paperWhite;
      return dx.abs() < 7.6 && dy.abs() < 4 ? inkBlack : null;
  }
}

/// A sticker bomb: our die-cut stickers heaped over the whole deck.
int? streetStickersArt(GraphicInk k, double x, double y, String w) {
  const pitch = 11.0;
  final ci = (x / pitch).floor(), cj = (y / pitch).floor();
  int? best;
  var top = -1.0;
  for (var j = cj - 1; j <= cj + 1; j++) {
    for (var i = ci - 1; i <= ci + 1; i++) {
      final rank = hash01(i, j, 41);
      if (rank < top) continue;
      final cx = (i + 0.5) * pitch + (hash01(i, j, 5) - 0.5) * 5;
      final cy = (j + 0.5) * pitch + (hash01(i, j, 9) - 0.5) * 5;
      final a = (hash01(i, j, 13) - 0.5) * 0.9;
      final dx = x - cx, dy = y - cy;
      final c = _sticker(
        k,
        (i * 5 + j * 3 + (hash01(i, j, 3) * 2).floor()) % 6,
        dx * math.cos(a) + dy * math.sin(a),
        dy * math.cos(a) - dx * math.sin(a),
      );
      if (c != null) {
        best = c;
        top = rank;
      }
    }
  }
  return best;
}

/// The all-night poster, tall: a banner of stars, a star inside a big
/// round letter, MOON SNAX, sparkles, a price in a burst.
int? streetPosterArt(GraphicInk k, double x, double y, String w) {
  // Sparkles.
  for (final (cx, cy, r) in [
    (6.0, 38.0, 3.2),
    (34.5, 42.0, 2.6),
    (7.0, 97.0, 2.6),
    (33.0, 92.5, 3.2),
    (12.0, 121.0, 2.2),
  ]) {
    if (inStar(x, y, cx, cy, r, points: 4, inner: 0.28)) return paperWhite;
  }
  // The banner at the nose.
  if (y > 7 && y < 19) {
    if (y < 8.2 || y > 17.8) return paperWhite;
    if (inStar(x, y, (x / 10).floor() * 10 + 5, 13, 3.4)) return paperWhite;
    return k.b;
  }
  // The big letter with its star.
  final dx = x - 20, dy = y - 53;
  final d = math.sqrt(dx * dx + dy * dy);
  if (inStar(x, y, 20, 53.4, 7.2)) return k.b;
  if (d < 8.8) return inkBlack;
  if (d < 13.4) return k.a;
  if (d < 14.8) return inkBlack;
  // The words, with their shadows.
  for (final (word, top, col) in [
    ('MOON', 71.0, paperWhite),
    ('SNAX', 82.0, k.a),
  ]) {
    if (textInk(word, (x - 2.4) / 1.55, (y - top) / 1.8)) return col;
    if (textInk(word, (x - 3.4) / 1.55, (y - top - 1) / 1.8)) return inkBlack;
  }
  // The price.
  if (textInk('88', (x - 20.6) / 1.1, (y - 108.6) / 1.4)) return paperWhite;
  if (inStar(x, y, 26.5, 112, 8.6, points: 11, inner: 0.76)) return k.b;
  if (inStar(x, y, 26.5, 112, 10, points: 11, inner: 0.8)) return paperWhite;
  // Rays from behind the letter.
  if (y > 22 && y < 68 && d > 14.8) {
    final a = math.atan2(dy, dx) * 9 / math.pi;
    if (a.floor().isEven) return k.c;
  }
  return null;
}
