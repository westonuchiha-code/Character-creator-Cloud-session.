/// The audio gear's pictures ([audioTextures], spread into roomTextures):
/// brushed metal fronts, round speaker grilles and perforated mesh, knob
/// faces, a CD player's lid, a cassette's shell, and the pictures that
/// keep their own colours: small LCD and fluorescent displays (segment
/// digits and bars, never text), a spectrum meter, a radio dial, a tape
/// deck's door, printed and shiny discs, jewel-case spines and a ball
/// boombox's control panel.
///
/// The grey ones are painted over the grain of the owner's photo tiles
/// (photo_tiles.dart) in flat steps with dithered edges and 15-bit colour:
/// the part's colour tints them, so a colourway keeps the wear.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

class _Paint {
  _Paint(this.w, this.h) : l = Float32List(w * h);
  final int w, h;
  final Float32List l;

  int _i(int x, int y) => (y % h) * w + x % w;
  void add(int x, int y, double v) => l[_i(x, y)] += v;
  void put(int x, int y, double v) => l[_i(x, y)] = v;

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

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const _step = 1 / 6;

int _lit(int c, double v) {
  int ch(int s) {
    final a = c >> s & 255;
    final o = v < 0 ? a * (1 + v * 0.72) : a + (255 - a) * v * 0.78;
    return o.round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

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

/// A coloured picture: each texel's colour from [at].
RoomTexture _rgb(String id, int w, int h, int Function(int x, int y) at) =>
    RoomTexture.made(id, w, h, () {
      final px = Uint32List(w * h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          px[y * w + x] = to15(at(x, y));
        }
      }
      return px;
    });

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

int _grey(int v) => 0xFF000000 | v << 16 | v << 8 | v;

/// [c] lighter (v > 0) or darker (v < 0).
int _shade(int c, double v) => _lit(c, v);

/// The grain of photo [id] at (x, y), -1..1 (0 if it is missing).
double _photo(String id, int x, int y) => roomPhotos[id]?.at(x, y) ?? 0;

// ------------------------------------------------------------ grey ones

/// Brushed metal (a hi-fi's front): the chrome tile's grain pulled into
/// long horizontal streaks, a few brighter lines, faint smudges.
void _brushed(_Paint p) {
  for (var y = 0; y < 32; y++) {
    final line = (_hash(0, y, 41) % 100) / 100 - 0.5;
    for (var x = 0; x < 32; x++) {
      final g =
          (_photo('silver_chrome', x, y) +
              _photo('silver_chrome', x + 5, y) +
              _photo('silver_chrome', x + 11, y)) /
          3;
      p.add(x, y, g * 0.12 + line * 0.14);
    }
    if (_hash(1, y, 43) % 6 == 0) {
      for (var x = 0; x < 32; x++) {
        p.add(x, y, 0.12);
      }
    }
  }
  for (var k = 0; k < 4; k++) {
    final cx = _hash(k, 1, 47) % 32, cy = _hash(k, 2, 47) % 32;
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        p.add(cx + dx, cy + dy, -0.06);
      }
    }
  }
}

/// A round speaker grille, once over its disc: perforations on a square
/// grid, the dome a shade darker in the middle, a lit rim and dust in a
/// few holes; outside the circle a plain shadowed band.
void _roundGrille(_Paint p) {
  p.grain('plastic', 0.06);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final dx = x - 15.5, dy = y - 15.5;
      final r = math.sqrt(dx * dx + dy * dy) / 15.5;
      if (r > 0.92) {
        p.add(x, y, r > 0.97 ? -0.2 : 0.16);
        continue;
      }
      if (x % 2 == 0 && y % 2 == 0) {
        p.add(x, y, _hash(x, y, 53) % 23 == 0 ? -0.2 : -0.72);
      }
      p.add(x, y, -0.12 * (1 - r));
      if ((dx + dy).abs() < 2 && r > 0.4) p.add(x, y, 0.08);
    }
  }
}

/// Perforated metal (tiled): a hole every 2 texels, offset each row,
/// over the white mesh tile's grain.
void _mesh(_Paint p) {
  p.grain('mesh_white', 0.1);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final off = (y ~/ 2).isOdd ? 1 : 0;
      if (y.isEven && (x + off).isEven) p.add(x, y, -0.66);
      if (y.isOdd && (x + off).isEven) p.add(x, y, 0.08);
    }
  }
}

