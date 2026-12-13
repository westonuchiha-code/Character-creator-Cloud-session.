part of 'paint.dart';

/// The page's regions for books.
abstract final class BAtlas {
  static const front = Tex(0, 0, 128, 128);
  static const back = Tex(128, 0, 128, 128);
  static const spine = Tex(0, 128, 48, 128);

  /// A page block's edge: stripes of sheets across its thickness (u).
  static const edge = Tex(48, 128, 64, 64);

  /// Small pictures for hardware: a lock's plate, a clasp's catch, a
  /// buckle.
  static const lock = Tex(112, 128, 32, 32);
  static const catchPlate = Tex(144, 128, 32, 32);
  static const buckle = Tex(176, 128, 32, 32);

  /// The book's metal as the owner's photo tile, in its own colour: what
  /// corners, hasps, buckles and the spiral are mapped onto.
  static const metalTile = Tex(208, 128, 32, 32);

  static Tex _sw(int i) =>
      Tex(48.0 + i % 13 * 16, 192.0 + (i ~/ 13) * 16, 16, 16);
  static final coverFlat = _sw(0),
      inner = _sw(1),
      metal = _sw(2),
      band = _sw(3),
      spineFlat = _sw(4),
      pagesFlat = _sw(5),
      dark = _sw(6),
      strap = _sw(7),
      ribbon = _sw(8);
}

// ------------------------------------------------------------ colours

double _lum(int c) =>
    (0.2126 * ((c >> 16) & 255) +
        0.7152 * ((c >> 8) & 255) +
        0.0722 * (c & 255)) /
    255;

/// The first of [options] that reads on [bg] (or plain dark / light when
/// none does).
int _pick(int bg, List<int> options) {
  var best = options.first;
  var bd = -1.0;
  for (final o in options) {
    final d = (_lum(o) - _lum(bg)).abs();
    if (d > bd + 0.08) {
      bd = d;
      best = o;
    }
  }
  if (bd < 0.34) return _lum(bg) > 0.5 ? 0xFF1E1B26 : 0xFFF4EFE2;
  return best;
}

// ------------------------------------------------------------ materials

/// The owner's photo tiles a book is made of (character_kit's): paper
/// for its pages, leather and paper covers; cloth for cloth covers.
final PhotoTile _paperTile = photoTile('paper')!,
    _leatherTile = photoTile('leather')!;

/// The cloth a cloth cover is: the Fabric Lab's smooth taffeta photo
/// tile, one tile texel a page texel (its weave is finer than a
/// texel), a fine even weave like book cloth.
const _bookCloth = 'taffeta_smooth';

/// How big a tile's texel is on a book, in metres (a 32-texel tile of
/// leather repeats every 2.9 cm).
const _grainM = 0.0009;

/// The tile texel under the page texel ([x], [y]) of a region whose
/// texels are [tw] by [th] metres.
(int, int) _grainAt(int x, int y, double tw, double th) =>
    ((x * tw / _grainM).floor(), (y * th / _grainM).floor());

/// The metal [metal] at ([x], [y]): the Metal Lab's photo tile nearest
/// it in colour (gold, brass, silver, gunmetal), recoloured to [metal]
/// by its light and dark.
int _metalTexel(int metal, int x, int y) {
  final look = metalLike(metal);
  final mid = _lum(look.ramp[look.ramp.length ~/ 2]);
  final r = mid <= 0 ? 1.0 : _lum(look.photo(x, y)) / mid;
  return r <= 1
      ? shade(metal, 0.35 + 0.65 * r)
      : mix(metal, 0xFFFFFFFF, ((r - 1) * 0.9).clamp(0.0, 0.8));
}

/// Region [t] filled with the metal tile, [k] its light.
void _metalFill(_Page p, int x0, int y0, int w, int h, int metal,
    [double k = 1]) {
  for (var y = y0; y < y0 + h; y++) {
    for (var x = x0; x < x0 + w; x++) {
      p.set(x, y, shade(_metalTexel(metal, x, y), k));
    }
  }
}

// ------------------------------------------------------------ faces

/// A cover's region with the size of a texel in metres: art is placed in
/// metres from the region's corner, so a letter or a star keeps its shape
/// on a tall or a wide book.
class _Face {
  _Face(this.p, this.t, this.tw, this.th);
  final _Page p;
  final Tex t;
  final double tw, th;
  int get x0 => t.x.toInt();
  int get y0 => t.y.toInt();
  int get w => t.w.toInt();
  int get h => t.h.toInt();

  void set(int x, int y, int c) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    p.set(x0 + x, y0 + y, c);
  }

  int get(int x, int y) => p.get(x0 + x, y0 + y);

  /// A rectangle ([xm], [ym] its corner, [wm] by [hm] metres), at least a
  /// texel each way.
  void rect(double xm, double ym, double wm, double hm, int c) {
    final xa = (xm / tw).round(), ya = (ym / th).round();
    final xb = math.max(xa + 1, ((xm + wm) / tw).round());
    final yb = math.max(ya + 1, ((ym + hm) / th).round());
    for (var y = ya; y < yb; y++) {
      for (var x = xa; x < xb; x++) {
        set(x, y, c);
      }
    }
  }

  /// A rectangle painted texel by texel ([paint] gets the face's
  /// texel).
  void rectBy(double xm, double ym, double wm, double hm,
      int Function(int x, int y) paint) {
    final xa = (xm / tw).round(), ya = (ym / th).round();
    final xb = math.max(xa + 1, ((xm + wm) / tw).round());
    final yb = math.max(ya + 1, ((ym + hm) / th).round());
    for (var y = ya; y < yb; y++) {
      for (var x = xa; x < xb; x++) {
        set(x, y, paint(x0 + x, y0 + y));
      }
    }
  }

  /// A rectangle with an edge [e] metres thick.
  void framed(double xm, double ym, double wm, double hm, int fill, int edge,
      double e) {
    rect(xm, ym, wm, hm, edge);
    final ex = math.max(e, tw), ey = math.max(e, th);
    rect(xm + ex, ym + ey, wm - 2 * ex, hm - 2 * ey, fill);
  }

  /// An outline only.
  void outline(double xm, double ym, double wm, double hm, int c, double e) {
    final ex = math.max(e, tw), ey = math.max(e, th);
    rect(xm, ym, wm, ey, c);
    rect(xm, ym + hm - ey, wm, ey, c);
    rect(xm, ym, ex, hm, c);
    rect(xm + wm - ex, ym, ex, hm, c);
  }
}

