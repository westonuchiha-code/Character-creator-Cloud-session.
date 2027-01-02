/// The dog's texture page: one small picture holding the coat of the
/// trunk and neck, head and legs (its pattern and points, soft-edged, the
/// hair's lie brushed in), the tail, ears, nose, paws and pads, eyes,
/// teeth, claws, tongue and collar, painted over the owner's photo tiles
/// (paper grain in the fur, leather on the ears and collar, rubber on the
/// nose and pads), cut to 15-bit colour like a PS1 page.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, TexRect, mixColor, photoTile, shadeColor;

import 'spec.dart';

/// The page is laid out in texels of a 128 square (scaled up for the
/// finer looks).
const dogPageTexels = 128.0;

abstract final class DogTex {
  static const torso = TexRect(0, 0, 64, 48);
  static const head = TexRect(0, 48, 64, 32);
  static const legF = TexRect(0, 80, 32, 32);
  static const legH = TexRect(32, 80, 32, 32);
  static const earOut = TexRect(64, 0, 32, 32);
  static const earIn = TexRect(96, 0, 32, 32);
  static const jaw = TexRect(64, 32, 32, 16);
  static const nose = TexRect(96, 32, 16, 16);
  static const eye = TexRect(112, 32, 16, 16);
  static const paw = TexRect(64, 48, 16, 16);
  static const toe = TexRect(80, 48, 16, 16);
  static const claw = TexRect(96, 48, 16, 16);
  static const tooth = TexRect(112, 48, 16, 16);
  static const tongue = TexRect(64, 64, 16, 16);
  static const tag = TexRect(80, 64, 16, 16);
  static const collar = TexRect(96, 64, 32, 16);
  static const tail = TexRect(64, 80, 64, 16);
  static const tuftCoat = TexRect(64, 96, 16, 16);
  static const tuftUnder = TexRect(80, 96, 16, 16);
  static const tuftPattern = TexRect(96, 96, 16, 16);
  static const lid = TexRect(112, 96, 16, 16);
}

const _black = 0xFF000000, _white = 0xFFFFFFFF;

/// A repeatable hash 0..1 of two whole numbers.
double _hash(int x, int y, [int seed = 0]) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

/// Smooth noise 0..1 at (x, y) (cells of one unit; [wrap]: x comes
/// round again after that many cells).
double _noise(double x, double y, int seed, [int wrap = 0]) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = x - x0, fy = y - y0;
  double s(double t) => t * t * (3 - 2 * t);
  int wx(int v) => wrap > 0 ? v % wrap : v;
  final a = _hash(wx(x0), y0, seed), b = _hash(wx(x0 + 1), y0, seed);
  final c = _hash(wx(x0), y0 + 1, seed), d = _hash(wx(x0 + 1), y0 + 1, seed);
  final top = a + (b - a) * s(fx), bot = c + (d - c) * s(fx);
  return top + (bot - top) * s(fy);
}

