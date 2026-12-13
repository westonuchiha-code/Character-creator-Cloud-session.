/// The owner's photo textures on cars: character_kit's tiles (plastic,
/// rubber, enamel, leather, paper, board, cloth, metals) and the car
/// tiles made by tool/car_tiles.dart (tyre tread, vinyl, carpet, chequer
/// plate, carbon weave), as grain: grey structure the page painter
/// tints. As in rooms (room_kit's photo_tiles.dart) the grain is cut to
/// five flat steps and every colour reduced to 15 bits, so a photo reads
/// as banded pixel art.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show clothAt, metalLike, mixColor, photoTile;

import 'car_tiles.g.dart';

/// A photo tile's grain: [size] texels square, repeating.
class Grain {
  Grain._(this.id, this.size, double Function(int x, int y) raw)
    : _steps = _cut(size, raw);
  final String id;
  final int size;
  final Float32List _steps;

  /// The grain at ([x], [y]): -1 (darkest), -0.5, 0, 0.5 or 1.
  double at(int x, int y) => _steps[(y % size) * size + x % size];

  /// [color] with the grain at ([x], [y]): [swing] of the way to a dark
  /// of itself or to white.
  int tint(int color, int x, int y, [double swing = 0.12]) {
    final k = at(x, y) * swing;
    return k < 0
        ? mixColor(color, mixColor(color, 0xFF101014, 0.75), -k)
        : mixColor(color, 0xFFFFFFFF, k);
  }

  static Float32List _cut(int size, double Function(int x, int y) raw) {
    final n = size * size;
    final v = Float64List(n);
    var sum = 0.0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        sum += v[y * size + x] = raw(x, y);
      }
    }
    final mean = sum / n;
    var dev = 0.0;
    for (final a in v) {
      dev += (a - mean) * (a - mean);
    }
    final spread = math.max(1e-6, 2 * math.sqrt(dev / n));
    return Float32List.fromList([
      for (final a in v)
        (((a - mean) / spread).clamp(-1.0, 1.0) * 2).round() / 2,
    ]);
  }
}

final _grains = <String, Grain>{};

double _lum(int c) =>
    0.299 * (c >> 16 & 255) + 0.587 * (c >> 8 & 255) + 0.114 * (c & 255);

/// Metal tiles by a colour near their own (`metalLike` picks the
/// nearest).
const _metals = {'chrome': 0xFFAEA89E, 'gunmetal': 0xFF5F5A59};

/// The grain called [id]: a car tile ('tread', 'vinyl', 'carpet',
/// 'chequer', 'carbon'), a metal ('chrome', 'gunmetal'), one of
/// character_kit's material tiles ('plastic', 'rubber', 'enamel',
/// 'leather', 'paper', 'board', 'acrylic') or one of its cloths
/// ('jersey_dark_b', 'rib_navy'...).
Grain grain(String id) => _grains[id] ??= () {
  if (carTileData[id] case final data?) {
    final grey = base64Decode(data);
    final size = math.sqrt(grey.length).round();
    return Grain._(id, size, (x, y) => grey[y * size + x].toDouble());
  }
  if (_metals[id] case final near?) {
    final m = metalLike(near);
    return Grain._(id, 16, (x, y) => _lum(m.photo(x, y)));
  }
  if (photoTile(id) case final t?) {
    return Grain._(id, t.size, (x, y) => t.at(x, y));
  }
  if (clothAt(id, 0, 0) != null) {
    return Grain._(id, 32, (x, y) => clothAt(id, x, y)!);
  }
  throw ArgumentError('No photo tile "$id"');
}();

/// [c] in the PS1's 15 bits.
int to15(int c) {
  int ch(int v) => (v >> 3) * 255 ~/ 31;
  return (c & 0xFF000000) |
      ch(c >> 16 & 0xFF) << 16 |
      ch(c >> 8 & 0xFF) << 8 |
      ch(c & 0xFF);
}

/// [c] darker (k below 1) or lighter (above).
int shade(int c, double k) {
  int ch(int s) => (((c >> s) & 255) * k).round().clamp(0, 255);
  return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

/// Mixes two colours ([t] = 0: [a], 1: [b]).
int mix(int a, int b, double t) => mixColor(a, b, t.clamp(0.0, 1.0));

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// Ordered dither: whether the texel ([x], [y]) is on at [t] (0..1).
bool dither(int x, int y, double t) =>
    t * 16 > _bayer[(y & 3) * 4 + (x & 3)] + 0.5;
