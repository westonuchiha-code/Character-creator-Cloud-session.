/// The tobacco's pictures ([tobaccoTextures], spread into roomTextures):
/// cigarette paper, filter tips (cork or white), the ends of a
/// cigarette, ash, the glowing ember, a cigar's leaf wrapper and its
/// bands, pack and carton labels, a cigar tube's print, a cigar box's
/// wood, burnt stamp and lid label, a gift box's sleeve, a metal case's
/// engraving.
///
/// Our own made-up makes only: TOLLAN (a red pack: a chevron and a
/// shield with a star) and VIREO (a blue pack: three slanted stripes and
/// a sunburst) for cigarettes; BAROSA (a crest and laurels) and CAYO (a
/// palm over waves) for cigars. Names and numbers are printed with our
/// own pixel fonts (font_kit's Arcade, Small and Blackletter); no real
/// brand, no copied warning text.
///
/// Grey pictures are painted over the grain of the owner's photo tiles
/// (paper, board, leather, the metal tiles) in flat steps with 15-bit
/// colour: the part's colour tints them. Labels are colour pictures over
/// the same grain: a colourway turns their main colour (the commonest),
/// the rest kept in step.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';

import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

// ------------------------------------------------------------ painters

/// How light each texel is against the base (-1 darkest, 0 the base, 1
/// lightest): the grey pictures.
class _Paint {
  _Paint(this.w, this.h) : l = Float32List(w * h);
  final int w, h;
  final Float32List l;

  int _i(int x, int y) => (y % h) * w + x % w;
  void add(int x, int y, double v) => l[_i(x, y)] += v;
  void put(int x, int y, double v) => l[_i(x, y)] = v;

  /// A photo tile's grain over everything, [k] strong.
  void grain(String photo, double k) {
    final p = roomPhotos[photo];
    if (p == null) return;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        add(x, y, p.at(x, y) * k);
      }
    }
  }

  void print(
    PixelFont font,
    String text,
    int x,
    int y,
    double v, {
    bool centre = false,
  }) {
    final (ink, iw, ih) = _inked(font, text);
    final ox = centre ? x - iw ~/ 2 : x, oy = centre ? y - ih ~/ 2 : y;
    for (var j = 0; j < ih; j++) {
      for (var i = 0; i < iw; i++) {
        if (ink[j * iw + i]) {
          final px = ox + i, py = oy + j;
          if (px >= 0 && py >= 0 && px < w && py < h) put(px, py, v);
        }
      }
    }
  }
}

/// A colour picture: each texel's colour and a lightness on top (-1..1).
class _Pic {
  _Pic(this.w, this.h, int bg)
    : c = Uint32List(w * h)..fillRange(0, w * h, bg),
      l = Float32List(w * h);
  final int w, h;
  final Uint32List c;
  final Float32List l;

  bool _in(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;
  void set(int x, int y, int col) {
    if (_in(x, y)) c[y * w + x] = col;
  }

  void shade(int x, int y, double v) {
    if (_in(x, y)) l[y * w + x] += v;
  }

  /// Texels [x0] to [x1] and [y0] to [y1] (both ends in).
  void rect(int x0, int y0, int x1, int y1, int col) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        set(x, y, col);
      }
    }
  }

  void fill(
    int x0,
    int y0,
    int x1,
    int y1,
    bool Function(int x, int y) inside,
    int col,
  ) {
    for (var y = math.max(0, y0); y <= math.min(h - 1, y1); y++) {
      for (var x = math.max(0, x0); x <= math.min(w - 1, x1); x++) {
        if (inside(x, y)) set(x, y, col);
      }
    }
  }

  /// [text] in [font] with its ink's middle at ([x], [y]) (or its
  /// top-left: [centre] false); [up]: turned to read bottom to top.
  void print(
    PixelFont font,
    String text,
    int x,
    int y,
    int col, {
    bool centre = true,
    bool up = false,
  }) {
    final (ink, iw, ih) = _inked(font, text);
    final ww = up ? ih : iw, hh = up ? iw : ih;
    final ox = centre ? x - ww ~/ 2 : x, oy = centre ? y - hh ~/ 2 : y;
    for (var j = 0; j < ih; j++) {
      for (var i = 0; i < iw; i++) {
        if (!ink[j * iw + i]) continue;
        if (up) {
          set(ox + j, oy + (iw - 1 - i), col);
        } else {
          set(ox + i, oy + j, col);
        }
      }
    }
  }

  /// A photo tile's grain over everything, [k] strong; then flat
  /// lightness steps and 15-bit colour.
  Uint32List finish(String photo, double k) {
    final p = roomPhotos[photo];
    final px = Uint32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        final g = p == null ? 0.0 : p.at(x, y) * k;
        final v = ((l[i] + g) / _step).round() * _step;
        px[i] = to15(_lit(c[i], v.clamp(-1.0, 1.0)));
      }
    }
    return px;
  }
}

final _arcade = buildArcadeFont();
final _small = buildSmallFont();
final _black = buildBlackletterFont();

