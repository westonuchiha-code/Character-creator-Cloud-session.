// What stands or hangs on a plain haircut: braids, tails, twists, spikes,
// horns, buns, puffs, beads and ridges, each built from a few numbers and
// drawn on one of the picture's upright pieces ([PlainAtlas.strip]).
part of 'ps2_shape.dart';

/// Something on a plain haircut. Its place is degrees round the head
/// (+ the figure's left) and a share of the head's height over the chin
/// (1: the top), sizes are metres.
sealed class LowPiece {
  const LowPiece(this.slot, this.deg, this.h, {this.both = false});

  /// Which upright piece of the picture it is drawn on (`LowSleek.pieces`).
  final int slot;
  final double deg, h;

  /// One on each side.
  final bool both;
}

/// A long piece from its root to its tip: a braid, a tail, a spike, a horn.
class LowStem extends LowPiece {
  const LowStem(
    super.slot,
    super.deg,
    super.h, {
    super.both,
    required this.long,
    required this.thick,
    this.tip = 0.3,
    this.aim = 20,
    this.turn = 0,
    this.hang = 0,
    this.curl = 0,
    this.lumps = 0,
    this.lump = 0.25,
    this.flat = 1,
    this.swell = 0,
    this.rows = 8,
    this.sides = 6,
  });

  /// How long and thick it is, and how much of that is left at its tip.
  final double long, thick, tip;

  /// How far up from level it sets out (degrees; straight out of the head
  /// round its own place, [turn] degrees further round).
  final double aim, turn;

  /// How soon it falls (0: it stands stiff), and how far it bends over on
  /// the way (degrees, + up).
  final double hang, curl;

  /// Bulges down it (a braid's crossings, bubbles) and how deep they are
  /// cut (0-1).
  final int lumps;
  final double lump;

  /// How deep it is for its width, and how much wider its middle is.
  final double flat, swell;
  final int rows, sides;
}

/// A piece lying along the head through [way] (degrees round, height): a
/// braid across the head, a cornrow, a roll over the brow.
class LowTrail extends LowPiece {
  LowTrail(
    int slot,
    this.way, {
    super.both,
    required this.thick,
    this.tip = 1,
    this.lumps = 0,
    this.lump = 0.2,
    this.flat = 0.8,
    this.rows = 10,
    this.sides = 5,
    this.over = 0.4,
  }) : super(slot, way.first.$1, way.first.$2);
  final List<(double, double)> way;

  /// How thick it is, what is left of that at its end, its bulges, how
  /// deep it is for its width, and how much of it is over the hair (0-1).
  final double thick, tip, lump, flat, over;
  final int lumps, rows, sides;
}

/// A round piece: a bun, a puff, a bead.
class LowBall extends LowPiece {
  const LowBall(
    super.slot,
    super.deg,
    super.h, {
    super.both,
    required this.wide,
    double? high,
    double? deep,
    this.off = 0,
    this.up = 0,
    this.lump = 0,
    this.face = false,
    this.petals = 1,
    this.rows = 6,
    this.sides = 10,
  }) : high = high ?? wide,
       deep = deep ?? wide;

  /// Its size each way (half across), how far its middle is off the head
  /// and how much higher.
  final double wide, high, deep, off, up;

  /// How uneven it is (a share of its size).
  final double lump;

  /// Its middle faces out from the head (a coil lying flat, a flower), and
  /// how far in it is cut between its petals or a star's points (1: not).
  final bool face;
  final double petals;
  final int rows, sides;
}

/// Hair standing in a ridge along the middle of the head.
class LowRidge extends LowPiece {
  const LowRidge(
    int slot, {
    required this.from,
    required this.to,
    required this.high,
    this.wide = 0.03,
    this.spikes = 0,
    this.cut = 0.4,
    this.lean = 0,
    this.side = 0,
    this.edge = 0.12,
    super.both,
  }) : super(slot, 0, 1);

  /// Degrees over the head from the front: 0 the brow, 90 the top, 180 the
  /// back of the head, 230 the nape.
  final double from, to;

  /// How high it stands along the way (0 its front, 1 its back), half how
  /// wide it is, how many spikes it is in (0: whole) and how deep they are
  /// cut (0-1), and how far they lean back (metres).
  final List<double> high;
  final double wide, cut, lean, edge;
  final int spikes;

  /// How far to the side of the middle it runs (metres).
  final double side;
}

