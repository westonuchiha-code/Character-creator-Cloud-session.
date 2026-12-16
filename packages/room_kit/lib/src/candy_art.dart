/// The candy's and ice cream's pictures ([candyTextures], spread into
/// roomTextures), after the owner's photos: flow-wrapped bars with
/// crimped ends, long boxed bars, the coat and the broken middle of a
/// bar, a sweet tin and its striped sweets, a 24-bar counter box and
/// pint tubs of ice cream with their lids.
///
/// Our own made-up names only, in the bold, striped and splashed style
/// of the photos' era, never a real maker, name or wrapper: the bars
/// ZOOMBA (peanut crunch), MOON CHEW (nougat), KRAKL (caramel crisp) and
/// POLAR (white coated); the boxed bars NUTTY GRAND, DOUBLE DARK, TOFFEE
/// TRAIN and MINT DREAM; the tins BUTTER BOMBS, MINT RIOT, FIZZ PEBBLES
/// and CHERRY CHOMP; the pints of MOO-TOWN ice cream (MINT CHIP, BERRY
/// SWIRL, FUDGE BROWNIE, LEMON SHERBET, COSMIC CRUNCH). Names are our own
/// pixel fonts (font_kit's Arcade and Small), real words, readable.
///
/// Every picture is in its own colours (the parts are white).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';

import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

// ------------------------------------------------------------ painter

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

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

double _rnd(int x, int y, int s) => (_hash(x, y, s) % 1000) / 1000;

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

  int at(int x, int y) => c[(y.clamp(0, h - 1)) * w + x.clamp(0, w - 1)];

  void shade(int x, int y, double v) {
    if (_in(x, y)) l[y * w + x] += v;
  }

  void rect(int x0, int y0, int x1, int y1, int col) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        set(x, y, col);
      }
    }
  }

  void fill(bool Function(int x, int y) inside, int col) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (inside(x, y)) set(x, y, col);
      }
    }
  }

  /// [inside] in [col], with a line of [edge] round it (thicker below
  /// and to the right: a drop edge).
  void shape(bool Function(int x, int y) inside, int col, {int? edge}) {
    if (edge != null) {
      fill((x, y) {
        for (var j = -2; j <= 1; j++) {
          for (var i = -2; i <= 1; i++) {
            if ((i == -2 || j == -2) && i != j) continue;
            if (inside(x + i, y + j)) return true;
          }
        }
        return false;
      }, edge);
    }
    fill(inside, col);
  }

  void disc(double cx, double cy, double r, int col, {int? edge}) => shape(
    (x, y) => (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r,
    col,
    edge: edge,
  );

  /// A spiky burst round ([cx], [cy]), [rx] × [ry] at its longest.
  void burst(
    double cx,
    double cy,
    double rx,
    double ry,
    int spikes,
    int col, {
    int? edge,
  }) => shape(
    (x, y) {
      final dx = (x - cx) / rx, dy = (y - cy) / ry;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d <= 0.6) return true;
      if (d > 1) return false;
      final f = (math.atan2(dy, dx) / (2 * math.pi) + 1) * spikes;
      return d <= 0.6 + 0.4 * (1 - (f - f.floor() - 0.5).abs() * 2);
    },
    col,
    edge: edge,
  );

  /// [text] in Arcade capitals as a logo, its middle at ([cx], [cy]):
  /// each dot [sx] × [sy], leaning [slant] texels a row.
  void logo(
    String text,
    int cx,
    int cy,
    int col, {
    int? edge,
    int sx = 1,
    int sy = 2,
    double slant = 0.25,
    PixelFont? font,
  }) {
    final (ink, iw, ih) = _inked(font ?? _arcade, text);
    final w0 = iw * sx, h0 = ih * sy;
    final lean = (h0 * slant).ceil();
    final ox = cx - (w0 + lean) ~/ 2, oy = cy - h0 ~/ 2;
    shape(
      (x, y) {
        final j = y - oy;
        if (j < 0 || j >= h0) return false;
        final i = x - ox - ((h0 - 1 - j) * slant).floor();
        if (i < 0 || i >= w0) return false;
        return ink[(j ~/ sy) * iw + i ~/ sx];
      },
      col,
      edge: edge,
    );
  }

  /// Small print, its middle at ([cx], [cy]).
  void say(String text, int cx, int cy, int col, {PixelFont? font}) {
    final (ink, iw, ih) = _inked(font ?? _small, text);
    final ox = cx - iw ~/ 2, oy = cy - ih ~/ 2;
    for (var j = 0; j < ih; j++) {
      for (var i = 0; i < iw; i++) {
        if (ink[j * iw + i]) set(ox + i, oy + j, col);
      }
    }
  }

  /// Stars: little crosses and dots scattered, kept out of [skip].
  void stars(int n, int seed, int col, {bool Function(int, int)? skip}) {
    for (var k = 0; k < n; k++) {
      final x = _hash(k, seed, 1) % w, y = _hash(k, seed, 2) % h;
      if (skip?.call(x, y) ?? false) continue;
      set(x, y, col);
      if (k.isEven) {
        set(x - 1, y, col);
        set(x + 1, y, col);
        set(x, y - 1, col);
        set(x, y + 1, col);
      }
    }
  }

  /// A checker of [col] over columns [x0] to [x1], [s] texels a square.
  void checker(int x0, int x1, int s, int col) {
    for (var y = 0; y < h; y++) {
      for (var x = x0; x <= x1; x++) {
        if ((((x - x0) ~/ s) + (y ~/ s)).isEven) set(x, y, col);
      }
    }
  }

  /// A photo tile's grain [k] strong, then flat lightness steps and
  /// 15-bit colour.
  Uint32List finish(String? photo, double k) {
    final p = photo == null ? null : roomPhotos[photo];
    final px = Uint32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * 0.5;
        final g = p == null ? 0.0 : p.at(x, y) * k;
        final v = ((l[i] + g + d) / _step).round() * _step;
        px[i] = to15(_lit(c[i], v.clamp(-1.0, 1.0)));
      }
    }
    return px;
  }
}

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