/// A knob's face, once over its disc: a knurled edge, a dished middle,
/// an indicator line toward the top right.
void _knob(_Paint p) {
  p.grain('silver_chrome', 0.1);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final dx = x - 7.5, dy = y - 7.5;
      final r = math.sqrt(dx * dx + dy * dy) / 7.5;
      final a = math.atan2(dy, dx);
      if (r > 0.78) {
        p.add(x, y, ((a * 10 / math.pi).floor()).isEven ? 0.2 : -0.24);
      } else {
        p.add(x, y, -0.06 + 0.16 * (1 - r) * (dx < 0 ? 1 : 0.4));
      }
    }
  }
  for (var k = 2; k <= 6; k++) {
    p.put(7 + k ~/ 2 + 1, 7 - k + 1, -0.75);
  }
}

/// A portable CD player's lid, once over it: circular brushing, a
/// darker ring where the disc sits under, the spindle cap's seat in
/// the middle.
void _lid(_Paint p) {
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final dx = x - 15.5, dy = y - 15.5;
      final r = math.sqrt(dx * dx + dy * dy);
      p.add(x, y, ((r * 1.7).floor() % 3 == 0 ? 0.05 : -0.02));
      p.add(x, y, _photo('silver_chrome', x, y) * 0.05);
      if ((r - 11.5).abs() < 0.6) p.add(x, y, -0.16);
      if ((r - 12.3).abs() < 0.5) p.add(x, y, 0.1);
      final g = (dx * 0.7 + dy + 4).abs();
      if (g < 2) p.add(x, y, 0.1);
      if (r > 15.0) p.add(x, y, -0.12);
    }
  }
}

/// A cassette's shell from above, once over it: the window with its two
/// reels and the tape between, the screw holes, the label's ridge (left
/// blank) and the grip ribs at the edges.
void _cassette(_Paint p) {
  p.grain('plastic', 0.08);
  for (var y = 0; y < 20; y++) {
    for (var x = 0; x < 32; x++) {
      // The window.
      if (x >= 9 && x <= 22 && y >= 8 && y <= 12) p.add(x, y, -0.5);
      // The reels: hubs with teeth.
      for (final cx in [11.0, 20.0]) {
        final dx = x - cx, dy = y - 10.0;
        final r = math.sqrt(dx * dx + dy * dy);
        if (r < 2.4) p.put(x, y, r < 1.1 ? -0.8 : 0.3);
      }
      // The label's raised edge.
      if ((y == 3 || y == 15) && x > 2 && x < 29) p.add(x, y, 0.14);
      if ((x == 3 || x == 28) && y > 3 && y < 15) p.add(x, y, 0.14);
      // Grip ribs at the bottom edge.
      if (y >= 17 && x > 7 && x < 24 && x.isEven) p.add(x, y, -0.3);
    }
  }
  for (final (x, y) in [(1, 1), (30, 1), (1, 18), (30, 18), (15, 17)]) {
    p.put(x, y, -0.6);
  }
}

// --------------------------------------------------------- coloured ones

const _segs = {
  '0': 'abcdef',
  '1': 'bc',
  '2': 'abdeg',
  '3': 'abcdg',
  '4': 'bcfg',
  '5': 'acdfg',
  '6': 'acdefg',
  '7': 'abc',
  '8': 'abcdefg',
  '9': 'abcdfg',
};

/// Whether (x, y) is on segment digit [d] drawn in a 4×7 cell at (ox, oy).
bool _onDigit(String d, int x, int y, int ox, int oy) {
  final s = _segs[d] ?? '';
  final u = x - ox, v = y - oy;
  if (u < 0 || u > 3 || v < 0 || v > 6) return false;
  final top = v == 0, mid = v == 3, bot = v == 6;
  final left = u == 0, right = u == 3;
  return (s.contains('a') && top && !left && !right) ||
      (s.contains('g') && mid && !left && !right) ||
      (s.contains('d') && bot && !left && !right) ||
      (s.contains('f') && left && v > 0 && v < 3) ||
      (s.contains('e') && left && v > 3 && v < 6) ||
      (s.contains('b') && right && v > 0 && v < 3) ||
      (s.contains('c') && right && v > 3 && v < 6);
}