final _inks = <String, (List<bool>, int, int)>{};

/// [text]'s ink in [font], cropped to its dots: (ink, width, height).
(List<bool>, int, int) _inked(PixelFont font, String text) =>
    _inks['${identityHashCode(font)} $text'] ??= () {
      final buf = PixelBuffer(200, 40);
      font.draw(
        buf,
        text,
        2,
        2,
        style: const PixelTextStyle(color: 0xFF000000),
      );
      var x0 = buf.width, y0 = buf.height, x1 = -1, y1 = -1;
      for (var y = 0; y < buf.height; y++) {
        for (var x = 0; x < buf.width; x++) {
          if (buf.at(x, y) >>> 24 == 0) continue;
          x0 = math.min(x0, x);
          y0 = math.min(y0, y);
          x1 = math.max(x1, x);
          y1 = math.max(y1, y);
        }
      }
      if (x1 < 0) return (const <bool>[], 0, 0);
      final w = x1 - x0 + 1, h = y1 - y0 + 1;
      return (
        [
          for (var y = y0; y <= y1; y++)
            for (var x = x0; x <= x1; x++) buf.at(x, y) >>> 24 != 0,
        ],
        w,
        h,
      );
    }();

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const _step = 1 / 7;

int _lit(int c, double v) {
  int ch(int s) {
    final a = c >> s & 255;
    final o = v < 0 ? a * (1 + v * 0.8) : a + (255 - a) * v * 0.8;
    return o.round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

int _grey(int v) => 0xFF000000 | v << 16 | v << 8 | v;

/// A grey picture [id], painted in light steps by [paint] round [base].
RoomTexture _pic(
  String id,
  int w,
  int h,
  int base,
  void Function(_Paint p) paint,
) => RoomTexture.made(id, w, h, () {
  final p = _Paint(w, h);
  paint(p);
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * 0.6;
      final q = ((p.l[i] + d) / _step).round() * _step;
      px[i] = to15(_lit(base, q.clamp(-1.0, 1.0)));
    }
  }
  return px;
});

/// A colour picture [id] ([w]×[h] on [bg]) painted by [paint], with
/// [photo]'s grain [k] strong.
RoomTexture _col(
  String id,
  int w,
  int h,
  int bg,
  String photo,
  double k,
  void Function(_Pic p) paint,
) => RoomTexture.made(id, w, h, () {
  final p = _Pic(w, h, bg);
  paint(p);
  return p.finish(photo, k);
});

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

double _rnd(int x, int y, int s) => (_hash(x, y, s) % 1000) / 1000;

// --------------------------------------------------------------- colours

/// Shared print colours: card white, ink, gold foil.
const _white = 0xFFF2EEE4, _ink = 0xFF1E1A22, _foil = 0xFFE2B444;

/// TOLLAN's red and VIREO's blue (each its pack's commonest colour).
const tollanRed = 0xFFC82838, vireoBlue = 0xFF2654C4;
const _orange = 0xFFF0882A;

/// BAROSA's crimson and CAYO's green (the cigar makes).
const barosaRed = 0xFFB0202E, cayoGreen = 0xFF1E8A52;

// -------------------------------------------------------------- emblems

/// A shield ([w] × [h], top-left at [x], [y]) in [col] edged [edge],
/// a five-point star in [star] inside.
void _shield(_Pic p, int x, int y, int w, int h, int col, int edge, int star) {
  bool inside(int px, int py) {
    final dx = (px - (x + (w - 1) / 2)).abs();
    final dy = py - y;
    if (dy < 0 || dy >= h) return false;
    final flat = h * 0.55;
    if (dy <= flat) return dx <= w / 2;
    return dx <= w / 2 * (1 - (dy - flat) / (h - flat));
  }

  p.fill(x - 1, y - 1, x + w + 1, y + h + 1, (px, py) {
    if (!inside(px, py)) return false;
    return !inside(px - 1, py) ||
        !inside(px + 1, py) ||
        !inside(px, py - 1) ||
        !inside(px, py + 1);
  }, edge);
  p.fill(x, y, x + w, y + h, (px, py) {
    if (!inside(px, py)) return false;
    return inside(px - 1, py) &&
        inside(px + 1, py) &&
        inside(px, py - 1) &&
        inside(px, py + 1);
  }, col);
  _star(p, x + w / 2 - 0.5, y + h * 0.42, w * 0.3, star);
}

/// A five-point star round ([cx], [cy]), [r] out.
void _star(_Pic p, double cx, double cy, double r, int col) {
  final n = r.ceil() + 1;
  p.fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
    final dx = x - cx, dy = y - cy;
    final d = math.sqrt(dx * dx + dy * dy);
    final a = math.atan2(dx, -dy);
    // (A star's outline: the radius swings between r and r * 0.45.)
    final f = (a / (2 * math.pi / 5)) % 1;
    final edge = r * (0.45 + 0.55 * (1 - (f - 0.5).abs() * 2));
    return d <= edge + 0.3;
  }, col);
}

