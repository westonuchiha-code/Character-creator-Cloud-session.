/// The vintage tech's pictures ([vintageTextures], spread into
/// roomTextures): plastic, wood veneer, brushed metal, grille cloth,
/// perforated metal, vent slots and knob tops (grey pictures: the part's
/// colour tints them, over the grain of the owner's photo tiles), and
/// the colour pictures that keep their own colours: a clock radio's LED
/// digits and tuning strip, oscilloscope traces, a valve radio's dial
/// glass, meter faces, VU meters, a transistor radio's round dial, tape
/// reels, a tape counter, valve glass, resistor bands, capacitor sleeves
/// and a circuit board.
///
/// Our own pixel pictures only: no real make, station or model. Words
/// and numbers are typed plainly in font_kit's Small font.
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

/// Moulded plastic: the plastic tile's grain, faint.
void _plastic(_Paint p) => p.grain('plastic', 0.07);

void _rubber(_Paint p) => p.grain('rubber', 0.15);

/// Wood veneer: the board tile's grain under long, uneven grain
/// lines (each a little different, some soft-edged) and a knot.
void _wood(_Paint p) {
  p.grain('board', 0.08);
  const f = 2 * math.pi / 64;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final w = math.sin(
        y * f * 6 +
            1.3 * math.sin(x * f + y * f * 2) +
            0.5 * math.sin(x * f * 3 + y * f) +
            (_hash(x ~/ 9, y, 2) % 3 - 1) * 0.12,
      );
      if (w > 0.82) {
        p.add(x, y, -0.17);
      } else if (w > 0.6) {
        p.add(x, y, -0.07);
      } else if (w < -0.93) {
        p.add(x, y, 0.05);
      }
    }
  }
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final dx = (x - 44) / 5.0, dy = (y - 22) / 2.5;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < 1) p.add(x, y, -0.2);
      if ((d - 1.8).abs() < 0.35) p.add(x, y, -0.1);
    }
  }
}

/// Brushed metal: the chrome tile's grain and fine streaks across.
void _brushed(_Paint p) {
  p.grain('silver_chrome', 0.18);
  for (var y = 0; y < p.h; y++) {
    final s = (_hash(0, y, 5) % 5 - 2) * 0.04;
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, s + (_hash(x ~/ 6, y, 9) % 3 - 1) * 0.03);
    }
  }
}

/// Grille cloth: a fine weave with a rib every few threads.
void _cloth(_Paint p) {
  p.grain('rib_navy', 0.12);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, (x + y) % 4 < 2 ? 0.1 : -0.1);
      if (x % 8 == 0) p.add(x, y, -0.18);
      if (x % 8 == 4) p.add(x, y, 0.08);
    }
  }
}

/// Perforated metal: rows of round holes (laid once over a plate).
void _perf(_Paint p) {
  p.grain('silver_chrome', 0.12);
  for (var y = 2; y < p.h - 1; y += 3) {
    for (var x = (y ~/ 3).isOdd ? 3 : 2; x < p.w - 1; x += 3) {
      p.put(x, y, -0.9);
      p.add(x + 1, y + 1, 0.12);
    }
  }
}

/// Vent slots across.
void _slots(_Paint p) {
  p.grain('plastic', 0.15);
  for (var y = 2; y < p.h - 1; y += 3) {
    p.box(2, y, p.w - 3, y, -0.8);
    p.box(2, y + 1, p.w - 3, y + 1, 0.1);
  }
}

/// A knob's face (laid once over it): a dished rim and a pointer line.
void _knob(_Paint p) {
  p.grain('plastic', 0.08);
  final c = (p.w - 1) / 2;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d > c - 1.5) p.add(x, y, -0.25);
      if ((d - (c - 3)).abs() < 0.6) p.add(x, y, 0.12);
    }
  }
  for (var y = 1; y < p.h ~/ 2; y++) {
    p.put(p.w ~/ 2, y, 0.85);
  }
}

/// Ribs round a knob's side (tiled).
void _ribs(_Paint p) {
  for (var x = 0; x < p.w; x += 2) {
    p.box(x, 0, x, p.h - 1, -0.45);
  }
}

