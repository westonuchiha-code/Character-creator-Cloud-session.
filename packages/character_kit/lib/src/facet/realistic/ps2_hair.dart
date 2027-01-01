// The low-poly figures' hairstyles and hats that are pieces of their own
// (the first three hairs are the head's own skin: `_capHair`, `_shag`).
// Each is a table or two: how low the locks end round the head, how full
// they stand, or the ball they make. The hair lies outside whatever top
// is on, and flat under whatever hat is on.
part of 'ps2_shape.dart';

/// A hairstyle: a shell of locks from the crown, each hanging to its own
/// end. Heights are shares of the head's height over the chin (below 0:
/// down past it), degrees are round the head from the front (the same on
/// both sides, unless the table starts below 0), lengths are metres.
class LowHair {
  const LowHair({
    this.ends = const [0, 0.845],
    this.full = const [0, 0.012, 60, 0.02, 180, 0.026],
    this.lift = 0,
    this.wave = 0,
    this.waves = 0,
    this.ragged = 0.04,
    this.flick = 0,
    this.thin = 0.4,
    this.rows = 8,
    this.cols = 24,
    this.crown = 3,
    this.ears = false,
    this.line = LowHairCut._hairline,
    this.puff,
    this.tails = const [],
    this.chunks = const [],
    this.plain,
  });

  /// Where the locks end, and how far they stand off the head.
  final List<double> ends, full;

  /// How much higher the crown is than the head's own.
  final double lift;

  /// How far the locks swing in and out, and how often in a head's height.
  final double wave, waves;

  /// How uneven the ends are.
  final double ragged;

  /// How far the ends turn out.
  final double flick;

  /// How much less full the ends are (0-1).
  final double thin;

  /// How many rows of corners it hangs in, how many columns go round the
  /// head (a share of 24) and how many rows close it over the crown (1-3).
  final int rows, cols, crown;

  /// Whether the ears show.
  final bool ears;
  final List<double> line;

  /// The ball it stands up in, in place of the hanging locks.
  final LowPuff? puff;
  final List<LowTail> tails;

  /// Pointed pieces of hair lying over the locks, which are then only what
  /// shows between them.
  final List<LowChunk> chunks;

  /// A plain base with flat strips, in place of all of it.
  final LowPlain? plain;

  static double _tab(List<double> t, double deg) =>
      t.length == 2 ? t[1] : rTab(t, t.first < 0 ? deg : deg.abs());

  /// The end of the lock [deg] round, its own unevenness with it.
  double endAt(double deg) {
    if (puff != null) return LowHair._tab(line, deg);
    const own = [0.0, 0.8, -0.5, 1.0, -0.9, 0.3, -0.2, 0.6];
    final e = _tab(ends, deg);
    final lock = (deg / 15).round();
    // (Nothing uneven at the hairline itself.)
    return e + ragged * own[(lock + 16) % 8] * rSmooth(0.78, 0.6, e);
  }
}

/// One pointed piece of hair: from its root ([deg] round, [h] up) along the
/// head to its point ([toDeg], [toH]), [wide] across and [high] at its
/// ridge, its point [out] further off the head than the rest of it
/// (metres).
class LowChunk {
  const LowChunk(
    this.deg,
    this.h,
    this.toDeg,
    this.toH, {
    this.wide = 0.05,
    this.high = 0.012,
    this.out = 0.008,
    this.off = 0,
    this.tip = 0.5,
    this.bow = 0,
  });
  final double deg, h, toDeg, toH, wide, high, out;

  /// How wide its end is (a share of [wide]): 1 for a flat strip cut
  /// square, and how far its middle swings to one side (degrees).
  final double tip, bow;

  /// How far over the locks it lies: more on the upper layers.
  final double off;
}

/// Hair standing up and out: a ball (or a box) round a middle. Sizes are
/// shares of the head's height.
class LowPuff {
  const LowPuff({
    this.y = 0.66,
    this.z = -0.04,
    required this.wide,
    required this.high,
    required this.deep,
    this.square = 2,
    this.lump = 0.03,
    this.under = 14,
  });
  final double y, z, wide, high, deep;

  /// 2: round; more: squarer.
  final double square;

  /// How uneven it is.
  final double lump;

  /// How far (degrees) it bulges out under its own edge.
  final double under;
}

/// A tail, bunch or braid hanging from one point, on both sides unless it
/// is at the back.
class LowTail {
  const LowTail({
    required this.deg,
    required this.from,
    required this.length,
    this.out = 0.03,
    this.thick = 0.03,
    this.tip = 0.35,
  });

  /// Where it is tied, how long it is (head heights), how far out it
  /// springs and how thick it is (metres), and how much of that is left at
  /// its end.
  final double deg, from, length, out, thick, tip;
}

/// A hat, or a band round the head.
class LowHat {
  const LowHat({
    required this.line,
    this.rows = const [(0, 0.012), (0.5, 0.014), (1, 0.014)],
    this.turned = 0,
    this.peak = 1.09,
    this.square = 2.2,
    this.lean = 0,
    this.band = 0,
    this.brim,
    this.tails = const [],
    this.pieces = const [],
    this.cups = false,
    this.side = 0,
    this.helmet = false,
  });

  /// How far its top falls to one side (metres).
  final double side;

  /// A closed helmet: a shell right round the head and its face, out to a
  /// guard over the chin, goggles in its port and a peak over them (of the
  /// rest only the line is used: where hair is held in under it).
  final bool helmet;

  /// What stands on it (at most eight).
  final List<LowHatPiece> pieces;

  /// Ear defenders: a cup over each ear and an arch between them over
  /// whatever hair is there (nothing else of the hat is used).
  final bool cups;

  /// Its lower edge.
  final List<double> line;

  /// From the edge (0) up to where the head rounds over (1): how far off
  /// the head it is.
  final List<(double, double)> rows;

  /// How deep its turned-up edge is (0: it has none).
  final double turned;

  /// How high it goes, how boxy it is (2: round) and how far its top
  /// falls back (metres).
  final double peak, square, lean;

  /// More than 0: only a band, this deep; the hair goes on above it.
  final double band;
  final LowBrim? brim;
  final List<LowTail> tails;
}

/// A peak or a brim: how far out it goes (metres) round the head and how
/// far down, over [from] to [to] degrees.
class LowBrim {
  const LowBrim(this.from, this.to, this.out, this.down, {this.bow = 0});
  final double from, to;
  final List<double> out, down;

  /// How far its sides are bent down.
  final double bow;
}

/// The pieces of the hair's own picture and the hat's (texels of
/// [size]).
abstract final class HAtlas {
  static const size = 512.0;
  static const locks = PRect(0, 0, 512, 320);
  static const lining = PRect(0, 320, 256, 192);
  static const tail = PRect(256, 320, 256, 192);

  /// The four pictures pieces of hair share.
  static PRect chunk(int i) => PRect(256 + 64.0 * i, 320, 64, 192);

  static const crown = PRect(0, 0, 512, 256);
  static const brim = PRect(0, 256, 512, 96);
  static const under = PRect(0, 352, 512, 96);
  static const knot = PRect(0, 448, 256, 64);

  /// A helmet's goggles (it has no knot).
  static const goggles = PRect(0, 448, 512, 64);
  static const whole = PRect(0, 0, size, size, 0);
}

extension Ps2Hair on Ps2Model {
  static const cols = 24;

  double get _skullMid => f.headZ;

  /// The hat's lower edge [deg] round.
  double hatLine(double deg) =>
      hat == null ? 9 : rTab(hat!.line, _signed(hat!.line, deg));

  static double _signed(List<double> t, double deg) {
    var d = deg % 360;
    if (d > 180) d -= 360;
    return t.first < 0 ? d : d.abs();
  }

  /// How far out hair under the hat may be at [h], [deg] round.
  double _hatRoom(double deg, double h) {
    double wide(double h) {
      final (x, z) = form.headShare(deg, h);
      return math.sqrt(x * x + z * z) * f.headH + 0.003;
    }

    var r = wide(math.min(h, 0.9));
    // (Not out again where the neck goes over into the shoulders.)
    if (h < 0.3) r = math.min(r, wide(0.3));
    if (h <= 0.9) return r;
    final t = (h - 0.9) / 0.14;
    return r * math.sqrt(math.max(0, 1 - t * t));
  }

  // [p] of the hair pressed flat where the hat is on it.
  V3 _pressed(V3 p) {
    final k = f.headH, z = p.$3 - _skullMid;
    var h = (p.$2 - f.chinY) / k;
    final r = math.sqrt(p.$1 * p.$1 + z * z);
    if (h < -0.6) return p;
    if (hat!.cups) return _underCups(p);
    final deg = math.atan2(p.$1, z) * 180 / math.pi;
    final line = hatLine(deg), band = hat!.band;
    double to(double room, double on) {
      final m = r <= room ? 1.0 : _lerp(1, room / math.max(r, 1e-6), on);
      return m;
    }

    if (band > 0) {
      // (A band: only where it is, and thick hair behind goes over it.)
      final on =
          rSmooth(line - 0.12, line - 0.01, h) *
          rSmooth(line + band + 0.14, line + band + 0.02, h) *
          (_thick(deg) ? rSmooth(100, 72, deg.abs()) : 1);
      final m = to(_hatRoom(deg, h) + 0.004, on);
      return (p.$1 * m, p.$2, _skullMid + z * m);
    }
    // (Thick hair is held in a little under the edge, and under a brim
    // down to where the brim hangs: it comes out from below it.)
    final held = _held(deg);
    // (Under a hat down to the neck it comes out slowly: it hangs.)
    final slow = 0.35 * rSmooth(0.3, 0.1, line);
    final on = rSmooth(held - (_thick(deg) ? 0.2 : 0.185) - slow, held, h);
    if (h > 0.9) h = math.min(1.03, 0.9 + (h - 0.9) * _lerp(1, 0.6, on));
    final m = to(_hatRoom(deg, h), on);
    return _offBack(p, (p.$1 * m, f.chinY + h * k, _skullMid + z * m));
  }

