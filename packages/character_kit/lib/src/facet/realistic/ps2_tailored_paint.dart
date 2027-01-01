// How ties, braces and a wound turban are painted, and a blazer's sewing.
part of 'ps2_paint.dart';

enum LowTieStuff {
  /// Plain silk; slanting stripes; small dots.
  plain,
  stripes,
  dots,
}

class LowTiePaint extends LowPaint {
  const LowTiePaint(this.stuff);
  final LowTieStuff stuff;
}

class LowBracesPaint extends LowPaint {
  const LowBracesPaint({this.striped = false});

  /// A stripe down the middle of each strap, in the leather's colour.
  final bool striped;
}

extension _TailoredPaint on _Ps2Painter {
  // How far inside its armhole's edge a place on a top with no sleeves is.
  double _armholeAt(_At p) {
    final v = (p.y - _upTo(0)) / s;
    if (v < 0.012) return 1;
    final broad = f.shoulderX / (0.162 * s);
    final edge = rTab(const [
      0.012, 0.2, 0.02, 0.146, 0.045, 0.127, 0.085, 0.12, 0.125, 0.125, //
      0.15, 0.131, 0.2, 0.134,
    ], v);
    return (edge * broad - p.x.abs() / s) * s;
  }

  _Dab _tieGearAt(_At p, String name) {
    final part = m.wear.at(PartSlot.neck)!;
    final stuff = (part.paint as LowTiePaint).stuff;
    _Rgb of(String ch) => own(
      PartSlot.neck,
      part.own.containsKey(ch) ? ch : ColorChannel.necklace,
    );
    final main = of(ColorChannel.necklace), second = of(ColorChannel.pendant);
    if (name.startsWith('chain')) {
      return (
        _mul(main, 0.84 - 0.1 * p.rowP - 0.2 * rSmooth(0.5, 1, p.rowP.abs())),
        true,
      );
    }
    final knot = name == 'tieKnot', x = p.col, v = p.rowP;
    final wide = knot
        ? 0.0175
        : (m.wear.at(PartSlot.neck)!.cut as LowTieCut).wide / 2;
    // Metres along it and across it.
    final along = knot ? v * 0.032 : (f.neckY - p.y) / s;
    final across = knot ? x * wide : p.x / s;
    var l = 1.02 - 0.2 * rSmooth(0.45, 1, x.abs());
    l += 0.04 * math.sin((across + along) * 2200);
    if (knot) {
      l += 0.1 * rBell(x + 0.25, 0.4) - 0.34 * rSmooth(0.8, 1, v);
    } else {
      // (Shaded under the knot, a soft dimple there; a point at its end.)
      l -=
          0.34 * rSmooth(0.035, 0, v) +
          0.12 * rBell(x, 0.16) * rSmooth(0.16, 0, v);
      l += 0.06 * (_fbm(across * 30 + 2, along * 9) - 0.5);
      final left = (1 - v) * (f.neckY - m.waistTop) / s;
      if (left < 0.03 && x.abs() > left / 0.03) return (main, false);
      l -= 0.14 * rBell(left - 0.03 * x.abs() - 0.0035, 0.002);
    }
    var c = main;
    switch (stuff) {
      case LowTieStuff.plain:
        break;
      case LowTieStuff.stripes:
        final t = ((along + (knot ? -0.6 : 0.8) * across) / 0.03) % 1.0;
        if (t < 0.34) c = second;
        if ((t - 0.5).abs() < 0.04) c = _mix(main, second, 0.7);
      case LowTieStuff.dots:
        final gy = along / 0.0135, row = gy.floor();
        final a = (across / 0.0135 + 0.5 * (row % 2)) % 1.0 - 0.5;
        final b = gy - row - 0.5;
        if (a * a + b * b < 0.06) c = second;
    }
    return (_mul(c, l), true);
  }

  _Dab _braceAt(_At p, String name) {
    final paint = m.wear.at(PartSlot.waist)!.paint as LowBracesPaint;
    final leather = _waist(ColorChannel.belt2);
    final metal = _waist(ColorChannel.beltMetal);
    if (name == 'braceClip') {
      // A plate with a hinged mouth.
      final d = _box(p.col, p.rowP, 0, 0, 0.94, 0.94);
      final mouth = (p.rowP - 0.42).abs();
      final h = 0.75 - 0.5 * rSmooth(-0.2, 0, d) - 0.45 * rBell(mouth, 0.07);
      return (_GearPaint._metal(metal, h, -0.4 * p.rowP), d < 0);
    }
    if (name == 'bracePatch') {
      final e = math.max(p.col.abs(), p.rowP.abs());
      final sewn = 0.25 * rBell(e - 0.78, 0.05);
      return (_mul(leather, 0.98 - sewn - 0.25 * rSmooth(0.88, 1, e)), true);
    }
    final v = (p.rowP - 0.5).abs() * 2;
    var l = 1.0 - 0.22 * rSmooth(0.8, 1, v) + 0.06 * math.sin(p.col * 1500);
    // Its slide, and the leather it is sewn to at the clip.
    final first = p.sheet.rect.y == WAtlas.belt.y;
    final from = p.col / s;
    if (from < 0.05) {
      l -= 0.2 * rBell(from - 0.044, 0.002) + 0.3 * rBell(from - 0.05, 0.002);
      return (_mul(leather, l), true);
    }
    if (first && (from - 0.15).abs() < 0.011) {
      final bar = (from - 0.15).abs() < 0.005 && v < 0.72;
      if (!bar) return (_GearPaint._metal(metal, 0.72 - 0.3 * v, 0.2), true);
      l -= 0.14;
    }
    final c = _waist(ColorChannel.belt);
    final stripe = paint.striped && v < 0.36;
    return (_mul(stripe ? leather : c, l), true);
  }