/// A sunburst round ([cx], [cy]): a disc [r] across and [rays] rays out
/// to [rr].
void _sun(_Pic p, double cx, double cy, double r, double rr, int col) {
  final n = rr.ceil() + 1;
  p.fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
    final dx = x - cx, dy = y - cy;
    final d = math.sqrt(dx * dx + dy * dy);
    if (d <= r) return true;
    if (d > rr) return false;
    final a = math.atan2(dy, dx);
    return ((a * 12 / math.pi).floor()).isEven;
  }, col);
}

// ---------------------------------------------------------- pack labels

/// A cigarette pack's net, 1 mm a texel: front and back (55 × 87),
/// both sides (22 × 87), the top (55 × 22), the top with a tax strip
/// over it (soft pack) and a collar strip (44 × 22).
const packW = 55, packD = 22, packH = 87;

/// Where each face of [packNet] is: (x, y, w, h) in texels.
const packFaces = <String, (int, int, int, int)>{
  'front': (0, 0, packW, packH),
  'left': (packW, 0, packD, packH),
  'back': (packW + packD, 0, packW, packH),
  'right': (2 * packW + packD, 0, packD, packH),
  'top': (0, packH, packW, packD),
  'stamp': (packW, packH, packW, packD),
  'collar': (2 * packW, packH, 2 * packD, packD),
};

const packNetW = 2 * packW + 2 * packD, packNetH = packH + packD;

/// TOLLAN's pack face (55 × 87 at [ox], [oy]): red below a white top,
/// split by a chevron edged in gold; a shield with a star on the tip;
/// the name in Arcade; "20" and "FILTER" in Small.
void _tollanFace(_Pic p, int ox, int oy) {
  const w = packW, h = packH;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      // The chevron's line: 30 mm down at the sides, 44 in the middle.
      final line = 30 + 14 * (1 - (x - (w - 1) / 2).abs() / (w / 2));
      final d = y - line;
      final col = d < -2.5
          ? _white
          : d < -1
          ? _foil
          : tollanRed;
      p.set(ox + x, oy + y, col);
      // Thin red rules over the white top.
      if (d < -5 && (y == 6 || y == 8)) p.set(ox + x, oy + y, tollanRed);
    }
  }
  _shield(p, ox + 20, oy + 33, 15, 18, _white, _foil, tollanRed);
  p.print(_arcade, 'TOLLAN', ox + w ~/ 2, oy + 61, _white);
  p.rect(ox + 6, oy + 68, ox + w - 7, oy + 68, _foil);
  p.print(_small, 'FILTER', ox + w ~/ 2, oy + 75, _white);
  p.print(_small, '20', ox + w ~/ 2, oy + 20, tollanRed);
  // A gold rule round the bottom.
  p.rect(ox + 3, oy + h - 4, ox + w - 4, oy + h - 4, _foil);
}

/// VIREO's pack face: blue, three slanted stripes (orange, white,
/// orange) across the middle, a sunburst over the name, "20" below.
void _vireoFace(_Pic p, int ox, int oy) {
  const w = packW, h = packH;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final s = y + x * 0.45 - 52;
      final col = s >= 0 && s < 5
          ? _orange
          : s >= 6 && s < 9
          ? _white
          : s >= 10 && s < 15
          ? _orange
          : vireoBlue;
      p.set(ox + x, oy + y, col);
    }
  }
  _sun(p, ox + w / 2 - 0.5, oy + 16.5, 4.2, 8.5, _white);
  p.fill(ox, oy, ox + w, oy + 30, (x, y) {
    final dx = x - (ox + w / 2 - 0.5), dy = y - (oy + 16.5);
    return math.sqrt(dx * dx + dy * dy) <= 2.2;
  }, _orange);
  p.print(_arcade, 'VIREO', ox + w ~/ 2, oy + 33, _white);
  p.print(_small, '20', ox + 10, oy + 76, _white);
  p.print(_small, 'FILTER', ox + w - 18, oy + 76, _white);
  p.rect(ox + 4, oy + 3, ox + w - 5, oy + 3, _white);
}

/// A pack's side (22 × 87): the main colour, a band of the second, the
/// name reading up.
void _packSide(_Pic p, int ox, int oy, String name, int main, int band) {
  p.rect(ox, oy, ox + packD - 1, oy + packH - 1, main);
  p.rect(ox, oy + 8, ox + packD - 1, oy + 11, band);
  p.print(_small, name, ox + packD ~/ 2, oy + 50, _white, up: true);
  p.rect(ox, oy + packH - 12, ox + packD - 1, oy + packH - 11, band);
}

