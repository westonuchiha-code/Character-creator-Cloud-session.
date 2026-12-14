/// The transparent tech's pictures ([cleartechTextures], spread into
/// roomTextures): plastic, rubber and grilles, key tops (phone keypads
/// and a keyboard), a d-pad, a mouse's top, speaker cones and ribbed
/// wheels (grey pictures: the part's colour tints them, over the grain
/// of the owner's photo tiles), and the colour pictures that keep their
/// own colours: LCDs, TV and computer screens, a word processor's lines,
/// a disposable camera's card wrapper, a lens, a flash window, a green
/// circuit board and a camera's frame counter.
///
/// Our own pixel pictures only: no real menu, game, program or make.
/// Words are typed plainly in font_kit's Small font (the word
/// processor's lines, key letters) or its Arcade font (FILM, PARTY: no
/// S, G or W in big Arcade text).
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

  void disc(double cx, double cy, double r, double v) {
    for (var y = (cy - r - 1).floor(); y <= (cy + r + 1).ceil(); y++) {
      for (var x = (cx - r - 1).floor(); x <= (cx + r + 1).ceil(); x++) {
        final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
        if (d <= r) put(x, y, v);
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

  int get(int x, int y) => c[y * w + x];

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

  void frame(int x0, int y0, int x1, int y1, int col) {
    rect(x0, y0, x1, y0, col);
    rect(x0, y1, x1, y1, col);
    rect(x0, y0, x0, y1, col);
    rect(x1, y0, x1, y1, col);
  }

  void disc(double cx, double cy, double r, int col) {
    for (var y = (cy - r - 1).floor(); y <= (cy + r + 1).ceil(); y++) {
      for (var x = (cx - r - 1).floor(); x <= (cx + r + 1).ceil(); x++) {
        final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
        if (d <= r) set(x, y, col);
      }
    }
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
    for (
      var y = math.max(0, y0.floor());
      y <= math.min(h - 1, y1.ceil());
      y++
    ) {
      for (
        var x = math.max(0, x0.floor());
        x <= math.min(w - 1, x1.ceil());
        x++
      ) {
        var odd = false;
        for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
          final (xi, yi) = pts[i];
          final (xj, yj) = pts[j];
          if ((yi > y) != (yj > y) &&
              x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
            odd = !odd;
          }
        }
        if (odd) set(x, y, col);
      }
    }
  }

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

  /// [text] in [font], each dot [sx] × [sy], its ink's middle at ([x],
  /// [y]) (or its left end: [centre] false).
  void print(
    PixelFont font,
    String text,
    int x,
    int y,
    int col, {
    int sx = 1,
    int sy = 1,
    bool centre = true,
  }) {
    final (ink, iw, ih) = _inked(font, text);
    final ox = centre ? x - iw * sx ~/ 2 : x, oy = y - ih * sy ~/ 2;
    for (var j = 0; j < ih * sy; j++) {
      for (var i = 0; i < iw * sx; i++) {
        if (ink[(j ~/ sy) * iw + i ~/ sx]) set(ox + i, oy + j, col);
      }
    }
  }

  /// A line of text set on a baseline-ish top row [y] from [x] (no
  /// cropping of its height: letters keep their places).
  void type(PixelFont font, String text, int x, int y, int col) {
    final buf = PixelBuffer(w, 16);
    font.draw(buf, text, 0, 0, style: const PixelTextStyle(color: 0xFF000000));
    for (var j = 0; j < 16; j++) {
      for (var i = 0; i < w; i++) {
        if (buf.at(i, j) >>> 24 != 0) set(x + i, y + j, col);
      }
    }
  }

  /// Every other row a little darker (a tube's lines).
  void scanlines(double k) {
    for (var y = 1; y < h; y += 2) {
      for (var x = 0; x < w; x++) {
        shade(x, y, -k);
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

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// A grey picture [id], painted in light steps by [paint] round [base].
RoomTexture _g(String id, int w, int h, void Function(_Paint p) paint) =>
    RoomTexture.made(id, w, h, () {
      final p = _Paint(w, h);
      paint(p);
      final base = _grey(0xC8);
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
RoomTexture _c(
  String id,
  int w,
  int h,
  int bg,
  void Function(_Pic p) paint, {
  String photo = 'plastic',
  double k = 0.04,
}) => RoomTexture.made(id, w, h, () {
  final p = _Pic(w, h, bg);
  paint(p);
  return p.finish(photo, k);
});

// ------------------------------------------------------- grey pictures

/// Moulded plastic: the plastic tile's grain, faint (smooth plastic).
void _shell(_Paint p) => p.grain('plastic', 0.07);

void _rubber(_Paint p) => p.grain('rubber', 0.15);

/// A grille's round holes in rows (laid once over a plate).
void _grille(_Paint p) {
  p.grain('plastic', 0.15);
  for (var y = 2; y < p.h - 1; y += 3) {
    for (var x = (y ~/ 3).isOdd ? 3 : 2; x < p.w - 1; x += 3) {
      p.put(x, y, -0.85);
      p.add(x + 1, y + 1, 0.12);
    }
  }
}

/// Slots across (an earpiece, a mic, vents laid once).
void _slots(_Paint p) {
  p.grain('plastic', 0.15);
  for (var y = 1; y < p.h - 1; y += 2) {
    p.box(2, y, p.w - 3, y, -0.8);
  }
}

/// Vent slots, tiled (a set's back).
void _vents(_Paint p) {
  p.grain('plastic', 0.2);
  for (var y = 2; y < p.h; y += 4) {
    for (final x0 in [2, 18]) {
      p.box(x0, y, x0 + 11, y, -0.75);
      p.box(x0, y + 1, x0 + 11, y + 1, 0.12);
    }
  }
}

/// A phone's keypad: 3 × 4 keys of 12 texels, a digit (or * #) each.
void _keypad(_Paint p) {
  p.grain('rubber', 0.12);
  const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'];
  for (var i = 0; i < 12; i++) {
    final cx = (i % 3) * 12 + 6, cy = (i ~/ 3) * 12 + 6;
    p.print(_small, keys[i], cx, cy, -0.85);
    // (A soft rim round each key top.)
    for (var t = 0; t < 12; t++) {
      p.add((i % 3) * 12 + t, (i ~/ 3) * 12, 0.15);
      p.add((i % 3) * 12 + t, (i ~/ 3) * 12 + 11, -0.15);
    }
  }
}

/// The keyboard's key tops: [kbdKeys] (rows of letters), 8 texels each.
const kbdRows = ['1234567890-', 'QWERTYUIOP', 'ASDFGHJKL;', 'ZXCVBNM,./'];

void _kbd(_Paint p) {
  p.grain('plastic', 0.12);
  for (var r = 0; r < 5; r++) {
    for (var c = 0; c < 13; c++) {
      final x0 = c * 8, y0 = r * 8;
      p.box(x0, y0, x0 + 7, y0, 0.18);
      p.box(x0, y0 + 7, x0 + 7, y0 + 7, -0.18);
      if (r < kbdRows.length && c < kbdRows[r].length) {
        p.print(_small, kbdRows[r][c], x0 + 4, y0 + 4, -0.85);
      }
    }
  }
}

/// A d-pad's top: a dimple and four arrows.
void _dpad(_Paint p) {
  p.grain('rubber', 0.12);
  p.disc(11.5, 11.5, 2.5, -0.35);
  for (var i = 0; i < 3; i++) {
    p.box(11 - i, 2 + i, 12 + i, 2 + i, -0.6);
    p.box(11 - i, 21 - i, 12 + i, 21 - i, -0.6);
    p.box(2 + i, 11 - i, 2 + i, 12 + i, -0.6);
    p.box(21 - i, 11 - i, 21 - i, 12 + i, -0.6);
  }
}

/// A mouse's top seen from above (the front at its bottom): the split
/// between its two buttons and their back edge.
void _mouseTop(_Paint p) {
  p.grain('plastic', 0.07);
  final mid = p.w ~/ 2;
  for (var y = p.h * 45 ~/ 100; y < p.h; y++) {
    p.put(mid, y, -0.8);
    p.add(mid + 1, y, 0.15);
  }
  for (var x = 0; x < p.w; x++) {
    final dx = (x - mid) / mid;
    final y = (p.h * 0.45 + dx * dx * p.h * 0.08).round();
    p.put(x, y, -0.7);
    p.add(x, y - 1, 0.12);
  }
}

/// Ribs round a wheel (tiled).
void _ribs(_Paint p) {
  for (var x = 0; x < p.w; x += 2) {
    p.box(x, 0, x, p.h - 1, -0.5);
  }
}

/// A speaker cone from the front: ridged rings out from its middle.
void _cone(_Paint p) {
  p.grain('board', 0.3);
  final c = (p.w - 1) / 2;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d.round() % 4 == 0) p.add(x, y, -0.25);
    }
  }
}

// ----------------------------------------------------- colour pictures

const _lcdBg = 0xFF9CB496, _lcdInk = 0xFF26342C, _lcdDim = 0xFF8AA286;

/// An LCD's glass: a darker frame row, faint unlit segments.
void _lcdBase(_Pic p) {
  p.frame(0, 0, p.w - 1, p.h - 1, _lcdDim);
}

/// Seven-segment digits [s] from ([x], [y]), each 5 × 9 texels.
void _segDigits(_Pic p, String s, int x, int y, int col) {
  const seg = {
    '0': 'abcdef',
    '1': 'bc',
    '2': 'abdeg',
    '3': 'abcdg',
    '4': 'bcfg',
    '5': 'acdfg',
    '6': 'acdefg',
    '7': 'abc',
    '8': 'abcdefg',
    '9': 'abcdfg',
  };
  for (final ch in s.split('')) {
    if (ch == ':') {
      p.set(x + 1, y + 2, col);
      p.set(x + 1, y + 6, col);
      x += 3;
      continue;
    }
    final on = seg[ch] ?? '';
    if (on.contains('a')) p.rect(x + 1, y, x + 3, y, col);
    if (on.contains('b')) p.rect(x + 4, y + 1, x + 4, y + 3, col);
    if (on.contains('c')) p.rect(x + 4, y + 5, x + 4, y + 7, col);
    if (on.contains('d')) p.rect(x + 1, y + 8, x + 3, y + 8, col);
    if (on.contains('e')) p.rect(x, y + 5, x, y + 7, col);
    if (on.contains('f')) p.rect(x, y + 1, x, y + 3, col);
    if (on.contains('g')) p.rect(x + 1, y + 4, x + 3, y + 4, col);
    x += 7;
  }
}

void _bars(_Pic p, int x, int y, int n, int col) {
  for (var i = 0; i < n; i++) {
    p.rect(x + i * 3, y - i * 2, x + i * 3 + 1, y, col);
  }
}

void _battery(_Pic p, int x, int y, int col) {
  p.frame(x, y, x + 8, y + 4, col);
  p.rect(x + 9, y + 1, x + 9, y + 3, col);
  p.rect(x + 2, y + 2, x + 6, y + 2, col);
}

void _envelope(_Pic p, int x, int y, int col) {
  p.frame(x, y, x + 10, y + 6, col);
  p.line(x.toDouble(), y.toDouble(), x + 5, y + 4, col);
  p.line(x + 10, y.toDouble(), x + 5, y + 4, col);
}

void _heart(_Pic p, double cx, double cy, double r, int col) {
  p.disc(cx - r * 0.55, cy - r * 0.2, r * 0.6, col);
  p.disc(cx + r * 0.55, cy - r * 0.2, r * 0.6, col);
  p.poly([(cx - r * 1.12, cy), (cx + r * 1.12, cy), (cx, cy + r * 1.2)], col);
}

/// The cordless handset's LCD: signal bars, the time, a battery.
void _lcdCordA(_Pic p) {
  _lcdBase(p);
  _bars(p, 3, 8, 4, _lcdInk);
  _battery(p, 36, 3, _lcdInk);
  _segDigits(p, '12:45', 7, 12, _lcdInk);
}

/// ...or a handset icon and a new message.
void _lcdCordB(_Pic p) {
  _lcdBase(p);
  // (A handset: two ear cups and a handle.)
  p.rect(6, 8, 9, 11, _lcdInk);
  p.rect(18, 8, 21, 11, _lcdInk);
  p.rect(8, 6, 19, 7, _lcdInk);
  _envelope(p, 28, 8, _lcdInk);
  _segDigits(p, '3', 41, 7, _lcdInk);
}

/// The pager: a number and the time.
void _lcdPagerA(_Pic p) {
  _lcdBase(p);
  _segDigits(p, '5550142', 3, 3, _lcdInk);
  _bars(p, 54, 12, 2, _lcdInk);
  p.rect(3, 15, 60, 15, _lcdDim);
}

/// ...or a heart and a smile.
void _lcdPagerB(_Pic p) {
  _lcdBase(p);
  _heart(p, 14, 8, 4.5, _lcdInk);
  // (A smile.)
  p.disc(32, 9, 6, _lcdInk);
  p.disc(32, 9, 4.6, _lcdBg);
  p.rect(30, 7, 30, 7, _lcdInk);
  p.rect(34, 7, 34, 7, _lcdInk);
  p.rect(30, 11, 34, 11, _lcdInk);
  _envelope(p, 46, 5, _lcdInk);
}

/// A TV picture: a sunset over the sea between two hills.
void _tvSunset(_Pic p) {
  const sky = [0xFF3A2470, 0xFF6A2C88, 0xFFB03C80, 0xFFE8605C, 0xFFF4A04A];
  for (var y = 0; y < 28; y++) {
    p.rect(0, y, p.w - 1, y, sky[(y * sky.length) ~/ 28]);
  }
  p.disc(32, 26, 8, 0xFFFFD860);
  for (var y = 28; y < p.h; y++) {
    p.rect(0, y, p.w - 1, y, y.isEven ? 0xFF2A4C8C : 0xFF24407A);
    final w = (10 - (y - 28) * 0.3).round();
    if (w > 1 && y.isOdd) p.rect(32 - w ~/ 2, y, 32 + w ~/ 2, y, 0xFFF4B850);
  }
  p.poly([(0, 28), (0, 16), (8, 13), (18, 20), (24, 28)], 0xFF241A40);
  p.poly([(40, 28), (50, 17), (58, 15), (64, 19), (64, 28)], 0xFF241A40);
  p.scanlines(0.12);
}

/// Snow: no station.
void _tvStatic(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final v = 0x50 + _hash(x, y, 7) % 0xA0;
      p.set(x, y, _grey(v));
    }
  }
  p.scanlines(0.1);
}

/// Colour bars.
void _tvBars(_Pic p) {
  const bars = [
    0xFFC8C8C8,
    0xFFC8C820,
    0xFF20C8C8,
    0xFF20C820,
    0xFFC820C8,
    0xFFC82020,
    0xFF2020C8,
  ];
  for (var i = 0; i < bars.length; i++) {
    final x0 = i * p.w ~/ bars.length, x1 = (i + 1) * p.w ~/ bars.length - 1;
    p.rect(x0, 0, x1, p.h * 2 ~/ 3, bars[i]);
    p.rect(x0, p.h * 2 ~/ 3 + 1, x1, p.h - 1, bars[bars.length - 1 - i]);
  }
  p.rect(0, p.h - 8, p.w - 1, p.h - 1, 0xFF181820);
  p.rect(p.w ~/ 3, p.h - 8, p.w ~/ 2, p.h - 1, 0xFFE8E8E8);
  p.scanlines(0.1);
}

/// A computer's desktop: our own icons on teal, a little paint window.
void _pcDesk(_Pic p) {
  const ink = 0xFF101418;
  for (var i = 0; i < 3; i++) {
    final y = 4 + i * 13;
    switch (i) {
      case 0: // A folder.
        p.rect(4, y + 1, 7, y + 2, 0xFFE8C040);
        p.rect(4, y + 3, 13, y + 9, 0xFFF4D050);
        p.frame(4, y + 3, 13, y + 9, 0xFF8A6A18);
      case 1: // A page.
        p.rect(5, y, 12, y + 9, 0xFFF4F4F4);
        for (var r = y + 2; r < y + 9; r += 2) {
          p.rect(6, r, 11, r, 0xFF8A8A9A);
        }
      default: // A bin.
        p.rect(5, y + 2, 12, y + 9, 0xFFB8BCC8);
        p.rect(4, y, 13, y + 1, 0xFF9CA0AC);
        for (var x = 6; x < 12; x += 2) {
          p.rect(x, y + 3, x, y + 8, 0xFF7A7E8C);
        }
    }
  }
  // The window: a title bar, a picture of hills in it.
  p.rect(20, 6, 58, 38, 0xFFD8D8E0);
  p.rect(20, 6, 58, 9, 0xFF3A58C8);
  p.rect(55, 7, 57, 8, 0xFFE84040);
  p.rect(23, 12, 55, 35, 0xFF8CD0F4);
  p.poly([
    (23, 35),
    (23, 26),
    (32, 20),
    (42, 28),
    (55, 22),
    (55, 35),
  ], 0xFF48A848);
  p.disc(48, 16, 3, 0xFFFFE060);
  p.frame(20, 6, 58, 38, ink);
  // The pointer.
  p.poly([
    (44, 30),
    (44, 39),
    (46.5, 36.5),
    (49, 41),
    (50, 40.5),
    (48, 36),
    (51, 36),
  ], 0xFFF8F8F8);
  p.scanlines(0.08);
}

/// A platform game of our own: a little hero, blocks, coins.
void _pcGame(_Pic p) {
  // Dusk over teal hills: a stone ledge, three gems, a round green hero.
  for (var y = 0; y < p.h; y++) {
    p.rect(
      0,
      y,
      p.w - 1,
      y,
      y < 14
          ? 0xFF2A1E58
          : y < 26
          ? 0xFF54307A
          : 0xFFB0507A,
    );
  }
  for (final (x, y) in [
    (5, 4),
    (19, 9),
    (33, 3),
    (50, 7),
    (58, 12),
    (44, 15),
  ]) {
    p.rect(x, y, x, y, 0xFFF8F0C8);
  }
  p.disc(50, 8, 4, 0xFFF8E8A8);
  for (var x = 0; x < p.w; x++) {
    final top = (33 + 3 * math.sin(x / 7.0) + 2 * math.sin(x / 3.1)).round();
    p.rect(x, top, x, p.h - 1, 0xFF1E8A84);
  }
  p.rect(0, 41, p.w - 1, p.h - 1, 0xFF3A3448);
  p.rect(0, 41, p.w - 1, 41, 0xFF8A84A0);
  for (var x = 3; x < p.w; x += 9) {
    p.rect(x, 44, x + 4, 44, 0xFF4E4860);
  }
  // The ledge.
  p.rect(30, 26, 51, 29, 0xFF8A84A0);
  p.rect(30, 29, 51, 29, 0xFF5A5470);
  for (final (i, c) in [0xFFF85878, 0xFF58D8F8, 0xFFF8D030].indexed) {
    final x = 34 + i * 6;
    p.rect(x, 21, x + 2, 23, c);
    p.rect(x + 1, 20, x + 1, 24, c);
  }
  // The hero.
  p.disc(14.5, 36.5, 4, 0xFF6CD848);
  p.rect(13, 35, 13, 36, 0xFF182018);
  p.rect(16, 35, 16, 36, 0xFF182018);
  p.rect(11, 40, 12, 40, 0xFF2E7A28);
  p.rect(16, 40, 17, 40, 0xFF2E7A28);
  p.scanlines(0.08);
}

/// The word processor's lines (3 of up to ~45 letters, 9 texels apart).
void _wpLines(_Pic p, List<String> lines, int cursorLine) {
  _lcdBase(p);
  for (final (i, s) in lines.indexed) {
    p.type(_small, s, 3, i * 9 - 1, _lcdInk);
  }
  final (_, iw, _) = _inked(_small, lines[cursorLine]);
  final y = cursorLine * 9 + 8;
  p.rect(5 + iw, y, 8 + iw, y, _lcdInk);
}

void _wpDiary(_Pic p) => _wpLines(p, const [
  'Dear diary, the rain stopped at last.',
  'Rode my bike down to the lake and back.',
  'Tomorrow: fix the tape deck',
], 2);

void _wpList(_Pic p) => _wpLines(p, const [
  'TO DO: return the video by Friday',
  '- tape the late show',
  '- call Dad after 6',
], 2);

/// A disposable camera's card wrapper, round its middle: the front
/// panel (top rows: [wrapFront] of it), then the bottom, back and top.
const wrapFront = 0.29;

void _wrap(
  _Pic p,
  int band,
  int stripe,
  int ink,
  int strip,
  String word,
  void Function(_Pic p, int y1) art,
) {
  final y1 = (p.h * wrapFront).round();
  for (var y = y1; y < p.h; y++) {
    p.rect(0, y, p.w - 1, y, (y ~/ 4).isEven ? band : stripe);
  }
  art(p, y1);
  // (Left of the lens: the exposures; right, under the flash: the word.)
  p.print(_arcade, '27', 9, 15, ink);
  p.rect(39, y1 - 11, p.w - 1, y1 - 2, strip);
  p.print(_small, word, 51, y1 - 7, ink);
}

void _wrapSun(_Pic p) => _wrap(
  p,
  0xFFF4C020,
  0xFFE89020,
  0xFF1E1A28,
  0xFFF4F0E0,
  'FILM',
  (p, y1) {
    for (var y = 0; y < y1; y++) {
      for (var x = 0; x < p.w; x++) {
        final a = math.atan2(y - y1 * 0.5, x - p.w * 0.43);
        p.set(x, y, (a * 6 / math.pi).floor().isEven ? 0xFFE83C3C : 0xFFF4C020);
      }
    }
  },
);

void _wrapStars(_Pic p) =>
    _wrap(p, 0xFF1EB4C0, 0xFFF04C9C, 0xFFF8F4E8, 0xFF2A1458, 'PARTY', (p, y1) {
      for (var y = 0; y < y1; y++) {
        p.rect(0, y, p.w - 1, y, 0xFF5A2CA8);
      }
      for (var i = 0; i < 16; i++) {
        final h = _hash(i, 5, 19);
        final x = h % p.w, y = (h >> 8) % (y1 - 2) + 1;
        final col = [0xFFF8E040, 0xFF40E0D0, 0xFFF04C9C][i % 3];
        p.rect(x - 1, y, x + 1, y, col);
        p.rect(x, y - 1, x, y + 1, col);
      }
    });

/// A lens's glass: deep blue-violet with a bright glint.
void _lens(_Pic p) {
  final c = (p.w - 1) / 2;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      p.set(x, y, d < 3 ? 0xFF0C0A1C : (d < 6 ? 0xFF2A2458 : 0xFF3C3474));
    }
  }
  p.disc(c - 3, c - 3, 1.6, 0xFFDCE4FF);
  p.set((c + 3).round(), (c + 2).round(), 0xFF9CA8E8);
}

