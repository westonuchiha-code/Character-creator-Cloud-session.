part of 'ps2_paint.dart';

// How each low-poly garment is painted: what `low_parts.dart`'s parts
// carry beside their cuts.

_Rgb _rgb(int c) =>
    (((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255);

/// How a piece is painted on the low-poly figure's picture.
sealed class LowPaint {
  const LowPaint();
}

typedef _Paint = _Rgb Function(_Ps2Painter o, _At p);

class LowTopPaint extends LowPaint {
  const LowTopPaint._(this._trunk, this._arm, {this.hoodShade = 0, this.look});
  final _Paint _trunk, _arm;

  /// What it is painted from, where it is one of `ps2_top_paint.dart`'s.
  final LowTopLook? look;

  /// How dark its hem's shade lies on the trousers' legs.
  final double hoodShade;

  /// One of `ps2_top_paint.dart`'s.
  LowTopPaint(LowTopLook look)
    : this._(
        (o, p) => o.topTrunk(look, p),
        (o, p) => o.topArm(look, p),
        look: look,
      );

  /// No top on: a [bra], or the bare chest.
  LowTopPaint.bare([LowBra? bra])
    : this._((o, p) => o.trunkBare(p, bra), (o, p) => o.armBare(p));

  static final hoodie = LowTopPaint._(
    (o, p) => o.trunkHoodie(p),
    (o, p) => o.armHoodie(p),
    hoodShade: 0.4,
  );
  static final cropTank = LowTopPaint._(
    (o, p) => o.trunkTank(p),
    (o, p) => o.armBare(p),
  );
  static final layeredTee = LowTopPaint._(
    (o, p) => o.trunkTee(p),
    (o, p) => o.armTee(p),
  );
}

class LowBottomPaint extends LowPaint {
  const LowBottomPaint._(
    this._leg,
    this._denim,
    this._light,
    this._dark, {
    this.fine = false,
  }) : _look = null,
       _under = null;

  /// A pair of `ps2_trouser_paint.dart`'s.
  LowBottomPaint(LowTrousers look, {this.fine = false})
    : _look = look,
      _under = null,
      _leg = ((o, p) => o.trouserLeg(look, p)),
      _denim = (0, 0, 0),
      _light = (0, 0, 0),
      _dark = (0, 0, 0);

  /// Nothing over the underwear [pair], painted on the skin.
  LowBottomPaint.under(LowUnder pair)
    : _look = null,
      _under = pair,
      _leg = ((o, p) => o.underLeg(pair, p)),
      _denim = (0, 0, 0),
      _light = (0, 0, 0),
      _dark = (0, 0, 0),
      fine = false;
  final _Paint _leg;
  final LowTrousers? _look;

  /// Whether they are clear plastic, snug shorts under them.
  bool get clear => _look?.clear ?? false;
  final LowUnder? _under;
  final _Rgb _denim, _light, _dark;

  /// Whether there is a finer denim for it (`ps2_denim_paint.dart`'s
  /// `_FineDenim`): the grain, sewn seams and pockets, creases and wear, on
  /// the same light and shade. To switch a pair on, give its paint
  /// `fine: true` (here, or in `low_trousers.dart`): "Finer denim" is then
  /// in its cloth row, and a design that chooses it (`LowCloths.finer`) has
  /// `fineDenim` true while it is painted. The painter asks that wherever
  /// the two differ: `leg`, `legBaggy` and `jeansHips`, and for the
  /// [LowTrousers] pairs of denim `trouserLeg` and `trouserHips` (`fineOf`;
  /// a pair of another cloth has none).
  final bool fine;

  static final relaxed = LowBottomPaint._(
    (o, p) => o.leg(p, stacks: true),
    (0.43, 0.54, 0.69),
    (0.79, 0.85, 0.91),
    (0.21, 0.28, 0.41),
    fine: true,
  );
  static final flared = LowBottomPaint._(
    (o, p) => o.leg(p, stacks: false),
    (0.31, 0.49, 0.75),
    (0.8, 0.9, 0.97),
    (0.13, 0.22, 0.43),
    fine: true,
  );
  static final baggy = LowBottomPaint._(
    (o, p) => o.legBaggy(p),
    (0.235, 0.345, 0.48),
    (0.52, 0.63, 0.74),
    (0.11, 0.16, 0.25),
    fine: true,
  );
}

class LowShoePaint extends LowPaint {
  const LowShoePaint._(this._shoe) : look = null;
  final _Paint _shoe;

  /// One of `low_shoes.dart`'s.
  LowShoePaint(LowShoe cut, LowShoeLook this.look)
    : _shoe = ((o, p) => o.cutShoe(cut, look, p));
  final LowShoeLook? look;

  static final skate = LowShoePaint._((o, p) => o.shoe(p, chunky: true));
  static final sneaker = LowShoePaint._((o, p) => o.shoe(p, chunky: false));
  static final canvas = LowShoePaint._((o, p) => o.canvasShoe(p));
}

class LowHairPaint extends LowPaint {
  const LowHairPaint._(this._cap, this._onHead) : look = null;

  /// The locks of a style that is a piece of its own, drawn as [look].
  LowHairPaint(LowHairLook this.look)
    : _cap = ((o, p) {
        final l = _Ps2Painter.lit(p) + 0.06;
        return o.underHair(p, o.skinLit(l), l);
      }),
      _onHead = ((o, p, c, l, ear) => o.underHair(p, c, l));
  final LowHairLook? look;
  final _Paint _cap;

  /// The hair (and its shade) on the head's own skin: the colour there
  /// ([c]) with it. (Only mixed and scaled: `Ps2FacePictures`.)
  final _Rgb Function(_Ps2Painter o, _At p, _Rgb c, double l, double ear)
  _onHead;

  static final beanie = LowHairPaint._(
    (o, p) => o.capBeanie(p),
    (o, p, c, l, ear) => o.cropped(p, c, l, ear),
  );
  // (Under both, the face's picture gives way to plain skin over the brow.)
  static final bald = LowHairPaint._(
    (o, p) => o.skinLit(_Ps2Painter.lit(p) + 0.06),
    (o, p, c, l, ear) => _mix(c, o.skinLit(l), rSmooth(0.65, 0.755, p.rowP)),
  );
  static final shaved = LowHairPaint._(
    (o, p) => o.shaved(p, bald._cap(o, p), _Ps2Painter.lit(p) + 0.06),
    (o, p, c, l, ear) => o.shaved(p, bald._onHead(o, p, c, l, ear), l),
  );
  static final ponytail = LowHairPaint._(
    (o, p) => o.capPonytail(p),
    (o, p, c, l, ear) => o.drawnBack(p, c, l),
  );
  static final shag = LowHairPaint._(
    (o, p) => o.capShag(p),
    (o, p, c, l, ear) => o.underShag(p, c, l),
  );
}

class LowNeckPaint extends LowPaint {
  const LowNeckPaint._(this._over);

  /// It painted over the trunk ([c]: what is there).
  final _Rgb Function(_Ps2Painter o, _At p, _Rgb c) _over;

  static final twoChains = LowNeckPaint._((o, p, c) => o.twoChains(p, c));
}

class LowWristPaint extends LowPaint {
  const LowWristPaint._(this._on);
  final _Paint _on;

  static final band = LowWristPaint._((o, p) => o.band(p));
  static final watch = LowWristPaint._(
    (o, p) => p.sheet.name == 'beads' ? o.beads(p) : o.watch(p),
  );
}

/// Leather gloves (`LowGloveCut`).
class LowGlovePaint extends LowPaint {
  const LowGlovePaint();
}

extension _WearPaint on _Ps2Painter {
  // The gloves' leather where the bare hand is painted [c].
  _Rgb _gloved(_At p, _Rgb c) {
    if (!gloves) return c;
    // (The hand's own light: its fingers, knuckles and the shade between.)
    final light = ((c.$2 / skin.$2 - 0.5) / 0.5 * 0.45 + 0.55);
    return _gloveLeather(p, light);
  }

  _Rgb _gloveLeather(_At p, double light) {
    final c = own(PartSlot.wrists, ColorChannel.wrist);
    final t = ((light - 0.6) / 0.5).clamp(0.0, 1.0);
    final glint = rSmooth(0.55, 0.8, _fbm(p.x * 55 + 3, p.y * 38 + p.z * 30));
    final l = 0.42 + 0.7 * t + 0.06 * (_fbm(p.x * 190, p.y * 190) - 0.5);
    return _mix(_mul(c, l), (0.9, 0.93, 1), 0.07 * t + 0.16 * glint * t);
  }

  // The sleeve's end, or the bare wrist, with the glove's cuff over it.
  _Rgb _wristWorn(_At p) {
    final c = topPaint._arm(this, p);
    if (!gloves || m.top.coversWrists || p.rowP < 1.66) return c;
    final t = p.rowP;
    if (t < 1.72) return _mul(c, 1 - 0.25 * rSmooth(1.66, 1.72, t));
    var l = _Ps2Painter.lit(p) + 0.04;
    l += _Ps2Painter.crease((t - 1.75).abs() * 0.24, 0.0024, 0.2);
    l += _Ps2Painter.crease((t - 1.9).abs() * 0.24, 0.005, 0.16);
    final band = _gloveLeather(p, l);
    if ((t - 1.84).abs() < 0.035) {
      return _mul(
        own(PartSlot.wrists, ColorChannel.wrist2),
        (l + 0.03).clamp(0.4, 1.1),
      );
    }
    return band;
  }

  // The colour [ch] of the part in [slot]: the one chosen, or its own.
  _Rgb own(PartSlot slot, String ch) =>
      _rgb(m.wear.colors[ch] ?? m.wear.at(slot)!.own[ch]!);

  // ------------------------------------------------ the layered tee

  // Its stripes [at] metres down the cloth (0: the tee's colour, 1: the
  // stripe's), their edges as soft as the picture's own dots.
  double stripe(double at) {
    final t = (at / (0.05 * s)) % 1.0;
    return rSmooth(0.0, 0.05, t) * rSmooth(0.4, 0.35, t);
  }

  _Rgb trunkTee(_At p) {
    final nk = f.neckY, sh = f.shoulderY, ch = f.chestY, sp = f.spineY;
    final front = p.nz > 0;
    final ax = p.x.abs(), deg = _Ps2Painter._wrap(p.col);
    final hem = m.marks['hem']! + 0.0, low = m.marks['low']! + 0.0;
    final hemY = f.crotchY + 0.006;
    final white = own(PartSlot.top, ColorChannel.under);
    final main = own(PartSlot.top, ColorChannel.top);
    if (p.row > low) {
      if (p.row < low + 1) return _mul(white, 0.42);
      final c = jeansHips(p, f.hipsY + 0.02, belt: false);
      return _mul(c, 0.6 + 0.4 * rSmooth(hemY - 0.026, hemY - 0.07, p.y));
    }
    var l = _Ps2Painter.lit(p) + 0.03;
    // It hangs in long soft folds from the shoulders and the chest.
    l += 0.17 * (_fbm(p.x * 10 + (front ? 0 : 5), p.y * 2.6) - 0.5);
    l +=
        0.075 *
        math.sin(deg * 0.2 + 4 * _noise(deg * 0.02, 7)) *
        rSmooth(sp + 0.06, hemY + 0.02, p.y);
    if (p.row > hem) {
      // The long shirt's tail under it, in its shade.
      final d = p.row - hem - 1;
      if (d < 0) return _mul(white, 0.4);
      return _mul(white, (l - 0.3 * rSmooth(0.6, 0, d)).clamp(0.3, 1.05));
    }
    // The shirt's own neck inside the tee's, then the tee's ribbed one.
    if (p.row < 1) return _mul(white, 0.55 + 0.3 * p.row);
    if (p.row < 2) {
      final rib = 0.95 + 0.05 * math.cos(deg * math.pi / 180 * 60);
      l += _Ps2Painter.crease((p.row - 1.85).abs() * 0.02, 0.003, 0.25);
      return _mul(main, (l * rib - 0.03).clamp(0.3, 1.1));
    }
    // Folds in to the armpits; the sleeve's seam.
    for (final sx in const [1.0, -1.0]) {
      final d = _seg(p.x, p.y, sx * 0.17, sh - 0.12, sx * 0.05, sp + 0.02);
      l += _Ps2Painter.crease(d, 0.013, 0.1) * (front ? 1 : 0.6);
      final e = _seg(p.x, p.y, sx * 0.15, ch - 0.02, sx * 0.1, hemY + 0.06);
      l += _Ps2Painter.crease(e, 0.014, 0.07);
    }
    if (f.female && front) {
      l += _herChest(p, 0);
    }
    l -=
        0.2 *
        rSmooth(0.75, 1.02, ax / (f.shoulderX + 0.03)) *
        rSmooth(sp - 0.05, ch, p.y) *
        rSmooth(sh - 0.02, sh - 0.1, p.y);
    l += _Ps2Painter.crease((p.row - hem + 0.16).abs() * 0.07, 0.003, 0.14);
    // (The stripes ride up and down with the folds.)
    final sag = 0.007 * (_noise(p.x * 14, p.y * 4 + 2) - 0.5);
    var c = _mix(
      main,
      own(PartSlot.top, ColorChannel.accent),
      stripe(nk - 0.045 - p.y + sag),
    );
    c = _mul(c, 1 + 0.05 * (_noise(p.x * 420, p.y * 420) - 0.5));
    final join = _Ps2Painter.atShoulder(p);
    l += (shoulderLight(p) + 0.03 - l) * join;
    return _mul(c, l.clamp(0.3, 1.12));
  }

  _Rgb armTee(_At p) {
    final psi = p.col % 360, t = p.rowP;
    final hem = m.marks['sleeve']! + 0.0, last = p.sheet.rows - 2.0;
    final white = own(PartSlot.top, ColorChannel.under);
    var l = _Ps2Painter.lit(p) + 0.03;
    // (The armpit's shade down its inside.)
    l -= 0.14 * rBell(psi - 270, 70) * rSmooth(0.7, 0.1, t);
    if (p.row <= hem) {
      // The tee's own sleeve: wide, its stripes round it.
      l += 0.15 * (_fbm(psi * 0.035, t * 2.2) - 0.5);
      for (final (a, b) in const [(60.0, 0.2), (200.0, 0.3), (330.0, 0.1)]) {
        final d = _seg(psi, t * 160, a, b * 160, a + 50, 130);
        l += _Ps2Painter.crease(d * 0.0011, 0.009, 0.1);
      }
      l += _Ps2Painter.crease((p.row - hem + 0.22).abs() * 0.06, 0.003, 0.14);
      final along = t * f.upperArm + 0.006 * (_noise(psi * 0.03, t * 5) - 0.5);
      final c = _mix(
        own(PartSlot.top, ColorChannel.top),
        own(PartSlot.top, ColorChannel.accent),
        stripe(along + 0.02),
      );
      l += (shoulderLight(p) + 0.03 - l) * _Ps2Painter.atShoulder(p);
      return _mul(c, l.clamp(0.3, 1.12));
    }
    if (p.row < hem + 1 || p.row >= last) return _mul(white, 0.4);
    // The long white sleeve under it: snug, creased at the elbow and
    // bunched on the wrist.
    l -= 0.26 * rSmooth(hem + 1.9, hem + 1, p.row);
    for (final (at, deep) in const [(0.93, 0.1), (1.02, 0.15), (1.12, 0.1)]) {
      final wob = 0.05 * math.sin(psi * math.pi / 180 + at * 9);
      l +=
          _Ps2Painter.crease((t - at - wob).abs() * 0.27, 0.009, deep) *
          (0.3 + 0.7 * _noise(psi * 0.03, at * 40));
    }
    final bunch = rSmooth(1.35, 1.7, t) * rSmooth(1.93, 1.87, t);
    l +=
        0.13 *
        bunch *
        math.sin(t * 2 * math.pi / 0.11 + 2.5 * _noise(psi * 0.02, t * 5));
    l += _Ps2Painter.crease((t - 1.9).abs() * 0.25, 0.003, 0.2);
    var c = white;
    // The print down its outside: two lines crossing over and over, a
    // small diamond in every gap (our own).
    final da = (psi - 90) * 0.00075, k = (t - 0.9) / 0.155;
    if (k > 0 && t < 1.6) {
      final wave = 0.0165 * math.sin(k * math.pi);
      final slope = math.sqrt(1 + 0.55 * math.pow(math.cos(k * math.pi), 2));
      final d = math.min((da - wave).abs(), (da + wave).abs()) / slope;
      final mid = (k % 1.0 - 0.5).abs() * 0.155 * f.foreArm;
      final gem = da.abs() + mid;
      final ink = math.max(
        rSmooth(0.0036, 0.0018, d),
        rSmooth(0.0065, 0.0045, gem),
      );
      c = _mix(c, own(PartSlot.top, ColorChannel.trim), ink);
    }
    return _mul(c, l.clamp(0.35, 1.08));
  }

  // ------------------------------------------------ the baggy jeans

  _Rgb legBaggy(_At p) {
    final psi = p.col % 360, kn = f.kneeY;
    final fine = fineDenim;
    final a = psi > 180 ? psi - 360 : psi;
    final rows = p.sheet.rows;
    if (p.row > rows - 2) return _mul(denimDark, 0.45);
    var l = _Ps2Painter.lit(p);
    final trim = own(PartSlot.bottom, ColorChannel.bottomTrim);
    if (p.row >= rows - 3) {
      // The turned-up cuff: the denim's pale inside, its stitched edge.
      final t = p.row - (rows - 3);
      final weave = 0.5 * (_noise(psi * 1.4, p.y * 700) - 0.5);
      l += 0.09 * math.sin(psi * math.pi / 180 * 7 + 5 * _noise(psi * 0.03, 4));
      l += _Ps2Painter.crease((t - 0.2).abs() * 0.06, 0.003, 0.2);
      l += _Ps2Painter.crease((psi - 90).abs() * 0.0016, 0.003, 0.25);
      return _mul(trim, (l + 0.1 * weave).clamp(0.35, 1.1));
    }
    if (p.row > rows - 4) return _mul(denimDark, 0.55);
    final front = rBell(a, 50), back = rBell(psi - 180, 50);
    final up = rSmooth(kn - 0.02, kn + 0.12, p.y);
    var fade =
        0.62 * front * (0.45 + 0.55 * up) +
        0.35 * back * rSmooth(kn + 0.05, kn + 0.3, p.y) +
        0.3 * front * rBell(p.y - kn, 0.06);
    fade -= 0.35 * rBell(psi - 90, 18) + 0.4 * rBell(psi - 270, 32);
    fade += 0.26 * (_fbm(psi * 0.05, p.y * 9) - 0.5);
    fade += (fine ? 0.05 : 0.12) * (_noise(psi * 0.45, p.y * 2.5) - 0.5);
    l -= 0.12 * rBell(psi - 270, 55) * rSmooth(kn + 0.05, kn + 0.3, p.y);
    l += _Ps2Painter.crease((psi - 90).abs() * 0.0021, 0.003, 0.22);
    if (fine) {
      // The cloth rubbed pale beside the seams, the knee's cap.
      final (dl, df) = fineLegSeams(p, g: 0.0021, knee: 0.25);
      l += dl;
      fade += df;
    }
    // So much cloth hangs in long soft folds, slanting a little, that
    // come and go down the leg.
    final hang = _fbm(psi * 0.035 + p.y * 2.2, p.y * 1.7 + 4) - 0.5;
    l += 0.34 * hang * rSmooth(m.crotchTop, m.crotchTop - 0.12, p.y);
    fade += 0.3 * hang;
    // The knee's give, in front and behind.
    for (final (dy, deep) in const [
      (0.05, 0.05),
      (-0.03, 0.08),
      (-0.1, 0.05),
    ]) {
      final wob = 0.022 * math.sin(a * math.pi / 120 + dy * 40);
      l +=
          _Ps2Painter.crease((p.y - kn - dy - wob).abs(), 0.013, deep) *
          (0.5 * front * _noise(a * 0.03 + dy * 90, 2) +
              back * _noise(psi * 0.03 + dy * 70, 6));
    }
    // It bunches on the shoe: folds one over the next above the cuff.
    final deep = rSmooth(0.27 * s, 0.13 * s, p.y);
    final wave = math.sin(
      p.y / s * 2 * math.pi / 0.075 +
          2.2 * _noise(psi * 0.02, p.y * 12) +
          0.8 * math.sin(psi * math.pi / 90),
    );
    l += 0.17 * deep * wave;
    fade += 0.25 * deep * math.max(0.0, wave);
    final join = atCrotch(p.y);
    fade += (crotchFade(p) - fade) * join;
    l += (_Ps2Painter.lit(p) - l) * join;
    final seat = seatLight(p);
    if (fine) return fineDenimAt(p, fade + 0.6 * math.max(0.0, seat), l + seat);
    return denimAt(
      (fade + 0.6 * math.max(0.0, seat)).clamp(-1.0, 1.0),
      l + seat,
      p.x,
      p.y,
    );
  }

  // ------------------------------------------------ canvas low tops

  _Rgb canvasShoe(_At p) {
    final c = p.col, z = p.rowP, hk = f.footLen / 0.264;
    final l = _Ps2Painter.lit(p) + 0.06;
    final canvas = own(PartSlot.shoes, ColorChannel.shoe);
    final rubber = own(PartSlot.shoes, ColorChannel.sole);
    final line = own(PartSlot.shoes, ColorChannel.shoePanel);
    final side = c < 4 ? c : 8 - c; // 0 the sole's middle .. 4 the top
    final h = p.y / hk;
    // The flat rubber sole, a line round it.
    if (side < 1) {
      return _mul(_mix(rubber, (0.45, 0.36, 0.26), 0.55), 0.78);
    }
    if (h < 0.027 && side < 2.6) {
      if ((h - 0.018).abs() < 0.0028) return _mul(line, l.clamp(0.5, 1.05));
      return _mul(rubber, (h < 0.004 ? 0.7 : 0.95) * l.clamp(0.6, 1.05));
    }
    var shine = l;
    // The rubber toe cap and the bumper in front of it.
    final cap = z - 0.47 - 0.035 * (side - 4).abs();
    if (cap > 0) {
      shine += _Ps2Painter.crease(cap * 0.3, 0.004, 0.25);
      return _mul(rubber, shine.clamp(0.5, 1.06));
    }
    shine += 0.08 * (_noise(c * 40, z * 160) - 0.5);
    var col = canvas;
    // The heel's strip and its patch.
    if (z < -0.22) {
      if (h > 0.034 && h < 0.054 && (side > 2.2 || z < -0.29)) col = rubber;
      if (h > 0.0385 && h < 0.0495 && col == rubber) col = line;
    }
    // The opening: the sock's dark, the tongue.
    if (side > 3.15 && z < 0.02) {
      if (z < -0.05) return _mul(canvas, 0.5);
      col = _mix(canvas, (1, 1, 1), 0.12);
    }
    // Its stitched edges, the eyelets, the white laces.
    shine += _Ps2Painter.crease((side - 3.05).abs() * 0.03, 0.002, 0.2);
    shine += _Ps2Painter.crease(
      _seg(z, side, 0.08, 2.05, 0.16, 3.0) * 0.06,
      0.003,
      0.16,
    );
    if (z > 0.03 && z < 0.44 && side > 2.85) {
      final bar = ((z - 0.03) / 0.082) % 1.0;
      if (side > 3.2) {
        // (Each crosses a little aslant; the tongue shows between.)
        final at = (bar + 0.25 * (c - 4)) % 1.0;
        if (at > 0.2 && at < 0.72) {
          col = own(PartSlot.shoes, ColorChannel.lace);
          shine = math.max(l, 0.95) - 0.25 * rBell(at - 0.72, 0.1);
        } else {
          col = _mul(canvas, 0.75);
        }
      } else if (_box(bar, side, 0.46, 3.05, 0.14, 0.05) < 0.03) {
        col = (0.85, 0.86, 0.88);
      }
    }
    return _mul(col, shine.clamp(0.4, 1.12));
  }

  // ------------------------------------------------ shaggy hair

  // Its strands: every lock dark at its edges, thin lights along it.
  double shagStrand(double deg, double down) =>
      0.45 *
          _noise(deg * 0.5 + 3 * _noise(down * 0.7, deg * 0.03), down * 0.35) +
      0.35 * _noise(deg * 1.6, down * 0.3) +
      0.2 * (0.5 + 0.5 * math.cos(deg / 15 * 2 * math.pi));

  _Rgb capShag(_At p) {
    final deg = _Ps2Painter._wrap(p.col);
    if (p.row < 1) return _mul(hairBrown, 0.42);
    final l = _Ps2Painter.lit(p) + 0.04;
    final strand = shagStrand(p.col, p.row);
    // It is cut in layers: a shorter one's ragged ends lie over the long
    // locks, their shade under them.
    var layer = 0.0;
    for (final (at, wide, n) in const [(2.5, 30.0, 3), (4.1, 24.0, 8)]) {
      final u = (p.col + 7.0 * n) / wide;
      final tooth = (u - u.floor() - 0.5).abs() * 2;
      final edge =
          at + 0.75 * tooth * tooth + 0.7 * (_hash(u.floor(), n) - 0.5);
      final d = p.row - edge; // < 0: under it.
      if (d < 0) {
        layer -= 0.42 * rSmooth(-0.75, 0, d);
      } else {
        layer += 0.2 * rSmooth(0.5, 0.08, d) * strand;
      }
    }
    // A soft ring of light round the crown, broken by the strands.
    final shine =
        rBell(p.row - 4.9, 0.75) * (0.1 + 1.0 * strand) +
        0.55 * rBell(p.row - 2.1, 0.6) * strand;
    var c = _mix(_mul(hairBrown, 0.45 + 1.1 * strand), hairLight, 0.75 * shine);
    c = _mul(c, (0.78 + 0.55 * (l - 0.6)) * (1 + layer));
    c = _mul(
      c,
      1 - 0.25 * rBell(p.row - 7.4, 0.5) * rBell(deg.abs() - 180, 60),
    );
    return _mul(c, 1 - 0.22 * rSmooth(1.5, 1, p.row));
  }

  // On the head itself: hair behind the locks, and their shade on the
  // brow and the cheeks.
  _Rgb underShag(_At p, _Rgb c, double l) {
    final deg = _Ps2Painter._wrap(p.col), h = p.rowP;
    final end = m.hair.ends!(deg);
    final shade = rSmooth(end - 0.13, end + 0.01, h);
    c = _mul(c, 1 - 0.24 * shade);
    final line = m.capLine(deg);
    final grow = rSmooth(line - 0.055, line - 0.005, h);
    return _mix(c, _mul(hairBrown, 0.6 + 0.3 * l), grow);
  }

  // ------------------------------------------------ chains, a watch

  _Rgb twoChains(_At p, _Rgb c) {
    if (p.nz <= 0.05 || p.row < (m.covered ? 1.7 : 0.3)) return c;
    final nk = f.neckY;
    for (final (wide, drop, ch) in [
      (0.066, 0.095, ColorChannel.metal),
      (0.082, 0.165, ColorChannel.pendant),
    ]) {
      final w = wide * s, end = nk - drop * s, top = nk - 0.012 * s;
      final t = p.x / w;
      if (t.abs() > 1.04) continue;
      final y = end + (top - end) * math.pow(t.abs(), 2.3);
      final slope = (top - end) / w * 2.3 * math.pow(t.abs(), 1.3);
      final d = (p.y - y) / math.sqrt(1 + slope * slope);
      // (Its shade on the cloth under it.)
      c = _mul(c, 1 - 0.38 * rBell(d + 0.0055, 0.0035));
      final on = rSmooth(0.0046, 0.0028, d.abs());
      if (on <= 0) continue;
      // Its links, one light, one dark.
      final along = p.x.abs() * math.sqrt(1 + slope * slope * 0.5);
      final link = 0.5 + 0.5 * math.cos(along * 2 * math.pi / 0.0115);
      final metal = own(PartSlot.neck, ch);
      c = _mix(c, _mul(metal, 0.5 + 0.65 * link), on);
    }
    return c;
  }

  _Rgb watch(_At p) {
    if (p.row < 1 || p.row > 2) return (0.12, 0.12, 0.14);
    final steel = own(PartSlot.wrists, ColorChannel.wristMetal);
    final l = _Ps2Painter.lit(p) + 0.08, t = p.row - 1;
    var a = (p.col - 90) % 360;
    if (a > 180) a -= 360;
    if (a.abs() < 48) {
      // The case: a bevelled square round a pale dial, two hands.
      final d = _box(a / 48, t * 2 - 1, 0, 0, 0.62, 0.62);
      if (d < 0) {
        final dial = own(PartSlot.wrists, ColorChannel.wrist);
        final hands = math.min(
          _seg(a / 48, t * 2 - 1, 0, 0, 0.02, -0.45),
          _seg(a / 48, t * 2 - 1, 0, 0, 0.34, 0.12),
        );
        if (hands < 0.08) return (0.1, 0.1, 0.12);
        return _mul(dial, 0.95 + 0.25 * (a / 48 - t + 0.5));
      }
      if (d < 0.1) return _mul(steel, 0.5);
      return _mul(steel, (l + 0.15 - 0.3 * t).clamp(0.4, 1.12));
    }
    // The strap's links: a middle row between two.
    final link = (p.col / 15) % 1.0, row = (t * 3) % 1.0;
    var k = l * (0.72 + 0.4 * math.sin(link * math.pi));
    if (row < 0.12 || row > 0.88) k *= 0.6;
    return _mul(steel, k.clamp(0.25, 1.1));
  }

  _Rgb beads(_At p) {
    final bead = own(PartSlot.wrists, ColorChannel.wrist2);
    final u = (p.col / 20) % 1.0 - 0.5, v = (p.row / 3 - 0.5) * 1.1;
    final r = math.sqrt(u * u + v * v) * 2;
    final glint = rBell(
      math.sqrt((u + 0.12) * (u + 0.12) + (v + 0.14) * (v + 0.14)),
      0.11,
    );
    final c = _mul(bead, (1.1 - 0.75 * r * r).clamp(0.25, 1.1));
    return _mix(c, (1, 1, 1), 0.6 * glint);
  }
}
