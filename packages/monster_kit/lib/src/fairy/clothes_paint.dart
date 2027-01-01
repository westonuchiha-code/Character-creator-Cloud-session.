part of 'paint.dart';

/// The tops past the first four.
const fairyMoreTops = {
  'moss', 'silk', 'feather', 'scraps', 'beetle', 'cone', 'ink', //
};

/// Which skirt each top brings when none is chosen for itself.
const fairySkirtOf = <String, String>{
  'petal': 'petal',
  'corset': 'rags',
  'bark': 'leaves',
  'shell': 'strips',
  'moss': 'moss',
  'silk': 'web',
  'feather': 'plumes',
  'scraps': 'patch',
  'beetle': 'plates',
  'cone': 'cap',
  'ink': 'train',
};

extension _Clothes on FairyPaint {
  /// How high the newer tops come, [a] round her (0 in front, her left
  /// over 0), her shoulders at [sh].
  double _moreNeck(double a, double sh) {
    final front = _soft(1.0, 0.2, a.abs()), back = _soft(1.9, 2.7, a.abs());
    return switch (spec.clothes) {
      // (Over one shoulder.)
      'moss' =>
        sh -
            0.05 +
            0.12 * _soft(0.15, 0.85, math.sin(a)) +
            0.02 * (_noise(a * 11 + 40, 3, 5) - 0.5),
      // (Crossed in front, up to her neck; low behind.)
      'silk' => sh - 0.045 + 0.1 * _soft(0.95, 0.35, a.abs()) - 0.07 * back,
      'feather' => sh - 0.04 + 0.014 * (math.sin(a * 9).abs() - 0.5),
      'scraps' => sh + 0.035 - 0.05 * front,
      'cone' => sh - 0.03 + 0.02 * ((a * 3.5) % 1 - 0.5).abs(),
      'ink' => sh - 0.03 - 0.022 * _soft(0.5, 0.0, a.abs()) - 0.08 * back,
      _ => sh + 0.075,
    };
  }

  /// A piece of cloth or paper of the big people's, one of several, at
  /// ([x], [y]) in hundredths of hers.
  int _scrap(int which, double x, double y) {
    final cloth = _c('cloth'), trim = _c('trim'), wing = _c('wing');
    double weave(String id) =>
        (clothAt(id, (x * 9).floor(), (y * 9).floor()) ?? 0) * 0.4;
    switch (which % 6) {
      case 0: // Denim.
        return _lift(
          mixColor(0xFF3E5472, cloth, 0.3),
          weave('denim_black') + 0.04,
        );
      case 1: // Ticking stripes.
        final s = (x * 0.42) % 1;
        return _lift(
          s < 0.22 || s > 0.42 && s < 0.5 ? cloth : 0xFFDCD2BC,
          weave('taffeta_smooth') - 0.06,
        );
      case 2: // Spotted cotton.
        final i = (x * 0.42).floorToDouble(), j = (y * 0.42).floorToDouble();
        final dx = x * 0.42 - i - 0.5, dy = y * 0.42 - j - 0.5;
        return _lift(
          dx * dx + dy * dy < 0.07 ? 0xFFE8E0CC : trim,
          weave('taffeta_smooth') - 0.08,
        );
      case 3: // Checks.
        final a = (x * 0.3) % 1 < 0.5, b = (y * 0.3) % 1 < 0.5;
        return _lift(
          mixColor(
            wing,
            0xFFE4DAC4,
            a && b
                ? 0.0
                : a || b
                ? 0.5
                : 0.95,
          ),
          weave('taffeta_smooth') - 0.1,
        );
      case 4: // Sacking.
        return _lift(
          mixColor(0xFF9A8260, cloth, 0.15),
          weave('mesh_white') + 0.12 * math.sin(x * 6) * math.sin(y * 6) - 0.05,
        );
      default: // Felt.
        return _lift(
          mixColor(cloth, trim, 0.5),
          0.24 * (_noise(x * 2.4, y * 2.4, 5) - 0.6),
        );
    }
  }

  /// Patches sewn to each other, [x] and [y] in hundredths of hers.
  int _patches(double x, double y, int round) {
    final row = (y / 10.5 + 0.35 * _noise(x * 0.13 + 9, 2, 4)).floor();
    final w = x / 11.875 + 0.47 * (row % 2) + 0.3 * _hash(row, 5, 6);
    final col = w.floor() % round;
    final fx = w - w.floorToDouble();
    final v = y / 10.5 + 0.35 * _noise(x * 0.13 + 9, 2, 4) - row;
    final which = (_hash(col, row, 31) * 5.99).floor();
    var c = _scrap(which, x + col * 5, y + row * 3);
    final near = math.min(
      math.min(fx, 1 - fx) * 11.875,
      math.min(v, 1 - v) * 10.5,
    );
    c = _lift(c, -0.3 * _soft(0.5, 0, near));
    // (Running stitches just inside each edge, in thread.)
    final along = math.min(fx, 1 - fx) * 11.875 < math.min(v, 1 - v) * 10.5
        ? y
        : x;
    if (near > 0.5 && near < 1.05 && (along * 0.75) % 1 < 0.6) {
      c = which == 1 || which == 2 ? 0xFF2A2026 : 0xFFEDE3CE;
    }
    return c;
  }

