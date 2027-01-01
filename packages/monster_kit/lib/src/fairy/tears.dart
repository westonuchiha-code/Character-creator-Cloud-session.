part of 'paint.dart';

/// Where each fairy top is worn through, and how its stuff frays there.
/// Places are [a] round her (0 in front, her left over 0, in radians) and
/// [h] over her waist (metres of the full-sized figure).
extension _Tears on FairyPaint {
  /// A rip from ([a0], [h0]) to ([a1], [h1]), [wide] at its middle: over 0
  /// inside it, by how far.
  static double _rip(
    double a,
    double h,
    double a0,
    double h0,
    double a1,
    double h1,
    double wide,
  ) {
    const k = 0.13;
    final (d, t) = _offLine(a * k, h, a0 * k, h0, a1 * k, h1);
    final jag = 0.55 + 0.9 * _noise(a * 9 + 50, h * 60 + 50, 91);
    return wide * math.sqrt(math.max(0, 4 * t * (1 - t)) + 0.04) * jag - d;
  }

  /// Gone from the top edge down, [deep] at [a0], over [wide] radians.
  static double _bite(
    double a,
    double edge,
    double a0,
    double deep,
    double wide,
  ) {
    var d = (a - a0).abs();
    if (d > math.pi) d = 2 * math.pi - d;
    if (d >= wide) return -1;
    final q = d / wide;
    return deep * (1 - q * q) * (0.6 + 0.7 * _noise(a * 14 + 50, 2, 92)) - edge;
  }

  /// How far inside a tear of her top the place is (below 0: how far off).
  double _tornTop(double a, double h, double edge) {
    double rip(double a0, double h0, double a1, double h1, double w) =>
        _rip(a, h, a0, h0, a1, h1, w);
    double bite(double a0, double deep, double w) =>
        _bite(a, edge, a0, deep, w);
    final at = switch (spec.clothes) {
      // (A petal pulled off at her back, one split at her right side.)
      'petal' => [
        bite(2.3, 0.13, 0.6),
        rip(-1.3, 0.1, -1.75, -0.04, 0.02),
        rip(0.3, 0.035, 0.85, -0.035, 0.014),
      ],
      // (Burst down its right side; a corner hanging open behind.)
      'corset' => [
        rip(-1.45, 0.16, -1.7, -0.06, 0.018),
        rip(1.95, 0.02, 2.7, -0.03, 0.014),
        bite(-2.5, 0.07, 0.35),
      ],
      // (Broken away under her left arm.)
      'bark' => [
        bite(1.9, 0.15, 0.5),
        rip(1.5, 0.05, 0.95, -0.05, 0.014),
        rip(-2.6, 0.13, -2.1, 0.02, 0.016),
      ],
      // (One shoulder gone, a band missing behind.)
      'shell' => [
        bite(-1.7, 0.17, 0.75),
        rip(2.0, 0.07, 3.0, 0.05, 0.02),
        rip(0.8, -0.02, 1.5, -0.045, 0.012),
      ],
      'moss' => [bite(-2.2, 0.16, 0.7), rip(1.35, 0.06, 1.8, -0.05, 0.03)],
      // (Turns come loose, at her left and lower at her right.)
      'silk' => [
        rip(1.15, 0.055, 2.4, 0.03, 0.02),
        rip(-0.85, -0.03, -1.8, -0.055, 0.016),
        bite(-2.3, 0.1, 0.5),
      ],
      'feather' => [
        bite(2.6, 0.11, 0.6),
        rip(-1.3, 0.09, -1.9, 0.0, 0.034),
        rip(0.75, 0.0, 1.5, -0.05, 0.02),
      ],
      // (A seam opened at her right; a patch gone at her back.)
      'scraps' => [
        rip(-1.5, 0.15, -1.38, -0.05, 0.015),
        rip(2.2, 0.06, 2.55, 0.05, 0.04),
        bite(1.3, 0.05, 0.3),
      ],
      // (Chipped at one shoulder, a plate knocked out of her side.)
      'beetle' => [
        bite(1.5, 0.08, 0.45),
        rip(-1.5, 0.03, -1.95, 0.0, 0.032),
        rip(2.5, 0.1, 2.8, 0.05, 0.018),
        rip(-0.35, 0.015, -0.8, -0.045, 0.015),
      ],
      'cone' => [
        rip(1.3, 0.07, 1.65, -0.03, 0.03),
        bite(-2.6, 0.12, 0.45),
        rip(-1.15, -0.03, -1.4, -0.05, 0.016),
      ],
      // (One long slash round her right side.)
      _ => [rip(-0.75, 0.065, -2.3, -0.045, 0.02), bite(2.5, 0.15, 0.65)],
    };
    return at.reduce(math.max);
  }

