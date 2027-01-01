// The jewellery's picture: links, beads, pendants, cuffs. Each texel is a
// colour and whether anything is there (the rest is cut away).
part of 'ps2_paint.dart';

/// How a band round the wrist is painted.
enum LowCuffStuff {
  terry,
  metal,
  leather,
  checks,
  print,

  /// A bandage wound round and round; a net of cord.
  wrap,
  net,

  /// Leather with rows of pyramids; hoops of two colours, knitted; plates
  /// of brass on leather, riveted; flowers of lace.
  pyramids,
  hoops,
  plates,
  lace,

  /// Cloth with leather straps buckled across it.
  buckled,
}

class LowGearPaint extends LowPaint {
  const LowGearPaint([this.stuff = LowCuffStuff.metal]);
  final LowCuffStuff stuff;
}

typedef _Dab = (_Rgb, bool);

extension _GearPaint on _Ps2Painter {
  // Metal at a height [h] (0-1) over what it lies on, lit from above.
  static _Rgb _metal(_Rgb c, double h, double up) {
    final l = 0.55 + 0.45 * h + 0.2 * up;
    final shine = rSmooth(0.75, 1, h * 0.8 + up * 0.35);
    return _mix(_mul(c, l), (1, 1, 1), 0.55 * shine);
  }

  _Dab gearAt(_At p) {
    final name = p.sheet.name;
    if (m.wear.at(PartSlot.neck)?.cut is LowTieCut &&
        (name.startsWith('tie') || name.startsWith('chain'))) {
      return _tieGearAt(p, name);
    }
    if (name.startsWith('brace')) return _braceAt(p, name);
    if (name.startsWith('chain')) return _chainAt(p, int.parse(name[5]));
    if (name.startsWith('pendant')) return _pendantAt(p, int.parse(name[7]));
    if (name == 'ear') return _earAt(p);
    if (name.startsWith('swag') || name == 'ring') return _swagAt(p);
    if (name == 'belt') return _beltAt(p);
    if (name.startsWith('pack')) return _packAt(p, name);
    if (name.startsWith('scarf')) return _scarfAt(p, name);
    if (name.startsWith('duty')) return _dutyAt(p, int.parse(name[4]));
    if (name == 'buckle') return _buckleAt(p);
    final waist = m.wear.at(PartSlot.waist)?.cut;
    if (waist is LowTiedCut && _tiedParts.contains(name)) {
      return _tiedAt(p, waist);
    }
    if (name == 'strap') return _webAt(p);
    if (name == 'satchel') return _satchelAt(p);
    if (name == 'pouch') return _pouchAt(p);
    return _cuffAt(p, name);
  }

  _Dab _chainAt(_At p, int i) {
    final cut = m.wear.at(PartSlot.neck)!.cut as LowNecklaceCut;
    final ch = cut.chains[i];
    final c = own(
      PartSlot.neck,
      ch.second ? ColorChannel.pendant : ColorChannel.necklace,
    );
    return _linksAt(p, ch.links, ch.thick * s, c);
  }

  _Dab _linksAt(_At p, LowLinks links, double hw, _Rgb c) {
    final y = p.rowP, whole = p.sheet.colP.last;
    // (Whole links only, so its ends meet.)
    double step(double want) => whole / (whole / want).round();
    switch (links) {
      case LowLinks.cord:
        return (_mul(c, 0.55 + 0.4 * (1 - y * y) - 0.12 * y), y.abs() < 0.8);
      case LowLinks.ribbon:
        final edge = rSmooth(0.7, 0.85, y.abs());
        return (_mul(c, 0.8 - 0.1 * y + 0.12 * edge), true);
      case LowLinks.ball || LowLinks.beads:
        final l = step(hw * (links == LowLinks.ball ? 2.5 : 2.05));
        final x = ((p.col / l) % 1.0 - 0.5) * l / hw;
        final r = math.sqrt(x * x + y * y);
        final h = math.sqrt(math.max(0, 1 - r * r));
        if (links == LowLinks.ball) {
          final on = r < 0.98 || y.abs() < 0.28;
          return (r < 0.98 ? _metal(c, h, -y) : _mul(c, 0.55), on);
        }
        final glint = rSmooth(0.45, 0.15, (x + 0.3).abs() + (y + 0.35).abs());
        return (
          _mix(_mul(c, 0.45 + 0.6 * h - 0.15 * y), (1, 1, 1), 0.7 * glint),
          r < 1,
        );
      case LowLinks.studs || LowLinks.spikes || LowLinks.strap:
        final metal = own(PartSlot.neck, ColorChannel.pendant);
        final tall = links == LowLinks.spikes ? 0.42 : 0.92;
        final l = step(links == LowLinks.spikes ? hw * 1.5 : hw * 1.15);
        final x = ((p.col / l) % 1.0 - 0.5) * 2;
        if (links == LowLinks.spikes) {
          // (Cones, one up and one down of each pair, over the band.)
          final up = (p.col / l).floor().isEven ? -1.0 : 1.0;
          final v = y * up;
          final wide = 0.62 * (1 - (v + 0.15) / 1.12);
          if (v > -0.15 && x.abs() < wide) {
            return (
              _metal(metal, 0.9 - 0.8 * (x / wide).abs(), -0.3 * x),
              true,
            );
          }
        } else if (links == LowLinks.studs &&
            math.max(x.abs(), y.abs()) < 0.66) {
          final side = x.abs() > y.abs();
          final h = side ? (x < 0 ? 0.75 : 0.35) : (y < 0 ? 1.0 : 0.15);
          return (_metal(metal, h, y < 0 && !side ? 0.6 : 0), true);
        }
        final edge = rSmooth(tall - 0.16, tall, y.abs());
        return (_mul(c, 0.95 - 0.12 * y - 0.35 * edge), y.abs() < tall);
      case LowLinks.spaced:
        // Fine chain, a bead every so often.
        final l = step(0.022 * s);
        final x = ((p.col / l) % 1.0 - 0.5) * l / hw;
        final r = math.sqrt(x * x / 1.7 + y * y);
        if (r < 0.95) return (_metal(c, math.sqrt(1 - r * r), -y), true);
        final link = 0.5 + 0.5 * math.cos(p.col / (0.0045 * s) * 2 * math.pi);
        return (_mul(c, 0.75 + 0.3 * link), y.abs() < 0.36);
      case LowLinks.curb:
        // Slanting links lying over one another.
        final l = step(hw * 1.7);
        final x = (p.col / l + y * 0.22) % 1.0;
        final h = math.sin(x * math.pi);
        final edge = 0.98 - 0.24 * (1 - h);
        final hole = rSmooth(0.24, 0.1, ((x - 0.5) * 1.2).abs() + y.abs());
        return (
          _mul(_metal(c, h * (1 - 0.35 * y * y), -y), 1 - 0.65 * hole),
          y.abs() < edge,
        );
      case LowLinks.cable:
        // One link flat, the next on its edge.
        final l = step(hw * 5);
        final x = ((p.col / l) % 1.0) * 5;
        if (x < 3.2) {
          final u = (x - 1.6) / 1.6, r = math.sqrt(u * u + y * y);
          final h = 1 - ((r - 0.75) / 0.25).abs();
          return (_metal(c, h.clamp(0.3, 1), -y), r < 1 && r > 0.42);
        }
        return (_metal(c, 1 - y.abs() / 0.35, -y), y.abs() < 0.32);
    }
  }