  /// A shell's shine where it faces [k] (0-1) up: three colours over
  /// each other, as a beetle's back has.
  int _glossy(double k, double grain) {
    final cloth = _c('cloth'), trim = _c('trim');
    var c = mixColor(_lift(cloth, -0.35), cloth, _soft(0, 0.45, k));
    c = mixColor(
      c,
      _lift(mixColor(cloth, trim, 0.4), 0.06),
      _soft(0.45, 0.74, k),
    );
    c = mixColor(c, _lift(cloth, 0.55), 0.75 * _soft(0.86, 0.96, k));
    return _lift(c, grain * 0.12);
  }

  (int, double) _moreDress(Vector3 p, double a, double top) {
    final cloth = _c('cloth'), trim = _c('trim');
    final waist = spec.figure.bind['spine']!.y;
    final form = -0.16 * _soft(0.1, 0.0, (p.y - waist).abs());
    final edge = top - p.y;
    // (Round her, in hundredths: about 95 at the widest.)
    final x = a * 15, y = (top - p.y) * 100;
    switch (spec.clothes) {
      case 'moss':
        // Tufts hanging over each other, small ferns and dots of flower.
        final row = (y / 4.2 + 0.5 * _noise(x * 0.3, 1, 3));
        final i = row.floorToDouble(), v = row - i;
        final tuft = _noise(x * 0.9 + i * 7, i, 8);
        final hair = _noise(x * 3.4, y * 0.5, 4);
        var c = _lift(
          mixColor(cloth, trim, 0.55 * _soft(0.45, 0.75, tuft)),
          0.3 * (hair - 0.5) +
              0.16 * v -
              0.34 * _soft(0.25, 0, v) +
              form +
              0.3 * _grain('leaf', x * 5, y * 5) -
              0.02,
        );
        final cell = (_hash((x / 4).floor(), (y / 5).floor(), 9));
        final dx = x / 4 - (x / 4).floorToDouble() - 0.5;
        final dy = y / 5 - (y / 5).floorToDouble() - 0.5;
        final d = math.sqrt(dx * dx + dy * dy * 1.5);
        if (cell > 0.84 && d < 0.2) {
          c = d < 0.08 ? 0xFFF0D878 : _lift(_c('wing'), 0.15);
        }
        if (edge < 0.014 + 0.014 * _noise(x * 1.4, 1, 8)) c = _lift(c, 0.1);
        return (c, 0);
      case 'silk':
        // Bands wound round her, each a hair off the last, pale and a
        // little see-through at their edges; drops of dew.
        final turn = y / 3.1 + 0.9 * math.sin(a) + 0.35 * math.sin(a * 2 + 1);
        final i = turn.floorToDouble(), v = turn - i;
        final pale = mixColor(0xFFE6E4E2, cloth, 0.28);
        final run = _noise(x * 0.5 + i * 9, v * 7, 6);
        var c = _lift(
          mixColor(pale, trim, 0.22 * _hash(i.toInt() + 40, 1, 4)),
          0.18 * (run - 0.6) - 0.34 * _soft(0.2, 0, v) + form,
        );
        if (_hash((x / 1.6).floor() + 60, i.toInt() + 50, 11) > 0.92 &&
            (v - 0.5).abs() < 0.22 &&
            (x / 1.6 % 1 - 0.5).abs() < 0.3) {
          c = _white;
        }
        if (edge < 0.007) c = _lift(pale, -0.3);
        return (c, 0);
      case 'feather':
        final down = edge < 0.03;
        var c = _featherRow(x / 5.2, y / (down ? 2.6 : 4.6), 7);
        c = _lift(c, form);
        // (A cord under her chest.)
        final w = (p.y - waist - 0.085).abs();
        if (w < 0.008) {
          c = _lift(_c('horn'), ((x * 0.7 + y * 0.9) % 1) < 0.5 ? 0.3 : 0.02);
        }
        return (c, 0);
      case 'scraps':
        var c = _patches(x + 60, y + 3, 99);
        // Buttoned down the front with two of theirs.
        for (final q in const [0.07, 0.15]) {
          final dx = p.x - 0.012, dy = p.y - (waist + q);
          final d = p.z > 0 ? math.sqrt(dx * dx + dy * dy) / 0.0165 : 9.0;
          if (d < 1.15) {
            c = _lift(_c('horn'), d > 0.72 ? 0.28 : 0.08);
            if (d > 1) c = _lift(c, -0.6);
            final hx = dx.abs() - 0.0045, hy = dy.abs() - 0.0045;
            if (hx * hx + hy * hy < 6e-6) c = 0xFF1A1416;
          }
        }
        if (edge < 0.009) c = _lift(c, edge > 0.006 ? -0.35 : 0.05);
        return (_lift(c, form), 0);
      case 'beetle':
        // Two wing cases closed over her chest, plates under them.
        final keel = a.abs() < 1.57 ? a.abs() : math.pi - a.abs();
        final g = _grain('plate', x * 5, y * 4);
        final low = waist + 0.055 + 0.05 * _soft(0.0, 0.9, keel);
        if (p.y > low) {
          final k = 0.5 + 0.5 * math.sin(keel * 2.3 + (p.y - low) * 5 + 0.2);
          var c = _glossy(k, g);
          // (Fine grooves running down.)
          c = _lift(c, -0.16 * _soft(0.16, 0, ((keel * 7) % 1 - 0.5).abs()));
          if (keel < 0.035) c = _lift(cloth, -0.7);
          if (p.y - low < 0.008) c = _lift(c, -0.5);
          if (edge < 0.012) c = _lift(trim, 0.15);
          return (c, 0);
        }
        final q = (low - p.y) * 30;
        final v = q - q.floorToDouble();
        return (
          _lift(_glossy(0.75 - 0.6 * v, g), -0.45 * _soft(0.78, 1, v) - 0.14),
          0,
        );
      case 'cone':
        // A pine cone's scales, each pale at its lip.
        final row = (y / 4.4).floorToDouble();
        final v = y / 4.4 - row;
        final w = x / 6.2 + (row % 2) * 0.5;
        final s = (w - w.floorToDouble() - 0.5) * 2;
        final lip = v - (0.95 - 0.5 * s * s);
        final g = _grain('bark', x * 7, y * 5);
        var c = _lift(
          cloth,
          g * 0.4 +
              0.26 * v -
              0.2 +
              0.1 * (_hash(w.floor() + 30, row.toInt(), 3) - 0.5) +
              form,
        );
        if (lip > -0.2 && lip <= 0) c = mixColor(c, _lift(trim, 0.15), 0.6);
        if (lip > 0) c = _lift(cloth, -0.62);
        return (c, 0);
      default:
        // Ink: a slip of black silk, paler light sliding down it, stars.
        final fold = math.sin(x * 0.5 + 1.2 * math.sin(y * 0.07));
        final sheen = math.pow(math.max(0, fold), 6);
        var c = mixColor(
          _lift(cloth, -0.55 + form),
          trim,
          0.3 * sheen + 0.16 * _soft(6, 0, y),
        );
        final i = (x / 2.2).floor(), j = (y / 2.2).floor();
        if (_hash(i + 70, j, 12) > 0.93) {
          final dx = x / 2.2 - i - 0.5, dy = y / 2.2 - j - 0.5;
          if (dx.abs() * dy.abs() < 0.006 && dx.abs() + dy.abs() < 0.36) {
            c = _lift(_c('wingGlow'), 0.3);
          }
        }
        if (edge < 0.008) c = _lift(trim, 0.1);
        return (c, 0);
    }
  }

