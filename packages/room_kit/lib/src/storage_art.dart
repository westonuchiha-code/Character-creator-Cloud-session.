/// The storage media's and old tech's pictures ([storageTextures],
/// spread into roomTextures): floppy sleeves, shells, shutters and
/// labels, a floppy box's print, disk and game card art, cartridge and
/// tape labels, a hard drive's lid, label and board, the beige drives'
/// fronts, a carton of tapes, a home computer's keys, screens and data
/// recorder, CD spines and covers for the racks.
///
/// Our own made-up makes only: DATAKO (disks and cartridges), KORVA (the
/// hard drive) and KOBOLT 48 (the home computer, its drives and its data
/// recorder), our own games (ROCKET RACE, PIXEL PIRATE, DRAKO, TURBO
/// KART) and bands. Hand-written labels use font_kit's Handwriting font
/// (no lowercase m: it reads as "sn"), print its Arcade (big words
/// without S, G or W) and Small fonts; no real brand, no format logo.
///
/// Labels, prints, art and boards are colour pictures over the paper,
/// board and plastic photo grain (a colourway turns their main colour);
/// shells, shutters, lids and cases are grey pictures over the plastic,
/// chrome and board tiles: the part's colour tints them.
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

const _paper = 0xFFF2ECDC, _ballpoint = 0xFF1E2C78, _lineBlue = 0xFF8CB4DC;
const _red = 0xFFD8282E, _navy = 0xFF182868, _white = 0xFFF6F2E8;
const _yellow = 0xFFFFD020, _ink = 0xFF16141C, _orange = 0xFFF07A1C;
const _teal = 0xFF18A8A0, _pink = 0xFFF0609C, _violet = 0xFF6A3AC8;
const _lime = 0xFF8CD43A, _sky = 0xFF48A8F0, _marker = 0xFF1A1A20;
const _gold = 0xFFE0B848, _goldDark = 0xFF9C7420, _oxide = 0xFF5A3A24;
const _green = 0xFF1E6A3A, _phosphor = 0xFF6CF08C;

/// A masking-tape strip's colour.
const _tape = 0xFFE8D8A8;

/// Ruled lines across a label from [y0] every [step] texels.
void _ruled(_Pic p, int x0, int x1, int y0, int step, {int col = _lineBlue}) {
  for (var y = y0; y < p.h - 1; y += step) {
    p.rect(x0, y, x1, y, col);
  }
}

/// Wavy hand underline from [x0] to [x1] at [y].
void _underline(_Pic p, double x0, double x1, double y, int col) {
  for (var x = x0; x <= x1; x += 1) {
    p.set(x.round(), (y + math.sin(x * 0.4) * 0.8).round(), col);
  }
}

// ---------------------------------------------------------- floppies

/// A sleeve's vinyl-coated paper: fine grain, the glued flaps' seams a
/// few texels in from the edges.
void _sleeve(_Paint p) {
  p.grain('paper', 0.18);
  for (var i = 0; i < p.w; i++) {
    p.add(i, 2, -0.12);
    p.add(2, i, -0.12);
    p.add(i, 0, 0.15);
    p.add(0, i, 0.12);
  }
}

/// The disk's brown oxide seen through the head slot: darker at the
/// slot's edge, a little shine along it.
void _oxideSlot(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final e = math.min(math.min(x, p.w - 1 - x), math.min(y, p.h - 1 - y));
      if (e == 0) p.set(x, y, _ink);
      if (e == 1) p.shade(x, y, -0.3);
      if (x == p.w ~/ 2) p.shade(x, y, 0.2);
    }
  }
}

/// The 8 inch disk's label (76 × 32 mm, 1.7 texels a millimetre),
/// written on: a red printed band, ruled lines, what is on it.
void _f8Hand(_Pic p) {
  p.rect(0, 0, 127, 9, _red);
  p.print(_small, 'DATAKO  8 INCH  SSDD', 4, 5, _white, centre: false);
  _ruled(p, 3, 124, 24, 12);
  p.print(_hand, "Payroll '79", 8, 18, _ballpoint, centre: false);
  p.print(_hand, 'disk 2 of 3', 8, 30, _ballpoint, centre: false);
  p.print(_hand, 'KEEP', 98, 43, _red);
  _underline(p, 86, 112, 48, _red);
}

/// The printed 8 inch label: navy, orange and yellow bands, the make.
void _f8Print(_Pic p) {
  p.bands([_orange, _yellow, _white], 34, -0.25, 4);
  p.print(_arcade, 'DATAKO', 6, 10, _white, sx: 2, sy: 2, centre: false);
  p.print(_small, 'SINGLE SIDED', 6, 26, _yellow, centre: false);
  p.print(_small, 'DOUBLE DENSITY', 6, 35, _white, centre: false);
  p.rect(6, 43, 80, 52, _white);
  p.print(_hand, 'ledger', 40, 47, _ballpoint);
}

/// The 5.25 inch disk's label (80 × 28 mm, 1.6 texels a millimetre).
void _f5Hand(_Pic p) {
  p.rect(0, 0, 3, 44, _teal);
  _ruled(p, 6, 125, 14, 10);
  p.print(_hand, 'Arcade disk 4', 10, 8, _ballpoint, centre: false);
  p.print(_hand, 'back-up + data', 10, 19, _ballpoint, centre: false);
  p.print(_hand, 'side A', 100, 30, _red);
  p.tick(118, 31, _red);
}

void _f5Print(_Pic p) {
  p.rect(0, 0, 127, 44, _violet);
  for (var i = 0; i < 5; i++) {
    p.rect(
      92 + i * 7,
      0,
      96 + i * 7,
      44,
      [_pink, _orange, _yellow, _lime, _sky][i],
    );
  }
  p.print(_arcade, 'DATAKO', 6, 12, _white, sx: 1, sy: 2, centre: false);
  p.print(_small, 'DOUBLE SIDED  48 TPI', 6, 26, _yellow, centre: false);
  p.rect(6, 33, 84, 41, _white);
  p.print(_hand, 'tools', 44, 37, _ballpoint);
}

/// A 3.5 inch disk's moulded shell from above (90 × 94 mm, a texel a
/// millimetre over 64): the label recess's step, the two corner holes at
/// the back, an arrow pressed in by the shutter.
void _f35Shell(_Paint p) {
  p.grain('plastic', 0.22);
  // (u across, v from the back: the label recess is the back half.)
  for (var x = 6; x < 58; x++) {
    p.add(x, 3, -0.25);
  }
  for (final x0 in [2, 56]) {
    p.box(x0, 3, x0 + 5, 8, -0.8);
    p.box(x0, 3, x0 + 5, 3, -0.95);
  }
  // The arrow toward the shutter end.
  for (var k = 0; k < 4; k++) {
    p.box(5 - k, 48 + k, 5 + k, 48 + k, 0.25);
  }
  for (var x = 0; x < 64; x++) {
    p.add(x, 0, 0.15);
    p.add(x, 63, -0.2);
  }
}

