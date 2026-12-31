/// The outdoor plants' and rocks' surfaces ([natureTextures], spread
/// into roomTextures): painted in code, grey (the part's colour tints
/// them, so every colourway keeps its grain), flat areas with a few
/// placed marks, each tile repeating in both directions.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'hill_art.dart' show hillTextures;
import 'nature_photos.dart' show naturePhotoTextures;
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture;

int _g(int v) => to15(0xFF000000 | v << 16 | v << 8 | v);

/// A grey page of [w]×[h] texels that wraps round its edges.
class _Page {
  _Page(this.w, this.h, int seed) : _seed = seed, px = Uint32List(w * h);
  final int w, h;
  final Uint32List px;
  int _seed;

  int next(int n) {
    _seed = (_seed * 1103515245 + 12345) & 0x7FFFFFFF;
    return (_seed >> 8) % n;
  }

  void fill(int v) => px.fillRange(0, px.length, _g(v));

  void set(int x, int y, int v) =>
      px[(y % h + h) % h * w + (x % w + w) % w] = _g(v);

  void rect(int x, int y, int rw, int rh, int v) {
    for (var j = 0; j < rh; j++) {
      for (var i = 0; i < rw; i++) {
        set(x + i, y + j, v);
      }
    }
  }
}

const _base = 0xDC, _dark = 0xAE, _deep = 0x8C, _light = 0xFF;

/// Broad leaves: lit clumps with a shaded underside, a few dark gaps
/// between them.
Uint32List _leafArt() {
  final p = _Page(32, 32, 7)..fill(_base);
  for (var k = 0; k < 13; k++) {
    final x = (k * 11 + p.next(4)) % 32, y = (k * 7 + p.next(5)) % 32;
    final wide = 4 + p.next(2);
    p.rect(x, y, wide, 2, _light);
    p.rect(x + 1, y - 1, wide - 2, 1, _light);
    p.rect(x, y + 2, wide, 1, _dark);
    p.set(x + wide, y + 1, _dark);
  }
  for (var k = 0; k < 6; k++) {
    final x = p.next(32), y = p.next(32);
    p.rect(x, y, 2, 2, _deep);
    p.set(x + 2, y + 1, _dark);
  }
  return p.px;
}

/// Needles: short strokes hanging down and out, dark under light.
Uint32List _needleArt() {
  final p = _Page(32, 32, 19)..fill(_base);
  for (var row = 0; row < 4; row++) {
    for (var k = 0; k < 5; k++) {
      final x = k * 7 + row * 3 + p.next(2), y = row * 8 + p.next(3);
      final left = (k + row).isEven;
      for (var i = 0; i < 4; i++) {
        p.set(x + (left ? -i : i), y + i, _dark);
        p.set(x + (left ? -i : i), y + i + 1, _deep);
      }
      p.set(x, y - 1, _light);
      p.set(x + (left ? 1 : -1), y, _light);
    }
  }
  return p.px;
}

/// Bark: furrows running up the trunk, a lit edge beside each, a knot.
Uint32List _barkArt() {
  final p = _Page(32, 32, 31)..fill(_base);
  for (var k = 0; k < 9; k++) {
    final x = (k * 4 + p.next(3)) % 32, y = p.next(32), len = 6 + p.next(9);
    p.rect(x, y, 1, len, _dark);
    p.rect(x + 1, y + 1, 1, len - 3, _light);
    if (k.isEven) p.set(x, y + len ~/ 2, _deep);
  }
  p.rect(20, 13, 3, 2, _deep);
  p.rect(19, 12, 5, 1, _dark);
  p.rect(19, 15, 5, 1, _light);
  return p.px;
}

/// Stone: flat, a few cracks with a lit lip, chips and pits.
Uint32List _rockArt() {
  final p = _Page(32, 32, 43)..fill(_base);
  for (var k = 0; k < 3; k++) {
    var x = p.next(32), y = p.next(32);
    for (var i = 0; i < 9 + p.next(5); i++) {
      p.set(x, y, _dark);
      p.set(x + 1, y + 1, _light);
      x += 1;
      y += const [0, 1, 1, -1][p.next(4)];
    }
  }
  for (var k = 0; k < 5; k++) {
    final x = p.next(32), y = p.next(32);
    p.rect(x, y, 2, 2, _light);
    p.set(x + 2, y + 2, _dark);
  }
  for (var k = 0; k < 6; k++) {
    p.set(p.next(32), p.next(32), _deep);
  }
  return p.px;
}

/// A frond or a long leaf: a lit midrib up the middle, veins running
/// out and up from it either side.
Uint32List _frondArt() {
  final p = _Page(16, 32, 3)..fill(_base);
  for (var y = 0; y < 32; y++) {
    p.set(7, y, _light);
    p.set(8, y, _dark);
  }
  for (var row = 0; row < 32; row += 4) {
    for (var i = 1; i < 7; i++) {
      p.set(7 - i, row - i ~/ 2, _dark);
      p.set(8 + i, row - i ~/ 2, _dark);
    }
  }
  return p.px;
}

/// A blade of grass or a reed's leaf, root (the bottom) to tip (the
/// top): fine streaks along it, darkest at the root, a paler rib.
Uint32List _bladeArt() {
  const w = 16, h = 64;
  final px = Uint32List(w * h);
  for (var x = 0; x < w; x++) {
    final streak = ((x * 7 + 3) % 16) / 16 - 0.5;
    final rib = x == 7 || x == 8 ? 0.07 : 0.0;
    for (var y = 0; y < h; y++) {
      final up = 1 - y / (h - 1);
      final v =
          0.56 +
          0.42 * math.pow(up, 0.8) +
          streak * 0.13 * (0.5 + up / 2) +
          rib;
      final g = (v.clamp(0.0, 1.0) * 255).round();
      px[y * w + x] = 0xFF000000 | g << 16 | g << 8 | g;
    }
  }
  return px;
}

/// Every nature texture by id (`nt_...`).
final natureTextures = <String, RoomTexture>{
  'nt_leaf': RoomTexture.made('nt_leaf', 32, 32, _leafArt),
  'nt_needle': RoomTexture.made('nt_needle', 32, 32, _needleArt),
  'nt_bark': RoomTexture.made('nt_bark', 32, 32, _barkArt),
  'nt_rock': RoomTexture.made('nt_rock', 32, 32, _rockArt),
  'nt_frond': RoomTexture.made('nt_frond', 16, 32, _frondArt),
  'nt_blade': RoomTexture.made('nt_blade', 16, 64, _bladeArt),
  ...naturePhotoTextures,
  // (A hillside's cover: grass worn to earth and stones.)
  ...hillTextures,
};