/// A pack's top (55 × 22), and the same with a tax strip across it
/// (fine lines, a little number); the collar strip: gold foil, a line.
void _packTops(_Pic p, int main, int band) {
  final (tx, ty, _, _) = packFaces['top']!;
  p.rect(tx, ty, tx + packW - 1, ty + packD - 1, main);
  p.rect(tx + 4, ty + 4, tx + packW - 5, ty + packD - 5, band);
  p.rect(tx + 5, ty + 5, tx + packW - 6, ty + packD - 6, main);
  final (sx, sy, _, _) = packFaces['stamp']!;
  p.rect(sx, sy, sx + packW - 1, sy + packD - 1, main);
  for (var y = 0; y < packD; y++) {
    for (var x = 18; x < 37; x++) {
      final col = (x + y).isEven ? 0xFFE8DCC0 : 0xFFD4C49C;
      p.set(sx + x, sy + y, col);
      if (x == 18 || x == 36) p.set(sx + x, sy + y, 0xFF8A7A58);
    }
  }
  p.print(_small, '20', sx + 27, sy + 11, 0xFF6A5A3C);
  final (cx, cy, cw, ch) = packFaces['collar']!;
  p.rect(cx, cy, cx + cw - 1, cy + ch - 1, _foil);
  for (var x = cx; x < cx + cw; x++) {
    p.set(x, cy + 1, band);
    p.shade(x, cy + 3 + (x % 3), 0.12);
  }
}

void _packNet(_Pic p, bool tollan) {
  final main = tollan ? tollanRed : vireoBlue;
  final band = tollan ? _foil : _orange;
  final name = tollan ? 'TOLLAN' : 'VIREO';
  for (final f in ['front', 'back']) {
    final (x, y, _, _) = packFaces[f]!;
    tollan ? _tollanFace(p, x, y) : _vireoFace(p, x, y);
  }
  for (final f in ['left', 'right']) {
    final (x, y, _, _) = packFaces[f]!;
    _packSide(p, x, y, name, main, band);
  }
  _packTops(p, main, band);
}

// --------------------------------------------------------------- carton

/// A carton's net, 2 mm a texel: its top (275 × 90 mm), its long side
/// (275 × 46) and its end (90 × 46).
const cartonL = 138, cartonD = 45, cartonH = 23;

const cartonFaces = <String, (int, int, int, int)>{
  'top': (0, 0, cartonL, cartonD),
  'side': (0, cartonD, cartonL, cartonH),
  'end': (cartonL, 0, cartonD, cartonH),
};

const cartonNetW = cartonL + cartonD, cartonNetH = cartonD + cartonH;

void _cartonNet(_Pic p, bool tollan) {
  final main = tollan ? tollanRed : vireoBlue;
  final band = tollan ? _foil : _orange;
  final name = tollan ? 'TOLLAN' : 'VIREO';
  p.rect(0, 0, cartonNetW - 1, cartonNetH - 1, main);
  // The top: the pack's look laid out long.
  if (tollan) {
    p.fill(0, 0, cartonL - 1, cartonD - 1, (x, y) {
      final line = 44 - 30 * (1 - (x - 69).abs() / 69);
      return x < line + 0 && y >= 0;
    }, _white);
    p.fill(0, 0, cartonL - 1, cartonD - 1, (x, y) {
      final line = 44 - 30 * (1 - (x - 69).abs() / 69);
      return x >= line && x < line + 1.5;
    }, _foil);
    // (The white field runs in from the left, a gold edge along it.)
    _shield(p, 14, 13, 12, 15, _white, _foil, tollanRed);
    p.print(_arcade, 'TOLLAN', 82, 20, _white);
    p.print(_small, 'FILTER', 82, 32, _white);
  } else {
    for (var y = 0; y < cartonD; y++) {
      for (var x = 0; x < cartonL; x++) {
        final s = x - y * 0.6 - 26;
        if (s >= 0 && s < 4 || s >= 9 && s < 13) p.set(x, y, _orange);
        if (s >= 5 && s < 8) p.set(x, y, _white);
      }
    }
    _sun(p, 72, 15, 3.5, 7, _white);
    p.print(_arcade, 'VIREO', 102, 22, _white);
    p.print(_small, 'FILTER', 102, 34, _white);
  }
  p.rect(2, 2, cartonL - 3, 2, band);
  p.rect(2, cartonD - 3, cartonL - 3, cartonD - 3, band);
  // The long side: the name, "10 x 20" and a band.
  final (sx, sy, sw, sh) = cartonFaces['side']!;
  p.rect(sx, sy + 3, sx + sw - 1, sy + 4, band);
  p.print(_small, name, sx + 34, sy + 13, _white);
  p.print(_small, '10 x 20', sx + sw - 34, sy + 13, _white);
  // The end: the name, the flap's fold line.
  final (ex, ey, ew, eh) = cartonFaces['end']!;
  p.print(_small, name, ex + ew ~/ 2, ey + eh ~/ 2 + 1, _white);
  for (var x = ex + 3; x < ex + ew - 3; x++) {
    p.shade(x, ey + 3, -0.3);
  }
}

// ------------------------------------------------------------ cigarette

