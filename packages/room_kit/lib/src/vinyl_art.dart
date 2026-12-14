/// The vinyl records' and turntables' pictures ([vinylTextures], spread
/// into roomTextures): record surfaces (black with grooves and a sheen,
/// and the marble, splatter, half-and-half and glitter pressings),
/// centre labels for 12 and 7 inch records, record covers and their
/// back, 7 inch company sleeves, a paper inner sleeve, a turntable's top
/// plate and its platter's strobe rim.
///
/// Our own made-up labels and records only: KOMET, HI-FI, LUNAR, VOLT,
/// DUB CLUB and a hand-written test pressing; covers HEAT HAZE, ROBOT
/// FUNK, LUNAR and DUB CLUB. Hand-written labels use font_kit's
/// Handwriting font (no lowercase m), print its Arcade (big words
/// without S, G or W) and Small fonts; no real artist, label, album or
/// brand, no copied cover.
///
/// Record surfaces, labels and covers are colour pictures over the
/// grain of the owner's photo tiles (acrylic, paper, board): a colourway
/// turns their main colour (the commonest), the rest kept in step. The
/// top plate, strobe rim, card and paper are grey pictures over the
/// chrome, board and paper tiles: the part's colour tints them.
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

  bool _in(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;
  void add(int x, int y, double v) {
    if (_in(x, y)) l[y * w + x] += v;
  }

  void put(int x, int y, double v) {
    if (_in(x, y)) l[y * w + x] = v;
  }

  void box(int x0, int y0, int x1, int y1, double v, {bool add = false}) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        add ? this.add(x, y, v) : put(x, y, v);
      }
    }
  }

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

  /// A screw head: a dark ring, a light dome, a cross slot.
  void screw(double cx, double cy, double r) {
    for (var y = (cy - r - 1).floor(); y <= (cy + r + 1).ceil(); y++) {
      for (var x = (cx - r - 1).floor(); x <= (cx + r + 1).ceil(); x++) {
        final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
        if (d > r + 0.5) continue;
        put(x, y, d > r - 0.6 ? -0.55 : 0.25);
      }
    }
    put(cx.round(), cy.round(), -0.6);
    put(cx.round() - 1, cy.round(), -0.4);
    put(cx.round() + 1, cy.round(), -0.4);
    put(cx.round(), cy.round() - 1, -0.4);
    put(cx.round(), cy.round() + 1, -0.4);
  }

  void print(PixelFont font, String text, int x, int y, double v) {
    final (ink, iw, ih) = _inked(font, text);
    final ox = x - iw ~/ 2, oy = y - ih ~/ 2;
    for (var j = 0; j < ih; j++) {
      for (var i = 0; i < iw; i++) {
        if (ink[j * iw + i]) put(ox + i, oy + j, v);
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

  /// A one-texel outline of a rectangle.
  void frame(int x0, int y0, int x1, int y1, int col) {
    rect(x0, y0, x1, y0, col);
    rect(x0, y1, x1, y1, col);
    rect(x0, y0, x0, y1, col);
    rect(x1, y0, x1, y1, col);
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

  /// A disc ([r] across both ways from its middle); [ring]: only its
  /// line.
  void disc(double cx, double cy, double r, int col, {bool ring = false}) {
    final n = r.ceil() + 1;
    fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
      final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
      return ring ? (d - r).abs() <= 0.55 : d <= r;
    }, col);
  }

  /// The closed outline [pts] filled.
  void poly(List<(double, double)> pts, int col) {
    var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    for (final (x, y) in pts) {
      x0 = math.min(x0, x);
      y0 = math.min(y0, y);
      x1 = math.max(x1, x);
      y1 = math.max(y1, y);
    }
    fill(x0.floor(), y0.floor(), x1.ceil(), y1.ceil(), (x, y) {
      var odd = false;
      for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
        final (xi, yi) = pts[i];
        final (xj, yj) = pts[j];
        if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
          odd = !odd;
        }
      }
      return odd;
    }, col);
  }

  /// [text] in [font], each dot [sx] × [sy], its ink's middle at ([x],
  /// [y]) (or its left end: [centre] false); [up]: turned to read
  /// bottom to top.
  void print(
    PixelFont font,
    String text,
    int x,
    int y,
    int col, {
    int sx = 1,
    int sy = 1,
    bool centre = true,
    bool up = false,
  }) {
    final (ink, iw, ih) = _inked(font, text);
    final ww = (up ? ih : iw) * (up ? sy : sx);
    final hh = (up ? iw : ih) * (up ? sx : sy);
    final ox = centre ? x - ww ~/ 2 : x, oy = y - hh ~/ 2;
    for (var j = 0; j < ih * sy; j++) {
      for (var i = 0; i < iw * sx; i++) {
        if (!ink[(j ~/ sy) * iw + i ~/ sx]) continue;
        if (up) {
          set(ox + j, oy + (iw * sx - 1 - i), col);
        } else {
          set(ox + i, oy + j, col);
        }
      }
    }
  }

  /// [text] with a one-texel [edge] round it (a sticker-cut outline).
  void edged(
    PixelFont font,
    String text,
    int x,
    int y,
    int col,
    int edge, {
    int sx = 1,
    int sy = 1,
  }) {
    for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1), (1, 1)]) {
      print(font, text, x + dx, y + dy, edge, sx: sx, sy: sy);
    }
    print(font, text, x, y, col, sx: sx, sy: sy);
  }

  /// Stripes of [cols], each [thick] texels, laid along lines where
  /// y + [k] × x is the same, the first from [start].
  void bands(List<int> cols, double start, double k, int thick) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final d = y + k * x - start;
        if (d < 0) continue;
        final i = d ~/ thick;
        if (i < cols.length) set(x, y, cols[i]);
      }
    }
  }

  /// A chevron of [cols]: stripes bent down to a point at [px], their
  /// top line [top] there, rising [k] a texel either side.
  void chevron(List<int> cols, double px, double top, double k, int thick) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final d = y - (top - k * (x - px).abs());
        if (d < 0) continue;
        final i = d ~/ thick;
        if (i < cols.length) set(x, y, cols[i]);
      }
    }
  }

  /// Halftone dots of [col], [r] across, every [step] texels inside
  /// [inside].
  void halftone(int step, double r, int col, bool Function(int, int) inside) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (!inside(x, y)) continue;
        final row = y ~/ step;
        final dx = (x + (row.isOdd ? step ~/ 2 : 0)) % step - (step - 1) / 2;
        final dy = y % step - (step - 1) / 2;
        if (dx * dx + dy * dy <= r * r) set(x, y, col);
      }
    }
  }

  /// A pen line from ([x0], [y0]) to ([x1], [y1]).
  void line(double x0, double y0, double x1, double y1, int col) {
    final n = math.max((x1 - x0).abs(), (y1 - y0).abs()).ceil() * 2 + 1;
    for (var i = 0; i <= n; i++) {
      set(
        (x0 + (x1 - x0) * i / n).round(),
        (y0 + (y1 - y0) * i / n).round(),
        col,
      );
    }
  }

  /// A hand tick (a check mark) at ([x], [y]).
  void tick(int x, int y, int col) {
    line(x - 3.0, y - 1.0, x - 1.0, y + 2.0, col);
    line(x - 1.0, y + 2.0, x + 4.0, y - 5.0, col);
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
final _hand = buildHandwritingFont();

final _inks = <String, (List<bool>, int, int)>{};

/// [text]'s ink in [font], cropped to its dots: (ink, width, height).
(List<bool>, int, int) _inked(PixelFont font, String text) =>
    _inks['${identityHashCode(font)} $text'] ??= () {
      final buf = PixelBuffer(400, 40);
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
RoomTexture _grayPic(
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

// --------------------------------------------------------------- colours

const _cream = 0xFFF2E8CC, _white = 0xFFF6F2E8, _ink = 0xFF16141C;
const _red = 0xFFD8282E, _yellow = 0xFFFFD020, _orange = 0xFFF07A1C;
const _ballpoint = 0xFF1E2C78, _silver = 0xFFC4CAD2;

/// Black vinyl: the record's own colour (and its plain parts' tint).
const vinylBlack = 0xFF1C1A20;

// --------------------------------------------------------------- records

/// A 12 inch record's face: 302 mm across in [recTex] texels, laid flat
/// over the whole record (its label covers the middle).
const recTex = 160;

/// How far out each texel is from the middle, in texels.
double _rd(int x, int y, int n) {
  final c = (n - 1) / 2;
  return math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
}

double _ra(int x, int y, int n) {
  final c = (n - 1) / 2;
  return math.atan2(y - c, x - c);
}

/// The pressed rings over any pressing: the shiny lead-out by the label,
/// grooves of uneven density (some rings lighter), the smooth gaps
/// between tracks, the rounded rim; and the bow-tie of light a record
/// throws, broken by the grooves.
void _grooves(_Pic p) {
  const label = 26.5, leadOut = 31.0, rim = 77.6;
  const gaps = [41.0, 50.5, 58.0, 67.5];
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = _rd(x, y, p.w);
      if (d < label - 1) continue;
      final ring = d.floor();
      double v;
      final inGroove = d > leadOut && d < rim;
      if (d >= rim) {
        v = d > 79 ? -0.1 : 0.16;
      } else if (!inGroove) {
        v = 0.1;
      } else if (gaps.any((g) => (d - g).abs() < 0.75)) {
        v = 0.24;
      } else {
        v = _hash(ring, 3, 11) % 3 == 0 ? 0.1 : -0.04;
      }
      // The sheen: two opposite fans of light, strongest on the
      // grooves' lighter rings.
      final s = math.cos(2 * (_ra(x, y, p.w) - 0.7));
      if (s > 0.78) {
        final k = (s - 0.78) / 0.22;
        v += k * (inGroove ? (_hash(ring, 5, 13) % 2 == 0 ? 0.5 : 0.28) : 0.42);
      }
      p.shade(x, y, v);
    }
  }
}

/// Black vinyl.
void _blackDisc(_Pic p) => _grooves(p);

/// Marble: cream swirled with burnt orange and a little oxblood.
void _marble(_Pic p) {
  const vein = 0xFFD8642A, vein2 = 0xFFF0A060, oxblood = 0xFF8A2A2A;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final u = x / p.w, v = y / p.h;
      final f = math.sin(
        u * 9 + 2.6 * math.sin(v * 7 + 1.3) + 1.3 * math.sin((u + v) * 13),
      );
      final g = math.sin(v * 12 + 2.2 * math.sin(u * 8 + 0.4));
      if (f.abs() < 0.07) {
        p.set(x, y, vein);
      } else if (f.abs() < 0.17 && _hash(x, y, 2) % 3 != 0) {
        p.set(x, y, vein2);
      }
      if (g.abs() < 0.04 && f > 0.2) p.set(x, y, oxblood);
    }
  }
  _grooves(p);
}

