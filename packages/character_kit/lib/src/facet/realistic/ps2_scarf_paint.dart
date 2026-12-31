// The scarves' picture: their knit or silk, their pattern, their fringe.
part of 'ps2_paint.dart';

enum LowScarfStuff { knit, stripes, plaid, winter, bands, silk, dots, fluffy }

class LowScarfPaint extends LowPaint {
  const LowScarfPaint(this.stuff, {this.fringe = true});
  final LowScarfStuff stuff;
  final bool fringe;
}

extension _ScarfPaint on _Ps2Painter {
  _Dab _scarfAt(_At p, String name) {
    final part = m.wear.at(PartSlot.neck)!;
    final w = part.paint as LowScarfPaint, cut = part.cut as LowScarfCut;
    _Rgb of(String ch) => own(
      PartSlot.neck,
      part.own.containsKey(ch) ? ch : ColorChannel.necklace,
    );
    final main = of(ColorChannel.necklace), second = of(ColorChannel.pendant);
    final third = of(ColorChannel.metal);
    final ring = name == 'scarfRing', v = p.rowP;
    final knot = name == 'scarfKnot';
    final i = ring || name == 'scarfPoint' || knot ? 0 : int.parse(name[8]);
    final long = ring
        ? 0.0
        : name == 'scarfPoint'
        ? cut.point
        : knot
        ? 0.034
        : cut.ends[i];
    // Along the scarf and across it, metres.
    final along = ring ? p.col / s : v * long;
    final across = ring
        ? v * 0.13
        : name == 'scarfPoint'
        ? p.col * cut.across(v) + 0.09
        : (p.col + 1) * cut.wide / 2;
    var l = ring
        ? 1.06 - 0.42 * rSmooth(0.6, 1, v) - 0.35 * rSmooth(0.2, 0, v)
        : 1 - 0.4 * rSmooth(0.09, 0, v) - 0.16 * rSmooth(0.7, 1, p.col.abs());
    if (knot) l = 1.08 - 0.35 * v - 0.3 * rSmooth(0.5, 1, p.col.abs());
    // (Soft folds along it.)
    final sway = _fbm(along * 9 + i * 5, 3) * 0.05;
    final wave = math.sin((across + sway) * 2 * math.pi / 0.034);
    l += (ring ? 0.13 : 0.07) * wave;
    if (!ring && !knot && w.fringe && name != 'scarfPoint') {
      final left = (1 - v) * long;
      if (left < 0.035) {
        final t = across / 0.0085, n = t.floor(), q = (t - n - 0.5).abs();
        final on = q < 0.33 && left > 0.008 * _hash(n, 5);
        return (_mul(part.own.length > 2 ? third : second, l - 0.5 * q), on);
      }
    }
    if (name == 'scarfPoint') {
      l -= 0.2 * rBell(p.col.abs() - 0.94, 0.05);
    }
    _Rgb c;
    switch (w.stuff) {
      case LowScarfStuff.knit:
        final a = across / 0.0085, y = along / 0.0065;
        final stitch = math.cos(((a % 1.0) - 0.5).abs() * 5 + y * 2 * math.pi);
        l += 0.09 * stitch - 0.13 * rBell((a % 1.0) - 0.02, 0.09);
        c = main;
      case LowScarfStuff.stripes:
        final a = across / 0.0085;
        l += 0.08 * math.cos(a * 2 * math.pi);
        final n = (along / 0.034).floor() % 4;
        c = switch (n) {
          0 => second,
          2 => third,
          _ => main,
        };
      case LowScarfStuff.plaid:
        final a = (along / 0.07) % 1.0, b = (across / 0.05) % 1.0;
        final band = (a < 0.4 ? 0.45 : 0.0) + (b < 0.4 ? 0.45 : 0.0);
        c = _mix(main, second, band);
        final line = math.max(rBell(a - 0.7, 0.03), rBell(b - 0.7, 0.04));
        c = _mix(c, third, 0.85 * line);
        l += 0.05 * math.sin((along + across) * 2600);
      case LowScarfStuff.winter:
        // (Rows of peaks, of crosses and of small checks, knitted in.)
        const k = 0.0062;
        final x = (across / k).floor(), row = (along / k).floor() % 24;
        final at = switch (row) {
          0 || 13 => third,
          2 || 3 || 4 || 5 || 6 => (x % 8 - 4).abs() == row - 2 ? second : main,
          7 || 8 => (x % 8 - 4).abs() == 8 - row ? third : main,
          10 || 11 => (x + row).isEven ? second : main,
          15 ||
          16 ||
          17 ||
          18 ||
          19 => (x % 6 - 2).abs() == (row - 17).abs() ? second : main,
          21 || 22 => x % 3 == 0 ? third : main,
          _ => main,
        };
        c = at;
        l += 0.07 * math.cos(along / k * 2 * math.pi);
      case LowScarfStuff.bands:
        final q = ((along + across * 0.8) / 0.044) % 1.0;
        c = q < 0.42 ? second : main;
        if (q > 0.62 && q < 0.72 || q > 0.82 && q < 0.9) c = third;
        l += 0.14 * rSmooth(0.4, 1, wave);
      case LowScarfStuff.silk:
        // (Its own print: curled drops in rows, dots between.)
        final gx = along / 0.036, row = gx.floor();
        final x = gx - row - 0.5,
            y = (across / 0.036 + 0.5 * (row % 2)) % 1 - 0.5;
        final r = math.sqrt(x * x + y * y), t = math.atan2(y, x);
        final edge = 0.12 + 0.24 * math.pow(0.5 + 0.5 * math.cos(t - 0.8), 2);
        c = r < edge ? second : main;
        if (x.abs() + y.abs() > 0.9) c = third;
        l += 0.12 * rSmooth(0.5, 1, wave);
      case LowScarfStuff.dots:
        final gx = along / 0.02, row = gx.floor();
        final x = gx - row - 0.5,
            y = (across / 0.02 + 0.5 * (row % 2)) % 1 - 0.5;
        c = x * x + y * y < 0.075 ? second : main;
      case LowScarfStuff.fluffy:
        final n =
            0.6 * _noise(along * 420, across * 300) +
            0.5 * _noise(along * 120 + 9, across * 90);
        l += 0.5 * (n - 0.55);
        c = _mix(main, second, rSmooth(0.55, 0.85, n) * 0.7);
    }
    return (_mul(c, l), true);
  }
}
