part of 'ps2_paint.dart';

// What is sewn on the tops, dresses and hats of the owner's later photos:
// a work jacket, a houndstooth one, a folded-over knit, a blouse with a
// ribbon, a sailor's, a knit with striped edges; a motocross helmet.

extension _MorePaint on _Ps2Painter {
  // Two lines along an edge, [up] metres in from it.
  static bool _piped(double up) =>
      (up - 0.01).abs() < 0.0034 || (up - 0.021).abs() < 0.0034;

  // How high the shorts' hem is.
  double get _legHemY =>
      m.sheets.firstWhere((s) => s.name == 'leg').rowP[m.marks['legHem']!];

  // Whether an edge's stripe is [up] metres in from it.
  bool _edgeStripe(LowTopLook w, double up) =>
      w.sewn.contains(LowTopSewn.sailor) && _piped(up) ||
      w.sewn.contains(LowTopSewn.knitTrim) && up > 0.012 && up < 0.027;

  (_Rgb, double) _moreSewn(
    LowTopLook w,
    _At p,
    _Rgb c,
    double l,
    double u,
    double up,
  ) {
    final has = w.sewn.contains;
    final front = p.nz > 0, ax = p.x.abs(), x = ax / s;
    final v = (p.y - _upTo(0)) / s;
    double line(double d, [double deep = 0.18]) =>
        _Ps2Painter.crease(d.abs() * s, 0.0026, deep);
    if (has(LowTopSewn.patches)) {
      if (!front) {
        l += line(v - 0.085, 0.14);
        return (c, l);
      }
      // One front over the other, and the studs on it.
      l += line(p.x / s - 0.017, 0.26);
      l += 0.05 * rBell(p.x / s - 0.012, 0.004);
      l += line(p.x / s + 0.017, 0.1);
      final t = ((v - 0.075) / 0.082) % 1.0;
      final r = math.sqrt(
        p.x * p.x / s / s + math.pow((t > 0.5 ? t - 1 : t) * 0.082, 2),
      );
      if (v < 0.09 && r < 0.0078) {
        return (_topColour(ColorChannel.trim), 1.16 - 50 * r);
      }
      if (v < 0.09 && r < 0.0105) l -= 0.18;
      final box = _box(x, v, 0.079, -0.024, 0.047, 0.056);
      if (box < 0) {
        l += 0.035;
        l += line(v - 0.012, 0.16) + line(box + 0.006, 0.08);
      } else {
        l -= 0.26 * rSmooth(0.01, 0, box) * (v < 0.02 ? 1 : 0.45);
      }
    }
    if (has(LowTopSewn.bigButtons) && front) {
      l += line(p.x / s - 0.024, 0.26);
      l -= 0.1 * rSmooth(0.014, 0, p.x / s - 0.024) * (p.x > 0.024 * s ? 1 : 0);
      final t = ((v - 0.055) / 0.074).roundToDouble();
      final dy = v - 0.055 - t * 0.074;
      if (t <= 0) {
        final r = math.sqrt(p.x * p.x / s / s + dy * dy);
        if (r < 0.0135) {
          final hole =
              (p.x.abs() / s - 0.003).abs() < 0.0014 &&
              (dy.abs() - 0.003).abs() < 0.0014;
          return (
            _topColour(ColorChannel.trim),
            hole ? 0.4 : 1.0 + 0.2 * rBell(r - 0.0105, 0.0016),
          );
        }
        if (r < 0.018) l -= 0.25;
      }
      // Two welts at the hips.
      final h = (f.hipsY + 0.045 * s - _upTo(0)) / s;
      final welt = _box(x, v, 0.095, h, 0.034, 0.0095);
      if (welt < 0) {
        c = _topColour(w.collar ?? ColorChannel.top);
        l += 0.03;
      } else {
        l -= 0.24 * rSmooth(0.01, 0, welt);
      }
    }
    if (has(LowTopSewn.sailor)) (c, l) = _sailor(w, p, c, l, up);
    if (has(LowTopSewn.knitTrim)) {
      final near = math.min(_topLine(w, p), up * 0.07);
      if (near < 0.034) {
        c = _topColour(ColorChannel.top);
        l -= 0.06;
        l += line((near - 0.034) / s, 0.18);
        if (_edgeStripe(w, near)) c = _topColour(ColorChannel.accent);
      }
    }
    if (has(LowTopSewn.cricket)) {
      final near = math.min(front ? _topLine(w, p) : 9.0, up * 0.085);
      final neck = _topLine(w, p);
      final d = math.min(near, neck);
      if (d < 0.052) {
        l += line((d - 0.052) / s, 0.18);
        l -= 0.03;
        if (d < 0.013 || d > 0.021 && d < 0.034) {
          c = _topColour(ColorChannel.accent);
        } else if (d < 0.021 || d > 0.042) {
          c = _topColour(d > 0.042 ? ColorChannel.accent : ColorChannel.trim);
        }
      }
    }
    if (has(LowTopSewn.chevrons)) {
      final t = v - (front ? -0.075 + 0.62 * x : 0.0 + 0.2 * x);
      if (t > 0 && t < 0.055) c = _topColour(ColorChannel.accent);
      if (t >= 0.055 && t < 0.1) c = _topColour(ColorChannel.trim);
      l += line(t, 0.16) + line(t - 0.055, 0.14) + line(t - 0.1, 0.14);
    }
    if (has(LowTopSewn.sidePanels)) {
      final d = x - (0.094 + 1.3 * math.pow((v + 0.03).clamp(-0.2, 0.2), 2));
      if (d > 0 && v < 0.07) c = _topColour(ColorChannel.accent);
      if (v < 0.07) l += line(d, 0.18);
    }
    if (has(LowTopSewn.flight)) (c, l) = _flight(p, c, l, x, v);
    if (w.line == LowTopLine.butterfly) {
      // Its wings: a dark edge, veins out from the body, spots.
      final (d, strap) = _strapAt(w.line, p);
      if (!strap && front) {
        final dy = v - 0.0, ink = _topColour(ColorChannel.accent);
        final a = math.atan2(dy, x), r = math.sqrt(x * x + dy * dy);
        final vein = ((a * 4.2 + 0.25) % 1.0 - 0.5).abs() * r / 4.2;
        final part = (v + 0.012 - 0.0 * x).abs();
        final body = x < 0.0075 + 0.004 * rBell(v - 0.0, 0.03);
        if (d < 0.0062 || body || part < 0.0022 || vein < 0.0019 && r > 0.025) {
          c = ink;
          l += body ? 0.12 * rBell(x, 0.004) : 0;
        }
        final cell = (r - 0.075).abs();
        if (cell < 0.0018 && d > 0.006) c = ink;
      }
    }
    if (w.line == LowTopLine.foldover) {
      // The band folded over: full, its lower edge in a curve, all under it
      // in its shade; a seam down its middle.
      final d = v - _foldEdge(x);
      if (d > 0) {
        l += 0.06 + 0.05 * rBell(d - 0.02, 0.02);
        if (front) l += line(x, 0.2);
        if (_topLine(w, p) > 0.018 * s) {
          l += 0;
        } else {
          l += 0.05 + line((_topLine(w, p) - 0.018 * s) / s, 0.14);
        }
      } else {
        l -= 0.4 * rSmooth(-0.03, 0, d);
      }
    }
    if (_ribbonOn(p) case final r?) {
      return (_topColour(ColorChannel.accent), r);
    }
    if (has(LowTopSewn.ribbon) && front) {
      l -= 0.22 * rSmooth(0.012, 0, _ribbon(p.x / s, v));
    }
    return (c, l);
  }

