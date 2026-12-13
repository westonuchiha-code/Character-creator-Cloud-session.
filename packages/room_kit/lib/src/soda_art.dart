/// The soda's pictures ([sodaTextures], spread into roomTextures): can
/// and bottle labels, a 12-pack box's print, a can's aluminium, lid and
/// pull tab, a twist cap's ridges, a crown cap's crimps and the drink
/// inside a bottle.
///
/// Our own made-up drinks only: BLITZO (a cola: cobalt, a lightning bolt
/// behind a slanted pink banner, halftone dots), FRUZZ (a citrus soda:
/// pink, a lime splash burst, orange slices, bubbles) and HAVOX (a grape
/// soda: purple, a tilted badge, waves, pinstripes, bubbles). Names and
/// the little print are our own pixel fonts (font_kit's Arcade and
/// Small); no real brand, no copied print.
///
/// Labels are colour pictures over the grain of the owner's photo tiles
/// (chrome under a can's print, paper under a bottle's label, board
/// under the box's): a colourway turns their main colour (the
/// commonest), the rest kept in step. Metal and caps are grey pictures
/// over the chrome and plastic tiles: the part's colour tints them.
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

// ---------------------------------------------------------------- shapes

/// [text] in Arcade capitals set as a logo: each dot [sx] × [sy], each
/// letter [step] higher than the one before, the whole leaning [slant]
/// texels a row: (ink, width, height).
(List<bool>, int, int) _logoInk(
  String text,
  int sx,
  int sy,
  double slant,
  int step,
) {
  final glyphs = [
    for (var i = 0; i < text.length; i++) _inked(_arcade, text[i]),
  ];
  var w0 = -sx, gh = 0;
  for (final (_, iw, ih) in glyphs) {
    w0 += iw * sx + sx;
    gh = math.max(gh, ih * sy);
  }
  final up = step * (glyphs.length - 1);
  final h = gh + up;
  final w = w0 + (h * slant).ceil();
  final m = List.filled(w * h, false);
  var x0 = 0;
  for (final (n, (ink, iw, ih)) in glyphs.indexed) {
    final top = up - n * step + gh - ih * sy;
    for (var y = 0; y < ih * sy; y++) {
      for (var x = 0; x < iw * sx; x++) {
        if (!ink[(y ~/ sy) * iw + x ~/ sx]) continue;
        final py = top + y;
        final px = x0 + x + ((h - 1 - py) * slant).floor();
        m[py * w + px] = true;
      }
    }
    x0 += iw * sx + sx;
  }
  return (m, w, h);
}

extension on _Pic {
  /// Everything [inside] in [col]; [edge]: a line of it round the
  /// outside, thicker below and to the right (a drop edge).
  void shape(
    int x0,
    int y0,
    int x1,
    int y1,
    bool Function(int x, int y) inside,
    int col, {
    int? edge,
  }) {
    if (edge != null) {
      fill(x0 - 1, y0 - 1, x1 + 2, y1 + 2, (x, y) {
        for (var j = -2; j <= 1; j++) {
          for (var i = -2; i <= 1; i++) {
            if ((i == -2 || j == -2) && i != j) continue;
            if (inside(x + i, y + j)) return true;
          }
        }
        return false;
      }, edge);
    }
    fill(x0, y0, x1, y1, inside, col);
  }