/// Splatter: tangerine flecked with black, thrown out along the
/// radius as the press spun, and a few white flecks.
void _splatter(_Pic p) {
  final c = (p.w - 1) / 2;
  for (var i = 0; i < 90; i++) {
    final r = 28 + _hash(i, 1, 3) % 50;
    final a = (_hash(i, 2, 3) % 628) / 100;
    final size = 0.7 + (_hash(i, 3, 3) % 20) / 10;
    final col = i % 9 == 0 ? _white : _ink;
    final cx = c + math.cos(a) * r, cy = c + math.sin(a) * r;
    p.disc(cx, cy, size, col);
    // The streak outward.
    final len = size * (2 + _hash(i, 4, 3) % 4);
    for (var t = 0.0; t < len; t += 0.5) {
      final w = size * (1 - t / len) * 0.7;
      p.disc(
        cx + math.cos(a) * (size + t),
        cy + math.sin(a) * (size + t),
        w,
        col,
      );
    }
  }
  _grooves(p);
}

/// Half and half: teal and pink meeting in a swirl, a thin white seam.
void _halves(_Pic p) {
  const pink = 0xFFF06AA8;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = _rd(x, y, p.w), a = _ra(x, y, p.w);
      final s = math.sin(a + (d - 30) * 0.045);
      if (s.abs() < 0.035) {
        p.set(x, y, _white);
      } else if (s > 0) {
        p.set(x, y, pink);
      }
    }
  }
  _grooves(p);
}