  // [p], hair drawn in from [was] under a hat: behind, still clear of what is
  // worn on the back (a hood, a collar), eased out to it from above.
  V3 _offBack(V3 was, V3 p) {
    final h = _heightOf(p);
    if (h > 0.3 || p.$3 > f.headZ || p.$3 <= was.$3) return p;
    var z = p.$3;
    for (var i = -8; i <= 8; i++) {
      final b = _bodyZ(p.$1, f.chinY + (h + i * 0.05) * f.headH, front: false);
      if (b == null) continue;
      z = math.min(z, b - 0.01 * _size + 0.8 * (i * 0.05).abs() * f.headH);
    }
    // (Below the hat's edge only: in the hat there is no room for it.)
    final line = hatLine(math.atan2(p.$1, p.$3 - _skullMid) * 180 / math.pi);
    final on = rSmooth(line - 0.02, line - 0.1, h);
    return (p.$1, p.$2, _lerp(p.$3, math.max(z, was.$3), on));
  }

  // Hair lying on what is worn on the back (a hood, a collar) is carried by
  // it: tied to the head alone it would be pressed in through it each time
  // the head tips back.
  void _carriedByClothes() {
    final ids = {for (final s in hairSheets) ...s.ids};
    // (Only hair that hangs on down the back: a bob, ending by the collar,
    // swings with the head.)
    var end = 1.0;
    for (final id in ids) {
      final p = corners[id].at;
      if (p.$3 > f.headZ - 0.03 || p.$1.abs() > 0.06) continue;
      end = math.min(end, _heightOf(p));
    }
    final hangs = rSmooth(-0.275, -0.29, end);
    // How much of it is carried at [p], of all the head holds there.
    double carried(V3 p, double far, double close, double high, double low) {
      final h = _heightOf(p);
      if (h > high || p.$3 > f.headZ - 0.03) return 0;
      // (Just over the rim of it too, less the higher it is.)
      var near = 0.0;
      for (var d = 0; d <= 8; d++) {
        final z = _bodyZ(p.$1, p.$2 - 0.01 * d * _size, front: false);
        if (z == null) continue;
        near = math.max(near, (1 - 0.08 * d) * rSmooth(far, close, z - p.$3));
      }
      return near * rSmooth(high, low, h);
    }

    final on = <int, double>{};
    for (final s in hairSheets) {
      if (!s.name.startsWith('piece') && s.name != 'tail') continue;
      // (A braid or a tail hangs free: a whole ring of it goes as one, and
      // it gives a little at a time along it.)
      final rings = [
        for (var i = 0; i < s.rows; i++)
          () {
            var at = (0.0, 0.0, 0.0);
            for (var j = 0; j < s.cols; j++) {
              at = _add(at, _mul(corners[s.at(i, j)].at, 1 / s.cols));
            }
            return (
              at,
              carried(at, 0.15, 0.08, 0.35, 0.0) *
                  rSmooth(0.19, 0.15, at.$1.abs()),
            );
          }(),
      ];
      // (Long enough to lie on the back.)
      final own = rSmooth(
        -0.2,
        -0.3,
        rings.map((r) => _heightOf(r.$1)).reduce(math.min),
      );
      for (final (i, (at, _)) in rings.indexed) {
        var sum = 0.0, all = 0.0;
        for (final (p, c) in rings) {
          final w = rSmooth(0.2 * _size, 0, (p.$2 - at.$2).abs());
          sum += c * w;
          all += w;
        }
        for (var j = 0; j < s.cols; j++) {
          on[s.at(i, j)] = own * sum / all;
        }
      }
    }
    for (final id in ids) {
      final c = corners[id], p = c.at;
      final held = (c.weight[FJ.head] ?? 0) + (c.weight[FJ.neck] ?? 0);
      if (held <= 0) continue;
      final by =
          on[id] ??
          (hangs == 0
              ? 0
              : hangs *
                    carried(p, 0.18, 0.09, 0.45, 0.15) *
                    rSmooth(0.13, 0.1, p.$1.abs()));
      if (by <= 0) continue;
      c.weight = {
        for (final e in c.weight.entries)
          e.key: e.key == FJ.head || e.key == FJ.neck
              ? e.value * (1 - by)
              : e.value,
      };
      for (final e in _trunkWeight(p.$2).entries) {
        c.weight[e.key] = (c.weight[e.key] ?? 0) + held * by * e.value;
      }
    }
  }

  // Long hair laid over what is worn on the back (a hood, a collar, a
  // thick jacket): wherever it would go in under the cloth it is moved out
  // to lie on it, whole rows of it, so it never comes out again below. Not
  // over the shoulders, where it rests, nor up in a hat. [at]: the figure as
  // it is made to its size and its sliders, so it is right on every one of
  // them (where a corner is on it is told by the figure's own base, [was]).
  void _overClothes(List<V3> at) {
    V3 was(int id) => corners[id].at;
    final from = [for (final p in at) p.$3];
    bool behind(int id) =>
        was(id).$3 < f.headZ - 0.03 && was(id).$1.abs() < 0.115;
    // (By height, 2 cm a shelf.)
    final back = <int, List<(V3, V3, V3)>>{};
    int shelf(double y) => (y * 50).floor();
    for (final s in sheets) {
      if (!const {'trunk', 'arm', 'neck'}.contains(s.name)) continue;
      final t = triangles(s, at);
      for (var i = 0; i < t.length; i += 3) {
        final ids = [for (var k = 0; k < 3; k++) s.ids[t[i + k]]];
        if (ids.any((id) => was(id).$3 < f.headZ)) {
          final (a, b, c) = (at[ids[0]], at[ids[1]], at[ids[2]]);
          final low = shelf(math.min(a.$2, math.min(b.$2, c.$2)));
          final high = shelf(math.max(a.$2, math.max(b.$2, c.$2)));
          for (var y = low; y <= high; y++) {
            (back[y] ??= []).add((a, b, c));
          }
        }
      }
    }
    double? cloth(double x, double y) {
      double? best;
      for (final (a, b, c) in back[shelf(y)] ?? const <(V3, V3, V3)>[]) {
        if (y > a.$2 && y > b.$2 && y > c.$2) continue;
        if (y < a.$2 && y < b.$2 && y < c.$2) continue;
        final d = (b.$2 - c.$2) * (a.$1 - c.$1) + (c.$1 - b.$1) * (a.$2 - c.$2);
        if (d.abs() < 1e-10) continue;
        final u = ((b.$2 - c.$2) * (x - c.$1) + (c.$1 - b.$1) * (y - c.$2)) / d;
        final v = ((c.$2 - a.$2) * (x - c.$1) + (a.$1 - c.$1) * (y - c.$2)) / d;
        if (u < -0.001 || v < -0.001 || u + v > 1.001) continue;
        final z = a.$3 * u + b.$3 * v + c.$3 * (1 - u - v);
        if (best == null || z < best) best = z;
      }
      return best;
    }

    // (Corners in one place move as one: the hair and its inside.)
    (int, int, int) place(V3 p) =>
        ((p.$1 * 5000).round(), (p.$2 * 5000).round(), (p.$3 * 5000).round());
    final group = <(int, int, int), List<int>>{};
    for (final s in hairSheets) {
      for (final id in s.ids.toSet()) {
        final g = group[place(at[id])] ??= [];
        if (!g.contains(id)) g.add(id);
      }
    }
    final same = <int, List<int>>{
      for (final g in group.values)
        for (final id in g) id: g,
    };
    // How free a corner is to move: not in the hat, nor over the shoulder.
    double free(V3 p) {
      final h = _heightOf(p);
      var on = rSmooth(0.35, 0.2, h) * rSmooth(0.115, 0.09, p.$1.abs());
      if (hat case final s? when s.band == 0 && !s.cups) {
        final line = hatLine(
          math.atan2(p.$1, p.$3 - _skullMid) * 180 / math.pi,
        );
        on *= rSmooth(line, line - 0.03, h);
      }
      return on;
    }

    // The hair that hangs behind, a triangle at a time.
    Iterable<(int, int, int)> hanging() sync* {
      for (final s in hairSheets) {
        if (s.name == 'plainInner' || s.name == 'lining') continue;
        final t = triangles(s, at);
        for (var i = 0; i < t.length; i += 3) {
          final (a, b, c) = (s.ids[t[i]], s.ids[t[i + 1]], s.ids[t[i + 2]]);
          if (!behind(a) || !behind(b) || !behind(c)) continue;
          final low = [a, b, c].map((id) => _heightOf(was(id)));
          if (low.reduce(math.min) < 0.3) yield (a, b, c);
        }
      }
    }

    // (The first row below what is held in the hat goes round the rim of a
    // hood for both.)
    final held = <int, bool>{};
    bool stuck(int id) => held[id] ??= free(was(id)) < 0.5;
    final first = <int>{
      for (final (a, b, c) in hanging())
        if (stuck(a) || stuck(b) || stuck(c))
          for (final id in [a, b, c]) ...same[id]!,
    };
    const n = 6;
    Set<int>? moved;
    for (var pass = 0; pass < 12; pass++) {
      final by = <int, double>{};
      for (final (a, b, c) in hanging()) {
        if (moved != null &&
            !moved.contains(a) &&
            !moved.contains(b) &&
            !moved.contains(c)) {
          continue;
        }
        final (p, q, r) = (at[a], at[b], at[c]);
        // (All over it, close together: a hood's rim and its corners are
        // thin.)
        for (var i = 0; i <= n; i++) {
          for (var j = 0; i + j <= n; j++) {
            final (u, v, w) = (i / n, j / n, (n - i - j) / n);
            final o = _add(_add(_mul(p, u), _mul(q, v)), _mul(r, w));
            final z = cloth(o.$1, o.$2);
            if (z == null) continue;
            final over = o.$3 - (z - 0.008 * _size);
            // (Far in front of it: that is hair down the other side.)
            if (over <= 0.0005 || over > 0.17) continue;
            for (final (id, k) in [(a, u), (b, v), (c, w)]) {
              if (k == 0) continue;
              final to = over * (k == 1 ? 1 : 0.7);
              for (final m in same[id]!) {
                by[m] = math.max(by[m] ?? 0, to);
              }
            }
          }
        }
      }
      if (by.isEmpty) break;
      final now = moved = <int>{};
      for (final MapEntry(key: id, value: over) in by.entries) {
        if (now.contains(id)) continue;
        final p = at[id];
        final on = same[id]!.map((m) => free(was(m))).reduce(math.min);
        if (on <= 0) continue;
        // (Never more than a finger off what is under it: no wing of hair.
        // Just over a rim: off that rim.)
        var under = cloth(p.$1, p.$2);
        for (var d = 1; d <= 5 && under == null; d++) {
          under = cloth(p.$1, p.$2 - 0.015 * d * _size);
        }
        if (under == null) continue;
        final most = (first.contains(id) ? 0.055 : 0.035) * _size;
        // (Nor far from where it hung: hair beside the neck stays there.)
        final roam = _lerp(0.05, 0.15, rSmooth(0.085, 0.055, was(id).$1.abs()));
        final to = math.max(
          p.$3 - over * on,
          math.max(under - most, from[id] - roam * _size),
        );
        if (to > p.$3 - 0.0002) continue;
        now.addAll(same[id]!);
        for (final m in same[id]!) {
          at[m] = (p.$1, p.$2, to);
        }
      }
      if (now.isEmpty) break;
    }
    _besideCollar(at, same);
  }

