part of 'ps2_paint.dart';

// How the shoes and socks of `low_shoes.dart` are painted: one painter for
// every shoe, told what is sewn on it, and one for every sock. What stands
// up round the leg is painted on the leg's own picture.

/// What a shoe is made of.
enum LowShoeStuff {
  leather,
  suede,
  canvas,
  patent,
  mesh,
  glitter,

  /// Long shaggy fur.
  fur,

  /// Small squares of its second colour.
  checks,

  /// Denim, washed in clouds; an open lattice.
  denim,
  lattice,
}

/// A shoe's sole, seen from the side.
enum LowSole {
  /// One band, a line pressed along it.
  plain,

  /// A low rubber wall with a coloured stripe round it.
  foxing,

  /// A thick foam wedge between the upper and a dark tread.
  foam,

  /// Cut into lugs along the ground.
  lugs,

  /// Layers of wood or cork.
  stacked,

  /// Ribbed up and down all round.
  ribbed,

  /// Lit from inside.
  glowing,
}

/// What is drawn on a shoe or a boot, in its second colour.
enum LowShoeArt {
  none,

  /// White flames up the sides.
  flames,

  /// Rows of stitches in leaves up the leg and over the toe.
  stitched,

  /// Elastic let in at both ankles.
  elastic,

  /// A toe each.
  fingers,

  /// Its pieces' colours running down in drips, all outlined in ink.
  drips,

  /// Zigzags woven in its straps.
  woven,

  /// Its top folded down over it: eyelets round the fold, studs at its edge.
  folded,
}

/// A strap across a shoe, from its sole to over the foot's middle.
class LowStrap {
  const LowStrap(
    this.from,
    this.to, {
    this.half = 0.03,
    this.color = ColorChannel.shoe,
    this.buckle = false,
    this.low = 1,
    this.vee = false,
  });

  /// Where along the shoe it leaves the sole and where it crosses the
  /// middle.
  final double from, to;
  final double half;
  final String color;
  final bool buckle;

  /// How low on the side it begins (1 the sole, 4 the middle).
  final double low;

  /// Straight to its point (a thong), not round the foot.
  final bool vee;
}

/// A strap round a boot's leg at a height (metres on a 1.7 m figure).
class LowBuckle {
  const LowBuckle(
    this.at, {
    this.half = 0.011,
    this.ring = false,
    this.chain = false,
  });
  final double at, half;

  /// Drawn through a ring at the side, or a chain and no strap at all.
  final bool ring, chain;
}

/// How a shoe of `ps2_shoes.dart` looks.
class LowShoeLook {
  const LowShoeLook({
    this.stuff = LowShoeStuff.leather,
    this.sole = LowSole.plain,
    this.mouth,
    this.panels = const [],
    this.cap,
    this.capColor = ColorChannel.shoe,
    this.heelTab,
    this.laces,
    this.straps = const [],
    this.bar,
    this.star = false,
    this.moc = false,
    this.studs = false,
    this.vents = false,
    this.quilt = false,
    this.toes = true,
    this.collar = true,
    this.ankle,
    this.legLaces = false,
    this.buckles = const [],
    this.cuff = 0,
    this.zip = false,
    this.slouch = 0,
    this.guard = false,
    this.art = LowShoeArt.none,
    this.furCuff = false,
    this.wound = false,
  });

  final LowShoeArt art;

  /// Its band at the top is fur; its laces go round the ankle.
  final bool furCuff, wound;

  /// A hard plate of the third colour down a boot's front.
  final bool guard;

  final LowShoeStuff stuff;
  final LowSole sole;

  /// Where the foot shows: along the shoe, how far up its side (1 the sole,
  /// 4 the middle) the edge is. Null: closed, but for the leg's opening.
  final List<double>? mouth;

  /// Pieces sewn on: an outline (along the shoe, up its side) and a colour.
  final List<(List<double>, String)> panels;

  /// Where the toe's cap begins, and its colour.
  final double? cap;
  final String capColor;

  /// Where the heel's piece ends.
  final double? heelTab;

  /// The laces, from and to.
  final (double, double)? laces;
  final List<LowStrap> straps;

  /// A strap along the foot's middle, from and to.
  final (double, double)? bar;
  final bool star, moc, studs, vents, quilt;

  /// Whether bare toes are parted.
  final bool toes;

  /// Whether the leg's opening is padded, its lining seen.
  final bool collar;

  /// How high a strap goes round the ankle (metres on a 1.7 m figure).
  final double? ankle;

  /// Up a boot's leg: laced in front, strapped, a band at its top this
  /// deep, a zip inside, its folds.
  final bool legLaces;
  final List<LowBuckle> buckles;
  final double cuff;
  final bool zip;
  final double slouch;
}

/// What is knitted into a sock.
enum LowKnit {
  plain,

  /// Two bands under its top.
  bands,

  /// Stripes all the way.
  stripes,

  /// Its toe and heel another colour.
  toe,
  argyle,
  net,
  dots,

  /// One colour fading down into the second, flowers strewn on it.
  garden,

  /// Bands of dots, bars and keys; stripes in every colour, dots in every
  /// colour; a stripe down each side; wool fading through its colours.
  folk,
  party,
  partyDots,
  sides,
  fading,

  /// A wide net; slashed to ribbons; stripes up and down under a top cut
  /// in points.
  wideNet,
  slashed,
  uprights,
}

class LowSockLook {
  const LowSockLook(this.knit, {this.rib = 0.5, this.band = 0.03});
  final LowKnit knit;

  /// How deep its ribs are (0-1), and how deep the ribbed band at its top
  /// (metres).
  final double rib, band;
}