/// A shutter's brushed metal (grey, tinted): the window through it.
void _shutter(_Paint p, {bool window = true, bool pill = false}) {
  p.grain('silver_chrome', 0.25);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (_hash(x, y ~/ 1, 11) % 7 == 0) p.add(x, y, 0.08);
    }
  }
  if (window) {
    final cx = p.w / 2,
        x0 = (cx - p.w * 0.13).round(),
        x1 = (cx + p.w * 0.13).round();
    final y0 = (p.h * 0.18).round(), y1 = (p.h * 0.82).round();
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (pill) {
          final r = (x1 - x0) / 2, m = (x0 + x1) / 2;
          final yy = y < y0 + r ? y0 + r - y : (y > y1 - r ? y - (y1 - r) : 0);
          if ((x - m) * (x - m) + yy * yy > r * r) continue;
        }
        p.put(x, y, -0.85);
      }
    }
    for (var x = x0; x <= x1; x++) {
      p.add(x, y0 - 1, -0.3);
    }
  }
  for (var x = 0; x < p.w; x++) {
    p.add(x, 0, 0.25);
    p.add(x, p.h - 1, -0.3);
  }
}

/// The printed 3.5 inch label (68 × 46 mm over 112 × 76): white, a
/// band of colour along its top, the make, 2HD, a write-on panel.
void _f35Print(_Pic p) {
  p.rect(0, 0, 111, 21, _orange);
  p.chevron([_pink, _violet], 86, 30, 0.5, 4);
  p.rect(0, 22, 111, 23, _ink);
  p.print(_arcade, 'DATAKO', 6, 11, _white, sx: 2, sy: 2, centre: false);
  p.print(_arcade, '2HD', 106, 11, _yellow, centre: false, sx: 1, sy: 1);
  p.print(_small, '1.44 MB', 6, 31, _ink, centre: false);
  _ruled(p, 6, 105, 48, 10);
}

/// The 3.5 inch label written on: lined, a title and a note.
void _f35Hand(_Pic p) {
  p.rect(0, 0, 111, 6, _teal);
  _ruled(p, 4, 107, 22, 11);
  p.print(_hand, 'Save disk 3', 8, 16, _ballpoint, centre: false);
  p.print(_hand, 'DO NOT ERASE', 8, 38, _red, centre: false);
  p.print(_hand, "tunes + art '97", 8, 49, _ballpoint, centre: false);
  p.print(_hand, 'ok', 92, 60, _ballpoint);
  p.tick(102, 61, _ballpoint);
}

/// The disk inside a see-through shell (seen from above, laid over its
/// whole round): dark oxide, a sheen ring, the steel hub and its two
/// holes.
void _media(_Pic p) {
  const c = 31.5;
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d > 31.5) continue;
      if (d < 12) {
        p.set(x, y, 0xFFB8BCC4);
        if (d > 11) p.shade(x, y, -0.3);
      } else if ((d - 22).abs() < 1.5) {
        p.shade(x, y, 0.18);
      }
    }
  }
  p.rect(30, 29, 33, 34, _ink);
  p.rect(37, 33, 40, 37, _ink);
}

/// A box of ten 3.5 inch disks (98 × 96 × 36 mm, 1.2 texels a
/// millimetre): its net (top, spine, back, closed end).
const fBoxW = 256, fBoxH = 160;
const fBoxFaces = {
  'top': (0, 0, 118, 116),
  'spine': (122, 0, 118, 43),
  'back': (122, 46, 118, 43),
  'end': (122, 92, 116, 43),
};

void _fBox(_Pic p, bool b) {
  final main = b ? _teal : _navy, a1 = b ? _yellow : _pink;
  final a2 = b ? _pink : _lime, a3 = b ? _white : _sky;
  p.rect(0, 0, fBoxW - 1, fBoxH - 1, main);
  // The top: a stack of tilted disks in flat colour, the make, "10".
  for (final (i, col) in [a1, a2, a3].indexed) {
    final ox = 30.0 + i * 16, oy = 30.0 + i * 10;
    final a = -0.25 + i * 0.18;
    List<(double, double)> sq(double s) => [
      for (final (u, v) in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)])
        (
          ox + 22 + (u * math.cos(a) - v * math.sin(a)) * s,
          oy + 22 + (u * math.sin(a) + v * math.cos(a)) * s,
        ),
    ];
    p.poly(sq(22), _ink);
    p.poly(sq(20.5), col);
  }
  p.print(_arcade, 'DATAKO', 6, 100, _white, sx: 2, sy: 2, centre: false);
  p.print(_arcade, '10', 92, 14, a1, sx: 2, sy: 3);
  p.print(_small, '2HD', 100, 30, _white);
  // The spine and back: the make, the count, colour blocks.
  for (final (face, y0) in [('spine', 0), ('back', 46)]) {
    p.rect(122, y0 + 34, 239, y0 + 42, a1);
    p.print(_arcade, 'DATAKO', 128, y0 + 14, _white, centre: false);
    p.print(
      _small,
      face == 'spine' ? '10 DISKS  1.44 MB' : 'MF2HD  135 TPI',
      128,
      y0 + 27,
      a3,
      centre: false,
    );
  }
  // The closed end.
  p.rect(122, 92, 237, 102, a2);
  p.print(_arcade, '10', 180, 118, _white, sx: 2, sy: 2);
}

/// Inside a box of disks, seen at its open end: dark, the edges of the
/// disks stacked inside.
void _fBoxIn(_Paint p) {
  p.grain('board', 0.1);
  p.box(0, 0, p.w - 1, p.h - 1, -0.6, add: true);
  for (var y = 1; y < p.h; y += 3) {
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, 0.35);
    }
  }
}

// --------------------------------------------------- disc and cards

/// A small disc's label (50 × 24 mm over 96 × 48): written on.
void _mdHand(_Pic p) {
  p.rect(0, 0, 95, 5, _pink);
  _ruled(p, 3, 92, 17, 9);
  p.print(_hand, 'beach tunes', 6, 12, _ballpoint, centre: false);
  p.print(_hand, "July '99", 6, 30, _ballpoint, centre: false);
  p.print(_small, '74', 88, 41, _red);
}

/// A small disc's printed label: stripes, the make, its length.
void _mdPrint(_Pic p) {
  p.bands([_yellow, _orange, _pink, _violet], 0, 0.6, 6);
  p.rect(0, 26, 95, 47, _white);
  p.print(_arcade, 'DATAKO', 4, 10, _ink, centre: false);
  p.print(_arcade, '74', 90, 10, _white, centre: true);
  p.print(_hand, 'road trip', 48, 36, _ballpoint);
}

