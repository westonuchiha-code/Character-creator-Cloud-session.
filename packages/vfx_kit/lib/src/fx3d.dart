// EXPERIMENT (for the owner to judge; no screen or file format yet): four
// battle effects as real 3D instead of flipbooks, in three ways from the
// same timing:
//
// - points ([fx3dPoints]): glowing points in the world. Drawn as small
//   cubes snapped to a grid they are the voxel version ([voxelize]); drawn
//   as camera-facing glow quads they are the 3D particle version.
// - shapes ([fx3dShapes]): low-poly meshes (ribbons, cones, rings,
//   crystals, shells) with glowing colours.
//
// Pure Dart, engine-agnostic: metres, y up, the origin on the ground at
// the target's feet, time in seconds. `tool/vfx3d_sheet_test.dart` in the
// Character Creator draws them with engine3d.
import 'dart:math' as math;
import 'dart:typed_data';

/// The four effects tried in 3D.
enum Fx3dKind {
  /// Bolts striking down onto the target, a shock ring and sparks.
  lightning,

  /// A spiky ball of fire bursting in front of the chest, embers.
  fireBurst,

  /// Ice crystals erupting from the ground round the target, then
  /// shattering.
  iceShards,

  /// A glowing magic circle on the ground with a turning star (loops).
  magicCircle,
}

/// How long each lasts (the magic circle loops over this).
double fx3dDuration(Fx3dKind k) => switch (k) {
  Fx3dKind.lightning => 0.6,
  Fx3dKind.fireBurst => 0.5,
  Fx3dKind.iceShards => 1.0,
  Fx3dKind.magicCircle => 1.2,
};

/// A glowing point: where, how big (radius, metres), its colour
/// (0xAARRGGBB; alpha = how strongly it glows).
class Fx3dPoint {
  const Fx3dPoint(this.x, this.y, this.z, this.size, this.argb);
  final double x, y, z, size;
  final int argb;
}

/// A cube of a voxel effect: grid cell (i, j, k), each cell `cell` metres.
class Fx3dVoxel {
  const Fx3dVoxel(this.i, this.j, this.k, this.argb);
  final int i, j, k;
  final int argb;
}

/// A triangle of a shape effect: corners (x, y, z three times), a colour
/// per corner, how opaque it is (0..1) and whether light shades it
/// (crystals) or it glows evenly.
class Fx3dTri {
  Fx3dTri(this.p, this.colours, {this.opacity = 1, this.lit = false});
  final Float64List p;
  final List<int> colours;
  final double opacity;
  final bool lit;
}

// ---- small helpers ---------------------------------------------------------

