part of 'paint.dart';

/// A mushroom's page: the cap's top and its underside as round maps (the
/// middle is the apex or the stem, the edge the rim, see `_polar` in
/// mushroom_build.dart), the stem and a branch or club as strips (round
/// it across, top to bottom down), the net veil (see-through between its
/// threads), an eye, a gill, a drip, a drop, the ring, a spine. Cap and
/// stem are the owner's photo tiles in the picked colours: rubber for a
/// matte cap, enamel for a glossy one, paper for a stem's fibres,
/// leather for a shelf fan.
abstract final class MushAtlas {
  static const cap = Tex(0, 0, 128, 128);
  static const under = Tex(128, 0, 64, 64);
  static const stem = Tex(192, 0, 32, 128);
  static const veil = Tex(0, 128, 128, 64);
  static const eye = Tex(224, 64, 32, 32);
  static const gill = Tex(128, 64, 32, 32);
  static const drip = Tex(160, 64, 16, 32);
  static const drop = Tex(176, 64, 16, 16);
  static const ring = Tex(176, 80, 16, 16);
  static const body = Tex(128, 96, 32, 128);
  static const spine = Tex(160, 96, 16, 32);
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _fr(double v) => v - v.floorToDouble();

class _MushPaint {
  _MushPaint(this.p, GameItemDesign raw)
    : d = ItemKit.repair(raw),
      seed = mushSeedOf(raw) {
    form = mushFormIn(d);
    surface = ItemKit.slot('mushSurface')!.valueIn(d);
    under = ItemKit.slot('mushUnder')!.valueIn(d);
    stem = ItemKit.slot('mushStem')!.valueIn(d);
    glow = d.part('mushGlow') == 'on';
    veil = ItemKit.slot('mushVeil')!.valueIn(d) == 'net';
    capC = _col(d, 'mushCap');
    patC = _col(d, 'mushPattern');
    underC = _col(d, 'mushUnder');
    stemC = _col(d, 'mushStem');
    dripC = _col(d, 'mushDrip');
    eyeC = _col(d, 'mushEye');
    veilC = _col(d, 'mushVeil');
    glowC = _col(d, 'mushGlowColor');
  }
  final _Page p;
  final GameItemDesign d;
  final int seed;
  late final String form, surface, under, stem;
  late final bool glow, veil;
  late final int capC, patC, underC, stemC, dripC, eyeC, veilC, glowC;

  /// A colour as it glows (lit from inside, toward the glow colour).
  int lit(int c, [double k = 1]) =>
      glow ? mix(mix(c, glowC, 0.45 * k), 0xFFFFFFFF, 0.18 * k) : c;