class LowSockPaint extends LowPaint {
  const LowSockPaint(this.look);
  final LowSockLook look;
}

extension _ShoePaint on _Ps2Painter {
  // (With no shoes on there are none: the skin.)
  _Rgb _shoeColour(String ch) {
    final has = m.wear.shoes.own;
    if (has.isEmpty) return skin;
    return own(PartSlot.shoes, has.containsKey(ch) ? ch : ColorChannel.shoe);
  }

  // What a shoe is made of, at a place (metres across and along).
  _Rgb _shoeStuff(LowShoeStuff k, _Rgb c, double l, double x, double y, _At p) {
    switch (k) {
      case LowShoeStuff.leather:
        l +=
            0.07 * (_fbm(x * 90, y * 90) - 0.5) +
            0.07 * rBell(p.ny - 0.62, 0.2);
        return _mul(c, l.clamp(0.4, 1.14));
      case LowShoeStuff.suede:
        l += 0.13 * (_fbm(x * 260, y * 260) - 0.5);
        return _mul(_mix(c, (1, 1, 1), 0.04), l.clamp(0.42, 1.08));
      case LowShoeStuff.fur:
        // (Tufts lying down over one another, their tips lighter.)
        // (On the foot in short tufts, forward and down its sides.)
        final foot = p.y < 0.1 * s;
        final across = foot ? p.x + 0.45 * p.y + 0.25 * p.z : x;
        final run = foot ? 1.7 * (p.z - 0.8 * p.y) : p.y;
        final sway = 1.6 * _noise(across * 38, run * 20);
        final hair = _noise(across * 300 + sway * 3, run * 24 + 7);
        final tuft = _fbm(across * 52 + sway, run * 34);
        final tip = _shoeColour(ColorChannel.shoePanel);
        final k = (0.62 * hair + 0.95 * tuft - 0.12).clamp(0.05, 1.15);
        return _mul(
          _mix(c, tip, (k * 1.1 - 0.25).clamp(0.0, 1.0)),
          (l * (0.62 + 0.5 * k)).clamp(0.3, 1.12),
        );
      case LowShoeStuff.denim:
        final wash = _fbm(p.y * 34 + 3, p.z * 26 + p.x * 9) - 0.46;
        l *= 1 + 0.16 * (_fbm(x * 420, y * 90) - 0.5);
        return _mul(
          wash > 0
              ? _mix(c, (0.95, 0.97, 1), (2.6 * wash).clamp(0.0, 0.8))
              : _mul(c, 1 + 0.9 * wash),
          l.clamp(0.42, 1.1),
        );
      case LowShoeStuff.lattice:
        final a = ((x + y) / 0.0075) % 1.0 - 0.5;
        final b = ((x - y) / 0.0075) % 1.0 - 0.5;
        final hole = a.abs() < 0.27 && b.abs() < 0.27;
        return _mul(c, (hole ? l * 0.62 : l + 0.04).clamp(0.3, 1.1));
      case LowShoeStuff.checks:
        const cell = 0.0125;
        final on = ((x / cell).floor() + (y / cell).floor()).isEven;
        return _mul(
          on ? _shoeColour(ColorChannel.shoePanel) : c,
          l.clamp(0.42, 1.1),
        );
      case LowShoeStuff.canvas:
        l += 0.09 * (_noise(x * 700, y * 700) - 0.5);
        return _mul(c, l.clamp(0.42, 1.1));
      case LowShoeStuff.patent:
        final shine =
            rBell(p.ny - 0.6, 0.13) + 0.6 * rBell(p.nz.abs() - 0.8, 0.12);
        return _mix(_mul(c, (l - 0.06).clamp(0.4, 1.1)), (
          1,
          1,
          1,
        ), 0.42 * shine.clamp(0.0, 1.0));
      case LowShoeStuff.mesh:
        final a = (x / 0.0052 + (y / 0.0052).floor() * 0.5) % 1.0 - 0.5;
        final b = (y / 0.0052) % 1.0 - 0.5;
        if (a * a + b * b < 0.07) l -= 0.17;
        return _mul(c, l.clamp(0.4, 1.1));
      case LowShoeStuff.glitter:
        final h = _hash(
          (p.x * 330).floor() + 31 * (p.y * 330).floor(),
          (p.z * 330).floor(),
        );
        return _mix(_mul(c, l * (0.62 + 0.5 * h)), (
          1,
          1,
          1,
        ), h > 0.86 ? 0.75 : 0.0);
    }
  }

  // The skin or the sock in a shoe that is open there.
  _Rgb _footIn(LowShoeLook w, _At p, double side) {
    var l = _Ps2Painter.lit(p);
    final z = p.rowP, hw = f.footW * 0.55;
    if (m.wear.at(PartSlot.socks)?.paint case LowSockPaint(look: final k)
        when !(m.wear.at(PartSlot.socks)!.cut as LowSockCut).shape.over) {
      return _knit(
        k,
        (p.col - 4) * 0.022,
        -0.1 - z * 0.25,
        l,
        toe: z > 0.48 || z < -0.2,
      );
    }
    if (w.toes && z > 0.47) {
      // Five toes: soft lines between them, a nail on each.
      final t = (p.x - f.legX - f.stance) / hw + 0.12;
      const at = [-1.0, -0.28, 0.12, 0.44, 0.72, 1.0];
      final far = 0.6 + 0.05 * rBell(t + 0.6, 0.4) - 0.09 * rSmooth(0, 1, t);
      for (var i = 1; i < 5; i++) {
        l -= 0.18 * rBell(t - at[i], 0.045) * rSmooth(0.5, 0.57, z);
      }
      for (var i = 0; i < 5; i++) {
        final mid = (at[i] + at[i + 1]) / 2, wide = at[i + 1] - at[i];
        final n = _box(t, z, mid - (i == 0 ? 0.0 : 0), far, wide * 0.24, 0.022);
        if (n < 0 && side > 2.4) {
          return _nailed(l + 0.03, 0.8);
        }
      }
    }
    // The ankle bones' and the tendons' soft light.
    l += 0.04 * rBell(side - 2.9, 0.4) * rBell(z + 0.02, 0.06);
    l -= 0.07 * rSmooth(1.8, 1.1, side);
    // (As the leg's own skin is where it comes down into it.)
    l -= 0.05 * rSmooth(2.4, 3.2, side) * rSmooth(0.2, 0.08, z);
    return skinLit(l);
  }