/// A capacitor's sleeve along its length (v): a polarity stripe with
/// dashes, darker crimped ends.
void _sleeve(_Paint p) {
  p.grain('plastic', 0.08);
  for (var y = 0; y < p.h; y++) {
    for (var x = 2; x <= 4; x++) {
      p.put(x, y, y % 4 == 1 ? -0.5 : 0.7);
    }
  }
  p.box(0, 0, p.w - 1, 1, -0.35);
  p.box(0, p.h - 2, p.w - 1, p.h - 1, -0.35);
}

// ----------------------------------------------------- colour pictures

/// Seven-segment digits [s] from ([x], [y]), each 4k × 7k texels, the
/// unlit segments in [off] first.
void _seg(_Pic p, String s, int x, int y, int k, int col, int off) {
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
    ' ': '',
  };
  void draw(String on, int x, int c) {
    void r(int c0, int r0, int c1, int r1) =>
        p.rect(x + c0, y + r0, x + c1 - 1, y + r1 - 1, c);
    if (on.contains('a')) r(k, 0, 3 * k, k);
    if (on.contains('b')) r(3 * k, k, 4 * k, 3 * k);
    if (on.contains('c')) r(3 * k, 4 * k, 4 * k, 6 * k);
    if (on.contains('d')) r(k, 6 * k, 3 * k, 7 * k);
    if (on.contains('e')) r(0, 4 * k, k, 6 * k);
    if (on.contains('f')) r(0, k, k, 3 * k);
    if (on.contains('g')) r(k, 3 * k, 3 * k, 4 * k);
  }

  for (final ch in s.split('')) {
    if (ch == ':') {
      p.rect(x, y + 2 * k, x + k - 1, y + 3 * k - 1, col);
      p.rect(x, y + 4 * k, x + k - 1, y + 5 * k - 1, col);
      x += 2 * k;
      continue;
    }
    draw('abcdefg', x, off);
    draw(seg[ch] ?? '', x, col);
    x += 5 * k;
  }
}

const _ledOn = 0xFFFF4A36, _ledOff = 0xFF3A161C;

/// The clock radio's display: the time, a PM dot.
void _ledA(_Pic p) {
  _seg(p, '10:47', 6, 4, 3, _ledOn, _ledOff);
  p.rect(2, 5, 3, 6, _ledOn);
  p.scanlines(0.05);
}

/// ...or the alarm time, AL lit.
void _ledB(_Pic p) {
  _seg(p, ' 6:30', 6, 4, 3, _ledOn, _ledOff);
  p.print(_small, 'AL', 10, 20, _ledOn);
  p.scanlines(0.05);
}

/// The clock radio's tuning strip: FM numbers, ticks, a red pointer.
void _tune(_Pic p) {
  const ink = 0xFFC8C4BA;
  const nums = ['88', '92', '96', '100', '104', '108'];
  for (var i = 0; i < nums.length; i++) {
    final x = 8 + i * 16;
    p.print(_small, nums[i], x, 4, ink);
    p.rect(x, 9, x, 11, ink);
    if (i < nums.length - 1) {
      for (final d in [4, 8, 12]) {
        p.rect(x + d, 10, x + d, 11, ink);
      }
    }
  }
  p.rect(61, 0, 61, p.h - 1, 0xFFE83A2C);
}

const _phosphor = 0xFFA8FFB8, _glow = 0xFF3C9C64;

/// A scope's graticule: eight by eight squares, the middle lines
/// ticked.
void _graticule(_Pic p) {
  const dim = 0xFF1E3E34, tick = 0xFF2E604C;
  for (var i = 0; i <= 8; i++) {
    final v = i * 6;
    p.rect(v, 0, v, p.h - 1, dim);
    p.rect(0, v, p.w - 1, v, dim);
  }
  for (var i = 0; i < p.w; i += 2) {
    p.rect(i, 23, i, 25, tick);
    p.rect(23, i, 25, i, tick);
  }
}

