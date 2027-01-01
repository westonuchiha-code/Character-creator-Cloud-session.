// The picture of a plain haircut (`ps2_plain_hair.dart`): one painted PNG
// in neutral grey, tinted in the hair's own colour, or the bare shape.
part of 'ps2_paint.dart';

/// The painted pictures of the plain haircuts, by [LowHairLook.picture]:
/// each one PNG laid out as [PlainAtlas], see-through at the tips, in
/// neutral grey (its middle tone becomes the hair's own colour).
abstract final class LowHairPictures {
  static final _own = <String, Uint8List>{};
  static final _read = <String, img.Image?>{};
  static int _turn = 0;

  /// The pictures that come with the kit.
  static Iterable<String> get kit => rHairPictures.keys;

  /// Puts the PNG [bytes] in the place of the picture [id] (null: the one
  /// that comes with the kit again).
  static void put(String id, Uint8List? bytes) {
    bytes == null ? _own.remove(id) : _own[id] = bytes;
    _read.remove(id);
    _turn++;
  }

  static img.Image? _of(String? id) => id == null
      ? null
      : _read.putIfAbsent(id, () {
          final kit = rHairPictures[id];
          final png = _own[id] ?? (kit == null ? null : base64.decode(kit));
          if (png == null) return null;
          return img.decodePng(png)?.convert(numChannels: 4);
        });
}

extension _PlainPaint on _Ps2Painter {
  // The light on hair facing [d]: plainly shaped on the bare shape, only a
  // little under a painted picture, which has its own.
  static double _plainLight(V3 d, bool painted) => painted
      ? 0.97 + 0.1 * d.$2 - 0.07 * d.$1.abs()
      : 0.9 + 0.26 * d.$2 - 0.18 * d.$1.abs() + 0.05 * d.$3;

  /// The same on the hair cut short on the head's own skin.
  double plainShort(_At p) => _plainLight((
    p.nx,
    p.ny,
    p.nz,
  ), LowHairPictures._of(hairLook.picture) != null);

