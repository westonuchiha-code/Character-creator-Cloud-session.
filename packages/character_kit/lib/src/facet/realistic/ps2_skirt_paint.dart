part of 'ps2_paint.dart';

// How the skirts of `low_skirt.dart` are painted, each on a small picture
// of its own: the outside laid out flat (across: round it, the middle of
// the front in the middle; down: along the cloth), its lining under it.

/// What is on a skirt besides its cloth.
enum LowSkirtSewn {
  band, // a waistband
  hemStripes, // two stripes round the hem
  snaps, // a row of press studs down the front, off the middle
  topstitch, // sewn lines in the second colour: seams, hem, waistband
  belt, // a leather belt, eyelets, a heart for a buckle
  chains, // two chains of stars from the belt round to the side
}

class LowSkirtPaint extends LowPaint {
  const LowSkirtPaint({
    this.cloth = const LowTrousers(cloth: LowCloth.jersey, fade: 0),
    this.sewn = const {LowSkirtSewn.band},
    this.pleats = 0,
    this.folds = 0.5,
    this.grey = 0.0,
  });

  /// Its cloth (as a pair of trousers' is).
  final LowTrousers cloth;
  final Set<LowSkirtSewn> sewn;

  /// How many pressed pleats go round it, and how deep its soft folds are.
  final int pleats;
  final double folds;

  /// How far its folds are lit (black cloth shows nothing else).
  final double grey;
}

/// A skirt's own picture ([size]: the figure's, 512 or 256; a skirt's is
/// half as high).
class LowSkirtPicture {
  LowSkirtPicture(this.width, this.height, this.rgba);
  final int width, height;
  final Uint8List rgba;

  factory LowSkirtPicture.of(
    Ps2Model model,
    LowSkirtBody skirt,
    RFaceLook look, {
    int size = 512,
  }) {
    final o = _Ps2Painter(model, look)..onSkirt = true;
    final k = size / LowSkirtBody.pictureW;
    final w = size, h = (LowSkirtBody.pictureH * k).round();
    final out = Uint8List(w * h * 4);
    const sub = 2;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var c = (0.0, 0.0, 0.0);
        for (var i = 0; i < sub * sub; i++) {
          final s = o.skirtAt(
            skirt,
            (x + (i % sub + 0.5) / sub) / k,
            (y + (i ~/ sub + 0.5) / sub) / k,
          );
          c = (c.$1 + s.$1, c.$2 + s.$2, c.$3 + s.$3);
        }
        final to = (y * w + x) * 4;
        out[to] = (c.$1 / (sub * sub) * 255).round().clamp(0, 255);
        out[to + 1] = (c.$2 / (sub * sub) * 255).round().clamp(0, 255);
        out[to + 2] = (c.$3 / (sub * sub) * 255).round().clamp(0, 255);
        out[to + 3] = 255;
      }
    }
    return LowSkirtPicture(w, h, out);
  }
}