// ------------------------------------------------------------ lettering

/// Text drawn by font_kit into a small picture, [pm] metres a font pixel.
class _Ink {
  _Ink(this.buf, this.pm);
  final PixelBuffer buf;
  final double pm;
  double get width => buf.width * pm;
  double get height => buf.height * pm;
}

TextLayout _tight(PixelFont f, TextLayout lay) =>
    TextLayout(lay.lines, f, lay.style, lay.textWidth);

PixelBuffer _render(PixelFont f, TextLayout lay) {
  final pad = lay.style.padding;
  final t = _tight(f, lay);
  final b = PixelBuffer(
    t.width + pad.left + pad.right,
    t.height + pad.top + pad.bottom,
  );
  f.drawLayout(b, t, pad.left, pad.top);
  return b;
}

/// [text] as big as fits [boxW] by [boxH] metres in at most [maxLines]
/// lines (null if there is no room at all).
_Ink? _fitLines(
  PixelFont f,
  String text,
  double boxW,
  double boxH, {
  int maxLines = 3,
  required int ink,
  int? edge,
  int? shadow,
  double? maxPm,
}) {
  if (text.isEmpty) return null;
  final style = PixelTextStyle(
    align: PixelAlign.center,
    color: ink,
    outline: edge,
    shadow: shadow,
  );
  var hi = math.min(boxH / f.cellHeight, boxW / 6);
  if (maxPm != null) hi = math.min(hi, maxPm);
  for (var pm = hi; pm > hi * 0.1; pm *= 0.95) {
    final lay = f.layout(
      text,
      style: style,
      maxWidth: math.max(6, (boxW / pm).floor()),
    );
    if (lay.lines.length > maxLines || lay.height * pm > boxH) continue;
    if (lay.textWidth * pm > boxW) continue;
    return _Ink(_render(f, lay), pm);
  }
  return null;
}

/// Puts [b] on the face, its corner at ([x0], [y0]) texels, each of its
/// dots [sx] by [sy] texels (averaged where they do not line up).
void _blit(_Face fc, PixelBuffer b, double x0, double y0, double sx, double sy) {
  final xa = x0.floor(), xb = (x0 + b.width * sx).ceil();
  final ya = y0.floor(), yb = (y0 + b.height * sy).ceil();
  for (var j = ya; j < yb; j++) {
    final c0 = (j - y0) / sy, c1 = (j + 1 - y0) / sy;
    for (var i = xa; i < xb; i++) {
      final a0 = (i - x0) / sx, a1 = (i + 1 - x0) / sx;
      var cov = 0.0, r = 0.0, g = 0.0, bl = 0.0;
      for (var yy = math.max(0, c0.floor()); yy < math.min(b.height, c1.ceil()); yy++) {
        final wy = math.min(c1, yy + 1.0) - math.max(c0, yy.toDouble());
        if (wy <= 0) continue;
        for (var xx = math.max(0, a0.floor()); xx < math.min(b.width, a1.ceil()); xx++) {
          final wx = math.min(a1, xx + 1.0) - math.max(a0, xx.toDouble());
          if (wx <= 0) continue;
          final px = b.pixels[yy * b.width + xx];
          final a = (px >> 24) & 255;
          if (a == 0) continue;
          final k = wx * wy * a / 255;
          cov += k;
          r += k * ((px >> 16) & 255);
          g += k * ((px >> 8) & 255);
          bl += k * (px & 255);
        }
      }
      if (cov <= 0.03) continue;
      final area = (a1 - a0) * (c1 - c0);
      final alpha = (cov / area * 1.4).clamp(0.0, 1.0);
      final col = 0xFF000000 |
          ((r / cov).round() << 16) |
          ((g / cov).round() << 8) |
          (bl / cov).round();
      if (i < 0 || j < 0 || i >= fc.w || j >= fc.h) continue;
      fc.set(i, j, mix(fc.get(i, j), col, alpha));
    }
  }
}

/// [ink] centred at ([cxm], [cym]) metres from the face's corner.
void _putInk(_Face fc, _Ink ink, double cxm, double cym) => _blit(
  fc,
  ink.buf,
  (cxm - ink.width / 2) / fc.tw,
  (cym - ink.height / 2) / fc.th,
  ink.pm / fc.tw,
  ink.pm / fc.th,
);

PixelBuffer _rotCw(PixelBuffer b) {
  final o = PixelBuffer(b.height, b.width);
  for (var y = 0; y < b.height; y++) {
    for (var x = 0; x < b.width; x++) {
      o.pixels[x * o.width + (b.height - 1 - y)] = b.pixels[y * b.width + x];
    }
  }
  return o;
}

bool _hasKana(String s) => s.runes.any((c) => c >= 0x3040);

/// A title written down the spine: Latin turned to read top to bottom,
/// Japanese stood upright one letter under another. Null if it would be
/// too small to read ([across] by [along] metres).
_Ink? _spineInk(
  PixelFont f,
  String title,
  double across,
  double along,
  double th, {
  required int ink,
  int? shadow,
}) {
  final kana = _hasKana(title);
  final style = PixelTextStyle(
    align: PixelAlign.center,
    color: ink,
    shadow: shadow,
    lineSpacing: kana ? 1 : 0,
  );
  final text = kana
      ? [for (final c in title.runes) String.fromCharCode(c)]
            .where((c) => c.trim().isNotEmpty)
            .join('\n')
      : title;
  final lay = f.layout(text, style: style);
  if (lay.lines.isEmpty) return null;
  var buf = _render(f, lay);
  if (!kana) buf = _rotCw(buf);
  final pm = math.min(across / buf.width, along / buf.height);
  // A letter needs a few texels along the spine to be read.
  if (pm / th < 0.5) return null;
  return _Ink(buf, pm);
}

