/// The money's pictures ([moneyTextures], spread into roomTextures): two
/// banknote designs of our own (a made-up portrait in an oval, or a
/// made-up crest of a sun over three peaks), the paper edges of a stack,
/// a bundle's band, two coin faces (a star-flower emblem, a made-up
/// profile) and a coin's reeded edge.
///
/// No real currency is copied: the borders are wave patterns and
/// rosettes drawn here, the numbers and serials are printed with our own
/// pixel fonts (font_kit's Arcade and Small). Every picture is grey,
/// painted over the grain of the owner's photo tiles (paper for notes and
/// bands, the metal tiles for coins) in flat steps with dithered edges
/// and 15-bit colour: the part's colour tints it, so a colourway turns a
/// note green, blue or pink and a coin gold, silver or copper.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';

import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

/// How light each texel is against the base (-1 darkest, 0 the base, 1
/// lightest).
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

  /// Ink [v] on every texel [inside] says, in the box ([x0], [y0]) to
  /// ([x1], [y1]).
  void fill(
    int x0,
    int y0,
    int x1,
    int y1,
    bool Function(int x, int y) inside,
    double v,
  ) {
    for (var y = math.max(0, y0); y <= math.min(h - 1, y1); y++) {
      for (var x = math.max(0, x0); x <= math.min(w - 1, x1); x++) {
        if (inside(x, y)) put(x, y, v);
      }
    }
  }

  /// [text] in [font] (at [scale]) printed with its ink's top-left at
  /// ([x], [y]) ([centre]: its middle there), ink [v].
  void print(
    PixelFont font,
    String text,
    int x,
    int y,
    double v, {
    int scale = 1,
    bool centre = false,
  }) {
    final (ink, iw, ih) = _inked(font, text, scale);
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

final _arcade = buildArcadeFont();
final _small = buildSmallFont();

/// [text]'s ink in [font], cropped to its dots: (ink, width, height).
(List<bool>, int, int) _inked(PixelFont font, String text, int scale) {
  final buf = PixelBuffer(160, 48);
  font.draw(
    buf,
    text,
    2,
    2,
    style: PixelTextStyle(scale: scale, color: 0xFF000000),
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

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

// ---------------------------------------------------------------- notes

/// A note is 128 × 58 texels (155 × 70 mm: 1.2 mm a texel).
const noteW = 128, noteH = 58;

const _ink = -0.62, _midInk = -0.4, _paleInk = -0.18;

/// What both designs share: the paper (its photo grain), a plain margin,
/// a woven wave border, fine lines over the field and the serial.
void _noteBase(_Paint p, String serial, int serialX) {
  p.grain('paper', 0.1);
  for (var y = 0; y < noteH; y++) {
    for (var x = 0; x < noteW; x++) {
      p.add(x, y, 0.14);
      final edge = math.min(
        math.min(x, noteW - 1 - x),
        math.min(y, noteH - 1 - y),
      );
      if (edge < 3) continue;
      if (edge < 8) {
        // Two sine threads woven round the frame, a line each side.
        final along = (x < 8 || x > noteW - 9) ? y.toDouble() : x.toDouble();
        final d = edge - 5.5;
        final a = math.sin(along * 0.7) * 1.8, b = -a;
        if ((d - a).abs() < 0.7 || (d - b).abs() < 0.7) {
          p.put(x, y, _midInk);
        } else {
          p.add(x, y, -0.12);
        }
        if (edge == 3 || edge == 7) p.put(x, y, _ink);
        continue;
      }
      // The field: fine slanted lines, faint.
      if ((x + y * 2) % 5 == 0) p.add(x, y, -0.07);
    }
  }
  // The corners: little four-petal knots over the border.
  for (final (cx, cy) in [
    (5, 5),
    (noteW - 6, 5),
    (5, noteH - 6),
    (noteW - 6, noteH - 6),
  ]) {
    p.fill(cx - 4, cy - 4, cx + 4, cy + 4, (x, y) {
      final dx = (x - cx).abs(), dy = (y - cy).abs();
      return dx + dy <= 4 && (dx == 0 || dy == 0 || dx + dy >= 3);
    }, _ink);
    p.put(cx, cy, 0.2);
  }
  p.print(_small, serial, serialX, 41, _ink);
}

/// A rosette: petals of crossing circles round ([cx], [cy]), [r] across.
void _rosette(_Paint p, int cx, int cy, double r) {
  p.fill(
    cx - r.ceil() - 1,
    cy - r.ceil() - 1,
    cx + r.ceil() + 1,
    cy + r.ceil() + 1,
    (x, y) {
      final dx = x - cx, dy = y - cy;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > r + 0.5) return false;
      if ((d - r).abs() < 0.6) return true;
      // Eight petal circles through the middle.
      for (var k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        final px = math.cos(a) * r / 2, py = math.sin(a) * r / 2;
        final e = math.sqrt((dx - px) * (dx - px) + (dy - py) * (dy - py));
        if ((e - r / 2).abs() < 0.45) return true;
      }
      return false;
    },
    _midInk,
  );
  p.put(cx, cy, _ink);
}

/// An oval frame ([cx], [cy], [rx] × [ry]): a beaded ring, the inside a
/// shade lighter. Returns whether a texel is inside.
bool Function(int, int) _oval(_Paint p, int cx, int cy, double rx, double ry) {
  double e(int x, int y) {
    final dx = (x - cx) / rx, dy = (y - cy) / ry;
    return math.sqrt(dx * dx + dy * dy);
  }

  p.fill(
    cx - rx.ceil() - 2,
    cy - ry.ceil() - 2,
    cx + rx.ceil() + 2,
    cy + ry.ceil() + 2,
    (x, y) {
      final d = e(x, y);
      return d <= 1.13;
    },
    0.0,
  );
  for (var y = cy - ry.ceil() - 2; y <= cy + ry.ceil() + 2; y++) {
    for (var x = cx - rx.ceil() - 2; x <= cx + rx.ceil() + 2; x++) {
      final d = e(x, y);
      if (d > 1.13) continue;
      if (d > 1.0) {
        final a = math.atan2(y - cy, x - cx);
        p.put(x, y, ((a * 14 / math.pi).floor()).isEven ? _ink : -0.2);
      } else {
        p.put(x, y, 0.22 + 0.06 * (1 - d));
      }
    }
  }
  return (x, y) => e(x, y) < 0.96;
}

/// Design A: "50"; a made-up portrait in an oval on the right (a woman's
/// head and shoulders in profile, facing left, her hair in a bun), a
/// rosette between, the big number on the left.
void _noteA(_Paint p) {
  _noteBase(p, 'QX 482019', 11);
  p.print(_arcade, '50', 12, 11, _ink, scale: 2);
  _rosette(p, 54, 29, 9);
  const cx = 90, cy = 29;
  final inOval = _oval(p, cx, cy, 16, 19);
  // The portrait, as shaded engraving: dense hatch on the figure.
  bool figure(int x, int y) {
    double el(double ex, double ey, double rx, double ry) {
      final dx = (x - ex) / rx, dy = (y - ey) / ry;
      return dx * dx + dy * dy;
    }

    final head = el(89, 23, 6.5, 8) <= 1;
    final nose = el(82.2, 24.5, 1.6, 1.3) <= 1;
    final chin = el(84.5, 29, 2.4, 2) <= 1;
    final bun = el(96.5, 17.5, 3.6, 3.4) <= 1;
    final neck = x >= 86 && x <= 93 && y >= 28 && y <= 38;
    final shoulders = el(91, 45, 14, 8) <= 1 && y >= 37;
    return head || nose || chin || bun || neck || shoulders;
  }

  for (var y = cy - 19; y <= cy + 19; y++) {
    for (var x = cx - 16; x <= cx + 16; x++) {
      if (!inOval(x, y) || !figure(x, y)) continue;
      // Lit from the front (left): the back of the figure darker.
      final back = x > 90 ? 1 : 0;
      final hatch = (x + y) % 2 == 0 || (back == 1 && (x - y) % 3 == 0);
      p.put(x, y, hatch ? _ink : _midInk);
    }
  }
  // An eye, the hair's line, the collar.
  p.put(85, 22, 0.1);
  for (var k = 0; k < 6; k++) {
    p.put(88 + k, 16 + (k ~/ 3), -0.2);
  }
  for (var x = 82; x <= 100; x++) {
    if (inOval(x, 39)) p.put(x, 39, -0.15);
  }
  // Small numbers in the right-hand corners and below the big one.
  p.print(_small, '50', 108, 10, _ink);
  p.print(_small, '50', 108, 41, _ink);
  for (var x = 12; x < 44; x++) {
    p.put(x, 31, x.isEven ? _midInk : _paleInk);
  }
}

/// Design B: "20"; a made-up crest on the left (a sun rising over three
/// peaks inside a shield), wave lines down the middle, the big number on
/// the right.
void _noteB(_Paint p) {
  _noteBase(p, 'ML 730564', 70);
  const cx = 34, cy = 28;
  final inOval = _oval(p, cx, cy, 17, 18);
  bool shield(int x, int y) {
    final dx = (x - cx).abs();
    if (y < cy - 12 || y > cy + 13) return false;
    if (y <= cy + 2) return dx <= 11;
    // The point: narrowing to the bottom.
    return dx <= 11 - (y - cy - 2) * 1.0;
  }

  for (var y = cy - 18; y <= cy + 18; y++) {
    for (var x = cx - 17; x <= cx + 17; x++) {
      if (!inOval(x, y)) continue;
      if (!shield(x, y)) continue;
      final edge =
          !shield(x - 1, y) ||
          !shield(x + 1, y) ||
          !shield(x, y - 1) ||
          !shield(x, y + 1);
      if (edge) {
        p.put(x, y, _ink);
        continue;
      }
      // The sun: a disc with rays behind the peaks.
      final sx = x - cx, sy = y - (cy - 3);
      final sd = math.sqrt(sx * sx + sy * sy.toDouble());
      final peaks =
          y >=
          cy +
              2 +
              [
                (sx + 6).abs() * 0.9 - 7,
                (sx - 5).abs() * 0.9 - 9,
                (sx).abs() * 1.1 - 4,
              ].reduce(math.min);
      if (peaks) {
        // The peaks: hatched, snow caps left light.
        final cap = y < cy + 2 - 4;
        p.put(x, y, cap ? 0.1 : ((x + y).isEven ? _ink : _midInk));
      } else if (sd <= 4) {
        p.put(x, y, sd > 3.2 ? _ink : _paleInk);
      } else if (sy <= 2) {
        final a = math.atan2(sy.toDouble(), sx.toDouble());
        if (((a * 8 / math.pi).floor()).isEven && sd < 10) {
          p.put(x, y, _midInk);
        }
      }
    }
  }
  // Wave lines down the middle.
  for (var y = 9; y < 49; y++) {
    for (var k = 0; k < 3; k++) {
      final x = 60 + k * 3 + (math.sin(y * 0.55 + k) * 1.6).round();
      p.put(x, y, _midInk);
    }
  }
  p.print(_arcade, '20', 78, 11, _ink, scale: 2);
  _rosette(p, 92, 35, 5);
  p.print(_small, '20', 11, 10, _ink);
  p.print(_small, '20', 10, 41, _ink);
}

// ---------------------------------------------------------------- edges

/// A stack's paper edges (tiled, 0.75 mm a texel): a little darker than
/// the face, a thin dark line between every few notes (four rows a
/// repeat: clear at a distance), some edges lighter or darker, a note or
/// two sticking out a little.
void _edge(_Paint p) {
  p.grain('paper', 0.05);
  const rows = [0.02, 0.06, -0.1, -0.34];
  for (var y = 0; y < 16; y++) {
    final shade = (_hash(0, y, 61) % 100) / 100 - 0.5;
    for (var x = 0; x < 16; x++) {
      p.add(x, y, rows[y % 4] + shade * 0.1);
      // Edges not quite in line: short breaks.
      if (_hash(x ~/ 4, y, 67) % 7 == 0) {
        p.add(x, y, y % 4 == 3 ? 0.18 : -0.12);
      }
    }
  }
}

/// A bundle's band (paper, 30 mm across, u across it): a stripe near
/// each edge and "100" stamped in the middle.
void _band(_Paint p) {
  p.grain('paper', 0.08);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 24; x++) {
      p.add(x, y, 0.12);
      if (x == 2 || x == 21) p.put(x, y, _midInk);
      if (x == 3 || x == 20) p.add(x, y, -0.16);
    }
  }
  p.print(_small, '100', 12, 16, _ink, centre: true);
}

