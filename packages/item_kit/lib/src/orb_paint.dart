part of 'paint.dart';

/// An orb's page: its skin and the layer inside it, each as a map of the
/// whole ball (round it across, pole to pole down, see [OrbMap]); a
/// strip per blade of a cat's eye; the stand, a jar's lid, a bowl; four
/// little maps for the orbs of a pile; and plain swatches (a clear
/// coat, jar glass, a glow's halos). Solid orbs are the owner's photo
/// tiles in the picked colours: enamel, rubber, acrylic, the Metal Lab's
/// metals.
abstract final class OrbAtlas {
  static const skin = OrbMap(Tex(0, 0, 192, 128), 1 / 16);
  static const inside = OrbMap(Tex(0, 128, 192, 128), 1 / 16);

  /// The far side of the layer inside, seen through the near one's
  /// gaps: small and dim.
  static const back = OrbMap(Tex(192, 192, 64, 64), 1 / 16);
  static Tex blade(int i) => Tex(192 + i * 16.0, 0, 16, 64);
  static const coat = Tex(240, 0, 16, 16);
  static const glass = Tex(240, 16, 16, 16);
  static const acrylic = Tex(240, 32, 16, 16);
  static const haloOut = Tex(240, 48, 16, 16);
  static const haloMid = Tex(240, 64, 16, 16);
  static const stand = Tex(192, 64, 48, 32);
  static const lid = Tex(192, 96, 32, 32);
  static const bowl = Tex(224, 96, 32, 32);
  static OrbMap pile(int i) =>
      OrbMap(Tex(192 + (i % 2) * 32.0, 128 + (i ~/ 2) * 32.0, 32, 32), 1 / 12);
}

final PhotoTile _acrylicTile = photoTile('acrylic')!;

/// A pattern's answer at a point: nothing there (the glass, or the
/// body's own colour), one of the pattern colours (0..2), a light line
/// or a dark one.
const _orbGap = -1, _orbLight = 3, _orbDark = 4;

class _OrbPaint {
  _OrbPaint(this.p, this.plan)
    : base = _col(plan.design, 'orbBase'),
      stand = _col(plan.design, 'orbStand'),
      cols = [
        for (final id in const ['orbA', 'orbB', 'orbC']) _col(plan.design, id),
      ];
  final _Page p;
  final OrbPlan plan;
  final int base, stand;
  final List<int> cols;

  int get seed => plan.seed;
  int get n => plan.colours;

  static double _fract(double v) => v - v.floorToDouble();

