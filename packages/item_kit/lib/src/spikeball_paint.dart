part of 'paint.dart';

/// A spiky ball's page: the ball as six squares (one per side of a cube
/// round it, see [spikeCubeDir]), a strip per spike colour (round it
/// across, foot to tip down), the collars and caps, and the fitting's
/// bits. Everything is the owner's photo tiles in the picked colours:
/// moulded plastic, rubber, enamel paint, leather, the Metal Lab's metals.
abstract final class SpikeAtlas {
  static Tex body(int i) => Tex((i % 3) * 85.0, (i ~/ 3) * 85.0, 85, 85);
  static Tex spike(int i) => Tex(i * 32.0, 170, 32, 64);
  static const collar = Tex(128, 170, 64, 32);
  static const neck = Tex(192, 170, 32, 32);
  static const wick = Tex(224, 170, 32, 32);
  static const glow = Tex(128, 202, 16, 16);
  static const lever = Tex(144, 202, 32, 32);
  static const chain = Tex(176, 202, 32, 32);
  static const grip = Tex(208, 202, 48, 32);
}

final PhotoTile _plasticTile = photoTile('plastic')!,
    _rubberTile = photoTile('rubber')!,
    _enamelTile = photoTile('enamel')!;

double _h3(int x, int y, int z, int s) {
  var h =
      (x * 374761393 + y * 668265263 + z * 1274126177 + s * 144665) &
      0xFFFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF;
  h ^= h >> 16;
  return (h & 0xFFFF) / 0xFFFF;
}

/// Smooth noise 0..1 at ([x], [y], [z]).
double _n3(double x, double y, double z, int s) {
  final ix = x.floor(), iy = y.floor(), iz = z.floor();
  double f(double t) => t * t * (3 - 2 * t);
  final fx = f(x - ix), fy = f(y - iy), fz = f(z - iz);
  double l(double a, double b, double t) => a + (b - a) * t;
  double c(int dx, int dy, int dz) => _h3(ix + dx, iy + dy, iz + dz, s);
  return l(
    l(l(c(0, 0, 0), c(1, 0, 0), fx), l(c(0, 1, 0), c(1, 1, 0), fx), fy),
    l(l(c(0, 0, 1), c(1, 0, 1), fx), l(c(0, 1, 1), c(1, 1, 1), fx), fy),
    fz,
  );
}

/// A moulded shape on a ball: its middle, the way across and up there,
/// its size (radians) and what it is.
typedef _Shape = (
  double,
  double,
  double,
  List<double>,
  List<double>,
  double,
  int,
);

class _SpikePaint {
  _SpikePaint(this.p, this.plan)
    : d = plan.design,
      ball = _col(plan.design, 'spikeBall'),
      band = _col(plan.design, 'spikeBand'),
      collar = _col(plan.design, 'spikeCollar'),
      fit = _col(plan.design, 'spikeFit'),
      cols = [
        for (final id in const ['spikeA', 'spikeB', 'spikeC', 'spikeD'])
          _col(plan.design, id),
      ];
  final _Page p;
  final SpikePlan plan;
  final GameItemDesign d;
  final int ball, band, collar, fit;
  final List<int> cols;

  double get wear => plan.wear;
  int get seed => plan.seed;