  _Dab _pendantAt(_At p, int i) {
    final cut = m.wear.at(PartSlot.neck)!.cut as LowNecklaceCut;
    final ch = cut.chains[i];
    final chain = own(
      PartSlot.neck,
      ch.second ? ColorChannel.pendant : ColorChannel.necklace,
    );
    final of = m.wear.at(PartSlot.neck)!.own;
    final c = of.containsKey(ColorChannel.pendant)
        ? own(PartSlot.neck, ColorChannel.pendant)
        : chain;
    final x = p.col, v = p.rowP;
    // (Its ring, at the top of all of them.)
    final (w, h) = ch.size;
    final ry = v * h / w * 2, ring = math.sqrt(x * x + (ry - 0.2) * (ry - 0.2));
    final ringed = ring < 0.24 && ring > 0.08;
    _Dab plate(double d, _Rgb col, [double up = 0]) {
      // ([d]: how far inside its edge, in half widths.)
      if (d <= 0) return (_metal(chain, 0.6, 0.3), ringed);
      final bevel = rSmooth(0.16, 0, d);
      return (_metal(col, 0.62 - 0.35 * bevel * (x + v - 0.6).sign, up), true);
    }

    switch (ch.pendant) {
      case LowPendant.tag:
        final y = (v - 0.56) / 0.44;
        final hh = h / w * 0.88;
        final dx = 0.86 - x.abs(), dy = (1 - y.abs()) * hh;
        final cx = math.max(0.0, 0.4 - dx), cy = math.max(0.0, 0.4 - dy);
        final d = math.min(
          math.min(dx, dy),
          0.4 - math.sqrt(cx * cx + cy * cy),
        );
        // (Rows of stamped marks, no words.)
        final row = (y * 3.1 + 0.4) % 1.0;
        final mark =
            y.abs() < 0.66 &&
            x.abs() < 0.55 &&
            row < 0.42 &&
            _noise(x * 7 + (y * 3.1 + 0.4).floor() * 5, 2) > 0.36;
        final out = plate(d, c, 0.25 - 0.3 * y);
        return (mark && d > 0 ? _mul(out.$1, 0.6) : out.$1, out.$2);
      case LowPendant.cross || LowPendant.bigCross:
        final big = ch.pendant == LowPendant.bigCross;
        final k = h / w * 2;
        final y = (v - 0.4) * k, arm = big ? 0.2 : 0.16;
        // Its arms, wider at their ends.
        final flare = big ? 0.13 : 0.05;
        final up = y < 0 ? 0.27 * k : 0.58 * k;
        final a = arm + flare * rSmooth(0.55, 1, y.abs() / up) - x.abs();
        final b = arm + flare * rSmooth(0.5, 0.95, x.abs()) - y.abs();
        final d = math.max(
          math.min(a, up - y.abs()),
          math.min(b, 0.96 - x.abs()),
        );
        var out = plate(d * 1.3, c, -y * 0.2);
        final ball = math.sqrt(x * x + y * y);
        if (big && ball < 0.2) {
          out = (_metal(c, math.sqrt(1 - ball * ball / 0.04), 0.4), true);
        }
        return out;
      case LowPendant.flower:
        // A bud-green bead, five petals under it.
        final bead = x * x / 0.04 + math.pow((v - 0.16) / 0.14, 2);
        if (bead < 1) {
          return (
            _mul(
              own(PartSlot.neck, ColorChannel.metal),
              0.55 + 0.55 * math.sqrt(1 - bead) - 0.2 * x,
            ),
            true,
          );
        }
        final y = (v - 0.62) * h / w * 2;
        final r = math.sqrt(x * x + y * y), a = math.atan2(x, -y);
        final petal = math.cos(2.5 * a).abs();
        final reach = 0.28 + 0.66 * math.pow(petal, 0.7);
        if (r < 0.17) return (const (0.97, 0.86, 0.4), true);
        final vein = rSmooth(0.12, 0, 1 - petal) * 0.12;
        return (
          _mul(c, 0.72 + 0.3 * r / reach + vein - 0.12 * (1 - petal)),
          r < reach,
        );
      case LowPendant.orchid:
        // Two broad petals over three narrow ones, a dark lip.
        final y = (0.5 - v) * 2, ax = x.abs();
        double petal(double at, double long, double wide) {
          final dx = math.sin(at), dy = math.cos(at);
          final a = ax * dx + y * dy, b = (ax * dy - y * dx).abs();
          if (a < 0 || a > long) return 2;
          return b / (wide * math.pow(math.sin(a / long * math.pi), 0.6));
        }

        final lip = math.pow(ax / 0.22, 2) + math.pow((y + 0.2) / 0.28, 2);
        if (lip < 1) {
          final dark = own(PartSlot.neck, ColorChannel.metal);
          return (_mul(dark, 1.15 - 0.4 * lip), true);
        }
        final broad = petal(1.32, 0.99, 0.42);
        final thin = [
          petal(0, 0.98, 0.25), petal(2.45, 1.1, 0.24), //
        ].reduce(math.min);
        final d = broad < 1 ? broad : thin;
        final vein = 0.06 * math.sin(math.atan2(y, ax) * 22);
        final under = broad < 1 ? 1.04 : 0.86;
        return (_mul(c, under + vein - 0.2 * d * d), d < 1);
      case LowPendant.drop:
        final y = (v - 0.62) / 0.36;
        final wide = y < 0
            ? 0.75 * math.pow(math.max(0, 1 + y), 0.8)
            : 0.75 * math.sqrt(math.max(0, 1 - y * y));
        final t = wide <= 0 ? 2.0 : x.abs() / wide;
        if (t >= 1 || y < -1) return (_metal(chain, 0.6, 0.3), ringed);
        final glint = rSmooth(0.4, 0.1, (x + 0.2).abs() + (y - 0.05).abs());
        return (
          _mix(_mul(c, 1.05 - 0.6 * t * t - 0.15 * y), (1, 1, 1), 0.75 * glint),
          true,
        );
      case LowPendant.tail:
        // More of the chain straight down, a small cross at its end.
        final y = v * h / w * 2, end = h / w * 2;
        if (y > end - 3.2) {
          final q = y - (end - 1.9);
          final on =
              x.abs() < 0.3 && q > -1.2 && q < 1.8 ||
              q.abs() < 0.3 && x.abs() < 0.95;
          return (_metal(c, 0.75, -q * 0.15), on);
        }
        final l = (end - 3.2) / ((end - 3.2) / 3.4).round();
        final t = ((y / l) % 1.0 - 0.5) * l;
        final r = math.sqrt(x * x / 0.42 + t * t / 0.42);
        if (r < 1) return (_metal(c, math.sqrt(1 - r * r), -t), true);
        return (_mul(c, 0.85), x.abs() < 0.2);
      case LowPendant.ring:
        final y = (v - 0.5) * 2, r = math.sqrt(x * x + y * y);
        return (
          _metal(c, 1 - ((r - 0.79) / 0.19).abs().clamp(0.0, 1.0), -y * 0.6),
          r < 0.98 && r > 0.6,
        );
      case LowPendant.padlock:
        final y = v * h / w * 2, foot = h / w * 2;
        final box = _box(x, y, 0, foot - 0.86, 0.72, 0.62) - 0.14;
        if (box < 0) {
          final hx = x, hy = y - foot + 0.95;
          final hole =
              hx * hx + hy * hy < 0.035 ||
              hx.abs() < 0.08 && hy > 0 && hy < .42;
          if (hole) return (_mul(c, 0.2), true);
          final rim = rSmooth(-0.16, -0.04, box);
          return (_metal(c, 0.72 - 0.4 * rim, 0.3 - 0.35 * (y - 1)), true);
        }
        // (Its shackle.)
        final sy = math.min(0.0, y - 0.62), r = math.sqrt(x * x + sy * sy);
        final e = (r - 0.5).abs();
        return (_metal(chain, 1 - e / 0.15, 0.2), e < 0.14 && y < foot - 0.8);
      case LowPendant.key:
        final y = v * h / w * 2, foot = h / w * 2;
        final r = math.sqrt(x * x + math.pow(y - 0.9, 2));
        final petal = 0.72 + 0.16 * math.cos(3 * math.atan2(x, 0.9 - y)).abs();
        final bow = r < petal && r > 0.4;
        final stem = x.abs() < 0.15 && y > 1.5 && y < foot - 0.05;
        final bit =
            x > 0 &&
            x < 0.62 &&
            y > foot - 0.95 &&
            y < foot - 0.15 &&
            (y - foot + 0.55).abs() > 0.12;
        return (
          _metal(c, bow ? 0.9 - 0.8 * (r - 0.58).abs() : 0.8 - x.abs(), 0.2),
          bow || stem || bit || ringed,
        );
      case LowPendant.none:
        return (c, false);
    }
  }