  /// Her chest, her seat and between her legs stay covered whatever is
  /// torn: what would show there is lining.
  bool _private(Vector3 p, double a) {
    final b = spec.figure.bind;
    final sh = b['upperArmL']!.y, leg = b['upperLegL']!.y;
    if (p.y < leg + (a.abs() > 1.3 ? 0.105 : 0.08)) {
      // (But a breeches' leg, down its outer side.)
      final low = leg - 0.125 - p.y;
      return low < 0 || p.x.abs() < b['upperLegL']!.x + 0.35 * low;
    }
    return a.abs() < 1.35 &&
        p.y > sh - 0.235 &&
        !(p.y > sh - 0.03 && a.abs() > 0.6);
  }

  /// How far inside a tear [p] is (over 0: gone; below: how far off it),
  /// and whether lining shows there, not skin. [edge]: under the top of
  /// her clothes.
  (double, bool) _holed(Vector3 p, double a, double edge) {
    final b = spec.figure.bind;
    final leg = b['upperLegL']!.y, h = p.y - b['spine']!.y;
    final private = _private(p, a);
    if (p.y < leg - 0.125 && spec.skirt == 'breeches') {
      return (_tornLeg(p), private);
    }
    final x = a * 15, y = edge * 100;
    var g = -1.0;
    switch (spec.clothes) {
      case 'feather' || 'cone':
        // Whole feathers and scales go, and some where nothing else is.
        if (edge < 0) break;
        final (w, v) = spec.clothes == 'cone' ? (6.2, 4.4) : (5.2, 4.6);
        final row = (y / v).floor();
        final shift = (row % 2) * 0.5;
        final i = (x / w + shift).floor();
        final ca = (i + 0.5 - shift) * w / 15, cy = (row + 0.5) * v / 100;
        g = _tornTop(ca, h + edge - cy, cy) + 0.004;
        if (_hash(i + 60, row, 77) > 0.9) g = math.max(g, 0.01);
      case 'beetle' || 'bark':
        // Broken along its own cracks.
        final s = spec.clothes == 'beetle' ? 0.32 : 0.55;
        final crack = _crack(x * s + 40, y * s * 0.8 + 40, 78);
        g = _tornTop(a, h, edge) + 0.010 * (_noise(x * 1.1 + 60, y, 79) - 0.5);
        if (g > -0.03 && g <= 0 && crack < 0.05) g = -0.0005;
      default:
        g =
            _tornTop(a, h, edge) +
            0.008 * (_noise(x * 2.2 + 90, y * 2.2 + 20, 79) - 0.5);
    }
    // Threads left across it.
    if (g > 0.001 && !private) {
      final line = switch (spec.clothes) {
        'silk' => (y * 0.55 + x * 0.12 + 0.5 * math.sin(x * 0.7)) % 1 < 0.14,
        'scraps' => (x * 0.5 + y * 0.18) % 1 < 0.1 && g < 0.02,
        'corset' => (y * 0.45 + 0.3 * math.sin(x * 1.3)) % 1 < 0.13,
        'ink' => (x * 0.8) % 1 < 0.16 && g < 0.006,
        _ => false,
      };
      if (line) g = -0.0005;
    }
    return (g, private);
  }