extension Ps2HairPieces on Ps2Model {
  /// The head's own surface at [deg] and [h], and the way out from it.
  (V3, V3) _spot(double deg, double h) {
    if (h <= 0.62) {
      final p = _headAt(deg, h), r = deg * math.pi / 180;
      return (p, (math.sin(r), 0, math.cos(r)));
    }
    final r = deg * math.pi / 180;
    V3 d(double up) {
      final e = up * math.pi / 180;
      return (
        math.sin(r) * math.cos(e),
        math.sin(e),
        math.cos(r) * math.cos(e),
      );
    }

    var lo = 0.0, hi = 90.0;
    if (h < 0.995) {
      for (var i = 0; i < 14; i++) {
        final m = (lo + hi) / 2;
        _heightOf(_add(_plainMid, _mul(d(m), _skullOut(d(m))))) < h
            ? lo = m
            : hi = m;
      }
    }
    final out = d(hi);
    return (_add(_plainMid, _mul(out, _skullOut(out))), out);
  }

  // [p] moved out of the head by [gap].
  V3 _offHead(V3 p, double gap) {
    final h = _heightOf(p);
    if (h < 0) return p;
    if (h >= 0.62) {
      final v = _sub(p, _plainMid), l = _len(v);
      if (l < 1e-6) return p;
      final d = _mul(v, 1 / l), need = _skullOut(d) + gap;
      return l >= need ? p : _add(_plainMid, _mul(d, need));
    }
    final z = p.$3 - f.headZ, l = math.sqrt(p.$1 * p.$1 + z * z);
    if (l < 1e-6) return p;
    final az = math.atan2(p.$1, z) * 180 / math.pi;
    final s = _headAt(az, math.max(h, 0.02), gap), sz = s.$3 - f.headZ;
    final need = math.sqrt(s.$1 * s.$1 + sz * sz);
    if (l >= need) return p;
    return (p.$1 * need / l, p.$2, f.headZ + z * need / l);
  }

  void _pieces(LowPlain s) {
    for (final (n, p) in s.pieces.indexed) {
      for (final side in p.both ? const [1.0, -1.0] : const [1.0]) {
        // (A hat has no room for what stands up under it.)
        if (hat case final h? when h.band == 0 && !h.cups) {
          final hangs = p is LowStem && p.hang > 0.3;
          if (!hangs && p.h > hatLine(p.deg * side) - 0.06) continue;
        }
        switch (p) {
          case LowStem():
            _stem(p, side, s);
          case LowTrail():
            _trail(p, side, s);
          case LowBall():
            _ball(p, side, n);
          case LowRidge():
            _ridge(p, side);
        }
      }
    }
  }

  void _pieceSheet(int slot, List<List<V3>> rings, {required bool stiff}) {
    final rows = rings.length, cols = rings.first.length + 1;
    final r = PlainAtlas.strip(slot);
    final ids = <int>[], uv = <(double, double)>[];
    var long = 0.0;
    final at = <double>[0];
    V3 mid(List<V3> g) => _mul(g.reduce(_add), 1 / g.length);
    for (var i = 1; i < rows; i++) {
      long += _len(_sub(mid(rings[i]), mid(rings[i - 1])));
      at.add(long);
    }
    for (final (i, g) in rings.indexed) {
      final row = [for (final p in g) _hairCorner(p, stiff: stiff)];
      ids.addAll([...row, row.first]);
      for (var j = 0; j < cols; j++) {
        // (Its picture goes round the front and back the same way behind.)
        final t = j / (cols - 1) * 2, u = t <= 1 ? t : 2 - t;
        uv.add((
          r.x + r.w * (0.04 + 0.92 * u),
          r.y +
              r.h *
                  (0.02 + 0.96 * (long < 1e-6 ? i / (rows - 1) : at[i] / long)),
        ));
      }
    }
    hairSheets.add(
      PSheet(
        'piece$slot',
        HAtlas.whole,
        rows,
        cols,
        ids,
        [for (var j = 0; j < cols; j++) j / (cols - 1)],
        [for (var i = 0; i < rows; i++) i / (rows - 1)],
        colP: [for (var j = 0; j < cols; j++) j * 360 / (cols - 1)],
        rowP: [for (var i = 0; i < rows; i++) i / (rows - 1)],
      )..uv = uv,
    );
  }

