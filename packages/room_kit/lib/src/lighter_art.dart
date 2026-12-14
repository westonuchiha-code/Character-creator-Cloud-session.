/// The lighters' pictures ([lighterTextures], spread into roomTextures):
/// the flame, a wick, knurled spark wheels, a hood's ribs, the prints of
/// a disposable and a slim flint lighter, brushed and polished cases,
/// engravings (a horned sea serpent, rolling waves, mountains under a
/// moon, a deco fan), a chimney's holes, an arc lighter's lit dots and
/// its purple arc, a trench lighter's plate and grille, a glass window,
/// a pen lighter's grip, a torch's ribs and nozzle, and a torch box.
///
/// Our own art only: no real make, no logos. The one name printed is a
/// made-up one (NOVA on the torch box, ZENITH on its swap), in font_kit's
/// Arcade and Small fonts.
///
/// Grey pictures are painted over the grain of the owner's photo tiles
/// (the metal tiles, plastic, paper) in flat steps with 15-bit colour:
/// the part's colour tints them. Prints are colour pictures over the
/// same grain: a colourway turns their main colour (the commonest), the
/// rest kept in step.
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
  double at(int x, int y) => l[_i(x, y)];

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

  /// Brushed lines across (or down: [down]), [k] strong.
  void brush(double k, int seed, {bool down = false}) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final r = down ? _rnd(x, 0, seed) : _rnd(0, y, seed);
        final r2 = down ? _rnd(x, y ~/ 9, seed + 1) : _rnd(x ~/ 9, y, seed + 1);
        add(x, y, (r - 0.5) * k + (r2 - 0.5) * k * 0.3);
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

  /// (Across a wrapped picture: x goes round.)
  void set(int x, int y, int col) {
    final wx = x % w;
    if (_in(wx, y)) c[y * w + wx] = col;
  }

  void shade(int x, int y, double v) {
    final wx = x % w;
    if (_in(wx, y)) l[y * w + wx] += v;
  }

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
      for (var x = x0; x <= x1; x++) {
        if (inside(x, y)) set(x, y, col);
      }
    }
  }

  /// A disc round ([cx], [cy]), [r] out.
  void disc(double cx, double cy, double r, int col) {
    fill(
      cx.floor() - r.ceil() - 1,
      cy.floor() - r.ceil() - 1,
      cx.ceil() + r.ceil() + 1,
      cy.ceil() + r.ceil() + 1,
      (x, y) {
        final dx = x - cx, dy = y - cy;
        return dx * dx + dy * dy <= r * r;
      },
      col,
    );
  }

  /// [text] in [font] with its ink's middle at ([x], [y]); [up]: turned
  /// to read bottom to top.
  void print(
    PixelFont font,
    String text,
    int x,
    int y,
    int col, {
    bool up = false,
  }) {
    final (ink, iw, ih) = _inked(font, text);
    final ww = up ? ih : iw, hh = up ? iw : ih;
    final ox = x - ww ~/ 2, oy = y - hh ~/ 2;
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
RoomTexture _gp(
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
RoomTexture _cp(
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

// ---------------------------------------------------------------- flame

/// A flame (u round it, v from its foot, row 0, to its tip): blue at
/// the foot, a white-hot body going yellow, then orange at the tip.
void _flame(_Pic p) {
  const rows = [
    0xFF3A62E8, 0xFF4A78F4, 0xFF6A98FF, 0xFFA8C4FF, //
    0xFFE4ECFF, 0xFFFFFAE8, 0xFFFFF8D8, 0xFFFFF6C8,
    0xFFFFF4BC, 0xFFFFF2B0, 0xFFFFF0A4, 0xFFFFEC94,
    0xFFFFE884, 0xFFFFE274, 0xFFFFDC64, 0xFFFFD656,
    0xFFFFCE4A, 0xFFFFC444, 0xFFFFBA3E, 0xFFFFB038,
    0xFFFFA634, 0xFFFF9C30, 0xFFFF922C, 0xFFFF8828,
    0xFFFF8026, 0xFFFC7824, 0xFFF87022, 0xFFF46820,
    0xFFF0621E, 0xFFEC5C1E, 0xFFE8561C, 0xFFE4501C,
  ];
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 8; x++) {
      p.set(x, y, rows[y]);
      // (A flicker: every other column a step lighter up the body.)
      if (y > 4 && y < 26 && (x + y ~/ 3).isEven) p.shade(x, y, 0.15);
    }
  }
}

/// A burning wick: charred fibres going white-hot at the top.
void _wick(_Paint p) {
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      p.add(x, y, (_rnd(x, y, 3) - 0.5) * 0.5 + (y < 3 ? -0.3 : 0.1));
    }
  }
}

/// Dark insides: soot over metal.
void _dark(_Paint p) {
  p.grain('gunmetal', 0.15);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      p.add(x, y, (_rnd(x, y, 5) - 0.5) * 0.2);
    }
  }
}

/// A spark wheel's knurling (u round it): sharp ridges, a lit and a
/// dark side each.
void _knurl(_Paint p) {
  p.grain('silver_chrome', 0.08);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final k = x % 2;
      p.add(x, y, k == 0 ? 0.3 : -0.4);
      if ((x + y) % 4 == 0) p.add(x, y, -0.1);
    }
  }
}

