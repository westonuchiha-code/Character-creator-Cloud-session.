/// The office objects' pictures ([officeTextures], spread into
/// roomTextures): grey ones the part's colour tints, over the grain of
/// the owner's photo tiles (a cubicle panel's woven cloth, a reception
/// desk's reeded front, an appliance's moulded shell), and colour ones that keep their own colours (a
/// whiteboard clean and with three drawings, a copier's control panel
/// ready and out of paper).
///
/// Our own pixel pictures only: no make, no logo. Words are real ones,
/// hand-lettered in font_kit's Small font (each letter a little off the
/// line, as a marker writes).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';

import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

// ------------------------------------------------------------ painters

/// Lightness against the base (-1 darkest .. 1 lightest): grey pictures.
class _Paint {
  _Paint(this.w, this.h) : l = Float32List(w * h);
  final int w, h;
  final Float32List l;

  void add(int x, int y, double v) => l[(y % h) * w + x % w] += v;

  void grain(String photo, double k) {
    final p = roomPhotos[photo];
    if (p == null) return;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        add(x, y, p.at(x, y) * k);
      }
    }
  }
}

/// A colour picture: each texel's colour and a lightness on top.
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

  /// A marker line: wobbling a little off true ([seed] picks how).
  void stroke(
    double x0,
    double y0,
    double x1,
    double y1,
    int col, {
    int seed = 0,
    double wob = 0.45,
  }) {
    final len = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
    final n = (len * 2).ceil() + 1;
    final nx = len == 0 ? 0.0 : -(y1 - y0) / len;
    final ny = len == 0 ? 0.0 : (x1 - x0) / len;
    final ph = (seed % 7) * 0.9;
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      final o = wob * math.sin(t * math.pi * 2.3 + ph) * math.sin(t * math.pi);
      set(
        (x0 + (x1 - x0) * t + nx * o).round(),
        (y0 + (y1 - y0) * t + ny * o).round(),
        col,
      );
    }
  }

  /// A hand-drawn box (its corners overshoot a texel now and then).
  void box(int x0, int y0, int x1, int y1, int col, {int seed = 0}) {
    stroke(x0 - 0.0, y0 + 0.0, x1 + 1.0, y0 + 0.0, col, seed: seed);
    stroke(x1 + 0.0, y0 - 0.0, x1 + 0.0, y1 + 0.0, col, seed: seed + 1);
    stroke(x1 + 0.0, y1 + 0.0, x0 + 0.0, y1 + 0.0, col, seed: seed + 2);
    stroke(x0 + 0.0, y1 + 1.0, x0 + 0.0, y0 + 0.0, col, seed: seed + 3);
  }

  /// An arrow from (x0, y0) to (x1, y1), its head two short strokes.
  void arrow(
    double x0,
    double y0,
    double x1,
    double y1,
    int col, {
    int seed = 0,
  }) {
    stroke(x0, y0, x1, y1, col, seed: seed, wob: 0.3);
    final a = math.atan2(y1 - y0, x1 - x0);
    for (final s in [-1.0, 1.0]) {
      final b = a + math.pi + s * 0.6;
      p(x1, y1, x1 + 3 * math.cos(b), y1 + 3 * math.sin(b), col);
    }
  }

  void p(double x0, double y0, double x1, double y1, int col) =>
      stroke(x0, y0, x1, y1, col, wob: 0);

  /// An ellipse of marker round ([cx], [cy]).
  void ring(double cx, double cy, double rx, double ry, int col) {
    final n = ((rx + ry) * 4).ceil();
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * i / n;
      // (Where the pen started and stopped, the ends cross a little.)
      final r = 1 + 0.04 * math.sin(a * 3);
      set(
        (cx + rx * r * math.cos(a)).round(),
        (cy + ry * r * math.sin(a)).round(),
        col,
      );
    }
  }

  /// [text] hand-lettered from ([x], [y]) (its top left): each letter a
  /// texel up or down now and then.
  void write(
    String text,
    int x,
    int y,
    int col, {
    int seed = 0,
    bool even = false,
  }) {
    var cx = x;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == ' ') {
        cx += 3;
        continue;
      }
      final (ink, iw, ih) = _inked(ch);
      final dy = !even && _hash(i, seed, 41) % 5 == 0 ? -1 : 0;
      for (var j = 0; j < ih; j++) {
        for (var k = 0; k < iw; k++) {
          if (ink[j * iw + k]) set(cx + k, y + j + dy, col);
        }
      }
      cx += iw + 1;
    }
  }

  /// [text] in even print, its middle at ([x], [y]).
  void print(String text, int x, int y, int col) {
    final (ink, iw, ih) = _inked(text);
    final ox = x - iw ~/ 2, oy = y - ih ~/ 2;
    for (var j = 0; j < ih; j++) {
      for (var i = 0; i < iw; i++) {
        if (ink[j * iw + i]) set(ox + i, oy + j, col);
      }
    }
  }

  Uint32List finish(String photo, double k) {
    final p = roomPhotos[photo];
    return Uint32List.fromList([
      for (var y = 0; y < h; y++)
        for (var x = 0; x < w; x++)
          () {
            final i = y * w + x;
            final g = p == null ? 0.0 : p.at(x, y) * k;
            final v = ((l[i] + g) / _step).round() * _step;
            return to15(_lit(c[i], v.clamp(-1.0, 1.0)));
          }(),
    ]);
  }
}