  _Dab _earAt(_At p) {
    final cut = m.wear.at(PartSlot.ears)!.cut as LowEarCut;
    final metal = own(PartSlot.ears, ColorChannel.earMetal);
    switch (cut.kind) {
      case LowEarring.hoop:
        // Faceted like cut gold.
        final a = (p.rowP * 18 + p.col * 0.5) % 1.0;
        final h = _zig(a);
        return (_metal(metal, 0.35 + 0.55 * h, p.ny * 0.6), true);
      case LowEarring.bolt:
        final x = p.col, v = p.rowP;
        // The wire it hangs on.
        if (v < 0.13) return (_metal(metal, 0.7, 0.2), x.abs() < 0.1);
        // The bolt: three slanting steps to a point.
        const pts = <(double, double)>[
          (-0.45, 0.12), (0.62, 0.12), (0.3, 0.38), (0.72, 0.38), //
          (0.34, 0.62), (0.62, 0.62), (-0.3, 1.0), (-0.02, 0.7), //
          (-0.42, 0.7), (-0.12, 0.44), (-0.62, 0.44),
        ];
        var inside = false;
        var d = 9.0;
        for (var i = 0; i < pts.length; i++) {
          final (ax, av) = pts[i];
          final (bx, bv) = pts[(i + 1) % pts.length];
          if ((av > v) != (bv > v) &&
              x < (bx - ax) * (v - av) / (bv - av) + ax) {
            inside = !inside;
          }
          d = math.min(d, _seg(x, v * 5.4, ax, av * 5.4, bx, bv * 5.4));
        }
        final c = own(PartSlot.ears, ColorChannel.earring);
        final rim = own(PartSlot.ears, ColorChannel.earring2);
        return (
          _mix(rim, _mul(c, 1.05 - 0.25 * v), rSmooth(0.1, 0.17, d)),
          inside,
        );
    }
  }

  // ---------------------------------------------------- belts and chains

  _Rgb _waist(String ch) => own(PartSlot.waist, ch);

