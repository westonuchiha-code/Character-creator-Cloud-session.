/// The tapes' and CDs' pictures ([tapeTextures], spread into
/// roomTextures): audio cassette labels, shells and windows, the insert
/// card of a cassette box, VHS labels and shells, a VHS slip case's
/// print, CD prints and their data side, jewel case covers, spines,
/// booklets and trays, a CD wallet's cover, zip, pages and page edges.
///
/// Our own made-up makes and records only: ORBITA (audio tape), VIDEON
/// (video tape), and three albums: NEON DRIFT (a sunset over a grid),
/// LAVA CLUB (a rave flyer of lava blobs) and PIXEL MOTEL (a roadside
/// sign over halftone dots). Hand-written labels use font_kit's
/// Handwriting font, print its Arcade and Small fonts; no real brand,
/// no copied print, no format logo.
///
/// Labels, cards, covers and prints are colour pictures over the grain
/// of the owner's photo tiles (paper, board, acrylic): a colourway turns
/// their main colour (the commonest), the rest kept in step. Shells,
/// trays, pages and covers are grey pictures over the plastic, paper and
/// nylon tiles: the part's colour tints them.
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

const _paperCream = 0xFFF2E8CC, _card = 0xFFF4F0E2;
const _ballpoint = 0xFF1E2C78, _lineBlue = 0xFF8CB4DC, _red = 0xFFD8282E;
const _navy = 0xFF182868, _indigo = 0xFF241A5C, _white = 0xFFF6F2E8;
const _yellow = 0xFFFFD020, _ink = 0xFF16141C;

/// The '80s-'90s tape bands: warm to cool.
const _rainbow = [0xFFE8282E, 0xFFF8742A, 0xFFFFC828, 0xFF3CB44A, 0xFF2A8CE0];

/// The video tape's bands: sunset only.
const _sunset = [0xFFFFC828, 0xFFFF8A1C, 0xFFF0384A, 0xFFC0287C, 0xFF7A2CA8];

// ------------------------------------------------------- audio cassette

/// A cassette's label: 92 × 43 mm, two texels a millimetre; the window
/// hole (cut in the model) is texels 34..150 across, 34..66 down.
const casLabelW = 184, casLabelH = 86;

/// The label written on by hand: cream paper, a red band with the make,
/// ruled lines, the title in ballpoint, a big A in a ring, a tick in the
/// noise-reduction box.
void _casLabelHand(_Pic p) {
  p.rect(0, 0, 183, 11, _red);
  p.rect(0, 12, 183, 12, _yellow);
  p.print(_arcade, 'ORBITA', 8, 6, _white, centre: false);
  p.print(_small, 'C-90', 168, 6, _white);
  for (final y in [31, 77, 84]) {
    p.rect(3, y, 180, y, _lineBlue);
  }
  for (final y in [44, 54, 64]) {
    p.rect(152, y, 180, y, _lineBlue);
  }
  p.print(_hand, "Beach tape '94", 92, 23, _ballpoint);
  p.print(_hand, 'road trip', 92, 72, _ballpoint);
  // The A side's ring.
  p.disc(17.5, 50.5, 11, _red, ring: true);
  p.disc(17.5, 50.5, 10, _red, ring: true);
  p.print(_arcade, 'A', 18, 51, _red, sx: 2, sy: 2);
  // The noise-reduction box, ticked.
  p.print(_small, 'NR', 160, 39, _red);
  p.frame(170, 35, 177, 42, _red);
  p.tick(174, 40, _ballpoint);
  p.print(_small, '90', 166, 58, _red);
}

/// The printed label: navy, rainbow bands rising to the right, the make
/// big, "C-90" in yellow, a white write-on strip with a title.
void _casLabelBands(_Pic p) {
  p.bands(_rainbow.reversed.toList(), 112, 0.45, 5);
  p.print(_arcade, 'ORBITA', 8, 8, _white, sx: 2, sy: 2, centre: false);
  p.print(_arcade, 'C-90', 160, 10, _yellow, sx: 1, sy: 2);
  p.print(_small, 'HI-FI', 118, 10, _white);
  p.rect(6, 21, 120, 31, _white);
  p.print(_hand, 'late night', 60, 26, _ballpoint);
  p.disc(17.5, 50.5, 11, _yellow, ring: true);
  p.print(_arcade, 'A', 18, 51, _yellow, sx: 2, sy: 2);
  p.print(_small, '90 MIN', 30, 79, _white, centre: false);
}

/// The window (58 × 16 mm, two texels a millimetre): the tape wound on
/// its reels behind smoke plastic, the white hubs with their teeth, a
/// glint across.
void _casWindow(_Pic p) {
  const hubL = 15.4, hubR = 100.6, cy = 16.0;
  p.disc(hubL, cy, 38, 0xFF4A2C20);
  p.disc(hubR, cy, 24, 0xFF4A2C20);
  for (final (cx, r) in [(hubL, 38.0), (hubR, 24.0)]) {
    for (var k = 16.0; k < r; k += 5) {
      p.disc(cx, cy, k, 0xFF5C3A2A, ring: true);
    }
    p.disc(cx, cy, r, 0xFF6A4632, ring: true);
  }
  for (final cx in [hubL, hubR]) {
    p.disc(cx, cy, 12.5, 0xFFE8E2D4);
    p.disc(cx, cy, 7.5, 0xFF2A2630);
    for (var k = 0; k < 6; k++) {
      final a = math.pi / 3 * k;
      p.disc(cx + math.cos(a) * 6.5, cy + math.sin(a) * 6.5, 1.4, 0xFFE8E2D4);
    }
  }
  // The guide strip's ridges, then the glint.
  for (var x = 0; x < p.w; x++) {
    for (var y = 0; y < p.h; y++) {
      final d = x - y * 0.6 - 64;
      if (d >= 0 && d < 5) p.shade(x, y, 0.3);
      if (d >= 7 && d < 8) p.shade(x, y, 0.2);
    }
  }
  p.frame(0, 0, p.w - 1, p.h - 1, 0xFF201C24);
}

