part of 'ps2_paint.dart';

// Punk and club clothes from the owner's photos: studs, patches, torn edges
// and nets, and their prints (all our own).

extension _PunkPaint on _Ps2Painter {
  // How far a place is from the middle of the nearest of a field of studs
  // (1: its edge).
  double _studAt(double u, double v, double step, double r) {
    final j = (v / step).floor();
    final x = ((u / step + 0.5 * (j % 2)) % 1.0 - 0.5) * step;
    final y = (v / step - j - 0.5) * step;
    return math.sqrt(x * x + y * y) / r;
  }

  (_Rgb, double)? _studded(_Rgb metal, double q) =>
      q < 1 ? (metal, 1.25 - 0.62 * q * q) : null;

  _Rgb _netOver(_Rgb skin, double u, double v, double l) {
    const at = 0.0155;
    final a = ((u + v * 0.8) / at) % 1.0, b = ((u - v * 0.8) / at) % 1.0;
    final d = math.min(math.min(a, 1 - a), math.min(b, 1 - b));
    return _mix(
      skin,
      _mul(_topColour(ColorChannel.under), l),
      rSmooth(0.17, 0.11, d),
    );
  }

  _Rgb _pearl(double u, double v, _Rgb c) {
    final t = 0.5 + 0.5 * math.sin(9 * u + 13 * v + 5 * _fbm(u * 7, v * 7));
    return t < 0.5
        ? _mix(c, _topColour(ColorChannel.accent), rSmooth(0.1, 0.5, t))
        : _mix(
            _topColour(ColorChannel.accent),
            _topColour(ColorChannel.trim),
            rSmooth(0.5, 0.95, t),
          );
  }

  // A small patch: its kind at ([x], [y]), 1 half its size; null: off it.
  _Rgb? _patch(int kind, double x, double y) {
    const black = (0.08, 0.08, 0.1), white = (0.93, 0.91, 0.86);
    final hot = _topColour(ColorChannel.accent);
    final pale = _topColour(ColorChannel.trim);
    if (x.abs() > 1 || y.abs() > 1) return null;
    final sewn = x.abs() > 0.86 || y.abs() > 0.86;
    final r = math.sqrt(x * x + y * y);
    switch (kind) {
      case 0: // A skull.
        if (sewn) return white;
        final head = x * x / 0.36 + math.pow(y - 0.15, 2) / 0.3 < 1;
        final jaw = x.abs() < 0.34 && y < 0 && y > -0.62;
        if (!head && !jaw) return black;
        final eye = math.pow(x.abs() - 0.26, 2) + math.pow(y - 0.08, 2);
        final teeth = y < -0.32 && ((x / 0.17) % 1.0) < 0.25;
        return eye < 0.03 || teeth ? black : white;
      case 1: // A bolt.
        if (sewn) return black;
        final d = _poly(
          const [
            0.2, 0.75, -0.45, -0.1, -0.05, -0.1, -0.2, -0.75, 0.45, 0.12, //
            0.05, 0.12,
          ],
          x,
          y,
        );
        return d < 0 ? pale : hot;
      case 2: // Checks.
        if (sewn) return hot;
        return ((x * 2.2).floor() + (y * 2.2).floor()).isEven ? black : white;
      case 3: // An eye.
        if (sewn) return pale;
        final lid = y.abs() < 0.55 * (1 - x * x);
        if (!lid) return hot;
        return r < 0.17
            ? black
            : r < 0.36
            ? pale
            : white;
      default: // A round pin.
        if (r > 0.98) return null;
        if (r > 0.8) return _mul(white, 0.7);
        final bite = kind.isEven
            ? x.abs() < 0.16 || y.abs() < 0.16
            : y > 0.1 * x;
        return bite
            ? (kind % 3 == 0 ? black : white)
            : (kind % 4 < 2 ? hot : pale);
    }
  }

  // (On a chest or a back: where, how big, which.)
  static const _patches = [
    (0.093, 0.035, 0.028, 0.026, 0),
    (-0.092, 0.046, 0.024, 0.018, 1),
    (-0.1, -0.012, 0.027, 0.027, 3),
    (0.1, -0.045, 0.024, 0.03, 2),
    (0.074, 0.088, 0.0095, 0.0095, 4),
    (0.1, 0.082, 0.0085, 0.0085, 5),
    (-0.075, 0.092, 0.0095, 0.0095, 7),
    (-0.103, 0.083, 0.0085, 0.0085, 6),
    (-0.075, 0.016, 0.008, 0.008, 8),
  ];

