part of 'ps2_paint.dart';

// How the trousers and shorts of `ps2_trousers.dart` are painted: a
// [LowTrousers] says what cloth a pair is, how it is worn and what is
// sewn on it; one painter reads it on the legs and on the hips.

enum LowCloth {
  /// Denim: faded and worn where it is rubbed.
  denim,

  /// A plain woven cloth: cotton twill, wool.
  twill,

  /// Soft knitted cloth, hanging smooth.
  jersey,

  /// Checked: the ground, and bands of two colours.
  check,

  /// Printed with small shapes.
  print,

  /// Printed as patches of spots and stripes, one hide beside another.
  animal,

  /// Tie-dyed: smoky rays of the second colour.
  marble,

  /// Printed with flowers and leaves.
  floral,

  /// Knitted in bands of zigzags.
  knit,

  /// A leopard's rings all over; a chessboard's squares.
  leopard,
  board,

  /// Satin; ribbed corduroy; blotches of three colours; one of
  /// `ps2_photo_paint.dart`'s prints ([LowTrousers.weave]).
  satin,
  cord,
  camo,
  photo,
}

enum LowWaist {
  button,
  fly,
  elastic,
  drawstring,
  foldover,
  belted,

  /// Sewn on to a bib (`LowBottomCut.bib`): no fly, buttons at the sides.
  bib,
}

/// What is sewn on, cut in or worn through.
enum LowSewn {
  /// Stars laid over it; a bony hand on the thigh; a hide's chaps over it;
  /// one side wrapped across and tied; chains hung at the side.
  starsOver,
  boneHand,
  chaps,
  wrapFront,
  sideChains,

  /// Lace round the hem; laced up the outsides; a number on one thigh; a
  /// slung belt of big eyelets; two studded belts; a pair of wings behind.
  laceHem,
  sideLaces,
  number,
  bigEyelets,
  studBelts,
  wings,

  // Seams.
  panels, // long curved ones down the front
  curve, // one sweeping from the hip round under the knee
  kneeSeam, // a pointed one across the knee
  kneeDarts,
  hemPanels, // slanted pieces let in at the hem's side
  yokeFront, // a pointed yoke in front
  pleats,
  // Pockets.
  cargo, // on the side, with a flap
  cargoStraps, // and one on the thigh, straps hanging from it
  slantCargo, // big slanting ones on the thigh
  tiePocket, // with a gathered top, tied in a bow
  starPocket, // stars on the back ones
  hammer, // a carpenter's loop and tool pocket
  // Worn.
  whiskers, // hard white creases rubbed in
  bleach, // bleached in blotches
  thighs, // the thighs faded white
  rips, // torn open at the knee, threads across it
  smallRips,
  patches, // squares sewn on and fraying
  frayed, // the hem unsewn
  bands, // frayed strips across, studded
  studs, // round the pockets
  // Others.
  stripes, // two down the side
  sides, // the outsides and the pockets in the second colour
  ruche, // the ankle drawn up on a cord
  hemStripe, // striped knit at the hem's side
  wetHem, // soaked and dirty up from the ground
  shinPocket, // a flapped one low on the leg
  eyelets, // a strap of eyelets across the pockets, a ring hanging
  zips, // up the leg from the hem
  kneeZip, // a zip round the knee, the leg coming off
  straps, // long ones down the side, rings and chains on them
  slashes, // cut open across, over and over
  shreds, // worn through in small tears all down
  badges, // round patches, checked and spotted
  frayLines, // raw edges sweeping across the thigh
  blocks, // two slanting blocks of colour at the knee
  hearts, // hearts down the leg
  hoops, // broad stripes round it
  strings, // long cords hanging from the pocket
  band, // an elastic waistband in the second colour
  piped, // two stripes round the hem and under the waistband
  dressStripe, // one broad one down the side
  kneePanels, // a second layer of cloth over the knees
  quilt, // patches of different prints all over
  holes, // huge ones cut out of the front
  // Pieced in the second and third colours (swimming trunks').
  swoop, // a curve sweeping down across the front, its edge piped
  corner, // a slanting corner at the hem
  sideBlock, // the outsides, their edge piped
  bars, // three broad slanting bands
}

/// A pair as it is painted.
class LowTrousers {
  const LowTrousers({
    this.cloth = LowCloth.denim,
    this.waist = LowWaist.button,
    this.sewn = const {},
    this.fade = 1,
    this.folds = 0.6,
    this.stack = 0,
    this.stitch = false,
    this.girth = 0.0016,
    this.crisp = false,
    this.weave = LowTopWeave.plain,
    this.at = 0.05,
    this.clear = false,
  });

  /// Clear plastic over snug shorts in the third colour, its seams in the
  /// second.
  final bool clear;

  /// Which print [LowCloth.photo] is, and how big (metres).
  final LowTopWeave weave;
  final double at;
  final LowCloth cloth;
  final LowWaist waist;
  final Set<LowSewn> sewn;

  /// How faded where it is rubbed; how deep its hanging folds are; how
  /// much it bunches on the shoe.
  final double fade, folds, stack;

  /// Whether its seams are sewn in the second colour.
  final bool stitch;

  /// How many metres a degree round the leg is.
  final double girth;

  /// Whether it is painted as `ps2_denim_paint.dart` does: dark even denim,
  /// every seam sharp.
  final bool crisp;
}

extension _TrouserPaint on _Ps2Painter {
  // (Loose boxers with nothing over them are painted as shorts, from
  // their own colours.)
  _Rgb _of(String ch, String under) =>
      m.wear.at(PartSlot.bottom) != null && (m.wear.skirt == null || onSkirt)
      ? own(PartSlot.bottom, ch)
      : own(PartSlot.underpants, under);
  bool _has(String ch) =>
      m.wear.at(PartSlot.bottom)?.own.containsKey(ch) ?? true;
  _Rgb get _cloth => _of(ColorChannel.bottom, ColorChannel.underpants);
  _Rgb get _second => _of(ColorChannel.bottomTrim, ColorChannel.underpantsTrim);
  _Rgb get _third =>
      _of(ColorChannel.bottomMetal, ColorChannel.underpantsPrint);

  // Metres across the cloth, running on round a side: along the front (or
  // the back) as it is seen, and on over the turn.
  static double _across(_At p) {
    final n = math.atan2(p.nx.abs(), p.nz.abs());
    return p.x.abs() + (p.nx * p.x < 0 ? -1 : 1) * 0.085 * (n - math.sin(n));
  }

