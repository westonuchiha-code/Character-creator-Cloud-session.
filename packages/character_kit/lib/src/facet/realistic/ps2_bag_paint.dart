// The bags' picture: cloth and leather, flaps, pockets, buckles, straps.
part of 'ps2_paint.dart';

/// What a bag is made of.
enum LowBagStuff {
  leather,
  suede,
  canvas,
  cord,
  nylon,
  plaid,
  camo,

  /// Clear plastic: what is in it is seen.
  clear,

  /// Quilted leather; sewn all over with beads.
  quilted,
  beads,
}

/// What holds it.
enum LowBagStrap { webbing, leather, chain }

class LowBagPaint extends LowPaint {
  const LowBagPaint(
    this.stuff, {
    this.flap = 0,
    this.buckles = 0,
    this.base = 1,
    this.zip,
    this.across = 0,
    this.strap = LowBagStrap.webbing,
    this.clasp = false,
    this.lid = true,
  });
  final LowBagStuff stuff;

  /// How far down (0-1) its flap comes, and how many straps are buckled on
  /// it; from where down its base is of the second colour.
  final double flap, base;
  final int buckles;

  /// Where a zip goes across it; how many straps go right round it.
  final double? zip;
  final int across;
  final LowBagStrap strap;

  /// A clasp in the middle of its flap; whether its pockets have flaps.
  final bool clasp, lid;
}

extension _BagPaint on _Ps2Painter {
  _Rgb _pack(String ch) {
    final part = m.wear.at(PartSlot.back)!;
    return own(
      PartSlot.back,
      part.own.containsKey(ch) ? ch : ColorChannel.pack,
    );
  }

  // Its cloth, [u] and [v] metres across and down.
  _Rgb _bagCloth(LowBagPaint w, _Rgb c, double u, double v, double l) {
    final second = _pack(ColorChannel.pack2);
    switch (w.stuff) {
      case LowBagStuff.leather:
        final worn = _fbm(u * 34 + 4, v * 34) - 0.5;
        return _mul(c, l + 0.18 * worn);
      case LowBagStuff.suede:
        final nap = _fbm(u * 60 + 9, v * 60) - 0.5;
        return _mul(c, 0.96 * l + 0.24 * nap);
      case LowBagStuff.canvas:
        final weave = math.sin(u * 2600) * math.sin(v * 2600);
        return _mul(c, l + 0.05 * weave + 0.12 * (_fbm(u * 26, v * 26) - 0.5));
      case LowBagStuff.cord:
        final rib = math.sin(u * 2 * math.pi / 0.0085);
        return _mul(c, l + 0.13 * rib + 0.1 * (_fbm(u * 30, v * 14) - 0.5));
      case LowBagStuff.nylon:
        final gleam = rSmooth(0.55, 0.75, _fbm(u * 16 + 2, v * 20));
        return _mix(_mul(c, l), (1, 1, 1), 0.12 * gleam);
      case LowBagStuff.plaid:
        final x = (u / 0.052) % 1.0, y = (v / 0.052) % 1.0;
        final band = (x < 0.36 ? 0.42 : 0.0) + (y < 0.36 ? 0.42 : 0.0);
        final fine =
            math.max(rBell(x - 0.68, 0.025), rBell(y - 0.68, 0.025)) * 0.7;
        final both = _mix(c, second, band);
        return _mul(_mix(both, _pack(ColorChannel.packStrap), fine), l);
      case LowBagStuff.camo:
        final both = _photoPrint(LowTopWeave.camo, u, v, 0.075, [
          c,
          second,
          _pack(ColorChannel.packStrap),
          _mix(second, _pack(ColorChannel.packStrap), 0.5),
        ]);
        return _mul(both, l);
      case LowBagStuff.clear:
        // (Books and a bottle in it, dim behind the plastic; light on it.)
        var k = _mix(c, (1, 1, 1), 0.3);
        for (final (x, y, w, h, tone) in const [
          (-0.045, 0.24, 0.048, 0.1, (0.86, 0.34, 0.3)),
          (0.036, 0.262, 0.026, 0.078, (0.25, 0.52, 0.8)),
          (0.078, 0.23, 0.014, 0.11, (0.98, 0.8, 0.3)),
        ]) {
          final d = _box(u, v, x, y, w, h);
          if (d < 0) k = _mix(_mul(tone, d > -0.004 ? 0.75 : 1), c, 0.45);
        }
        final shine = rSmooth(0.8, 1, math.sin((u * 0.9 + v * 0.5) * 34 + 1.2));
        return _mix(_mul(k, l), (1, 1, 1), 0.34 * shine);
      case LowBagStuff.quilted:
        final a = ((u + v) / 0.026) % 1.0, b = ((u - v) / 0.026) % 1.0;
        final seam = math.min(math.min(a, 1 - a), math.min(b, 1 - b));
        final puff = 0.12 * rSmooth(0, 0.4, seam) - 0.26 * rBell(seam, 0.05);
        return _mix(_mul(c, l + puff), (
          1,
          1,
          1,
        ), 0.1 * rSmooth(0.3, 0.5, seam));
      case LowBagStuff.beads:
        final n = (v / 0.0062).floor();
        final x = (u / 0.0062 + 0.5 * (n % 2)) % 1.0 - 0.5;
        final y = v / 0.0062 - n - 0.5, d = math.sqrt(x * x + y * y);
        final i = (u / 0.0062 + 0.5 * (n % 2)).floor();
        final ring = math.sin(u * 95) * math.sin(v * 95) > 0.3;
        final tone = ring ? second : c;
        final lit = 0.62 + 0.5 * rSmooth(0.5, 0.1, d) + 0.25 * _hash(i, n);
        return _mul(tone, l * lit);
    }
  }

