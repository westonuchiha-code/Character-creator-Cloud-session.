part of 'ps2_paint.dart';

// Straps, rings, chains, buckles and spikes over the low-poly figures' tops,
// and over the skin beside them.

// A harness's straps on one side, seen from in front and from behind: from,
// to, half as wide as they are (metres on her figure, up from the chest);
// its rings: where, how big.
typedef _Strap = (double, double, double, double, double);

const _ringFront = <_Strap>[
  (0.05, 0.2, 0.0, 0.098, 0.0062),
  (0.0, 0.09, 0.15, 0.026, 0.0062),
  (0.0, -0.058, 0.2, -0.058, 0.0075),
];
const _ringBack = <_Strap>[
  (0.0, 0.1, 0.05, 0.2, 0.0062),
  (0.0, 0.1, 0.15, 0.026, 0.0062),
  (0.0, 0.1, 0.0, -0.058, 0.0062),
  (0.0, -0.058, 0.2, -0.058, 0.0075),
];
const _crossFront = <_Strap>[
  (0.05, 0.2, 0.0, 0.106, 0.0058),
  (0.0, 0.106, 0.066, 0.036, 0.0058),
  (0.066, 0.036, 0.15, 0.062, 0.0058),
  (0.066, 0.036, 0.0, -0.042, 0.0058),
  (0.0, -0.042, 0.075, -0.14, 0.0058),
  (0.0, -0.146, 0.2, -0.146, 0.0068),
];
const _cageBack = <_Strap>[
  (0.0, 0.2, 0.0, -0.05, 0.0085),
  (0.0, 0.12, 0.085, 0.165, 0.006),
  (0.0, 0.085, 0.14, 0.105, 0.006),
  (0.0, 0.05, 0.15, 0.03, 0.006),
];

extension _HarnessPaint on _Ps2Painter {
  // Links of chain [e] metres off their middle, [along] them; null: beside.
  _Rgb? _links(double e, double along, _Rgb metal) => e > 0.0036
      ? null
      : _mul(metal, (along / 0.0096) % 1.0 < 0.5 ? 1.12 - 100 * e : 0.52);

  // A chain hanging from ([ax], [ay]) to ([bx], [by]), [deep] lower between.
  _Rgb? _sagging(
    double x,
    double v,
    (double, double) a,
    (double, double) b,
    double deep,
    _Rgb metal,
  ) {
    final t = (x - a.$1) / (b.$1 - a.$1);
    if (t < 0 || t > 1) return null;
    final y = a.$2 + (b.$2 - a.$2) * t - 4 * deep * t * (1 - t);
    final slope = (b.$2 - a.$2 - 4 * deep * (1 - 2 * t)) / (b.$1 - a.$1);
    final e = (v - y).abs() / math.sqrt(1 + slope * slope);
    return _links(e, x * (1 + slope.abs()), metal);
  }

  // A buckle [x], [y] off its middle: its frame and its tongue.
  _Rgb? _buckleOn(double x, double y, _Rgb metal) {
    final e = _box(x, y, 0, 0, 0.0145, 0.0125);
    if (e > 0) return null;
    if (e > -0.0042) return _mul(metal, 1.12 - 90 * (e + 0.0021).abs());
    if (y.abs() < 0.0016 && x > -0.004) return _mul(metal, 0.95);
    return null;
  }