  static const _lapel = [
    0.0, 0.19, 0.075, 0.175, 0.094, 0.125, 0.078, 0.118, 0.098, 0.092, //
    0.03, -0.02, 0.0, -0.02,
  ];

  (_Rgb, double)? _punkSewn(
    LowTopLook w,
    _At p,
    _Rgb c,
    double l,
    double u,
    double up,
  ) {
    final has = w.trims.contains;
    final front = p.nz > 0, x = p.x.abs() / s, sx = p.x / s;
    final v = (p.y - _upTo(0)) / s;
    final hem = (_topHemY - _upTo(0)) / s;
    final second = _topColour(ColorChannel.accent);
    final third = _topColour(ColorChannel.trim);
    var on = false;
    final fold = front && w.sewn.contains(LowTopSewn.lapels)
        ? _poly(_lapel, x, v)
        : 1.0;
    if (has(LowTopTrim.leopardLapels) && fold < 0) {
      c = _photoPrint(LowTopWeave.leopard, sx, v, 0.021, [
        second,
        const (0.09, 0.06, 0.05),
        _mul(second, 0.72),
        second,
      ]);
      on = true;
    }
    if (has(LowTopTrim.bigPockets) && front) {
      final at = math.max(hem + 0.058, -0.16);
      final box = _box(x, v, 0.085, at, 0.036, 0.042);
      if (box < 0) {
        final flap = v - at - 0.014;
        final snap = math.sqrt(
          math.pow(x - 0.085, 2) + math.pow(flap - 0.007, 2),
        );
        if (snap < 0.0052) return (third, 1.1);
        return (
          _mul(second, 1),
          l + 0.02 - 0.24 * rSmooth(-0.01, 0, flap) * (flap < 0 ? 1 : 0),
        );
      }
    }
    if (has(LowTopTrim.photos) && v < 0.1 && up > 0.05) {
      final on = _photos(u / s, v + 0.6, 0.07, 0.0745);
      if (on != null) return (on, 0.3 + 0.7 * l);
    }
    if (has(LowTopTrim.welded)) {
      final gap = _coatGap(p) / s;
      final open = front && gap > 0;
      final e = [
        (v - 0.072).abs(),
        if (!front) x,
        if (front) (x - (open ? gap + 0.03 : 0.018)).abs(),
        if (v > 0.0) (x - 0.128 + 0.3 * v).abs(),
        (v - hem - 0.022).abs(),
        if (open) x - gap,
        (v - hem).abs(),
      ].reduce(math.min);
      if (e < 0.0024) return (second, l + 0.05);
    }
    if (has(LowTopTrim.slantZips) && front) {
      for (final (ax, ay, bx, by) in const [
        (0.062, 0.03, 0.118, 0.062),
        (0.07, -0.1, 0.112, -0.175),
      ]) {
        final d = _seg(x, v, ax, ay, bx, by);
        if (d < 0.0034) {
          final tooth = ((v - x) / 0.0062) % 1.0 < 0.5;
          return (tooth ? (0.8, 0.81, 0.84) : (0.42, 0.42, 0.46), 0.95);
        }
        if (d < 0.0085) {
          if (has(LowTopTrim.whiteEdge) && d > 0.0055) {
            return (second, l + 0.05);
          }
          l -= 0.12;
          on = true;
        }
      }
    }
    if (has(LowTopTrim.whiteEdge)) {
      final gap = _coatGap(p) / s;
      final edge = math.min(
        fold < 0 ? -fold : 9.0,
        math.min(front && gap > 0 && v < -0.02 ? x - gap : 9.0, up * 0.07),
      );
      if (edge < 0.0062) return (second, l + 0.08);
    }
    if (has(LowTopTrim.studs) || has(LowTopTrim.studAll)) {
      final all = has(LowTopTrim.studAll);
      final thick =
          all ||
          fold < -0.008 ||
          v > (front ? 0.112 : 0.098) && fold > 0.004 ||
          v < hem + 0.075 && (!front || x > 0.05) ||
          front && x > 0.105 && v < -0.02 && v > -0.09;
      final q = thick
          ? _studAt(u / s, v, 0.0138, 0.0047)
          : _studAt(u / s, v, 0.043, 0.0047);
      if (_studded(third, q) case final stud?) return stud;
      if (q < 1.6) {
        l -= 0.2;
        on = true;
      }
    }
    if (has(LowTopTrim.spine) && !front) {
      final step = 0.021, n = ((0.11 - v) / step).floor();
      final y = (0.11 - v) / step - n - 0.5;
      if (n >= 0 && v > hem + 0.012) {
        final bone = math.max(x / 0.0085, y.abs() / 0.36) < 1;
        final wing = (y.abs() / 0.2 + (x - 0.008) / 0.012) < 1 && x > 0.008;
        final rib = n >= 1 && n < 9
            ? (0.11 - v - (n + 0.35) * step - 1.7 * x * x + 0.05 * x).abs()
            : 9.0;
        final long = 0.075 + 0.028 * math.sin(n * 0.36);
        if (bone || wing || rib < 0.0034 && x > 0.017 && x < long) {
          return (third, l + 0.04);
        }
      }
    }
    if (has(LowTopTrim.fangsBack) && !front) {
      final y = v - 0.012;
      // The cord's knot between the shoulders, its tassel down to the teeth.
      final ky = v - 0.098, kx = sx;
      final a = math.atan2(ky, kx), r = math.sqrt(kx * kx + ky * ky);
      final petal = 0.014 + 0.011 * math.cos(a * 4).abs();
      if ((r - petal).abs() < 0.0032 || r < 0.0055) return (second, l + 0.1);
      if (x < 0.0024 && v < 0.08 && v > 0.045) return (second, l);
      if (v < 0.047 && v > 0.006 && x < 0.005 + 0.09 * (0.047 - v)) {
        final cap = v > 0.038;
        return (
          cap ? second : third,
          l + 0.12 * math.sin(sx * 2600) - (cap ? 0.1 : 0),
        );
      }
      // The mouth: black, a row of teeth down and one up.
      final lip = 0.047 * math.sqrt(math.max(0, 1 - math.pow(x / 0.105, 2)));
      final my = y + 0.055 - 1.6 * x * x;
      if (my.abs() < lip + 0.005 && x < 0.108) {
        if (my.abs() > lip) return (second, l);
        final tooth = 1 - (((x / 0.021) % 1.0) - 0.5).abs() * 2;
        final long = (x / 0.021).floor() == 2 ? 0.042 : 0.024;
        if (lip - my.abs() < long * tooth) {
          return ((0.95, 0.93, 0.86), l + 0.05);
        }
        final tongue = my < -0.004 && x < 0.036;
        return (tongue ? _mul(second, 0.8) : (0.09, 0.05, 0.07), l);
      }
    }
    if (has(LowTopTrim.patches)) {
      if (front && fold > -0.02 || !front && v > 0.075) {
        for (final (cx, cy, pw, ph, kind) in _patches) {
          final ink = _patch(
            kind,
            ((front ? sx : -sx) - cx) / pw,
            (v - cy) / ph,
          );
          if (ink != null) return (ink, 0.35 + 0.65 * l);
          if (((sx - cx) / pw).abs() < 1.14 && ((v - cy) / ph).abs() < 1.14) {
            l -= 0.12;
            on = true;
          }
        }
      }
      if (!front) {
        // The big one: the thing in the bonfire, a line sewn round it.
        final e = _box(sx, v, 0, -0.028, 0.074, 0.08);
        if (e < 0) {
          if (e > -0.004) return (third, l);
          final ink = _topPrint(
            LowTopPrint.bonfire,
            -sx / 0.058,
            (v + 0.028) / 0.062,
          );
          return (ink ?? const (0.08, 0.07, 0.09), 0.35 + 0.65 * l);
        }
        l -= 0.14 * rSmooth(0.008, 0, e);
        on = true;
      }
    }
    if (has(LowTopTrim.frayed)) {
      final n = _noise(u * 420, 3);
      if (up * 0.07 < 0.005 + 0.011 * n) {
        return (_mix(c, (0.93, 0.92, 0.9), 0.55), l + 0.05);
      }
      if (w.sleeves != null) {
        final out = f.shoulderX + 0.022, ax = p.x.abs();
        final ex = math.max(0.0, out - ax) / (out - 0.128 * s);
        final ey = math.min(0.0, (p.y - f.shoulderY + 0.012) / 0.098);
        final d = (math.sqrt(ex * ex + ey * ey) - 1) * 0.05;
        if (d > 0 && d < 0.0035 + 0.006 * _noise(p.y * 420, 5)) {
          return (_mix(c, (0.93, 0.92, 0.9), 0.55), l + 0.05);
        }
      }
    }
    if (has(LowTopTrim.netUnder)) {
      // (Slashes across it, the net and the skin in them.)
      for (final (cx, cy, half, wide) in const [
        (0.045, -0.075, 0.042, 0.0085),
        (-0.052, -0.115, 0.05, 0.0095),
        (0.03, -0.158, 0.038, 0.0075),
        (-0.07, 0.03, 0.022, 0.006),
      ]) {
        final a = ((front ? sx : -sx) - cx) / half;
        if (a.abs() >= 1) continue;
        final d = (v - cy - 0.25 * a * half).abs() - wide * (1 - a * a);
        if (d < 0) {
          return (_netOver(skinLit(skinLight(p) - 0.14), u, p.y, 0.9), 1);
        }
        if (d < 0.003) return (_mix(c, (1, 1, 1), 0.3), l);
      }
    }
    return on ? (c, l) : null;
  }