  // A turban: a long cloth wound round and round, each turn lying over the
  // last, up from behind the ears and crossing over the brow.
  _Rgb _woundAt(_At p, double deg, double t, double l) {
    final h = (p.y - f.chinY) / f.headH, ad = deg.abs();
    // (A fold of the cloth under it, over the brow.)
    final line = m.hatLine(deg);
    final rise = 0.5 * rSmooth(150, 0, ad);
    final side = deg < 0 ? 0.5 : 0.0;
    final top = rSmooth(1.45, 1.8, t);
    final q =
        (h - rise * (1 - 0.35 * h)) / 0.1 +
        side * rSmooth(1, 10, ad) * rSmooth(176, 130, ad);
    final n = q.floor(), at = q - n;
    final peak = h - line - 0.15 + ad * 0.0062;
    if (t < 1.2 && peak < 0 && ad < 24) {
      l -= 0.28 * rSmooth(-0.045, 0, peak);
      return _mul(_hatColor(1), l + 0.04 * math.sin(ad * 1.3));
    }
    // Round over its upper edge, dark where the next lies on it.
    final own = 0.1 * (_hash(n, 7) - 0.5);
    var k = l + own + 0.16 * rBell(at - 0.68, 0.26);
    k -= 0.36 * rSmooth(0.17, 0, at) + 0.1 * rSmooth(0.95, 1, at);
    k += 0.14 * (_noise(deg * 0.035 + n * 3, at * 3.5) - 0.5);
    k -= 0.1 * rBell(deg, 2.2) * rSmooth(0.9, 0.3, t);
    // Its crown: the cloth gathered in, soft.
    final crown = l - 0.06 + 0.13 * math.sin(deg * math.pi / 180 * 11 + 3 * t);
    k = k * (1 - top) + crown * top;
    final arc = deg * math.pi / 180 * 0.085 * s;
    k += 0.04 * (_noise(arc * 380, p.y * 380) - 0.5);
    return _mul(_hatColor(0), k);
  }

  // A blazer's front: one row of two buttons, notched lapels, patch pockets,
  // its edge bound in the second colour.
  (_Rgb, double) _blazerFront(LowTopLook w, _At p, _Rgb c, double l) {
    final v = (p.y - _upTo(0)) / s, x = p.x.abs() / s, sx = p.x / s;
    double line(double d, [double deep = 0.18]) =>
        _Ps2Painter.crease(d.abs() * s, 0.0026, deep);
    final piping = _topColour(ColorChannel.accent);
    final hem = (_topHemY - _upTo(0)) / s;
    const low = -0.055;
    final d = x - _coatGap(p) / s;
    if (v < low) {
      // (Her left over her right, rounded away at the hem.)
      final to = -sx;
      final away = 0.055 * math.pow(rSmooth(hem + 0.085, hem, v), 2);
      final e = to - 0.014 * rSmooth(low, low - 0.02, v) + away;
      if (e.abs() < 0.0032) return (piping, l + 0.05);
      l -= 0.26 * rSmooth(0.014, 0, e) * (e > 0 ? 1 : 0);
      for (final by in const [low - 0.018, low - 0.095]) {
        final r = math.sqrt(sx * sx + math.pow(v - by, 2));
        if (r < 0.0092) {
          return (_topColour(ColorChannel.trim), 1.14 - 34 * r);
        }
        if (r < 0.013) l -= 0.18;
      }
    }
    final lapel = _poly(
      const [
        0,
        low,
        0.062,
        0.035,
        0.088,
        0.1,
        0.064,
        0.107,
        0.07,
        0.19,
        0,
        0.19,
      ],
      x,
      v,
    );
    final collar = _poly(
      const [0.058, 0.112, 0.088, 0.122, 0.1, 0.19, 0, 0.19, 0, 0.15],
      x,
      v,
    );
    if (lapel < 0 || collar < 0) {
      final near = math.min(lapel, collar);
      if (near > -0.0042) return (piping, l + 0.1);
      l += 0.13 + 0.08 * rBell(d - 0.012, 0.01) - 0.1 * rSmooth(0.006, 0, d);
      l += line(v - 0.109 - 0.12 * (x - 0.05), 0.3) * (x > 0.045 ? 1 : 0);
    } else {
      l -= 0.3 * rSmooth(0.016, 0, math.min(lapel, collar));
    }
    // Pockets sewn on: one at the chest on her left, two at the hips.
    final h = (f.hipsY - _upTo(0)) / s - 0.012;
    final chest = sx > 0 ? _box(sx, v, 0.108, 0.006, 0.027, 0.028) : 1.0;
    final hip = _box(x, v, 0.1, h, 0.043, 0.046);
    for (final (box, top) in [(chest, 0.034), (hip, h + 0.046)]) {
      if (box < 0) {
        if (top - v < 0.0065) return (piping, l + 0.03);
        l += 0.05 + line(top - v - 0.008, 0.16);
      }
      l += line(box, 0.2);
      if (box > 0) l -= 0.14 * rSmooth(0.008, 0, box);
    }
    return (c, l);
  }
}