  _Dab _swagAt(_At p) {
    final metal = _waist(ColorChannel.beltMetal);
    if (p.sheet.name == 'ring') {
      final r = math.sqrt(p.col * p.col + p.rowP * p.rowP);
      final h = 1 - ((r - 0.72) / 0.26).abs();
      return (
        _metal(metal, h.clamp(0, 1).toDouble(), -p.rowP),
        r < 0.98 && r > 0.46,
      );
    }
    final cut = m.wear.at(PartSlot.waist)!.cut as LowWaistCut;
    final w = cut.swags[int.parse(p.sheet.name[4])];
    return _linksAt(p, w.links, w.thick * s, metal);
  }

  _Dab _beltAt(_At p) {
    final belt = (m.wear.at(PartSlot.waist)!.cut as LowWaistCut).belt!;
    final whole = p.sheet.colP.last, v = p.rowP, high = belt.high * s;
    // (Round from the back's middle: the front is half way.)
    final x = p.col - whole / 2, y = (v - 0.5) * high;
    final l = 0.82 + 0.15 * math.cos(x / whole * 2 * math.pi) - 0.1 * (v - 0.5);
    double step(double want) => whole / (whole / want).round();
    switch (belt.kind) {
      case LowBeltKind.leather || LowBeltKind.eyelets:
        final c = _waist(ColorChannel.belt);
        final edge = math.min(v, 1 - v);
        final sheen = rBell(v - 0.32, 0.16);
        var out = _mix(
          _mul(
            c,
            l * (0.86 + 0.3 * sheen) +
                0.1 * (_noise(x * 300, v * 8) - 0.5) -
                0.25 * rSmooth(0.08, 0, edge),
          ),
          (1, 1, 1),
          0.07 * sheen,
        );
        if (belt.kind == LowBeltKind.leather) {
          final sewn =
              rBell(edge - 0.13, 0.03) *
              rSmooth(0, 0.5, math.sin(x * 900) + 0.4);
          out = _mul(out, 1 - 0.3 * sewn);
          // Its holes, and its end past the buckle.
          final hole = ((x + 0.055 * s) / (0.02 * s)).round();
          if (x < -0.03 * s && hole.abs() <= 3) {
            final dx = x + 0.055 * s - hole * 0.02 * s;
            if (math.sqrt(dx * dx + y * y) < 0.0028 * s) out = _mul(out, 0.35);
          }
          return (out, true);
        }
        final gap = step(0.021 * s);
        final dx = ((x / gap) % 1.0 - 0.5) * gap;
        final dy = y.abs() - high * 0.22;
        final r = math.sqrt(dx * dx + dy * dy) / (0.0056 * s);
        if (r < 0.48) return (_mul(out, 0.3), true);
        if (r < 1) {
          return (
            _metal(
              _waist(ColorChannel.beltMetal),
              1 - ((r - 0.74) / 0.26).abs(),
              dy < 0 ? 0.5 : 0,
            ),
            true,
          );
        }
        return (_mul(out, 1 - 0.35 * rSmooth(1.35, 1, r)), true);
      case LowBeltKind.pyramids:
        final c = _waist(ColorChannel.belt),
            metal = _waist(ColorChannel.beltMetal);
        final gap = step(0.0185 * s), rows = (high / (0.0165 * s)).round();
        final dx = ((x / gap) % 1.0 - 0.5) * 2;
        final dy = ((v * rows) % 1.0 - 0.5) * 2;
        if (math.max(dx.abs(), dy.abs()) < 0.8) {
          final side = dx.abs() > dy.abs();
          final h = side ? (dx < 0 ? 0.7 : 0.35) : (dy < 0 ? 1.0 : 0.12);
          return (_metal(metal, h, !side && dy < 0 ? 0.6 : 0), true);
        }
        return (_mul(c, l * 0.75), true);
      case LowBeltKind.rounds:
        final c = _waist(ColorChannel.belt),
            metal = _waist(ColorChannel.beltMetal);
        final gap = step(0.0165 * s);
        final dx = ((x / gap) % 1.0 - 0.5) * 2;
        // (Each a case with a rim at its foot and a duller tip.)
        final nose = v < 0.26 ? math.sqrt(math.max(0, v / 0.26)) : 1.0;
        final wide = 0.86 * nose;
        if (dx.abs() < wide) {
          final h = math.sqrt(math.max(0, 1 - math.pow(dx / wide, 2)));
          if (v > 0.42 && v < 0.62) return (_mul(c, 0.55 + 0.5 * h), true);
          final tip = v < 0.27 ? _waist(ColorChannel.belt2) : metal;
          final line = rBell(v - 0.28, 0.02) + rBell(v - 0.92, 0.02);
          return (_mul(_metal(tip, h, -0.3 * dx), 1 - 0.4 * line), true);
        }
        return (_mul(c, 0.4), v > 0.42 && v < 0.62);
      case LowBeltKind.web:
        final edge = math.min(v, 1 - v);
        final c = edge < 0.2
            ? _waist(ColorChannel.belt2)
            : _waist(ColorChannel.belt);
        final rib = 0.5 + 0.5 * math.sin((x + y.abs() * 0.8) * 1500);
        return (
          _mul(c, l + 0.1 * rib - 0.05 - 0.25 * rSmooth(0.07, 0, edge)),
          true,
        );
      case LowBeltKind.conchos:
        final metal = _waist(ColorChannel.beltMetal);
        final gap = step(0.083 * s);
        final dx = ((x / gap) % 1.0 - 0.5) * gap / s, dy = y / s;
        // The plate: longer than high, its corners cut.
        final ax = dx.abs(), ay = dy.abs();
        final d = math.max(
          math.max(ax - 0.03, ay - 0.0215),
          (ax + ay - 0.041) * 0.707,
        );
        if (d < 0) {
          final r = math.sqrt(dx * dx + dy * dy);
          if (r < 0.0088) {
            // Its boss, a flower of rays round it.
            final h = math.sqrt(1 - r * r / (0.0088 * 0.0088));
            final ray = 0.5 + 0.5 * math.cos(math.atan2(dy, dx) * 10);
            return (
              _metal(metal, h * (r > 0.004 ? 0.5 + 0.5 * ray : 1), -dy * 60),
              true,
            );
          }
          if (r < 0.0105) return (_mul(metal, 0.35), true);
          // Studs along its edge.
          final a = math.atan2(dy / 0.0165, dx / 0.0245);
          final k = (a / (math.pi / 7)).round() * math.pi / 7;
          final sx = 0.0245 * math.cos(k), sy = 0.0165 * math.sin(k);
          final q = math.sqrt(math.pow(dx - sx, 2) + math.pow(dy - sy, 2));
          if (q < 0.0026) {
            return (
              _metal(metal, math.sqrt(1 - math.pow(q / 0.0026, 2)), -dy * 30),
              true,
            );
          }
          final c = _waist(ColorChannel.belt);
          return (
            _mul(
              c,
              l +
                  0.16 * (_noise(x * 260, v * 9) - 0.5) -
                  0.35 * rSmooth(-0.003, 0, d) +
                  0.1,
            ),
            true,
          );
        }
        // Two straps' ends round a ring, between them.
        final ex = gap / s / 2 - ax;
        final r = math.sqrt(ex * ex + dy * dy * 0.7);
        if (r < 0.0105 && r > 0.0062) {
          return (_metal(metal, 1 - ((r - 0.0083) / 0.0022).abs(), 0.2), true);
        }
        return (
          _mul(_waist(ColorChannel.belt), l * 0.8),
          ay < 0.0065 && ex > 0.0062,
        );
      case LowBeltKind.ovals:
        final metal = _waist(ColorChannel.beltMetal);
        final gap = step(0.036 * s);
        final dx = ((x / gap) % 1.0 - 0.5) * gap / s, dy = y / s;
        final r = math.sqrt(
          math.pow(dx / 0.0125, 2) + math.pow(dy / 0.0085, 2),
        );
        if (r < 0.62) {
          final c = _waist(ColorChannel.belt2);
          final glint = rSmooth(
            0.35,
            0.1,
            (dx / 0.0125 + 0.2).abs() + (dy / 0.0085 + 0.2).abs(),
          );
          return (_mix(_mul(c, 1.02 - 0.4 * r), (1, 1, 1), 0.7 * glint), true);
        }
        if (r < 1) {
          return (_metal(metal, 1 - ((r - 0.8) / 0.2).abs(), -dy * 70), true);
        }
        // Small links between them.
        final ex = gap / s / 2 - dx.abs();
        final q = math.sqrt(ex * ex / 1.6 + dy * dy);
        return (_metal(metal, 0.7, -dy * 90), q < 0.0044 && q > 0.0018);
    }
  }