/// [text]'s width in Small font letters ([_Pic.write]'s spacing).
int _textW(String text) {
  var w = 0;
  for (var i = 0; i < text.length; i++) {
    w += text[i] == ' ' ? 3 : _inked(text[i]).$2 + 1;
  }
  return w - 1;
}

final _small = buildSmallFont();
final _inks = <String, (List<bool>, int, int)>{};

(List<bool>, int, int) _inked(String text) => _inks[text] ??= () {
  final buf = PixelBuffer(200, 24);
  _small.draw(buf, text, 2, 2, style: const PixelTextStyle(color: 0xFF000000));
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

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

RoomTexture _g(String id, int w, int h, void Function(_Paint p) paint) =>
    RoomTexture.made(id, w, h, () {
      final p = _Paint(w, h);
      paint(p);
      const base = 0xFFC8C8C8;
      return Uint32List.fromList([
        for (var y = 0; y < h; y++)
          for (var x = 0; x < w; x++)
            () {
              final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * .6;
              final q = ((p.l[y * w + x] + d) / _step).round() * _step;
              return to15(_lit(base, q.clamp(-1.0, 1.0)));
            }(),
      ]);
    });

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

/// A cubicle panel's cloth: the brushed jersey's grain under a coarse
/// basket weave (pairs of threads over and under), heathered with a
/// lighter and a darker fleck, and a slub thread now and then.
void _panelCloth(_Paint p) {
  p.grain('jersey_brushed_brown', 0.12);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final over = ((x >> 1) + (y >> 1)).isEven;
      p.add(x, y, over ? 0.05 : -0.06);
      final h = _hash(x, y, 31) % 23;
      if (h == 0) p.add(x, y, 0.16);
      if (h == 1) p.add(x, y, -0.16);
    }
    if (_hash(3, y, 19) % 9 == 0) {
      for (var x = 0; x < p.w; x++) {
        if (_hash(x ~/ 5, y, 4) % 3 == 0) p.add(x, y, 0.09);
      }
    }
  }
}

/// A reeded front (upright flutes 4 texels apart: a lit crown, a soft
/// side and a dark groove) over the board's wood grain.
void _reeded(_Paint p) {
  p.grain('board', 0.1);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, const [-0.38, 0.04, 0.16, 0.06][x % 4]);
    }
  }
}

/// Moulded or sprayed plastic (an appliance's shell, a lacquered base):
/// the plastic tile's grain, much softer.
void _shell(_Paint p) => p.grain('plastic', 0.09);

// ------------------------------------------------------ the whiteboards

const _board = 0xFFECEFEC;
const _black = 0xFF2A2A34, _blue = 0xFF2A48B8, _red = 0xFFC42E38;
const _green = 0xFF22864A;

/// What every board shows under its drawing: old marker not quite wiped
/// (faint grey strokes), the eraser's swipes, a darker smudge low down
/// where hands lean, and a glint high on the left.
void _ghosts(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      // (The eraser's swipes: soft bands across.)
      final band = math.sin((y + 0.3 * x) * 0.55 + _hash(x ~/ 9, 0, 2) % 3);
      if (band > 0.8) p.shade(x, y, -0.05);
      if (y > p.h * 0.75 && _hash(x, y, 5) % 5 == 0) p.shade(x, y, -0.05);
      final g = (x - y * 0.8) / p.w;
      if (g > 0.05 && g < 0.12 && y < p.h * 0.6) p.shade(x, y, 0.12);
    }
  }
  // (Ghosts of old writing: a few broken grey lines.)
  for (var i = 0; i < 5; i++) {
    final h = _hash(i, 7, 13);
    final x = 4 + h % (p.w - 24), y = 4 + (h >> 8) % (p.h - 8);
    for (var k = 0; k < 14 + h % 6; k++) {
      if (_hash(k, i, 3) % 3 != 0) {
        p.shade(x + k, y + ((k ~/ 4).isEven ? 0 : 1), -0.08);
      }
    }
  }
}