/// A cassette's shell from above (100 × 64 mm, a texel a millimetre):
/// moulded edge, five screws, the head end's raised trapezoid with its
/// two guide holes.
void _casTop(_Paint p) {
  p.grain('plastic', 0.25);
  for (var x = 0; x < 100; x++) {
    p.add(x, 0, 0.2);
    p.add(x, 63, -0.25);
  }
  for (var y = 0; y < 64; y++) {
    p.add(0, y, 0.15);
    p.add(99, y, -0.2);
  }
  // The trapezoid: a light top edge, dark sides.
  for (var x = 21; x <= 79; x++) {
    p.add(x, 49, 0.3);
  }
  for (var y = 49; y < 64; y++) {
    final t = (y - 49) / 15;
    p.add((21 - 7 * t).round(), y, -0.3);
    p.add((79 + 7 * t).round(), y, 0.25);
  }
  for (final x in [32, 68]) {
    p.box(x - 1, 55, x + 1, 58, -0.7);
  }
  for (final (x, y) in const [(4.5, 4.5), (95.5, 4.5), (4.5, 59.5)]) {
    p.screw(x, y, 1.8);
  }
  p.screw(95.5, 59.5, 1.8);
  p.screw(50, 58.5, 1.8);
}

/// The head end (100 × 10 mm, a texel a millimetre): the openings for
/// the head, the pinch rollers and the guides.
void _casHead(_Paint p) {
  p.grain('plastic', 0.2);
  for (var x = 0; x < 100; x++) {
    p.add(x, 0, 0.2);
    p.add(x, 9, -0.2);
  }
  for (final (x0, x1) in const [(43, 56), (22, 30), (70, 78), (11, 14)]) {
    p.box(x0, 3, x1, 8, -0.75);
    p.box(x0, 3, x1, 3, -0.45);
  }
  p.box(86, 3, 89, 8, -0.75);
  // The tape across the openings.
  for (var x = 10; x < 90; x++) {
    p.add(x, 6, -0.12);
  }
}

/// A plastic edge: the moulds' parting line along the middle.
void _edge(_Paint p) {
  p.grain('plastic', 0.2);
  for (var x = 0; x < p.w; x++) {
    p.add(x, p.h ~/ 2, -0.2);
    p.add(x, 0, 0.18);
  }
}

// ------------------------------------------------- hand-painted labels

/// A brush stroke along [pts] about [w] texels wide (its width wobbling
/// as a hand's does), seeded by [seed].
void _stroke(_Pic p, List<(double, double)> pts, double w, int col, int seed) {
  for (var i = 0; i + 1 < pts.length; i++) {
    final (x0, y0) = pts[i];
    final (x1, y1) = pts[i + 1];
    final n = math.max((x1 - x0).abs(), (y1 - y0).abs()).ceil() + 1;
    for (var k = 0; k <= n; k++) {
      final t = k / n;
      final r = w / 2 * (0.8 + 0.4 * (_hash(i * 31 + k, seed, 5) % 100) / 100);
      p.disc(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, col);
    }
  }
}

/// A painted blob: a disc of [r] whose edge wobbles.
void _blob(_Pic p, double cx, double cy, double r, int col, int seed) {
  final n = r.ceil() + 3;
  final a0 = (_hash(seed, 1, 9) % 628) / 100;
  p.fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
    final dx = x - cx, dy = y - cy;
    final a = math.atan2(dy, dx);
    final edge = r * (1 + 0.08 * math.sin(3 * a + a0) + 0.05 * math.sin(5 * a));
    return dx * dx + dy * dy <= edge * edge;
  }, col);
}

/// Brush marks: each texel a little lighter or darker along the stroke
/// direction (paint laid on thick), [k] strong.
void _brushed(_Pic p, double k, int seed) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final v = _hash(x ~/ 3, y, seed) % 5;
      if (v == 0) p.shade(x, y, k);
      if (v == 1) p.shade(x, y, -k);
    }
  }
}

/// A painted zigzag from [x0] to [x1] around [y], [amp] high, a tooth
/// every [step] texels.
void _zigzag(
  _Pic p,
  double x0,
  double x1,
  double y,
  double amp,
  double step,
  double w,
  int col,
  int seed,
) {
  final pts = <(double, double)>[];
  var i = 0;
  for (var x = x0; x <= x1 + 0.01; x += step / 2) {
    pts.add((x, y + (i.isEven ? -amp : amp)));
    i++;
  }
  _stroke(p, pts, w, col, seed);
}

/// A squiggle: a short wave from ([x], [y]), [len] long, turned [a].
void _squiggle(
  _Pic p,
  double x,
  double y,
  double len,
  double a,
  int col,
  int seed,
) {
  final pts = <(double, double)>[];
  for (var k = 0; k <= 8; k++) {
    final s = len * k / 8, off = 2.2 * math.sin(k * math.pi / 2);
    pts.add((
      x + math.cos(a) * s - math.sin(a) * off,
      y + math.sin(a) * s + math.cos(a) * off,
    ));
  }
  _stroke(p, pts, 2.2, col, seed);
}

const _pCream = 0xFFF4ECD8, _pPink = 0xFFF27AA8, _pTeal = 0xFF22B8A8;
const _pYellow = 0xFFFFCE3A, _pBlack = 0xFF1C1A22, _pNavy = 0xFF1E2A5C;
const _pCoral = 0xFFF2664A, _pLilac = 0xFFB49CF0, _pSky = 0xFF6CC4F0;
const _pRust = 0xFFC4502A, _pWhite = 0xFFFAF6EE;