extension _SkirtPaint on _Ps2Painter {
  _Rgb skirtAt(LowSkirtBody skirt, double tx, double ty) {
    final w = skirt.part.paint as LowSkirtPaint;
    final lining = ty >= LowSkirtBody.lining.top;
    final box = lining ? LowSkirtBody.lining : LowSkirtBody.outside;
    final u = ((tx - 2) / (LowSkirtBody.pictureW - 4)).clamp(0.0, 1.0);
    final v = ((ty - box.top - box.pad) / (box.height - 2 * box.pad)).clamp(
      0.0,
      1.0,
    );
    final has = w.sewn.contains;
    final built = skirt.deep, deep = built + skirt.hidden;
    // Metres down it, and round it from the middle of the front.
    final down = v * built, d = down + skirt.hidden;
    final round = skirt.belt + (skirt.hem - skirt.belt) * v;
    final x = (u - 0.5) * round;
    final a = (u - 0.5) * 2 * math.pi;
    final p = _At()
      ..x = x + 5
      ..y = 5 - d
      ..z = 0
      ..nz = 1;
    var l = 0.88 + 0.13 * math.cos(a).abs() - 0.09 * math.sin(a).abs();
    if (lining) {
      // Its inside: the cloth in its own shade, darker up in it.
      final c = _woven(w.cloth, p, -0.1, l * 0.62);
      return _mul(c, 0.62 + 0.3 * v);
    }

    final bandH = 0.032 * s;
    final tiers = skirt.cut.tiers;
    final onBand = has(LowSkirtSewn.band) && d < bandH;
    var sewnIn = 0.0;
    // Folds: what stands out catches the light, what is folded in is dark.
    var fold = 0.0;
    if (!onBand && tiers.isEmpty) {
      final below = rSmooth(bandH, bandH + 0.05, d);
      if (w.pleats > 0) {
        // A pressed pleat: flat, its edge crisp, the next in its shade.
        final t = (u * w.pleats + 0.5) % 1.0;
        final open = 0.35 + 0.65 * v;
        fold += 0.09 * open * rBell(t - 0.8, 0.13);
        fold -= 0.3 * open * rSmooth(0.42, 0.0, t);
        fold -= 0.3 * rBell(math.min(t, 1 - t), 0.035);
      }
      final soft =
          math.sin(a * 6 + 0.6) +
          0.6 * math.sin(a * 11 + 2 + 2 * _noise(u * 9, 1));
      fold += 0.09 * w.folds * soft * below * (0.3 + 0.7 * v);
    }
    // Tiers: each gathered at its top, in the shade of the one over it.
    if (tiers.isNotEmpty) {
      final at = [0.0, ...tiers, 1.0];
      for (var i = 1; i + 1 < at.length; i++) {
        final from = (at[i] - 0.03) * built;
        final last = i + 2 == at.length;
        final till = last ? built : (at[i + 1] + 0.035) * built;
        final next = last ? 9.0 : (at[i + 1] - 0.03) * built;
        if (down < from || down >= math.min(till, next)) continue;
        final f = (down - from) / (till - from);
        final n = u * 34 + i * 7.3;
        final g = math.sin(n * 2 * math.pi + 3 * _noise(u * 40, i * 5.0 + f));
        fold += w.folds * g * (0.2 - 0.08 * f);
        fold -= 0.42 * rSmooth(0.3, 0.05, f);
        fold += 0.12 * rBell(f - 0.8, 0.18);
        // Its hem, turned up.
        fold -= 0.2 * rBell(down - (math.min(till, next) - 0.007), 0.0022);
      }
    }
    if (onBand) {
      l += 0.05;
      l -= 0.12 * rSmooth(0.35, 0, d / bandH);
      l -= 0.35 * rBell(d - bandH, 0.0025);
    } else if (has(LowSkirtSewn.band)) {
      l -= 0.2 * rSmooth(bandH + 0.012, bandH, d);
    }
    // The hem: its edge in the light, the turn of it a line over it.
    l -= 0.25 * rSmooth(deep - 0.004, deep, d);
    if (tiers.isEmpty) {
      l += _Ps2Painter.crease((d - deep + 0.016).abs(), 0.0025, 0.14);
    }

    void line(double off) {
      l += _Ps2Painter.crease(off.abs(), 0.0028, 0.2);
      sewnIn = math.max(sewnIn, rBell(off.abs() - 0.0052, 0.0017));
    }

    final snapX = 0.062 * s;
    if (has(LowSkirtSewn.topstitch)) {
      for (final side in [-0.25, 0.25]) {
        if (!onBand) line((u - 0.5 - side) * round);
      }
      if (!onBand) line((u < 0.5 ? u : 1 - u) * round);
      sewnIn = math.max(sewnIn, rBell(d - bandH + 0.005, 0.0015));
      sewnIn = math.max(sewnIn, rBell(d - 0.005, 0.0015));
      sewnIn = math.max(sewnIn, rBell(d - deep + 0.016, 0.0017));
    }
    if (has(LowSkirtSewn.snaps)) {
      // The front's edge laid over, a line sewn beside it.
      l -= 0.3 * rBell(x - snapX - 0.014, 0.0022);
      sewnIn = math.max(sewnIn, rBell(x - snapX + 0.012, 0.0017));
    }
    final lit = l + fold;
    var c = _woven(
      w.cloth,
      p,
      0.3 * math.cos(a).abs() + 0.9 * fold,
      lit.clamp(0.3, 1.12),
    );
    if (w.grey > 0) {
      c = _mix(c, (0.72, 0.74, 0.8), (w.grey * (fold + 0.12)).clamp(0.0, 0.5));
    }
    if (has(LowSkirtSewn.hemStripes)) {
      final up = deep - d;
      final on = math.max(
        rSmooth(0.0062, 0.0048, (up - 0.034).abs()),
        rSmooth(0.0062, 0.0048, (up - 0.052).abs()),
      );
      c = _mix(c, _mul(_second, lit.clamp(0.4, 1.1)), on);
    }
    if (has(LowSkirtSewn.topstitch)) {
      final gap = (x + d) * 150 % 1.0 < 0.72 ? 1.0 : 0.45;
      c = _mix(c, _mul(_second, lit.clamp(0.5, 1.05)), 0.8 * sewnIn * gap);
    }
    if (has(LowSkirtSewn.snaps)) {
      for (var y = 0.016; y < deep - 0.02; y += 0.043) {
        c = _stud(c, x - snapX, d - y, 0.0068);
      }
      c = _stud(c, x - snapX + 0.034, d - 0.016, 0.0068);
    }
    if (has(LowSkirtSewn.belt)) c = _heartBelt(c, x, d);
    if (has(LowSkirtSewn.chains)) c = _starChains(c, x, d);
    return c;
  }