RoomTexture _tex(
  String id,
  int w,
  int h,
  int bg,
  void Function(_Pic p) paint, {
  String? photo,
  double k = 0.08,
}) => RoomTexture.made(id, w, h, () {
  final p = _Pic(w, h, bg);
  paint(p);
  return p.finish(photo, k);
});

// --------------------------------------------------------------- bars

/// One wrapped bar's design.
class _Bar {
  const _Bar(
    this.id,
    this.name,
    this.line,
    this.base,
    this.ink,
    this.edge,
    this.lineInk,
    this.coat,
    this.paint,
  );
  final String id, name, line;
  final int base, ink, edge, lineInk, coat;
  final void Function(_Pic p) paint;
}

const _milkCoat = 0xFF6E4028, _darkCoat = 0xFF4A2A1C, _whiteCoat = 0xFFF0EAD8;

final _bars = <_Bar>[
  _Bar(
    'zoomba',
    'ZOOMBA',
    'PEANUT CRUNCH',
    0xFFD82A20,
    0xFFFFD21E,
    0xFF1C2A78,
    0xFFFFFFFF,
    _milkCoat,
    (p) {
      // Speed streaks behind, a yellow burst behind the name.
      for (var y = 4; y < p.h - 4; y += 6) {
        p.rect(84, y, 117, y + 1, 0xFFB01E18);
      }
      p.burst(64, 17, 34, 15, 18, 0xFFF2A020);
    },
  ),
  _Bar(
    'moon',
    'MOON CHEW',
    'SOFT NOUGAT',
    0xFF1A2160,
    0xFFFFFFFF,
    0xFFE85AA0,
    0xFFFFD84A,
    _darkCoat,
    (p) {
      p.stars(40, 7, 0xFFFFF4C8, skip: (x, y) => x < 12 || x > 115);
      // A crescent moon at the left.
      p.fill((x, y) {
        final a = (x - 22) * (x - 22) + (y - 18) * (y - 18) <= 64;
        final b = (x - 25) * (x - 25) + (y - 16) * (y - 16) <= 49;
        return a && !b;
      }, 0xFFFFD84A);
    },
  ),
  _Bar(
    'krakl',
    'KRAKL',
    'CARAMEL CRISP',
    0xFFF2D21C,
    0xFF1A1A1A,
    0xFFD8282C,
    0xFFD8282C,
    _milkCoat,
    (p) {
      // Checker bands toward both ends.
      p.checker(10, 27, 3, 0xFF1A1A1A);
      p.checker(100, 117, 3, 0xFF1A1A1A);
    },
  ),
  _Bar(
    'polar',
    'POLAR',
    'WHITE COATED',
    0xFFC8CCD4,
    0xFF1E3C9C,
    0xFF0E1A4A,
    0xFF1E3C9C,
    _whiteCoat,
    (p) {
      // Foil sheen: soft bands across.
      p.fill((x, y) => (x + y * 2) % 40 < 6, 0xFFE4E8EE);
      p.fill((x, y) => (x + y * 2) % 40 >= 34, 0xFFAEB4BE);
    },
  ),
];