/// Memphis confetti: cream paint, squiggles, zigzags, dots and little
/// triangles in pink, teal, yellow and black, a black zigzag along the
/// bottom.
void _casPaintMemphis(_Pic p) {
  const cols = [_pPink, _pTeal, _pYellow, _pBlack, _pLilac];
  for (var i = 0; i < 64; i++) {
    final x = 6.0 + _hash(i, 1, 41) % 172, y = 5.0 + _hash(i, 2, 41) % 76;
    final col = cols[_hash(i, 3, 41) % cols.length];
    final a = (_hash(i, 4, 41) % 628) / 100;
    switch (_hash(i, 5, 41) % 4) {
      case 0:
        _squiggle(p, x, y, 16, a, col, i);
      case 1:
        _blob(p, x, y, 3.2, col, i);
      case 2:
        p.poly([
          (x + math.cos(a) * 6.5, y + math.sin(a) * 6.5),
          (x + math.cos(a + 2.1) * 6.5, y + math.sin(a + 2.1) * 6.5),
          (x + math.cos(a + 4.2) * 6.5, y + math.sin(a + 4.2) * 6.5),
        ], col);
      default:
        _stroke(
          p,
          [(x, y), (x + math.cos(a) * 11, y + math.sin(a) * 11)],
          3,
          col,
          i,
        );
    }
  }
  _zigzag(p, 4, 180, 80, 3, 10, 2.6, _pBlack, 7);
  _brushed(p, 0.05, 3);
}

/// Bold flowers: navy paint, five big flowers in pink and white with
/// dark middles, white dots between.
void _casPaintFlowers(_Pic p) {
  for (var i = 0; i < 70; i++) {
    _blob(
      p,
      3.0 + _hash(i, 1, 52) % 180,
      3.0 + _hash(i, 2, 52) % 82,
      1.1,
      _pWhite,
      i,
    );
  }
  const flowers = [
    (18.0, 20.0, 16.0, _pPink),
    (166.0, 22.0, 15.0, _pWhite),
    (92.0, 14.0, 12.0, _pLilac),
    (22.0, 74.0, 13.0, _pWhite),
    (162.0, 74.0, 14.0, _pPink),
    (92.0, 80.0, 10.0, _pYellow),
  ];
  for (final (i, (cx, cy, r, col)) in flowers.indexed) {
    for (var k = 0; k < 5; k++) {
      final a = 2 * math.pi * k / 5 + i;
      _blob(
        p,
        cx + math.cos(a) * r * 0.55,
        cy + math.sin(a) * r * 0.55,
        r * 0.48,
        col,
        i * 7 + k,
      );
    }
    _blob(p, cx, cy, r * 0.28, _pBlack, i);
    _blob(p, cx - r * 0.06, cy - r * 0.08, r * 0.1, _pYellow, i + 3);
  }
  _brushed(p, 0.05, 4);
}

/// Stripes: bold upright bands (rust, coral, pink, cream, sky, teal),
/// a black-and-white zigzag band across the bottom.
void _casPaintStripes(_Pic p) {
  const bands = [_pRust, _pCoral, _pPink, _pCream, _pSky, _pTeal, _pYellow];
  for (var x = 0; x < p.w; x++) {
    // (A hand's stripes: each edge wanders a little down the label.)
    for (var y = 0; y < 70; y++) {
      final wob = math.sin(y * 0.21 + x * 0.05) * 1.2;
      final i = ((x + wob) / 26.3).floor().clamp(0, bands.length - 1);
      p.set(x, y, bands[i]);
    }
  }
  p.rect(0, 70, p.w - 1, p.h - 1, _pBlack);
  _zigzag(p, 2, 182, 77.5, 3.5, 12, 2.6, _pWhite, 5);
  _brushed(p, 0.06, 5);
}

/// A cartoon face: the reels are its eyes (the window between the
/// cheeks), brows over them, pink cheeks, a wide grin below, a lilac
/// fringe of hair along the top.
void _casPaintFace(_Pic p) {
  _brushed(p, 0.05, 6);
  // The fringe: rounded locks hanging from the top.
  p.rect(0, 0, p.w - 1, 9, _pLilac);
  for (var i = 0; i < 12; i++) {
    _blob(p, 8.0 + i * 15.5, 10, 8.5, _pLilac, i);
  }
  // Brows over the eyes (the reels at 49 and 135, 50 down).
  _stroke(p, [(36, 28), (48, 24), (62, 27)], 3.4, _pBlack, 1);
  _stroke(p, [(122, 27), (136, 24), (148, 28)], 3.4, _pBlack, 2);
  // Cheeks either side of the window.
  _blob(p, 18, 54, 8, _pPink, 3);
  _blob(p, 166, 54, 8, _pPink, 4);
  // The grin under the window: a red mouth, a white tooth row.
  final mouth = <(double, double)>[
    for (var k = 0; k <= 12; k++)
      (62.0 + k * 5, 70 + math.sin(k / 12 * math.pi) * 10),
  ];
  for (var k = 0; k <= 12; k++) {
    final (x, y) = mouth[k];
    _stroke(p, [(x, 70), (x, y)], 4.6, _pCoral, k);
  }
  _stroke(p, [(64, 71.5), (120, 71.5)], 2.4, _pWhite, 8);
  _stroke(p, mouth, 2.2, _pBlack, 9);
  _stroke(p, [(60, 70), (124, 70)], 2.2, _pBlack, 10);
}

// ------------------------------------------------------- cassette box

/// A cassette box's insert card, two texels every 1.7 mm: its front
/// (107 × 64 mm) over its spine (107 × 13 mm).
const jcardW = 128, jcardH = 92, jcardFrontH = 76;

/// The printed card: navy, rainbow bands, the make, its length.
void _jcardPrinted(_Pic p) {
  for (var y = 0; y < jcardFrontH; y++) {
    for (var x = 0; x < 128; x++) {
      final d = y + 0.5 * x - 82;
      if (d >= 0 && d < 25) p.set(x, y, _rainbow[d ~/ 5]);
    }
  }
  p.print(_arcade, 'ORBITA', 8, 12, _white, sx: 2, sy: 2, centre: false);
  p.print(_arcade, 'C-90', 8, 36, _yellow, sx: 2, sy: 3, centre: false);
  p.print(_small, 'HI-FI', 8, 54, _white, centre: false);
  p.print(_small, '90 MIN', 8, 63, _white, centre: false);
  // The spine.
  p.rect(0, jcardFrontH, 127, jcardH - 1, _navy);
  p.print(_arcade, 'ORBITA', 6, jcardFrontH + 8, _white, centre: false);
  p.print(_small, 'C-90', 72, jcardFrontH + 8, _yellow);
  for (var i = 0; i < 5; i++) {
    p.rect(98 + i * 5, jcardFrontH + 2, 101 + i * 5, jcardH - 3, _rainbow[i]);
  }
}