/// The small disc inside its shell: silver, a faint rainbow sheen, the
/// metal hub.
void _mdDisc(_Pic p) {
  const c = 31.5;
  const sheen = [0xFFF0B0D0, 0xFFB0D8F0, 0xFFD0F0B0, 0xFFF0E0A0];
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d > 31.5) continue;
      if (d < 7) {
        p.set(x, y, 0xFF9CA0A8);
      } else if (d < 9) {
        p.set(x, y, 0xFFDCE0E6);
      } else {
        final a = math.atan2(y - c, x - c);
        p.set(x, y, sheen[((a + math.pi) / (2 * math.pi) * 8).floor() % 4]);
        p.shade(x, y, -0.1 + 0.05 * ((d ~/ 3) % 2));
      }
    }
  }
}

/// The disk card's moulded shell (grey, 64 × 64 over its top): ribbed
/// grips down both sides, a raised A in a ring by the shutter.
void _dcShell(_Paint p) {
  p.grain('plastic', 0.22);
  for (var y = 6; y < 58; y += 3) {
    for (final x0 in [2, 56]) {
      p.box(x0, y, x0 + 5, y, 0.3);
      p.box(x0, y + 1, x0 + 5, y + 1, -0.25);
    }
  }
  for (var x = 0; x < 64; x++) {
    p.add(x, 0, 0.15);
    p.add(x, 63, -0.2);
  }
}

/// The disk card's art (our own game ROCKET RACE): a rocket car on a
/// track over a starry sky, a planet.
void _dcRocket(_Pic p) {
  p.rect(0, 0, 127, 95, 0xFF14123A);
  for (var i = 0; i < 50; i++) {
    p.set(_hash(i, 1, 3) % 128, _hash(i, 2, 3) % 60, _white);
  }
  p.disc(100, 30, 16, _orange);
  p.disc(100, 30, 16, 0xFFFFB04A, ring: true);
  p.rect(84, 28, 116, 30, 0xFFC05A18);
  // The track: rising stripes.
  p.poly([(0, 95), (0, 70), (128, 54), (128, 95)], 0xFF3A3448);
  for (var x = 0; x < 128; x += 16) {
    p.line(x.toDouble(), 82 - x * 0.12, x + 8.0, 82 - (x + 8) * 0.12, _yellow);
  }
  // The car: a wedge with a flame.
  p.poly([(30, 72), (70, 60), (76, 66), (34, 78)], _red);
  p.poly([(44, 66), (58, 62), (60, 66), (46, 70)], _sky);
  p.poly([(30, 72), (16, 70), (22, 76), (34, 78)], _yellow);
  p.poly([(16, 70), (6, 72), (22, 76)], _orange);
  p.disc(38, 79, 3, _ink);
  p.disc(68, 70, 3, _ink);
  p.rect(0, 0, 127, 15, _yellow);
  p.print(_arcade, 'ROCKET RACE', 64, 8, _ink);
}

/// The disk card's other art (PIXEL PIRATE): a ship on waves, an island
/// with a palm.
void _dcPirate(_Pic p) {
  p.rect(0, 0, 127, 95, 0xFF5AC8F0);
  p.disc(108, 30, 9, _yellow);
  p.rect(0, 64, 127, 95, 0xFF1A5AB0);
  for (var x = 0; x < 128; x += 10) {
    p.line(x.toDouble(), 66, x + 5.0, 63, _white);
    p.line(x + 5.0, 63, x + 10.0, 66, _white);
  }
  // The island and its palm.
  p.disc(100, 70, 14, 0xFFE8C878);
  p.rect(98, 42, 100, 62, 0xFF7A4A28);
  for (final (dx, dy) in const [(-10, 4), (10, 4), (-7, -3), (7, -3)]) {
    p.line(99, 42, 99.0 + dx, 42.0 + dy, _lime);
    p.line(99, 43, 99.0 + dx, 43.0 + dy, 0xFF3A9A2A);
  }
  // The ship: a hull, a mast, a sail with a skull-less flag.
  p.poly([(18, 62), (64, 62), (56, 72), (24, 72)], 0xFF6A3A1C);
  p.rect(40, 30, 41, 62, 0xFF4A2A14);
  p.poly([(42, 32), (62, 40), (42, 56)], _white);
  p.poly([(39, 34), (22, 44), (39, 56)], 0xFFF0EAD8);
  p.rect(41, 24, 50, 29, _red);
  p.rect(0, 80, 127, 95, _ink);
  p.print(_arcade, 'PIXEL PIRATE', 64, 88, _yellow);
}

/// The game card's art (DRAKO): a little green dragon breathing fire
/// over a castle, its name in a scroll.
void _gcDrako(_Pic p) {
  p.rect(0, 0, 127, 79, 0xFFF0A048);
  p.bands([0xFFF07848, 0xFFE0506A, 0xFF8A3A8C], 30, 0, 10);
  // The castle.
  p.rect(70, 46, 120, 79, 0xFF4A3A5C);
  for (var x = 70; x < 120; x += 8) {
    p.rect(x, 40, x + 4, 45, 0xFF4A3A5C);
  }
  p.rect(90, 60, 98, 79, _ink);
  // The dragon: a round body, a head, a wing, a tail, fire.
  p.disc(36, 56, 13, 0xFF3AA848);
  p.disc(52, 42, 8, 0xFF3AA848);
  p.disc(54, 40, 2, _white);
  p.set(55, 40, _ink);
  p.poly([(30, 46), (14, 30), (40, 40)], 0xFF2A7A38);
  p.poly([(24, 62), (6, 74), (26, 68)], 0xFF3AA848);
  p.poly([(60, 44), (78, 38), (76, 48)], _yellow);
  p.poly([(62, 44), (72, 41), (71, 46)], _white);
  p.rect(0, 0, 127, 16, _white);
  p.frame(0, 0, 127, 16, _ink);
  p.print(_arcade, 'DRAKO', 64, 8, 0xFF2A7A38, sx: 2, sy: 1);
}

/// The game card's other art (TURBO KART): a kart on a checked road.
void _gcKart(_Pic p) {
  p.rect(0, 0, 127, 79, _sky);
  p.poly([(0, 79), (50, 34), (78, 34), (128, 79)], 0xFF4A4A54);
  for (var y = 34; y < 80; y += 6) {
    final w = (y - 34) * 0.55;
    p.rect((64 - w / 8).round(), y, (64 + w / 8).round(), y + 2, _white);
  }
  for (var x = 0; x < 128; x += 6) {
    p.rect(x, 30, x + 2, 33, _ink);
    p.rect(x + 3, 30, x + 5, 33, _white);
  }
  // The kart from behind: body, driver's helmet, wheels.
  p.rect(48, 58, 80, 68, _red);
  p.disc(64, 52, 7, _yellow);
  p.rect(60, 50, 68, 52, _ink);
  for (final x in [44, 76]) {
    p.rect(x, 62, x + 8, 72, _ink);
  }
  p.rect(0, 0, 127, 16, _ink);
  p.print(_arcade, 'TURBO KART', 64, 8, _yellow);
}