/// A gas lighter's hood (tiled, 1 mm a texel): pressed ribs, the brushed
/// steel's grain.
void _hood(_Paint p, bool dots) {
  p.grain('silver_chrome', 0.12);
  p.brush(0.12, 7, down: true);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (!dots && x % 4 == 0) p.add(x, y, -0.28);
      if (!dots && x % 4 == 1) p.add(x, y, 0.18);
      if (dots && x % 4 == 1 && y % 4 == 1) {
        p.add(x, y, -0.45);
        p.add(x + 1, y + 1, 0.25);
      }
    }
  }
}

// ------------------------------------------------------------ disposable

/// A disposable lighter's colours: deep space (the cosmic print) and hot
/// magenta (the hot-rod print), each its print's commonest colour.
const dispSpace = 0xFF1E2A6A, dispMagenta = 0xFFD02A88;

/// The disposable's print, wrapped round its body (64 × 64, the front
/// in the middle, its top two rows its shoulder's plain colour): a
/// ringed planet, stars and a comet; or hot-rod flames up from the foot.
void _dispPrint(_Pic p, bool space) {
  final bg = space ? dispSpace : dispMagenta;
  p.rect(0, 0, 63, 63, bg);
  if (space) {
    // Stars: crosses and dots.
    for (var y = 3; y < 62; y++) {
      for (var x = 0; x < 64; x++) {
        final r = _rnd(x, y, 11);
        if (r < 0.025) p.set(x, y, 0xFFF4F0FF);
        if (r > 0.995) {
          for (final (dx, dy) in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
            p.set(x + dx, y + dy, 0xFFFFE888);
          }
        }
      }
    }
    // A purple haze across the middle.
    p.fill(0, 20, 63, 46, (x, y) {
      return math.sin(x * 0.2) * 5 + 33 - y < 6 &&
          math.sin(x * 0.2) * 5 + 33 - y > -6 &&
          _rnd(x, y, 13) < 0.55;
    }, 0xFF4A2A8A);
    // The planet on the front: banded, with its ring.
    const cx = 32.0, cy = 30.0;
    p.fill(14, 14, 50, 46, (x, y) {
      final dx = x - cx, dy = (y - cy) * 3.2;
      final d = math.sqrt(dx * dx + dy * dy);
      return d < 17 && d > 13.5 && (y < cy - 1 || y > cy + 1 || dx.abs() > 10);
    }, 0xFFF0A040);
    for (var y = 19; y <= 41; y++) {
      for (var x = 21; x <= 43; x++) {
        final dx = x - cx, dy = y - cy;
        if (dx * dx + dy * dy > 110) continue;
        final band = ((y - 19) ~/ 3).isEven;
        p.set(x, y, band ? 0xFF2EC4B0 : 0xFFF4E070);
        if (dx * dx + dy * dy > 80) p.shade(x, y, -0.25);
        if (dx < -4 && dy < -4) p.shade(x, y, 0.2);
      }
    }
    // The ring's front half over the planet.
    p.fill(14, 26, 50, 34, (x, y) {
      final dx = x - cx, dy = (y - cy) * 3.2;
      final d = math.sqrt(dx * dx + dy * dy);
      return d < 17 && d > 13.5 && y >= cy;
    }, 0xFFF0A040);
    // A comet round the back.
    for (var i = 0; i < 16; i++) {
      p.set(52 - i, 14 + i ~/ 2, i < 3 ? 0xFFFFFFFF : 0xFF8AE0F0);
      if (i < 10) p.set(52 - i, 15 + i ~/ 2, 0xFF5AB8E0);
    }
    p.disc(53, 13.5, 1.6, 0xFFFFFFFF);
  } else {
    // Flames licking up from the foot, yellow inside orange.
    for (var y = 2; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        final u = x / 64 * 2 * math.pi;
        final top = 30 + 10 * math.sin(u * 4) + 5 * math.sin(u * 7 + 1);
        final top2 = top + 8 + 3 * math.sin(u * 5);
        if (y > top) p.set(x, y, 0xFFFF8A1E);
        if (y > top2) p.set(x, y, 0xFFFFE04A);
        if (y > top - 1.5 && y <= top) p.set(x, y, 0xFF3A1240);
      }
    }
    // Pinstripes across the top.
    p.rect(0, 6, 63, 6, 0xFFFFE04A);
    p.rect(0, 9, 63, 9, 0xFF3AD8E8);
    // A star on the front.
    _star(p, 32, 20, 5.5, 0xFFF4F0FF);
  }
  // The shoulder's plain rows.
  p.rect(0, 0, 63, 1, bg);
}

/// A five-point star round ([cx], [cy]), [r] out.
void _star(_Pic p, double cx, double cy, double r, int col) {
  final n = r.ceil() + 1;
  p.fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
    final dx = x - cx, dy = y - cy;
    final d = math.sqrt(dx * dx + dy * dy);
    final a = math.atan2(dx, -dy);
    final f = (a / (2 * math.pi / 5)) % 1;
    final edge = r * (0.45 + 0.55 * (1 - (f - 0.5).abs() * 2));
    return d <= edge + 0.3;
  }, col);
}

// --------------------------------------------------------------- slim

/// The slim lighter's pastel prints' grounds: buttercream (the rainbow)
/// and mint (the flowers).
const slimCream = 0xFFF8E6B0, slimMint = 0xFFA8E8C8;