int _to15(int c) {
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

double _ramp(double x, double a, double b) =>
    ((x - a) / (b - a)).clamp(0.0, 1.0);

double _soft(double x, double a, double b) {
  final t = _ramp(x, a, b);
  return t * t * (3 - 2 * t);
}

/// A fixed number for each part, so its markings are the same on every
/// machine.
int _partSeed(String part) => part.codeUnits.fold(7, (a, c) => a * 31 + c);

/// How much of each colour a place of the coat shows: (the pattern, the
/// underside, the points), each 0..1 with soft edges. [part]: 'torso' (u
/// round it, 0.5 its back; v from the head, 0, down the neck to
/// [neckV] and along the back to the rump, 1), 'head' (u round, 0.5 its
/// top; v from the nose, 0, back), 'legF' / 'legH' (u round, v down the
/// leg), 'tail' (u along it, v round), 'ear' (v from its tip, 0).
(double, double, double) dogCoatAt(DogSpec s, String part, double u, double v) {
  const neckV = 0.26;
  final side = (u - 0.5).abs() * 2; // (0 the top .. 1 underneath)
  final leg = part == 'legF' || part == 'legH';
  final vStop = (1 - s.stop) / 2;
  // (A wobble for every edge, so none is ruled.)
  final wob = _noise(u * 12, v * 9, 3, 12) - 0.5;

  // The underside: belly, chest and throat; the legs' insides; the
  // muzzle's underside and the jaw.
  var under = 0.0;
  switch (part) {
    case 'torso':
      under = _soft(side + 0.12 * wob, 0.6, 0.84);
    case 'head':
      under =
          _soft(side + 0.1 * wob, 0.62, 0.86) *
          _soft(v, vStop + 0.2, vStop - 0.1);
    case 'tail':
      under = 0.6 * _soft((v - 0.5).abs() * 2 + 0.1 * wob, 0.6, 0.9);
    case 'legF' || 'legH':
      under =
          0.5 * _soft(1 - side + 0.1 * wob, 0.55, 0.9) * _soft(v, 0.05, 0.3);
  }

  var pat = 0.0;
  switch (s.pattern) {
    case 'patches':
      final n = part == 'torso'
          ? _noise(u * 4, v * 5, 17, 4)
          : part == 'head'
          ? _noise(u * 3 + 1.3, v * 2.2, 23, 3)
          : _noise(u * 2, v * 2.5, part == 'legF' ? 29 : 31, 2);
      pat = _soft(n + 0.05 * wob, leg ? 0.6 : 0.5, leg ? 0.66 : 0.56);
      if (part == 'ear') pat = 1;
      if (part == 'tail') pat = _soft(_noise(u * 3, 0.5, 37), 0.45, 0.55);
    case 'saddle':
      if (part == 'torso') {
        pat =
            _soft(side + 0.14 * wob, 0.62, 0.48) *
            _soft(v + 0.05 * wob, neckV + 0.02, neckV + 0.14);
      } else if (part == 'tail') {
        pat =
            _soft((v - 0.5).abs() * 2 + 0.2 * wob, 0.6, 0.35) *
            _soft(u, 0.9, 0.6);
      }
    case 'spots':
      final cells = part == 'torso'
          ? 9.0
          : part == 'head'
          ? 6.0
          : 4.0;
      final gu = u * cells * (part == 'torso' ? 1.4 : 1), gv = v * cells;
      var best = 9.0;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final cx = gu.floor() + dx, cy = gv.floor() + dy;
          final seed = _partSeed(part) & 0xFF;
          if (_hash(cx, cy, 41 + seed) < 0.42) continue;
          final px = cx + 0.25 + 0.5 * _hash(cx, cy, 43 + seed);
          final py = cy + 0.25 + 0.5 * _hash(cx, cy, 47 + seed);
          final r = 0.2 + 0.2 * _hash(cx, cy, 53 + seed);
          final d =
              math.sqrt((gu - px) * (gu - px) + (gv - py) * (gv - py)) / r;
          best = math.min(best, d);
        }
      }
      pat = _soft(best + 0.25 * wob, 1.1, 0.8);
    case 'cap':
      // (The ears and the top and sides of the skull, a ragged edge
      // behind the eyes and down the cheeks.)
      if (part == 'ear') pat = 1;
      if (part == 'head') {
        pat =
            _soft(v + 0.1 * wob, vStop + 0.12, vStop + 0.24) *
            _soft(side + 0.1 * wob, 0.12, 0.3) *
            _soft(side, 0.95, 0.7);
      }
    case 'tabby':
      // (A cat's stripes: bars down the sides from a dark line along the
      // back, rings round the legs and tail, lines over the forehead and
      // from the eyes.)
      if (part == 'tail') {
        pat = _soft(math.sin(u * 30) + 0.4 * wob, 0.1, 0.5);
      } else if (leg) {
        pat = _soft(math.sin(v * 26 + 1.5 * wob) + 0.3 * wob, 0.25, 0.65);
      } else if (part == 'head') {
        final lines = math.sin((u - 0.5) * 34 + 2 * wob);
        pat = math.max(
          _soft(lines, 0.2, 0.6) *
              _soft(v, vStop + 0.08, vStop + 0.2) *
              _soft(side, 0.5, 0.3),
          // (A bar back from each eye across the cheek.)
          _soft((side - 0.52).abs() + 0.05 * wob, 0.07, 0.03) *
              _soft(v, vStop + 0.1, vStop + 0.22),
        );
      } else if (part == 'torso') {
        final spine = _soft(side + 0.06 * wob, 0.1, 0.04);
        final bars = math.sin(
          v * 62 + 4 * side + 4 * _noise(u * 4, v * 5, 67, 4),
        );
        pat = math.max(
          spine * _soft(v, neckV - 0.1, neckV),
          _soft(bars + 0.4 * wob, 0.1, 0.55) * _soft(side, 0.86, 0.7),
        );
      } else if (part == 'ear') {
        pat = 0.3;
      }
      pat *= 1 - 0.6 * under;
    case 'tortie':
      // (Mottled all over in two colours, in small ragged patches.)
      final n = _noise(u * 9 + 3.1, v * 11, _partSeed(part) & 0xFF, 6);
      final m = _noise(u * 3, v * 4, 71 + (_partSeed(part) & 0xF), 3);
      pat = _soft(0.6 * n + 0.4 * m + 0.08 * wob, 0.46, 0.54);
    case 'colourpoint':
      // (Dark at the points: the face, ears, legs and tail.)
      if (part == 'ear' || part == 'tail') pat = 1;
      if (leg) pat = _soft(v + 0.08 * wob, 0.3, 0.6);
      if (part == 'head') {
        pat =
            _soft(v + 0.06 * wob, vStop + 0.3, vStop + 0.12) *
            _soft(side + 0.05 * wob, 0.9, 0.6);
      }
    case 'brindle':
      final lean = part == 'torso' || part == 'head' ? u * 5 : 0.0;
      final band = math.sin(
        v * (leg ? 30 : 46) + lean + 5 * _noise(u * 5, v * 6, 59, 5),
      );
      pat =
          0.8 *
          _soft(band + 0.5 * wob, 0.15, 0.6) *
          (1 - under) *
          _soft(_noise(u * 3, v * 3, 61, 3), 0.25, 0.45);
  }

  var pts = 0.0;
  switch (s.points) {
    case 'socks':
      if (leg) pts = _soft(v + 0.08 * wob, 0.7, 0.8);
      if (part == 'tail') pts = _soft(u + 0.05 * wob, 0.8, 0.9);
    case 'blaze':
      if (part == 'head') {
        // (Up the middle of the face, wide over the muzzle.)
        final wide = v < vStop ? 0.5 + 0.5 * side * 0 + 0.3 : 0.16;
        pts = math.max(
          _soft(side + 0.08 * wob, wide, wide - 0.1) *
              _soft(v, vStop + 0.42, vStop + 0.3),
          _soft(v + 0.05 * wob, vStop * 0.75, vStop * 0.5),
        );
      } else if (part == 'torso') {
        pts =
            _soft(side + 0.14 * wob, 0.5, 0.74) *
            _soft(v + 0.05 * wob, neckV + 0.26, neckV + 0.12) *
            _soft(v, 0.03, 0.1);
      } else if (leg) {
        pts = _soft(v + 0.08 * wob, 0.86, 0.94);
      } else if (part == 'tail') {
        pts = _soft(u + 0.05 * wob, 0.84, 0.94);
      }
    case 'bib':
      // (A white chin, throat and chest.)
      if (part == 'torso') {
        pts =
            _soft(side + 0.14 * wob, 0.34, 0.5) *
            _soft(v + 0.05 * wob, neckV + 0.24, neckV + 0.1);
      } else if (part == 'head') {
        pts =
            _soft(side + 0.1 * wob, 0.44, 0.58) *
            _soft(v, vStop + 0.25, vStop + 0.05);
      }
    case 'piebald':
      // (White underneath and well up the sides, the legs, the muzzle
      // and a blaze: the colour left as a cape and a cap.)
      if (part == 'torso') {
        pts = math.max(
          _soft(
            side + 0.3 * wob + 0.25 * _noise(u * 3, v * 4, 73, 3),
            0.5,
            0.7,
          ),
          _soft(v + 0.05 * wob, neckV + 0.16, neckV + 0.04) *
              _soft(side, 0.2, 0.5),
        );
      } else if (leg) {
        pts = _soft(v + 0.1 * wob, 0.12, 0.3);
      } else if (part == 'head') {
        pts = math.max(
          _soft(v + 0.05 * wob, vStop + 0.02, vStop - 0.1),
          _soft(side + 0.08 * wob, 0.2, 0.08) *
              _soft(v, vStop + 0.4, vStop + 0.25),
        );
        pts = math.max(pts, _soft(side + 0.1 * wob, 0.6, 0.8));
      } else if (part == 'tail') {
        pts = _soft(u + 0.05 * wob, 0.86, 0.95);
      }
    case 'mask':
      if (part == 'head') {
        pts = _soft(v + 0.06 * wob, vStop + 0.14, vStop - 0.02);
      } else if (part == 'ear') {
        pts = 0.85;
      }
    case 'frost':
      // (An old dog: grey round the muzzle, over the eyes, a little on
      // the chest and paws.)
      if (part == 'head') {
        final du = (side - 0.34) / 0.14, dv = (v - (vStop + 0.2)) / 0.06;
        pts = math.max(
          0.85 * _soft(v + 0.08 * wob, vStop + 0.02, vStop - 0.2),
          0.6 * _soft(du * du + dv * dv, 1.2, 0.4),
        );
      } else if (leg) {
        pts = 0.5 * _soft(v + 0.1 * wob, 0.84, 0.96);
      } else if (part == 'torso') {
        pts =
            0.4 *
            _soft(side + 0.14 * wob, 0.7, 0.9) *
            _soft(v, neckV + 0.2, neckV + 0.08);
      }
    case 'tan':
      if (part == 'head') {
        // (Cheeks and muzzle sides, and a dot over each eye.)
        final cheeks =
            _soft(side + 0.1 * wob, 0.36, 0.56) *
            _soft(v, vStop + 0.3, vStop + 0.14);
        final du = (side - 0.34) / 0.1, dv = (v - (vStop + 0.2)) / 0.05;
        final brow = _soft(du * du + dv * dv, 1.2, 0.6);
        pts = math.max(cheeks, brow);
      } else if (part == 'torso') {
        pts =
            _soft(side + 0.12 * wob, 0.6, 0.8) *
            _soft(v + 0.05 * wob, neckV + 0.22, neckV + 0.1) *
            _soft(v, neckV - 0.12, neckV - 0.02);
      } else if (leg) {
        pts = math.max(
          _soft(v + 0.08 * wob, 0.52, 0.66),
          0.9 * _soft(1 - side + 0.1 * wob, 0.5, 0.8) * _soft(v, 0.1, 0.3),
        );
      } else if (part == 'tail') {
        pts = _soft((v - 0.5).abs() * 2, 0.7, 0.9) * _soft(u, 0.5, 0.1);
      }
  }
  return (pat.clamp(0.0, 1.0), under.clamp(0.0, 1.0), pts.clamp(0.0, 1.0));
}