  (_Rgb, double)? _punkSleeve(
    LowTopLook w,
    double psi,
    double t,
    double up,
    _Rgb c,
    double l,
  ) {
    final has = w.trims.contains;
    if (has(LowTopTrim.studs)) {
      final q = t < 0.28
          ? _studAt(psi * 0.0009, t * 0.25, 0.0138, 0.0047)
          : _studAt(psi * 0.0009, t * 0.25, 0.045, 0.0047);
      if (_studded(_topColour(ColorChannel.trim), q) case final on?) return on;
      if (q < 1.6) return (c, l - 0.18);
    }
    if (has(LowTopTrim.welded)) {
      final seam = (psi - 90).abs() * 0.0009;
      if (seam < 0.0024 || (t - 1.72).abs() < 0.01 || up < 0.0035) {
        return (_topColour(ColorChannel.accent), l + 0.05);
      }
    }
    if (has(LowTopTrim.whiteEdge) && up < 0.0065) {
      return (_topColour(ColorChannel.accent), l + 0.06);
    }
    return null;
  }

  // ------------------------------------------------------------- prints

  _Rgb? _thorns(double x, double y, _Rgb a, _Rgb b) {
    final ax = x.abs();
    y -= 0.15;
    var d = 9.0;
    for (var i = 0; i < 9; i++) {
      final cx = 0.07 + 0.15 * i;
      final h =
          (0.38 + 0.4 * _hash(i, 3)) * (1.2 - 0.4 * cx) + (i == 7 ? 0.45 : 0);
      final reach = y > 0 ? h : h * (0.7 + 0.8 * _hash(i, 9));
      final t = y.abs() / reach;
      if (t >= 1) continue;
      final lean = 0.5 * (_hash(i, 5) - 0.5) * y + 0.05 * math.sin(y * 9 + i);
      d = math.min(d, (ax - cx - lean).abs() - 0.075 * (1 - t));
    }
    if (ax < 1.45) {
      d = math.min(
        d,
        (y - 0.14 * math.sin(ax * 12)).abs() - 0.07 * (1 - ax / 1.45),
      );
    }
    if (d < 0) return a;
    return d < 0.045 ? b : null;
  }