/// A puffy cloud: three bumps on a flat foot, outlined.
void _cloud(_Pic p, double cx, double cy, double s, int col, int edge) {
  bool inside(int x, int y) {
    if (y > cy + s * 0.5) return false;
    for (final (ox, oy, r) in [
      (-s * 0.9, 0.0, s * 0.6),
      (0.0, -s * 0.35, s * 0.85),
      (s * 0.9, 0.0, s * 0.6),
    ]) {
      final dx = x - (cx + ox), dy = y - (cy + oy);
      if (dx * dx + dy * dy <= r * r) return true;
    }
    return false;
  }

  final n = (s * 2).ceil() + 2;
  p.fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
    return inside(x, y) &&
        !(inside(x - 1, y) &&
            inside(x + 1, y) &&
            inside(x, y - 1) &&
            inside(x, y + 1));
  }, edge);
  p.fill(cx.floor() - n, cy.floor() - n, cx.ceil() + n, cy.ceil() + n, (x, y) {
    return inside(x, y) &&
        inside(x - 1, y) &&
        inside(x + 1, y) &&
        inside(x, y - 1) &&
        inside(x, y + 1);
  }, col);
}

/// A happy face: a disc, two dot eyes and a smile.
void _happy(_Pic p, double cx, double cy, double r, int col, int ink) {
  p.disc(cx, cy, r + 1, ink);
  p.disc(cx, cy, r, col);
  p.set((cx - r * 0.4).round(), (cy - r * 0.3).round(), ink);
  p.set((cx + r * 0.4).round(), (cy - r * 0.3).round(), ink);
  for (var a = 0.6; a < math.pi - 0.5; a += 0.25) {
    p.set(
      (cx + math.cos(a) * r * 0.55).round(),
      (cy + math.sin(a) * r * 0.5).round(),
      ink,
    );
  }
}

/// A daisy: five round petals round a middle.
void _daisy(_Pic p, double cx, double cy, double r, int petal, int mid) {
  for (var k = 0; k < 5; k++) {
    final a = k * 2 * math.pi / 5 - math.pi / 2;
    p.disc(cx + math.cos(a) * r, cy + math.sin(a) * r, r * 0.7, petal);
  }
  p.disc(cx, cy, r * 0.55, mid);
}

/// The slim lighter's print (64 × 64 round its body, the front in the
/// middle): a rainbow over puffy clouds with a smiling sun and little
/// hearts; or daisies, happy faces and hearts on mint.
void _slimPrint(_Pic p, bool rainbow) {
  const ink = 0xFF5A3A6A;
  if (rainbow) {
    p.rect(0, 0, 63, 63, slimCream);
    // Rainbow bands round the front.
    const bands = [0xFFF48AA8, 0xFFF8B070, 0xFFF4E07A, 0xFF9ADCA8, 0xFF8AC4F0];
    for (var y = 0; y < 64; y++) {
      for (var x = 8; x < 58; x++) {
        final dx = x - 32.5, dy = y - 44.0;
        final d = math.sqrt(dx * dx + dy * dy);
        if (dy > 0) continue;
        final i = ((d - 9) / 3.4).floor();
        if (i >= 0 && i < bands.length) p.set(x, y, bands[i]);
      }
    }
    _cloud(p, 17, 44, 5, 0xFFFFFFFF, ink);
    _cloud(p, 48, 44, 5, 0xFFFFFFFF, ink);
    _happy(p, 32.5, 13, 5, 0xFFF4D040, ink);
    // Little hearts round the back.
    for (final (hx, hy) in [(4, 20), (60, 32), (6, 54), (56, 10)]) {
      for (final (dx, dy) in [
        (-1, 0), (1, 0), (-2, -1), (-1, -1), (1, -1), (2, -1), //
        (-2, 0), (2, 0), (0, 0), (-1, 1), (0, 1), (1, 1), (0, 2),
      ]) {
        p.set(hx + dx, hy + dy, 0xFFF48AA8);
      }
    }
    // Wavy pastel stripes at the foot.
    for (var x = 0; x < 64; x++) {
      final w = (math.sin(x / 64 * 2 * math.pi * 4) * 1.5).round();
      p.rect(x, 56 + w, x, 58 + w, 0xFFB8A0E8);
      p.rect(x, 59 + w, x, 63, 0xFFF48AA8);
    }
  } else {
    p.rect(0, 0, 63, 63, slimMint);
    // Checkered lilac squares, wobbled.
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        final wob = math.sin(y * 0.3) * 1.5;
        if (((x + wob) ~/ 8 + y ~/ 8).isEven && _rnd(x ~/ 8, y ~/ 8, 3) < 0.3) {
          p.set(x, y, 0xFFC8B4F0);
        }
      }
    }
    for (final (dx, dy, r) in [
      (10.0, 10.0, 3.2), (54.0, 18.0, 3.0), (20.0, 52.0, 3.4), //
      (46.0, 50.0, 2.8), (4.0, 34.0, 2.6), (60.0, 40.0, 2.6),
    ]) {
      _daisy(p, dx, dy, r, 0xFFFFFFFF, 0xFFF4C040);
    }
    _happy(p, 32.5, 30, 9, 0xFFF4D040, ink);
    // A peace-and-love heart under the face.
    for (var y = 0; y < 8; y++) {
      for (var x = -6; x <= 6; x++) {
        final yy = y - 1.5;
        final inside = y < 3
            ? ((x + 3).abs() < 3 - yy.abs() * 0.4 + 0.6 ||
                  (x - 3).abs() < 3 - yy.abs() * 0.4 + 0.6)
            : x.abs() <= 6 - (y - 2);
        if (inside) p.set(33 + x, 44 + y, 0xFFF48AA8);
      }
    }
    for (var x = 0; x < 64; x++) {
      p.set(x, 2, 0xFFF48AA8);
      p.set(x, 61, 0xFFF48AA8);
    }
  }
}