/// Paints [s]'s page, [scale] device texels a texel (side 128 x scale).
///
/// A finish ([dogFinishSlot]) is laid over it as it is painted; what of it
/// lights itself is written into [glow] (a picture of the page's size,
/// black where nothing does).
Uint32List paintDogPage(DogSpec s, int scale, {Uint32List? glow}) {
  final size = (dogPageTexels * scale).round();
  final px = Uint32List(size * size);
  final fin = s.finish == 'none' ? null : _Finish(s);
  final c = s.colors;
  final leather = photoTile('leather'),
      rubber = photoTile('rubber'),
      felt = photoTile('paper');

  void fill(
    TexRect r,
    int Function(double u, double v, int x, int y) f, [
    String? part,
  ]) {
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, v = (j + 0.5) / h;
        final tx = ((i + 0.5) / scale).floor() + r.x.toInt();
        final ty = ((j + 0.5) / scale).floor() + r.y.toInt();
        var col = f(u, v, tx, ty);
        if (fin != null && part != null) {
          fin.lit = 0;
          col = fin.at(
            part,
            u,
            v,
            r.x + (i + 0.5) / scale,
            r.y + (j + 0.5) / scale,
            col,
          );
          if (glow != null && fin.lit != 0) {
            glow[(y0 + j) * size + x0 + i] = _to15(fin.lit);
          }
        }
        px[(y0 + j) * size + x0 + i] = _to15(col);
      }
    }
  }

  int grain(PhotoTile? t, int col, int x, int y, double gain) =>
      t == null ? col : t.texel(col, x, y, gain: gain);

  final coatC = c['coat']!, patC = c['pattern']!, underC = c['under']!;
  final pointC = c['points']!, noseC = c['nose']!, tongueC = c['tongue']!;

  /// The coat's colour at a place, its edges soft.
  int coatCol(String part, double u, double v) {
    final (pat, under, pts) = dogCoatAt(s, part, u, v);
    var col = mixColor(coatC, patC, pat);
    col = mixColor(col, underC, under * (1 - 0.6 * pat));
    return mixColor(col, pointC, pts);
  }

  /// The hair brushed into [col]: strokes along the hair's lie ([along]:
  /// down the picture, else across it), lighter and darker locks, by
  /// coat.
  int furry(int col, int x, int y, {bool along = true}) {
    // (A finish is its own stuff: glaze, cloth, metal, not hair.)
    if (fin != null) return col;
    final a = along ? x : y, b = along ? y : x;
    switch (s.coat) {
      case 'curly':
        final curl =
            math.sin(a * 1.5 + math.sin(b * 1.3) * 2.4) *
            math.sin(b * 1.5 + math.sin(a * 1.1) * 2.0);
        col = shadeColor(col, 1 + 0.16 * curl);
      case 'wire':
        final g = _hash(a, b ~/ 2, 11), h = _hash(a, b, 12);
        final lock = _noise(a / 1.2, b / 4.0, 11);
        col = shadeColor(col, 0.9 + 0.18 * lock);
        if (g > 0.8) col = shadeColor(col, 0.9);
        if (h < 0.1) col = mixColor(col, _white, 0.12);
      case 'long':
        final lock = _noise(a / 1.6, b / 9.0, 11);
        col = shadeColor(col, 0.84 + 0.3 * lock);
        if (_hash(a, b ~/ 6, 13) > 0.86) col = shadeColor(col, 0.86);
      case 'medium':
        final lock = _noise(a / 1.3, b / 5.0, 11);
        col = shadeColor(col, 0.88 + 0.22 * lock);
      default:
        final lock = _noise(a / 1.1, b / 3.0, 11);
        col = shadeColor(col, 0.93 + 0.13 * lock);
    }
    return grain(felt, col, x, y, 0.24);
  }

  // The trunk and neck: light along the back, in shadow underneath.
  fill(DogTex.torso, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    final lit = 1.1 - 0.3 * side * side;
    return furry(shadeColor(coatCol('torso', u, v), lit), x, y);
  }, 'torso');

  // The head: the hair runs back from the nose. The lips' line runs
  // along the muzzle's underside; the mouth is dark inside it.
  final vStop = (1 - s.stop) / 2;
  fill(DogTex.head, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    var col = shadeColor(coatCol('head', u, v), 1.1 - 0.28 * side * side);
    col = furry(col, x, y);
    if (s.bigHead && v < 0.022) {
      // (The muzzle's blunt front: fur, split under the nose.)
      col = mixColor(col, shadeColor(noseC, 0.6), _soft(side, 0.95, 0.985));
    } else if (v < vStop + 0.05) {
      // (The lips, then the roof of the mouth.)
      final lip = _soft(side, 0.74, 0.8);
      col = mixColor(
        col,
        shadeColor(noseC, 1.1),
        0.75 * lip * _soft(side, 0.92, 0.84),
      );
      col = mixColor(
        col,
        shadeColor(tongueC, s.bigHead ? 0.3 : 0.55),
        _soft(side, 0.86, 0.93),
      );
    }
    // (A shadow round each eye, so it sits in the head.)
    final (es, ev) = s.bigHead
        ? ((s.eyeAcross - 0.5) * 2, s.eyeAlong)
        : (0.5, vStop + 0.11);
    final du = (side - es) / 0.16, dv = (v - ev) / 0.07;
    final socket = _soft(du * du + dv * dv, 1.6, 0.5);
    return mixColor(col, _black, 0.22 * socket);
  }, 'head');

  // The jaw: the mouth inside on top, the chin round it.
  fill(DogTex.jaw, (u, v, x, y) {
    final side = (u - 0.5).abs() * 2;
    if (side < 0.34) return grain(rubber, shadeColor(tongueC, 0.62), x, y, 0.2);
    if (side < 0.44) return shadeColor(noseC, 1.1);
    final col = coatCol('head', 0.5 + side / 2, vStop * (0.2 + 0.6 * v));
    return furry(shadeColor(col, 0.98 - 0.16 * side), x, y);
  }, 'jaw');

  // Legs: the hair runs down them; a shade darker on their insides.
  for (final (r, part) in [(DogTex.legF, 'legF'), (DogTex.legH, 'legH')]) {
    fill(r, (u, v, x, y) {
      final side = (u - 0.5).abs() * 2;
      return furry(shadeColor(coatCol(part, u, v), 1.06 - 0.2 * side), x, y);
    }, part);
  }

  // The tail: u along it, v round (0.5 its top).
  fill(DogTex.tail, (u, v, x, y) {
    final top = 1 - (v - 0.5).abs() * 2;
    return furry(
      shadeColor(coatCol('tail', u, v), 0.88 + 0.22 * top),
      x,
      y,
      along: false,
    );
  }, 'tail');

  // Ears: the coat outside; inside, pale skin fading to fur at the rim.
  final (_, _, earPts) = dogCoatAt(s, 'ear', 0.5, 0.5);
  final (earPat, _, _) = dogCoatAt(s, 'ear', 0.5, 0.5);
  final earCol = mixColor(mixColor(coatC, patC, earPat), pointC, earPts);
  fill(DogTex.earOut, (u, v, x, y) {
    return furry(shadeColor(earCol, 0.9 + 0.16 * (1 - v)), x, y);
  }, 'earOut');
  fill(DogTex.earIn, (u, v, x, y) {
    final edge = (u - 0.5).abs() * 2;
    final skin = mixColor(tongueC, underC, 0.55);
    var col = mixColor(skin, earCol, _soft(edge + 0.3 * (1 - v), 0.62, 0.95));
    col = shadeColor(col, 0.82 + 0.22 * v);
    return grain(leather, col, x, y, 0.2);
  }, 'earIn');

  // The nose: (u across, v down) two nostrils, a groove, a shine on top.
  fill(DogTex.nose, (u, v, x, y) {
    var col = shadeColor(noseC, 1.0 - 0.25 * v);
    final dx = (u - 0.5).abs();
    final nu = (dx - 0.24) / 0.12, nv = (v - 0.6) / 0.16;
    if (nu * nu + nv * nv < 1) col = shadeColor(col, 0.4);
    if (dx < 0.04 && v > 0.55) col = shadeColor(col, 0.6);
    final hu = (u - 0.4) / 0.2, hv = (v - 0.2) / 0.1;
    if (hu * hu + hv * hv < 1) col = mixColor(col, _white, 0.4);
    return grain(rubber, col, x, y, 0.25);
  }, 'nose');

  // The paws: fur on top; the toes; the pads underneath.
  final (pawPat, _, pawPts) = dogCoatAt(s, 'legF', 0.5, 0.98);
  // (Dark-legged coats run down over the paws; a striped or spotted leg's
  // last mark stops at the wrist.)
  final pawBase = s.pattern == 'colourpoint'
      ? mixColor(coatC, patC, pawPat)
      : coatC;
  final pawCol = mixColor(pawBase, pointC, pawPts);
  fill(
    DogTex.paw,
    (u, v, x, y) => furry(shadeColor(pawCol, 1.05 - 0.2 * u), x, y),
    'paw',
  );
  fill(DogTex.toe, (u, v, x, y) {
    // (Its underside, the second of its four faces, is the pad.)
    final under = v > 0.25 && v < 0.5;
    if (under) return grain(rubber, shadeColor(noseC, 0.95), x, y, 0.25);
    return furry(shadeColor(pawCol, 1.0 - 0.25 * u), x, y);
  }, 'toe');
  fill(DogTex.claw, (u, v, x, y) {
    final col = mixColor(c['claws']!, _white, 0.25 * u);
    return shadeColor(col, 1.1 - 0.3 * (v - 0.5).abs() * 2);
  }, 'claw');
  fill(DogTex.tooth, (u, v, x, y) {
    return mixColor(0xFFF4EEDC, 0xFFD8C8A0, 0.6 * (1 - u));
  }, 'tooth');

  // The tongue: a groove down its middle.
  fill(DogTex.tongue, (u, v, x, y) {
    var col = shadeColor(tongueC, 0.92 + 0.2 * u);
    if ((v - 0.25).abs() < 0.035 || (v - 0.75).abs() < 0.035) {
      col = shadeColor(col, 0.82);
    }
    return grain(rubber, col, x, y, 0.15);
  });

  // The collar: a strap with stitching; a bandana has a print.
  fill(DogTex.collar, (u, v, x, y) {
    var col = shadeColor(c['collar']!, 1.08 - 0.25 * (v - 0.5).abs() * 2);
    if (s.collar == 'chain') {
      // (Links: ovals of metal, each half over the next.)
      final metal = c['tag']!;
      final k = u * 14, cell = k - k.floor();
      final lu = (cell - 0.5) / 0.46, lv = (v - 0.5) / 0.36;
      final d = lu * lu + lv * lv;
      var link = d < 1 && d > 0.3
          ? shadeColor(metal, 1.2 - 0.5 * v)
          : shadeColor(metal, 0.42);
      if (d < 1 && d > 0.3 && lv < -0.35) link = mixColor(link, _white, 0.5);
      return link;
    }
    if (s.collar == 'bandana') {
      final dot = math.sin(u * math.pi * 16) * math.sin(v * math.pi * 6) > 0.72;
      if (dot) col = mixColor(col, _white, 0.75);
      return grain(felt, col, x, y, 0.2);
    }
    if ((v - 0.2).abs() < 0.05 || (v - 0.8).abs() < 0.05) {
      if ((u * 32).floor().isEven) col = mixColor(col, _white, 0.45);
    }
    return grain(leather, col, x, y, 0.3);
  });
  fill(DogTex.tag, (u, v, x, y) {
    final d = math.sqrt((u - 0.5) * (u - 0.5) + (v - 0.5) * (v - 0.5)) * 2;
    var col = shadeColor(c['tag']!, 1.15 - 0.4 * v);
    if (d > 0.78) col = shadeColor(col, 0.7);
    final hu = (u - 0.36) / 0.14, hv = (v - 0.32) / 0.1;
    if (hu * hu + hv * hv < 1) col = mixColor(col, _white, 0.6);
    return col;
  });

  // Tufts: dark at the root, light at the tip.
  for (final (r, col) in [
    (DogTex.tuftCoat, coatC),
    (DogTex.tuftUnder, underC),
    (DogTex.tuftPattern, patC),
  ]) {
    fill(r, (u, v, x, y) => shadeColor(col, 0.8 + 0.34 * u), 'tuft');
  }

  // The eyelid: the coat as it is round the eye, a dark line along its
  // lower edge.
  fill(DogTex.lid, (u, v, x, y) {
    final col = coatCol('head', s.eyeAcross, s.eyeAlong);
    final edge = 0.7 - 0.5 * (u - 0.5) * (u - 0.5);
    final lash = _soft((v - edge).abs(), 0.1, 0.04);
    return mixColor(
      furry(shadeColor(col, 0.98), x, y),
      shadeColor(noseC, 0.5),
      lash,
    );
  }, 'lid');

  // The eye: a dome seen from the front. A dark rim, a warm iris, a big
  // pupil and a catchlight.
  fill(DogTex.eye, (u, v, x, y) {
    final dx = u - 0.5, dy = v - 0.5;
    final rr = math.sqrt(dx * dx + dy * dy) * 2;
    final iris = c['eyes']!;
    // (Round eyes stare: a small pupil in a wide iris.)
    final pupil = s.eyeKind == 'round' ? 0.3 : 0.46;
    int col;
    if (rr > 0.8) {
      col = shadeColor(noseC, 0.8);
    } else if (rr > pupil) {
      col = mixColor(
        shadeColor(iris, 1.15),
        shadeColor(iris, 0.6),
        _ramp(rr, pupil, 0.8),
      );
    } else {
      col = 0xFF0C0A0C;
    }
    if (s.cat) {
      // (A cat's eye: all iris, bright at the middle, and a pupil that is
      // a slit, a narrow slit when sleepy, or wide and round.)
      final (pw, ph) = switch (s.eyeKind) {
        'wide' => (0.3, 0.34),
        'sleepy' => (0.05, 0.3),
        'wild' => (0.055, 0.26),
        _ => (0.1, 0.36),
      };
      final px = dx / pw, py = dy / ph;
      if (rr > 0.84) {
        col = 0xFF0C0A0C;
      } else if (px * px + py * py < 1) {
        col = 0xFF0C0A0C;
      } else {
        col = mixColor(
          shadeColor(iris, 1.25),
          shadeColor(iris, 0.7),
          _ramp(rr, 0.2, 0.84),
        );
      }
      // (A sleepy eye's lid, half down.)
      if (s.eyeKind == 'sleepy' && v < 0.36) col = shadeColor(noseC, 0.5);
      // (A wild one's: black lids drawn in to an almond, the inner corner
      // low; it stares out from under them.)
      if (s.eyeKind == 'wild') {
        final low = 0.27 * math.pow(1 - math.pow(dx.abs() * 2, 1.6), 0.8);
        final high = 0.25 * math.pow(1 - math.pow(dx.abs() * 2, 2.2), 0.8);
        if (dy > low || dy < -high) return 0xFF0A0809;
        final gx = (u - 0.4) / 0.07, gy = (v - 0.4) / 0.06;
        if (gx * gx + gy * gy < 1) col = mixColor(col, _white, 0.8);
        return col;
      }
    }
    final hx = (u - 0.36) / 0.11, hy = (v - 0.32) / 0.11;
    if (hx * hx + hy * hy < 1) col = mixColor(col, _white, 0.92);
    return col;
  }, 'eye');
  return px;
}