  // Beside the neck the rim of a hood or a collar stands up through the hair
  // from below: there it is moved out sideways over it. [same]: the corners
  // in one place with each.
  void _besideCollar(List<V3> at, Map<int, List<int>> same) {
    bool near(int id) {
      final p = corners[id].at, h = _heightOf(p);
      return h < 0.2 && h > -0.6 && (p.$3 - f.headZ).abs() < 0.11 * _size;
    }

    final rim = <(V3, V3, V3)>[];
    for (final s in sheets) {
      if (s.name != 'trunk' && s.name != 'neck') continue;
      final t = triangles(s, at);
      for (var i = 0; i < t.length; i += 3) {
        final ids = [for (var k = 0; k < 3; k++) s.ids[t[i + k]]];
        if (!ids.any(near)) continue;
        final (p, q, r) = (at[ids[0]], at[ids[1]], at[ids[2]]);
        // (Only what stands up: the slope of a shoulder is no rim.)
        final side =
            (q.$2 - p.$2) * (r.$3 - p.$3) - (q.$3 - p.$3) * (r.$2 - p.$2);
        final up =
            (q.$3 - p.$3) * (r.$1 - p.$1) - (q.$1 - p.$1) * (r.$3 - p.$3);
        if (side.abs() > up.abs() * 1.5) rim.add((p, q, r));
      }
    }
    double? out(double y, double z, double side) {
      double? x;
      for (final (p, q, r) in rim) {
        if (y > p.$2 && y > q.$2 && y > r.$2) continue;
        if (y < p.$2 && y < q.$2 && y < r.$2) continue;
        if ((p.$1 + q.$1 + r.$1) * side <= 0) continue;
        final d = (q.$2 - p.$2) * (r.$3 - p.$3) - (r.$2 - p.$2) * (q.$3 - p.$3);
        if (d.abs() < 1e-10) continue;
        final u = ((q.$2 - y) * (r.$3 - z) - (r.$2 - y) * (q.$3 - z)) / d;
        final v = ((r.$2 - y) * (p.$3 - z) - (p.$2 - y) * (r.$3 - z)) / d;
        if (u < -0.001 || v < -0.001 || u + v > 1.001) continue;
        final o = (p.$1 * u + q.$1 * v + r.$1 * (1 - u - v)) * side;
        if (x == null || o > x) x = o;
      }
      return x;
    }

    // (Above the shoulder only: lower down it rests on that.)
    double free(int id) {
      final p = corners[id].at, h = _heightOf(p);
      final up = rSmooth(-0.28, -0.16, h);
      if (hat case final s? when s.band == 0 && !s.cups) {
        final line = hatLine(
          math.atan2(p.$1, p.$3 - _skullMid) * 180 / math.pi,
        );
        return up * rSmooth(line, line - 0.03, h);
      }
      return up * rSmooth(0.35, 0.2, h);
    }

    final faces = [
      for (final s in hairSheets)
        if (s.name != 'plainInner' && s.name != 'lining')
          for (final t in [triangles(s, at)])
            for (var i = 0; i < t.length; i += 3)
              if ([for (var k = 0; k < 3; k++) s.ids[t[i + k]]] case final ids
                  when ids.any(near))
                ids,
    ];
    final from = <int, double>{};
    const n = 5;
    for (var pass = 0; pass < 6; pass++) {
      final by = <int, double>{};
      for (final ids in faces) {
        final p = [for (final id in ids) at[id]];
        final side = p[0].$1 + p[1].$1 + p[2].$1 > 0 ? 1.0 : -1.0;
        for (var i = 0; i <= n; i++) {
          for (var j = 0; i + j <= n; j++) {
            final k = [i / n, j / n, (n - i - j) / n];
            final o = _add(
              _add(_mul(p[0], k[0]), _mul(p[1], k[1])),
              _mul(p[2], k[2]),
            );
            if (o.$1 * side < 0.045 * _size) continue;
            final x = out(o.$2, o.$3, side);
            if (x == null) continue;
            final over = x + 0.005 * _size - o.$1 * side;
            // (Further in: that is hair on the other side of the rim, or the
            // shoulder it rests on.)
            if (over <= 0.0005 || over > 0.03 * _size) continue;
            for (var c = 0; c < 3; c++) {
              if (k[c] == 0) continue;
              final to = over * (k[c] == 1 ? 1 : 0.7);
              for (final m in same[ids[c]]!) {
                by[m] = math.max(by[m] ?? 0, to);
              }
            }
          }
        }
      }
      var moved = false;
      for (final MapEntry(key: id, value: over) in by.entries) {
        final p = at[id], side = p.$1 > 0 ? 1.0 : -1.0;
        final first = from[id] ??= p.$1 * side;
        final on = same[id]!.map(free).reduce(math.min);
        final to = math.min(p.$1 * side + over * on, first + 0.035 * _size);
        if (to < p.$1 * side + 0.0002) continue;
        moved = true;
        at[id] = (to * side, p.$2, p.$3);
      }
      if (!moved) break;
    }
  }