  // The cloth itself there.
  _Rgb _woven(LowTrousers w, _At p, double fade, double l) {
    switch (w.cloth) {
      case LowCloth.denim:
        final light = _mix(_cloth, (0.97, 0.985, 1), 0.62);
        final dark = _mul(_cloth, 0.5);
        // (Mottled, as washed denim is.)
        // (Both legs share one picture: near them the hips' two sides are
        // washed alike, or the cloth would not meet on one of them.)
        final join = p.x < 0 ? atCrotch(p.y) : 0.0;
        var wash = _fbm(p.x * 34 + p.z * 27, p.y * 21) - 0.5;
        if (join > 0) {
          wash += (_fbm(-p.x * 34 + p.z * 27, p.y * 21) - 0.5 - wash) * join;
        }
        final k = (fade + 0.45 * wash) * w.fade;
        final grain = _fbm(p.x * 260 + p.z * 200, p.y * 60) - 0.5;
        final c = k >= 0
            ? _mix(_cloth, light, k.clamp(0.0, 1.0))
            : _mix(_cloth, dark, (-k).clamp(0.0, 1.0));
        return _mul(c, l * (1 + 0.17 * grain));
      case LowCloth.twill:
        final grain = _noise(p.x * 330 + p.z * 300, p.y * 330) - 0.5;
        return _mul(
          _mix(_cloth, (1, 1, 1), 0.1 * fade.clamp(0.0, 1.0)),
          l * (1 + 0.05 * grain),
        );
      case LowCloth.jersey:
        return _mul(_cloth, 0.06 + 0.95 * l);
      case LowCloth.check:
        const size = 0.048;
        // (A dark band down the middle, where the two sides mirror.)
        final u = (_across(p) / size + 0.25) % 1.0, v = (p.y / size) % 1.0;
        // Bands of the two colours, warp over weft: where they cross both
        // are there, over the ground half of each.
        double band(double t, double at) => rSmooth(0.17, 0.12, (t - at).abs());
        final w1 = (band(u, 0.25) + band(v, 0.25)) / 2;
        final w2 = (band(u, 0.75) + band(v, 0.75)) / 2;
        var c = _mix(_cloth, _second, w1);
        c = _mix(c, _third, w2);
        return _mul(c, 0.08 + 0.94 * l);
      case LowCloth.print:
        return _mul(_printed(_across(p), p.y), 0.1 + 0.9 * l);
      case LowCloth.floral:
        return _mul(_flowers(_across(p) * 0.6, p.y * 0.6), 0.1 + 0.9 * l);
      case LowCloth.knit:
        final u = _across(p), v = p.y / 0.066;
        final n = v.floor(), t = v - n;
        final zig = ((u / 0.024) % 1.0 - 0.5).abs() * 2;
        final at = t - 0.16 * (zig - 0.5);
        var c = _cloth;
        if ((at - 0.3).abs() < 0.1) c = _second;
        if ((at - 0.52).abs() < 0.05) c = _third;
        if ((at - 0.74).abs() < 0.1) c = n.isEven ? _third : _second;
        // (Its stitches, leaning in to each other.)
        final rib = ((u / 0.0085) % 1.0 - 0.5).abs() * 2;
        final loop = math.sin((p.y / 0.007 + rib * 0.6) * 2 * math.pi);
        return _mul(c, 0.08 + 0.93 * l * (0.95 + 0.07 * loop - 0.05 * rib));
      case LowCloth.animal:
        return _mul(_hides(_across(p), p.y), 0.1 + 0.9 * l);
      case LowCloth.leopard:
        return _mul(_rings(_across(p) * 0.8, p.y * 0.8), 0.1 + 0.9 * l);
      case LowCloth.board:
        const size = 0.034;
        final on =
            ((_across(p) / size + 100.5).floor() + (p.y / size).floor()).isEven;
        return _mul(on ? _cloth : _second, 0.08 + 0.93 * l);
      case LowCloth.marble:
        final u = _across(p);
        final warp = _fbm(u * 14 + 3, p.y * 12);
        final ray = (_fbm(u * 26 + 4 * warp, p.y * 20 - 3 * warp) - 0.5).abs();
        final here = rSmooth(0.42, 0.56, _fbm(u * 11 + 9, p.y * 9 + 2));
        final smoke = here * (0.35 + 0.65 * rSmooth(0.07, 0.0, ray));
        return _mul(_mix(_cloth, _second, smoke), 0.08 + 0.93 * l);
      case LowCloth.satin:
        final u = _across(p);
        final fall = _fbm(u * 30 + 7, p.y * 4.5);
        final shine = rSmooth(0.5, 0.72, fall) * rSmooth(0.5, 0.95, l);
        final c = _mul(_cloth, 0.16 + 0.8 * l + 0.24 * (fall - 0.5));
        return _mix(c, (1, 0.99, 1), 0.2 * shine);
      case LowCloth.cord:
        final rib = math.sin(_across(p) * 2 * math.pi / 0.0078);
        final nap = _fbm(p.x * 30 + p.z * 26, p.y * 12) - 0.5;
        return _mul(_cloth, l * (0.99 + 0.12 * rib + 0.16 * nap));
      case LowCloth.camo:
        final u = _across(p) * 0.9, v = p.y;
        final a = _fbm(u * 15 + 3, v * 24), b = _fbm(u * 17 + 31, v * 27 + 8);
        final c = b > 0.57 ? _third : (a > 0.51 ? _second : _cloth);
        return _mul(c, 0.06 + 0.94 * l);
      case LowCloth.photo:
        final second = _has(ColorChannel.bottomTrim) ? _second : _cloth;
        final third = _has(ColorChannel.bottomMetal) ? _third : second;
        final c = _photoPrint(w.weave, _across(p), -p.y, w.at, [
          _cloth,
          second,
          third,
          _mix(second, third, 0.5),
        ]);
        return _mul(c, 0.08 + 0.93 * l);
    }
  }

  // Its print's or its pieces' colour at a place, if it is pieced there;
  // how far off the nearest seam between them is (metres).
  (_Rgb?, double) _pieced(LowTrousers w, _At p) {
    final has = w.sewn.contains;
    final u = _across(p), front = p.nz > 0;
    final low = _hemY, top = m.crotchTop + 0.2 * s;
    final v = (p.y - low) / (top - low); // 0 the hem, 1 the waist
    if (has(LowSewn.swoop)) {
      final d = u - 0.035 - 0.15 * math.pow(v.clamp(0.0, 1.0), 1.7);
      if (!front) return (u > 0.1 ? _second : null, (u - 0.1).abs());
      if (d.abs() < 0.0065) return (_third, 1);
      return (d > 0 ? _second : null, 1);
    }
    if (has(LowSewn.corner)) {
      final d = p.y - low - 0.95 * (u - (front ? 0.02 : 0.05));
      if (d.abs() < 0.006) return (_third, 1);
      return (d < 0 ? _second : null, 1);
    }
    if (has(LowSewn.sideBlock)) {
      final d = u - 0.118;
      if (d.abs() < 0.0055) return (_third, 1);
      return (d > 0 ? _second : null, 1);
    }
    if (has(LowSewn.bars)) {
      final d = v + 0.9 * (u - 0.08);
      if (d < 0.34) return (_third, (d - 0.34).abs() * 0.3);
      if (d < 0.67) return (_second, (d - 0.5).abs() * 0.3);
      return (null, (d - 0.67).abs() * 0.3);
    }
    if (has(LowSewn.quilt)) {
      const wide = 0.088, high = 0.094;
      final j = (p.y / high).floor();
      final a = u / wide + 0.37 * (j % 2) + (front ? 0 : 7), i = a.floor();
      final n = (_hash(i, j) * 6).floor() + (front ? 0 : 1);
      final inks = [_cloth, _second, _third, _mix(_second, (1, 1, 1), 0.6)];
      final turned = [
        inks[n % 3],
        inks[(n + 1) % 3],
        inks[(n + 2) % 3],
        inks[3],
      ];
      final c = switch (n % 6) {
        0 => turned[0],
        1 => _photoPrint(LowTopWeave.spots, u, p.y, 0.022, turned),
        2 => _photoPrint(LowTopWeave.slant, u, p.y, 0.02, turned),
        3 => _photoPrint(LowTopWeave.flowers, u, p.y, 0.046, turned),
        4 => _photoPrint(LowTopWeave.gingham, u, p.y, 0.016, turned),
        _ => _photoPrint(LowTopWeave.pinstripes, u, p.y, 0.012, turned),
      };
      final e = math.min(
        math.min(a - i, 1 - a + i) * wide,
        math.min(p.y / high - j, 1 - p.y / high + j) * high,
      );
      return (c, e);
    }
    return (null, 1);
  }

  // A leopard's: broken rings of the second colour, the third in them.
  _Rgb _rings(double u, double v) {
    const cell = 0.0195;
    final i0 = (u / cell).floor(), j0 = (v / cell).floor();
    for (var i = i0 - 1; i <= i0 + 1; i++) {
      for (var j = j0 - 1; j <= j0 + 1; j++) {
        final h = _hash(i, j), k = _hash(i + 17, j + 5);
        final dx = u / cell - i - 0.5 - 0.5 * (h - 0.5) - 0.5 * (j % 2);
        final dy = v / cell - j - 0.5 - 0.5 * (k - 0.5);
        final a = math.atan2(dy, dx);
        final r = math.sqrt(dx * dx + dy * dy * 1.3);
        final size = 0.36 + 0.1 * k + 0.05 * math.sin(a * 3 + h * 9);
        if (r > size) continue;
        final gap = math.sin(a * 2 + h * 12) > 0.8 || k < 0.15 && a > 0;
        return r > size - 0.17
            ? (gap ? _cloth : _second)
            : _mix(_cloth, _third, 0.85);
      }
    }
    return _cloth;
  }

  // Slanting patches: zebra stripes, a leopard's rings and spots, each on
  // a ground of its own.
  _Rgb _hides(double u, double v) {
    final along = (v + 0.55 * u + 0.012 * math.sin(u * 60)) / 0.085;
    final n = along.floor();
    const ink = (0.07, 0.06, 0.07);
    final ground = [_cloth, _second, (0.95, 0.94, 0.9), _third][n % 4];
    if (n % 2 == 0) {
      final w = (u - 0.4 * v) * 230 + 5 * _noise(u * 45, v * 45 + n);
      return math.sin(w) > 0.1 + 0.5 * (_noise(u * 80, v * 40) - 0.5)
          ? ink
          : ground;
    }
    // Rings: broken, a darker middle.
    const cell = 0.0145;
    final x = u / cell, y = v / cell + 0.5 * ((u / cell).floor() % 2);
    final i = x.floor(), j = y.floor();
    final dx = x - i - 0.5 - 0.25 * (_hash(i, j) - 0.5);
    final dy = y - j - 0.5 - 0.25 * (_hash(j, i + 9) - 0.5);
    final d = math.sqrt(dx * dx + dy * dy);
    final gap = math.sin(math.atan2(dy, dx) * 2 + 7 * _hash(i + 3, j)) > 0.72;
    if (d > 0.26 && d < 0.43 && !gap) return ink;
    if (d <= 0.26) return _mul(ground, 0.68);
    return ground;
  }