/// Glitter: deep violet with fine flakes of silver, gold and pink.
void _glitter(_Pic p) {
  const flakes = [0xFFF4F0FF, 0xFFF0D070, 0xFFF0A0E0, 0xFF9CE8F0];
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final h = _hash(x, y, 9) % 100;
      if (h < 7) p.set(x, y, flakes[h % 4]);
    }
  }
  _grooves(p);
}

// ---------------------------------------------------------------- labels

/// A centre label: 100 mm (12 inch) or 90 mm (7 inch) across in
/// [labelTex] texels.
const labelTex = 96;

const _lc = 47.5;

/// The label's printed rim and its spindle hole ([big]: a 7 inch's
/// wide hole, a yellow three-armed adapter in it).
void _labelEdge(_Pic p, {bool big = false}) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = _rd(x, y, p.w);
      if (d > 45.2 && d < 46.8) p.shade(x, y, -0.3);
    }
  }
  if (!big) {
    p.disc(_lc, _lc, 3.6, 0xFF0E0C10);
    p.disc(_lc, _lc, 4.6, 0xFF0E0C10, ring: true);
    return;
  }
  // (Through the wide hole: the sleeve's paper.)
  p.disc(_lc, _lc, 20, 0xFFE4D8BC);
  const adapter = 0xFFF2C21E;
  p.fill(0, 0, 95, 95, (x, y) {
    final d = math.sqrt((x - _lc) * (x - _lc) + (y - _lc) * (y - _lc));
    return d > 15.5 && d < 20;
  }, adapter);
  for (var k = 0; k < 3; k++) {
    final a = k * 2 * math.pi / 3 - math.pi / 2;
    for (var r = 4.0; r < 16.5; r += 0.5) {
      p.disc(_lc + math.cos(a) * r, _lc + math.sin(a) * r, 1.6, adapter);
    }
  }
  p.disc(_lc, _lc, 4.6, adapter);
  p.disc(_lc, _lc, 2.2, 0xFF0E0C10);
}

