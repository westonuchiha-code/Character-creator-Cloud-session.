// The land a road is raced over, made from the road: a smooth sheet
// stretched between the road's own legs and the country round them, broken
// into a drop on the road's low side and a cut face on its high one, with
// hills beyond. Pure Dart.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// A point of a road's middle line: where, how high, how far along.
typedef RoadPoint = ({double x, double z, double y, double s});

class LandShape {
  const LandShape({
    this.shoulder = 1.3,
    this.cliff = 11,
    this.over = 3.2,
    this.reach = 20,
    this.hills = 2.2,
    this.hillsFrom = 14,
    this.rim = 15,
  });

  /// How far past the road's edge the ground stays level with it.
  final double shoulder;

  /// The first [over] metres past the shoulder climb or fall as far as the
  /// sheet does in its first [cliff] metres; by [reach] the two agree.
  final double cliff, over, reach;

  /// Long swells in the open ground (metres; none short: the kit draws land
  /// that hardly bends with a quarter of the triangles), none nearer the road than half
  /// [hillsFrom].
  final double hills, hillsFrom;

  /// How high the cliffs stand that shut the area in, 14 to 20 m from its
  /// outside: too steep to drive up, so its edge is never reached or seen.
  final double rim;
}

class Land {
  Land(this.nx, this.nz, this.x0, this.z0, this.step)
    : height = Float32List(nx * nz),
      off = Float32List(nx * nz),
      near = Int32List(nx * nz);

  final int nx, nz;

  /// The first point, and how far apart they are (metres).
  final double x0, z0, step;
  final Float32List height;

  /// How far each point is from the road's middle line (up to 60 m), and
  /// which of its points it is nearest (-1: none).
  final Float32List off;
  final Int32List near;

  double at(double x, double z) => _sample(height, x, z);

  double _sample(Float32List of, double x, double z) {
    final fx = ((x - x0) / step).clamp(0.0, nx - 1.001);
    final fz = ((z - z0) / step).clamp(0.0, nz - 1.001);
    final i = fx.floor(), j = fz.floor();
    final u = fx - i, v = fz - j, p = j * nx + i;
    return (of[p] * (1 - u) + of[p + 1] * u) * (1 - v) +
        (of[p + nx] * (1 - u) + of[p + nx + 1] * u) * v;
  }

