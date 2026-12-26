part of 'paint.dart';

/// The page's regions for books.
abstract final class BAtlas {
  static const front = Tex(0, 0, 128, 128);
  static const back = Tex(128, 0, 128, 128);
  static const spine = Tex(0, 128, 48, 128);

  /// The parts of those regions a book's covers use ([cw] by [ch] and
  /// [sw] across: coverTexels).
  static Tex frontOf(int cw, int ch) => Tex(0, 0, cw.toDouble(), ch.toDouble());
  static Tex backOf(int cw, int ch) =>
      Tex(128, 0, cw.toDouble(), ch.toDouble());
  static Tex spineOf(int sw, int ch) =>
      Tex(0, 128, sw.toDouble(), ch.toDouble());

  /// The obi band's strip (back, spine, front along it), a price sticker,
  /// a library label, the index tabs.
  static const obi = Tex(112, 160, 144, 32);
  static const sticker = Tex(48, 224, 24, 16);
  static const label = Tex(80, 224, 16, 24);
  static Tex tab(int i) => Tex(104.0 + i * 16, 224, 16, 16);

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
      ribbon = _sw(8),
      // (A clear jacket's and tape's tint: what shows through is
      // multiplied by it.)
      jacket = _sw(
        9,
      ),
      tape = _sw(10),
      obiEdge = _sw(11),
      stickerEdge = _sw(12),
      labelEdge = _sw(13);
  static Tex tabEdge(int i) => _sw(14 + i);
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

/// [ink], the colour picked for the lettering, where it reads on [bg];
/// else the one of [others] that reads best.
int _inkOn(int bg, int ink, List<int> others) =>
    (_lum(ink) - _lum(bg)).abs() >= 0.34 ? ink : _pick(bg, others);

// ------------------------------------------------------------ materials

/// The owner's photo tiles a book is made of (character_kit's): paper
/// for its pages, leather and paper covers; cloth for cloth covers.
final PhotoTile _paperTile = photoTile('paper')!,
    _leatherTile = photoTile('leather')!;

/// The cloth a cloth cover is: the Fabric Lab's smooth taffeta photo
/// tile, one tile texel a page texel (its weave is finer than a
/// texel), a fine even weave like book cloth.
const _bookCloth = 'taffeta_smooth';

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
void _metalFill(
  _Page p,
  int x0,
  int y0,
  int w,
  int h,
  int metal, [
  double k = 1,
]) {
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
  void rectBy(
    double xm,
    double ym,
    double wm,
    double hm,
    int Function(int x, int y) paint,
  ) {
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
  void framed(
    double xm,
    double ym,
    double wm,
    double hm,
    int fill,
    int edge,
    double e,
  ) {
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
void _blit(
  _Face fc,
  PixelBuffer b,
  double x0,
  double y0,
  double sx,
  double sy,
) {
  final xa = x0.floor(), xb = (x0 + b.width * sx).ceil();
  final ya = y0.floor(), yb = (y0 + b.height * sy).ceil();
  for (var j = ya; j < yb; j++) {
    final c0 = (j - y0) / sy, c1 = (j + 1 - y0) / sy;
    for (var i = xa; i < xb; i++) {
      final a0 = (i - x0) / sx, a1 = (i + 1 - x0) / sx;
      var cov = 0.0, r = 0.0, g = 0.0, bl = 0.0;
      for (
        var yy = math.max(0, c0.floor());
        yy < math.min(b.height, c1.ceil());
        yy++
      ) {
        final wy = math.min(c1, yy + 1.0) - math.max(c0, yy.toDouble());
        if (wy <= 0) continue;
        for (
          var xx = math.max(0, a0.floor());
          xx < math.min(b.width, a1.ceil());
          xx++
        ) {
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
      final col =
          0xFF000000 |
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
      for (
        var yy = math.max(0, c0.floor());
        yy < math.min(b.height, c1.ceil());
        yy++
      ) {
        final wy = math.min(c1, yy + 1.0) - math.max(c0, yy.toDouble());
        if (wy <= 0) continue;
        for (
          var xx = math.max(0, a0.floor());
          xx < math.min(b.width, a1.ceil());
          xx++
        ) {
          final wx = math.min(a1, xx + 1.0) - math.max(a0, xx.toDouble());
          if (wx <= 0) continue;
          cov += wx * wy * ((b.pixels[yy * b.width + xx] >> 24) & 255) / 255;
        }
      }
      m[(j - ya) * w + (i - xa)] = (cov / ((a1 - a0) * (c1 - c0)) * 1.4).clamp(
        0.0,
        1.0,
      );
    }
  }
  return (xa, ya, w, h, m);
}

/// [ink]'s letters stamped into the face at ([cxm], [cym]) metres
/// ([_stampCov]: embossed, debossed or gilt).
void _stamp(
  _Face fc,
  _Ink ink,
  double cxm,
  double cym,
  String style,
  int metal,
) => _stampCov(
  fc,
  _coverage(
    ink.buf,
    (cxm - ink.width / 2) / fc.tw,
    (cym - ink.height / 2) / fc.th,
    ink.pm / fc.tw,
    ink.pm / fc.th,
  ),
  style,
  metal,
  null,
);

/// The title [ink] put on the way the book asks: printed, stamped, or
/// printed on a pasted paper label.
void _title(_Face fc, _Art a, _Ink ink, double cxm, double cym) {
  if (a.letters == 'label') {
    final paper = mix(_col(a.d, 'bookPages'), 0xFFFFFFFF, 0.3);
    final pw = ink.width + 4 * fc.tw, ph = ink.height + 4 * fc.th;
    final x0 = cxm - pw / 2, y0 = cym - ph / 2;
    fc.rect(
      x0 + fc.tw,
      y0 + fc.th,
      pw,
      ph,
      shade(
        fc.get(
          (cxm / fc.tw).floor().clamp(0, fc.w - 1),
          ((y0 + ph) / fc.th).floor().clamp(0, fc.h - 1),
        ),
        0.55,
      ),
    );
    fc.rectBy(x0, y0, pw, ph, (x, y) => _paperTile.texel(paper, x + 7, y + 3));
    // (Printed in a dark ink that reads on the paper.)
    final dark = _inkOn(paper, a.ink, [a.cover, 0xFF1E1B26]);
    final b = PixelBuffer(ink.buf.width, ink.buf.height);
    for (var i = 0; i < b.pixels.length; i++) {
      if ((ink.buf.pixels[i] >> 24) & 255 > 0) b.pixels[i] = dark;
    }
    _putInk(fc, _Ink(b, ink.pm), cxm, cym);
    return;
  }
  a.printed
      ? _putInk(fc, ink, cxm, cym)
      : _stamp(fc, ink, cxm, cym, a.letters, a.metal);
}

// ------------------------------------------------------------ emblems

typedef _Sdf = double Function(double u, double v);

double _circ(double u, double v, double cx, double cy, double r) =>
    math.sqrt((u - cx) * (u - cx) + (v - cy) * (v - cy)) - r;

double _boxd(double u, double v, double cx, double cy, double hx, double hy) {
  final dx = (u - cx).abs() - hx, dy = (v - cy).abs() - hy;
  return math.sqrt(
        math.pow(math.max(dx, 0), 2) + math.pow(math.max(dy, 0), 2),
      ) +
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
    final t = (((u - ax) * ex + (v - ay) * ey) / (ex * ex + ey * ey)).clamp(
      0.0,
      1.0,
    );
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
        (
          (u, v) => math.max(
            _circ(u, v, -0.1, 0, 0.9),
            -_circ(u, v, 0.4, -0.12, 0.74),
          ),
          1,
          2,
        ),
        ((u, v) => _polyd(u - 0.52, v + 0.2, tiny), 3, 2),
      ];
    case 'eye':
      return [
        (
          (u, v) =>
              math.max(_circ(u, v, 0, 1.1, 1.52), _circ(u, v, 0, -1.1, 1.52)),
          1,
          2,
        ),
        ((u, v) => _circ(u, v, 0, 0, 0.4), 3, 2),
        ((u, v) => _circ(u, v, 0, 0, 0.17), 2, 2),
      ];
    case 'sword':
      final blade = [
        0.0,
        -1.0,
        0.14,
        -0.62,
        0.14,
        0.3,
        -0.14,
        0.3,
        -0.14,
        -0.62,
      ];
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
        (
          (u, v) => math.min(
            _circ(u, v, 0, -0.18, 0.72),
            _boxd(u, v, 0, 0.5, 0.4, 0.3),
          ),
          1,
          2,
        ),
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
void _emblem(
  _Face fc,
  String id,
  double cxm,
  double cym,
  double sizeM,
  int main,
  int line,
  int detail,
) {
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
      final c =
          0xFF000000 | ((r ~/ hit) << 16) | ((g ~/ hit) << 8) | (b ~/ hit);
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

// ------------------------------------------------------------ cover art

/// What a cover is drawn from.
class _Art {
  _Art(
    this.d,
    this.font,
    this.title,
    this.h,
    this.w,
    this.cover,
    this.accent,
    this.ink,
    this.seed,
  );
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
    fc.outline(
      m + 0.0042,
      m + 0.0042,
      a.w - 2 * m - 0.0084,
      a.h - 2 * m - 0.0084,
      c,
      t * 0.6,
    );
    // Little squares in the corners.
    for (final (x, y) in [
      (m, m),
      (a.w - m - 0.0046, m),
      (m, a.h - m - 0.0046),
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
  final detail = (_lum(other) - _lum(a.cover)).abs() > 0.25
      ? other
      : shade(main, 0.7);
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
      ? [
          (0.36, <double>[]),
          (0.3, [0.42]),
          (0.34, [0.6]),
        ]
      : [
          (0.3, [0.55]),
          (0.4, <double>[]),
          (0.3, [0.4]),
        ];
  final fills = [
    a.accent,
    shade(a.cover, 1.0),
    mix(a.cover, 0xFFFFFFFF, 0.35),
    mix(a.accent, a.cover, 0.55),
    a.ink,
  ];
  const shapes = ['star', 'sun', 'eye', 'moon', 'flower'];
  var n = 0, y = top;
  final total = bottom - top - gx * (rows.length - 1);
  for (final (share, splits) in rows) {
    final ph = total * share;
    final xs = [0.0, ...splits, 1.0];
    for (var k = 0; k + 1 < xs.length; k++) {
      final x0 = m + (a.w - 2 * m) * xs[k] + (k > 0 ? gx / 2 : 0);
      final x1 =
          m + (a.w - 2 * m) * xs[k + 1] - (k + 2 < xs.length ? gx / 2 : 0);
      final pw = x1 - x0;
      final fill = fills[(n + a.seed) % fills.length];
      fc.framed(x0, y, pw, ph, fill, 0xFF1E1B26, 0.0016);
      // Halftone dots fading across the panel.
      final ix0 = ((x0 + 0.002) / fc.tw).round(),
          ix1 = ((x1 - 0.002) / fc.tw).round();
      final iy0 = ((y + 0.002) / fc.th).round(),
          iy1 = ((y + ph - 0.002) / fc.th).round();
      final dotc = shade(fill, 0.78);
      for (var yy = iy0; yy < iy1; yy++) {
        for (var xx = ix0; xx < ix1; xx++) {
          final tt = (yy - iy0) / math.max(1, iy1 - iy0);
          if ((xx + yy) % 2 == 0 && _dither(xx, yy, tt * 0.7)) {
            fc.set(xx, yy, dotc);
          }
        }
      }
      final size = math.min(pw, ph) * 0.74;
      final sc = fill == a.ink
          ? a.cover
          : _pick(fill, [a.ink, a.accent, a.cover]);
      _emblem(
        fc,
        shapes[(n * 2 + a.seed) % shapes.length],
        (x0 + x1) / 2,
        y + ph / 2,
        size,
        sc,
        0xFF1E1B26,
        mix(sc, fill, 0.55),
      );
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
      if (d <= 7 && x < 15 && y < 15 && d >= 4) {
        p.set(x0 + x, y0 + y, mix(gem, 0xFFFFFFFF, 0.4));
      }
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

/// A book's page: both covers and the spine (the Cover Studio's, at the
/// size the look shows them), the page edges, the extras' art, the
/// hardware and swatches.
Uint32List paintBookPage(GameItemDesign d, int scale) {
  final p = _blank();
  final k = BookDims(d);
  final seed = 3 + bookSpecs.indexWhere((b) => b.id == k.spec.id) * 17;
  final cover = _col(d, 'bookCover'), accent = _col(d, 'bookAccent');
  final pages = _col(d, 'bookPages');
  final metal = _col(d, 'bookMetal');
  final material = d.part('bookMaterial', 'cloth');
  final wear = ItemKit.slider('bookWear')!.valueIn(d);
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
      p.set(
        BAtlas.inner.x.toInt() + x,
        BAtlas.inner.y.toInt() + y,
        _paperTile.texel(endPaper, x, y, gain: 1.5),
      );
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
  p.fill(BAtlas.jacket, 0xFFEEF3F6);
  p.fill(BAtlas.tape, 0xFFF4E6A8);
  p.fill(BAtlas.obiEdge, shade(_col(d, 'bookObi'), 0.85));
  p.fill(BAtlas.stickerEdge, shade(_col(d, 'bookSticker'), 0.8));
  p.fill(BAtlas.labelEdge, 0xFFD8D2C4);
  final tabs = bookTabColours(d);
  for (var i = 0; i < 5; i++) {
    p.fill(BAtlas.tabEdge(i), shade(tabs[i], 0.85));
  }
  _lockPlate(p, BAtlas.lock, metal);
  _catchPlate(p, BAtlas.catchPlate, metal, accent);
  _bucklePlate(p, BAtlas.buckle, metal);
  final out = _scaled(p, scale);

  // The covers, the spine and the extras' art, painted at their own size
  // (twice the PS1's each way in the finer looks) and put in their
  // regions.
  final q = scale >= 2 ? 2 : 1;
  final (cw, ch, sw) = coverTexels(k);
  final studio = _Studio(d, q);
  for (final (side, t) in [
    (CoverSide.front, BAtlas.frontOf(cw, ch)),
    (CoverSide.back, BAtlas.backOf(cw, ch)),
    (CoverSide.spine, BAtlas.spineOf(sw, ch)),
  ]) {
    final img = studio.paint(side);
    _putRegion(out, scale, t, q, (x, y) => img.at(x, y));
  }
  final x = BookExtras.of(d);
  void art(Tex t, void Function(_Page c, int w, int h) paint) {
    final w = t.w.toInt() * q, h = t.h.toInt() * q;
    final c = _Page(math.max(w, h));
    paint(c, w, h);
    _putRegion(out, scale, t, q, c.get);
  }

  if (x.obi) art(BAtlas.obi, (c, w, h) => _obiArt(c, w, h, q, d));
  if (x.sticker) art(BAtlas.sticker, (c, w, h) => _stickerArt(c, w, h, d));
  if (x.label) art(BAtlas.label, (c, w, h) => _labelArt(c, w, h, q, d));
  if (x.tabs) {
    for (var i = 0; i < 5; i++) {
      art(BAtlas.tab(i), (c, w, h) => _tabArt(c, w, h, i, tabs[i]));
    }
  }
  return out;
}

/// Region [t] of the [scale]d page [out] filled from a picture [q]
/// times the PS1's texels each way ([at] its texel), each texel
/// [scale] / [q] pixels.
void _putRegion(
  Uint32List out,
  int scale,
  Tex t,
  int q,
  int Function(int x, int y) at,
) {
  final side = pageTexels * scale, f = scale ~/ q;
  final w = t.w.toInt() * q, h = t.h.toInt() * q;
  final x0 = t.x.toInt() * scale, y0 = t.y.toInt() * scale;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = at(x, y);
      for (var j = 0; j < f; j++) {
        final row = (y0 + y * f + j) * side + x0 + x * f;
        for (var i = 0; i < f; i++) {
          out[row + i] = c;
        }
      }
    }
  }
}