  void each(Tex t, int Function(int x, int y, double u, double v) at) {
    final w = t.w.toInt(), h = t.h.toInt();
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final gx = t.x.toInt() + x, gy = t.y.toInt() + y;
        p.set(gx, gy, at(gx, gy, (x + 0.5) / w, (y + 0.5) / h));
      }
    }
  }

  /// A round map: [at] gets how far out (0..1) and the angle.
  void polar(Tex t, int Function(int x, int y, double s, double a) at) {
    final rad = t.w / 2 - 1.2;
    final cx = t.x + t.w / 2, cy = t.y + t.h / 2;
    each(t, (x, y, u, v) {
      final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
      final s = math.min(1.0, math.sqrt(dx * dx + dy * dy) / rad);
      return at(x, y, s, math.atan2(dx, dy));
    });
  }

  // ---------------------------------------------------------- cap

  /// The cap's own skin (matte, or glossy for jelly) in colour [c].
  int skin(int c, int x, int y) => switch (form) {
    'jelly' => _enamelTile.texel(c, x, y, gain: 0.25),
    'shelf' => _leatherTile.texel(c, x, y, gain: 0.35),
    _ => _rubberTile.texel(c, x, y, gain: 0.32),
  };

  /// A point of the cap's map: (sx, sy) across the disc.
  int capAt(int x, int y, double s, double a) {
    final sx = s * math.sin(a), sy = s * math.cos(a);
    var c = capC;
    if (form == 'morel') return honeycomb(x, y, s, a);
    switch (surface) {
      case 'fade':
        final t = _smooth(
          0.15,
          0.95,
          s + 0.08 * (_n3(sx * 4, sy * 4, 1, seed) - 0.5),
        );
        c = mix(capC, patC, t);
      case 'stripes':
        const k = 12;
        final ph = a / (2 * math.pi) * k + 0.18 * math.sin(s * 6 + seed);
        final f = _fr(ph);
        final edge = s < 0.14 ? 0.0 : _smooth(0.14, 0.3, s);
        if (f > 0.5 && edge > 0) c = mix(capC, patC, edge);
        // (A deeper line down each stripe's middle.)
        if ((f - 0.75).abs() < 0.04 && edge > 0) c = shade(c, 0.9);
      case 'zones':
        final wob = 0.5 * (_n3(sx * 3, sy * 3, 2, seed) - 0.5);
        final b = s * 9 + wob;
        final band = b.floor() % 3;
        c = switch (band) {
          0 => capC,
          1 => patC,
          _ => mix(capC, 0xFF26262B, 0.35),
        };
        if (_fr(b) < 0.1) c = mix(c, 0xFFFFFFFF, 0.3);
        // (Fine hairs across the bands.)
        if (_h3((a * 60).floor(), x, 4, seed) > 0.8) c = shade(c, 0.93);
      case 'spots':
        c = spots(c, x, y, s, sx, sy);
      case 'scales':
        c = scales(c, s, a);
      case 'frosted':
        final n = _n3(sx * 9, sy * 9, 3, seed);
        final m = _n3(sx * 22, sy * 22, 4, seed);
        final dense =
            0.3 + 0.5 * _smooth(0.55, 1, s) + 0.3 * (1 - _smooth(0, 0.3, s));
        if (n * 0.7 + m * 0.5 > 1.05 - dense * 0.5) {
          c = mix(patC, 0xFFFFFFFF, 0.15 * m);
        } else if (m > 0.75) {
          c = mix(capC, patC, 0.5);
        }
      case 'speckled':
        final hsh = _h3(x, y, 5, seed);
        final clump = _n3(sx * 7, sy * 7, 6, seed);
        if (hsh > 0.9 - 0.12 * clump) c = mix(patC, capC, 0.15);
      default:
        // (Darker in the middle, mottled.)
        final m = _n3(sx * 5, sy * 5, 7, seed);
        c = shade(c, 0.94 + 0.1 * m - 0.06 * (1 - _smooth(0, 0.25, s)));
    }
    // (The rim's edge a shade darker; the top's grain.)
    if (s > 0.93 && form != 'shelf') c = shade(c, 0.9);
    return lit(skin(c, x, y), s < 0.5 ? 1 : 0.8);
  }

  /// Raised flecks: each a lighter top and a darker foot.
  int spots(int c, int x, int y, double s, double sx, double sy) {
    const g = 0.2;
    final gx = (sx / g).floor(), gy = (sy / g).floor();
    for (var j = -1; j <= 1; j++) {
      for (var i = -1; i <= 1; i++) {
        final cx = gx + i, cy = gy + j;
        if (_h3(cx, cy, 8, seed) < 0.18) continue;
        final px = (cx + 0.2 + 0.6 * _h3(cx, cy, 9, seed)) * g;
        final py = (cy + 0.2 + 0.6 * _h3(cx, cy, 10, seed)) * g;
        final ps = math.sqrt(px * px + py * py);
        if (ps > 0.96) continue;
        var rr =
            g *
            (0.17 + 0.17 * _h3(cx, cy, 11, seed)) *
            (1 - 0.45 * _smooth(0.6, 1, ps));
        final dx = sx - px, dy = sy - py;
        final dd = math.sqrt(dx * dx + dy * dy);
        // (A ragged edge.)
        final ang = math.atan2(dx, dy);
        rr *=
            0.85 +
            0.3 * _n3(math.cos(ang) * 2 + cx, math.sin(ang) * 2 + cy, 12, seed);
        if (dd < rr) {
          final lightSide = (-dx - dy) / (rr * 1.4);
          var t = mix(patC, 0xFFFFFFFF, 0.12 * lightSide.clamp(0.0, 1.0));
          if (dd > rr * 0.72 && dx + dy > 0) t = shade(t, 0.82);
          if (_h3(x, y, 13, seed) > 0.8) t = shade(t, 0.93);
          return t;
        }
        // (The cap darkens a little round each fleck.)
        if (dd < rr * 1.25) c = shade(c, 0.9);
      }
    }
    return c;
  }

  /// Pointed scales in rows, tips toward the rim.
  int scales(int c, double s, double a) {
    const rows = 6;
    final row = (s * rows).floor();
    final v = _fr(s * rows);
    final m = math.max(5, (row * 4 + 4).round());
    final w = a / (2 * math.pi) * m + row * 0.5;
    final u = _fr(w) - 0.5;
    // (Each scale its own size.)
    final width =
        (0.3 + 0.14 * _h3(w.floor(), row, 31, seed)) * math.pow(1 - v, 0.7);
    if (row == 0 && s < 0.08) return mix(capC, patC, 0.4);
    if (u.abs() < width) {
      var t = patC;
      if (u.abs() > width - 0.08) t = shade(patC, 0.8);
      if (v > 0.8) t = shade(t, 0.88);
      return t;
    }
    return shade(c, 0.92);
  }

  /// A morel's pits and ridges (a stinkhorn's head too).
  int honeycomb(int x, int y, double s, double a) {
    final k = 3.2;
    final px = math.cos(a) * k, py = math.sin(a) * k, pz = s * 7.5;
    var f1 = 9.0, f2 = 9.0;
    final ix = px.floor(), iy = py.floor(), iz = pz.floor();
    for (var dz = -1; dz <= 1; dz++) {
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final cx = ix + dx, cy = iy + dy, cz = iz + dz;
          final fx = cx + _h3(cx * 7 + cz, cy, 21, seed);
          final fy = cy + _h3(cx, cy * 7 + cz, 22, seed);
          final fz = cz + _h3(cx, cy, cz * 7 + 23, seed);
          final dd = math.sqrt(
            (px - fx) * (px - fx) +
                (py - fy) * (py - fy) +
                (pz - fz) * (pz - fz),
          );
          if (dd < f1) {
            f2 = f1;
            f1 = dd;
          } else if (dd < f2) {
            f2 = dd;
          }
        }
      }
    }
    final ridge = f2 - f1;
    int c;
    if (ridge < 0.13) {
      c = mix(patC, 0xFFFFFFFF, 0.08 * (0.13 - ridge) / 0.13);
    } else {
      // (Deeper toward a pit's middle.)
      c = mix(capC, 0xFF101014, 0.25 * _smooth(0.13, 0.5, ridge));
    }
    if (surface == 'fade') c = mix(c, patC, 0.35 * _smooth(0.3, 1, s));
    if (surface == 'speckled' && _h3(x, y, 24, seed) > 0.92)
      c = mix(c, patC, 0.6);
    return lit(_rubberTile.texel(c, x, y, gain: 0.25));
  }

  // ---------------------------------------------------------- under

  int underAt(int x, int y, double s, double a) {
    var c = underC;
    if (form == 'cup') {
      // (The bright inside, deeper in the middle, a sheen.)
      c = mix(shade(underC, 0.78), underC, _smooth(0, 0.7, s));
      if (_n3(math.sin(a) * 3, math.cos(a) * 3, s * 4, seed) > 0.72) {
        c = mix(c, 0xFFFFFFFF, 0.12);
      }
      return lit(_enamelTile.texel(c, x, y, gain: 0.2));
    }
    if (form == 'earthstar') {
      // (The star's fleshy top, cracked.)
      if (_n3(math.sin(a) * 8, math.cos(a) * 8, s * 9, seed) > 0.74) {
        c = shade(c, 0.8);
      }
      return lit(_paperTile.texel(c, x, y, gain: 0.4));
    }
    if (form == 'shelf') {
      // (Fine pores under a shelf fan.)
      if (_h3(x, y, 30, seed) > 0.72) c = shade(c, 0.82);
      return lit(_paperTile.texel(c, x, y, gain: 0.3));
    }
    // A cap's underside: s 0.3 at the stem, 1 at the rim.
    final t = ((s - 0.3) / 0.7).clamp(0.0, 1.0);
    switch (under) {
      case 'gills':
        final f = _fr(a / (2 * math.pi) * 54);
        if (f < 0.4) c = shade(c, 0.72);
        if (t < 0.12) c = shade(c, 0.8);
      case 'pores':
        final gx = (x / 2).floor(), gy = (y / 2).floor();
        if ((x + y).isEven && _h3(gx, gy, 31, seed) > 0.35) c = shade(c, 0.7);
      case 'ridges':
        final f = _fr(a / (2 * math.pi) * 22 + 0.6 * math.sin(t * 5 + a * 3));
        if (f < 0.32) c = shade(c, 0.78);
      case 'teeth':
        if (_h3(x, y, 32, seed) > 0.6) c = shade(c, 0.82);
      default:
        if (_h3(x, y, 33, seed) > 0.85) c = shade(c, 0.92);
    }
    // (Deeper toward the stem, in the cap's shade.)
    c = shade(c, 0.82 + 0.18 * t);
    return lit(_paperTile.texel(c, x, y, gain: 0.3), 0.7);
  }

  // ---------------------------------------------------------- strips

  int stemAt(int x, int y, double u, double v) {
    var c = stemC;
    if (stem == 'shaggy') {
      // (Ragged bands, as the cap's scales.)
      final row = (v * 14).floor();
      final f = _fr(v * 14);
      final w = _fr(u * 9 + row * 0.5) - 0.5;
      if (w.abs() < 0.4 * (1 - f)) {
        c = shade(mix(stemC, patC, 0.4), f > 0.6 ? 0.86 : 1);
      }
    }
    // (Fibres down it; the foot earthy.)
    if (_h3(x, 0, 34, seed) > 0.75) c = shade(c, 0.94);
    c = mix(c, shade(stemC, 0.62), 0.5 * _smooth(0.86, 1, v));
    if (v < 0.06) c = shade(c, 0.88);
    return lit(_paperTile.texel(c, x, y, gain: 0.35), 0.8);
  }

  int bodyAt(int x, int y, double u, double v) {
    var c = capC;
    switch (surface) {
      case 'fade':
        c = mix(patC, capC, _smooth(0.05, 0.75, v));
      case 'speckled':
        if (_h3(x, y, 35, seed) > 0.88) c = mix(patC, capC, 0.2);
    }
    final m = _n3(u * 6, v * 10, 5, seed);
    c = shade(c, 0.93 + 0.1 * m);
    return lit(_rubberTile.texel(c, x, y, gain: 0.3));
  }

  // ---------------------------------------------------------- bits

  int veilAt(int x, int y, double u, double v) {
    if (!veil) return veilC;
    // A net of cells, round it 16 times: threads, and nothing between.
    const nx = 16, ny = 7;
    final px = u * nx, py = v * ny;
    var f1 = 9.0, f2 = 9.0;
    final ix = px.floor(), iy = py.floor();
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        final cx = ix + dx, cy = iy + dy;
        final wx = cx % nx;
        final fx = cx + 0.15 + 0.7 * _h3(wx, cy, 40, seed);
        final fy = cy + 0.15 + 0.7 * _h3(wx, cy, 41, seed);
        final dd = math.sqrt((px - fx) * (px - fx) + (py - fy) * (py - fy));
        if (dd < f1) {
          f2 = f1;
          f1 = dd;
        } else if (dd < f2) {
          f2 = dd;
        }
      }
    }
    final top = v < 0.05, hem = v > 0.96;
    if (!top && !hem && f2 - f1 > 0.17 + 0.08 * v) return 0;
    return lit(_paperTile.texel(veilC, x, y, gain: 0.3), 0.6);
  }

  int eyeAt(int x, int y, double u, double v) {
    final ex = (u - 0.5) * 2, ey = (0.5 - v) * 2;
    final r = math.sqrt(ex * ex + ey * ey);
    final lid = 0.3 + 0.12 * ex * ex;
    final low = -0.74 + 0.1 * ex * ex;
    if (r > 0.98 || ey > lid + 0.07 || ey < low - 0.05) {
      // The lid: the cap's colour, a crease along it.
      var c = shade(capC, ey > lid + 0.07 && ey < lid + 0.18 ? 0.8 : 0.95);
      if (ey < low - 0.05 && ey > low - 0.14) c = shade(capC, 0.85);
      return lit(_rubberTile.texel(c, x, y, gain: 0.25));
    }
    if (ey > lid - 0.02 || ey < low + 0.02) return 0xFF1C1820;
    final ir = math.sqrt(ex * ex + (ey + 0.04) * (ey + 0.04));
    if (math.sqrt((ex + 0.18) * (ex + 0.18) + (ey - 0.12) * (ey - 0.12)) <
        0.1) {
      return 0xFFFFFFFF;
    }
    if (ir < 0.19) return 0xFF101014;
    if (ir < 0.5) {
      final ray = _h3((math.atan2(ex, ey + 0.04) * 9).floor(), 0, 42, seed);
      var c = mix(eyeC, ray > 0.5 ? 0xFFFFFFFF : 0xFF101014, 0.18);
      if (ir > 0.44) c = shade(eyeC, 0.55);
      return c;
    }
    // (The white, shaded toward its edge and under the lid.)
    final w = mix(0xFFF6F1E4, 0xFFB9AFA0, _smooth(0.6, 1.0, r));
    return ey > lid - 0.16 ? shade(w, 0.85) : w;
  }

  void paint() {
    polar(MushAtlas.cap, capAt);
    polar(MushAtlas.under, underAt);
    each(MushAtlas.stem, stemAt);
    each(MushAtlas.body, bodyAt);
    each(MushAtlas.veil, veilAt);
    each(MushAtlas.eye, eyeAt);
    each(MushAtlas.gill, (x, y, u, v) {
      var c = shade(underC, 0.86 + 0.1 * v);
      if (v > 0.82) c = mix(c, 0xFFFFFFFF, 0.1);
      if (u < 0.1) c = shade(c, 0.85);
      return lit(_paperTile.texel(c, x, y, gain: 0.25), 0.6);
    });
    each(MushAtlas.drip, (x, y, u, v) {
      var c = shade(dripC, 0.85 + 0.15 * v);
      if ((u - 0.32).abs() < 0.12) c = mix(c, 0xFFFFFFFF, 0.35);
      return c;
    });
    each(MushAtlas.drop, (x, y, u, v) {
      final c = mix(dripC, 0xFFFFFFFF, v < 0.3 ? 0.3 : 0);
      return c;
    });
    each(MushAtlas.ring, (x, y, u, v) {
      final c = shade(mix(stemC, 0xFFFFFFFF, 0.08), 0.85 + 0.15 * (1 - v));
      return lit(_paperTile.texel(c, x, y, gain: 0.35), 0.7);
    });
    each(MushAtlas.spine, (x, y, u, v) {
      final base = mushGilled.contains(form) ? underC : capC;
      var c = shade(base, 1 - 0.2 * v);
      if (u < 0.2) c = shade(c, 0.88);
      return lit(_paperTile.texel(c, x, y, gain: 0.3), 0.7);
    });
  }
}