// ----------------------------------------------------------- flip-top

/// A flip-top case's walls (32 × 64 over 57 mm, round the case): brushed
/// across, the seam between case and lid 21 mm from the top; or polished
/// with a fine border line near the top and the foot.
void _flipSide(_Paint p, bool brushed) {
  p.grain('silver_chrome', brushed ? 0.12 : 0.06);
  if (brushed) {
    p.brush(0.3, 17);
  } else {
    for (var y = 0; y < p.h; y++) {
      for (var x = 0; x < p.w; x++) {
        // Soft streaks of reflection.
        p.add(x, y, 0.12 * math.sin(y * 0.18) + 0.08);
        if (y == 4 || y == 59) p.add(x, y, -0.4);
        if (y == 5 || y == 60) p.add(x, y, 0.2);
      }
    }
  }
  // The seam: a dark line, a lit edge under it.
  const seam = 23;
  for (var x = 0; x < p.w; x++) {
    p.put(x, seam, -0.6);
    p.add(x, seam + 1, 0.25);
  }
}

/// An engraved front (34 × 58 over the case's flat front): a horned sea
/// serpent coiling up through scales and curls, or rolling waves under
/// a rising sun. Raised parts are lit, their lower right edges shaded,
/// the cut lines dark; the seam crosses it as on the walls.
void _engraved(_Paint p, bool serpent) {
  p.grain('silver_chrome', 0.08);
  p.brush(0.12, 23);
  const w = 34, h = 58;
  final raised = Uint8List(w * h);
  bool r(int x, int y) =>
      x >= 0 && y >= 0 && x < w && y < h && raised[y * w + x] == 1;
  void mark(int x, int y) {
    if (x >= 0 && y >= 0 && x < w && y < h) raised[y * w + x] = 1;
  }

  if (serpent) {
    // The body: a thick S coiling up from the foot to the head.
    for (var t = 0.0; t <= 1.0; t += 0.002) {
      final y = 54 - t * 40;
      final x = 17 + 10 * math.sin(t * math.pi * 2.4);
      final th = 3.6 - t * 1.2;
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          if (dx * dx + dy * dy <= th * th) {
            mark((x + dx).round(), (y + dy).round());
          }
        }
      }
    }
    // The head (up top, facing left): a long jaw, a horn back.
    for (var y = 5; y < 15; y++) {
      for (var x = 6; x < 24; x++) {
        final inHead = (x - 16) * (x - 16) / 49 + (y - 10) * (y - 10) / 14 < 1;
        final jaw = x < 12 && y > 9 && y < 13;
        if (inHead || jaw) mark(x, y);
      }
    }
    for (var i = 0; i < 7; i++) {
      mark(20 + i, 6 - i ~/ 2);
      mark(21 + i, 6 - i ~/ 2);
    }
    // Fins down its back.
    for (var t = 0.15; t < 0.95; t += 0.12) {
      final y = 54 - t * 40;
      final x = 17 + 10 * math.sin(t * math.pi * 2.4);
      for (var i = 0; i < 4; i++) {
        mark((x + 3 + i).round(), (y - i).round());
      }
    }
  } else {
    // Three rows of waves: each a thick crest line rolling over into a
    // curl at its peaks, ripple lines cut below it.
    for (final (y0, ph) in [(48, 0.0), (38, 2.0), (28, 4.0)]) {
      for (var x = 0; x < w; x++) {
        final crest = y0 + 3.2 * math.sin(x * 0.42 + ph);
        mark(x, crest.round());
        mark(x, crest.round() + 1);
        // Two ripple lines under it, raised thin.
        if (x % 2 == 0) mark(x, crest.round() + 4);
      }
      // A curl over each peak (where the crest is highest), rolling
      // forward.
      for (var k = -1; k < 4; k++) {
        final px = ((3 * math.pi / 2 - ph) / 0.42) + k * 2 * math.pi / 0.42;
        if (px < 2 || px > w - 3) continue;
        for (var a = 0.0; a < 5.2; a += 0.12) {
          final rr = 3.4 - a * 0.5;
          if (rr < 0.6) break;
          final cx = px + 2.6, cy = y0 - 3.2 + 2.6;
          mark(
            (cx - math.cos(a) * rr).round(),
            (cy - math.sin(a) * rr).round(),
          );
        }
      }
    }
    // The rising sun.
    for (var y = 6; y < 22; y++) {
      for (var x = 0; x < w; x++) {
        final dx = x - 17, dy = y - 16;
        if (dx * dx + dy * dy < 36 && y < 20) mark(x, y);
      }
    }
  }
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (r(x, y)) {
        p.add(x, y, 0.22);
        // Fine scale or ripple lines cut into the raised parts.
        if (serpent && (x + y * 2) % 5 == 0 && (x - y) % 3 == 0) {
          p.add(x, y, -0.35);
        }
        if (!r(x + 1, y) || !r(x, y + 1)) p.put(x, y, -0.45);
        if (!r(x - 1, y) || !r(x, y - 1)) p.add(x, y, 0.25);
      } else if (r(x - 1, y - 1)) {
        // The cast shadow below right.
        p.add(x, y, -0.2);
      }
    }
  }
  // The serpent's eye.
  if (serpent) p.put(13, 9, -0.7);
  // The seam (the case's walls have it 23 texels of 64 down: here 21 mm
  // of 57).
  const seam = 21;
  for (var x = 0; x < w; x++) {
    p.put(x, seam, -0.6);
    p.add(x, seam + 1, 0.25);
  }
}