/// The card written on: white, a red rule, ruled blue lines, a track
/// list in ballpoint, a doodled star.
void _jcardHand(_Pic p) {
  p.rect(0, 0, 127, 1, _red);
  p.rect(0, 16, 127, 16, _red);
  for (var y = 28; y < jcardFrontH; y += 12) {
    p.rect(2, y, 125, y, _lineBlue);
  }
  p.print(_hand, 'Road trip', 46, 9, _ballpoint);
  const tracks = ['1 Night bus', '2 Tape loop', '3 Rain on tin', '4 Slow lane'];
  for (final (i, t) in tracks.indexed) {
    p.print(_hand, t, 6, 22 + 12 * i, _ballpoint, centre: false);
  }
  // A doodled star in the corner.
  final pts = <(double, double)>[];
  for (var k = 0; k < 10; k++) {
    final a = -math.pi / 2 + math.pi / 5 * k;
    final r = k.isEven ? 9.0 : 4.0;
    pts.add((110 + math.cos(a) * r, 8 + math.sin(a) * r));
  }
  for (var k = 0; k < 10; k++) {
    final (x0, y0) = pts[k];
    final (x1, y1) = pts[(k + 1) % 10];
    p.line(x0, y0, x1, y1, _ballpoint);
  }
  // The spine.
  p.rect(0, jcardFrontH, 127, jcardFrontH, _red);
  p.print(_hand, "Road trip '94", 50, jcardFrontH + 8, _ballpoint);
  p.print(_small, 'A+B', 116, jcardFrontH + 8, _red);
}

// ------------------------------------------------------------- VHS tape

/// A VHS tape's face label (80 × 55 mm) and spine label (150 × 17 mm),
/// 1.6 texels a millimetre.
const vhsLabelW = 128, vhsLabelH = 88, vhsSpineW = 240, vhsSpineH = 27;

/// The write-on face label: white, a red band with the make, time
/// boxes with SP ticked, ruled lines with what was taped.
void _vhsLabelHand(_Pic p) {
  p.rect(0, 0, 127, 13, _red);
  p.print(_arcade, 'VIDEON', 6, 7, _white, centre: false);
  p.print(_small, 'T-120', 110, 7, _white);
  for (final (i, m) in ['SP', 'LP', 'EP'].indexed) {
    final x = 10 + i * 40;
    p.frame(x, 19, x + 8, 27, _red);
    p.print(_small, m, x + 18, 23, _red);
  }
  p.tick(14, 24, _ballpoint);
  for (var y = 44; y < 88; y += 13) {
    p.rect(4, y, 123, y, _lineBlue);
  }
  p.print(_hand, 'Cartoons', 8, 38, _ballpoint, centre: false);
  p.print(_hand, 'Sat. TV', 8, 51, _ballpoint, centre: false);
  p.print(_hand, '+ the late film', 8, 64, _ballpoint, centre: false);
  p.print(_hand, 'DO NOT TAPE OVER', 64, 78, _red);
}

/// The printed face label: indigo, sunset bands bent in a chevron, the
/// make and the tape's length.
void _vhsLabelBands(_Pic p) {
  p.chevron(_sunset, 64, 62, 0.55, 4);
  p.print(_arcade, 'VIDEON', 64, 14, _white, sx: 2, sy: 2);
  p.print(_arcade, 'T-120', 64, 32, _yellow, sx: 1, sy: 2);
  p.print(_small, 'ULTRA COLOR', 64, 80, _white);
}

void _vhsSpineHand(_Pic p) {
  p.rect(0, 0, 30, 26, _red);
  p.print(_small, 'T-120', 15, 13, _white);
  p.rect(34, 21, 186, 21, _lineBlue);
  p.print(_hand, 'Cartoons + film', 110, 13, _ballpoint);
  for (final (i, m) in ['SP', 'LP', 'EP'].indexed) {
    final x = 192 + i * 16;
    p.print(_small, m, x + 4, 7, _red);
    p.frame(x, 13, x + 7, 20, _red);
  }
  p.tick(196, 18, _ballpoint);
}

void _vhsSpineBands(_Pic p) {
  for (var i = 0; i < 5; i++) {
    p.rect(150 + i * 8, 0, 155 + i * 8, 26, _sunset[i]);
  }
  p.print(_arcade, 'VIDEON', 10, 13, _white, sx: 1, sy: 2, centre: false);
  p.print(_arcade, 'T-120', 120, 13, _yellow);
  p.print(_small, 'HQ', 220, 13, _white);
}

/// A VHS shell from above (187 × 102 mm, 0.68 texels a millimetre):
/// the two reel windows, ribs along the spine end, five screws.
void _vhsTop(_Paint p) {
  p.grain('plastic', 0.22);
  for (final (x0, x1) in const [(9, 35), (92, 118)]) {
    p.box(x0, 12, x1, 40, -0.6);
    p.box(x0, 12, x1, 12, -0.85);
    p.box(x0, 40, x1, 40, 0.25);
    final cx = (x0 + x1) / 2, cy = 26.0;
    for (var y = 13; y < 40; y++) {
      for (var x = x0 + 1; x < x1; x++) {
        final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
        if (d < 4) {
          p.put(x, y, d < 2 ? -0.7 : 0.2);
        } else if (d < 11) {
          p.put(x, y, -0.35 + 0.08 * ((d * 2).floor() % 2));
        }
      }
    }
  }
  for (var x = 4; x < 124; x += 3) {
    p.box(x, 62, x, 67, -0.25, add: true);
  }
  for (final (x, y) in const [(3.5, 3.5), (124.5, 3.5), (3.5, 58.5)]) {
    p.screw(x, y, 1.6);
  }
  p.screw(124.5, 58.5, 1.6);
  p.screw(64, 5, 1.6);
  for (var x = 0; x < 128; x++) {
    p.add(x, 0, 0.2);
    p.add(x, 69, -0.2);
  }
}

