/// A painter for baked things' pictures (cookie_art.dart): grey light
/// steps over a base, tinted by the part's colour (a colourway turns a
/// biscuit darker or the chocolate white), cut to flat steps with
/// dithered edges and 15-bit colour like the money's and the packs'.
/// Value noise for crumb and bake colour, the owner's photo tiles for
/// grain.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'bake_geo.dart' show bkHash;
import 'pack_art.dart' show to15;
import 'photo_tiles.dart';
import 'skater_art.dart' show RoomTexture;

/// How light each texel is against the base (-1 darkest, 0 the base, 1
/// lightest).
class BkPaint {
  BkPaint(this.w, this.h) : l = Float32List(w * h);
  final int w, h;
  final Float32List l;

  int _i(int x, int y) => (y % h + h) % h * w + (x % w + w) % w;
  void add(int x, int y, double v) => l[_i(x, y)] += v;
  void put(int x, int y, double v) => l[_i(x, y)] = v;
  double at(int x, int y) => l[_i(x, y)];

  /// [f] added at every texel (u, v in 0..1 over the picture).
  void each(double Function(int x, int y, double u, double v) f) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        l[y * w + x] += f(x, y, (x + 0.5) / w, (y + 0.5) / h);
      }
    }
  }

  /// A photo tile's grain over everything, [k] strong.
  void grain(String photo, double k) {
    final p = roomPhotos[photo];
    if (p == null) return;
    each((x, y, _, _) => p.at(x, y) * k);
  }

  /// Specks: about [n] in 100 texels, each lighter or darker by up to
  /// [k] (a crumb's air holes and toasted bits).
  void specks(int seed, double n, double k) {
    each((x, y, _, _) {
      final h = bkHash(x, y, seed) % 1000;
      if (h >= n * 10) return 0;
      return (h.isEven ? 1 : -1) * k * (0.5 + (h % 7) / 12);
    });
  }

  /// A soft round blob of [v] at ([cx], [cy]) [r] texels across.
  void blob(double cx, double cy, double r, double v) {
    for (var y = (cy - r).floor(); y <= (cy + r).ceil(); y++) {
      for (var x = (cx - r).floor(); x <= (cx + r).ceil(); x++) {
        final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy)) / r;
        if (d < 1) add(x, y, v * (1 - d * d));
      }
    }
  }
}

/// Smooth value noise at ([x], [y]) (cells [cell] texels), -1..1,
/// tiling every [period] cells.
double bkNoise(double x, double y, double cell, int seed, {int period = 64}) {
  final fx = x / cell, fy = y / cell;
  final ix = fx.floor(), iy = fy.floor();
  final tx = fx - ix, ty = fy - iy;
  double c(int a, int b) =>
      (bkHash(a % period, b % period, seed) % 2000) / 1000 - 1;
  double s(double t) => t * t * (3 - 2 * t);
  final a = c(ix, iy) + (c(ix + 1, iy) - c(ix, iy)) * s(tx);
  final b = c(ix, iy + 1) + (c(ix + 1, iy + 1) - c(ix, iy + 1)) * s(tx);
  return a + (b - a) * s(ty);
}

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const _step = 1 / 8;

int _lit(int c, double v) {
  int ch(int s) {
    final a = c >> s & 255;
    final o = v < 0 ? a * (1 + v * 0.8) : a + (255 - a) * v * 0.8;
    return o.round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A grey picture [id] [w] × [h], painted by [paint] round a grey of
/// [base] (0..255).
RoomTexture bkPic(
  String id,
  int w,
  int h,
  int base,
  void Function(BkPaint p) paint,
) => RoomTexture.made(id, w, h, () {
  final p = BkPaint(w, h);
  paint(p);
  final g = 0xFF000000 | base << 16 | base << 8 | base;
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final d = (_bayer[(y & 3) * 4 + (x & 3)] / 15 - 0.5) * _step * 0.6;
      final q = ((p.l[i] + d) / _step).round() * _step;
      px[i] = to15(_lit(g, q.clamp(-1.0, 1.0)));
    }
  }
  return px;
});