  _Rgb _moreSleeve(LowTopLook w, double t, _Rgb c) {
    if (!w.sewn.contains(LowTopSewn.chevrons)) return c;
    return t > 0.2 && t < 0.5
        ? _topColour(ColorChannel.trim)
        : t >= 0.5 && t < 0.92
        ? _topColour(ColorChannel.accent)
        : c;
  }

  // A flying suit's zips and patch.
  (_Rgb, double) _flight(_At p, _Rgb c, double l, double x, double v) {
    if (p.nz <= 0) {
      l += _Ps2Painter.crease((v - 0.085).abs() * s, 0.0026, 0.14);
      return (c, l);
    }
    final metal = _topColour(ColorChannel.trim);
    double line(double d, double deep) =>
        _Ps2Painter.crease(d.abs() * s, 0.0026, deep);
    if (x < 0.0038) {
      return (metal, (v / 0.007) % 1.0 < 0.5 ? 0.95 : 0.55);
    }
    l += line(x - 0.015, 0.16);
    final z = _seg(x, v, 0.045, -0.005, 0.1, 0.055);
    if (z < 0.0032) return (metal, (v / 0.007) % 1.0 < 0.5 ? 0.95 : 0.55);
    if (z < 0.012) l -= 0.12;
    // (On the figure's right: three bars on a slant.)
    final px = -p.x / s - 0.08, py = v - 0.082 + 0.35 * px;
    if (px.abs() < 0.028 && py.abs() < 0.0165) {
      final bar = ((py + 0.0165) / 0.011) % 1.0;
      if (bar < 0.62) return (_topColour(ColorChannel.accent), l + 0.05);
    }
    return (c, l);
  }