  // The last of it, with the hat made: hair that still goes through its
  // crown or its brim (a long stretch from what is held flat to what hangs
  // free, across the edge) is drawn in to the head, a little at a time and
  // only as far as it must be, what is beside it following.
  void _heldIn(LowHat s) {
    if (s.band > 0 || s.cups || s.helmet) return;
    final at = [for (final c in corners) c.at];
    final cloth = <(V3, V3, V3)>[];
    for (final h in hatSheets) {
      if (h.name.startsWith('piece') || h.name == 'knot') continue;
      final t = triangles(h, at);
      for (var i = 0; i < t.length; i += 3) {
        // (Not its inner edge, against the head.)
        if (h.name == 'crown' &&
            [for (var k = 0; k < 3; k++) h.rowP[t[i + k] ~/ h.cols]]
                .any((r) => r < -2)) {
          continue;
        }
        cloth.add((at[h.ids[t[i]]], at[h.ids[t[i + 1]]], at[h.ids[t[i + 2]]]));
      }
    }
    if (cloth.isEmpty) return;
    double low(double Function(V3) of, (V3, V3, V3) t) =>
        math.min(of(t.$1), math.min(of(t.$2), of(t.$3)));
    double high(double Function(V3) of, (V3, V3, V3) t) =>
        math.max(of(t.$1), math.max(of(t.$2), of(t.$3)));
    final box = [
      for (final t in cloth)
        (
          low((v) => v.$1, t),
          high((v) => v.$1, t),
          low((v) => v.$2, t),
          high((v) => v.$2, t),
          low((v) => v.$3, t),
          high((v) => v.$3, t),
        ),
    ];
    final edges = <(int, int)>{};
    for (final h in [
      ...sheets.where((s) => const {'cap', 'pony'}.contains(s.name)),
      ...hairSheets,
    ]) {
      final t = triangles(h, at);
      for (var i = 0; i < t.length; i++) {
        final a = h.ids[t[i]], b = h.ids[t[i % 3 == 2 ? i - 2 : i + 1]];
        edges.add(a < b ? (a, b) : (b, a));
      }
    }
    final beside = <int, Set<int>>{};
    for (final (a, b) in edges) {
      (beside[a] ??= {}).add(b);
      (beside[b] ??= {}).add(a);
    }
    // How far [p] to [q] goes in through a face of the hat (its shorter end).
    double through(V3 p, V3 q) {
      var worst = 0.0;
      final way = _sub(q, p);
      for (final (i, (a, b, c)) in cloth.indexed) {
        final (x0, x1, y0, y1, z0, z1) = box[i];
        if (p.$2 < y0 && q.$2 < y0 || p.$2 > y1 && q.$2 > y1) continue;
        if (p.$1 < x0 && q.$1 < x0 || p.$1 > x1 && q.$1 > x1) continue;
        if (p.$3 < z0 && q.$3 < z0 || p.$3 > z1 && q.$3 > z1) continue;
        final e1 = _sub(b, a), e2 = _sub(c, a), h = _cross(way, e2);
        final det = _dot(e1, h);
        if (det.abs() < 1e-12) continue;
        final o = _sub(p, a), u = _dot(o, h) / det;
        if (u < 0 || u > 1) continue;
        final k = _cross(o, e1), v = _dot(way, k) / det;
        if (v < 0 || u + v > 1) continue;
        final t = _dot(e2, k) / det;
        if (t <= 0 || t >= 1) continue;
        final n = _cross(e1, e2);
        worst = math.max(
          worst,
          math.min(t, 1 - t) * _dot(way, n).abs() / math.sqrt(_dot(n, n)),
        );
      }
      return worst;
    }

    V3 drawn(V3 p, double by, double more, bool free) {
      final h = _heightOf(p), z = p.$3 - _skullMid;
      // (Not where it lies on the back and the shoulders.)
      if (h < -0.3) return p;
      final r = math.sqrt(p.$1 * p.$1 + z * z);
      final room = _hatRoom(math.atan2(p.$1, z) * 180 / math.pi, h) - more;
      if (r <= room) return p;
      final m = _lerp(1, room / r, by);
      final to = (p.$1 * m, p.$2, _skullMid + z * m);
      // (Where there is room for only one of them, the hat goes first.)
      return free ? _offBack(p, to) : to;
    }

    for (var pass = 0; pass < 16; pass++) {
      final by = <int, double>{};
      for (final (a, b) in edges) {
        if (through(at[a], at[b]) <= 0.002) continue;
        for (final c in [a, b]) {
          by[c] = 0.3;
          for (final n in beside[c]!) {
            by[n] = math.max(by[n] ?? 0, 0.12);
          }
        }
      }
      if (by.isEmpty) break;
      for (final e in by.entries) {
        at[e.key] = corners[e.key].at = drawn(
          at[e.key],
          e.value,
          // (A hat that sits closer than hair lies: flat on the skin.)
          pass < 9 ? 0 : 0.005,
          pass < 5,
        );
      }
    }
  }

  // How far below the hat's edge its brim hangs [deg] round.
  double _droop(double deg) {
    final b = hat!.brim;
    if (b == null) return 0;
    var d = deg;
    while (d < b.from - 18) {
      d += 360;
    }
    if (d > b.to + 18) return 0;
    return (LowHair._tab(b.down, d) + b.bow) * _size / f.headH;
  }

  // Down to where the hat holds hair in [deg] round: a little under its edge,
  // and under its brim. (Where the edge climbs steeply, as low as it is
  // beside: what lies on either side of there is one piece of hair.)
  double _held(double deg) {
    final own = hatLine(deg);
    final beside = [
      for (final d in const [-42, -28, -16, 16, 28, 42]) hatLine(deg + d),
    ].reduce(math.min);
    final line = math.min(own, beside + 0.05);
    return line - (_thick(deg) ? 0.13 : 0.035) - math.max(0, _droop(deg));
  }

  /// The highest a tail may be tied [deg] round (shares over the chin): below
  /// the hat that is on it, and below its brim.
  double tieUnder(double deg) {
    if (hat == null || hat!.band > 0 || hat!.cups) return 9;
    // (One turned up leaves it where the edge is.)
    return hatLine(deg) - math.max(0, _droop(deg)) - 0.09;
  }

  // Whether the hair stands well off the head [deg] round.
  bool _thick(double deg) {
    final s = hair.shape;
    if (s == null) return hair.ends != null;
    if (s.plain case LowPlain(block: != null, :final full)) {
      return hat!.band == 0 || LowHair._tab(full, deg) > 0.045;
    }
    return s.puff != null || LowHair._tab(s.full, deg) > 0.045;
  }

  void _hair(LowHair s) {
    if (s.plain case final p?) return _plain(s, p);
    if (s.puff case final p?) {
      _puff(s, p);
    } else {
      _locks(s);
    }
    for (final (i, c) in s.chunks.indexed) {
      _chunk(s, c, i);
    }
    for (final t in s.tails) {
      _tail(t, 'tail', hairSheets, HAtlas.tail);
    }
  }

  // ------------------------------------------------ what it lies on

  // The front (or the back) of the figure so far at [x], [y].
  double? _surface(double x, double y, {required bool front}) {
    double? best;
    for (final t in _solid) {
      final (a, b, c) = t;
      final d = (b.$2 - c.$2) * (a.$1 - c.$1) + (c.$1 - b.$1) * (a.$2 - c.$2);
      if (d.abs() < 1e-10) continue;
      final u = ((b.$2 - c.$2) * (x - c.$1) + (c.$1 - b.$1) * (y - c.$2)) / d;
      final v = ((c.$2 - a.$2) * (x - c.$1) + (a.$1 - c.$1) * (y - c.$2)) / d;
      if (u < -0.001 || v < -0.001 || u + v > 1.001) continue;
      final z = a.$3 * u + b.$3 * v + c.$3 * (1 - u - v);
      if (best == null || (front ? z > best : z < best)) best = z;
    }
    return best;
  }

  // The top of the shoulder at [x], [z].
  double? _over(double x, double z) {
    double? best;
    for (final (a, b, c) in _solid) {
      final d = (b.$3 - c.$3) * (a.$1 - c.$1) + (c.$1 - b.$1) * (a.$3 - c.$3);
      if (d.abs() < 1e-10) continue;
      final u = ((b.$3 - c.$3) * (x - c.$1) + (c.$1 - b.$1) * (z - c.$3)) / d;
      final v = ((c.$3 - a.$3) * (x - c.$1) + (a.$1 - c.$1) * (z - c.$3)) / d;
      if (u < -0.001 || v < -0.001 || u + v > 1.001) continue;
      final y = a.$2 * u + b.$2 * v + c.$2 * (1 - u - v);
      if (best == null || y > best) best = y;
    }
    return best;
  }

  // [p] moved clear of the body by [gap]: in front of it, behind it or,
  // over the shoulder, on top of it.
  V3 _clear(V3 p, double deg, double gap) {
    if (p.$2 > f.chinY + 0.15 * f.headH) return p;
    final a = deg.abs();
    if (a > 82 && a < 98) {
      final y = _over(p.$1, p.$3);
      return y == null ? p : (p.$1, math.max(p.$2, y + gap), p.$3);
    }
    final front = a < 90;
    // (Clear of what is just beside it too: a hood, a collar's fold.)
    double? z;
    for (final (dx, dy) in const [
      (0.0, 0.0), (0.014, 0.0), (-0.014, 0.0), (0.0, 0.024), (0.0, -0.024), //
    ]) {
      final at = _surface(p.$1 + dx, p.$2 + dy, front: front);
      if (at == null) continue;
      z = z == null ? at : (front ? math.max(z, at) : math.min(z, at));
    }
    if (z == null) return p;
    return (
      p.$1,
      p.$2,
      front ? math.max(p.$3, z + gap) : math.min(p.$3, z - gap),
    );
  }

  // The joints hair at [p] follows: the head, further down the neck, and
  // lying on the body, the body.
  int _hairCorner(V3 p, {bool stiff = false}) {
    final at = hat == null ? p : _pressed(p);
    final h = (at.$2 - f.chinY) / f.headH;
    if (stiff) return _c(at, const {FJ.head: 1}, head: 1);
    final head = rSmooth(-0.42, -0.02, h);
    final body = rSmooth(-0.25, -0.6, h);
    final spine = rSmooth(f.chestY, f.spineY, at.$2);
    final rest = 1 - head;
    return _c(at, {
      if (head > 0) FJ.head: head,
      if (rest * (1 - body) > 0) FJ.neck: rest * (1 - body),
      if (rest * body * (1 - spine) > 0) FJ.chest: rest * body * (1 - spine),
      if (rest * body * spine > 0) FJ.spine: rest * body * spine,
    }, head: rSmooth(-0.3, 0.02, h));
  }