  /// Tears in a breeches' legs: her left ends higher and in rags, her
  /// right is worn through at the thigh and slit at its side.
  double _tornLeg(Vector3 p) {
    final hip = spec.figure.bind['upperLegL']!;
    final up = p.y - (hip.y - 0.235);
    final a = math.atan2(p.x.abs() - hip.x, p.z);
    final jag = _noise(a * 5 + 30, p.x > 0 ? 1 : 5, 93);
    if (p.x > 0) {
      final thread = _noise(a * 26 + 90, 3, 94) > 0.62 ? 0.02 : 0.0;
      return 0.022 + 0.05 * jag - thread - up;
    }
    final slit = 0.011 * (1 - up / 0.1) - ((a - 1.9) * 0.085).abs();
    final d = math.sqrt(
      math.pow((a - 0.75) * 0.08, 2) + math.pow((up - 0.068) * 1.3, 2),
    );
    return [
      0.024 * (0.7 + 0.6 * jag) - d,
      up < 0.1 ? slit : -1.0,
      0.012 * jag - up,
    ].reduce(math.max);
  }

  /// What is at a torn place of her top: [whole] as it was, at [g] (see
  /// [_holed]); her skin [bare], or lining, in the tear.
  int _frayed(int whole, int bare, double g, bool lined, Vector3 p, double a) {
    final cloth = _c('cloth');
    if (g > 0) {
      if (!lined) return _lift(bare, -0.34 * _soft(0.012, 0, g));
      // (The lining: plain dark weave.)
      final weave = clothAt(
        'taffeta_smooth',
        (a * 130).floor(),
        (p.y * 900).floor(),
      );
      return _lift(
        mixColor(cloth, 0xFF2A2226, 0.62),
        (weave ?? 0) * 0.3 - 0.26 * _soft(0.01, 0, g),
      );
    }
    switch (spec.clothes) {
      case 'silk':
        return g > -0.004 ? _lift(whole, 0.14) : whole;
      case 'scraps' || 'corset':
        // (Frayed pale along the edge.)
        if (g < -0.008) return whole;
        final hair = _noise(a * 90 + 300, p.y * 300, 95);
        return _lift(whole, hair > 0.5 ? 0.3 : -0.22);
      case 'beetle':
        if (g > -0.005) return _lift(mixColor(cloth, _white, 0.45), 0.05);
        return g > -0.009 ? _lift(whole, -0.5) : whole;
      case 'bark':
        if (g > -0.006) return _lift(mixColor(cloth, 0xFFC8A878, 0.5), 0.05);
        return g > -0.01 ? _lift(whole, -0.4) : whole;
      default:
        return g > -0.005 ? _lift(whole, -0.4) : whole;
    }
  }

  /// Whether a torn sleeve is gone at [t] down her arm and [a] round it
  /// ([left]: which): one worn much more than the other.
  bool _sleeveGone(double t, double a, bool left) {
    final jag = _noise(a * 4 + 30, left ? 1 : 7, 96);
    final hole = 0.6 * _noise(a * 3 + 40, t * 14, left ? 97 : 98);
    switch (spec.clothes) {
      case 'scraps':
        return left ? t > 0.2 + 0.26 * jag : t > 0.56 + 0.1 * jag || hole > 0.5;
      case 'silk':
        // (Unwound from her right wrist; single turns gone at her left.)
        final turn = (t * 6 + a / (2 * math.pi)).floor();
        return left
            ? _hash(turn + 20, 3, 99) > 0.72
            : t > 1.05 + 0.5 * jag || _hash(turn + 20, 5, 99) > 0.85;
      default:
        // (Beetle: one guard broken off short, the other chipped.)
        final chip = _noise(a * 2.2 + 30, 4, 90);
        return left ? t > 0.36 + 0.07 * chip : t > 0.1 + 0.14 * chip;
    }
  }

