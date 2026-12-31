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
    final (x, z) = form.headShare(deg, math.min(h, 0.9));
    final r = math.sqrt(x * x + z * z) * f.headH + 0.006;
    if (h <= 0.9) return r;
    final t = (h - 0.9) / 0.14;
    return r * math.sqrt(math.max(0, 1 - t * t));
  }

  // [p] of the hair pressed flat where the hat is on it.
  V3 _pressed(V3 p) {
    final k = f.headH, z = p.$3 - _skullMid;
    var h = (p.$2 - f.chinY) / k;
    final r = math.sqrt(p.$1 * p.$1 + z * z);
    if (h < 0.05) return p;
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
    final held = _thick(deg) ? line - 0.13 - _droop(deg) : line - 0.015;
    final on = rSmooth(held - (_thick(deg) ? 0.2 : 0.185), held, h);
    if (h > 0.9) h = math.min(1.03, 0.9 + (h - 0.9) * _lerp(1, 0.6, on));
    final m = to(_hatRoom(deg, h), on);
    return (p.$1 * m, f.chinY + h * k, _skullMid + z * m);
  }

  // How far below the hat's edge its brim hangs [deg] round.
  double _droop(double deg) {
    final b = hat!.brim;
    if (b == null) return 0;
    var d = deg;
    while (d < b.from - 14) {
      d += 360;
    }
    if (d > b.to + 14) return 0;
    return (LowHair._tab(b.down, d) + b.bow) * _size / f.headH;
  }

  // Whether the hair stands well off the head [deg] round.
  bool _thick(double deg) {
    final s = hair.shape;
    if (s == null) return false;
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
        final held = _thick(d)
            ? hatLine(d) - 0.13 - _droop(d)
            : hatLine(d) - 0.015;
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
        final held = _thick(d)
            ? hatLine(d) - 0.13 - _droop(d)
            : hatLine(d) - 0.015;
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
    // (With no bulge under its edge it grows out of the head.)
    final steps = [
      (0.0, 0.0),
      (0.0, p.under > 0 ? 0.62 : 0.2),
      (0.08, p.under > 0 ? 0.97 : 0.75),
      (0.25, 1.0),
      if (hat != null && hat!.band == 0) (0.35, 1.0),
      (0.45, 1.0),
      if (hat != null && hat!.band == 0) (0.55, 1.0),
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
      final root = _headAt(d, t.from, 0);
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
        final y = t.from - t.length * math.pow(u, 1.3);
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
    // (Every piece faces away from the middle of the head.)
    final mid = c((0, f.chinY + 0.5 * k, f.headZ));
    double tab(List<double> t, double x) {
      if (x <= t[0]) return t[1];
      for (var i = 2; i < t.length; i += 2) {
        if (x <= t[i]) {
          return _lerp(t[i - 1], t[i + 1], (x - t[i - 2]) / (t[i] - t[i - 2]));
        }
      }
      return t.last;
    }

    V3 mix(V3 a, V3 b, double t) =>
        (_lerp(a.$1, b.$1, t), _lerp(a.$2, b.$2, t), _lerp(a.$3, b.$3, t));
    // A place on it: [d] round, [h] up; its share of the width and of the
    // depth ahead and behind; how far its front stands out: flat across
    // the middle, straight back from there to the cheeks.
    V3 at(
      double d,
      double h,
      double w,
      double a,
      double b, [
      double out = 0,
      double shift = 0,
    ]) {
      final r = d * math.pi / 180;
      final x = math.sin(r), y = math.cos(r);
      final q = math
          .pow(math.pow(x.abs(), 2.3) + math.pow(y.abs(), 2.3), 1 / 2.3)
          .toDouble();
      final wedge = ((75 - d.abs()) / 60).clamp(0.0, 1.0);
      return (
        d.abs() == 180 ? 0 : x / q * wide * w,
        f.chinY + h * k,
        f.headZ +
            y / q * (y > 0 ? ahead * a : behind * b) +
            (out * wedge + shift) * z,
      );
    }

    // A piece of its own: its corners are no other piece's, so the edge
    // between two pieces is a hard crease.
    PSheet piece(
      String name,
      PRect rect,
      List<List<V3>> points,
      List<double> colP,
      List<double> rowP, {
      bool ring = false,
      List<double>? us,
    }) {
      final ids = <V3, int>{};
      final grid = [
        for (final row in points)
          [
            for (final p in row) ids.putIfAbsent(p, () => c(p)),
            if (ring) ids[row.first]!,
          ],
      ];
      return _sheet(
        name,
        rect,
        grid,
        colP: colP,
        rowP: rowP,
        us: us,
        into: hatSheets,
      )..mid = mid;
    }

    // The shell's rings, from inside its lower edge up. The edge is cut
    // back under a long chin bar; the bar's blunt end and the cheeks'
    // widest line are one crease right round; over it the port's rim, the
    // port set back to just off the face, the brow; then the belt: the
    // forehead in front, a spoiler's edge kicked out behind.
    V3 r0(double d) => at(
      d,
      tab(const [0, -0.02, 62, 0.0, 180, 0.13], d.abs()),
      0.72,
      0.7,
      0.68,
      0.03,
    );
    V3 r1(double d) => at(
      d,
      tab(const [0, -0.1, 62, -0.07, 180, 0.09], d.abs()),
      0.82,
      0.84,
      0.76,
      0.03,
    );
    V3 r2(double d) => at(
      d,
      tab(const [0, 0.1, 62, 0.17, 180, 0.3], d.abs()),
      1.03,
      0.95,
      0.99,
      0.098,
    );
    V3 r3(double d) => at(
      d,
      tab(const [0, 0.215, 62, 0.26, 180, 0.35], d.abs()),
      1.08,
      0.97,
      1.03,
      0.106,
    );
    V3 r4(double d) => at(
      d,
      tab(const [0, 0.33, 42, 0.4, 62, 0.46, 180, 0.49], d.abs()),
      0.99,
      0.97,
      0.97,
      0.062,
    );
    V3 r7(double d) => at(
      d,
      tab(const [0, 0.705, 20, 0.705, 42, 0.69, 62, 0.61, 180, 0.61], d.abs()),
      1.02,
      1.02,
      0.98,
      0.03,
    );
    V3 r8(double d) => at(
      d,
      tab(const [0, 0.86, 62, 0.8, 110, 0.82, 180, 0.87], d.abs()),
      0.97,
      0.93,
      tab(const [0, 1, 110, 1.04, 150, 1.18, 180, 1.24], d.abs()),
    );
    // (The port comes to a point at each side, on the rim.)
    V3 port(double d, List<double> high) {
      final a = d.abs();
      if (a > 50) return mix(r4(d), r7(d), 0.5);
      final r = _lerp(0.97, 0.955, a / 42);
      return at(d, tab(high, a), r, r, r);
    }

    V3 r5(double d) => port(d, const [0, 0.365, 20, 0.38, 42, 0.44]);

    V3 r6(double d) => port(d, const [0, 0.665, 20, 0.665, 42, 0.635]);
    // (Under the spoiler.)
    V3 r7b(double d) => d.abs() < 63
        ? mix(r7(d), r8(d), 0.5)
        : at(
            d,
            tab(const [62, 0.7, 110, 0.72, 180, 0.76], d.abs()),
            1.06,
            1,
            0.96,
          );
    V3 r9(double d) =>
        at(d, tab(const [0, 1.02, 180, 1.07], d.abs()), 0.78, 0.66, 0.92);
    V3 r9b(double d) => at(d, 1.12, 0.48, 0.34, 0.6);
    final tip = (0.0, f.chinY + 1.155 * k, f.headZ - 0.25 * behind);

    const round = <double>[
      -180, -158, -135, -110, -85, -62, -42, -20, 0, //
      20, 42, 62, 85, 110, 135, 158,
    ];
    const roundP = <double>[...round, 180];
    final roundUs = [for (final d in roundP) (d + 180) / 360];
    List<V3> all(V3 Function(double d) row, List<double> degs) => [
      for (final d in degs) row(d),
    ];
    piece(
      'crown',
      const PRect(0, 0, 512, 112),
      [
        [for (final _ in round) tip],
        all(r9b, round),
        all(r9, round),
        all(r8, round),
      ],
      roundP,
      const [11, 10, 9, 8],
      ring: true,
      us: roundUs,
    );
    // The sides and the back, from the cheeks' crease up to the belt.
    const back = <double>[
      62, 85, 110, 135, 158, 180, -158, -135, -110, -85, -62, //
    ];
    piece(
      'side',
      const PRect(0, 112, 512, 88),
      [
        for (final row in [r8, r7b, r7, r4, r3]) all(row, back),
      ],
      [for (final d in back) d < 0 ? d + 360 : d],
      const [8, 7.5, 7, 4, 3],
      us: [for (final d in back) ((d < 0 ? d + 360 : d) - 62) / 236],
    );
    // The face of it: the bar's top, the port, the brow.
    const front = <double>[-62, -42, -20, 0, 20, 42, 62];
    piece(
      'face',
      const PRect(0, 200, 256, 120),
      [
        for (final row in [r8, r7, r6, r5, r4, r3]) all(row, front),
      ],
      front,
      const [8, 7, 6, 5, 4, 3],
      us: [for (final d in front) (d + 62) / 124],
    );
    // Under the crease: a band straight down, then cut in to the edge.
    piece(
      'jaw',
      const PRect(0, 320, 512, 24),
      [all(r3, round), all(r2, round)],
      roundP,
      const [3, 2],
      ring: true,
      us: roundUs,
    );
    piece(
      'chin',
      const PRect(0, 344, 512, 40),
      [
        for (final row in [r2, r1, r0]) all(row, round),
      ],
      roundP,
      const [2, 1, 0],
      ring: true,
      us: roundUs,
    );

    // The mouth's vent, standing out of the bar's end.
    final end = mix(r2(0), r3(0), 0.5).$3;
    List<V3> box(double w, double low, double high, double out) => [
      for (final (x, h) in [(-w, low), (w, low), (w, high), (-w, high)])
        (x * z, f.chinY + h * k, end + out * z),
    ];
    piece(
      'vent',
      const PRect(384, 384, 128, 64),
      [
        box(0.04, 0.095, 0.22, -0.006),
        box(0.027, 0.118, 0.197, 0.022),
        [
          for (var i = 0; i < 4; i++)
            (0.0, f.chinY + 0.157 * k, end + 0.022 * z),
        ],
      ],
      const [0, 1, 2, 3, 4],
      const [0, 1, 2],
      ring: true,
    );

    for (final way in const [1.0, -1.0]) {
      V3 turned(V3 p) => (p.$1 * way, p.$2, p.$3);
      // A ridge back over the top on each side of the middle, its tail
      // out past the spoiler.
      piece(
        'fin',
        const PRect(128, 384, 128, 64),
        [
          for (final (far, h, lift) in const [
            (0.55, 1.03, 0.0),
            (0.2, 1.165, 1.0),
            (-0.25, 1.2, 1.0),
            (-0.65, 1.17, 1.0),
            (-1.0, 1.075, 1.0),
            (-1.42, 0.885, 0.0),
          ])
            [
              for (final (x, down) in const [
                (0.012, 0.055),
                (0.037, 0.0),
                (0.066, 0.07),
              ])
                turned((
                  _lerp(0.037, x, lift) * z,
                  f.chinY + (h - down * lift) * k,
                  f.headZ + far * (far > 0 ? ahead : behind),
                )),
            ],
        ],
        const [0, 1, 2],
        const [0, 1, 2, 3, 4, 5],
      );
      // A blade along each cheek, standing off the shell over the crease.
      V3 cheek(double d, double h, double off) {
        final r = 1.02 + off * z / wide;
        return turned(at(d, h, r, r, r));
      }

      piece(
        'gill',
        const PRect(256, 384, 128, 64),
        [
          for (final (d, h, lift) in const [
            (66.0, 0.4, 0.0),
            (90.0, 0.385, 1.0),
            (124.0, 0.385, 1.25),
            (146.0, 0.4, 0.2),
          ])
            [
              for (final (up, off) in const [
                (0.045, -0.008),
                (0.0, 0.02),
                (-0.07, -0.008),
              ])
                cheek(d, h + up * lift.clamp(0, 1), off * lift),
            ],
        ],
        const [0, 1, 2],
        const [0, 1, 2, 3],
      );
    }

    // The goggles in the port: a frame and its lens round the face, its
    // ends out on the rim where the strap goes on.
    const gDegs = <double>[-57, -40, -20, 0, 20, 40, 57];
    piece(
      'goggles',
      HAtlas.goggles,
      [
        for (final (out, row) in const [(0.0, 0), (1.0, 1), (1.0, 2), (0.0, 3)])
          [
            for (final d in gDegs)
              () {
                final a = d.abs(), last = a > 50;
                final low = tab(const [
                  0,
                  0.42,
                  9,
                  0.42,
                  20,
                  0.395,
                  40,
                  0.445,
                ], a);
                final high = tab(const [0, 0.652, 20, 0.652, 40, 0.632], a);
                final h = switch (row) {
                  0 => high + 0.016,
                  1 => high,
                  2 => low,
                  _ => low - 0.02,
                };
                final r = last
                    ? 1.035 + 0.012 * out
                    : _lerp(0.96, 0.955, a / 48) +
                          out * _lerp(0.024 * z / ahead, 0.09, a / 40);
                return at(d, last ? _lerp(h, 0.535, 0.4) : h, r, r, r);
              }(),
          ],
      ],
      gDegs,
      const [0, 1, 2, 3],
      us: [for (final d in gDegs) (d + 57) / 114],
    );

    // The peak: a long wide wedge, thick where it comes off the shell; a
    // ridge along its middle, a fin standing up along each side over a
    // wall down onto the shell, its front edge cut to three points.
    for (final way in const [1.0, -1.0]) {
      const across = <(double, double, double, double, double, double)>[
        (0.0, 0.6, 0.0, 1.09, 0.16, 0.012),
        (24.0, 0.55, 0.038, 1.07, 0.118, 0.0),
        (56.0, 0.22, 0.082, 1.04, 0.132, 0.0),
        (63.0, 0.2, 0.092, 1.04, 0.142, 0.013),
        (67.0, -0.45, 0.097, 1.04, 0.124, -0.02),
      ];
      V3 on(int j, double t, bool under) {
        final (d, at, x, h, far, lift) = across[j];
        final root = mix(r8(d), r9(d), under ? at - 0.6 : at);
        final end = (x * z, f.chinY + h * k, f.headZ + ahead + far * z);
        final p = mix(root, end, t);
        final up = under && lift > 0
            ? 0.0
            : (lift > 0 ? lift * (1 - t * t) : lift);
        return (
          p.$1 * way * (up > 0 && d > 0 ? 1 + 0.05 * (1 - t) : 1),
          p.$2 +
              up * z * (up < 0 ? t : 1) +
              (under ? 0.004 : 0.012) * z * math.sin(math.pi * t),
          p.$3,
        );
      }

      const rows = <double>[0, 0.5, 1];
      piece(
        'brim',
        const PRect(256, 200, 256, 120),
        [
          for (final t in rows) [for (var j = 0; j < 5; j++) on(j, t, false)],
        ],
        const [0, 1, 2, 3, 4],
        rows,
      ).face = 1;
      piece(
        'under',
        const PRect(0, 384, 128, 64),
        [
          for (final t in rows)
            [
              for (final j in const [0, 1, 2, 4]) on(j, t, j < 4),
            ],
        ],
        const [0, 1, 2, 4],
        rows,
      ).face = -1;
    }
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