/// The inside of an open flip-top's lid seen through its open face (38
/// × 13, fitted): the rim lit, the walls inside going dark toward the
/// top, the cam's spring plate at the hinge end.
void _lidIn(_Paint p) {
  p.grain('silver_chrome', 0.08);
  for (var y = 0; y < 13; y++) {
    for (var x = 0; x < 38; x++) {
      final edge = math.min(math.min(x, 37 - x), math.min(y, 12 - y));
      if (edge == 0) {
        p.put(x, y, 0.3);
      } else if (edge == 1) {
        p.put(x, y, -0.25);
      } else {
        p.put(x, y, -0.55 - 0.05 * (edge - 2));
      }
    }
  }
  for (var y = 4; y < 9; y++) {
    for (var x = 33; x < 36; x++) {
      p.put(x, y, -0.1);
    }
  }
}

/// A chimney's side (20 × 16, fitted): two rows of four holes, dark, a
/// lit lip under each.
void _chimney(_Paint p) {
  p.grain('silver_chrome', 0.1);
  for (var row = 0; row < 2; row++) {
    for (var i = 0; i < 4; i++) {
      final cx = 3.0 + i * 4.6, cy = 5.0 + row * 5.0;
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 20; x++) {
          final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
          final d = dx * dx + dy * dy;
          if (d < 2.4) p.put(x, y, -0.85);
          if (d >= 2.4 && d < 4.4 && dy > 0) p.add(x, y, 0.2);
        }
      }
    }
  }
}

/// A gift tin's lid (80 × 40, fitted): a pressed border; a sea serpent's
/// coil in a ring, or three waves in a ring.
void _tinLid(_Paint p, bool serpent) {
  p.grain('silver_chrome', 0.1);
  p.brush(0.08, 31);
  const w = 80, h = 40;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      // The stadium's border, 4 texels in.
      final ex = (x - 39.5).abs() - 20, ey = (y - 19.5).abs();
      final d = ex <= 0 ? 19.5 - ey : 19.5 - math.sqrt(ex * ex + ey * ey);
      if (d > 3.5 && d < 4.5) p.add(x, y, 0.3);
      if (d >= 4.5 && d < 5.5) p.add(x, y, -0.3);
      // A ring round the motif.
      final dx = x - 39.5, dy = y - 19.5;
      final rr = math.sqrt(dx * dx + dy * dy);
      if (rr > 11.5 && rr < 12.5) p.add(x, y, -0.35);
      if (rr >= 12.5 && rr < 13.5) p.add(x, y, 0.25);
      if (rr < 11) {
        final on = serpent
            ? ((math.atan2(dy, dx) * 3 + rr * 0.9) % (2 * math.pi)) < 2.2
            : ((dy + 2.5 * math.sin(dx * 0.6)) % 6) < 2.5;
        if (on) p.add(x, y, 0.22);
      }
    }
  }
  if (serpent) {
    // The head at the coil's end.
    for (var y = 16; y < 22; y++) {
      for (var x = 46; x < 53; x++) {
        if ((x - 49) * (x - 49) / 9 + (y - 19) * (y - 19) / 6 < 1) {
          p.add(x, y, 0.3);
        }
      }
    }
    p.put(50, 18, -0.7);
  }
}

// ---------------------------------------------------------------- arc

/// An arc lighter's front (20 × 70, fitted): a frame line round it, and
/// a mountain range under a crescent moon; or a deco fan rising from the
/// foot.
void _arcFront(_Paint p, bool mountains) {
  p.grain('silver_chrome', 0.08);
  p.brush(0.18, 41, down: true);
  const w = 20, h = 70;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (x == 1 || x == w - 2 || y == 1 || y == h - 2) p.put(x, y, -0.5);
      if (x < 1 || x > w - 2 || y < 1 || y > h - 2) continue;
      if (mountains) {
        final ridge = 40 + 6 * math.sin(x * 0.7) + 4 * math.sin(x * 1.9 + 1);
        if (y > ridge) {
          p.put(x, y, (x + y) % 3 == 0 ? -0.55 : -0.3);
          if ((y - ridge).abs() < 1.5) p.put(x, y, 0.45);
          if (y - ridge < 4 && (x + y).isEven) p.put(x, y, 0.35);
        }
        if (y <= ridge && _rnd(x, y, 43) < 0.03 && y < 34) p.put(x, y, 0.5);
        final mx = x - 12.0, my = y - 18.0;
        final m1 = mx * mx + my * my < 20;
        final m2 = (mx - 2) * (mx - 2) + (my - 1) * (my - 1) < 16;
        if (m1 && !m2) p.put(x, y, 0.55);
        if (m1 && !m2 && (mx + 2 < 0 || my > 2)) p.put(x - 1, y, -0.4);
      } else {
        final dx = x - 9.5, dy = y - 66.0;
        final a = math.atan2(dx, -dy);
        final rr = math.sqrt(dx * dx + dy * dy);
        if (rr < 44 && ((a * 9 / math.pi) % 1) < 0.25) p.put(x, y, -0.55);
        if (rr < 44 &&
            ((a * 9 / math.pi) % 1) > 0.25 &&
            ((a * 9 / math.pi) % 1) < 0.4) {
          p.put(x, y, 0.35);
        }
        if (rr > 20 && rr < 21.2) p.put(x, y, -0.45);
        if (rr > 34 && rr < 35.2) p.put(x, y, -0.45);
        if (rr < 8) p.add(x, y, 0.3);
      }
    }
  }
}