class _V {
  const _V(this.x, this.y, this.z);
  final double x, y, z;
  _V operator +(_V o) => _V(x + o.x, y + o.y, z + o.z);
  _V operator -(_V o) => _V(x - o.x, y - o.y, z - o.z);
  _V operator *(double s) => _V(x * s, y * s, z * s);
  double get length => math.sqrt(x * x + y * y + z * z);
  _V get unit => this * (1 / (length + 1e-12));
  _V cross(_V o) => _V(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
}

int _lerpC(int a, int b, double f) {
  f = f.clamp(0.0, 1.0);
  int ch(int s) {
    final x = (a >> s) & 0xFF, y = (b >> s) & 0xFF;
    return (x + (y - x) * f).round() << s;
  }

  return ch(24) | ch(16) | ch(8) | ch(0);
}

/// Colour along [keys] (evenly spaced) at [f] 0..1.
int _ramp(List<int> keys, double f) {
  f = f.clamp(0.0, 1.0) * (keys.length - 1);
  final i = f.floor().clamp(0, keys.length - 2);
  return _lerpC(keys[i], keys[i + 1], f - i);
}

int _fade(int c, double a) =>
    ((((c >> 24) & 0xFF) * a.clamp(0.0, 1.0)).round() << 24) | (c & 0xFFFFFF);

double _ease(double f) => 1 - math.pow(1 - f.clamp(0.0, 1.0), 3).toDouble();

/// Even directions round a sphere.
List<_V> _sphereDirs(int n, {double jitter = 0, int seed = 1}) {
  final r = math.Random(seed);
  final out = <_V>[];
  for (var i = 0; i < n; i++) {
    final y = 1 - 2 * (i + 0.5) / n;
    final rad = math.sqrt(1 - y * y);
    final a =
        i * math.pi * (3 - math.sqrt(5)) + (r.nextDouble() - 0.5) * jitter;
    out.add(_V(math.cos(a) * rad, y, math.sin(a) * rad));
  }
  return out;
}

// ---- lightning --------------------------------------------------------------

const _strikes = [(0.0, 0.12, 11), (0.1, 0.1, 12), (0.2, 0.16, 13)];

/// A bolt's path, top to the ground, plus one branch.
(List<_V>, List<_V>) _boltPath(int seed) {
  final r = math.Random(seed);
  const n = 12;
  final top = _V(
    (r.nextDouble() - 0.5) * 0.6,
    2.7,
    (r.nextDouble() - 0.5) * 0.6,
  );
  final main = <_V>[];
  for (var i = 0; i <= n; i++) {
    final f = i / n;
    final j = i == 0 || i == n ? 0.0 : 0.32 * (1 - f * 0.6);
    main.add(
      _V(
        top.x * (1 - f) + (r.nextDouble() - 0.5) * j,
        top.y * (1 - f),
        top.z * (1 - f) + (r.nextDouble() - 0.5) * j,
      ),
    );
  }
  final at = 4 + r.nextInt(3);
  final dir = _V(r.nextBool() ? 1 : -1, -1.1, (r.nextDouble() - 0.5)).unit;
  final branch = <_V>[main[at]];
  for (var i = 1; i <= 4; i++) {
    branch.add(
      branch.last +
          dir * 0.18 +
          _V((r.nextDouble() - 0.5) * 0.12, 0, (r.nextDouble() - 0.5) * 0.12),
    );
  }
  return (main, branch);
}

class _Spark {
  _Spark(this.p, this.v, this.born, this.life);
  final _V p, v;
  final double born, life;
  _V at(double age, {double g = -9, double drag = 0}) {
    final f = drag > 0 ? (1 - math.exp(-drag * age)) / drag : age;
    return p + v * f + _V(0, 0.5 * g * age * age, 0);
  }
}

List<_Spark> _sparks(
  int n,
  int seed,
  _V from,
  double lo,
  double hi, {
  double born = 0,
  double life = 0.5,
  bool up = true,
}) {
  final r = math.Random(seed);
  final out = <_Spark>[];
  for (var i = 0; i < n; i++) {
    final a = r.nextDouble() * 2 * math.pi;
    final el = up
        ? 0.3 + r.nextDouble() * 1.1
        : (r.nextDouble() - 0.5) * math.pi;
    final s = lo + (hi - lo) * r.nextDouble();
    out.add(
      _Spark(
        from,
        _V(
              math.cos(a) * math.cos(el),
              math.sin(el),
              math.sin(a) * math.cos(el),
            ) *
            s,
        born,
        life * (0.7 + 0.3 * r.nextDouble()),
      ),
    );
  }
  return out;
}

final _boltSparks = _sparks(
  26,
  3,
  const _V(0, 0.05, 0),
  1.6,
  3.6,
  born: 0.02,
  life: 0.5,
);

// ---- fire burst ---------------------------------------------------------------

const _burstAt = _V(0, 1.15, 0.35);
final _spikeDirs = _sphereDirs(22, jitter: 0.5, seed: 5);
final _spikeLen = [
  for (var i = 0; i < 22; i++) 0.42 + 0.22 * math.Random(40 + i).nextDouble(),
];
final _coreDirs = _sphereDirs(60, seed: 2);
final _embers = _sparks(
  30,
  7,
  _burstAt,
  2.5,
  4.5,
  born: 0.03,
  life: 0.45,
  up: false,
);
const _fire = [0xFFFFFFF0, 0xFFFFE070, 0xFFFF9028, 0xFFD83010, 0xFF581008];

/// Spike length scale over time: snaps out, holds, shrinks.
double _spikeGrow(double t) => t < 0.08
    ? _ease(t / 0.08)
    : t < 0.25
    ? 1.0
    : math.max(0, 1 - (t - 0.25) / 0.22);

// ---- ice ----------------------------------------------------------------------

class _Crystal {
  _Crystal(
    this.base,
    this.axis,
    this.length,
    this.radius,
    this.start,
    this.seed,
  );
  final _V base, axis;
  final double length, radius, start;
  final int seed;
}

final List<_Crystal> _crystals = () {
  final r = math.Random(21);
  final out = <_Crystal>[];
  for (var i = 0; i < 8; i++) {
    final a = i / 8 * 2 * math.pi + r.nextDouble() * 0.5;
    final d = 0.25 + 0.3 * r.nextDouble();
    final tilt = 0.2 + 0.45 * r.nextDouble();
    out.add(
      _Crystal(
        _V(math.cos(a) * d, -0.05, math.sin(a) * d),
        _V(
          math.cos(a) * math.sin(tilt),
          math.cos(tilt),
          math.sin(a) * math.sin(tilt),
        ),
        0.65 + 0.6 * r.nextDouble(),
        0.07 + 0.05 * r.nextDouble(),
        0.03 * i,
        100 + i,
      ),
    );
  }
  return out;
}();
const _shatter = 0.62;
const _ice = [0xFFFFFFFF, 0xFFC8F0FF, 0xFF70C0F0, 0xFF3880D0];

double _crystalGrow(_Crystal c, double t) => _ease((t - c.start) / 0.14);

double _frost(double t) => t < 0.15
    ? t / 0.15
    : t > 0.75
    ? math.max(0, 1 - (t - 0.75) / 0.25)
    : 1.0;

/// Where the chunks of a shattered crystal are [age] seconds after.
List<(_V, _V)> _chunks(_Crystal c, double age, int n) {
  final r = math.Random(c.seed);
  final side = c.axis.cross(const _V(0, 1, 0.01)).unit;
  final out = <(_V, _V)>[];
  for (var i = 0; i < n; i++) {
    final from = c.base + c.axis * (c.length * (i + 0.5) / n);
    final v =
        (side * ((r.nextDouble() - 0.5) * 3) +
            _V(c.axis.x, 0.6, c.axis.z) * (1 + r.nextDouble())) *
        1.2;
    final p = from + v * age + _V(0, -4.9 * age * age, 0);
    out.add((p, _V(math.cos(age * 9 + i), math.sin(age * 7 + i), 0.4).unit));
  }
  return out;
}

// ---- magic circle ---------------------------------------------------------------

const _gold = [0xFFFFFFE0, 0xFFFFE070, 0xFFFFB030, 0xFFC06010];

double _turn(double t) => t / fx3dDuration(Fx3dKind.magicCircle) * math.pi / 3;

/// The star's corners at time [t] (turns 60 degrees a loop: seamless).
List<_V> _star(double t, double r) => [
  for (var i = 0; i < 6; i++)
    _V(
      math.cos(_turn(t) + i * math.pi / 3) * r,
      0.02,
      math.sin(_turn(t) + i * math.pi / 3) * r,
    ),
];

double _pulse(double t) =>
    0.8 + 0.2 * math.sin(t / fx3dDuration(Fx3dKind.magicCircle) * 4 * math.pi);

// ---- points -----------------------------------------------------------------

void _line(List<Fx3dPoint> out, _V a, _V b, double step, double size, int c) {
  final d = b - a, n = math.max(1, (d.length / step).ceil());
  for (var i = 0; i <= n; i++) {
    final p = a + d * (i / n);
    out.add(Fx3dPoint(p.x, p.y, p.z, size, c));
  }
}

void _ring(
  List<Fx3dPoint> out,
  double r,
  double y,
  double step,
  double size,
  int c,
) {
  final n = math.max(6, (2 * math.pi * r / step).ceil());
  for (var i = 0; i < n; i++) {
    final a = i / n * 2 * math.pi;
    out.add(Fx3dPoint(math.cos(a) * r, y, math.sin(a) * r, size, c));
  }
}

/// The glowing points of [k] at [t] seconds.
List<Fx3dPoint> fx3dPoints(Fx3dKind k, double t) {
  final out = <Fx3dPoint>[];
  switch (k) {
    case Fx3dKind.lightning:
      for (final (at, life, seed) in _strikes) {
        final age = t - at;
        if (age < 0 || age > life) continue;
        final (main, branch) = _boltPath(seed);
        final a = 1 - 0.5 * age / life;
        for (var i = 0; i + 1 < main.length; i++) {
          _line(
            out,
            main[i],
            main[i + 1],
            0.1,
            0.09,
            _fade(0xFFFFE870, 0.32 * a),
          );
          _line(out, main[i], main[i + 1], 0.04, 0.03, 0xFFFFF8D0);
        }
        for (var i = 0; i + 1 < branch.length; i++) {
          _line(
            out,
            branch[i],
            branch[i + 1],
            0.05,
            0.025,
            _fade(0xFFFFF8C0, a),
          );
        }
      }
      if (t < 0.4) {
        final f = t / 0.4;
        _ring(
          out,
          0.15 + 1.1 * _ease(f),
          0.03,
          0.07,
          0.035,
          _fade(0xFFFFF0A0, 1 - f),
        );
        if (t < 0.3) {
          for (final r in [0.05, 0.14]) {
            _ring(out, r, 0.03, 0.05, 0.05, _fade(0xFFFFFFFF, 1 - t / 0.3));
          }
        }
      }
      for (final s in _boltSparks) {
        final age = t - s.born;
        if (age < 0 || age > s.life) continue;
        final p = s.at(age, drag: 1.2);
        if (p.y < 0) continue;
        out.add(
          Fx3dPoint(
            p.x,
            p.y,
            p.z,
            0.025,
            _ramp([0xFFFFFFFF, 0xFFFFE070, 0x00FF8020], age / s.life),
          ),
        );
      }
    case Fx3dKind.fireBurst:
      final g = _spikeGrow(t), life = (t / fx3dDuration(k)).clamp(0.0, 1.0);
      if (g > 0) {
        final core = 0.12 + 0.1 * g;
        for (final d in _coreDirs) {
          for (final r in [0.0, 0.5, 1.0]) {
            final p = _burstAt + d * (core * r);
            out.add(
              Fx3dPoint(
                p.x,
                p.y,
                p.z,
                0.05,
                _ramp(_fire, life * 0.6 + r * 0.15),
              ),
            );
          }
        }
        for (final (i, d) in _spikeDirs.indexed) {
          final len = _spikeLen[i] * g;
          final n = (len / 0.045).ceil();
          for (var s = 0; s <= n; s++) {
            final f = s / math.max(1, n);
            final p = _burstAt + d * (core * 0.8 + len * f);
            out.add(
              Fx3dPoint(
                p.x,
                p.y,
                p.z,
                0.06 * (1 - f) + 0.015,
                _ramp(_fire, 0.15 + 0.6 * f + 0.35 * life),
              ),
            );
          }
        }
      }
      for (final s in _embers) {
        final age = t - s.born;
        if (age < 0 || age > s.life) continue;
        final p = s.at(age, g: -4, drag: 3);
        out.add(
          Fx3dPoint(
            p.x,
            p.y,
            p.z,
            0.022,
            _ramp([0xFFFFFFE0, 0xFFFFA030, 0x00C03010], age / s.life),
          ),
        );
      }
    case Fx3dKind.iceShards:
      for (final c in _crystals) {
        final g = _crystalGrow(c, t);
        if (g <= 0) continue;
        if (t < _shatter) {
          final len = c.length * g;
          final n = (len / 0.04).ceil();
          for (var s = 0; s <= n; s++) {
            final f = s / math.max(1, n);
            final p = c.base + c.axis * (len * f);
            final rad = c.radius * (f < 0.75 ? 1 : (1 - f) / 0.25);
            out.add(
              Fx3dPoint(
                p.x,
                p.y,
                p.z,
                math.max(0.02, rad),
                _ramp(_ice, 0.15 + 0.7 * (1 - f)),
              ),
            );
          }
        } else {
          final age = t - _shatter;
          final fade = 1 - age / (fx3dDuration(k) - _shatter);
          for (final (i, (p, _)) in _chunks(c, age, 7).indexed) {
            if (p.y < 0) continue;
            out.add(
              Fx3dPoint(
                p.x,
                p.y,
                p.z,
                0.05,
                _fade(_ramp(_ice, 0.2 + 0.15 * (i % 3)), 0.4 + 0.6 * fade),
              ),
            );
          }
        }
      }
      final fr = math.Random(9), frost = _frost(t);
      for (var i = 0; i < 70; i++) {
        final a = fr.nextDouble() * 2 * math.pi,
            d = 0.75 * math.sqrt(fr.nextDouble());
        out.add(
          Fx3dPoint(
            math.cos(a) * d,
            0.02,
            math.sin(a) * d,
            0.04,
            _fade(0xFFD8F4FF, 0.5 * frost),
          ),
        );
      }
    case Fx3dKind.magicCircle:
      final p = _pulse(t);
      final c = _fade(_ramp(_gold, 0.25), p),
          dim = _fade(_ramp(_gold, 0.45), p * 0.9);
      _ring(out, 0.95, 0.02, 0.045, 0.03, c);
      _ring(out, 0.78, 0.02, 0.05, 0.022, dim);
      final st = _star(t, 0.78);
      for (var i = 0; i < 6; i++) {
        _line(out, st[i], st[(i + 2) % 6], 0.05, 0.022, c);
      }
      for (final s in st) {
        for (var j = 0; j < 10; j++) {
          final a = j / 10 * 2 * math.pi;
          out.add(
            Fx3dPoint(
              s.x * 1.22 + math.cos(a) * 0.08,
              0.02,
              s.z * 1.22 + math.sin(a) * 0.08,
              0.018,
              dim,
            ),
          );
        }
      }
      // Motes rising from the rim (looping).
      final d = fx3dDuration(k), r = math.Random(31);
      for (var i = 0; i < 22; i++) {
        final a = r.nextDouble() * 2 * math.pi, off = r.nextDouble();
        final f = ((t / d) + off) % 1;
        out.add(
          Fx3dPoint(
            math.cos(a) * 0.95,
            0.05 + f * 0.9,
            math.sin(a) * 0.95,
            0.03 * (1 - f) + 0.01,
            _fade(0xFFFFF0B0, math.sin(f * math.pi)),
          ),
        );
      }
  }
  return out;
}

/// The points snapped to a grid of [cell] metres: each point fills the
/// cells within its size; where several land in one cell the brightest
/// wins. Faint points (alpha under [minGlow]) are left out.
List<Fx3dVoxel> voxelize(
  List<Fx3dPoint> points, {
  double cell = 0.06,
  int minGlow = 90,
}) {
  final best = <int, int>{};
  int key(int i, int j, int k) =>
      ((i + 512) << 20) | ((j + 512) << 10) | (k + 512);
  int glow(int c) =>
      (((c >> 16) & 0xFF) + ((c >> 8) & 0xFF) + (c & 0xFF)) *
      ((c >> 24) & 0xFF);
  for (final p in points) {
    if (((p.argb >> 24) & 0xFF) < minGlow) continue;
    final r = (p.size / cell - 0.5).floor().clamp(0, 6);
    final ci = (p.x / cell).round(),
        cj = (p.y / cell).round(),
        ck = (p.z / cell).round();
    for (var a = -r; a <= r; a++) {
      for (var b = -r; b <= r; b++) {
        for (var c = -r; c <= r; c++) {
          if (a * a + b * b + c * c > r * r + r) continue;
          final kk = key(ci + a, cj + b, ck + c);
          final have = best[kk];
          if (have == null || glow(p.argb) > glow(have)) best[kk] = p.argb;
        }
      }
    }
  }
  return [
    for (final e in best.entries)
      Fx3dVoxel(
        ((e.key >> 20) & 1023) - 512,
        ((e.key >> 10) & 1023) - 512,
        (e.key & 1023) - 512,
        e.value,
      ),
  ];
}

// ---- shapes -----------------------------------------------------------------

class _Shapes {
  final out = <Fx3dTri>[];