/// KOMET: cream, a red cap with a yellow comet, the name in red.
void _labelKomet(_Pic p) {
  p.rect(0, 0, 95, 22, _red);
  p.disc(64, 13, 5, _yellow);
  p.disc(63, 12, 2, _white);
  for (final (dy, len) in const [(-3.0, 30.0), (0.0, 38.0), (3.0, 26.0)]) {
    p.line(59, 13 + dy, 59 - len, 13 + dy * 2.2, _yellow);
  }
  p.print(_arcade, 'KOMET', 48, 32, _red, sx: 1, sy: 2);
  p.print(_small, 'SIDE A', 48, 64, _ink);
  p.print(_small, '33', 48, 75, _red);
  p.rect(14, 56, 30, 56, _ink);
  p.rect(66, 56, 82, 56, _ink);
  _labelEdge(p);
}

/// HI-FI: black with silver rings, orange name.
void _labelHiFi(_Pic p) {
  for (final r in const [44.0, 41.0, 13.0]) {
    p.disc(_lc, _lc, r, _silver, ring: true);
  }
  p.print(_arcade, 'HI-FI', 48, 26, _orange, sx: 1, sy: 2);
  p.print(_small, 'LP 12', 48, 68, _silver);
  p.print(_small, 'A', 26, 48, _orange);
  _labelEdge(p);
}

/// LUNAR: violet, a crescent and stars.
void _labelLunar(_Pic p) {
  p.disc(22, 48, 9, 0xFFFFE07A);
  p.disc(26, 45, 8, 0xFF5A2CA0);
  for (final (x, y) in const [(70, 40), (78, 54), (66, 60), (30, 70)]) {
    p.rect(x - 2, y, x + 2, y, 0xFFFFE07A);
    p.rect(x, y - 2, x, y + 2, 0xFFFFE07A);
  }
  p.print(_arcade, 'LUNAR', 48, 24, _white, sx: 1, sy: 2);
  p.print(_small, 'SIDE B', 48, 76, 0xFFFFE07A);
  _labelEdge(p);
}

