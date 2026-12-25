/// The cars' stickers: parts makers' labels, shops' and clubs' strips
/// and scene shapes, drawn here texel by texel. A sticker keeps its own
/// colours whatever the car's are. None of them is a real make's name
/// or mark. Their words are the owner's own ([stickerWords]), spelled
/// and cased as given: never a made-up word (a sticker that needs a
/// word gets one from the owner). Latin words are typed in font_kit's
/// Small font, kana in its Arcade font.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';

const _k = 0xFF141418, _w = 0xFFF4F4F0, _r = 0xFFD8302C, _y = 0xFFF2D23C;
const _o = 0xFFF08A28, _b = 0xFF2A58C8, _c = 0xFF38C0D8, _g = 0xFF2E9A54;
const _p = 0xFFF070A8, _v = 0xFF7848B8, _s = 0xFFB8BCC4, _d = 0xFF4A4E56;
const _n = 0xFF1D2B5C;

const _inks = {
  'k': _k,
  'w': _w,
  'r': _r,
  'y': _y,
  'o': _o,
  'b': _b,
  'c': _c,
  'g': _g,
  'p': _p,
  'v': _v,
  's': _s,
  'd': _d,
  'n': _n,
};

/// A sticker's picture: ARGB texels, 0 where it is cut away.
class Decal {
  Decal(this.w, this.h, [Uint32List? px]) : px = px ?? Uint32List(w * h);
  final int w, h;
  final Uint32List px;

  int at(int x, int y) =>
      x < 0 || y < 0 || x >= w || y >= h ? 0 : px[y * w + x];
  void set(int x, int y, int c) {
    if (x >= 0 && y >= 0 && x < w && y < h) px[y * w + x] = c;
  }

  /// Rows of ink letters ('.': cut away).
  factory Decal.rows(List<String> rows) {
    final d = Decal(rows.first.length, rows.length);
    for (final (y, row) in rows.indexed) {
      assert(row.length == d.w);
      for (var x = 0; x < d.w; x++) {
        d.px[y * d.w + x] = _inks[row[x]] ?? 0;
      }
    }
    return d;
  }

  /// A shape: [at] gives each texel's colour from its middle (0: cut
  /// away).
  factory Decal.shape(int w, int h, int Function(double x, double y) at) {
    final d = Decal(w, h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        d.px[y * w + x] = at(x + 0.5, y + 0.5);
      }
    }
    return d;
  }

  /// This sticker with a die-cut edge of [color] round it, one texel
  /// wide.
  Decal edged(int color) {
    final d = Decal(w + 2, h + 2);
    for (var y = 0; y < d.h; y++) {
      for (var x = 0; x < d.w; x++) {
        final own = at(x - 1, y - 1);
        if (own != 0) {
          d.px[y * d.w + x] = own;
          continue;
        }
        var near = false;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          if (at(x - 1 + dx, y - 1 + dy) != 0) near = true;
        }
        if (near) d.px[y * d.w + x] = color;
      }
    }
    return d;
  }

  /// [other] laid on this one, its corner at ([x], [y]).
  void stamp(Decal other, int x, int y) {
    for (var j = 0; j < other.h; j++) {
      for (var i = 0; i < other.w; i++) {
        final c = other.px[j * other.w + i];
        if (c != 0) set(x + i, y + j, c);
      }
    }
  }

  void rect(int x, int y, int rw, int rh, int c) {
    for (var j = y; j < y + rh; j++) {
      for (var i = x; i < x + rw; i++) {
        set(i, j, c);
      }
    }
  }
}

final PixelFont _small = buildSmallFont();
final PixelFont _arcade = buildArcadeFont();

/// The owner's words for the stickers, exactly as given (owner,
/// 2026-12-24).
const stickerWords = [
  'Best',
  'よかった',
  'ウエスト',
  'yama',
  'Okay',
  'Fart',
  'butt',
  'kill',
  'take',
  'bong',
  'wang',
  'ding',
  'Bean',
];

/// Whether [text] has letters the Small font does not draw (kana): it
/// is then typed in the Arcade font, which does.
bool _wide(String text) => text.runes.any((r) => r > 0x2FF);