  // Small bright shapes scattered on the ground, each its own way up:
  // striped and dotted triangles, squiggles, curls, bars (our own).
  _Rgb _printed(double u, double v, {_Rgb? on, List<_Rgb>? colours}) {
    const cell = 0.047;
    final inks =
        colours ??
        [
          _second,
          _third,
          _mix(_third, (1, 0.85, 0.15), 0.75),
          (0.96, 0.96, 0.96),
        ];
    var c = on ?? _cloth;
    final cx = (u / cell).floor(), cy = (v / cell).floor();
    for (var i = cx - 1; i <= cx + 1; i++) {
      for (var j = cy - 1; j <= cy + 1; j++) {
        final h1 = _hash(i, j), h2 = _hash(i + 31, j + 7);
        final h3 = _hash(i + 5, j + 53);
        final x0 = (i + 0.5 + 0.22 * (h1 - 0.5)) * cell;
        final y0 = (j + 0.5 + 0.22 * (h2 - 0.5)) * cell;
        final a = h3 * 2 * math.pi;
        final dx = (u - x0) / cell * 2.1, dy = (v - y0) / cell * 2.1;
        final x = dx * math.cos(a) + dy * math.sin(a);
        final y = dy * math.cos(a) - dx * math.sin(a);
        final ink = inks[(h2 * 3.99).floor()];
        final other = inks[((h2 * 3.99).floor() + 1 + (h1 * 2.99).floor()) % 4];
        switch ((h1 * 5).floor()) {
          case 0 || 1:
            final d = _poly(const [-0.85, -0.6, 0.85, -0.6, 0, 0.85], x, y);
            if (d < 0) {
              final on = h3 < 0.5
                  ? math.sin((x + y) * 13) > 0
                  : math.sin(x * 15) * math.sin(y * 15) > 0;
              c = d > -0.12 ? ink : (on ? other : ink);
            }
          case 2:
            // A squiggle.
            final tri = ((x * 2.2) % 1.0 - 0.5).abs() * 0.8 - 0.2;
            if (x.abs() < 0.9 && (y - tri).abs() < 0.15) c = ink;
          case 3:
            // A curl.
            final r = math.sqrt(x * x + y * y);
            final turn = math.atan2(y, x) / (2 * math.pi);
            if (r < 0.8 && ((r / 0.36 - turn) % 1.0 - 0.5).abs() < 0.23) {
              c = ink;
            }
          default:
            if (_seg(x, y, -0.45, 0, 0.45, 0) < 0.13) c = ink;
        }
      }
    }
    return c;
  }

  // A sewn line [d] metres off: the cloth drawn in, two rows of stitches
  // beside it. Returns how much of the stitch's colour shows.
  // (Finer denim: a thinner row, in thread.)
  (double, double) _sew(LowTrousers w, double d, [double deep = 0.22]) => (
    _Ps2Painter.crease(d, 0.003, deep),
    fineOf(w)
        ? rBell(d - 0.0058, 0.0017) * (w.stitch ? 0.8 : 0.55)
        : rBell(d - 0.0055, 0.0022) *
              (w.stitch ? 0.75 : (w.cloth == LowCloth.denim ? 0.3 : 0.0)),
  );

  // A tear round (0, 0), [hw] by [hh]: how far inside it a place is (> 0
  // inside), its edge ragged.
  static double _tear(double x, double y, double hw, double hh, int seed) {
    final n = 0.3 * (_noise(x * 190 + seed * 9, y * 120) - 0.5);
    return 1 +
        n -
        math.pow((x / hw).abs(), 2.4) -
        math.pow((y / hh).abs(), 2.4);
  }

  // What shows in a tear: the leg in its shade, white threads across.
  _Rgb _torn(_At p, double x, double y, double inside, double l, bool open) {
    final sag = y + 0.006 * math.cos(x * 40);
    final n = (sag / 0.0062).floor();
    final t = (sag / 0.0062 - n - 0.5).abs();
    final there = _hash(n, 5) > (open ? 0.45 : 0.1);
    if (inside < 0.16) return _mul(const (0.94, 0.95, 0.97), l);
    if (there && t < 0.27) return _mul(const (0.9, 0.92, 0.95), l * 0.98);
    return skinLit(
      l - 0.12 - 0.2 * rSmooth(0.5, 0.16, inside) * (y > 0 ? 1 : 0),
    );
  }

