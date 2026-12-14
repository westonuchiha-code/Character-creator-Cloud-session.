/// The home objects' pictures ([homeTextures], spread into roomTextures):
/// grey ones the part's colour tints, over the grain of the owner's photo
/// tiles (wood veneer, open-grain ash, speckled laminate, curtain cloth
/// plain and with a tonal print, a radiator's channels, a bath panel's
/// moulding, vent slots), and colour ones that keep their own colours (a
/// wall clock's two faces, mirror glass, a microwave's door window and
/// control panel, idle and cooking).
///
/// Our own pixel pictures only: no make, no logo. Numbers are typed
/// plainly in font_kit's Small font.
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
  void put(int x, int y, double v) {
    if (x >= 0 && y >= 0 && x < w && y < h) l[y * w + x] = v;
  }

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

  void disc(double cx, double cy, double r, int col) {
    for (var y = (cy - r - 1).floor(); y <= (cy + r + 1).ceil(); y++) {
      for (var x = (cx - r - 1).floor(); x <= (cx + r + 1).ceil(); x++) {
        final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
        if (d <= r) set(x, y, col);
      }
    }
  }

  /// A line [t] texels thick.
  void line(double x0, double y0, double x1, double y1, int col, [int t = 1]) {
    final n = math.max((x1 - x0).abs(), (y1 - y0).abs()).ceil() * 2 + 1;
    for (var i = 0; i <= n; i++) {
      final x = (x0 + (x1 - x0) * i / n).round();
      final y = (y0 + (y1 - y0) * i / n).round();
      for (var j = 0; j < t; j++) {
        for (var k = 0; k < t; k++) {
          set(x + j - t ~/ 2, y + k - t ~/ 2, col);
        }
      }
    }
  }

  /// [text]'s ink, its middle at ([x], [y]).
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

/// Wood veneer (rows along u): the board tile's grain, long wandering
/// grain lines, a cathedral figure on one board and a pin knot.
void _wood(_Paint p) {
  p.grain('board', 0.1);
  const f = 2 * math.pi / 64;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      // (The cathedral: grain lines bent into an arch on the left half.)
      final arch = x < 32 ? 3.5 * math.sin(x * math.pi / 32) : 0.0;
      final w = math.sin(
        (y + arch) * f * 7 +
            0.9 * math.sin(x * f * 2 + y * f) +
            (_hash(x ~/ 7, y, 3) % 3 - 1) * 0.1,
      );
      if (w > 0.86) {
        p.add(x, y, -0.2);
      } else if (w > 0.62) {
        p.add(x, y, -0.08);
      } else if (w < -0.9) {
        p.add(x, y, 0.06);
      }
    }
  }
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final dx = (x - 50) / 3.0, dy = (y - 41) / 1.6;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < 1) p.add(x, y, -0.3);
      if ((d - 1.7).abs() < 0.3) p.add(x, y, -0.1);
    }
  }
}

/// Open-grain ash (the '90s black ash): hard straight streaks, a few
/// broken, over the board grain.
void _ash(_Paint p) {
  p.grain('board', 0.08);
  for (var y = 0; y < p.h; y++) {
    final row = _hash(0, y, 11) % 9;
    for (var x = 0; x < p.w; x++) {
      if (row < 2 && _hash(x ~/ 5, y, 7) % 4 != 0) p.add(x, y, -0.22);
      if (row == 4) p.add(x, y, 0.07);
      if (_hash(x, y, 13) % 41 == 0) p.add(x, y, -0.18);
    }
  }
}

/// Speckled laminate: the plastic grain and three sizes of fleck.
void _laminate(_Paint p) {
  p.grain('plastic', 0.06);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final h = _hash(x, y, 21) % 71;
      if (h == 0) p.add(x, y, -0.45);
      if (h == 1 || h == 2) p.add(x, y, -0.22);
      if (h == 3) p.add(x, y, 0.2);
    }
  }
  for (var i = 0; i < 2; i++) {
    final h = _hash(i, 3, 5);
    final x = h % p.w, y = (h >> 8) % p.h;
    p.add(x, y, -0.5);
    p.add(x + 1, y, -0.5);
    p.add(x, y + 1, -0.35);
  }
}

/// Curtain cloth: the taffeta grain, a fine weave, and a slub thread now
/// and then.
void _cloth(_Paint p) {
  p.grain('taffeta_smooth', 0.18);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, (x + y).isEven ? 0.04 : -0.04);
    }
    if (_hash(1, y, 17) % 7 == 0) {
      for (var x = 0; x < p.w; x++) {
        if (_hash(x ~/ 4, y, 2) % 3 == 0) p.add(x, y, 0.1);
      }
    }
  }
}