/// An arc lighter's right side (8 × 64, fitted): black, four blue dots
/// lit (the battery), a small square button, the charging slot.
void _arcSide(_Pic p) {
  for (var i = 0; i < 4; i++) {
    final y = 34 + i * 4;
    p.rect(3, y, 4, y + 1, 0xFF5AD8FF);
    p.shade(3, y, 0.3);
  }
  p.rect(2, 24, 5, 27, 0xFF4A4A54);
  p.rect(3, 25, 4, 26, 0xFF6A6A74);
  p.rect(3, 56, 4, 61, 0xFF0A0A0E);
}

/// The arc lighter's top: dark, the square well the arc burns in.
void _arcTop(_Paint p) {
  p.grain('gunmetal', 0.12);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 16; x++) {
      if (x >= 4 && x < 12 && y >= 2 && y < 6) p.put(x, y, -0.7);
      if ((x == 3 || x == 12) && y >= 2 && y < 6) p.put(x, y, 0.3);
    }
  }
}

/// The arc: white-hot in the middle, violet out to its edges.
void _arc(_Pic p) {
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      final k = x % 4;
      p.set(
        x,
        y,
        k == 1
            ? 0xFFFFF0FF
            : k == 2
            ? 0xFFE0A8FF
            : 0xFFB45AF8,
      );
    }
  }
}

// -------------------------------------------------------------- trench

/// A trench lighter's front (24 × 64, fitted): a plate with a rivet in
/// each corner below, the hood's grille of holes above (a triangle, or
/// a ring: the swap).
void _trenchFront(_Paint p, bool triangle) {
  p.grain('brass', 0.14);
  p.brush(0.12, 51, down: true);
  const w = 24;
  // The hood's seam 11 mm from the top.
  for (var x = 0; x < w; x++) {
    p.put(x, 11, -0.6);
    p.add(x, 12, 0.25);
  }
  // The plate, its rivets.
  for (var y = 16; y < 60; y++) {
    for (var x = 2; x < w - 2; x++) {
      if (y == 16 || x == 2) p.add(x, y, 0.3);
      if (y == 59 || x == w - 3) p.add(x, y, -0.35);
    }
  }
  for (final (rx, ry) in [(4, 18), (19, 18), (4, 57), (19, 57)]) {
    p.put(rx, ry, 0.45);
    p.put(rx + 1, ry + 1, -0.4);
  }
  // A stamped wavy line down the plate's middle.
  for (var y = 22; y < 54; y++) {
    final x = (12 + 2.5 * math.sin(y * 0.4)).round();
    p.put(x, y, -0.4);
    p.add(x - 1, y, 0.2);
  }
  // The grille.
  final holes = triangle
      ? [
          for (var row = 0; row < 4; row++)
            for (var i = 0; i <= row; i++)
              (12.0 - row * 1.6 + i * 3.2, 2.2 + row * 2.4),
        ]
      : [
          for (var k = 0; k < 8; k++)
            (
              12.0 + 3.6 * math.cos(k * math.pi / 4),
              5.6 + 3.6 * math.sin(k * math.pi / 4),
            ),
          (12.0, 5.6),
        ];
  for (final (hx, hy) in holes) {
    for (var y = 0; y < 11; y++) {
      for (var x = 0; x < w; x++) {
        final dx = x + 0.5 - hx, dy = y + 0.5 - hy;
        final d = dx * dx + dy * dy;
        if (d < 0.9) p.put(x, y, -0.9);
        if (d >= 0.9 && d < 2.2 && dy > 0) p.add(x, y, 0.25);
      }
    }
  }
}

/// The trench lighter's top (16 × 8, fitted): the flame's round hole.
void _trenchTop(_Paint p) {
  p.grain('brass', 0.12);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 16; x++) {
      final dx = (x + 0.5 - 8) / 2.2, dy = (y + 0.5 - 4) / 2.2;
      final d = dx * dx + dy * dy;
      if (d < 1) p.put(x, y, -0.8);
      if (d >= 1 && d < 1.8) p.add(x, y, 0.25);
    }
  }
}

/// A window tube (u round it, v down): dark fuel glass, a white wick
/// down the middle of the front, a bright glint up one side.
void _window(_Paint p) {
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 16; x++) {
      var v = -0.2;
      if (x == 7 || x == 8) v = 0.55;
      if (x == 5) v = 0.7;
      if (x == 12) v = 0.1;
      if (y < 1 || y > 30) v = -0.5;
      p.put(x, y, v + (_rnd(x, y ~/ 4, 61) - 0.5) * 0.08);
    }
  }
}

