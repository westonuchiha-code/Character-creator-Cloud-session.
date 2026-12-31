part of 'ps2_paint.dart';

// How the skirts of `low_skirt.dart` are painted, each on a small picture
// of its own: the outside laid out flat (across: round it, the middle of
// the front in the middle; down: along the cloth), its lining under it.

/// What is on a skirt besides its cloth.
enum LowSkirtSewn {
  /// Rows of studs at the hem; straps with rings; a zip all the way down
  /// and two short ones; its hem cut in points over a second layer; a line
  /// of the second colour along every tier; its waist laced.
  studRows,
  ringStraps,
  fullZip,
  pointed,
  piping,
  lacedWaist,

  /// Dyed fur round the hem, in points; a yoke with a scalloped, laced
  /// edge over a second cloth.
  furPoints,
  scallopLaced,

  photos, // (clear plastic) instant photos in rows of pockets
  band, // a waistband
  hemStripes, // two stripes round the hem
  snaps, // a row of press studs down the front, off the middle
  buttons, // a row of buttons all down the middle of the front
  topstitch, // sewn lines in the second colour: seams, hem, waistband
  belt, // a leather belt, eyelets, a heart for a buckle
  chains, // two chains of stars from the belt round to the side
  tab, // a thin strap and buckle at the waist
  yoke, // a sewn line where the pleats start
  studs, // square studs along the waistband
  cord, // a tie at one side, a small chain at the other
  fringe, // the hem cut into long strands
  lacing, // open down both sides of the front, laced across
  zip, // a short one at the middle of the front
  pockets, // jeans' pockets and fly
  bows, // two small ones at the front
  motifs, // a row of small flowers in the metal colour over the hem
  cutouts, // three holes down one side
  flashes, // claw-shaped flashes of the second colour
  ruched, // drawn up at the side seams
  edge, // a dark bound hem
  gathers, // gathered in at the waistband
  pairs, // two rows of round metal buttons down a dress's front
  lace, // lace in the second colour along every hem and a bodice's edge
  chestBow, // a satin bow between a bodice's cups
  apron, // a flat panel over the front of its pleats
  bigBow, // a big satin bow at one side of the waist
  bands, // bands of lace and of the second colour, all the way down
  drape, // folds drawn round to one hip
  sash, // a belt of the second colour, tied in a bow in front
  wrap, // one side laid over the other, tied at the hip
  bigFlowers, // big cloth flowers round the hem, their middles the third
}

/// The cloths only skirts come in (`LowTrousers.cloth` has the others).
enum LowSkirtCloth {
  /// As its [LowTrousers] says.
  woven,
  dots,
  stripes,
  herringbone,

  /// Flowers in the second colour, leaves in the third, tiny dots.
  floral,
  sequins,

  /// Thin cloth, what is under it (the second colour) showing through.
  sheer,
}

class LowSkirtPaint extends LowPaint {
  const LowSkirtPaint({
    this.cloth = const LowTrousers(cloth: LowCloth.jersey, fade: 0),
    this.sewn = const {LowSkirtSewn.band},
    this.pleats = 0,
    this.folds = 0.5,
    this.grey = 0.0,
    this.print = LowSkirtCloth.woven,
    this.shine = 0.0,
    this.pleatsFrom = 0.0,
    this.bodice = LowTopLine.tank,
    this.clear = false,
  });

  /// How a dress's bodice is cut.
  final LowTopLine bodice;
  final LowSkirtCloth print;

  /// How glossy it is (leather, satin), and how far down (0-1) its pleats
  /// are sewn shut.
  final double shine, pleatsFrom;

  /// Whether there are holes to see through.
  bool get open => sewn.any(
    const {
      LowSkirtSewn.fringe,
      LowSkirtSewn.lacing,
      LowSkirtSewn.cutouts,
      LowSkirtSewn.pointed,
    }.contains,
  );