  _Dab _packAt(_At p, String name) {
    final part = m.wear.at(PartSlot.back)!;
    final w = part.paint as LowBagPaint;
    final cloth = _pack(ColorChannel.pack), trim = _pack(ColorChannel.pack2);
    final strap = _pack(ColorChannel.packStrap);
    final metal = _pack(ColorChannel.packMetal);
    if (name.startsWith('packStrap')) return _packStrapAt(p, w, strap, metal);
    final cut = part.cut;
    final body = switch (cut) {
      final LowBackpackCut c => c.body,
      final LowSlungBagCut c => c.body,
      final LowClutchCut c => c.body,
      _ => throw StateError('no bag'),
    };
    final x = p.col, v = p.rowP, ax = x.abs();
    final half = body.wide / 2;
    if (name == 'packFringe') {
      final n = x / 0.052, i = n.floor(), t = (n - i - 0.5).abs();
      final long = 0.84 + 0.16 * _hash(i, 3);
      final on = v < 0.06 || t < 0.4 - 0.1 * v && v < long;
      return (_mul(trim, 0.98 - 0.3 * rSmooth(0.1, 0.45, t) - 0.12 * v), on);
    }
    double sewn(double d) => 0.18 * rBell(d, 0.0016);
    _Dab buckle(double dx, double dy) {
      final d = _box(dx, dy, 0, 0, 0.011, 0.008);
      if (d.abs() < 0.0022) return (_GearPaint._metal(metal, 0.7, 0.4), true);
      return ((0, 0, 0), false);
    }

    // (Its sides and its foot turn away.)
    var l = 1.02 - 0.2 * rSmooth(0.45, 1, v) - (ax > 1.02 ? 0.22 : 0);
    l += 0.08 * rBell(ax - 0.95, 0.03);
    if (name.startsWith('packPocket')) {
      final k = body.pockets[int.parse(name[10])];
      final u = x * half * k.half, high = (k.to - k.from) * body.high;
      final y = v * high, wide = half * k.half;
      l -= sewn(wide - u.abs() - 0.004) + 0.3 * rSmooth(0.95, 1, v);
      final lid = w.lid ? 0.36 : 0.0;
      if (v < lid) {
        l -= sewn(lid * high - y - 0.004);
        if (u.abs() < 0.009) return (_mul(strap, l), true);
        return (_bagCloth(w, w.base < 1 ? trim : cloth, u, y, l), true);
      }
      final (c, on) = buckle(u, y - lid * high - 0.012);
      if (w.lid && on) return (c, true);
      if (w.lid && u.abs() < 0.009 && y < lid * high + 0.03) {
        return (_mul(strap, l), true);
      }
      if (!w.lid && (y - 0.012).abs() < 0.002) {
        return (
          _GearPaint._metal(metal, 0.5 + 0.5 * math.sin(u * 2400), 0),
          true,
        );
      }
      l -= 0.3 * rSmooth(0.01, 0, y - lid * high);
      return (_bagCloth(w, cloth, u, y, l), true);
    }
    final u = x * half, y = v * body.high;
    l -= sewn(half - u.abs() - 0.006);
    // Straps right round it.
    for (var i = 0; i < w.across; i++) {
      final d = (y - body.high * (0.38 + 0.36 * i)).abs();
      final (c, on) = buckle(u - 0.05, d);
      if (on) return (c, true);
      if (d < 0.009) return (_mul(strap, l + 0.04 - 30 * d * d / 0.01), true);
      l -= 0.2 * rSmooth(0.013, 0.009, d);
    }
    // The flap, its edge rounded at the corners.
    final corner = math.pow(ax.clamp(0.0, 1.0), 5).toDouble();
    final low = body.high * w.flap * (1 - 0.14 * corner);
    if (w.flap > 0) {
      for (var i = 0; i < w.buckles; i++) {
        final at = w.buckles == 1 ? 0.0 : half * 0.5 * (i * 2 - 1);
        final dx = u - at;
        final (c, on) = buckle(dx, y - low - 0.014);
        if (on) return (c, true);
        if (dx.abs() < 0.0095 && y > low - 0.075 && y < low + 0.03) {
          return (
            _mul(strap, l + 0.03 - 0.25 * rBell(dx.abs() - 0.009, 0.0015)),
            true,
          );
        }
      }
      if (w.clasp) {
        final d = _box(u, y, 0, low - 0.004, 0.013, 0.01);
        if (d < 0) {
          return (_GearPaint._metal(metal, 0.8, 0.5 - 30 * (y - low)), true);
        }
        l -= 0.3 * rSmooth(0.006, 0, d);
      }
      if (y < low) {
        l -= sewn(low - y - 0.005) + 0.1 * rSmooth(0.006, 0, low - y);
        final c = switch (w.stuff) {
          LowBagStuff.plaid || LowBagStuff.camo || LowBagStuff.quilted => cloth,
          _ => trim,
        };
        return (_bagCloth(w, c, u, y, l + 0.05), true);
      }
      l -= 0.32 * rSmooth(0.016, 0, y - low);
    }
    if (w.zip case final z?) {
      final d = (y - body.high * z - 0.02 * x * x).abs();
      if ((u - half * 0.72).abs() < 0.0035 && y > body.high * z && d < 0.026) {
        return (_GearPaint._metal(metal, 0.8, 0.2), true);
      }
      if (d < 0.0022) {
        return (
          _GearPaint._metal(metal, 0.4 + 0.5 * math.sin(u * 2600), 0),
          true,
        );
      }
      if (d < 0.006) return (_mul(strap, 0.9), true);
      l -= 0.16 * rSmooth(0.01, 0.006, d);
    }
    if (v > w.base) {
      final d = (v - w.base) * body.high;
      return (_bagCloth(w, trim, u, y, l - sewn(d - 0.004)), true);
    }
    l -= w.base < 1 ? 0.2 * rBell((w.base - v) * body.high, 0.003) : 0;
    if (w.stuff == LowBagStuff.clear) {
      // (Bound all round, a band of webbing down either side.)
      final edge = math.min(half - u.abs(), math.min(y, body.high - y));
      if (edge < 0.008 || (u.abs() - half * 0.62).abs() < 0.008) {
        return (_mul(trim, l + 0.03 * math.sin(y * 1800)), true);
      }
    }
    return (_bagCloth(w, cloth, u, y, l), true);
  }