/// How wide [text] is typed (texels; capitals are seven tall): in the
/// Small font, or the Arcade font where it has kana.
int typedWidth(String text) =>
    (_wide(text) ? _arcade : _small).measure(text).width;

/// [text] typed in [color] on [d], its capitals' top left at ([x],
/// [y]): seven rows from there (a small letter's tail, as of y or g,
/// hangs two rows below them). Kana are typed in the Arcade font, whose
/// seven rows of ink stand on the same rows.
void typeOn(Decal d, String text, int x, int y, int color) {
  final wide = _wide(text);
  final font = wide ? _arcade : _small;
  final m = font.measure(text);
  final buf = PixelBuffer(m.width, m.height);
  font.draw(buf, text, 0, 0, style: PixelTextStyle(color: color));
  // (The capitals stand on the baseline: cap height above it. The
  // Arcade font's ink starts a row down its cell.)
  final top = wide ? 1 : _small.ascent - _small.capHeight;
  for (var j = 0; j < buf.height; j++) {
    for (var i = 0; i < buf.width; i++) {
      final c = buf.at(i, j);
      if (c != 0) d.set(x + i, y + j - top, c);
    }
  }
}

/// The rows of [text]'s own ink when typed with its capitals' top at 0
/// (first, last): 0 to 6 for capitals, to 8 with a tail.
(int, int) typedRows(String text) {
  final d = Decal(typedWidth(text) + 2, 16);
  typeOn(d, text, 0, 4, _k);
  var lo = 16, hi = -1;
  for (var y = 0; y < d.h; y++) {
    for (var x = 0; x < d.w; x++) {
      if (d.at(x, y) == 0) continue;
      lo = math.min(lo, y);
      hi = math.max(hi, y);
    }
  }
  return (lo - 4, hi - 4);
}

/// [text] (numerals) in the Arcade font, each of its dots two texels
/// across: black, 16 texels tall.
Decal arcadeNumerals(String text) {
  final m = _arcade.measure(text);
  final buf = PixelBuffer(m.width, m.height);
  _arcade.draw(buf, text, 0, 0, style: const PixelTextStyle(color: _k));
  // (Cut to the ink: the font's cell has room round it.)
  var x0 = buf.width, x1 = -1, y0 = buf.height, y1 = -1;
  for (var j = 0; j < buf.height; j++) {
    for (var i = 0; i < buf.width; i++) {
      if (buf.at(i, j) == 0) continue;
      x0 = math.min(x0, i);
      x1 = math.max(x1, i);
      y0 = math.min(y0, j);
      y1 = math.max(y1, j);
    }
  }
  if (x1 < 0) return Decal(1, 1);
  final d = Decal((x1 - x0 + 1) * 2, (y1 - y0 + 1) * 2);
  for (var j = 0; j < d.h; j++) {
    for (var i = 0; i < d.w; i++) {
      d.px[j * d.w + i] = buf.at(x0 + i ~/ 2, y0 + j ~/ 2);
    }
  }
  return d;
}

/// A label: [text] in [ink] on a box of [paper], a texel of margin all
/// round, [left] texels kept free before the word for a mark. Nine
/// texels tall: a word of small letters only (yama) sits lower in it,
/// so its tails stay inside.
Decal _label(String text, int paper, int ink, {int left = 0, int right = 0}) {
  final w = typedWidth(text) + 2 + left + right;
  final d = Decal(w, 9)..rect(0, 0, w, 9, paper);
  final (lo, hi) = typedRows(text);
  assert(hi - lo < 7, '"$text" is too tall for a label');
  typeOn(d, text, 1 + left, 1 - lo, ink);
  return d;
}

/// What a sticker is.
enum StickerKind { maker, shop, club, scene }

/// A sticker of the catalogue.
class Sticker {
  Sticker(this.id, this.label, this.kind, this.note, Decal Function() draw)
    : _draw = draw;
  final String id, label, note;
  final StickerKind kind;
  final Decal Function() _draw;

  /// Its picture (drawn once).
  late final Decal art = _draw();
}

bool _disc(double x, double y, double cx, double cy, double r) =>
    (x - cx) * (x - cx) + (y - cy) * (y - cy) < r * r;