  // A teddy bear, [a] its fur and [b] its paws and nose.
  _Rgb? _teddy(double x, double y, _Rgb a, _Rgb b) {
    final ax = x.abs();
    double oval(double cx, double cy, double w, double h) =>
        math.sqrt(math.pow((ax - cx) / w, 2) + math.pow((y - cy) / h, 2)) - 1;
    final dark = _mul(a, 0.28);
    final head = oval(0, 0.4, 0.5, 0.42), ear = oval(0.38, 0.75, 0.18, 0.18);
    final body = oval(0, -0.4, 0.42, 0.5), arm = oval(0.44, -0.24, 0.17, 0.3);
    final leg = oval(0.36, -0.82, 0.24, 0.2);
    if (oval(0.17, 0.46, 0.05, 0.065) < 0) return dark;
    if (oval(0, 0.32, 0.085, 0.055) < 0) return dark;
    if (ax < 0.13 && (y - 0.19 + 0.9 * ax * ax).abs() < 0.02) return dark;
    if (oval(0, 0.27, 0.2, 0.15) < 0) return b;
    // A bow at its neck.
    if (oval(0.13, -0.02, 0.13, 0.085) < 0) return _mul(b, 0.72);
    if (head < 0) return head > -0.09 ? _mul(a, 0.6) : a;
    if (oval(0.38, 0.75, 0.095, 0.095) < 0) return b;
    if (oval(0.36, -0.84, 0.13, 0.12) < 0) return b;
    if (leg < 0) return leg > -0.16 ? _mul(a, 0.6) : a;
    if (arm < 0) return arm > -0.16 ? _mul(a, 0.6) : a;
    if (oval(0, -0.42, 0.24, 0.3) < 0) return _mix(a, b, 0.6);
    if (body < 0 || ear < 0) {
      return math.min(body, ear) > -0.1 ? _mul(a, 0.6) : a;
    }
    return null;
  }