// ------------------------------------------------------------ stamping

/// How much of each face texel [b] covers when put at ([x0], [y0]) texels,
/// each of its dots [sx] by [sy] texels (0..1; a texel round it to
/// spare). Returns the box's corner and size with the coverage.
(int, int, int, int, List<double>) _coverage(
  PixelBuffer b,
  double x0,
  double y0,
  double sx,
  double sy,
) {
  final xa = x0.floor() - 1, xb = (x0 + b.width * sx).ceil() + 1;
  final ya = y0.floor() - 1, yb = (y0 + b.height * sy).ceil() + 1;
  final w = xb - xa, h = yb - ya;
  final m = List<double>.filled(w * h, 0);
  for (var j = ya; j < yb; j++) {
    final c0 = (j - y0) / sy, c1 = (j + 1 - y0) / sy;
    for (var i = xa; i < xb; i++) {
      final a0 = (i - x0) / sx, a1 = (i + 1 - x0) / sx;
      var cov = 0.0;
      for (var yy = math.max(0, c0.floor()); yy < math.min(b.height, c1.ceil()); yy++) {
        final wy = math.min(c1, yy + 1.0) - math.max(c0, yy.toDouble());
        if (wy <= 0) continue;
        for (var xx = math.max(0, a0.floor()); xx < math.min(b.width, a1.ceil()); xx++) {
          final wx = math.min(a1, xx + 1.0) - math.max(a0, xx.toDouble());
          if (wx <= 0) continue;
          cov += wx * wy * ((b.pixels[yy * b.width + xx] >> 24) & 255) / 255;
        }
      }
      m[(j - ya) * w + (i - xa)] =
          (cov / ((a1 - a0) * (c1 - c0)) * 1.4).clamp(0.0, 1.0);
    }
  }
  return (xa, ya, w, h, m);
}

/// [ink]'s letters stamped into the face at ([cxm], [cym]) metres, lit
/// from the top left: embossed ([style] 'raised': the letters lighter,
/// a lit lip above-left of each stroke, a shadow cast below-right),
/// debossed ('pressed': the letters darker, the hollow's upper-left wall
/// in shadow, its lower-right lip lit) or foil (pressed in and filled
/// with the metal's photo tile, [metal] its colour, glinting along the
/// lit side). The cover's own material shows through embossing and
/// debossing: they only shade what is there.
void _stamp(_Face fc, _Ink ink, double cxm, double cym, String style,
    int metal) {
  final (xa, ya, w, h, m) = _coverage(
    ink.buf,
    (cxm - ink.width / 2) / fc.tw,
    (cym - ink.height / 2) / fc.th,
    ink.pm / fc.tw,
    ink.pm / fc.th,
  );
  double at(int i, int j) =>
      i < 0 || j < 0 || i >= w || j >= h ? 0 : m[j * w + i];
  final out = <(int, int, int)>[];
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      final x = xa + i, y = ya + j;
      if (x < 0 || y < 0 || x >= fc.w || y >= fc.h) continue;
      final base = fc.get(x, y);
      final me = at(i, j);
      // A letter's texel up-left (its lit side faces here) or down-right.
      final ul = math.max(at(i - 1, j - 1), math.max(at(i - 1, j), at(i, j - 1)));
      final dr = math.max(at(i + 1, j + 1), math.max(at(i + 1, j), at(i, j + 1)));
      int? c;
      if (me > 0.5) {
        c = switch (style) {
          'raised' => mix(shade(base, 1.12), 0xFFFFFFFF, 0.2),
          'pressed' => shade(base, 0.6),
          _ => () {
            final g = _metalTexel(metal, fc.x0 + x, fc.y0 + y);
            // The lit edge of the foil glints.
            return ul < 0.5 ? mix(g, 0xFFFFFFFF, 0.4) : g;
          }(),
        };
        c = mix(base, c, ((me - 0.5) * 2.5).clamp(0.0, 1.0));
      } else if (dr > 0.5) {
        // Just above-left of a stroke.
        c = style == 'raised'
            ? mix(base, 0xFFFFFFFF, 0.45)
            : shade(base, 0.42);
      } else if (ul > 0.5) {
        // Just below-right of a stroke.
        c = style == 'raised'
            ? shade(base, 0.45)
            : mix(base, 0xFFFFFFFF, 0.38);
      }
      if (c != null) out.add((x, y, c));
    }
  }
  for (final (x, y, c) in out) {
    fc.set(x, y, c);
  }
}

/// The title [ink] put on the way the book asks: printed, or stamped.
void _title(_Face fc, _Art a, _Ink ink, double cxm, double cym) =>
    a.printed
        ? _putInk(fc, ink, cxm, cym)
        : _stamp(fc, ink, cxm, cym, a.letters, a.metal);

// ------------------------------------------------------------ emblems

typedef _Sdf = double Function(double u, double v);

double _circ(double u, double v, double cx, double cy, double r) =>
    math.sqrt((u - cx) * (u - cx) + (v - cy) * (v - cy)) - r;

double _boxd(double u, double v, double cx, double cy, double hx, double hy) {
  final dx = (u - cx).abs() - hx, dy = (v - cy).abs() - hy;
  return math.sqrt(math.pow(math.max(dx, 0), 2) + math.pow(math.max(dy, 0), 2)) +
      math.min(math.max(dx, dy), 0);
}