/// The flap end (187 × 25 mm): the flap's hinge line and its lip.
void _vhsFlap(_Paint p) {
  p.grain('plastic', 0.22);
  for (var x = 0; x < p.w; x++) {
    p.add(x, 3, -0.45);
    p.add(x, 4, 0.2);
    p.add(x, p.h - 2, -0.3);
  }
  for (final x in [2, p.w - 3]) {
    p.box(x, 5, x, p.h - 3, -0.4, add: true);
  }
}

/// A VHS end: grip ribs.
void _vhsEnd(_Paint p) {
  p.grain('plastic', 0.22);
  for (var x = 6; x < p.w - 6; x += 3) {
    p.box(x, 4, x, p.h - 5, -0.3, add: true);
  }
  for (var x = 0; x < p.w; x++) {
    p.add(x, p.h ~/ 2, -0.15);
  }
}

// ----------------------------------------------------- the slip case

/// A slip case's net, a texel a millimetre: the front (192 × 106), the
/// spine (192 × 29), the back spine, the closed end (106 × 29).
const sleeveW = 192, sleeveH = 193;

/// Where each face of the slip case's net is: (x, y, w, h) in texels.
const sleeveFaces = <String, (int, int, int, int)>{
  'front': (0, 0, 192, 106),
  'spine': (0, 106, 192, 29),
  'back': (0, 135, 192, 29),
  'end': (0, 164, 106, 29),
};

/// The '90s print: indigo, sunset bands in a chevron, the make big, the
/// tape's length, a recording time table.
void _sleeveChevron(_Pic p) {
  p.fill(0, 0, 191, 105, (x, y) => true, _indigo);
  for (var y = 0; y < 106; y++) {
    for (var x = 0; x < 192; x++) {
      final d = y - (100 - 0.3 * (x - 132).abs());
      if (d >= 0 && d < 25) p.set(x, y, _sunset[d ~/ 5]);
    }
  }
  p.print(_arcade, 'VIDEON', 10, 16, _white, sx: 2, sy: 3, centre: false);
  p.print(_arcade, 'T-120', 10, 38, _yellow, sx: 2, sy: 2, centre: false);
  p.print(_small, 'VIDEO CASSETTE', 10, 52, _white, centre: false);
  p.print(_small, 'ULTRA COLOR', 140, 42, _white, centre: false);
  p.frame(140, 6, 186, 34, _white);
  for (final (i, (m, t)) in [
    ('SP', '2 H'),
    ('LP', '4 H'),
    ('EP', '6 H'),
  ].indexed) {
    p.print(_small, m, 144, 11 + 8 * i, _white, centre: false);
    p.print(_small, t, 166, 11 + 8 * i, _yellow, centre: false);
  }
  // The spines and the end.
  for (final f in ['spine', 'back']) {
    final (fx, fy, fw, fh) = sleeveFaces[f]!;
    p.rect(fx, fy, fx + fw - 1, fy + fh - 1, _indigo);
    p.print(_arcade, 'VIDEON', fx + 8, fy + 14, _white, sy: 2, centre: false);
    p.print(_arcade, 'T-120', fx + 90, fy + 14, _yellow, sy: 2, centre: false);
    for (var i = 0; i < 5; i++) {
      p.rect(
        fx + 150 + i * 7,
        fy + 2,
        fx + 154 + i * 7,
        fy + fh - 3,
        _sunset[i],
      );
    }
  }
  final (ex, ey, ew, eh) = sleeveFaces['end']!;
  p.rect(ex, ey, ex + ew - 1, ey + eh - 1, _indigo);
  for (var i = 0; i < 5; i++) {
    p.rect(ex, ey + 4 + i * 4, ex + ew - 1, ey + 6 + i * 4, _sunset[i]);
  }
  p.print(_small, 'VIDEON T-120', ex + ew ~/ 2, ey + 25, _white);
}

/// The other print: warm yellow, a black slab, red squares, a teal
/// zigzag (a '90s memphis look), the make in black.
void _sleeveMemphis(_Pic p) {
  const yel = 0xFFF2C21E, teal = 0xFF14A0A0, pink = 0xFFF0509A;
  p.fill(0, 0, 191, 192, (x, y) => true, yel);
  p.poly(const [(120, 0), (192, 0), (192, 106), (84, 106)], _ink);
  for (final (x, y) in const [(100, 18), (150, 60), (60, 84)]) {
    p.rect(x, y, x + 11, y + 11, _red);
  }
  for (var x = 0; x < 110; x++) {
    final y = 64 + ((x ~/ 8).isEven ? x % 8 : 8 - x % 8);
    p.rect(x, y, x, y + 2, teal);
  }
  for (var k = 0; k < 7; k++) {
    p.disc(150.0 + (k % 3) * 12, 18.0 + (k ~/ 3) * 12, 2.5, pink);
  }
  p.print(_arcade, 'VIDEON', 10, 16, _ink, sx: 2, sy: 3, centre: false);
  p.print(_arcade, 'T-120', 10, 40, _red, sx: 2, sy: 2, centre: false);
  p.print(_small, 'HQ', 160, 96, yel);
  p.print(_small, 'VIDEO CASSETTE', 10, 98, _ink, centre: false);
  for (final f in ['spine', 'back']) {
    final (fx, fy, fw, fh) = sleeveFaces[f]!;
    p.rect(fx + 140, fy, fx + fw - 1, fy + fh - 1, _ink);
    p.rect(fx + 120, fy + 9, fx + 130, fy + 19, _red);
    p.print(_arcade, 'VIDEON', fx + 8, fy + 14, _ink, sy: 2, centre: false);
    p.print(_arcade, 'T-120', fx + 166, fy + 14, yel);
  }
  final (ex, ey, ew, eh) = sleeveFaces['end']!;
  p.rect(ex, ey + 18, ex + ew - 1, ey + eh - 1, _ink);
  p.print(_small, 'VIDEON T-120', ex + ew ~/ 2, ey + 9, _ink);
}