/// The bars' looks, in order (original, swap, more looks).
List<String> get candyBarNames => [for (final b in _bars) _title(b.name)];

/// A bar's wrapper from above (128 × 40: x along the bar, y across;
/// the crimped ends 10 texels each).
void _barFront(_Bar b, _Pic p) {
  b.paint(p);
  final big = b.name.length <= 6;
  p.logo(
    b.name,
    64,
    big ? 16 : 17,
    b.ink,
    edge: b.edge,
    sx: big ? 2 : 1,
    sy: 2,
  );
  p.say(b.line, 64, 33, b.lineInk);
  // The crimped ends: ridges across, a darker seal line.
  for (final x0 in [0, 118]) {
    for (var y = 0; y < p.h; y++) {
      for (var x = x0; x < x0 + 10; x++) {
        p.set(x, y, b.base);
        p.shade(x, y, (x + (y ~/ 2)).isEven ? 0.18 : -0.2);
      }
    }
  }
  // The pillow's edges darker (they turn down).
  for (var x = 0; x < p.w; x++) {
    for (final y in [0, 1, p.h - 2, p.h - 1]) {
      p.shade(x, y, -0.25);
    }
  }
}

/// A bar's chocolate coat (tiled, 16 texels a 20 mm repeat): ridges
/// across and a soft sheen.
void _coat(int col, _Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final r = x % 8;
      p.shade(x, y, r == 0 ? -0.25 : (r == 1 ? 0.15 : 0.0));
      p.shade(x, y, (_rnd(x, y, 3) - 0.5) * 0.12);
    }
  }
  if (col == _whiteCoat) {
    p.fill((x, y) => _hash(x, y, 9) % 100 < 4, 0xFFE0D8C4);
  }
}

/// A bar's broken middle (32 × 16: across the bar, top down), the coat
/// round it.
void _centre(_Bar b, _Pic p) {
  switch (b.id) {
    case 'zoomba':
      p.rect(0, 0, 31, 15, 0xFFC8904A);
      for (var i = 0; i < 14; i++) {
        p.disc(
          2 + _rnd(i, 0, 11) * 28,
          3 + _rnd(i, 1, 11) * 10,
          1.3,
          0xFFE8C080,
        );
      }
    case 'moon':
      p.rect(0, 0, 31, 15, 0xFFE0C49A);
      p.fill((x, y) => _hash(x, y, 13) % 100 < 12, 0xFFF2E2C2);
    case 'krakl':
      p.rect(0, 0, 31, 6, 0xFFC87A28);
      p.rect(0, 7, 31, 15, 0xFFE0B878);
      p.fill((x, y) => y > 7 && y % 3 == 0, 0xFFC89A58);
    default:
      p.rect(0, 0, 31, 15, 0xFFA87448);
      for (var i = 0; i < 10; i++) {
        p.disc(
          2 + _rnd(i, 0, 17) * 28,
          3 + _rnd(i, 1, 17) * 10,
          1.2,
          0xFFE8D2A8,
        );
      }
  }
  for (var x = 0; x < 32; x++) {
    for (final y in [0, 1, 15]) {
      p.set(x, y, b.coat);
    }
  }
  for (var y = 0; y < 16; y++) {
    for (final x in [0, 31]) {
      p.set(x, y, b.coat);
    }
  }
}