  void _stem(LowStem s, double side, LowPlain on) {
    final z = _size;
    // (Under a hat it comes out below the hat's edge.)
    final under = hat != null && s.hang > 0.3 ? hatLine(s.deg * side) : 9.0;
    final low = under < 9 && s.h > under - 0.14;
    final (skin, out) = _spot(s.deg * side, low ? under - 0.14 : s.h);
    final way = (s.deg + s.turn) * side * math.pi / 180;
    final level = (math.sin(way), 0.0, math.cos(way));
    // (A bulge has a row at its widest and one at its waist.)
    // (A round bubble has two at its widest; a big puff one more on
    // either side of it.)
    final per = s.lump < 0.4 ? 2 : (s.thick < 0.04 ? 3 : 4);
    final rows = s.lumps > 0 ? s.lumps * per : s.rows;
    var pitch = (low ? math.min(s.aim, -50) : s.aim) * math.pi / 180;
    var p = _sub(skin, _mul(out, 0.004 * z));
    final step = s.long * z / rows;
    final path = <V3>[p];
    for (var i = 1; i <= rows; i++) {
      final t = i / rows;
      pitch += s.curl * math.pi / 180 / rows;
      if (s.hang > 0) {
        pitch = _lerp(
          pitch,
          -math.pi / 2,
          1 - math.pow(1 - math.min(s.hang, 0.99), 7 / rows).toDouble(),
        );
      }
      p = _add(
        p,
        _add(_mul(level, step * math.cos(pitch)), (
          0,
          step * math.sin(pitch),
          0,
        )),
      );
      if (s.hang > 0) {
        final r = s.thick * z * _lerp(1, s.tip, t);
        p = _offHead(p, r * 0.8);
        p = _clear(
          p,
          math.atan2(p.$1, p.$3 - f.headZ) * 180 / math.pi,
          r + 0.005,
        );
      }
      path.add(p);
    }
    // (A fan ends in an edge, not in a point.)
    if (s.tip > 1) {
      path[rows] = _add(
        path[rows - 1],
        _mul(_sub(path[rows], path[rows - 1]), 0.12),
      );
    }
    // (A thick end that stands up is round, not a long point.)
    if (s.hang == 0 && s.tip >= 0.4 && s.tip <= 1) {
      path[rows] = _add(
        path[rows - 1],
        _mul(_sub(path[rows], path[rows - 1]), 0.4),
      );
    }
    double radius(int i) {
      final t = i / rows;
      if (i == rows) return 0;
      final body = _lerp(1, s.tip, t) * (1 + s.swell * math.sin(math.pi * t));
      final waist = s.lumps == 0
          ? 1.0
          : 1 - s.lump * (1 - math.sin(math.pi * (i % per) / per));
      // (A flat lock grows out of the head narrow, never cut off square.)
      final root = s.flat < 0.6 && s.hang > 0.3 && s.lumps == 0
          ? _lerp(0.3, 1, rSmooth(0, 0.25, t))
          : 1.0;
      return s.thick * z * body * waist * root;
    }

    final rings = <List<V3>>[];
    var across = _unit(_cross(level, const (0, 1, 0)));
    for (var i = 0; i <= rows; i++) {
      final dir = _unit(
        _sub(path[math.min(rows, i + 1)], path[math.max(0, i - 1)]),
      );
      // (Kept from the ring before, so it never turns over.)
      across = _unit(_sub(across, _mul(dir, _dot(across, dir))));
      final deep = _cross(dir, across);
      final r = radius(i);
      rings.add([
        for (var j = 0; j < s.sides; j++)
          _add(
            path[i],
            _add(
              _mul(across, r * math.cos(2 * math.pi * j / s.sides)),
              _mul(deep, r * s.flat * math.sin(2 * math.pi * j / s.sides)),
            ),
          ),
      ]);
    }
    // What stands up grows out of the hair on the head: its foot spreads and
    // lies on it all round, however the head is shaped under it.
    if (s.hang == 0 && s.thick >= 0.012) {
      final level = path[1];
      rings[0] = [
        for (final p in rings[0])
          () {
            final wide = _add(path[0], _mul(_sub(p, path[0]), 1.3));
            // (Never up along its own way: under where it stands.)
            final foot = _add(wide, _mul(_sub(level, path[0]), -0.15));
            final h = _heightOf(foot);
            if (h < 0.62) {
              final az = math.atan2(foot.$1, foot.$3 - f.headZ);
              return _headAt(az * 180 / math.pi, math.max(h, 0.05), -0.004 * z);
            }
            final d = _unit(_sub(foot, _plainMid));
            return _add(
              _plainMid,
              _mul(d, _skullOut(d) + 0.3 * _off(on, d) - 0.004 * z),
            );
          }(),
      ];
    }
    // (A thick one is closed at its root: it can be seen from under there.)
    if (s.thick > 0.03) {
      final root = _sub(path.first, _mul(out, 0.004 * z));
      rings.insert(0, List.filled(s.sides, root));
    }
    _pieceSheet(s.slot, rings, stiff: s.hang == 0);
  }