  /// The closed outline [pts] filled.
  void poly(List<(double, double)> pts, int col, {int? edge}) {
    var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (final (x, y) in pts) {
      x0 = math.min(x0, x);
      y0 = math.min(y0, y);
      x1 = math.max(x1, x);
      y1 = math.max(y1, y);
    }
    bool inside(int x, int y) {
      var odd = false;
      for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
        final (xi, yi) = pts[i];
        final (xj, yj) = pts[j];
        if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
          odd = !odd;
        }
      }
      return odd;
    }

    shape(
      x0.floor(),
      y0.floor(),
      x1.ceil(),
      y1.ceil(),
      inside,
      col,
      edge: edge,
    );
  }

  /// A disc ([r] across both ways from its middle); [ring]: only its
  /// line.
  void disc(double cx, double cy, double r, int col, {bool ring = false}) {
    final n = r.ceil() + 1;
    fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
      final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
      return ring ? (d - r).abs() <= 0.55 : d <= r;
    }, col);
  }

  /// A splash: a spiky burst round ([cx], [cy]), [rx] × [ry] at its
  /// longest spikes, each spike its own length.
  void burst(
    double cx,
    double cy,
    double rx,
    double ry,
    int spikes,
    int seed,
    int col, {
    int? edge,
  }) {
    bool inside(int x, int y) {
      final dx = (x - cx) / rx, dy = (y - cy) / ry;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d <= 0.5) return true;
      if (d > 1) return false;
      final f = (math.atan2(dy, dx) / (2 * math.pi) + 1) * spikes;
      final i = f.floor() % spikes;
      final reach = 0.74 + 0.26 * _rnd(i, seed, 7);
      return d <= 0.56 + (reach - 0.56) * (1 - (f - f.floor() - 0.5).abs() * 2);
    }

    shape(
      (cx - rx).floor(),
      (cy - ry).floor(),
      (cx + rx).ceil(),
      (cy + ry).ceil(),
      inside,
      col,
      edge: edge,
    );
  }

  /// A name as a logo, its middle at ([cx], [cy]): [col] with a drop
  /// edge of [edge] (null: none).
  void logo(
    String text,
    int cx,
    int cy,
    int col,
    int? edge, {
    int sx = 1,
    int sy = 2,
    double slant = 0.25,
    int step = 2,
  }) {
    final (m, mw, mh) = _logoInk(text, sx, sy, slant, step);
    final ox = cx - mw ~/ 2, oy = cy - mh ~/ 2;
    shape(
      ox,
      oy,
      ox + mw - 1,
      oy + mh - 1,
      (x, y) {
        final i = x - ox, j = y - oy;
        return i >= 0 && j >= 0 && i < mw && j < mh && m[j * mw + i];
      },
      col,
      edge: edge,
    );
  }

  /// Small print on a tag of [bg], its middle at ([cx], [cy]).
  void tag(String text, int cx, int cy, int col, int bg) {
    final (_, iw, ih) = _inked(_small, text);
    rect(
      cx - iw ~/ 2 - 2,
      cy - ih ~/ 2 - 1,
      cx - iw ~/ 2 + iw + 1,
      cy - ih ~/ 2 + ih,
      bg,
    );
    this.print(_small, text, cx, cy, col);
  }

  /// Halftone dots from row [y0] to [y1], growing toward [y1].
  void halftone(int y0, int y1, int col) {
    for (var y = y0; y <= y1; y++) {
      final row = (y - y0) ~/ 4;
      final r = 0.6 + 1.0 * (y - y0) / math.max(1, y1 - y0);
      for (var x = 0; x < w; x++) {
        final dx = (x + (row.isOdd ? 2 : 0)) % 4 - 1.5;
        final dy = (y - y0) % 4 - 1.5;
        if (dx * dx + dy * dy <= r * r) set(x, y, col);
      }
    }
  }

  /// A wavy band all the way round: [thick] texels from row [y].
  void wave(double y, int thick, int col, {double amp = 2.5}) {
    for (var x = 0; x < w; x++) {
      final top = (y + amp * math.sin(2 * math.pi * x / 32)).round();
      rect(x, top, x, top + thick - 1, col);
    }
  }

  /// Bubbles: [n] little rings a panel (the same on both), each with
  /// its glint, kept out of rows [skip0] to [skip1].
  void bubbles(int n, int seed, int col, int glint, int skip0, int skip1) {
    for (var i = 0; i < n; i++) {
      final bx = 3 + _hash(i, seed, 1) % 58;
      final by = 3 + _hash(i, seed, 2) % (h - 6);
      if (by >= skip0 && by <= skip1) continue;
      final r = 1.5 + (_hash(i, seed, 3) % 3) * 0.6;
      for (final ox in [0, 64, 128]) {
        disc(ox + bx + 0.5, by + 0.5, r, col, ring: true);
        set(ox + bx - 1, by - 1, glint);
      }
    }
  }

  /// A slice of citrus: rind, pith, flesh in six segments; a leaf
  /// beside it, pointing [lean] (-1 left, 1 right).
  void citrus(int cx, int cy, int r, int rind, int flesh, int leaf, int lean) {
    // The leaf first (the slice lies over its stem).
    final lx = cx + lean * (r + 2.0), ly = cy - r + 1.0;
    final c = math.cos(-0.7 * lean), s = math.sin(-0.7 * lean);
    fill(cx - 2 * r - 6, cy - 2 * r - 4, cx + 2 * r + 6, cy + r, (x, y) {
      final dx = x - lx, dy = y - ly;
      final a = (dx * c + dy * s) / (r * 0.75), b = (-dx * s + dy * c) / 2.2;
      return a * a + b * b <= 1;
    }, leaf);
    disc(cx.toDouble(), cy.toDouble(), r + 0.2, rind);
    disc(cx.toDouble(), cy.toDouble(), r - 1.0, _white);
    disc(cx.toDouble(), cy.toDouble(), r - 2.0, flesh);
    for (var k = 0; k < 3; k++) {
      final a = math.pi / 3 * k + 0.26;
      for (var t = -(r - 2.0); t <= r - 2.0; t += 0.5) {
        set(
          (cx + math.cos(a) * t).round(),
          (cy + math.sin(a) * t).round(),
          _white,
        );
      }
    }
  }

  /// Beads of water (none over the foot's print): a light dot over a
  /// dark one, some run a little.
  void drops(int seed) {
    for (var i = 0; i < w * h ~/ 38; i++) {
      final x = _hash(i, seed, 11) % w, y = 2 + _hash(i, seed, 12) % (h - 16);
      shade(x, y, 0.5);
      shade(x, y + 1, -0.32);
      if (_hash(i, seed, 13) % 4 == 0) {
        shade(x, y - 1, 0.3);
        shade(x, y - 2, 0.16);
        shade(x + 1, y, 0.3);
        shade(x + 1, y + 1, -0.32);
      }
    }
  }
}