/// The game card's contacts: a dark strip, twenty gold fingers.
void _gcPins(_Pic p) {
  for (var i = 0; i < 20; i++) {
    final x = 4 + i * 4.4;
    p.rect(x.round(), 4, x.round() + 2, 19, _gold);
    p.rect(x.round(), 4, x.round(), 19, _goldDark);
  }
  p.print(_small, 'K-128', 94, 12, 0xFF8C8C98, centre: false);
}

// ----------------------------------------------------- cartridges

/// A big cartridge's ribbed shell (grey): ribs either side of the
/// shutter, a write-protect window at a corner.
void _bcShell(_Paint p) {
  p.grain('plastic', 0.22);
  for (var y = 4; y < 30; y += 2) {
    for (final (x0, x1) in const [(4, 14), (50, 60)]) {
      p.box(x0, y, x1, y, y.isEven ? 0.25 : -0.2);
    }
  }
  p.box(4, 56, 8, 59, -0.7);
  for (var x = 0; x < 64; x++) {
    p.add(x, 0, 0.15);
    p.add(x, 63, -0.2);
  }
}

/// The big cartridge's printed label (110 × 46 mm over 128 × 54).
void _bcPrint(_Pic p) {
  p.rect(0, 0, 127, 53, _white);
  p.rect(86, 0, 127, 53, _sky);
  p.chevron([_yellow, _orange], 86, 20, 0.6, 5);
  p.print(_arcade, 'DATAKO', 6, 10, _navy, sx: 2, sy: 2, centre: false);
  p.print(_arcade, '88', 107, 30, _white, sx: 2, sy: 3);
  p.print(_small, 'FORMATTED', 6, 27, _red, centre: false);
  _ruled(p, 6, 80, 38, 8);
}

void _bcHand(_Pic p) {
  p.rect(0, 0, 127, 53, _tape);
  for (var i = 0; i < 128; i++) {
    if (_hash(i, 0, 21) % 3 == 0) p.shade(i, 0, -0.3);
  }
  p.print(_hand, 'Studio backup', 64, 14, _marker);
  p.print(_hand, 'vol. 2  -  1996', 64, 30, _marker);
  p.print(_hand, 'DO NOT OVERWRITE', 64, 45, _red);
}

/// A tape cartridge's window: the tape pack wound on its reel behind
/// smoke plastic, a hub with three spokes.
void _dtWindow(_Pic p) {
  const cx = 32.0, cy = 24.0;
  p.disc(cx, cy, 30, 0xFF4A2C20);
  for (var r = 12.0; r < 30; r += 4) {
    p.disc(cx, cy, r, 0xFF5C3A2A, ring: true);
  }
  p.disc(cx, cy, 10, 0xFF2A2630);
  for (var k = 0; k < 3; k++) {
    final a = 2 * math.pi * k / 3;
    p.line(cx, cy, cx + math.cos(a) * 9, cy + math.sin(a) * 9, 0xFFB8BCC4);
  }
  for (var x = 0; x < p.w; x++) {
    for (var y = 0; y < p.h; y++) {
      final d = x - y * 0.7 - 30;
      if (d >= 0 && d < 4) p.shade(x, y, 0.3);
    }
  }
  p.frame(0, 0, p.w - 1, p.h - 1, 0xFF201C24);
}

/// A tape cartridge's edge label: a barcode of our own number, a
/// coloured end, the volume's name.
void _dtPrint(_Pic p) {
  p.rect(0, 0, 127, 23, _white);
  p.rect(0, 0, 15, 23, _orange);
  p.print(_small, 'DT4', 8, 12, _white);
  for (var i = 0; i < 40; i++) {
    if (_hash(i, 4, 17) % 3 != 0) p.rect(20 + i * 2, 3, 20 + i * 2, 15, _ink);
  }
  p.print(_small, '004417 DT4', 60, 19, _ink);
  p.rect(104, 0, 127, 23, _navy);
  p.print(_small, '40 GB', 116, 12, _white);
}

void _dtHand(_Pic p) {
  p.rect(0, 0, 127, 23, _tape);
  p.print(_hand, 'BACKUP - FRIDAY', 64, 8, _marker);
  p.print(_hand, 'shelf 3', 64, 18, _red);
}

/// A tape cartridge's front end: the write-protect slider, a grip.
void _dtEnd(_Paint p) {
  p.grain('plastic', 0.2);
  p.box(3, 3, 9, 8, -0.6);
  p.box(4, 4, 6, 7, 0.4);
  for (var x = 0; x < p.w; x++) {
    p.add(x, 0, 0.2);
    p.add(x, p.h - 1, -0.2);
  }
}

/// A mini cassette's label (40 × 14 mm over 80 × 28): written on.
void _mcHand(_Pic p) {
  p.rect(0, 0, 79, 4, _red);
  p.print(_hand, 'notes 3/12', 40, 14, _ballpoint);
  p.rect(4, 22, 75, 22, _lineBlue);
}

void _mcPrint(_Pic p) {
  p.bands([_teal, _yellow, _pink], 0, 0.4, 5);
  p.print(_arcade, 'MC-60', 22, 12, _white);
  p.print(_small, 'DATAKO', 62, 22, _white);
}

/// An open reel's tape pack from above: wound rings, a shine.
void _reelPack(_Paint p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = math.sqrt(math.pow(x - 31.5, 2) + math.pow(y - 31.5, 2));
      p.add(x, y, (d * 1.7).floor() % 3 == 0 ? -0.12 : 0.04);
    }
  }
}

// ------------------------------------------------------ hard drive

/// A hard drive's lid (147 × 102 mm over 128 × 88): the cast frame with
/// its raised cover plate, six screws on the plate, four at the corners.
void _hdTop(_Paint p) {
  p.grain('silver_chrome', 0.22);
  for (var y = 0; y < 88; y++) {
    for (var x = 0; x < 128; x++) {
      final inPlate = x > 6 && x < 121 && y > 6 && y < 81;
      if (!inPlate) p.add(x, y, -0.25);
      if (inPlate && (x == 7 || y == 7)) p.add(x, y, 0.3);
      if (inPlate && (x == 120 || y == 80)) p.add(x, y, -0.35);
    }
  }
  for (final (x, y) in const [
    (3.0, 3.0), (124.0, 3.0), (3.0, 84.0), (124.0, 84.0), //
    (12.0, 12.0), (115.0, 12.0), (12.0, 75.0), (115.0, 75.0),
    (64.0, 12.0), (40.0, 44.0),
  ]) {
    p.screw(x, y, 2.2);
  }
}