// -------------------------------------------------------------- the CDs

/// A CD's print and a cover: 120 mm across in 128 texels.
const cdW = 128;

/// The three albums: (title, bg).
const neonPurple = 0xFF2A1450, lavaYellow = 0xFFF8C81C, motelTeal = 0xFF168C8C;

/// NEON DRIFT: a striped sun setting over a magenta grid.
void _neonArt(_Pic p, {required bool disc}) {
  const sunTop = 0xFFFFC23A, sunLow = 0xFFF0388C, grid = 0xFFE83CC8;
  final cx = 64.0, horizon = disc ? 70.0 : 78.0, r = disc ? 34.0 : 40.0;
  // The grid below the horizon.
  for (var y = horizon.round(); y < 128; y++) {
    final depth = (y - horizon + 2) / 60;
    final rows = (math.log(depth * 20 + 1) * 4).floor();
    final prev = (math.log((depth - 1 / 60) * 20 + 1) * 4).floor();
    if (rows != prev) p.rect(0, y, 127, y, grid);
  }
  for (var k = -8; k <= 8; k++) {
    p.line(cx + k * 3, horizon, cx + k * 28, 128, grid);
  }
  // The sun, striped near its foot.
  for (var y = (horizon - r).round(); y < horizon; y++) {
    final t = (horizon - y) / r;
    final gap = t < 0.45 && ((horizon - y) ~/ 3).isEven;
    if (gap) continue;
    final half = math.sqrt(math.max(0, r * r - (horizon - y) * (horizon - y)));
    final col = t > 0.5 ? sunTop : (t > 0.25 ? 0xFFFF7A3A : sunLow);
    p.rect((cx - half).round(), y, (cx + half).round(), y, col);
  }
  p.rect(0, horizon.round(), 127, horizon.round(), sunTop);
  if (disc) {
    p.edged(_arcade, 'NEON DRIFT', 64, 102, _white, _ink);
    p.print(_small, 'ND-07', 64, 113, sunTop);
  } else {
    p.edged(_arcade, 'NEON', 64, 13, _white, _ink, sx: 2, sy: 2);
    p.edged(_arcade, 'DRIFT', 64, 30, sunTop, _ink, sx: 2, sy: 2);
  }
}

/// LAVA CLUB: a rave flyer: lava blobs rising, a black wavy band, the
/// name in fat black capitals.
void _lavaArt(_Pic p, {required bool disc}) {
  const blob = 0xFFF0381E, blob2 = 0xFFFF8A1C;
  for (final (x, y, r, c) in const [
    (24.0, 92.0, 14.0, blob),
    (98.0, 84.0, 18.0, blob2),
    (60.0, 110.0, 12.0, blob),
    (106.0, 34.0, 9.0, blob),
    (18.0, 40.0, 7.0, blob2),
  ]) {
    p.disc(x, y, r, c);
    p.disc(x - r * 0.35, y - r * 0.35, r * 0.25, 0xFFFFE07A);
  }
  for (var x = 0; x < 128; x++) {
    final y = (66 + 6 * math.sin(x / 9)).round();
    p.rect(x, y, x, y + 5, _ink);
  }
  if (disc) {
    p.print(_arcade, 'LAVA CLUB', 64, 24, _ink, sy: 2);
    p.print(_small, 'LIVE MIX', 64, 40, _red);
  } else {
    p.print(_arcade, 'LAVA', 64, 18, _ink, sx: 3, sy: 3);
    p.edged(_arcade, 'CLUB', 64, 46, _red, _ink, sx: 3, sy: 3);
  }
}

/// PIXEL MOTEL: halftone dots, a pink arrow sign with bulbs, stars.
void _motelArt(_Pic p, {required bool disc}) {
  const pink = 0xFFF0509A, bulb = 0xFFFFE07A, dot = 0xFF0E6A70;
  p.halftone(5, 1.3, dot, (x, y) => y > 70);
  final ay = disc ? 40.0 : 64.0;
  p.poly([
    (14, ay - 10),
    (92, ay - 10),
    (92, ay - 18),
    (116, ay),
    (92, ay + 18),
    (92, ay + 10),
    (14, ay + 10),
  ], pink);
  for (var x = 18; x < 92; x += 6) {
    p.set(x, (ay - 8).round(), bulb);
    p.set(x, (ay + 8).round(), bulb);
  }
  p.print(_arcade, 'MOTEL', 52, ay.round(), _white);
  for (final (x, y) in const [(20.0, 14.0), (108.0, 22.0), (40.0, 26.0)]) {
    p.rect(x.round() - 2, y.round(), x.round() + 2, y.round(), bulb);
    p.rect(x.round(), y.round() - 2, x.round(), y.round() + 2, bulb);
  }
  if (disc) {
    p.edged(_arcade, 'PIXEL MOTEL', 64, 100, bulb, _ink);
    p.print(_small, 'VACANCY', 64, 112, _white);
  } else {
    p.edged(_arcade, 'PIXEL', 64, 104, bulb, _ink, sx: 2, sy: 2);
    p.print(_small, 'VACANCY', 64, 120, _white);
  }
}

/// A disc's print: the album's picture, its clear hub ring and the
/// stacking ring, the bright rim.
void _cdPrint(_Pic p, void Function(_Pic p, {required bool disc}) art) {
  art(p, disc: true);
  const c = 63.5;
  for (var y = 0; y < 128; y++) {
    for (var x = 0; x < 128; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d < 18) p.set(x, y, d < 12.5 ? 0xFFC4CCD4 : 0xFFAAB4BE);
      if ((d - 18).abs() < 0.6) p.set(x, y, 0xFF8A949E);
      if ((d - 15).abs() < 0.5) p.set(x, y, 0xFFE2E8EE);
      if (d > 62.5) p.set(x, y, 0xFFD4D8DE);
    }
  }
}