  // Fine smooth strands from root to tip: dark at the parting, a broad soft
  // light over the round of the head, darker again at the ends. In [tint],
  // where given, each texel's own colour.
  void _sleek(
    LowSleek k,
    Float32List tone,
    List<_Rgb>? tint,
    int n,
    double Function(double u) endAt,
  ) {
    final base = m.hairSheets.firstWhere((s) => s.name == 'plain');
    final uv = base.uv!, round = base.colP;
    const high = PlainAtlas.base;
    final colors = [
      for (final ch in hairColors)
        m.wear.hair.own.containsKey(ch) ? own(PartSlot.hair, ch) : hairBrown,
    ];
    // (Round past its last edge: there it runs into how it began, so no
    // line shows down the back of the head.)
    final meet = n ~/ 12;
    for (var x = 0; x < n + meet; x++) {
      final wrap = x >= n ? 1 : 0;
      final into = wrap == 0 ? 0.0 : rSmooth(0, 1, (x - n + 0.5) / meet);
      final u = (x + 0.5) / n - wrap * meet / n;
      var j = 0;
      while (j + 2 < base.cols && uv[j + 1].$1 < u) {
        j++;
      }
      final (a, b) = (uv[j].$1, uv[j + 1].$1);
      final az =
          round[j] +
          (round[j + 1] - round[j]) *
              ((u - a) / math.max(1e-6, b - a)).clamp(0, 1);
      final e = math.max(0.02, endAt(u));
      // (The front is combed over; the sides and the back fall straight.)
      final over = k.sweep / 360 * rSmooth(75, 25, az.abs());
      final at0 = u - wrap;
      for (var y = 0; y < high.h * n; y++) {
        final v = (y + 0.5) / n, down = (v / e).clamp(0.0, 1.0);
        final long = v / high.h;
        // Its waves, a little out of step from lock to lock.
        final turn =
            2 * math.pi * (k.waves * long + 0.9 * _noise(at0 * 11, 27)) +
            0.8 * _noise(long * 5, 28);
        final loose = rSmooth(0.12, 0.35, down);
        final s =
            at0 +
            over * v +
            0.012 * (_noise(v * 6, 21) - 0.5) +
            (k.waves > 0 ? k.deep * math.sin(turn) * loose : 0);
        final bend = 0.25 * _noise(v * 9 + at0 * 7, 22);
        final broad = _noise(s * 24 + bend, 23) - 0.5;
        final mid = _noise(s * 70 + bend, 24) - 0.5;
        final fine = _noise(s * 230, 25) - 0.5;
        final d = (down - 0.36 - 0.12 * broad) / 0.24;
        final sheen = math.exp(-d * d) * (1 - 0.5 * k.curl);
        final strand = k.strands * (0.36 * broad + 0.5 * mid + 0.4 * fine);
        var t =
            (0.84 + strand * (0.8 + 0.6 * sheen) + 0.26 * sheen) *
            (0.72 + 0.28 * rSmooth(0, 0.1, down)) *
            (1 - 0.14 * rSmooth(0.7, 1, down));
        // (A wave turns to the light and away from it.)
        if (k.waves > 0) t *= 1 + 0.13 * math.cos(turn) * loose;
        if (k.curl > 0) {
          final l = s * k.locks, at = l.floor(), across = l - at;
          final own = _hash(at % k.locks.round(), 31);
          final coil = math.sin(
            2 * math.pi * (long * k.waves * (1.6 + 0.5 * own) + own) +
                2.6 * across,
          );
          final edge = 4 * across * (1 - across);
          t *=
              1 +
              k.curl *
                  rSmooth(0.05, 0.3, down) *
                  (0.3 * coil * edge - 0.4 * (1 - rSmooth(0, 0.45, edge)));
        }
        if (k.coils > 0) {
          final wide = 2.6; // (The base is that much wider than it is high.)
          final a = _noise(u * 62 * wide, v * 100 + 40) - 0.5;
          final b = _noise(u * 150 * wide, v * 240 + 80) - 0.5;
          final c = _noise(u * 14 * wide, v * 22 + 10) - 0.5;
          final coil = 0.72 + 0.34 * c + 0.42 * a + 0.4 * b;
          t = t * (1 - k.coils) + coil * k.coils;
        }
        // The skin of the head between rows and along partings.
        var bare = 0.0;
        if (k.rows > 0) {
          final l = u * k.rows, across = l - l.floor();
          final edge = (2 * across - 1).abs();
          final cross = long * 26 + 0.7 * (across - 0.5).abs() * 2;
          final weave = (2 * (cross - cross.floor()) - 1).abs();
          t =
              (0.62 + 0.36 * weave + 0.2 * fine) *
              (1 - 0.45 * rSmooth(0.5, 0.95, edge));
          // (Together where they are tied.)
          bare = rSmooth(0.74, 0.86, edge) * rSmooth(0.12, 0.3, down);
        }
        for (final (a0, d0, a1, d1) in k.parts) {
          final px = az / 90, py = down * 1.2;
          final ax = a0 / 90, ay = d0 * 1.2;
          final bx = a1 / 90 - ax, by = d1 * 1.2 - ay;
          final q =
              (((px - ax) * bx + (py - ay) * by) /
                      math.max(1e-6, bx * bx + by * by))
                  .clamp(0.0, 1.0);
          final dx = px - ax - bx * q, dy = py - ay - by * q;
          final far = math.sqrt(dx * dx + dy * dy);
          bare = math.max(bare, rSmooth(0.032, 0.018, far));
          t *= 1 - 0.25 * rSmooth(0.1, 0.03, far);
        }
        final o = y * n + x - wrap * meet;
        final shade = 0.6 * _lerpD(math.max(0.12, t), 0.95, bare);
        tone[o] = wrap == 0 ? shade : _lerpD(tone[o], shade, into);
        if (tint == null || wrap > 0) continue;
        // (No straight line where one colour meets the next.)
        final way = long + 0.09 * broad + 0.05 * mid;
        var c = colors[0];
        for (final (i, (from, color)) in k.shades.indexed) {
          final to = i + 1 < k.shades.length ? k.shades[i + 1] : null;
          if (way < from && i > 0) break;
          c = to == null
              ? colors[color]
              : _mix(
                  colors[color],
                  colors[to.$2],
                  ((way - from) / (to.$1 - from)).clamp(0.0, 1.0),
                );
        }
        for (final (from, to, color) in k.sides) {
          final w = az + 5 * broad;
          // (Grown out a little at the roots.)
          final on =
              rSmooth(from - 1.5, from, w) *
              rSmooth(to + 1.5, to, w) *
              rSmooth(
                0,
                k.shades.isEmpty ? 0.001 : math.min(0.22, 0.45 * e / high.h),
                way,
              );
          c = _mix(c, colors[color], on);
        }
        tint[o] = _mix(c, _mul(skin, 0.86), bare);
      }
    }
  }

