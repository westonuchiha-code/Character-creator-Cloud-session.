part of 'ps2_paint.dart';

// The funny hats: their cloths, and the pieces that stand on them
// (`ps2_hat_pieces.dart`).

extension _PiecePaint on _Ps2Painter {
  _Rgb _pieceAt(_At p, double l) {
    final cut = m.hat!.pieces[int.parse(p.sheet.name.substring(5))];
    // (Round it from its top, along it.)
    final a = p.col % 360, t = p.rowP;
    final c = _hatColor(cut.color);
    switch (cut.stuff) {
      case LowPieceStuff.cloth || LowPieceStuff.halves:
        l += 0.12 * (_noise(a * 0.03, t * 9) - 0.5);
        final half = cut.stuff == LowPieceStuff.halves && a > 180;
        l -= cut.stuff == LowPieceStuff.halves
            ? 0.2 * rBell(math.min(a, (a - 180).abs()), 7)
            : 0;
        return _mul(half ? _hatColor(cut.second) : c, l);
      case LowPieceStuff.bell:
        if ((t - 0.55).abs() < 0.05) return _mul(c, 0.35);
        return _mix(_mul(c, l * 0.9), (1, 1, 1), 0.6 * rBell(p.ny - 0.6, 0.18));
      case LowPieceStuff.eye:
        // (Its pole looks forward: rings round that.)
        if (t < 0.24) return const (0.06, 0.06, 0.08);
        if (t < 0.52) return _mul(const (0.97, 0.97, 0.95), l);
        return _mul(c, l);
      case LowPieceStuff.gloss:
        return _mix(_mul(c, l * 0.92), (
          1,
          1,
          1,
        ), 0.45 * rBell(p.ny - 0.65, 0.16));
      case LowPieceStuff.scales:
        // Its back dark, its belly pale; the mouth; an eye each side.
        final down = (a > 180 ? 360 - a : a) / 180;
        final x = a / 24, y = t * 16;
        final row = y.floor();
        final dx = (x + 0.5 * (row % 2)) % 1.0 - 0.5, dy = y - row;
        final scale = math.sqrt(dx * dx + dy * dy);
        l += 0.12 * rBell(scale - 0.75, 0.14) - 0.1 * rBell(scale - 0.95, 0.1);
        var skin = _mix(c, _hatColor(cut.second), rSmooth(0.3, 0.72, down));
        final blotch = _noise(t * 19, down * 7);
        if (blotch > 0.62 && down < 0.7) skin = _mul(skin, 0.62);
        if (t > 0.97) return const (0.36, 0.1, 0.11);
        if (t > 0.9) return _mul(_mix(skin, (1, 1, 0.9), 0.3), l);
        final eye = math.sqrt(
          math.pow((t - 0.72) * 2.6, 2) + math.pow((down - 0.34) * 1.7, 2),
        );
        if (eye < 0.055) return const (0.04, 0.04, 0.05);
        if (eye < 0.12) return const (0.95, 0.76, 0.24);
        // (The gill.)
        l -= 0.35 * rBell(t - 0.46 - 0.1 * math.sin(down * math.pi), 0.014);
        return _mul(skin, l);
      case LowPieceStuff.fin:
        final ray = math.sin(t * 60);
        return _mul(_mix(c, _hatColor(cut.second), 0.4 + 0.35 * ray), l);
      case LowPieceStuff.taco:
        // Its shell, folded over the head; what is in it, along the top.
        if (cut.color == 0) {
          l += 0.2 * (_fbm(a * 0.06, t * 24) - 0.5);
          if (_noise(a * 0.21, t * 38) > 0.76) l -= 0.13;
          l += 0.1 * rBell((a > 180 ? 360 - a : a) - 30, 9);
          return _mul(c, l);
        }
        final n = _noise(a * 0.11 + 3, t * 27);
        final curl = 0.8 + 0.4 * _noise(a * 0.3, t * 70);
        if (n > 0.66) return _mul(_hatColor(2), l * curl);
        if (n > 0.44) return _mul(const (1, 0.78, 0.2), l * curl);
        if (n < 0.2) return _mul(const (0.42, 0.22, 0.12), l * curl);
        return _mul(_hatColor(1), l * curl);
    }
  }