/// A disc's data side: mirror silver with the rainbow the tracks throw,
/// the clear hub ring.
void _cdData(_Pic p) {
  const c = 31.5;
  const sheen = [0xFFE0A0E8, 0xFF8CC8F0, 0xFF9CE8A8, 0xFFF8E08C, 0xFFF0A08C];
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      final a = math.atan2(y - c, x - c);
      final band = ((a + math.pi) / (2 * math.pi) * 2 % 1);
      if (d < 9) {
        p.set(x, y, d < 6 ? 0xFFC4CCD4 : 0xFFAAB4BE);
      } else if (band < 0.18 && d > 11) {
        p.set(x, y, sheen[(band / 0.18 * 5).floor().clamp(0, 4)]);
      } else {
        p.shade(x, y, 0.15 * math.sin(d * 0.9));
      }
      if (d > 31) p.set(x, y, 0xFFB8BEC8);
    }
  }
}

/// A cover booklet's front: the album's picture with a white rule.
void _cover(_Pic p, void Function(_Pic p, {required bool disc}) art) {
  art(p, disc: false);
  p.frame(0, 0, 127, 127, _white);
}

/// A jewel case's spine (125 × 8 mm): the album's colour, its name.
const spineW = 125, spineH = 8;

void _spine(_Pic p, String title, int col) {
  p.rect(0, 0, 4, 7, col);
  p.rect(120, 0, 124, 7, col);
  p.print(_small, title, 62, 4, col);
}

/// A booklet's back page: a track list in small print.
void _booklet(_Paint p) {
  p.grain('paper', 0.12);
  const tracks = [
    '1 NIGHT BUS',
    '2 TAPE LOOP',
    '3 ARCADE RAIN',
    '4 SLOW LANE',
    '5 PAGER',
    '6 OUTRO',
  ];
  for (final (i, t) in tracks.indexed) {
    final (_, iw, _) = _inked(_small, t);
    p.print(_small, t, 8 + iw ~/ 2, 14 + i * 9, -0.6);
  }
  for (var x = 6; x < 58; x++) {
    p.add(x, 6, -0.4);
  }
}

/// A jewel case's tray from above (142 × 125 mm, 0.9 texels a
/// millimetre): the round well, the hub's rosette, the thumb notches.
void _tray(_Paint p) {
  p.grain('acrylic', 0.15);
  const cx = 69.0, cy = 56.0;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
      if ((d - 55).abs() < 0.7) p.add(x, y, 0.3);
      if (d < 55) p.add(x, y, -0.15);
      if (d < 8) {
        final a = math.atan2(y - cy, x - cx);
        final tooth = ((a / (2 * math.pi) * 12) % 1) < 0.5;
        p.put(x, y, d < 4 ? -0.5 : (tooth ? 0.3 : -0.2));
      }
    }
  }
  for (final x in [10, p.w - 11]) {
    p.box(x - 3, (cy - 8).round(), x + 3, (cy + 8).round(), -0.4, add: true);
  }
  for (var x = 0; x < p.w; x++) {
    p.add(x, 0, 0.25);
    p.add(x, p.h - 1, -0.2);
  }
}

/// A closed case's hinge strip from above: the knuckles at each end, a
/// ridge down its length.
void _hinge(_Paint p) {
  p.grain('acrylic', 0.15);
  for (var y = 0; y < p.h; y++) {
    p.add(p.w - 2, y, -0.35);
    p.add(3, y, 0.2);
  }
  for (final y0 in [2, p.h - 12]) {
    p.box(1, y0, p.w - 4, y0 + 9, 0.25, add: true);
    p.box(1, y0 + 9, p.w - 4, y0 + 9, -0.3, add: true);
  }
}

// ----------------------------------------------------------- the wallet

/// The wallet's padded nylon cover.
void _nylon(_Paint p) {
  p.grain(
    roomPhotos.containsKey('nylon_crinkle') ? 'nylon_crinkle' : 'leather',
    0.5,
  );
}

/// The zip round a wallet's edge (a tile 8 mm along, the side's height
/// down): nylon, the tape, the teeth.
void _zip(_Paint p) {
  p.grain('plastic', 0.15);
  for (var x = 0; x < p.w; x++) {
    p.put(x, 6, -0.45);
    p.put(x, 9, -0.45);
    for (final y in [7, 8]) {
      p.put(x, y, (x + (y == 8 ? 1 : 0)) % 2 == 0 ? 0.4 : -0.3);
    }
  }
}

/// A wallet's page: white felt, a sleeve's stitched seam round it.
void _page(_Paint p) {
  p.grain(roomPhotos.containsKey('mesh_white') ? 'mesh_white' : 'paper', 0.25);
  for (var i = 4; i < p.w - 4; i++) {
    if (i % 3 != 0) {
      p.add(i, 4, -0.35);
      p.add(i, p.h - 5, -0.35);
      p.add(4, i, -0.35);
    }
  }
  for (var y = 0; y < p.h; y++) {
    p.add(0, y, -0.4);
  }
}

/// Pages seen edge on: sleeve after sleeve.
void _pageEdges(_Paint p) {
  p.grain('paper', 0.12);
  for (var y = 0; y < p.h; y++) {
    if (y % 2 == 0) {
      for (var x = 0; x < p.w; x++) {
        p.add(x, y, _hash(x ~/ 5, y, 3) % 4 == 0 ? -0.15 : -0.35);
      }
    }
  }
}

// ------------------------------------------------------------- textures

RoomTexture _colPic(
  String id,
  int w,
  int h,
  int bg,
  String photo,
  void Function(_Pic p) paint,
) => _col(id, w, h, bg, photo, 0.06, paint);

/// A hand-painted cassette label: acrylic over the enamel tile's grain.
RoomTexture _painted(String id, int bg, void Function(_Pic p) paint) =>
    _col(id, casLabelW, casLabelH, bg, 'enamel', 0.08, paint);