  /// Where the head is widest: over it hair and hats are a dome.
  static const domeFrom = 0.62;

  // On the dome that is [off] off the head at its widest and closes at
  // [peak]: where it is at [h], [deg] round. [square]: 2 round, more boxier.
  V3 _dome(double deg, double h, double off, double peak, [double square = 2]) {
    final d = deg <= -180 ? 180.0 : deg, k = f.headH;
    final zm = f.headZ - 0.04 * k;
    final wide = _headAt(d, domeFrom, off);
    final t = ((h - domeFrom) / (peak - domeFrom)).clamp(0.0, 1.0);
    final w = math.pow(1 - math.pow(t, square), 1 / square);
    final v = (wide.$1 * w, (wide.$3 - zm) * w);
    // (Never inside the skull.)
    final skin = _headAt(d, math.min(h, 0.93), 0.004);
    final need = math.sqrt(skin.$1 * skin.$1 + (skin.$3 - zm) * (skin.$3 - zm));
    final have = math.sqrt(v.$1 * v.$1 + v.$2 * v.$2);
    final m = h < 0.93 && have < need ? need / have : 1.0;
    return (v.$1 * m, f.chinY + h * k, zm + v.$2 * m);
  }

  // ------------------------------------------------ hanging locks

  void _locks(LowHair s) {
    final k = f.headH, z = _size;
    final cols = s.cols;
    double deg(int j) => -180 + 360 * j / cols;
    const top = 0.87;
    final last = s.rows;
    final peak = 1.105 + s.lift;
    V3 dome(double deg, double h, double off) => _dome(deg, h, off, peak);

    // How high it is [t] of the way down column [j].
    double high(int j, double t) {
      final end = s.endAt(deg(j));
      final from = top + 0.045 * (1 - rSmooth(0.75, 0.5, end));
      return from + (end - from) * (end < 0 ? math.pow(t, 1.25) : t);
    }

    V3 at(int j, double t) {
      final d = deg(j), end = s.endAt(d);
      // (Closer rows over the skull, where it curves.)
      final long = rSmooth(0.75, 0.5, end);
      final h = high(j, t);
      var off = LowHair._tab(s.full, d) * z;
      // It is thinner to its ends, and nothing at all at the hairline.
      off *= 1 - s.thin * rSmooth(0.55, 1, t) * long;
      // (Beside the face it lies in on the temple and the cheek.)
      off *=
          1 -
          0.7 *
              rSmooth(0.86, 0.6, h) *
              rSmooth(82, 52, d.abs()) *
              rSmooth(0.45, 0.25, end);
      off *=
          1 -
          0.85 *
              rSmooth(12, 28, d.abs()) *
              rSmooth(80, 58, d.abs()) *
              rSmooth(0.2, 0.9, t) *
              long;
      if (s.wave > 0) {
        final own = _lockTurn(j);
        off +=
            s.wave *
            z *
            math.sin((top - h) * s.waves * 2 * math.pi + own) *
            rSmooth(0.0, 0.3, t) *
            long;
      }
      off += s.flick * z * rSmooth(0.72, 1, t) * long;
      final a = d.abs();
      if (h > domeFrom) {
        // Over the skull's widest it is one round dome, and at the brow it
        // comes down flat to the hairline.
        final p = dome(d, h, off);
        final skin = _headAt(d <= -180 ? 180 : d, math.min(h, 0.93), 0.001);
        final flat = (1 - long) * rSmooth(0.1, 1, t);
        return _add(p, _mul(_sub(skin, p), flat));
      }
      final base = _headAt(d <= -180 ? 180 : d, math.max(h, 0.5), off);
      final fallen = math.max(0.0, 0.5 - h);
      if (fallen == 0) return (base.$1, f.chinY + h * k, base.$3);
      // (Under the skull's fullest it falls straight at the sides and in
      // to the neck behind.)
      final near = math.min(fallen, 0.75);
      final zm = f.headZ - 0.05 * k;
      final inn = 1 - near * (0.08 + 0.5 * rSmooth(110, 165, a));
      var x = d.abs() == 180 ? 0.0 : base.$1 * (1 - 0.06 * near);
      if (s.wave > 0 && x != 0) {
        x +=
            0.6 *
            s.wave *
            z *
            math.cos((top - h) * s.waves * 2 * math.pi + _lockTurn(j)) *
            rSmooth(0.0, 0.3, t);
      }
      return _clear(
        (x, f.chinY + h * k, zm + (base.$3 - zm) * inn),
        d,
        // (In front with room for the chest to move under it.)
        (a < 90 ? 0.02 : 0.012) * z + math.max(0, off) * 0.35,
      );
    }

    // Each row: how far down each column it is.
    final downs = [for (var r = 0; r <= last; r++) List.filled(cols, r / last)];
    if (hat != null && hat!.band == 0) {
      // Under a hat, hair in few rows bends where the hat's edge holds it:
      // a row of its own there, or what runs from above the edge to below
      // it would stand out through the hat.
      double over(int j, double t) {
        final d = deg(j);
        final held = _held(d);
        return high(j, t) - held;
      }

      for (var r = last - 1; r >= 0; r--) {
        final a = r / last, b = (r + 1) / last;
        final row = List.filled(cols, (a + b) / 2);
        var any = false;
        for (var j = 0; j < cols; j++) {
          if (over(j, a) <= 0 || over(j, b) > 0) continue;
          if (high(j, a) - high(j, b) < 0.15) continue;
          any = true;
          var (lo, hi) = (a, b);
          for (var n = 0; n < 20; n++) {
            final mid = (lo + hi) / 2;
            over(j, mid) > 0 ? lo = mid : hi = mid;
          }
          row[j] = lo.clamp(a + 0.1 / last, b - 0.1 / last);
        }
        if (any) downs.insert(r + 1, row);
      }
    }
    final rows = [
      for (final row in downs) [for (var j = 0; j < cols; j++) at(j, row[j])],
    ];
    final grid = <List<int>>[];
    final tip = _hairCorner((0, f.chinY + peak * k, f.headZ - 0.04 * k));
    grid.add([for (var j = 0; j <= cols; j++) tip]);
    final ups = const [
      [0.6],
      [0.85, 0.45],
      [0.93, 0.75, 0.42],
    ][s.crown - 1];
    for (final up in ups) {
      final row = [
        for (var j = 0; j < cols; j++)
          _hairCorner(
            dome(
              deg(j),
              _lerp(top, peak, up),
              LowHair._tab(s.full, deg(j)) * z,
            ),
          ),
      ];
      grid.add(row..add(row.first));
    }
    for (final r in rows) {
      final row = [for (final p in r) _hairCorner(p)];
      grid.add(row..add(row.first));
    }
    final sheet = _sheet(
      'locks',
      HAtlas.locks,
      grid,
      colP: [for (var j = 0; j <= cols; j++) deg(j)],
      rowP: [
        for (var i = 0; i < grid.length; i++)
          i <= ups.length ? 0 : downs[i - ups.length - 1].reduce(math.max),
      ],
      into: hairSheets,
    );
    _lining(sheet);
  }

  static double _lockTurn(int j) => (j % 24) * 2.4 + 0.7 * math.sin(j * 1.9);

  // The inner side of what hangs free, seen between it and the neck.
  void _lining(PSheet s) {
    // (Up past the brow all the way round: looking in beside the face you
    // see the hair behind it, never through it.)
    bool free(int i, int j) => [
      s.at(i, j),
      s.at(i + 1, j),
      s.at(i, j + 1),
      s.at(i + 1, j + 1),
    ].any((c) => corners[c].at.$2 < f.chinY + 0.88 * f.headH);
    var from = 0;
    while (from + 1 < s.rows &&
        ![for (var j = 0; j + 1 < s.cols; j++) j].any((j) => free(from, j))) {
      from++;
    }
    if (from + 1 >= s.rows) return;
    final n = s.rows - from;
    hairSheets.add(
      PSheet(
          'lining',
          HAtlas.lining,
          n,
          s.cols,
          s.ids.sublist(from * s.cols),
          s.us,
          [
            for (var i = 0; i < n; i++)
              (s.vs[from + i] - s.vs[from]) / (1 - s.vs[from]),
          ],
          colP: s.colP,
          rowP: s.rowP.sublist(from),
        )
        ..flip = true
        ..hole = (i, j) => !free(from + i, j),
    );
  }

  // ------------------------------------------------ pointed pieces

  // Hair [off] off the head at [h], [deg] round, falling straight once it
  // is under the skull's fullest.
  V3 _hairAt(double deg, double h, double off, double peak) {
    if (h > domeFrom) return _dome(deg, math.min(h, peak), off, peak);
    final base = _headAt(deg, math.max(h, 0.5), off);
    final fallen = (0.5 - h).clamp(0.0, 0.75);
    final zm = f.headZ - 0.05 * f.headH;
    final inn = 1 - fallen * (0.08 + 0.5 * rSmooth(110, 165, deg.abs()));
    return (
      base.$1 * (1 - 0.06 * fallen),
      f.chinY + h * f.headH,
      zm + (base.$3 - zm) * inn,
    );
  }

