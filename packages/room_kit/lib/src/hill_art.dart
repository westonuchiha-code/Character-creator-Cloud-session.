/// A hillside's cover, from the owner's photo grounds (park grass, bare
/// earth, stony gravel: nature_photos.dart): the grass worn through to
/// earth in soft patches, stones showing in the earth, each meeting the
/// next along a frayed line (as the terrain's own grounds meet), never
/// along a mesh's triangles. 32 texels a metre, as the terrain.
///
/// * `nt_hill`: a hill's top, 8 m square, tiling both ways.
/// * `nt_hillbank`: a bank from its top (v 0: grass) down to its foot
///   (v 1: bare earth and stones), 8 m along, tiling along only.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'finishes.dart';
import 'skater_art.dart' show RoomTexture;

const _size = 256;

double _hash(int a, int b, int seed) {
  var h = (a * 374761393 + b * 668265263 + seed * 1274126177) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 0xffff;
}

/// Smooth noise at ([x], [y]) texels, [cell] texels a bump, wrapping
/// every [_size] across (and down, where [wrapY]).
double _noise(double x, double y, int cell, int seed, {bool wrapY = true}) {
  final n = _size ~/ cell;
  final fx = x / cell, fy = y / cell;
  final ix = fx.floor(), iy = fy.floor();
  double s(double t) => t * t * (3 - 2 * t);
  final tx = s(fx - ix), ty = s(fy - iy);
  double at(int a, int b) => _hash(a % n, wrapY ? b % n : b, seed);
  final top = at(ix, iy) * (1 - tx) + at(ix + 1, iy) * tx;
  final low = at(ix, iy + 1) * (1 - tx) + at(ix + 1, iy + 1) * tx;
  return top * (1 - ty) + low * ty;
}

Uint32List _hill({required bool bank}) {
  final grass = roomFinish('phGrass', FinishUse.floor).pixels();
  final earth = roomFinish('phEarth', FinishUse.floor).pixels();
  final stones = roomFinish('phStones', FinishUse.floor).pixels();
  final px = Uint32List(_size * _size);
  for (var y = 0; y < _size; y++) {
    for (var x = 0; x < _size; x++) {
      final tile = (y % 64) * 64 + x % 64;
      double n(int cell, int seed) =>
          _noise(x + 0.5, y + 0.5, cell, seed, wrapY: !bank);
      // (How bare the ground is here: wide soft shapes, their edges
      // wandering; each texel its own grain, so an edge frays.)
      var bare = n(64, 3) * 0.62 + n(32, 5) * 0.28 + n(16, 7) * 0.1;
      if (bank) {
        // (Down the bank: its top grass, its foot bare, the line
        // between them wandering along it.)
        final v = y / (_size - 1);
        final line = 0.6 + 0.2 * (_noise(x + 0.5, 0, 32, 11) - 0.5) * 2;
        bare = bare * 0.82 + (v - line) * 1.9;
        // (Its top edge all grass: it meets the hill's own.)
        bare -= math.max(0.0, 0.12 - v) * 4;
      }
      final fray = (_hash(x, y, 13) - 0.5) * 0.09;
      final int c;
      if (bare + fray < 0.6) {
        c = grass[tile];
      } else if (bare + fray > 0.7 && n(16, 17) + fray > 0.62) {
        c = stones[tile];
      } else {
        c = earth[tile];
      }
      px[y * _size + x] = c;
    }
  }
  return px;
}

/// The hillside textures by id, spread into the nature textures.
final hillTextures = <String, RoomTexture>{
  'nt_hill': RoomTexture.made(
    'nt_hill',
    _size,
    _size,
    () => _hill(bank: false),
  ),
  'nt_hillbank': RoomTexture.made(
    'nt_hillbank',
    _size,
    _size,
    () => _hill(bank: true),
  ),
};