  // A scruffy alley cat's face, [a] its fur and [b] its ears' insides, nose
  // and tongue: striped, a patch round one eye, a bite out of one ear, a
  // wide grin with two fangs.
  _Rgb? _kitten(double x, double y, _Rgb a, _Rgb b) {
    final ax = x.abs();
    double oval(double px, double cx, double cy, double w, double h) =>
        math.sqrt(math.pow((px - cx) / w, 2) + math.pow((y - cy) / h, 2)) - 1;
    const ink = (0.09, 0.07, 0.1), white = (1.0, 0.98, 0.93);
    // (Its stripes: darker than the fur, or lighter on a black cat.)
    final black = a.$1 + a.$2 + a.$3 < 0.9;
    final mark = black ? _mix(a, white, 0.3) : _mul(a, 0.55);
    // The mouth: an open grin, a fang at each side, the tongue.
    final lip = -0.23 + 0.3 * x * x, jaw = -0.56 + 0.85 * x * x;
    if (ax < 0.5 && y < lip && y > jaw) {
      if (lip - y < 0.035 || y - jaw < 0.03) return ink;
      if (_poly(const [0.2, -0.2, 0.36, -0.18, 0.27, -0.4], ax, y) < 0) {
        return white;
      }
      return oval(x, 0.05, -0.54, 0.2, 0.15) < 0 ? b : ink;
    }
    if (_poly(const [-0.1, -0.08, 0.1, -0.08, 0, -0.19], x, y) < 0) return b;
    // The eyes: yellow, slit, the lids low; one lower than the other.
    final eye = oval(ax, 0.33, 0.1, 0.18, 0.15);
    final lid = 0.17 - 0.16 * (0.33 - ax) + (x > 0 ? 0 : -0.05);
    if (eye < 0) {
      if (y > lid - 0.035) return y > lid ? mark : ink;
      if (eye > -0.2) return ink;
      return oval(ax, 0.31, 0.08, 0.035, 0.12) < 0 ? ink : (1.0, 0.86, 0.2);
    }
    // The ears, a bite out of the outside of one.
    final bite = x > 0 && oval(x, 0.86, 0.66, 0.16, 0.13) < 0;
    final inner = _poly(const [0.4, 0.46, 0.64, 0.78, 0.68, 0.34], ax, y);
    if (inner < 0 && !bite) return b;
    final ear = bite
        ? 1.0
        : _poly(const [0.2, 0.42, 0.72, 1.0, 0.86, 0.16], ax, y);
    // (Wide cheeks, their fur in points.)
    final tuft = 0.07 * ((y * 6.2).abs() % 1.0) * rSmooth(0.55, 0.8, ax);
    final head = oval(ax, 0, -0.06, 0.84 + tuft, 0.6);
    final d = math.min(head * 0.6, ear);
    if (d >= 0) return null;
    if (d > -0.045) return black ? _mix(a, white, 0.45) : _mul(a, 0.4);
    if (oval(x, -0.36, 0.12, 0.29, 0.27) < 0) return mark;
    for (final (cx, low) in const [(0.0, 0.24), (0.15, 0.31), (-0.15, 0.31)]) {
      if ((x - cx).abs() < 0.1 * (y - low) && y < 0.6) return mark;
    }
    for (final y0 in const [-0.05, -0.2]) {
      final t = ax - 0.5;
      if (t > 0 && (y - y0 + 0.12 * t).abs() < 0.14 * t) return mark;
    }
    return a;
  }

  // Soft folds drawn round to one hip ([x] across, [d] down from the waist).
  double _draped(double x, double d) {
    final dx = x - 0.12 * s, dy = d + 0.015;
    final a = math.atan2(dy, dx), r = math.sqrt(dx * dx + dy * dy);
    return math.sin(a * 17 + 1.5 * _noise(a * 3, r * 6)) *
        rSmooth(0.0, 0.06, r);
  }

  // How low the folded-over band's lower edge is, over the chest.
  double _foldEdge(double x) => -0.052 + 0.5 * x * x;

  // Which way its ribs run: up to the middle in the band, down below it.
  double _foldRib(_At p, double u) {
    final x = p.x.abs() / s, v = (p.y - _upTo(0)) / s;
    if (v < _foldEdge(x)) return u * 1.6;
    if (p.nz <= 0) return p.y;
    return u.abs() * 0.62 - p.y * 0.8;
  }