/// Cigarette paper (u round it, v along it, 60 mm a repeat): laid lines
/// round it, and near the tip a thin printed ring and a tiny star.
void _paper(_Paint p) {
  p.grain('paper', 0.08);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 16; x++) {
      p.add(x, y, 0.16);
      if (y % 6 == 0) p.add(x, y, -0.05);
    }
  }
  for (var x = 0; x < 16; x++) {
    p.put(x, 2, -0.3);
  }
  for (final (dx, dy) in [(0, 4), (-1, 5), (0, 5), (1, 5), (0, 6)]) {
    p.put(8 + dx, dy, -0.5);
  }
}

/// A cork tip: mottled tan, a gold ring at the paper's edge (v 0 at the
/// mouth end, 1 at the paper).
void _tipA(_Pic p) {
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final r = _rnd(x ~/ 2, y, 3);
      p.set(x, y, r < 0.3 ? 0xFFC8884A : 0xFFDCA466);
      if (_rnd(x, y, 5) < 0.12) p.set(x, y, 0xFFB0703A);
    }
  }
  for (var x = 0; x < 16; x++) {
    p.set(x, 14, _foil);
  }
}

/// A white tip: two thin rings (red and gold) near the paper.
void _tipB(_Pic p) {
  for (var x = 0; x < 16; x++) {
    p.set(x, 11, tollanRed);
    p.set(x, 13, _foil);
    p.shade(x, 0, -0.1);
  }
}

/// A filter's end: fibres round a lighter middle.
void _filterEnd(_Paint p) {
  p.grain('paper', 0.12);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      final d = math.sqrt(math.pow(x - 3.5, 2) + math.pow(y - 3.5, 2)) / 3.5;
      p.add(x, y, 0.1 - d * 0.2 + (_rnd(x, y, 9) - 0.5) * 0.14);
    }
  }
}

/// Cut tobacco: shreds of light and dark.
void _shreds(_Paint p) {
  p.grain('leather', 0.1);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      p.add(x, y, (_rnd(x, y ~/ 2, 13) - 0.5) * 0.7);
    }
  }
}

/// Ash: grey flakes, darker rings where it burnt in steps.
void _ash(_Paint p) {
  p.grain('paper', 0.1);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      p.add(x, y, (_rnd(x, y, 17) - 0.5) * 0.5);
      if (y % 5 == 2) p.add(x, y, -0.25);
    }
  }
}

/// The ember: hot orange with yellow sparks and dark specks.
void _ember(_Pic p) {
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 16; x++) {
      final r = _rnd(x, y, 21);
      p.set(
        x,
        y,
        r < 0.15
            ? 0xFFFFE070
            : r < 0.6
            ? 0xFFFF7A1E
            : r < 0.9
            ? 0xFFE8401A
            : 0xFF5A2016,
      );
    }
  }
}

/// Burnt paper: char, a few grey flecks.
void _char(_Paint p) {
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      p.add(x, y, (_rnd(x, y, 23) - 0.4) * 0.6);
    }
  }
}

// ---------------------------------------------------------------- cigar

/// A cigar's wrapper leaf (u round it, v along it): the leather tile's
/// grain, the wrap's seam spiralling round, fine veins across.
void _leaf(_Paint p) {
  p.grain('leather', 0.16);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      // (The seam: one turn round over 32 texels along.)
      if ((x - y) % 32 == 0) p.add(x, y, -0.32);
      if ((x - y + 1) % 32 == 0) p.add(x, y, 0.14);
      // Veins: short slants.
      if ((x * 3 + y * 5) % 23 == 0 && _rnd(x, y, 29) < 0.6) {
        p.add(x, y, 0.18);
      }
      p.add(x, y, (_rnd(x ~/ 3, y ~/ 2, 31) - 0.5) * 0.14);
    }
  }
}

/// A cigar band (48 round × 12 across; its front, u 0.5, on top when the
/// cigar lies): BAROSA, crimson with gold edges and a white oval with a
/// crest; or CAYO, green with white stripes and a gold disc.
void _band(_Pic p, bool barosa) {
  const w = 48, h = 12;
  final main = barosa ? barosaRed : cayoGreen;
  p.rect(0, 0, w - 1, h - 1, main);
  for (var x = 0; x < w; x++) {
    p.set(x, 0, _foil);
    p.set(x, h - 1, _foil);
    if (!barosa) {
      p.set(x, 2, _white);
      p.set(x, h - 3, _white);
    }
    if (barosa && x.isEven) p.set(x, 1, 0xFFF0D070);
  }
  if (barosa) {
    p.fill(10, 1, 38, 10, (x, y) {
      final dx = (x - 23.5) / 13.5, dy = (y - 5.5) / 4.6;
      return dx * dx + dy * dy <= 1;
    }, _white);
    p.print(_small, 'BAROSA', 24, 6, main);
    p.fill(6, 3, 9, 8, (x, y) => true, _foil);
    p.fill(38, 3, 41, 8, (x, y) => true, _foil);
  } else {
    p.fill(17, 1, 30, 10, (x, y) {
      final dx = x - 23.5, dy = y - 5.5;
      return dx * dx + dy * dy <= 22;
    }, _foil);
    p.print(_small, 'CAYO', 24, 6, _ink);
  }
}