  void tri(
    _V a,
    _V b,
    _V c,
    int ca,
    int cb,
    int cc, {
    double opacity = 1,
    bool lit = false,
  }) => out.add(
    Fx3dTri(
      Float64List.fromList([a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z]),
      [ca, cb, cc],
      opacity: opacity,
      lit: lit,
    ),
  );

  void quad(
    _V a,
    _V b,
    _V c,
    _V d,
    int ca,
    int cb, {
    double opacity = 1,
    bool lit = false,
  }) {
    tri(a, b, c, ca, cb, cb, opacity: opacity, lit: lit);
    tri(a, c, d, ca, cb, ca, opacity: opacity, lit: lit);
  }

  /// A flat ribbon along [path], [width] wide, crossed with a second one
  /// turned a quarter round it (reads from every side).
  void ribbon(List<_V> path, double width, int c, {double opacity = 1}) {
    for (var i = 0; i + 1 < path.length; i++) {
      final a = path[i], b = path[i + 1];
      final d = (b - a).unit;
      final s1 = d.cross(const _V(0, 0, 1)).unit * (width / 2);
      final s2 = d.cross(s1).unit * (width / 2);
      for (final s in [s1, s2]) {
        quad(a - s, a + s, b + s, b - s, c, c, opacity: opacity);
      }
    }
  }