  /// The pattern at (x, y, z) of the ball (the pattern's own poles up
  /// and down); [turn]: the colours taken in turn from there (a pile's
  /// orbs differ); [size]: how big it is drawn.
  int code(double x, double y, double z, {int turn = 0, double size = 1}) {
    final lon = math.atan2(z, x);
    final lat = math.asin(y.clamp(-1.0, 1.0));
    final tw = plan.twist, dn = 1 / (plan.detail * size);
    int c(int i) => (i + turn) % n;
    switch (plan.pattern) {
      case 'catseye':
        // (Painted, where there is no room for a real vane.)
        if (lat.abs() > 1.2) return _orbGap;
        for (var i = 0; i < 3; i++) {
          var dl = lon - 2 * math.pi * i / 3 - tw * 1.2 * lat;
          dl -= 2 * math.pi * (dl / (2 * math.pi)).roundToDouble();
          if (dl.abs() < 0.3 * plan.detail) return c(i);
        }
        return _orbGap;
      case 'twist':
        final k = math.max(2, (5 * dn).round());
        final ph = (lon + tw * 2.2 * lat) * k / (2 * math.pi);
        final f = _fract(ph);
        if (f < 0.07) return _orbLight;
        return f < 0.5 ? c(ph.floor() % k) : _orbGap;
      case 'swirl':
        final k = math.max(2, (5 * dn).round());
        final wob = _n3(x * 2.4 + 9, y * 2.4, z * 2.4, seed) - 0.5;
        final ph =
            lon * k / (2 * math.pi) +
            tw * (1.5 * lat + 0.8 * math.sin(2 * lat + 1)) +
            0.7 * wob;
        final f = _fract(ph);
        if (f < 0.07) return _orbLight;
        if (f < 0.34) return c(ph.floor() % k);
        if (f < 0.42) return _orbDark;
        return f < 0.66 ? c(ph.floor() % k + 1) : _orbGap;
      case 'wave':
        final k = 7 * dn;
        final t = _fract(lon * 3 / (2 * math.pi) + tw * 0.35 * lat);
        final tri = (2 * t - 1).abs();
        final ph = (lat / math.pi + 0.5) * k + 1.1 * tri;
        return _fract(ph) < 0.34 ? c(ph.floor()) : _orbGap;
      case 'lava':
        final f = 2.1 * dn;
        var best = 0, top = -1.0, next = -1.0;
        for (var i = 0; i < math.max(2, n + 1); i++) {
          final v = _n3(
            x * f + 20 + i * 7.3,
            y * f + i * 3.1,
            z * f + 5,
            seed + i,
          );
          if (v > top) {
            next = top;
            top = v;
            best = i;
          } else if (v > next) {
            next = v;
          }
        }
        if (best >= n) return _orbGap;
        return top - next < 0.03 ? _orbLight : c(best);
      case 'agate':
        final v =
            y * 3.4 * dn +
            2.0 * (_n3(x * 1.7 + 4, y * 1.7, z * 1.7 + 8, seed) - 0.5) +
            0.5 * (_n3(x * 5, y * 5 + 3, z * 5, seed + 1) - 0.5);
        final f = _fract(v), i = v.floor();
        if (f < 0.1) return _orbLight;
        if (f < 0.46) return _orbGap;
        if (f < 0.58) return c(i);
        if (f < 0.9) return n > 1 ? c(i + 1) : _orbGap;
        return n > 2 ? c(i + 2) : _orbDark;
      case 'patch':
        // (Squares on the six sides of a cube round the ball.)
        final ax = x.abs(), ay = y.abs(), az = z.abs();
        final m = math.max(ax, math.max(ay, az));
        final (a, b, side) = m == ax
            ? (y / m, z / m, x > 0 ? 0 : 1)
            : m == ay
            ? (x / m, z / m, y > 0 ? 2 : 3)
            : (x / m, y / m, z > 0 ? 4 : 5);
        final g = math.max(2, (4 * dn).round());
        final i = ((a + 1) / 2 * g).floor().clamp(0, g - 1);
        final j = ((b + 1) / 2 * g).floor().clamp(0, g - 1);
        final h = (_h3(i, j, side, seed) * (n + 2)).floor();
        return h >= n ? (h == n ? _orbGap : _orbLight) : c(h);
      case 'onion':
        final l2 = lon + tw * 1.6 * lat;
        final k = 1.6 * dn;
        final v = _n3(
          math.cos(l2) * k * 2.2 + 30,
          math.sin(l2) * k * 2.2 + 30,
          lat * 1.1 + 30,
          seed,
        );
        final w = _n3(math.cos(l2) * 9 + 9, math.sin(l2) * 9 + 9, lat, seed);
        final q = _fract(v * 2.3 + w * 0.5);
        if (q < 0.3) return c(0);
        if (q < 0.48) return _orbLight;
        if (q < 0.7) return c(1);
        return q < 0.84 ? _orbGap : c(2);
      case 'iris':
        final a = math.acos(z.clamp(-1.0, 1.0)) / plan.detail;
        if (a < 0.2) return _orbDark;
        if (a < 0.5) {
          final ray = _h3((math.atan2(y, x) * 9).floor(), 0, 1, seed);
          if (a < 0.26) return n > 1 ? c(1) : _orbLight;
          return ray > 0.62 && n > 1 ? c(1) : c(0);
        }
        return a < 0.56 ? (n > 2 ? c(2) : _orbDark) : _orbGap;
    }
    return _orbGap;
  }

  int ink(int code) => switch (code) {
    _orbLight => 0xFFF4EFE2,
    _orbDark => 0xFF26262B,
    _ => cols[code % 3],
  };

  /// A sparkle at texel ([x], [y]), or null.
  int? spark(int x, int y) {
    switch (plan.sparkle) {
      case 'glitter':
        final h = _h3(x, y, 11, seed);
        if (h > 0.95) return h > 0.975 ? 0xFFFFFFFF : 0xFFFFE9A8;
      case 'aventurine':
        final h = _h3(x ~/ 2, y, 12, seed);
        if (h > 0.86) return h > 0.93 ? 0xFFFFD58A : 0xFFD98A3C;
    }
    return null;
  }