  _Rgb trouserLeg(LowTrousers w, _At p) {
    if (w.crisp) return denimLeg(w, p);
    final psi = p.col % 360, kn = f.kneeY;
    final a = psi > 180 ? psi - 360 : psi;
    final hem = m.marks['legHem']! + 0.0, cuff = m.marks['legCuff'];
    final has = w.sewn.contains;
    final fine = fineOf(w);
    // How far down the leg: 1 the crotch, 0 the knee, -1 the ground.
    final top = m.crotchTop;
    final t = p.y >= kn ? (p.y - kn) / (top - kn) : (p.y - kn) / kn;
    final g = w.girth;
    // Metres round from a column of degrees.
    double off(double deg) => (a - deg) * g;
    if (p.row > hem) {
      if (p.row < hem + 1) return _mul(_cloth, 0.32);
      return _shin(p, rSmooth(hem + 1.6, hem + 1, p.row));
    }
    if (w.clear) return _clearLeg(p);
    if (cuff != null && !_gathered && p.row > cuff - 1 && p.row < cuff) {
      return _mul(_cloth, 0.5);
    }
    var l = _Ps2Painter.lit(p);
    final front = rBell(a, 50), back = rBell(psi - 180, 50);
    final up = rSmooth(kn - 0.02, kn + 0.12, p.y);
    if (cuff != null && p.row >= cuff) {
      final k = p.row - cuff;
      if (_gathered) {
        // Drawn in on elastic: close upright folds.
        l +=
            0.2 * math.sin(psi * math.pi / 180 * 26 + 3 * _noise(psi * 0.1, 3));
        l -= 0.2 * rSmooth(0.35, 0, k);
        if (has(LowSewn.hemStripe) && (a - 90).abs() < 48) {
          final v = k * 3.0;
          final white = v % 1.0 > 0.36 && v % 1.0 < 0.64;
          return _mul(white ? (0.95, 0.95, 0.96) : _second, l.clamp(0.4, 1.05));
        }
        return _woven(w, p, 0.2, l.clamp(0.35, 1.1));
      }
      // Turned up: the cloth's pale inside, its stitched edge.
      final weave = 0.5 * (_noise(psi * 1.4, p.y * 700) - 0.5);
      l += 0.05 * math.sin(psi * math.pi / 180 * 5 + 5 * _noise(psi * 0.03, 4));
      l += _Ps2Painter.crease((k - 0.16).abs() * 0.07, 0.003, 0.18);
      l += _Ps2Painter.crease(off(90).abs(), 0.003, 0.25);
      return _mul(_second, (l + 0.12 * weave).clamp(0.35, 1.1));
    }

    // Faded where it is rubbed.
    var fade =
        0.6 * front * (0.45 + 0.55 * up) +
        0.35 * back * rSmooth(kn + 0.05, kn + 0.3, p.y) +
        0.28 * front * rBell(p.y - kn, 0.06);
    fade -= 0.35 * rBell(psi - 90, 18) + 0.4 * rBell(psi - 270, 32);
    fade += 0.24 * (_fbm(psi * 0.05, p.y * 9) - 0.5);
    // (Brushed streaks: fewer on the finer denim, which has its yarns.)
    fade += (fine ? 0.09 : 0.24) * (_noise(psi * 0.45, p.y * 2.5) - 0.5);
    l -= 0.12 * rBell(psi - 270, 55) * rSmooth(kn + 0.05, kn + 0.3, p.y);
    // Long soft folds hanging down it.
    final hang = _fbm(psi * 0.035 + p.y * 2.2, p.y * 1.7 + 4) - 0.5;
    l += 0.6 * w.folds * hang * rSmooth(top, top - 0.12, p.y);
    fade += 0.3 * w.folds * hang;
    // The knee's give.
    for (final (dy, deep) in const [
      (0.045, 0.07),
      (-0.02, 0.1),
      (-0.075, 0.07),
    ]) {
      final wob = 0.018 * math.sin(a * math.pi / 120 + dy * 40);
      l +=
          _Ps2Painter.crease((p.y - kn - dy - wob).abs(), 0.011, deep) *
          (0.45 * front * _noise(a * 0.03 + dy * 90, 2) +
              back * (0.4 + 0.6 * _noise(psi * 0.03 + dy * 70, 6)));
    }
    if (w.stack > 0) {
      final deep = w.stack * rSmooth(0.27 * s, 0.1 * s, p.y);
      // Broken folds slanting round it, each fading out as the next begins.
      for (final (n, (y, slope, at)) in const [
        (0.215, 0.10, 30.0),
        (0.175, -0.12, -40.0),
        (0.15, 0.08, 120.0),
        (0.125, -0.07, 20.0),
        (0.1, 0.1, -120.0),
        (0.085, 0.06, -20.0),
        (0.06, -0.08, 80.0),
        (0.19, 0.09, 190.0),
        (0.055, 0.07, 180.0),
      ].indexed) {
        final da = _Ps2Painter._wrap(a - at);
        final d =
            p.y / s -
            y -
            slope * da * g -
            0.008 * (_noise(da * 0.05, n * 5) - 0.5);
        final here = rBell(da, 62) * deep;
        l += here * (0.17 * rBell(d - 0.009, 0.009) - 0.24 * rBell(d, 0.008));
        fade += 0.3 * here * rBell(d - 0.01, 0.007);
      }
    }
    if (_gathered) {
      // It blouses over its band.
      l -= 0.2 * rSmooth(0.05, 0, (p.y - _hemY) / s - 0.05);
      final fan = rSmooth(0.2 * s, 0.06 * s, p.y - _hemY);
      l +=
          0.1 *
          fan *
          math.sin(psi * math.pi / 180 * 13 + 4 * _noise(psi * 0.05, 1));
    }

    // What is sewn on it.
    var thread = 0.0;
    void sew(double d, [double deep = 0.22]) {
      final (dark, on) = _sew(w, d.abs(), deep);
      l += dark;
      thread = math.max(thread, on);
    }

    _Rgb? over; // another colour of cloth there
    _Rgb? solid; // metal, cord: painted as it is
    if (has(LowSewn.sides)) {
      final d = off(90).abs() - 0.05;
      if (d < 0) over = _second;
      sew(d);
    } else if (!_TrouserPaint._thin(w.cloth)) {
      sew(off(90), w.cloth == LowCloth.jersey ? 0.08 : 0.22);
      // (No bright rows all the way down the outside, unless the pair's
      // own stitching is one of its colours.)
      if (fine && !w.stitch) thread *= 0.3;
    }
    if (fine) {
      // The cloth rubbed pale beside the seams, the knee's cap and folds.
      final (dl, df) = fineLegSeams(
        p,
        g: g,
        beside: has(LowSewn.sides) ? -1 : 0.0125,
        knee: 0.3 + 0.5 * (1 - w.folds).clamp(0.0, 1.0),
      );
      l += dl;
      fade += df;
    }
    final (piece, seam) = _pieced(w, p);
    if (piece != null) over = piece;
    if (seam < 0.02) l += _Ps2Painter.crease(seam, 0.0028, 0.2);
    if (has(LowSewn.dressStripe) && off(90).abs() < 0.0135) over = _second;
    if (has(LowSewn.kneePanels) && a.abs() < 82) {
      final d = math.max(
        off(0).abs() - 70 * g,
        (p.y - kn - 0.02).abs() - 0.17 * s,
      );
      if (d < 0) {
        l += 0.04;
        fade += 0.25;
        sew(d + 0.004, 0.2);
        sew(d + 0.014, 0.05);
      } else {
        l -= 0.2 * rBell(d, 0.005);
      }
    }
    if (has(LowSewn.stripes)) {
      final d = -off(90);
      if (d.abs() < 0.0055 || (d - 0.018).abs() < 0.0055) over = _second;
    }
    if (has(LowSewn.panels)) {
      sew(off(rTab(const [-1, 30, 0, 26, 0.35, 12, 0.7, 26, 1, 52], t)));
      sew(off(rTab(const [-1, 62, 0, 60, 0.45, 56, 0.75, 38, 1, 20], t)));
      sew(off(rTab(const [-1, -42, 0, -44, 0.4, -40, 1, -34], t)), 0.12);
    }
    if (has(LowSewn.curve)) {
      // From the hip in over the thigh, round behind under the knee.
      sew(off(rTab(const [-1, 8, -0.5, 20, 0, 52, 0.4, 66, 1, 60], t)));
      if (a > 10) {
        sew(p.y - kn - 0.02 - 0.03 * math.sin((a - 30) * math.pi / 120));
      }
    }
    if (has(LowSewn.kneeSeam) && a.abs() < 88) {
      sew(p.y - kn - 0.035 + 0.05 * (1 - a.abs() / 70));
    }
    if (has(LowSewn.kneeDarts)) {
      for (final (x, y) in const [(66.0, 0.05), (72.0, 0.005), (-52.0, 0.02)]) {
        final d = _seg(
          off(x),
          p.y - kn,
          0,
          y,
          x > 0 ? -0.055 : 0.04,
          y - 0.018,
        );
        if (d < 0.02) sew(d, 0.18);
      }
    }
    if (has(LowSewn.hemPanels)) {
      // Slanting pieces at the outside of the hem.
      final d = off(90).abs(), y = p.y / s;
      final wide = 0.075 * rSmooth(0.36, 0.1, y);
      if (y < 0.33) {
        if (d < wide) {
          fade -= 0.3;
          for (final at in const [0.12, 0.22, 0.31]) {
            sew(y - at - 0.5 * d, 0.2);
          }
        }
        sew(d - wide);
      }
    }
    if (has(LowSewn.pleats)) {
      // Two pleats opening into the crease down the front.
      l += _Ps2Painter.crease(off(4).abs(), 0.005, 0.16);
      l +=
          _Ps2Painter.crease(off(34).abs(), 0.008, 0.14) *
          rSmooth(0.45, 0.85, t);
    }
    // A pocket [x], [y] metres off its middle: its cloth, its flap over
    // it, its shade under it.
    void pocket(double x, double y, double hw, double hh, {double flap = 0.3}) {
      final d = _box(x, y, 0, 0, hw - 0.004, hh - 0.004) - 0.004;
      if (d > 0) {
        l -= 0.26 * rBell(math.max(d, 0), 0.007) * (y < 0 ? 1 : 0.5);
        return;
      }
      final lip = hh - flap * 2 * hh + 0.008 * (x / hw).abs() - 0.004;
      if (flap > 0 && y > lip) {
        l += 0.07;
        sew(math.min(-d, y - lip) - 0.004, 0.12);
      } else {
        if (flap > 0) l -= 0.3 * rSmooth(0.018, 0, lip - y);
        fade += 0.1;
        sew(-d - 0.004, 0.14);
        // (Its box pleat.)
        if (flap > 0) l += _Ps2Painter.crease(x.abs(), 0.004, 0.14);
      }
      if (flap > 0 && math.sqrt(x * x + math.pow(y - lip - 0.012, 2)) < 0.006) {
        solid = _mul(_third, 0.9);
      }
    }

    final midThigh = kn + 0.42 * (top - kn);
    if (has(LowSewn.cargo)) {
      pocket(off(66), p.y - midThigh + 0.04, 0.066, 0.082);
    }
    if (has(LowSewn.cargoStraps)) {
      pocket(off(66), p.y - midThigh - 0.05, 0.05, 0.062);
      pocket(off(84), p.y - 0.27 * s, 0.042, 0.055);
      // Its strap: studded, hanging.
      final x = off(46), y = p.y - midThigh + 0.045;
      if (x.abs() < 0.011 && y.abs() < 0.075) {
        l += 0.05;
        if (x.abs() > 0.009) l -= 0.25;
        final v = ((y / 0.024) % 1.0 - 0.5) * 0.024;
        final r = math.sqrt(x * x + v * v);
        if (r < 0.0058) {
          solid = r < 0.0028 ? (0.12, 0.11, 0.1) : _mul(_third, 0.95);
        }
      }
    }
    if (has(LowSewn.slantCargo)) {
      final x = off(62), y = p.y - midThigh - 0.01;
      pocket(
        x * 0.94 + y * 0.34,
        y * 0.94 - x * 0.34,
        0.062,
        0.095,
        flap: 0.22,
      );
    }
    if (has(LowSewn.tiePocket)) {
      final x = off(72), y = p.y - midThigh + 0.02;
      final d = _box(x, y, 0, 0, 0.056, 0.078);
      if (d < 0) {
        final ruffle = rSmooth(0.045, 0.06, y);
        l += 0.13 * ruffle * math.sin(x * 420);
        l += _Ps2Painter.crease((y - 0.05).abs(), 0.004, 0.25);
        sew(-d - 0.003, 0.18);
      } else {
        l -= 0.2 * rBell(d, 0.006);
      }
      // The bow: two loops and two ends.
      var bow = double.infinity;
      for (final sx in const [1.0, -1.0]) {
        final ex = (x - sx * 0.013) / 0.012, ey = (y - 0.043) / 0.008;
        bow = math.min(bow, ((math.sqrt(ex * ex + ey * ey) - 1) * 0.009).abs());
        bow = math.min(bow, _seg(x, y, 0, 0.05, sx * 0.01, -0.01));
      }
      if (bow < 0.003) solid = _mul(_cloth, 1.35 * l);
    }
    if (has(LowSewn.hammer)) {
      final x = off(86);
      pocket(x, p.y - midThigh + 0.01, 0.04, 0.085, flap: 0);
      final d = (x - 0.002).abs();
      if (d < 0.006 && (p.y - midThigh - 0.1).abs() < 0.03) l -= 0.22;
    }
    if (has(LowSewn.ruche)) {
      // Drawn up on a cord in front of the ankle: gathers either side of
      // it, the cord's ends hanging.
      final x = off(18), y = (p.y - _hemY) / s;
      final on = rBell(x, 0.045) * rSmooth(0.27, 0.2, y);
      l += 0.17 * on * math.sin(y * 2 * math.pi / 0.021 + 60 * x.abs());
      if (y < 0.25) sew(x, 0.3 * rSmooth(0.27, 0.23, y));
      final ends = math.min(
        _seg(x, y, 0.004, 0.09, 0.02, 0.0),
        _seg(x, y, -0.004, 0.09, -0.014, 0.015),
      );
      if (ends < 0.0026) solid = _mul(_cloth, 1.4 * l);
    }

    // Zips and straps.
    void zip(double d, double at) {
      if (d.abs() > 0.0075) return;
      final teeth = (at / 0.0052) % 1.0 < 0.5;
      solid = d.abs() < 0.0036
          ? _mul(_third, (teeth ? 1.0 : 0.55) * l)
          : _mul(_cloth, 0.45 * l + 0.1);
    }

    void ringAt(double x, double y, double r) {
      final d = (math.sqrt(x * x + y * y) - r).abs();
      if (d < 0.0024) solid = _mul(_third, 1.15 - 90 * d + 12 * y);
    }

    // A chain hung between two places [long] below them at its middle.
    void chain(double x, double y, double x0, double x1, double long) {
      final t = (x - x0) / (x1 - x0);
      if (t < 0 || t > 1) return;
      final d = (y + long * 4 * t * (1 - t)).abs();
      if (d < 0.0036) {
        final link = math.sin((x + y) * 2 * math.pi / 0.0105);
        solid = _mul(_third, 0.72 + 0.4 * link);
      } else if (d < 0.0075) {
        l -= 0.12;
      }
    }

    if (has(LowSewn.shinPocket)) {
      pocket(off(66), p.y - 0.28 * s, 0.046, 0.062);
    }
    if (has(LowSewn.zips)) {
      final y = p.y / s;
      if (y < 0.36) {
        zip(off(62 - 26 * rSmooth(0.36, 0.02, y)), y);
        if ((y - 0.352).abs() < 0.008) ringAt(off(62), (y - 0.35) * s, 0.005);
      }
    }
    if (has(LowSewn.kneeZip)) {
      zip(p.y - kn + 0.02, a * g);
      sew((p.y - kn + 0.02).abs() - 0.012, 0.16);
    }
    if (has(LowSewn.straps)) {
      for (final (deg, from, to) in const [
        (74.0, 0.93, 0.1),
        (28.0, -0.4, -0.95),
      ]) {
        final d = off(deg);
        if (t > from || t < to) continue;
        if (d.abs() < 0.0125) {
          l += 0.09 - (d.abs() > 0.0105 ? 0.32 : 0.0);
          final v = ((p.y / 0.03) % 1.0 - 0.5) * 0.03;
          final r = math.sqrt(d * d + v * v);
          if (r < 0.0062) {
            solid = r < 0.0028 ? (0.06, 0.06, 0.07) : _mul(_third, 1.05 * l);
          }
        } else if (d.abs() < 0.018) {
          l -= 0.16;
        }
        ringAt(d, p.y - kn - to * (to > 0 ? top - kn : kn) - 0.012, 0.0125);
      }
      chain(off(0), p.y - kn - 0.24 * (top - kn), 40 * g, 118 * g, 0.05);
      chain(off(0), p.y - kn - 0.3 * (top - kn), 46 * g, 112 * g, 0.028);
    }
    if (has(LowSewn.strings)) {
      final x = off(72), y = p.y - midThigh;
      if (y < 0.03 && p.y > 0.1 * s) {
        final sway = 0.006 * math.sin(p.y * 21);
        final d = math.min(
          (x - 0.007 - sway).abs(),
          (x + 0.008 - sway * 0.4).abs(),
        );
        if (d < 0.0027) {
          solid = _mul(_cloth, 1.25 * l + 0.05);
        } else if (d < 0.006) {
          l -= 0.14;
        }
      }
    }
    if (has(LowSewn.blocks)) {
      final d = p.y - kn + 0.02 + off(40) * 0.42;
      if (a > -62 && a < 118) {
        if (d < 0.02 && d > -0.032) over = _second;
        if (d <= -0.032 && d > -0.135) over = _third;
        sew(
          math.min(
            (d - 0.02).abs(),
            math.min((d + 0.032).abs(), (d + 0.135).abs()),
          ),
          0.12,
        );
      }
      sew(off(-62), 0.1);
    }
    if (has(LowSewn.hoops)) {
      final v = (p.y / 0.052) % 3.0;
      if (v < 1) over = _second;
      if (v >= 1 && v < 2) over = (0.95, 0.95, 0.96);
    }
    if (has(LowSewn.piped) && _MorePaint._piped(p.y - _legHemY)) over = _second;
    if (has(LowSewn.hearts)) {
      final n = (p.y / 0.085).floor();
      final size = 0.021 + 0.007 * _hash(n, 4);
      final x = off(0) / size, y = (p.y - (n + 0.5) * 0.085) / size;
      final q = x * x + math.pow(y * 1.05 - 0.75 * math.sqrt(x.abs()), 2);
      if (q < 1 && (n + 1) * 0.085 < top - 0.01) {
        over = _second;
      } else {
        // (Dots round them.)
        final i = (a / 26).floor(), j = (p.y / 0.045).floor();
        final dx = (a - (i + 0.2 + 0.6 * _hash(i, j)) * 26) * g;
        final dy = p.y - (j + 0.2 + 0.6 * _hash(j, i)) * 0.045;
        if (a.abs() > 24 && dx * dx + dy * dy < 0.0000075) over = _third;
      }
    }
    if (has(LowSewn.badges)) {
      for (final (n, (deg, y, r)) in const [
        (24.0, 0.8, 0.026),
        (-22.0, 0.55, 0.02),
        (12.0, -0.12, 0.022),
        (-14.0, -0.5, 0.017),
      ].indexed) {
        final x = off(deg), dy = p.y - kn - y * (y > 0 ? top - kn : kn);
        final d = math.sqrt(x * x + dy * dy) - r;
        if (d < 0) {
          final on = n.isEven
              ? ((x / 0.009).floor() + (dy / 0.009).floor()) % 2 == 0
              : math.sin(x * 700) * math.sin(dy * 700) > 0.25;
          over = d > -0.003 ? _third : (on ? _second : (0.94, 0.94, 0.95));
        } else {
          l -= 0.2 * rBell(d, 0.004);
        }
      }
    }
    if (has(LowSewn.frayLines)) {
      for (final (y, slope) in const [(0.62, 0.95), (0.3, 0.8)]) {
        final x = off(20);
        final d = p.y - kn - y * (top - kn) - slope * x;
        if (a.abs() < 100 && d.abs() < 0.03) {
          final tuft = 0.006 + 0.011 * _noise(x * 330, y * 9);
          if (d < 0 && d > -tuft) {
            solid = _mul(_mix(_cloth, (1, 1, 1), 0.6 * _noise(x * 520, 4)), l);
          } else if (d >= 0 && d < 0.007) {
            fade -= 0.7;
          } else if (d < 0) {
            l -= 0.14 * rSmooth(-0.026, -tuft, d);
          }
        }
      }
      for (final deg in const [-30.0, 48.0]) {
        if (t < 0.1) sew(off(deg + 14 * t));
      }
    }

    // What wear did to it.
    if (has(LowSewn.wetHem)) {
      final line =
          0.125 + 0.05 * _fbm(a * 0.03, 2) + 0.02 * _noise(a * 0.14, 6);
      final wet = rSmooth(0.004, -0.003, p.y / s - line);
      fade -= 1.3 * wet;
      l -= 0.13 * wet;
    }
    if (has(LowSewn.slashes) || has(LowSewn.shreds)) {
      final many = has(LowSewn.shreds);
      final step = many ? 0.026 : 0.031;
      final n = (p.y / step).floor();
      final h = _hash(n, 17), h2 = _hash(n, 41);
      final y = p.y - (n + 0.5) * step;
      final part = many
          ? true
          : (t > 0.12 && t < 0.86) || (t < -0.25 && t > -0.72);
      final x = off((h - 0.5) * (many ? 70 : 26));
      final hw = many ? 0.018 + 0.036 * h2 : 0.035 + 0.026 * h2;
      final hh = many ? 0.0035 + 0.0065 * h : 0.0125;
      if (part && (!many || h2 > 0.2)) {
        final e = many
            ? _TrouserPaint._tear(x, y, hw, hh, n)
            : (1 -
                      math.pow(x / hw, 2) -
                      math.pow((y - 0.12 * x * (h - 0.5)) / hh, 2))
                  .toDouble();
        if (e > 0) {
          if (!many) {
            return skinLit(
              l - 0.02 - 0.24 * rSmooth(0.4, 0, e) * (y > 0 ? 1.0 : 0.3),
            );
          }
          if (e < 0.25 || _hash((y / 0.0035).floor(), n) > 0.72) {
            return _mul(_mix(_cloth, (1, 1, 1), 0.22), l);
          }
          return skinLit(l - 0.16);
        }
        if (many) {
          l += 0.1 * rSmooth(-1.2, 0, e) * (_noise(x * 700, y * 500) - 0.4);
        }
      }
    }
    if (has(LowSewn.bleach)) {
      final b = _fbm(p.x * 13 + p.z * 11, p.y * 12 + 3);
      final spot = _fbm(p.x * 50 + p.z * 40, p.y * 45);
      fade += 1.25 * rSmooth(0.4, 0.56, b + 0.25 * (spot - 0.5)) - 0.25;
    }
    if (has(LowSewn.thighs)) {
      fade +=
          0.75 *
          rBell(a - 6, 42) *
          rSmooth(-0.15, 0.25, t) *
          rSmooth(1.05, 0.72, t);
    }
    if (has(LowSewn.whiskers)) {
      // Pale rays from the crotch across the thigh and behind the knee's
      // front, dark between them.
      final x = off(0);
      for (final (n, (y, slope, long)) in const [
        (0.9, 0.42, 1.0),
        (0.8, 0.3, 0.85),
        (0.71, 0.16, 1.0),
        (0.62, 0.05, 0.6),
        (0.15, 0.16, 0.7),
        (0.07, -0.03, 1.0),
        (-0.03, -0.14, 0.8),
      ].indexed) {
        final at = kn + y * (y > 0 ? top - kn : kn);
        // (Straight rays, thin at their ends, each worn unevenly.)
        final wob = 0.006 * (_noise(x * 45, n * 7.3) - 0.5);
        final d = p.y - at - slope * (x + 0.03) - wob;
        final here =
            rBell(x + 0.012 * (n % 3 - 1), 0.062 * long) *
            (0.35 + 0.65 * _noise(x * 90 + n * 11, 3));
        fade += 0.6 * rBell(d, 0.0036) * here;
        fade -= 0.22 * rBell(d - 0.011, 0.013) * here;
      }
    }
    for (final (on, deg, y, hw, hh, open) in [
      (LowSewn.holes, 4.0, 0.6, 0.086, 0.088, true),
      (LowSewn.holes, 6.0, -0.02, 0.076, 0.06, true),
      (LowSewn.rips, 0.0, 0.03, 0.062, 0.03, true),
      (LowSewn.rips, 22.0, 0.42, 0.036, 0.016, false),
      (LowSewn.smallRips, 10.0, 0.7, 0.024, 0.013, false),
      (LowSewn.smallRips, -14.0, 0.02, 0.028, 0.011, false),
    ]) {
      if (!has(on)) continue;
      final x = off(deg), dy = p.y - kn - y * (top - kn);
      final tear = _TrouserPaint._tear(x, dy, hw, hh, deg.round());
      if (tear > 0) {
        final c = _torn(p, x, dy, tear, l, open);
        return c;
      }
      fade += 0.5 * rSmooth(-0.9, 0, tear);
    }
    if (has(LowSewn.patches)) {
      for (final (deg, y, hw, hh) in const [
        (6.0, 0.62, 0.05, 0.05),
        (-6.0, 0.02, 0.042, 0.036),
      ]) {
        final x = off(deg), dy = p.y - kn - y * (top - kn);
        final d = _box(x, dy, 0, 0, hw, hh) + 0.004 * _noise(x * 300, dy * 300);
        if (d < 0) {
          // Rows of threads frayed across it.
          final v = (dy / 0.021) % 1.0;
          final n = _noise(x * 420, (dy / 0.021).floorToDouble() * 7);
          fade += v < 0.55 ? 0.9 * (0.4 + 0.6 * n) : -0.35;
          l += v < 0.55 ? 0.1 * (n - 0.4) : -0.06;
          if (d > -0.004) fade += 0.5;
        } else {
          l -= 0.18 * rBell(d, 0.004);
        }
      }
    }
    if (has(LowSewn.bands)) {
      for (final y in const [0.13, 0.3]) {
        final d = (p.y - kn - y * (top - kn)) - 0.002 * math.sin(a * 0.4);
        if (d.abs() < 0.02) {
          fade -= 0.2;
          final x = (off(0) / 0.021 % 1.0 - 0.5) * 0.021;
          final r = math.sqrt(x * x + math.pow(d.abs() - 0.009, 2));
          if (r < 0.0042) solid = _mul(_third, 1.05 - 60 * r);
        } else if (d.abs() < 0.027) {
          fade += 0.9 * _noise(a * 1.3, d * 300);
        }
      }
    }
    // The hem.
    if (!_gathered && cuff == null && p.row > hem - 1) {
      final edge = (hem - p.row) * _lastRow;
      if (has(LowSewn.laceHem) && edge < 0.03) {
        final u = a * w.girth, wave = (u / 0.017) % 1.0 - 0.5;
        if (edge < 0.007 * (1 - 4 * wave * wave)) return skinLit(l - 0.12);
        final dx = wave * 0.017, dy = edge - 0.017;
        final r = math.sqrt(dx * dx + dy * dy);
        final hole = (r - 0.0045).abs() < 0.0013 || (edge - .025).abs() < .001;
        return _mul(_second, (l + 0.05) * (hole ? 0.6 : 1));
      }
      if (has(LowSewn.frayed)) {
        final long = 0.02 + 0.022 * _noise(a * 0.9, 4);
        if (edge < long && _noise(a * 2.6, 9) > 0.35) {
          return _mul((
            0.93,
            0.95,
            0.98,
          ), l * (0.75 + 0.35 * _noise(a * 3.1, 2)));
        }
        fade += 0.5 * rSmooth(0.05, 0.02, edge);
      } else if (fine) {
        // Turned up and sewn, twisted in ridges, its edge worn.
        final (dl, df, sewn) = fineHem(p, edge);
        l += dl;
        fade += df;
        thread = math.max(thread, (w.stitch ? 0.8 : 0.85) * sewn);
      } else if (!_TrouserPaint._thin(w.cloth)) {
        sew(edge - 0.014, 0.14);
        fade += 0.35 * rSmooth(0.007, 0, edge);
      }
    }

    // By the same rule as the hips where the two meet.
    final join = atCrotch(p.y);
    fade += (crotchFade(p) - fade) * join;
    l += (_Ps2Painter.lit(p) - l) * join;
    final seat = seatLight(p);
    l = (l + seat).clamp(0.28, 1.14);
    solid ??= _punkLeg(w, p, a, t, l);
    if (solid != null) return solid!;
    fade += 0.6 * math.max(0.0, seat);
    if (fine) {
      return fineWoven(
        w,
        p,
        fade,
        l,
        base: over,
        thread: thread * (1 - join),
        whiskers: !has(LowSewn.whiskers),
      );
    }
    var c = over != null ? _mul(over, l) : _woven(w, p, fade, l);
    if (thread > 0) {
      final ink = w.stitch ? _second : _mix(_cloth, (1, 0.93, 0.78), 0.6);
      c = _mix(c, _mul(ink, l), thread * (1 - join));
    }
    return c;
  }