/// The drive's label (70 × 50 mm over 96 × 68): our make, its size, a
/// barcode of made-up numbers, a warning.
void _hdPrint(_Pic p) {
  p.rect(0, 0, 95, 67, _white);
  p.rect(0, 0, 95, 15, _navy);
  p.rect(0, 16, 95, 17, _lime);
  p.print(_arcade, 'KORVA', 6, 8, _white, sx: 2, sy: 1, centre: false);
  p.print(_small, 'KD-540A', 6, 24, _ink, centre: false);
  p.print(_small, '540 MB  5400 RPM', 6, 33, _ink, centre: false);
  for (var i = 0; i < 34; i++) {
    if (_hash(i, 2, 29) % 3 != 0) p.rect(6 + i * 2, 40, 6 + i * 2, 52, _ink);
  }
  p.print(_small, '0047 1193', 40, 59, _ink);
  p.frame(76, 40, 89, 53, _red);
  p.print(_small, '!', 83, 47, _red);
}

/// The masking tape over it, written on in marker.
void _hdHand(_Pic p) {
  _hdPrint(p);
  for (var y = 18; y < 52; y++) {
    for (var x = 0; x < 96; x++) {
      if (y < 20 && _hash(x, 0, 31) % 2 == 0) continue;
      p.set(x, y, _tape);
    }
  }
  p.print(_hand, 'OLD PC - C:', 48, 28, _marker);
  p.print(_hand, 'photos + taxes', 48, 42, _marker);
}

/// A cast side: screw holes and a groove.
void _hdSide(_Paint p) {
  p.grain('silver_chrome', 0.2);
  for (var x = 0; x < p.w; x++) {
    p.add(x, 3, -0.3);
  }
  for (final x in [10, 54, 118]) {
    p.box(x - 1, 8, x + 1, 10, -0.7);
  }
}

/// The back end: a 40-pin socket, jumpers, a 4-pin power socket.
void _hdBack(_Pic p) {
  p.rect(6, 6, 70, 18, _ink);
  for (var i = 0; i < 20; i++) {
    p.set(9 + i * 3, 10, _gold);
    p.set(9 + i * 3, 14, _gold);
  }
  p.rect(76, 8, 88, 16, _ink);
  for (var i = 0; i < 4; i++) {
    p.set(78 + i * 3, 12, _gold);
  }
  p.rect(78, 9, 80, 11, 0xFF2A62E0);
  p.rect(94, 6, 122, 18, 0xFFEAE4D4);
  for (var i = 0; i < 4; i++) {
    p.disc(99 + i * 6.5, 12, 1.6, _ink);
  }
}

/// The circuit board under the drive: green, chips, traces.
void _pcb(_Pic p) {
  for (var i = 0; i < 160; i++) {
    final y = _hash(i, 1, 7) % p.h, x0 = _hash(i, 2, 7) % p.w;
    final len = 4 + _hash(i, 3, 7) % 18;
    if (i.isEven) {
      p.rect(x0, y, math.min(p.w - 1, x0 + len), y, 0xFF2A8A4A);
    } else {
      p.rect(x0, y, x0, math.min(p.h - 1, y + len), 0xFF2A8A4A);
    }
  }
  for (final (x, y, w, h) in const [
    (20, 20, 22, 22),
    (56, 24, 14, 14),
    (80, 18, 26, 12),
    (30, 56, 12, 8),
    (90, 50, 10, 16),
  ]) {
    p.rect(x, y, x + w, y + h, _ink);
    for (var k = x + 1; k < x + w; k += 2) {
      p.set(k, y - 1, 0xFFC8CCD4);
      p.set(k, y + h + 1, 0xFFC8CCD4);
    }
  }
  p.rect(60, 70, 64, 72, _gold);
}

// ------------------------------------------------------ beige drives

/// A beige case's top: louvres at the back.
void _beigeTop(_Paint p) {
  p.grain('plastic', 0.2);
  for (var y = 4; y < 22; y += 3) {
    p.box(10, y, p.w - 11, y, -0.45);
    p.box(10, y + 1, p.w - 11, y + 1, 0.15, add: true);
  }
}

/// The 5.25 inch drive's front (205 × 80 mm over 128 × 50): a dark
/// band round the slot, the drive and power lights, our make; [b]: the
/// other badge.
void _d5Front(_Pic p, bool b) {
  p.rect(0, 0, 127, 49, 0xFFE4D8BC);
  p.rect(0, 18, 127, 37, 0xFF4A4650);
  p.rect(0, 18, 127, 18, 0xFF2A2830);
  // (The slot is cut in the model: texels 16..112 across, 24..30 down.)
  p.disc(8, 28, 1.6, _red);
  p.disc(120, 28, 1.6, _lime);
  if (b) {
    p.rect(4, 4, 56, 12, _navy);
    p.print(_small, 'KOBOLT 1050', 30, 8, _white);
    for (var i = 0; i < 3; i++) {
      p.rect(96 + i * 9, 6, 102 + i * 9, 10, [_red, _yellow, _sky][i]);
    }
  } else {
    p.print(_arcade, 'KOBOLT', 6, 9, 0xFF6A5E50, centre: false);
    p.print(_small, 'DISK DRIVE', 90, 9, 0xFF6A5E50);
  }
  p.print(_small, 'DRIVE', 8, 44, 0xFF8A7E6C, centre: false);
  p.print(_small, 'POWER', 120, 44, 0xFF8A7E6C);
}

/// The cartridge drive's front (165 × 55 mm over 128 × 44): the slot's
/// dark bezel, an eject button, lights, our make.
void _cdFront(_Pic p, bool b) {
  p.rect(0, 0, 127, 43, 0xFFE8E0CC);
  p.rect(8, 10, 119, 30, 0xFF5A5662);
  // (The flap is the model's; texels 12..115 across, 14..26 down.)
  p.rect(106, 34, 118, 39, 0xFF8A8494);
  p.disc(12, 36, 1.4, _lime);
  p.disc(20, 36, 1.4, _orange);
  if (b) {
    p.rect(30, 32, 98, 41, _teal);
    p.print(_small, 'DATAKO 88 MB', 64, 37, _white);
  } else {
    p.print(_arcade, 'DATAKO', 46, 4, 0xFF5A5662, centre: true);
    p.print(_small, '88 MB', 100, 4, _red);
  }
}

/// The cartridge slot's flap: a dark plastic door with a finger dip.
void _cdFlap(_Paint p) {
  p.grain('plastic', 0.2);
  p.box(p.w ~/ 2 - 8, p.h - 4, p.w ~/ 2 + 8, p.h - 2, -0.35);
  for (var x = 0; x < p.w; x++) {
    p.add(x, 0, -0.3);
  }
}

// --------------------------------------------------------- tape box

/// Cardboard (grey, tinted kraft): grain, the corrugation's faint lines.
void _board(_Paint p) {
  p.grain('board', 0.3);
  for (var x = 0; x < p.w; x += 4) {
    for (var y = 0; y < p.h; y++) {
      p.add(x, y, -0.05);
    }
  }
}