// ----------------------------------------------------------- cigar tube

/// A cigar tube's print (48 round × 64 along, from the closed end to the
/// cap; its front, u 0.5, on top): BAROSA, a crimson tube with a gold
/// panel and the crest; CAYO, a green tube with a white wave band and a
/// palm.
void _tube(_Pic p, bool barosa) {
  const w = 48, h = 64;
  final main = barosa ? barosaRed : cayoGreen;
  p.rect(0, 0, w - 1, h - 1, main);
  if (barosa) {
    p.rect(14, 8, 33, 56, _foil);
    p.rect(15, 9, 32, 55, main);
    p.rect(16, 10, 31, 54, _white);
    _shield(p, 18, 13, 12, 14, barosaRed, _foil, _foil);
    p.print(_small, 'BAROSA', 24, 34, main, up: true);
    for (final y in [3, 60]) {
      p.rect(0, y, w - 1, y, _foil);
    }
  } else {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final wave = 40 + (math.sin(x * 2 * math.pi / 16) * 1.6).round();
        if (y >= wave && y < wave + 6) p.set(x, y, _white);
        if (y == wave + 2) p.set(x, y, 0xFF2CA8D8);
      }
    }
    // A palm: trunk and fronds over the band.
    for (var y = 18; y < 40; y++) {
      p.set(24 + ((y - 18) ~/ 8), y, _foil);
    }
    for (var k = 0; k < 5; k++) {
      final a = math.pi * (0.9 + k * 0.3);
      for (var r = 1; r < 8; r++) {
        p.set(
          (24 + math.cos(a) * r).round(),
          (18 + math.sin(a) * r * 0.7 + r * r * 0.06).round(),
          _foil,
        );
      }
    }
    p.print(_small, 'CAYO', 24, 52, _white);
  }
}

/// A screw cap's ridges (round it, along it).
void _cap(_Paint p) {
  p.grain('silver_chrome', 0.12);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      if (y % 4 == 0) p.add(x, y, -0.32);
      if (y % 4 == 1) p.add(x, y, 0.22);
    }
  }
}

// ------------------------------------------------------------ cigar box

/// Cedar: long grain along u, rings and a knot (64 mm a repeat).
void _wood(_Paint p) {
  p.grain('board', 0.1);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final ring = math.sin(y * 0.9 + math.sin(x * 0.2) * 1.4);
      if (ring > 0.7) p.add(x, y, -0.2);
      if (ring < -0.85) p.add(x, y, 0.12);
      p.add(x, y, (_rnd(x ~/ 4, y, 37) - 0.5) * 0.12);
    }
  }
}

/// A lid's top (100 × 80, 2 mm a texel): the wood with the make's name
/// burnt in, a burnt frame.
void _lidTop(_Paint p, bool barosa) {
  _wood(p);
  for (var y = 0; y < 80; y++) {
    for (var x = 0; x < 100; x++) {
      if ((x == 6 || x == 93) && y >= 6 && y <= 73 ||
          (y == 6 || y == 73) && x >= 6 && x <= 93) {
        p.add(x, y, -0.4);
      }
    }
  }
  if (barosa) {
    p.print(_black, 'Barosa', 50, 40, -0.6, centre: true);
    p.print(_small, 'HAND ROLLED', 50, 56, -0.5, centre: true);
  } else {
    p.print(_arcade, 'CAYO', 50, 38, -0.6, centre: true);
    p.print(_small, 'SELECTOS', 50, 52, -0.5, centre: true);
  }
}

/// The label inside a cigar box's lid (75 × 55, 2 mm a texel): a gold
/// frame, the make's picture and name.
void _lidLabel(_Pic p, bool barosa) {
  const w = 75, h = 55;
  final main = barosa ? barosaRed : cayoGreen;
  p.rect(0, 0, w - 1, h - 1, main);
  p.rect(2, 2, w - 3, h - 3, _foil);
  p.rect(3, 3, w - 4, h - 4, main);
  p.rect(6, 6, w - 7, h - 7, _white);
  if (barosa) {
    _shield(p, 30, 9, 15, 18, barosaRed, _foil, _foil);
    // Laurels either side: leaf dots up two curves.
    for (var k = 0; k < 7; k++) {
      final y = 26 - k * 2.4, dx = 3 + k * 0.8 + k * k * 0.12;
      for (final s in [-1, 1]) {
        p.set((37 + s * (10 + dx * 0.5)).round(), y.round(), cayoGreen);
        p.set((37 + s * (11 + dx * 0.5)).round(), y.round() - 1, cayoGreen);
      }
    }
    p.print(_black, 'Barosa', 37, 38, barosaRed);
  } else {
    // A palm over waves.
    _sun(p, 37, 18, 5, 9, _foil);
    for (var y = 14; y < 34; y++) {
      p.set(37 + (y - 14) ~/ 7, y, 0xFF6A4428);
    }
    for (var k = 0; k < 6; k++) {
      final a = math.pi * (0.85 + k * 0.26);
      for (var r = 1; r < 10; r++) {
        p.set(
          (37 + math.cos(a) * r).round(),
          (14 + math.sin(a) * r * 0.6 + r * r * 0.05).round(),
          cayoGreen,
        );
      }
    }
    for (var x = 8; x < w - 8; x++) {
      final y = 35 + (math.sin(x * 0.6) * 1.2).round();
      p.set(x, y, 0xFF2CA8D8);
    }
    p.print(_arcade, 'CAYO', 37, 42, cayoGreen);
  }
}

