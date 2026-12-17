/// The vape packaging's pictures ([vapePackTextures], spread into
/// roomTextures), after the owner's vape photos: slim card boxes with a
/// die-cut window, stand-up foil pouches, a tube's wrap-round label, tall
/// card boxes, and the word on a cartridge stand's front edge.
///
/// Our own made-up brands only, never a real maker, name or wording:
/// NOVA (ice mint: a big initial and a side stripe on black), GHOUL (sour
/// apple: a skull, green drips), BERRY BANDIT (blackberry: a masked
/// berry), MELON MOB (watermelon: a slice in sunglasses), ZAPPO (mango
/// blast: wavy psychedelic blobs), SUNNY (orange soda: a glass with a
/// straw and an orange slice), DAILY (plain kraft paper, a black band)
/// and CLOUD PAL (blue razz: a smiling cloud). Names are our own pixel
/// fonts (font_kit's Arcade and Small), real words, readable; a barcode
/// on the backs is bars only.
///
/// Every picture is in its own colours (the parts are white) except the
/// stand's word, which a colourway turns with the stand.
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

  void rect(num x0, num y0, num x1, num y1, int col) {
    for (var y = y0.round(); y <= y1.round(); y++) {
      for (var x = x0.round(); x <= x1.round(); x++) {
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

  /// [text] in Arcade capitals as a logo, its middle at ([cx], [cy]):
  /// each dot [sx] × [sy], leaning [slant] texels a row.
  void logo(
    String text,
    num cx,
    num cy,
    int col, {
    int? edge,
    int sx = 1,
    int sy = 2,
    double slant = 0.2,
  }) {
    final (ink, iw, ih) = _inked(_arcade, text);
    final w0 = iw * sx, h0 = ih * sy;
    final lean = (h0 * slant).ceil();
    final ox = cx.round() - (w0 + lean) ~/ 2, oy = cy.round() - h0 ~/ 2;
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

  /// [text] read top to bottom (turned a quarter clockwise; Arcade
  /// unless [font]), its middle at ([cx], [cy]): each dot [along] texels
  /// down the text, [across] across it.
  void logoDown(
    String text,
    num cx,
    num cy,
    int col, {
    int? edge,
    int along = 1,
    int across = 2,
    PixelFont? font,
  }) {
    final (ink, iw, ih) = _inked(font ?? _arcade, text);
    final w0 = ih * across, h0 = iw * along;
    final ox = cx.round() - w0 ~/ 2, oy = cy.round() - h0 ~/ 2;
    shape(
      (x, y) {
        final i = y - oy, j = w0 - 1 - (x - ox);
        if (i < 0 || i >= h0 || j < 0 || j >= w0) return false;
        return ink[(j ~/ across) * iw + i ~/ along];
      },
      col,
      edge: edge,
    );
  }

  /// Small print, its middle at ([cx], [cy]).
  void say(String text, num cx, num cy, int col) {
    final (ink, iw, ih) = _inked(_small, text);
    final ox = cx.round() - iw ~/ 2, oy = cy.round() - ih ~/ 2;
    for (var j = 0; j < ih; j++) {
      for (var i = 0; i < iw; i++) {
        if (ink[j * iw + i]) set(ox + i, oy + j, col);
      }
    }
  }

  /// A barcode in a white box from ([x0], [y0]) to ([x1], [y1]): bars only.
  void barcode(int x0, int y0, int x1, int y1, int seed) {
    rect(x0, y0, x1, y1, 0xFFF4F2EC);
    for (var x = x0 + 2; x <= x1 - 2; x++) {
      if (_hash(x, seed, 5) % 3 != 0) rect(x, y0 + 2, x, y1 - 2, 0xFF141418);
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

int _mix(int a, int b, double t) {
  int ch(int s) =>
      ((a >> s & 255) + ((b >> s & 255) - (a >> s & 255)) * t).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

// ------------------------------------------------------------ mascots

typedef _Mascot = void Function(_Pic p, double cx, double cy, double s);

const _black = 0xFF141418, _white = 0xFFF8F6F0;

/// A skull, its eyes glowing green.
void _skull(_Pic p, double cx, double cy, double s) {
  const bone = 0xFFF2ECD8;
  p.shape(
    (x, y) {
      final dx = x - cx, dy = y - (cy - 0.15 * s);
      if (dx * dx + dy * dy <= 0.64 * s * s) return true;
      return dx.abs() <= 0.42 * s && y >= cy + 0.3 * s && y <= cy + 0.85 * s;
    },
    bone,
    edge: _black,
  );
  for (final sx in [-1.0, 1.0]) {
    p.disc(cx + sx * 0.3 * s, cy - 0.05 * s, 0.22 * s, _black);
    p.disc(cx + sx * 0.3 * s, cy - 0.05 * s, 0.08 * s + 0.5, 0xFF7CFF3A);
  }
  p.fill((x, y) {
    final t = y - (cy + 0.22 * s);
    return t >= 0 && t <= 0.18 * s && (x - cx).abs() <= t * 0.7 + 0.3;
  }, _black);
  for (var i = -2; i <= 2; i++) {
    final x = (cx + i * 0.17 * s).round();
    p.rect(x, cy + 0.55 * s, x, cy + 0.85 * s, 0xFF8A8470);
  }
  // Cheekbone shade.
  for (var y = (cy - s).floor(); y <= cy + s; y++) {
    for (var x = (cx - s).floor(); x <= cx + s; x++) {
      if (p.at(x, y) == bone && x > cx + 0.35 * s) p.shade(x, y, -0.18);
    }
  }
}

/// A blackberry in a bandit's mask.
void _bandit(_Pic p, double cx, double cy, double s) {
  const berry = 0xFF5A1E8C, shine = 0xFFA878E0;
  final drupes = [
    for (final (dx, dy) in const [
      (-0.42, -0.25),
      (0.0, -0.4),
      (0.42, -0.25),
      (-0.5, 0.15),
      (0.0, 0.02),
      (0.5, 0.15),
      (-0.28, 0.5),
      (0.28, 0.5),
      (0.0, 0.8),
    ])
      (cx + dx * s, cy + dy * s),
  ];
  bool inBerry(int x, int y) => drupes.any(
    (d) => (x - d.$1) * (x - d.$1) + (y - d.$2) * (y - d.$2) <= 0.1 * s * s,
  );
  // Leaves on top.
  p.shape(
    (x, y) {
      final dy = y - (cy - 0.78 * s);
      final dx = (x - cx).abs();
      return dy.abs() <= 0.14 * s && dx <= 0.5 * s - dy.abs() * 1.5;
    },
    0xFF3AC85A,
    edge: _black,
  );
  p.shape(inBerry, berry, edge: _black);
  for (final (x, y) in drupes) {
    p.disc(x - 0.1 * s, y - 0.1 * s, 0.08 * s + 0.4, shine);
  }
  // The mask, its eye holes, a grin.
  p.fill(
    (x, y) => inBerry(x, y) && (y - (cy - 0.08 * s)).abs() <= 0.15 * s,
    _black,
  );
  for (final sx in [-1.0, 1.0]) {
    p.disc(cx + sx * 0.25 * s, cy - 0.08 * s, 0.09 * s + 0.4, _white);
  }
  p.fill((x, y) {
    final dx = (x - cx) / (0.3 * s), dy = y - (cy + 0.32 * s);
    return dx.abs() <= 1 && (dy - (1 - dx * dx) * 0.08 * s).abs() <= 0.6;
  }, _white);
}

/// A watermelon slice in sunglasses.
void _melon(_Pic p, double cx, double cy, double s) {
  final top = cy - 0.35 * s;
  bool slice(int x, int y, double r) =>
      y >= top && (x - cx) * (x - cx) + (y - top) * (y - top) <= r * r;
  p.shape((x, y) => slice(x, y, s), 0xFF2A9A3A, edge: _black);
  p.fill((x, y) => slice(x, y, 0.88 * s), 0xFFB8F098);
  p.fill((x, y) => slice(x, y, 0.8 * s), 0xFFFF4A6A);
  for (var i = 0; i < 7; i++) {
    final a = math.pi * (0.15 + 0.7 * i / 6);
    p.disc(
      cx + math.cos(a) * 0.6 * s,
      top + math.sin(a) * 0.6 * s,
      0.05 * s + 0.5,
      _black,
    );
  }
  // Sunglasses and a grin.
  for (final sx in [-1.0, 1.0]) {
    p.shape(
      (x, y) =>
          (x - (cx + sx * 0.24 * s)).abs() <= 0.17 * s &&
          y >= top + 0.06 * s &&
          y <= top + 0.22 * s + (x - cx).abs() * 0.0,
      _black,
    );
  }
  p.rect(cx - 0.1 * s, top + 0.08 * s, cx + 0.1 * s, top + 0.1 * s, _black);
  p.set((cx - 0.3 * s).round(), (top + 0.1 * s).round(), _white);
  p.set((cx + 0.18 * s).round(), (top + 0.1 * s).round(), _white);
  p.fill((x, y) {
    final dx = (x - cx) / (0.22 * s), dy = y - (top + 0.38 * s);
    return dx.abs() <= 1 && (dy - (1 - dx * dx) * 0.1 * s).abs() <= 0.6;
  }, _black);
}

/// A smiling cloud.
void _cloud(_Pic p, double cx, double cy, double s) {
  bool puff(int x, int y) {
    for (final (dx, dy, r) in const [
      (-0.48, 0.12, 0.38),
      (0.0, -0.15, 0.55),
      (0.5, 0.1, 0.4),
    ]) {
      final ex = x - (cx + dx * s), ey = y - (cy + dy * s);
      if (ex * ex + ey * ey <= r * r * s * s) return true;
    }
    return (x - cx).abs() <= 0.5 * s && y >= cy && y <= cy + 0.5 * s;
  }

  p.shape(puff, _white, edge: 0xFF1E3C9C);
  for (var y = cy.floor(); y <= cy + 0.52 * s; y++) {
    for (var x = (cx - s).floor(); x <= cx + s; x++) {
      if (puff(x, y) && y > cy + 0.3 * s) p.shade(x, y, -0.15);
    }
  }
  for (final sx in [-1.0, 1.0]) {
    p.fill(
      (x, y) =>
          (x - (cx + sx * 0.2 * s)).abs() <= 0.05 * s + 0.5 &&
          (y - cy).abs() <= 0.1 * s,
      _black,
    );
    p.disc(cx + sx * 0.36 * s, cy + 0.2 * s, 0.08 * s + 0.4, 0xFFFF8CC6);
  }
  p.fill((x, y) {
    final dx = (x - cx) / (0.14 * s), dy = y - (cy + 0.2 * s);
    return dx.abs() <= 1 && (dy - (1 - dx * dx) * 0.06 * s).abs() <= 0.6;
  }, _black);
}

/// A glass of orange soda: ice, a striped straw, an orange slice.
void _soda(_Pic p, double cx, double cy, double s) {
  final top = cy - 0.55 * s, bot = cy + 0.85 * s;
  double half(num y) => 0.42 * s - (y - top) / (bot - top) * 0.14 * s;
  bool glass(int x, int y) => y >= top && y <= bot && (x - cx).abs() <= half(y);
  // The straw first: it stands up behind the rim.
  p.fill((x, y) {
    final t = (y - (top - 0.5 * s)) / (0.9 * s);
    if (t < 0 || t > 1) return false;
    final mx = cx + 0.25 * s - t * 0.2 * s;
    return (x - mx).abs() <= 0.06 * s + 0.5;
  }, _white);
  p.fill((x, y) {
    final t = (y - (top - 0.5 * s)) / (0.9 * s);
    if (t < 0 || t > 1 || (y ~/ 3).isEven) return false;
    final mx = cx + 0.25 * s - t * 0.2 * s;
    return (x - mx).abs() <= 0.06 * s + 0.5;
  }, 0xFFE8283A);
  p.shape(glass, 0xFFD8F0FF, edge: _black);
  p.fill(
    (x, y) =>
        glass(x, y) && y >= top + 0.18 * s && (x - cx).abs() < half(y) - 1,
    0xFFFF9A1E,
  );
  p.fill(
    (x, y) =>
        glass(x, y) && y >= top + 0.18 * s && y < top + 0.26 * s && x < cx,
    0xFFFFC85A,
  );
  for (final (dx, dy) in const [(-0.15, 0.35), (0.12, 0.5), (-0.05, 0.7)]) {
    p.rect(
      cx + (dx - 0.08) * s,
      top + dy * s,
      cx + (dx + 0.08) * s,
      top + (dy + 0.14) * s,
      0xFFFFE0B0,
    );
  }
  // A shine down the left.
  p.fill(
    (x, y) =>
        glass(x, y) && (x - (cx - half(y) + 2)).abs() <= 0.5 && y > top + 2,
    _white,
  );
  // The orange slice on the rim.
  final ox = cx - 0.35 * s, oy = top + 0.02 * s, r = 0.28 * s;
  p.disc(ox, oy, r, 0xFFF07A12, edge: _black);
  p.disc(ox, oy, r - 1.5, 0xFFFFC040);
  for (var i = 0; i < 6; i++) {
    final a = math.pi * i / 3;
    for (var t = 0.0; t < r - 1.5; t += 0.5) {
      p.set(
        (ox + math.cos(a) * t).round(),
        (oy + math.sin(a) * t).round(),
        0xFFFFF0C8,
      );
    }
  }
}

/// A big leaning initial, shadowed.
_Mascot _initial(String letter, int col, int edge) => (p, cx, cy, s) {
  final sx = math.max(1, (s / 5).round());
  p.logo(letter, cx + 1, cy + 1, 0xFF2A2A30, sx: sx, sy: sx * 2, slant: 0.15);
  p.logo(letter, cx, cy, col, edge: edge, sx: sx, sy: sx * 2, slant: 0.15);
};

// ------------------------------------------------------------- grounds

void _nova(_Pic p) {
  p.fill((x, y) => ((x + y) ~/ 2).isEven, 0xFF1E1E24);
  p.rect(0, 0, 3, p.h - 1, 0xFF1EC8F0);
  p.rect(4, 0, 4, p.h - 1, 0xFF0E6A8A);
}

void _ghoul(_Pic p) {
  const green = 0xFF7CFF3A;
  for (var x = 0; x < p.w; x++) {
    final len = 4 + _hash(x ~/ 4, 0, 31) % (p.h ~/ 6);
    for (var y = 0; y < len; y++) {
      final narrow = y > 4 && (x % 4 == 0 || x % 4 == 3);
      if (!narrow) p.set(x, y, green);
    }
    if (x % 4 == 1) p.set(x, len, green);
  }
  p.fill((x, y) => y < 4, 0xFF3AA820);
}

void _berry(_Pic p) {
  p.fill((x, y) => (x + y) % 8 == 0 || (x - y) % 8 == 0, 0xFF4A1C70);
}

void _melonGround(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    final t = ((y / p.h) * 6).floor() / 5;
    p.rect(0, y, p.w - 1, y, _mix(0xFFFF6A9A, 0xFF3AC85A, t));
  }
}

void _zappo(_Pic p) {
  const bands = [0xFFFFA41C, 0xFF1A2A8C, 0xFF4AC8F0, 0xFF101018];
  int band(int x, int y) {
    final v =
        math.sin(x * 0.16 + 2.2 * math.sin(y * 0.09)) +
        math.sin(y * 0.13 + 1.8 * math.sin(x * 0.1 + 1.0));
    return ((v + 2) * 1.6).floor() % 4;
  }

  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final b = band(x, y);
      final edge = band(x + 1, y) != b || band(x, y + 1) != b;
      p.set(x, y, edge ? 0xFF07070C : bands[b]);
      if (b == 1 && band(x - 2, y - 2) != b) p.shade(x, y, 0.3);
    }
  }
}

void _sunny(_Pic p) {
  final cx = p.w / 2, cy = -p.h * 0.1;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final t = ((y / p.h) * 5).floor() / 4;
      final a = math.atan2(y - cy, x - cx);
      final ray = ((a / math.pi * 12).floor()).isEven;
      p.set(x, y, _mix(0xFFFFC21E, 0xFFF0581E, t));
      if (ray) p.shade(x, y, 0.12);
    }
  }
}

void _cloudGround(_Pic p) {
  for (var k = 0; k < p.w * p.h ~/ 90; k++) {
    final x = _hash(k, 3, 1) % p.w, y = _hash(k, 3, 2) % p.h;
    p.set(x, y, _white);
    if (k.isEven) {
      p.set(x - 1, y, 0xFFB8E0FF);
      p.set(x + 1, y, 0xFFB8E0FF);
      p.set(x, y - 1, 0xFFB8E0FF);
      p.set(x, y + 1, 0xFFB8E0FF);
    }
  }
}

// -------------------------------------------------------------- brands

/// One made-up brand: its name (split into lines where narrow), flavour,
/// colours, ground and mascot, and the photo grain its pictures take.
class _Brand {
  const _Brand(
    this.id,
    this.name,
    this.flavour,
    this.base,
    this.ink,
    this.edge,
    this.line, {
    this.ground,
    this.mascot,
    this.photo = 'board',
  });
  final String id, name, flavour;
  final int base, ink, edge, line;
  final void Function(_Pic p)? ground;
  final _Mascot? mascot;
  final String photo;

  String get title => '${_title(name)} ${_title(flavour)}';
}

String _title(String s) => [
  for (final w in s.split(' '))
    w.isEmpty ? w : w[0] + w.substring(1).toLowerCase(),
].join(' ');

final _brands = <String, _Brand>{
  for (final b in [
    _Brand(
      'nova',
      'NOVA',
      'ICE MINT',
      0xFF141418,
      0xFF1EC8F0,
      0xFFF8F6F0,
      0xFFF8F6F0,
      ground: _nova,
      mascot: _initial('N', 0xFF2E2E36, 0xFF1EC8F0),
    ),
    _Brand(
      'ghoul',
      'GHOUL',
      'SOUR APPLE',
      0xFF18161C,
      0xFF7CFF3A,
      0xFF0E3A10,
      0xFF7CFF3A,
      ground: _ghoul,
      mascot: _skull,
    ),
    _Brand(
      'berry',
      'BERRY BANDIT',
      'BLACKBERRY',
      0xFF2C0E46,
      0xFFFFD21E,
      0xFF120418,
      0xFFF0D8FF,
      ground: _berry,
      mascot: _bandit,
    ),
    _Brand(
      'melon',
      'MELON MOB',
      'WATERMELON',
      0xFFFF6A9A,
      0xFFFFFFFF,
      0xFF14381C,
      0xFF14381C,
      ground: _melonGround,
      mascot: _melon,
    ),
    _Brand(
      'zappo',
      'ZAPPO',
      'MANGO BLAST',
      0xFFFFA41C,
      0xFFFFE23A,
      0xFF07070C,
      0xFFFFFFFF,
      ground: _zappo,
      photo: 'silver_chrome',
    ),
    _Brand(
      'sunny',
      'SUNNY',
      'ORANGE SODA',
      0xFFFFC21E,
      0xFFFFFFFF,
      0xFFB8300E,
      0xFF7A1E08,
      ground: _sunny,
      mascot: _soda,
      photo: 'silver_chrome',
    ),
    _Brand(
      'daily',
      'DAILY',
      'CARTRIDGE',
      0xFFB4895A,
      0xFF141418,
      0xFFB4895A,
      0xFFF4EEE0,
      photo: 'paper',
    ),
    _Brand(
      'cloud',
      'CLOUD PAL',
      'BLUE RAZZ',
      0xFF4AA8FF,
      0xFFFFFFFF,
      0xFF1E3C9C,
      0xFFFFFFFF,
      ground: _cloudGround,
      mascot: _cloud,
    ),
  ])
    b.id: b,
};

/// The brands each model wears, in order (its own, the swap, more).
const _windowBrands = ['nova', 'ghoul', 'berry', 'melon'];
const _pouchBrands = ['zappo', 'sunny', 'daily', 'cloud'];
const _tubeBrands = ['sunny', 'ghoul', 'cloud', 'zappo'];
const _tallBrands = ['melon', 'cloud', 'zappo', 'berry'];

List<String> _names(List<String> ids) => [
  for (final id in ids) _brands[id]!.title,
];

List<String> get vapeWindowNames => _names(_windowBrands);
List<String> get vapePouchNames => _names(_pouchBrands);
List<String> get vapeTubeNames => _names(_tubeBrands);
List<String> get vapeTallNames => _names(_tallBrands);

/// The stand's front-edge words, in order.
const vapeStandWords = ['CART PARK', 'THE VAULT', 'HOME BASE', 'NIGHT SHIFT'];
List<String> get vapeStandNames => [for (final w in vapeStandWords) _title(w)];

/// Texture ids: each model's pictures in each look, in look order.
List<String> _ids(String model, List<String> brands, String face) => [
  for (final b in brands) 'vp_${model}_${b}_$face',
];

final vapeWindowFront = _ids('win', _windowBrands, 'front');
final vapeWindowBack = _ids('win', _windowBrands, 'back');
final vapePouchFront = _ids('pouch', _pouchBrands, 'front');
final vapePouchBack = _ids('pouch', _pouchBrands, 'back');
final vapeTubeLabel = _ids('tube', _tubeBrands, 'label');
final vapeTallFront = _ids('tall', _tallBrands, 'front');
final vapeTallBack = _ids('tall', _tallBrands, 'back');
final vapeWindowSide = _ids('win', _windowBrands, 'side');
final vapeTallSide = _ids('tall', _tallBrands, 'side');
final vapeStandFront = [
  for (var i = 0; i < vapeStandWords.length; i++) 'vp_stand_word$i',
];

// ------------------------------------------------------------ layouts

/// The name in lines that fit [w] texels at one dot a texel.
List<String> _lines(String name, int w) =>
    name.length * 8 <= w - 6 ? [name] : name.split(' ');

void _logo(_Brand b, _Pic p, num cx, num top, {int big = 1}) {
  final ls = _lines(b.name, p.w);
  final sx = big > 1 && ls.every((l) => l.length * 8 * big <= p.w - 8)
      ? big
      : 1;
  for (final (i, l) in ls.indexed) {
    p.logo(l, cx, top + 8 + i * 17, b.ink, edge: b.edge, sx: sx);
  }
}

int _logoH(_Brand b, _Pic p) => _lines(b.name, p.w).length * 17;

void _ground(_Brand b, _Pic p) => b.ground?.call(p);

/// The window box's front (60 × 132, 1.2 texels a mm): the name across
/// the top, the mascot in the left column, a die-cut window (x 31..53,
/// y 31..118: the model cuts it out) edged in a printed line, the flavour
/// along the bottom.
void _windowFront(_Brand b, _Pic p) {
  _ground(b, p);
  _logo(b, p, 30, 1);
  final my = 31 + (_logoH(b, p) - 17) / 2;
  b.mascot?.call(p, 16, 76 + my / 4, 12);
  for (var y = 29; y <= 120; y++) {
    p.set(29, y, b.line);
    p.set(55, y, b.line);
  }
  p.rect(29, 29, 55, 29, b.line);
  p.rect(29, 120, 55, 120, b.line);
  p.rect(0, 122, p.w - 1, p.h - 1, b.edge);
  p.say(b.flavour, 30, 127, b.ink == b.edge ? b.line : b.ink);
}

/// A back (any size): the name, the mascot smaller, the flavour, a
/// barcode.
void _back(_Brand b, _Pic p) {
  _ground(b, p);
  _logo(b, p, p.w / 2, 3);
  final top = 6 + _logoH(b, p);
  final bar = p.h - 24;
  final room = bar - top - 14;
  b.mascot?.call(p, p.w / 2, top + room / 2, math.min(p.w * 0.3, room * 0.4));
  p.rect(0, bar - 13, p.w - 1, bar - 5, b.edge);
  p.say(b.flavour, p.w / 2, bar - 9, b.ink == b.edge ? b.line : b.ink);
  p.barcode(p.w ~/ 2 - 16, bar, p.w ~/ 2 + 16, bar + 16, b.id.length);
}

/// The pouch's front (96 × 124: the sealed strip above is its own part):
/// the name big on top, the mascot large, a flavour band low down.
void _pouchFront(_Brand b, _Pic p) {
  _ground(b, p);
  if (b.id == 'daily') {
    p.logo('DAILY', 48, 34, _black, sx: 2, sy: 4);
    p.rect(0, 70, p.w - 1, 96, _black);
    p.logo(b.flavour, 48, 80, b.line, sy: 2, slant: 0);
    p.say('GOOD STUFF', 48, 91, b.line);
    return;
  }
  _logo(b, p, 48, 6, big: 2);
  final top = 10 + _logoH(b, p);
  b.mascot?.call(p, 48, top + (100 - top) / 2, (100 - top) * 0.42);
  p.rect(0, 102, p.w - 1, 114, b.edge);
  p.say(b.flavour, 48, 108, b.ink == b.edge ? b.line : b.ink);
}

/// The tube's label (96 × 64, wrapped once round: its front is the
/// middle): the name read down the front, the flavour beside it, the
/// mascot small; a barcode at the back.
void _tubeLabel(_Brand b, _Pic p) {
  _ground(b, p);
  p.rect(0, 0, p.w - 1, 2, b.edge);
  p.rect(0, 61, p.w - 1, 63, b.edge);
  final ls = b.name.split(' ');
  final off = (ls.length - 1) * 10;
  for (final (i, l) in ls.indexed) {
    p.logoDown(l, 50 + off - i * 20, 32, b.ink, edge: b.edge);
  }
  p.logoDown(
    b.flavour,
    36 - off,
    32,
    b.ink == b.edge ? b.line : b.ink,
    across: 1,
    font: _small,
  );
  b.mascot?.call(p, 66 + off * 0.6, 32, 7);
  p.barcode(4, 20, 20, 44, b.id.length);
}

/// A box's side (any size): the card's own colour ([vapeCardColour]:
/// what a colourway turns), the brand's colour in bands top and bottom,
/// the name read down the side's middle, the flavour beside it.
void _side(_Brand b, _Pic p) {
  p.rect(0, 0, p.w - 1, 5, b.base);
  p.rect(0, p.h - 6, p.w - 1, p.h - 1, b.base);
  p.logoDown(b.name, p.w / 2 + 4, p.h / 2, b.ink, edge: b.edge);
  p.logoDown(
    b.flavour,
    p.w / 2 - 9,
    p.h / 2,
    b.ink == b.edge ? b.line : b.ink,
    across: 1,
    font: _small,
  );
}

/// The boxes' card where no picture is (a side's ground).
const vapeCardColour = 0xFF1C1C22;

/// The tall box's front (54 × 156).
void _tallFront(_Brand b, _Pic p) {
  _ground(b, p);
  _logo(b, p, 27, 4);
  final top = 8 + _logoH(b, p);
  b.mascot?.call(p, 27, top + (126 - top) / 2, 20);
  p.rect(0, 132, p.w - 1, 146, b.edge);
  p.say(b.flavour, 27, 139, b.ink == b.edge ? b.line : b.ink);
}

/// The stand's front edge (200 × 22): the word raised out of the plastic
/// (lighter, a dark drop edge), the print's layer lines across.
void _standWord(String word, _Pic p) {
  p.logo(word, 100, 11, 0xFFFCFBF8, edge: 0xFFB0ACA4, sx: 1, sy: 2, slant: 0);
  for (var y = 0; y < p.h; y += 2) {
    for (var x = 0; x < p.w; x++) {
      p.shade(x, y, -0.06);
    }
  }
}

RoomTexture _tex(
  String id,
  int w,
  int h,
  int bg,
  void Function(_Pic p) paint, {
  String? photo,
  double k = 0.06,
}) => RoomTexture.made(id, w, h, () {
  final p = _Pic(w, h, bg);
  paint(p);
  return p.finish(photo, k);
});

Map<String, RoomTexture> _set(
  List<String> ids,
  List<String> brands,
  int w,
  int h,
  void Function(_Brand b, _Pic p) paint,
) => {
  for (final (i, id) in ids.indexed)
    id: () {
      final b = _brands[brands[i]]!;
      return _tex(id, w, h, b.base, (p) => paint(b, p), photo: b.photo);
    }(),
};

/// Every packaging picture.
final Map<String, RoomTexture> vapePackTextures = _withKraft({
  ..._set(vapeWindowFront, _windowBrands, 60, 132, _windowFront),
  ..._set(vapeWindowBack, _windowBrands, 60, 132, _back),
  ..._set(vapePouchFront, _pouchBrands, 96, 124, _pouchFront),
  ..._set(vapePouchBack, _pouchBrands, 96, 124, _back),
  ..._set(vapeTubeLabel, _tubeBrands, 96, 64, _tubeLabel),
  ..._set(vapeTallFront, _tallBrands, 54, 156, _tallFront),
  ..._set(vapeTallBack, _tallBrands, 54, 156, _back),
  for (final (ids, brands, w, h) in [
    (vapeWindowSide, _windowBrands, 31, 132),
    (vapeTallSide, _tallBrands, 34, 156),
  ])
    for (final (i, id) in ids.indexed)
      id: _tex(
        id,
        w,
        h,
        vapeCardColour,
        (p) => _side(_brands[brands[i]]!, p),
        photo: 'board',
      ),
  for (final (i, id) in vapeStandFront.indexed)
    id: _tex(
      id,
      200,
      22,
      0xFFE8E6E0,
      (p) => _standWord(vapeStandWords[i], p),
      photo: 'plastic',
      k: 0.05,
    ),
});

/// Kraft card: the boxes' kraft colourway turns their whole print to it.
const vapeKraft = 0xFFB08A5C;

/// A box's print colour that leaves the print as printed.
const vapePrintAsIs = 0xFFFFFFFF;

/// [all] and, for each box picture, its kraft print: one brown ink on
/// kraft paper, by the picture's lightness, with the paper's grain. It is
/// kept under the id the colourways look for (`<id>@<colour>`,
/// colourways.dart's paintedTexture), so the kraft colourway shows it;
/// the print as printed is kept the same way under white
/// ([vapePrintAsIs]: every other colourway's print colour).
Map<String, RoomTexture> _withKraft(Map<String, RoomTexture> all) {
  final hex = (vapeKraft & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final paper = roomPhotos['paper'];
  final boxes = [
    ...vapeWindowFront,
    ...vapeWindowBack,
    ...vapeWindowSide,
    ...vapeTallFront,
    ...vapeTallBack,
    ...vapeTallSide,
  ];
  return {
    ...all,
    for (final id in boxes)
      '$id@ffffff': RoomTexture.derived('$id@ffffff', all[id]!, (px) => px),
    for (final id in boxes)
      '$id@$hex': () {
        final src = all[id]!;
        return RoomTexture.derived('$id@$hex', src, (px) {
          for (var i = 0; i < px.length; i++) {
            final c = px[i];
            final lum =
                (0.299 * (c >> 16 & 255) +
                    0.587 * (c >> 8 & 255) +
                    0.114 * (c & 255)) /
                255;
            final x = i % src.w, y = i ~/ src.w;
            final g = paper == null ? 0.0 : paper.at(x, y) * 0.08;
            final ink = lum < 0.3
                ? _lit(0xFF3A2416, g)
                : _lit(vapeKraft, ((lum - 0.55) * 0.5 + g).clamp(-1.0, 1.0));
            px[i] = to15(ink);
          }
          return px;
        });
      }(),
  };
}
