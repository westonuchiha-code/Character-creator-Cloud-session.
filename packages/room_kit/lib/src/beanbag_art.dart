/// The beanbag family's skins ([beanbagTextures], spread into
/// roomTextures): glossy vinyl, corduroy, puffed nylon, dotted plush, an
/// inflatable's ring and its quilted seat, a printed canvas and worn
/// leather. Each is painted over the grain of one of the owner's photo
/// tiles (photo_tiles.dart), 64 texels for 0.8 m, in flat steps with
/// dithered edges and 15-bit colour, around one base colour: a
/// colourway turns the whole picture from it (colourways.dart).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

const _n = 64;

/// How light each texel is against its ink (-1 darkest, 0 the ink as it
/// is, 1 lightest: a glint), and which ink it is.
class _Cloth {
  final l = Float32List(_n * _n);
  final ink = Uint8List(_n * _n);

  int _i(int x, int y) => (y % _n) * _n + x % _n;
  void add(int x, int y, double v) => l[_i(x, y)] += v;
  void put(int x, int y, double v) => l[_i(x, y)] = v;

  /// A photo tile's grain over everything, [k] strong.
  void grain(String photo, double k) {
    final p = roomPhotos[photo];
    if (p == null) return;
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        add(x, y, p.at(x, y) * k);
      }
    }
  }

  /// A seam down the left edge: the fold's shadow, then its lit edge.
  void seamLeft(double deep, {double lit = 0}) {
    for (var y = 0; y < _n; y++) {
      put(0, y, -deep);
      put(1, y, -deep * 0.6);
      if (lit != 0) add(2, y, lit);
    }
  }

  /// A seam along the top and bottom rows (a skin starts on one).
  void seamRows(double deep) {
    for (var x = 0; x < _n; x++) {
      put(x, 0, -deep);
      put(x, 1, -deep * 0.6);
      put(x, _n - 2, -deep * 0.6);
      put(x, _n - 1, -deep);
    }
  }

  /// Creases running down the picture: a dark fold with a lit edge
  /// beside it ((column, first row, last row, drift, lit on the right)).
  void creases(List<(int, int, int, int, bool)> list) {
    for (final (x0, y0, y1, drift, right) in list) {
      for (var y = y0; y <= y1; y++) {
        final f = (y - y0) / (y1 - y0);
        final x = x0 + (drift * f + math.sin(y * 0.31 + x0) * 0.8).round();
        final ends = f < 0.15 || f > 0.9;
        add(x, y, ends ? -0.17 : -0.34);
        if (!ends) add(x + (right ? 1 : -1), y, 0.17);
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

/// A skin [id] painted by [paint] in [inks] (the first is its base).
RoomTexture _skin(String id, List<int> inks, void Function(_Cloth c) paint) =>
    RoomTexture.made(id, _n, _n, () {
      final c = _Cloth();
      paint(c);
      final px = Uint32List(_n * _n);
      for (var y = 0; y < _n; y++) {
        for (var x = 0; x < _n; x++) {
          final i = y * _n + x;
          // (Flat steps; the edges between them dithered.)
          final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * 0.6;
          final q = ((c.l[i] + d) / _step).round() * _step;
          px[i] = to15(_lit(inks[c.ink[i]], q.clamp(-1.0, 1.0)));
        }
      }
      return px;
    });

int _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// Smooth noise 0..1 that repeats over the picture, [cells] lumps
/// across.
double _noise(int x, int y, int cells, int seed) {
  final s = _n / cells, fx = x / s, fy = y / s;
  final x0 = fx.floor(), y0 = fy.floor();
  double v(int cx, int cy) =>
      (_hash(cx % cells, cy % cells, seed) & 1023) / 1023;
  double ease(double t) => t * t * (3 - 2 * t);
  final tx = ease(fx - x0), ty = ease(fy - y0);
  final a = v(x0, y0) + (v(x0 + 1, y0) - v(x0, y0)) * tx;
  final b = v(x0, y0 + 1) + (v(x0 + 1, y0 + 1) - v(x0, y0 + 1)) * tx;
  return a + (b - a) * ty;
}

double _bell(double d, double w) => math.exp(-(d / w) * (d / w));
double _wave(int at, int turns, [double phase = 0]) =>
    math.sin(at * turns * 2 * math.pi / _n + phase);

// ------------------------------------------------------------ painters

/// Glossy vinyl: a long wandering highlight, a thin broken second one,
/// the panel turning away to the right, puckers at the seam.
void _vinyl(_Cloth c) {
  c.grain('plastic', 0.05);
  for (var y = 0; y < _n; y++) {
    final c1 = 21 + 3 * _wave(y, 1) + 1.5 * _wave(y, 3, 1);
    final c2 = 45 + 2 * _wave(y, 2, 2);
    for (var x = 0; x < _n; x++) {
      var v = 0.66 * _bell(x - c1, 4.2);
      if (_wave(y, 3) > -0.3) v += 0.4 * _bell(x - c2, 1.5);
      if (x > 50) v -= 0.3 * (x - 50) / 14;
      if (x < 9) v -= 0.2 * (1 - x / 9);
      c.add(x, y, v);
    }
  }
  for (final (x0, y0, len, rise) in const [
    (3, 6, 9, -2),
    (3, 19, 6, 1),
    (3, 33, 11, -3),
    (3, 47, 7, 2),
    (3, 58, 8, -1),
  ]) {
    for (var k = 0; k < len; k++) {
      final y = y0 + (rise * k / len).round();
      c.add(x0 + k, y, -0.3);
      c.add(x0 + k, y + 1, 0.2);
    }
  }
  for (final (x, y) in const [(18, 9), (24, 30), (20, 51), (46, 22)]) {
    c.put(x, y, 1);
  }
  c.seamLeft(0.8, lit: 0.3);
}

/// Wide-wale corduroy: a lit rib, a groove, every four texels; the nap
/// brushed lighter and darker in patches, a few ribs worn.
void _cord(_Cloth c) {
  c.grain('rib_navy', 0.04);
  const rib = [0.2, 0.0, 0.0, -0.36];
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      var v = rib[x % 4];
      final nap = _noise(x, y, 4, 7);
      if (nap > 0.7) v += 0.12;
      if (nap < 0.26) v -= 0.12;
      if (x % 4 == 3 && _hash(x, y ~/ 3, 3) % 9 == 0) v += 0.2;
      c.add(x, y, v);
    }
  }
  c.seamLeft(0.7);
  for (var y = 0; y < _n; y++) {
    if (y % 5 < 3) c.put(3, y, 0.25);
  }
}

/// A puffed panel of crinkled nylon (its seams at both edges): lit off
/// its middle, turning away to the right, gathered at the seams.
void _rib(_Cloth c) {
  c.grain('nylon_crinkle', 0.08);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      var v = 0.3 * _bell(x - 24.0, 9);
      if (x > 42) v -= 0.5 * (x - 42) / 22;
      if (x < 10) v -= 0.3 * (1 - x / 10);
      c.add(x, y, v);
    }
    if (_hash(1, y, 11) % 4 == 0) {
      final len = 4 + _hash(2, y, 11) % 8;
      for (var k = 0; k < len; k++) {
        c.add(2 + k, y, -0.26);
        c.add(2 + k, y + 1, 0.14);
      }
    }
    if (_hash(3, y, 11) % 5 == 0) {
      final len = 3 + _hash(4, y, 11) % 6;
      for (var k = 0; k < len; k++) {
        c.add(_n - 1 - k, y, -0.2);
      }
    }
  }
  c.seamLeft(0.85);
}