// ---------------------------------------------------- the 24-bar box

/// The counter box's front (140 × 24): the name, how many.
void _boxFront(_Bar b, _Pic p) {
  b.paint(p);
  p.logo(b.name, 52, 12, b.ink, edge: b.edge, sy: 2);
  p.disc(122, 12, 9, 0xFFFFFFFF, edge: b.edge);
  p.say('24', 122, 9, b.edge);
  p.say('BARS', 122, 15, b.edge);
}

/// The counter box's header (140 × 80), seen from the front: the name
/// big, a broken bar showing its middle, splashes.
void _boxHeader(_Bar b, _Pic p) {
  b.paint(p);
  p.burst(30, 54, 22, 20, 14, b.edge);
  // The bar, broken: its coat and its middle.
  p.rect(10, 50, 44, 60, b.coat);
  p.rect(46, 52, 56, 60, b.coat);
  p.rect(43, 51, 45, 60, 0xFFC89060);
  p.logo(
    b.name,
    70,
    22,
    b.ink,
    edge: b.edge,
    sx: b.name.length <= 6 ? 2 : 1,
    sy: 3,
  );
  p.say(b.line, 98, 50, b.lineInk);
  p.say('24 BARS', 98, 62, b.lineInk);
}

/// The counter box's sides and inside (64 × 64 planar): its colour,
/// a band of the wrapper's pattern along the bottom.
void _boxSide(_Bar b, _Pic p) {
  b.paint(p);
  p.rect(0, 52, 63, 63, b.edge);
  p.fill((x, y) => y >= 52 && (x + y) % 8 < 3, b.ink);
}

// ---------------------------------------------------------- boxed bar

class _Boxed {
  const _Boxed(
    this.name,
    this.line,
    this.base,
    this.ink,
    this.edge,
    this.paint,
  );
  final String name, line;
  final int base, ink, edge;
  final void Function(_Pic p) paint;
}

final _boxed = <_Boxed>[
  _Boxed(
    'NUTTY GRAND',
    'MILK CHOCOLATE AND HAZELNUTS',
    0xFF1E5A2C,
    0xFFFFFFFF,
    0xFFD8282C,
    (p) {
      // Hazelnuts and a red disc behind the name.
      p.disc(80, 18, 17, 0xFFD8282C, edge: 0xFFFFFFFF);
      for (final (x, y) in const [(22.0, 18.0), (34.0, 13.0), (138.0, 20.0)]) {
        p.disc(x, y, 6, 0xFF8A5428);
        p.disc(x - 2, y - 2, 2, 0xFFC08850);
      }
    },
  ),
  _Boxed('DOUBLE DARK', 'DARK CHOCOLATE', 0xFF1C1A1E, 0xFFD8B04A, 0xFF5A4418, (
    p,
  ) {
    // Gold pinstripes round the edge.
    for (var x = 0; x < p.w; x++) {
      p.set(x, 2, 0xFFD8B04A);
      p.set(x, p.h - 3, 0xFFD8B04A);
    }
  }),
  _Boxed('TOFFEE TRAIN', 'CHEWY TOFFEE', 0xFFE8782A, 0xFF5A2E18, 0xFFF4E0B0, (
    p,
  ) {
    p.fill((x, y) => (x < 24 || x > 136) && (x + y) % 10 < 4, 0xFFF4E0B0);
  }),
  _Boxed('MINT DREAM', 'PEPPERMINT CREAM', 0xFF2AA898, 0xFFFFFFFF, 0xFF145A3A, (
    p,
  ) {
    p.stars(30, 21, 0xFFD8F4EC, skip: (x, y) => x > 30 && x < 130);
  }),
];

List<String> get candyBoxNames => [for (final b in _boxed) _title(b.name)];

/// "NUTTY GRAND" as "Nutty Grand".
String _title(String s) => [
  for (final w in s.split(' '))
    w.isEmpty ? w : w[0] + w.substring(1).toLowerCase(),
].join(' ');

/// The box's top (160 × 36).
void _boxedTop(_Boxed b, _Pic p) {
  b.paint(p);
  p.logo(b.name, 80, 18, b.ink, edge: b.edge, sy: 2);
}

