part of 'paint.dart';

/// What [fairyWingTexel] also says of a place on a wing, for the painter:
/// how solid it is there when the wing is see-through (0 the skin between
/// the veins, 1 a vein), and how much it glows.
class FairyWingInk {
  double solid = 0, glow = 0;
}

/// The wings with shapes of their own, past the first three.
const fairyMoreWings = {'bat', 'moth', 'drip', 'lantern', 'feather', 'tails'};

/// How far out a wing goes at each angle (degrees), eased between.
double _reachAt(List<(double, double)> tab, double deg) {
  for (var i = 0; i + 1 < tab.length; i++) {
    final (d0, r0) = tab[i];
    final (d1, r1) = tab[i + 1];
    if (deg >= d0 && deg <= d1) return r0 + (r1 - r0) * _soft(d0, d1, deg);
  }
  return 0;
}

/// How far ([x], [y]) is from the line [ax],[ay] to [bx],[by]; and how far
/// along it (0-1).
(double, double) _offLine(
  double x,
  double y,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final dx = bx - ax, dy = by - ay;
  final t = (((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)).clamp(
    0.0,
    1.0,
  );
  final ex = x - ax - dx * t, ey = y - ay - dy * t;
  return (math.sqrt(ex * ex + ey * ey), t);
}

int _moreWing(
  FairySpec s,
  double x,
  double y, {
  required bool hind,
  required bool shapeOnly,
  required double Function(double t, double turn) gone,
  required FairyWingInk ink,
}) {
  final wing = s.colors['wing']!, near = s.colors['wingGlow']!;
  final edge = s.colors['wingEdge']!;
  final r = math.sqrt(x * x + y * y);
  final deg = math.atan2(y, x) * 180 / math.pi;
  final seed = hind ? 43 : 13;
  // (For the mesh, a little wider than it is painted.)
  final room = shapeOnly ? 0.012 : 0.0;
  if (r < 0.03) {
    ink.solid = 1;
    return mixColor(near, edge, 0.4);
  }

  switch (s.wings) {
    case 'bat':
      // Fingers from its wrist, the skin hung between them.
      final (wx, wy) = hind ? (0.27, -0.1) : (0.33, 0.4);
      final tips = hind
          ? const [(0.84, 0.0), (0.8, -0.38), (0.52, -0.72), (0.18, -0.62)]
          : const [(1.0, 0.72), (1.0, 0.2), (0.7, -0.14), (0.3, -0.16)];
      final rays = [...tips, (0.0, 0.0)];
      final qx = x - wx, qy = y - wy;
      final far = math.sqrt(qx * qx + qy * qy);
      // (Turning clockwise from the first finger.)
      final first = math.atan2(tips[0].$2 - wy, tips[0].$1 - wx);
      double turn(double a) => (first - a) % (2 * math.pi);
      final a = turn(math.atan2(qy, qx));
      var bone = 9.0, edgeAt = 0.0, part = 0;
      var a0 = 0.0;
      for (var i = 0; i < rays.length; i++) {
        final (tx, ty) = rays[i];
        final (d, t) = _offLine(x, y, wx, wy, tx, ty);
        final thick = (i == rays.length - 1 ? 0.02 : 0.0135) * (1 - 0.62 * t);
        bone = math.min(bone, d / thick);
        if (i == 0) continue;
        final a1 = turn(math.atan2(ty - wy, tx - wx));
        if (a >= a0 && a <= a1) {
          final q = (a - a0) / (a1 - a0);
          final (px, py) = rays[i - 1];
          final l0 = math.sqrt(math.pow(px - wx, 2) + math.pow(py - wy, 2));
          final l1 = math.sqrt(math.pow(tx - wx, 2) + math.pow(ty - wy, 2));
          final sag = i == rays.length - 1 ? 0.12 : 0.3;
          edgeAt =
              (l0 + (l1 - l0) * q) * (1 - sag * math.sin(math.pi * q)) + room;
          part = i;
        }
        a0 = a1;
      }
      // (A claw at the wrist.)
      final (hook, ht) = _offLine(x, y, wx, wy, wx + 0.012, wy + 0.085);
      if (hook < 0.011 * (1 - ht) + room * 0.5) bone = math.min(bone, 0.5);
      if (bone > 1 + room * 90 && (edgeAt <= 0 || far > edgeAt)) return 0;
      if (shapeOnly) return edge;
      final t = edgeAt <= 0 ? 0.0 : far / edgeAt;
      final g0 = gone(t, a * 7 + 20);
      if (g0 > (bone < 1 ? 0.55 : 0)) return 0;
      final g = _grain('hide', x * 190, y * 190);
      if (bone < 1) {
        ink.solid = 1;
        return _lift(edge, g * 0.3 + 0.26 * (1 - bone) + 0.02);
      }
      // Thin skin: folds fanning from the wrist, small veins.
      var out = mixColor(near, wing, _soft(0.05, 0.75, t));
      final fold = math.sin(a * 46 + part * 2 + 3 * _noise(far * 6, a * 3, 4));
      final vein = _crack(x * 15, y * 15, seed);
      out = _lift(
        out,
        g * 0.22 + 0.07 * fold * _soft(0.1, 0.5, t) - 0.3 * _soft(0.8, 1, t),
      );
      out = mixColor(out, edge, 0.45 * _soft(0.07, 0.01, vein));
      if (g0 > -0.05) out = mixColor(out, edge, 0.75);
      ink.solid = math.max(
        0.55 * _soft(0.07, 0.01, vein),
        0.7 * _soft(0.9, 1, t),
      );
      return mixColor(out, edge, 0.5 * _soft(1.9, 1.0, bone));
    case 'moth':
      const fore = [
        (-13.0, 0.0), (-6.0, 0.5), (4.0, 0.74), (16.0, 0.88), (30.0, 1.0), //
        (39.0, 1.04), (46.0, 0.92), (56.0, 0.62), (70.0, 0.3), (88.0, 0.0),
      ];
      const back = [
        (-106.0, 0.0), (-94.0, 0.36), (-78.0, 0.6), (-58.0, 0.74), //
        (-36.0, 0.76), (-14.0, 0.68), (4.0, 0.42), (18.0, 0.0),
      ];
      var reach = _reachAt(hind ? back : fore, deg) + room;
      if (!shapeOnly) reach *= 1 - 0.022 * _noise(deg * 1.9, 3, seed);
      final t = r / math.max(reach, 1e-6);
      if (t > 1) return 0;
      if (shapeOnly) return edge;
      final g0 = gone(t, deg / 9 + 60);
      if (g0 > 0) return 0;
      // Furred bands, wavering round it, and an eye.
      final wave = 0.02 * math.sin(deg * 0.55) + 0.02 * _noise(deg, 2, 6);
      final q = t + wave;
      final fur = _noise(deg * 4.5, r * 9, seed) - 0.5;
      var out = mixColor(near, wing, _soft(0.05, 0.42, q));
      out = mixColor(out, _lift(wing, -0.42), _soft(0.03, 0, (q - 0.47).abs()));
      out = mixColor(out, near, 0.75 * _soft(0.028, 0, (q - 0.52).abs()));
      out = mixColor(out, _lift(edge, 0.12), 0.75 * _soft(0.74, 0.8, q));
      out = mixColor(out, near, 0.8 * _soft(0.02, 0.008, (q - 0.86).abs()));
      // (Long pale fur by her body.)
      out = mixColor(
        out,
        _lift(near, 0.25),
        0.7 * _soft(0.24, 0.1, t + fur * 0.2),
      );
      out = _lift(out, fur * 0.34 + 0.07 * _grain('hide', x * 200, y * 200));
      final (ex, ey, er) = hind ? (0.4, -0.3, 0.105) : (0.58, 0.3, 0.125);
      final d =
          math.sqrt(math.pow((x - ex) * 0.86, 2) + math.pow(y - ey, 2)) / er;
      if (d < 1.15) {
        out = mixColor(out, edge, _soft(1.15, 1.0, d));
        out = mixColor(out, near, _soft(0.84, 0.76, d));
        out = mixColor(out, _lift(wing, -0.25), _soft(0.62, 0.54, d));
        out = mixColor(out, 0xFF0A080A, _soft(0.42, 0.34, d));
        final gx = (x - ex) / er + 0.14, gy = (y - ey) / er - 0.16;
        out = mixColor(
          out,
          _white,
          0.9 * _soft(0.13, 0.07, math.sqrt(gx * gx + gy * gy)),
        );
      }
      final fan = deg / 11;
      final off = (fan - fan.floorToDouble() - 0.5).abs() * 11 * math.pi / 180;
      final rib = off * r < 0.004;
      if (rib) out = mixColor(out, edge, 0.35);
      if (g0 > -0.04) out = mixColor(out, edge, 0.7);
      ink.solid = [
        rib ? 0.9 : 0.0,
        0.55 * _soft(0.72, 0.8, q),
        0.95 * _soft(1.15, 1.0, d),
        0.8 * _soft(0.24, 0.1, t),
      ].reduce(math.max);
      return out;
    case 'drip':
      const fore = [
        (-16.0, 0.0), (-8.0, 0.4), (6.0, 0.7), (20.0, 0.86), (34.0, 1.0), //
        (42.0, 1.02), (52.0, 0.8), (62.0, 0.48), (78.0, 0.18), (92.0, 0.0),
      ];
      const back = [
        (-104.0, 0.0), (-90.0, 0.32), (-74.0, 0.48), (-54.0, 0.58), //
        (-32.0, 0.68), (-12.0, 0.64), (4.0, 0.38), (16.0, 0.0),
      ];
      final tab = hind ? back : fore;
      double into(double px, double py) {
        final pr = math.sqrt(px * px + py * py);
        return pr /
            math.max(
              _reachAt(tab, math.atan2(py, px) * 180 / math.pi) + room,
              1e-6,
            );
      }

      final t = into(x, y);
      // What melts off it hangs straight down in drops.
      final n = x * (hind ? 17 : 15) + 0.4, i = n.floor();
      final wide = (n - i - 0.5).abs() * 2;
      final long = (hind ? 0.3 : 0.26) * (0.25 + 0.75 * _hash(i, 3, seed));
      var run = -1.0;
      if (t > 1 && wide < 0.9 && x > 0.05) {
        final cx = (i + 0.1) / (hind ? 17 : 15);
        for (var k = 1; k <= 14; k++) {
          final down = long * k / 14;
          if (into(cx, y + down) < 1) {
            // (Just where it leaves the wing, or a drop comes out in steps.)
            var above = down, below = long * (k - 1) / 14;
            for (var b = 0; b < 7; b++) {
              final mid = (above + below) / 2;
              into(cx, y + mid) < 1 ? above = mid : below = mid;
            }
            run = below / long;
            break;
          }
        }
        // (A neck, then a fat drop at its end.)
        final thick =
            0.95 - 0.62 * _soft(0, 0.45, run) + 0.42 * _soft(0.62, 0.86, run);
        if (run < 0 ||
            wide >
                thick * math.sqrt(1 - math.pow(_soft(0.84, 1, run), 2)) +
                    room * 25) {
          return 0;
        }
      } else if (t > 1) {
        return 0;
      }
      if (shapeOnly) return edge;
      final g0 = run >= 0 ? -1.0 : gone(t, deg / 9 + 90);
      if (g0 > 0) return 0;
      final streak = _noise(x * 42, y * 5, seed);
      final wet = _noise(x * 30 + 3, y * 9, seed + 2);
      final low = run >= 0 ? 1.0 : _soft(0.35, 0.95, t + 0.35 * (streak - 0.5));
      var out = mixColor(near, wing, _soft(0.05, 0.4, t));
      out = mixColor(out, _lift(edge, 0.05), 0.92 * low);
      out = _lift(out, 0.18 * (streak - 0.5));
      // (Wet: thin lights down each run.)
      out = mixColor(out, _lift(near, 0.4), 0.6 * _soft(0.7, 0.82, wet) * low);
      if (run > 0.7) {
        // (A glint in each drop.)
        final gx = (n - i - 0.38) * 4, gy = (run - 0.85) * 9;
        out = mixColor(
          out,
          _lift(near, 0.45),
          0.8 * _soft(1, 0.5, math.sqrt(gx * gx + gy * gy)),
        );
      }
      final fan = deg / 12 + 0.5 * math.sin(r * 7);
      final off = (fan - fan.floorToDouble() - 0.5).abs() * r;
      if (run < 0 && off < 0.008) out = mixColor(out, edge, 0.8);
      if (g0 > -0.04) out = mixColor(out, edge, 0.8);
      ink.solid = math.max(off < 0.008 ? 1.0 : 0.0, 0.85 * low);
      return out;
    case 'lantern':
      // Fronds from her back, lit from inside, a small lamp at each tip.
      final fronds = hind
          ? const [
              (4.0, 0.56), (-14.0, 0.72), (-33.0, 0.8), (-52.0, 0.78), //
              (-71.0, 0.66), (-90.0, 0.46),
            ]
          : const [
              (-7.0, 0.62), (8.0, 0.84), (22.0, 0.97), (36.0, 1.0), //
              (50.0, 0.9), (65.0, 0.66),
            ];
      var best = -1, over = 9.0, along = 0.0, across = 0.0, lamp = 9.0;
      for (final (i, (at, long)) in fronds.indexed) {
        final a = at * math.pi / 180;
        final d = (x * math.cos(a) + y * math.sin(a)) / long;
        final c = -x * math.sin(a) + y * math.cos(a);
        final l = math.sqrt(math.pow((d - 0.965) * long, 2) + c * c);
        lamp = math.min(lamp, l / 0.03);
        if (d < 0 || d > 0.95) continue;
        final wide =
            0.02 + 0.115 * math.pow(math.sin(math.pi * math.pow(d, 0.8)), 0.8);
        final q = c.abs() / (wide + room);
        if (q < over) {
          over = q;
          best = i;
          along = d;
          across = c;
        }
      }
      if (lamp < 1 + room * 30) {
        if (shapeOnly) return edge;
        ink
          ..solid = 1
          ..glow = 1;
        return mixColor(_lift(near, 0.1), _white, 0.75 * _soft(0.9, 0.2, lamp));
      }
      // (The skin between them by her body; none past the outer two.)
      final ends = [fronds.first.$1, fronds.last.$1]..sort();
      final web =
          r < (hind ? 0.4 : 0.5) &&
          best >= 0 &&
          over < 1.9 &&
          deg > ends.first &&
          deg < ends.last;
      if (best < 0 || over > 1 && !web) return 0;
      if (shapeOnly) return edge;
      final g0 = gone(math.max(along, over * 0.7), best * 5 + along * 6);
      final spine = across.abs() < 0.0085 * (1.25 - along);
      final twig = along * 11 - across.abs() * 30;
      final side =
          (twig - twig.floorToDouble() - 0.5).abs() < 0.09 && over < 0.86;
      if (g0 >
          (spine
              ? 0.5
              : side
              ? 0.08
              : 0)) {
        return 0;
      }
      if (spine || side) {
        final k = spine ? 1.0 : 0.72;
        ink
          ..solid = 1
          ..glow = k;
        return mixColor(near, _white, 0.45 * k);
      }
      final lit = _soft(0.05, 0, across.abs());
      var out = mixColor(
        near,
        wing,
        0.35 + 0.65 * _soft(0, 0.05, across.abs()),
      );
      out = _lift(out, 0.08 * _grain('leaf', x * 200, y * 200) + 0.12 * lit);
      out = mixColor(out, edge, 0.85 * _soft(0.84, 0.97, over));
      if (over > 1) out = mixColor(wing, edge, 0.55);
      if (g0 > -0.05) out = mixColor(out, edge, 0.7);
      ink
        // (The web between is skin as thin as the rest.)
        ..solid = over > 1 ? 0 : 0.9 * _soft(0.84, 0.95, over)
        ..glow = 0.35 * lit * (over > 1 ? 0 : 1);
      return out;
    case 'feather':
      // Rows of feathers on a bent arm: long ones, and two shorter rows
      // over them.
      int? hit;
      var solid = 0.0;
      for (final (row, n, size) in const [
        (2, 9, 0.3),
        (1, 9, 0.55),
        (0, 10, 1.0),
      ]) {
        for (var i = 0; i < n && hit == null; i++) {
          final q = i / (n - 1);
          final ax = hind ? 0.1 * q : 0.44 * q;
          final ay = hind ? 0.02 - 0.06 * q : 0.34 * _soft(0, 1, q);
          final a =
              (hind ? -96 + 86 * q : -74 + 116 * _soft(0, 1.1, q)) *
              math.pi /
              180;
          final long =
              size *
              (hind
                  ? 0.52 + 0.24 * math.sin(math.pi * (0.25 + 0.6 * q))
                  : 0.24 + 0.4 * math.pow(q, 0.8));
          final dx = x - ax, dy = y - ay;
          final d = (dx * math.cos(a) + dy * math.sin(a)) / long;
          final c = -dx * math.sin(a) + dy * math.cos(a);
          if (d < 0 || d > 1 + room * 2) continue;
          final wide =
              (hind ? 0.052 : 0.05) *
              (row == 0 ? 1.0 : 0.85) *
              math.pow(math.max(0, 1 - math.pow(d, 5)), 0.5);
          if (c.abs() > wide + room) continue;
          if (shapeOnly) return edge;
          final g0 = gone(
            row == 0 ? 0.3 + 0.7 * d : 0.3,
            i * 3 + row * 40 + d * 3,
          );
          final quill = c.abs() < 0.0042 * (1.3 - d);
          final barb = (d * long * 62 - c.abs() * 40) % 1;
          // (Worn ones lose barbs, not only ends.)
          if (g0 > (quill ? 0.45 : 0) ||
              g0 > -0.16 && !quill && barb < 0.3 && row == 0) {
            continue;
          }
          final tip = _soft(0.55, 0.95, d);
          var of = mixColor(
            near,
            wing,
            row == 0 ? 0.55 + 0.45 * d : 0.3 * (2 - row),
          );
          of = mixColor(of, edge, (row == 0 ? 0.85 : 0.35) * tip);
          of = _lift(
            of,
            (barb < 0.25 ? -0.12 : 0.03) +
                0.06 * (_hash(i, row, 5) - 0.5) -
                0.32 * _soft(wide * 0.7, wide, c.abs()) +
                (quill ? 0.25 : 0),
          );
          solid = quill ? 1 : 0.15 + 0.5 * tip;
          hit = of;
        }
      }
      if (hit == null) {
        // (The arm they sit on.)
        if (hind) return 0;
        for (var i = 0; i < 8; i++) {
          final (d, _) = _offLine(
            x,
            y,
            0.44 * i / 8,
            0.34 * _soft(0, 1, i / 8), //
            0.44 * (i + 1) / 8,
            0.34 * _soft(0, 1, (i + 1) / 8),
          );
          if (d < 0.026 + room) {
            ink.solid = 1;
            return _lift(near, 0.2 * _noise(x * 60, y * 60, 3) - 0.15);
          }
        }
        return 0;
      }
      ink.solid = solid;
      return hit;
    default:
      // 'tails': thick dark struts, the skin between them eaten back, long
      // tails trailing below.
      final struts = hind
          ? const [
              (6.0, 0.5),
              (-16.0, 0.68),
              (-38.0, 0.66),
              (-60.0, 0.6),
              (-84.0, 0.46),
            ]
          : const [
              (-10.0, 0.5), (6.0, 0.78), (21.0, 0.95), (35.0, 1.03), //
              (49.0, 0.86), (66.0, 0.5),
            ];
      var bone = 9.0;
      for (final (at, long) in struts) {
        final a = at * math.pi / 180;
        final (d, t) = _offLine(
          x,
          y,
          0,
          0,
          long * math.cos(a),
          long * math.sin(a),
        );
        bone = math.min(bone, d / (0.017 * (1 - 0.7 * t)));
      }
      var reach = 0.0;
      for (var i = 0; i + 1 < struts.length; i++) {
        final (d0, r0) = struts[i];
        final (d1, r1) = struts[i + 1];
        final q = (deg - d0) / (d1 - d0);
        if (q < 0 || q > 1) continue;
        reach =
            (r0 + (r1 - r0) * q) * (1 - 0.24 * math.sin(math.pi * q)) + room;
      }
      var t = reach <= 0 ? 9.0 : r / reach;
      // (The tails: two ribbons curling down from the lower wing.)
      var ribbon = 9.0, down = 0.0;
      if (hind) {
        for (final (sx, sy, ex, ey, bend) in const [
          (0.3, -0.42, 0.44, -0.83, 0.09),
          (0.05, -0.38, 0.13, -0.82, -0.05),
        ]) {
          final v = ((sy - y) / (sy - ey)).clamp(0.0, 1.0);
          final cx = sx + (ex - sx) * v + bend * math.sin(math.pi * v);
          final off = y < ey ? 9.0 : (x - cx).abs();
          final wide =
              0.05 * (1 - 0.62 * v) +
              0.028 * _soft(0.72, 0.9, v) * _soft(1.0, 0.95, v);
          if (y < sy + 0.06 && off / (wide + room) < ribbon) {
            ribbon = off / (wide + room);
            down = v;
          }
        }
      }
      final tail = ribbon < 1;
      if (bone > 1 + room * 60 && t > 1 && !tail) return 0;
      if (shapeOnly) return edge;
      if (bone < 1 && t <= 1.4) {
        ink.solid = 1;
        final g0 = gone(math.min(t, 1), deg / 9 + 130);
        if (g0 > 0.5) return 0;
        return _lift(edge, 0.24 * (1 - bone) + 0.1 * _noise(r * 60, 2, 3));
      }
      if (t > 1 && !tail) return 0;
      if (t > 1) t = 0.9 + 0.1 * down;
      final g0 = gone(tail ? 0.45 + 0.4 * down : t, deg / 9 + 130 + down * 4);
      if (g0 > 0) return 0;
      final blot = _noise(x * 9 + 4, y * 9 + 4, seed);
      var out = mixColor(near, wing, _soft(0.05, 0.55, t));
      out = mixColor(out, _lift(edge, 0.08), 0.75 * _soft(0.55, 0.8, blot));
      out = mixColor(out, edge, 0.85 * _soft(0.8, 0.95, tail ? ribbon : t));
      // (Pale half moons along its foot.)
      final m = (t - 0.68).abs() + 0.10 * math.pow(math.sin(deg * 0.21), 2);
      if (!tail)
        out = mixColor(out, _lift(near, 0.3), 0.8 * _soft(0.05, 0.03, m));
      if (tail && down > 0.72) {
        final d = math.sqrt(math.pow((down - 0.87) * 5, 2) + ribbon * ribbon);
        out = mixColor(out, near, 0.85 * _soft(0.62, 0.45, d));
      }
      out = _lift(out, 0.16 * _grain('hide', x * 200, y * 200));
      if (g0 > -0.05) out = mixColor(out, edge, 0.75);
      ink.solid = math.max(
        0.8 * _soft(0.8, 0.95, tail ? ribbon : t),
        0.5 * _soft(0.55, 0.8, blot),
      );
      return out;
  }
}