// ------------------------------------------------------------- gift box

/// A gift box's sleeve net, 1.5 mm a texel: its top (77 × 152 mm: 51 ×
/// 101, x across, y along the cigars) and its long sides (152 × 25.5:
/// 101 × 17).
const giftTopW = 51, giftTopH = 101, giftSideH = 17;

const giftNetW = giftTopW + giftSideH, giftNetH = giftTopH;

void _giftNet(_Pic p, bool barosa) {
  final main = barosa ? barosaRed : cayoGreen;
  p.rect(0, 0, giftNetW - 1, giftNetH - 1, main);
  // The top: a gold frame, a white panel with the make, a stripe.
  p.rect(3, 3, giftTopW - 4, giftTopH - 4, _foil);
  p.rect(4, 4, giftTopW - 5, giftTopH - 5, main);
  if (barosa) {
    p.rect(9, 30, giftTopW - 10, 70, _white);
    _shield(p, 19, 34, 13, 15, barosaRed, _foil, _foil);
    p.print(_small, 'BAROSA', 25, 56, barosaRed);
    p.print(_small, 'IV', 25, 64, _foil);
  } else {
    _sun(p, 25, 40, 6, 11, _foil);
    for (var y = 58; y < 66; y++) {
      for (var x = 5; x < giftTopW - 5; x++) {
        if ((y - 58 + (math.sin(x * 0.5) * 1.2).round()) % 4 < 2) {
          p.set(x, y, _white);
        }
      }
    }
    p.print(_arcade, 'CAYO', 25, 76, _white);
  }
  // The side strip (texture x = 51..67 across the side's height, y along
  // its length): the name reading along, gold rules.
  for (var y = 0; y < giftNetH; y++) {
    p.set(giftTopW + 2, y, _foil);
    p.set(giftTopW + giftSideH - 3, y, _foil);
  }
  p.print(
    _small,
    barosa ? 'BAROSA' : 'CAYO',
    giftTopW + giftSideH ~/ 2,
    giftNetH ~/ 2,
    barosa ? _white : _foil,
    up: true,
  );
}

// ---------------------------------------------------------------- case

/// A cigarette case's lid (48 × 36 over 92 × 70 mm): engine-turned
/// waves and a plain border; or a crest in a plain oval over fine lines.
void _caseA(_Paint p) {
  p.grain('silver_chrome', 0.1);
  for (var y = 0; y < 36; y++) {
    for (var x = 0; x < 48; x++) {
      final edge = math.min(math.min(x, 47 - x), math.min(y, 35 - y));
      if (edge < 3) {
        p.add(x, y, edge == 1 ? -0.3 : 0.12);
        continue;
      }
      final wave = math.sin(x * 0.8 + y * 0.25) + math.sin(y * 1.3);
      p.add(x, y, wave > 0.6 ? 0.22 : (wave < -0.6 ? -0.22 : 0));
    }
  }
}

void _caseB(_Paint p) {
  p.grain('silver_chrome', 0.1);
  for (var y = 0; y < 36; y++) {
    for (var x = 0; x < 48; x++) {
      final dx = (x - 23.5) / 11, dy = (y - 17.5) / 13;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > 1.08) {
        if (y.isEven) p.add(x, y, -0.18);
      } else if (d > 0.94) {
        p.add(x, y, -0.34);
      } else {
        p.add(x, y, 0.16);
      }
    }
  }
  // A shield and star, cut in.
  for (var y = 9; y < 27; y++) {
    for (var x = 16; x < 32; x++) {
      final dx = (x - 23.5).abs(), dy = y - 9;
      final ins = dy <= 9 ? dx <= 7 : dx <= 7 * (1 - (dy - 9) / 9);
      if (!ins) continue;
      p.put(
        x,
        y,
        dx > 5.6 || (dy > 9 && dx > 7 * (1 - (dy - 9) / 9) - 1.4) ? -0.5 : 0.05,
      );
    }
  }
  for (final (x, y) in [
    (23, 13),
    (24, 13),
    (22, 14),
    (23, 14),
    (24, 14),
    (25, 14),
    (23, 15),
    (24, 15),
  ]) {
    p.put(x, y, -0.5);
  }
}

// -------------------------------------------------------------- pack ends