  /// [c] in the ball's finish at texel ([x], [y]); ([nx], [ny], [nz])
  /// where it is for the blotches (rust, chips, scuffs); [rust]: more of
  /// it there (a spike's root).
  int finish(
    int c,
    int x,
    int y,
    double nx,
    double ny,
    double nz, {
    double rust = 0,
  }) {
    switch (plan.finish) {
      case 'soft':
        var t = _rubberTile.texel(shade(c, 0.95), x, y, gain: 0.6);
        final g = _n3(nx * 3, ny * 3, nz * 3, seed + 4);
        if (g > 0.78 - 0.3 * wear) t = mix(t, shade(c, 0.62), 0.45 * wear);
        return t;
      case 'rusty':
        var t = _metalTexel(mix(c, 0xFF3A3532, 0.3), x, y);
        final n =
            _n3(nx * 4, ny * 4, nz * 4, seed + 1) +
            0.25 * _n3(nx * 11, ny * 11, nz * 11, seed + 2);
        final at = 0.98 - 0.36 * wear - rust;
        if (n > at) {
          final deep = _n3(nx * 9, ny * 9, nz * 9, seed + 3);
          t = mix(
            t,
            deep > 0.55 ? 0xFF7A3418 : 0xFFB8532A,
            ((n - at) * 3 + 0.35).clamp(0.35, 0.9),
          );
          if (_dither(x, y, 0.2) && deep > 0.7) t = 0xFF5A2410;
        }
        return t;
      case 'military':
        var t = _enamelTile.texel(c, x, y, gain: 0.4);
        final n = _n3(nx * 7, ny * 7, nz * 7, seed + 5);
        final at = 0.9 - 0.24 * wear - rust * 0.5;
        if (n > at) {
          t = n > at + 0.04
              ? _metalTexel(0xFF8A8D93, x, y)
              : mix(t, 0xFFE9E6DD, 0.25);
        }
        return t;
      case 'cast':
        var t = mix(_metalTexel(c, x, y), 0xFF6A6560, 0.12);
        if (_h3(x, y, 7, seed) > 0.93) t = shade(t, 0.72);
        final n = _n3(nx * 5, ny * 5, nz * 5, seed + 6);
        if (n > 0.8 - 0.3 * wear) t = shade(t, 0.82);
        return t;
      default:
        var t = _plasticTile.texel(c, x, y, gain: 0.35);
        final n = _n3(nx * 6, ny * 6, nz * 6, seed + 7);
        if (wear > 0 && n > 0.83 - 0.25 * wear && _dither(x, y, 0.5)) {
          t = mix(t, 0xFFFFFFFF, 0.18);
        }
        final g = _n3(nx * 2.5, ny * 2.5, nz * 2.5, seed + 8);
        if (g > 0.74 - 0.2 * wear) {
          t = mix(t, shade(c, 0.6), 0.35 * wear);
        }
        return t;
    }
  }

  // ---------------------------------------------------------- shapes

  late final List<_Shape> shapes = () {
    final out = <_Shape>[];
    if (plan.body != 'emboss') return out;
    final taken = <(List<double>, double)>[
      for (final s in plan.spikes)
        (
          [s.dir.x, s.dir.y, s.dir.z],
          math.asin(math.min(1, plan.foot / plan.r)) * 1.2 + 0.05,
        ),
      if (plan.fitting != 'none')
        (
          [plan.fitDir.x, plan.fitDir.y, plan.fitDir.z],
          math.asin(math.min(1, plan.fitFoot / plan.r)) * 1.2 + 0.05,
        ),
    ];
    double ang(List<double> a, List<double> b) =>
        math.acos((a[0] * b[0] + a[1] * b[1] + a[2] * b[2]).clamp(-1.0, 1.0));
    const n = 40;
    for (var i = 0; i < n; i++) {
      final y = 1 - 2 * (i + 0.5) / n, rr = math.sqrt(1 - y * y);
      final a = i * 2.399963229728653;
      final c = [rr * math.cos(a), y, rr * math.sin(a)];
      var room = 0.34;
      for (final (t, k) in taken) {
        room = math.min(room, ang(c, t) - k);
      }
      for (final s in out) {
        room = math.min(room, ang(c, [s.$1, s.$2, s.$3]) - s.$6 - 0.06);
      }
      if (room < 0.13) continue;
      // Across and up on the ball there.
      var up = [-c[1] * c[0], 1 - c[1] * c[1], -c[1] * c[2]];
      var l = math.sqrt(up[0] * up[0] + up[1] * up[1] + up[2] * up[2]);
      if (l < 1e-3) {
        up = [-c[2] * c[0], -c[2] * c[1], 1 - c[2] * c[2]];
        l = math.sqrt(up[0] * up[0] + up[1] * up[1] + up[2] * up[2]);
      }
      up = [up[0] / l, up[1] / l, up[2] / l];
      final across = [
        up[1] * c[2] - up[2] * c[1],
        up[2] * c[0] - up[0] * c[2],
        up[0] * c[1] - up[1] * c[0],
      ];
      out.add((c[0], c[1], c[2], across, up, room, out.length % 5));
    }
    return out;
  }();