  /// Feathers laid over each other, points down ([v] down them).
  int _featherRow(double u, double v, int seed) {
    final row = v.floorToDouble(), t = v - row;
    final w = u + (row % 2) * 0.5;
    final i = w.floor();
    final s = (w - i - 0.5) * 2;
    final tip = t - (1 - 0.5 * s * s);
    // (Past a feather's round end the next row's shows.)
    final under = tip > -0.0;
    final k = _hash(i + 50, row.toInt() + (under ? 1 : 0) + 9, seed);
    final barb = (t * 7 + s.abs() * 2.2) % 1;
    var c = mixColor(_c('cloth'), _c('trim'), k > 0.7 ? 0.5 : 0.12 * k);
    c = mixColor(c, _lift(_c('trim'), 0.1), 0.75 * _soft(0.62, 0.9, t));
    return _lift(
      c,
      (barb < 0.3 ? -0.1 : 0.03) +
          (s.abs() < 0.07 ? 0.2 : 0) -
          0.3 * _soft(0.72, 1, s.abs()) -
          (under ? 0.5 : 0.3 * _soft(-0.07, 0, tip)) -
          0.16 * _soft(0.3, 0, t),
    );
  }

  /// The sleeves some tops have, over her skin [c] at [t] down her arm
  /// (0 shoulder, 1 elbow, 2 wrist) and [a] round it.
  int _sleeve(int c, double t, double a, Vector3 p) {
    switch (spec.clothes) {
      case 'scraps':
        final end = 0.62 + 0.05 * math.sin(a * 2);
        if (t > end) return _lift(c, -0.35 * _soft(0.05, 0, t - end));
        final cloth = _patches(a * 6 + 30, t * 26, 99);
        return _lift(cloth, end - t < 0.05 ? -0.28 : 0);
      case 'silk':
        // (Wound down to her wrist, skin between the turns.)
        if (t > 1.9) return c;
        final turn = t * 6 + a / (2 * math.pi) * 1.0;
        final v = turn - turn.floorToDouble();
        final wide = 0.62 - 0.22 * _soft(0.6, 1.9, t);
        if (v > wide) return _lift(c, -0.25 * _soft(0.1, 0, v - wide));
        final pale = mixColor(0xFFE6E4E2, _c('cloth'), 0.28);
        return _lift(
          pale,
          0.2 * (_noise(a * 2, v * 9, 6) - 0.6) - 0.3 * _soft(0.1, 0, v),
        );
      case 'beetle':
        if (t > 0.42) return _lift(c, -0.3 * _soft(0.06, 0, t - 0.42));
        final v = (t / 0.14) % 1;
        return _lift(
          _glossy(0.8 - 0.6 * v, 0),
          -0.45 * _soft(0.75, 1, v) - 0.1,
        );
      default:
        return c;
    }
  }

