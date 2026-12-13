/// The handheld LCD games' pictures ([handheldTextures], spread into
/// roomTextures): scuffed shell plastic, rubbery buttons and bumpers, a
/// speaker grille, a quiz game's little keyboard, a faded grey-green
/// screen behind dusty glass and the plain card of a blister pack.
///
/// Each is painted over the grain of one of the owner's photo tiles
/// (photo_tiles.dart) in flat steps with dithered edges and 15-bit
/// colour. All but the screen are grey: the part's colour tints them, so
/// a colourway turns them by the part's colour (colourways.dart).
library;

import 'dart:math' as math;
import 'dart:typed_data';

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

/// A picture [id], [w]×[h], painted by [paint] round [base].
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
      // (Flat steps; the edges between them dithered.)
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

/// Smooth noise 0..1 that repeats over [n] texels, [cells] lumps across.
double _noise(int x, int y, int n, int cells, int seed) {
  final s = n / cells, fx = x / s, fy = y / s;
  final x0 = fx.floor(), y0 = fy.floor();
  double v(int cx, int cy) =>
      (_hash(cx % cells, cy % cells, seed) & 1023) / 1023;
  double ease(double t) => t * t * (3 - 2 * t);
  final tx = ease(fx - x0), ty = ease(fy - y0);
  final a = v(x0, y0) + (v(x0 + 1, y0) - v(x0, y0)) * tx;
  final b = v(x0, y0 + 1) + (v(x0 + 1, y0 + 1) - v(x0, y0 + 1)) * tx;
  return a + (b - a) * ty;
}

int _grey(int v) => 0xFF000000 | v << 16 | v << 8 | v;

// ------------------------------------------------------------ painters

/// Toy shell plastic, years old: the moulding's fine grain, rubbed
/// shiny in patches, scratches (light) and a little grime (dark).
void _shell(_Paint p) {
  p.grain('plastic', 0.07);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final rub = _noise(x, y, 32, 4, 3);
      if (rub > 0.76) p.add(x, y, 0.09);
      if (rub < 0.2) p.add(x, y, -0.08);
    }
  }
  // Scratches: short, thin, at an angle.
  for (var k = 0; k < 6; k++) {
    final x0 = _hash(k, 1, 5) % 32, y0 = _hash(k, 2, 5) % 32;
    final len = 3 + _hash(k, 3, 5) % 5, rise = _hash(k, 4, 5) % 3 - 1;
    for (var s = 0; s < len; s++) {
      p.add(x0 + s, y0 + (rise * s / len).round(), 0.34);
    }
  }
  // Grime caught in the grain.
  for (var k = 0; k < 7; k++) {
    p.add(_hash(k, 5, 7) % 32, _hash(k, 6, 7) % 32, -0.3);
  }
}

/// Rubbery buttons and bumpers: matte, mottled, worn lighter in spots
/// (thumbs), a few dark specks.
void _rubber(_Paint p) {
  p.grain('rubber', 0.16);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final m = _noise(x, y, 32, 4, 11);
      if (m > 0.72) p.add(x, y, 0.16);
      if (m < 0.25) p.add(x, y, -0.12);
    }
  }
  for (var k = 0; k < 5; k++) {
    p.add(_hash(k, 7, 13) % 32, _hash(k, 8, 13) % 32, -0.34);
  }
}

/// A speaker grille, once over its plate: rows of slots with round
/// ends, each a dark cut with a lit lower lip, dust in the ends.
void _grille(_Paint p) {
  p.grain('plastic', 0.1);
  for (var row = 3; row < 30; row += 5) {
    for (var x = 4; x < 28; x++) {
      final end = x == 4 || x == 27;
      p.add(x, row, end ? -0.5 : -0.82);
      p.add(x, row + 1, end ? -0.4 : -0.66);
      p.add(x, row + 2, 0.18);
    }
    p.add(5 + _hash(row, 1, 17) % 20, row + 1, 0.3);
  }
  // A soft shine across the plate.
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final d = (x - y * 0.6 - 10).abs();
      if (d < 3) p.add(x, y, 0.1);
    }
  }
}