/// Signed distance to a polygon of flat x, y [pts] (negative inside).
double _polyd(double u, double v, List<double> pts) {
  final n = pts.length ~/ 2;
  var d = double.infinity;
  var inside = false;
  for (var i = 0, j = n - 1; i < n; j = i++) {
    final ax = pts[2 * i], ay = pts[2 * i + 1];
    final bx = pts[2 * j], by = pts[2 * j + 1];
    final ex = bx - ax, ey = by - ay;
    final t = (((u - ax) * ex + (v - ay) * ey) / (ex * ex + ey * ey)).clamp(0.0, 1.0);
    final px = ax + ex * t - u, py = ay + ey * t - v;
    d = math.min(d, math.sqrt(px * px + py * py));
    if ((ay > v) != (by > v) && u < (bx - ax) * (v - ay) / (by - ay) + ax) {
      inside = !inside;
    }
  }
  return inside ? -d : d;
}

_Sdf _turned(_Sdf f, double a) {
  final c = math.cos(a), s = math.sin(a);
  return (u, v) => f(u * c + v * s, -u * s + v * c);
}

/// A shape's layers, painted in order: how far inside, what it is filled
/// with (1 main, 2 line, 3 detail) and what its rim is (default: line).
typedef _Layer = (_Sdf, int fill, int rim);

List<double> _star(double outer, double inner, {int n = 5, double cy = 0}) => [
  for (var k = 0; k < 2 * n; k++) ...[
    (k.isEven ? outer : inner) * math.cos(-math.pi / 2 + k * math.pi / n),
    (k.isEven ? outer : inner) * math.sin(-math.pi / 2 + k * math.pi / n) + cy,
  ],
];

List<_Layer> _emblemLayers(String id) {
  switch (id) {
    case 'star':
      final st = _star(0.98, 0.42);
      return [((u, v) => _polyd(u, v, st), 1, 2)];
    case 'moon':
      final tiny = _star(0.2, 0.09);
      return [
        ((u, v) => math.max(_circ(u, v, -0.1, 0, 0.9), -_circ(u, v, 0.4, -0.12, 0.74)), 1, 2),
        ((u, v) => _polyd(u - 0.52, v + 0.2, tiny), 3, 2),
      ];
    case 'eye':
      return [
        ((u, v) => math.max(_circ(u, v, 0, 1.1, 1.52), _circ(u, v, 0, -1.1, 1.52)), 1, 2),
        ((u, v) => _circ(u, v, 0, 0, 0.4), 3, 2),
        ((u, v) => _circ(u, v, 0, 0, 0.17), 2, 2),
      ];
    case 'sword':
      final blade = [0.0, -1.0, 0.14, -0.62, 0.14, 0.3, -0.14, 0.3, -0.14, -0.62];
      return [
        (_turned((u, v) => _polyd(u, v, blade), 0.7), 1, 2),
        (_turned((u, v) => _boxd(u, v, 0, 0.36, 0.46, 0.08), 0.7), 3, 2),
        (_turned((u, v) => _boxd(u, v, 0, 0.62, 0.075, 0.17), 0.7), 2, 2),
        (_turned((u, v) => _circ(u, v, 0, 0.86, 0.12), 0.7), 3, 2),
      ];
    case 'flower':
      return [
        for (var k = 0; k < 5; k++)
          (
            (u, v) => _circ(
              u,
              v,
              0.56 * math.cos(-math.pi / 2 + k * 2 * math.pi / 5),
              0.56 * math.sin(-math.pi / 2 + k * 2 * math.pi / 5),
              0.4,
            ),
            1,
            2,
          ),
        ((u, v) => _circ(u, v, 0, 0, 0.3), 3, 2),
      ];
    case 'skull':
      return [
        ((u, v) => math.min(_circ(u, v, 0, -0.18, 0.72), _boxd(u, v, 0, 0.5, 0.4, 0.3)), 1, 2),
        ((u, v) => _circ(u, v, -0.3, -0.12, 0.22), 2, 2),
        ((u, v) => _circ(u, v, 0.3, -0.12, 0.22), 2, 2),
        ((u, v) => _polyd(u, v, [0.0, 0.08, 0.1, 0.34, -0.1, 0.34]), 2, 2),
        ((u, v) => _boxd(u, v, 0, 0.66, 0.015, 0.13), 2, 2),
        ((u, v) => _boxd(u, v, -0.17, 0.66, 0.015, 0.13), 2, 2),
        ((u, v) => _boxd(u, v, 0.17, 0.66, 0.015, 0.13), 2, 2),
      ];
    case 'sun':
      return [
        for (var k = 0; k < 10; k++)
          (
            _turned(
              (u, v) => _polyd(u, v, [0.0, -1.0, 0.17, -0.62, -0.17, -0.62]),
              k * math.pi / 5,
            ),
            3,
            2,
          ),
        ((u, v) => _circ(u, v, 0, 0, 0.56), 1, 2),
      ];
  }
  return const [];
}

/// Emblem [id] ([sizeM] metres across) centred at ([cxm], [cym]); drawn
/// smoothly (nine samples a texel).
void _emblem(_Face fc, String id, double cxm, double cym, double sizeM,
    int main, int line, int detail) {
  final layers = _emblemLayers(id);
  if (layers.isEmpty) return;
  final half = sizeM / 2;
  final xa = ((cxm - half) / fc.tw).floor(), xb = ((cxm + half) / fc.tw).ceil();
  final ya = ((cym - half) / fc.th).floor(), yb = ((cym + half) / fc.th).ceil();
  final cols = [0, main, line, detail];
  const rimW = 0.11;
  for (var y = ya; y <= yb; y++) {
    for (var x = xa; x <= xb; x++) {
      var r = 0, g = 0, b = 0, hit = 0;
      for (var sy = 0; sy < 3; sy++) {
        for (var sx = 0; sx < 3; sx++) {
          final u = ((x + (sx + 0.5) / 3) * fc.tw - cxm) / half;
          final v = ((y + (sy + 0.5) / 3) * fc.th - cym) / half;
          var m = 0;
          for (final (f, fill, rim) in layers) {
            final d = f(u, v);
            if (d < 0) m = d < -rimW ? fill : rim;
          }
          if (m == 0) continue;
          final c = cols[m];
          r += (c >> 16) & 255;
          g += (c >> 8) & 255;
          b += c & 255;
          hit++;
        }
      }
      if (hit == 0) continue;
      final c = 0xFF000000 | ((r ~/ hit) << 16) | ((g ~/ hit) << 8) | (b ~/ hit);
      fc.set(x, y, hit == 9 ? c : mix(fc.get(x, y), c, hit / 9));
    }
  }
}