/// A clean board: only the ghosts, and a small star doodled in a
/// corner.
void _wbClean(_Pic p) {
  _ghosts(p);
  final cx = p.w - 6.0, cy = 5.0;
  for (var i = 0; i < 5; i++) {
    final a = -math.pi / 2 + i * 4 * math.pi / 5;
    final b = -math.pi / 2 + (i + 1) * 4 * math.pi / 5;
    p.stroke(
      cx + 3 * math.cos(a),
      cy + 3 * math.sin(a),
      cx + 3 * math.cos(b),
      cy + 3 * math.sin(b),
      0xFF8A8C98,
      wob: 0,
    );
  }
}

/// A flow chart: START in a box, down to a question, YES across to DONE,
/// NO round to FIX and from there back up to the start; a smiley in the
/// corner (72 × 48).
void _wbFlow(_Pic p) {
  _ghosts(p);
  // START.
  p.box(3, 2, 31, 12, _blue, seed: 1);
  p.write('START', 6, 4, _blue, seed: 1);
  p.arrow(17, 13, 17, 17.5, _black, seed: 2);
  // The question: a diamond.
  const cx = 17.0, cy = 26.0, rx = 15.0, ry = 8.0;
  p.stroke(cx, cy - ry, cx + rx, cy, _black, seed: 3);
  p.stroke(cx + rx, cy, cx, cy + ry, _black, seed: 4);
  p.stroke(cx, cy + ry, cx - rx, cy, _black, seed: 5);
  p.stroke(cx - rx, cy, cx, cy - ry, _black, seed: 6);
  p.write('OK?', 11, 23, _black, seed: 2);
  // YES: across to DONE.
  p.arrow(33, 26, 41.5, 26, _green, seed: 7);
  p.write('YES', 28, 16, _green, seed: 3);
  p.box(43, 20, 68, 32, _green, seed: 8);
  p.write('DONE', 46, 23, _green, seed: 4);
  // NO: down and across to FIX, and the loop back up to START.
  p.stroke(17, 35, 17, 42, _red, seed: 9);
  p.arrow(17, 42, 32.5, 42, _red, seed: 9);
  p.write('NO', 20, 34, _red, seed: 5);
  p.box(34, 37, 54, 46, _red, seed: 10);
  p.write('FIX', 39, 39, _red, seed: 6);
  p.stroke(55, 42, 70, 42, _red, wob: 0);
  p.stroke(70, 42, 70, 7, _red, seed: 11);
  p.arrow(70, 7, 32.5, 7, _red, seed: 12);
  // A smiley.
  p.ring(7.5, 41, 3.5, 3.5, _black);
  p.set(6, 40, _black);
  p.set(9, 40, _black);
  p.stroke(6, 42.5, 9, 42.5, _black, wob: 0);
}

/// A bar chart: axes, four hatched bars that climb, a red trend arrow
/// over them, Q1-Q4 under them and the chart's title (72 × 48).
void _wbBars(_Pic p) {
  _ghosts(p);
  p.write('SALES', 24, 1, _black, seed: 7);
  p.stroke(24, 9.5, 48, 9.5, _black, wob: 0.3, seed: 3);
  const x0 = 6.0, y0 = 37.0;
  p.stroke(x0, 9, x0, y0, _black, seed: 1);
  p.stroke(x0, y0, 64, y0, _black, seed: 2);
  for (var t = 0; t < 3; t++) {
    p.stroke(x0 - 2, y0 - 8.0 * (t + 1), x0, y0 - 8.0 * (t + 1), _black);
  }
  const heights = [9, 14, 12, 23];
  const cols = [_blue, _blue, _blue, _green];
  for (var i = 0; i < 4; i++) {
    final bx = 11 + i * 12, top = y0.toInt() - heights[i];
    p.box(bx, top, bx + 8, y0.toInt() - 1, cols[i], seed: 20 + i);
    // (Hatched, as a marker fills a bar.)
    for (var d = 0; d < heights[i] + 8; d += 3) {
      for (var k = 1; k < 8; k++) {
        final y = top + d - k;
        if (y > top && y < y0 - 1) p.set(bx + k, y, cols[i]);
      }
    }
    p.write('Q${i + 1}', bx, 39, _black, seed: 9 + i);
  }
  p.arrow(12, 25, 57, 10, _red, seed: 4);
  p.write('UP!', 60, 12, _red, seed: 8);
}