// ----------------------------------------------------------------- pen

/// A pen lighter's tube (16 × 64 up its 62 mm, v down from the top):
/// threads below the collar, a knurled grip band, two rings at the foot.
void _pen(_Paint p) {
  p.grain('brass', 0.12);
  p.brush(0.1, 71, down: true);
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 16; x++) {
      if (y < 5 && y.isEven) p.add(x, y, -0.35);
      if (y >= 12 && y < 26) p.add(x, y, (x + y).isEven ? 0.3 : -0.35);
      if (y == 11 || y == 26 || y == 56 || y == 59) p.put(x, y, -0.5);
    }
  }
}

/// A pen lighter's cap (16 × 32 along it, tiled round): brushed brass,
/// a ring near its open end.
void _penCap(_Paint p) {
  p.grain('brass', 0.12);
  p.brush(0.12, 73, down: true);
  for (var x = 0; x < 16; x++) {
    p.put(x, 28, -0.5);
    p.add(x, 29, 0.25);
  }
}

// --------------------------------------------------------------- torch

/// A torch lighter's body (16 × 32 round it, v down): grip ribs, the
/// slider's track on the front, a lock switch above.
void _torchBody(_Paint p) {
  p.grain('plastic', 0.1);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 16; x++) {
      if ((x == 0 || x == 4 || x == 12) && y > 6 && y < 28) p.add(x, y, -0.3);
      if (x >= 6 && x <= 9 && y >= 10 && y < 22) {
        p.put(x, y, x == 6 || x == 9 ? -0.6 : 0.3);
      }
      if (x >= 7 && x <= 8 && y >= 4 && y < 7) p.put(x, y, -0.5);
    }
  }
}

/// A torch's nozzle (16 × 16, tiled round): black steel, air holes in a
/// ring, a ring line.
void _nozzle(_Paint p) {
  p.grain('gunmetal', 0.1);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      if (y >= 9 && y <= 10 && x % 4 == 1) p.put(x, y, -0.8);
      if (y == 4) p.put(x, y, 0.3);
    }
  }
}

/// A torch box's net (1 mm a texel): front and back (44 × 120), both
/// sides (26 × 120), the top (44 × 26).
const boxW = 44, boxD = 26, boxH = 120;

const boxFaces = <String, (int, int, int, int)>{
  'front': (0, 0, boxW, boxH),
  'left': (boxW, 0, boxD, boxH),
  'back': (boxW + boxD, 0, boxW, boxH),
  'right': (2 * boxW + boxD, 0, boxD, boxH),
  'top': (0, boxH, boxW, boxD),
};

const boxNetW = 2 * boxW + 2 * boxD, boxNetH = boxH + boxD;

/// The torch box's grounds: violet (NOVA) and deep teal (ZENITH).
const boxViolet = 0xFF5A2AA8, boxTeal = 0xFF14706E;

/// A box face: a tall flame (or a starburst) rising from a torch drawn
/// small, the name down the side, a white window band.
void _boxFace(_Pic p, int ox, int oy, bool nova) {
  final bg = nova ? boxViolet : boxTeal;
  final hot = nova ? 0xFFFF6A2A : 0xFF3AE0F0;
  final hot2 = nova ? 0xFFFFD040 : 0xFFF0F8FF;
  p.rect(ox, oy, ox + boxW - 1, oy + boxH - 1, bg);
  // The flame: two layers, a tall teardrop.
  for (var y = 0; y < 70; y++) {
    for (var x = 0; x < boxW; x++) {
      final t = y / 70;
      final r = 14 * math.sin(math.pi * math.pow(t, 0.7)) * (1 - t * 0.2);
      final dx = (x - 27.0 - 3 * math.sin(t * 5)).abs();
      if (dx < r) p.set(ox + x, oy + 12 + y, hot);
      if (dx < r * 0.5 && t > 0.25) p.set(ox + x, oy + 12 + y, hot2);
    }
  }
  if (!nova) {
    // Rays out from the flame.
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6;
      for (var d = 18.0; d < 26; d += 0.5) {
        p.set(
          ox + (27 + math.cos(a) * d).round(),
          oy + (50 + math.sin(a) * d).round(),
          hot,
        );
      }
    }
  }
  // The torch drawn under it.
  p.rect(ox + 22, oy + 84, ox + 32, oy + 88, 0xFF2A2A30);
  p.rect(ox + 20, oy + 89, ox + 34, oy + 100, 0xFFE03040);
  p.rect(ox + 20, oy + 101, ox + 34, oy + 112, 0xFFD8DCE4);
  // The name, reading up the left.
  p.rect(ox + 2, oy + 4, ox + 13, oy + boxH - 5, 0xFFF4F0E8);
  p.print(_arcade, nova ? 'NOVA' : 'ZENITH', ox + 8, oy + 60, bg, up: true);
  p.print(_small, 'JET', ox + 28, oy + 6, 0xFFF4F0E8);
  p.print(_small, 'REFILL', ox + 27, oy + 116, 0xFFF4F0E8);
}