/// VOLT: yellow, a black bolt.
void _labelVolt(_Pic p) {
  p.print(_arcade, 'VOLT', 48, 22, _ink, sx: 2, sy: 2);
  p.poly(const [
    (20, 62),
    (52, 56),
    (48, 64),
    (78, 60),
    (44, 76),
    (48, 68),
    (18, 72),
  ], _ink);
  p.print(_small, 'A', 72, 46, _ink);
  _labelEdge(p);
}

/// A test pressing: white, written on in ballpoint, a stamped ring.
void _labelTest(_Pic p) {
  p.print(_hand, 'test', 46, 20, _ballpoint);
  p.print(_hand, 'press', 50, 32, _ballpoint);
  p.print(_hand, 'side A', 48, 68, _ballpoint);
  p.disc(76, 48, 7, 0xFFC8303A, ring: true);
  p.print(_small, '1', 76, 48, 0xFFC8303A);
  p.line(16, 80, 40, 82, _ballpoint);
  _labelEdge(p);
}

/// DUB CLUB: teal, black chevrons.
void _labelDub(_Pic p) {
  p.print(_arcade, 'DUB', 48, 22, _yellow, sx: 2, sy: 2);
  for (var k = 0; k < 3; k++) {
    final y = 62.0 + k * 7;
    for (var x = 10; x < 86; x++) {
      final yy = (y - (x - 48).abs() * 0.3).round();
      p.rect(x, yy, x, yy + 2, _ink);
    }
  }
  p.print(_small, 'CLUB', 48, 40, _white);
  _labelEdge(p);
}

/// 7 inch labels: KOMET orange, VOLT blue, a hand-written one.
void _sevenKomet(_Pic p) {
  p.print(_arcade, 'KOMET', 48, 18, _ink, sx: 1, sy: 2);
  p.print(_small, '45', 48, 78, _ink);
  p.print(_small, 'A', 20, 48, _ink);
  _labelEdge(p, big: true);
}

void _sevenVolt(_Pic p) {
  p.print(_arcade, 'VOLT', 48, 16, _white, sx: 2, sy: 2);
  p.print(_small, 'SIDE A', 48, 80, _yellow);
  _labelEdge(p, big: true);
}

void _sevenHand(_Pic p) {
  p.print(_hand, 'b side', 48, 16, _ballpoint);
  p.print(_hand, 'take 2', 48, 80, _ballpoint);
  _labelEdge(p, big: true);
}

// ---------------------------------------------------------------- covers

/// A 12 inch cover (314 mm) and a 7 inch sleeve (180 mm): [coverTex]
/// texels a side.
const coverTex = 128;

/// HEAT HAZE: sunset bands, a sun broken by heat shimmer, dark hills.
void _coverHeat(_Pic p) {
  const bands = [0xFFFFD84A, 0xFFFFA83A, 0xFFF8742A, 0xFFE8402E, 0xFFB8203C];
  for (var y = 0; y < 128; y++) {
    p.rect(0, y, 127, y, bands[math.min(4, y * 5 ~/ 100)]);
  }
  for (var y = 36; y < 100; y++) {
    final dy = y - 70.0;
    if (dy.abs() > 34) continue;
    final half = math.sqrt(34 * 34 - dy * dy);
    final shift = y > 74 ? (3 * math.sin(y * 0.8)).round() : 0;
    if (y > 74 && y % 4 == 0) continue;
    p.rect(
      (64 - half).round() + shift,
      y,
      (64 + half).round() + shift,
      y,
      0xFFFFF0A0,
    );
  }
  final hill = <(double, double)>[(0, 128)];
  for (var x = 0.0; x <= 128; x += 4) {
    hill.add((x, 98 + 6 * math.sin(x / 13) + 3 * math.sin(x / 5)));
  }
  hill.add((128, 128));
  p.poly(hill, 0xFF3A1446);
  p.edged(_arcade, 'HEAT', 64, 14, _white, _ink, sx: 2, sy: 2);
  p.edged(_arcade, 'HAZE', 64, 32, _white, _ink, sx: 2, sy: 2);
  p.print(_small, 'KOMET', 108, 120, 0xFFF0A060);
}