  void _trail(LowTrail t, double side, LowPlain s) {
    final z = _size;
    final knots = [
      for (final (deg, h) in t.way)
        () {
          final (p, out) = _spot(deg * side, h);
          return _add(p, _mul(out, _off(s, out) * 0.8));
        }(),
    ];
    V3 at(double v) {
      final x = v * (knots.length - 1);
      final i = math.min(x.floor(), knots.length - 2), u = x - i;
      V3 g(int n) => knots[n.clamp(0, knots.length - 1)];
      final (a, b, c, d) = (g(i - 1), g(i), g(i + 1), g(i + 2));
      final m = _mul(_sub(c, a), 0.5), k = _mul(_sub(d, b), 0.5);
      final u2 = u * u, u3 = u2 * u;
      return _add(
        _add(_mul(b, 2 * u3 - 3 * u2 + 1), _mul(m, u3 - 2 * u2 + u)),
        _add(_mul(c, -2 * u3 + 3 * u2), _mul(k, u3 - u2)),
      );
    }

    final rows = t.lumps > 0 ? t.lumps * 2 : t.rows;
    double radius(int i) =>
        t.thick *
        z *
        _lerp(1, t.tip, i / rows) *
        (t.lumps == 0 || i.isOdd ? 1.0 : 1 - t.lump) *
        (i == 0 || i == rows ? 0 : 1);
    final path = [
      for (var i = 0; i <= rows; i++)
        _offHead(at(i / rows), radius(i) * t.flat * t.over),
    ];
    final rings = <List<V3>>[];
    for (var i = 0; i <= rows; i++) {
      final dir = _unit(
        _sub(path[math.min(rows, i + 1)], path[math.max(0, i - 1)]),
      );
      var out = _sub(path[i], _plainMid);
      if (_heightOf(path[i]) < 0.62) out = (out.$1, 0, out.$3);
      out = _unit(_sub(out, _mul(dir, _dot(out, dir))));
      final across = _cross(out, dir), r = radius(i);
      rings.add([
        for (var j = 0; j < t.sides; j++)
          _add(
            path[i],
            _add(
              _mul(across, r * math.cos(2 * math.pi * j / t.sides)),
              _mul(out, r * t.flat * math.sin(2 * math.pi * j / t.sides)),
            ),
          ),
      ]);
    }
    _pieceSheet(t.slot, rings, stiff: true);
  }

  // How far out the hair made so far comes at [skin], going [out] from it
  // to [far] at most.
  double _hairUnder(V3 skin, V3 out, double far) {
    final at = [for (final c in corners) c.at];
    var best = 0.0;
    for (final s in hairSheets) {
      final t = triangles(s, at);
      for (var i = 0; i < t.length; i += 3) {
        final a = at[s.ids[t[i]]];
        final e1 = _sub(at[s.ids[t[i + 1]]], a);
        final e2 = _sub(at[s.ids[t[i + 2]]], a);
        final h = _cross(out, e2), det = _dot(e1, h);
        if (det.abs() < 1e-12) continue;
        final o = _sub(skin, a), u = _dot(o, h) / det;
        if (u < 0 || u > 1) continue;
        final k = _cross(o, e1), v = _dot(out, k) / det;
        if (v < 0 || u + v > 1) continue;
        final d = _dot(e2, k) / det;
        if (d <= far) best = math.max(best, d);
      }
    }
    return best;
  }

