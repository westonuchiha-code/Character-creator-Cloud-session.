part of 'ps2_paint.dart';

// Clear plastic: what is behind it seen through its own tint, a little
// milky, sharp glints along its creases, its welded seams pale. A top's and
// trousers' has what is under it painted in it; a skirt and a hat are
// see-through themselves (their pictures' alpha is how much film shows).

extension _FilmPaint on _Ps2Painter {
  // The light on its creases at ([u], [v]) metres: sharp, broken lines; and
  // the soft shade beside them.
  (double, double) _glint(double u, double v) {
    final a = _fbm(u * 15 + 3, v * 5.5 + 7) - 0.5;
    final b = _fbm(u * 6 + 11, v * 16 + 2) - 0.5;
    final where = _fbm(u * 7 + 5, v * 6 + 1);
    final long = rSmooth(0.024, 0.008, a.abs()) * rSmooth(0.47, 0.58, where);
    final short = rSmooth(0.014, 0.005, b.abs()) * rSmooth(0.5, 0.38, where);
    final shade = rBell(a + 0.05, 0.03) + 0.6 * rBell(b + 0.035, 0.02);
    return (math.max(long, 0.7 * short), shade.clamp(0.0, 1.0));
  }

  _Rgb _filter(_Rgb behind, _Rgb tint) =>
      (behind.$1 * tint.$1, behind.$2 * tint.$2, behind.$3 * tint.$3);

  // [behind] through a film of [tint]; [turn] how far it faces away (0-1).
  _Rgb _film(
    _Rgb behind,
    _Rgb tint,
    double u,
    double v, {
    double turn = 0,
    double haze = 0.1,
    double l = 1,
  }) {
    final (glint, shade) = _glint(u, v);
    var c = _filter(behind, _mix((1, 1, 1), tint, 0.94));
    c = _mix(c, _mul(tint, l.clamp(0.5, 1.1)), haze + 0.32 * turn * turn);
    c = _mul(c, (0.72 + 0.28 * l.clamp(0.4, 1.1)) * (1 - 0.13 * shade));
    return _mix(c, (1, 1, 1), 0.86 * glint);
  }

  // An instant photo in its white card: ([x], [y]) 1 at its edges.
  _Rgb _instant(int n, double x, double y) {
    if (x.abs() > 0.8 || y > 0.86 || y < -0.52) return (0.95, 0.94, 0.91);
    final a = _hash(n, 1), b = _hash(n, 2), k = (_hash(n, 3) * 5).floor();
    final sky = _mix(
      a < 0.3
          ? (0.95, 0.62, 0.3)
          : a < 0.6
          ? (0.42, 0.68, 0.86)
          : (0.76, 0.74, 0.7),
      (1, 0.95, 0.82),
      (y * 0.5 + 0.4).clamp(0.0, 1.0),
    );
    switch (k) {
      case 0: // Hills.
        final h = -0.05 + 0.2 * math.sin(x * 3 + b * 9);
        return y < h ? _mul((0.22, 0.42, 0.26), 1 + 0.3 * x) : sky;
      case 1: // Fruit.
        final r = math.sqrt(x * x + math.pow(y - 0.12, 2));
        return r < 0.5
            ? _mul(
                b < 0.5 ? (0.96, 0.55, 0.12) : (0.86, 0.16, 0.14),
                1.15 - 0.8 * r,
              )
            : (0.24, 0.22, 0.24);
      case 2: // A town at night.
        final n0 = ((x + 1) / 0.25).floor();
        final tall = -0.3 + 0.8 * _hash(n0 + n * 7, 5);
        if (y > tall) return (0.13, 0.12, 0.26);
        final lit = _hash(n0 * 9 + (y * 9).floor(), n + 4) > 0.55;
        return lit ? (0.96, 0.8, 0.4) : (0.07, 0.07, 0.1);
      case 3: // A flower.
        final t = math.atan2(y - 0.12, x);
        final r = math.sqrt(x * x + math.pow(y - 0.12, 2));
        if (r < 0.17) return (0.95, 0.78, 0.22);
        if (r < 0.36 + 0.2 * math.cos(t * 6 + b * 6)) {
          return b < 0.5 ? (0.96, 0.92, 0.94) : (0.92, 0.42, 0.62);
        }
        return (0.2, 0.36, 0.24);
      default: // The sea.
        if (y < 0.05) {
          return _mul((0.16, 0.42, 0.58), 1 + 0.2 * math.sin(y * 40 + x * 5));
        }
        final r = math.pow(x - 0.3 + 0.6 * b, 2) + math.pow(y - 0.45, 2);
        return r < 0.05 ? (1, 0.96, 0.8) : sky;
    }
  }