void _rect(_Page p, int x0, int y0, int w, int h, int c) {
  for (var y = y0; y < y0 + h; y++) {
    for (var x = x0; x < x0 + w; x++) {
      p.set(x, y, c);
    }
  }
}

/// Region [t] painted as the cover material [material] in colour [base]
/// ([tw] by [th] metres a texel): the owner's photo tiles, sampled at
/// their real size so the grain keeps its shape on a tall cover or a
/// narrow spine. Cloth is the Fabric Lab's weave, leather and paper their
/// photo tiles; glossy card is moulded plastic's fine pebble under an
/// enamel-like glaze that catches a slanting light.
void _coverTexture(_Page p, Tex t, String material, int base, int seed,
    double tw, double th) {
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  final glaze = materialShine(JewelMaterial.enamel, base, 1);
  for (var y = 0; y < t.h; y++) {
    for (var x = 0; x < t.w; x++) {
      final gx = x0 + x, gy = y0 + y;
      final (ux, uy) = _grainAt(x, y, tw, th);
      // (Leather's pebble is finer than a sheet's fibres.)
      final (lx, ly) = _grainAt(x, y, tw * 1.5, th * 1.5);
      // (A broad, faint mottle: no two repeats of a tile quite alike.)
      final n = _noise(gx, gy, seed, cell: 12);
      final c = switch (material) {
        'cloth' => () {
          final d = clothAt(_bookCloth, x, y)! * 0.5;
          final c = d < 0
              ? mix(base, shade(base, 0.6), -d)
              : mix(base, mix(base, 0xFFFFFFFF, 0.3), d);
          return shade(c, 0.97 + 0.04 * n);
        }(),
        'leather' => shade(
          _leatherTile.texel(base, lx, ly, gain: 0.85),
          0.93 + 0.1 * n,
        ),
        'paper' => shade(
          _paperTile.texel(base, ux, uy, gain: 1.0),
          0.98 + 0.03 * n,
        ),
        _ => () {
          var c = materialTexel(JewelMaterial.plastic, base, ux, uy);
          // The glaze: a slanting band of light.
          final s = ((x * tw + y * th * 0.5) / 0.0016).floor() % 90;
          if (s < 10) c = mix(c, glaze, 0.32 - s * 0.03);
          return c;
        }(),
      };
      p.set(gx, gy, c);
    }
  }
}

/// Scuffs, rubbed edges and dark scratches on region [t] ([wear] 0..1).
void _wearOut(_Page p, Tex t, double wear, int seed, int paper) {
  if (wear <= 0) return;
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  final w = t.w.toInt(), h = t.h.toInt();
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final d = math.min(math.min(x, y), math.min(w - 1 - x, h - 1 - y));
      final corner = math.min(x, w - 1 - x) + math.min(y, h - 1 - y);
      final prob =
          wear * (0.85 * math.exp(-d / 5) + 0.9 * math.exp(-corner / 7) + 0.06);
      final r = _hash(x0 + x, y0 + y, seed + 11);
      final gx = x0 + x, gy = y0 + y;
      if (r < prob * 0.55) {
        p.set(gx, gy, mix(p.get(gx, gy), paper, 0.6));
      } else if (_hash(gx, gy, seed + 13) < wear * 0.035) {
        p.set(gx, gy, shade(p.get(gx, gy), 0.68));
      }
    }
  }
}

// ------------------------------------------------------------ cover art

/// What a cover is drawn from.
class _Art {
  _Art(this.d, this.font, this.title, this.h, this.w, this.cover, this.accent,
      this.ink, this.seed);
  final GameItemDesign d;
  final PixelFont font;
  final String title;
  final double h, w;
  final int cover, accent, ink, seed;

  String get layout => d.part('bookLayout', 'band');
  String get emblem => d.part('bookEmblem', 'none');
  String get border => d.part('bookBorder', 'none');
  int get dark => mix(cover, 0xFF000000, 0.72);

  /// How the title is put on: printed, embossed, debossed or foil.
  String get letters => d.part('bookLetters', 'ink');
  bool get printed => letters == 'ink';
  int get metal => _col(d, 'bookMetal');
}

/// A frame round the cover: one line or two.
void _frame(_Face fc, _Art a) {
  if (a.border == 'none') return;
  final m = 0.052 * a.w;
  final c = _pick(a.cover, [a.accent, a.ink]);
  final t = 0.0016;
  fc.outline(m, m, a.w - 2 * m, a.h - 2 * m, c, t);
  if (a.border == 'double') {
    fc.outline(m + 0.0042, m + 0.0042, a.w - 2 * m - 0.0084,
        a.h - 2 * m - 0.0084, c, t * 0.6);
    // Little squares in the corners.
    for (final (x, y) in [
      (m, m), (a.w - m - 0.0046, m), (m, a.h - m - 0.0046),
      (a.w - m - 0.0046, a.h - m - 0.0046),
    ]) {
      fc.rect(x - 0.0006, y - 0.0006, 0.0058, 0.0058, c);
    }
  }
}