/// A trace through [pts]: a dim glow round a bright line.
void _trace(_Pic p, List<(double, double)> pts) {
  for (var i = 0; i + 1 < pts.length; i++) {
    final (x0, y0) = pts[i];
    final (x1, y1) = pts[i + 1];
    for (final (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
      p.line(x0 + dx, y0 + dy, x1 + dx, y1 + dy, _glow);
    }
  }
  for (var i = 0; i + 1 < pts.length; i++) {
    final (x0, y0) = pts[i];
    final (x1, y1) = pts[i + 1];
    p.line(x0, y0, x1, y1, _phosphor);
  }
}

void _scopeSine(_Pic p) {
  _graticule(p);
  _trace(p, [
    for (var x = 0.0; x <= 47; x += 1)
      (x, 24 - 13 * math.sin(2 * math.pi * x / 24)),
  ]);
}

/// A square wave: bright tops and bottoms, its edges faint (fast).
void _scopeSquare(_Pic p) {
  _graticule(p);
  for (var c = 0; c < 4; c++) {
    final x0 = c * 12.0, up = c.isEven;
    final y = up ? 12.0 : 36.0;
    p.line(x0, 12, x0, 36, _glow);
    _trace(p, [(x0 + 1, y), (x0 + 11, y)]);
  }
}

/// Two waves against each other: a loop figure.
void _scopeLoop(_Pic p) {
  _graticule(p);
  _trace(p, [
    for (var t = 0.0; t <= 2 * math.pi + 0.01; t += 0.04)
      (24 + 15 * math.sin(3 * t), 24 + 15 * math.sin(2 * t + math.pi / 4)),
  ]);
}

/// The valve radio's dial glass: three wave bands of ticks and numbers
/// and a red pointer; [lit]: glowing amber with the pointer moved.
void _dial(_Pic p, {bool lit = false}) {
  final ink = lit ? 0xFF5A2E10 : 0xFF4A3424;
  if (lit) {
    final cx = p.w / 2, cy = p.h / 2;
    for (var y = 0; y < p.h; y++) {
      for (var x = 0; x < p.w; x++) {
        final d = math.sqrt(
          (x - cx) * (x - cx) / (cx * cx) + (y - cy) * (y - cy) / (cy * cy),
        );
        p.shade(x, y, (0.6 - d) * 0.35);
      }
    }
  }
  p.frame(1, 1, p.w - 2, p.h - 2, ink);
  const bands = [
    ('MW', ['55', '80', '120', '160']),
    ('SW', ['6', '9', '12', '15']),
  ];
  for (final (i, (name, nums)) in bands.indexed) {
    final y = 19 + i * 18;
    p.print(_small, name, 9, y - 3, ink);
    p.rect(18, y, p.w - 6, y, ink);
    for (var x = 18; x <= p.w - 6; x += 3) {
      p.rect(x, y - (x % 12 == 6 ? 3 : 1), x, y - 1, ink);
    }
    for (final (j, n) in nums.indexed) {
      p.print(_small, n, const [26, 40, 54, 70][j], y - 7, ink);
    }
  }
  final px = lit ? 66 : 44;
  p.rect(px, 4, px, p.h - 5, 0xFFC8302C);
}

/// A needle from a pivot below the picture, [deg] off upright.
void _needle(_Pic p, double cx, double cy, double r, double deg, int col) {
  final a = deg * math.pi / 180;
  p.line(cx, cy, cx + r * math.sin(a), cy - r * math.cos(a), col);
}

/// A meter's arc scale round a pivot at ([cx], [cy]): ticks from [a0]
/// to [a1] degrees, every [major]th longer, the last [red] degrees red.
void _arc(
  _Pic p,
  double cx,
  double cy,
  double r,
  double a0,
  double a1,
  int n,
  int major,
  double red,
  int ink,
) {
  for (var i = 0; i <= n; i++) {
    final a = (a0 + (a1 - a0) * i / n) * math.pi / 180;
    final r0 = i % major == 0 ? r - 4 : r - 2;
    p.line(
      cx + r0 * math.sin(a),
      cy - r0 * math.cos(a),
      cx + r * math.sin(a),
      cy - r * math.cos(a),
      ink,
    );
  }
  for (var d = a1 - red; d <= a1; d += 0.5) {
    final a = d * math.pi / 180;
    for (final rr in [r + 1, r + 2]) {
      p.set(
        (cx + rr * math.sin(a)).round(),
        (cy - rr * math.cos(a)).round(),
        0xFFC8302C,
      );
    }
  }
  for (var d = a0; d <= a1; d += 0.5) {
    final a = d * math.pi / 180;
    p.set((cx + r * math.sin(a)).round(), (cy - r * math.cos(a)).round(), ink);
  }
}

/// The multimeter's face: a 0-10 scale, a mirror band, the needle at
/// rest or swung up ([up]).
void _meter(_Pic p, {bool up = false}) {
  const ink = 0xFF2A2622;
  const cx = 40.0, cy = 64.0;
  for (var d = -40.0; d <= 40; d += 0.4) {
    final a = d * math.pi / 180;
    for (final rr in [55.0, 56.0]) {
      p.set(
        (cx + rr * math.sin(a)).round(),
        (cy - rr * math.cos(a)).round(),
        0xFFA8ACAE,
      );
    }
  }
  _arc(p, cx, cy, 52, -38, 38, 20, 4, 8, ink);
  for (var i = 0; i <= 5; i++) {
    final a = (-38 + 76 * i / 5) * math.pi / 180;
    p.print(
      _small,
      '${i * 2}',
      (cx + 42 * math.sin(a)).round(),
      (cy - 42 * math.cos(a)).round(),
      ink,
    );
  }
  p.print(_small, 'V', 40, 37, ink);
  _needle(p, cx, cy, 54, up ? 22 : -36, 0xFF141414);
}

/// A VU meter, backlit: its scale, VU, the needle low or peaking.
void _vu(_Pic p, {bool peak = false}) {
  const ink = 0xFF3A2614;
  final cx = p.w / 2, cy = p.h + 8.0;
  final cxs = cx.toDouble();
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      p.shade(x, y, -((y - p.h * 0.3).abs() / p.h) * 0.25);
    }
  }
  _arc(p, cxs, cy, 24, -42, 42, 12, 3, 22, ink);
  p.print(_small, 'VU', cx.round(), p.h - 8, ink);
  _needle(p, cxs, cy, 25, peak ? 30 : -34, 0xFF181410);
}