/// A brainstorm: IDEAS in a cloud in the middle, spokes out to the words
/// round it, LUNCH underlined twice and starred (72 × 48).
void _wbIdeas(_Pic p) {
  _ghosts(p);
  const cx = 36.0, cy = 24.0, rx = 17.0, ry = 7.0;
  // The cloud: fourteen bumps round an ellipse, each an arc outward.
  for (var i = 0; i < 14; i++) {
    final a = 2 * math.pi * i / 14;
    final bx = cx + rx * math.cos(a), by = cy + ry * math.sin(a);
    final out = math.atan2(math.sin(a) / ry, math.cos(a) / rx);
    for (var k = -5; k <= 5; k++) {
      final t = out + k * 0.3;
      p.set(
        (bx + 3.2 * math.cos(t)).round(),
        (by + 2.2 * math.sin(t)).round(),
        _blue,
      );
    }
  }
  p.write('IDEAS', cx.toInt() - _textW('IDEAS') ~/ 2, 21, _blue, seed: 3);
  for (final (word, wx, wy, col, x0, y0, x1, y1) in const [
    ('TEAM', 3, 3, _green, 22.0, 15.0, 14.0, 11.0),
    ('PLAN', 48, 3, _black, 50.0, 15.0, 57.0, 11.0),
    ('COST', 3, 38, _red, 23.0, 32.0, 19.0, 36.0),
    ('LUNCH', 42, 38, _red, 46.0, 33.0, 52.0, 37.0),
  ]) {
    p.write(word, wx, wy, col, seed: wx + wy);
    p.stroke(x0, y0, x1, y1, col, seed: wx);
  }
  p.stroke(41, 46, 70, 46, _red, seed: 13);
  p.stroke(43, 47, 69, 47, _red, seed: 14, wob: 0.3);
  for (final (sx, sy) in const [(37, 38), (35, 44)]) {
    p.stroke(sx - 2.0, sy + 0.0, sx + 2.0, sy + 0.0, _red, wob: 0);
    p.stroke(sx + 0.0, sy - 2.0, sx + 0.0, sy + 2.0, _red, wob: 0);
    p.set(sx - 1, sy - 1, _red);
    p.set(sx + 1, sy + 1, _red);
  }
}

// ------------------------------------------------------- copier panel

/// A copier's control panel (60 × 28, laid once over it): a grey-green
/// LCD ([ready]: READY and the copy count; else ADD PAPER), the mode keys
/// with their lamps, the warning lamp (lit when it needs paper), the
/// stop key and the big start key.
void _copierPanel(_Pic p, {required bool ready}) {
  const lcd = 0xFF9CAE88, lcdInk = 0xFF26301E, key = 0xFFD8D8D2;
  const keyDark = 0xFF8A8C88, lamp = 0xFF5A5E58;
  p.rect(2, 2, 57, 13, 0xFF4A4E48);
  p.rect(3, 3, 56, 12, lcd);
  if (ready) {
    p.write('READY', 6, 5, lcdInk, even: true);
    p.write('1', 50, 5, lcdInk, even: true);
  } else {
    p.write('ADD PAPER', 6, 5, lcdInk, even: true);
  }
  // (The LCD's top lit a little, its glass.)
  for (var x = 3; x <= 56; x++) {
    p.shade(x, 3, 0.12);
  }
  // Four mode keys with a lamp over each.
  for (var i = 0; i < 4; i++) {
    final x = 3 + i * 8;
    p.rect(x, 19, x + 5, 22, key);
    p.rect(x, 23, x + 5, 23, keyDark);
    p.rect(x + 2, 16, x + 3, 16, i == 0 ? 0xFF4AE060 : lamp);
  }
  // The warning lamp, amber when it needs paper.
  p.rect(36, 19, 38, 21, ready ? lamp : 0xFFF0A020);
  // Stop (red) and start (green, big).
  p.rect(41, 18, 44, 22, 0xFFC83A30);
  p.rect(41, 23, 44, 23, 0xFF8A2620);
  p.rect(47, 17, 57, 23, 0xFF3AA858);
  p.rect(47, 24, 57, 24, 0xFF22703A);
  p.rect(48, 17, 56, 17, 0xFF6AD088);
}

// --------------------------------------------------------------- textures

/// The office objects' pictures, by id.
final officeTextures = <String, RoomTexture>{
  for (final t in [
    _g('of_panelCloth', 32, 32, _panelCloth),
    _g('of_reeded', 32, 32, _reeded),
    _g('of_shell', 16, 16, _shell),
    _c('of_wbClean', 72, 48, _board, _wbClean, photo: 'enamel', k: 0.03),
    _c('of_wbFlow', 72, 48, _board, _wbFlow, photo: 'enamel', k: 0.03),
    _c('of_wbBars', 72, 48, _board, _wbBars, photo: 'enamel', k: 0.03),
    _c('of_wbIdeas', 72, 48, _board, _wbIdeas, photo: 'enamel', k: 0.03),
    _c(
      'of_copierPanel',
      60,
      28,
      0xFFB4B6AE,
      (p) => _copierPanel(p, ready: true),
      k: 0.03,
    ),
    _c(
      'of_copierPanelOut',
      60,
      28,
      0xFFB4B6AE,
      (p) => _copierPanel(p, ready: false),
      k: 0.03,
    ),
  ])
    t.id: t,
};