  // A round metal stud [r] across its half, lit from above.
  _Rgb _stud(_Rgb c, double x, double y, double r) {
    final n = math.sqrt(x * x + y * y) / r;
    if (n > 1.5) return c;
    final under = _mix(c, _mul(c, 0.45), rSmooth(1.5, 1.0, n));
    final shine = 0.85 - 0.5 * y / r + 0.5 * rBell(n, 0.35);
    return _mix(
      under,
      _mix(_mul(_third, 0.75 * shine + 0.2), (1, 1, 1), 0.5 * rBell(n, 0.3)),
      rSmooth(1.05, 0.9, n),
    );
  }

  _Rgb _heartBelt(_Rgb c, double x, double d) {
    final top = 0.012 * s, h = 0.032 * s;
    final y = d - top - h / 2;
    var out = c;
    final leather = _mix(_cloth, (0.1, 0.09, 0.1), 0.6);
    // Its loops, then the belt over the yoke.
    final off = y.abs() - h / 2;
    out = _mul(out, 1 - 0.4 * rSmooth(0.008, 0, off));
    if (off < 0) {
      final l = 0.9 - 0.35 * (y / h) + 0.25 * rBell(y + h * 0.28, 0.003);
      out = _mul(_mix(leather, (0.6, 0.62, 0.68), 0.16), l);
      out = _mul(out, 1 - 0.4 * rBell(off + 0.004, 0.0012));
      final hole = ((x / (0.036 * s) + 0.5) % 1.0 - 0.5) * 0.036 * s;
      if (x.abs() > 0.03 * s) {
        final n = math.sqrt(hole * hole + y * y);
        out = _mix(out, _third, rSmooth(0.0062, 0.005, n));
        out = _mix(out, (0.05, 0.05, 0.06), rSmooth(0.0036, 0.0026, n));
      }
    }
    for (final at in const [-0.1, 0.1, -0.24, 0.24]) {
      if ((x - at).abs() < 0.007 && y.abs() < h / 2 + 0.006) {
        out = _mul(_mix(_cloth, (0.7, 0.72, 0.78), 0.12), 0.95);
      }
    }
    // The buckle: a heart's outline.
    double heart(double r) {
      final hx = x / (r * s), hy = -y / (r * s) + 0.12;
      final q = hx * hx + hy * hy - 1;
      return q * q * q - hx * hx * hy * hy * hy;
    }

    if (math.max(x.abs(), y.abs()) < 0.036 * s) {
      out = _mul(out, 1 - 0.45 * rSmooth(0.5, -0.1, heart(0.0195)));
      final on = rSmooth(0.12, -0.12, heart(0.0175));
      final off = rSmooth(0.12, -0.12, heart(0.0115));
      out = _mix(out, _mul(_third, 0.95 - 9 * y), on);
      out = _mix(out, _mul(leather, 0.75), off);
    }
    return out;
  }

  // Two chains hanging in curves from the belt to the side, stars on them.
  _Rgb _starChains(_Rgb c, double x, double d) {
    var out = c;
    final x0 = 0.012 * s, y0 = 0.05 * s;
    for (final (x1, y1, sag, stars) in [
      (0.2 * s, 0.13 * s, 0.045 * s, const [0.42, 0.78]),
      (0.21 * s, 0.2 * s, 0.085 * s, const [0.5, 0.72]),
    ]) {
      final t = (x - x0) / (x1 - x0);
      if (t < -0.05 || t > 1.05) continue;
      double at(double t) => y0 + (y1 - y0) * t + sag * 4 * t * (1 - t) * 0.8;
      final slope = (at(t + 0.01) - at(t - 0.01)) / (0.02 * (x1 - x0));
      final off = (d - at(t)) / math.sqrt(1 + slope * slope);
      if (t >= 0 && t <= 1) {
        out = _mul(out, 1 - 0.45 * rBell(off - 0.004, 0.003));
        final link = (t * 34) % 1.0;
        final on = rSmooth(0.0034, 0.002, off.abs());
        final dark = link > 0.72 ? 0.45 : 1.0;
        out = _mix(out, _mul(_third, dark * (1 - 60 * off)), on);
      }
      for (final st in stars) {
        final dx = x - (x0 + (x1 - x0) * st), dy = d - at(st) - 0.013;
        final e = _poly(_TrouserPaint._star, dx / 0.012, -dy / 0.012);
        out = _mix(out, _mul(_third, 1.05 - 14 * dy), rSmooth(0.08, -0.08, e));
      }
    }
    return out;
  }
}