// ---------------------------------------------------------------- coins

/// What both faces share: the metal tile's grain, a raised rim (lit
/// top-left), a ring of beads inside, a calm field.
void _coinBase(_Paint p) {
  p.grain('gold', 0.08);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final dx = x - 15.5, dy = y - 15.5;
      final r = math.sqrt(dx * dx + dy * dy) / 15.5;
      if (r > 0.86) {
        p.add(x, y, dx + dy < 0 ? 0.3 : -0.2);
      } else if ((r - 0.77).abs() < 0.04) {
        final a = math.atan2(dy, dx);
        p.add(x, y, ((a * 16 / math.pi).floor()).isEven ? -0.28 : 0.04);
      } else {
        p.add(x, y, -0.16);
      }
    }
  }
}

/// A raised figure where [inside] says: its edge dark, its body lit on
/// the upper left and a shade darker on the lower right.
void _relief(_Paint p, bool Function(int x, int y) inside) {
  for (var y = 1; y < 31; y++) {
    for (var x = 1; x < 31; x++) {
      if (!inside(x, y)) continue;
      final edge =
          !inside(x - 1, y) ||
          !inside(x + 1, y) ||
          !inside(x, y - 1) ||
          !inside(x, y + 1);
      if (edge) {
        p.put(x, y, inside(x - 1, y - 1) ? -0.6 : 0.5);
      } else {
        p.put(x, y, inside(x + 1, y + 1) ? 0.34 : 0.1);
      }
    }
  }
}