/// The finishes a dog or a cat can be made of instead of fur: only paint
/// (the shape stays), each with colours of its own made from the design's.
const dogFinishes = [
  'porcelain',
  'ragdoll',
  'xray',
  'goldLeaf',
  'verdigris',
  'obsidian',
  'oilSlick',
  'stainedGlass',
  'tin',
  'frost',
  'marble',
  'neon',
];

/// Whether [finish] lights itself anywhere.
bool dogFinishGlows(String finish) =>
    finish == 'xray' || finish == 'neon' || finish == 'stainedGlass';

/// Broken into cells of about one unit: how far (x, y) is from the nearest
/// cell's edge (0 on it), and a number 0..1 of the cell it is in.
(double, double) _cells(double x, double y, int seed) {
  final cx = x.floor(), cy = y.floor();
  var d1 = 9.0, d2 = 9.0, id = 0.0;
  for (var dy = -1; dy <= 1; dy++) {
    for (var dx = -1; dx <= 1; dx++) {
      final px = cx + dx + _hash(cx + dx, cy + dy, seed);
      final py = cy + dy + _hash(cx + dx, cy + dy, seed + 1);
      final d = math.sqrt((x - px) * (x - px) + (y - py) * (y - py));
      if (d < d1) {
        d2 = d1;
        d1 = d;
        id = _hash(cx + dx, cy + dy, seed + 2);
      } else if (d < d2) {
        d2 = d;
      }
    }
  }
  return (d2 - d1, id);
}