  // The camisole over a folded band's edge, [near] metres above that: lace
  // up to a heart-shaped edge, thin straps; the skin round it.
  _Rgb _laceCami(_At p, double near) {
    final skin = skinLit(skinLight(p) - 0.12 * rSmooth(0.012, 0, near));
    final (d, strap) = _strapAt(LowTopLine.sweetheart, p);
    final c = _topColour(ColorChannel.under);
    final l = _Ps2Painter.lit(p) + 0.05;
    if (strap) return _mix(skin, _mul(c, l), rSmooth(-0.002, 0.002, d));
    final along = p.x * 2 * math.pi / 0.021;
    final edge = d + 0.007 - 0.007 * math.sin(along).abs();
    if (edge < 0) return skin;
    // (Flowers in net.)
    final k = _noise(p.x * 95 + 3, p.y * 95);
    final fine = _hash((p.x * 420).floor(), (p.y * 420).floor()) > 0.45;
    final on = edge < 0.0035 || k > 0.5 || fine;
    return _mix(skin, _mul(c, l), on ? 0.93 : 0.45);
  }

  // How far a place is from the ribbon tied at the collar (below 0: on it).
  double _ribbon(double x, double v) {
    final top = (f.neckY - 0.058 * s - _upTo(0)) / s;
    final ax = x.abs(), y = v - top;
    final loop = _poly(
      const [
        0, 0.005, 0.03, 0.021, 0.056, 0.019, 0.06, 0, 0.052, -0.016, 0.026, //
        -0.012, 0, -0.005,
      ],
      ax,
      y,
    );
    final tail = _poly(
      const [
        0.002, 0, 0.01, 0, 0.036, -0.125, 0.026, -0.118, 0.014, -0.13, //
      ],
      ax,
      y + (x < 0 ? 0 : 0.012),
    );
    return math.min(math.min(loop, tail), _box(ax, y, 0, 0, 0.009, 0.0095));
  }

  // The light on that ribbon there, or null.
  double? _ribbonOn(_At p) {
    if (p.nz <= 0) return null;
    final paint = m.wear.at(PartSlot.top)?.paint;
    if (paint is! LowTopPaint) return null;
    if (!(paint.look?.sewn.contains(LowTopSewn.ribbon) ?? false)) return null;
    final x = p.x / s, v = (p.y - _upTo(0)) / s;
    final d = _ribbon(x, v);
    if (d > 0) return null;
    final knot = _box(
      x.abs(),
      v - (f.neckY - 0.058 * s - _upTo(0)) / s,
      0,
      0,
      0.009,
      0.0095,
    );
    var l = _Ps2Painter.lit(p) + 0.1;
    l += 0.5 * rBell(d + 0.0035, 0.002);
    l -= 0.3 * rBell(knot, 0.003);
    return l + 0.25 * (_noise(x * 160, v * 40) - 0.5);
  }

  // A sailor's collar, its scarf, the stripes round its hem.
  (_Rgb, double) _sailor(LowTopLook w, _At p, _Rgb c, double l, double up) {
    final x = p.x.abs() / s, v = (p.y - _upTo(0)) / s;
    final front = p.nz > 0;
    if (_edgeStripe(w, up * 0.07)) c = _topColour(ColorChannel.accent);
    // (In front it narrows to the point of the neck; behind it is square.)
    final double d;
    if (front) {
      final low = (_topLineY(w, 0) - _upTo(0)) / s - 0.028;
      d = math.max(low + 1.02 * (x - 0.012) - v, x - 0.122);
    } else {
      d = math.max(0.035 - v, x - 0.112);
    }
    if (d < 0) {
      c = _topColour(ColorChannel.trim);
      l += 0.05;
      if (_piped(-d * s)) c = _topColour(ColorChannel.accent);
    } else {
      l -= 0.26 * rSmooth(0.013, 0, d);
    }
    if (front) {
      final low = (_topLineY(w, 0) - _upTo(0)) / s - 0.018;
      final y = v - low;
      final knot = _box(x, y, 0, 0, 0.0105, 0.012);
      final tail = _poly(
        const [
          0, 0, 0.008, -0.004, 0.03, -0.07, 0.022, -0.098, 0.004, -0.06, //
        ],
        x,
        y + (p.x < 0 ? 0 : 0.014),
      );
      final e = math.min(knot, tail);
      if (e < 0) {
        final shade = 0.3 * rBell(knot, 0.003) - 0.12 * rBell(e + 0.003, 0.002);
        return (
          _topColour(ColorChannel.under),
          _Ps2Painter.lit(p) + 0.06 - shade,
        );
      }
      l -= 0.24 * rSmooth(0.01, 0, e);
    }
    return (c, l);
  }