  _Rgb cutShoe(LowShoe cut, LowShoeLook w, _At p) {
    final c = p.col, z = p.rowP, out = c < 4;
    final side = c <= 4 ? c : 8 - c;
    var l = _Ps2Painter.lit(p) + 0.05;
    const dark = (0.13, 0.13, 0.14);
    final sole = _shoeColour(ColorChannel.sole);
    if (c > 8) {
      return cut.foot && cut.sole == 0 ? skinLit(0.72) : _mul(sole, 0.45);
    }
    // Metres across and along.
    final x = c * 0.024, y = z * 0.28;
    final upper = _shoeColour(ColorChannel.shoe);
    final panel = _shoeColour(ColorChannel.shoePanel);
    if (side < 1) {
      if (cut.foot && cut.sole == 0) return skinLit(l - 0.12);
      l = l.clamp(0.62, 1.05);
      switch (w.sole) {
        case LowSole.plain:
          if (side < 0.16) l *= 0.6;
          l += _Ps2Painter.crease((side - 0.72).abs() * 0.02, 0.0022, 0.16);
          return _mul(sole, l * 0.95);
        case LowSole.foxing:
          if (side < 0.12) l *= 0.65;
          if ((side - 0.7).abs() < 0.1) return _mul(panel, l);
          return _mul(sole, l * 0.97);
        case LowSole.foam:
          if (side < 0.2) return _mul(dark, l);
          // (A wedge of the second colour along its middle.)
          final wedge = _poly(
            const [-0.27, 0.42, -0.27, 0.8, 0.02, 0.68, 0.3, 0.46],
            z,
            side,
          );
          l += _Ps2Painter.crease(wedge.abs() * 0.05, 0.003, 0.14);
          return _mul(wedge < 0 ? panel : sole, l * 0.96);
        case LowSole.lugs:
          final lug = (z / 0.062) % 1.0;
          if (side < 0.42 && lug < 0.34) return _mul(sole, l * 0.42);
          l += _Ps2Painter.crease((side - 0.78).abs() * 0.03, 0.002, 0.2);
          if (side > 0.86 && (z / 0.026) % 1.0 < 0.4) l += 0.25;
          return _mul(sole, l * 0.92);
        case LowSole.ribbed:
          if (side < 0.14) l *= 0.65;
          if (side < 0.86) l *= 0.9 + 0.13 * math.cos(z * 2 * math.pi / 0.03);
          return _mul(sole, l);
        case LowSole.glowing:
          final spot = rBell((z / 0.13) % 1.0 - 0.5, 0.12);
          final heart = rBell(side - 0.5, 0.3) * (0.35 + 0.5 * spot);
          return _mix(sole, (1, 1, 1), heart);
        case LowSole.stacked:
          final g = _noise(z * 14, side * 26);
          return _mul(sole, l * (0.78 + 0.34 * g) - (side < 0.12 ? 0.2 : 0));
      }
    }
    if (openShoe && side > 1.3) return _footIn(w, p, side);
    if (cut.foot && side < 1.3) {
      // The footbed's edge round the foot.
      return cut.sole == 0
          ? skinLit(l - 0.12)
          : _mul(_mix(sole, upper, 0.35), 0.72);
    }
    _Rgb made(_Rgb col, double l) => _shoeStuff(w.stuff, col, l, x, y, p);
    final metal = _shoeColour(ColorChannel.shoeShade);
    // Straps lie over everything.
    for (final k in w.straps) {
      if (side < k.low) continue;
      final t = ((side - 1) / 3).clamp(0.0, 1.0);
      final d =
          (z -
                  (k.from +
                      (k.to - k.from) *
                          (k.vee ? t * t : math.sin(t * math.pi / 2))))
              .abs();
      if (k.buckle && out) {
        final b = _box(
          z,
          side,
          k.from + (k.to - k.from) * 0.55,
          2.2,
          k.half * 1.25,
          0.32,
        );
        if (b < 0) {
          return b > -0.022 || (side - 2.2).abs() < 0.05
              ? _mul(metal, l * 1.05)
              : made(_shoeColour(k.color), l * 0.8);
        }
      }
      if (d < k.half) {
        final e = rSmooth(k.half * 0.62, k.half, d);
        if (w.art == LowShoeArt.woven && d < k.half * 0.68) {
          final zig = ((side / 0.42) % 1.0 - 0.5).abs() * 2;
          final at = d / k.half * (z > k.from ? 1 : -1) + 0.55 * (zig - 0.5);
          if (at.abs() < 0.17) return _mul(metal, l);
          if ((at.abs() - 0.38).abs() < 0.09) return _mul(panel, l);
        }
        if (w.studs && (z.abs() + side) > 0) {
          final n = (side / 0.36) % 1.0 - 0.5;
          if (n.abs() < 0.2 && d < k.half * 0.4) return _mul(metal, l * 1.08);
        }
        return made(_shoeColour(k.color), l + 0.04 - 0.16 * e);
      }
      if (d < k.half + 0.02) l -= 0.09;
    }
    if (w.bar case (final a, final b) when z > a && z < b && side > 3.7) {
      if (w.studs && (z / 0.05) % 1.0 < 0.4 && side > 3.88) {
        return _mul(metal, l * 1.08);
      }
      return made(upper, l + 0.04 - 0.14 * rSmooth(3.84, 3.7, side));
    }
    if (w.mouth case final edge?) {
      final e = rTab(edge, z);
      if (side > e) {
        l -= 0.16 * rSmooth(0.35, 0, side - e);
        final deep = rSmooth(0.35, 0, side - e);
        final c = _footIn(w, p, side);
        return _mul(c, 1 - 0.22 * deep * (cut.foot ? 0.4 : 1));
      }
      // (Its bound edge.)
      if (e < 4 && side > e - 0.13) {
        return made(w.collar ? panel : upper, l - 0.03);
      }
    } else if (cut.shaft == null &&
        z < 0.09 &&
        side > 3.2 + 0.8 * rSmooth(-0.12, -0.24, z)) {
      // The opening round the leg: the lining, the tongue's top.
      if (z < -0.02) return _mul(w.collar ? panel : upper, 0.62);
      return made(upper, l + 0.03);
    }
    var col = upper;
    var tone = l;
    if (w.art == LowShoeArt.drips) {
      if (_drips(w, z, side) case final c?) return _mul(c, l);
    }
    if (w.quilt) {
      final a = ((z * 9 + side * 0.8) % 1.0 - 0.5).abs();
      final b = ((z * 9 - side * 0.8) % 1.0 - 0.5).abs();
      tone -= 0.2 * rBell(math.min(0.5 - a, 0.5 - b), 0.07);
    }
    if (w.heelTab case final h? when z < h) {
      col = _shoeColour(ColorChannel.shoeHeel);
      tone += _Ps2Painter.crease((z - h).abs() * 0.27, 0.003, 0.2);
    }
    for (final (shape, ch)
        in w.art == LowShoeArt.drips
            ? const <(List<double>, String)>[]
            : w.panels) {
      final d = _poly(shape, z, side);
      if (d < 0) col = _shoeColour(ch);
      tone += _Ps2Painter.crease((d.abs() * 0.08), 0.0022, 0.16);
    }
    switch (w.art) {
      case LowShoeArt.flames:
        // (Licks from the sole, leaning back, hollow at the heart.)
        final u = (z + 0.09 * (side - 1)) / 0.17, n = u.floor(), t = u - n;
        final high = 1.0 + 0.9 * _hash(n, 5);
        final edge = high * math.pow(1 - (t * 2 - 1).abs(), 0.8);
        final up = side - 1.05;
        final heart = 0.55 * edge - 0.22;
        if (up < edge && (up > heart || t > 0.62)) return _mul(panel, l + 0.04);
      case LowShoeArt.stitched:
        for (final k in const [0.0, 0.045, 0.09]) {
          final at = 0.36 + k + 0.1 * math.sin((4 - side) * 1.25);
          if ((z - at).abs() < 0.007 && side > 1.6) {
            return _mul(panel, l * ((side / 0.16) % 1.0 < 0.6 ? 1 : 0.8));
          }
        }
      case LowShoeArt.elastic:
        // (By where it is, as on the leg over it: one straight-sided piece
        // to a round end.)
        final turn = math.atan2(p.x - f.legX - f.stance, p.z).abs() * 57.3;
        final d = (turn - 90).abs() - 34 + 700 * math.max(0, 0.088 * s - p.y);
        if (d < 0 && z < 0.3) {
          return _mul(
            panel,
            l * (0.9 + 0.1 * math.cos(z * 2 * math.pi / 0.034)),
          );
        }
      case LowShoeArt.fingers:
        final t = (p.x - f.legX - f.stance) / (f.footW * 0.55) + 0.12;
        for (final at in const [-0.28, 0.12, 0.44, 0.72]) {
          tone -= 0.5 * rBell(t - at, 0.055) * rSmooth(0.4, 0.47, z);
        }
        if (z > 0.58 && side < 2.6) col = panel;
      case LowShoeArt.none ||
          LowShoeArt.drips ||
          LowShoeArt.woven ||
          LowShoeArt.folded:
        break;
    }
    if (w.star && _star((z - 0.13) / 0.12, (side - 2.05) / 0.78)) {
      return made(panel, l + 0.05);
    }
    if (w.cap case final at?) {
      final d = z - at - 0.035 * (side - 4).abs();
      if (d > 0) {
        col = _shoeColour(w.capColor);
        tone = l + 0.04;
      }
      tone += _Ps2Painter.crease(d.abs() * 0.27, 0.0026, 0.2);
    }
    if (w.vents && z > 0.44 && z < 0.6 && side > 2.7) {
      final a = (z / 0.045) % 1.0 - 0.5, b = (side / 0.34) % 1.0 - 0.5;
      if (a * a + b * b < 0.05) return _mul(col, 0.4);
    }
    if (w.moc) {
      // The seam puckered round the toe.
      final d = _seg(z, side, -0.05, 2.7, 0.42, 2.75);
      final r = z > 0.42
          ? (math.sqrt(
                          math.pow((z - 0.42) / 0.17, 2) +
                              math.pow((4 - side) / 1.25, 2),
                        ) -
                        1)
                    .abs() *
                0.17
          : d * 0.1;
      final pucker = 0.6 + 0.4 * math.sin(z * 190 + side * 14);
      tone -= 0.32 * rBell(r, 0.012) * pucker;
      tone += 0.1 * rBell(r - 0.026, 0.012);
    }
    if (w.laces case (final a, final b)
        when z > a - 0.02 && z < b && side > 2.85) {
      final n = ((b - a) / 0.078).round();
      final bar = ((z - a) / ((b - a) / n)) % 1.0;
      if (side > 3.22) {
        final at = (bar + 0.22 * (c - 4)) % 1.0;
        if (at > 0.2 && at < 0.7) {
          return _mul(
            own(PartSlot.shoes, ColorChannel.lace),
            math.max(l, 0.94) - 0.25 * rBell(at - 0.7, 0.1),
          );
        }
        return made(upper, l - 0.24);
      }
      tone += _Ps2Painter.crease((side - 3.22).abs() * 0.03, 0.002, 0.18);
      if (_box(bar, side, 0.46, 3.05, 0.13, 0.05) < 0.03) {
        return _mul(col, 0.42);
      }
    }
    // (Where it meets the sole, and over the toe's end.)
    tone -= 0.12 * rSmooth(1.25, 1, side) + 0.06 * rSmooth(0.6, 0.72, z);
    return made(col, tone);
  }

