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
      case LowPieceStuff.bands:
        l += 0.14 * (_noise(a * 0.03, t * 9) - 0.5);
        final band = t * 9, seam = math.min(band % 1, 1 - band % 1);
        l -= 0.1 * rBell(seam, 0.08);
        return _mul(band.floor().isEven ? c : _hatColor(cut.second), l);
      case LowPieceStuff.towel:
        final fold = (a / 72 + t * 2.2) % 1.0;
        l += 0.2 * (_noise(a * 1.1, t * 70) - 0.5);
        l -= 0.26 * rBell(math.min(fold, 1 - fold), 0.09);
        return _mul(c, l);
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
      case LowPieceStuff.fluff:
        final n = 0.6 * _noise(a * 0.5, t * 26) + 0.5 * _noise(a * 0.16, t * 9);
        return _mul(
          _mix(c, _hatColor(cut.second), rSmooth(0.45, 0.85, n)),
          l * (0.72 + 0.45 * n),
        );
      case LowPieceStuff.cord:
        return _mul(c, l * (0.85 + 0.2 * math.sin(t * 150)));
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
      case LowHatStuff.hard:
        final shine = 0.42 * rBell(p.ny - 0.62, 0.13);
        if (under) return _mul(_hatColor(0), l);
        if (name == 'crown') {
          // Three ribs from front to back, a mark on the front.
          final x = math.sin(deg / 57.3) * (2.1 - t).clamp(0.0, 1.4);
          if (t > 0.35) {
            for (final at in const [-0.42, 0.0, 0.42]) {
              final d = x - at;
              l +=
                  0.2 * rBell(d + 0.02, 0.035) -
                  0.26 * rBell(d.abs() - 0.09, 0.025);
            }
          }
          l -= 0.3 * rBell(t - 0.04, 0.05);
          final mark = _box(
            arc,
            p.y - f.chinY - 0.92 * f.headH,
            0,
            0,
            0.014,
            0.01,
          );
          if (deg.abs() < 40 && mark < 0) return _mul(_hatColor(1), l);
        } else {
          l += 0.1 * rSmooth(0.85, 1, t) - 0.2 * rSmooth(0.16, 0, t);
        }
        return _mix(_mul(_hatColor(0), l), (1, 1, 1), shine);
      case LowHatStuff.uniform:
        if (brim || under) {
          final gleam = brim
              ? 0.5 * rBell(t - 0.55 + deg * deg / 9000, 0.12)
              : 0.0;
          return _mix(_mul(_hatColor(1), l), (1, 1, 1), gleam);
        }
        final high = ((p.y - f.chinY) / f.headH - m.hatLine(deg)) / 0.13;
        l += 0.05 * (_fbm(arc * 50, p.y * 50) - 0.5);
        if (look.badge) {
          // (Its own made-up badge: a shield in a ring of leaves.)
          final x = arc, y = p.y - f.chinY - (m.hatLine(0) + 0.15) * f.headH;
          final r = math.sqrt(x * x + y * y);
          final leaf = 0.0165 + 0.002 * math.cos(math.atan2(y, x) * 14);
          if (deg.abs() < 40 && r < leaf) {
            final lit = 0.75 + 14 * y + 0.3 * rBell(r - 0.0105, 0.002);
            return _mul(r < 0.0085 ? _hatColor(1) : _hatColor(2), lit);
          }
        }
        if (high < 0.16 && deg.abs() < 78 && look.ribbon) {
          l += 0.12 * math.cos(arc * 1400);
          return _mul(_hatColor(2), l);
        }
        if (high < 1) {
          l -= 0.18 * rBell(high - 1, 0.08);
          return _mul(_hatColor(1), l + 0.03);
        }
        l -= 0.22 * rBell(t - 1.02, 0.03);
        return _mul(_hatColor(0), l);
      case LowHatStuff.pleated:
        final high = ((p.y - f.chinY) / f.headH - m.hatLine(deg)) / 0.24;
        if (high < 1) {
          l -= 0.2 * rBell(high - 1, 0.05);
          return _mul(_hatColor(1), l);
        }
        final way = math.cos(deg / 57.3 * 17 + 0.8 * math.sin(p.y * 40));
        final fall = rSmooth(1.95, 1.3, t);
        l += 0.13 * way * fall + 0.2 * (_noise(deg * 0.05, t * 4) - 0.5);
        return _mul(_hatColor(0), l);
      case LowHatStuff.plain:
        l += 0.1 * (_fbm(arc * 36, p.y * 36) - 0.5);
        if (brim || under) {
          if (t > 0.9) return _mul(_hatColor(1), l);
          return _mul(_hatColor(0), l - (brim ? 0.2 * rSmooth(0.14, 0, t) : 0));
        }
        final high = ((p.y - f.chinY) / f.headH - m.hatLine(deg)) / 0.2;
        if (look.badge && deg.abs() < 80) {
          // (A small pin at one side.)
          final x = arc - 0.045, y = p.y - f.chinY - 0.93 * f.headH;
          final r = math.sqrt(x * x + y * y);
          if (r < 0.0085) return _mul(_hatColor(2), 0.8 + 26 * y + 0.2);
        }
        if (look.stripes.isNotEmpty) {
          var n = 0;
          for (final (to, colour) in look.stripes) {
            n = colour;
            if (high / 3 < to) break;
          }
          l -= 0.1 * rBell(high, 0.1);
          return _mul(_hatColor(n), l);
        }
        l -= 0.2 * rBell(seam(2), 0.0018) + 0.2 * rBell(high - 0.04, 0.05);
        return _mul(_hatColor(0), l);
      case LowHatStuff.camo:
        final y = brim || under ? t * 0.06 : p.y;
        l += 0.06 * (_fbm(arc * 60, y * 60) - 0.5);
        if (brim) l -= 0.09 * rBell((t * 6) % 1.0 - 0.5, 0.14);
        if (name == 'crown') {
          l -= 0.2 * rBell(t - 1.03, 0.03) + 0.14 * rBell(t - 0.42, 0.025);
        }
        final c = _photoPrint(LowTopWeave.camo, arc, -y, 0.06, [
          _hatColor(0),
          _hatColor(1),
          _hatColor(2),
          _mix(_hatColor(1), _hatColor(2), 0.5),
        ]);
        return _mul(c, l);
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
      case LowHatStuff.folk || LowHatStuff.cables:
        final rad = deg * math.pi / 180, high = p.y / (0.0068 * s);
        l += 0.05 * (_noise(arc * 260, p.y * 330) - 0.5);
        if (t < 0) {
          l *= 0.76 + 0.28 * (0.5 + 0.5 * math.cos(rad * 40));
          return _mul(_hatColor(0), l);
        }
        l -= 0.25 * rSmooth(0.12, 0, t);
        if (look.stuff == LowHatStuff.cables) {
          // (Two ropes crossing over and under, ribs between them.)
          final u = (deg / 40 + 100.5) % 1.0 - 0.5;
          final turn = p.y / (0.036 * s) * math.pi;
          final one = 0.2 * math.sin(turn), front = math.cos(turn) > 0;
          final d1 = (u - one).abs(), d2 = (u + one).abs();
          final near = front ? d1 : d2, far = front ? d2 : d1;
          final close = rSmooth(1.95, 1.5, t);
          if (u.abs() < 0.36) {
            final h = near < 0.15
                ? 1 - near / 0.15 * 0.55
                : far < 0.15
                ? 0.72 - far / 0.15 * 0.5
                : 0.1;
            l *= 1 - close * (0.36 - 0.42 * h);
          } else {
            l *= 1 - 0.2 * close * rBell(u.abs() - 0.42, 0.03);
          }
          final fleck = _noise(arc * 420, p.y * 420);
          return _mul(
            _mix(_hatColor(0), _hatColor(1), fleck > 0.62 ? 0.55 : 0),
            l,
          );
        }
        // Rows of stitches: lines, and lozenges between them.
        final h = (p.y - f.chinY) / f.headH + 0.11 * (1 - math.cos(rad));
        final row = ((h - 0.86) / 0.024).floor();
        final col = (deg / 5).floor();
        var on = row == 0 || row == 9;
        if (row > 1 && row < 8) {
          final x = (col % 8 - 3.5).abs(), y = (row - 4.5).abs();
          on = x + y < 3.2 && x + y > 1.4 || x > 3 && y < 1;
        }
        l += 0.05 * math.cos(high * 2 * math.pi);
        return _mul(_hatColor(on ? 1 : 0), l);
      case LowHatStuff.boonie:
        l += 0.13 * (_fbm(arc * 34 + 3, p.y * 34) - 0.5);
        if (brim || under) {
          l -= brim ? 0.1 * rBell((t * 6) % 1.0 - 0.5, 0.14) : 0;
          return _mul(_hatColor(0), l);
        }
        final high = ((p.y - f.chinY) / f.headH - m.hatLine(deg)) / 0.2;
        if (high > 0.2 && high < 0.85) {
          // (The webbing: tacked down every so often, bulging between.)
          final u = (deg / 24 + 100) % 1.0;
          final w = (high - 0.52).abs() / 0.32;
          l += 0.16 * math.sin(u * math.pi) - 0.08;
          l -= 0.45 * rBell(math.min(u, 1 - u), 0.05) + 0.2 * rBell(w - 1, 0.2);
          l += 0.05 * math.cos(arc * 1500);
          return _mul(_hatColor(1), l);
        }
        l -= 0.25 * rBell(high - 0.9, 0.05) + 0.2 * rBell(t - 1.0, 0.05);
        for (final side in const [-98.0, -78.0, 78.0, 98.0]) {
          final e = math.sqrt(
            math.pow((deg - side) / 57.3 * 0.085, 2) +
                math.pow((t - 0.74) * 0.07, 2),
          );
          if (e < 0.0032) return _mul(_hatColor(0), 0.35);
          if (e < 0.0055) return _mul(_hatColor(2), l + 0.1);
        }
        return _mul(_hatColor(0), l);
      case LowHatStuff.leopard:
        final y = brim || under ? -t * 0.06 : p.y;
        final tuft = _noise(arc * 260 + 3 * _noise(y * 30, 2), y * 60);
        l *= 0.78 + 0.36 * tuft;
        if (under) return _mul(_hatColor(1), l);
        final gx = arc / 0.03, gy = y / 0.027 + 40;
        final i0 = gx.floor(), j0 = gy.floor();
        var best = 9.0, turn = 0.0, h0 = 0.0;
        for (var i = i0 - 1; i <= i0 + 1; i++) {
          for (var j = j0 - 1; j <= j0 + 1; j++) {
            final x = gx - i - 0.2 - 0.6 * _hash(i, j);
            final z = gy - j - 0.2 - 0.6 * _hash(i + 31, j);
            final d = math.sqrt(x * x + z * z);
            if (d < best) {
              best = d;
              turn = math.atan2(z, x);
              h0 = _hash(i, j + 17);
            }
          }
        }
        best += 0.12 * (tuft - 0.5);
        final gap = math.sin(turn * 2 + h0 * 6) > 0.72;
        if (best > 0.24 && best < 0.42 && !gap) return _mul(_hatColor(1), l);
        if (best <= 0.24) {
          return _mul(_mix(_hatColor(0), _hatColor(2), 0.75), l);
        }
        return _mul(_hatColor(0), l);
      case LowHatStuff.dress:
        l += 0.07 * (_fbm(arc * 60, p.y * 60) - 0.5);
        if (brim || under) {
          if (t > 0.86) return _mul(_hatColor(1), l + 0.04);
          l -= brim ? 0.2 * rSmooth(0.14, 0, t) : 0;
          return _mul(_hatColor(0), l);
        }
        final up = ((p.y - f.chinY) / f.headH - m.hatLine(deg)) / 0.15;
        if (up < 1) {
          l -= 0.16 * rBell((up - 0.5).abs() - 0.5, 0.05);
          l += 0.03 * math.cos(p.y * 2 * math.pi / 0.003);
          if (look.print) {
            // (The ribbon's pattern: leaning bars, dots between.)
            final u = arc / 0.02 + up * 0.8, v = (u % 1.0 - 0.5).abs();
            if (v < 0.16) return _mul(_hatColor(2), l);
          }
          final bow = (deg - 88).abs();
          if (bow < 13) l -= 0.2 * rBell(bow - 12, 1.2) + 0.12 * rBell(bow, 2);
          return _mul(_hatColor(1), l);
        }
        // (Pinched in front on either side, a crease along its top.)
        if (look.badge) {
          l -= 0.17 * rBell(deg.abs() - 36, 17) * rBell(t - 1.35, 0.4);
          l -= 0.24 * rBell(math.sin(deg / 57.3), 0.2) * rSmooth(1.5, 1.8, t);
        }
        return _mul(_hatColor(0), l);
      case LowHatStuff.tweed:
        final u = arc / 0.0145, y = brim || under ? t * 0.04 : p.y;
        final zig = ((u % 1.0) - 0.5).abs() * 0.016;
        final line = ((y + zig) / 0.0055) % 1.0;
        l += 0.1 * (_noise(arc * 300, y * 300) - 0.5);
        l -= 0.22 * rBell(seam(2), 0.0018);
        if (name == 'crown' && t < 0.1) l *= 0.8;
        return _mul(_hatColor(line < 0.45 ? 1 : 0), l);
      case _:
        // Long shaggy fur, standing out all round.
        final sway = 1.6 * _noise(arc * 34, p.y * 18);
        final hair = _noise(arc * 280 + sway * 3, p.y * 22 + 7);
        final tuft = _fbm(arc * 46 + sway, p.y * 30);
        final k = (0.62 * hair + 0.95 * tuft - 0.12).clamp(0.05, 1.15);
        return _mul(
          _mix(_hatColor(0), _hatColor(1), (k * 1.1 - 0.25).clamp(0.0, 1.0)),
          (l * (0.62 + 0.5 * k)).clamp(0.3, 1.15),
        );
    }
  }
}