  void _chunk(LowHair s, LowChunk c, int i) {
    const rows = 4;
    final z = _size, peak = 1.105 + s.lift;
    final mid = (0.0, f.chinY + 0.55 * f.headH, f.headZ - 0.03 * f.headH);
    V3 way(double t) {
      final d = _lerp(c.deg, c.toDeg, t) + c.bow * math.sin(t * math.pi);
      final h = _lerp(c.h, c.toH, t);
      final full = LowHair._tab(s.full, d) + c.off;
      return _hairAt(d, h, (full + c.out * t * t) * z, peak);
    }

    final ts = [for (var r = 0; r <= rows; r++) r / rows];
    if (hat != null && hat!.band == 0) {
      // Under a hat it bends where the hat's edge holds it: a row of its
      // own there, or the piece from above the edge to below it would
      // stand out through the hat.
      double over(double t) {
        final d = _lerp(c.deg, c.toDeg, t) + c.bow * math.sin(t * math.pi);
        final held = _held(d);
        return _lerp(c.h, c.toH, t) - held;
      }

      for (var n = 0; n < 200; n++) {
        final a = n / 200, b = (n + 1) / 200;
        if ((over(a) > 0) == (over(b) > 0)) continue;
        if (ts.every((t) => (t - b).abs() > 0.02)) ts.add(b);
      }
      ts.sort();
    }
    double tab(List<double> of, double t) {
      final x = t * rows, i = math.min(rows - 1, x.floor());
      return _lerp(of[i], of[i + 1], x - i);
    }

    final grid = <List<int>>[];
    for (final t in ts) {
      final p = way(t);
      final along = _sub(
        way(math.min(1, t + 0.05)),
        way(math.max(0, t - 0.05)),
      );
      final up = _unit(_sub(p, mid));
      final side = _unit(_cross(along, up));
      final over = _unit(_cross(side, along));
      // Full near its root, then in to its point.
      final w =
          c.wide *
          z *
          _lerp(
            tab(const [0.75, 1.0, 1.0, 0.85, 0.0], t),
            tab(const [0.9, 1.0, 1.0, 1.0, 1.0], t),
            c.tip,
          ) /
          2;
      final y = c.high * z * tab(const [0.3, 0.8, 0.8, 0.55, 0.15], t);
      final low = _add(p, _mul(over, -0.3 * y));
      final l = _hairCorner(_add(low, _mul(side, w)));
      grid.add([
        l,
        _hairCorner(_add(p, _mul(over, y))),
        _hairCorner(_add(low, _mul(side, -w))),
        l,
      ]);
    }
    _sheet(
      'chunk${i % 4}',
      HAtlas.chunk(i % 4),
      grid,
      us: const [0, 0.42, 0.84, 1],
      colP: const [-1, 0, 1, 2],
      rowP: ts,
      into: hairSheets,
    );
  }

  // ------------------------------------------------ standing up

  void _puff(LowHair s, LowPuff p) {
    final k = f.headH;
    double deg(int j) => -180 + 360 * j / cols;
    final mid = (0.0, f.chinY + p.y * k, f.headZ + p.z * k);
    // (Under a hat in closer rows: it bends where the edge holds it.)
    final under = hat != null && hat!.band == 0 && !hat!.cups;
    // (With no bulge under its edge it grows out of the head.)
    final steps = [
      (0.0, 0.0),
      (0.0, p.under > 0 ? 0.62 : 0.2),
      (0.08, p.under > 0 ? 0.97 : 0.75),
      if (under) (0.16, 0.99),
      (0.25, 1.0),
      if (under) ...const [(0.32, 1.0), (0.38, 1.0)],
      (0.45, 1.0),
      if (under) ...const [(0.51, 1.0), (0.58, 1.0)],
      (0.65, 1.0),
      (0.84, 1.0),
    ];
    final grid = <List<int>>[
      for (final (n, (t, out)) in steps.indexed)
        () {
          final row = [
            for (var j = 0; j < cols; j++)
              () {
                final d = deg(j);
                final skin = _headAt(
                  d <= -180 ? 180 : d,
                  LowHair._tab(s.line, d),
                  n == 0 ? -0.004 : 0.004,
                );
                final v = _sub(skin, mid);
                final flat = math.sqrt(v.$1 * v.$1 + v.$3 * v.$3);
                final az = math.atan2(v.$1, v.$3);
                final low = math.atan2(v.$2, flat);
                final from = low - (n == 0 ? 0 : p.under * math.pi / 180);
                final e = from + (math.pi / 2 - from) * t;
                final dir = (
                  math.sin(az) * math.cos(e),
                  math.sin(e),
                  math.cos(az) * math.cos(e),
                );
                final r =
                    k /
                    math.pow(
                      math.pow(dir.$1.abs() / p.wide, p.square) +
                          math.pow(dir.$2.abs() / p.high, p.square) +
                          math.pow(dir.$3.abs() / p.deep, p.square),
                      1 / p.square,
                    );
                final own =
                    1 + p.lump * math.sin(j * 2.4 + n * 1.7) * (n == 0 ? 0 : 1);
                final q = _add(
                  mid,
                  _mul(dir, _lerp(_len(v), math.max(r, _len(v)) * own, out)),
                );
                return _hairCorner((
                  d.abs() == 180 ? 0 : q.$1,
                  q.$2,
                  q.$3,
                ), stiff: true);
              }(),
          ];
          return row..add(row.first);
        }(),
    ];
    final tip = _hairCorner((
      0,
      mid.$2 + p.high * k * (1 + p.lump),
      mid.$3,
    ), stiff: true);
    grid.add([for (var j = 0; j <= cols; j++) tip]);
    _sheet(
      'locks',
      HAtlas.locks,
      grid.reversed.toList(),
      colP: [for (var j = 0; j <= cols; j++) deg(j)],
      rowP: [for (var i = 0; i < grid.length; i++) i / (grid.length - 1)],
      into: hairSheets,
    );
  }

  // ------------------------------------------------ tails

  void _tail(LowTail t, String name, List<PSheet> into, PRect rect) {
    final k = f.headH, z = _size;
    const n = 6, rows = 7;
    for (final side in t.deg == 180 ? const [1.0] : const [1.0, -1.0]) {
      final d = t.deg * side;
      final from = into == hatSheets ? t.from : math.min(t.from, tieUnder(d));
      final root = _headAt(d, from, 0);
      final way = d * math.pi / 180;
      final out = (math.sin(way), 0.0, math.cos(way));
      final grid = <List<int>>[];
      for (var i = 0; i <= rows; i++) {
        final u = i / rows;
        final ends = i == 0 || i == rows;
        // Out from its tie, then down.
        // (A hat's tie goes out over thick hair coming from under it.)
        final over = into == hatSheets && t.deg > 120 && _thick(d) ? 0.045 : 0;
        final o =
            t.out * z * rSmooth(0, 0.3, u) * (1 - 0.35 * u) +
            over * z * rSmooth(0, 0.35, u);
        final y = from - t.length * math.pow(u, 1.3);
        var c = _add((root.$1, f.chinY + y * k, root.$3), _mul(out, o));
        final r =
            t.thick *
            z *
            (ends
                ? 0
                : (0.55 + 0.45 * rSmooth(0.1, 0.35, u)) *
                      _lerp(1, t.tip, rSmooth(0.45, 1, u)));
        c = _clear(c, d, r * 0.9 + 0.006);
        final row = [
          for (var j = 0; j < n; j++)
            _hairCorner((
              c.$1 + r * math.sin(j * 2 * math.pi / n),
              c.$2,
              c.$3 + r * 0.8 * math.cos(j * 2 * math.pi / n),
            )),
        ];
        grid.add(row..add(row.first));
      }
      _sheet(
        name,
        rect,
        grid,
        colP: [for (var j = 0; j <= n; j++) j * 360 / n],
        rowP: [for (var i = 0; i <= rows; i++) i / rows],
        into: into,
      );
    }
  }

  // ------------------------------------------------ hats

  static const hatCols = 20;

  // Where the cups of ear defenders sit (shares of the head's height, back
  // from its middle and up) and how big they are (metres).
  static const _cupZ = -0.075, _cupY = 0.485;
  static const _cupWide = 0.029, _cupHigh = 0.037;

  // Hair at [p] held in by ear defenders: flat under a cup, and not far
  // out under the arch.
  V3 _underCups(V3 p) {
    final k = f.headH;
    final y = (p.$2 - f.chinY) / k, back = (p.$3 - f.headZ) / k;
    final far = math.sqrt(
      math.pow(y - _cupY, 2) + math.pow((back - _cupZ) * 1.15, 2),
    );
    var x = p.$1, up = p.$2;
    final cup = rSmooth(0.3, 0.17, far);
    final room = (_sideAt(_cupZ, 0.5) + 0.03) * k;
    if (x.abs() > room) x = _lerp(x, room * x.sign, cup);
    final arch = rSmooth(0.17, 0.06, (back - _cupZ).abs());
    final from = f.chinY + 0.6 * k;
    if (up > from) {
      final r = math.sqrt(x * x + (up - from) * (up - from));
      final most = 0.5 * k;
      if (r > most) {
        final m = _lerp(1, most / r, arch);
        x *= m;
        up = from + (up - from) * m;
      }
    }
    return (x, up, p.$3);
  }