  // What lies over a top and over the skin beside it, or null.
  _Rgb? _harnessOver(LowTopLook w, _At p) {
    final has = w.trims.contains;
    final front = p.nz > 0;
    final rings = has(LowTopTrim.harnessRings);
    final cross = has(LowTopTrim.harnessCross);
    final cage = has(LowTopTrim.cageBack) && !front;
    final swags = has(LowTopTrim.chainSwags) && front;
    if (!rings && !cross && !cage && !swags) return null;
    final sx = p.x / s, x = sx.abs(), v = (p.y - _upTo(0)) / s;
    final metal = _topColour(ColorChannel.trim);
    final l = _Ps2Painter.lit(p) + 0.04;
    if (front && (rings || cross)) {
      for (final (rx, ry, r) in [
        if (rings) (0.0, 0.094, 0.0135),
        if (rings) (0.062, -0.058, 0.0125),
        if (cross) (0.066, 0.036, 0.0115),
        if (cross) (0.0, -0.042, 0.0115),
      ]) {
        final dx = x - rx, dy = v - ry;
        final q = (math.sqrt(dx * dx + dy * dy) - r).abs();
        if (q < 0.0034) return _mul(metal, 1.15 - 110 * q + 6 * dy);
      }
    }
    final straps = [
      if (rings) ...(front ? _ringFront : _ringBack),
      if (cross) ...(front ? _crossFront : _ringBack),
      if (cage) ..._cageBack,
    ];
    for (final (ax, ay, bx, by, wide) in straps) {
      final e = _seg(x, v, ax, ay, bx, by) - wide;
      if (e > 0) continue;
      // (A rivet near either end.)
      final long = math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2));
      for (final at in [0.024 / long, 1 - 0.024 / long]) {
        final dx = x - ax - (bx - ax) * at, dy = v - ay - (by - ay) * at;
        final q = math.sqrt(dx * dx + dy * dy) / 0.0032;
        if (q < 1) return _mul(metal, 1.2 - 0.5 * q);
      }
      final edge = 0.24 * rSmooth(-0.0022, 0, e);
      return _mul(_topColour(ColorChannel.outer), (l - edge).clamp(0.4, 1.1));
    }
    if (rings && front) {
      final e = _seg(x, v, 0.004, 0.08, 0.06, -0.048);
      if (_links(e, v, metal) case final on?) return on;
    }
    if (swags) {
      for (final (from, at, deep) in const [
        (0.092, -0.052, 0.022),
        (0.1, -0.06, 0.045),
        (0.106, -0.068, 0.07),
      ]) {
        final on = _sagging(sx, v, (-from, at), (from, at), deep, metal);
        if (on != null) return on;
      }
    }
    return null;
  }

  // How high net is worn over the skin there.
  bool _netted(LowTopLook w, _At p) {
    if (!w.trims.contains(LowTopTrim.netBody)) return false;
    if (w.line != LowTopLine.strapless) return true;
    return (p.y - _upTo(0)) / s < _netTop(p);
  }

  double _netTop(_At p) => 0.088 + 0.016 * rSmooth(0.05, 0.14, p.x.abs() / s);

  // Net on the bare skin ([skin]) round a top, bound where it ends.
  _Rgb _netSkin(LowTopLook w, _At p, _Rgb skin) {
    if (!_netted(w, p)) return skin;
    if (w.line == LowTopLine.strapless &&
        (p.y - _upTo(0)) / s > _netTop(p) - 0.0065) {
      return _mul(_topColour(ColorChannel.under), _Ps2Painter.lit(p));
    }
    final u = _TrouserPaint._across(p) * (p.x < 0 ? -1 : 1);
    return _netOver(skin, u, f.neckY - p.y, 0.95);
  }

  // The tufts of long fur dyed in bands of four colours.
  (_Rgb, double) _dyedFur(double u, double v, double l) {
    final wave = 0.012 * math.sin(u * 60) + 0.02 * (_noise(u * 90, 3) - 0.5);
    final n = ((v + wave) / 0.0135).floor() % 4;
    final ink = _topColour(
      const [
        ColorChannel.trim,
        ColorChannel.under,
        ColorChannel.outer,
        ColorChannel.accent,
      ][n],
    );
    return (ink, l + 0.3 * (_noise(u * 420, v * 60) - 0.5) + 0.05);
  }

  (_Rgb, double)? _harnessSewn(
    LowTopLook w,
    _At p,
    _Rgb c,
    double l,
    double u,
    double up,
  ) {
    final has = w.trims.contains;
    final front = p.nz > 0, sx = p.x / s, x = sx.abs();
    final v = (p.y - _upTo(0)) / s;
    final hem = (_topHemY - _upTo(0)) / s;
    final waist = (f.spineY - _upTo(0)) / s;
    final second = _topColour(ColorChannel.accent);
    final metal = _topColour(ColorChannel.trim);
    var on = false;

    if (has(LowTopTrim.arch)) {
      // (A knit yoke and sleeves in an arch over a strapless top.)
      final e =
          math.sqrt(math.pow(x / 0.094, 2) + math.pow((v - 0.03) / 0.088, 2)) -
          1;
      final inner = v < 0.036 + 0.35 * x * x;
      if (front ? (e < 0 || v < -0.05) : v < -0.056) {
        if (!inner) {
          if (has(LowTopTrim.archLaced)) {
            // (A cord crossing from side to side, tied below.)
            final t = ((v - 0.036) / 0.024) % 1.0;
            final d = ((t * 2 - 1).abs() - x / 0.07).abs() * 0.0105;
            if (d < 0.0021 && x < 0.074) return (metal, l + 0.1);
          }
          return (skinLit(1), skinLight(p) - 0.2 * rSmooth(-0.09, 0, e) + 0.02);
        }
        c = second;
        l += _Ps2Painter.crease((v - 0.033).abs(), 0.002, 0.2);
        l -= front ? 0.2 * rSmooth(-0.1, 0, e) * rSmooth(-0.05, -0.03, v) : 0;
        if (!front || v < -0.05) l -= 0.18 * rSmooth(-0.066, -0.052, v);
        on = true;
      } else if (front ? e < 0.09 : v < -0.046) {
        l += 0.07 * math.sin(u * 900);
        on = true;
      }
      if (front && has(LowTopTrim.archLaced)) {
        final ends = math.min(
          _seg(sx, v, -0.002, 0.034, -0.016, -0.07),
          _seg(sx, v, 0.002, 0.034, 0.012, -0.086),
        );
        final loop = _loopBow(sx, v - 0.034);
        if (ends < 0.0024 || loop < 0) return (metal, l + 0.06);
      }
    }
    if (has(LowTopTrim.pinafore)) {
      final in_ = front
          ? _poly(const [0, 0.044, 0.062, 0.044, 0.075, 0.2, 0, 0.2], x, v)
          : _poly(const [0, 0.07, 0.056, 0.07, 0.072, 0.2, 0, 0.2], x, v);
      final arm = x - 0.114 + 0.1 * math.max(0, 0.08 - v);
      final e = math.max(-in_, v > 0.02 ? arm : -9.0);
      if (e < 0) {
        c = second;
        l += _Ps2Painter.crease((e + 0.006).abs(), 0.002, 0.14);
        if (front) {
          for (final at in const [0.026, -0.046, -0.118]) {
            final dx = x - 0.042, dy = v - at;
            final q = math.sqrt(dx * dx + dy * dy) / 0.0086;
            if (q < 1) {
              return (metal, 1.2 - 0.35 * q - 0.5 * rBell(q - 0.62, 0.1));
            }
            l -= 0.2 * rSmooth(1.5, 1, q);
          }
        }
      } else {
        l -= 0.17 * rSmooth(0.009, 0, e);
      }
      on = true;
    }
    if (has(LowTopTrim.netBody)) {
      if (v < -0.06) {
        c = _netSkin(
          w,
          p,
          skinLit(skinLight(p) - 0.1 * rSmooth(-.075, -.06, v)),
        );
        l = 1;
        if (v > -0.066) {
          c = _topColour(ColorChannel.top);
          l = _Ps2Painter.lit(p) - 0.1;
        }
      }
      on = true;
    }
    if (has(LowTopTrim.cupStuds) && front && v > -0.058) {
      final q = _studAt(sx, v, 0.0132, 0.0062);
      final r = math.sqrt(math.pow((x - 0.066) / 0.058, 2) + v * v / 0.0031);
      if (r < 1.02) {
        // (Cones, lit from above.)
        if (q < 1) return (metal, 1.28 - 0.85 * q);
        l -= 0.28;
        on = true;
      }
    }
    if (has(LowTopTrim.spikeEdge)) {
      final near = _photoEdge(w, p);
      const step = 0.0145;
      final t = ((u / s / step) % 1.0 - 0.5) * 2;
      if (near > 0 && near < 0.024 && t.abs() < 0.92 * near / 0.024) {
        return (metal, 1.15 - 0.55 * (t - 0.2).abs());
      }
      if (near < 0.029) {
        l -= 0.16;
        on = true;
      }
    }
    if (has(LowTopTrim.rivets)) {
      final near = math.min(_photoEdge(w, p), (v - hem).abs());
      final t = ((u / s / 0.021) % 1.0 - 0.5) * 0.021;
      final q = math.sqrt(t * t + math.pow(near - 0.0095, 2)) / 0.0036;
      if (q < 1) return (metal, 1.25 - 0.6 * q * q);
      l += _Ps2Painter.crease((near - 0.017).abs(), 0.0018, 0.14);
      on = true;
    }
    if (has(LowTopTrim.hipPlates)) {
      // (Curved plates lying over the hips, each edge catching the light.)
      final e = waist + 0.02 - v - (front ? 0.5 : 0.3) * x + 0.045;
      if (e > 0 && x > 0.02) {
        final t = (e / 0.021) % 1.0;
        l += 0.17 - 0.34 * t + 0.2 * rBell(t - 0.08, 0.05);
        on = true;
      }
      // (A dark slit in at each side.)
      if (front) {
        final cut = _poly(
          const [0.062, -0.062, 0.1, -0.05, 0.1, -0.066, 0.07, -0.07],
          x,
          v,
        );
        if (cut < 0) return (second, l - 0.15);
      }
    }
    if (has(LowTopTrim.slashes) && front) {
      for (final (at, half) in const [
        (0.05, 0.04),
        (0.028, 0.036),
        (0.007, 0.03),
      ]) {
        final d = (v - at).abs() - 0.0052 * (1 - math.pow(x / half, 4));
        if (x < half && d < 0) return (skinLit(1), skinLight(p) - 0.16);
        final q = math.sqrt(
          math.pow(x - half - 0.004, 2) + math.pow(v - at, 2),
        );
        if (q < 0.0042) return (metal, 1.2 - 90 * q);
      }
      final dx = x - 0.072, dy = v - 0.026;
      final q = (math.sqrt(dx * dx + dy * dy) - 0.0105).abs();
      if (q < 0.0026) return (metal, 1.1 - 100 * q);
      if (dx.abs() < 0.0052 && v > 0.034 && v < 0.12) {
        l -= 0.1 + 0.12 * rSmooth(0.003, 0.005, dx.abs());
        on = true;
      }
    }
    if (has(LowTopTrim.buckles)) {
      final net = has(LowTopTrim.netBody);
      final from = net ? -0.078 : 0.012, step = net ? 0.034 : 0.041;
      final n = ((from - v) / step).round();
      final dy = v - from + n * step;
      if (n >= 0 && v > hem + 0.012) {
        final wide = net ? 0.0115 : 0.0078;
        if (front) {
          if (_buckleOn(sx, dy, metal) case final b?) return (b, 1);
        }
        final inside = net || front && x < 0.07 + 0.02 * n * 0.5;
        if (inside && dy.abs() < wide) {
          final q =
              math.sqrt(
                math.pow(((x / 0.024) % 1.0 - 0.5) * 0.024, 2) + dy * dy,
              ) /
              0.0026;
          if (q < 1 && x > 0.02) return (metal, 1.1 - 0.4 * q);
          return (
            second,
            _Ps2Painter.lit(p) +
                0.03 -
                0.22 * rSmooth(wide - .002, wide, dy.abs()),
          );
        }
        if (inside && dy.abs() < wide + 0.005) l -= 0.14;
        on = true;
      }
    }
    if (has(LowTopTrim.chainFront) && front) {
      for (final at in const [0.03, -0.016, -0.062, -0.108]) {
        if (at < hem + 0.012) continue;
        final dx = x - 0.044, dy = v - at;
        final q = math.sqrt(dx * dx + dy * dy) / 0.0074;
        if (q < 1) return (metal, 1.25 - 0.5 * q * q);
        final chain = _sagging(sx, v, (-0.04, at), (0.04, at), 0.012, metal);
        if (chain != null) return (chain, 1);
      }
      l += _Ps2Painter.crease(x, 0.002, 0.28);
      on = true;
    }
    if (has(LowTopTrim.contrast)) {
      // (Seams sewn in the second colour: down the front, along its edges.)
      final near = math.min(_photoEdge(w, p), (v - hem).abs());
      final e = math.min(
        (near - 0.006).abs(),
        (x - 0.052 - 0.16 * (v - waist).abs()).abs(),
      );
      if (e < 0.0017 && ((u + v) / 0.0062) % 1.0 < 0.72) {
        return (second, l + .1);
      }
    }
    if (has(LowTopTrim.furEdge)) {
      final near = _photoEdge(w, p);
      final tooth = ((u / s / 0.062) % 1.0 - 0.5).abs() * 2;
      final deep = 0.034 + 0.042 * (1 - tooth) + 0.004 * _noise(u * 700, 1);
      if (near < deep) return _dyedFur(u / s, near, l);
      l -= 0.2 * rSmooth(deep + 0.012, deep, near);
      on = true;
    }
    if (has(LowTopTrim.ribbonFront) && front) {
      final d = (x - 0.03 - 0.12 * math.max(0, v)).abs() - 0.0088;
      final wave = 0.0018 * math.sin(v * 2 * math.pi / 0.0085);
      if (d < wave) {
        final hole = ((v / 0.0125) % 1.0 - 0.5).abs() < 0.2 && d < -0.0062;
        return (second, l + 0.06 - (hole ? 0.4 : 0) - 0.12 * rBell(d, 0.0015));
      }
    }
    if (has(LowTopTrim.smallBow) && front) {
      final at = (_topLineMiddle(w) - 0.006).clamp(-0.03, 0.12);
      final d = _loopBow(sx, v - at);
      if (d < 0) return (second, l + 0.12 + 14 * d.clamp(-0.01, 0.0));
      if (d < 0.005) {
        l -= 0.16;
        on = true;
      }
    }
    return on ? (c, l) : null;
  }

  // How high the middle of its neck is over the chest.
  double _topLineMiddle(LowTopLook w) =>
      _strapCuts[w.line]?.front[3] ?? (w.line == LowTopLine.vee ? 0.032 : 0.05);

  // A bow of thin ribbon: below 0 on it.
  double _loopBow(double x, double y) {
    final ax = x.abs();
    final loop = _poly(
      const [0, 0.002, 0.012, 0.0105, 0.021, 0.008, 0.021, -0.006, 0, -0.002],
      ax,
      y,
    );
    final tail = _poly(
      const [0, 0, 0.005, 0, 0.0145, -0.026, 0.008, -0.027],
      ax,
      y,
    );
    return math.min(math.min(loop, tail), ax + y.abs() - 0.0042);
  }

  // A small horned doll of our own: ram's horns, a mask, a buttoned coat.
  _Rgb? _imp(double x, double y, _Rgb a, _Rgb b) {
    final ax = x.abs(), hy = y - 0.28;
    // Its horns, curled round beside its head.
    final dx = ax - 0.56, dy = hy - 0.1;
    final r = math.sqrt(dx * dx + dy * dy), t = math.atan2(dy, dx);
    final coil = (r - 0.27 + 0.045 * t).abs();
    if (coil < 0.105 && ax > 0.3) {
      return (t * 5 + 9) % 1.0 < 0.22 ? _mul(b, 0.6) : b;
    }
    // A flame of hair.
    if (hy > 0.3 && hy < 0.86 - 1.6 * ax + 0.16 * math.sin(x * 21)) {
      return _mul(a, 0.72);
    }
    final head = ax * ax / 0.17 + hy * hy / 0.155;
    if (head < 1) {
      final eye =
          math.pow((ax - 0.19) / 0.12, 2) + math.pow((hy + 0.03) / 0.15, 2);
      if (eye < 1) return eye < 0.12 ? a : const (0.07, 0.06, 0.09);
      final grin = (hy + 0.27 - 0.8 * ax * ax).abs();
      if (ax < 0.15 && grin < 0.018) return const (0.07, 0.06, 0.09);
      return head > 0.86 ? _mul(a, 0.72) : a;
    }
    // Its coat, its boots.
    if (y < 0 && y > -0.62 && ax < 0.2 - 0.32 * y) {
      if (ax < 0.028 && ((y / 0.13) % 1.0 - 0.5).abs() < 0.22) return a;
      return ax > 0.17 - 0.32 * y ? _mul(b, 0.6) : _mul(b, 0.85);
    }
    if (y <= -0.62 && y > -0.98 && (ax - 0.17).abs() < (y < -0.85 ? .15 : .1)) {
      return y < -0.93 ? _mul(a, 0.7) : a;
    }
    final tail = _seg(x, y, 0.33, -0.5, 0.62, -0.25);
    return tail < 0.035 ? b : null;
  }

  // Two ribbons printed on the chest.
  _Rgb? _twoBows(double x, double y, _Rgb a) {
    final ax = (x.abs() - 0.74) / 2.1, ay = (y - 0.1) / 2.1;
    final loop = _poly(
      const [0, 0.02, 0.1, 0.13, 0.21, 0.1, 0.2, -0.04, 0, -0.02],
      ax.abs(),
      ay,
    );
    final tail = _poly(
      const [0.0, 0, 0.05, 0, 0.13, -0.27, 0.07, -0.25, 0.04, -0.3],
      ax.abs(),
      ay,
    );
    final d = math.min(math.min(loop, tail), ax.abs() + ay.abs() - 0.045);
    if (d > 0) return null;
    return loop < -0.028 && ax.abs() > 0.05 ? _mul(a, 0.72) : a;
  }
}