  // The photos in their pockets, [u] round and [v] up; null between them.
  _Rgb? _photos(double u, double v, double wide, double high) {
    final row = (v / high).floor();
    final x = u / wide + (row.isOdd ? 0.5 : 0), n = x.floor();
    final px = (x - n - 0.5) * 2 / 0.84;
    final py = (v / high - row - 0.5) * 2 / 0.88;
    if (px.abs() > 1 || py.abs() > 1) return null;
    return _instant(n * 31 + row * 17 + 400, px, py);
  }

  // ------------------------------------------------------------- the legs

  // How far down the shorts under clear plastic come: past the crotch, so
  // that nothing under them shows.
  double get _shortsTo => math.min(f.hipsY - 0.15 * s, f.crotchY - 0.024 * s);

  // What is seen through clear trousers: snug shorts, then the leg.
  _Rgb _throughLeg(_At p) {
    final short = _shortsTo;
    final l = _Ps2Painter.lit(p);
    if (p.y > short) {
      return _mul(_third, l - 0.12 * rSmooth(short + 0.012, short, p.y));
    }
    return skinLit(l + skinOver(p) - 0.16 * rSmooth(short - 0.014, short, p.y));
  }

  _Rgb _clearLeg(_At p) {
    final psi = p.col % 360, a = psi > 180 ? psi - 360 : psi;
    final hem = m.marks['legHem']! + 0.0;
    final u = a * 0.0016, l = _Ps2Painter.lit(p);
    if (_asFilm) {
      final seam = math.min((a - 90).abs(), (a + 90).abs()) * 0.0016;
      final foot = (hem - p.row) * 0.07;
      final edge = math.max(
        foot < 0.006 ? 1.0 : 0.0,
        math.max(rBell(seam, 0.0028), rBell(foot - 0.024, 0.0025)),
      );
      return _filmHere(_cloth, u, p.y, turn: 0.2, l: l, edge: edge);
    }
    var c = _film(_throughLeg(p), _cloth, u, p.y, l: l, turn: 0.35);
    // Its seams down the outside and the inside, and its hem, welded.
    final seam = math.min((a - 90).abs(), (a + 90).abs()) * 0.0016;
    final foot = (hem - p.row) * 0.07;
    final edge = math.max(rBell(seam, 0.0028), rBell(foot - 0.024, 0.0025));
    c = _mix(c, _second, 0.75 * edge);
    return foot < 0.006 ? _mix(c, _second, 0.8) : c;
  }

  _Rgb _clearHips(_At p, double top) {
    final d = top - p.y, ax = p.x.abs(), front = p.nz > 0;
    final l = _Ps2Painter.lit(p);
    final under = _mul(_third, l);
    if (_asFilm && d < 0.034 * s) {
      if (front && math.sqrt(ax * ax + math.pow(d - 0.017 * s, 2)) < 0.0085) {
        _filmCover = 1;
        return (0.78, 0.79, 0.82);
      }
      final edge = rBell(d - 0.034 * s, 0.003);
      return _filmHere(_cloth, p.x, p.y, turn: 0.8, l: l, edge: edge);
    }
    if (d < 0.034 * s) {
      // The waistband: two layers of it, a stud.
      if (front && math.sqrt(ax * ax + math.pow(d - 0.017 * s, 2)) < 0.0085) {
        return (0.78, 0.79, 0.82);
      }
      final c = _film(under, _cloth, p.x, p.y, haze: 0.34, l: l);
      return _mix(c, _second, 0.8 * rBell(d - 0.034 * s, 0.003));
    }
    var c = _film(under, _cloth, p.x + (front ? 0 : 3), p.y, l: l, turn: 0.3);
    var edge = 0.0;
    void seam(double x) => edge = math.max(edge, rBell(x.abs(), 0.0026));
    if (front) {
      seam(ax);
      if (p.x > 0 && d < 0.15 * s) seam(p.x - 0.022 * s);
      // The pockets' slanting mouths.
      if (d < 0.1 * s) seam(ax - 0.125 * s + 0.45 * (0.1 * s - d));
    } else {
      seam(ax);
      final box = _box(ax, d, 0.075 * s, 0.13 * s, 0.05 * s, 0.05 * s);
      seam(box);
      if (box < 0) c = _mix(c, _cloth, 0.16);
    }
    if (_asFilm) {
      final u = p.x + (front ? 0 : 3);
      return _filmHere(_cloth, u, p.y, turn: 0.2, l: l, edge: edge);
    }
    return _mix(c, _second, 0.75 * edge);
  }

  /// Snug shorts under a clear skirt; null: bare there, or none worn.
  _Rgb? _clearShorts(_At p) {
    if (m.wear.skirt?.paint case final LowSkirtPaint w when w.clear) {
      final short = _shortsTo;
      final waist = (m.wear.skirt!.cut as LowBottomCut).skirt!.rise * s;
      if (p.y < short || p.y > f.hipsY + waist - 0.012) return null;
      final l = _Ps2Painter.lit(p) - 0.14 * rSmooth(short + 0.01, short, p.y);
      return _mul(own(PartSlot.bottom, ColorChannel.bottomTrim), l);
    }
    return null;
  }