/// ROBOT FUNK: a robot's head on teal halftone.
void _coverRobot(_Pic p) {
  p.halftone(6, 1.4, 0xFF0E7C76, (x, y) => true);
  const steel = 0xFFC8CCD4, pink = 0xFFF0509A;
  p.line(64, 30, 64, 40, _ink);
  p.disc(64, 28, 4, pink);
  p.rect(30, 44, 98, 98, steel);
  p.frame(30, 44, 98, 98, _ink);
  p.rect(24, 60, 29, 80, 0xFF8A929C);
  p.rect(99, 60, 104, 80, 0xFF8A929C);
  for (final x in [48.0, 80.0]) {
    p.disc(x, 62, 8, _ink);
    p.disc(x, 62, 5, 0xFFF04A3A);
    p.disc(x - 2, 60, 1.5, _white);
  }
  p.rect(42, 80, 86, 90, _ink);
  for (var x = 45; x < 86; x += 5) {
    p.rect(x, 82, x + 2, 88, 0xFFFFD84A);
  }
  p.edged(_arcade, 'ROBOT', 64, 14, _white, _ink, sx: 2, sy: 2);
  p.edged(_arcade, 'FUNK', 64, 114, pink, _ink, sx: 2, sy: 2);
}

/// LUNAR: a big moon over navy, craters, half in shadow.
void _coverLunar(_Pic p) {
  for (var i = 0; i < 70; i++) {
    p.set(
      _hash(i, 1, 4) % 128,
      _hash(i, 2, 4) % 128,
      i % 5 == 0 ? 0xFFFFE07A : _white,
    );
  }
  const moon = 0xFFE8E4D0, crater = 0xFFC4BCA4;
  p.disc(64, 54, 38, moon);
  for (final (x, y, r) in const [
    (50.0, 40.0, 7.0),
    (74.0, 66.0, 9.0),
    (58.0, 72.0, 4.0),
    (80.0, 38.0, 5.0),
  ]) {
    p.disc(x, y, r, crater);
    p.disc(x + 1, y + 1, r - 1.5, moon);
  }
  p.halftone(4, 1.1, 0xFF8C8AA0, (x, y) {
    final d = math.sqrt((x - 64) * (x - 64) + (y - 54) * (y - 54));
    return d < 38 && x > 64 + (38 - d) * 0.2 + 10;
  });
  p.print(_arcade, 'LUNAR', 64, 112, _white, sx: 3, sy: 2);
}

/// DUB CLUB: a speaker stack on a checked floor.
void _coverDub(_Pic p) {
  for (var y = 84; y < 128; y++) {
    final z = 1 / ((y - 76) / 52);
    for (var x = 0; x < 128; x++) {
      final u = ((x - 64) * z / 14).floor(), v = (z * 3).floor();
      if ((u + v).isEven) p.set(x, y, _white);
    }
  }
  for (final x0 in [22, 66]) {
    p.rect(x0, 30, x0 + 39, 84, 0xFF2A2830);
    p.frame(x0, 30, x0 + 39, 84, 0xFF5A5866);
    p.disc(x0 + 19.5, 66, 13, 0xFF0E0C10);
    p.disc(x0 + 19.5, 66, 13, 0xFF6A6876, ring: true);
    p.disc(x0 + 19.5, 66, 4, 0xFF4A4856);
    p.disc(x0 + 19.5, 41, 6, 0xFF0E0C10);
    p.disc(x0 + 19.5, 41, 6, 0xFF6A6876, ring: true);
  }
  p.print(_arcade, 'DUB', 64, 14, _yellow, sx: 3, sy: 2);
  p.rect(40, 104, 88, 116, _red);
  p.print(_small, 'CLUB', 64, 110, _white);
}

/// A cover's back: the label's comet, a track list, the speed.
void _coverBack(_Pic p) {
  p.disc(16, 14, 4, _red);
  p.line(12, 14, 4, 10, _red);
  p.print(_small, 'KOMET', 40, 14, _ink);
  const tracks = [
    'A1 OPEN ROAD',
    'A2 NIGHT BUS',
    'A3 LOW TIDE',
    'B1 SLOW DRIVE',
    'B2 NEON RAIN',
    'B3 LAST CALL',
  ];
  for (final (i, t) in tracks.indexed) {
    p.print(_small, t, 12, 34 + i * 12, _ink, centre: false);
  }
  p.rect(10, 108, 117, 108, _ink);
  p.print(_small, 'STEREO 33', 40, 117, _ink);
}