  /// A solid orb's body at texel ([x], [y]): colour [c] in its
  /// material; (dx, dy, dz) where on the ball.
  int solid(int c, int px, int py, double dx, double dy, double dz) {
    // (The tile laid flat across the ball, not wound round its poles.)
    final x = ((dx + dz * 0.45) * 44).floor() + 200;
    final y = ((dy + dz * 0.3) * 44).floor() + 200;
    switch (plan.material) {
      case 'rubber':
        var t = _rubberTile.texel(mix(c, 0xFF8A8A8A, 0.06), x, y, gain: 0.3);
        // (The mould's seam round the middle.)
        if (dy.abs() < 0.03) t = shade(t, 0.82);
        return t;
      case 'stone':
        var t = _enamelTile.texel(c, x, y, gain: 0.3);
        final m = _n3(dx * 8, dy * 8, dz * 8, seed + 5);
        if (m > 0.68) t = shade(t, 0.87);
        if (m < 0.2) t = mix(t, 0xFFFFFFFF, 0.1);
        if (_h3(px, py, 5, seed) > 0.965) t = shade(t, 0.7);
        return t;
      case 'metal':
        // (Hammered, not brushed: the tile's streaks broken up.)
        final jx = (_n3(dx * 6, dy * 6, dz * 6, seed + 7) * 6).floor();
        final jy = (_n3(dx * 6 + 9, dy * 6, dz * 6, seed + 8) * 6).floor();
        return mix(_metalTexel(c, x + jx, y + jy), c, 0.35);
      default:
        return _enamelTile.texel(c, x, y, gain: 0.22);
    }
  }

  /// The skin at a point of the ball ((ux, uy, uz) as it stands, the
  /// pattern at (x, y, z)).
  int skinAt(
    int px,
    int py,
    double ux,
    double uy,
    double uz,
    double x,
    double y,
    double z,
  ) {
    // (A bead's hole, at its poles.)
    if (plan.kind.id == 'bead' && uy.abs() > 0.975) return 0xFF1C1C20;
    final k = plan.onSkin || !plan.seeThrough ? code(x, y, z) : _orbGap;
    final s = plan.onSkin || !plan.seeThrough ? spark(px, py) : null;
    switch (plan.material) {
      case 'core':
        final g = mix(0xFFFFFFFF, base, 0.16);
        if (s != null) return s;
        return k == _orbGap ? g : mix(g, ink(k), 0.9);
      case 'tinted':
        final deep = _n3(ux * 2, uy * 2, uz * 2, seed + 3);
        final g = shade(base, 0.94 + 0.08 * deep);
        if (s != null) return mix(g, s, 0.8);
        return k == _orbGap ? g : mix(g, ink(k), 0.85);
      case 'opal':
        final cloud = _n3(ux * 3, uy * 3 + 7, uz * 3, seed + 2);
        var g = mix(mix(base, 0xFFFFFFFF, 0.3), 0xFFFFFFFF, 0.3 * cloud);
        if (k != _orbGap) g = mix(g, ink(k), 0.7);
        // (An opal's fire: flecks of the pattern colours.)
        if (s != null && (px * 7 + py * 3) % 4 == 0) {
          g = mix(g, cols[(px + py * 3) % 3], 0.6);
        } else {
          final fire = _n3(ux * 6, uy * 6, uz * 6 + 3, seed + 4);
          if (fire > 0.7) g = mix(g, mix(cols[0], 0xFFFFFFFF, 0.45), 0.4);
        }
        return g;
      case 'glow':
        return mix(base, 0xFFFFFFFF, 0.3);
      default:
        if (s != null) return s;
        return solid(k == _orbGap ? base : ink(k), px, py, ux, uy, uz);
    }
  }

  /// The layer inside at a point: see-through (0) between its ribbons.
  int insideAt(int px, int py, double x, double y, double z) {
    final k = code(x, y, z);
    final s = spark(px, py);
    if (plan.glows) {
      final hot = _n3(x * 3.2 + 3, y * 3.2, z * 3.2, seed + 6);
      final c = k == _orbGap
          ? mix(base, 0xFFFFFFFF, 0.5)
          : mix(ink(k), 0xFFFFFFFF, 0.15);
      return s ?? mix(c, 0xFFFFFFFF, 0.4 * hot);
    }
    if (s != null) return s;
    if (plan.inner == 'wall') {
      // (Light caught in tinted glass: its far side, lit.)
      final lit = _n3(x * 2.5, y * 2.5 + 5, z * 2.5, seed + 9);
      return mix(base, 0xFFFFFFFF, 0.25 + 0.3 * lit);
    }
    if (plan.inner == 'ball') {
      return _acrylicTile.texel(cols[0], px, py, gain: 0.2);
    }
    if (k == _orbGap) return plan.inner == 'ribbons' ? 0 : 0xFF808080;
    return _acrylicTile.texel(ink(k), px, py, gain: 0.2);
  }