/// A flash window: white ridges.
void _flash(_Pic p) {
  for (var x = 0; x < p.w; x++) {
    p.rect(x, 0, x, p.h - 1, x.isEven ? 0xFFF4F2EC : 0xFFD0D2D8);
  }
  p.frame(0, 0, p.w - 1, p.h - 1, 0xFFB0B4BC);
}

/// A green circuit board: traces, pads, a few vias (tiled).
void _board(_Pic p) {
  const trace = 0xFF4CB068, pad = 0xFFD8C890, via = 0xFF1E5A34;
  for (var i = 0; i < 10; i++) {
    final h = _hash(i, 1, 77);
    final y = h % p.h, x0 = (h >> 6) % p.w, len = 6 + (h >> 12) % 14;
    for (var x = x0; x < x0 + len; x++) {
      p.set(x % p.w, y, trace);
    }
    final x1 = (x0 + len) % p.w;
    final up = (h >> 16) % 8 + 2;
    for (var y2 = y; y2 < y + up; y2++) {
      p.set(x1, y2 % p.h, trace);
    }
    p.set(x1, (y + up) % p.h, pad);
    p.set(x0 % p.w, y, pad);
  }
  for (var i = 0; i < 6; i++) {
    final h = _hash(i, 9, 31);
    p.set(h % p.w, (h >> 8) % p.h, via);
  }
}