  _Dab _packStrapAt(_At p, LowBagPaint w, _Rgb strap, _Rgb metal) {
    final v = p.rowP, edge = math.min(v, 1 - v);
    switch (w.strap) {
      case LowBagStrap.webbing:
        final rib = math.sin((p.col + (v - 0.5).abs() * 0.02) * 1500);
        return (
          _mul(strap, 0.97 + 0.08 * rib - 0.22 * rSmooth(0.14, 0.02, edge)),
          true,
        );
      case LowBagStrap.leather:
        final stitch =
            rBell(edge - 0.16, 0.03) * (0.5 + 0.5 * math.cos(p.col * 1300));
        return (
          _mul(strap, 1 + 0.35 * stitch - 0.25 * rSmooth(0.1, 0, edge)),
          true,
        );
      case LowBagStrap.chain:
        // Links, every other one seen from its edge.
        final n = p.col / 0.011, i = n.floor(), t = n - i - 0.5;
        final y = (v - 0.5) * 2;
        if (i.isEven) {
          final r = math.sqrt(t * t * 2.6 + y * y * 0.9);
          return (
            _GearPaint._metal(metal, 1 - (r - 0.66).abs() * 3, -y * 0.5),
            (r - 0.66).abs() < 0.24,
          );
        }
        return (_GearPaint._metal(metal, 0.7, 0.2), y.abs() < 0.26);
    }
  }
}