/// A quiz game's keyboard, once over its block: 9 keys by 3 rows, each
/// lit at its top left and shadowed under, worn shiny on the middle row.
void _keys(_Paint p) {
  p.grain('rubber', 0.1);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 32; x++) {
      final kx = (x - 1) % 3.5, ky = (y - 1) % 5;
      final col = ((x - 1) / 3.5).floor(), row = ((y - 1) / 5).floor();
      final gap = x < 1 || y < 1 || col > 8 || row > 2 || kx > 2.6 || ky > 3;
      if (gap) {
        p.add(x, y, -0.7);
      } else {
        if (kx < 1 && ky < 1) p.add(x, y, 0.3);
        if (ky >= 3) p.add(x, y, -0.25);
        if (row == 1 && _hash(col, row, 19) % 3 == 0) p.add(x, y, 0.12);
      }
    }
  }
}

/// The plain backing card of a blister pack, once over its front: board
/// grain, a printed frame a shade darker, the hang slot punched at the
/// top, the corners scuffed white.
void _card(_Paint p) {
  p.grain('board', 0.12);
  for (var y = 0; y < 48; y++) {
    for (var x = 0; x < 32; x++) {
      final edge = math.min(math.min(x, 31 - x), math.min(y, 47 - y));
      if (edge == 2) p.add(x, y, -0.22);
      if (edge < 2) p.add(x, y, -0.08);
      final corner =
          math.min(x, 31 - x) + math.min(y, 47 - y) < 3 &&
          _hash(x, y, 23) % 2 == 0;
      if (corner) p.add(x, y, 0.4);
    }
  }
  // The hang slot: a dark oval with a lit lower rim.
  for (var y = 3; y <= 6; y++) {
    for (var x = 11; x <= 20; x++) {
      final dx = (x - 15.5) / 5.2, dy = (y - 4.5) / 2.1;
      final r = dx * dx + dy * dy;
      if (r < 1) p.put(x, y, -0.92);
    }
  }
  for (var x = 12; x <= 19; x++) {
    p.add(x, 7, 0.2);
  }
  for (var k = 0; k < 5; k++) {
    p.add(3 + _hash(k, 9, 29) % 26, 9 + _hash(k, 10, 29) % 36, 0.26);
  }
}

/// The screen: a faded grey-green liquid crystal under dusty glass. The
/// segments' ghosts show as faint blocks (no picture), the bezel shades
/// its edges, dust specks gather low, a soft glare runs across.
void _lcd(_Paint p) {
  p.grain('acrylic', 0.05);
  for (var y = 0; y < 24; y++) {
    for (var x = 0; x < 32; x++) {
      // Ghost segment cells: a faint grid, here and there a block.
      if (x % 4 == 0 || y % 4 == 0) p.add(x, y, -0.03);
      if (_hash(x ~/ 4, y ~/ 4, 31) % 5 == 0) p.add(x, y, -0.08);
      // Bezel shadow.
      final edge = math.min(math.min(x, 31 - x), math.min(y, 23 - y));
      if (edge == 0) p.add(x, y, -0.4);
      if (edge == 1) p.add(x, y, -0.2);
      // Glare: a soft band from top left.
      final g = (x * 0.55 + y - 14).abs();
      if (g < 2.5) p.add(x, y, 0.16);
      if (g < 1.0) p.add(x, y, 0.1);
      // Dust, thicker toward the bottom.
      final dust = _hash(x, y, 37) % 100;
      if (dust < 2 + y ~/ 4) p.add(x, y, 0.22);
    }
  }
}

/// The handheld games' pictures, by id.
final handheldTextures = <String, RoomTexture>{
  'hh_shell': _pic('hh_shell', 32, 32, _grey(0xDC), _shell),
  'hh_rubber': _pic('hh_rubber', 32, 32, _grey(0xD4), _rubber),
  'hh_grille': _pic('hh_grille', 32, 32, _grey(0xDC), _grille),
  'hh_keys': _pic('hh_keys', 32, 16, _grey(0xE4), _keys),
  'hh_card': _pic('hh_card', 32, 48, _grey(0xE2), _card),
  'hh_lcd': _pic('hh_lcd', 32, 24, 0xFF96A286, _lcd),
};