// --------------------------------------------------------------- colours

const _white = 0xFFF6F2E8, _navy = 0xFF14185C, _yellow = 0xFFFFD820;

/// The drinks' own colours (each its label's commonest): BLITZO's
/// cobalt, FRUZZ's pink, HAVOX's purple.
const blitzoBlue = 0xFF2048D0, fruzzPink = 0xFFE82C8C;
const havoxPurple = 0xFF7A30C0;

const _hotPink = 0xFFF0349A, _lime = 0xFF9CE020, _orange = 0xFFFF8A1C;
const _aqua = 0xFF20D0D8, _deep = 0xFF2A1060, _violet = 0xFF5A1CA8;
const _leaf = 0xFF1E9A48, _blush = 0xFFF878B8;

// ---------------------------------------------------------------- labels

/// A label goes once round: three panels of 64 texels, the same picture
/// on each (the name shows whole from any side); cans 88 tall, tall
/// cans 128, a bottle's band 56 (about a millimetre a texel).
const labelW = 192, canLabelH = 88, tallLabelH = 128, bandLabelH = 56;

/// BLITZO: cobalt, navy halftone dots growing to the bottom; a yellow
/// lightning bolt behind a slanted pink banner with the name; "COLA" on
/// a navy tag; [size] at the foot.
void _blitzo(_Pic p, String? size) {
  final h = p.h;
  p.halftone((h * 0.7).round(), h - 1, _navy);
  final cy = h ~/ 2 - (size == null ? 0 : 3);
  final hh = 11.0;
  for (final ox in [0.0, 64.0, 128.0]) {
    double sy(double v) => 1 + v * (h - 2) / 64;
    p.poly(
      [
        (ox + 45, sy(3)),
        (ox + 58, sy(3)),
        (ox + 45, sy(27)),
        (ox + 54, sy(27)),
        (ox + 20, sy(63)),
        (ox + 33, sy(35)),
        (ox + 24, sy(35)),
      ],
      _yellow,
      edge: _navy,
    );
    // The banner: rising to the right, its ends leaning with the name.
    p.shape(
      ox.round(),
      0,
      ox.round() + 63,
      h - 1,
      (x, y) {
        final line = cy + (ox + 32 - x) * 0.19;
        if ((y - line).abs() > hh) return false;
        final xs = x + (y - cy) * 0.25;
        return xs >= ox + 5 && xs <= ox + 59;
      },
      _hotPink,
      edge: _navy,
    );
    p.logo('BLITZO', ox.round() + 32, cy, _white, _navy);
    p.tag('COLA', ox.round() + 49, cy + 20, _yellow, _navy);
    if (size != null) p.tag(size, ox.round() + 30, h - 6, _white, _navy);
  }
}