  // The funny hats' own cloths.
  _Rgb _funnyAt(LowHatLook look, _At p, double deg, double t, double l) {
    final name = p.sheet.name;
    final arc = deg * math.pi / 180 * 0.085 * s;
    final brim = name == 'brim', under = name == 'under';
    if (under) l = 0.74;
    if (name == 'crown' && t < -2) return _mul(_hatColor(0), 0.4);
    // Panels from the top down.
    double seam(int n) {
      final u = (deg / 360 * n + 100.0) % 1.0;
      return math.min(u, 1 - u) * 2 * math.pi / n * 0.09;
    }

    int panel(int n) => (deg / 360 * n + 100).floor() % n;
    switch (look.stuff) {
      case LowHatStuff.jester:
        l += 0.1 * (_noise(deg * 0.05, t * 3) - 0.5);
        if (t < 0.3) {
          l -= 0.2 * rBell(t - 0.3, 0.05);
          return _mul(_hatColor(2), l);
        }
        l -= 0.2 * rBell(seam(6), 0.002);
        return _mul(_hatColor(panel(6) % 3), l);
      case LowHatStuff.panels:
        if (brim || under) {
          l -= brim ? 0.09 * rBell((t * 6) % 1.0 - 0.5, 0.14) : 0;
          return _mul(_hatColor(1), l);
        }
        l -= 0.2 * rBell(seam(6), 0.0018);
        l += 0.05 * (_noise(arc * 300, p.y * 300) - 0.5);
        return _mul(_hatColor((panel(6) + 1) % 3), l);
      case LowHatStuff.melon:
        // (The rind's pale edge, where it is cut.)
        if (t < 0.045) return _mul(const (0.93, 0.96, 0.78), l);
        final jag = 13 * (_noise(p.y * 90, deg * 0.02) - 0.5);
        final u = ((deg + jag) / 30 + 100) % 1.0;
        final stripe = (u - 0.5).abs();
        final mottle = _fbm(deg * 0.11, p.y * 60);
        final pale = rSmooth(0.24, 0.16, stripe) * (0.55 + 0.8 * mottle);
        l += 0.12 * rBell(p.ny - 0.6, 0.15);
        return _mul(
          _mix(_hatColor(0), _hatColor(1), pale.clamp(0.0, 1.0)),
          l + 0.06 * (mottle - 0.5),
        );
      case LowHatStuff.frog:
        l -= name == 'crown' ? 0.18 * rBell(t - 0.03, 0.05) : 0;
        l -= brim ? 0.1 * rBell((t * 6) % 1.0 - 0.5, 0.14) : 0;
        l += 0.1 * (_fbm(arc * 40, p.y * 40) - 0.5);
        if (name == 'crown') {
          final y = t - 0.62 - 0.0002 * deg * deg;
          if (deg.abs() < 40 && y.abs() < 0.035) {
            return _mul(_hatColor(2), 0.95);
          }
          for (final side in const [-40.0, 40.0]) {
            if ((deg - side).abs() < 4 && (y - 0.02).abs() < 0.09) {
              return _mul(_hatColor(2), 0.95);
            }
            final cheek = math.sqrt(
              math.pow((deg - side * 1.3) / 9, 2) +
                  math.pow((y + 0.14) / 0.13, 2),
            );
            if (cheek < 1) return _mul(_hatColor(1), l);
          }
        }
        return _mul(_hatColor(0), l);
      case LowHatStuff.trucker:
        if (brim || under) {
          l -= brim ? 0.09 * rBell((t * 6) % 1.0 - 0.5, 0.14) : 0;
          return _mul(_hatColor(1), l);
        }
        l -= 0.18 * rBell(deg.abs() - 72, 1.6);
        if (deg.abs() > 72) {
          final a = (arc / 0.0065) % 1.0 - 0.5, b = (p.y / 0.0065) % 1.0 - 0.5;
          return _mul(_hatColor(1), a * a + b * b < 0.09 ? l * 0.55 : l);
        }
        if (look.badge) {
          // A sewn patch: hills, a sun over them.
          final x = arc / (0.036 * s), y = (t - 0.66) / 0.42;
          final d = math.max(x.abs(), y.abs());
          if (d < 1.1 && d > 0.95) return _mul(_hatColor(1), l * 0.9);
          if (d <= 0.95) {
            final hill = math.max(
              0.35 - (x + 0.35).abs() * 1.2,
              0.05 - (x - 0.42).abs() * 0.9,
            );
            if (y < hill) return _mul(_hatColor(2), l);
            final r = math.sqrt(math.pow(x - 0.35, 2) + math.pow(y - 0.42, 2));
            return _mul(
              r < 0.27 ? const (1, 0.8, 0.25) : const (0.97, 0.95, 0.9),
              l,
            );
          }
        }
        return _mul(_hatColor(0), l);
      case LowHatStuff.topper:
        l += 0.1 * (_noise(deg * 0.05, p.y * 40) - 0.5);
        if (brim || under) return _mul(_hatColor(0), l);
        final h = (p.y - f.chinY) / f.headH + 0.06 * math.cos(deg / 57.3);
        final u = (h - 0.7) / 0.17;
        l -= 0.16 * rBell(math.min(u % 1.0, 1 - u % 1.0), 0.07);
        return _mul(_hatColor(u.floor().isEven ? 1 : 0), l);
      case LowHatStuff.toadstool:
        if (under) {
          l = 0.86 - 0.24 * rBell((deg / 6 + 60) % 1.0 - 0.5, 0.16);
          return _mul(_hatColor(1), l);
        }
        // (Knitted in rows; round spots of the second colour sewn on.)
        final out = brim ? t : 0.0;
        l += 0.07 * math.cos((brim ? t * 8 : p.y / 0.0085) * 2 * math.pi);
        l += 0.05 * math.cos(deg * 1.4);
        if (brim && t > 0.9) return _mul(_hatColor(1), l);
        for (final (at, h, r) in const [
          (18.0, 0.55, 0.026), (-48.0, 0.85, 0.03), (75.0, 1.0, 0.027), //
          (128.0, 0.5, 0.03), (-112.0, 0.45, 0.026), (175.0, 0.95, 0.03), //
          (-12.0, 1.35, 0.022), (-150.0, 1.3, 0.022), (100.0, 1.5, 0.018), //
          (45.0, -0.5, 0.026), (-25.0, -0.45, 0.02), (-85.0, -0.55, 0.027), //
          (150.0, -0.5, 0.027), (-150.0, -0.5, 0.024), (98.0, -0.4, 0.02),
        ]) {
          final far = brim ? 0.085 + 0.09 * out : 0.095 * (1 - 0.35 * t);
          var dd = (deg - at).abs();
          if (dd > 180) dd = 360 - dd;
          final x = dd * math.pi / 180 * far;
          final y = brim ? (-h - out) * 0.09 : (h - t) * 0.09;
          if (brim != h < 0) continue;
          final d = math.sqrt(x * x + y * y);
          if (d < r) return _mul(_hatColor(1), l + 0.08);
          if (d < r + 0.004) l -= 0.2;
        }
        return _mul(_hatColor(0), l);
      case _:
        // Long shaggy fur, standing out all round.
        final clump = (arc / 0.012 + 1.8 * _noise(arc * 60, p.y * 24)).floor();
        final run = p.y / 0.036 + 5 * _hash(clump, 3);
        final n = run.floor() + clump * 13;
        final hair = _noise(arc * 460 + n * 7, p.y * 30 + n);
        final k = (0.15 + 0.85 * (1 - run % 1.0)) * (0.45 + 0.75 * hair);
        return _mul(
          _mix(_hatColor(0), _hatColor(1), (k * 1.1 - 0.25).clamp(0.0, 1.0)),
          (l * (0.62 + 0.5 * k)).clamp(0.3, 1.15),
        );
    }
  }
}
