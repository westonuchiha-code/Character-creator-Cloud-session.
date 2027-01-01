part of 'build.dart';

/// How far out an area's backdrop stands from its middle (metres): its
/// nearest row and its farthest.
(double, double) areaBackdropRadii(RoomDesign d) {
  final corner = math.sqrt(d.widthM * d.widthM + d.depthM * d.depthM) / 2;
  return (corner + 10, corner + 70);
}

/// Whether [material] is the far backdrop's: its colours (`backdrop`), or
/// the area's own ground carried on past its edge (`backdrop:ground`,
/// farther off `backdrop:ground_1`, `_2`). Its light and haze are in its
/// colours: it is drawn as it is, with no fog.
bool isBackdropMaterial(String material) =>
    material == 'backdrop' || material.startsWith('backdrop:');

/// The ground past an area's edge: how far out (metres) each of its
/// pictures starts, and how much of the way to white that picture is.
/// The farther, the fainter the ground's texels (the haze itself is in
/// the corners' colours, so every time of day has the same pictures);
/// past the last, plain colour.
const _pastEdge = [(0.0, 0.0), (15.0, 0.35), (36.0, 0.65), (72.0, 1.0)];

/// The picture of the area's ground [px] ([f]'s) [k] of the way to white,
/// a quarter the size (it is only ever seen from far off).
(RoomFinish, Uint32List) _farGround(RoomFinish f, Uint32List px, double k) {
  final by = f.size >= 256 ? 4 : 1, n = f.size ~/ by;
  final out = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      var r = 0, g = 0, b = 0;
      for (var j = 0; j < by; j++) {
        for (var i = 0; i < by; i++) {
          final c = px[(y * by + j) * f.size + x * by + i];
          r += c >> 16 & 255;
          g += c >> 8 & 255;
          b += c & 255;
        }
      }
      int pale(int sum) {
        final v = sum / (by * by);
        return (v + (255 - v) * k).round();
      }

      out[y * n + x] = 0xFF000000 | pale(r) << 16 | pale(g) << 8 | pale(b);
    }
  }
  return (f.sized(n), out);
}

/// The mean colour of [px], each channel 0..1.
(double, double, double) _meanOf(Uint32List px) {
  var r = 0, g = 0, b = 0;
  for (final c in px) {
    r += c >> 16 & 255;
    g += c >> 8 & 255;
    b += c & 255;
  }
  final n = px.length * 255;
  return (r / n, g / n, b / n);
}