  void _ball(LowBall b, double side, int seed) {
    final z = _size;
    final (skin, out) = _spot(b.deg * side, b.h);
    var c = _add(_add(skin, _mul(out, b.off * z)), (0, b.up * z, 0));
    // (A clip, a bead, a flower sits on the hair that is under it, however
    // flat that lies there: never in the air beside it.)
    final small = math.max(b.wide, b.high) <= 0.027 && b.deep <= 0.0105;
    if (small && b.slot > 0) {
      final on = _hairUnder(skin, out, _dot(_sub(c, skin), out));
      final most = on + 0.5 * b.deep * z;
      final over = _dot(_sub(c, skin), out) - most;
      if (over > 0) c = _sub(c, _mul(out, over));
    }
    final rnd = math.Random(seed * 7 + 3);
    final way = b.deg * side * math.pi / 180;
    final rings = <List<V3>>[
      for (var i = 0; i <= b.rows; i++)
        [
          for (var j = 0; j < b.sides; j++)
            () {
              final a = math.pi * i / b.rows;
              final o = 2 * math.pi * j / b.sides;
              final own = i == 0 || i == b.rows
                  ? 1.0
                  : 1 + b.lump * (2 * rnd.nextDouble() - 1);
              if (b.face) {
                final r = math.sin(a) * own * (j.isOdd ? b.petals : 1);
                final x = b.wide * r * math.cos(o), d = b.deep * math.cos(a);
                return _add(c, (
                  (x * math.cos(way) + d * math.sin(way)) * z,
                  b.high * r * math.sin(o) * z,
                  (d * math.cos(way) - x * math.sin(way)) * z,
                ));
              }
              final x = b.wide * math.sin(a) * math.cos(o) * own;
              final d = b.deep * math.sin(a) * math.sin(o) * own;
              return _add(c, (
                (x * math.cos(way) + d * math.sin(way)) * z,
                b.high * math.cos(a) * own * z,
                (d * math.cos(way) - x * math.sin(way)) * z,
              ));
            }(),
        ],
    ];
    _pieceSheet(b.slot, rings, stiff: _heightOf(c) > 0);
  }

  void _ridge(LowRidge r, double side) {
    final z = _size;
    // The head's middle line [over] degrees from the front.
    (V3, V3) line(double over) {
      if (over <= 172 || r.side > 0) {
        final m = Ps2PlainHair._over3(0, math.min(over, 172));
        final d = _unit((r.side * side / 0.1, m.$2, m.$3));
        return (_add(_plainMid, _mul(d, _skullOut(d))), d);
      }
      final h = 0.62 - (over - 172) * 0.0085;
      final a = (over - 172) * 0.35 * math.pi / 180;
      return (_headAt(180, h), (0, -math.sin(a), -math.cos(a)));
    }

    final n = r.spikes > 0 ? r.spikes * 2 : 14;
    final rings = <List<V3>>[];
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      final (skin, out) = line(_lerp(r.from, r.to, t));
      final ends = rSmooth(0, r.edge, t) * rSmooth(1, 1 - r.edge, t);
      final notch = r.spikes > 0 && i.isEven && i > 0 && i < n
          ? 1 - r.cut
          : 1.0;
      final high =
          rTab([
            for (final (k, v) in r.high.indexed) ...[
              k / (r.high.length - 1), v, //
            ],
          ], t) *
          z *
          notch *
          (r.spikes > 0 ? math.max(ends, 0.35) : ends);
      final base = _sub(skin, _mul(out, 0.006 * z));
      final w = r.wide * z * (0.08 + 0.92 * math.sqrt(ends));
      final top = _add(base, _add(_mul(out, high), (0, 0, -r.lean * z * t)));
      V3 at(double k, double half) =>
          _add(_add(base, _mul(_sub(top, base), k)), (half, 0, 0));
      rings.add([
        at(0, -w),
        at(0.55, -w * 0.75),
        top,
        at(0.55, w * 0.75),
        at(0, w),
        at(-0.02, 0),
      ]);
    }
    // (Closed at both its ends.)
    rings
      ..insert(
        0,
        List.filled(6, _mul(_add(rings.first[0], rings.first[4]), 0.5)),
      )
      ..add(List.filled(6, _mul(_add(rings.last[0], rings.last[4]), 0.5)));
    // (Its length is across the picture's height: strands stand up in it.)
    final slot = PlainAtlas.strip(r.slot);
    final ids = <int>[], uv = <(double, double)>[];
    const up = [0.0, 0.55, 1.0, 0.55, 0.0, 0.0, 0.0];
    for (final (i, g) in rings.indexed) {
      final row = [for (final p in g) _hairCorner(p, stiff: true)];
      ids.addAll([...row, row.first]);
      for (var j = 0; j < 7; j++) {
        // (Two spikes fill the picture's width.)
        final q = (i / 4) % 2, u = q <= 1 ? q : 2 - q;
        uv.add((
          slot.x + slot.w * (0.04 + 0.92 * u),
          slot.y + slot.h * (0.02 + 0.96 * up[j]),
        ));
      }
    }
    hairSheets.add(
      PSheet(
        'piece${r.slot}',
        HAtlas.whole,
        rings.length,
        7,
        ids,
        [for (var j = 0; j < 7; j++) j / 6],
        [for (var i = 0; i < rings.length; i++) i / (rings.length - 1)],
        colP: [for (var j = 0; j < 7; j++) j * 60],
        rowP: [for (var i = 0; i < rings.length; i++) i / (rings.length - 1)],
      )..uv = uv,
    );
  }
}