bool _inPoly(double px, double py, List<(double, double)> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final (xi, yi) = poly[i];
    final (xj, yj) = poly[j];
    if ((yi > py) != (yj > py) && px < (xj - xi) * (py - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

Decal _star() {
  final pts = [
    for (var i = 0; i < 10; i++)
      (
        6.5 + (i.isEven ? 6.4 : 2.7) * math.sin(i * math.pi / 5),
        6.8 - (i.isEven ? 6.4 : 2.7) * math.cos(i * math.pi / 5),
      ),
  ];
  return Decal.shape(13, 13, (x, y) => _inPoly(x, y, pts) ? _r : 0).edged(_w);
}

Decal _gear() => Decal.shape(13, 13, (x, y) {
  final dx = x - 6.5, dy = y - 6.5;
  final r = math.sqrt(dx * dx + dy * dy);
  final a = math.atan2(dy, dx);
  if (r < 1.8) return 0;
  final tooth = math.cos(a * 8) > 0.1;
  if (r < (tooth ? 6.4 : 4.7)) return r < 3.1 ? _d : _s;
  return 0;
}).edged(_k);

Decal _sun() => Decal.shape(14, 14, (x, y) {
  final dx = x - 7, dy = y - 7;
  final r = math.sqrt(dx * dx + dy * dy);
  if (r < 4.1) {
    // Two eyes and a smile.
    if ((dy + 1).abs() < 0.6 && (dx.abs() - 1.5).abs() < 0.6) return _k;
    if ((dy - 1.5).abs() < 0.6 && dx.abs() < 1.6) return _k;
    return _y;
  }
  final a = math.atan2(dy, dx);
  if (r < 7 && r > 4.9 && math.cos(a * 8) > 0.5) return _o;
  return 0;
}).edged(_k);

Decal _flower() => Decal.shape(13, 13, (x, y) {
  if (_disc(x, y, 6.5, 6.5, 2.1)) return _y;
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * math.pi / 5 - math.pi / 2;
    if (_disc(x, y, 6.5 + 3.7 * math.cos(a), 6.5 + 3.7 * math.sin(a), 2.5)) {
      return _w;
    }
  }
  return 0;
}).edged(_p);

Decal _heart() => Decal.shape(11, 10, (x, y) {
  final u = (x - 5.5) / 5.2, v = (4.6 - y) / 4.9;
  final f = math.pow(u * u + v * v - 0.55, 3) - u * u * v * v * v;
  if (f > 0) return 0;
  return (x - 3.4).abs() < 0.8 && (y - 2.8).abs() < 0.8 ? _w : _p;
}).edged(_w);

Decal _checkers() => Decal.shape(15, 9, (x, y) {
  final i = (x / 3).floor(), j = (y / 3).floor();
  return (i + j).isEven ? _k : _w;
}).edged(_k);

Decal _peak() => Decal.shape(15, 15, (x, y) {
  if (!_disc(x, y, 7.5, 7.5, 7.4)) return 0;
  if (!_disc(x, y, 7.5, 7.5, 6.3)) return _w;
  // A mountain under a low moon: its snow cap.
  final edge = 11.5 - (6.2 - (x - 6.8).abs()) * 1.25;
  if (y > edge && y < 11.6) return y < edge + 2.2 && y < 7.6 ? _w : _n;
  if (y >= 11.6) return _g;
  if (_disc(x, y, 10.6, 4.4, 1.5)) return _y;
  return _c;
});

Decal _wave() => Decal.shape(15, 11, (x, y) {
  final crest = 5.2 + 2.6 * math.sin(x * 0.75);
  if (y < crest - 1.4) return 0;
  if (y < crest) return _w;
  if (y < crest + 2.6) return _c;
  return _b;
}).edged(_n);

Decal _cone() => Decal.shape(10, 14, (x, y) {
  if (_disc(x, y, 5, 1.1, 1.2)) return _r;
  if (_disc(x, y, 5, 4.6, 3.7)) {
    return _disc(x, y, 3.6, 3.4, 0.8) ? _w : _p;
  }
  // The cone: a waffle point.
  if (y < 6.2) return 0;
  if ((x - 5).abs() > 4.0 * (1 - (y - 6.2) / 7.8)) return 0;
  final i = x.floor(), j = y.floor();
  return (i + j) % 3 == 0 || (i - j) % 3 == 0 ? _o : _y;
}).edged(_k);

Decal _lolly() => Decal.shape(8, 14, (x, y) {
  // The stick.
  if (y >= 9.5) return (x - 4).abs() < 1.05 && y < 13.6 ? _y : 0;
  // The ice: round-topped, three flavours, a bite out of a corner.
  final ice = ((x - 4).abs() < 3.4 && y > 3.4) || _disc(x, y, 4, 3.5, 3.4);
  if (!ice || _disc(x, y, 7.8, 1.0, 2.1)) return 0;
  return y < 3.6 ? _r : (y < 6.6 ? _w : _c);
}).edged(_k);

Decal _cherries() => Decal.shape(13, 13, (x, y) {
  for (final (cx, cy) in const [(3.4, 9.3), (9.5, 8.7)]) {
    if (_disc(x, y, cx, cy, 3.0)) {
      return _disc(x, y, cx - 1, cy - 1.1, 0.8) ? _w : _r;
    }
  }
  // The stems, meeting under a leaf.
  if (_disc(x, y, 9.4, 2.3, 2.0) && y < 3.3) return _g;
  for (final (ax, ay) in const [(3.4, 6.6), (9.5, 6.0)]) {
    const bx = 6.8, by = 1.6;
    final dx = bx - ax, dy = by - ay;
    final t = (((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)).clamp(
      0.0,
      1.0,
    );
    final qx = ax + dx * t - x, qy = ay + dy * t - y;
    if (qx * qx + qy * qy < 0.42) return _g;
  }
  return 0;
}).edged(_k);

Decal _sunburst() => Decal.shape(14, 14, (x, y) {
  final dx = x - 7, dy = y - 7;
  if (dx * dx + dy * dy > 7 * 7) return 0;
  // The sea, a glint on it under the sun.
  if (y > 10) return (x - 7).abs() < 1.8 && y.floor().isOdd ? _y : _n;
  final sx = x - 7, sy = 10 - y;
  if (sx * sx + sy * sy < 3.1 * 3.1) return _y;
  // Rays: orange on a teal sky.
  final a = math.atan2(sy, sx);
  return (a / (math.pi / 7)).floor().isEven ? _o : _c;
}).edged(_k);

Decal _die() => Decal.shape(11, 11, (x, y) {
  final corner = (x < 1 || x > 10) && (y < 1 || y > 10) || (x < 0) || (y < 0);
  if (corner) return 0;
  for (final (cx, cy) in const [
    (2.5, 2.5),
    (8.5, 2.5),
    (5.5, 5.5),
    (2.5, 8.5),
    (8.5, 8.5),
  ]) {
    if ((x - cx).abs() < 1 && (y - cy).abs() < 1) return _k;
  }
  return _w;
}).edged(_r);

Decal _chevrons() => Decal.shape(17, 9, (x, y) {
  final q = x - (4.5 - (y - 4.5).abs());
  if (q < 0 || q > 12) return 0;
  final band = (q / 2).floor() % 3;
  return band == 0 ? _r : (band == 1 ? _w : _o);
}).edged(_k);

Decal _eight() => Decal.shape(13, 13, (x, y) {
  if (!_disc(x, y, 6.5, 6.5, 6.4)) return 0;
  // A plain ball: a pale spot, a glint.
  if (_disc(x, y, 6.5, 5.6, 3.1)) {
    return _disc(x, y, 6.5, 5.6, 1.4) ? _v : _w;
  }
  if (_disc(x, y, 3.6, 3.2, 0.9)) return _s;
  return _v;
}).edged(_w);

/// The scene stickers: shapes, each with its die-cut edge.
final List<Sticker> sceneStickers = [
  Sticker(
    'bolt',
    'Bolt',
    StickerKind.scene,
    'A yellow lightning bolt',
    () => Decal.rows(const [
      '.....yyyy',
      '....yyyy.',
      '...yyyy..',
      '..yyyy...',
      '.yyyy....',
      'yyyyyyyyy',
      '....yyyy.',
      '...yyyy..',
      '..yyyy...',
      '.yyyy....',
      '.yyy.....',
      'yyy......',
      'yy.......',
    ]).edged(_k),
  ),
  Sticker('star', 'Star', StickerKind.scene, 'A red star', _star),
  Sticker(
    'fireball',
    'Fireball',
    StickerKind.scene,
    'A fireball with its tail',
    () => Decal.rows(const [
      '...oooo.........',
      '.oooooooo..oo...',
      'ooyyyyoooooooo..',
      'oyyyyyyyooooooo.',
      'oyywwyyyyyoooooo',
      'oyyyyyyyooooooo.',
      'ooyyyyoooooooo..',
      '.oooooooo..oo...',
      '...oooo.........',
    ]).edged(_r),
  ),
  Sticker(
    'checkers',
    'Checkers',
    StickerKind.scene,
    'A chequered patch',
    _checkers,
  ),
  Sticker('gear', 'Gear', StickerKind.scene, 'A steel cog', _gear),
  Sticker('flower', 'Daisy', StickerKind.scene, "A '90s daisy", _flower),
  Sticker(
    'cat',
    'Black cat',
    StickerKind.scene,
    'A black cat, yellow eyes',
    () => Decal.rows(const [
      'k.........k',
      'kk.......kk',
      'kkk.....kkk',
      'kkkkkkkkkkk',
      'kkkkkkkkkkk',
      'kyykkkkkyyk',
      'kykkkkkkyky',
      'kkkkkpkkkkk',
      'kkkkkkkkkkk',
      '.kkkkkkkkk.',
      '..kkkkkkk..',
    ]).edged(_w),
  ),
  Sticker('sun', 'Sunny', StickerKind.scene, 'A smiling sun', _sun),
  Sticker('heart', 'Heart', StickerKind.scene, 'A pink heart', _heart),
  Sticker(
    'ghost',
    'Ghost',
    StickerKind.scene,
    'A small friendly ghost',
    () => Decal.rows(const [
      '...wwwww...',
      '..wwwwwww..',
      '.wwwwwwwww.',
      '.wwkwwwkww.',
      'wwwkwwwkwww',
      'wwwwwwwwwww',
      'wwwwwkwwwww',
      'wwwwwwwwwww',
      'wwwwwwwwwww',
      'wwwwwwwwwww',
      'ww.www.www.',
      'w...w...w..',
    ]).edged(_k),
  ),
  Sticker(
    'cherry',
    'Cherries',
    StickerKind.scene,
    'Two cherries on a stalk',
    () => Decal.rows(const [
      '......gg...',
      '.....g.g...',
      '....g..g...',
      '...g...g...',
      '..g....g...',
      '.rrr...rrr.',
      'rrrrr.rrrrr',
      'rwrrr.rwrrr',
      'rrrrr.rrrrr',
      'rrrrr.rrrrr',
      '.rrr...rrr.',
    ]).edged(_w),
  ),
  Sticker('peak', 'Peak', StickerKind.scene, 'A mountain roundel', _peak),
  Sticker('wave', 'Wave', StickerKind.scene, 'A breaking wave', _wave),
  Sticker('die', 'Lucky die', StickerKind.scene, 'A die on its five', _die),
  Sticker(
    'chevrons',
    'Chevrons',
    StickerKind.scene,
    'Speed chevrons',
    _chevrons,
  ),
  Sticker('ball', 'Ball', StickerKind.scene, 'A violet ball', _eight),
  Sticker(
    'cone',
    'Ice cream cone',
    StickerKind.scene,
    'A pink scoop in a waffle cone, a cherry on top',
    _cone,
  ),
  Sticker(
    'lolly',
    'Ice lolly',
    StickerKind.scene,
    'A three-flavour ice lolly with a bite out of it',
    _lolly,
  ),
  Sticker(
    'cherries',
    'Cherries',
    StickerKind.scene,
    'Two cherries on their stems',
    _cherries,
  ),
  Sticker(
    'sunburst',
    'Sunburst',
    StickerKind.scene,
    'A roundel: a sun on the sea, its rays fanning over the sky',
    _sunburst,
  ),
];

/// The parts makers' labels: one of the owner's words and a small mark.
final List<Sticker> makerStickers = [
  Sticker('turbo', 'Best', StickerKind.maker, 'Turbos', () {
    final d = _label('Best', _r, _w, left: 4);
    // A slash.
    for (var i = 0; i < 7; i++) {
      d.set(4 - i ~/ 2, 1 + i, _w);
    }
    return d;
  }),
  Sticker('spring', 'wang', StickerKind.maker, 'Springs', () {
    final d = _label('wang', _y, _k, right: 5);
    // A coil.
    for (var i = 0; i < 7; i++) {
      d.set(d.w - 5 + (i.isEven ? 0 : 2), 1 + i, _k);
      d.set(d.w - 4, 1 + i, i.isEven ? _k : 0);
    }
    for (var i = 0; i < 7; i++) {
      if (d.at(d.w - 4, 1 + i) == 0) d.set(d.w - 4, 1 + i, _y);
    }
    return d;
  }),
  Sticker('brake', 'kill', StickerKind.maker, 'Brakes', () {
    final d = _label('kill', _k, _w, left: 5);
    // A red disc.
    for (var y = 0; y < 9; y++) {
      for (var x = 0; x < 6; x++) {
        if (_disc(x + 0.5, y + 0.5, 3, 4.5, 2.4)) d.set(x, y, _r);
      }
    }
    return d;
  }),
  Sticker('tyre', 'take', StickerKind.maker, 'Tyres', () {
    final d = _label('take', _b, _w, right: 6);
    // Tread chevrons.
    for (var y = 1; y < 8; y++) {
      for (final x0 in [d.w - 6, d.w - 3]) {
        d.set(x0 + (3 - (y - 4).abs()) ~/ 2, y, _y);
      }
    }
    return d;
  }),
  Sticker('oil', 'Bean', StickerKind.maker, 'Oil', () {
    final d = _label('Bean', _w, _g, left: 5);
    // A drop.
    for (final (x, y) in const [
      (2, 1),
      (2, 2),
      (1, 3),
      (2, 3),
      (3, 3),
      (1, 4),
      (2, 4),
      (3, 4),
      (1, 5),
      (2, 5),
      (3, 5),
      (2, 6),
    ]) {
      d.set(x + 1, y, _o);
    }
    d.rect(0, 8, d.w, 1, _g);
    return d;
  }),
  Sticker('audio', 'butt', StickerKind.maker, 'Audio', () {
    final d = _label('butt', _p, _w, right: 5);
    // Sound rings.
    for (var y = 1; y < 8; y++) {
      final dy = (y - 4).abs();
      d.set(d.w - 5 + (dy < 2 ? 1 : 0), y, dy < 3 ? _w : 0x00000000);
      if (dy < 4) d.set(d.w - 3 + (dy < 3 ? 1 : 0), y, _w);
    }
    return d;
  }),
  Sticker('filter', 'yama', StickerKind.maker, 'Filters', () {
    final d = _label('yama', _o, _k, left: 3, right: 3);
    // A filter's pleats at each end.
    for (var y = 1; y < 8; y += 2) {
      d.rect(0, y, 3, 1, _k);
      d.rect(d.w - 3, y, 3, 1, _k);
    }
    return d;
  }),
  Sticker('exhaust', 'Fart', StickerKind.maker, 'Exhausts', () {
    final d = _label('Fart', _v, _y, left: 3, right: 3);
    for (var y = 2; y < 7; y++) {
      d.set(1, y, _y);
      d.set(d.w - 2, y, _y);
    }
    return d;
  }),
];

/// The makers' labels along a car's side, by id: three labels a row
/// (two on the door's foot, the third, the shortest, on the rear
/// quarter's).
const makerRows = <String, (String label, List<String> makers)>{
  'rowTurbo': ('Best, kill, take', ['turbo', 'brake', 'tyre']),
  'rowStreet': ('wang, butt, Fart', ['spring', 'audio', 'exhaust']),
  'rowTrack': ('Bean, Best, yama', ['oil', 'turbo', 'filter']),
  'rowLoud': ('Fart, kill, butt', ['exhaust', 'brake', 'audio']),
};

/// The maker's label called [id].
Decal makerArt(String id) => makerStickers.firstWhere((s) => s.id == id).art;

/// The labels stacked for a rear quarter, by id: two labels each.
const makerStacks = <String, (String label, List<String> makers)>{
  'stackTurbo': ('Best over take', ['turbo', 'tyre']),
  'stackStreet': ('wang over butt', ['spring', 'audio']),
  'stackTrack': ('Bean over yama', ['oil', 'filter']),
};

/// Makers' labels one over the other, centred.
Decal makerStack(List<String> ids) {
  final arts = [for (final id in ids) makerArt(id)];
  final w = arts.fold(0, (a, d) => math.max(a, d.w));
  final stack = Decal(w, 9 * arts.length);
  for (final (i, a) in arts.indexed) {
    stack.stamp(a, (w - a.w) ~/ 2, i * 9);
  }
  return stack;
}

/// A small crescent moon, seven texels tall.
void _moon(Decal d, int x0, int y0, int color) {
  for (var y = 0; y < 7; y++) {
    for (var x = 0; x < 6; x++) {
      if (_disc(x + 0.5, y + 0.5, 3.4, 3.5, 3.3) &&
          !_disc(x + 0.5, y + 0.5, 5.0, 3.0, 2.9)) {
        d.set(x0 + x, y0 + y, color);
      }
    }
  }
}

/// The bear's head of the tuner's sticker: its ears and head, eight
/// texels wide and seven tall, its eyes cut out.
void _bear(Decal d, int x0, int y0, int ink, int eyes) {
  for (var y = 0; y < 7; y++) {
    for (var x = 0; x < 8; x++) {
      final head = _disc(x + 0.5, y + 0.5, 4, 4.2, 2.9);
      final ear =
          _disc(x + 0.5, y + 0.5, 1.6, 1.5, 1.4) ||
          _disc(x + 0.5, y + 0.5, 6.4, 1.5, 1.4);
      if (head || ear) d.set(x0 + x, y0 + y, ink);
    }
  }
  d.set(x0 + 3, y0 + 4, eyes);
  d.set(x0 + 5, y0 + 4, eyes);
}

/// The shops' and clubs' stickers for the back window (at most 32 x 16
/// texels): one of the owner's words on a strip.
final List<Sticker> rearStickers = [
  Sticker('stripYellow', 'よかった', StickerKind.club, 'Yellow on black', () {
    final d = Decal(32, 12)..rect(0, 0, 32, 12, _k);
    typeOn(d, 'よかった', (32 - typedWidth('よかった')) ~/ 2, 2, _y);
    d.rect(2, 10, 28, 1, _r);
    return d;
  }),
  Sticker('shopGreen', 'ding', StickerKind.shop, 'A shop: white on green', () {
    // The word on the green, between two white bars.
    final d = Decal(32, 13)..rect(0, 0, 32, 13, _g);
    typeOn(d, 'ding', 2, 2, _w);
    // A small cog.
    for (var y = 0; y < 7; y++) {
      for (var x = 0; x < 7; x++) {
        final dx = x - 3, dy = y - 3;
        final r2 = dx * dx + dy * dy;
        final tooth = (dx == 0 || dy == 0) && r2 == 9;
        if ((r2 <= 5 && r2 > 0) || tooth) d.set(23 + x, 3 + y, _y);
      }
    }
    d.rect(0, 0, 32, 1, _w);
    d.rect(0, 12, 32, 1, _w);
    return d;
  }),
  Sticker('moonNavy', 'Okay', StickerKind.club, 'A night club: a moon', () {
    final d = Decal(32, 13)..rect(0, 0, 32, 13, _n);
    _moon(d, 2, 3, _y);
    typeOn(d, 'Okay', 10, 2, _w);
    return d;
  }),
  Sticker('starRed', 'bong', StickerKind.club, 'A star and a word', () {
    final d = Decal(30, 13)..rect(0, 0, 30, 13, _r);
    typeOn(d, 'bong', 2, 2, _w);
    // A small star.
    for (final (x, y) in const [
      (3, 0),
      (3, 1),
      (0, 2),
      (1, 2),
      (2, 2),
      (3, 2),
      (4, 2),
      (5, 2),
      (6, 2),
      (1, 3),
      (2, 3),
      (3, 3),
      (4, 3),
      (5, 3),
      (2, 4),
      (3, 4),
      (4, 4),
      (1, 5),
      (2, 5),
      (4, 5),
      (5, 5),
      (1, 6),
      (5, 6),
    ]) {
      d.set(21 + x, 3 + y, _y);
    }
    return d;
  }),
  Sticker(
    'bearYellow',
    'ウエスト',
    StickerKind.shop,
    'A tuner: black on yellow',
    () {
      // The bear over the word.
      final d = Decal(32, 16)..rect(0, 0, 32, 16, _y);
      _bear(d, 12, 0, _k, _y);
      typeOn(d, 'ウエスト', (32 - typedWidth('ウエスト')) ~/ 2, 8, _k);
      return d;
    },
  ),
];

/// Ids of stickers and banners as they were first saved (they were
/// made-up words), by slot: a saved car that names one gets the same
/// design under its id of today.
const renamedStickers = <String, Map<String, String>>{
  'stickerRear': {
    'hiRev': 'stripYellow',
    'toki': 'shopGreen',
    'yoru': 'moonNavy',
    'kei': 'starRed',
    'kuma': 'bearYellow',
  },
  'banner': {
    'tokiAuto': 'shopGreen',
    'kumaTune': 'bearYellow',
    'yoruClub': 'moonNavy',
  },
};

/// The windscreen banners (64 x 10 texels): 'plain' (a dark sun strip),
/// 'text' (the car's own words, typed by whoever makes it) and the
/// shops' and clubs', each with its sticker's word.
const bannerIds = ['plain', 'text', 'shopGreen', 'bearYellow', 'moonNavy'];

const bannerLabels = {
  'plain': ('Plain strip', 'A dark sun strip'),
  'text': ('Your words', 'White on a dark strip: type them'),
  'shopGreen': ('ding', 'A shop: white on green'),
  'bearYellow': ('ウエスト', 'A tuner: black on yellow'),
  'moonNavy': ('Okay', 'A night club: yellow on navy'),
};

/// The banner's size in texels.
const bannerW = 64, bannerH = 10;

/// The banner [id], with [text] where it shows the car's own words.
Decal bannerArt(String id, String text) {
  final d = Decal(bannerW, bannerH);
  // (A word with a tail sits a row higher, so the tail stays on.)
  void centred(String t, int ink) => typeOn(
    d,
    t,
    (bannerW - typedWidth(t)) ~/ 2,
    typedRows(t).$2 > 6 ? 0 : 1,
    ink,
  );
  switch (id) {
    case 'text':
      d.rect(0, 0, bannerW, bannerH, _k);
      centred(text, _w);
    case 'shopGreen':
      d.rect(0, 0, bannerW, bannerH, _g);
      centred('ding', _w);
      d.rect(0, 9, 22, 1, _w);
      d.rect(bannerW - 22, 9, 22, 1, _w);
    case 'bearYellow':
      d.rect(0, 0, bannerW, bannerH, _y);
      centred('ウエスト', _k);
      _bear(d, 3, 1, _k, _y);
      _bear(d, bannerW - 11, 1, _k, _y);
      d.rect(0, 9, bannerW, 1, _k);
    case 'moonNavy':
      d.rect(0, 0, bannerW, bannerH, _n);
      centred('Okay', _y);
      _moon(d, 2, 1, _y);
      _moon(d, bannerW - 8, 1, _y);
    default:
      d.rect(0, 0, bannerW, bannerH, _k);
      d.rect(0, 9, bannerW, 1, _d);
  }
  return d;
}

/// The scene stickers small enough for a side window's tile.
List<Sticker> get windowStickers => [
  for (final s in sceneStickers)
    if (s.art.w <= 16 && s.art.h <= 16) s,
];

/// The sticker called [id] among [from] (null: none).
Sticker? stickerIn(List<Sticker> from, String id) {
  for (final s in from) {
    if (s.id == id) return s;
  }
  return null;
}