/// FRUZZ: pink, bubbles rising; a lime splash burst with the name in
/// violet edged white; slices of orange with their leaves; "CITRUS"
/// under the name; [size] at the foot.
void _fruzz(_Pic p, String? size) {
  final h = p.h;
  final cy = h ~/ 2 - (size == null ? 0 : 3);
  p.bubbles(h ~/ 5, 5, _blush, _white, 0, -1);
  for (final ox in [0, 64, 128]) {
    p.burst(
      ox + 31.5,
      cy + 0.5,
      30,
      (h * 0.4).clamp(24, 32),
      13,
      3,
      _lime,
      edge: _navy,
    );
    final r = 7;
    p.citrus(ox + 9, h - r - 3, r, _orange, 0xFFFFB040, _leaf, 1);
    p.citrus(ox + 55, r + 2, r - 1, _orange, 0xFFFFB040, _leaf, -1);
    p.logo('FRUZZ', ox + 32, cy - 2, _violet, _white, sy: h > 100 ? 3 : 2);
    p.print(_small, 'CITRUS', ox + 33, cy + (h > 100 ? 19 : 15), _navy);
    if (size != null) p.tag(size, ox + 38, h - 6, _white, _navy);
  }
}

/// HAVOX: purple, slanted pinstripes round the top, aqua and white
/// waves round the bottom, bubbles between; a tilted deep-purple badge
/// ringed in aqua with the name in yellow; "GRAPE" on a tag; [size] at
/// the foot.
void _havox(_Pic p, String? size) {
  final h = p.h;
  final top = (h * 0.16).round();
  for (var y = 0; y < top; y++) {
    for (var x = 0; x < p.w; x++) {
      if ((x + y) % 4 == 0) p.set(x, y, _deep);
    }
  }
  final wy = h * 0.76;
  p.wave(wy, 3, _aqua);
  p.wave(wy + 5, 1, _white);
  p.wave(wy + 8, 2, _aqua);
  final cy = (wy / 2).round() + 2;
  p.bubbles(h ~/ 5, 9, _aqua, _white, wy.round() - 4, h);
  for (final ox in [0, 64, 128]) {
    final c = math.cos(-0.2), s = math.sin(-0.2);
    final big = h > 100;
    final ry = big ? 20.0 : 14.5;
    p.shape(
      ox + 2,
      0,
      ox + 62,
      h - 1,
      (x, y) {
        final dx = x - (ox + 31.5), dy = y - cy;
        final a = (dx * c - dy * s) / 29, b = (dx * s + dy * c) / ry;
        return a * a + b * b <= 1;
      },
      _deep,
      edge: _aqua,
    );
    p.logo('HAVOX', ox + 32, cy, _yellow, null, sy: big ? 3 : 2, step: 1);
    p.tag('GRAPE', ox + 47, cy + (big ? 24 : 19), _white, _violet);
    if (size != null) p.tag(size, ox + 20, h - 5, _white, _deep);
  }
}

// ------------------------------------------------------------ the 12-pack

/// The 12-pack box's net, 2.5 mm a texel: the front (and back) 160 × 54,
/// an end 50 × 54 beside it, the top 160 × 50 below.
const caseNetW = 210, caseNetH = 104;

/// Where each face of the box's net is: (x, y, w, h) in texels.
const caseFaces = <String, (int, int, int, int)>{
  'front': (0, 0, 160, 54),
  'end': (160, 0, 50, 54),
  'top': (0, 54, 160, 50),
};