/// The transistor radio's round dial: a ring of ticks and [nums], a
/// red pointer.
void _roundDial(_Pic p, List<String> nums, double pointer) {
  const ink = 0xFF3A2A1C, ring = 0xFF8A6A3A;
  final c = (p.w - 1) / 2;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d > c - 2.2) p.set(x, y, ring);
    }
  }
  for (var i = 0; i <= 30; i++) {
    final a = (-135 + 270 * i / 30) * math.pi / 180;
    final r0 = i % 6 == 0 ? c - 6.5 : c - 5;
    p.line(
      c + r0 * math.sin(a),
      c - r0 * math.cos(a),
      c + (c - 3.2) * math.sin(a),
      c - (c - 3.2) * math.cos(a),
      ink,
    );
  }
  for (final (i, n) in nums.indexed) {
    final a = (-135 + 270 * i / (nums.length - 1)) * math.pi / 180;
    p.print(
      _small,
      n,
      (c + (c - 12) * math.sin(a)).round(),
      (c - (c - 12) * math.cos(a)).round(),
      ink,
    );
  }
  _needle(p, c, c, c - 3, pointer, 0xFFC8302C);
}

/// A tape reel's flange (laid once over it): aluminium with three
/// windows onto the tape pack, a rim.
void _reel(_Pic p) {
  final c = (p.w - 1) / 2;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final dx = x - c, dy = y - c;
      final d = math.sqrt(dx * dx + dy * dy);
      var a = math.atan2(dy, dx) * 180 / math.pi + 90;
      a = (a % 120 + 120) % 120;
      final window = d > 10 && d < 27.5 && (a - 60).abs() < 36 - 160 / d;
      if (window) {
        p.set(x, y, d < 22 ? 0xFF5A3A24 : 0xFF3A3A40);
        if (d < 22 && d.round() % 3 == 0) p.shade(x, y, -0.15);
      } else {
        p.shade(x, y, (_hash(x, y, 3) % 3 - 1) * 0.04);
        if ((d - 30).abs() < 0.8) p.shade(x, y, 0.2);
        if ((d - 10).abs() < 0.7) p.shade(x, y, -0.15);
      }
    }
  }
}