void _boxNet(_Pic p, bool nova) {
  final bg = nova ? boxViolet : boxTeal;
  for (final f in ['front', 'back']) {
    final (x, y, _, _) = boxFaces[f]!;
    _boxFace(p, x, y, nova);
  }
  for (final f in ['left', 'right']) {
    final (x, y, w, h) = boxFaces[f]!;
    p.rect(x, y, x + w - 1, y + h - 1, bg);
    p.rect(x, y + 10, x + w - 1, y + 13, nova ? 0xFFFF6A2A : 0xFF3AE0F0);
    p.print(
      _arcade,
      nova ? 'NOVA' : 'ZENITH',
      x + w ~/ 2,
      y + 64,
      0xFFF4F0E8,
      up: true,
    );
  }
  final (tx, ty, tw, th) = boxFaces['top']!;
  p.rect(tx, ty, tx + tw - 1, ty + th - 1, bg);
  // The tuck flap's fold line.
  for (var x = tx + 2; x < tx + tw - 2; x++) {
    p.shade(x, ty + 3, -0.35);
  }
  p.print(_small, 'TORCH', tx + tw ~/ 2, ty + th ~/ 2 + 2, 0xFFF4F0E8);
}

/// The lighters' pictures, by id.
final lighterTextures = <String, RoomTexture>{
  'lt_flame': _cp('lt_flame', 8, 32, 0xFFFFF4BC, '', 0, _flame),
  'lt_wick': _gp('lt_wick', 8, 8, _grey(0x70), _wick),
  'lt_dark': _gp('lt_dark', 8, 8, _grey(0x48), _dark),
  'lt_knurl': _gp('lt_knurl', 16, 8, _grey(0xC0), _knurl),
  'lt_hood': _gp('lt_hood', 16, 16, _grey(0xD0), (p) => _hood(p, false)),
  'lt_hoodB': _gp('lt_hoodB', 16, 16, _grey(0xD0), (p) => _hood(p, true)),
  'lt_dispA': _cp('lt_dispA', 64, 64, dispSpace, 'plastic', 0.06, (p) {
    _dispPrint(p, true);
  }),
  'lt_dispB': _cp('lt_dispB', 64, 64, dispMagenta, 'plastic', 0.06, (p) {
    _dispPrint(p, false);
  }),
  'lt_slimA': _cp('lt_slimA', 64, 64, slimCream, 'plastic', 0.06, (p) {
    _slimPrint(p, true);
  }),
  'lt_slimB': _cp('lt_slimB', 64, 64, slimMint, 'plastic', 0.06, (p) {
    _slimPrint(p, false);
  }),
  'lt_flipSide': _gp('lt_flipSide', 32, 64, _grey(0xC8), (p) {
    _flipSide(p, true);
  }),
  'lt_flipSideB': _gp('lt_flipSideB', 32, 64, _grey(0xC8), (p) {
    _flipSide(p, false);
  }),
  'lt_engA': _gp('lt_engA', 34, 58, _grey(0xC0), (p) => _engraved(p, true)),
  'lt_engB': _gp('lt_engB', 34, 58, _grey(0xC0), (p) => _engraved(p, false)),
  'lt_lidIn': _gp('lt_lidIn', 38, 13, _grey(0xC8), _lidIn),
  'lt_chimney': _gp('lt_chimney', 20, 16, _grey(0xC8), _chimney),
  'lt_tinA': _gp('lt_tinA', 80, 40, _grey(0xC8), (p) => _tinLid(p, true)),
  'lt_tinB': _gp('lt_tinB', 80, 40, _grey(0xC8), (p) => _tinLid(p, false)),
  'lt_arcA': _gp('lt_arcA', 20, 70, _grey(0xC0), (p) => _arcFront(p, true)),
  'lt_arcB': _gp('lt_arcB', 20, 70, _grey(0xC0), (p) => _arcFront(p, false)),
  'lt_arcSide': _cp('lt_arcSide', 8, 64, 0xFF1A1A20, 'plastic', 0.1, _arcSide),
  'lt_arcTop': _gp('lt_arcTop', 16, 8, _grey(0x60), _arcTop),
  'lt_arc': _cp('lt_arc', 8, 8, 0xFFB45AF8, '', 0, _arc),
  'lt_trenchA': _gp('lt_trenchA', 24, 64, _grey(0xC8), (p) {
    _trenchFront(p, true);
  }),
  'lt_trenchB': _gp('lt_trenchB', 24, 64, _grey(0xC8), (p) {
    _trenchFront(p, false);
  }),
  'lt_trenchTop': _gp('lt_trenchTop', 16, 8, _grey(0xC8), _trenchTop),
  'lt_window': _gp('lt_window', 16, 32, _grey(0x80), _window),
  'lt_pen': _gp('lt_pen', 16, 64, _grey(0xC8), _pen),
  'lt_penCap': _gp('lt_penCap', 16, 32, _grey(0xC8), _penCap),
  'lt_torch': _gp('lt_torch', 16, 32, _grey(0xC8), _torchBody),
  'lt_nozzle': _gp('lt_nozzle', 16, 16, _grey(0xB0), _nozzle),
  'lt_boxA': _cp('lt_boxA', boxNetW, boxNetH, boxViolet, 'paper', 0.06, (p) {
    _boxNet(p, true);
  }),
  'lt_boxB': _cp('lt_boxB', boxNetW, boxNetH, boxTeal, 'paper', 0.06, (p) {
    _boxNet(p, false);
  }),
};