/// The area's far backdrop (area_backdrop.dart; `area_backdrop`): a
/// skirt of ground (a harbour's: water) from the area's edge out under
/// it, the area's own ground ([floor]) carried on past its edge and
/// fading into the distance (`area_backdrop_ground`..., their pictures
/// added to [textures]), then rows of silhouettes standing round it, each row farther,
/// taller and more the sky's colour. Unlit, not fogged: the haze is in
/// its colours; a dark sky darkens them and lights the windows and
/// beacons.
RoomPart _areaBackdrop(
  RoomDesign d,
  RoomFinish floor,
  Map<String, (RoomFinish, Uint32List)> textures,
) {
  final kind = d.backdrop;
  final sky = d.skyFade?.horizon ?? d.sky;
  final (rNear, _) = areaBackdropRadii(d);
  // (By the sea: the land of its other sides, sea_build.dart's.)
  final coast = _SeaRim.of(d);
  final lo = coast != null
      ? coast.level + _SeaRim.farLand + 0.06
      : math.min(0.0, d.terrain?.span.$1 ?? 0);
  // (Every row stands on the skirt, its foot at the skirt's height and
  // not down through it: nothing of the backdrop cuts through anything
  // else of it, so its draw order is the same at every angle.)
  final skirtY = lo - 0.06;
  final base = skirtY;
  const foot = -0.06;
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

  // (Where each building, ship or crane starts in the mesh.)
  final things = <int>[];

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
    double? rb,
    int? highB,
  }) {
    final q = rb ?? r;
    final c0 = math.cos(a0), s0 = math.sin(a0);
    final c1 = math.cos(a1), s1 = math.sin(a1);
    final v = m._n;
    m
      .._vert(c0 * r, y0, s0 * r, -c0, 0, -s0, 0, 0, low)
      .._vert(c1 * q, y0b ?? y0, s1 * q, -c1, 0, -s1, 0, 0, low)
      .._vert(c0 * r, y1, s0 * r, -c0, 0, -s0, 0, 0, high)
      .._vert(c1 * q, y1b ?? y1, s1 * q, -c1, 0, -s1, 0, 0, highB ?? high)
      .._tri(v, v + 1, v + 2)
      .._tri(v + 1, v + 3, v + 2);
  }

  // ---- The skirt: from the area's edge out past the last row.
  final water = kind == AreaBackdrop.harbour;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final outer = rNear + 90;
  // (Under snow the land past the area's edge is white as the area is.)
  final land = snowy(ground);
  final skirtNear = shade(0xFF3E7C96, 0.9);
  final skirtFar = water
      ? _bdMix(shade(0xFF3E7C96, 0.9), sky, 0.75)
      // (A desert's land runs on to its dunes in their own colour.)
      : kind == AreaBackdrop.mesas
      ? far(snowy(_bdMix(ground, 0xFFF0A468, 0.55)), 0.16)
      : _bdMix(shade(land, 0.7), sky, 0.7);
  // (Round it, a corner at each of the area's own.)
  final round = [
    for (var i = 0; i < 160; i++) i / 160 * 2 * math.pi,
    for (final (x, z) in [(hw, hd), (-hw, hd), (-hw, -hd), (hw, -hd)])
      (math.atan2(z, x) + 2 * math.pi) % (2 * math.pi),
  ]..sort();
  for (var i = round.length - 1; i > 0; i--) {
    if (round[i] - round[i - 1] < 1e-6) round.removeAt(i);
  }
  double edge(double a) => math.min(
    math.cos(a).abs() < 1e-9 ? double.infinity : hw / math.cos(a).abs(),
    math.sin(a).abs() < 1e-9 ? double.infinity : hd / math.sin(a).abs(),
  );
  // (A strip of it [m] between [s0] and [s1] metres past the edge, or out
  // to [outer]; [colour]: at a corner so far past the edge, [t] of the
  // way out; its picture lies as the area's own does.)
  void strip(
    _TerrainMesh m,
    double s0,
    double? s1,
    int Function(double s, double t) colour, [
    double metres = 0,
  ]) {
    int vert(double a, double? s) {
      final e = edge(a), r = s == null ? outer : e + s;
      final x = math.cos(a) * r, z = math.sin(a) * r;
      final (u, v) = metres > 0 ? (x / metres, z / metres) : (0.0, 0.0);
      final c = colour(r - e, (r - e) / (outer - e));
      m._vert(x, skirtY, z, 0, 1, 0, u, v, c);
      return m._n - 1;
    }

    for (var i = 0; i < round.length; i++) {
      final a0 = round[i], a1 = round[(i + 1) % round.length];
      final v = vert(a0, s0);
      vert(a1, s0);
      vert(a0, s1);
      vert(a1, s1);
      m
        .._tri(v, v + 1, v + 2)
        .._tri(v + 1, v + 3, v + 2);
    }
  }

  final past = <RoomPart>[];
  if (coast != null) {
    // (By the sea, sea_build.dart lays the land past the edge.)
  } else if (water) {
    strip(m, 0, null, (s, t) => _bdMix(skirtNear, skirtFar, t));
  } else {
    // (The area's ground as it is drawn: its picture, under its light,
    // a terrain's a shade darker (terrain_build.dart).)
    final (f, px) = d.realistic
        ? realisticFinish(floor, floor.pixels(), material: 'floor')
        : (floor, floor.pixels());
    final (ambient, sun) = outdoorLight(d);
    final up = -roomSunDirection.normalized().y;
    final tone = d.terrain == null ? 1.0 : 0.95;
    double lit(int sh) =>
        math.min(1, ((ambient >> sh & 255) + (sun >> sh & 255) * up) / 255) *
        tone;
    final (gr, gg, gb) = _meanOf(px);
    final near = [gr * lit(16), gg * lit(8), gb * lit(0)];
    // (The colour seen [s] metres out, [t] of the way: the ground's own
    // over the first picture, then into the far one.)
    final hazeFrom = _pastEdge[1].$1;
    double seen(int ch, double s, double t) {
      if (s <= hazeFrom) return near[ch];
      final t0 = hazeFrom * t / s;
      final far = (skirtFar >> (16 - ch * 8) & 255) / 255;
      return near[ch] + (far - near[ch]) * (t - t0) / (1 - t0);
    }

    for (var k = 0; k < _pastEdge.length; k++) {
      final (from, pale) = _pastEdge[k];
      final last = k == _pastEdge.length - 1;
      final (tf, tpx) = k == 0
          ? (f, px)
          : last
          ? (f, Uint32List(1)..[0] = 0xFFFFFFFF)
          : _farGround(f, px, pale);
      final (mr, mg, mb) = _meanOf(tpx);
      final mean = [mr, mg, mb];
      int colour(double s, double t) {
        var c = 0xFF;
        for (var ch = 0; ch < 3; ch++) {
          final v = seen(ch, s, t) / math.max(mean[ch], 1 / 255);
          c = c << 8 | (v.clamp(0.0, 1.0) * 255).round();
        }
        return c;
      }

      if (last) {
        strip(m, from, null, colour);
        continue;
      }
      // (Cut finer close to: a triangle is no longer than about twice as
      // far off.)
      final to = _pastEdge[k + 1].$1;
      final cuts = [
        from,
        if (k == 0) ...[2.0, 6.0] else (from + to) / 2,
        to,
      ];
      final g = _TerrainMesh();
      for (var i = 0; i + 1 < cuts.length; i++) {
        strip(g, cuts[i], cuts[i + 1], colour, f.metres);
      }
      final name = k == 0 ? 'ground' : 'ground_$k';
      textures['backdrop:$name'] = (tf, tpx);
      past.add(
        RoomPart(
          'area_backdrop_$name',
          mesh: g.build(),
          material: 'backdrop:$name',
          layer: -3,
          extras: {'area': 'backdrop', 'ground': d.floor},
        ),
      );
    }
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

  void mesas(double r) {
    // (Flat-topped rocks standing apart in rows, each a slope of fallen
    // stone and over it a cliff in bands, its face in flats turned to
    // the light and away. Then low dunes in the area's own ground, far
    // houses along them. As high over the horizon from the area's
    // middle whatever the area's size, as [peaks] are.)
    void row(double at, double h, int count, double haze, int salt) {
      final sz = at / 100;
      final slot = 2 * math.pi / count;
      for (var i = 0; i < count; i++) {
        final tall = h * sz * (0.55 + 0.45 * chance(i, salt));
        final half = slot * (0.2 + 0.2 * chance(i, salt + 1));
        final mid =
            (i + 0.5) * slot + slot * 0.08 * (chance(i, salt + 2) - 0.5);
        // (Its cliff steps in once on its way up; the last band is its
        // pale cap.)
        const levels = [0.0, 0.34, 0.52, 0.72, 0.9, 1.0];
        const widths = [1.0, 0.72, 0.7, 0.6, 0.58, 0.58];
        const stone = [
          0xFFB06848, 0xFFC4683C, 0xFFE08850, 0xFFB85C40, 0xFFF0B070, //
        ];
        const flats = 6;
        for (var b = 0; b < stone.length; b++) {
          final y0 = b == 0 ? base : lo + tall * levels[b];
          final y1 = lo + tall * levels[b + 1];
          for (var f = 0; f < flats; f++) {
            double x(int k, double w) => mid + half * w * (-1 + 2 * k / flats);
            final turn = const [0.16, 0.05, 0.12, -0.08, -0.03, -0.2][f];
            final c = far(
              snowy(
                turn > 0
                    ? _bdMix(stone[b], 0xFFFFE8C0, turn * 1.6)
                    : _bdMix(stone[b], 0xFF402848, -turn * 1.6),
              ),
              haze,
            );
            final foot = _bdMix(c, sky, b == 0 ? 0.35 : 0.0);
            final v = m._n;
            void vert(double a, double y, int c) => m._vert(
              math.cos(a) * at,
              y,
              math.sin(a) * at,
              -math.cos(a),
              0,
              -math.sin(a),
              0,
              0,
              c,
            );
            vert(x(f, widths[b]), y0, foot);
            vert(x(f + 1, widths[b]), y0, foot);
            vert(x(f, widths[b + 1]), y1, c);
            vert(x(f + 1, widths[b + 1]), y1, c);
            m
              .._tri(v, v + 1, v + 2)
              .._tri(v + 1, v + 3, v + 2);
          }
        }
      }
    }

    row(r + 70, 34, 11, 0.55, 31);
    row(r + 40, 22, 9, 0.28, 47);
    final sand = far(snowy(_bdMix(ground, 0xFFF0A468, 0.7)), 0.16);
    ridge(
      r + 12,
      (a) => (1.6 + 3.4 * (0.5 + fbm(a, 29, 1.7))) * r / 60,
      _bdMix(sand, 0xFF000000, 0.12),
      _bdMix(sand, sky, 0.12),
      lights: 14,
      haze: 0.3,
    );
  }

  void peaks(double r) {
    // (Far rocky peaks: a range of mountains, each its own height and
    // width, with shoulders and a saddle to the next. Each has a lit
    // face and a shaded one meeting at a ridge that runs down aslant
    // from its top, and a spur under each shoulder, so no two faces
    // meet along an upright line; every face fades into the far air
    // toward its foot. Snow lies over the tops down to a ragged line:
    // tongues down the gullies, bare rock between. Under snow the rock
    // is dusted white and the line comes far down.)
    // (As high over the horizon from the area's middle whatever the
    // area's size: [sz] is 1 round a 50 m area, where the heights below
    // are in metres. Set in metres everywhere, they stood over a small
    // area like a wall.)
    final sz = r / (50 * math.sqrt2 + 80);
    final deep = d.snow > 0.25;
    final rock = far(
      deep ? _bdMix(0xFF6A7490, 0xFFE6ECF4, 0.5) : 0xFF6A7490,
      0.62,
    );
    final snow = far(0xFFF4F2FA, 0.45);
    // (A face's rock at height [y]: [tone] 1 full in the light, -1 full
    // in shade.)
    int rockAt(double y, double tone) {
      final c = tone >= 0
          ? _bdMix(rock, 0xFFFFFFFF, 0.14 * tone)
          : _bdMix(rock, 0xFF000000, -0.16 * tone);
      final k = ((y - base) / (60 * sz)).clamp(0.0, 1.0);
      return _bdMix(_bdMix(c, air, 0.3), c, k);
    }

    int snowAt(double tone) => tone >= 0
        ? _bdMix(snow, 0xFFFFFFFF, 0.12 * tone)
        : _bdMix(snow, rock, -0.36 * tone);
    // (About seventy metres from one top to the next round a 50 m area,
    // and as many tops round any other: the same mountains in the sky
    // round a small area and a big one.)
    final count = (2 * math.pi * r / (70 * sz)).round().clamp(8, 40);
    // (Peak [j]'s top, [j] going on past the last one round to the
    // first again: where, and how high.)
    double topA(int j) =>
        (j + 0.5 + 0.3 * (chance(j % count, 11) - 0.5)) / count * 2 * math.pi;
    double topH(int j) =>
        sz *
        (44 +
            44 * (0.5 + fbm(topA(j), 131, 1.1)).clamp(0.0, 1.0) +
            18 * chance(j % count, 13));
    // (The saddle between peak [j] and the next.)
    double colA(int j) =>
        topA(j) + (topA(j + 1) - topA(j)) * (0.4 + 0.2 * chance(j % count, 17));
    double colH(int j) =>
        math.min(topH(j), topH(j + 1)) * (0.42 + 0.22 * chance(j % count, 19));
    // (A corner on the range's face: [a] round, [y] up.)
    void corner((double, double) p, int c) {
      final ca = math.cos(p.$1), sa = math.sin(p.$1);
      m._vert(ca * r, p.$2, sa * r, -ca, 0, -sa, 0, 0, c);
    }

    // (A triangle of one face, its corners each their own colour,
    // facing in.)
    void face(
      (double, double) p0,
      (double, double) p1,
      (double, double) p2,
      int c0,
      int c1,
      int c2,
    ) {
      final v = m._n;
      final turn =
          (p1.$1 - p0.$1) * (p2.$2 - p0.$2) - (p2.$1 - p0.$1) * (p1.$2 - p0.$2);
      corner(p0, c0);
      if (turn >= 0) {
        corner(p1, c1);
        corner(p2, c2);
      } else {
        corner(p2, c2);
        corner(p1, c1);
      }
      m._tri(v, v + 1, v + 2);
    }

    (double, double) mix((double, double) a, (double, double) b, double t) =>
        (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t);
    // (Rock between [pts], a fan from the first, at [tone].)
    void rockFan(List<(double, double)> pts, double tone) {
      for (var k = 1; k + 1 < pts.length; k++) {
        face(
          pts[0],
          pts[k],
          pts[k + 1],
          rockAt(pts[0].$2, tone),
          rockAt(pts[k].$2, tone),
          rockAt(pts[k + 1].$2, tone),
        );
      }
    }

    for (var i = 0; i < count; i++) {
      final salt = i % count;
      final top = (topA(i), lo + topH(i));
      final colL = (colA(i - 1), lo + colH(i - 1));
      final colR = (colA(i), lo + colH(i));
      // (Its shoulders: part way down each side, standing a little
      // proud of the straight line.)
      (double, double) shoulder((double, double) col, int s, double at) {
        final p = mix(top, col, at + 0.15 * chance(salt, s));
        return (
          p.$1,
          p.$2 + (chance(salt, s + 6) - 0.35) * 0.22 * (top.$2 - col.$2),
        );
      }

      final shL = shoulder(colL, 23, 0.45), shR = shoulder(colR, 31, 0.4);
      // (Along its foot: the valley under each saddle, drawn in a
      // little under the peak before it; the ridge's foot off to the
      // right of its top; a spur's foot out from under each shoulder,
      // to the left of the left one and the right of the right one.
      // Each a set part of its side's width off, so the line down to it
      // leans however narrow the peak.)
      (double, double) valley(int j) => (
        colA(j) - (colA(j) - topA(j)) * (0.1 + 0.1 * chance(j % count, 41)),
        base,
      );
      final vL = valley(i - 1), vR = valley(i);
      final wL = colL.$1 - top.$1, wR = colR.$1 - top.$1;
      final ridge = (top.$1 + wR * (0.15 + 0.15 * chance(salt, 43)), base);
      final spurL = (shL.$1 + wL * (0.15 + 0.15 * chance(salt, 47)), base);
      final spurR = (shR.$1 + wR * (0.1 + 0.08 * chance(salt, 53)), base);
      // (The outer faces, under the shoulders.)
      rockFan([colL, shL, spurL, vL], 0.45);
      rockFan([shR, colR, vR, spurR], -1);
      // (The snow line on this peak; no snow on one that hardly
      // reaches it.)
      final line =
          lo + sz * (58 + 10 * (chance(salt, 59) - 0.5) - (deep ? 22 : 0));
      final drop = top.$2 - line;
      if (drop < 5 * sz) {
        rockFan([shL, top, ridge, spurL], 1);
        rockFan([top, shR, spurR, ridge], -0.7);
        continue;
      }
      // (How far down from the top the snow comes along each edge.)
      double reach((double, double) to) =>
          (drop / (top.$2 - to.$2)).clamp(0.0, 0.85);
      final tL = reach(shL), tK = reach(ridge), tR = reach(shR);
      // (The line [t] of the way down, moved [k] times as far: less
      // where the snow already comes most of the way down, so a tongue
      // never runs out of its face.)
      double wave(double t, double k) =>
          (t + (k - 1) * t * (1 - t) * 1.6).clamp(0.0, 0.96);
      // (A summit face between the lines down from the top to [a] and
      // to [b], [foot] its corner at the bottom: snow from the top down
      // to a ragged edge (down a gully, back up over a rib, down the
      // next gully), and rock under it. The rock in strips down the
      // face, each between two lines from the top, then from [foot]:
      // no face over another however far a tongue of snow comes down.)
      void summitFace(
        (double, double) a,
        (double, double) b,
        (double, double) foot,
        double ta,
        double tb,
        double tone,
        int s,
      ) {
        final across = [
          (0.0, 1.0),
          (0.26 + 0.1 * chance(salt, s), 1.22 + 0.2 * chance(salt, s + 1)),
          (0.54 + 0.08 * chance(salt, s + 2), 0.65 + 0.2 * chance(salt, s + 3)),
          (
            0.78 + 0.08 * chance(salt, s + 4),
            1.15 + 0.18 * chance(salt, s + 5),
          ),
          (1.0, 1.0),
        ];
        // (Each line from the top: where it meets the face's far side,
        // and where the snow ends on it.)
        final side = [for (final (f, _) in across) mix(a, b, f)];
        final low = [
          for (final (n, (f, k)) in across.indexed)
            mix(
              top,
              side[n],
              f == 0 || f == 1
                  ? ta + (tb - ta) * f
                  : wave(ta + (tb - ta) * f, k),
            ),
        ];
        final white = snowAt(tone);
        int rockC((double, double) p) => rockAt(p.$2, tone);
        for (var n = 0; n + 1 < across.length; n++) {
          face(
            top,
            low[n],
            low[n + 1],
            _bdMix(white, 0xFFFFFFFF, 0.1),
            white,
            white,
          );
          face(
            low[n],
            side[n],
            side[n + 1],
            rockC(low[n]),
            rockC(side[n]),
            rockC(side[n + 1]),
          );
          face(
            low[n],
            side[n + 1],
            low[n + 1],
            rockC(low[n]),
            rockC(side[n + 1]),
            rockC(low[n + 1]),
          );
          face(
            foot,
            side[n],
            side[n + 1],
            rockC(foot),
            rockC(side[n]),
            rockC(side[n + 1]),
          );
        }
      }

      summitFace(shL, ridge, spurL, tL, tK, 1, 61);
      summitFace(ridge, shR, spurR, tK, tR, -0.7, 71);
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
    double small = 1,
  }) {
    // ([small]: the whole row drawn that much smaller, its gaps too.)
    gap *= small;
    scale *= small;
    const walls = [0xFF8C9CB4, 0xFFB48C8C, 0xFF8CB4A8, 0xFFB4A88C, 0xFF9C8CB4];
    final lit = _bdMix(0xFFFFE08A, air, 0.15 + haze * 0.3);
    var a = rnd.nextDouble();
    final end = a + 2 * math.pi;
    while (a < end) {
      things.add(m._n);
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
          // (A smaller row's last building, cut to the gap left in the ring:
          // too narrow for a window that can be seen, none.)
          rows = small < 1 && front / cols / 2 < 0.0045
              ? 0
              : (h / floor).floor();
      final glass = _bdMix(wall, night ? 0xFF101828 : 0xFFE8F4FF, 0.35);
      // (On the wall itself, a flat face from corner to corner: its
      // middle stands nearer than its corners, so a window set out round
      // the circle would sink into it.)
      final flat = r * math.cos(front / 2) - 0.4;
      void pane(double x0, double x1, double y, int c0, int c1) {
        final mid = a + front / 2;
        final r0 = flat / math.cos(x0 - mid), r1 = flat / math.cos(x1 - mid);
        quad(x0, x1, r0, y, y + floor / 2, c0, c1, rb: r1);
      }

      int wallAt(double y) =>
          _bdMix(low, wall, ((y - base) / (lo + h - base)).clamp(0.0, 1.0));
      for (var j = 1; j < rows; j++) {
        for (var i = 0; i < cols; i++) {
          final on = rnd.nextDouble() < 0.55;
          final x0 = a + front * (i + 0.25) / cols,
              x1 = a + front * (i + 0.75) / cols;
          final y = lo + j * floor;
          if (!night && (i + j).isOdd && cols > 3) {
            pane(x0, x1, y, wallAt(y), wallAt(y + floor / 2));
          } else {
            final c = night && on ? lit : glass;
            pane(x0, x1, y, c, c);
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
      things.add(m._n);
      switch (rnd.nextInt(5)) {
        case 0: // (A long shed, its roof a low gable.)
          final w = 16 + rnd.nextDouble() * 14;
          box(a, w, foot, 7, shed);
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
            box(a, 6, foot, h, white);
            box(a + 0.8 / r, 4.4, h, h + 1, white);
            a += 7 / r;
          }
        case 2: // (A ship: its hull, its house and funnel aft.)
          final w = 34 + rnd.nextDouble() * 16;
          box(a, w, foot, 5.5, hull);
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
          box(a, 1.6, foot, 30, craneC);
          box(a + 9 / r, 1.6, foot, 30, craneC);
          box(a - 1 / r, 12.6, 14, 15.6, craneC);
          box(a - 1 / r, 12.6, 30, 33, craneC);
          box(a + 2 / r, 6, 33, 36.5, steel);
          // (The boom reaches back over whatever stands before the
          // crane: a little nearer than it, so it is drawn over it.)
          quad(
            a - 13 / r,
            a - 1 / r,
            r - 0.3,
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
          box(a, 2.6, foot, h, white);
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
    case AreaBackdrop.mesas:
      mesas(rNear);
    case AreaBackdrop.skyline:
      // (A city's towers, far off; nearer blocks before them; the
      // town's own roofs just past the area's edge, at their size. Round
      // an area under 100 m each row stands nearer, and so is smaller:
      // as high over the horizon as round a 100 m one, not a wall over
      // a little square.)
      double at(double out) =>
          math.min(1, (rNear + out) / (50 * math.sqrt2 + 10 + out));
      buildings(rNear + 60, 12, 26, 30, 95, 0.62, scale: 0.45, small: at(60));
      buildings(
        rNear + 28,
        10,
        20,
        14,
        46,
        0.42,
        gap: 4,
        scale: 0.6,
        small: at(28),
      );
      buildings(rNear, 7, 14, 7, 18, 0.2, gap: 3, small: at(0));
    case AreaBackdrop.harbour:
      buildings(rNear + 70, 12, 26, 26, 90, 0.66, scale: 0.45);
      buildings(rNear + 44, 10, 20, 12, 36, 0.5, gap: 6, scale: 0.6);
      docks(rNear + 22);
  }
  return RoomPart(
    'area_backdrop',
    mesh: (coast == null ? m : _downToSea(m, coast, base, things)).build(),
    material: 'backdrop',
    layer: -3,
    extras: {'area': 'backdrop', 'backdrop': kind.name},
    children: past,
  );
}

/// A backdrop's rows [m] on the land's side of the coast only: hills,
/// woods and peaks run down to it from their foot at [base] and end
/// there; the [things] (each starting at that corner of the mesh:
/// buildings, ships, cranes) stand whole or not at all.
_TerrainMesh _downToSea(
  _TerrainMesh m,
  _SeaRim coast,
  double base,
  List<int> things,
) {
  final n = m._n;
  final keep = List.filled(n, true);
  final y = [for (var i = 0; i < n; i++) m._p[i * 3 + 1]];
  if (things.isEmpty) {
    for (var i = 0; i < n; i++) {
      final x = m._p[i * 3], z = m._p[i * 3 + 2];
      final r = math.sqrt(x * x + z * z);
      final t = ((coast.inland(x, z) - r * 0.05) / (r * 0.4)).clamp(0.0, 1.0);
      final s = t * t * (3 - 2 * t);
      keep[i] = s > 0;
      y[i] = base + (y[i] - base) * s;
    }
  } else {
    for (final (k, first) in things.indexed) {
      final end = k + 1 < things.length ? things[k + 1] : n;
      var dry = true;
      for (var i = first; i < end && dry; i++) {
        final x = m._p[i * 3], z = m._p[i * 3 + 2];
        dry = coast.inland(x, z) > 6 + math.sqrt(x * x + z * z) * 0.05;
      }
      for (var i = first; i < end; i++) {
        keep[i] = dry;
      }
    }
  }
  final out = _TerrainMesh();
  final at = <int, int>{};
  int corner(int i) => at[i] ??= () {
    out._vert(
      m._p[i * 3],
      y[i],
      m._p[i * 3 + 2],
      m._nm[i * 3],
      m._nm[i * 3 + 1],
      m._nm[i * 3 + 2],
      m._uv[i * 2],
      m._uv[i * 2 + 1],
      m._c[i],
    );
    return out._n - 1;
  }();
  for (var k = 0; k < m._i.length; k += 3) {
    final a = m._i[k], b = m._i[k + 1], c = m._i[k + 2];
    if (things.isEmpty ? keep[a] || keep[b] || keep[c] : keep[a]) {
      out._tri(corner(a), corner(b), corner(c));
    }
  }
  return out;
}