/// The same nylon lying flat (a seat cushion): soft folds.
void _nylon(_Cloth c) {
  c.grain('nylon_crinkle', 0.08);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final f = _noise(x, y, 3, 21);
      c.add(x, y, f > 0.72 ? 0.14 : (f < 0.3 ? -0.14 : 0));
    }
  }
  c.creases(const [(14, 6, 40, 5, true), (41, 22, 58, -6, false)]);
}

/// Dotted plush (microfibre): a brushed nap in patches, a staggered
/// grid of pressed dots, a piped seam where a skin starts.
void _plush(_Cloth c) {
  c.grain('jersey_brushed_brown', 0.07);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final nap = _noise(x, y, 4, 5) + 0.25 * _noise(x, y, 8, 9) - 0.125;
      var v = nap > 0.74 ? 0.17 : (nap < 0.28 ? -0.17 : 0.0);
      if ((x % 4 == 1 && y % 4 == 1) || (x % 4 == 3 && y % 4 == 3)) v -= 0.2;
      c.add(x, y, v);
    }
  }
}

/// An inflatable ring's dark vinyl, round the ring: a hard highlight
/// along its shoulder (broken where the skin wrinkles), a soft one on
/// its side, dark where the rings pinch together.
void _tyre(_Cloth c) {
  c.grain('rubber', 0.04);
  for (var x = 0; x < _n; x++) {
    final c1 = 49 + 1.5 * _wave(x, 2);
    final c2 = 22 + 2 * _wave(x, 1, 1);
    final gap = _noise(x, 0, 8, 4) < 0.25;
    for (var y = 0; y < _n; y++) {
      var v = 0.3 * _bell(y - c2, 3.5);
      if (!gap) v += 0.95 * _bell(y - c1, 1.9);
      if (y < 7) v -= 0.4 * (1 - y / 7);
      if (y > 57) v -= 0.4 * (y - 57) / 6;
      c.add(x, y, v);
    }
  }
}

