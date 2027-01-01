/// What a fleshy slime is made of, worked out from where a point is on it
/// (in half its size), never from how its skin is laid out: so a brain's
/// folds and a piece of meat's muscles run on over every edge of every
/// shape, and its relief (spec.dart) and its picture (paint.dart) agree.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

double _hash(int x, int y, int z, int seed) {
  var h = x * 374761393 + y * 668265263 + z * 1274126177 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

double _ease(double t) => t * t * (3 - 2 * t);

/// Smooth noise through space, 0..1.
double fleshNoise(double x, double y, double z, int seed) {
  final x0 = x.floor(), y0 = y.floor(), z0 = z.floor();
  final fx = _ease(x - x0), fy = _ease(y - y0), fz = _ease(z - z0);
  double line(int j, int k) {
    final a = _hash(x0, j, k, seed), b = _hash(x0 + 1, j, k, seed);
    return a + (b - a) * fx;
  }

  double sheet(int k) {
    final a = line(y0, k), b = line(y0 + 1, k);
    return a + (b - a) * fy;
  }

  final a = sheet(z0), b = sheet(z0 + 1);
  return a + (b - a) * fz;
}

/// Ripples of one width crossing every way: where they cancel is a line that
/// winds about and never crosses itself, as the grooves of a brain do.
class _Ripples {
  _Ripples(int n, int seed, double across)
    : _at = [
        for (var i = 0; i < n; i++)
          () {
            // (Spread evenly over every way there is, each nudged.)
            final up = 1 - 2 * (i + 0.5) / n;
            final a = i * 2.39996 + 2 * _hash(i, 1, 0, seed);
            final r = math.sqrt(1 - up * up);
            return [
              r * math.cos(a) * math.pi / across,
              up * math.pi / across,
              r * math.sin(a) * math.pi / across,
              2 * math.pi * _hash(i, 2, 0, seed),
            ];
          }(),
      ];
  final List<List<double>> _at;

  double atV(Vector3 p) => at(p.x, p.y, p.z);

  double at(double x, double y, double z) {
    var s = 0.0;
    for (final w in _at) {
      s += math.cos(w[0] * x + w[1] * y + w[2] * z + w[3]);
    }
    return s * math.sqrt(2 / _at.length);
  }
}

final _folds = _Ripples(18, 11, 0.36);
final _dents = _Ripples(14, 23, 0.19);
final _threads = _Ripples(16, 37, 0.3);

/// A brain at [p]: how far out it is there, 0 in the bottom of a groove to 1
/// on top of a fold. It is in two halves, a deep split between them.
double brainFold(Vector3 p) {
  // (Wandering, so its folds are long and bent, not round.)
  final wx = 0.16 * math.sin(3.1 * p.y + 1.3), wy = 0.16 * math.sin(2.7 * p.z);
  final side = p.x < 0 ? 5.3 : 0.0;
  final f = _folds.at(p.x + wx + side, p.y + wy, p.z * 0.92);
  final fold = math.sqrt(1 - math.exp(-f * f * 4.2));
  final split = math.sqrt(1 - math.exp(-math.pow(p.x / 0.055, 2)));
  return fold * split;
}

/// The finer dents in a brain's folds (painted only): 0 in one to 1.
double brainDent(Vector3 p) {
  final f = _dents.at(p.x, p.y, p.z);
  return 1 - math.exp(-f * f * 30);
}

/// The fine red vessels lying over a brain: 1 on one.
double brainVessel(Vector3 p) {
  final f = _threads.at(
    p.x + 0.05 * math.sin(17 * p.y),
    p.y + 0.05 * math.sin(15 * p.z),
    p.z + 0.05 * math.sin(16 * p.x),
  );
  final much = fleshNoise(p.x * 2.1 + 9, p.y * 2.1, p.z * 2.1, 5);
  final w = 0.085 + 0.11 * ((much - 0.4) / 0.4).clamp(0.0, 1.0);
  return much < 0.36 ? 0 : math.exp(-math.pow(f / w, 2).toDouble());
}

/// How far out bare flesh hangs at [p]: soft bulges, 0 in a fold between them
/// to 1.
double rawBulge(Vector3 p) {
  final a = fleshNoise(p.x * 2.3, p.y * 2.9, p.z * 2.3, 81);
  final b = fleshNoise(p.x * 5.1, p.y * 6.3, p.z * 5.1, 82);
  return (0.5 + 1.25 * (a - 0.5) + 0.4 * (b - 0.5)).clamp(0.0, 1.0);
}

/// The fine wrinkles in it (painted only): 0 in one to 1.
double rawCrease(Vector3 p) {
  final wx = fleshNoise(p.x * 3, p.y * 3, p.z * 3, 83);
  final f = fleshNoise(
    p.x * 5 + wx * 3,
    p.y * 17 + wx * 5,
    p.z * 5 + wx * 3,
    84,
  );
  return 1 - math.exp(-math.pow((f - 0.5) / 0.07, 2).toDouble());
}

/// The muscle at a place in a piece of meat: which one ([id]), how far in it
/// is from the fat between it and the next ([gap], 0 in the middle of the
/// fat), and the way its grain runs.
typedef Muscle = ({int id, double gap, Vector3 grain});

const _cell = 1.04;

/// The lowest layer of muscles whose middles are all over the ground.
const _ground = 3;

/// The muscle at [p0].
Muscle muscleAt(Vector3 p0) {
  // (The fat between them wanders.)
  double w(int s) =>
      0.34 * (fleshNoise(p0.x * 1.9, p0.y * 1.9, p0.z * 1.9, s) - 0.5) +
      0.09 * (fleshNoise(p0.x * 6, p0.y * 6, p0.z * 6, s + 3) - 0.5);
  final x = (p0.x + w(41)) / _cell + 7.3;
  final y = (p0.y + w(42)) / _cell + 3.1;
  final z = (p0.z + w(43)) / _cell + 5.7;
  final x0 = x.floor(), y0 = y.floor(), z0 = z.floor();
  var d1 = 1e9, d2 = 1e9, id = 0;
  var n1 = Vector3.zero(), n2 = Vector3.zero();
  for (var i = x0 - 1; i <= x0 + 1; i++) {
    // (None rooted under the ground: the tip of one would poke up through its
    // foot, a little loop of fat round it.)
    for (var j = math.max(y0 - 1, _ground); j <= y0 + 1; j++) {
      for (var k = z0 - 1; k <= z0 + 1; k++) {
        final dx = i + 0.15 + 0.7 * _hash(i, j, k, 51) - x;
        final dy = j + 0.15 + 0.7 * _hash(i, j, k, 52) - y;
        final dz = k + 0.15 + 0.7 * _hash(i, j, k, 53) - z;
        final d = math.sqrt(dx * dx + dy * dy + dz * dz);
        if (d < d1) {
          d2 = d1;
          n2 = n1;
          d1 = d;
          n1 = Vector3(dx, dy, dz);
          id = (i * 31 + j * 17 + k * 7) & 0xFFFF;
        } else if (d < d2) {
          d2 = d;
          n2 = Vector3(dx, dy, dz);
        }
      }
    }
  }
  final a = 2 * math.pi * _hash(id, 1, 0, 61), up = _hash(id, 2, 0, 61) - 0.5;
  return (
    id: id,
    // (Twice as far as the middle of the fat is from there.)
    gap: (d2 * d2 - d1 * d1) / math.max(1e-6, (n1 - n2).length),
    grain: Vector3(math.cos(a), up * 1.2, math.sin(a))..normalize(),
  );
}

/// The muscle at [p] on a skin that runs along [e1] and [e2] there (at right
/// angles, one long): its [gap] as measured on the skin (finer still
/// where the two all but run together). A sheet of fat lying
/// along the skin, cut flat by it, would show as a wide bare patch; so every
/// seam is as wide as the rest, however it lies.
Muscle muscleOn(Vector3 p, Vector3 e1, Vector3 e2) {
  final m = muscleAt(p);
  // (In the middle of a muscle there is no seam to measure.)
  if (m.gap > 0.5) return m;
  const e = 0.03;
  double off(Vector3 way) {
    final o = muscleAt(p + way * e);
    return ((o.id == m.id ? o.gap : -o.gap) - m.gap) / e;
  }

  final a = off(e1), b = off(e2);
  final slope = math.sqrt(a * a + b * b) * _cell / 2;
  // (Gone altogether where the two all but run together.)
  final cut = _ease(((slope - 0.3) / 0.5).clamp(0.0, 1.0));
  final gap = m.gap / math.max(0.02, math.min(1.0, slope) * cut);
  return (id: m.id, gap: gap, grain: m.grain);
}

/// The grain of a muscle at [p], running along [grain]: -1 to 1 across its
/// fibres.
double muscleFibre(Vector3 p, Vector3 grain) =>
    _dents.atV(_drawn(p, grain, 3.4, 0.3)) / 2;

/// The fat marbled through it on a skin that runs along [e1] and [e2]: 1 on a
/// thread of it, fine lines with the grain and short ones across, here and
/// there; as fine where a thread lies along the skin as where it crosses it.
double marbling(Vector3 p, Vector3 grain, Vector3 e1, Vector3 e2) {
  double line(double Function(Vector3) field, double w) {
    final f = field(p);
    if (f.abs() > 2.2 * w) return 0;
    const e = 0.008;
    final a = (field(p + e1 * e) - f) / e, b = (field(p + e2 * e) - f) / e;
    // (9: how fast these fields run where nothing is odd.)
    final slope = (math.sqrt(a * a + b * b) / 9).clamp(0.05, 1.0);
    return math.exp(-math.pow(f / slope / w, 2).toDouble());
  }

  double ease(double x) => _ease(x.clamp(0.0, 1.0));
  final some = ease(
    (fleshNoise(p.x * 3.7, p.y * 3.7, p.z * 3.7, 66) - 0.3) / 0.25,
  );
  final other = ease(
    (fleshNoise(p.x * 4.3, p.y * 4.3, p.z * 4.3, 65) - 0.42) / 0.2,
  );
  return math.max(
    some <= 0
        ? 0.0
        : some * line((q) => _threads.atV(_drawn(q, grain, 1.5, 0.5)), 0.13),
    other <= 0
        ? 0.0
        : other * line((q) => _folds.atV(_drawn(q, grain, 0.75, 1.9)), 0.11),
  );
}

/// [p] with what is along [g] scaled by [along], the rest by [across].
Vector3 _drawn(Vector3 p, Vector3 g, double across, double along) =>
    p * across + g * (p.dot(g) * (along - across));

/// How far out a piece of meat is at a [Muscle]'s [gap]: 0 in the fat to 1 on
/// the swell of a muscle.
double muscleSwell(double gap) =>
    math.sqrt(1 - math.exp(-math.pow(gap / 0.2, 2)));