/// A tape counter: four white digits in black boxes.
void _counter(_Pic p) {
  const digits = '0427';
  for (var i = 0; i < 4; i++) {
    final x0 = 1 + i * 6;
    p.rect(x0, 1, x0 + 4, p.h - 2, 0xFF141418);
    p.print(_small, digits[i], x0 + 2, p.h ~/ 2, 0xFFEEEAE0);
  }
}

/// Valve glass seen round its height (the base at row 0): smoky glass,
/// the dark plate inside, a mica disc, the silvered getter at the top
/// and a highlight down one side.
void _valveGlass(_Pic p) {
  const plate = 0xFF3E4048, mica = 0xFFC8C4B4, silver = 0xFFB8BEC8;
  for (var y = 6; y <= 30; y++) {
    p.rect(9, y, 22, y, plate);
  }
  p.rect(8, 6, 8, 30, 0xFF5A5C64);
  p.rect(23, 6, 23, 30, 0xFF5A5C64);
  p.rect(4, 32, 27, 33, mica);
  for (var y = 37; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final t = (y - 37) / (p.h - 37);
      if (_hash(x, y, 21) % 10 < 3 + t * 7) p.set(x, y, silver);
      if (_hash(x, y, 4) % 23 == 0) p.set(x, y, 0xFF50545C);
    }
  }
  p.rect(2, 3, 3, 34, 0xFFDCE6EE);
}