  /// Of clear plastic: see-through itself (`clearSkirtAt`), snug shorts in
  /// the second colour under it, its trim in the third.
  final bool clear;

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
    final w0 = skirt.part.paint as LowSkirtPaint;
    final open = w0.open;
    const sub = 2;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final to = (y * w + x) * 4;
        if (w0.clear) {
          var c = (0.0, 0.0, 0.0), a = 0.0;
          for (var i = 0; i < sub * sub; i++) {
            final (q, b) = o.clearSkirtAt(
              skirt,
              (x + (i % sub + 0.5) / sub) / k,
              (y + (i ~/ sub + 0.5) / sub) / k,
            );
            c = (c.$1 + q.$1 * b, c.$2 + q.$2 * b, c.$3 + q.$3 * b);
            a += b;
          }
          final by = 255 / math.max(a, 1e-6);
          out[to] = (c.$1 * by).round().clamp(0, 255);
          out[to + 1] = (c.$2 * by).round().clamp(0, 255);
          out[to + 2] = (c.$3 * by).round().clamp(0, 255);
          out[to + 3] = (a / (sub * sub) * 255).round().clamp(0, 255);
          continue;
        }
        var c = (0.0, 0.0, 0.0);
        for (var i = 0; i < sub * sub; i++) {
          final s = o.skirtAt(
            skirt,
            (x + (i % sub + 0.5) / sub) / k,
            (y + (i ~/ sub + 0.5) / sub) / k,
          );
          c = (c.$1 + s.$1, c.$2 + s.$2, c.$3 + s.$3);
        }
        out[to] = (c.$1 / (sub * sub) * 255).round().clamp(0, 255);
        out[to + 1] = (c.$2 / (sub * sub) * 255).round().clamp(0, 255);
        out[to + 2] = (c.$3 / (sub * sub) * 255).round().clamp(0, 255);
        out[to + 3] = !open
            ? 255
            : (o.skirtSolid(skirt, (x + 0.5) / k, (y + 0.5) / k) ? 255 : 0);
      }
    }
    return LowSkirtPicture(w, h, out);
  }
}

extension _SkirtPaint on _Ps2Painter {
  // Where a texel is on the skirt: how far across it (0-1), down it, round
  // it from the middle of the front (metres), whether it is the lining.
  ({double u, double v, double d, double x, double round, bool lining}) _place(
    LowSkirtBody skirt,
    double tx,
    double ty,
  ) {
    final lining = ty >= LowSkirtBody.lining.top;
    final box = lining ? LowSkirtBody.lining : LowSkirtBody.outside;
    final u = ((tx - 2) / (LowSkirtBody.pictureW - 4)).clamp(0.0, 1.0);
    final v = ((ty - box.top - box.pad) / (box.height - 2 * box.pad)).clamp(
      0.0,
      1.0,
    );
    final round = skirt.belt + (skirt.hem - skirt.belt) * v;
    return (
      u: u,
      v: v,
      d: v * skirt.deep + skirt.hidden,
      x: (u - 0.5) * round,
      round: round,
      lining: lining,
    );
  }

  // How far a strand of a fringe is cut free, metres up from the hem.
  double get _fringeDeep => 0.075 * s;

  // The laced gaps: how far [x] is from the middle of the nearer.
  double _gap(double x) => x.abs() - 0.088 * s;

  // The holes down one side: below 0 in one.
  double _hole(double u, double d, double round) {
    final x = (u - 0.75) * round;
    var best = 9.0;
    for (var i = 0; i < 3; i++) {
      final y = d - (0.042 + 0.037 * i) * s;
      final q = math.sqrt(math.pow(x / (0.027 * s), 2) + y * y / 0.00017 / s);
      best = math.min(best, q - 1);
    }
    return best;
  }

  /// Whether there is cloth there (else a hole: see `LowSkirtPaint.open`).
  bool skirtSolid(LowSkirtBody skirt, double tx, double ty) {
    final w = skirt.part.paint as LowSkirtPaint;
    final p = _place(skirt, tx, ty);
    final has = w.sewn.contains;
    final deep = skirt.deep + skirt.hidden;
    if (has(LowSkirtSewn.fringe)) {
      final up = deep - p.d;
      if (up < _fringeDeep) {
        final f = up / _fringeDeep;
        final t = _strand(p.u, f);
        // (Its strands' ends are not all one length.)
        final n = (p.u * 150).floor();
        if (f < 0.16 * _hash(n, 3)) return false;
        if (t > 0.34 + 0.4 * f) {
          return false;
        }
      }
    }
    if (has(LowSkirtSewn.pointed) && deep - p.d < _points(p.u, 9, 0.5)) {
      return false;
    }
    if (has(LowSkirtSewn.cutouts) && _hole(p.u, p.d, p.round) < 0) return false;
    if (has(LowSkirtSewn.lacing)) {
      final g = _gap(p.x);
      if (g.abs() < 0.0105 * s && p.d > 0.012 * s) {
        return _lace(g, p.d) < 0.0022;
      }
    }
    return true;
  }

  // Across a strand of the fringe: 0 its middle, 1 between two.
  double _strand(double u, double f) {
    final sway = 0.35 * (_noise(u * 60, 2) - 0.5) * (1 - f);
    return (((u * 150 + sway) % 1.0) - 0.5).abs() * 2;
  }