/// The carton's printed side: kraft, a parcel tape strip, TAPES in
/// marker with a scrawled underline.
void _cartonSide(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (x % 4 == 0) p.shade(x, y, -0.06);
    }
  }
  p.rect(0, 0, p.w - 1, 9, 0xFFD8C48C);
  p.print(_hand, "TAPES  '89 - '94", p.w ~/ 2, 26, _marker, sx: 2, sy: 2);
  _underline(p, 20, p.w - 20.0, 38, _marker);
  _underline(p, 22, p.w - 24.0, 40, _marker);
  p.print(_hand, 'this way up', p.w - 34, 50, _red);
}

/// Hand-written cassette spines (8 rows, 111 × 17 mm each over 128 ×
/// 12): white or coloured card, titles in pen and marker.
const tSpineRows = 8;
const _spineTitles = [
  "Road trip '91",
  'Radio tapes 2',
  'Night drive',
  "Sara's tape",
  'Live at the pier',
  'Rain + piano',
  'Side A: dub',
  'Garage band',
  'Old songs',
  'Car tape',
  'Jazz Sunday',
  'Party 1990',
  'Slow ones',
  'Tape for Ruby',
  'Late shows',
  'Beats vol. 4',
];

void _tSpines(_Pic p, bool b) {
  const cards = [_white, 0xFFF8E4A0, 0xFFC8E8F8, _white, 0xFFF8C8D8];
  const pens = [_ballpoint, _marker, _red, _ballpoint];
  for (var i = 0; i < tSpineRows; i++) {
    final y0 = i * 12, k = b ? i + 8 : i;
    p.rect(0, y0, 127, y0 + 11, cards[(k * 3) % cards.length]);
    p.rect(0, y0, 2, y0 + 11, [_red, _teal, _orange, _violet][k % 4]);
    p.print(_hand, _spineTitles[k], 66, y0 + 6, pens[k % pens.length]);
  }
}

/// The cards' fronts (4 across, 69 × 107 mm each over 32 × 48): ruled,
/// a doodle, a coloured band.
void _tCards(_Pic p) {
  for (var i = 0; i < 4; i++) {
    final x0 = i * 32;
    p.rect(x0, 0, x0 + 31, 47, [_white, 0xFFF8E4A0, 0xFFC8E8F8, 0xFFF8C8D8][i]);
    p.rect(x0, 0, x0 + 31, 4, [_red, _teal, _violet, _orange][i]);
    for (var y = 12; y < 46; y += 6) {
      p.rect(x0 + 2, y, x0 + 29, y, _lineBlue);
    }
    for (var y = 10; y < 40; y += 6) {
      p.rect(x0 + 3, y, x0 + 3 + 8 + _hash(i, y, 2) % 18, y, _ballpoint);
    }
  }
}

/// A cassette box's end seen through its plastic: the cassette's edge.
void _tEnd(_Paint p) {
  p.grain('acrylic', 0.15);
  p.box(1, 2, p.w - 2, p.h - 3, -0.45);
  for (var x = 1; x < p.w - 1; x++) {
    p.add(x, p.h ~/ 2, -0.2);
  }
}

// --------------------------------------------------- home computer

/// The keys' tops: a 16 × 5 grid of 16-texel caps, each its legend.
const kbCols = 16, kbRows = 5;
const kbLegends = ['1234567890-=', 'QWERTYUIOP', 'ASDFGHJKL;', 'ZXCVBNM,./'];

void _kbKeys(_Pic p) {
  for (var r = 0; r < kbRows; r++) {
    for (var c = 0; c < kbCols; c++) {
      final x0 = c * 16, y0 = r * 16;
      // (Row 4: the coloured function keys, the wide keys, the space.)
      final fn = r == 4 && c < 4;
      final cap = fn ? [_red, _yellow, _sky, _lime][c] : 0xFF3A3842;
      p.rect(x0, y0, x0 + 15, y0 + 15, cap);
      p.rect(x0, y0, x0 + 15, y0, 0xFF5A5864);
      p.rect(x0, y0 + 15, x0 + 15, y0 + 15, 0xFF1E1C24);
      final legend = r < 4 && c < kbLegends[r].length
          ? kbLegends[r][c]
          : (fn ? 'F${c + 1}' : '');
      if (legend.isNotEmpty) {
        p.print(_small, legend, x0 + 8, y0 + 8, fn ? _ink : 0xFFE8E4DC);
      }
    }
  }
  // Wide keys: RETURN, SHIFT (caps two keys wide), the space bar.
  for (final (x0, x1) in const [(88, 119), (136, 167)]) {
    p.rect(x0, 64, x1, 79, 0xFF3A3842);
    p.rect(x0, 64, x1, 64, 0xFF5A5864);
    p.rect(x0, 79, x1, 79, 0xFF1E1C24);
  }
  p.print(_small, 'RETURN', 104, 72, 0xFFE8E4DC);
  p.print(_small, 'SHIFT', 152, 72, 0xFFE8E4DC);
}

/// The plate round the keys: our make in a band of colour, the stripe.
void _kbPlate(_Pic p) {
  p.rect(0, 0, p.w - 1, p.h - 1, 0xFF2A2830);
  for (var i = 0; i < 4; i++) {
    p.rect(150 + i * 6, 2, 153 + i * 6, 11, [_red, _orange, _yellow, _teal][i]);
  }
  p.print(_arcade, 'KOBOLT 48', 8, 7, 0xFFE8E4DC, centre: false);
  p.print(_small, 'PERSONAL COMPUTER', 100, 7, 0xFF9A96A4);
}

/// The monitor's bezel (300 × 270 mm over 120 × 108): beige, a badge,
/// the knobs' labels.
void _monFront(_Pic p) {
  p.rect(0, 0, 119, 107, 0xFFE6DCC4);
  p.rect(6, 94, 38, 101, 0xFF2A2830);
  p.print(_small, 'KOBOLT', 22, 98, 0xFFE6DCC4);
  for (var i = 0; i < 3; i++) {
    p.rect(42 + i * 4, 96, 44 + i * 4, 99, [_red, _yellow, _teal][i]);
  }
  p.print(_small, 'BRIGHT', 84, 104, 0xFF8A7E6C);
  p.disc(112, 97, 2, _lime);
}

/// The screen: our BASIC's start-up in green.
void _screenBasic(_Pic p) {
  p.rect(0, 0, 159, 119, 0xFF0E2A16);
  const lines = [
    'KOBOLT 48 BASIC 1.2',
    '38911 BYTES FREE',
    'READY.',
    '10 PRINT "HELLO"',
    '20 GOTO 10',
    'RUN',
    'HELLO',
    'HELLO',
    'HELLO',
  ];
  for (final (i, l) in lines.indexed) {
    p.print(_small, l, 6, 10 + i * 11, _phosphor, centre: false);
  }
  p.rect(6, 106, 10, 112, _phosphor);
  _scanlines(p);
}