  // The painted colours running down: the one there, ink at their edges, or
  // null.
  _Rgb? _drips(LowShoeLook w, double z, double side) {
    String? at(double z, double side) {
      final u = z / 0.052, n = u.floor(), t = (u - n - 0.5).abs();
      final run = 0.85 * _hash(n, 17) * rSmooth(0.4, 0.22, t);
      String? on;
      for (final (shape, ch) in w.panels) {
        if (_poly(shape, z, side) < 0 || _poly(shape, z, side + run) < 0) {
          on = ch;
        }
      }
      return on;
    }

    final here = at(z, side);
    for (final (dz, ds) in const [
      (0.008, 0.0),
      (-0.008, 0.0),
      (0.0, 0.09),
      (0.0, -0.09),
    ]) {
      if (at(z + dz, side + ds) != here) return const (0.07, 0.07, 0.09);
    }
    if (side < 1.12) return const (0.07, 0.07, 0.09);
    if (here == null) return null;
    // (A dab of light and two strokes of ink, as a comic's.)
    final stroke = (z * 0.9 + side * 0.09) % 0.21;
    if (stroke < 0.007 && side > 1.7) return const (0.07, 0.07, 0.09);
    final c = _shoeColour(here);
    return stroke > 0.02 && stroke < 0.035 ? _mix(c, (1, 1, 1), 0.65) : c;
  }