  _Dab _buckleAt(_At p) {
    final belt = (m.wear.at(PartSlot.waist)!.cut as LowWaistCut).belt!;
    final metal = _waist(ColorChannel.beltMetal);
    final x = p.col, y = p.rowP;
    final d = 1.0 - math.max(x.abs(), y.abs());
    if (belt.buckle == LowBeltBuckle.western) return _westernAt(x, y, metal);
    if (belt.buckle == LowBeltBuckle.butterfly) return _flutterAt(x, y, metal);
    // (Its corners a little round.)
    final cx = math.max(0.0, x.abs() - 0.8), cy = math.max(0.0, y.abs() - 0.76);
    if (math.sqrt(cx * cx + cy * cy) > 0.22) return (metal, false);
    final band = 0.5 + 0.5 * math.sin((x * 1.6 - y * 2.2) * 1.7);
    if (belt.buckle == LowBeltBuckle.plate) {
      final rim = rSmooth(0.12, 0.05, d);
      final line = rBell(d - 0.2, 0.03);
      return (
        _mul(
          _metal(metal, 0.45 + 0.45 * band, 0.1),
          1 - 0.3 * rim - 0.3 * line,
        ),
        true,
      );
    }
    final frame = math.min(1 - x.abs(), (1 - y.abs()) * 0.82);
    if (frame < 0.27) {
      final h = 1 - ((frame - 0.13) / 0.14).abs();
      return (_metal(metal, 0.3 + 0.35 * h + 0.35 * band, -y * 0.2), true);
    }
    // The prong across it.
    final prong = y.abs() < 0.1 && x > -0.75;
    return (_metal(metal, 0.85, -y), prong);
  }

  // A big oval buckle: a rope round its rim, scrolls engraved in it.
  _Dab _westernAt(double x, double y, _Rgb metal) {
    final r = math
        .pow(math.pow(x.abs(), 2.6) + math.pow(y.abs(), 2.6), 1 / 2.6)
        .toDouble();
    if (r > 1) return (metal, false);
    final a = math.atan2(y, x);
    if (r > 0.82) {
      return (_metal(metal, 0.45 + 0.4 * math.sin(a * 30 + r * 14), -y), true);
    }
    if (r > 0.75) return (_mul(metal, 0.4), true);
    final star = math.sqrt(x * x * 2.6 + y * y);
    final petal = 0.33 + 0.12 * math.cos(6 * math.atan2(y, x * 1.6));
    if (star < petal) return (_metal(metal, 0.95 - star, 0.4 - y * 0.3), true);
    if (star < petal + 0.07) return (_mul(metal, 0.4), true);
    final scroll = math.sin(x.abs() * 13 + 2.6 * math.sin(y * 5));
    return (
      _mul(_metal(metal, 0.5 + 0.2 * scroll, -y * 0.3), 0.72 + 0.2 * scroll),
      true,
    );
  }