/// A resistor along its length (v): its body and four colour bands.
void _resistor(_Pic p, int body, List<int> bands) {
  for (var y = 0; y < p.h; y++) {
    final e = y < 3 || y >= p.h - 3;
    if (e) p.rect(0, y, p.w - 1, y, _lit(body, -0.12));
  }
  for (final (i, b) in bands.indexed) {
    final y = i < 3 ? 6 + i * 3 : p.h - 7;
    p.rect(0, y, p.w - 1, y + 1, b);
  }
  p.rect(1, 2, 1, p.h - 3, _lit(body, 0.3));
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

// ------------------------------------------------- the scope's panel

/// The oscilloscope's knobs on its front plate: (x, y, radius) in
/// metres from the plate's middle (its plate [scopePlateW] ×
/// [scopePlateH]); the plate's picture rings each with ticks.
const scopeKnobs = <(double, double, double)>[
  (0.072, 0.105, 0.011),
  (0.072, 0.05, 0.011),
  (0.072, -0.005, 0.011),
  (-0.09, -0.065, 0.009),
  (-0.045, -0.065, 0.009),
  (0.0, -0.065, 0.009),
  (0.045, -0.065, 0.009),
  (0.088, -0.065, 0.009),
];
const scopePlateW = 0.224, scopePlateH = 0.284;

void _scopePanel(_Paint p) {
  p.grain('silver_chrome', 0.1);
  final sx = p.w / scopePlateW, sy = p.h / scopePlateH;
  for (final (x, y, r) in scopeKnobs) {
    final cx = (x + scopePlateW / 2) * sx, cy = (scopePlateH / 2 - y) * sy;
    final rr = (r + 0.006) * sx;
    for (var i = 0; i <= 10; i++) {
      final a = (-135 + 27.0 * i) * math.pi / 180;
      for (var t = 0.0; t <= (i % 5 == 0 ? 2.5 : 1.5); t += 0.5) {
        p.put(
          (cx + (rr + t) * math.sin(a)).round(),
          (cy - (rr + t) * math.cos(a)).round(),
          -0.75,
        );
      }
    }
  }
  // (A ruled line between the screen and the controls below.)
  final y = ((scopePlateH / 2 + 0.03) * sy).round();
  p.box(3, y, p.w - 4, y, -0.5);
  p.box(3, y + 1, p.w - 4, y + 1, 0.15);
}

/// The multimeter's range ring round its selector (laid once over its
/// plate): twelve ticks, the larger every third.
void _range(_Paint p) {
  p.grain('plastic', 0.08);
  final c = (p.w - 1) / 2;
  for (var i = 0; i < 12; i++) {
    final a = (-150 + 300 * i / 11) * math.pi / 180;
    final r0 = i % 3 == 0 ? c - 6 : c - 4;
    for (var r = r0; r <= c - 1.5; r += 0.5) {
      p.put((c + r * math.sin(a)).round(), (c - r * math.cos(a)).round(), -0.8);
    }
  }
}

// --------------------------------------------------------------- textures

/// The vintage tech's pictures, by id.
final vintageTextures = <String, RoomTexture>{
  for (final t in [
    _g('vt_plastic', 32, 32, _plastic),
    _g('vt_rubber', 16, 16, _rubber),
    _g('vt_wood', 64, 64, _wood),
    _g('vt_brushed', 32, 32, _brushed),
    _g('vt_cloth', 32, 32, _cloth),
    _g('vt_perf', 48, 48, _perf),
    _g('vt_slots', 32, 24, _slots),
    _g('vt_knob', 16, 16, _knob),
    _g('vt_ribs', 8, 8, _ribs),
    _g('vt_sleeve', 8, 24, _sleeve),
    _g('vt_scopePanel', 64, 80, _scopePanel),
    _g('vt_range', 32, 32, _range),
    _c('vt_ledA', 80, 30, 0xFF1C0A0E, _ledA, k: 0),
    _c('vt_ledB', 80, 30, 0xFF1C0A0E, _ledB, k: 0),
    _c('vt_tune', 96, 12, 0xFF2A2830, _tune, k: 0.02),
    _c('vt_scopeSine', 48, 48, 0xFF0A1A16, _scopeSine, k: 0),
    _c('vt_scopeSquare', 48, 48, 0xFF0A1A16, _scopeSquare, k: 0),
    _c('vt_scopeLoop', 48, 48, 0xFF0A1A16, _scopeLoop, k: 0),
    _c('vt_dial', 80, 48, 0xFFE6D8AE, _dial, photo: 'paper', k: 0.05),
    _c(
      'vt_dialLit',
      80,
      48,
      0xFFF2B85A,
      (p) => _dial(p, lit: true),
      photo: 'paper',
      k: 0.04,
    ),
    _c('vt_meter', 80, 44, 0xFFEFE8D0, _meter, photo: 'paper', k: 0.04),
    _c(
      'vt_meterUp',
      80,
      44,
      0xFFEFE8D0,
      (p) => _meter(p, up: true),
      photo: 'paper',
      k: 0.04,
    ),
    _c('vt_vu', 40, 24, 0xFFF0C060, _vu, k: 0.02),
    _c('vt_vuPeak', 40, 24, 0xFFF0C060, (p) => _vu(p, peak: true), k: 0.02),
    _c(
      'vt_dialAm',
      56,
      56,
      0xFFF0E6CC,
      (p) => _roundDial(p, const ['55', '70', '90', '120', '160'], -40),
      photo: 'paper',
      k: 0.04,
    ),
    _c(
      'vt_dialFm',
      56,
      56,
      0xFFF0E6CC,
      (p) => _roundDial(p, const ['88', '92', '96', '100', '104', '108'], 70),
      photo: 'paper',
      k: 0.04,
    ),
    _c('vt_reel', 64, 64, 0xFFC4C8CC, _reel, photo: 'silver_chrome', k: 0.05),
    _c('vt_counter', 26, 10, 0xFF3A3A40, _counter, k: 0),
    _c('vt_valve', 32, 48, 0xFF8C9AA4, _valveGlass, k: 0),
    _c(
      'vt_resA',
      8,
      24,
      0xFFD8BC8C,
      (p) => _resistor(p, 0xFFD8BC8C, const [
        0xFF8A4A1C,
        0xFF141414,
        0xFFD82A20,
        0xFFD8B040,
      ]),
      k: 0,
    ),
    _c(
      'vt_resB',
      8,
      24,
      0xFF7CA8D0,
      (p) => _resistor(p, 0xFF7CA8D0, const [
        0xFFE8D020,
        0xFF7A3AB0,
        0xFFE87A20,
        0xFFD8B040,
      ]),
      k: 0,
    ),
    _c(
      'vt_resC',
      8,
      24,
      0xFFC8A070,
      (p) => _resistor(p, 0xFFC8A070, const [
        0xFF2A9A4A,
        0xFF2E58C8,
        0xFF8A4A1C,
        0xFFC8CCD0,
      ]),
      k: 0,
    ),
    _c('vt_board', 32, 32, 0xFF2E8A4E, _board, photo: 'board', k: 0.08),
  ])
    t.id: t,
};