/// Face A: a four-petal star-flower and "10".
void _coinA(_Paint p) {
  _coinBase(p);
  _relief(p, (x, y) {
    final dx = x - 15.5, dy = y - 12;
    final r = math.sqrt(dx * dx + dy * dy);
    final a = math.atan2(dy, dx);
    return r <= 2.4 + 4.6 * math.pow(math.cos(a * 2).abs(), 0.7);
  });
  p.put(15, 12, -0.4);
  p.put(16, 12, -0.4);
  p.print(_small, '10', 16, 23, -0.55, centre: true);
}

/// Face B: a made-up profile (a bearded head facing right) and "5".
void _coinB(_Paint p) {
  _coinBase(p);
  double el(int x, int y, double ex, double ey, double rx, double ry) {
    final dx = (x - ex) / rx, dy = (y - ey) / ry;
    return dx * dx + dy * dy;
  }

  _relief(p, (x, y) {
    final head = el(x, y, 15, 12.5, 5.5, 6.5) <= 1;
    final nose = el(x, y, 20.6, 13, 1.5, 1.3) <= 1;
    final beard = el(x, y, 17, 18, 4, 3.6) <= 1;
    final neck = x >= 12 && x <= 17 && y >= 18 && y <= 22;
    final chest = el(x, y, 14.5, 25.5, 8, 3.5) <= 1 && y >= 22 && y <= 25;
    return head || nose || beard || neck || chest;
  });
  // An eye; a laurel at the back of the head; the number at the left.
  p.put(18, 11, -0.5);
  for (var k = 0; k < 7; k++) {
    p.put(11 + (k.isEven ? 0 : 1), 7 + k, -0.5);
  }
  p.print(_small, '5', 6, 16, -0.55);
}

/// A reeded coin edge (tiled round): fine upright ridges.
void _reed(_Paint p) {
  p.grain('silver_chrome', 0.08);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 16; x++) {
      p.add(x, y, x.isEven ? 0.22 : -0.3);
    }
  }
}

/// The money's pictures, by id.
final moneyTextures = <String, RoomTexture>{
  'mn_noteA': _pic('mn_noteA', noteW, noteH, _grey(0xE0), _noteA),
  'mn_noteB': _pic('mn_noteB', noteW, noteH, _grey(0xE0), _noteB),
  'mn_edge': _pic('mn_edge', 16, 16, _grey(0xDC), _edge),
  'mn_band': _pic('mn_band', 24, 32, _grey(0xDC), _band),
  'mn_coinA': _pic('mn_coinA', 32, 32, _grey(0xD0), _coinA),
  'mn_coinB': _pic('mn_coinB', 32, 32, _grey(0xD0), _coinB),
  'mn_reed': _pic('mn_reed', 16, 8, _grey(0xC8), _reed),
};