  // A butterfly: enamelled wings, their edges and veins of metal.
  _Dab _flutterAt(double x, double y, _Rgb metal) {
    final ax = x.abs(), v = -y;
    final up = _poly(
      const [
        0.03, 0.05, 0.3, 0.62, 0.78, 0.98, 0.98, 0.8, 0.86, 0.2, 0.5, //
        -0.08, 0.04, -0.12,
      ],
      ax,
      v,
    );
    final low = _poly(
      const [
        0.03, 0.0, 0.5, 0.0, 0.76, -0.24, 0.66, -0.76, 0.36, -0.95, //
        0.12, -0.5,
      ],
      ax,
      v,
    );
    final body = _box(ax, v, 0, -0.05, 0.055, 0.5);
    final d = math.min(math.min(up, low), body);
    if (d > 0) return (metal, false);
    if (body < 0) return (_metal(metal, 0.8 - ax * 6, 0.2), true);
    final a = math.atan2(v, ax);
    final vein = ((a * 3.4 + 0.3) % 1.0 - 0.5).abs();
    if (d > -0.07 || vein < 0.07 || up > 0 && up < 0.06) {
      return (_metal(metal, 0.65, v * 0.3), true);
    }
    final wing = _waist(ColorChannel.belt2);
    final spot = math.sqrt(math.pow(ax - 0.7, 2) + math.pow(v - 0.62, 2));
    if (spot < 0.11) return (_mix(wing, (1, 1, 1), 0.7), true);
    return (_mul(wing, 0.75 + 0.35 * ax + 0.12 * v), true);
  }

  static const _tiedParts = {'tail', 'roll', 'sleeve0', 'sleeve1', 'knot'};

  _Dab _tiedAt(_At p, LowTiedCut cut) {
    final main = _waist(ColorChannel.belt), check = _waist(ColorChannel.belt2);
    _Rgb cloth(double u, double v) {
      if (!cut.squares) {
        return _CoatPaint._flannel(
          main,
          check,
          _waist(ColorChannel.beltMetal),
          u,
          v,
          0.082 * s,
        );
      }
      final at = 0.036 * s;
      final a = (u / at).floor().isEven, b = (v / at).floor().isEven;
      return a && b
          ? check
          : a || b
          ? _mix(main, check, 0.5)
          : main;
    }

    final x = p.col, v = p.rowP;
    switch (p.sheet.name) {
      case 'tail':
        // (Its folds: the sheet's own, darker in their valleys.)
        final j = x * 22;
        final fold = math.sin(j * math.pi / 1.5 + math.sin(j * 2.1));
        final edge = math.min(x, 1 - x);
        final under = rSmooth(0.0, 0.16, v);
        var l =
            (0.62 + 0.38 * under) *
            (0.86 + (0.07 + 0.17 * v) * fold) *
            (0.96 + 0.08 * _fbm(x * 30, v * 9));
        // Its hem and front edges, sewn.
        final down = (1 - v) * cut.length;
        if (down < 0.012 || edge < 0.008) l *= 0.86;
        // (Rounded where the fronts meet the hem.)
        final cx = edge * 0.95, r = 0.05;
        final on =
            cx > r ||
            down > r ||
            math.sqrt(math.pow(r - cx, 2) + math.pow(r - down, 2)) < r;
        // (On the slant, as it hangs from its knot.)
        final u = (x - 0.5) * 0.95 * s, w = v * cut.length * s;
        final t = (x - 0.5) * 0.9;
        return (
          _mul(
            cloth(u * math.cos(t) - w * math.sin(t), w * math.cos(t) + u * t),
            l,
          ),
          on,
        );
      case 'roll':
        final twist = math.sin(x * 2 * math.pi * 26 + v * 3.4);
        final l = 0.62 + 0.42 * math.sin((0.12 + 0.76 * v) * math.pi);
        final u = x * s, w = v * 0.07 * s;
        return (_mul(cloth(u - w, w + u), l * (0.93 + 0.13 * twist)), true);
      case 'knot':
        final r = math.sqrt(x * x * 0.8 + v * v * 0.7);
        final crease =
            rBell(v - 0.5 * x - 0.1, 0.09) + rBell(v + 0.8 * x, 0.08);
        return (
          _mul(
            cloth((x + v * 0.6) * 0.04 * s, (v - x * 0.6) * 0.04 * s),
            1.08 - 0.42 * r - 0.2 * crease,
          ),
          true,
        );
      default:
        final long = p.sheet.name == 'sleeve0' ? 0.3 : 0.25;
        final fold = math.sin(v * 19 + x * 2.2) * rSmooth(1, 0.2, v);
        var l =
            (0.7 + 0.3 * rSmooth(0, 0.22, v)) *
            (1.04 - 0.28 * x * x + 0.09 * fold);
        // The cuff: a seam over it, and its button.
        final up = (1 - v) * long;
        if ((up - 0.05).abs() < 0.0028) l *= 0.62;
        if (up < 0.004) l *= 0.75;
        final bx = (x - 0.45) * 0.03, by = up - 0.026;
        if (math.sqrt(bx * bx + by * by) < 0.0055) {
          return (_mul(main, 1.15), true);
        }
        return (_mul(cloth(x * 0.034 * s, v * long * s), l), true);
    }
  }

  _Dab _webAt(_At p) {
    final x = p.col, v = p.rowP, edge = math.min(v, 1 - v);
    final rib = math.sin((x + (v - 0.5).abs() * 0.02) * 1500);
    return (
      _mul(
        _waist(ColorChannel.belt),
        0.96 + 0.09 * rib - 0.22 * rSmooth(0.14, 0.02, edge),
      ),
      true,
    );
  }

  // Leather: a flap down over its front, a strap and a buckle on that.
  _Dab _satchelAt(_At p) {
    final x = p.col, v = p.rowP, ax = x.abs();
    final leather = _waist(ColorChannel.bag), flap = _waist(ColorChannel.bag2);
    var l = 1 - 0.22 * rSmooth(0.5, 1, v);
    l += 0.16 * (_fbm(x * 9 + 4, v * 9) - 0.5);
    // (Its sides and its foot turn away.)
    if (ax > 1) l -= 0.25;
    l += 0.1 * rBell(ax - 0.96, 0.03) + 0.1 * rBell(v - 0.06, 0.02);
    final low = 0.66 - 0.16 * math.pow(ax.clamp(0.0, 1.0), 4);
    double sewn(double d) => 0.16 * rBell(d, 0.008);
    final metal = _waist(ColorChannel.bagMetal);
    final box = _box(ax, v, 0, 0.62, 0.13, 0.055);
    if (box < 0 && (box > -0.022 || ax < 0.016)) {
      return (_metal(metal, 0.7, 0.62 - v), true);
    }
    if (ax < 0.085 && v > 0.1 && v < 0.8) {
      final edge = rSmooth(0.05, 0.085, ax);
      return (_mul(leather, l + 0.06 - 0.25 * edge), true);
    }
    if (v < low) {
      l -= sewn(low - v - 0.035) + 0.12 * rSmooth(0.02, 0, low - v);
      return (_mul(flap, l + 0.04), true);
    }
    l -= 0.3 * rSmooth(0.05, 0, v - low) + sewn(0.95 - v) + sewn(0.92 - ax);
    return (_mul(leather, l), true);
  }