/// A pleat of the inflatable's flocked seat (a valley at both edges):
/// puffed, quilted across.
void _quilt(_Cloth c) {
  c.grain('foam_teal', 0.06);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      var v = 0.28 * _bell(x - 22.0, 9);
      if (x > 42) v -= 0.5 * (x - 42) / 22;
      if (x < 8) v -= 0.3 * (1 - x / 8);
      if (y % 32 == 15) v -= 0.3;
      if (y % 32 == 16) v += 0.15;
      c.add(x, y, v);
    }
  }
  c.seamLeft(0.8);
}

/// A printed canvas: wandering animal stripes with a thin second line,
/// on a woven grain; [seams]: a gathered seam down the left edge and
/// along the top.
void _print(_Cloth c, {required bool seams}) {
  c.grain('denim_blue', 0.07);
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      final f =
          (x +
              y / 2 +
              3.2 * _wave(y, 1) +
              2.2 * _wave(x, 2, 1.3) +
              1.4 * _wave(x + y, 3, 0.5)) %
          8;
      final wide = 2.6 + 1.2 * _noise(x, y, 4, 13);
      final i = (y % _n) * _n + x;
      if (f < wide) {
        c.ink[i] = 1;
      } else if (f > 5.2 && f < 6.0 && _noise(x, y, 8, 2) > 0.35) {
        c.ink[i] = 2;
      }
    }
  }
  if (!seams) return;
  for (var y = 0; y < _n; y++) {
    if (_hash(5, y, 17) % 3 == 0) {
      final len = 3 + _hash(6, y, 17) % 5;
      for (var k = 0; k < len; k++) {
        c.add(2 + k, y, -0.3);
        c.add(2 + k, y + 1, 0.12);
      }
    }
  }
  for (var x = 0; x < _n; x++) {
    if (_hash(x, 7, 17) % 3 == 0) {
      final len = 2 + _hash(x, 8, 17) % 4;
      for (var k = 0; k < len; k++) {
        c.add(x, _n - 3 - k, -0.3);
      }
    }
  }
  c.seamLeft(0.8);
  for (var x = 0; x < _n; x++) {
    c.put(x, _n - 1, -0.8);
    c.put(x, _n - 2, -0.5);
  }
}