  /// Boots, or thread wound up her legs, over her skin [c] at [p].
  int _legwear(int c, Vector3 p, {required bool foot}) {
    final b = spec.figure.bind;
    final knee = b['lowerLegL']!.y;
    final a = math.atan2(p.x.abs() - 0.09, p.z - (foot ? 0.05 : 0));
    if (spec.legs == 'boots') {
      final top = knee - 0.035 - 0.02 * math.cos(a);
      if (p.y > top) return _lift(c, -0.35 * _soft(top + 0.012, top, p.y));
      // (Over her foot the hide runs along it.)
      final g = foot
          ? _grain('leather', p.x * 320, p.z * 320)
          : _grain('leather', a * 40, p.y * 260);
      final hide = mixColor(_c('horn'), 0xFF4A3424, 0.35);
      var out = _lift(hide, g * 0.4 + 0.1 - 0.16 * _noise(a * 3, p.y * 22, 7));
      // (Turned over at the top, laced in front.)
      if (top - p.y < 0.035) {
        out = _lift(
          mixColor(out, _c('trim'), 0.35),
          top - p.y > 0.03 ? -0.5 : 0.1,
        );
      } else if (a.abs() < 0.3 && p.y > 0.05) {
        final q = p.y * 42, t = q - q.floorToDouble();
        final cross = ((a / 0.3 + 1) / 2 - t).abs();
        final other = ((1 - a / 0.3) / 2 - t).abs();
        out = _lift(out, -0.4);
        if (math.min(cross, other) < 0.13) out = _lift(_c('trim'), 0.1);
      }
      if (p.y < 0.014) out = _lift(out, -0.5);
      return out;
    }
    // Wraps.
    final top = knee + 0.09;
    if (p.y > top || foot && p.y < 0.05 && p.z > 0.1) return c;
    final turn = p.y * 21 + a / (2 * math.pi);
    final v = turn - turn.floorToDouble();
    final other = p.y * 21 - a / (2 * math.pi) + 0.4;
    final o = other - other.floorToDouble();
    if (v > 0.42 && o > 0.16) return _lift(c, -0.22 * _soft(0.1, 0, v - 0.42));
    final g = clothAt('mesh_white', (a * 50).floor(), (p.y * 700).floor()) ?? 0;
    return _lift(
      mixColor(_c('trim'), _c('cloth'), o <= 0.16 ? 0.6 : 0.1),
      g * 0.3 - 0.1 - 0.3 * _soft(0.08, 0, v),
    );
  }

  // ------------------------------------------------------- the new skirts