/// The page of [d] (a mushroom), [scale] times the PS1's texels.
Uint32List paintMushroomPage(GameItemDesign d, int scale) {
  final p = _blank();
  _MushPaint(p, d).paint();
  return _scaled(p, scale);
}

/// The mushroom maker's paint for another maker to use on its own page
/// (the Monster Creator's walking mushroom): the same cap patterns,
/// undersides, stems, net veil and lidded eye, as colours at a place.
/// [d] is a mushroom design: its `mushForm`, `mushSurface`, `mushUnder`,
/// `mushStem`, `mushGlow` and `mushVeil` parts and its colours are read.
/// The texel ([x], [y]) only places the grain.
class MushSkin {
  MushSkin(GameItemDesign d) : _p = _MushPaint(_blank(), d);
  final _MushPaint _p;

  /// The cap's top: [s] 0 at the apex to 1 at the rim, [a] round it.
  int cap(int x, int y, double s, double a) => _p.capAt(x, y, s, a);

  /// The underside: [s] 0.3 at the stem to 1 at the rim.
  int under(int x, int y, double s, double a) => _p.underAt(x, y, s, a);

  /// The stem: [u] round it, [v] 0 at its top to 1 at its foot.
  int stem(int x, int y, double u, double v) => _p.stemAt(x, y, u, v);

  /// The net veil ([u] round, [v] down): 0 between its threads.
  int veil(int x, int y, double u, double v) => _p.veilAt(x, y, u, v);

  /// A lidded eye seen from the front (its lid in the cap's colour).
  int eye(int x, int y, double u, double v) => _p.eyeAt(x, y, u, v);

  /// [c] as it glows when the design does (else [c]).
  int lit(int c, [double k = 1]) => _p.lit(c, k);
}