  _Rgb? _bonfire(double x, double y, _Rgb a, _Rgb b, _Rgb ink) {
    // The thing: horns, slanting eyes, a grin full of teeth.
    final ax = x.abs(), fy = y - 0.32;
    final face = ax * ax / 0.2 + fy * fy / 0.17;
    final horn = _poly(
      const [0.2, 0.28, 0.44, 0.1, 0.62, 0.5, 0.5, 0.86, 0.46, 0.5],
      ax,
      fy,
    );
    if (face < 1 || horn < 0) {
      final eye = _poly(const [0.07, 0.0, 0.3, 0.15, 0.27, -0.03], ax, fy);
      if (eye < 0) return b;
      final my = fy + 0.17 - 0.5 * ax * ax;
      final open = 0.085 * (1 - ax * ax / 0.09);
      if (ax < 0.3 && my.abs() < open) {
        final tooth = (((ax / 0.1) % 1.0) - 0.5).abs() * 2;
        return my.abs() > open * tooth ? b : a;
      }
      return face < 1 && face > 0.84 ? _mul(ink, 0.7) : ink;
    }
    // Flames up round it, brighter at the heart.
    if (ax > 1.15 || y < -1.1) return null;
    double tongue(double k, double seed) {
      final lick = (((x + seed) * k + 0.25 * math.sin(y * 5 + seed)) % 1.0);
      return 1 - (lick - 0.5).abs() * 2;
    }

    final high = (1 - ax * ax / 1.32) * 1.25;
    final outer = y + 1.1 - high * (0.35 + 0.95 * tongue(2.1, 0.3));
    if (outer > 0) return null;
    final inner = y + 1.1 - high * (0.08 + 0.7 * tongue(2.6, 0.8));
    return inner < 0 ? b : a;
  }