  // What a braid, a bun or a bead is made of, on its upright piece of the
  // picture.
  void _stuff(
    LowSleek k,
    Float32List tone,
    Float32List solid,
    List<_Rgb> tint,
    int n,
    bool painted,
  ) {
    for (final (i, w) in k.pieces.indexed) {
      final r = PlainAtlas.strip(i);
      final colors = [
        for (final ch in hairColors)
          m.wear.hair.own.containsKey(ch) ? own(PartSlot.hair, ch) : hairBrown,
      ];
      for (var y = (r.y * n).floor() - 3; y < n; y++) {
        for (
          var x = math.max(0, (r.x * n).floor() - 4);
          x < math.min(n, (r.x + r.w) * n + 4);
          x++
        ) {
          final su = (((x + 0.5) / n - r.x) / r.w).clamp(0.0, 1.0);
          final sv = (((y + 0.5) / n - r.y) / r.h).clamp(0.0, 1.0);
          final edge = (2 * su - 1).abs();
          var strand = 0;
          double t;
          double frac(double v) => v - v.floorToDouble();
          switch (w.weave) {
            case LowWeave.strands:
              final s = su + 0.05 * (_noise(sv * 5, i + 50) - 0.5);
              t =
                  0.86 +
                  0.4 * (_noise(s * 9, i + 51.0) - 0.5) +
                  0.4 * (_noise(s * 26, i + 52.0) - 0.5);
              strand = (s * 7).floor();
            case LowWeave.braid:
              // (Strands from either side cross over in the middle.)
              final left = su < 0.5;
              final s = sv * w.count + (left ? 0.0 : 0.5) + 0.55 * edge;
              final q = frac(s);
              t =
                  (0.55 + 0.6 * math.sin(math.pi * q)) *
                      (1 - 0.25 * rSmooth(0.12, 0, (su - 0.5).abs())) +
                  0.22 * (_noise(q * 9 + 13.0 * s.floor(), i + 53.0) - 0.5);
              strand = s.floor() * 2 + (left ? 0 : 1);
            case LowWeave.twist:
              final s = sv * w.count + su;
              final q = frac(s);
              t =
                  0.5 +
                  0.6 * math.sin(math.pi * q) +
                  0.22 * (_noise(q * 8, i + 54.0) - 0.5);
              strand = s.floor();
            case LowWeave.coils:
              t =
                  0.86 +
                  0.3 * (_noise(su * 7, sv * 7 * w.count + 9.0 * i) - 0.5) +
                  0.5 * (_noise(su * 20, sv * 20 * w.count + 7.0 * i) - 0.5) +
                  0.4 * (_noise(su * 42, sv * 42 * w.count + 5.0 * i) - 0.5);
              // (A round puff is lit from over it.)
              if (w.count <= 1) t *= 1.3 - 0.7 * sv;
            case LowWeave.ringlet:
              final q = frac(sv * w.count + 0.5 * su);
              t =
                  0.42 +
                  0.75 * math.sin(math.pi * q) +
                  0.2 * (_noise(q * 7, sv * 9 + i) - 0.5);
            case LowWeave.curls:
              // (Winding locks of fine strands, as on long curly hair, each
              // at its own time. No rows across: they show as stripes in
              // fair hair.)
              final gx = su * w.count;
              final time =
                  sv * w.count * 0.75 +
                  1.5 * _noise(gx * 1.3, sv * 3 + i + 60.0) +
                  0.8 * _noise(gx * 0.5 + 9, sv * 1.5 + i + 61.0);
              final wind = 2 * math.pi * time;
              // (Less where its picture turns back on itself.)
              final free = 0.35 + 0.65 * rSmooth(1, 0.6, edge);
              final s =
                  gx +
                  0.34 * free * math.sin(wind) +
                  0.5 * (_noise(sv * 4, gx * 0.6 + i + 62.0) - 0.5);
              t =
                  0.78 +
                  0.1 * free * math.cos(wind) +
                  0.5 * (_noise(s * 1.7, sv * 1.5 + i + 63.0) - 0.5) +
                  0.5 * (_noise(s * 5, sv * 2 + i + 64.0) - 0.5) +
                  0.32 * (_noise(s * 13, sv * 2 + i + 65.0) - 0.5);
            case LowWeave.chain:
              // (Links in turn seen flat, open in the middle, and edge on.)
              final l = sv * w.count, q = frac(l) - 0.5;
              final x = 2 * su - 1;
              if (l.floor().isEven) {
                final d = math.sqrt(x * x + 4 * q * q);
                t = 0.25 + 1.0 * rBell(d - 0.72, 0.3);
              } else {
                t = 0.25 + 1.1 * rBell(x, 0.36);
              }
            case LowWeave.bun:
              final s = sv * w.count + 0.8 * su + 0.6 * _noise(su * 3, sv * 3);
              t =
                  0.76 +
                  0.16 * math.sin(2 * math.pi * s) +
                  0.4 * (_noise(s * 5, su * 2 + i) - 0.5) +
                  0.3 * (_noise(s * 13, su * 2 + i + 9.0) - 0.5);
              strand = s.floor();
            case LowWeave.smooth:
              t =
                  0.8 +
                  0.5 *
                      rSmooth(0.35, 0.05, (sv - 0.3).abs()) *
                      rSmooth(0.5, 0, (su - 0.4).abs());
          }
          if (w.weave != LowWeave.smooth) t *= 1 - 0.2 * edge * edge;
          var c = colors[w.colors[strand % w.colors.length]];
          for (final (j, (from, color)) in w.shades.indexed) {
            if (j > 0 && sv < from) break;
            final to = j + 1 < w.shades.length ? w.shades[j + 1] : null;
            c = to == null
                ? colors[color]
                : _mix(
                    colors[color],
                    colors[to.$2],
                    ((sv - from) / (to.$1 - from)).clamp(0.0, 1.0),
                  );
          }
          final o = y * n + x;
          // (Painted pieces keep their own light and dark: only what the
          // painting left out is drawn.)
          if (!painted || solid[o] < 0.5) tone[o] = 0.6 * math.max(0.15, t);
          solid[o] = 1;
          tint[o] = c;
        }
      }
    }
  }