void _emblemOn(_Face fc, _Art a, double cx, double cy, double size) {
  if (a.emblem == 'none') return;
  final main = _pick(a.cover, [a.accent, a.ink]);
  final other = main == a.accent ? a.ink : a.accent;
  final detail = (_lum(other) - _lum(a.cover)).abs() > 0.25 ? other : shade(main, 0.7);
  _emblem(fc, a.emblem, cx, cy, size, main, a.dark, detail);
}

/// The title on a band across the cover.
void _bandArt(_Face fc, _Art a) {
  final hasEmblem = a.emblem != 'none';
  final bw = a.w * 0.8, bh = a.h * (hasEmblem ? 0.22 : 0.26);
  final cy = a.h * (hasEmblem ? 0.28 : 0.4);
  final x = (a.w - bw) / 2, y = cy - bh / 2;
  fc.rect(x + 0.0012, y + 0.0016, bw, bh, a.dark);
  fc.framed(x, y, bw, bh, a.accent, shade(a.accent, 0.62), 0.0016);
  final inkc = _pick(a.accent, [a.ink, 0xFF1E1B26, 0xFFF4EFE2]);
  final t = _fitLines(a.font, a.title, bw * 0.88, bh * 0.78, ink: inkc);
  if (t != null) _title(fc, a, t, a.w / 2, cy);
  if (hasEmblem) {
    _emblemOn(fc, a, a.w / 2, a.h * 0.68, math.min(a.w * 0.44, a.h * 0.3));
  }
}

/// Big lettering straight on the cover.
void _plainArt(_Face fc, _Art a) {
  final hasEmblem = a.emblem != 'none';
  final cy = a.h * (hasEmblem ? 0.27 : 0.42);
  final inkc = _pick(a.cover, [a.ink, a.accent]);
  final t = _fitLines(
    a.font,
    a.title,
    a.w * 0.82,
    a.h * (hasEmblem ? 0.28 : 0.4),
    ink: inkc,
    shadow: a.printed ? a.dark : null,
  );
  if (t != null) _title(fc, a, t, a.w / 2, cy);
  if (hasEmblem) {
    _emblemOn(fc, a, a.w / 2, a.h * 0.68, math.min(a.w * 0.44, a.h * 0.3));
  }
}

/// A comic's cover: the title as a logo, panels of halftone and bold
/// shapes round gutters of paper.
void _panelsArt(_Face fc, _Art a) {
  final paper = 0xFFF4EFE2;
  final gx = 0.0034, m = a.w * (a.border == 'none' ? 0.045 : 0.085);
  final logoH = a.h * 0.16;
  final dark = shade(a.cover, 0.3);
  final t = _fitLines(
    a.font,
    a.title,
    a.w - 2 * m,
    logoH,
    maxLines: 2,
    ink: _pick(a.cover, [a.ink, 0xFFFFE36E]),
    edge: a.printed ? dark : null,
    shadow: null,
  );
  if (t != null) _title(fc, a, t, a.w / 2, m + logoH / 2 - 0.001);
  final top = m + logoH + gx, bottom = a.h - m;
  // The gutters are paper.
  fc.rect(m - gx, top - gx, a.w - 2 * m + 2 * gx, bottom - top + 2 * gx, paper);
  final lay = (a.seed ~/ 3) % 2;
  // Rows of panels: each row's height share and where it splits.
  final rows = lay == 0
      ? [(0.36, <double>[]), (0.3, [0.42]), (0.34, [0.6])]
      : [(0.3, [0.55]), (0.4, <double>[]), (0.3, [0.4])];
  final fills = [a.accent, shade(a.cover, 1.0), mix(a.cover, 0xFFFFFFFF, 0.35),
      mix(a.accent, a.cover, 0.55), a.ink];
  const shapes = ['star', 'sun', 'eye', 'moon', 'flower'];
  var n = 0, y = top;
  final total = bottom - top - gx * (rows.length - 1);
  for (final (share, splits) in rows) {
    final ph = total * share;
    final xs = [0.0, ...splits, 1.0];
    for (var k = 0; k + 1 < xs.length; k++) {
      final x0 = m + (a.w - 2 * m) * xs[k] + (k > 0 ? gx / 2 : 0);
      final x1 = m + (a.w - 2 * m) * xs[k + 1] - (k + 2 < xs.length ? gx / 2 : 0);
      final pw = x1 - x0;
      final fill = fills[(n + a.seed) % fills.length];
      fc.framed(x0, y, pw, ph, fill, 0xFF1E1B26, 0.0016);
      // Halftone dots fading across the panel.
      final ix0 = ((x0 + 0.002) / fc.tw).round(), ix1 = ((x1 - 0.002) / fc.tw).round();
      final iy0 = ((y + 0.002) / fc.th).round(), iy1 = ((y + ph - 0.002) / fc.th).round();
      final dotc = shade(fill, 0.78);
      for (var yy = iy0; yy < iy1; yy++) {
        for (var xx = ix0; xx < ix1; xx++) {
          final tt = (yy - iy0) / math.max(1, iy1 - iy0);
          if ((xx + yy) % 2 == 0 && _dither(xx, yy, tt * 0.7)) fc.set(xx, yy, dotc);
        }
      }
      final size = math.min(pw, ph) * 0.74;
      final sc = fill == a.ink ? a.cover : _pick(fill, [a.ink, a.accent, a.cover]);
      _emblem(fc, shapes[(n * 2 + a.seed) % shapes.length], (x0 + x1) / 2,
          y + ph / 2, size, sc, 0xFF1E1B26, mix(sc, fill, 0.55));
      n++;
    }
    y += ph + gx;
  }
}

/// The front cover's art.
void _frontArt(_Face fc, _Art a) {
  _frame(fc, a);
  switch (a.layout) {
    case 'panels':
      _panelsArt(fc, a);
    case 'plain':
      _plainArt(fc, a);
    default:
      _bandArt(fc, a);
  }
}