  // How high the neck's line is at [x] in front.
  double _topLineY(LowTopLook w, double x) {
    final p = _At()
      ..x = x * s
      ..y = f.chestY
      ..nz = 1
      ..row = 4;
    return p.y + _topLine(w, p);
  }

  // What is on a dress's bodice [d] metres in from its edge.
  _Rgb _onBodice(
    LowSkirtPaint look,
    _At p,
    _Rgb on,
    double d,
    double l,
    double waist,
  ) {
    final has = look.sewn.contains;
    final lit = l.clamp(0.4, 1.1), front = p.nz > 0;
    final x = p.x / s, v = (p.y - _upTo(0)) / s;
    var c = on;
    if (front && has(LowSkirtSewn.lace) && d < 0.0105) {
      c = _mul(_second, lit * (1 + 0.5 * rBell(d - 0.0085, 0.0012)));
    }
    if (has(LowSkirtSewn.pairs) && front) {
      final top = f.chestY + 0.036 * s, step = (top - waist) / 2.4;
      for (var i = 0; i < 3; i++) {
        final wide = [0.052, 0.044, 0.04][i];
        c = _stud(c, (x.abs() - wide) * s, top - i * step - p.y, 0.0105 * s);
      }
    }
    if (has(LowSkirtSewn.drape)) {
      final f = math.sin(
        (x * 0.75 - v + 0.05 * math.sin(x * 14)) * 2 * math.pi / 0.021,
      );
      c = _mul(c, 1 + 0.13 * f);
    }
    if (has(LowSkirtSewn.chestBow) && front) {
      final y = v - 0.008, ax = x.abs();
      final loop = _poly(
        const [
          0, 0.006, 0.02, 0.018, 0.042, 0.017, 0.044, -0.013, 0.02, -0.013, //
          0, -0.006,
        ],
        ax,
        y,
      );
      final tail = _poly(
        const [0, 0, 0.01, -0.002, 0.034, -0.05, 0.02, -0.056],
        ax,
        y,
      );
      final knot = _box(ax, y, 0, 0, 0.009, 0.01);
      final e = math.min(math.min(loop, tail), knot);
      c = _mul(c, 1 - 0.3 * rSmooth(0.01, 0, e));
      if (e < 0) {
        final sheen =
            0.35 * rBell(e + 0.004, 0.0025) - 0.3 * rBell(knot, 0.0025);
        c = _mix(_mul(_second, lit), (1, 1, 1), (0.1 + sheen).clamp(0, 0.4));
      }
    }
    return c;
  }

  // ------------------------------------------------ the helmet