/// 7 inch company sleeves (the hole is cut in the model, 84 mm across
/// in the middle: nothing printed there).
void _sevenSun(_Pic p) {
  for (var y = 0; y < 128; y++) {
    for (var x = 0; x < 128; x++) {
      final a = math.atan2(y - 63.5, x - 63.5);
      if (((a + math.pi) / (2 * math.pi) * 24).floor().isEven) {
        p.set(x, y, _red);
      }
    }
  }
  p.rect(0, 0, 127, 16, _white);
  p.print(_arcade, 'KOMET', 64, 8, _red);
  p.rect(0, 112, 127, 127, _white);
  p.print(_small, 'RECORDS', 64, 120, _red);
}

void _sevenStripes(_Pic p) {
  for (var y = 0; y < 128; y++) {
    for (var x = 0; x < 128; x++) {
      if (((x + y) ~/ 8).isOdd) p.set(x, y, _yellow);
    }
  }
  p.rect(0, 0, 127, 26, 0xFF2A9A4A);
  p.print(_arcade, 'VOLT', 64, 13, _ink, sx: 2, sy: 2);
  p.rect(0, 114, 127, 127, 0xFF2A9A4A);
  p.print(_small, '45 RPM', 64, 121, _ink);
}

void _sevenKraft(_Pic p) {
  p.print(_hand, 'the good one', 64, 14, _ballpoint);
  p.print(_hand, 'b side!', 98, 112, _ballpoint);
  p.line(70, 118, 120, 120, _ballpoint);
}

// ------------------------------------------------------------ grey parts

/// A turntable's top plate: [ttW] × [ttD] metres, brushed, with the
/// speed marks by its buttons and the pitch slider's slot.
const ttW = 0.46, ttD = 0.36;

/// The buttons on the plate: (x, z) of start, 33 and 45; the pitch
/// slot's x and its z from front to back.
const ttStart = (-0.2, 0.15), tt33 = (-0.155, 0.15), tt45 = (-0.12, 0.15);
const ttPitchX = 0.195, ttPitch = (0.03, 0.14);

void _ttTop(_Paint p) {
  p.grain('silver_chrome', 0.2);
  for (var y = 0; y < p.h; y++) {
    final v = (_hash(y, 1, 6) % 5 - 2) * 0.03;
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, v);
    }
  }
  int sx(double x) => ((x + ttW / 2) / ttW * p.w).round();
  int sy(double z) => ((z + ttD / 2) / ttD * p.h).round();
  // The marks behind the buttons, a line under them.
  p.print(_small, '33', sx(tt33.$1), sy(tt33.$2 - 0.022), -0.7);
  p.print(_small, '45', sx(tt45.$1), sy(tt45.$2 - 0.022), -0.7);
  p.box(
    sx(ttStart.$1) - 1,
    sy(ttStart.$2 - 0.02) - 1,
    sx(ttStart.$1) + 1,
    sy(ttStart.$2 - 0.02) + 1,
    -0.7,
  );
  // The pitch slot and its scale.
  final x = sx(ttPitchX);
  p.box(x - 1, sy(ttPitch.$1), x + 1, sy(ttPitch.$2), -0.8);
  for (var z = ttPitch.$1; z <= ttPitch.$2 + 1e-9; z += 0.0275) {
    p.box(x + 4, sy(z), x + 6, sy(z), -0.6);
  }
  p.box(
    x + 3,
    sy((ttPitch.$1 + ttPitch.$2) / 2),
    x + 8,
    sy((ttPitch.$1 + ttPitch.$2) / 2),
    -0.8,
  );
}