const _blurbs = [
  'A quiet town keeps one lantern lit. Someone must find out why.',
  'Three friends, one old map and a very long night.',
  'The tide goes out and takes the harbour with it.',
  'Some doors only open from the other side.',
  'A garden, a kettle and a secret in the soup.',
  'Every star was a wish. This is the story of one.',
];

/// The back cover: a few lines of blurb in the book's own font, a bar
/// code.
void _backArt(_Face fc, _Art a) {
  final blurb = _blurbs[a.seed.abs() % _blurbs.length];
  final inkc = _pick(a.cover, [a.ink, 0xFFF4EFE2, 0xFF1E1B26]);
  final pm = a.w * 0.0072;
  final style = PixelTextStyle(color: inkc, align: PixelAlign.left);
  final mw = a.w * 0.72;
  final lay = a.font.layout(blurb, style: style, maxWidth: (mw / pm).floor());
  final ink = _Ink(_render(a.font, lay), pm);
  _blit(fc, ink.buf, a.w * 0.14 / fc.tw, a.h * 0.13 / fc.th, pm / fc.tw, pm / fc.th);
  // A short title line in the accent.
  final small = _fitLines(a.font, a.title, a.w * 0.5, a.h * 0.04,
      maxLines: 1, ink: _pick(a.cover, [a.accent, a.ink]));
  if (small != null) _putInk(fc, small, a.w * 0.14 + small.width / 2, a.h * 0.075);
  // The bar code on a white label.
  final bx = a.w * 0.52, by = a.h * 0.83, bw = a.w * 0.36, bh = a.h * 0.11;
  fc.rect(bx, by, bw, bh, 0xFFF4EFE2);
  final x0 = ((bx + 0.003) / fc.tw).round(), x1 = ((bx + bw - 0.003) / fc.tw).round();
  final y0 = ((by + 0.003) / fc.th).round(), y1 = ((by + bh - 0.003) / fc.th).round();
  for (var x = x0; x < x1; x++) {
    if (_hash(x, 5, a.seed) < 0.55) {
      for (var y = y0; y < y1; y++) {
        fc.set(x, y, 0xFF1E1B26);
      }
    }
  }
}

/// The spine: accent bands, the title running down it (when it can be
/// read), staples or stitches; a book too thin for lettering gets a
/// strip of the accent colour instead.
void _spineArt(_Face fc, _Art a, String spine, int metal, double spineW) {
  final ink = _spineInk(
    a.font,
    a.title,
    spineW * 0.8,
    a.h * 0.66,
    fc.th,
    ink: _pick(a.cover, [a.ink, a.accent]),
    shadow: a.printed ? a.dark : null,
  );
  final bandH = a.h * 0.03;
  if (ink != null) {
    fc.rect(0, a.h * 0.04, spineW, bandH, a.accent);
    fc.rect(0, a.h * 0.96 - bandH, spineW, bandH, a.accent);
    _title(fc, a, ink, spineW / 2, a.h * 0.5);
  } else {
    // A strip that shows from the side: accent, edged in the dark.
    fc.rect(0, 0, spineW, a.h, a.accent);
    fc.rect(0, 0, spineW * 0.16, a.h, shade(a.accent, 0.62));
    fc.rect(spineW * 0.84, 0, spineW * 0.16, a.h, shade(a.accent, 0.62));
    fc.rect(0, a.h * 0.045, spineW, a.h * 0.012, a.cover);
    fc.rect(0, a.h * 0.943, spineW, a.h * 0.012, a.cover);
  }
  if (spine == 'stapled') {
    final sw = math.min(spineW * 0.5, 0.0016);
    for (final y in [a.h * 0.2, a.h * 0.8]) {
      fc.rectBy(spineW / 2 - sw / 2, y, sw, 0.012,
          (x, yy) => _metalTexel(metal, x, yy));
      fc.rectBy(spineW / 2 - sw / 2, y + 0.002, sw * 0.4, 0.008,
          (x, yy) => mix(_metalTexel(metal, x, yy), 0xFFFFFFFF, 0.3));
    }
  } else if (spine == 'stitched') {
    for (var y = a.h * 0.1; y < a.h * 0.9; y += 0.012) {
      fc.rect(spineW / 2 - 0.0007, y, 0.0014, 0.0045, mix(a.cover, 0xFFF4EFE2, 0.8));
    }
  }
}

/// A page block's edge: [t] is sheets across its thickness.
void _edgeTexture(
  _Page p,
  Tex t,
  String edges,
  int pages,
  int metal,
  double wear,
  int seed,
) {
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  final base = switch (edges) {
    'white' => mix(pages, 0xFFFFFFFF, 0.55),
    'aged' => mix(shade(pages, 0.82), 0xFF8A6A3A, 0.3),
    'gilded' => metal,
    _ => pages,
  };
  for (var y = 0; y < t.h; y++) {
    for (var x = 0; x < t.w; x++) {
      final gx = x0 + x, gy = y0 + y;
      final n = _noise(gx, gy, seed + 3, cell: 8);
      // Sheets across (u), the paper's grain along them; gilding is the
      // metal's own tile.
      var c = edges == 'gilded'
          ? _metalTexel(metal, x ~/ 2, y)
          : _paperTile.texel(shade(base, 0.96 + 0.06 * n), x * 3, y, gain: 1.5);
      if (x % 3 == 0) c = shade(c, 0.86);
      if (edges == 'aged') {
        final b = _noise(gx, gy, seed + 7, cell: 9);
        if (b > 0.6) c = mix(c, 0xFF7A5028, (b - 0.6) * 1.3);
      } else if (edges == 'gilded') {
        if ((x + y ~/ 2) % 11 < 2) c = mix(c, 0xFFFFFFFF, 0.2);
      }
      if (wear > 0) c = mix(c, 0xFF8A7048, wear * 0.3 * n);
      p.set(gx, gy, c);
    }
  }
}