/// Its long sides (160 × 18).
void _boxedSide(_Boxed b, _Pic p) {
  b.paint(p);
  p.rect(0, 0, 159, 3, b.edge);
  p.say(b.line, 80, 11, b.ink);
}

/// Its ends (36 × 18).
void _boxedEnd(_Boxed b, _Pic p) {
  p.rect(0, 0, 35, 3, b.edge);
  p.say(b.name.split(' ').first, 18, 11, b.ink);
}

// ---------------------------------------------------------------- tins

class _Tin {
  const _Tin(
    this.name,
    this.line,
    this.base,
    this.ink,
    this.edge,
    this.a,
    this.b,
  );
  final String name, line;
  final int base, ink, edge;

  /// The sweets' two stripe colours.
  final int a, b;
}

const _tins = <_Tin>[
  _Tin(
    'BUTTER BOMBS',
    'TOFFEE SWEETS',
    0xFFF0C81E,
    0xFFD8282C,
    0xFFFFFFFF,
    0xFFE8A030,
    0xFF8A4A1C,
  ),
  _Tin(
    'MINT RIOT',
    'COOL MINTS',
    0xFF2E9C4A,
    0xFFFFFFFF,
    0xFF145A2A,
    0xFFF4F4F0,
    0xFF2EC070,
  ),
  _Tin(
    'FIZZ PEBBLES',
    'SOUR FIZZ',
    0xFFE85A9C,
    0xFFFFE040,
    0xFF6A2A8A,
    0xFFFFE040,
    0xFF9A5AE0,
  ),
  _Tin(
    'CHERRY CHOMP',
    'CHERRY DROPS',
    0xFFC8202A,
    0xFFFFF0D8,
    0xFF6A0E14,
    0xFFE83040,
    0xFFFFF0F0,
  ),
];

List<String> get candyTinNames => [for (final t in _tins) _title(t.name)];

/// The tin's front and back (80 × 64): the name on two lines, a striped
/// sweet, what is in it.
void _tinFront(_Tin t, _Pic p) {
  final words = t.name.split(' ');
  p.logo(words[0], 40, 13, t.ink, edge: t.edge, sy: 2);
  p.logo(words[1], 40, 31, t.ink, edge: t.edge, sy: 2);
  // A sweet, its two stripes.
  p.shape(
    (x, y) => (x - 40) * (x - 40) / 100 + (y - 47) * (y - 47) / 16 <= 1,
    t.a,
    edge: t.edge,
  );
  p.fill(
    (x, y) =>
        (x - 40) * (x - 40) / 100 + (y - 47) * (y - 47) / 16 <= 1 &&
        (x ~/ 3).isEven,
    t.b,
  );
  p.say(t.line, 40, 58, t.edge);
}

/// The tin's lid (96 × 60 planar, its band from its edge): a ring
/// round the name.
void _tinLid(_Tin t, _Pic p) {
  p.fill((x, y) => x < 3 || y < 3 || x > p.w - 4 || y > p.h - 4, t.edge);
  p.say(t.name, p.w ~/ 2, p.h ~/ 2, t.ink);
}

/// The tin's other sides (tiled 32 × 32): its colour, dots.
void _tinWall(_Tin t, _Pic p) {
  p.fill((x, y) => x % 8 == 3 && y % 8 == 3, t.edge);
}

/// A sweet's cellophane (32 × 16: along it, round it): its stripes.
void _sweet(_Tin t, _Pic p) {
  p.fill((x, y) => ((x + y) ~/ 3).isEven, t.b);
  p.fill((x, y) => x < 9 || x > 22, 0xFFE8ECF0);
  p.fill((x, y) => (x < 9 || x > 22) && (x + y) % 4 == 0, 0xFFFFFFFF);
}

// ---------------------------------------------------------------- pints

class _Pint {
  const _Pint(
    this.name,
    this.label,
    this.lid,
    this.ink,
    this.ice,
    this.bits,
    this.paint,
  );
  final String name;
  final int label, lid, ink, ice, bits;
  final void Function(_Pic p) paint;
}