/// The box's print: the drink's own picture, big, on the front; the
/// name and "12" on the ends; the name, a row of tear dashes and the
/// carrying slot on top.
void _caseNet(_Pic p, bool blitzo) {
  final name = blitzo ? 'BLITZO' : 'HAVOX';
  final ink = blitzo ? _navy : _deep;
  final band = blitzo ? _hotPink : _deep;
  final edge = blitzo ? _navy : _aqua;
  final fill = blitzo ? _white : _yellow;
  // The front.
  if (blitzo) {
    for (var y = 34; y < 54; y++) {
      final row = (y - 34) ~/ 4;
      final r = 0.6 + 1.3 * (y - 34) / 20;
      for (var x = 0; x < 160; x++) {
        final dx = (x + (row.isOdd ? 2 : 0)) % 4 - 1.5;
        final dy = (y - 34) % 4 - 1.5;
        if (dx * dx + dy * dy <= r * r) p.set(x, y, _navy);
      }
    }
    p.rect(0, 2, 159, 2, _white);
    p.rect(0, 4, 159, 4, _white);
    p.poly(
      const [
        (96, 2),
        (112, 2),
        (97, 22),
        (108, 22),
        (72, 52),
        (84, 29),
        (74, 29),
      ],
      _yellow,
      edge: _navy,
    );
  } else {
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 160; x++) {
        if ((x + y) % 4 == 0) p.set(x, y, _deep);
      }
    }
    for (var x = 0; x < 160; x++) {
      final t = (43 + 2.5 * math.sin(2 * math.pi * x / 32)).round();
      p.rect(x, t, x, t + 2, _aqua);
      p.set(x, t + 5, _white);
    }
  }
  p.shape(
    0,
    0,
    125,
    53,
    (x, y) {
      final line = 26 + (62 - x) * 0.1;
      if ((y - line).abs() > 15) return false;
      final xs = x + (y - 26) * 0.25;
      return xs >= 8 && xs <= 118;
    },
    band,
    edge: edge,
  );
  p.logo(name, 63, 26, fill, blitzo ? _navy : null, sx: 2, sy: 3, step: 2);
  p.disc(140.5, 22.5, 14, _yellow);
  p.disc(140.5, 22.5, 14, ink, ring: true);
  p.logo('12', 140, 21, ink, _yellow, sx: 2, sy: 2, slant: 0, step: 0);
  p.print(_small, 'CANS', 141, 44, _white);
  p.tag(blitzo ? 'COLA' : 'GRAPE', 24, 47, _yellow, ink);
  // An end.
  p.rect(160, 8, 209, 31, band);
  p.rect(160, 7, 209, 7, edge);
  p.rect(160, 32, 209, 32, edge);
  p.logo(name, 185, 19, fill, blitzo ? _navy : null, slant: 0, step: 0);
  p.print(_small, '12 CANS', 185, 43, _white);
  // The top: the name, tear dashes, the slot.
  p.logo(name, 80, 54 + 30, fill, blitzo ? ink : null, sx: 2, sy: 2, step: 0);
  for (var x = 4; x < 156; x += 4) {
    p.rect(x, 54 + 4, x + 1, 54 + 4, ink);
  }
  p.rect(64, 54 + 9, 95, 54 + 13, 0xFF1A1620);
  p.rect(63, 54 + 10, 96, 54 + 12, 0xFF1A1620);
  p.print(_small, blitzo ? 'COLA' : 'GRAPE', 138, 54 + 40, _yellow);
}

// ------------------------------------------------------- metal and caps

/// Brushed aluminium: the chrome tile's grain, fine lines round.
void _alu(_Paint p) {
  p.grain('silver_chrome', 0.5);
  for (var y = 0; y < p.h; y++) {
    final v = (_rnd(0, y, 31) - 0.5) * 0.16;
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, v);
    }
  }
}

/// A can's lid from above (the mouth toward the bottom of the picture):
/// the sunk rim's shadow, a pressed ring, the rivet; the mouth scored
/// shut, or [open]: a dark hole.
void _lid(_Paint p, bool open) {
  p.grain('silver_chrome', 0.3);
  const c = 15.5;
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d > 13.6) p.add(x, y, -0.3);
      if ((d - 11.5).abs() < 0.6) p.add(x, y, 0.2);
      // The mouth: a rounded opening between the rivet and the rim.
      final mx = (x - c) / 5.6, my = (y - 23.2) / 4.6;
      final m = mx * mx + my * my;
      if (open) {
        if (m <= 1) p.put(x, y, m > 0.7 ? -0.6 : -0.95);
      } else if ((m - 1).abs() < 0.22) {
        p.add(x, y, -0.3);
      }
      if (d < 1.6) p.put(x, y, d < 0.8 ? 0.35 : -0.3);
    }
  }
}

/// A pull tab from above (its nose toward the bottom): the finger hole,
/// the rivet's dimple, a pressed edge.
void _tab(_Paint p) {
  p.grain('silver_chrome', 0.25);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      if (x == 0 || x == 15 || y == 0 || y == 15) p.add(x, y, 0.2);
      final hx = (x - 7.5) / 3.6, hy = (y - 4.5) / 2.8;
      final hd = hx * hx + hy * hy;
      if (hd <= 1) {
        p.put(x, y, -0.9);
      } else if (hd <= 1.9) {
        p.add(x, y, 0.18);
      }
      final d = math.sqrt((x - 7.5) * (x - 7.5) + (y - 11.5) * (y - 11.5));
      if (d < 1.8) p.put(x, y, d < 0.9 ? 0.3 : -0.35);
    }
  }
}