  // How far a place in a laced gap is from the lace crossing it.
  double _lace(double g, double d) {
    final step = 0.022 * s, half = 0.0105 * s;
    final t = (d / step) % 1.0, y = (t - 0.5) * step;
    final k = step / (2 * half);
    return math.min((y - g * k).abs(), (y + g * k).abs()) /
        math.sqrt(1 + k * k);
  }

  _Rgb skirtAt(LowSkirtBody skirt, double tx, double ty) {
    final w = skirt.part.paint as LowSkirtPaint;
    final (:u, :v, :d, :x, :round, :lining) = _place(skirt, tx, ty);
    final has = w.sewn.contains;
    final built = skirt.deep, deep = built + skirt.hidden;
    final down = v * built;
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
    // (How far up from the hem of what is there.)
    var edgeUp = deep - d;
    if (!onBand && tiers.isEmpty) {
      final below = rSmooth(bandH, bandH + 0.05, d);
      final shut = w.pleatsFrom * deep;
      if (w.pleats > 0) {
        // A pressed pleat: flat, its edge crisp, the next in its shade.
        final t = (u * w.pleats + 0.5) % 1.0;
        final open =
            (0.35 + 0.65 * v) *
            (shut == 0 ? 1 : rSmooth(shut - 0.004, shut + 0.05, d));
        fold += 0.09 * open * rBell(t - 0.8, 0.13);
        fold -= 0.3 * open * rSmooth(0.42, 0.0, t);
        fold -=
            (shut == 0 ? 0.3 : 0.1 + 0.4 * open) *
            rBell(math.min(t, 1 - t), 0.84 / w.pleats);
      }
      final soft =
          math.sin(a * 6 + 0.6) +
          0.6 * math.sin(a * 11 + 2 + 2 * _noise(u * 9, 1));
      fold += 0.09 * w.folds * soft * below * (0.3 + 0.7 * v);
      if (has(LowSkirtSewn.gathers)) {
        final n = u * 30, f = (d - bandH) / (deep - bandH);
        final g = math.sin(n * 2 * math.pi + 4 * _noise(u * 34, 2.0 + f));
        fold += w.folds * g * (0.19 - 0.05 * f) * rSmooth(-0.02, 0.05, f);
        fold -= 0.2 * rSmooth(0.2, 0.0, f);
      }
      if (has(LowSkirtSewn.ruched)) {
        final side = (0.25 - (u - 0.5).abs()).abs() * round;
        fold +=
            0.17 *
            rSmooth(0.09, 0.0, side) *
            math.sin(d * 420 + 5 * _noise(side * 60, d * 30)) *
            below;
        fold -= 0.25 * rBell(side, 0.004);
      }
    }
    if (has(LowSkirtSewn.drape) && !lining) {
      fold += 0.13 * _draped(x, d) * rSmooth(1.0, 0.6, (u - 0.5).abs() * 2);
    }
    if (has(LowSkirtSewn.apron)) {
      final e = _box(x, d, 0, 0, 0.112 * s, 0.6 * deep);
      if (e < 0) {
        fold = 0.05 + 0.1 * rBell(e + 0.004, 0.003);
        fold += _Ps2Painter.crease((e + 0.011).abs(), 0.0024, 0.16);
      } else {
        fold -= 0.34 * rSmooth(0.016, 0, e);
      }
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
        edgeUp = math.min(till, next) - down;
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
    if (has(LowSkirtSewn.buttons)) {
      l -= 0.26 * rBell(x.abs() - 0.016 * s, 0.002);
      sewnIn = math.max(sewnIn, 0.7 * rBell(x.abs() - 0.0215 * s, 0.0016));
    }
    if (has(LowSkirtSewn.snaps)) {
      // The front's edge laid over, a line sewn beside it.
      l -= 0.3 * rBell(x - snapX - 0.014, 0.0022);
      sewnIn = math.max(sewnIn, rBell(x - snapX + 0.012, 0.0017));
    }
    if (has(LowSkirtSewn.pockets)) _jeansSewing(x, d, round, line);
    if (has(LowSkirtSewn.yoke)) line(d - w.pleatsFrom * deep);
    if (has(LowSkirtSewn.fringe)) {
      final up = deep - d;
      l -= 0.35 * rBell(up - _fringeDeep, 0.003);
      if (up < _fringeDeep) l += 0.1 - 0.4 * _strand(u, up / _fringeDeep);
    }
    if (has(LowSkirtSewn.lacing)) {
      l += _Ps2Painter.crease((_gap(x).abs() - 0.021 * s).abs(), 0.0022, 0.2);
    }
    if (has(LowSkirtSewn.cutouts)) {
      l -= 0.2 * rSmooth(0.35, 0.05, _hole(u, d, round));
    }
    final lit = l + fold;
    var c = _skirtCloth(
      w,
      p,
      _printAcross(w, u, (skirt.belt + skirt.hem) / 2),
      d,
      0.3 * math.cos(a).abs() + 0.9 * fold,
      lit.clamp(0.3, 1.12),
    );
    if (has(LowSkirtSewn.flashes)) c = _flashes(c, x, d, deep, round, lit);
    if (w.shine > 0) {
      // Glossy: hard bright streaks where a fold turns to the light.
      final streak = _fbm(
        9 + 4 * math.cos(a) + 1.5 * d,
        9 + 4 * math.sin(a) - 1.5 * d,
      );
      final on =
          rSmooth(0.5, 0.72, streak + 1.1 * fold) *
          (0.45 + 0.55 * math.cos(a).abs());
      c = _mix(
        _mul(c, 1 - 0.25 * w.shine * rSmooth(0.45, 0.2, streak)),
        _mix(_cloth, (1, 1, 1), 0.75),
        w.shine * on * 0.7,
      );
    }
    if (has(LowSkirtSewn.edge)) {
      final trim = _mul(_cloth, 0.6);
      c = _mix(c, trim, rSmooth(0.0075, 0.006, deep - d));
      if (onBand) c = _mul(_cloth, lit * 0.9);
    }
    if (w.grey > 0) {
      c = _mix(c, (0.72, 0.74, 0.8), (w.grey * (fold + 0.12)).clamp(0.0, 0.5));
    }
    if (has(LowSkirtSewn.lace)) {
      final scallop = 0.004 * math.sin(u * round * 2 * math.pi / 0.014).abs();
      final deepOf = 0.0125 + scallop;
      if (edgeUp < deepOf) {
        final hole = _noise(u * round * 420, edgeUp * 420) > 0.66;
        c = _mul(_second, lit.clamp(0.45, 1.1) * (hole ? 1.7 : 1));
      } else {
        c = _mul(c, 1 - 0.25 * rSmooth(deepOf + 0.006, deepOf, edgeUp));
      }
    }
    if (has(LowSkirtSewn.bands) && !onBand) {
      final t = (d - bandH) / 0.052, n = t.floor(), f = t - n;
      if (n.isOdd) {
        c = _mix(c, _mul(_second, lit.clamp(0.4, 1.1)), 0.9);
      } else {
        // (Eyelets in rows, the edges scalloped.)
        final hx = (u * round / 0.011 + (f * 4).floor() * 0.5) % 1.0 - 0.5;
        final hy = (f * 4) % 1.0 - 0.5;
        if (hx * hx + hy * hy < 0.05) c = _mul(_mix(c, _second, 0.45), 0.9);
      }
      c = _mul(c, 1 - 0.2 * rBell(math.min(f, 1 - f) * 0.052, 0.002));
    }
    if (has(LowSkirtSewn.bigBow)) {
      final bx = x - 0.062 * s, by = d - 0.026 * s, ax = bx.abs() / s;
      final yy = by / s;
      final loop = _poly(
        const [
          0, 0.008, 0.04, 0.034, 0.086, 0.038, 0.092, -0.03, 0.04, //
          -0.026, 0, -0.008,
        ],
        ax,
        yy,
      );
      final tail = _poly(
        const [0, 0.004, 0.012, 0.004, 0.05, 0.1, 0.022, 0.108],
        ax,
        yy,
      );
      final knot = _box(ax, yy, 0, 0, 0.012, 0.015);
      final e = math.min(math.min(loop, tail), knot);
      c = _mul(c, 1 - 0.35 * rSmooth(0.014, 0, e));
      if (e < 0) {
        final crease = math.sin(math.atan2(yy, ax + 0.01) * 9);
        final l2 =
            0.95 +
            0.1 * crease -
            0.25 * rBell(knot, 0.003) +
            0.12 * rBell(e + 0.004, 0.002);
        c = _mul(_third, l2);
      }
    }
    if (has(LowSkirtSewn.pairs)) {
      c = _stud(c, x.abs() - 0.05 * s, d - 0.045 * s, 0.0105 * s);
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
    if (has(LowSkirtSewn.buttons)) {
      final step = 0.074 * s, y = (d / step) % 1.0 - 0.5;
      c = _stud(c, x, y * step, 0.0076);
    }
    if (has(LowSkirtSewn.snaps)) {
      for (var y = 0.016; y < deep - 0.02; y += 0.043) {
        c = _stud(c, x - snapX, d - y, 0.0068);
      }
      c = _stud(c, x - snapX + 0.034, d - 0.016, 0.0068);
    }
    if (has(LowSkirtSewn.pockets)) {
      final ink = _mix(_second, (1, 0.93, 0.78), 0.2);
      c = _mix(c, _mul(ink, lit.clamp(0.5, 1.05)), 0.75 * sewnIn);
      c = _stud(c, x, d - bandH / 2, 0.009 * s);
      for (final side in const [-1, 1]) {
        c = _stud(c, x - side * 0.05 * s, d - bandH - 0.004, 0.0035);
        c = _stud(c, x - side * 0.115 * s, d - bandH - 0.045 * s, 0.0035);
      }
    }
    if (has(LowSkirtSewn.lacing)) c = _laced(c, x, d, deep);
    if (has(LowSkirtSewn.zip)) c = _zipped(c, x, d);
    if (has(LowSkirtSewn.studs)) {
      final t = ((x / (0.024 * s)) % 1.0 - 0.5) * 0.024 * s;
      final y = d - bandH / 2;
      final q = math.max(t.abs(), y.abs()) / (0.0062 * s);
      if (q < 1.25) {
        // (A pyramid: a side to each way.)
        final face = t.abs() > y.abs()
            ? (t < 0 ? 0.95 : 0.6)
            : (y < 0 ? 1.1 : 0.45);
        c = _mix(_mul(c, 0.5), _mul(_third, face), rSmooth(1.12, 1.0, q));
      }
    }
    if (has(LowSkirtSewn.tab)) c = _tab(c, x, d);
    if (has(LowSkirtSewn.bows)) {
      for (final side in const [-1, 1]) {
        c = _bow(c, x - side * 0.085 * s, d - bandH - 0.004, 0.017 * s);
      }
    }
    if (has(LowSkirtSewn.motifs)) {
      final n = (u * w.pleats).floor();
      final cx = ((n + 0.5) / w.pleats - 0.5) * round;
      final cy = deep - (n.isEven ? 0.04 : 0.068) * s;
      final dx = x - cx, dy = d - cy, r = math.sqrt(dx * dx + dy * dy);
      final petal =
          0.0095 * s * (1 + 0.42 * math.cos(5 * math.atan2(dy, dx) + 1.57));
      c = _mix(c, _mul(c, 0.5), rSmooth(petal + 0.005, petal, r));
      c = _mix(
        c,
        _mul(_third, 0.72 + 0.5 * _noise(x * 700, d * 700)),
        rSmooth(petal + 0.001, petal - 0.001, r),
      );
      c = _mix(c, _mul(_third, 0.3), rSmooth(0.0034, 0.0022, r));
    }
    if (has(LowSkirtSewn.bigFlowers)) {
      final n = (round / (0.062 * s)).round();
      final t = u * n + 0.5, i = t.floor() % n;
      final dx = (t - t.floor() - 0.5) * round / n;
      final dy = d - deep + (0.034 + 0.026 * (i % 2)) * s;
      final r = math.sqrt(dx * dx + dy * dy), a = math.atan2(dy, dx) + i;
      final petal = 0.027 * s * (0.78 + 0.26 * math.cos(a * 5));
      c = _mul(c, 1 - 0.35 * rSmooth(petal + 0.008, petal, r));
      if (r < 0.007 * s) {
        c = _mul(_third, 1.15 - 30 * r);
      } else if (r < petal) {
        final vein = rBell(math.cos(a * 5) + 1, 0.5);
        c = _mul(_second, 1 - 0.28 * vein - 0.12 * rBell(r - petal, 0.003));
      }
    }
    if (has(LowSkirtSewn.wrap)) {
      final e = (x + 0.03 * s) / s - 0.2 * (1 - d / deep) + 0.06;
      c = _mul(
        c,
        1 -
            0.4 * rBell(e, 0.0035) -
            0.2 * rSmooth(-0.03, 0, e) * (e < 0 ? 1 : 0),
      );
      if (e > 0 && e < 0.011) c = _mul(_second, lit.clamp(0.4, 1.1));
      c = _bow(c, x - 0.105 * s, d - 0.014 * s, 0.026 * s);
    }
    if (has(LowSkirtSewn.sash)) {
      final y = d / s - 0.02, ax = x.abs() / s;
      final loop = _poly(
        const [0, -0.004, 0.03, -0.02, 0.048, -0.01, 0.044, 0.014, 0, 0.006],
        ax,
        y,
      );
      final tail = _poly(
        const [0, 0, 0.01, 0, 0.034, 0.09, 0.016, 0.096],
        ax,
        y - (x > 0 ? 0.0 : 0.015),
      );
      final e = math.min(
        math.min(loop, tail),
        math.min(y.abs() - 0.017, _box(ax, y, 0, 0, 0.009, 0.011)),
      );
      if (e < 0) {
        final edge = 0.2 * rBell(e + 0.003, 0.002);
        c = _mul(_second, (lit + 0.06 + edge).clamp(0.4, 1.15));
      } else {
        c = _mul(c, 1 - 0.3 * rSmooth(0.01, 0, e));
      }
    }
    if (has(LowSkirtSewn.cord)) c = _tied(c, x, d, round);
    if (has(LowSkirtSewn.belt)) c = _heartBelt(c, x, d);
    if (has(LowSkirtSewn.chains)) c = _starChains(c, x, d);
    return _punkSkirt(w, c, u, x, d, deep, edgeUp, lit);
  }

  // How far across its print a place is: straight down all round, not
  // fanning out behind, and a whole number of repeats, so it meets itself.
  double _printAcross(LowSkirtPaint w, double u, double round) {
    final cell = switch (w.print) {
      LowSkirtCloth.dots => 0.036,
      LowSkirtCloth.herringbone => 0.032,
      _ => 0.044,
    };
    return (u - 0.5) * (round / cell).round() * cell;
  }

  // The cloth itself, its print on it.
  _Rgb _skirtCloth(
    LowSkirtPaint w,
    _At p,
    double x,
    double d,
    double fade,
    double l,
  ) {
    final ground = 0.08 + 0.94 * l;
    switch (w.print) {
      case LowSkirtCloth.woven:
        return _woven(
          w.cloth,
          // (Laid out flat, so its weave meets itself behind.)
          _At()
            ..x = x
            ..y = p.y
            ..nz = 1,
          fade,
          l,
        );
      case LowSkirtCloth.dots:
        const cell = 0.036;
        final row = (d / cell * 1.15).floor();
        final cx = ((x / cell + 0.5 * (row % 2)) % 1.0 - 0.5) * cell;
        final cy = (d / cell * 1.15 - row - 0.5) * cell / 1.15;
        final r = math.sqrt(cx * cx + cy * cy);
        return _mul(_mix(_cloth, _second, rSmooth(0.0112, 0.0098, r)), ground);
      case LowSkirtCloth.stripes:
        final t = (d / 0.022) % 1.0;
        final on = rSmooth(0.0, 0.07, t) * rSmooth(0.57, 0.5, t);
        return _mul(_mix(_cloth, _second, on), ground);
      case LowSkirtCloth.herringbone:
        const wide = 0.016;
        final n = (x / wide).floor(), t = x / wide - n;
        final slant = d + (n.isEven ? t : 1 - t) * wide * 0.9;
        final on = rSmooth(0.36, 0.5, ((slant / 0.0066) % 1.0 - 0.5).abs() * 2);
        return _mul(_mix(_cloth, _second, on), ground);
      case LowSkirtCloth.floral:
        return _mul(_flowers(x, d), ground);
      case LowSkirtCloth.sequins:
        const cell = 0.0072;
        final j = (d / cell).floor();
        final i = (x / cell + 0.5 * (j % 2)).floor();
        final h = _hash(i, j), dx = x / cell + 0.5 * (j % 2) - i - 0.5;
        final dy = d / cell - j - 0.5;
        final disc = rSmooth(0.62, 0.4, math.sqrt(dx * dx + dy * dy));
        final tint = _mix(_cloth, _second, h * h);
        final c = _mul(tint, (0.5 + 0.62 * h) * (0.7 + 0.35 * disc) * l);
        return h > 0.86 ? _mix(c, (1, 1, 1), 0.85 * disc) : c;
      case LowSkirtCloth.sheer:
        // Two layers where it folds: darker there.
        return _mul(
          _mix(_second, _cloth, (0.66 - 1.5 * fade).clamp(0.4, 0.95)),
          ground,
        );
    }
  }

  // Five-petalled flowers with leaves, tiny dots between (our own).
  _Rgb _flowers(double u, double v) {
    var c = _cloth;
    const tiny = 0.0125;
    final tx = ((u / tiny + 0.5 * ((v / tiny).floor() % 2)) % 1.0 - 0.5) * tiny;
    final ty = ((v / tiny) % 1.0 - 0.5) * tiny;
    if (tx * tx + ty * ty < 0.0013 * 0.0013) c = _mul(_third, 0.55);
    const cell = 0.044;
    final cx = (u / cell).floor(), cy = (v / cell).floor();
    for (var pass = 0; pass < 2; pass++) {
      for (var i = cx - 1; i <= cx + 1; i++) {
        for (var j = cy - 1; j <= cy + 1; j++) {
          final h1 = _hash(i, j), h2 = _hash(i + 17, j + 5);
          final x = u - (i + 0.5 + 0.45 * (h1 - 0.5)) * cell;
          final y = v - (j + 0.5 + 0.45 * (h2 - 0.5)) * cell;
          final r = math.sqrt(x * x + y * y), a = math.atan2(y, x) + h1 * 6.3;
          if (pass == 0) {
            // Long thin leaves.
            final leaf = 0.024 * math.pow(math.cos(a * 1.5).abs(), 9);
            if (r < leaf) c = _mul(_third, 0.8 + 0.3 * h2);
          } else {
            final k = math.cos(2.5 * a).abs();
            final petal = 0.0145 * (0.35 + 0.65 * k) * (0.85 + 0.3 * h2);
            if (r < petal) {
              c = _mix(
                _mix(_second, (1, 1, 1), 0.35),
                _second,
                rSmooth(0.2, 1, r / petal),
              );
              if (k < 0.45) c = _mul(_second, 0.8);
              if (r < 0.003) c = const (1.0, 0.86, 0.35);
            }
          }
        }
      }
    }
    return c;
  }

  // Jeans' sewing: the pockets, the fly and the back pockets.
  void _jeansSewing(
    double x,
    double d,
    double round,
    void Function(double) line,
  ) {
    final band = 0.032 * s, ax = x.abs(), y = d - band;
    if (y < 0) return;
    if (ax < 0.16 * s) {
      // (A pocket's mouth: a quarter round from the band to the side.)
      final px = (0.118 * s - ax) / (0.068 * s), py = y / (0.048 * s);
      if (px > 0 && py < 1.2) {
        line((math.sqrt(px * px + py * py) - 1) * 0.05 * s);
      }
      if (y < 0.09 * s) line(x);
      final fly = 0.026 * s * (y < 0.06 * s ? 1 : 0);
      if (fly > 0) line(x - fly);
    } else {
      final bx = round / 2 - ax - 0.075 * s, by = y - 0.045 * s;
      final pk = _poly(
        const [-0.036, 0, 0.036, 0, 0.034, 0.05, 0, 0.062, -0.034, 0.05],
        bx,
        by,
      );
      line(pk);
    }
  }

  // The two gaps' laces, their eyelets, and the ends hanging in a bow.
  _Rgb _laced(_Rgb c, double x, double d, double deep) {
    var out = c;
    final g = _gap(x), step = 0.022 * s;
    if (g.abs() < 0.011 * s && d > 0.012 * s) {
      final n = _lace(g, d);
      return _mul(
        _mix(_second, (1, 1, 1), 0.12 * rBell(n, 0.001)),
        1 - 0.4 * rSmooth(0.0008, 0.0024, n),
      );
    }
    final ex = g.abs() - 0.0155 * s, ey = ((d / step) % 1.0 - 0.0) * step;
    final near = math.min(ey, step - ey);
    final r = math.sqrt(ex * ex + near * near);
    out = _mix(out, _third, rSmooth(0.0042, 0.0032, r));
    return _mix(out, _mul(_second, 0.6), rSmooth(0.0022, 0.0014, r));
  }

  _Rgb _zipped(_Rgb c, double x, double d) {
    final long = 0.075 * s;
    if (d > long + 0.012 || x.abs() > 0.02) return c;
    var out = _mul(c, 1 - 0.4 * rBell(x.abs() - 0.009, 0.002));
    if (d < long && x.abs() < 0.0042) {
      final tooth = ((d / 0.0045) % 1.0 < 0.5) == (x > 0);
      out = _mul(_third, tooth ? 1.0 : 0.5);
    }
    // Its pull.
    if (x.abs() < 0.0045 && (d - 0.03).abs() < 0.012) {
      out = _mul(_third, 1.05 - 0.5 * rBell(d - 0.036, 0.002));
    }
    return out;
  }

  // A thin strap along the waist to a small buckle.
  _Rgb _tab(_Rgb c, double x, double d) {
    final y = d - 0.017 * s, from = 0.03 * s, to = 0.11 * s;
    if (y.abs() > 0.011 * s || x < from - 0.014 || x > to + 0.004) return c;
    var out = c;
    if (y.abs() < 0.0052 * s && x > from) {
      out = _mul(_cloth, 0.92 - 25 * y);
      out = _mul(out, 1 - 0.35 * rSmooth(0.0036, 0.0052, y.abs()));
    } else if (x > from) {
      out = _mul(out, 1 - 0.3 * rSmooth(0.0085, 0.0052, y.abs()));
    }
    final q = math.max((x - from).abs() / 0.0085, y.abs() / 0.0095) / s;
    final ring = rSmooth(1.06, 0.95, q) * rSmooth(0.55, 0.66, q);
    return _mix(out, _mul(_third, 1.0 - 20 * y), ring);
  }

  // A tied bow in the second colour, [r] each way.
  _Rgb _bow(_Rgb c, double x, double y, double r) {
    final ax = x.abs() / r, ay = y / r;
    var out = c;
    // Its loops widen from the knot; its ends hang.
    final loop = math.max(ax - 1, ay.abs() - 0.16 - 0.42 * ax);
    final tail = math.max(
      (ax - 0.14 - 0.42 * ay).abs() - 0.15,
      math.max(-ay, ay - 1.25),
    );
    final e = math.min(loop, tail);
    out = _mul(out, 1 - 0.4 * rSmooth(0.25, 0.0, e));
    if (e < 0) {
      final spots = ((x * 260).floor() + (y * 260).floor()).isEven;
      out = _mul(
        spots ? _third : _mix(_third, (1, 1, 1), 0.75),
        1 - 0.35 * rBell(e, 0.07) - 0.25 * rBell(ax, 0.2),
      );
    }
    if (ax < 0.17 && ay.abs() < 0.2) out = _mul(_third, 0.85);
    return out;
  }

  // A cord tied at one side, its loop and ends hanging; a short chain
  // hanging in a loop at the other.
  _Rgb _tied(_Rgb c, double x, double d, double round) {
    var out = c;
    final kx = x + 0.1 * s, ky = d - 0.016 * s;
    double seg(double ax, double ay, double bx, double by) => _seg(
      kx / s,
      ky / s,
      ax,
      ay,
      bx,
      by, //
    );
    final far = [
      seg(0, 0, -0.022, 0.035), seg(-0.022, 0.035, -0.014, 0.062), //
      seg(-0.014, 0.062, -0.004, 0.04), seg(-0.004, 0.04, 0, 0),
      seg(0, 0, 0.012, 0.06), seg(0.012, 0.06, 0.009, 0.115),
    ].reduce(math.min);
    out = _mul(out, 1 - 0.5 * rSmooth(0.0085, 0.003, far));
    if (far < 0.0036) {
      out = _woven(
        const LowTrousers(cloth: LowCloth.check),
        _At()
          ..x = 5 + x * 3
          ..y = 5 - d * 3
          ..nz = 1,
        0,
        1.1 - 90 * far,
      );
    }
    final t = (x - 0.075 * s) / (0.045 * s);
    if (t > -0.1 && t < 1.1) {
      final y = 0.03 * s + 0.055 * s * 4 * t * (1 - t);
      final slope = 0.055 * 4 * (1 - 2 * t) / 0.045;
      final off = (d - y) / math.sqrt(1 + slope * slope);
      out = _mul(out, 1 - 0.4 * rBell(off - 0.003, 0.003));
      final link = ((x + 2.2 * d) / 0.0085) % 1.0 > 0.3 ? 1.0 : 0.5;
      out = _mix(out, _mul(_third, link), rSmooth(0.0032, 0.0018, off.abs()));
    }
    return out;
  }

  // Claw-shaped flashes down the front and a slab on each side.
  _Rgb _flashes(
    _Rgb c,
    double x,
    double d,
    double deep,
    double round,
    double l,
  ) {
    final t = (d / deep).clamp(0.0, 1.0), ax = x.abs();
    final mid = (0.026 + 0.036 * math.sin(t * 2.6)) * s;
    final wide = 0.0135 * s * (1 - t * 1.2);
    final claw = (ax - mid).abs() - wide;
    final sx = (round / 4 - ax).abs();
    final top = 0.52 - 1.3 * (ax - round / 4),
        low = 0.86 - 0.9 * (ax - round / 4);
    final slab = math.max(sx - 0.055 * s, math.max(top - t, t - low) * deep);
    final e = math.min(claw, slab);
    if (e > 0.004) return c;
    final on = rSmooth(0.0008, -0.0008, e);
    final out = _mix(c, _mul(_second, l.clamp(0.4, 1.1)), on);
    return _mix(out, _mul(_cloth, 0.5), rBell(e - 0.0018, 0.0012));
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