  /// Whether a shape of kind [k] covers (a, b) (its own units: 1 its
  /// edge).
  static bool _on(int k, double a, double b) {
    final r = math.sqrt(a * a + b * b), t = math.atan2(b, a);
    switch (k) {
      case 0: // A star's outline.
        final e = 0.42 + 0.42 * math.pow(0.5 + 0.5 * math.cos(5 * t), 2);
        return (r - e).abs() < 0.13;
      case 1: // A swirl.
        if (r > 0.9) return false;
        final turn = 0.16 / (2 * math.pi);
        for (var m = 0; m < 6; m++) {
          final phi = (t < 0 ? t + 2 * math.pi : t) + 2 * math.pi * m;
          if ((r - 0.08 - turn * phi).abs() < 0.07) return true;
        }
        return false;
      case 2: // An oval ring.
        final e = math.sqrt(a * a / 0.81 + b * b / 0.36);
        return (e - 0.78).abs() < 0.17;
      case 3: // A flower.
        final e = 0.5 + 0.28 * math.cos(6 * t);
        return r < e && r > 0.2 || r < 0.12;
      default: // A wave.
        return a.abs() < 0.86 &&
            ((b - 0.22 - 0.2 * math.sin(a * 2 * math.pi)).abs() < 0.1 ||
                (b + 0.22 - 0.2 * math.sin(a * 2 * math.pi)).abs() < 0.1);
    }
  }

  /// The light on a moulded shape at direction (x, y, z): 1 off it, else
  /// how lit (its raised face, a lit edge, a shaded one); and whether
  /// it is on one.
  (double, bool) _relief(double x, double y, double z) {
    for (final (cx, cy, cz, ac, up, rho, k) in shapes) {
      final dd = x * cx + y * cy + z * cz;
      if (dd < math.cos(rho * 1.25)) continue;
      final a = (x * ac[0] + y * ac[1] + z * ac[2]) / rho;
      final b = (x * up[0] + y * up[1] + z * up[2]) / rho;
      if (!_on(k, a, b)) continue;
      final dl = 0.045 / rho;
      if (!_on(k, a - dl, b + dl)) return (1.24, true);
      if (!_on(k, a + dl, b - dl)) return (0.74, true);
      return (1.05, true);
    }
    return (1, false);
  }

  // ---------------------------------------------------------- the ball

  int ballAt(int x, int y, double dx, double dy, double dz) {
    var c = ball;
    var k = 1.0;
    switch (plan.body) {
      case 'halves':
        final lat = math.asin(dy.clamp(-1.0, 1.0)).abs();
        if (lat < 0.085) {
          c = band;
          if (lat > 0.06) k = dy > 0 ? 1.14 : 0.86;
        } else if (lat < 0.12) {
          k = 0.62;
        }
      case 'emboss':
        final (light, on) = _relief(dx, dy, dz);
        k = light;
        if (on) c = mix(c, band, 0.28);
      case 'ridges':
        final lat = math.asin(dy.clamp(-1.0, 1.0));
        const rows = math.pi / 8;
        final kr = (lat + math.pi / 2) / rows;
        final fr = (kr - kr.round()).abs() * rows;
        var g = fr;
        var side = kr - kr.round();
        if (lat.abs() < 1.15) {
          const cols = 2 * math.pi / 12;
          final lon = math.atan2(dz, dx);
          final kc = lon / cols;
          final fc = (kc - kc.round()).abs() * cols * math.cos(lat);
          if (fc < g) {
            g = fc;
            side = kc - kc.round();
          }
        }
        if (g < 0.03) {
          k = 0.58;
        } else if (g < 0.06) {
          k = side > 0 ? 1.1 : 0.9;
        }
        // (A painted band round the middle, as on a drill round.)
        if (lat.abs() < 0.05 && plan.metal) c = band;
    }
    var t = finish(c, x, y, dx * 1.3, dy * 1.3, dz * 1.3);
    if (k != 1) t = k < 1 ? shade(t, k) : mix(t, 0xFFFFFFFF, k - 1);
    return t;
  }

  // ---------------------------------------------------------- strips