/// The screen: a game of our own (a hero on platforms, coins, a score).
void _screenGame(_Pic p) {
  p.rect(0, 0, 159, 119, 0xFF2A3A9C);
  for (var i = 0; i < 20; i++) {
    p.set(_hash(i, 1, 5) % 160, 14 + _hash(i, 2, 5) % 50, _white);
  }
  for (final (x0, y0, w) in const [(0, 100, 160), (20, 74, 40), (96, 56, 44)]) {
    p.rect(x0, y0, x0 + w - 1, y0 + 6, 0xFFC86A2A);
    for (var x = x0; x < x0 + w; x += 8) {
      p.rect(x, y0, x, y0 + 6, 0xFF7A3A18);
    }
    p.rect(x0, y0, x0 + w - 1, y0, _lime);
  }
  for (final x in [28.0, 40.0, 106.0, 118.0, 130.0]) {
    p.disc(x, x < 60 ? 66 : 48, 2.5, _yellow);
  }
  // The hero: a round head, a body, legs.
  p.rect(70, 88, 77, 95, _red);
  p.disc(73.5, 84, 4, 0xFFF0C8A0);
  p.rect(70, 96, 71, 99, _ink);
  p.rect(76, 96, 77, 99, _ink);
  p.print(_small, 'SCORE 004200', 6, 8, _white, centre: false);
  p.print(_small, 'x3', 146, 8, _yellow);
  _scanlines(p);
}

void _scanlines(_Pic p) {
  for (var y = 1; y < p.h; y += 2) {
    for (var x = 0; x < p.w; x++) {
      p.shade(x, y, -0.12);
    }
  }
}

/// The monitor's cabinet (grey, tinted): vent slots.
void _monBack(_Paint p) {
  p.grain('plastic', 0.2);
  for (var y = 6; y < p.h - 6; y += 4) {
    p.box(8, y, p.w - 9, y, -0.4);
  }
}

/// The data recorder's top (190 × 130 mm over 128 × 88): the cassette
/// door's window with a tape in it, the counter, the keys' names.
void _recTop(_Pic p, bool b) {
  p.rect(0, 0, 127, 87, 0xFFE6DCC4);
  p.rect(14, 8, 113, 58, 0xFF3A3842);
  // The cassette behind the door's smoke window.
  p.rect(20, 14, 107, 52, b ? 0xFFF0EAD8 : 0xFF2C2A34);
  p.rect(24, 18, 103, 40, b ? _orange : _white);
  p.print(
    _hand,
    b ? 'ARCADE 2' : 'Space duel',
    64,
    24,
    b ? _white : _ballpoint,
  );
  p.rect(38, 28, 89, 38, 0xFF4A2C20);
  p.disc(48, 33, 4, _white);
  p.disc(79, 33, 4, _white);
  for (var y = 14; y < 53; y++) {
    for (var x = 20; x < 108; x++) {
      p.shade(x, y, -0.2);
      if ((x - y * 0.8 - 30).abs() < 2) p.shade(x, y, 0.25);
    }
  }
  // The counter and our make.
  p.rect(16, 66, 40, 76, _ink);
  for (var i = 0; i < 3; i++) {
    p.print(_small, '${[0, 4, 7][i]}', 21 + i * 7, 71, _white);
  }
  p.print(_small, 'KOBOLT DATA DECK', 84, 71, 0xFF6A5E50);
}

/// The recorder's keys' fronts: their names.
void _recKeys(_Pic p) {
  const names = ['REC', 'PLAY', 'REW', 'FF', 'STOP', 'EJ'];
  for (var i = 0; i < 6; i++) {
    final x0 = i * 24;
    p.rect(x0, 0, x0 + 23, 15, i == 0 ? _red : 0xFF3A3842);
    p.rect(x0, 0, x0, 15, 0xFF1E1C24);
    p.print(_small, names[i], x0 + 12, 8, _white);
  }
}

// ----------------------------------------------------------- CD racks

/// CD spines (16 rows, 142 × 10.4 mm each over 128 × 8): made-up bands'
/// names on coloured spines; [b]: another shelf's.
const cdSpineRows = 16;
const _bands = [
  'NEON DRIFT',
  'LAVA CLUB',
  'PIXEL MOTEL',
  'VELVET ATLAS',
  'KOI POND',
  'TIDE RADIO',
  'MOTH LAMP',
  'BRASS ECHO',
  'DUNE CLUB',
  'OCTO FUNK',
  'LOW ORBIT',
  'CHROME BAY',
  'RED KITE',
  'SODA PALACE',
  'ZERO HOUR',
  'PAPER TIGER',
];

void _cdSpines(_Pic p, bool b) {
  const cols = [
    0xFF1E1C24,
    _white,
    _red,
    _yellow,
    _navy,
    _teal,
    _pink,
    _orange,
    _violet,
    _lime,
    0xFF8A8C94,
    _sky,
  ];
  for (var i = 0; i < cdSpineRows; i++) {
    final k = b ? (i * 7 + 3) % cdSpineRows : i;
    final bg = cols[(k * 5 + (b ? 2 : 0)) % cols.length];
    final light = bg == _white || bg == _yellow || bg == _lime || bg == _sky;
    p.rect(0, i * 8, 127, i * 8 + 7, bg);
    p.rect(0, i * 8, 10, i * 8 + 7, 0xFF3A3A42);
    p.print(
      _small,
      _bands[k],
      16,
      i * 8 + 4,
      light ? _ink : _white,
      centre: false,
    );
    p.rect(112, i * 8 + 2, 120, i * 8 + 5, cols[(k + 3) % cols.length]);
  }
}

/// Covers seen through a jewel case's lid (four, 2 × 2 over 128):
/// simple shapes of our own.
void _cdCovers(_Pic p) {
  p.rect(0, 0, 63, 63, _navy);
  p.disc(32, 30, 18, _orange);
  for (var y = 40; y < 64; y += 4) {
    p.rect(0, y, 63, y, _pink);
  }
  p.rect(64, 0, 127, 63, _yellow);
  for (var i = 0; i < 5; i++) {
    p.disc(
      80.0 + i * 8,
      20.0 + i * 7,
      6,
      [_red, _teal, _violet, _pink, _ink][i],
    );
  }
  p.rect(0, 64, 63, 127, _teal);
  p.poly([(8, 120), (32, 72), (56, 120)], _white);
  p.rect(64, 64, 127, 127, _ink);
  p.bands([_red, _orange, _yellow], 60, 0.8, 4);
}

// ------------------------------------------------------------- textures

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