  // Its shell, its goggles and its peak; [r] is the row of each.
  _Rgb _helmetAt(_At p, double r, double l) {
    final shell = _hatColor(0), flash = _hatColor(1), third = _hatColor(2);
    const dark = (0.07, 0.07, 0.08);
    final name = p.sheet.name;
    if (name == 'goggles') {
      final a = p.col.abs();
      // The frame's top and under side.
      if (r < 1 || r > 2) return _mul(flash, l * (r < 1 ? 0.8 : 0.5));
      final v = r - 1;
      // (Its lower edge cut up over the nose.)
      final nose = 0.2 * rBell(a, 9);
      final lens =
          math.pow(a / 46.5, 5) +
          math.pow((v - 0.47 + nose * 0.5) / (0.39 - nose * 0.5), 4);
      if (a > 50) {
        // Where the strap goes on.
        return _mul((v - 0.5).abs() > 0.36 ? dark : flash, l * 0.9);
      }
      if (lens < 1) {
        // A mirrored lens: dark below, the sky across its top, a glint.
        final sky = rSmooth(0.75, 0.1, v + 0.1 * math.cos(p.col * 0.04));
        var c = _mix(_mul(third, 0.38), third, sky);
        c = _mix(c, (1, 1, 1), 0.3 * rSmooth(0.38, 0.12, v));
        final glint = rSmooth(0.05, 0.0, ((p.col + 20) / 60 + v - 0.55).abs());
        final glint2 = rSmooth(0.02, 0.0, ((p.col + 9) / 60 + v - 0.55).abs());
        return _mix(c, (1, 1, 1), 0.55 * math.max(glint, glint2));
      }
      if (lens < 1.3) return dark;
      return _mul(flash, l * (0.92 + 0.14 * rSmooth(0.7, 0.1, v)));
    }
    if (name == 'brim' || name == 'under') {
      final u = p.col.abs();
      if (name == 'under') {
        if (u > 0.965 || r > 0.97) return _mix(shell, dark, 0.85);
        return _mul(shell, u > 0.86 ? 0.62 : 0.74 + 0.08 * r);
      }
      var c = shell;
      // The stripe from the crown runs on to its tip; a blade on each side.
      final stripe = 0.21 + 0.07 * r;
      if (u < stripe) c = flash;
      if ((u - stripe - 0.075).abs() < 0.036) c = third;
      final wing = u - 0.5 - 0.3 * (r - 0.3);
      if (wing > 0 && r > 0.16 && r < 0.9) c = flash;
      if (u > 0.965 || r > 0.97) c = _mix(shell, dark, 0.85);
      // (A step moulded across it, a screw at each side.)
      l -= 0.1 * rBell(r - 0.14, 0.02);
      if (math.pow((u - 0.93) / 0.03, 2) + math.pow((r - 0.08) / 0.05, 2) < 1) {
        return _mul(dark, 2.4);
      }
      if (u > 0.86) l -= 0.1;
      final gloss = 0.25 * rBell(r - 0.6, 0.16) * rSmooth(0.7, 0.2, u);
      return _mix(_mul(c, l + 0.03), (1, 1, 1), gloss);
    }
    final deg = _Ps2Painter._wrap(p.col), a = deg.abs();
    final h = (p.y - f.chinY) / f.headH;
    final x = p.x / s;
    // (Inside its lower edge.)
    if (r < 1) return _mul(dark, 0.8);
    if (r < 1.22) return _mul(dark, 1.6 * l);
    // The port: its dark inside, the guard's top and the brow's under
    // side going in to it, a rubber edge round it.
    if (a < 59 && r > 3.86 && r < 7.14) {
      if (r < 4 || r > 7 || a > 55.5) return _mul(dark, 1.5 * l);
      if (r < 5) {
        return _mul(shell, l * (0.86 - 0.3 * rSmooth(4.5, 5, r)));
      }
      if (r > 6) return _mul(shell, 0.45 + 0.2 * rSmooth(6.4, 7, r));
      return _mul(dark, 1.4 - 0.6 * rSmooth(46, 52, a));
    }
    final gloss =
        0.3 * rBell(p.ny - 0.55, 0.2) * rSmooth(0.5, 0.9, h) +
        0.12 * rBell(h - 0.2, 0.05) * rSmooth(60, 20, a);
    // The goggles' strap round the back.
    if (a > 55 && (h - 0.535).abs() < 0.062) {
      final e = (h - 0.535).abs();
      if (e > 0.05) return _mul(dark, l * 1.3);
      final c = (e - 0.022).abs() < 0.007 ? third : flash;
      return _mul(c, l * (0.9 + 0.08 * math.cos(deg * 1.6)));
    }
    // The snout: a mouth of slots, a vent in each cheek.
    if (r > 1.3 && r < 4) {
      final slot = math.pow(a / 13, 4) + math.pow((h - 0.13) / 0.085, 4);
      if (slot < 1) {
        return _mul(dark, ((h + 0.005) / 0.034) % 1.0 < 0.42 ? 3.6 : 1);
      }
      if (slot < 1.7) return _mul(_mix(shell, dark, 0.75), l);
      final vent =
          math.pow((a - 37) / 9, 2) +
          math.pow((h - 0.2 - (a - 37) * 0.004) / 0.03, 2);
      if (vent < 1) return _mul(dark, 1.2);
      if (vent < 1.6) l -= 0.14;
    }
    var c = shell;
    // A blade swept back from the snout along each side, a thin one over
    // it; another from the brow's corner back over the ear.
    final low = 0.015 + 0.0006 * (a - 18), high = 0.075 + 0.0031 * (a - 18);
    if (a > 18 && a < 128 - (h - 0.2) * 70) {
      if (h > low && h < high) c = flash;
      if (h > high + 0.022 && h < high + 0.05 && a > 40) c = third;
    }
    final up = h - 0.63 - 0.0026 * (a - 64);
    if (a > 64 && a < 128 + up * 200 && up > 0 && up < 0.085) c = third;
    // A stripe from the brow over the top and down the back.
    if (r >= 7 || a > 150) {
      if (x.abs() < 0.024) c = flash;
      if ((x.abs() - 0.037).abs() < 0.0065) c = third;
    }
    // (A pair of vents behind.)
    if ((a - 152).abs() < 7 && (h - 0.83).abs() < 0.018) {
      return _mul(dark, 1.3);
    }
    return _mix(_mul(c, l), (1, 1, 1), gloss.clamp(0.0, 0.4));
  }