/// Worn leather: its grain, cracks where it has creased most (not
/// everywhere), the colour rubbed thin in patches, a heavy stitched
/// seam.
void _leather(_Cloth c) {
  c.grain('leather', 0.12);
  // Crack lines: the borders of cells scattered on a grid that repeats.
  const cells = 6;
  const cell = _n / cells;
  for (var y = 0; y < _n; y++) {
    for (var x = 0; x < _n; x++) {
      var d1 = 1e9, d2 = 1e9;
      final gx = (x / cell).floor(), gy = (y / cell).floor();
      for (var oy = -1; oy <= 1; oy++) {
        for (var ox = -1; ox <= 1; ox++) {
          final cx = gx + ox, cy = gy + oy;
          final mx = (cx % cells + cells) % cells;
          final my = (cy % cells + cells) % cells;
          final sx = (cx + (_hash(mx, my, 31) & 255) / 255) * cell;
          final sy = (cy + (_hash(mx, my, 37) & 255) / 255) * cell;
          final d = math.sqrt((x - sx) * (x - sx) + (y - sy) * (y - sy));
          if (d < d1) {
            d2 = d1;
            d1 = d;
          } else if (d < d2) {
            d2 = d;
          }
        }
      }
      final worn = _noise(x, y, 3, 41);
      var v = 0.0;
      if (worn > 0.42 && d2 - d1 < 0.9) v -= worn > 0.6 ? 0.5 : 0.3;
      final rub = _noise(x, y, 4, 43) + 0.3 * _noise(x, y, 8, 47);
      if (rub > 0.9) {
        v += 0.34;
      } else if (rub > 0.78) {
        v += 0.17;
      } else if (rub < 0.36) {
        v -= 0.17;
      }
      c.add(x, y, v);
    }
  }
  c.seamLeft(0.95, lit: 0.2);
  for (var y = 0; y < _n; y++) {
    if (y % 6 < 3) c.put(4, y, 0.4);
  }
}

const _dipCreases = [(11, 3, 44, 4, true), (27, 14, 52, -5, false)];
const _dipCreasesB = [(40, 6, 40, 3, false), (52, 20, 56, -3, true)];

const _burgundy = 0xFF8C2436;
const _oat = 0xFFD8C6A4;
const _cobalt = 0xFF2E50C8;
const _royal = 0xFF3A4CB0;
const _tyreBlack = 0xFF2C2A34;
const _yellow = 0xFFF0C420;
const _printInks = [0xFFF0A078, 0xFF3A2A30, 0xFFF6EAD2];
const _hide = 0xFF6E4028;

/// The beanbag family's skins, by id.
final beanbagTextures = <String, RoomTexture>{
  'bb_vinyl': _skin('bb_vinyl', const [_burgundy], _vinyl),
  'bb_vinyl_dip': _skin('bb_vinyl_dip', const [_burgundy], (c) {
    _vinyl(c);
    c.creases(_dipCreasesB);
  }),
  'bb_cord': _skin('bb_cord', const [_oat], _cord),
  'bb_cord_dip': _skin('bb_cord_dip', const [_oat], (c) {
    _cord(c);
    c.creases(_dipCreases);
  }),
  'bb_rib': _skin('bb_rib', const [_cobalt], _rib),
  'bb_nylon': _skin('bb_nylon', const [_cobalt], _nylon),
  'bb_plush': _skin('bb_plush', const [_royal], (c) {
    _plush(c);
    c.seamRows(0.6);
  }),
  'bb_plush_dip': _skin('bb_plush_dip', const [_royal], (c) {
    _plush(c);
    c.creases(_dipCreases);
  }),
  'bb_tyre': _skin('bb_tyre', const [_tyreBlack], _tyre),
  'bb_quilt': _skin('bb_quilt', const [_yellow], _quilt),
  'bb_print': _skin('bb_print', _printInks, (c) => _print(c, seams: true)),
  'bb_print_top': _skin('bb_print_top', _printInks, (c) {
    _print(c, seams: false);
    c.creases(_dipCreases);
  }),
  'bb_leather': _skin('bb_leather', const [_hide], _leather),
  'bb_leather_dip': _skin('bb_leather_dip', const [_hide], (c) {
    _leather(c);
    c.creases(_dipCreasesB);
  }),
};