  /// What of the skirt is at ([u] round from behind, [v] down), as its
  /// own picture has it (0: nothing).
  int _newSkirt(double u, double v, int at) {
    final cloth = _c('cloth'), trim = _c('trim');
    switch (spec.skirt) {
      case 'moss':
        // Fern fronds over hanging moss.
        for (final (shift, n, long, dark) in const [
          (0.0, 9, 0.98, 0.0), (0.5, 9, 0.8, 0.16), //
        ]) {
          final w = u * n + shift, i = w.floor() % n;
          final s = (w - w.floorToDouble() - 0.5) * 2;
          final bend = 0.14 * math.sin(v * 5 + i * 2);
          final l = long * (0.8 + 0.2 * _hash(i, n, 7)) * _left(i, n, 0.55);
          if (l < 0.05) continue;
          final t = v / l, x = (s - bend).abs();
          if (t > 1) continue;
          final wide = 1.02 * math.pow(1 - t, 0.55);
          final leaf = (t * 15 + x * 1.3) % 1;
          if (x > 0.07 && (x > wide || leaf > 0.74 && t > 0.2)) continue;
          return _lift(
            mixColor(cloth, trim, 0.1 + 0.2 * _hash(i, 2, 5) + 0.35 * t * t),
            (x < 0.07 ? 0.22 : 0.16 * leaf) -
                0.24 * _soft(0.55, 1, x / wide) -
                dark -
                0.25 * _soft(0.1, 0, v) +
                0.24 * _grain('leaf', u * 300, v * 200),
          );
        }
        final strand = _noise(u * 70, 2, 9), hang = _noise(u * 22, 6, 4);
        if (v > 0.38 + 0.5 * hang * (0.55 + 0.45 * strand)) return 0;
        return _lift(cloth, 0.4 * (_noise(u * 120, v * 9, 3) - 0.5) - 0.3);
      case 'web':
        // Silk gathered at her waist, fraying into a web.
        const n = 16;
        final w = u * n, i = w.floor();
        final s = w - i;
        final pale = mixColor(0xFFE6E4E2, cloth, 0.2);
        final solid =
            0.3 + 0.2 * _noise(u * 13, 3, 5) - 0.06 * _noise(u * 50, 1, 2);
        if (v < solid) {
          final fold = math.sin(u * math.pi * 44 + 2 * _noise(u * 9, v * 2, 3));
          return _lift(
            pale,
            0.12 * fold -
                0.16 -
                0.2 * _soft(0.08, 0, v) +
                0.12 * _noise(u * 150, v * 6, 6),
          );
        }
        // (Threads down, and across between them, sagging.)
        final sag = 0.045 * math.sin(math.pi * s);
        final q = (v + sag - 0.05) * 11.875 + 0.4 * _hash(i, 4, 2);
        final end = 0.8 + 0.2 * _hash((u * n + 0.5).floor() % n, 8, 3);
        final down = math.min(s, 1 - s) < 0.085 && v < end;
        final ring =
            (q - q.floorToDouble() - 0.5).abs() < 0.105 &&
            v <
                0.95 *
                    math.min(
                      0.8 + 0.2 * _hash(i % n, 8, 3),
                      0.8 + 0.2 * _hash((i + 1) % n, 8, 3),
                    );
        if (!down && !ring) return 0;
        final bead = down && ring && _hash(i, q.floor(), 6) > 0.35;
        return bead ? _white : _lift(pale, -0.06);
      case 'plumes':
        // Long feathers under short ones.
        int? feather(double shift, int n, double long, int seed) {
          final w = u * n + shift, i = w.floor() % n;
          final l =
              long *
              (0.88 + 0.12 * _hash(i, n, seed)) *
              _left(i, n, long < 1 ? 0.6 : 0.8);
          if (l < 0.05) return null;
          final t = v / l, s = (w - w.floorToDouble() - 0.5) * 2;
          final x = s.abs();
          // (A worn one has lost barbs by its tip, and that is ragged.)
          if (spec.clothTorn &&
              t > 0.74 &&
              x > 0.12 &&
              _noise(u * 40, v * 46, seed + 9) > 1.3 - 0.75 * t) {
            return null;
          }
          final wide = 1.06 * math.sqrt(math.max(0, 1 - math.pow(t, 5)));
          final barb = (v * 34 - x * 2.2) % 1;
          if (t > 1 || x > wide || t > 0.5 && x > 0.5 && barb < 0.14) {
            return null;
          }
          var c = mixColor(cloth, trim, 0.2 * _hash(i, 3, seed));
          final bar = ((t * 4.6 - x * 0.35) % 1);
          if (t > 0.3 && bar < 0.3) c = mixColor(c, _lift(trim, -0.1), 0.75);
          c = mixColor(c, _lift(trim, 0.15), 0.8 * _soft(0.8, 0.9, t));
          return _lift(
            c,
            (x < 0.06 ? 0.24 : 0) +
                (barb < 0.3 ? -0.09 : 0.02) -
                0.36 * _soft(wide * 0.66, wide, x) -
                0.12 * _soft(0.25, 0, t),
          );
        }
        if (v < 0.07) {
          return _lift(_c('horn'), ((u * 60 + v * 20) % 1) < 0.5 ? 0.25 : 0);
        }
        return feather(0, 12, 0.46, 3) ??
            feather(0.5, 11, 0.74, 4) ??
            feather(0, 10, 1.0, 5) ??
            (v < (spec.clothTorn ? 0.3 + 0.1 * _noise(u * 50, 1, 3) : 0.6)
                ? _lift(cloth, -0.5)
                : 0);
      case 'patch':
        // Squares of their cloth, hanging by their corners.
        final n = _hash((u * 9).floor(), 3, 8);
        final s = ((u * 9) % 1 - 0.5).abs() * 2;
        final hem = 0.78 + 0.2 * n - 0.1 * s * _hash((u * 9).floor(), 5, 8);
        if (v > hem) return 0;
        final c = _patches(u * 95, v * 42, 8);
        final fold = 0.08 * math.sin(u * math.pi * 28);
        return _lift(
          c,
          fold - 0.2 * _soft(0.07, 0, v) - (hem - v < 0.015 ? 0.3 : 0),
        );
      case 'plates':
        // Three rows of shell, each over the next.
        for (var row = 0; row < 3; row++) {
          final n = 7 + row, w = u * n + 0.5 * row;
          final s = (w - w.floorToDouble() - 0.5) * 2;
          final v0 = row * 0.27 - 0.02, t = (v - v0) / 0.46;
          final i = w.floor() % n;
          final worn = _left(i, n, 0.0);
          if (row > 0 && worn < 0.05) continue;
          // (Chipped ones are broken off along a jagged line.)
          final chip = spec.clothTorn && _hash(i, row, 31) > 0.5
              ? 0.12 +
                    0.4 *
                        (1 -
                            2 *
                                _crack(
                                  w * 2.3 + 9,
                                  t * 2 + 9,
                                  32,
                                ).clamp(0.0, 0.5))
              : 0.0;
          final rim = 1 - 0.42 * s * s * s.abs() - chip - t;
          if (t < 0 || rim < 0) continue;
          final k = 0.5 + 0.5 * math.sin(1.1 - s * 1.5 + t * 2.1);
          return _lift(
            _glossy(k, _grain('plate', u * 300, v * 160)),
            (rim < 0.05
                    ? -0.5
                    : rim < 0.11
                    ? 0.2
                    : 0) -
                0.45 * _soft(0.86, 1, s.abs()) -
                0.25 * _soft(0.25, 0, t),
          );
        }
        return v < 0.6 ? _lift(cloth, -0.7) : 0;
      case 'cap':
        // An acorn's cup: small scales in rows, its rim rolled under.
        final row = (v * 11).floorToDouble(), t = v * 11 - row;
        final w = u * 26 + (row % 2) * 0.5;
        final s = (w - w.floorToDouble() - 0.5) * 2;
        final g = _grain('bark', u * 260, v * 120);
        final lip = t - (0.96 - 0.5 * s * s);
        var c = _lift(
          mixColor(cloth, trim, 0.35 * _soft(0.5, 1, v)),
          g * 0.35 + 0.26 * t - 0.16 - 0.26 * _soft(0.6, 1, s.abs()),
        );
        if (lip > 0) c = _lift(cloth, -0.55);
        if (v > 0.94) c = _lift(trim, g * 0.3 - 0.15);
        return c;
      case 'bell':
        // A bluebell turned over her: six petals grown together, parting
        // and curling at the foot.
        final w = u * 6, s = (w - w.floorToDouble() - 0.5) * 2;
        final hem = 1 - 0.3 * math.pow(s.abs(), 2.2);
        if (v > hem) return 0;
        final keel = _soft(0.1, 0.02, s.abs());
        final vein = ((s.abs() * 5) % 1) < 0.16 ? 0.07 : 0.0;
        return _lift(
          mixColor(
            mixColor(cloth, trim, _soft(0.0, 0.26, v)),
            _white,
            0.34 * _soft(0.6, 1, v / hem),
          ),
          0.14 * keel -
              vein -
              0.34 * _soft(0.72, 1, s.abs()) +
              0.1 * _grain('leaf', u * 200, v * 120) -
              (hem - v < 0.018 ? 0.15 : 0),
        );
      default:
        // 'train': black silk running out like ink.
        final n = u * 24,
            i = n.floor() % 24,
            s = (n - n.floorToDouble() - 0.5).abs();
        final run = _hash(i, 4, 6);
        final foot = 0.62 + 0.14 * _noise(u * 8, 1, 4);
        final end = foot + (1 - foot) * run;
        final thin =
            0.5 -
            0.34 * _soft(foot, foot + 0.1, v) +
            0.16 * _soft(end - 0.09, end - 0.04, v);
        if (v > foot && (v > end || s > thin)) return 0;
        final fold = math.sin(u * math.pi * 30 + 2.4 * _noise(u * 7, v * 2, 3));
        final sheen = math.pow(math.max(0, fold), 5);
        var c = mixColor(
          _lift(cloth, -0.5),
          trim,
          0.3 * sheen * (1 - v) + 0.5 * _soft(0.16, 0, v),
        );
        final k = _hash((u * 70).floor(), (v * 42).floor(), 12);
        if (k > 0.975 && v < 0.75) c = _lift(_c('wingGlow'), 0.3);
        return v > foot
            ? _lift(mixColor(c, _black, 0.5), s < 0.12 ? 0.2 : 0)
            : c;
    }
  }