  // Felt, wool or a sailor's canvas.
  _Rgb _feltAt(LowHatLook look, _At p, double deg, double t, double l) {
    final arc = deg * math.pi / 180 * 0.085 * s;
    if (look.stuff == LowHatStuff.canvas) {
      l += 0.05 * (_noise(arc * 420, p.y * 420) - 0.5);
      if (t < 0) {
        // The brim turned up all round, sewn in rows.
        final k = t + 2;
        l -= 0.12 * rBell((k * 7) % 1.0 - 0.5, 0.16);
        if ((k - 0.78).abs() < 0.07) return _mul(_hatColor(1), l);
        return _mul(_hatColor(0), l + 0.04);
      }
      final u = (deg / 60 + 100.5) % 1.0;
      l -= 0.16 * rBell(math.min(u, 1 - u) * 0.09, 0.0018) * rSmooth(2, 1.5, t);
      l -= 0.3 * rSmooth(0.16, 0, t);
      return _mul(_hatColor(0), l);
    }
    l += 0.09 * (_fbm(arc * 120, p.y * 120) - 0.5);
    l += 0.12 * (_noise(deg * 0.04, t * 1.6) - 0.5);
    var c = _hatColor(0);
    if (look.ribbon) {
      if (t < 0.3) {
        c = _hatColor(1);
        l += 0.06 * math.cos(p.y * 2 * math.pi / 0.005);
        if (t > 0.27) l -= 0.18;
      } else {
        l -= 0.16 * rSmooth(0.42, 0.3, t);
      }
    } else if (t < 0.06) {
      c = _hatColor(1);
    }
    // A pin at the side: a flower of the third colour.
    final x = (deg - (look.ribbon ? 52 : 34)) * math.pi / 180 * 0.1;
    final y = (t - (look.ribbon ? 0.24 : 1.18)) * (look.ribbon ? 0.07 : 0.1);
    final r = math.sqrt(x * x + y * y);
    final petal = 0.0165 * (0.82 + 0.18 * math.cos(math.atan2(y, x) * 6));
    if (r < petal + 0.004) l -= 0.25;
    if (r < petal) {
      return r < 0.0048
          ? _mul(_hatColor(1), 0.9)
          : _mul(_hatColor(2), 0.72 + 0.4 * r / petal);
    }
    return _mul(c, l);
  }
}