/// A full colour of the rainbow at [h] (0..1 round it).
int _hue(double h) {
  int ch(double o) {
    final t = ((h + o) % 1.0) * 6;
    final k = (t < 1
        ? t
        : t < 3
        ? 1.0
        : t < 4
        ? 4 - t
        : 0.0);
    return (k * 255).round();
  }

  return 0xFF000000 | (ch(1 / 3) << 16) | (ch(0) << 8) | ch(2 / 3);
}

double _lum(int c) =>
    (0.3 * ((c >> 16) & 255) + 0.59 * ((c >> 8) & 255) + 0.11 * (c & 255)) /
    255;

/// One finish, painting: [at] turns a place's own colour into the
/// finish's there.
class _Finish {
  _Finish(this.s) : kind = s.finish, c = s.colors;
  final DogSpec s;
  final String kind;
  final Map<String, int> c;

  /// What the last place painted gives off (0: nothing).
  int lit = 0;

  /// [part]: which piece of the page ('torso', 'head', 'legF', 'eye'...);
  /// (u, v) across it; (x, y) on the page in texels; [col] what is there
  /// without the finish.
  int at(String part, double u, double v, double x, double y, int col) {
    final hard = part == 'eye' || part == 'tooth';
    final side = (u - 0.5).abs() * 2;
    switch (kind) {
      case 'porcelain':
        if (part == 'eye') return col;
        // Glazed china: shine, fine crazing, a few real cracks, and chips
        // down to the biscuit.
        col = mixColor(col, _white, 0.1);
        final shine = _soft(_noise(x / 9, y / 4, 201), 0.62, 0.8);
        col = mixColor(col, _white, 0.38 * shine);
        final (e, _) = _cells(x / 3.2, y / 3.2, 211);
        final crazed = _soft(_noise(x / 12, y / 12, 213), 0.38, 0.6);
        col = mixColor(col, 0xFF4A3424, 0.5 * crazed * (1 - _soft(e, 0, 0.14)));
        final (e2, id2) = _cells(x / 13, y / 13, 217);
        if (id2 > 0.93 && !hard) {
          final clay = mixColor(0xFFB08A6A, 0xFF8A6448, _noise(x, y, 219));
          col = mixColor(col, clay, _soft(e2, 0.02, 0.1));
        }
        return mixColor(col, 0xFF20140E, 0.9 * (1 - _soft(e2, 0.0, 0.07)));
      case 'ragdoll':
        final thread = c['claws'] ?? _white;
        if (part == 'eye') {
          // A button sewn on with a cross of thread.
          final dx = u - 0.5, dy = v - 0.5;
          final rr = math.sqrt(dx * dx + dy * dy) * 2;
          if (rr > 0.86) return 0xFF141014;
          final iris = c['eyes'] ?? 0xFF2A2A30;
          var b = shadeColor(iris, rr > 0.64 ? 0.72 : 1.0 + 0.3 * (0.5 - v));
          if ((dx.abs() - dy.abs()).abs() < 0.05 && rr < 0.42) b = thread;
          for (final (hx, hy) in [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
            final qx = dx - 0.1 * hx, qy = dy - 0.1 * hy;
            if (qx * qx + qy * qy < 0.0022) b = 0xFF0C0A0C;
          }
          return b;
        }
        if (hard) return col;
        // Cloth: a weave, patches of another cloth, and seams sewn by hand.
        final weave = (x.floor() + y.floor()).isEven ? 0.93 : 1.06;
        col = shadeColor(col, weave * (0.9 + 0.2 * _noise(x / 6, y / 6, 221)));
        final (e, id) = _cells(x / 15, y / 15, 231);
        if (id > 0.78) {
          // (A patch of another cloth: checked, or plain.)
          var patch = mixColor(col, c['points'] ?? _white, 0.85);
          final check = ((x / 3).floor() + (y / 3).floor()).isEven;
          patch = shadeColor(patch, (check && id > 0.88 ? 0.8 : 1.0) * weave);
          col = patch;
        }
        final dash = ((x + y) / 1.6).floor().isEven;
        if (e < 0.1 && dash) col = thread;
        // (The seams: along the back and belly, and down each leg.)
        final seam = switch (part) {
          'torso' || 'head' => side < 0.035 || side > 0.965,
          'legF' || 'legH' => side < 0.06,
          'tail' => (v - 0.5).abs() < 0.07,
          _ => false,
        };
        final along = part == 'tail' ? x : y;
        if (seam) {
          col = (along / 1.5).floor().isEven ? thread : shadeColor(col, 0.5);
        }
        if (part == 'nose') {
          col = shadeColor(c['nose'] ?? col, weave);
          if (((u - 0.5).abs() - (v - 0.5).abs()).abs() < 0.09) col = thread;
        }
        return col;
      case 'xray':
        if (part == 'eye') return col;
        final bone = c['points'] ?? _white;
        final ground = mixColor(col, 0xFF04060A, 0.82);
        var m = 0.0;
        double bell(double t, double at, double w) =>
            math.exp(-(t - at) * (t - at) / (w * w));
        switch (part) {
          case 'torso':
            // The spine in beads, ribs, a shoulder blade, a hip.
            final beads = 0.55 + 0.45 * _soft(math.sin(v * 110), -0.2, 0.3);
            m = beads * _soft(side, 0.085, 0.05);
            final ribs = _soft(
              math.sin((v - 0.36) * 210 - side * 2.2),
              0.3,
              0.75,
            );
            m = math.max(
              m,
              0.85 *
                  ribs *
                  _soft(side, 0.8, 0.68) *
                  _soft(v, 0.35, 0.38) *
                  _soft(v, 0.68, 0.64),
            );
            final bu = (side - 0.36) / 0.17, bv = (v - 0.31) / 0.04;
            m = math.max(m, 0.8 * _soft(bu * bu + bv * bv, 1.1, 0.7));
            final hu = (side - 0.3) / 0.2, hv = (v - 0.86) / 0.06;
            final hip = hu * hu + hv * hv;
            m = math.max(m, 0.8 * _soft(hip, 1.1, 0.8) * _soft(hip, 0.12, 0.3));
          case 'head' || 'jaw':
            // A skull: pale all over, holes for the eyes and nose, teeth
            // along the lip, a seam over the top.
            final vStop = (1 - s.stop) / 2;
            m = 0.62 + 0.2 * _noise(x / 5, y / 5, 241);
            if (part == 'head') {
              final du = (side - 0.5) / 0.2, dv = (v - (vStop + 0.11)) / 0.085;
              m *= _soft(du * du + dv * dv, 0.7, 1.3);
              final nu = side / 0.22, nv = v / 0.07;
              m *= _soft(nu * nu + nv * nv, 0.6, 1.2);
              if (side < 0.02 && v > vStop) m *= 0.45;
              if (v < vStop + 0.06 && side > 0.68 && side < 0.9) {
                m = math.sin(v * 260) > -0.2 ? 1.0 : 0.1;
              }
            } else {
              m *= _soft(side, 0.3, 0.5);
            }
          case 'legF' || 'legH':
            // A long bone, knobbed at each end; a gap at the joint.
            final knob = math.max(
              bell(v, 0.03, 0.05),
              math.max(bell(v, 0.5, 0.05), bell(v, 0.97, 0.05)),
            );
            m = _soft(side, 0.2 + 0.22 * knob, 0.1 + 0.2 * knob);
            if ((v - 0.5).abs() < 0.012) m *= 0.2;
          case 'tail':
            m =
                _soft((v - 0.5).abs() * 2, 0.42, 0.26) *
                (0.25 + 0.75 * _soft(math.sin(u * 80), -0.5, 0.1));
          case 'toe' || 'claw':
            m = 0.8;
          case 'earOut' || 'earIn':
            m = 0.1 + 0.12 * _soft((u - 0.5).abs(), 0.1, 0.02);
          case 'tooth':
            m = 1;
          default:
            m = 0.0;
        }
        m = m.clamp(0.0, 1.0);
        final out = mixColor(ground, bone, m);
        if (m > 0.08) lit = shadeColor(bone, 0.55 * m);
        return out;
      case 'goldLeaf':
        if (hard) return col;
        // Leaf laid in squares over the painted body, worn through and
        // flaking off in ragged pieces.
        final gold = c['tag'] ?? 0xFFE8C040;
        final n =
            0.6 * _noise(x / 7, y / 7, 251) +
            0.4 * _noise(x / 2.2, y / 2.2, 253);
        final on = _soft(n, 0.41, 0.46);
        var g = shadeColor(
          gold,
          0.55 + 0.45 * _lum(col) + 0.5 * _noise(x / 5 + y / 8, y / 2.5, 255),
        );
        g = mixColor(
          g,
          _white,
          0.55 * _soft(_noise(x / 3, y / 9, 257), 0.68, 0.82),
        );
        if (x % 9 < 0.5 || y % 9 < 0.5) g = shadeColor(g, 0.74);
        // (A flake's lifted edge catches the light; the body is dull under it.)
        g = mixColor(g, _white, 0.5 * _soft(n, 0.52, 0.46) * on);
        final bare = shadeColor(col, 0.78 + 0.2 * _noise(x / 2, y / 2, 259));
        return mixColor(bare, g, part == 'claw' || part == 'nose' ? 1.0 : on);
      case 'verdigris':
        if (hard) return col;
        // Old bronze: brown metal polished where it is touched, green
        // where the weather sits, pale crust in the pits.
        final k = 0.6 + 0.6 * _lum(col);
        var bronze = shadeColor(mixColor(0xFF8A5422, col, 0.22), k);
        bronze = mixColor(
          bronze,
          0xFFF2C46A,
          0.5 * _soft(_noise(x / 6, y / 3, 261), 0.64, 0.84),
        );
        final n =
            0.55 * _noise(x / 9, y / 9, 263) +
            0.45 * _noise(x / 2.4, y / 2.4, 265);
        final green = _soft(n + 0.12 * (1 - k), 0.42, 0.56);
        var pat = mixColor(0xFF2E8F7E, 0xFF7FE0C0, _noise(x / 3, y / 3, 267));
        pat = shadeColor(pat, 0.75 + 0.35 * k);
        if (_hash(x.floor(), y.floor(), 269) > 0.93) {
          pat = mixColor(pat, 0xFFE4FFF2, 0.6);
        }
        return mixColor(bronze, pat, green);
      case 'obsidian':
        if (hard) return col;
        // Black glass, broken in shells: each face its own dark, a white
        // line where two meet, long glints.
        final (e, id) = _cells(x / 10, y / 10, 271);
        var g = shadeColor(mixColor(col, 0xFF0A0710, 0.74), 0.5 + 1.1 * id);
        g = mixColor(
          g,
          0xFFE0ECFF,
          (id > 0.45 ? 0.7 : 0.25) * (1 - _soft(e, 0.0, 0.09)),
        );
        return mixColor(
          g,
          0xFFBFD2FF,
          0.4 * _soft(_noise(x / 2.6, y / 13, 273), 0.7, 0.84),
        );
      case 'oilSlick':
        if (hard) return col;
        // Oil on black water: bands of every colour following one another
        // round.
        final t =
            2.4 * _noise(x / 11, y / 11, 281) +
            0.5 * _noise(x / 3.5, y / 3.5, 283) +
            0.4 * u;
        // (Mostly black: the colours come in rings, bright at each ring's
        // edge and thin between.)
        final ring = (t * 2) % 1.0;
        final much =
            _soft(_noise(x / 13, y / 13, 285), 0.32, 0.6) *
            (0.16 + 0.6 * _soft(ring, 0.45, 0.9) * _soft(ring, 1.0, 0.93));
        final g = mixColor(mixColor(col, 0xFF08080E, 0.8), _hue(t % 1.0), much);
        return mixColor(
          g,
          _white,
          0.22 * _soft(_noise(x / 4, y / 8, 287), 0.74, 0.86),
        );
      case 'stainedGlass':
        if (hard) return col;
        // Panes of coloured glass in black lead, lit from behind: each a
        // little off its neighbour, bright at its middle.
        final (e, id) = _cells(x / 6.5, y / 6.5, 291);
        if (e < 0.11) {
          return e > 0.06 && id > 0.5 ? 0xFF3A3A44 : 0xFF0E0E14;
        }
        const keys = ['coat', 'pattern', 'under', 'points', 'collar'];
        final other = c[keys[(id * 4.999).floor()]] ?? col;
        var pane = mixColor(
          col,
          other,
          0.4 * _hash((id * 977).floor(), 3, 293),
        );
        pane = shadeColor(pane, 0.62 + 0.5 * id + 0.5 * e);
        pane = mixColor(pane, _white, 0.16 * _soft(e, 0.3, 0.7));
        lit = shadeColor(pane, 0.4);
        return pane;
      case 'tin':
        if (hard) return col;
        // A tin toy: printed flat, folded at its seams, tabbed and
        // riveted, scratched to the metal and rusting from the edges.
        col = mixColor(
          col,
          _white,
          0.3 * _soft(_noise(x / 12, y / 3, 301), 0.6, 0.8),
        );
        final gx = x % 16, gy = y % 16;
        final seam = math.min(math.min(gx, 16 - gx), math.min(gy, 16 - gy));
        if (seam < 0.55) col = shadeColor(col, 0.45);
        final rx = (x + 8) % 16 - 8, ry = (y + 8) % 16 - 8;
        final rv = math.sqrt(rx * rx + ry * ry);
        if (rv < 1.5) {
          col = rv < 0.9
              ? mixColor(0xFFD8DCE4, _white, 0.4 * (1 - rv))
              : 0xFF2A2420;
        }
        if (_hash((x * 1.5).floor(), (y / 7).floor(), 303) > 0.972) {
          col = mixColor(col, 0xFFE4E8F0, 0.7);
        }
        final n =
            0.6 * _noise(x / 8, y / 8, 305) +
            0.4 * _noise(x / 2, y / 2, 307) +
            0.2 * _soft(seam, 3.0, 0.5);
        final rust = mixColor(
          0xFF6A2810,
          0xFFD06A20,
          _noise(x / 1.5, y / 1.5, 309),
        );
        return mixColor(col, rust, _soft(n, 0.68, 0.76));
      case 'frost':
        if (hard) return col;
        // Frosted glass: pale and cold, deeper blue in its thickness,
        // feathers of ice over it and a glitter.
        var g = mixColor(col, 0xFFE2F4FF, 0.5);
        g = mixColor(g, 0xFF4F8FD0, 0.42 * _noise(x / 11, y / 11, 311));
        final f = 1 - (2 * _noise(x / 4.5, y / 4.5, 313) - 1).abs();
        final f2 = 1 - (2 * _noise(x / 1.8 + 7, y / 1.8, 315) - 1).abs();
        g = mixColor(g, _white, 0.85 * _soft(f, 0.88, 0.97));
        g = mixColor(
          g,
          _white,
          0.5 * _soft(f2, 0.9, 0.98) * _soft(f, 0.6, 0.85),
        );
        if (_hash(x.floor(), y.floor(), 317) > 0.965) g = _white;
        return g;
      case 'marble':
        if (hard) return col;
        // Carved stone: clouded, veined, and broken once: mended with
        // gold.
        var g = mixColor(col, _white, 0.22);
        g = mixColor(g, 0xFF8A90A4, 0.22 * _noise(x / 10, y / 10, 321));
        final wx = x / 9 + 2.4 * _noise(x / 11, y / 11, 323);
        final wy = y / 9 + 2.0 * _noise(x / 8, y / 8, 325);
        final vein = 1 - (2 * _noise(wx, wy, 327) - 1).abs();
        g = mixColor(g, 0xFF4A5068, 0.62 * _soft(vein, 0.9, 0.985));
        final (e, id) = _cells(x / 19, y / 19, 329);
        final gold = c['tag'] ?? 0xFFE8C040;
        final mend = 1 - _soft(e, 0.025, 0.06);
        final seamCol = mixColor(
          shadeColor(gold, 0.7 + 0.6 * _noise(x / 2, y / 2, 331)),
          _white,
          0.5 * _soft(_noise(x / 3, y / 3, 333), 0.7, 0.8),
        );
        g = mixColor(g, 0xFF2A2018, 0.5 * (1 - _soft(e, 0.05, 0.1)));
        return mixColor(g, seamCol, mend * (id > 0.1 ? 1 : 0.0));
      case 'neon':
        if (hard) return col;
        // Dark, and a net of lit tubes under the skin: white at their
        // middles, their colour spilling round them.
        final glow = 0xFF000000 | (c['glow'] ?? 0xFF40E0FF);
        final hot = 0xFF000000 | (c['glowHot'] ?? _white);
        final bx = x + 3 * (_noise(x / 6, y / 6, 341) - 0.5);
        final by = y + 3 * (_noise(x / 6, y / 6, 343) - 0.5);
        final (e, _) = _cells(bx / 11, by / 11, 345);
        final halo = 1 - _soft(e, 0.0, 0.3);
        final core = 1 - _soft(e, 0.04, 0.09);
        var g = mixColor(col, 0xFF05040A, 0.8);
        final tube = mixColor(glow, hot, core);
        g = mixColor(g, tube, math.max(0.7 * halo * halo, core));
        if (halo > 0.05) {
          lit = shadeColor(tube, math.max(0.6 * halo * halo, core));
        }
        return g;
    }
    return col;
  }
}