  // The bare leg below the hem; its shade [dark] under the cloth.
  _Rgb _shin(_At p, double dark) {
    var l = _Ps2Painter.lit(p) + _legForm(p);
    l -= 0.28 * dark;
    return skinLit(l);
  }

  static bool _thin(LowCloth c) => switch (c) {
    LowCloth.print ||
    LowCloth.animal ||
    LowCloth.marble ||
    LowCloth.floral ||
    LowCloth.leopard ||
    LowCloth.board ||
    LowCloth.satin ||
    LowCloth.camo ||
    LowCloth.photo ||
    LowCloth.knit => true,
    _ => false,
  };

  LowBottomCut get _cut => m.bottom;
  bool get _gathered => _cut.shape?.hem == LowHem.gathered;
  double get _hemY => (_cut.shape?.end ?? 0) * s;
  // (The last row of the leg is this deep.)
  double get _lastRow => switch (_cut.shape?.hem) {
    LowHem.cropped => 0.025 * s,
    _ => 0.075 * s,
  };

  // ------------------------------------------------ the hips

  _Rgb trouserHips(LowTrousers w, _At p, double top) {
    if (w.crisp) return denimHips(w, p, top);
    if (w.clear) return _clearHips(p, top);
    final d = top - p.y;
    final front = p.nz > 0;
    final ax = p.x.abs();
    final deg = _Ps2Painter._wrap(p.col).abs();
    final has = w.sewn.contains;
    final fine = fineOf(w);
    final soft = const {
      LowCloth.jersey,
      LowCloth.print,
      LowCloth.animal,
      LowCloth.marble,
      LowCloth.floral,
      LowCloth.leopard,
      LowCloth.board,
      LowCloth.knit,
      LowCloth.satin,
      LowCloth.photo,
    }.contains(w.cloth);
    final flat = w.waist == LowWaist.elastic || w.waist == LowWaist.drawstring;
    var fade = front
        ? 0.18 * rBell(deg, 60)
        : 0.45 * rBell(deg - 150, 30) - 0.25 * rBell(ax, 0.02);
    var l = _Ps2Painter.lit(p);
    var thread = 0.0;
    void sew(double x, [double deep = 0.2]) {
      final (dark, on) = _sew(w, x.abs(), deep);
      l += dark;
      thread = math.max(thread, on);
    }

    _Rgb? over, solid;
    // (Finer denim: a row of stitches [x] off, the cloth rubbed pale
    // beside a seam, puckered; a rivet, lit from above.)
    final sewn = w.stitch ? 0.8 : 0.85;
    void row(double x, [double on = 1]) =>
        thread = math.max(thread, on * sewn * rBell(x, 0.0017));
    final pucker = fine ? 0.5 + _noise(p.y * 85, 5) : 0.0;
    void rivet(double dx, double dy) {
      if (math.sqrt(dx * dx + dy * dy) < 0.0045) {
        solid = _mul(_third, 0.7 + 0.5 * l - 30 * dy);
      }
    }

    final side = (deg - 90).abs() * 0.0028;
    if (has(LowSewn.sides)) {
      if (side < 0.05) over = _second;
      sew(side - 0.05);
    } else if (!_TrouserPaint._thin(w.cloth)) {
      sew(side, soft ? 0.08 : 0.2);
      if (fine) {
        if (!w.stitch) thread *= 0.45;
        fade += 0.14 * rBell(side - 0.0125, 0.0036) * pucker;
      }
    }
    if (has(LowSewn.hoops)) {
      final v = (p.y / 0.052) % 3.0;
      if (v < 1) over = _second;
      if (v >= 1 && v < 2) over = (0.95, 0.95, 0.96);
    }
    if (has(LowSewn.piped) && _MorePaint._piped(d - 0.034)) over = _second;
    if (has(LowSewn.hearts)) {
      // (The dots go on up; the hearts are the legs'.)
      final u = _across(p) / 0.042, v = p.y / 0.045;
      final i = u.floor(), j = v.floor();
      final dx = (u - i - 0.2 - 0.6 * _hash(i, j)) * 0.042;
      final dy = (v - j - 0.2 - 0.6 * _hash(j, i)) * 0.045;
      if (dx * dx + dy * dy < 0.0000075) over = _third;
    }
    final (piece, seam) = _pieced(w, p);
    if (piece != null) over = piece;
    if (seam < 0.02) l += _Ps2Painter.crease(seam, 0.0028, 0.2);
    if (has(LowSewn.dressStripe) && side < 0.0135) over = _second;
    if (has(LowSewn.stripes) && deg < 90) {
      if (side < 0.0055 || (side - 0.018).abs() < 0.0055) over = _second;
    }
    if (front) {
      if (w.waist == LowWaist.bib) {
        // (Open down the sides, on two buttons.)
        sew(ax - 0.004, 0.12);
        for (final y in const [0.055, 0.1]) {
          final r = math.sqrt(
            math.pow((deg - 74) * 0.0028, 2) + math.pow(d - y, 2),
          );
          if (r < 0.0078) solid = _mul(_third, 1.1 - 45 * r);
          if (r >= 0.0078 && r < 0.0115) l -= 0.16;
        }
      } else if (!soft) {
        // (The fly's edge, then only a thin seam: a dark line all the way
        // down would part the front in two.)
        final fly = rSmooth(0.115, 0.095, d);
        if (fine) {
          // (Its edge is a fold, not sewn; the J in two rows.)
          l += _Ps2Painter.crease(
            (p.x - 0.004).abs(),
            0.003,
            0.05 + 0.13 * fly,
          );
        } else {
          sew(p.x - 0.004, 0.05 + 0.13 * fly);
        }
        if (d > 0.03 && d < 0.125 && w.waist != LowWaist.fly) {
          if (fine) {
            double out(double d) =>
                0.034 *
                math.sqrt(math.max(0, 1 - math.pow((d - 0.03) / 0.095, 4)));
            final turn = (out(d + 0.001) - out(d - 0.001)) / 0.002;
            final j = (p.x - 0.004 - out(d)) / math.sqrt(1 + turn * turn);
            l -= 0.05 * rBell(j + 0.004, 0.005);
            row(j);
            row(j + 0.0098, 0.5 * rSmooth(0.1, 0.08, d));
          } else {
            final cx = 0.034 * math.sqrt(1 - math.pow((d - 0.03) / 0.095, 4));
            sew(p.x - 0.004 - cx, 0.13);
          }
        }
      }
      if (w.waist == LowWaist.fly || w.waist == LowWaist.foldover) {
        for (final y in const [0.055, 0.082, 0.109]) {
          final r = math.sqrt(p.x * p.x + math.pow(d - y, 2));
          if (r < 0.0066) solid = _mul(_third, 1.05 - 45 * r);
        }
      }
      if (has(LowSewn.yokeFront)) {
        sew(d - 0.05 - 0.045 * (1 - ax / 0.12).clamp(0.0, 1.0));
      }
      if (has(LowSewn.pleats)) {
        for (final x in const [0.055, 0.085]) {
          l +=
              _Ps2Painter.crease((ax - x).abs(), 0.005, 0.2) *
              rSmooth(0.03, 0.05, d);
        }
      }
      // The front pockets: a curve, or slanting on cloth trousers.
      final px = pocketOut(p), py = d - 0.03;
      if (px > 0 && py > -0.005 && !soft) {
        if (w.cloth == LowCloth.denim) {
          final r = pocketRound(px, py);
          if (fine) {
            // Sewn in two rows outside its mouth, the cloth inside in
            // its shade; a rivet where it meets the band.
            final e = (r - 1) * 0.07;
            l += _Ps2Painter.crease(e.abs(), 0.0034, 0.2);
            if (r < 1) {
              l -= 0.07 * rSmooth(-0.022, 0, e);
            } else {
              row(e - 0.0058);
              row(e - 0.0158, 0.45);
              fade += 0.15 * rBell(e - 0.0105, 0.006) * pucker;
            }
            rivet(px - 0.0745, py - 0.004);
          } else {
            sew((r - 1).abs() * 0.07);
          }
          if (r < 1) {
            fade -= 0.12;
            if (has(LowSewn.sides)) over = _second;
          }
          if (has(LowSewn.studs) && (r - 1.13).abs() * 0.075 < 0.0045) {
            final v = (math.atan2(px / 0.1, py / 0.07) / 0.135) % 1.0;
            if ((v - 0.5).abs() < 0.32) {
              solid = _mul(_third, 1.1 - 0.9 * (v - 0.5).abs());
            }
          }
        } else {
          sew(_seg(ax, d, 0.07, 0.03, 0.125, 0.15));
        }
      }
      if (w.cloth == LowCloth.denim && !(fine && !has(LowSewn.whiskers))) {
        final rays = math.sin((ax * 0.9 + d * 1.6) * 150);
        fade +=
            (has(LowSewn.whiskers) ? 0.5 : 0.12) *
            math.pow(math.max(0.0, rays), 5) *
            rSmooth(0.06, 0.14, d);
      }
    } else {
      if (!soft) {
        final yoke = 0.045 + 0.035 * (1 - ax / 0.16).clamp(0.0, 1.0);
        if (fine) {
          // (Sewn under its seam: one row, a fainter second.)
          l += _Ps2Painter.crease((d - yoke).abs(), 0.003, 0.2);
          row(d - yoke - 0.0058);
          row(d - yoke - 0.0155, 0.4);
        } else {
          sew(d - yoke);
        }
      }
      l += _Ps2Painter.crease(ax, 0.003, soft ? 0.08 : 0.18);
      // (Sewn either side as far as the seat.)
      if (fine) row(ax - 0.0058, 0.9 * rSmooth(0.12, 0.09, d));
    }
    if (has(LowSewn.panels) && front) {
      sew(ax - rTab(const [0.03, 0.09, 0.1, 0.07, 0.2, 0.085], d));
    }
    if (has(LowSewn.eyelets) && front) {
      final x = ax - 0.095, y = d - 0.092;
      if (x > -0.05 && y.abs() < 0.011) {
        l += 0.07;
        final u = ((x / 0.019) % 1.0 - 0.5) * 0.019;
        final r = math.sqrt(u * u + y * y);
        if (r < 0.0058) {
          solid = r < 0.0027 ? (0.05, 0.05, 0.06) : _mul(_third, 1.05 * l);
        }
      } else if (x > -0.05 && y.abs() < 0.016) {
        l -= 0.14;
      }
      final z = d - 0.056 - 0.12 * x;
      if (x > -0.045 && x < 0.05 && z.abs() < 0.0035) {
        solid = _mul(_third, (x / 0.005) % 1.0 < 0.5 ? 1.0 : 0.5);
      }
    }
    if (has(LowSewn.bleach)) {
      final b = _fbm(p.x * 13 + p.z * 11, p.y * 12 + 3);
      fade += 1.25 * rSmooth(0.4, 0.56, b) - 0.25;
    }
    final join = atCrotch(p.y);
    fade += (crotchFade(p) - fade) * join;
    l += (_Ps2Painter.lit(p) - l) * join;
    thread *= 1 - join;
    if (!front && !soft) {
      // The back pockets, on the cheeks.
      final x = ax - 0.08;
      final y = d - (m.overHips ? 0.085 : 0.052) - _cut.rise * 0.6 - 0.1 * x;
      final pk = _poly(
        const [-0.04, 0, 0.04, 0, 0.037, 0.052, 0, 0.066, -0.037, 0.052],
        x,
        y,
      );
      if (fine) {
        // Each a patch, its top turned down and sewn twice, sewn on
        // round its edge: its shade on the cloth under its lower edges,
        // its corners and edges rubbed.
        l += _Ps2Painter.crease(pk.abs(), 0.0026, 0.1);
        if (pk > 0) {
          l -= 0.1 * rBell(pk - 0.003, 0.0042) * rSmooth(-0.004, 0.03, y);
        } else {
          fade += 0.06 * rBell(pk + 0.0015, 0.004) * pucker;
          for (final (cx, cy) in const [
            (0.0, 0.066),
            (0.037, 0.052),
            (-0.037, 0.052),
            (0.04, 0.0),
            (-0.04, 0.0),
          ]) {
            fade += 0.07 * rBell2(x - cx, y - cy, 0.009, 0.009);
          }
          l += 0.04 * rBell(y - 0.002, 0.004);
          thread = 0;
          if (y > 0.016) row(pk + 0.0062);
          row(y - 0.0045, rSmooth(-0.003, -0.006, pk));
          row(y - 0.0135, 0.5 * rSmooth(-0.003, -0.006, pk));
        }
      } else {
        sew(pk, 0.17);
      }
      if (pk < 0) {
        fade += 0.04;
        if (has(LowSewn.sides)) over = _second;
        if (has(LowSewn.starPocket)) {
          final star = _poly(_star, x / 0.022, (y - 0.029) / 0.022) * 0.022;
          if (star < 0) {
            fade -= 0.45;
          }
          final edge = star.abs();
          l -= 0.2 * rBell(edge, 0.0025);
          thread = math.max(thread, rBell(star - 0.003, 0.002));
        }
        if (has(LowSewn.studs)) {
          final e = (pk + 0.007).abs();
          final v = ((x + y) / 0.011) % 1.0;
          if (e < 0.003 && (v - 0.5).abs() < 0.3) solid = _third;
        }
      }
    }
    final seat = seatLight(p);
    l += seat;
    fade += 0.6 * math.max(0.0, seat);
    final lift = l.clamp(0.28, 1.14);
    // The cloth there (finer: in its yarns), and its own colour of it.
    final whiskers = !has(LowSewn.whiskers);
    _Rgb woven(double fade, double l, [double thread = 0]) => fine
        ? fineWoven(w, p, fade, l, thread: thread, whiskers: whiskers)
        : _woven(w, p, fade, l);
    _Rgb plain(_Rgb base, double l) => fine
        ? fineWoven(w, p, 0, l, base: base, whiskers: whiskers)
        : _mul(base, l);
    var c = over != null ? plain(over, lift) : woven(fade, lift);
    if (thread > 0) {
      if (fine) {
        c = fineWoven(
          w,
          p,
          fade,
          lift,
          base: over,
          thread: thread,
          whiskers: whiskers,
        );
      } else {
        final ink = w.stitch ? _second : _mix(_cloth, (1, 0.93, 0.78), 0.6);
        c = _mix(c, _mul(ink, lift), thread);
      }
    }
    solid ??= _punkHips(w, p, d, lift);
    if (solid case final metal?) c = metal;

    // The waistband.
    final band = flat ? 0.04 : 0.034;
    if (d < band) {
      if (flat) {
        // Drawn in on elastic: close folds, a frilled edge.
        final gather =
            math.sin(deg * 0.9 + 2 * _noise(deg * 0.2, 2)) *
            (soft && w.cloth != LowCloth.jersey ? 0.0 : 0.13);
        final base = has(LowSewn.stripes) || has(LowSewn.band) ? _second : null;
        final ll = (l + gather).clamp(0.35, 1.12);
        c = base != null ? plain(base, ll) : woven(0.15, ll);
      } else {
        // (Finer: sewn along both its edges, its top edge worn.)
        final rows = fine
            ? sewn *
                  math.max(
                    rBell(d - 0.0058, 0.0017),
                    rBell(d - band + 0.0062, 0.0017),
                  )
            : 0.0;
        c = over != null || has(LowSewn.sides)
            ? plain(has(LowSewn.sides) ? _cloth : over!, l)
            : woven(
                fine ? 0.1 + 0.25 * rSmooth(0.006, 0, d) : 0.1,
                l * (0.93 + 0.1 * rBell(d - band / 2, 0.012)),
                rows,
              );
        final loop = [
          22.0,
          80.0,
          150.0,
        ].map((a) => (deg - a).abs() * 0.0026).reduce(math.min);
        if (w.waist == LowWaist.bib) {
          // (A plain band: no loops, no button.)
        } else if (loop < 0.006 && !(front && ax < 0.03)) {
          c = woven(0.35, l * (loop < 0.004 ? 1.05 : 0.68));
          if (fine && loop < 0.004) {
            // (Tacked down at each end.)
            c = _mul(c, 1 - 0.3 * rBell(d - 0.003, 0.0026));
          }
        }
        if (w.waist == LowWaist.belted && !m.beltWorn) {
          // A belt of its own cloth, a square buckle.
          if (d > 0.006 && d < band - 0.003) {
            c = woven(0, l * (0.74 + 0.2 * rBell(d - 0.012, 0.008)));
          }
          if (front && _box(p.x, d, 0, band / 2, 0.02, 0.015).abs() < 0.0032) {
            c = _mul(_third, 1);
          }
        } else if (front && w.waist != LowWaist.bib) {
          final r = math.sqrt(p.x * p.x + math.pow(d - band / 2, 2));
          if (fine) {
            // The button: round, lit from above, its shade under it;
            // where the band laps over beside it.
            c = _mul(
              c,
              1 + _Ps2Painter.crease((p.x - 0.022).abs(), 0.0026, 0.18),
            );
            if (r < 0.0075) {
              c = _mul(
                _third,
                (0.78 + 0.4 * l - 26 * (d - band / 2)) * (r > 0.0054 ? 0.8 : 1),
              );
            } else if (r < 0.0115) {
              c = _mul(
                c,
                1 - 0.3 * rSmooth(0.0115, 0.0075, r) * (d > band / 2 ? 1 : 0.5),
              );
            }
          } else if (r < 0.0075) {
            c = _mul(_third, 1.1 - 50 * r);
          }
        }
      }
      c = _mul(c, 1 + _Ps2Painter.crease((d - band).abs(), 0.0025, 0.3));
    }
    if (w.waist == LowWaist.foldover && front) {
      // The waist folded down over itself: two points of its printed
      // lining, open in the middle.
      final edge = 0.012 + 0.052 * rBell(ax - 0.07, 0.05);
      final open = 0.006 + 0.25 * math.max(0, d);
      if (d < edge && ax > open) {
        c = _mul(_printedLining(ax, d), l + 0.05);
        if (edge - d < 0.004 || ax - open < 0.004) c = _mul(c, 1.15);
      } else if (d < edge + 0.012 && ax > open) {
        c = _mul(c, 0.72);
      }
    }
    if (w.waist == LowWaist.drawstring && front) {
      // A cord tied in a bow, its ends hanging.
      var bow = double.infinity;
      for (final sx in const [1.0, -1.0]) {
        final ex = (p.x - sx * 0.021) / 0.021, ey = (d - 0.03) / 0.0115;
        bow = math.min(bow, ((math.sqrt(ex * ex + ey * ey) - 1) * 0.014).abs());
        bow = math.min(
          bow,
          _seg(p.x, d, 0, 0.024, sx * (sx > 0 ? 0.014 : 0.02), 0.105),
        );
      }
      if (bow < 0.0034) {
        c = _mul(_third, 0.95);
      } else if (bow < 0.0065) {
        c = _mul(c, 0.72);
      }
    }
    return c;
  }

  // The folded waist's lining: broken stripes of three colours.
  _Rgb _printedLining(double u, double v) {
    final n = (v / 0.008).floor();
    final k = _hash((u / 0.013 + 0.5 * (n % 2)).floor(), n);
    return switch ((k * 4).floor()) {
      0 => _second,
      1 => _mix(_second, (1, 1, 1), 0.55),
      2 => _mix(_cloth, (0.2, 0.75, 0.8), 0.6),
      _ => _mix(_third, (0.98, 0.8, 0.45), 0.7),
    };
  }

  static const _star = <double>[
    0, -1.15, 0.27, -0.37, 1.09, -0.36, 0.44, 0.14, 0.68, 0.93, 0, 0.46, //
    -0.68, 0.93, -0.44, 0.14, -1.09, -0.36, -0.27, -0.37,
  ];
}