  /// A flat ring on the ground from [r0] to [r1].
  void annulus(
    double r0,
    double r1,
    double y,
    int c0,
    int c1, {
    int n = 32,
    double opacity = 1,
  }) {
    for (var i = 0; i < n; i++) {
      final a = i / n * 2 * math.pi, b = (i + 1) / n * 2 * math.pi;
      quad(
        _V(math.cos(a) * r0, y, math.sin(a) * r0),
        _V(math.cos(a) * r1, y, math.sin(a) * r1),
        _V(math.cos(b) * r1, y, math.sin(b) * r1),
        _V(math.cos(b) * r0, y, math.sin(b) * r0),
        c0,
        c1,
        opacity: opacity,
      );
    }
  }

  /// A cone of [n] sides from a base round [base] to the [tip].
  void cone(
    _V base,
    _V tip,
    double r,
    int cBase,
    int cTip, {
    int n = 5,
    double opacity = 1,
  }) {
    final d = (tip - base).unit;
    final u = d.cross(const _V(0.31, 0.95, 0.07)).unit, v = d.cross(u);
    for (var i = 0; i < n; i++) {
      final a = i / n * 2 * math.pi, b = (i + 1) / n * 2 * math.pi;
      tri(
        base + (u * math.cos(a) + v * math.sin(a)) * r,
        base + (u * math.cos(b) + v * math.sin(b)) * r,
        tip,
        cBase,
        cBase,
        cTip,
        opacity: opacity,
      );
    }
  }

