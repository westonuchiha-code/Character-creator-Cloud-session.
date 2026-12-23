// A texture page being finished in the painted look: its colours as
// numbers to work on, and the brush work every page shares (softened ink,
// light and shade laid on, grain, a soft edge, the fit to a look's size).
import 'dart:math' as math;
import 'dart:typed_data';

/// Device pixels per PS1 texel the painted look is painted at, whatever
/// the look's own: a coarser look's page is this one made smaller, so
/// the same picture is on every look.
const paintedScale = 4;

double _smooth(double t) {
  final k = t.clamp(0.0, 1.0);
  return k * k * (3 - 2 * k);
}

/// 0..1 from [a] to [b], eased.
double ramp(double x, double a, double b) => _smooth((x - a) / (b - a));

/// A soft round spot: 1 at its middle, gone about two [rx]/[ry] out.
double spot(double dx, double rx, double dy, double ry) {
  final u = dx / rx, v = dy / ry;
  return math.exp(-(u * u + v * v));
}

/// A page [size] texels square at [scale] pixels a texel.
class PaintedPage {
  PaintedPage(this.px, this.size, this.scale)
    : n = size * scale,
      r = Float32List(size * scale * size * scale),
      g = Float32List(size * scale * size * scale),
      b = Float32List(size * scale * size * scale) {
    for (var i = 0; i < px.length; i++) {
      final c = px[i];
      r[i] = ((c >> 16) & 255).toDouble();
      g[i] = ((c >> 8) & 255).toDouble();
      b[i] = (c & 255).toDouble();
    }
  }

  /// The painter's pixels (their alpha is kept as it is).
  final Uint32List px;
  final int size, scale, n;
  final Float32List r, g, b;

  /// The colours of skin: light and shade laid on skin are warm, on
  /// everything else cool ([light]).
  int skin = 0, skinShade = 0;

  /// How much the colour at [i] is skin (0..1): how near it is to the
  /// line from [skin] to [skinShade].
  double skinAt(int i) {
    final ar = ((skin >> 16) & 255).toDouble(),
        ag = ((skin >> 8) & 255).toDouble(),
        ab = (skin & 255).toDouble();
    final dr = ((skinShade >> 16) & 255) - ar,
        dg = ((skinShade >> 8) & 255) - ag,
        db = (skinShade & 255) - ab;
    final len = dr * dr + dg * dg + db * db;
    final pr = r[i] - ar, pg = g[i] - ag, pb = b[i] - ab;
    final t = len < 1 ? 0.0 : ((pr * dr + pg * dg + pb * db) / len);
    final k = t.clamp(-0.5, 1.6);
    final er = pr - dr * k, eg = pg - dg * k, eb = pb - db * k;
    final d = math.sqrt(er * er + eg * eg + eb * eb);
    return (1 - (d - 10) / 34).clamp(0.0, 1.0);
  }

  /// Lays light (above 0) or shade (below) on pixel [i]: shade deepens
  /// the colour and turns it (skin warm and red, cloth cool and blue),
  /// light lifts it toward a warm white.
  void light(int i, double a) {
    if (a == 0) return;
    if (a < 0) {
      final d = math.min(1.0, -a);
      final s = skinAt(i);
      // (What full shade leaves of each colour.)
      final kr = 0.50 + 0.22 * s, kg = 0.44 + 0.04 * s, kb = 0.62 - 0.16 * s;
      r[i] *= 1 - d * (1 - kr);
      g[i] *= 1 - d * (1 - kg);
      b[i] *= 1 - d * (1 - kb);
    } else {
      final d = math.min(1.0, a);
      r[i] += (255 - r[i]) * d;
      g[i] += (250 - g[i]) * d * 0.96;
      b[i] += (236 - b[i]) * d * 0.86;
    }
  }