/// The storage media's and old tech's pictures, by id.
final storageTextures = <String, RoomTexture>{
  for (final t in [
    _g('sg_sleeve', 64, 64, 0xC8, _sleeve),
    _c('sg_oxide', 16, 48, _oxide, _oxideSlot, photo: 'plastic'),
    _c('sg_f8LabelA', 128, 56, _paper, _f8Hand),
    _c('sg_f8LabelB', 128, 56, _navy, _f8Print),
    _c('sg_f5LabelA', 128, 45, _paper, _f5Hand),
    _c('sg_f5LabelB', 128, 45, _violet, _f5Print),
    _g('sg_f35Shell', 64, 64, 0xC8, _f35Shell),
    _g('sg_shutter', 64, 48, 0xD0, _shutter),
    _g('sg_shutterPlain', 32, 16, 0xD0, (p) => _shutter(p, window: false)),
    _g('sg_shutterPill', 48, 32, 0xD0, (p) => _shutter(p, pill: true)),
    _c('sg_f35LabelA', 112, 76, _white, _f35Print),
    _c('sg_f35LabelB', 112, 76, _paper, _f35Hand),
    _c('sg_media', 64, 64, 0xFF2A2024, _media, photo: 'plastic'),
    _c('sg_fBoxA', fBoxW, fBoxH, _navy, (p) => _fBox(p, false), photo: 'board'),
    _c('sg_fBoxB', fBoxW, fBoxH, _teal, (p) => _fBox(p, true), photo: 'board'),
    _g('sg_fBoxIn', 32, 16, 0xA0, _fBoxIn),
    _c('sg_mdLabelA', 96, 48, _paper, _mdHand),
    _c('sg_mdLabelB', 96, 48, _yellow, _mdPrint),
    _c('sg_mdDisc', 64, 64, 0xFFC8CCD4, _mdDisc, photo: 'acrylic'),
    _g('sg_dcShell', 64, 64, 0xC8, _dcShell),
    _c('sg_dcArtA', 128, 96, _ink, _dcRocket),
    _c('sg_dcArtB', 128, 96, _sky, _dcPirate),
    _c('sg_gcArtA', 128, 80, _yellow, _gcDrako),
    _c('sg_gcArtB', 128, 80, _sky, _gcKart),
    _c('sg_gcPins', 128, 24, 0xFF2A2830, _gcPins, photo: 'plastic'),
    _g('sg_bcShell', 64, 64, 0xC8, _bcShell),
    _c('sg_bcLabelA', 128, 54, _white, _bcPrint),
    _c('sg_bcLabelB', 128, 54, _tape, _bcHand),
    _c('sg_dtWindow', 64, 48, 0xFF3E3A46, _dtWindow, photo: 'acrylic'),
    _c('sg_dtLabelA', 128, 24, _white, _dtPrint),
    _c('sg_dtLabelB', 128, 24, _tape, _dtHand),
    _g('sg_dtEnd', 64, 12, 0xC8, _dtEnd),
    _g('sg_plastic', 32, 32, 0xC8, (p) => p.grain('plastic', 0.22)),
    _c('sg_mcLabelA', 80, 28, _paper, _mcHand),
    _c('sg_mcLabelB', 80, 28, _teal, _mcPrint),
    _g('sg_reelPack', 64, 64, 0xC8, _reelPack),
    _g('sg_hdTop', 128, 88, 0xC8, _hdTop),
    _c('sg_hdLabelA', 96, 68, _white, _hdPrint),
    _c('sg_hdLabelB', 96, 68, _white, _hdHand),
    _g('sg_hdSide', 128, 16, 0xC8, _hdSide),
    _c('sg_hdBack', 128, 24, 0xFFB8BCC4, _hdBack, photo: 'silver_chrome'),
    _c('sg_pcb', 128, 88, _green, _pcb, photo: 'plastic'),
    _g('sg_beigeTop', 64, 64, 0xC8, _beigeTop),
    _c(
      'sg_d5FrontA',
      128,
      50,
      0xFFE4D8BC,
      (p) => _d5Front(p, false),
      photo: 'plastic',
    ),
    _c(
      'sg_d5FrontB',
      128,
      50,
      0xFFE4D8BC,
      (p) => _d5Front(p, true),
      photo: 'plastic',
    ),
    _c(
      'sg_cdFrontA',
      128,
      44,
      0xFFE8E0CC,
      (p) => _cdFront(p, false),
      photo: 'plastic',
    ),
    _c(
      'sg_cdFrontB',
      128,
      44,
      0xFFE8E0CC,
      (p) => _cdFront(p, true),
      photo: 'plastic',
    ),
    _g('sg_cdFlap', 64, 16, 0xC8, _cdFlap),
    _g('sg_board', 32, 32, 0xC8, _board),
    _c('sg_carton', 160, 60, 0xFFC8A070, _cartonSide, photo: 'board', k: 0.12),
    _c('sg_tSpinesA', 128, 96, _white, (p) => _tSpines(p, false)),
    _c('sg_tSpinesB', 128, 96, _white, (p) => _tSpines(p, true)),
    _c('sg_tCards', 128, 48, _white, _tCards),
    _g('sg_tEnd', 16, 32, 0xC8, _tEnd),
    _c('sg_kbKeys', 256, 80, 0xFF3A3842, _kbKeys, photo: 'plastic'),
    _c('sg_kbPlate', 192, 14, 0xFF2A2830, _kbPlate, photo: 'plastic'),
    _c('sg_monFront', 120, 108, 0xFFE6DCC4, _monFront, photo: 'plastic'),
    _c(
      'sg_screenA',
      160,
      120,
      0xFF0E2A16,
      _screenBasic,
      photo: 'acrylic',
      k: 0.03,
    ),
    _c(
      'sg_screenB',
      160,
      120,
      0xFF2A3A9C,
      _screenGame,
      photo: 'acrylic',
      k: 0.03,
    ),
    _g('sg_monBack', 64, 64, 0xC8, _monBack),
    _c(
      'sg_recTopA',
      128,
      88,
      0xFFE6DCC4,
      (p) => _recTop(p, false),
      photo: 'plastic',
    ),
    _c(
      'sg_recTopB',
      128,
      88,
      0xFFE6DCC4,
      (p) => _recTop(p, true),
      photo: 'plastic',
    ),
    _c('sg_recKeys', 144, 16, 0xFF3A3842, _recKeys, photo: 'plastic'),
    _c(
      'sg_spinesA',
      128,
      128,
      _ink,
      (p) => _cdSpines(p, false),
      photo: 'acrylic',
    ),
    _c(
      'sg_spinesB',
      128,
      128,
      _ink,
      (p) => _cdSpines(p, true),
      photo: 'acrylic',
    ),
    _c('sg_covers', 128, 128, _ink, _cdCovers, photo: 'acrylic'),
    _g('sg_wood', 64, 64, 0xC8, _wood),
  ])
    t.id: t,
};

/// Wood veneer: long grain lines, a knot.
void _wood(_Paint p) {
  p.grain('board', 0.15);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final w = math.sin(y * 0.35 + math.sin(x * 0.08) * 2.4);
      if (w > 0.7) p.add(x, y, -0.22);
      if (w < -0.85) p.add(x, y, 0.1);
    }
  }
}
