/// An item's texture page: its label art (our own made-up brands in a
/// little pixel font, over patterns: stripes, polka dots, lightning,
/// fruit, squiggle script, stars, waves), the body's paint (emboss, a
/// printed label on cans and stoneware), neck labels, stickers, tags,
/// cap tops, the carton, and plain swatches.
library;

import 'dart:convert' show base64Decode;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show PhotoTile, clothAt, metalLike, photoTile;
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:font_kit/font_kit.dart'
    show
        PixelAlign,
        PixelBuffer,
        PixelFont,
        PixelFontText,
        PixelTextStyle,
        TextLayout;

import 'chest_tiles.g.dart' show chestTileData;
import 'design.dart';
import 'geometry.dart';
import 'registry.dart';

part 'book_paint.dart';
part 'box_paint.dart';
part 'cover_ornaments.dart';
part 'cover_studio.dart';
part 'mushroom_paint.dart';
part 'orb_paint.dart';
part 'plain_paint.dart';
part 'spikeball_paint.dart';
part 'treasure_paint.dart';

/// The page's size in PS1 texels.
const pageTexels = 256;

/// The page's regions.
abstract final class Atlas {
  static const label = Tex(0, 0, 256, 80);
  static const body = Tex(0, 80, 128, 96);
  static const neck = Tex(128, 80, 128, 24);
  static const sticker = Tex(128, 104, 64, 48);
  static const tag = Tex(192, 104, 64, 48);
  static const capTop = Tex(128, 152, 48, 48);
  static const carton = Tex(176, 152, 80, 48);

  static Tex _sw(int i) => Tex(i % 16 * 16.0, 208 + (i ~/ 16) * 16.0, 16, 16);
  static final liquid = _sw(0),
      liquidDeep = _sw(1),
      cap = _sw(2),
      cap2 = _sw(3),
      cork = _sw(4),
      wax = _sw(5),
      paper = _sw(6),
      floaty = _sw(7),
      smoke = _sw(8),
      metal = _sw(9),
      ceramic = _sw(10),
      bodySolid = _sw(11),
      straw = _sw(12),
      string = _sw(13),
      board = _sw(14),
      opener = _sw(15),
      foil = _sw(16),
      bubble = _sw(17),
      black = _sw(18),
      chrome = _sw(19),
      marble = _sw(20),
      labelBg = _sw(21),
      labelInk = _sw(22),
      labelAccent = _sw(23),
      clearBody = _sw(24),
      drop = _sw(25),
      boba = _sw(26),
      cardboardIn = _sw(27);
}

/// What the page shows that the builder decides: where the label band
/// and the printing sit, and how wide a texel is against how tall
/// (so letters keep their shape round a bottle).
class PaintPlan {
  PaintPlan({
    required this.design,
    required this.bodyV0,
    required this.bodyV1,
    required this.labelAspect,
    required this.bodyAspect,
    required this.neckAspect,
    required this.clear,
  });
  final GameItemDesign design;

  /// The printed band on the body region (0 top .. 1 bottom).
  final double bodyV0, bodyV1;

  /// World width of a texel over its world height, per region.
  final double labelAspect, bodyAspect, neckAspect;

  /// The body is see-through (printing goes on its own band).
  final bool clear;
}

int _col(GameItemDesign d, String id) => ItemKit.channel(id)!.valueIn(d);

