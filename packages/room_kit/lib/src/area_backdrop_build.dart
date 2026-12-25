part of 'build.dart';

/// How far out an area's backdrop stands from its middle (metres): its
/// nearest row and its farthest.
(double, double) areaBackdropRadii(RoomDesign d) {
  final corner = math.sqrt(d.widthM * d.widthM + d.depthM * d.depthM) / 2;
  return (corner + 10, corner + 70);
}

/// The area's far backdrop (area_backdrop.dart; `area_backdrop`): a
/// skirt of ground (a harbour's: water) from the area's edge out under
/// it, then rows of silhouettes standing round it, each row farther,
/// taller and more the sky's colour. Unlit, not fogged: the haze is in
/// its colours; a dark sky darkens them and lights the windows and
/// beacons.
RoomPart _areaBackdrop(RoomDesign d) {
  final kind = d.backdrop;
  final sky = d.skyFade?.horizon ?? d.sky;
  final (rNear, _) = areaBackdropRadii(d);
  final lo = math.min(0.0, d.terrain?.span.$1 ?? 0);
  final base = lo - 1.5;
  int luma(int c) =>
      ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) ~/ 10;
  final dark = (luma(sky) / luma(RoomDesign.defaultSky)).clamp(0.3, 1.0);
  final night = dark < 0.62;
  int shade(int c, [double k = 1]) => _bdMix(0xFF000000, c, k * dark);
  // (A thing's colour [haze] of the way to the far air's: the horizon's
  // colour with some of the sky's own over it, so far hills and towers
  // go blue with distance by day and not pale as the horizon is.)
  final air = _bdMix(sky, d.sky, 0.45);
  int far(int c, double haze) => _bdMix(shade(c), air, haze);
  // (Under snow: the hills white.)
  int snowy(int c) => d.snow > 0.25 ? _bdMix(c, 0xFFE6ECF4, 0.78) : c;
  // (A number of its own for the [i]th thing of a row, 0..1.)
  double chance(int i, int salt) =>
      (((i + 1) * 2654435761 + salt * 40503) >> 6 & 1023) / 1023;
  final ground = roomFinish(d.floor, FinishUse.floor).colour | 0xFF000000;
  final m = _TerrainMesh();
  final rnd = math.Random(d.name.hashCode ^ kind.index * 977);

  void quad(
    double a0,
    double a1,
    double r,
    double y0,
    double y1,
    int low,
    int high, {
    double? y0b,
    double? y1b,
    int? highB,
  }) {
    final c0 = math.cos(a0), s0 = math.sin(a0);
    final c1 = math.cos(a1), s1 = math.sin(a1);
    final v = m._n;
    m
      .._vert(c0 * r, y0, s0 * r, -c0, 0, -s0, 0, 0, low)
      .._vert(c1 * r, y0b ?? y0, s1 * r, -c1, 0, -s1, 0, 0, low)
      .._vert(c0 * r, y1, s0 * r, -c0, 0, -s0, 0, 0, high)
      .._vert(c1 * r, y1b ?? y1, s1 * r, -c1, 0, -s1, 0, 0, highB ?? high)
      .._tri(v, v + 1, v + 2)
      .._tri(v + 1, v + 3, v + 2);
  }

  // ---- The skirt: from the area's edge out past the last row.
  final water = kind == AreaBackdrop.harbour;
  final skirtY = lo - 0.06;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  const n = 160;
  final outer = rNear + 90;
  // (Under snow the land past the area's edge is white as the area is.)
  final land = snowy(ground);
  final skirtNear = water
      ? shade(0xFF3E7C96, 0.9)
      : shade(_bdMix(land, sky, 0.12), 0.8);
  final skirtFar = water
      ? _bdMix(shade(0xFF3E7C96, 0.9), sky, 0.75)
      : _bdMix(shade(land, 0.7), sky, 0.7);
  for (var i = 0; i < n; i++) {
    final a0 = i / n * 2 * math.pi, a1 = (i + 1) / n * 2 * math.pi;
    (double, double) edge(double a) {
      final cx = math.cos(a), sz = math.sin(a);
      final k = math.min(
        cx.abs() < 1e-9 ? double.infinity : hw / cx.abs(),
        sz.abs() < 1e-9 ? double.infinity : hd / sz.abs(),
      );
      return (cx * k, sz * k);
    }

    final (ix0, iz0) = edge(a0);
    final (ix1, iz1) = edge(a1);
    final v = m._n;
    m
      .._vert(ix0, skirtY, iz0, 0, 1, 0, 0, 0, skirtNear)
      .._vert(ix1, skirtY, iz1, 0, 1, 0, 0, 0, skirtNear)
      .._vert(
        math.cos(a0) * outer,
        skirtY,
        math.sin(a0) * outer,
        0,
        1,
        0,
        0,
        0,
        skirtFar,
      )
      .._vert(
        math.cos(a1) * outer,
        skirtY,
        math.sin(a1) * outer,
        0,
        1,
        0,
        0,
        0,
        skirtFar,
      )
      .._tri(v, v + 2, v + 1)
      .._tri(v + 1, v + 2, v + 3);
  }

  // (Smooth bumps round the ring: landscape's noise, wrapped round.)
  double fbm(double a, int seed, double scale) {
    var sum = 0.0, amp = 1.0, norm = 0.0;
    for (var o = 0; o < 4; o++) {
      final f = scale * (1 << o);
      sum += amp * noise(math.cos(a) * f, math.sin(a) * f, seed + o);
      norm += amp;
      amp *= 0.5;
    }
    return sum / norm;
  }

  // (A ridge standing round at [r]: its top [height](a) over the
  // lowest ground, [low] at its foot and [high] at its top; [teeth]
  // metres of treetops along its top, 0: smooth.)
  void ridge(
    double r,
    double Function(double a) height,
    int low,
    int high, {
    double teeth = 0,
    int steps = 200,
    int lights = 0,
    double haze = 0.4,
  }) {
    final count = teeth > 0 ? (2 * math.pi * r / (teeth * 1.3)).round() : steps;
    double top(int i) {
      final a = i / count * 2 * math.pi;
      // (Treetops: a point, a notch, a point.)
      final tooth = teeth > 0 && i.isOdd
          ? teeth * (0.7 + 0.6 * ((i * 37) % 11) / 11)
          : 0.0;
      return lo + height(a) + tooth;
    }

    // (Where its far houses stand: [lights] of them round it, each in
    // its own stretch and anywhere along that, so every view of the
    // hills has some and they are not evenly set out.)
    final houses = {
      for (var j = 0; j < lights; j++)
        ((j + 0.1 + 0.8 * chance(j, 3)) * count / lights).floor() % count,
    };
    // (Its own light: not dimmed with the land at night.)
    final lit = _bdMix(0xFFFFD98A, air, haze * 0.3);
    final step = 2 * math.pi * r / count;
    // (A smooth ridge's slopes: where it rises a little lit, where it
    // falls a little shaded, so it is land with a shape and not a
    // card. Worked out at each corner from the ridge's slope there, so
    // the two stretches that meet at it share its colour and the shade
    // runs smoothly along the ridge: a colour a stretch was a stripe a
    // stretch, with a seam at every corner.)
    int topColour(int i) {
      if (teeth > 0) return high;
      final k =
          ((top((i + 1) % count) - top((i - 1 + count) % count)) /
                  (2 * step) *
                  2.5)
              .clamp(-1.0, 1.0);
      return k >= 0
          ? _bdMix(high, 0xFFFFFFFF, 0.12 * k)
          : _bdMix(high, 0xFF000000, -0.16 * k);
    }

    for (var i = 0; i < count; i++) {
      final t0 = top(i), t1 = top((i + 1) % count);
      final hi0 = topColour(i), hi1 = topColour((i + 1) % count);
      final a0 = i / count * 2 * math.pi, a1 = (i + 1) / count * 2 * math.pi;
      quad(a0, a1, r, base, t0, low, hi0, y1b: t1, highB: hi1);
      // (The stretch's own colour [u] of the way along it at height
      // [y], as its two triangles shade it: what a window there is by
      // day.)
      int hillAt(double u, double y) {
        if (y <= t0 + (base - t0) * u) {
          return _bdMix(low, hi0, (y - base) / (t0 - base));
        }
        final s = ((y - (1 - u) * t0) / u - base) / (t1 - base);
        return _bdMix(hi0, _bdMix(low, hi1, s.clamp(0.0, 1.0)), u);
      }

      // (Far houses here and there, each two or three windows lit at
      // night; by day the hill's own colour there, unseen. The same
      // mesh at every time.)
      if (houses.contains(i)) {
        final mid = (t0 + t1) / 2;
        final f = 0.22 + 0.42 * chance(i, 7);
        // (Each window big enough to be a point of light in the PS1
        // look from anywhere in the area, and no more: the ridge is a
        // hundred metres off and more. Half a degree wide from the
        // area's middle, a little less tall.)
        const half = 0.0042;
        final tall = r * 0.0066;
        final am = (a0 + a1) / 2;
        final windows = 2 + (chance(i, 11) * 2).floor();
        for (var w = 0; w < windows; w++) {
          // (Side by side along the house, one a floor up on some.)
          final at = am + (w - (windows - 1) / 2) * half * 3.2;
          final up = w == 1 && chance(i, 13) < 0.4 ? tall * 1.7 : 0.0;
          final y = base + (mid - base) * f + up;
          final u = (at - a0) / (a1 - a0);
          final c = night ? lit : hillAt(u, y);
          final c1 = night ? lit : hillAt(u, y + tall);
          quad(at - half, at + half, r - 0.3, y, y + tall, c, c1);
        }
      }
    }
  }

  void greenHills(double r, double h, {required bool wooded}) {
    final tree = snowy(wooded ? 0xFF1E5A4C : _bdMix(ground, 0xFF4E8A4A, 0.6));
    final back = far(snowy(wooded ? 0xFF2A6A6A : 0xFF5E8A6A), 0.6);
    ridge(
      r + 34,
      (a) => h * 1.9 * (0.5 + 0.5 * (0.5 + fbm(a, 71, 1.3))),
      back,
      _bdMix(back, sky, 0.2),
      teeth: wooded ? 2.2 : 0,
    );
    final mid = far(tree, 0.4);
    ridge(
      r + 14,
      (a) => h * 1.3 * (0.4 + 0.6 * (0.5 + fbm(a, 23, 1.8))),
      _bdMix(mid, 0xFF000000, 0.15),
      _bdMix(mid, sky, 0.1),
      teeth: wooded ? 2.6 : 0,
      // (Houses round the hills: fewer in a wood.)
      lights: wooded ? 12 : 18,
    );
    if (wooded) {
      // (The wood's own edge, close: the trunks' shade, and before it
      // its trees, each one standing out of it with a lit side and a
      // shaded one, near ones and ones behind them: a wood's edge, not
      // a card cut to a line of treetops.)
      final near = far(tree, 0.18);
      double edge(double a) =>
          h * 0.75 * (0.75 + 0.25 * (0.5 + fbm(a, 5, 3.0)));
      ridge(
        r + 2.5,
        (a) => edge(a) * 0.8,
        shade(0xFF14302E),
        shade(0xFF14302E),
      );
      final lit = _bdMix(near, 0xFF8CD890, 0.22);
      final dark = _bdMix(near, 0xFF0A1C1E, 0.38);
      final count = (2 * math.pi * r / 3.0).round();
      for (var i = 0; i < count; i++) {
        final j = (i * 37) % 11 / 11, q = (i * 53) % 7 / 7;
        final a = (i + 0.5 * (j - 0.5)) / count * 2 * math.pi;
        // (Every other one a row behind, and taller, over the near
        // ones' shoulders.)
        final rr = i.isOdd ? r + 1.8 : r - 0.6 - 0.8 * q;
        final tall = edge(a) * (i.isOdd ? 1.08 + 0.22 * j : 0.78 + 0.3 * j);
        final half = (1.9 + 0.7 * q) / r;
        const tiers = 3;
        for (var t = 0; t < tiers; t++) {
          // (Each tier a tent: wide at its foot, drawn up to a point,
          // the next one's foot hanging over it.)
          final y0 = lo + tall * (0.22 + 0.24 * t);
          final y1 = lo + tall * (t == tiers - 1 ? 1.0 : 0.62 + 0.2 * t);
          final w = half * (1 - 0.26 * t);
          final out = rr - 1.1 * (1 - 0.25 * t);
          final ca = math.cos(a), sa = math.sin(a);
          final v = m._n;
          void vert(double at, double rad, double y, int c) => m._vert(
            math.cos(at) * rad,
            y,
            math.sin(at) * rad,
            -ca,
            0,
            -sa,
            0,
            0,
            c,
          );
          final top = t == tiers - 1 ? _bdMix(lit, 0xFFFFFFFF, 0.08) : lit;
          vert(a - w, rr, y0, _bdMix(lit, dark, 0.45));
          vert(a, out, y0, _bdMix(lit, dark, 0.2));
          vert(a, rr - 0.2, y1, top);
          vert(a, out, y0, dark);
          vert(a + w, rr, y0, dark);
          vert(a, rr - 0.2, y1, _bdMix(dark, lit, 0.3));
          m
            .._tri(v, v + 1, v + 2)
            .._tri(v + 3, v + 4, v + 5);
        }
      }
    }
  }

  void peaks(double r) {
    // (Far rocky peaks, sharp, their upper third pale. As high over
    // the horizon from the area's middle whatever the area's size: set
    // in metres for a 50 m area's ring, they stood over a small area
    // like a wall.)
    final k = r / (50 * math.sqrt2 + 80);
    final rock = far(0xFF6A7490, 0.62), snow = far(0xFFF4F2FA, 0.45);
    const count = 96;
    double top(int i) {
      final a = i / count * 2 * math.pi;
      return lo +
          k *
              (34 +
                  46 * (0.5 + fbm(a, 131, 1.1)) +
                  (i.isOdd ? 14 * (0.5 + fbm(a, 9, 4)) : 0));
    }

    for (var i = 0; i < count; i++) {
      final a0 = i / count * 2 * math.pi, a1 = (i + 1) / count * 2 * math.pi;
      final t0 = top(i), t1 = top((i + 1) % count);
      final line = lo + 58 * k;
      // (Each face of a peak lit or in shade, as it rises or falls.)
      final up = t1 >= t0;
      final rockC = up
          ? _bdMix(rock, 0xFFFFFFFF, 0.1)
          : _bdMix(rock, 0xFF000000, 0.12);
      final snowC = up ? snow : _bdMix(snow, rock, 0.3);
      quad(
        a0,
        a1,
        r,
        base,
        math.min(t0, line),
        rock,
        rockC,
        y1b: math.min(t1, line),
      );
      if (t0 > line || t1 > line) {
        quad(
          a0,
          a1,
          r,
          math.min(t0, line),
          t0,
          snowC,
          snowC,
          y0b: math.min(t1, line),
          y1b: t1,
        );
      }
    }
  }

  // (A row of buildings round at [r]: [wMin]..[wMax] metres wide,
  // [hMin]..[hMax] high, [haze] of the way to the sky; windows in rows.
  // [scale]: a far city's row is drawn this much of its size, floors
  // and windows with it, since it stands only a block past the area's
  // edge: at its own size it would loom over the streets.)
  void buildings(
    double r,
    double wMin,
    double wMax,
    double hMin,
    double hMax,
    double haze, {
    double gap = 0,
    double scale = 1,
  }) {
    const walls = [0xFF8C9CB4, 0xFFB48C8C, 0xFF8CB4A8, 0xFFB4A88C, 0xFF9C8CB4];
    final lit = _bdMix(0xFFFFE08A, air, 0.15 + haze * 0.3);
    var a = rnd.nextDouble();
    final end = a + 2 * math.pi;
    while (a < end) {
      final w = (wMin + rnd.nextDouble() * (wMax - wMin)) * scale;
      final tall = rnd.nextDouble();
      final h = (hMin + (hMax - hMin) * tall * tall) * scale;
      final aw = math.min(w / r, end - a);
      final wall = far(walls[rnd.nextInt(walls.length)], haze);
      // (Its front and, down one side, a narrower face in shade: a
      // block with a corner, not a card.)
      final low = _bdMix(wall, 0xFF000000, 0.2);
      final side = _bdMix(wall, 0xFF000000, 0.26);
      final front = aw * 0.74;
      quad(a, a + front, r, base, lo + h, low, wall);
      quad(
        a + front,
        a + aw,
        r,
        base,
        lo + h,
        _bdMix(side, 0xFF000000, 0.2),
        side,
      );
      // (A roof block or a mast on some.)
      if (rnd.nextDouble() < 0.4) {
        quad(
          a + aw * 0.3,
          a + aw * 0.6,
          r,
          lo + h,
          lo + h + (2 + 4 * tall) * scale,
          wall,
          wall,
        );
      }
      // (Windows: a little nearer than the wall.)
      // (The same windows at every time of day, so a game blends one
      // time's file into the next: lit or dark glass at night; by day
      // every other one the wall's own colour there, unseen.)
      final floor = 3.6 * scale;
      final cols = math.max(2, (w * 0.74 / (3.2 * scale)).floor()),
          rows = (h / floor).floor();
      final glass = _bdMix(wall, night ? 0xFF101828 : 0xFFE8F4FF, 0.35);
      int wallAt(double y) =>
          _bdMix(low, wall, ((y - base) / (lo + h - base)).clamp(0.0, 1.0));
      for (var j = 1; j < rows; j++) {
        for (var i = 0; i < cols; i++) {
          final on = rnd.nextDouble() < 0.55;
          final x0 = a + front * (i + 0.25) / cols,
              x1 = a + front * (i + 0.75) / cols;
          final y = lo + j * floor;
          if (!night && (i + j).isOdd && cols > 3) {
            quad(
              x0,
              x1,
              r - 0.4,
              y,
              y + floor / 2,
              wallAt(y),
              wallAt(y + floor / 2),
            );
          } else {
            final c = night && on ? lit : glass;
            quad(x0, x1, r - 0.4, y, y + floor / 2, c, c);
          }
        }
      }
      a += aw + gap * scale / r * rnd.nextDouble();
    }
  }

  // (The harbour's own row: sheds, tanks, ships, dock cranes, chimneys.)
  void docks(double r) {
    final steel = far(0xFF5A6A80, 0.3), shed = far(0xFF7A8A90, 0.3);
    final hull = far(0xFF8A3A3A, 0.3), white = far(0xFFE8E8F0, 0.3);
    final craneC = far(0xFFE8742A, 0.28);
    final beacon = night ? 0xFFFF5040 : far(0xFFC84A3A, 0.3);
    var a = rnd.nextDouble();
    final end = a + 2 * math.pi;
    void box(
      double a0,
      double w,
      double y0,
      double y1,
      int c, [
      double dr = 0,
    ]) => quad(a0, a0 + w / r, r - dr, lo + y0, lo + y1, c, c);
    while (a < end) {
      switch (rnd.nextInt(5)) {
        case 0: // (A long shed, its roof a low gable.)
          final w = 16 + rnd.nextDouble() * 14;
          box(a, w, -1.5, 7, shed);
          quad(a, a + w / 2 / r, r, lo + 7, lo + 7, shed, shed, y1b: lo + 9.5);
          quad(
            a + w / 2 / r,
            a + w / r,
            r,
            lo + 7,
            lo + 9.5,
            shed,
            shed,
            y1b: lo + 7,
          );
          a += (w + 3) / r;
        case 1: // (Tanks.)
          for (var k = 0; k < 3; k++) {
            final h = 8 + rnd.nextDouble() * 5;
            box(a, 6, -1.5, h, white);
            box(a + 0.8 / r, 4.4, h, h + 1, white);
            a += 7 / r;
          }
        case 2: // (A ship: its hull, its house and funnel aft.)
          final w = 34 + rnd.nextDouble() * 16;
          box(a, w, -1.5, 5.5, hull);
          box(a + w * 0.72 / r, w * 0.2, 5.5, 12, white, 0.2);
          box(a + w * 0.8 / r, 2.6, 12, 15.5, beacon, 0.3);
          for (var k = 0; k < 4; k++) {
            box(
              a + (3 + k * w * 0.15) / r,
              w * 0.12,
              5.5,
              8.2,
              far(
                const [0xFFE8742A, 0xFF2E8C8A, 0xFFE8C43C, 0xFF2E5CC8][k],
                0.3,
              ),
              0.2,
            );
          }
          a += (w + 6) / r;
        case 3: // (A dock crane: legs, a machine house, a boom out.)
          box(a, 1.6, -1.5, 30, craneC);
          box(a + 9 / r, 1.6, -1.5, 30, craneC);
          box(a - 1 / r, 12.6, 14, 15.6, craneC);
          box(a - 1 / r, 12.6, 30, 33, craneC);
          box(a + 2 / r, 6, 33, 36.5, steel);
          quad(
            a - 13 / r,
            a - 1 / r,
            r,
            lo + 39,
            lo + 31.4,
            craneC,
            craneC,
            y0b: lo + 30,
            y1b: lo + 33,
          );
          box(a + 4.5 / r, 0.8, 36.5, 42, craneC);
          box(a + 4.4 / r, 1, 42, 43, beacon, 0.2);
          a += 17 / r;
        default: // (A chimney, banded, a beacon on top.)
          final h = 30 + rnd.nextDouble() * 14;
          box(a, 2.6, -1.5, h, white);
          box(a, 2.6, h * 0.62, h * 0.74, beacon, 0.2);
          box(a, 2.6, h * 0.86, h * 0.96, beacon, 0.2);
          a += 9 / r;
      }
      a += (2 + rnd.nextDouble() * 8) / r;
    }
  }

  switch (kind) {
    case AreaBackdrop.none:
      break;
    case AreaBackdrop.hills:
      greenHills(rNear + 10, 9, wooded: false);
    case AreaBackdrop.woodedHills:
      greenHills(rNear, 16, wooded: true);
    case AreaBackdrop.mountains:
      peaks(rNear + 70);
      greenHills(rNear, 14, wooded: true);
    case AreaBackdrop.skyline:
      // (A city's towers, far off; nearer blocks before them; the
      // town's own roofs just past the area's edge, at their size.)
      buildings(rNear + 60, 12, 26, 30, 95, 0.62, scale: 0.45);
      buildings(rNear + 28, 10, 20, 14, 46, 0.42, gap: 4, scale: 0.6);
      buildings(rNear, 7, 14, 7, 18, 0.2, gap: 3);
    case AreaBackdrop.harbour:
      buildings(rNear + 70, 12, 26, 26, 90, 0.66, scale: 0.45);
      buildings(rNear + 44, 10, 20, 12, 36, 0.5, gap: 6, scale: 0.6);
      docks(rNear + 22);
  }
  return RoomPart(
    'area_backdrop',
    mesh: m.build(),
    material: 'backdrop',
    layer: -3,
    extras: {'area': 'backdrop', 'backdrop': kind.name},
  );
}