  /// Shapes it round [road] ([half] metres wide each side), with [country]
  /// giving the height of the area's outside edge; [hold] fixes the height
  /// of other places (null: free); [steep] how much of its drop and cut
  /// there is, 0 to 1, so many metres along the road (null: all).
  void shape(
    List<RoadPoint> road,
    double half,
    double Function(double x, double z) country, {
    LandShape shape = const LandShape(),
    double? Function(double x, double z)? hold,
    double Function(double s)? steep,
    int seed = 3,
  }) {
    const far = 60.0;
    off.fillRange(0, off.length, far);
    near.fillRange(0, near.length, -1);
    final r = (far / step).ceil();
    for (var k = 0; k < road.length; k++) {
      final p = road[k];
      final ci = ((p.x - x0) / step).round(), cj = ((p.z - z0) / step).round();
      for (var j = math.max(0, cj - r); j <= math.min(nz - 1, cj + r); j++) {
        final dz = z0 + j * step - p.z;
        for (var i = math.max(0, ci - r); i <= math.min(nx - 1, ci + r); i++) {
          final dx = x0 + i * step - p.x;
          final d2 = dx * dx + dz * dz;
          final q = j * nx + i;
          if (d2 < off[q] * off[q]) {
            off[q] = math.sqrt(d2);
            near[q] = k;
          }
        }
      }
    }
    // How far off the next leg is (a stretch of the road over 40 m along
    // from the nearest): half way between two the land must not tear.
    final next = Float32List(nx * nz)..fillRange(0, nx * nz, far);
    final whole = road.last.s;
    final round =
        (road.first.x - road.last.x).abs() +
            (road.first.z - road.last.z).abs() <
        2;
    for (var k = 0; k < road.length; k += 2) {
      final p = road[k];
      final ci = ((p.x - x0) / step).round(), cj = ((p.z - z0) / step).round();
      for (var j = math.max(0, cj - r); j <= math.min(nz - 1, cj + r); j++) {
        final dz = z0 + j * step - p.z;
        for (var i = math.max(0, ci - r); i <= math.min(nx - 1, ci + r); i++) {
          final q = j * nx + i;
          final dx = x0 + i * step - p.x;
          final d2 = dx * dx + dz * dz;
          if (d2 >= next[q] * next[q] || near[q] < 0) continue;
          var along = (road[near[q]].s - p.s).abs();
          if (round) along = math.min(along, whole - along);
          if (along > 40) next[q] = math.sqrt(d2);
        }
      }
    }
    // The sheet: fixed at the road and round the outside, as smooth as it
    // goes between (each point the mean of its neighbours), from coarse to
    // fine.
    Float32List? sheet;
    var sw = 0, sh = 0;
    for (final skip in [16, 8, 4, 2, 1]) {
      final w = (nx - 1) ~/ skip + 1, h = (nz - 1) ~/ skip + 1;
      final next = Float32List(w * h);
      final fixed = Uint8List(w * h);
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          final int q =
              math.min(nz - 1, j * skip) * nx + math.min(nx - 1, i * skip);
          final x = x0 + (q % nx) * step, z = z0 + (q ~/ nx) * step;
          final held = off[q] <= half + shape.shoulder + (skip - 1) * step * 0.5
              ? road[near[q]].y
              : i == 0 || j == 0 || i == w - 1 || j == h - 1
              ? country(x, z)
              : hold?.call(x, z);
          if (held != null) {
            next[j * w + i] = held;
            fixed[j * w + i] = 1;
          } else if (sheet == null) {
            next[j * w + i] = country(x, z);
          } else {
            final fi = math.min(sw - 1.001, i / 2),
                fj = math.min(sh - 1.001, j / 2);
            final a = fi.floor(), b = fj.floor();
            final u = fi - a, v = fj - b, p = b * sw + a;
            next[j * w + i] =
                (sheet[p] * (1 - u) + sheet[p + 1] * u) * (1 - v) +
                (sheet[p + sw] * (1 - u) + sheet[p + sw + 1] * u) * v;
          }
        }
      }
      final passes = skip == 16 ? 600 : (skip > 2 ? 220 : 90);
      for (var n = 0; n < passes; n++) {
        for (var j = 1; j < h - 1; j++) {
          for (var i = 1; i < w - 1; i++) {
            final p = j * w + i;
            if (fixed[p] == 1) continue;
            final mean =
                (next[p - 1] + next[p + 1] + next[p - w] + next[p + w]) / 4;
            next[p] += (mean - next[p]) * 1.6;
          }
        }
      }
      sheet = next;
      sw = w;
      sh = h;
    }
    final flat = sheet!;
    double smooth(double t) {
      final u = t.clamp(0.0, 1.0);
      return u * u * (3 - 2 * u);
    }

    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final q = j * nx + i;
        final x = x0 + i * step, z = z0 + j * step;
        final d = off[q] - half - shape.shoulder;
        if (d <= 0) {
          height[q] = road[near[q]].y;
          continue;
        }
        var y = flat[q];
        if (d < shape.reach) {
          // Read the sheet further out than here: the first metres take
          // all it does further on.
          final far = d < shape.over
              ? shape.cliff * smooth(d / shape.over)
              : shape.cliff +
                    (shape.reach - shape.cliff) *
                        (d - shape.over) /
                        (shape.reach - shape.over);
          final n = road[near[q]];
          final to =
              d +
              (far - d) *
                  smooth((next[q] - off[q]) / 10) *
                  (steep?.call(n.s) ?? 1);
          final l = math.max(0.01, off[q]);
          y = _sample(
            flat,
            x + (x - n.x) / l * (to - d),
            z + (z - n.z) / l * (to - d),
          );
        }
        if (shape.hills > 0) {
          final open = smooth(
            (d - shape.hillsFrom * 0.5) / (shape.hillsFrom * 0.5),
          );
          if (open > 0) {
            y += open * shape.hills * _noise(x / 46, z / 46, seed) * 1.6;
          }
        }
        if (shape.rim > 0) {
          final edge =
              math.min(math.min(i, nx - 1 - i), math.min(j, nz - 1 - j)) * step;
          final at = edge - 14 - 5 * _noise(x / 31, z / 31, seed + 7);
          if (at < 6) {
            y +=
                shape.rim *
                (1 - (at / 6).clamp(0.0, 1.0)) *
                (1 + 0.35 * _noise(x / 17, z / 17, seed + 8)) *
                smooth((d - 14) / 10);
          }
        }
        height[q] = y;
      }
    }
  }
}

double _hash(int x, int z, int seed) {
  var h = x * 374761393 + z * 668265263 + seed * 1442695041;
  h = (h ^ (h >> 13)) * 1274126177 & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0x7FFF - 1;
}

/// Smooth noise, -1 to 1.
double _noise(double x, double z, int seed) {
  final i = x.floor(), j = z.floor();
  double e(double t) => t * t * (3 - 2 * t);
  final u = e(x - i), v = e(z - j);
  final a = _hash(i, j, seed), b = _hash(i + 1, j, seed);
  final c = _hash(i, j + 1, seed), d = _hash(i + 1, j + 1, seed);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}

double landNoise(double x, double z, int seed) => _noise(x, z, seed);