  /// How much is left of one of a torn skirt's feathers, fronds or plates
  /// (the [i]th of [n] round her): some gone, the others worn down to
  /// [least] and more, most at one side.
  double _left(int i, int n, double least) {
    if (!spec.clothTorn) return 1;
    final u = (i + 0.5) / n;
    // (Those of a long back hang on close together, or what is seen of
    // them between her legs would look like scraps.)
    if (least >= 0.8 && math.min(u, 1 - u) < 0.16) return 0.93 + 0.07 * least;
    if (_hash(i + 3, n, 20) > 0.8) return 0;
    final d = (u - 0.3).abs();
    final side = 0.25 * _soft(0.3, 0, math.min(d, 1 - d));
    return least + (1 - least) * _hash(i, n, 21) * (1 - side);
  }

  /// A torn skirt's [c] at ([u], [v]): worn by its stuff, in places of its
  /// own, one side more than the other.
  int _ripped(int c, double u, double v) {
    // (Those go one by one: see [_left].)
    if (const {'plumes', 'moss', 'plates'}.contains(spec.skirt)) return c;
    final k = fairyType
        .slot('skirt')!
        .options
        .indexWhere((o) => o.id == spec.skirt);
    // The hem: short at one side, three rips up it, each its own; and one
    // or two holes.
    (double, double) torn(double x, double y) {
      double off(double at) {
        final d = (x - at).abs() % 1;
        return math.min(d, 1 - d);
      }

      var hem = 1 - 0.34 * _soft(0.3, 0, off(0.15 + 0.7 * _hash(k, 1, 61)));
      for (var i = 0; i < 3; i++) {
        final at = _hash(k, i, 62), wide = 0.03 + 0.06 * _hash(k, i, 63);
        final deep = 0.3 + 0.42 * _hash(k, i, 64);
        hem = math.min(hem, 1 - deep * (1 - off(at) / wide));
      }
      var g = y - hem;
      for (var i = 0; i < 2; i++) {
        final dx = off(_hash(k, i, 65)) / (0.018 + 0.022 * _hash(k, i, 66));
        final dy = (y - 0.4 - 0.3 * _hash(k, i, 67)) / 0.11;
        g = math.max(g, 0.1 * (1 - math.sqrt(dx * dx + dy * dy)));
      }
      return (g, hem);
    }

    if (spec.skirt == 'cap') {
      // Whole scales, each left one with its own round end.
      bool gone(int row, int i) =>
          row > 2 &&
          (torn((i + 0.5 - (row % 2) * 0.5) / 26, (row + 0.5) / 11).$1 > 0 ||
              _hash(i % 26 + 9, row, 68) > 0.93);
      final row = (v * 11).floor();
      final w = u * 26 + (row % 2) * 0.5, i = w.floor();
      if (gone(row, i)) return 0;
      final s = (w - i - 0.5) * 2, t = v * 11 - row;
      if (t < 0.9 - 0.5 * s * s) return c;
      // (Past that end the next row's shows, if it is there.)
      final j = (u * 26 + ((row + 1) % 2) * 0.5).floor();
      return gone(row + 1, j) ? 0 : c;
    }
    var (g, hem) = torn(u, v);
    final fine = spec.skirt == 'bell' || spec.skirt == 'petal' ? 0.03 : 0.07;
    g += fine * (_noise(u * 60, v * 9, 69) - 0.5);
    // Threads hang on past the edge.
    const woven = {'rags', 'strips', 'web', 'patch', 'train'};
    if (woven.contains(spec.skirt)) {
      final n = (u * 150).floor();
      final long = 0.03 + 0.14 * _hash(n, k, 60);
      if (v > 0.2 && _hash(n, 7, 59) > 0.72 && v < hem + long && g < 0.2) {
        return g > 0 ? _lift(c, spec.skirt == 'web' ? 0.1 : -0.1) : c;
      }
    }
    if (g > 0) return 0;
    if (g < -0.02) return c;
    return switch (spec.skirt) {
      'patch' || 'rags' => _lift(c, 0.2),
      'bell' || 'petal' || 'leaves' => mixColor(c, 0xFF6A4A2A, 0.6),
      _ => _lift(c, -0.35),
    };
  }
}