int mix(int a, int b, double t) {
  int ch(int s) =>
      (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * t)
          .round()
          .clamp(0, 255);
  return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

int shade(int c, double k) {
  int ch(int s) => (((c >> s) & 255) * k).round().clamp(0, 255);
  return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
bool _dither(int x, int y, double t) =>
    t * 16 > _bayer[(y & 3) * 4 + (x & 3)] + 0.5;

// ------------------------------------------------------------ font

/// A 3 by 5 pixel font (our own).
const _font = <String, String>{
  'A': '010101111101101',
  'B': '110101110101110',
  'C': '011100100100011',
  'D': '110101101101110',
  'E': '111100110100111',
  'F': '111100110100100',
  'G': '011100101101011',
  'H': '101101111101101',
  'I': '111010010010111',
  'J': '001001001101010',
  'K': '101101110101101',
  'L': '100100100100111',
  'M': '101111111101101',
  'N': '110101101101101',
  'O': '010101101101010',
  'P': '110101110100100',
  'Q': '010101101110011',
  'R': '110101110101101',
  'S': '011100010001110',
  'T': '111010010010010',
  'U': '101101101101111',
  'V': '101101101101010',
  'W': '101101111111101',
  'X': '101101010101101',
  'Y': '101101010010010',
  'Z': '111001010100111',
  '1': '010110010010111',
  '2': '110001010100111',
  '!': '010010010000010',
  ' ': '000000000000000',
  '0': '111101101101111',
  '3': '111001011001111',
  '4': '101101111001001',
  '5': '111100111001111',
  '6': '111100111101111',
  '7': '111001001010010',
  '8': '111101111101111',
  '9': '111101111001111',
};

/// A page being painted, [w] texels square.
class _Page {
  _Page(this.w) : px = Uint32List(w * w);
  final int w;
  final Uint32List px;

  void set(int x, int y, int c) {
    if (x < 0 || y < 0 || x >= w || y >= w) return;
    px[y * w + x] = c;
  }

  int get(int x, int y) => px[y * w + x];

  void fill(Tex t, int c) {
    for (var y = t.y.toInt(); y < (t.y + t.h).toInt(); y++) {
      for (var x = t.x.toInt(); x < (t.x + t.w).toInt(); x++) {
        set(x, y, c);
      }
    }
  }

  /// [text] in the region [t], centred at ([cx], [cy]) (texels within
  /// it), each font pixel [pw] by [ph] texels, with an outline.
  void text(
    Tex t,
    String text,
    double cx,
    double cy,
    int pw,
    int ph,
    int ink,
    int? edge,
  ) {
    final n = text.length;
    final tw = (n * 4 - 1) * pw, th = 5 * ph;
    final x0 = (t.x + cx - tw / 2).round(), y0 = (t.y + cy - th / 2).round();
    bool on(int gx, int gy) {
      if (gx < 0 || gy < 0 || gy >= 5) return false;
      final i = gx ~/ 4, k = gx % 4;
      if (i >= n || k == 3) return false;
      final g = _font[text[i]] ?? _font[' ']!;
      return g.codeUnitAt(gy * 3 + k) == 0x31;
    }

    for (var y = -1; y < th + 1; y++) {
      for (var x = -1; x < tw + 1; x++) {
        final gx = x < 0 ? -1 : x ~/ pw, gy = y < 0 ? -1 : y ~/ ph;
        final inside = x >= 0 && y >= 0 && x < tw && y < th && on(gx, gy);
        if (inside) {
          set(x0 + x, y0 + y, ink);
        } else if (edge != null) {
          // (An outline a texel round the letters.)
          var near = false;
          for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
            final xx = x + dx, yy = y + dy;
            if (xx >= 0 &&
                yy >= 0 &&
                xx < tw &&
                yy < th &&
                on(xx ~/ pw, yy ~/ ph)) {
              near = true;
            }
          }
          if (near) set(x0 + x, y0 + y, edge);
        }
      }
    }
  }
}

// ------------------------------------------------------------ patterns

/// Paints [pattern] in [accent] over region [t] (already its ground);
/// [aspect]: a texel's world width over its height.
void _pattern(
  _Page p,
  Tex t,
  String pattern,
  int accent,
  double aspect, {
  int seed = 1,
  int? accent2,
}) {
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  final w = t.w.toInt(), h = t.h.toInt();
  // Texels across for a square of [s] texels tall.
  int across(double s) => math.max(1, (s / aspect).round());
  final rnd = math.Random(seed);
  final a2 = accent2 ?? shade(accent, 0.7);
  switch (pattern) {
    case 'stripes':
      final band = math.max(2, h ~/ 9);
      for (final yy in [band, h - band * 2]) {
        for (var y = yy; y < yy + band; y++) {
          for (var x = 0; x < w; x++) {
            p.set(x0 + x, y0 + y, accent);
          }
        }
      }
      for (final yy in [band * 2 + 1, h - band * 3 - 1]) {
        for (var x = 0; x < w; x++) {
          p.set(x0 + x, y0 + yy, a2);
        }
      }
    case 'dots':
      final step = math.max(6, h ~/ 5);
      final sx = across(step.toDouble());
      final rr = step * 0.3;
      for (var j = 0; j * step < h + step; j++) {
        for (var i = 0; i * sx < w + sx; i++) {
          final cx = i * sx + (j.isOdd ? sx / 2 : 0), cy = j * step + step / 2;
          for (var y = (cy - rr).floor(); y <= (cy + rr).ceil(); y++) {
            for (
              var x = (cx - rr / aspect).floor();
              x <= (cx + rr / aspect).ceil();
              x++
            ) {
              final dx = (x - cx) * aspect, dy = y - cy;
              if (dx * dx + dy * dy <= rr * rr &&
                  x >= 0 &&
                  x < w &&
                  y >= 0 &&
                  y < h) {
                p.set(x0 + x, y0 + y, accent);
              }
            }
          }
        }
      }
    case 'lightning':
      final n = math.max(3, (w * aspect / h * 1.4).round());
      for (var b = 0; b < n; b++) {
        final bx = (b + 0.5) * w / n;
        final zig = across(h * 0.12);
        final thick = across(h * 0.06) + 1;
        for (var y = 0; y < h; y++) {
          final seg = (y * 4 ~/ h);
          final off = (seg.isEven ? 1 : -1) * ((y * 4 % h) / h * 4 - 0.5) * zig;
          final cx = (bx + off).round();
          for (var k = 0; k < thick; k++) {
            if (y > h * 0.08 && y < h * 0.92) {
              p.set(x0 + ((cx + k) % w), y0 + y, accent);
            }
          }
          p.set(x0 + ((cx + thick) % w), y0 + y, a2);
        }
      }
    case 'fruit':
      final step = math.max(10, h ~/ 3);
      final sx = across(step.toDouble());
      final rr = step * 0.28;
      for (var j = 0; j * step < h; j++) {
        for (var i = 0; i * sx < w; i++) {
          final cx = i * sx + (j.isOdd ? sx / 2 : sx / 4),
              cy = j * step + step / 2;
          final c = (i + j).isEven ? accent : a2;
          for (var y = (cy - rr).floor(); y <= (cy + rr).ceil(); y++) {
            for (
              var x = (cx - rr / aspect).floor();
              x <= (cx + rr / aspect).ceil();
              x++
            ) {
              final dx = (x - cx) * aspect, dy = y - cy;
              if (dx * dx + dy * dy <= rr * rr &&
                  x >= 0 &&
                  x < w &&
                  y >= 0 &&
                  y < h) {
                final hl = dx < -rr * 0.2 && dy < -rr * 0.2;
                p.set(x0 + x, y0 + y, hl ? mix(c, 0xFFFFFFFF, 0.5) : c);
              }
            }
          }
          // A leaf on top.
          for (var k = 0; k < across(rr * 0.8); k++) {
            p.set(
              x0 + (cx + k).round(),
              y0 + (cy - rr - 1).round(),
              0xFF48A040,
            );
            p.set(
              x0 + (cx + k).round(),
              y0 + (cy - rr - 2).round(),
              0xFF48A040,
            );
          }
        }
      }
    case 'script':
      // Rows of made-up squiggle letters (no real script).
      final rowH = math.max(5, h ~/ 7);
      for (var row = 0; row * rowH * 1.6 < h; row++) {
        final y = (row * rowH * 1.6 + rowH * 0.4).round();
        var x = rnd.nextInt(4);
        while (x < w) {
          final gw = across(rowH * (0.5 + rnd.nextDouble() * 0.5));
          final kind = rnd.nextInt(4);
          for (var k = 0; k < gw; k++) {
            final t2 = k / gw;
            final yy = switch (kind) {
              0 => (math.sin(t2 * math.pi * 2) * rowH * 0.4).round(),
              1 => (t2 * rowH * 0.8 - rowH * 0.4).round(),
              2 => ((t2 < 0.5 ? t2 : 1 - t2) * rowH - rowH * 0.25).round(),
              _ => (math.cos(t2 * math.pi) * rowH * 0.4).round(),
            };
            p.set(x0 + x + k, y0 + y + yy, accent);
            p.set(x0 + x + k, y0 + y + yy + 1, accent);
          }
          if (rnd.nextBool()) {
            for (var k = 0; k < rowH; k++) {
              p.set(x0 + x, y0 + y - rowH ~/ 2 + k, accent);
            }
          }
          x += gw + across(rowH * 0.4) + rnd.nextInt(3);
        }
      }
    case 'stars':
      final n = (w * h / 220).round();
      for (var i = 0; i < n; i++) {
        final cx = rnd.nextInt(w), cy = rnd.nextInt(h);
        final s = 1 + rnd.nextInt(3);
        final c = rnd.nextBool() ? accent : a2;
        for (var k = -s; k <= s; k++) {
          p.set(x0 + (cx + across(k.toDouble())) % w, y0 + cy, c);
          if (cy + k >= 0 && cy + k < h) p.set(x0 + cx, y0 + cy + k, c);
        }
      }
    case 'waves':
      final band = math.max(2, h ~/ 12);
      for (var row = 1; row < 4; row++) {
        final base = h * row / 4;
        final c = row.isOdd ? accent : a2;
        for (var x = 0; x < w; x++) {
          final yy =
              base + math.sin(x * aspect / h * 2 * math.pi * 2.5) * h * 0.06;
          for (var k = 0; k < band; k++) {
            final y = (yy + k).round();
            if (y >= 0 && y < h) p.set(x0 + x, y0 + y, c);
          }
        }
      }
  }
}

/// A label's art in region [t]: ground (none: see-through), pattern, a
/// panel and the brand's name at the front (the middle).
void _label(
  _Page p,
  Tex t,
  GameItemDesign d,
  double aspect, {
  bool ground = true,
  double textShare = 0.3,
}) {
  final bg = _col(d, 'labelBg'), ink = _col(d, 'labelInk');
  final accent = _col(d, 'labelAccent');
  final brand = d.part('brand', brands.first);
  final pattern = d.part('pattern', 'plain');
  if (ground) p.fill(t, bg);
  final w = t.w, h = t.h;
  _pattern(
    p,
    t,
    pattern,
    accent,
    aspect,
    seed: brand.hashCode & 0xFFFF,
    accent2: ground ? null : ink,
  );
  // Letter size: as tall as fits, no wider than [textShare] of the band.
  final n = brand.length;
  var ph = math.max(1, (h * 0.42 / 5).floor());
  int pwOf(int ph) => math.max(1, (ph / aspect).round());
  while (ph > 1 && (n * 4 - 1) * pwOf(ph) > w * textShare) {
    ph--;
  }
  final pw = pwOf(ph);
  final tw = (n * 4 - 1) * pw, th = 5 * ph;
  // The panel behind the name.
  if (ground) {
    final px0 = (t.x + w / 2 - tw / 2 - 2 * pw).round();
    final px1 = (t.x + w / 2 + tw / 2 + 2 * pw).round();
    final py0 = (t.y + h / 2 - th / 2 - 2 * ph).round();
    final py1 = (t.y + h / 2 + th / 2 + 2 * ph).round();
    for (var y = py0; y <= py1; y++) {
      for (var x = px0; x <= px1; x++) {
        final edge =
            y == py0 || y == py1 || x <= px0 + pw - 1 || x >= px1 - pw + 1;
        p.set(x, y, edge ? accent : bg);
      }
    }
  }
  p.text(t, brand, w / 2, h / 2, pw, ph, ink, ground ? null : accent);
}

/// Paints [plan]'s page ([pageTexels] square), then [scale] times finer.
/// ARGB, not premultiplied.
Uint32List paintItem(PaintPlan plan, int scale) {
  final d = plan.design;
  final p = _Page(pageTexels);
  final liquid = _col(d, 'liquid');
  final body = _col(d, 'body');
  final cap = _col(d, 'cap'), cap2 = _col(d, 'cap2');
  final material = d.part('material', 'glass');

  // Swatches.
  // (Cloudy drinks are milky.)
  final clarity = d.part('clarity', 'clear');
  p.fill(
    Atlas.liquid,
    clarity == 'cloudy' ? mix(liquid, 0xFFF4EFE2, 0.35) : liquid,
  );
  p.fill(Atlas.liquidDeep, shade(liquid, 0.7));
  p.fill(Atlas.cap, cap);
  p.fill(Atlas.cap2, cap2);
  p.fill(Atlas.cork, 0xFFB8875A);
  p.fill(Atlas.wax, cap);
  p.fill(Atlas.paper, mix(_col(d, 'labelBg'), 0xFFF4EFE2, 0.6));
  p.fill(Atlas.floaty, _col(d, 'floaty'));
  p.fill(Atlas.boba, mix(_col(d, 'floaty'), 0xFF2A1A12, 0.65));
  p.fill(Atlas.smoke, _col(d, 'smoke'));
  p.fill(Atlas.metal, mix(body, 0xFFC8CDD6, 0.5));
  p.fill(Atlas.ceramic, body);
  p.fill(Atlas.bodySolid, body);
  p.fill(Atlas.straw, cap2);
  p.fill(Atlas.string, 0xFFD8CDB4);
  p.fill(Atlas.board, 0xFF9C7448);
  p.fill(Atlas.cardboardIn, 0xFF7A5634);
  p.fill(Atlas.opener, 0xFFB9B2A6);
  p.fill(Atlas.foil, mix(cap, 0xFFE9E6DD, 0.35));
  p.fill(Atlas.bubble, 0xFFF4FBFF);
  p.fill(Atlas.black, 0xFF1E1E24);
  p.fill(Atlas.chrome, 0xFFE0E4EA);
  p.fill(Atlas.marble, 0xFFB8F0FF);
  p.fill(Atlas.labelBg, _col(d, 'labelBg'));
  p.fill(Atlas.labelInk, _col(d, 'labelInk'));
  p.fill(Atlas.labelAccent, _col(d, 'labelAccent'));
  p.fill(Atlas.clearBody, body);
  p.fill(Atlas.drop, 0xFFE8F6FF);

  // The body: its colour (a clear one: the tint), emboss, printing.
  final b = Atlas.body;
  final ground = switch (material) {
    'metal' => mix(body, 0xFFC8CDD6, 0.5),
    _ => body,
  };
  p.fill(b, ground);
  final emboss = d.part('emboss', 'none');
  final bw = b.w.toInt(), bh = b.h.toInt();
  final bx = b.x.toInt(), by = b.y.toInt();
  final line = plan.clear ? shade(ground, 0.72) : shade(ground, 0.82);
  final hi = plan.clear ? ground : mix(ground, 0xFFFFFFFF, 0.25);
  for (var y = 0; y < bh; y++) {
    for (var x = 0; x < bw; x++) {
      final u = x / bw, v = y / bh;
      int? c;
      switch (emboss) {
        case 'scales':
          final row = (v * 24).floor();
          final cu = (u * 20 + (row.isOdd ? 0.5 : 0)) % 1;
          final cv = (v * 24) % 1;
          final dd = (cu - 0.5) * (cu - 0.5) * 1.6 + cv * cv;
          if (dd > 0.22 && dd < 0.36) c = line;
        case 'diamond':
          final a = ((u * 16 + v * 18) % 1), bb = ((u * 16 - v * 18) % 1);
          if (a < 0.12 || bb < 0.12) c = line;
          if ((a > 0.45 && a < 0.55) && (bb > 0.45 && bb < 0.55)) c = hi;
        case 'swirl':
          final s = (u * 6 + v * 4) % 1;
          if (s < 0.14) c = line;
          if (s > 0.14 && s < 0.2) c = hi;
        case 'ribs':
          if ((u * 24) % 1 < 0.22) c = line;
      }
      if (c != null) p.set(bx + x, by + y, c);
    }
  }
  if (d.part('chill', 'none') == 'frost') {
    for (var y = 0; y < bh; y++) {
      for (var x = 0; x < bw; x++) {
        if (_dither(x, y, 0.35)) {
          p.set(bx + x, by + y, mix(p.get(bx + x, by + y), 0xFFFFFFFF, 0.35));
        }
      }
    }
  }
  final style = d.part('label', 'none');
  if (style == 'printed' && !plan.clear) {
    // (Printed straight on a can, stoneware or solid plastic.)
    final y0 = (b.y + plan.bodyV0 * b.h).floor();
    final y1 = (b.y + plan.bodyV1 * b.h).ceil();
    final band = Tex(b.x, y0.toDouble(), b.w, (y1 - y0).toDouble());
    if (material == 'ceramic') {
      // (Brushed letters on stoneware: no ground, the clay shows.)
      _label(p, band, d, plan.bodyAspect, ground: false, textShare: 0.4);
    } else {
      _label(p, band, d, plan.bodyAspect);
    }
  }

  // The label region (the band or the sleeve, or see-through printing).
  final l = Atlas.label;
  if (style == 'printed' && plan.clear) {
    _label(p, l, d, plan.labelAspect, ground: false);
  } else if (style != 'none') {
    _label(p, l, d, plan.labelAspect);
  }
  // Neck label, sticker, tag.
  _label(p, Atlas.neck, d, plan.neckAspect, textShare: 0.3);
  _label(p, Atlas.sticker, d, 1, textShare: 0.8);
  _tag(p, d);
  _capTop(p, d);
  _carton(p, d);

  // Liquid: a little dither toward deep at the bottom of its swatch.
  final out = Uint32List(pageTexels * pageTexels * scale * scale);
  final side = pageTexels * scale;
  for (var y = 0; y < pageTexels; y++) {
    for (var x = 0; x < pageTexels; x++) {
      final c = p.px[y * pageTexels + x];
      for (var j = 0; j < scale; j++) {
        final row = (y * scale + j) * side + x * scale;
        for (var i = 0; i < scale; i++) {
          out[row + i] = c;
        }
      }
    }
  }
  return out;
}

void _tag(_Page p, GameItemDesign d) {
  final t = Atlas.tag;
  final paper = 0xFFF4EFE2, ink = _col(d, 'labelInk');
  p.fill(t, paper);
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  for (var x = 0; x < t.w; x++) {
    p.set(x0 + x, y0 + 2, _col(d, 'labelAccent'));
    p.set(x0 + x, y0 + t.h.toInt() - 3, _col(d, 'labelAccent'));
  }
  final brand = d.part('brand', brands.first);
  final pw = math.max(
    1,
    math.min(2, (t.w * 0.85 / (brand.length * 4 - 1)).floor()),
  );
  p.text(t, brand, t.w / 2, t.h * 0.38, pw, 2, ink, null);
  _pattern(
    p,
    Tex(t.x + 4, t.y + t.h * 0.6, t.w - 8, t.h * 0.3),
    'script',
    ink,
    1,
    seed: 7,
  );
}

void _capTop(_Page p, GameItemDesign d) {
  final t = Atlas.capTop;
  final cap = _col(d, 'cap'), cap2 = _col(d, 'cap2');
  final kind = d.part('cap', 'screw');
  p.fill(t, kind == 'foil' ? mix(cap, 0xFFE9E6DD, 0.35) : cap);
  final cx = t.x + t.w / 2, cy = t.y + t.h / 2;
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    for (var x = t.x.toInt(); x < t.x + t.w; x++) {
      final r =
          math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / (t.w / 2);
      if (r > 0.62 && r < 0.72) p.set(x, y, cap2);
      if (kind == 'paper' && r < 0.55 && ((x + y) % 7 == 0)) {
        p.set(x, y, _col(d, 'labelInk'));
      }
    }
  }
  final brand = d.part('brand', brands.first);
  p.text(
    t,
    brand.substring(0, 1),
    t.w / 2,
    t.h / 2,
    3,
    3,
    cap2,
    shade(cap, 0.6),
  );
}

void _carton(_Page p, GameItemDesign d) {
  final t = Atlas.carton;
  _label(p, t, d, 1, textShare: 0.7);
  p.text(
    t,
    '12',
    t.w * 0.85,
    t.h * 0.2,
    2,
    2,
    _col(d, 'labelInk'),
    _col(d, 'labelBg'),
  );
}

/// [px] premultiplied in place (for engine3d).
void premultiply(Uint32List px) {
  for (var i = 0; i < px.length; i++) {
    final c = px[i], a = c >>> 24;
    if (a == 255) continue;
    if (a == 0) {
      px[i] = 0;
      continue;
    }
    int ch(int s) => (((c >> s) & 255) * a / 255).round();
    px[i] = (a << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }
}