/// Whether (x, y) is on the ghost of any segment (an "8").
bool _onGhost(int x, int y, int ox, int oy) => _onDigit('8', x, y, ox, oy);

/// A small LCD (32×12): faded grey-green, four segment digits with a
/// colon, a little battery bar and level bars; the ghosts of the unlit
/// segments faint; the glass's glare across.
int _lcd(int x, int y) {
  var c = 0xFF9AA88A;
  final g = _photo('acrylic', x, y) * 0.04;
  c = _shade(c, g);
  const digits = '1204';
  for (var i = 0; i < 4; i++) {
    final ox = 3 + i * 6 + (i >= 2 ? 2 : 0);
    if (_onDigit(digits[i], x, y, ox, 2)) return 0xFF2E3428;
    if (_onGhost(x, y, ox, 2)) c = _shade(c, -0.06);
  }
  if (x == 15 && (y == 4 || y == 7)) return 0xFF2E3428;
  if (y == 10 && x >= 3 && x <= 3 + (_hash(x, 0, 59) % 3 + 6)) {
    return 0xFF3E4636;
  }
  if (x >= 28 && x <= 30 && y >= 3 && y <= 7) return 0xFF3E4636;
  if (x == 0 || y == 0 || x == 31 || y == 11) c = _shade(c, -0.3);
  if ((x * 0.5 + y - 8).abs() < 1.5) c = _shade(c, 0.1);
  return c;
}

/// A fluorescent display (48×12): deep blue-black glass, cyan segment
/// digits, an amber row of small marks and a level meter; faint ghosts.
int _vfd(int x, int y) {
  var c = 0xFF101626;
  c = _shade(c, _photo('acrylic', x, y) * 0.05);
  const digits = '88107';
  const lit = '0107';
  for (var i = 0; i < 4; i++) {
    final ox = 18 + i * 6;
    if (_onDigit(lit[i], x, y, ox, 3)) return 0xFF6AF0F0;
    if (_onGhost(x, y, ox, 3)) c = 0xFF18263A;
  }
  if (digits.isEmpty) return c;
  // The amber marks top left, a meter bottom left.
  if (y == 2 && x >= 3 && x <= 14 && x % 3 != 2) return 0xFFF0A030;
  if (y >= 6 && y <= 8 && x >= 3 && x <= 14 && x % 2 == 0) {
    return x < 12 ? 0xFF6AF0B0 : 0xFFF06040;
  }
  if (x >= 43 && x <= 45 && (y == 3 || y == 8)) return 0xFFF0A030;
  if (x == 0 || y == 0 || x == 47 || y == 11) return 0xFF080A12;
  if ((x * 0.3 + y - 6).abs() < 1) c = _shade(c, 0.1);
  return c;
}

/// A spectrum meter (48×12): bars of green, amber and red at different
/// heights over a dark glass with their unlit cells showing.
int _spectrum(int x, int y) {
  var c = 0xFF0E1420;
  if (x == 0 || y == 0 || x == 47 || y == 11) return 0xFF060810;
  final col = (x - 2) ~/ 3, inCol = (x - 2) % 3;
  if (x < 2 || col > 14 || inCol == 2 || y < 1 || y > 10) return c;
  final lvl = 2 + (_hash(col, 0, 61) % 7) + (col > 3 && col < 9 ? 2 : 0);
  final row = 10 - y;
  if (row.isOdd) return c;
  if (row > lvl) return 0xFF1A2434;
  return row >= 8
      ? 0xFFF04040
      : row >= 6
      ? 0xFFF0B030
      : 0xFF58E070;
}

/// A radio's dial (48×12): a dark window, two rows of tick marks (no
/// numbers), a red needle and a lit edge along the top.
int _dial(int x, int y) {
  var c = 0xFF1C1A22;
  if (y == 0) return 0xFF8C8A94;
  if ((y == 3 || y == 8) && x > 2 && x < 45) c = 0xFF6C6A74;
  if ((y == 2 || y == 7) && x > 2 && x < 45 && x % 4 == 1) c = 0xFFE8E4D8;
  if ((y == 4 || y == 9) && x > 2 && x < 45 && x % 8 == 1) c = 0xFFE8E4D8;
  if (x == 29 && y >= 1 && y <= 10) return 0xFFF03838;
  if ((x * 0.4 + y - 4).abs() < 0.8) c = _shade(c, 0.12);
  return c;
}