  /// Keeps of the skirt only what hangs together with its waist: a scrap
  /// torn right round has fallen off.
  void _hung() {
    const r = FairyTex.skirt;
    final x0 = (r.x * _k).round(), y0 = (r.y * _k).round();
    final w = (r.w * _k).round(), h = (r.h * _k).round();
    // (The mesh shows all but the outermost; its two sides meet behind.)
    final rim = math.max(1, (2 * _k).round());
    final a = rim, b = w - rim;
    int at(int x, int y) => (y0 + y) * size + x0 + x;
    final kept = Uint8List(w * h);
    final next = <int>[];
    void look(int x, int y) {
      if (y < 0 || y >= h) return;
      final i = y * w + x;
      if (kept[i] != 0 || page[at(x, y)] == 0) return;
      kept[i] = 1;
      next.add(i);
    }

    for (var x = a; x < b; x++) {
      look(x, rim);
    }
    while (next.isNotEmpty) {
      final i = next.removeLast(), x = i % w, y = i ~/ w;
      look(x == a ? b - 1 : x - 1, y);
      look(x == b - 1 ? a : x + 1, y);
      look(x, y - 1);
      look(x, y + 1);
    }
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        // (The outermost goes as what is beside it.)
        final cx = x.clamp(a, b - 1), cy = y.clamp(rim, h - 1);
        if (kept[cy * w + cx] != 0 || page[at(x, y)] == 0) continue;
        page[at(x, y)] = 0;
        _glow[at(x, y)] = 0;
      }
    }
  }

  // --------------------------------------------------- small things worn

  void _worn() {
    final cloth = _c('cloth'), trim = _c('trim'), horn = _c('horn');
    switch (spec.neck) {
      case 'ruff':
        _fill(FairyTex.ruff, (u, v) {
          // (u out from her neck, v across a petal.)
          final s = (v - 0.5) * 2;
          if (s.abs() > math.pow(math.sin(math.pi * (0.1 + 0.8 * u)), 0.6)) {
            return 0;
          }
          final vein = ((s * 4 * (1.3 - u)) % 1) < 0.16 ? 0.08 : 0.0;
          return _lift(
            mixColor(mixColor(cloth, trim, _soft(0, 0.4, u)), _white, 0.35 * u),
            -vein - 0.25 * _soft(0.6, 1, s.abs()) - 0.3 * _soft(0.25, 0, u),
          );
        });
      case 'plumage':
        _fill(FairyTex.ruff, (u, v) {
          final s = (v - 0.5) * 2, x = s.abs();
          final wide = math.pow(math.sin(math.pi * (0.16 + 0.8 * u)), 0.6);
          final barb = (u * 12 - x * 1.9) % 1;
          if (x > wide || x > 0.55 && barb < 0.16) return 0;
          return _lift(
            mixColor(cloth, trim, 0.85 * _soft(0.62, 0.8, u)),
            (x < 0.08 ? 0.25 : 0) +
                (barb < 0.3 ? -0.1 : 0.03) -
                0.3 * _soft(0.6, 1, x),
          );
        });
      case 'beads':
        _fill(FairyTex.strap, (u, v) {
          final n = u * 26, i = n.floor(), s = (n - i - 0.5) * 2;
          final c = i % 4 == 0
              ? _lift(horn, 0.35)
              : i.isEven
              ? trim
              : _lift(_c('wing'), -0.05);
          final y = (v - 0.3) * 2.4;
          final d = math.sqrt(s * s + y * y * 0.4);
          return _lift(
            c,
            0.4 * _soft(0.5, 0, d) - 0.5 * _soft(0.65, 1, s.abs()),
          );
        });
      case 'scarf':
        _fill(FairyTex.strap, (u, v) {
          final g =
              clothAt('rib_navy', (u * 260).floor(), (v * 30).floor()) ?? 0;
          final band = (u * 14) % 1 < 0.28;
          return _lift(band ? cloth : trim, g * 0.4 - 0.05 - 0.2 * v);
        });
        _fill(FairyTex.ruff, (u, v) {
          // (An end of it, fringed.)
          if (u > 0.84 && (v * 9) % 1 > 0.55) return 0;
          final g =
              clothAt('rib_navy', (v * 60).floor(), (u * 90).floor()) ?? 0;
          final band = (u * 5) % 1 < 0.28;
          return _lift(band ? cloth : trim, g * 0.4 - 0.05);
        });
      case 'plates':
        _fill(FairyTex.plate, (u, v) {
          final x = (v - 0.5).abs() * 2;
          final k = 0.5 + 0.5 * math.sin(0.4 + u * 2.4 - x * 1.2);
          final groove = ((v * 6) % 1 - 0.5).abs();
          return _lift(
            _glossy(k, _grain('plate', u * 50, v * 50)),
            -0.14 * _soft(0.14, 0, groove) -
                (u > 0.93 ? 0.45 : 0) +
                (u > 0.85 && u <= 0.93 ? 0.16 : 0),
          );
        });
    }
    if (spec.belt == 'none') return;
    _fill(FairyTex.belt, (u, v) {
      if (spec.belt == 'berries') {
        final g = _grain('bark', u * 220, v * 24);
        return _lift(mixColor(horn, 0xFF5A6A34, 0.5), g * 0.4 - 0.15 * v);
      }
      // (Thread wound round and round; or a strip of hide.)
      if (spec.belt == 'pouch') {
        final g = _grain('leather', u * 220, v * 26);
        return _lift(horn, g * 0.4 + (v < 0.14 || v > 0.86 ? -0.3 : 0.08));
      }
      final twist = (v * 4 + u * 2) % 1;
      final hair = (u * 60 + v * 9) % 1;
      return _lift(trim, 0.16 - 0.5 * _soft(0.25, 0, twist) - 0.14 * hair);
    });
    _fill(FairyTex.charm, (u, v) {
      switch (spec.belt) {
        case 'button':
          final x = (u - 0.5) * 2, y = (v - 0.5) * 2;
          final d = math.sqrt(x * x + y * y);
          final hx = x.abs() - 0.24, hy = y.abs() - 0.24;
          final hole = math.sqrt(hx * hx + hy * hy);
          final g = _grain('bone', u * 50, v * 50);
          var c = _lift(cloth, 0.3 + g * 0.2 + 0.14 * (x * -0.4 + y * -0.7));
          c = _lift(c, -0.4 * _soft(0.06, 0, (d - 0.7).abs()));
          // (Sewn on with a cross of thread.)
          if ((x.abs() - y.abs()).abs() < 0.09 && x.abs() < 0.26) c = trim;
          if (hole < 0.09) c = 0xFF141012;
          return _lift(c, d > 0.93 ? -0.4 : 0);
        case 'needle':
          final k = (v - 0.4).abs();
          return _lift(0xFFB4BAC4, 0.5 * _soft(0.25, 0, k) - 0.3 * v);
        case 'key':
          // (u down it, v across.)
          final y = (v - 0.5) * 2;
          final ring = math.sqrt(math.pow((u - 0.2) / 0.17, 2) + y * y * 1.2);
          final on =
              ring > 0.52 && ring < 1 ||
              u > 0.34 && y.abs() < 0.2 ||
              u > 0.76 && u < 0.84 && y > 0 && y < 0.8 ||
              u > 0.9 && y > 0 && y < 0.62;
          if (!on) return 0;
          final g = _grain('plate', u * 60, v * 30);
          return _lift(mixColor(0xFFA88844, horn, 0.25), g * 0.4 - 0.25 * y);
        case 'pouch':
          // (An acorn: its cup above, the nut below.)
          if (u < 0.42) {
            final row = (u * 14).floorToDouble(), t = u * 14 - row;
            final s = ((v * 9 + row * 0.5) % 1 - 0.5).abs() * 2;
            return _lift(
              mixColor(0xFF7A5A34, cloth, 0.2),
              0.25 * t - 0.15 - 0.3 * _soft(0.6, 1, s),
            );
          }
          return _lift(
            0xFFA0743A,
            0.35 * _soft(0.16, 0, (v - 0.35).abs()) -
                0.25 * u +
                0.12 * _noise(v * 30, u * 3, 4),
          );
        default:
          final x = (u - 0.35) * 2, y = (v - 0.35) * 2;
          return _lift(
            _c('wing'),
            0.5 * _soft(0.3, 0.1, math.sqrt(x * x + y * y)) - 0.3 * v,
          );
      }
    });
  }
}