  // Stiff leather with a flap and a press stud; the third is a radio.
  _Dab _dutyAt(_At p, int i) {
    final x = p.col, v = p.rowP, ax = x.abs();
    final c = _waist(ColorChannel.belt2),
        metal = _waist(ColorChannel.beltMetal);
    var l = 1.05 - 0.25 * v - (ax > 1.02 ? 0.2 : 0);
    l += 0.12 * rBell(ax - 0.92, 0.05) + 0.12 * rBell(v - 0.05, 0.04);
    if (i == 2) {
      if (ax < 0.7 && v > 0.42 && v < 0.78) {
        return (_mul(c, (v * 26) % 1.0 < 0.45 ? 0.4 : l), true);
      }
      if (ax < 0.55 && v > 0.17 && v < 0.33) {
        return (_mul(metal, 0.8 + 0.5 * (0.33 - v)), true);
      }
      return (_mul(c, l), true);
    }
    final low = 0.46 - 0.1 * math.pow(ax.clamp(0.0, 1.0), 3);
    final r = math.sqrt(x * x + math.pow((v - 0.36) * 1.2, 2));
    if (r < 0.13) return (_metal(metal, 0.9 - 2 * r, 0.3), true);
    l -= 0.4 * rBell(v - low, 0.025) - (v < low ? 0.08 : 0);
    return (_mul(c, l), true);
  }

  _Dab _pouchAt(_At p) {
    final x = p.col, v = p.rowP;
    final main = _waist(ColorChannel.bag), shine = _waist(ColorChannel.bag2);
    // Foil: broad soft patches of the other colour, and light in streaks.
    final a = _fbm(x * 2.6 + 3, v * 2.2), b = _fbm(x * 3.4 + 20, v * 4 + 8);
    final t = 0.5 + 0.5 * math.sin((a * 2.4 + x * 0.7 + v * 0.9) * 2 * math.pi);
    var c = _mix(main, shine, 0.6 * t);
    final streak = rSmooth(0.72, 0.98, math.sin((b * 2 + v - x * 0.4) * 7));
    c = _mix(_mul(c, 1.02 - 0.34 * rSmooth(0.45, 1, v)), (
      1,
      1,
      1,
    ), 0.4 * streak);
    // Piping round it.
    final edge = math.min(math.min(v, 1 - v), (1 - x.abs()) * 0.9);
    if (edge < 0.045) return (_mul(_waist(ColorChannel.belt), 1.05), true);
    c = _mul(c, 1 - 0.25 * rSmooth(0.1, 0.045, edge));
    // Two zips across it, their pulls at one end.
    for (final (at, half) in const [(0.24, 0.8), (0.44, 0.72)]) {
      final y = at + 0.05 * x * x, d = (v - y).abs();
      final metal = _waist(ColorChannel.bagMetal);
      if ((x - half + 0.05).abs() < 0.024 && v > y - 0.02 && v < y + 0.13) {
        return (_metal(metal, 0.8, 0.2), true);
      }
      if (x.abs() > half) continue;
      if (d < 0.017) {
        final tooth = 0.5 + 0.5 * math.sin(x * 260);
        return (_metal(metal, 0.35 + 0.55 * tooth, 0), true);
      }
      if (d < 0.042) return (_mul(_waist(ColorChannel.belt), 0.95), true);
      c = _mul(c, 1 - 0.22 * rSmooth(0.075, 0.042, d));
    }
    return (c, true);
  }