final _pints = <_Pint>[
  _Pint(
    'MINT CHIP',
    0xFF8ED8B0,
    0xFF2E8A4A,
    0xFF143A24,
    0xFFA8E8C4,
    0xFF3A2418,
    (p) {
      p.fill((x, y) => _hash(x, y, 31) % 100 < 3, 0xFF3A2418);
    },
  ),
  _Pint(
    'BERRY SWIRL',
    0xFF7A3AA0,
    0xFFE86AA8,
    0xFFFFFFFF,
    0xFFC86AA8,
    0xFF7A2A6A,
    (p) {
      p.fill((x, y) => (y + 4 * math.sin(x / 5)).round() % 12 < 2, 0xFFE86AA8);
    },
  ),
  _Pint(
    'FUDGE BROWNIE',
    0xFF6A3A22,
    0xFFF4E8D0,
    0xFFF4E8D0,
    0xFF6A3E26,
    0xFF3A2014,
    (p) {
      p.checker(0, p.w - 1, 4, 0xFF5A3018);
    },
  ),
  _Pint(
    'LEMON SHERBET',
    0xFFF4DC3A,
    0xFFFFFFFF,
    0xFF8A6A0E,
    0xFFF8EC9C,
    0xFFFFFFFF,
    (p) {
      p.fill((x, y) => x % 6 == 2 && y % 6 == 2, 0xFFFFFFFF);
    },
  ),
  _Pint(
    'COSMIC CRUNCH',
    0xFF1E2A7A,
    0xFFE8782A,
    0xFFFFE040,
    0xFF7A8AE0,
    0xFFE85AA0,
    (p) {
      p.stars(60, 33, 0xFFFFFFFF);
    },
  ),
];

List<String> get candyPintNames => [for (final t in _pints) _title(t.name)];

/// The pint's label (160 × 64 round it): the design twice (front and
/// back), each the maker on a banner, the flavour on two lines and a
/// scoop.
void _pintWall(_Pint t, _Pic p) {
  t.paint(p);
  final words = t.name.split(' ');
  for (final cx in [40, 120]) {
    p.rect(cx - 22, 4, cx + 22, 14, 0xFFFFFFFF);
    p.say('MOO-TOWN', cx, 9, 0xFFD8282C);
    // (Narrow capitals: the front of a tub shows about a third of it.)
    for (final (k, word) in words.indexed) {
      p.logo(word, cx, 25 + k * 16, t.ink, sy: 2, slant: 0.15, font: _small);
    }
    p.disc(cx + 0.0, 56, 6, t.ice, edge: 0xFFFFFFFF);
    p.say('ICE CREAM', cx, 59, t.ink);
  }
}

/// The lid's top (64 × 64 planar, its band from its edge): a ring, the
/// maker.
void _pintLid(_Pint t, _Pic p) {
  final ink = t.ink == 0xFFFFFFFF ? 0xFF3A1A4A : t.ink;
  p.fill((x, y) {
    final d = math.sqrt((x - 31.5) * (x - 31.5) + (y - 31.5) * (y - 31.5));
    return d > 28 || (d > 24 && d < 25.2);
  }, ink);
  p.say('MOO-TOWN', 32, 32, ink);
}

/// The ice cream's top (48 × 48 planar): scooped, bits in it.
void _pintIce(_Pint t, _Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      p.shade(x, y, math.sin(x / 3.0 + math.sin(y / 4.0) * 2) * 0.12);
    }
  }
  for (var i = 0; i < 40; i++) {
    final x = _hash(i, 1, 37) % 48, y = _hash(i, 2, 37) % 48;
    p.rect(x, y, x + 1, y, t.bits);
  }
  if (t.name == 'BERRY SWIRL') {
    p.fill((x, y) => (x + 3 * math.sin(y / 4)).round() % 14 < 3, 0xFFE89AC8);
  }
}

// ------------------------------------------------------------- the set

/// Each bar look's pictures: (wrapper, coat, middle, box front, box
/// header, box side).
final candyBarPics = [
  for (final b in _bars)
    (
      'cn_${b.id}Wrap',
      'cn_${b.id}Coat',
      'cn_${b.id}Mid',
      'cn_${b.id}BoxFront',
      'cn_${b.id}BoxHead',
      'cn_${b.id}BoxSide',
    ),
];