  // Inside a plain five-pointed star of radius 1.
  static bool _star(double x, double y) {
    final r = math.sqrt(x * x + y * y);
    if (r > 1) return false;
    final a = (math.atan2(x, y) / (2 * math.pi / 5)) % 1.0;
    final t = (a - 0.5).abs() * 2;
    return r < 0.42 + 0.58 * math.pow(t, 1.7);
  }

  _Rgb heelPost(_At p) {
    final l = _Ps2Painter.lit(p) + 0.04;
    final w = (m.wear.shoes.paint as LowShoePaint).look;
    if (p.row > 0.93) return const (0.12, 0.12, 0.13);
    return w == null || w.sole != LowSole.plain
        ? _mul(own(PartSlot.shoes, ColorChannel.sole), l * 0.92)
        : _shoeStuff(
            w.stuff,
            _shoeColour(ColorChannel.shoe),
            l,
            p.col * 0.02,
            p.row * 0.05,
            p,
          );
  }

  // ------------------------------------------------ round the leg

  // What is worn on the leg there over its skin or its trouser (null:
  // nothing).
  _Rgb? footwear(_At p) {
    final girth = p.y > f.kneeY ? 0.075 : 0.05;
    final psi = p.col % 360, a = psi > 180 ? psi - 360 : psi;
    final x = a * math.pi / 180 * girth, y = p.y / s;
    bool on(String name) => switch (m.legLayers[name]) {
      null => false,
      final k =>
        p.row >= k.from - (k.lip ? 1 : 0) &&
            (p.y < k.top || p.row >= k.from - 1 && k.lip),
    };
    // (The top's own thickness.)
    double edge(String name) {
      final k = m.legLayers[name]!;
      return k.lip && p.row < k.from ? 0.5 : 1;
    }

    final sock = m.wear.at(PartSlot.socks);
    final look = switch (m.wear.shoes.paint) {
      LowShoePaint(look: final k?) => k,
      _ => null,
    };
    var l = _Ps2Painter.lit(p);
    if (on('over')) {
      final top = m.legLayers['over']!.top / s;
      return _mul(
        _knit(
          (sock!.paint as LowSockPaint).look,
          x,
          y - top,
          _folds(l, a, y),
          a: a,
        ),
        edge('over'),
      );
    }
    if (look?.ankle case final at?
        when m.bottom.bare || p.row > (m.marks['legHem'] ?? 1000) + 1) {
      final d = (y - at).abs();
      if (d < 0.007) {
        final buckle = _box(x, y, 0.07, at, 0.009, 0.008);
        if (buckle < 0 && buckle > -0.0035) {
          return _mul(_shoeColour(ColorChannel.shoeShade), l * 1.1);
        }
        return _shoeStuff(
          look!.stuff,
          _shoeColour(ColorChannel.shoe),
          l + 0.05,
          x,
          y,
          p,
        );
      }
    }
    if (on('boot')) {
      return _mul(_bootLeg(look!, x, y, a, l + 0.04, p), edge('boot'));
    }
    if (on('sock')) {
      final cut = (sock!.cut as LowSockCut).shape;
      final top = m.legLayers['sock']!.top / s;
      final k = (sock.paint as LowSockPaint).look;
      // (The leg's shape through it.)
      l += 0.04 * rBell(a, 45) * rBell(p.y - f.kneeY, 0.03);
      l -= 0.07 * rBell(psi - 180, 40) * rBell(p.y - f.kneeY, 0.04);
      l -= 0.07 * rBell(psi - 270, 45);
      if (cut.slouch) l = _folds(l, a, y);
      if (k.knit == LowKnit.net && y < cut.top - k.band) {
        return _net(x, y)
            ? _mul(own(PartSlot.socks, ColorChannel.sock), l)
            : skinLit(l);
      }
      return _mul(
        _knit(k, x, y - math.min(top, cut.top), l, a: a),
        edge('sock'),
      );
    }
    return null;
  }