  _Rgb? _dripping(double x, double y, _Rgb a, _Rgb b) {
    final cy = y - 0.42, r = math.sqrt(x * x + cy * cy);
    if (r < 0.8) {
      if (r > 0.73) return a;
      final top = x * x + math.pow(cy - 0.365, 2);
      final low = x * x + math.pow(cy + 0.365, 2);
      if (top < 0.012) return a;
      if (low < 0.012) return b;
      final light = top < 0.133
          ? false
          : low < 0.133
          ? true
          : x > 0;
      return light ? a : b;
    }
    // Its paint running down.
    if (cy > 0 || x.abs() > 0.78) return null;
    final n = ((x + 0.78) / 0.156).floor(), mid = -0.702 + 0.156 * n;
    final from = -math.sqrt(math.max(0, 0.64 - mid * mid));
    final long = 0.12 + 0.75 * _hash(n, 21);
    final wide = 0.05 + 0.02 * _hash(n, 4);
    final end = from - long;
    if (cy > end) {
      final t = (cy - end) / long;
      return (x - mid).abs() < wide * (0.75 + 0.7 * t * t) ? a : null;
    }
    final q = math.pow(x - mid, 2) + math.pow(cy - end, 2);
    return q < wide * wide * 1.3 ? a : null;
  }

  // ------------------------------------------------- skirts and trousers

  // How far up a pointed hem is cut there.
  double _points(double u, int n, double off) {
    final t = ((u * n + off) % 1.0 - 0.5).abs() * 2;
    return 0.062 * s * (1 - t);
  }

  // A ring [r] metres across its middle, [dx], [dy] off it.
  _Rgb _ringOn(_Rgb c, double dx, double dy, double r, _Rgb metal) {
    final q = (math.sqrt(dx * dx + dy * dy) - r).abs();
    if (q > 0.0048) return c;
    if (q > 0.003) return _mul(c, 0.55);
    return _mul(metal, 0.62 + 0.6 * rBell(q, 0.0014) - 14 * dy);
  }