  static double _lerpD(double a, double b, double t) => a + (b - a) * t;

  Uint8List plainPicture(int size) {
    final n = size * 2; // (Two by two for each texel.)
    final look = hairLook;
    final base = m.hairSheets.firstWhere((s) => s.name == 'plain');
    final last = (base.rows - 1) * base.cols;
    // How far down the picture the base goes at [u].
    double endAt(double u) {
      final uv = base.uv!;
      for (var j = 0; j + 1 < base.cols; j++) {
        final (a, va) = uv[last + j];
        final (b, vb) = uv[last + j + 1];
        if (u <= b || j + 2 == base.cols) {
          return va + (vb - va) * ((u - a) / (b - a)).clamp(0.0, 1.0);
        }
      }
      return 0;
    }

    final shape = m.hair.shape!.plain!;
    final painted = LowHairPictures._of(look.picture);
    final tone = Float32List(n * n), solid = Float32List(n * n);
    // Ends cut into uneven points, [deep] at most.
    double cutAt(double x, double deep) {
      final c = x + 0.6 * _noise(x * 0.7, 3);
      final lock = (2 * (c - c.floor()) - 1).abs();
      final c2 = x * 2.7 + 5;
      final fine = (2 * (c2 - c2.floor()) - 1).abs();
      final own = 0.35 + 0.65 * _hash(c.floor(), 4);
      return deep * (0.7 * lock * own + 0.3 * fine * _hash(c2.floor(), 8));
    }

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final u = (x + 0.5) / n, v = (y + 0.5) / n;
        var t = 0.6, a = 0.0;
        if (v < PlainAtlas.strip(0).y - 0.01) {
          final e = endAt(u);
          // (Nothing cut into the hairline.)
          final deep = shape.cut * rSmooth(0.1, 0.3, e);
          a = shape.cut == 0 || v <= e + 0.004 - cutAt(u * 34, deep) ? 1 : 0;
        } else {
          for (var i = 0; i < PlainAtlas.strips; i++) {
            final r = PlainAtlas.strip(i);
            final su = (u - r.x) / r.w, sv = (v - r.y) / r.h;
            if (su < -0.06 || su > 1.06) continue;
            a = sv < 0.985 - cutAt(su * 4.6 + i * 3.1, 0.13) ? 1 : 0;
            if (su < 0.04 || su > 0.96) a = sv < 0.8 ? a : 0;
            // (Its long edges a little darker, not at its root.)
            t =
                0.6 *
                (1 -
                    0.13 *
                        rSmooth(0.36, 0.47, (su - 0.5).abs()) *
                        rSmooth(0.3, 0.6, sv));
          }
        }
        tone[y * n + x] = t;
        solid[y * n + x] = a;
      }
    }
    final sleek = painted == null ? look.sleek : null;
    final tint =
        look.sleek != null &&
            (look.sleek!.shades.isNotEmpty ||
                look.sleek!.sides.isNotEmpty ||
                look.sleek!.pieces.isNotEmpty ||
                look.sleek!.rows > 0 ||
                look.sleek!.parts.isNotEmpty)
        ? List<_Rgb>.filled(n * n, hairBrown)
        : null;
    if (look.sleek case final k? when sleek != null || tint != null) {
      _sleek(k, tone, tint, n, endAt);
    }
    if (painted != null) {
      final w = painted.width, h = painted.height;
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final p = painted.getPixel(x * w ~/ n, y * h ~/ n);
          final a = p.a / 255;
          solid[y * n + x] = a;
          tone[y * n + x] = (0.3 * p.r + 0.59 * p.g + 0.11 * p.b) / 255;
        }
      }
      // A painted picture is never quite in its place: up from the tips a
      // gap is filled with the hair beside it.
      void mend(int x0, int x1, int y0, int Function(int x) to) {
        for (var x = x0; x < x1; x++) {
          final y1 = to(x);
          for (var y = y0; y < y1; y++) {
            if (solid[y * n + x] >= 0.5) continue;
            for (var d = 1; d < n ~/ 8; d++) {
              var hit = -1;
              for (final q in [x - d, x + d]) {
                if (q >= x0 && q < x1 && solid[y * n + q] >= 0.9) hit = q;
              }
              if (hit < 0 && y - d >= y0 && solid[(y - d) * n + x] >= 0.9) {
                tone[y * n + x] = tone[(y - d) * n + x];
                solid[y * n + x] = 0.89;
                break;
              }
              if (hit < 0 && y + d < y1 && solid[(y + d) * n + x] >= 0.9) {
                tone[y * n + x] = tone[(y + d) * n + x];
                solid[y * n + x] = 0.89;
                break;
              }
              if (hit < 0) continue;
              tone[y * n + x] = tone[y * n + hit];
              solid[y * n + x] = 0.89;
              break;
            }
          }
        }
      }

      mend(0, n, 0, (x) {
        final e = endAt((x + 0.5) / n);
        // (A block is hair all over: its shape alone is its outline.)
        if (shape.block != null) return (PlainAtlas.base.h * n).round();
        if (shape.cut == 0) return ((e + 0.01) * n).round();
        return ((e - shape.cut * rSmooth(0.1, 0.3, e) * 1.6) * n).round();
      });
      for (var i = 0; i < PlainAtlas.strips; i++) {
        final r = PlainAtlas.strip(i);
        mend(
          (r.x * n).round(),
          ((r.x + r.w) * n).round(),
          (r.y * n).round(),
          (_) => ((r.y + r.h * 0.68) * n).round(),
        );
      }
      // Both edges of the base meet down the back of the head.
      final over = n ~/ 32;
      for (var y = 0; y < PlainAtlas.base.h * n; y++) {
        for (var x = 0; x < over; x++) {
          final l = y * n + x, r = y * n + n - 1 - x;
          final k = 0.5 * (1 - x / over);
          final (a, b) = (tone[l], tone[r]);
          if (solid[l] < 0.5 || solid[r] < 0.5) continue;
          tone[l] = a * (1 - k) + b * k;
          tone[r] = b * (1 - k) + a * k;
        }
      }
    }
    if (look.sleek case final k? when k.pieces.isNotEmpty) {
      _stuff(k, tone, solid, tint!, n, painted != null);
    }
    // The strips' roots run out into the base in strands, never in a line.
    final pieces = look.sleek?.pieces.length ?? 0;
    for (var i = pieces; painted != null && i < PlainAtlas.strips; i++) {
      final r = PlainAtlas.strip(i);
      for (var y = (r.y * n).floor(); y < (r.y + 0.2 * r.h) * n; y++) {
        for (var x = (r.x * n).floor(); x < (r.x + r.w) * n; x++) {
          final su = ((x + 0.5) / n - r.x) / r.w;
          final sv = ((y + 0.5) / n - r.y) / r.h;
          if (sv < cutAt(su * 5.3 + i * 2.3, 0.22)) solid[y * n + x] = 0;
        }
      }
    }
    // The light on it, from how the hair lies.
    final light = Float32List(n * n);
    final at = [for (final c in m.corners) c.at];
    final nor = m.normalsAt(at);
    for (final s in m.hairSheets) {
      if (s.flip) continue;
      // (Many pieces share one: it is shaded as it is drawn.)
      if (s.name.startsWith('piece')) continue;
      final t = m.triangles(s, at), uv = s.uv!;
      double lightOf(int c) => _plainLight(nor[s.ids[c]], painted != null);

      for (var i = 0; i < t.length; i += 3) {
        final (ax, ay) = uv[t[i]];
        final (bx, by) = uv[t[i + 1]];
        final (cx, cy) = uv[t[i + 2]];
        final d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
        if (d.abs() < 1e-12) continue;
        final la = lightOf(t[i]), lb = lightOf(t[i + 1]);
        final lc = lightOf(t[i + 2]);
        final y0 = (math.min(ay, math.min(by, cy)) * n).floor() - 1;
        final y1 = (math.max(ay, math.max(by, cy)) * n).ceil() + 1;
        final x0 = (math.min(ax, math.min(bx, cx)) * n).floor() - 1;
        final x1 = (math.max(ax, math.max(bx, cx)) * n).ceil() + 1;
        for (var y = math.max(0, y0); y < math.min(n, y1); y++) {
          for (var x = math.max(0, x0); x < math.min(n, x1); x++) {
            final u = (x + 0.5) / n, v = (y + 0.5) / n;
            final p = ((by - cy) * (u - cx) + (cx - bx) * (v - cy)) / d;
            final q = ((cy - ay) * (u - cx) + (ax - cx) * (v - cy)) / d;
            if (p < -0.03 || q < -0.03 || p + q > 1.03) continue;
            light[y * n + x] = la * p + lb * q + lc * (1 - p - q);
          }
        }
      }
    }
    for (var i = 0; i < pieces; i++) {
      final r = PlainAtlas.strip(i);
      for (var y = (r.y * n).floor() - 3; y < n; y++) {
        for (
          var x = math.max(0, (r.x * n).floor() - 4);
          x < math.min(n, (r.x + r.w) * n + 4);
          x++
        ) {
          light[y * n + x] = 1;
        }
      }
    }
    // Down and out from what is lit.
    for (var y = 1; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final i = y * n + x;
        if (light[i] == 0) light[i] = light[i - n];
      }
    }
    for (var y = 0; y < n; y++) {
      for (var x = 1; x < n; x++) {
        final l = y * n + x, r = y * n + n - 1 - x;
        if (light[l] == 0) light[l] = light[l - 1];
        if (light[r] == 0) light[r] = light[r + 1];
      }
    }
    // Its dark inner side.
    const b = PlainAtlas.base, inn = PlainAtlas.inner;
    for (var y = (inn.y * n).floor() - 2; y < n; y++) {
      for (var x = (inn.x * n).floor() - 2; x < n; x++) {
        final u = ((x + 0.5) / n - inn.x) / inn.w;
        final v = ((y + 0.5) / n - inn.y) / inn.h;
        final bx = ((b.x + u.clamp(0, 0.999) * b.w) * n).floor();
        final by = ((b.y + v.clamp(0, 0.999) * b.h) * n).floor();
        final i = y * n + x, j = by * n + bx;
        tone[i] = tone[j];
        solid[i] = solid[j];
        light[i] = shape.block == null ? 0.55 : 0.74;
        tint?[i] = tint[j];
      }
    }
    final out = Uint8List(size * size * 4);
    int byte(double v) => (v * 255).round().clamp(0, 255);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        var a = 0.0, w = 0.0, r = 0.0, g = 0.0, bl = 0.0;
        for (var k = 0; k < 4; k++) {
          final i = (y * 2 + (k >> 1)) * n + x * 2 + (k & 1);
          final s = solid[i], q = tone[i] / 0.6;
          final own = tint == null ? hairBrown : tint[i];
          var c = q <= 1
              ? _mul(own, q)
              : _mix(
                  own,
                  tint == null ? hairLight : _mix(own, (1, 0.93, 0.84), 0.3),
                  math.min(1, (q - 1) * 1.6),
                );
          c = _mul(c, light[i] == 0 ? 0.9 : light[i]);
          a += s / 4;
          final e = s + 1e-3;
          w += e;
          r += c.$1 * e;
          g += c.$2 * e;
          bl += c.$3 * e;
        }
        final o = (y * size + x) * 4;
        out[o] = byte(r / w);
        out[o + 1] = byte(g / w);
        out[o + 2] = byte(bl / w);
        out[o + 3] = a >= 0.5 ? 255 : 0;
      }
    }
    return out;
  }
}