/// Each boxed bar's pictures: (top, side, end).
final candyBoxPics = [
  for (var i = 0; i < _boxed.length; i++)
    ('cn_box${i}Top', 'cn_box${i}Side', 'cn_box${i}End'),
];

/// Each tin's: (front, lid, wall, sweet).
final candyTinPics = [
  for (var i = 0; i < _tins.length; i++)
    ('cn_tin${i}Front', 'cn_tin${i}Lid', 'cn_tin${i}Wall', 'cn_tin${i}Sweet'),
];

/// Each pint's: (label, lid, ice cream).
final candyPintPics = [
  for (var i = 0; i < _pints.length; i++)
    ('cn_pint${i}Wall', 'cn_pint${i}Lid', 'cn_pint${i}Ice'),
];

final candyTextures = <String, RoomTexture>{
  for (final (i, b) in _bars.indexed) ...{
    candyBarPics[i].$1: _tex(
      candyBarPics[i].$1,
      128,
      40,
      b.base,
      (p) => _barFront(b, p),
      photo: 'silver_chrome',
    ),
    candyBarPics[i].$2: _tex(
      candyBarPics[i].$2,
      16,
      16,
      b.coat,
      (p) => _coat(b.coat, p),
    ),
    candyBarPics[i].$3: _tex(
      candyBarPics[i].$3,
      32,
      16,
      b.coat,
      (p) => _centre(b, p),
    ),
    candyBarPics[i].$4: _tex(
      candyBarPics[i].$4,
      140,
      24,
      b.base,
      (p) => _boxFront(b, p),
      photo: 'board',
    ),
    candyBarPics[i].$5: _tex(
      candyBarPics[i].$5,
      140,
      80,
      b.base,
      (p) => _boxHeader(b, p),
      photo: 'board',
    ),
    candyBarPics[i].$6: _tex(
      candyBarPics[i].$6,
      64,
      64,
      b.base,
      (p) => _boxSide(b, p),
      photo: 'board',
    ),
  },
  for (final (i, b) in _boxed.indexed) ...{
    candyBoxPics[i].$1: _tex(
      candyBoxPics[i].$1,
      160,
      36,
      b.base,
      (p) => _boxedTop(b, p),
      photo: 'board',
    ),
    candyBoxPics[i].$2: _tex(
      candyBoxPics[i].$2,
      160,
      18,
      b.base,
      (p) => _boxedSide(b, p),
      photo: 'board',
    ),
    candyBoxPics[i].$3: _tex(
      candyBoxPics[i].$3,
      36,
      18,
      b.base,
      (p) => _boxedEnd(b, p),
      photo: 'board',
    ),
  },
  for (final (i, t) in _tins.indexed) ...{
    candyTinPics[i].$1: _tex(
      candyTinPics[i].$1,
      80,
      64,
      t.base,
      (p) => _tinFront(t, p),
      photo: 'silver_chrome',
      k: 0.05,
    ),
    candyTinPics[i].$2: _tex(
      candyTinPics[i].$2,
      96,
      60,
      t.base,
      (p) => _tinLid(t, p),
      photo: 'silver_chrome',
      k: 0.05,
    ),
    candyTinPics[i].$3: _tex(
      candyTinPics[i].$3,
      32,
      32,
      t.base,
      (p) => _tinWall(t, p),
      photo: 'silver_chrome',
      k: 0.05,
    ),
    candyTinPics[i].$4: _tex(
      candyTinPics[i].$4,
      32,
      16,
      t.a,
      (p) => _sweet(t, p),
    ),
  },
  for (final (i, t) in _pints.indexed) ...{
    candyPintPics[i].$1: _tex(
      candyPintPics[i].$1,
      160,
      64,
      t.label,
      (p) => _pintWall(t, p),
      photo: 'paper',
      k: 0.05,
    ),
    candyPintPics[i].$2: _tex(
      candyPintPics[i].$2,
      64,
      64,
      t.lid,
      (p) => _pintLid(t, p),
    ),
    candyPintPics[i].$3: _tex(
      candyPintPics[i].$3,
      48,
      48,
      t.ice,
      (p) => _pintIce(t, p),
    ),
  },
};