  void _cups() {
    final k = f.headH, z = _size;
    int c(V3 p) => _c(p, const {FJ.head: 1}, head: 1);
    final at = [for (final c in corners) c.at];
    final solid = [
      for (final s in [...sheets, ...hairSheets])
        if (const {'head', 'cap'}.contains(s.name) || hairSheets.contains(s))
          () {
            final t = triangles(s, at);
            return [
              for (var i = 0; i < t.length; i += 3)
                (at[s.ids[t[i]]], at[s.ids[t[i + 1]]], at[s.ids[t[i + 2]]]),
            ];
          }(),
    ].expand((t) => t).toList();
    // How far out the head or the hair goes from [from] along [way].
    double out(V3 from, V3 way) {
      var most = 0.0;
      for (final (a, b, c) in solid) {
        final hit = Ps2Glasses._along(from, way, a, b, c);
        if (hit != null) most = math.max(most, hit);
      }
      return most;
    }

    final midY = f.chinY + _cupY * k, midZ = f.headZ + _cupZ * k;
    double side(double y, double back) => math.max(
      out((0, y, back), const (1, 0, 0)),
      out((0, y, back), const (-1, 0, 0)),
    );
    const n = 10;
    (double, double) edge(int j, double r) {
      final a = 2 * math.pi * j / n;
      return (
        midY + math.sin(a) * _cupHigh * z * r,
        midZ + math.cos(a) * _cupWide * z * r,
      );
    }

    // (The cushion lies on the head all round, its outer side level.)
    final lies = [
      for (var j = 0; j < n; j++)
        () {
          final (y, back) = edge(j, 0.9);
          return side(y, back);
        }(),
    ];
    final face = lies.reduce(math.max);
    for (final way in const [1.0, -1.0]) {
      List<int> ring(double r, double Function(int j) x) {
        final row = [
          for (var j = 0; j < n; j++)
            () {
              final (y, back) = edge(j, r);
              return c((way * x(j), y, back));
            }(),
        ];
        return row..add(row.first);
      }

      final tip = c((way * (face + 0.05 * z), midY, midZ));
      _sheet(
        'cup',
        HAtlas.brim,
        [
          ring(0.94, (j) => lies[j] - 0.004),
          ring(1.04, (j) => _lerp(lies[j], face, 0.5) + 0.007 * z),
          ring(1.0, (_) => face + 0.016 * z),
          ring(0.88, (_) => face + 0.017 * z),
          ring(0.97, (_) => face + 0.021 * z),
          ring(0.9, (_) => face + 0.039 * z),
          ring(0.62, (_) => face + 0.048 * z),
          List.filled(n + 1, tip),
        ],
        colP: [for (var j = 0; j <= n; j++) j * 360 / n],
        rowP: const [0, 1, 2, 2.5, 3, 4, 5, 6],
        into: hatSheets,
      );
    }

    // The arch, clear of all that is under it and level on both sides.
    const steps = 16;
    final r = [
      for (var i = 0; i <= steps; i++)
        () {
          final a = math.pi * i / steps;
          var most = 0.0;
          for (final (over, back) in const [
            (1.0, -0.013), (1.0, 0.0), (1.0, 0.013), //
            (-1.0, -0.013), (-1.0, 0.0), (-1.0, 0.013),
          ]) {
            most = math.max(
              most,
              out(
                (0, midY, midZ + back * z),
                (over * math.cos(a), math.sin(a), 0),
              ),
            );
          }
          return most + 0.004 * z;
        }(),
    ];
    r[0] = r[steps] = face + 0.03 * z;
    r[1] = r[steps - 1] = math.max(r[1], face + 0.031 * z);
    for (var pass = 0; pass < 12; pass++) {
      for (var i = 1; i < steps; i++) {
        r[i] = math.max(r[i], (r[i - 1] + r[i + 1]) / 2);
      }
    }
    _sheet(
      'crown',
      HAtlas.crown,
      [
        for (var i = 0; i <= steps; i++)
          () {
            final a = math.pi * i / steps;
            // (Narrower where it goes into the cups.)
            final wide = (i < 2 || i > steps - 2 ? 0.007 : 0.013) * z;
            final row = [
              for (final (o, b) in const [
                (0.0, -1.0), (1.0, -0.8), (1.0, 0.8), (0.0, 1.0), //
              ])
                c((
                  math.cos(a) * (r[i] + o * 0.008 * z),
                  midY + math.sin(a) * (r[i] + o * 0.008 * z),
                  midZ + b * wide,
                )),
            ];
            return row..add(row.first);
          }(),
      ],
      colP: const [0, 1, 2, 3, 4],
      rowP: [for (var i = 0; i <= steps; i++) i / steps],
      into: hatSheets,
    );
  }

  void _hat(LowHat s) {
    if (s.cups) return _cups();
    if (s.helmet) return _helmet(s);
    final k = f.headH, z = _size;
    double deg(int j) => -180 + 360 * j / hatCols;
    int c(V3 p) => _c(p, const {FJ.head: 1}, head: 1);
    // (A band goes over thin hair all round, and inside thick hair.)
    double over(double d) => s.band > 0 && !_thick(d) ? 0.006 : 0;
    V3 leant(V3 p) {
      final h = (p.$2 - f.chinY) / k;
      return (
        p.$1 + s.side * z * rSmooth(0.74, s.peak, h),
        p.$2 - 0.5 * s.side * z * rSmooth(0.74, 1, h) * (p.$1 / (0.1 * z)),
        p.$3 - s.lean * rSmooth(0.8, s.peak, h),
      );
    }

    List<int> ring(double t, double off, [double lift = 0]) {
      final row = [
        for (var j = 0; j < hatCols; j++)
          () {
            final d = deg(j), line = hatLine(d);
            final h = s.band > 0
                ? line + s.band * t + lift
                : _lerp(line, 0.88, t) + lift;
            final o = (off + over(d)) * z;
            if (h <= domeFrom) {
              return c(leant(_headAt(d <= -180 ? 180 : d, h, o)));
            }
            if (s.band > 0) {
              // (On the hair's own dome.)
              return c(_dome(d, h, o, 1.105 + (hair.shape?.lift ?? 0) * 0.5));
            }
            return c(leant(_dome(d, h, o, s.peak, s.square)));
          }(),
      ];
      return row..add(row.first);
    }

    final grid = <List<int>>[], rowP = <double>[];
    void add(List<int> row, double at) {
      grid.add(row);
      rowP.add(at);
    }

    if (s.band > 0) {
      add(ring(0, 0.002), 0);
      add(ring(0, 0.013), 1);
      add(ring(0.5, 0.016), 1.5);
      add(ring(1, 0.013), 2);
      add(ring(1, 0.002), 3);
    } else {
      add(ring(0, 0.002), -3);
      if (s.turned > 0) {
        // The turned-up edge, standing off what is over it.
        final o = s.rows.first.$2;
        add(ring(0, o + 0.007), -2);
        add(ring(0, o + 0.01, s.turned), -1);
        add(ring(0, o, s.turned + 0.006), 0);
      }
      for (final (t, off) in s.rows) {
        if (s.turned > 0 && t == 0) continue;
        add(ring(t, off), t);
      }
      final off = s.rows.last.$2 * z;
      for (final up in const [0.42, 0.75, 0.93]) {
        final h = _lerp(0.88, s.peak, up);
        final row = [
          for (var j = 0; j < hatCols; j++)
            c(leant(_dome(deg(j), h, off, s.peak, s.square))),
        ];
        add(row..add(row.first), 1 + up);
      }
      final tip = c(
        leant((0, f.chinY + (s.peak + 0.004) * k, f.headZ - 0.04 * k)),
      );
      add([for (var j = 0; j <= hatCols; j++) tip], 2);
    }
    _sheet(
      'crown',
      HAtlas.crown,
      grid.reversed.toList(),
      colP: [for (var j = 0; j <= hatCols; j++) deg(j)],
      rowP: rowP.reversed.toList(),
      into: hatSheets,
    );
    if (s.brim case final b?) _brim(b, s);
    for (final t in s.tails) {
      _tail(t, 'knot', hatSheets, HAtlas.knot);
    }
    _hatPieces(s);
  }