/// A twist cap's side: grip ridges, then the split line of its band.
void _cap(_Paint p) {
  p.grain('plastic', 0.2);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      if (y < 2) {
        p.add(x, y, 0.12);
      } else if (y < 11) {
        p.add(x, y, x.isEven ? 0.16 : -0.24);
      } else if (y == 11) {
        p.put(x, y, -0.5);
      } else if (y == 15) {
        p.add(x, y, -0.2);
      }
    }
  }
}

/// A crown cap's skirt: its crimps (a tooth every four texels), the
/// shoulder above them lighter.
void _crown(_Paint p) {
  p.grain('silver_chrome', 0.25);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 16; x++) {
      final t = x % 4;
      if (y < 2) {
        p.add(x, y, 0.2);
      } else {
        p.add(x, y, t == 0 ? 0.28 : (t == 2 ? -0.3 : (t == 3 ? -0.1 : 0.05)));
        if (y == 7 && t >= 2) p.put(x, y, -0.6);
      }
    }
  }
}

/// A cap from above: a turned ring, a light middle.
void _capTop(_Paint p) {
  p.grain('plastic', 0.2);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final d = math.sqrt((x - 7.5) * (x - 7.5) + (y - 7.5) * (y - 7.5));
      if ((d - 5.5).abs() < 0.6) p.add(x, y, -0.22);
      if (d > 7) p.add(x, y, -0.15);
      if (d < 2) p.add(x, y, 0.1);
    }
  }
}

/// A drink seen through its bottle: a few rising beads, darker toward
/// the bottom.
void _fizz(_Paint p) {
  p.grain('plastic', 0.15);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, -0.22 * y / p.h);
      if (_hash(x, y, 41) % 23 == 0) p.add(x, y, 0.3);
    }
  }
}

RoomTexture _label(
  String id,
  int h,
  int bg,
  String photo,
  void Function(_Pic p, String? size) paint, {
  String? size,
  int? wet,
}) => _col(id, labelW, h, bg, photo, 0.06, (p) {
  paint(p, size);
  if (wet != null) p.drops(wet);
});

/// The soda's pictures, by id.
final sodaTextures = <String, RoomTexture>{
  'sd_canA': _label(
    'sd_canA',
    canLabelH,
    blitzoBlue,
    'silver_chrome',
    _blitzo,
    size: '355 ML',
  ),
  'sd_canB': _label(
    'sd_canB',
    canLabelH,
    fruzzPink,
    'silver_chrome',
    _fruzz,
    size: '355 ML',
  ),
  'sd_tallA': _label(
    'sd_tallA',
    tallLabelH,
    havoxPurple,
    'silver_chrome',
    _havox,
    size: '500 ML',
    wet: 21,
  ),
  'sd_tallB': _label(
    'sd_tallB',
    tallLabelH,
    fruzzPink,
    'silver_chrome',
    _fruzz,
    size: '500 ML',
    wet: 22,
  ),
  'sd_bandBlitzo': _label(
    'sd_bandBlitzo',
    bandLabelH,
    blitzoBlue,
    'paper',
    _blitzo,
  ),
  'sd_bandFruzz': _label(
    'sd_bandFruzz',
    bandLabelH,
    fruzzPink,
    'paper',
    _fruzz,
  ),
  'sd_bandHavox': _label(
    'sd_bandHavox',
    bandLabelH,
    havoxPurple,
    'paper',
    _havox,
  ),
  'sd_caseA': _col(
    'sd_caseA',
    caseNetW,
    caseNetH,
    blitzoBlue,
    'board',
    0.08,
    (p) => _caseNet(p, true),
  ),
  'sd_caseB': _col(
    'sd_caseB',
    caseNetW,
    caseNetH,
    havoxPurple,
    'board',
    0.08,
    (p) => _caseNet(p, false),
  ),
  'sd_fizz': _pic('sd_fizz', 16, 32, _grey(0xDC), _fizz),
  'sd_alu': _pic('sd_alu', 16, 16, _grey(0xD0), _alu),
  'sd_lid': _pic('sd_lid', 32, 32, _grey(0xD0), (p) => _lid(p, false)),
  'sd_lidOpen': _pic('sd_lidOpen', 32, 32, _grey(0xD0), (p) => _lid(p, true)),
  'sd_tab': _pic('sd_tab', 16, 16, _grey(0xD4), _tab),
  'sd_cap': _pic('sd_cap', 16, 16, _grey(0xD8), _cap),
  'sd_crown': _pic('sd_crown', 16, 8, _grey(0xD0), _crown),
  'sd_capTop': _pic('sd_capTop', 16, 16, _grey(0xD8), _capTop),
};