  /// A low-poly ball.
  void ball(
    _V c,
    double r,
    int col, {
    double opacity = 1,
    int seg = 8,
    int rings = 5,
  }) {
    _V at(int i, int j) {
      final th = i / seg * 2 * math.pi, ph = j / rings * math.pi;
      return c +
          _V(
                math.sin(ph) * math.cos(th),
                math.cos(ph),
                math.sin(ph) * math.sin(th),
              ) *
              r;
    }

    for (var j = 0; j < rings; j++) {
      for (var i = 0; i < seg; i++) {
        quad(
          at(i, j),
          at(i + 1, j),
          at(i + 1, j + 1),
          at(i, j + 1),
          col,
          col,
          opacity: opacity,
        );
      }
    }
  }

  /// A six-sided crystal: a prism with a pointed tip, lit by the sun.
  void crystal(_V base, _V axis, double len, double r, int c) {
    final u = axis.cross(const _V(0.3, 0.1, 0.95)).unit, v = axis.cross(u);
    final top = base + axis * (len * 0.75), tip = base + axis * len;
    List<_V> rim(_V at) => [
      for (var i = 0; i < 6; i++)
        at +
            (u * math.cos(i * math.pi / 3) + v * math.sin(i * math.pi / 3)) * r,
    ];
    final lo = rim(base), hi = rim(top);
    final light = _lerpC(c, 0xFFFFFFFF, 0.45);
    for (var i = 0; i < 6; i++) {
      final j = (i + 1) % 6;
      quad(lo[i], lo[j], hi[j], hi[i], c, light, lit: true);
      tri(hi[i], hi[j], tip, light, light, 0xFFFFFFFF, lit: true);
    }
  }
}

/// The low-poly shape version of [k] at [t] seconds.
List<Fx3dTri> fx3dShapes(Fx3dKind k, double t) {
  final s = _Shapes();
  switch (k) {
    case Fx3dKind.lightning:
      for (final (at, life, seed) in _strikes) {
        final age = t - at;
        if (age < 0 || age > life) continue;
        final (main, branch) = _boltPath(seed);
        s.ribbon(main, 0.26, 0xFFFFE060, opacity: 0.35);
        s.ribbon(main, 0.06, 0xFFFFFFFF);
        s.ribbon(branch, 0.04, 0xFFFFF8C0);
      }
      if (t < 0.4) {
        final f = t / 0.4, r = 0.15 + 1.1 * _ease(f);
        s.annulus(
          r - 0.08,
          r,
          0.03,
          0xFFFFF0A0,
          0xFFFFC040,
          opacity: 0.7 * (1 - f),
        );
        if (t < 0.25) {
          s.annulus(
            0,
            0.3,
            0.025,
            0xFFFFFFFF,
            0xFFFFE070,
            n: 12,
            opacity: 0.6 * (1 - t / 0.25),
          );
        }
      }
      for (final sp in _boltSparks) {
        final age = t - sp.born;
        if (age < 0.02 || age > sp.life) continue;
        final a = sp.at(age, drag: 1.2), b = sp.at(age - 0.03, drag: 1.2);
        if (a.y < 0) continue;
        s.cone(b, a, 0.014, 0xFFFFC040, 0xFFFFFFFF, n: 3);
      }
    case Fx3dKind.fireBurst:
      final g = _spikeGrow(t), life = (t / fx3dDuration(k)).clamp(0.0, 1.0);
      if (g > 0) {
        final core = 0.12 + 0.1 * g;
        s.ball(
          _burstAt,
          core * 1.9,
          _ramp(_fire, 0.5 + life * 0.3),
          opacity: 0.3,
          seg: 10,
          rings: 6,
        );
        s.ball(_burstAt, core, _ramp(_fire, 0.1 + life * 0.4));
        for (final (i, d) in _spikeDirs.indexed) {
          final len = _spikeLen[i] * g;
          s.cone(
            _burstAt + d * (core * 0.6),
            _burstAt + d * (core + len),
            0.07 * (0.6 + 0.4 * g),
            _ramp(_fire, 0.15 + 0.3 * life),
            _ramp(_fire, 0.65 + 0.35 * life),
          );
        }
      }
      if (t < 0.3) {
        // A shock ring standing round the burst.
        final f = t / 0.3, r = 0.2 + 0.9 * _ease(f);
        _V p(double ang, double rr) =>
            _burstAt + _V(math.cos(ang) * rr, math.sin(ang) * rr, 0);
        for (var i = 0; i < 24; i++) {
          final a = i / 24 * 2 * math.pi, b = (i + 1) / 24 * 2 * math.pi;
          s.quad(
            p(a, r - 0.06),
            p(a, r),
            p(b, r),
            p(b, r - 0.06),
            0xFFFFF4C0,
            0xFFFFD070,
            opacity: 0.6 * (1 - f),
          );
        }
      }
      for (final sp in _embers) {
        final age = t - sp.born;
        if (age < 0.03 || age > sp.life) continue;
        s.cone(
          sp.at(age - 0.03, g: -4, drag: 3),
          sp.at(age, g: -4, drag: 3),
          0.016,
          0xFFFF8020,
          0xFFFFF0B0,
          n: 3,
        );
      }
    case Fx3dKind.iceShards:
      for (final c in _crystals) {
        final g = _crystalGrow(c, t);
        if (g <= 0) continue;
        if (t < _shatter) {
          s.crystal(c.base, c.axis, c.length * g, c.radius, 0xFF80C8F8);
        } else {
          for (final (p, spin) in _chunks(c, t - _shatter, 6)) {
            if (p.y < 0) continue;
            s.crystal(p - spin * 0.06, spin, 0.13, 0.035, 0xFF80C8F8);
          }
        }
      }
      final frost = _frost(t);
      if (frost > 0) {
        s.annulus(
          0,
          0.8,
          0.02,
          0xFFF0FCFF,
          0xFF9CD8FF,
          n: 16,
          opacity: 0.45 * frost,
        );
      }
    case Fx3dKind.magicCircle:
      final p = _pulse(t);
      final c = _ramp(_gold, 0.25 + (1 - p)), dim = _ramp(_gold, 0.5);
      s.annulus(0.92, 0.98, 0.02, c, c, n: 48);
      s.annulus(0.76, 0.8, 0.021, dim, dim, n: 40);
      final st = _star(t, 0.78);
      for (var i = 0; i < 6; i++) {
        final a = st[i], b = st[(i + 2) % 6];
        final side = (b - a).cross(const _V(0, 1, 0)).unit * 0.02;
        s.quad(a - side, a + side, b + side, b - side, c, c);
      }
      for (final q in st) {
        final o = _V(q.x * 1.22, 0.022, q.z * 1.22);
        for (var i = 0; i < 12; i++) {
          final a = i / 12 * 2 * math.pi, b = (i + 1) / 12 * 2 * math.pi;
          _V at(double ang, double r) =>
              o + _V(math.cos(ang) * r, 0, math.sin(ang) * r);
          s.quad(at(a, 0.06), at(a, 0.09), at(b, 0.09), at(b, 0.06), dim, dim);
        }
      }
      // A wall of light rising off the rim, fading upward in bands.
      final turn = _turn(t);
      for (final (y0, y1, op) in [
        (0.0, 0.25, 0.4),
        (0.25, 0.5, 0.25),
        (0.5, 0.8, 0.12),
      ]) {
        for (var i = 0; i < 32; i++) {
          final a = turn + i / 32 * 2 * math.pi,
              b = turn + (i + 1) / 32 * 2 * math.pi;
          s.quad(
            _V(math.cos(a) * 0.95, y0, math.sin(a) * 0.95),
            _V(math.cos(b) * 0.95, y0, math.sin(b) * 0.95),
            _V(math.cos(b) * 0.95, y1, math.sin(b) * 0.95),
            _V(math.cos(a) * 0.95, y1, math.sin(a) * 0.95),
            _ramp(_gold, 0.3),
            _ramp(_gold, 0.5),
            opacity: op * p,
          );
        }
      }
  }
  return s.out;
}