  void _helmet(LowHat s) {
    final k = f.headH, z = _size;
    int c(V3 p) => _c(p, const {FJ.head: 1}, head: 1);
    // The head at its widest, and its nose.
    var wide = 0.0, ahead = 0.0, behind = 0.0;
    for (var h = 0.0; h <= 0.9; h += 0.05) {
      wide = math.max(wide, _headAt(90, h).$1);
      ahead = math.max(ahead, _headAt(0, h).$3 - f.headZ);
      behind = math.max(behind, f.headZ - _headAt(180, h).$3);
    }
    wide += 0.031 * z;
    ahead += 0.012 * z;
    behind += 0.03 * z;
    // A place on it: [d] round, [h] up; its share of the width and of the
    // depth ahead and behind; how far its front stands out as a snout (a
    // wedge) or a brow (round).
    V3 at(
      double d,
      double h,
      double w,
      double a,
      double b, [
      double snout = 0,
      double brow = 0,
    ]) {
      final r = d * math.pi / 180;
      final x = math.sin(r), y = math.cos(r);
      final q = math
          .pow(math.pow(x.abs(), 2.3) + math.pow(y.abs(), 2.3), 1 / 2.3)
          .toDouble();
      final wedge = math.pow(math.max(0.0, 1 - d.abs() / 72), 1.2);
      return (
        d.abs() == 180 ? 0 : x / q * wide * w,
        f.chinY + h * k,
        f.headZ +
            y / q * (y > 0 ? ahead * a : behind * b) +
            (snout * wedge + brow * rSmooth(62, 8, d.abs())) * z,
      );
    }

    // Round it: close columns over the eyes' port and the snout.
    const degs = <double>[
      -180, -158, -135, -110, -85, -62, -48, -24, 0, //
      24, 48, 62, 85, 110, 135, 158, 180,
    ];
    final grid = <List<int>>[], rowP = <double>[];
    void ring(V3 Function(double d) p) {
      final row = [for (final d in degs.take(degs.length - 1)) c(p(d))];
      grid.add(row..add(row.first));
      rowP.add(grid.length - 1);
    }

    // Its lower edge rises behind, clear of the neck; the guard's top
    // edge rises from the snout to the cheeks.
    double back(double d) => rSmooth(50, 180, d.abs());
    double cheek(double d) => rSmooth(0, 62, d.abs());
    ring((d) => at(d, -0.03 + 0.035 * back(d), 0.74, 0.74, 0.7, 0.03));
    ring((d) => at(d, -0.085 + 0.035 * back(d), 0.86, 0.86, 0.8, 0.052));
    ring((d) => at(d, 0.03 + 0.02 * back(d), 0.96, 0.93, 0.93, 0.072));
    ring((d) => at(d, 0.16, 1, 0.96, 1, 0.082));
    ring((d) => at(d, 0.29 + 0.09 * cheek(d), 1.01, 0.97, 1, 0.058));
    // The port: set back to just off the face between the guard and the
    // brow.
    for (final (h, up) in const [(0.35, 0.07), (0.665, 0.0)]) {
      ring((d) {
        final a = d.abs();
        if (a > 55) return at(d, h + up * cheek(d), 1.02, 1, 1.02);
        final r = _lerp(0.97, 0.955, a / 48);
        return at(d, h + up * cheek(d), r, r, r);
      });
    }
    // (How high; how wide; how far ahead, behind; the brow.)
    const dome = <(double, double, double, double, double)>[
      (0.71, 1.04, 1.02, 1.03, 0.02),
      (0.88, 0.98, 0.95, 0.98, 0.004),
      (1.03, 0.8, 0.76, 0.8, 0),
      (1.13, 0.5, 0.48, 0.5, 0),
    ];
    for (final (h, w, a, b, brow) in dome) {
      ring((d) => at(d, h, w, a, b, 0, brow));
    }
    final tip = c((0, f.chinY + 1.165 * k, f.headZ - 0.005));
    grid.add([for (var j = 0; j < degs.length; j++) tip]);
    rowP.add(grid.length - 1);
    _sheet(
      'crown',
      HAtlas.crown,
      grid.reversed.toList(),
      colP: degs,
      rowP: rowP.reversed.toList(),
      us: [for (final d in degs) (d + 180) / 360],
      into: hatSheets,
    );

    // The goggles in the port: a frame and its lens round the face, its
    // ends out on the shell where the strap goes on.
    const gDegs = <double>[-57, -40, -20, 0, 20, 40, 57];
    final goggles = <List<int>>[];
    for (final (out, row) in const [(0.0, 0), (1.0, 1), (1.0, 2), (0.0, 3)]) {
      goggles.add([
        for (final d in gDegs)
          () {
            final a = d.abs(), end = a > 50;
            // (Higher over the nose, lower on the cheeks.)
            final low = 0.4 + 0.045 * rSmooth(26, 4, a) + 0.03 * cheek(d);
            final h = switch (row) {
              0 => 0.668,
              1 => 0.648,
              2 => low,
              _ => low - 0.02,
            };
            final r = end
                ? 1.03 + 0.012 * out
                : _lerp(0.96, 0.955, a / 48) +
                      out * _lerp(0.024 * z / ahead, 0.09, a / 40);
            return c(at(d, end ? _lerp(h, 0.53, 0.35) : h, r, r, r));
          }(),
      ]);
    }
    _sheet(
      'goggles',
      HAtlas.goggles,
      goggles,
      colP: gDegs,
      rowP: const [0, 1, 2, 3],
      us: [for (final d in gDegs) (d + 57) / 114],
      into: hatSheets,
    );

    // The peak: moulded, long and wide, rising from the brow, its sides
    // coming back down onto the shell.
    V3 onDome(double d, double h) {
      var i = 0;
      while (i + 2 < dome.length && dome[i + 1].$1 < h) {
        i++;
      }
      final a = dome[i], b = dome[i + 1];
      final t = ((h - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
      return at(
        d,
        h,
        _lerp(a.$2, b.$2, t),
        _lerp(a.$3, b.$3, t),
        _lerp(a.$4, b.$4, t),
        0,
        _lerp(a.$5, b.$5, t),
      );
    }

    // (Across it: its two outer columns are the foot of a wall down each
    // side.)
    const across = <double>[-1, -0.86, -0.45, 0, 0.45, 0.86, 1];
    final peak = <List<int>>[];
    for (final t in const [0.0, 0.45, 1.0]) {
      peak.add([
        for (final v in across)
          () {
            final foot = v.abs() == 1;
            final u = foot ? 0.9 * v : v;
            final wall = foot ? _lerp(0.03, 0.013, t) * z : 0.0;
            final root = onDome(u * 68, 0.935 - 0.17 * u * u - wall / k);
            final end = (
              u * 0.09 * z,
              f.chinY + (1.005 - 0.05 * u * u) * k - wall,
              f.headZ + ahead + (0.13 - 0.035 * u * u) * z,
            );
            return c((
              _lerp(root.$1 * 0.985, end.$1, t) * (foot ? 1.03 : 1),
              _lerp(root.$2, end.$2, t) + 0.012 * z * math.sin(math.pi * t),
              _lerp(root.$3 - 0.003 * z, end.$3, t),
            ));
          }(),
      ]);
    }
    final top = _sheet(
      'brim',
      HAtlas.brim,
      peak,
      colP: across,
      rowP: const [0, 0.45, 1],
      into: hatSheets,
    )..face = 1;
    hatSheets.add(
      PSheet(
        'under',
        HAtlas.under,
        top.rows,
        top.cols,
        top.ids,
        top.us,
        top.vs,
        colP: across,
        rowP: top.rowP,
      )..face = -1,
    );
  }

  void _brim(LowBrim b, LowHat s) {
    final z = _size, whole = b.to - b.from >= 360;
    final n = whole ? hatCols : 10;
    int c(V3 p) => _c(p, const {FJ.head: 1}, head: 1);
    double deg(int j) => b.from + (b.to - b.from) * j / n;
    final grid = <List<int>>[];
    for (final t in const [0.0, 0.5, 1.0]) {
      final row = [
        for (var j = 0; j < (whole ? n : n + 1); j++)
          () {
            final d = deg(j);
            final e = _headAt(
              d <= -180 ? d + 360 : (d > 180 ? d - 360 : d),
              hatLine(d) + 0.012,
              (s.rows.first.$2 - 0.002) * z,
            );
            final a = d * math.pi / 180;
            // (A peak goes out one way, its corners rounded; a brim all
            // round goes out from the head.)
            final mid = (b.from + b.to) / 2 * math.pi / 180;
            final out = LowHair._tab(b.out, d) * z * t;
            final way = whole
                ? (math.sin(a), math.cos(a))
                : (
                    _lerp(math.sin(mid), math.sin(a), 0.25),
                    _lerp(math.cos(mid), math.cos(a), 0.25),
                  );
            final side = whole
                ? 0.0
                : (d * 1.0 - (b.from + b.to) / 2) / ((b.to - b.from) / 2);
            return c((
              e.$1 + way.$1 * out,
              e.$2 -
                  LowHair._tab(b.down, d) * z * t -
                  b.bow * z * side * side * t,
              e.$3 + way.$2 * out,
            ));
          }(),
      ];
      grid.add(whole ? (row..add(row.first)) : row);
    }
    final colP = [for (var j = 0; j <= n; j++) deg(j)];
    final sheet = _sheet(
      'brim',
      HAtlas.brim,
      grid,
      colP: colP,
      rowP: const [0, 0.5, 1],
      into: hatSheets,
    )..face = 1;
    hatSheets.add(
      PSheet(
        'under',
        HAtlas.under,
        sheet.rows,
        sheet.cols,
        sheet.ids,
        sheet.us,
        sheet.vs,
        colP: colP,
        rowP: sheet.rowP,
      )..face = -1,
    );
  }
}