/// A tape deck's door (32×24): smoked plastic, the cassette behind it
/// (its label a pale band, the window with two reels and brown tape),
/// a lit bevel round the door and the eject notch.
int _deck(int x, int y) {
  var c = 0xFF28262E;
  c = _shade(c, _photo('acrylic', x, y) * 0.06);
  if (x <= 1 || y <= 1 || x >= 30 || y >= 22) {
    return x <= 1 || y <= 1 ? 0xFF4E4C56 : 0xFF16141A;
  }
  // The cassette.
  if (x >= 4 && x <= 27 && y >= 5 && y <= 19) {
    c = 0xFF3A3842;
    if (y >= 6 && y <= 9 && x >= 6 && x <= 25) c = 0xFF8C8478;
    if (y >= 11 && y <= 15 && x >= 10 && x <= 21) {
      c = 0xFF5A3A28;
      for (final cx in [12.5, 19.5]) {
        final dx = x - cx, dy = y - 13.0;
        final r = math.sqrt(dx * dx + dy * dy);
        if (r < 2.2) c = r < 1 ? 0xFF16141A : 0xFFD8D4CC;
      }
    }
  }
  if ((x * 0.6 + y - 10).abs() < 1.5) c = _shade(c, 0.14);
  if (y == 2 && x >= 13 && x <= 18) return 0xFF100E14;
  return c;
}

/// A disc's printed side (32×32), once over it: two colour bands round
/// the hub (one of four schemes), the clear hub ring and the hole, a
/// shine.
int _disc(int scheme, int x, int y) {
  const schemes = [
    (0xFFF0D23A, 0xFF2E8CE0),
    (0xFFE83C8C, 0xFF1EC0A8),
    (0xFF9CE03A, 0xFF6A3CC0),
    (0xFFF06A28, 0xFF1E2A6A),
  ];
  final (a, b) = schemes[scheme % 4];
  final dx = x - 15.5, dy = y - 15.5;
  final r = math.sqrt(dx * dx + dy * dy);
  int c;
  if (r < 2.2) {
    return 0xFF141218;
  } else if (r < 5.0) {
    c = 0xFFC8D0D8;
  } else if (r < 9.5) {
    c = b;
  } else {
    c = a;
    final ang = math.atan2(dy, dx);
    if ((ang * 3).floor().isEven && r > 12) c = _shade(a, -0.15);
  }
  if (r > 15.3) c = 0xFFB8C0C8;
  if ((dx - dy).abs() < 1.6 && r > 5) c = _shade(c, 0.22);
  return c;
}

/// A disc's shiny side (32×32): silver with rainbow fringes.
int _shiny(int x, int y) {
  final dx = x - 15.5, dy = y - 15.5;
  final r = math.sqrt(dx * dx + dy * dy);
  if (r < 2.2) return 0xFF141218;
  if (r < 5.0) return 0xFFD8E0E8;
  final ang = math.atan2(dy, dx);
  var c = 0xFFC8CCD4;
  final band = ((ang + math.pi) / (2 * math.pi) * 8).floor();
  if ((ang.abs() - 0.8).abs() < 0.25) {
    c = const [0xFFE8A0D0, 0xFFA0D8F0, 0xFFF0E8A0][band % 3];
  }
  if ((dx - dy).abs() < 1.5) c = 0xFFF0F4F8;
  return c;
}

/// Jewel-case spines (16×64): eight cases a row each (8 texels), every
/// spine a bold colour with a pale block and a dark band (no text), the
/// clear case edges either side.
int _spines(int x, int y) {
  const cols = [
    0xFFE8383A,
    0xFF2E6AD8,
    0xFFF0C82C,
    0xFF2CB87A,
    0xFFE85CB0,
    0xFF6A3CC0,
    0xFFF08A1E,
    0xFF1EAEC8,
  ];
  final row = y ~/ 8, v = y % 8;
  if (v == 0 || v == 7) return 0xFFC8D4DC;
  var c = cols[row];
  final h = _hash(row, 0, 67);
  final b0 = 2 + h % 4, b1 = b0 + 3 + h % 3;
  if (x >= b0 && x <= b1 && v >= 2 && v <= 5) c = 0xFFF0ECE0;
  if (x == 13 + h % 2 && v >= 2 && v <= 5) c = 0xFF1C1A22;
  if (v == 1) c = _shade(c, 0.2);
  if (v == 6) c = _shade(c, -0.25);
  return c;
}