/// A platter's rim: rows of strobe dots.
void _strobe(_Paint p) {
  p.grain('silver_chrome', 0.3);
  for (final (row, n) in const [(1, 32), (4, 40)]) {
    for (var k = 0; k < n; k++) {
      final x = (k * p.w / n).round();
      p.box(x, row, x + 1, row + 1, -0.7);
    }
  }
  p.box(0, 7, p.w - 1, 7, -0.3);
}

/// Card: board grain.
void _card(_Paint p) => p.grain('board', 0.35);

/// A paper inner sleeve: paper grain, a soft crease.
void _innerPaper(_Paint p) {
  p.grain('paper', 0.1);
  for (var y = 0; y < p.h; y++) {
    final x = (p.w * 0.7 + y * 0.12).round();
    p.add(x, y, -0.12);
    p.add(x + 1, y, 0.06);
  }
}

// --------------------------------------------------------------- textures

RoomTexture _c(
  String id,
  int w,
  int h,
  int bg,
  void Function(_Pic p) paint, {
  String photo = 'paper',
  double k = 0.06,
}) => _col(id, w, h, bg, photo, k, paint);

RoomTexture _g(String id, int w, int h, int base, void Function(_Paint p) f) =>
    _grayPic(id, w, h, _grey(base), f);

/// The record faces' pictures: black, then the more looks (marble,
/// splatter, half and half, glitter).
const vinylFaces = [
  'vr_black',
  'vr_marble',
  'vr_splatter',
  'vr_halves',
  'vr_glitter',
];

/// The vinyl records' and turntables' pictures, by id.
final vinylTextures = <String, RoomTexture>{
  for (final t in [
    _c('vr_black', recTex, recTex, vinylBlack, _blackDisc, photo: 'acrylic'),
    _c('vr_marble', recTex, recTex, 0xFFF2E2C8, _marble, photo: 'acrylic'),
    _c('vr_splatter', recTex, recTex, _orange, _splatter, photo: 'acrylic'),
    _c('vr_halves', recTex, recTex, 0xFF18A8A0, _halves, photo: 'acrylic'),
    _c('vr_glitter', recTex, recTex, 0xFF2A1C5C, _glitter, photo: 'acrylic'),
    _c('vr_labelKomet', labelTex, labelTex, _cream, _labelKomet),
    _c('vr_labelHiFi', labelTex, labelTex, 0xFF1E1C22, _labelHiFi),
    _c('vr_labelLunar', labelTex, labelTex, 0xFF5A2CA0, _labelLunar),
    _c('vr_labelVolt', labelTex, labelTex, _yellow, _labelVolt),
    _c('vr_labelTest', labelTex, labelTex, _white, _labelTest),
    _c('vr_labelDub', labelTex, labelTex, 0xFF18A8A0, _labelDub),
    _c('vr_7labelKomet', labelTex, labelTex, _orange, _sevenKomet),
    _c('vr_7labelVolt', labelTex, labelTex, 0xFF2A62E0, _sevenVolt),
    _c('vr_7labelHand', labelTex, labelTex, _cream, _sevenHand),
    _c('vr_coverHeat', coverTex, coverTex, 0xFFFFD84A, _coverHeat),
    _c('vr_coverRobot', coverTex, coverTex, 0xFF18A8A0, _coverRobot),
    _c('vr_coverLunar', coverTex, coverTex, 0xFF141C48, _coverLunar),
    _c('vr_coverDub', coverTex, coverTex, _ink, _coverDub),
    _c('vr_coverBack', coverTex, coverTex, _cream, _coverBack),
    _c('vr_7sun', coverTex, coverTex, _white, _sevenSun, photo: 'board'),
    _c(
      'vr_7stripes',
      coverTex,
      coverTex,
      0xFF2A9A4A,
      _sevenStripes,
      photo: 'board',
    ),
    _c(
      'vr_7kraft',
      coverTex,
      coverTex,
      0xFFC8A070,
      _sevenKraft,
      photo: 'board',
      k: 0.14,
    ),
    _g('vr_ttTop', 128, 100, 0xC8, _ttTop),
    _g('vr_strobe', 128, 8, 0xC8, _strobe),
    _g('vr_card', 32, 32, 0xC8, _card),
    _g('vr_inner', 64, 64, 0xE0, _innerPaper),
  ])
    t.id: t,
};