/// The same cloth with a tonal print: a scatter of squiggles and open
/// diamonds, a shade darker (the colourway still sets its colour).
void _clothPrint(_Paint p) {
  _cloth(p);
  void dot(int x, int y, double v) => p.add(x, y, v);
  for (final (cx, cy, kind) in const [
    (9, 6, 0),
    (24, 13, 1),
    (8, 24, 1),
    (25, 28, 0),
  ]) {
    if (kind == 0) {
      // A squiggle: a sine run.
      for (var i = -8; i <= 8; i++) {
        final y = cy + (2.5 * math.sin(i * 0.8)).round();
        dot(cx + i, y, -0.3);
        dot(cx + i, y + 1, -0.15);
      }
    } else {
      // An open diamond.
      for (var i = 0; i <= 5; i++) {
        for (final (dx, dy) in [
          (i, i - 5),
          (5 - i, i),
          (-i, 5 - i),
          (i - 5, -i),
        ]) {
          dot(cx + dx, cy + dy, -0.32);
        }
      }
    }
  }
  // (Little dots between.)
  for (var i = 0; i < 5; i++) {
    final h = _hash(i, 8, 9);
    dot(h % p.w, (h >> 8) % p.h, -0.28);
  }
}

/// A panel radiator's pressed channels (columns): a shadowed groove and
/// a lit crown each 8 texels, over the enamel grain.
void _ribs(_Paint p) {
  p.grain('enamel', 0.08);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final m = x % 4;
      p.add(x, y, switch (m) {
        0 => -0.45,
        2 => 0.14,
        _ => 0.0,
      });
    }
  }
}

/// Vent slots across (a convector top, a microwave's vents).
void _slots(_Paint p) {
  p.grain('enamel', 0.1);
  for (var y = 1; y < p.h; y += 3) {
    for (var x = 0; x < p.w; x++) {
      p.add(x, y, -0.75);
      p.add(x, y + 1, 0.08);
    }
  }
}

/// A bath panel's moulding (laid once over it): a raised border and two
/// fielded panels, lit along their tops, shadowed underneath.
void _bathPanel(_Paint p) {
  p.grain('acrylic', 0.08);
  void frame(int x0, int y0, int x1, int y1) {
    for (var x = x0; x <= x1; x++) {
      p.put(x, y0, 0.3);
      p.put(x, y1, -0.35);
    }
    for (var y = y0; y <= y1; y++) {
      p.put(x0, y, 0.2);
      p.put(x1, y, -0.25);
    }
  }

  frame(2, 2, p.w - 3, p.h - 3);
  final mid = p.w ~/ 2;
  frame(6, 6, mid - 3, p.h - 7);
  frame(mid + 2, 6, p.w - 7, p.h - 7);
}

// ------------------------------------------------------- colour pictures

/// A wall clock's face (64 × 64, laid once over the dial): a cream dial,
/// minute ticks, the hours in numbers or bars ([numbers]), hands at ten
/// past ten and a red second hand.
void _clockFace(_Pic p, {required bool numbers}) {
  const ink = 0xFF26242C, red = 0xFFD8302A;
  final c = (p.w - 1) / 2;
  for (var i = 0; i < 60; i++) {
    final a = i * math.pi / 30;
    final big = i % 5 == 0;
    final r0 = big && !numbers ? c - 9 : c - (big ? 5 : 3);
    for (var r = r0; r <= c - 2; r += 0.5) {
      p.set((c + r * math.sin(a)).round(), (c - r * math.cos(a)).round(), ink);
    }
  }
  if (numbers) {
    for (var h = 1; h <= 12; h++) {
      final a = h * math.pi / 6, r = c - 11;
      p.print(
        '$h',
        (c + r * math.sin(a)).round(),
        (c - r * math.cos(a)).round(),
        ink,
      );
    }
  } else {
    // (The bars thicker at 12, 3, 6 and 9.)
    for (var h = 0; h < 12; h += 3) {
      final a = h * math.pi / 6;
      for (final s in [-1.0, 1.0]) {
        final ox = s * math.cos(a), oy = s * math.sin(a);
        p.line(
          c + (c - 9) * math.sin(a) + ox,
          c - (c - 9) * math.cos(a) + oy,
          c + (c - 3) * math.sin(a) + ox,
          c - (c - 3) * math.cos(a) + oy,
          ink,
        );
      }
    }
  }
  void hand(double turns, double len, int col, int t) {
    final a = turns * 2 * math.pi;
    p.line(
      c - 3 * math.sin(a),
      c + 3 * math.cos(a),
      c + len * math.sin(a),
      c - len * math.cos(a),
      col,
      t,
    );
  }

  hand((10 + 10 / 60) / 12, c * 0.5, ink, 2);
  hand(10 / 60, c * 0.78, ink, 2);
  hand(38 / 60, c * 0.84, red, 1);
  p.disc(c, c, 2.2, red);
  // (A soft shadow along the dial's top edge: the rim over it.)
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final d = math.sqrt((x - c) * (x - c) + (y - c) * (y - c));
      if (d > c - 1.5 && y < c) p.shade(x, y, -0.25);
    }
  }
}

/// Mirror glass: a cool grey-blue, lighter toward the top, two soft
/// diagonal glints and a darker band low down (a room beyond, unfocused).
void _mirror(_Pic p) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final t = y / p.h;
      var v = 0.25 - t * 0.45;
      final d = (x + y * 0.7) / p.w;
      if ((d - 0.42).abs() < 0.05) v += 0.35;
      if ((d - 0.55).abs() < 0.02) v += 0.25;
      p.shade(x, y, v);
    }
  }
}