  _Rgb _punkSkirt(
    LowSkirtPaint w,
    _Rgb c,
    double u,
    double x,
    double d,
    double deep,
    double edgeUp,
    double lit,
  ) {
    final has = w.sewn.contains, l = lit.clamp(0.4, 1.1);
    final up = deep - d;
    if (has(LowSkirtSewn.pointed)) {
      // (The upper layer's points lie between the lower one's.)
      final e = up - 0.045 * s - _points(u, 9, 0);
      if (e < 0) {
        c = _mul(_second, l * (1 - 0.4 * rSmooth(-0.02, 0, e)));
        final own = up - _points(u, 9, 0.5);
        c = _mul(c, 1 - 0.25 * rBell(own - 0.004, 0.002));
      } else if (e < 0.004) {
        c = _mul(c, 1.18);
      }
    }
    if (has(LowSkirtSewn.piping) && edgeUp > 0.002 && edgeUp < 0.0075) {
      c = _mul(_second, l * (1.05 - 40 * (edgeUp - 0.0047).abs()));
    }
    if (has(LowSkirtSewn.furPoints)) {
      final t = ((u * 13) % 1.0 - 0.5).abs() * 2;
      final tuft = 0.006 * _noise(u * 400, 2);
      final top = (0.036 + 0.044 * (1 - t) + tuft) * s;
      if (up < top) {
        final wave = 0.006 * math.sin(u * 60) + 0.012 * _noise(u * 90, 4);
        final n = ((up / s + wave) / 0.0145).floor() % 4;
        final ink = [
          _second,
          _third,
          _mix(_second, (1, 1, 1), 0.6),
          _mix(_third, _cloth, 0.4),
        ][n];
        final lay = 0.4 * (_noise(u * 700, up * 60) - 0.5);
        c = _mul(ink, (l + lay + 0.04).clamp(0.4, 1.15));
      } else {
        c = _mul(c, 1 - 0.3 * rSmooth(0.014, 0, up - top));
      }
    }
    if (has(LowSkirtSewn.scallopLaced)) {
      final t = (u * 6) % 1.0;
      final at = (0.088 + 0.03 * math.sin(t * math.pi)) * s, e = d - at;
      if (e > 0) {
        // (The gathered cloth under it, checked with fine lines.)
        final fine =
            ((x / 0.026) % 1.0 - 0.5).abs() < 0.04 ||
            ((d / 0.026) % 1.0 - 0.5).abs() < 0.04;
        final under = _mul(_second, l * (fine ? 1.18 : 1));
        c = _mul(under, 1 - 0.32 * rSmooth(0.014, 0, e));
      }
      final k = (t * 7) % 1.0 - 0.5;
      if ((e + 0.012 - 0.011 * (k.abs() * 4 - 1)).abs() < 0.002) {
        c = _mul(_third, l);
      }
      if (e.abs() < 0.003) c = _mul(_third, l * 0.9);
    }
    if (has(LowSkirtSewn.studRows)) {
      for (final at in const [0.018, 0.042, 0.066]) {
        c = _stud(
          c,
          ((x / 0.024 + (at == 0.042 ? 0.5 : 0)) % 1.0 - 0.5) * 0.024,
          up - at * s,
          0.0062,
        );
      }
    }
    if (has(LowSkirtSewn.fullZip)) {
      double zip(double at, double from) => d > from ? (x - at).abs() : 9.0;
      final e = math.min(
        zip(0, 0.0),
        math.min(zip(-0.085 * s, 0.55 * deep), zip(0.085 * s, 0.55 * deep)),
      );
      if (e < 0.0042) {
        c = _mul(_third, (d / 0.0046) % 1.0 < 0.5 ? 1.05 : 0.5);
      } else if (e < 0.012) {
        c = _mul(c, e < 0.0055 ? 0.45 : 0.78);
      }
      c = _ringOn(c, x, d - 0.03 * s, 0.0085, _third);
    }
    if (has(LowSkirtSewn.ringStraps)) {
      for (final (at, slant) in const [(0.1, 0.25), (0.19, -0.2)]) {
        final e = (d - at * s - slant * x).abs() - 0.0085;
        if (e < 0.008) {
          c = e > 0
              ? _mul(c, 1 - 0.35 * rSmooth(0.008, 0, e))
              : _mul(_second, l * (0.95 + 0.25 * rBell(e + 0.002, 0.0015)));
        }
        for (final side in const [-0.075, 0.075]) {
          final y = d - at * s - slant * side * s;
          c = _ringOn(c, x - side * s, y, 0.0145, _third);
        }
      }
    }
    if (has(LowSkirtSewn.lacedWaist)) {
      final y = 0.075 * s - d, ax = x.abs();
      // (A deep shaped waist: a point down the middle, boned.)
      final e = y - 0.32 * ax + 0.02 * s;
      if (e > 0) {
        c = _mul(_second, l * (1 - 0.16 * rBell((ax % 0.034) - 0.017, 0.0018)));
        if (ax < 0.013) {
          final t = (d / 0.016) % 1.0, k = (t - 0.5) * 0.026;
          c = (k.abs() - ax).abs() < 0.0022
              ? _mul(_third, 1.0)
              : _mul(_second, 0.4);
        }
        c = _stud(c, ax - 0.0165, ((d / 0.016) % 1.0) * 0.016, 0.0028);
        if (e < 0.004) c = _mul(_third, l);
      } else {
        c = _mul(c, 1 - 0.3 * rSmooth(-0.014, 0, e));
      }
    }
    return c;
  }