/// A camera's frame counter: 24 in a little window.
void _counter(_Pic p) {
  p.rect(0, 0, p.w - 1, p.h - 1, 0xFF1A1820);
  p.print(_small, '24', p.w ~/ 2, p.h ~/ 2, 0xFFF4F0E4);
}

/// A compact camera's top LCD: the frame number and a flash bolt.
void _camLcd(_Pic p) {
  _lcdBase(p);
  _segDigits(p, '12', 3, 2, _lcdInk);
  p.line(20, 2, 18, 6, _lcdInk);
  p.line(18, 6, 21, 6, _lcdInk);
  p.line(21, 6, 19, 10, _lcdInk);
}

// --------------------------------------------------------------- textures

/// The disposable camera's wrappers, its swap.
const wrapFaces = ['ct_wrapSun', 'ct_wrapStars'];

/// The transparent tech's pictures, by id.
final cleartechTextures = <String, RoomTexture>{
  for (final t in [
    _g('ct_shell', 32, 32, _shell),
    _g('ct_rubber', 16, 16, _rubber),
    _g('ct_grille', 32, 16, _grille),
    _g('ct_slots', 32, 9, _slots),
    _g('ct_vents', 32, 32, _vents),
    _g('ct_keypad', 36, 48, _keypad),
    _g('ct_kbd', 104, 40, _kbd),
    _g('ct_dpad', 24, 24, _dpad),
    _g('ct_mouseTop', 32, 48, _mouseTop),
    _g('ct_ribs', 8, 8, _ribs),
    _g('ct_cone', 32, 32, _cone),
    _c('ct_lcdCordA', 48, 24, _lcdBg, _lcdCordA),
    _c('ct_lcdCordB', 48, 24, _lcdBg, _lcdCordB),
    _c('ct_lcdPagerA', 64, 18, _lcdBg, _lcdPagerA),
    _c('ct_lcdPagerB', 64, 18, _lcdBg, _lcdPagerB),
    _c('ct_tvSunset', 64, 48, 0xFF000000, _tvSunset, k: 0),
    _c('ct_tvStatic', 64, 48, 0xFF000000, _tvStatic, k: 0),
    _c('ct_tvBars', 64, 48, 0xFF000000, _tvBars, k: 0),
    _c('ct_pcDesk', 64, 48, 0xFF2A8C8C, _pcDesk, k: 0),
    _c('ct_pcGame', 64, 48, 0xFF2A1E58, _pcGame, k: 0),
    _c('ct_wpDiary', 256, 28, _lcdBg, _wpDiary, k: 0.02),
    _c('ct_wpList', 256, 28, _lcdBg, _wpList, k: 0.02),
    _c('ct_wrapSun', 64, 96, 0xFFF4C020, _wrapSun, photo: 'board', k: 0.1),
    _c('ct_wrapStars', 64, 96, 0xFF5A2CA8, _wrapStars, photo: 'board', k: 0.1),
    _c('ct_lens', 16, 16, 0xFF2A2458, _lens, k: 0),
    _c('ct_flash', 16, 8, 0xFFF4F2EC, _flash, k: 0),
    _c('ct_board', 32, 32, 0xFF2E8A4E, _board, photo: 'board', k: 0.08),
    _c('ct_counter', 12, 8, 0xFF1A1820, _counter, k: 0),
    _c('ct_camLcd', 24, 12, _lcdBg, _camLcd, k: 0),
  ])
    t.id: t,
};