/// A ball boombox's control panel (48×32), once over it: smoked plastic,
/// a fluorescent window with digits at the top, the tape window below
/// with its reels, a row of transport keys at the bottom, two small
/// knobs either side of the display.
int _ballPanel(int x, int y) {
  var c = 0xFF22202A;
  c = _shade(c, _photo('plastic', x, y) * 0.06);
  if (y <= 1 || y >= 30) return 0xFF34323C;
  // The display.
  if (x >= 14 && x <= 33 && y >= 3 && y <= 10) {
    c = 0xFF0E1420;
    for (var i = 0; i < 3; i++) {
      if (_onDigit('105'[i], x, y, 17 + i * 5, 3)) return 0xFFF07A3A;
    }
    if (y == 9 && x > 30) return 0xFF6AF0B0;
    return c;
  }
  // The knobs.
  for (final cx in [8.0, 39.0]) {
    final dx = x - cx, dy = y - 6.5;
    final r = math.sqrt(dx * dx + dy * dy);
    if (r < 3.2) return r < 1 ? 0xFFE0E0E8 : 0xFF8C8A96;
  }
  // The tape window.
  if (x >= 12 && x <= 35 && y >= 13 && y <= 22) {
    c = 0xFF14121A;
    if (y >= 15 && y <= 20 && x >= 15 && x <= 32) {
      c = 0xFF4A3426;
      for (final cx in [19.0, 28.0]) {
        final dx = x - cx, dy = y - 17.5;
        final r = math.sqrt(dx * dx + dy * dy);
        if (r < 2.3) c = r < 1 ? 0xFF14121A : 0xFFD8D4CC;
      }
    }
    if (y == 13) c = 0xFF4E4C56;
  }
  // The keys.
  if (y >= 25 && y <= 28 && x >= 9 && x <= 38 && (x - 9) % 5 != 4) {
    c = y == 25 ? 0xFFB8B6C0 : 0xFF8C8A96;
    if ((x - 9) ~/ 5 == 1) c = y == 25 ? 0xFFF06A6A : 0xFFD83A3A;
  }
  if ((x * 0.5 + y - 12).abs() < 1) c = _shade(c, 0.1);
  return c;
}

/// The audio gear's pictures, by id.
final audioTextures = <String, RoomTexture>{
  'ag_brushed': _pic('ag_brushed', 32, 32, _grey(0xDC), _brushed),
  'ag_grille': _pic('ag_grille', 32, 32, _grey(0xD8), _roundGrille),
  'ag_mesh': _pic('ag_mesh', 16, 16, _grey(0xD8), _mesh),
  'ag_knob': _pic('ag_knob', 16, 16, _grey(0xDC), _knob),
  'ag_lid': _pic('ag_lid', 32, 32, _grey(0xDC), _lid),
  'ag_cassette': _pic('ag_cassette', 32, 20, _grey(0xD8), _cassette),
  'ag_lcd': _rgb('ag_lcd', 32, 12, _lcd),
  'ag_vfd': _rgb('ag_vfd', 48, 12, _vfd),
  'ag_spectrum': _rgb('ag_spectrum', 48, 12, _spectrum),
  'ag_dial': _rgb('ag_dial', 48, 12, _dial),
  'ag_deck': _rgb('ag_deck', 32, 24, _deck),
  for (var i = 0; i < 4; i++)
    'ag_disc$i': _rgb('ag_disc$i', 32, 32, (x, y) => _disc(i, x, y)),
  'ag_shiny': _rgb('ag_shiny', 32, 32, _shiny),
  'ag_spines': _rgb('ag_spines', 16, 64, _spines),
  'ag_ballpanel': _rgb('ag_ballpanel', 48, 32, _ballPanel),
};