  _Rgb? _punkLeg(LowTrousers w, _At p, double a, double t, double l) {
    final has = w.sewn.contains;
    // (Metres off the middle of the front, and up from the knee.)
    final u = a * w.girth, y = p.y - f.kneeY;
    if (has(LowSewn.starsOver)) {
      for (final (x, h, r, second) in const [
        (0.02, 0.2, 0.062, true),
        (0.085, 0.06, 0.05, false),
        (-0.03, -0.08, 0.058, true),
        (0.07, -0.2, 0.05, false),
        (0.2, 0.17, 0.056, false),
        (-0.2, 0.02, 0.054, true),
        (0.23, -0.12, 0.05, true),
      ]) {
        final dx = (u - x) / r, dy = (y - h * s) / r;
        if (dx * dx + dy * dy > 1.7) continue;
        final e = _poly(_TrouserPaint._star, dx, dy);
        if (e < 0) {
          final stitch =
              rBell(e + 0.12, 0.04) * (((dx + dy) * 7) % 1.0 < .6 ? 1 : 0);
          final c = second ? _second : _third;
          return _mul(_mix(c, _mul(c, 0.5), 0.7 * stitch), l);
        }
        if (e < 0.12) return _mix(_mul(_third, l), _cloth, 0.55);
      }
    }
    if (has(LowSewn.sideLaces)) {
      final x = u - 78 * w.girth, e = x.abs();
      if (e < 0.021) {
        final k = (y / 0.024) % 1.0 - 0.5;
        final cord = ((k.abs() * 2) * 0.013 - e).abs() < 0.0024;
        final hole = math.sqrt(math.pow(e - 0.0165, 2) + math.pow(k * .024, 2));
        if (hole < 0.0034) return _mul(_third, 1.2 - 90 * hole);
        if (e < 0.0135) return cord ? _mul(_second, l) : _mul(_cloth, l * 0.4);
        return _mul(_cloth, l * 0.86);
      }
    }
    if (has(LowSewn.number) && p.x > 0) {
      // (An eight, corners cut: both legs share one picture, so it must read
      // the same way round on either.)
      final x = u - 0.02, h = y - 0.27 * s;
      double bar(double ax, double ay, double bx, double by) =>
          _seg(x, h, ax, ay, bx, by) - 0.0085;
      final e = [
        for (final side in const [-1.0, 1.0]) ...[
          bar(side * 0.026, 0.008, side * 0.026, 0.034),
          bar(side * 0.026, -0.008, side * 0.026, -0.034),
          bar(side * 0.026, 0.034, side * 0.016, 0.043),
          bar(side * 0.026, -0.034, side * 0.016, -0.043),
          bar(side * 0.026, 0.008, side * 0.016, 0),
          bar(side * 0.026, -0.008, side * 0.016, 0),
        ],
        bar(-0.016, 0.043, 0.016, 0.043),
        bar(-0.016, 0, 0.016, 0),
        bar(-0.016, -0.043, 0.016, -0.043),
      ].reduce(math.min);
      if (e < 0) return _mul(_second, l);
    }
    if (has(LowSewn.boneHand)) {
      final x = u - 0.035, h = y - 0.2 * s;
      var e = 9.0;
      // (Five fingers of three bones, a palm of long ones, the wrist.)
      for (final (i, (tx, ty)) in const [
        (-0.062, -0.012),
        (-0.036, 0.07),
        (-0.004, 0.082),
        (0.026, 0.072),
        (0.052, 0.046),
      ].indexed) {
        final bx = -0.022 + i * 0.011, by = i == 0 ? -0.03 : -0.004;
        for (final (from, to) in const [
          (0.0, 0.4),
          (0.47, 0.72),
          (0.79, 1.0),
        ]) {
          final d = _seg(
            x,
            h,
            bx + (tx - bx) * from,
            by + (ty - by) * from,
            bx + (tx - bx) * to,
            by + (ty - by) * to,
          );
          e = math.min(e, d - 0.0042);
        }
        e = math.min(e, _seg(x, h, bx * 0.6, -0.05, bx, by - 0.006) - 0.0034);
      }
      e = math.min(e, _seg(x, h, -0.008, -0.062, -0.011, -0.12) - 0.0045);
      e = math.min(e, _seg(x, h, 0.007, -0.062, 0.01, -0.12) - 0.0045);
      if (e < 0) return _mul(_third, (l * (0.82 - 40 * e)).clamp(0.4, 1.1));
      if (e < 0.0035) return _mul(_cloth, 0.35);
    }
    if (has(LowSewn.chaps)) {
      // (Open at the back and inside the thigh, belted at the top.)
      final open = t > 0.62 ? rSmooth(0.6, 1.0, t) : 0.0;
      final inner = -58 + 40 * open, outer = 168 - 60 * open;
      if (a > inner && a < outer) {
        final e = math.min(a - inner, outer - a) * w.girth;
        if (e < 0.007) return _mul(_mul(_second, 0.35), l);
        final c = _photoPrint(LowTopWeave.hide, u, p.y, 0.085, [
          _third,
          _second,
          _third,
          _second,
        ]);
        return _mul(c, l * (1 - 0.2 * rBell(e - 0.012, 0.0022)));
      }
    }
    if (has(LowSewn.sideChains)) {
      final x = (a - 90) * w.girth;
      if (_chainLoops(x, t) case final c?) return c;
    }
    return null;
  }