  void strip(Tex t, int c, int i) {
    final x0 = t.x.toInt(), y0 = t.y.toInt(), w = t.w.toInt(), h = t.h.toInt();
    for (var y = 0; y < h; y++) {
      final v = (y + 0.5) / h;
      for (var x = 0; x < w; x++) {
        var col = finish(
          c,
          x0 + x,
          y0 + y,
          x * 0.12,
          y * 0.12,
          i * 5.0,
          rust: v < 0.25 ? 0.15 : 0,
        );
        // (Where it meets the ball, a little shadow; a sharp point is
        // honed bright; a cup's end is flat and lighter.)
        if (v < 0.06) col = shade(col, 0.84);
        if (plan.type == 'horn' && plan.metal && v > 0.82) {
          col = mix(col, 0xFFFFFFFF, 0.22);
        }
        if (plan.type == 'cup' && v > 0.9) col = mix(col, 0xFFFFFFFF, 0.08);
        p.set(x0 + x, y0 + y, col);
      }
    }
  }

  void paint() {
    for (var f = 0; f < 6; f++) {
      final t = SpikeAtlas.body(f);
      final x0 = t.x.toInt(), y0 = t.y.toInt(), w = t.w.toInt();
      for (var y = 0; y < w; y++) {
        for (var x = 0; x < w; x++) {
          final dir = spikeCubeDir(f, (x + 0.5) / w, (y + 0.5) / w);
          p.set(x0 + x, y0 + y, ballAt(x0 + x, y0 + y, dir.x, dir.y, dir.z));
        }
      }
    }
    for (var i = 0; i < 4; i++) {
      strip(SpikeAtlas.spike(i), cols[i], i);
    }
    strip(SpikeAtlas.collar, collar, 4);
    // The fitting: metal in its colour (rusting with the ball), a cord
    // wick and its lit end, a chain, a leather-wrapped haft.
    void each(Tex t, int Function(int x, int y, int lx, int ly) at) {
      for (var y = 0; y < t.h.toInt(); y++) {
        for (var x = 0; x < t.w.toInt(); x++) {
          final gx = t.x.toInt() + x, gy = t.y.toInt() + y;
          p.set(gx, gy, at(gx, gy, x, y));
        }
      }
    }

    int metal(int c, int x, int y) {
      final m = _metalTexel(c, x, y);
      if (plan.finish != 'rusty') return m;
      final n = _n3(x * 0.3, y * 0.3, 9, seed);
      return n > 0.66 - 0.2 * wear ? mix(m, 0xFFB8532A, 0.6) : m;
    }

    each(SpikeAtlas.neck, (x, y, lx, ly) => metal(fit, x, y));
    each(SpikeAtlas.lever, (x, y, lx, ly) {
      final m = metal(fit, x, y);
      return lx % 16 == 7 ? mix(m, 0xFFFFFFFF, 0.2) : m;
    });
    each(
      SpikeAtlas.chain,
      (x, y, lx, ly) => metal(mix(fit, 0xFF4A4542, 0.45), x, y),
    );
    each(SpikeAtlas.wick, (x, y, lx, ly) {
      final c = _boardTile.texel(0xFFC9A46A, x, y, gain: 0.7);
      return (lx + ly * 2) % 6 < 2 ? shade(c, 0.76) : c;
    });
    each(SpikeAtlas.glow, (x, y, lx, ly) {
      final r = math.sqrt(_sq2(lx - 7.5) + _sq2(ly - 7.5)) / 8;
      return mix(0xFFFFF2A0, 0xFFFF8A1F, r.clamp(0.0, 1.0));
    });
    each(SpikeAtlas.grip, (x, y, lx, ly) {
      final c = _leatherTile.texel(fit, x, y, gain: 0.9);
      return (lx + ly * 2) % 9 == 0 ? shade(c, 0.6) : c;
    });
  }
}

double _sq2(double v) => v * v;

/// The page of [d] (a spiky ball), [scale] times the PS1's texels.
Uint32List paintSpikePage(GameItemDesign d, int scale) {
  final p = _blank();
  _SpikePaint(p, SpikePlan(d)).paint();
  return _scaled(p, scale);
}