  /// The amounts [amount] gives over the whole page (texels from its
  /// corner), to lay on with [lightMap] or [glazeMap]: worked out once
  /// for every page that shares them.
  Float32List mapOf(double Function(double x, double y) amount) {
    final out = Float32List(n * n);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        out[y * n + x] = amount((x + 0.5) / scale, (y + 0.5) / scale);
      }
    }
    return out;
  }

  /// [light] over the whole page, by [map] ([mapOf]).
  void lightMap(Float32List map) {
    for (var i = 0; i < map.length; i++) {
      light(i, map[i]);
    }
  }

  /// Blends [color] over the page by [map] ([mapOf]; 0..1), on skin only
  /// if [onSkin].
  void glazeMap(Float32List map, int color, {bool onSkin = false}) {
    final cr = (color >> 16) & 255, cg = (color >> 8) & 255, cb = color & 255;
    for (var i = 0; i < map.length; i++) {
      var a = map[i].toDouble();
      if (a <= 0.004) continue;
      if (onSkin) a *= skinAt(i);
      if (a > 1) a = 1;
      r[i] += (cr - r[i]) * a;
      g[i] += (cg - g[i]) * a;
      b[i] += (cb - b[i]) * a;
    }
  }

  /// A blurred copy of the colours ([radius] pixels, twice over).
  (Float32List, Float32List, Float32List) blurred(double radius) =>
      _blurred(math.max(1, (radius * scale).round()));

  (Float32List, Float32List, Float32List) _blurred(int radius) {
    Float32List pass(Float32List src) {
      final tmp = Float32List(src.length), out = Float32List(src.length);
      final w = 2 * radius + 1;
      for (var round = 0; round < 2; round++) {
        final from = round == 0 ? src : out;
        // Across.
        for (var y = 0; y < n; y++) {
          final row = y * n;
          var sum = 0.0;
          for (var k = -radius; k <= radius; k++) {
            sum += from[row + k.clamp(0, n - 1)];
          }
          for (var x = 0; x < n; x++) {
            tmp[row + x] = sum / w;
            sum +=
                from[row + math.min(n - 1, x + radius + 1)] -
                from[row + math.max(0, x - radius)];
          }
        }
        // Down.
        for (var x = 0; x < n; x++) {
          var sum = 0.0;
          for (var k = -radius; k <= radius; k++) {
            sum += tmp[k.clamp(0, n - 1) * n + x];
          }
          for (var y = 0; y < n; y++) {
            out[y * n + x] = sum / w;
            sum +=
                tmp[math.min(n - 1, y + radius + 1) * n + x] -
                tmp[math.max(0, y - radius) * n + x];
          }
        }
      }
      return out;
    }

    return (pass(r), pass(g), pass(b));
  }

  /// Drawn lines become painted ones: what is thin and much darker than
  /// the colours round it ([radius] texels) is taken [strength] of the
  /// way to a deep tone of those colours ([deep] of their brightness),
  /// so a black outline reads as the shade of what it is drawn on; with
  /// [lights], thin light strokes are taken that much of the way down to
  /// the colours round them too. Left of [fromX] texels nothing is
  /// touched. ([round]: the colours round each pixel, if at hand:
  /// [blurred].)
  void softenInk({
    double radius = 1.5,
    double strength = 0.5,
    double deep = 0.55,
    double lights = 0,
    double fromX = 0,
    (Float32List, Float32List, Float32List)? round,
  }) {
    final (br, bg, bb) = round ?? blurred(radius);
    final x0 = (fromX * scale).round();
    for (var y = 0; y < n; y++) {
      for (var x = x0; x < n; x++) {
        final i = y * n + x;
        final lp = 0.30 * r[i] + 0.59 * g[i] + 0.11 * b[i];
        final lb = 0.30 * br[i] + 0.59 * bg[i] + 0.11 * bb[i];
        // (A thin light stroke, a fold's ridge: laid in softer too.)
        if (lights > 0 && lp > lb * 1.12 + 6) {
          final t = math.min(1.0, (lp - lb * 1.12 - 6) / 60) * lights;
          r[i] += (br[i] * 1.08 - r[i]) * t;
          g[i] += (bg[i] * 1.08 - g[i]) * t;
          b[i] += (bb[i] * 1.08 - b[i]) * t;
          continue;
        }
        final edge = lb * 0.82;
        if (lp >= edge || edge < 1) continue;
        final t = math.min(1.0, (edge - lp) / edge * 1.8) * strength;
        r[i] += (br[i] * deep - r[i]) * t;
        g[i] += (bg[i] * deep * 0.94 - g[i]) * t;
        b[i] += (bb[i] * deep - b[i]) * t;
      }
    }
  }

  /// No colour is left pure black: the darkest are lifted toward [tone]
  /// by [amount] (paint, not ink).
  void liftBlacks(int tone, {double amount = 0.5}) {
    final tr = (tone >> 16) & 255, tg = (tone >> 8) & 255, tb = tone & 255;
    for (var i = 0; i < r.length; i++) {
      final l = (0.30 * r[i] + 0.59 * g[i] + 0.11 * b[i]) / 255;
      if (l > 0.45) continue;
      final k = 1 - l / 0.45;
      final t = k * k * amount;
      r[i] += (tr - r[i]) * t;
      g[i] += (tg - g[i]) * t;
      b[i] += (tb - b[i]) * t;
    }
  }

  /// The unevenness of a brush: slow patches a little lighter and darker
  /// and a little warmer and cooler ([amount]: the most, of 1), the same
  /// every time for the same page.
  void grain({double amount = 0.03, double patch = 5}) {
    double lattice(int x, int y, int seed) {
      var h = x * 374761393 + y * 668265263 + seed * 2147483647;
      h = (h ^ (h >> 13)) * 1274126177;
      h ^= h >> 16;
      return (h & 0xFFFF) / 0xFFFF * 2 - 1;
    }

    double noise(double x, double y, int seed) {
      final xi = x.floor(), yi = y.floor();
      final fx = _smooth(x - xi), fy = _smooth(y - yi);
      final a = lattice(xi, yi, seed), c = lattice(xi + 1, yi, seed);
      final d = lattice(xi, yi + 1, seed), e = lattice(xi + 1, yi + 1, seed);
      return a + (c - a) * fx + (d - a) * fy + (a - c - d + e) * fx * fy;
    }

    // (The same patches for every page of this size: worked out once.)
    final (vs, ws) = _grain[(n, scale, patch)] ??= () {
      final vs = Float32List(n * n), ws = Float32List(n * n);
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final tx = x / scale / patch, ty = y / scale / patch;
          vs[y * n + x] =
              noise(tx, ty, 1) * 0.65 + noise(tx * 2.7, ty * 2.7, 2) * 0.35;
          ws[y * n + x] = noise(tx * 0.8 + 9, ty * 0.8 + 4, 3) * 0.5;
        }
      }
      return (vs, ws);
    }();
    for (var i = 0; i < vs.length; i++) {
      final v = vs[i] * amount, w = ws[i] * amount;
      r[i] *= 1 + v + w;
      g[i] *= 1 + v;
      b[i] *= 1 + v - w;
    }
  }

  static final _grain = <(int, int, double), (Float32List, Float32List)>{};

  /// Brush strokes run together: each colour is taken toward the colours
  /// round it ([radius] texels), the more the nearer it is to them
  /// ([keep]: how far apart, of 255, two colours stay apart), so bars of
  /// light and shade melt into the form while prints, stripes and edges
  /// stand. Left of [fromX] texels nothing is touched.
  void melt({
    double radius = 1.2,
    double keep = 55,
    double fromX = 0,
    (Float32List, Float32List, Float32List)? round,
  }) {
    final (br, bg, bb) = round ?? blurred(radius);
    final x0 = (fromX * scale).round();
    for (var y = 0; y < n; y++) {
      for (var x = x0; x < n; x++) {
        final i = y * n + x;
        final dr = br[i] - r[i], dg = bg[i] - g[i], db = bb[i] - b[i];
        final d2 = (dr * dr + dg * dg + db * db) / (keep * keep);
        final t = math.exp(-d2);
        r[i] += dr * t;
        g[i] += dg * t;
        b[i] += db * t;
      }
    }
  }

  /// The painted look's palette: every colour a little greyer ([mute],
  /// of 1) and a little nearer [toward] ([wash]), the whites held under
  /// [top] (of 255): paint on a ground, not flat screen colour.
  void grade({
    double mute = 0.18,
    int toward = 0xFF8A8478,
    double wash = 0.06,
    double top = 244,
  }) {
    final tr = (toward >> 16) & 255,
        tg = (toward >> 8) & 255,
        tb = toward & 255;
    for (var i = 0; i < r.length; i++) {
      final l = 0.30 * r[i] + 0.59 * g[i] + 0.11 * b[i];
      var cr = r[i] + (l - r[i]) * mute;
      var cg = g[i] + (l - g[i]) * mute;
      var cb = b[i] + (l - b[i]) * mute;
      cr += (tr - cr) * wash;
      cg += (tg - cg) * wash;
      cb += (tb - cb) * wash;
      r[i] = math.min(top, cr);
      g[i] = math.min(top, cg);
      b[i] = math.min(top - 4, cb);
    }
  }

  /// Folds and brush strokes in cloth: long soft streaks of light and
  /// shade ([amount]: the most, of 1), slanting, on everything but skin
  /// (which takes a little of it, [onSkin]). The same for every page of
  /// this size.
  void strokes({double amount = 0.12, double onSkin = 0.2}) {
    final map = _strokes[(n, scale)] ??= () {
      double lattice(int x, int y, int seed) {
        var h = x * 374761393 + y * 668265263 + seed * 2147483647;
        h = (h ^ (h >> 13)) * 1274126177;
        h ^= h >> 16;
        return (h & 0xFFFF) / 0xFFFF * 2 - 1;
      }

      double noise(double x, double y, int seed) {
        final xi = x.floor(), yi = y.floor();
        final fx = _smooth(x - xi), fy = _smooth(y - yi);
        final a = lattice(xi, yi, seed), c = lattice(xi + 1, yi, seed);
        final d = lattice(xi, yi + 1, seed), e = lattice(xi + 1, yi + 1, seed);
        return a + (c - a) * fx + (d - a) * fy + (a - c - d + e) * fx * fy;
      }

      final out = Float32List(n * n);
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final tx = x / scale, ty = y / scale;
          // (Two sets of streaks, slanting either way: long along the
          // slant, a few texels across.)
          final a = noise((tx + ty * 0.45) / 3.2, (ty - tx * 0.45) / 13, 11);
          final b = noise((tx - ty * 0.6) / 4.5, (ty + tx * 0.6) / 16, 12);
          final v = a * 0.62 + b * 0.38;
          // (Sharper on the shade side: a crease, then a soft ridge.)
          out[y * n + x] = v < 0 ? -math.pow(-v, 0.8).toDouble() : v * 0.8;
        }
      }
      return out;
    }();
    for (var i = 0; i < map.length; i++) {
      final s = skinAt(i);
      light(i, map[i] * amount * (1 - s * (1 - onSkin)));
    }
  }

  static final _strokes = <(int, int), Float32List>{};

  /// A soft edge on everything ([passes] times one pixel's worth).
  void soften([int passes = 1]) {
    for (var k = 0; k < passes; k++) {
      for (final c in [r, g, b]) {
        final tmp = Float32List(c.length);
        for (var y = 0; y < n; y++) {
          final row = y * n;
          for (var x = 0; x < n; x++) {
            final l = c[row + math.max(0, x - 1)],
                m = c[row + x],
                rr = c[row + math.min(n - 1, x + 1)];
            tmp[row + x] = (l + 2 * m + rr) / 4;
          }
        }
        for (var y = 0; y < n; y++) {
          final up = math.max(0, y - 1) * n, dn = math.min(n - 1, y + 1) * n;
          final row = y * n;
          for (var x = 0; x < n; x++) {
            c[row + x] = (tmp[up + x] + 2 * tmp[row + x] + tmp[dn + x]) / 4;
          }
        }
      }
    }
  }

  /// The finished page at [to] pixels a texel (ARGB; a look coarser than
  /// it was painted at gets it made smaller; the PS1's in 15-bit colour,
  /// like the console). [bits]: how many of each colour's 8 bits are
  /// kept on the other looks (fewer: a smaller file for a picture a
  /// character has hundreds of, its faces).
  Uint32List fit(int to, {int bits = 8}) {
    final keep = to == 1 ? 5 : bits;
    final f = scale ~/ to, m = size * to;
    final out = Uint32List(m * m);
    for (var y = 0; y < m; y++) {
      for (var x = 0; x < m; x++) {
        var sr = 0.0, sg = 0.0, sb = 0.0, sa = 0.0;
        for (var j = 0; j < f; j++) {
          for (var i = 0; i < f; i++) {
            final at = (y * f + j) * n + x * f + i;
            final a = (px[at] >>> 24).toDouble();
            sr += r[at] * a;
            sg += g[at] * a;
            sb += b[at] * a;
            sa += a;
          }
        }
        if (sa <= 0) continue;
        // (A cut-out stays a cut-out: there or not.)
        final alpha = f == 1 ? (sa.round()) : (sa / (f * f) >= 127.5 ? 255 : 0);
        if (alpha == 0) continue;
        int ch(double v) {
          var c = (v / sa).round().clamp(0, 255);
          if (keep < 8) {
            c >>= 8 - keep;
            c = (c << (8 - keep)) | (c >> (2 * keep - 8));
          }
          return c;
        }

        out[y * m + x] =
            (alpha << 24) | (ch(sr) << 16) | (ch(sg) << 8) | ch(sb);
      }
    }
    return out;
  }
}