/// The tapes' and CDs' pictures, by id.
final tapeTextures = <String, RoomTexture>{
  'tp_casLabelA': _colPic(
    'tp_casLabelA',
    casLabelW,
    casLabelH,
    _paperCream,
    'paper',
    _casLabelHand,
  ),
  'tp_casLabelB': _colPic(
    'tp_casLabelB',
    casLabelW,
    casLabelH,
    _navy,
    'paper',
    _casLabelBands,
  ),
  'tp_casPaintMemphis': _painted(
    'tp_casPaintMemphis',
    _pCream,
    _casPaintMemphis,
  ),
  'tp_casPaintFlowers': _painted(
    'tp_casPaintFlowers',
    _pNavy,
    _casPaintFlowers,
  ),
  'tp_casPaintStripes': _painted(
    'tp_casPaintStripes',
    _pCream,
    _casPaintStripes,
  ),
  'tp_casPaintFace': _painted('tp_casPaintFace', _pYellow, _casPaintFace),
  'tp_casWindow': _colPic(
    'tp_casWindow',
    116,
    32,
    0xFF3E3A46,
    'acrylic',
    _casWindow,
  ),
  'tp_casTop': _grayPic('tp_casTop', 100, 64, _grey(0xC8), _casTop),
  'tp_casHead': _grayPic('tp_casHead', 100, 10, _grey(0xC8), _casHead),
  'tp_edge': _grayPic('tp_edge', 16, 8, _grey(0xC8), _edge),
  'tp_jcardA': _colPic(
    'tp_jcardA',
    jcardW,
    jcardH,
    _navy,
    'paper',
    _jcardPrinted,
  ),
  'tp_jcardB': _colPic('tp_jcardB', jcardW, jcardH, _card, 'paper', _jcardHand),
  'tp_vhsLabelA': _colPic(
    'tp_vhsLabelA',
    vhsLabelW,
    vhsLabelH,
    _card,
    'paper',
    _vhsLabelHand,
  ),
  'tp_vhsLabelB': _colPic(
    'tp_vhsLabelB',
    vhsLabelW,
    vhsLabelH,
    _indigo,
    'paper',
    _vhsLabelBands,
  ),
  'tp_vhsSpineA': _colPic(
    'tp_vhsSpineA',
    vhsSpineW,
    vhsSpineH,
    _card,
    'paper',
    _vhsSpineHand,
  ),
  'tp_vhsSpineB': _colPic(
    'tp_vhsSpineB',
    vhsSpineW,
    vhsSpineH,
    _indigo,
    'paper',
    _vhsSpineBands,
  ),
  'tp_vhsTop': _grayPic('tp_vhsTop', 128, 70, _grey(0xC8), _vhsTop),
  'tp_vhsFlap': _grayPic('tp_vhsFlap', 128, 17, _grey(0xC8), _vhsFlap),
  'tp_vhsEnd': _grayPic('tp_vhsEnd', 70, 17, _grey(0xC8), _vhsEnd),
  'tp_sleeveA': _col(
    'tp_sleeveA',
    sleeveW,
    sleeveH,
    _indigo,
    'board',
    0.08,
    _sleeveChevron,
  ),
  'tp_sleeveB': _col(
    'tp_sleeveB',
    sleeveW,
    sleeveH,
    0xFFF2C21E,
    'board',
    0.08,
    _sleeveMemphis,
  ),
  'tp_cdA': _colPic(
    'tp_cdA',
    cdW,
    cdW,
    neonPurple,
    'paper',
    (p) => _cdPrint(p, _neonArt),
  ),
  'tp_cdB': _colPic(
    'tp_cdB',
    cdW,
    cdW,
    lavaYellow,
    'paper',
    (p) => _cdPrint(p, _lavaArt),
  ),
  'tp_cdC': _colPic(
    'tp_cdC',
    cdW,
    cdW,
    motelTeal,
    'paper',
    (p) => _cdPrint(p, _motelArt),
  ),
  'tp_cdData': _col('tp_cdData', 64, 64, 0xFFC8CCD4, 'acrylic', 0.05, _cdData),
  'tp_coverA': _colPic(
    'tp_coverA',
    cdW,
    cdW,
    neonPurple,
    'paper',
    (p) => _cover(p, _neonArt),
  ),
  'tp_coverB': _colPic(
    'tp_coverB',
    cdW,
    cdW,
    lavaYellow,
    'paper',
    (p) => _cover(p, _lavaArt),
  ),
  'tp_coverC': _colPic(
    'tp_coverC',
    cdW,
    cdW,
    motelTeal,
    'paper',
    (p) => _cover(p, _motelArt),
  ),
  'tp_spineA': _colPic(
    'tp_spineA',
    spineW,
    spineH,
    neonPurple,
    'paper',
    (p) => _spine(p, 'NEON DRIFT', 0xFFFFC23A),
  ),
  'tp_spineB': _colPic(
    'tp_spineB',
    spineW,
    spineH,
    lavaYellow,
    'paper',
    (p) => _spine(p, 'LAVA CLUB', _ink),
  ),
  'tp_spineC': _colPic(
    'tp_spineC',
    spineW,
    spineH,
    motelTeal,
    'paper',
    (p) => _spine(p, 'PIXEL MOTEL', 0xFFFFE07A),
  ),
  'tp_booklet': _grayPic('tp_booklet', 64, 64, _grey(0xE0), _booklet),
  'tp_tray': _grayPic('tp_tray', 128, 112, _grey(0xC0), _tray),
  'tp_hinge': _grayPic('tp_hinge', 16, 100, _grey(0xC8), _hinge),
  'tp_nylon': _grayPic('tp_nylon', 32, 32, _grey(0xC8), _nylon),
  'tp_zip': _grayPic('tp_zip', 8, 16, _grey(0xC8), _zip),
  'tp_page': _grayPic('tp_page', 64, 64, _grey(0xD8), _page),
  'tp_pageEdge': _grayPic('tp_pageEdge', 16, 16, _grey(0xD8), _pageEdges),
};