  // Pushed down into soft folds.
  static double _folds(double l, double a, double y) {
    final t =
        y +
        0.007 * math.sin(a * math.pi / 90) +
        0.012 * (_noise(a * 0.018, y * 22) - 0.5);
    final w = math.sin(t * 2 * math.pi / 0.033);
    return l + 0.13 * w - 0.03;
  }

  static bool _net(double x, double y) {
    const n = 0.0125;
    final a = ((x + y) / n) % 1.0, b = ((x - y) / n) % 1.0;
    return a < 0.2 || b < 0.2;
  }

  // Knitted cloth [x] round and [down] (negative) from its top, metres.
  _Rgb _knit(
    LowSockLook k,
    double x,
    double down,
    double l, {
    double a = 0,
    bool toe = false,
  }) {
    final main = own(PartSlot.socks, ColorChannel.sock);
    final second =
        m.wear.at(PartSlot.socks)!.own.containsKey(ColorChannel.sockShade)
        ? own(PartSlot.socks, ColorChannel.sockShade)
        : main;
    final d = -down;
    final band = d < k.band;
    l += (band ? 0.09 : 0.08 * k.rib) * math.cos(x * 2 * math.pi / 0.0095);
    l += _Ps2Painter.crease((d - k.band).abs(), 0.0025, 0.1);
    var c = main;
    switch (k.knit) {
      case LowKnit.plain:
        break;
      case LowKnit.bands:
        if (d > 0.012 && d < 0.026 || d > 0.036 && d < 0.05) c = second;
      case LowKnit.stripes:
        if (!band && (d / 0.056) % 1.0 < 0.5) c = second;
      case LowKnit.toe:
        if (band || toe) c = second;
      case LowKnit.argyle:
        if (!band) {
          final u = (a / 90 + 0.5) % 1.0 - 0.5, v = (d / 0.105) % 1.0 - 0.5;
          if (u.abs() + v.abs() < 0.42) c = second;
          final p = (u - v).abs(), q = (u + v).abs();
          if (math.min((p - 0.0).abs(), (q - 0.0).abs()) < 0.03) {
            c = _mix(main, (1, 1, 1), 0.55);
          }
        }
      case LowKnit.net:
        if (!band) return _net(x, down) ? _mul(main, l) : skinLit(l);
      case LowKnit.wideNet:
        if (!band) {
          const n = 0.027;
          final p = ((x + down) / n) % 1.0, q = ((x - down) / n) % 1.0;
          return p < 0.1 || q < 0.1 ? _mul(main, l) : skinLit(l);
        }
      case LowKnit.slashed:
        if (!band) {
          final j = (d / 0.034).floor(), y = d / 0.034 - j - 0.5;
          final u = (a / 60 + 0.37 * j + 12) % 1.0 - 0.5;
          final open =
              0.4 * (1 - math.pow(u * 2.2, 2)) * (0.6 + 0.4 * _hash(j, 3));
          final e = (y - 0.35 * u).abs() - open;
          if (e < 0) return skinLit(l - 0.14 * rSmooth(-0.14, 0, e));
          if (e < 0.05) l += 0.1;
        }
      case LowKnit.uprights:
        final point = 0.03 + 0.028 * (1 - ((a / 40 + 9) % 1.0 - 0.5).abs() * 2);
        if (d < point) {
          c = second;
          l += 0.03;
        } else if ((a / 24 + 15) % 1.0 < 0.5) {
          c = second;
        }
      case LowKnit.garden:
        c = _mix(main, second, rSmooth(0.06, 0.42, d));
        final j = (d / 0.05).floor();
        // (Ten round the leg: they meet behind.)
        final u0 = a / 36 + (j.isOdd ? 0.5 : 0) + 20, i = u0.floor();
        final h = _hash(i % 10, j);
        final fx = (u0 - i - 0.5 - 0.3 * (h - 0.5)) * 0.034;
        final fy = ((d / 0.05) % 1.0 - 0.5 - 0.3 * (0.5 - h)) * 0.05;
        final r = math.sqrt(fx * fx + fy * fy);
        final size = 0.0085 + 0.005 * h;
        final petal =
            size * (0.72 + 0.28 * math.cos(5 * math.atan2(fy, fx) + h * 6));
        if (r < petal) {
          c = r < size * 0.28
              ? (0.98, 0.8, 0.3)
              : h > 0.5
              ? _mix(main, (1, 1, 1), 0.82)
              : _mix(main, (1, 0.45, 0.62), 0.7);
        }
      case LowKnit.folk:
        // (Bands, each its own: dots, bars, keys, teeth, lines between.)
        final n = (d / 0.03).floor(), v = d / 0.03 - n;
        final deep = _mul(second, 0.55), pale = _mix(main, (1, 1, 1), 0.4);
        final u = (a / 22.5 + 16) % 1.0;
        if (band || toe) {
          c = second;
        } else if (v < 0.1 || v > 0.9) {
          c = deep;
        } else {
          final y = (v - 0.5) * 1.25, x = u - 0.5;
          switch (n % 5) {
            case 0:
              c = x * x + y * y < 0.09 ? main : second;
            case 1:
              c = x.abs() < 0.2 ? second : pale;
            case 2:
              final key = math.max(x.abs(), y.abs());
              c = key < 0.13 || key > 0.27 && key < 0.4 ? deep : main;
            case 3:
              c = y < 0.8 * (x.abs() * 2 - 0.5) ? pale : deep;
            default:
              c = x * x + y * y < 0.05 ? second : pale;
          }
        }
      case LowKnit.party || LowKnit.partyDots:
        // (Every colour there is; the two of its own at the band and toe.)
        const all = <_Rgb>[
          (0.16, 0.33, 0.85), (1, 0.42, 0.18), (0.25, 0.68, 0.88), //
          (0.94, 0.2, 0.32), (0.99, 0.84, 0.2), (0.98, 0.98, 0.96), //
          (0.98, 0.42, 0.62), (0.12, 0.42, 0.28),
        ];
        if (band || toe) {
          c = second;
        } else if (k.knit == LowKnit.party) {
          final v = d / 0.0115 + 0.6 * math.sin(d * 90);
          final n = v.floor();
          c = _hash(n, 3) < 0.25 ? main : all[(_hash(n, 8) * 7.99).floor()];
        } else {
          final r = (d / 0.032).floor();
          final u = a / 45 + 8 + (r.isOdd ? 0.5 : 0), i = u.floor() % 8;
          final x = (u % 1.0 - 0.5) * 0.038, y = (d / 0.032 - r - 0.5) * 0.032;
          if (x * x + y * y < 0.000105) c = all[(i * 3 + r * 5) % 8];
        }
      case LowKnit.sides:
        final off = (a.abs() - 90).abs();
        if (!band && !toe && off < 26) {
          c = off < 9 ? _mix(main, (1, 1, 1), 0.85) : second;
        }
      case LowKnit.fading:
        // (Hand-dyed wool: through four colours, streaked.)
        final t = (d / 0.24 + 0.16 * (_noise(x * 30, d * 260) - 0.5)).clamp(
          0.0,
          1.0,
        );
        final gold = _mix(_mix(main, second, 0.4), (1, 0.85, 0.2), 0.55);
        c = t < 0.4
            ? _mix(main, gold, t / 0.4)
            : _mix(gold, second, ((t - 0.4) / 0.4).clamp(0.0, 1.0));
        if (toe) c = _mix(second, (0.35, 0.75, 0.95), 0.5);
        l += 0.05 * math.sin((d + 0.003 * math.sin(x * 400)) * 1400);
      case LowKnit.dots:
        final r = (d / 0.03).floor();
        final u = (x / 0.03 + r * 0.5) % 1.0 - 0.5, v = (d / 0.03) % 1.0 - 0.5;
        if (!band && u * u + v * v < 0.055) c = second;
    }
    return _mul(c, l.clamp(0.45, 1.08));
  }