/// A microwave's door window (48 × 28): the perforated screen over a
/// dark cavity, the turntable's dish showing; [lit]: the lamp on, a
/// bowl on the dish.
void _microWindow(_Pic p, {required bool lit}) {
  final glass = lit ? 0xFF8A6A30 : 0xFF1C1E22;
  p.rect(0, 0, p.w - 1, p.h - 1, glass);
  final dish = lit ? 0xFFE8D8A8 : 0xFF3A3C42;
  for (var x = 6; x < p.w - 6; x++) {
    p.set(x, p.h - 6, dish);
    p.set(x, p.h - 5, lit ? 0xFFB8A070 : 0xFF2A2C30);
  }
  if (lit) {
    for (var y = p.h - 13; y < p.h - 6; y++) {
      final half = 9 - (y - (p.h - 13)) ~/ 2;
      p.rect(p.w ~/ 2 - half, y, p.w ~/ 2 + half, y, 0xFFD8483A);
    }
    p.rect(p.w ~/ 2 - 9, p.h - 14, p.w ~/ 2 + 9, p.h - 14, 0xFFF0E8D8);
    for (var y = 0; y < p.h; y++) {
      for (var x = 0; x < p.w; x++) {
        if (y < 4) p.shade(x, y, 0.2);
      }
    }
  }
  // (The screen's holes: every other texel a little darker.)
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if ((x + y).isEven) p.shade(x, y, -0.18);
    }
  }
  // (A soft glint across the glass's top corner.)
  for (var y = 0; y < 8; y++) {
    for (var x = p.w - 18 + y; x < p.w - 12 + y && x < p.w; x++) {
      p.shade(x, y, 0.12);
    }
  }
}

/// A microwave's control panel (24 × 56): an LED window ([time]), a
/// keypad of twelve keys, two long keys and the timer dial's ring.
void _microPanel(_Pic p, {required String time}) {
  const panel = 0xFF2E2E34, key = 0xFF5A5C64, keyLit = 0xFF8A8C94;
  const led = 0xFF3AE070, ledBg = 0xFF0C1410, label = 0xFFC8CAD0;
  p.rect(0, 0, p.w - 1, p.h - 1, panel);
  p.rect(2, 2, p.w - 3, 10, ledBg);
  p.print(time, p.w ~/ 2, 6, led);
  for (var r = 0; r < 4; r++) {
    for (var col = 0; col < 3; col++) {
      final x = 3 + col * 6, y = 14 + r * 5;
      p.rect(x, y, x + 4, y + 3, key);
      p.rect(x, y, x + 4, y, keyLit);
    }
  }
  p.rect(3, 35, p.w - 4, 37, 0xFFC84A3A);
  p.rect(3, 39, p.w - 4, 41, 0xFF3A8A5A);
  // (The dial's ticks round where the knob sits.)
  const cx = 11.5, cy = 49.0;
  for (var i = 0; i < 9; i++) {
    final a = (-120 + 30.0 * i) * math.pi / 180;
    p.set(
      (cx + 7 * math.sin(a)).round(),
      (cy - 7 * math.cos(a)).round(),
      label,
    );
  }
}

// --------------------------------------------------------------- textures

/// The home objects' pictures, by id.
final homeTextures = <String, RoomTexture>{
  for (final t in [
    _g('hm_wood', 64, 64, _wood),
    _g('hm_ash', 32, 32, _ash),
    _g('hm_laminate', 32, 32, _laminate),
    _g('hm_cloth', 32, 32, _cloth),
    _g('hm_clothPrint', 32, 32, _clothPrint),
    _g('hm_ribs', 32, 32, _ribs),
    _g('hm_slots', 32, 24, _slots),
    _g('hm_bathPanel', 96, 32, _bathPanel),
    _c(
      'hm_clockA',
      64,
      64,
      0xFFF2EAD4,
      (p) => _clockFace(p, numbers: true),
      photo: 'paper',
      k: 0.05,
    ),
    _c(
      'hm_clockB',
      64,
      64,
      0xFFF4F0E6,
      (p) => _clockFace(p, numbers: false),
      photo: 'paper',
      k: 0.05,
    ),
    _c('hm_mirror', 32, 64, 0xFF9CB0BC, _mirror, k: 0),
    _c(
      'hm_microWin',
      48,
      28,
      0xFF1C1E22,
      (p) => _microWindow(p, lit: false),
      k: 0,
    ),
    _c(
      'hm_microWinLit',
      48,
      28,
      0xFF8A6A30,
      (p) => _microWindow(p, lit: true),
      k: 0,
    ),
    _c(
      'hm_microPanel',
      24,
      56,
      0xFF2E2E34,
      (p) => _microPanel(p, time: '12:00'),
      k: 0.03,
    ),
    _c(
      'hm_microPanelCook',
      24,
      56,
      0xFF2E2E34,
      (p) => _microPanel(p, time: '1:30'),
      k: 0.03,
    ),
  ])
    t.id: t,
};