/// The tops of a flip-top's twenty (7, 6, 7 across 53 × 20 mm; 1 mm a
/// texel): white filter ends ringed in cork, shadow between.
void _ends(_Pic p) {
  const w = 52, h = 20;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var best = 99.0;
      for (var row = 0; row < 3; row++) {
        final cy = 3.5 + row * 6.5;
        final n = row == 1 ? 6 : 7;
        final x0 = row == 1 ? 7.4 : 3.7;
        for (var i = 0; i < n; i++) {
          final cx = x0 + i * 7.4;
          final d = math.sqrt(
            math.pow(x + 0.5 - cx, 2) + math.pow(y + 0.5 - cy, 2),
          );
          best = math.min(best, d);
        }
      }
      p.set(
        x,
        y,
        best < 2.6
            ? 0xFFF4F0E6
            : best < 3.7
            ? 0xFFD8A060
            : 0xFF3A2A20,
      );
      if (best < 2.6) p.shade(x, y, (_rnd(x, y, 41) - 0.5) * 0.2);
    }
  }
}

/// The tobacco's pictures, by id.
final tobaccoTextures = <String, RoomTexture>{
  'tb_paper': _pic('tb_paper', 16, 32, _grey(0xE0), _paper),
  'tb_tipA': _col('tb_tipA', 16, 16, 0xFFDCA466, 'paper', 0.1, _tipA),
  'tb_tipB': _col('tb_tipB', 16, 16, _white, 'paper', 0.1, _tipB),
  'tb_filterEnd': _pic('tb_filterEnd', 8, 8, _grey(0xD8), _filterEnd),
  'tb_shreds': _pic('tb_shreds', 8, 8, _grey(0xB0), _shreds),
  'tb_ash': _pic('tb_ash', 16, 16, _grey(0xC0), _ash),
  'tb_ember': _col('tb_ember', 16, 8, 0xFFFF7A1E, 'paper', 0.05, _ember),
  'tb_char': _pic('tb_char', 8, 8, _grey(0x80), _char),
  'tb_leaf': _pic('tb_leaf', 32, 32, _grey(0xC8), _leaf),
  'tb_bandA': _col('tb_bandA', 48, 12, barosaRed, 'paper', 0.08, (p) {
    _band(p, true);
  }),
  'tb_bandB': _col('tb_bandB', 48, 12, cayoGreen, 'paper', 0.08, (p) {
    _band(p, false);
  }),
  'tb_packA': _col(
    'tb_packA',
    packNetW,
    packNetH,
    tollanRed,
    'paper',
    0.06,
    (p) => _packNet(p, true),
  ),
  'tb_packB': _col(
    'tb_packB',
    packNetW,
    packNetH,
    vireoBlue,
    'paper',
    0.06,
    (p) => _packNet(p, false),
  ),
  'tb_cartonA': _col(
    'tb_cartonA',
    cartonNetW,
    cartonNetH,
    tollanRed,
    'paper',
    0.06,
    (p) => _cartonNet(p, true),
  ),
  'tb_cartonB': _col(
    'tb_cartonB',
    cartonNetW,
    cartonNetH,
    vireoBlue,
    'paper',
    0.06,
    (p) => _cartonNet(p, false),
  ),
  'tb_ends': _col('tb_ends', 52, 20, 0xFF3A2A20, 'paper', 0.06, _ends),
  'tb_tubeA': _col('tb_tubeA', 48, 64, barosaRed, 'silver_chrome', 0.1, (p) {
    _tube(p, true);
  }),
  'tb_tubeB': _col('tb_tubeB', 48, 64, cayoGreen, 'silver_chrome', 0.1, (p) {
    _tube(p, false);
  }),
  'tb_cap': _pic('tb_cap', 16, 16, _grey(0xC8), _cap),
  'tb_wood': _pic('tb_wood', 32, 32, _grey(0xC8), _wood),
  'tb_lidA': _pic('tb_lidA', 100, 80, _grey(0xC8), (p) => _lidTop(p, true)),
  'tb_lidB': _pic('tb_lidB', 100, 80, _grey(0xC8), (p) => _lidTop(p, false)),
  'tb_labelA': _col('tb_labelA', 75, 55, barosaRed, 'paper', 0.08, (p) {
    _lidLabel(p, true);
  }),
  'tb_labelB': _col('tb_labelB', 75, 55, cayoGreen, 'paper', 0.08, (p) {
    _lidLabel(p, false);
  }),
  'tb_giftA': _col(
    'tb_giftA',
    giftNetW,
    giftNetH,
    barosaRed,
    'paper',
    0.06,
    (p) => _giftNet(p, true),
  ),
  'tb_giftB': _col(
    'tb_giftB',
    giftNetW,
    giftNetH,
    cayoGreen,
    'paper',
    0.06,
    (p) => _giftNet(p, false),
  ),
  'tb_caseA': _pic('tb_caseA', 48, 36, _grey(0xC8), _caseA),
  'tb_caseB': _pic('tb_caseB', 48, 36, _grey(0xC8), _caseB),
};