  // ------------------------------------------------- a skirt, see-through

  /// A clear skirt's colour there and how much of it shows (0-1).
  (_Rgb, double) clearSkirtAt(LowSkirtBody skirt, double tx, double ty) {
    final w = skirt.part.paint as LowSkirtPaint;
    final (:u, :v, :d, :x, :round, :lining) = _place(skirt, tx, ty);
    final tint = own(PartSlot.bottom, ColorChannel.bottom);
    final trim = own(PartSlot.bottom, ColorChannel.bottomMetal);
    final has = w.sewn.contains;
    final deep = skirt.deep + skirt.hidden, up = deep - d;
    final a = (u - 0.5) * 2 * math.pi;
    final body = _tintOf(tint);
    // (Its two sides meet at the back: the same there.)
    final gu = 0.6 + 0.1 * math.cos(a), gv = 0.1 * math.sin(a);
    final (glint, shade) = _glint(
      gu + (lining ? 0.7 : 0),
      gv + d * 0.35 + 0.9 * a.abs() * 0.05,
    );
    if (has(LowSkirtSewn.edge) && up < 0.012 * s) {
      return (_mul(trim, lining ? 0.75 : 1), 1);
    }
    if (lining) return (_mix(tint, (1, 1, 1), 0.5 * glint), body * 0.7);
    if (has(LowSkirtSewn.photos) && d > 0.034 * s && up > 0.006) {
      final n = (round / (0.07 * s)).roundToDouble();
      final high = (deep - 0.036 * s - 0.006) / 4;
      final on = _photos(u * n * 0.07, up - 0.006, 0.07, high);
      if (on != null) {
        return (_mix(_mul(on, 1 - 0.1 * shade), (1, 1, 1), 0.8 * glint), 0.97);
      }
    }
    if (d < 0.034 * s) {
      final line = rBell(d - 0.034 * s, 0.003);
      return (_mix(tint, trim, 0.8 * line), math.max(body + 0.3, line));
    }
    if (has(LowSkirtSewn.zip) && x.abs() < 0.0085 * s) {
      if (x.abs() < 0.0034 * s) {
        final tooth = (d / 0.0062) % 1.0 < 0.5;
        return (tooth ? (0.84, 0.85, 0.88) : (0.45, 0.45, 0.5), 1);
      }
      return (trim, 1);
    }
    // Its panels' seams, folds a little thicker where they turn.
    final panel = (u * 8) % 1.0;
    final seam = rBell(math.min(panel, 1 - panel) * round / 8, 0.0022);
    final fold = 0.5 + 0.5 * math.sin(a * 6 + 0.6);
    var c = _mix(tint, (0.25, 0.27, 0.3), 0.25 * shade);
    c = _mix(c, (1, 1, 1), math.max(glint, 0.5 * seam));
    final alpha = body + 0.1 * fold * v + 0.12 * shade;
    return (c, math.max(math.max(alpha, 0.55 * seam), 0.9 * glint));
  }

  // How much a film of this colour shows over what is behind it.
  double _tintOf(_Rgb c) {
    final hi = math.max(c.$1, math.max(c.$2, c.$3));
    final lo = math.min(c.$1, math.min(c.$2, c.$3));
    return (0.15 + 0.27 * (hi - lo) + 0.2 * (1 - hi)).clamp(0.0, 0.46);
  }

  /// A clear hat's colour there and how much of it shows.
  (_Rgb, double) clearHatAt(_At p) {
    final look = (m.wear.at(PartSlot.head)!.paint as LowHatPaint).look;
    final tint = _hatColor(0), trim = _hatColor(1);
    final rad = p.col * math.pi / 180, l = _Ps2Painter.lit(p);
    final t = p.rowP, body = _tintOf(tint);
    final crown = p.sheet.name == 'crown';
    final (glint, shade) = _glint(
      0.4 + 0.11 * math.sin(rad),
      0.11 * math.cos(rad) + (crown ? p.y : 2 + t * 0.06),
    );
    if (crown && look.ribbon && t < 0.42) {
      final edge = rBell(t - 0.4, 0.03) + rBell(t - 0.02, 0.03);
      return (_mul(trim, l - 0.2 * edge), 1);
    }
    if (!crown && t > 0.9) return (_mix(tint, (1, 1, 1), 0.6), 0.75);
    var c = _mix(tint, (0.25, 0.27, 0.3), 0.25 * shade);
    c = _mix(c, (1, 1, 1), glint);
    final seam = crown
        ? rBell(math.sin(rad).abs() * 0.09, 0.003)
        : 0.5 * rBell(t - 0.5, 0.05);
    c = _mix(c, (1, 1, 1), 0.6 * seam);
    return (
      c,
      math.max(math.max(body + 0.12 * shade, 0.5 * seam), 0.92 * glint),
    );
  }