  _Rgb _bootLeg(LowShoeLook w, double x, double y, double a, double l, _At p) {
    final top = m.legLayers['boot']!.top / s;
    final d = top - y;
    var col = _shoeColour(ColorChannel.shoe);
    final panel = _shoeColour(ColorChannel.shoePanel);
    final metal = _shoeColour(ColorChannel.shoeShade);
    l -= 0.07 * rBell(a.abs() - 90, 30);
    // It gives at the ankle, and all down when it is a soft one.
    final give = rBell(y - 0.11, 0.03);
    l +=
        (0.09 * give + w.slouch) *
        math.sin(
          (y + 0.012 * math.sin(a * math.pi / 180 + y * 30)) *
              2 *
              math.pi /
              0.036,
        );
    for (final k in w.buckles) {
      // (A motocross boot's go from its shin plate's side round the outside.)
      if (w.guard && (a < -58 || a > 128)) continue;
      final sag = k.chain ? 0.014 * math.cos(a * math.pi / 90) : 0.0;
      final t = y - k.at - sag;
      if (k.chain) {
        if (t.abs() < 0.0065) {
          final link = (x / 0.0125) % 1.0;
          return _mul(metal, link < 0.3 ? 0.45 : l * 1.05);
        }
        if (t < 0 && t > -0.012) l -= 0.12;
        continue;
      }
      // (The buckle on the outside.)
      final bx = (a - 50) * math.pi / 180 * 0.05;
      if (k.ring) {
        final r = math.sqrt(bx * bx + t * t);
        if ((r - 0.0125).abs() < 0.0042) return _mul(metal, l * 1.1);
      } else {
        final b = _box(bx, t, 0, 0, 0.0125, k.half * 1.35);
        if (b < 0 && (b > -0.0045 || bx.abs() < 0.0018)) {
          return _mul(metal, l * 1.1);
        }
      }
      if (t.abs() < k.half) {
        final e = rSmooth(k.half * 0.55, k.half, t.abs());
        return _shoeStuff(w.stuff, panel, l + 0.07 - 0.2 * e, x, y, p);
      }
      if (t < 0 && t > -k.half - 0.008) l -= 0.13;
    }
    if (w.guard && a.abs() < 46 && d > w.cuff) {
      final e = 46 - a.abs();
      col = _shoeColour(ColorChannel.shoeHeel);
      l += 0.05 - 0.2 * rBell(e, 3) + 0.08 * rBell(e - 8, 3);
      if ((y / 0.03) % 1.0 < 0.16 && a.abs() < 24) l -= 0.2;
    }
    if (w.furCuff && d < w.cuff + 0.009 * _noise(a * 0.09, 3)) {
      return _shoeStuff(LowShoeStuff.fur, _mul(panel, 0.74), l + 0.05, x, y, p);
    }
    if (w.wound) {
      // (Rope: twice round, crossing in front.)
      final k = 0.014 * math.cos(a * math.pi / 180);
      for (final t in [y - 0.118 - k, y - 0.118 + k, y - 0.145 + 0.4 * k]) {
        if (t.abs() < 0.0048) {
          final twist = ((x + t) / 0.008) % 1.0 < 0.35 ? 0.76 : 1.0;
          return _mul(
            own(PartSlot.shoes, ColorChannel.lace),
            math.max(l, 0.85) * twist,
          );
        }
        if (t < 0 && t > -0.011) l -= 0.12;
      }
    }
    switch (w.art) {
      case LowShoeArt.flames:
        final u = (a.abs() - 90) * math.pi / 180 * 0.055;
        final c1 = 0.017 * math.sin(y * 36),
            w1 = 0.0105 * math.cos(y * 36 + 0.5);
        final c2 = -0.02 * math.sin(y * 27 + 1), w2 = 0.008 * math.sin(y * 41);
        if ((u - c1).abs() < w1.abs() && d > 0.012 ||
            (u - c2).abs() < w2.abs() && d > 0.03) {
          return _mul(panel, l + 0.04);
        }
      case LowShoeArt.stitched:
        // (Leaves one in another, in front, behind and at the sides.)
        final u = ((a + 405) % 90 - 45) * math.pi / 180 * 0.052;
        final leaf = math.sin(((d - 0.012) / 0.1) * math.pi).abs();
        for (final k in const [0.011, 0.0185, 0.026]) {
          if ((u.abs() - k * leaf).abs() < 0.0013 && y > 0.09) {
            return _mul(panel, l * ((y / 0.006) % 1.0 < 0.65 ? 1.05 : 0.8));
          }
        }
        if ((d - 0.01).abs() < 0.0016) return _mul(panel, l);
      case LowShoeArt.elastic:
        final e = (a.abs() - 90).abs() - 34;
        if (e < 0) {
          return _mul(
            panel,
            l * (0.9 + 0.1 * math.cos(x * 2 * math.pi / 0.0095)),
          );
        }
        l += _Ps2Painter.crease(e * 0.0009, 0.0024, 0.2);
      case LowShoeArt.folded:
        final u = (x / 0.021) % 1.0 - 0.5;
        double dot(double at) =>
            math.sqrt(math.pow(u * 0.021, 2) + math.pow(d - at, 2));
        final low = w.cuff + 0.016 * math.cos(a * math.pi / 180);
        final ring = dot(0.032);
        if (ring < 0.0052) return _mul(metal, ring < 0.0024 ? 0.3 : l * 1.1);
        if (dot(low - 0.011) < 0.0042) return _mul(metal, l * 1.12);
        l -= d > low ? 0.34 * rSmooth(0.02, 0, d - low) : 0;
        l += d < low ? 0.06 : 0;
        l += _Ps2Painter.crease((d - 0.032).abs(), 0.0018, 0.12);
      case LowShoeArt.none ||
          LowShoeArt.fingers ||
          LowShoeArt.woven ||
          LowShoeArt.drips:
        break;
    }
    if (w.cuff > 0 && d < w.cuff && w.art != LowShoeArt.folded) {
      col = panel;
      l += 0.02 + _Ps2Painter.crease((d - w.cuff).abs(), 0.003, 0.2);
    }
    if (w.legLaces && a.abs() < 40 && d > 0.008) {
      final bar = (y / 0.0235) % 1.0;
      if (x.abs() < 0.0155) {
        final at = (bar + x * 14) % 1.0;
        if (at > 0.22 && at < 0.66) {
          return _mul(own(PartSlot.shoes, ColorChannel.lace), math.max(l, 0.9));
        }
        return _shoeStuff(
          w.stuff,
          _shoeColour(ColorChannel.shoe),
          l - 0.24,
          x,
          y,
          p,
        );
      }
      l += _Ps2Painter.crease((x.abs() - 0.0155).abs(), 0.0022, 0.2);
      if (_box(bar, x.abs(), 0.45, 0.021, 0.12, 0.0022) < 0.001) {
        return _mul(metal, l * 0.95);
      }
    }
    if (w.star) {
      // A round patch on the inside of the ankle.
      final u = (a + 90) * math.pi / 180 * 0.05, v = y - 0.135;
      final r = math.sqrt(u * u + v * v);
      if (r < 0.022) {
        return _star(u / 0.016, v / 0.016)
            ? _mul(panel, l)
            : _mul(own(PartSlot.shoes, ColorChannel.sole), l);
      }
    }
    if (w.zip && (a + 100).abs() < 6) {
      return _mul(metal, (y / 0.007) % 1.0 < 0.5 ? l * 0.9 : 0.45);
    }
    // Its seams: behind, and down the sides.
    l += _Ps2Painter.crease((a.abs() - 178).abs() * 0.0009, 0.0024, 0.16);
    l += _Ps2Painter.crease(d - 0.006, 0.002, 0.12);
    return _shoeStuff(w.stuff, col, l, x, y, p);
  }
}