// ------------------------------------------------------------ hardware

/// A metal plate picture: [base]'s photo tile with a rim, 4 rivets.
void _plate(_Page p, Tex t, int base) {
  final x0 = t.x.toInt(), y0 = t.y.toInt(), w = t.w.toInt(), h = t.h.toInt();
  _metalFill(p, x0, y0, w, h, base, 0.62);
  _metalFill(p, x0 + 2, y0 + 2, w - 4, h - 4, base);
  _metalFill(p, x0 + 3, y0 + 3, w - 6, 2, base, 1.18);
  _metalFill(p, x0 + 3, y0 + 3, 2, h - 6, base, 1.1);
  for (final (rx, ry) in [(5, 5), (w - 7, 5), (5, h - 7), (w - 7, h - 7)]) {
    _rect(p, x0 + rx, y0 + ry, 2, 2, shade(base, 0.7));
    p.set(x0 + rx, y0 + ry, mix(base, 0xFFFFFFFF, 0.5));
  }
}

void _lockPlate(_Page p, Tex t, int metal) {
  _plate(p, t, metal);
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  const dark = 0xFF1E1B26;
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final dx = x - 15.5, dy = y - 12.5;
      if (dx * dx + dy * dy <= 20) p.set(x0 + x, y0 + y, dark);
    }
  }
  for (var y = 14; y < 25; y++) {
    final half = 1.6 + (y - 14) * 0.28;
    for (var x = 0; x < 32; x++) {
      if ((x - 15.5).abs() <= half) p.set(x0 + x, y0 + y, dark);
    }
  }
}

void _catchPlate(_Page p, Tex t, int metal, int gem) {
  _plate(p, t, metal);
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final d = (x - 15.5).abs() + (y - 15.5).abs();
      if (d <= 9) p.set(x0 + x, y0 + y, d <= 7 ? gem : shade(metal, 0.6));
      if (d <= 7 && x < 15 && y < 15 && d >= 4) p.set(x0 + x, y0 + y, mix(gem, 0xFFFFFFFF, 0.4));
    }
  }
}

void _bucklePlate(_Page p, Tex t, int metal) {
  _plate(p, t, metal);
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  const dark = 0xFF1E1B26;
  _rect(p, x0 + 7, y0 + 8, 18, 16, dark);
  // The prong across the opening.
  _metalFill(p, x0 + 7, y0 + 14, 18, 3, metal);
  _metalFill(p, x0 + 7, y0 + 14, 18, 1, metal, 1.2);
}

/// A book's page: both covers, the spine, the page edges and swatches.
Uint32List paintBookPage(GameItemDesign d, int scale) {
  final p = _blank();
  final k = BookDims(d);
  final spec = k.spec;
  final seed = 3 + bookSpecs.indexWhere((b) => b.id == spec.id) * 17;
  final cover = _col(d, 'bookCover'), accent = _col(d, 'bookAccent');
  final ink = _col(d, 'bookInk'), pages = _col(d, 'bookPages');
  final metal = _col(d, 'bookMetal');
  final material = d.part('bookMaterial', 'cloth');
  final spine = d.part('bookSpine', 'flat');
  final wear = ItemKit.slider('bookWear')!.valueIn(d);
  final paper = mix(pages, 0xFFFFFFFF, 0.2);
  final title = bookTitleOf(d);
  var th = 7;
  for (final c in title.runes) {
    th = (th * 31 + c) & 0xFFFFFF;
  }
  final art = _Art(d, bookFontOf(d.part('bookFont', 'dialog')), title, k.h,
      k.w, cover, accent, ink, th);

  final front = _Face(p, BAtlas.front, k.w / 128, k.h / 128);
  final back = _Face(p, BAtlas.back, k.w / 128, k.h / 128);
  final spineW = 2 * k.pz;
  final spineF = _Face(p, BAtlas.spine, spineW / 48, k.h / 128);

  for (final (t, f) in [
    (BAtlas.front, front),
    (BAtlas.back, back),
    (BAtlas.spine, spineF),
  ]) {
    _coverTexture(p, t, material, cover, seed, f.tw, f.th);
  }
  _frontArt(front, art);
  _backArt(back, art);
  _spineArt(spineF, art, spine, metal, spineW);
  for (final t in [BAtlas.front, BAtlas.back, BAtlas.spine]) {
    _wearOut(p, t, wear, seed, paper);
  }
  _edgeTexture(
    p,
    BAtlas.edge,
    d.part('bookEdges', 'cream'),
    pages,
    metal,
    wear,
    seed,
  );

  final flat = switch (material) {
    'leather' => shade(cover, 0.8),
    'glossy' => cover,
    _ => shade(cover, 0.94),
  };
  p.fill(BAtlas.coverFlat, flat);
  final endPaper = mix(cover, pages, 0.62);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      p.set(BAtlas.inner.x.toInt() + x, BAtlas.inner.y.toInt() + y,
          _paperTile.texel(endPaper, x, y, gain: 1.5));
    }
  }
  p.fill(BAtlas.metal, metal);
  final mt = BAtlas.metalTile;
  _metalFill(p, mt.x.toInt(), mt.y.toInt(), mt.w.toInt(), mt.h.toInt(), metal);
  p.fill(BAtlas.band, shade(accent, 0.95));
  p.fill(BAtlas.spineFlat, shade(flat, 0.95));
  p.fill(BAtlas.pagesFlat, pages);
  p.fill(BAtlas.dark, 0xFF26262B);
  p.fill(BAtlas.strap, mix(shade(accent, 0.72), cover, 0.25));
  p.fill(BAtlas.ribbon, _col(d, 'bookRibbon'));
  _lockPlate(p, BAtlas.lock, metal);
  _catchPlate(p, BAtlas.catchPlate, metal, accent);
  _bucklePlate(p, BAtlas.buckle, metal);
  return _scaled(p, scale);
}