  // ------------------------------------- the clear clothes, see-through

  // The film itself there; [edge] how much a seam of the second colour.
  _Rgb _filmHere(
    _Rgb tint,
    double u,
    double v, {
    double turn = 0,
    double haze = 0,
    double l = 1,
    double edge = 0,
  }) {
    final (glint, shade) = _glint(u, v);
    var c = _mix(tint, _mul(tint, 0.35), 0.3 * shade);
    c = _mul(c, 0.75 + 0.25 * l.clamp(0.4, 1.1));
    c = _mix(c, (1, 1, 1), 0.95 * glint);
    if (edge > 0) c = _mix(c, _second, edge);
    final body = _tintOf(tint) + haze + 0.24 * turn * turn + 0.12 * shade;
    _filmCover = math.max(math.max(body, 0.94 * glint), 0.9 * edge).clamp(0, 1);
    return c;
  }

  // A clear top's; what is sewn on it ([on], [cloth] as lit) solid.
  _Rgb _filmTop(
    LowTopLook w,
    _Rgb on,
    _Rgb cloth,
    double u,
    double v,
    double turn,
    double l,
  ) {
    final has = w.trims.contains, main = _topColour(ColorChannel.top);
    final pearl = has(LowTopTrim.pearl);
    if (on != main && !pearl) {
      _filmCover = 0.97;
      return cloth;
    }
    var c = _filmHere(
      pearl ? on : main,
      u,
      v,
      turn: turn,
      haze: has(LowTopTrim.frosted) ? 0.22 : 0,
      l: l,
    );
    if (has(LowTopTrim.bubbles)) {
      // (Bubble wrap: round lenses in rows, each lit on its shoulder.)
      const at = 0.0125;
      final j = (v / at).floor();
      final x = ((u / at + 0.5 * (j % 2)) % 1.0 - 0.5) * 2;
      final y = (v / at - j - 0.5) * 2, r = math.sqrt(x * x + y * y);
      final spot = rBell(
        math.sqrt(math.pow(x + 0.3, 2) + math.pow(y - 0.35, 2)),
        0.34,
      );
      final rim = rBell(r - 0.88, 0.14);
      c = _mix(_mix(c, _mul(main, 0.45), 0.5 * rim), (1, 1, 1), spot);
      _filmCover = math.max(
        _filmCover!,
        math.max(0.75 * spot, 0.2 + 0.2 * rim),
      );
    }
    return c;
  }

  /// The clear plastic the figure has on ([Ps2Model.filmPart]'s picture),
  /// [size] texels a side: its alpha is how much of it shows.
  Uint8List filmPicture(int size) {
    _asFilm = true;
    final top = m.wear.at(PartSlot.top)?.paint;
    final look = top is LowTopPaint ? top.look : null;
    final clear = look != null && look.trims.contains(LowTopTrim.clear);
    final px = Float32List(size * size * 4);
    const names = {'trunk', 'arm', 'leg'};
    const n = _Ps2Painter.sub * _Ps2Painter.sub;
    samples(
      size,
      [
        for (final s in m.sheets)
          if (names.contains(s.name)) s,
      ],
      (sheet, tx, ty, p) {
        _filmCover = null;
        final c = switch (sheet.name) {
          'trunk' => _trunkWorn(p),
          'arm' when clear => topArm(look, p),
          'leg' => jeans._leg(this, p),
          _ => (1.0, 1.0, 1.0),
        };
        // (A collar or an edge that is one piece with it: doubled film.)
        final a =
            _filmCover ??
            (look?.ring == ColorChannel.top || look?.ring == null
                ? _tintOf(c) + 0.3
                : 1.0);
        final o = (ty * size + tx) * 4;
        px[o] += c.$1 * a / n;
        px[o + 1] += c.$2 * a / n;
        px[o + 2] += c.$3 * a / n;
        px[o + 3] += a / n;
      },
    );
    final out = Uint8List(size * size * 4);
    for (var i = 0; i < px.length; i += 4) {
      final a = px[i + 3];
      for (var k = 0; k < 3; k++) {
        out[i + k] = a <= 0 ? 255 : (px[i + k] / a * 255).round().clamp(0, 255);
      }
      out[i + 3] = (a * 255).round().clamp(0, 255);
    }
    return out;
  }
}

/// The picture of the clear plastic [model] has on.
Uint8List lowFilmPicture(Ps2Model model, RFaceLook look, int size) =>
    _Ps2Painter(model, look).filmPicture(size);