  void map(OrbMap m, int Function(int px, int py, Vector3 d) at) {
    final t = m.tex;
    final x0 = t.x.toInt(), y0 = t.y.toInt();
    final w = t.w.toInt(), h = t.h.toInt();
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final d = m.dir((x + 0.5) / w, (y + 0.5) / h);
        p.set(x0 + x, y0 + y, at(x0 + x, y0 + y, d));
      }
    }
  }

  void each(Tex t, int Function(int x, int y, int lx, int ly) at) {
    for (var y = 0; y < t.h.toInt(); y++) {
      for (var x = 0; x < t.w.toInt(); x++) {
        final gx = t.x.toInt() + x, gy = t.y.toInt() + y;
        p.set(gx, gy, at(gx, gy, x, y));
      }
    }
  }

  /// One of a pile's orbs, small: the orb's look painted on (glass
  /// with its colour inside as one picture).
  int pileAt(int px, int py, Vector3 d, int i) {
    final k = code(d.x, d.y, d.z, turn: i, size: 1.5);
    final ground = switch (plan.material) {
      'core' => shade(mix(0xFFFFFFFF, base, 0.4), 0.82),
      'tinted' => shade(base, 0.9),
      'opal' => mix(base, 0xFFFFFFFF, 0.45),
      'glow' => mix(base, 0xFFFFFFFF, 0.45),
      _ => i == 3 && plan.pattern == 'solid' ? shade(base, 0.9) : base,
    };
    final s = spark(px, py);
    if (s != null && (px + py).isEven) return s;
    if (k == _orbGap) {
      // (A plain glass marble has its core to show.)
      if (plan.material == 'core' && plan.pattern == 'solid') {
        final c = math.sqrt(d.x * d.x + d.y * d.y);
        if (c < 0.62) return cols[0];
      }
      return plan.seeThrough ? ground : solid(ground, px, py, d.x, d.y, d.z);
    }
    return plan.seeThrough ? ink(k) : solid(ink(k), px, py, d.x, d.y, d.z);
  }

  void paint() {
    map(OrbAtlas.skin, (px, py, d) {
      final q = plan.untilt(d);
      return skinAt(px, py, d.x, d.y, d.z, q.x, q.y, q.z);
    });
    map(OrbAtlas.inside, (px, py, d) {
      final q = plan.untilt(d);
      return insideAt(px, py, q.x, q.y, q.z);
    });
    map(OrbAtlas.back, (px, py, d) {
      final q = plan.untilt(d);
      final c = insideAt(px, py, q.x, q.y, q.z);
      return c == 0 ? 0 : mix(shade(c, 0.62), base, 0.12);
    });
    // A cat's eye's blades: lighter along the middle, as glass ribbon.
    for (var i = 0; i < 3; i++) {
      final c = cols[i % n];
      each(OrbAtlas.blade(i), (x, y, lx, ly) {
        var t = _acrylicTile.texel(c, x, y, gain: 0.25);
        if (lx > 9) t = mix(t, 0xFFFFFFFF, 0.22);
        if (lx < 3) t = shade(t, 0.86);
        return t;
      });
    }
    p.fill(OrbAtlas.coat, 0xFFFFFFFF);
    p.fill(OrbAtlas.glass, 0xFFDCF2EA);
    p.fill(OrbAtlas.acrylic, 0xFFEAF4FF);
    p.fill(OrbAtlas.haloOut, mix(base, 0xFFFFFFFF, 0.2));
    p.fill(OrbAtlas.haloMid, mix(base, 0xFFFFFFFF, 0.45));
    // The stand: turned wood (rings round it) or metal.
    each(OrbAtlas.stand, (x, y, lx, ly) {
      if (plan.stand == 'cup') {
        var t = _boardTile.texel(stand, x, y, gain: 0.55);
        if (_h3(0, ly, 3, seed) > 0.6) t = shade(t, 0.86);
        if (ly % 11 == 4) t = shade(t, 0.7);
        return t;
      }
      return _metalTexel(stand, x, y);
    });
    // A jar's screw band: threads round it; a bowl: enamel with a line
    // under its rim.
    each(OrbAtlas.lid, (x, y, lx, ly) {
      final t = _metalTexel(stand, x, y);
      return ly > 12 && ly % 5 == 0 ? shade(t, 0.7) : t;
    });
    each(OrbAtlas.bowl, (x, y, lx, ly) {
      final t = _enamelTile.texel(stand, x, y, gain: 0.3);
      return ly == 3 || ly == 4 ? mix(t, 0xFFFFFFFF, 0.6) : t;
    });
    for (var i = 0; i < 4; i++) {
      map(OrbAtlas.pile(i), (px, py, d) => pileAt(px, py, d, i));
    }
  }
}

/// The page of [d] (an orb), [scale] times the PS1's texels.
Uint32List paintOrbPage(GameItemDesign d, int scale) {
  final p = _blank();
  _OrbPaint(p, OrbPlan(d)).paint();
  return _scaled(p, scale);
}