  // Three loops of chain beside the hip, [x] metres off the side seam.
  _Rgb? _chainLoops(double x, double t) {
    final y = (1 - t) * 0.42;
    for (final (wide, deep) in const [(0.05, 0.05), (0.064, 0.085)]) {
      if (x.abs() > wide) continue;
      final at = deep * (1 - math.pow(x / wide, 2));
      final e =
          (y - at).abs() /
          math.sqrt(1 + math.pow(2 * deep * x / wide / wide, 2));
      if (e < 0.0042) {
        final k = ((x + y) / 0.0105) % 1.0;
        return _mul(_third, k < 0.5 ? 1.1 - 90 * e : 0.55);
      }
    }
    return null;
  }

  _Rgb? _punkHips(LowTrousers w, _At p, double d, double l) {
    final has = w.sewn.contains, front = p.nz > 0;
    if (has(LowSewn.bigEyelets)) {
      final x = p.x.abs() / s, y = d / s - 0.058 - 0.05 * x;
      if (y.abs() < 0.0185) {
        final k = ((x / 0.043 + 0.5) % 1.0 - 0.5) * 0.043;
        final r = math.sqrt(k * k + y * y);
        if (r < 0.0072) return _mul(_cloth, 0.55);
        if (r < 0.0128) return _mul(_third, 1.2 - 100 * (r - 0.01).abs());
        return _mul(_second, l * (y.abs() > 0.016 ? 0.75 : 1));
      }
    }
    if (has(LowSewn.studBelts)) {
      for (final (at, lean, gap) in const [
        (0.046, 0.04, 0.0145),
        (0.076, -0.06, 0.019),
      ]) {
        final x = p.x / s, y = d / s - at - lean * x;
        if (y.abs() > 0.0115) continue;
        final k = ((x / gap) % 1.0 - 0.5) * gap;
        final q = math.max(k.abs(), y.abs()) / 0.0052;
        if (q < 1) return _mul(_third, 1.25 - 0.55 * q - (y < 0 ? 0 : 0.2));
        return _mul(_mul(_second, 0.9), l * (y.abs() > 0.0095 ? 0.7 : 1));
      }
    }
    if (has(LowSewn.wings) && !front) {
      final x = (p.x.abs() / s - 0.062).abs() / 0.036;
      final y = (0.128 - d / s) / 0.036;
      if (x < 1.1 && y.abs() < 1.1) {
        final e = _poly(
          const [
            0.06, 0.1, 0.3, 0.5, 0.7, 0.72, 1.05, 0.75, 0.85, 0.45, 0.92, //
            0.32, 0.7, 0.18, 0.74, 0.02, 0.5, -0.05, 0.5, -0.22, 0.28, -0.22,
            0.2, -0.45, 0.06, -0.3,
          ],
          x,
          y,
        );
        final rib = ((y + 0.45 * x) * 5.5) % 1.0;
        if (e < 0) return _mul(_third, l * (rib < 0.2 && x > .25 ? 0.6 : 1));
      }
    }
    if (has(LowSewn.wrapFront) && front) {
      final e = p.x / s + 0.055 + 0.42 * (d / s - 0.05);
      if (e.abs() < 0.0022) return _mul(_cloth, 0.45);
      if (e < 0 && e > -0.03) return _mul(_cloth, l * (0.72 - 9 * e));
      // (Tied at the side.)
      final x = p.x / s - 0.085, y = d / s - 0.022;
      final loop = _poly(
        const [0, -0.004, 0.026, -0.018, 0.04, -0.008, 0.036, 0.013, 0, 0.006],
        x.abs(),
        y,
      );
      final tail = _poly(
        const [0, 0, 0.009, 0, 0.026, 0.085, 0.012, 0.09],
        x.abs(),
        y - (x > 0 ? 0 : 0.012),
      );
      final q = math.min(math.min(loop, tail), _box(x, y, 0, 0, 0.008, 0.01));
      if (q < 0) return _mul(_second, l * (1 + 0.2 * rBell(q + 0.003, 0.002)));
      if (q < 0.006) return _mul(_cloth, l * 0.68);
    }
    if (has(LowSewn.chaps) && d < 0.052 && d > 0.034) {
      return _mul(_mul(_second, 0.35), l);
    }
    return null;
  }
}