  _Dab _cuffAt(_At p, String name) {
    _Rgb of(String ch) => own(PartSlot.wrists, ch);
    final stuff = (m.wear.at(PartSlot.wrists)!.paint as LowGearPaint).stuff;
    final l = _Ps2Painter.lit(p) + 0.04, v = p.rowP;
    final arc = p.col / 360 * 0.19;
    if (name == 'spike') {
      return (_metal(of(ColorChannel.wristMetal), 0.25 + 0.7 * v, 0.2), true);
    }
    if (name == 'tail') {
      // (A corner of the cloth: narrow at the knot, cut to a point.)
      final on = p.col.abs() < 1.9 - 1.75 * rSmooth(0.45, 1, v) * v;
      return (_mul(_print(of, p.col * 0.016, v * 0.062), 0.95 - 0.15 * v), on);
    }
    // (Its edges turn in to the skin.)
    final edge = math.min(v, 1 - v);
    switch (stuff) {
      case LowCuffStuff.terry:
        final c = of(ColorChannel.wrist);
        return (
          _mul(
            c,
            l +
                0.24 * (_noise(arc * 900, v * 26) - 0.5) -
                0.2 * rSmooth(0.16, 0, edge),
          ),
          true,
        );
      case LowCuffStuff.metal:
        final i = int.parse(name[4]);
        final many = m.wear.at(PartSlot.wrists)!.own.length;
        final c = of(
          i.isOdd && many > 1 ? ColorChannel.wrist : ColorChannel.wristMetal,
        );
        final h = math.sin(v.clamp(0, 1) * math.pi);
        final gleam = 0.5 + 0.5 * math.sin(p.col * math.pi / 58 + i * 1.3);
        return (_metal(c, 0.3 + 0.7 * h * gleam, 0.15), true);
      case LowCuffStuff.leather:
        final c = of(ColorChannel.wrist);
        final stitch =
            rBell(edge - 0.1, 0.02) * (0.5 + 0.5 * math.cos(arc * 1500));
        return (
          _mul(
            c,
            l +
                0.12 * (_noise(arc * 260, v * 9) - 0.5) +
                0.45 * stitch -
                0.25 * rSmooth(0.07, 0, edge),
          ),
          true,
        );
      case LowCuffStuff.checks:
        // A knitted tube: black ends, checks between.
        final a = of(ColorChannel.wrist), b = of(ColorChannel.wrist2);
        const rows = 15.0;
        final x = (p.col / 360 * 12).floor(), y = (v * rows).floor();
        final end = v < 0.07 || v > 0.93;
        final c = end || (x + y).isEven ? a : b;
        final rib = 0.05 * math.cos(arc * 2100);
        final fold = 0.16 * (_noise(p.col * 0.012, v * 7) - 0.5);
        return (_mul(c, l + rib + fold), true);
      case LowCuffStuff.wrap:
        final t = v * 5.2 + p.col / 360;
        final f = t % 1.0;
        final fold = 0.14 * (_noise(p.col * 0.03, t * 3) - 0.5);
        final weave = 0.05 * math.cos(arc * 2600) * math.cos(v * 420);
        return (
          _mul(
            of(ColorChannel.wrist),
            l + 0.05 + fold + weave - 0.36 * rSmooth(0.2, 0, f),
          ),
          true,
        );
      case LowCuffStuff.net:
        final on = edge < 0.05 || _ShoePaint._net(arc * 0.62, v * 0.115);
        return (_mul(of(ColorChannel.wrist), l), on);
      case LowCuffStuff.buckled:
        final c = of(ColorChannel.wrist), metal = of(ColorChannel.wristMetal);
        final t = (v * 5) % 1.0 - 0.5, a = (p.col + 360) % 180 - 90;
        if (t.abs() < 0.3 && edge > 0.03) {
          final bx = a.abs() / 24, by = t.abs() / 0.3;
          final frame = math.max(bx, by);
          if (frame < 1 && frame > 0.62) {
            return (_metal(metal, 1 - (frame - 0.8).abs() * 4, 0.2), true);
          }
          final hole = math.sqrt(
            math.pow((a.abs() - 52) / 9, 2) + t * t / 0.012,
          );
          if (hole < 1) return (_metal(metal, 1 - hole * 0.6, 0.2), true);
          return (_mul(of(ColorChannel.wrist2), l + 0.05), true);
        }
        return (_mul(c, l - 0.14 * rSmooth(0.4, 0.3, t.abs())), true);
      case LowCuffStuff.pyramids:
        final c = of(ColorChannel.wrist), metal = of(ColorChannel.wristMetal);
        final x = ((p.col / 15) % 1.0 - 0.5) * 2, y = ((v * 3) % 1.0 - 0.5) * 2;
        if (edge > 0.06 && math.max(x.abs(), y.abs()) < 0.7) {
          final side = x.abs() > y.abs();
          final h = side ? (x < 0 ? 0.7 : 0.35) : (y < 0 ? 1.0 : 0.12);
          return (_metal(metal, h, !side && y < 0 ? 0.6 : 0), true);
        }
        return (_mul(c, l - 0.2 * rSmooth(0.07, 0, edge)), true);
      case LowCuffStuff.hoops:
        final a = of(ColorChannel.wrist), b = of(ColorChannel.wrist2);
        final rib = 0.05 * math.cos(arc * 2100);
        final fold = 0.16 * (_noise(p.col * 0.012, v * 7) - 0.5);
        return (_mul((v * 9).floor().isEven ? a : b, l + rib + fold), true);
      case LowCuffStuff.plates:
        final metal = of(ColorChannel.wristMetal);
        final a = (p.col + 360) % 120 / 120, t = (v * 4) % 1.0;
        if (a > 0.86 || edge < 0.03) {
          final strap = (v * 6 % 1.0 - 0.5).abs() < 0.2;
          return (_mul(of(ColorChannel.wrist), strap ? l * 0.6 : l), true);
        }
        final rx = (a - 0.43).abs() * 2 - 0.72, ry = t - 0.2;
        if (rx * rx * 6 + ry * ry * 0.6 < 0.012) {
          return (_metal(metal, 1, 0.6), true);
        }
        final bend = math.sin(a / 0.86 * math.pi);
        return (
          _mul(
            _metal(metal, 0.25 + 0.6 * bend * (1 - 0.4 * t), 0.1),
            1 - 0.55 * rSmooth(0.14, 0, t) - 0.12 * _noise(p.col * 0.2, v * 30),
          ),
          true,
        );
      case LowCuffStuff.lace:
        final gx = arc / 0.021, gy = v * 5.5;
        final row = gy.floor();
        final x = (gx + 0.5 * (row % 2)) % 1.0 - 0.5, y = gy - row - 0.5;
        final r = math.sqrt(x * x + y * y), t = math.atan2(y, x);
        final petal = 0.2 + 0.13 * math.cos(t * 5);
        final scallop = edge < 0.04 && math.sin(p.col * 0.35).abs() > 0.35;
        final on =
            r < petal && r > 0.07 ||
            edge > 0.03 && _ShoePaint._net(arc * 1.3, v * 0.24) ||
            scallop;
        return (_mul(of(ColorChannel.wrist), l), on);
      case LowCuffStuff.print:
        final fold = 0.3 * (_noise(p.col * 0.02, v * 5) - 0.5);
        return (_mul(_print(of, arc, v * 0.05), l + fold), true);
    }
  }

  // The bandana's diamonds and dots, smaller.
  _Rgb _print(_Rgb Function(String ch) of, double u, double v) {
    final gx = u / 0.019, gy = v / 0.019, row = gy.floor();
    final x = (gx + (row.isOdd ? 0.5 : 0)) % 1.0 - 0.5, y = gy - row - 0.5;
    final d = x.abs() + y.abs();
    final on = math.max(
      rSmooth(0.09, 0.03, (d - 0.3).abs()),
      rSmooth(0.12, 0.06, d),
    );
    return _mix(of(ColorChannel.wrist), of(ColorChannel.wrist2), 0.9 * on);
  }
}
