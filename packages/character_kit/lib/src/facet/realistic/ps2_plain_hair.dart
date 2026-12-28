// Plain hair for the low-poly figures: a close base whose strands run from
// a parting (or the crown) to their ends, and a few thin flat strips lying
// along it. One picture layout for every cut ([PlainAtlas]): the hair runs
// straight down it from root to tip, so any painted picture of straight
// strands fits.
part of 'ps2_shape.dart';

/// The one picture layout of [LowPlain] hair, in shares of the picture.
abstract final class PlainAtlas {
  /// The base, wrapped round the head: its middle over the face, both its
  /// edges down the back of the head, the roots along its top.
  static const base = (x: 0.0, y: 0.0, w: 1.0, h: 0.62);

  static const strips = 7;

  /// The upright pieces under it, for the strips.
  static ({double x, double y, double w, double h}) strip(int i) =>
      (x: i / 8 + 0.008, y: 0.64, w: 1 / 8 - 0.016, h: 0.36);

  /// Kept for the base's dark inner side (made from the base by itself).
  static const inner = (x: 7 / 8 + 0.008, y: 0.64, w: 1 / 8 - 0.016, h: 0.36);
}

/// The base of a plain haircut and its strips. Degrees are round the head
/// from the front (+ the figure's left), heights shares of the head's
/// height over the chin, lengths metres.
class LowPlain {
  const LowPlain({
    required this.label,
    this.part = 0,
    this.rootFront,
    this.rootBack = 118,
    this.open = 0,
    this.full = const [0, 0.012, 180, 0.012],
    this.top = 0.014,
    this.thin = 0,
    this.tuck = 0.5,
    this.back = false,
    this.rows = 10,
    this.cols = 28,
    this.cut = 0.03,
    this.brow = 0,
    this.strips = const [],
  });

  /// What it is, for a person.
  final String label;

  /// How far to the side its parting is (degrees), where it starts (a
  /// height; null: no parting, all of it grows from the crown) and where it
  /// ends (degrees from the front over the top).
  final double part;
  final double? rootFront;
  final double rootBack;

  /// More than 0: no hair hangs nearer the front than this (degrees): the
  /// two sides fall away from the parting.
  final double open;

  /// How far it stands off the head: round it, and on top.
  final List<double> full;
  final double top;

  /// How much it comes down onto the head at its ends (0-1), and how far
  /// it goes in to the neck behind (0-1).
  final double thin, tuck;

  /// Long: it goes down behind the shoulders.
  final bool back;
  final int rows, cols;

  /// How deep its ends are cut, and how much further than elsewhere it
  /// stands up off the hairline over the brow.
  final double cut, brow;
  final List<LowStrip> strips;
}

/// A thin flat strip of hair lying along the base through [way] (degrees
/// round, height), root first.
class LowStrip {
  const LowStrip(
    this.slot,
    this.label,
    this.way, {
    this.wide = 0.045,
    this.tip = 0.6,
    this.off = 0.004,
    this.out = 0,
    this.both = false,
  });

  /// Which upright piece of the picture is its ([PlainAtlas.strip]).
  final int slot;
  final String label;
  final List<(double, double)> way;

  /// How wide it is, how much of that is left at its end, how far over the
  /// base it lies and how much further its end stands off.
  final double wide, tip, off, out;

  /// One on each side.
  final bool both;
}

extension Ps2PlainHair on Ps2Model {
  V3 get _plainMid => (0, f.chinY + 0.62 * f.headH, f.headZ - 0.04 * f.headH);

  // How far the bare head is from [_plainMid] along [d] (upward).
  double _skullOut(V3 d) {
    final k = f.headH, c = _plainMid;
    var lo = 0.0, hi = 0.8 * k;
    for (var i = 0; i < 16; i++) {
      final m = (lo + hi) / 2;
      final p = _add(c, _mul(d, m));
      final h = (p.$2 - f.chinY) / k;
      final z = p.$3 - f.headZ;
      var inside = h < 0.997;
      if (inside) {
        final s = _headAt(math.atan2(p.$1, z) * 180 / math.pi, h);
        final sz = s.$3 - f.headZ;
        inside = p.$1 * p.$1 + z * z < s.$1 * s.$1 + sz * sz;
      }
      inside ? lo = m : hi = m;
    }
    return lo;
  }

  // A way out from the middle: [side] degrees to the left, [over] degrees
  // from the front up over the top.
  static V3 _over3(double side, double over) {
    final a = side * math.pi / 180, b = over * math.pi / 180;
    return (math.sin(a), math.sin(b) * math.cos(a), math.cos(b) * math.cos(a));
  }

  double _heightOf(V3 p) => (p.$2 - f.chinY) / f.headH;

  double _off(LowPlain s, V3 d) {
    final az = math.atan2(d.$1, d.$3) * 180 / math.pi;
    final up = rSmooth(0, 0.85, d.$2);
    final full = _lerp(LowHair._tab(s.full, az), s.top, up);
    // (Flat where it grows out at the brow and the temples.)
    final h = _heightOf(_add(_plainMid, _mul(d, _skullOut(d))));
    final from = capLine(az);
    final near = rSmooth(from - 0.02, from + 0.13, h) * (1 - s.brow) + s.brow;
    final front = rSmooth(105, 70, az.abs());
    return full * _size * _lerp(1, _lerp(0.16, 1, near), front);
  }

  V3 _onTop(LowPlain s, V3 d, [double more = 0]) =>
      _add(_plainMid, _mul(d, _skullOut(d) + _off(s, d) + more));

  // Where the body's own surface is behind (or in front of) [x], [y].
  double? _bodyZ(double x, double y, {required bool front}) {
    double? z;
    for (final dx in const [-0.02, 0.0, 0.02]) {
      final at = _surface(x + dx, y, front: front);
      if (at == null) continue;
      z = z == null ? at : (front ? math.max(z, at) : math.min(z, at));
    }
    return z;
  }

  // Under the head's widest: it falls from there, in to the neck behind,
  // and clear of the body.
  // ([way]: degrees round the head's middle, as over the top.)
  V3 _hang(LowPlain s, double way, double h, [double more = 0]) {
    final k = f.headH;
    final az = _ringAt(way), a = az.abs();
    final off = LowHair._tab(s.full, az) * _size + more;
    V3 at(double h) {
      final wide = _headAt(az, 0.62, off);
      final skin = _headAt(az, math.max(h, 0.1), off);
      final zc = f.headZ - 0.04 * k;
      final rw = math.sqrt(wide.$1 * wide.$1 + (wide.$3 - zc) * (wide.$3 - zc));
      final rs = math.sqrt(skin.$1 * skin.$1 + (skin.$3 - zc) * (skin.$3 - zc));
      final fallen = 0.62 - h;
      // (Beside the face it lies on the cheek; behind it follows the head
      // in to the neck as far as it is cut to.)
      final close = _lerp(
        _lerp(0.75, 0.3, rSmooth(30, 52, a)) * rSmooth(0.02, 0.4, fallen),
        s.tuck * rSmooth(0.1, 0.7, fallen),
        rSmooth(75, 140, a),
      );
      final r = _lerp(rw * (1 - 0.05 * math.min(1, fallen)), rs, close);
      final d = az * math.pi / 180;
      var x = r * math.sin(d), z = zc + r * math.cos(d);
      if (s.back && a > 66) {
        // Gathered behind the shoulders.
        final way = ((180 - a) / 102).clamp(0.0, 1.0);
        final on = rSmooth(0.5, -0.2, h) * rSmooth(66, 96, a);
        final xb = az.sign * 0.105 * _size * math.pow(way, 0.85);
        final zb = f.headZ - (0.36 - 0.1 * way) * k * 0.9;
        x = _lerp(x, xb, on);
        z = _lerp(z, zb, on);
      }
      return (x, f.chinY + h * k, z);
    }

    var p = at(h);
    if (h > 0.25 || (s.back && a > 80 && a < 90)) return p;
    // (Eased out to where the body will be, so it bends nowhere sharply.)
    final front = !(s.back && a > 80) && a < 90;
    var z = p.$3;
    for (var i = -8; i <= 8; i++) {
      final y = h + i * 0.05;
      final b = _bodyZ(p.$1, f.chinY + y * k, front: front);
      if (b == null) continue;
      final gap = (front ? 0.012 : 0.01) * _size + more;
      final ease = (front ? 1.8 : 0.8) * (i * 0.05).abs() * k;
      z = front ? math.max(z, b + gap - ease) : math.min(z, b - gap + ease);
    }
    p = (p.$1, p.$2, z);
    return p;
  }

  // [way] degrees round from [_plainMid], in degrees round the head's own
  // upright line, where it is widest.
  double _ringAt(double way) {
    if (way.abs() >= 179.9 || way.abs() < 0.1) return way;
    final r = way * math.pi / 180;
    final d = (math.sin(r), 0.0, math.cos(r));
    final p = _add(_plainMid, _mul(d, _skullOut(d)));
    return math.atan2(p.$1, p.$3 - f.headZ) * 180 / math.pi;
  }

  V3 _alongPlain(LowPlain s, double az, double h, [double more = 0]) {
    if (h <= 0.62) return _hang(s, az, h, more);
    final r = az * math.pi / 180;
    V3 d(double up) {
      final e = up * math.pi / 180;
      return (
        math.sin(r) * math.cos(e),
        math.sin(e),
        math.cos(r) * math.cos(e),
      );
    }

    var lo = 0.0, hi = 90.0;
    for (var i = 0; i < 12; i++) {
      final m = (lo + hi) / 2;
      _heightOf(_add(_plainMid, _mul(d(m), _skullOut(d(m))))) < h
          ? lo = m
          : hi = m;
    }
    return _onTop(s, d(lo), more);
  }

  void _plain(LowHair hair, LowPlain s) {
    final mid = _c(_plainMid, const {FJ.head: 1}, head: 1);
    // ---- the base
    double frontOver() {
      var lo = 5.0, hi = 90.0;
      for (var i = 0; i < 14; i++) {
        final m = (lo + hi) / 2;
        final d = _over3(s.part, m);
        final h = _heightOf(_add(_plainMid, _mul(d, _skullOut(d))));
        h < s.rootFront! ? lo = m : hi = m;
      }
      return hi;
    }

    final first = s.rootFront == null ? s.rootBack : frontOver();
    final parted = s.open > 0;
    // Round the head: even, but nothing nearer the front than [open].
    final n = s.cols ~/ 2;
    final right = <double>[
      for (var j = 0; j <= n; j++) -180 + (180 - s.open) * j / n,
    ];
    final round = [
      ...right,
      for (final a in right.reversed.skip(parted ? 0 : 1)) -a,
    ];
    final paths = <List<V3>>[];
    for (final az in round) {
      final a = az.abs();
      final root = _over3(
        s.part,
        _lerp(first, s.rootBack, math.pow(rSmooth(s.open, 140, a), 0.8) * 1.0),
      );
      final r = az * math.pi / 180;
      final to = (math.sin(r), 0.0, math.cos(r));
      final whole = math.acos(_dot(root, to).clamp(-1.0, 1.0));
      final end = hair.endAt(az);
      final way = <V3>[];
      const steps = 30;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final d = _unit(
          _add(
            _mul(root, math.sin((1 - t) * whole)),
            _mul(to, math.sin(t * whole)),
          ),
        );
        final p = _onTop(s, d);
        if (i > 3 && _heightOf(p) < end && d.$2 < root.$2) break;
        way.add(p);
      }
      if (way.length == steps + 1) {
        final drop = math.max(1, ((0.62 - end) / 0.03).ceil());
        for (var i = 1; i <= drop; i++) {
          way.add(_hang(s, az, 0.62 + (end - 0.62) * i / drop));
        }
      }
      paths.add(way);
    }
    List<double> runs(List<V3> w) {
      final out = [0.0];
      for (var i = 1; i < w.length; i++) {
        out.add(out.last + _len(_sub(w[i], w[i - 1])));
      }
      return out;
    }

    final longest = paths.map((w) => runs(w).last).reduce(math.max);
    final cols = round.length;
    final ids = List.filled((s.rows + 1) * cols, 0);
    final uv = List<(double, double)>.filled(ids.length, (0, 0));
    for (var j = 0; j < cols; j++) {
      final w = paths[j], run = runs(w);
      for (var i = 0; i <= s.rows; i++) {
        final t = i / s.rows, l = run.last * t;
        var m = 0;
        while (m + 2 < w.length && run[m + 1] < l) {
          m++;
        }
        final q = ((l - run[m]) / math.max(1e-9, run[m + 1] - run[m])).clamp(
          0.0,
          1.0,
        );
        var p = _add(w[m], _mul(_sub(w[m + 1], w[m]), q));
        final h = _heightOf(p);
        if (s.thin > 0 && h > -0.05) {
          final zc = p.$3 - f.headZ;
          final skin = _headAt(
            math.atan2(p.$1, zc) * 180 / math.pi,
            math.min(h, 0.99),
            0.0012,
          );
          p = _add(p, _mul(_sub(skin, p), s.thin * rSmooth(0.45, 1, t)));
        }
        final c = i * cols + j;
        final shared = !parted ? j == cols - 1 : j == cols - 1;
        ids[c] = shared
            ? ids[i * cols]
            : i == 0 && s.rootFront == null && j > 0
            ? ids[0]
            : _hairCorner(p);
        // (Cropped to the head it is lit as the skull's own round.)
        if (i == 0 || s.top < 0.005) _outward[ids[c]] = mid;
        const a = PlainAtlas.base;
        uv[c] = (
          a.x + a.w * (0.004 + 0.992 * j / (cols - 1)),
          a.y + a.h * (0.006 + 0.985 * l / longest),
        );
      }
    }
    final gap = right.length - 1;
    PSheet sheet(String name, List<(double, double)> uv) =>
        PSheet(
            name,
            HAtlas.whole,
            s.rows + 1,
            cols,
            ids,
            [for (var j = 0; j < cols; j++) j / (cols - 1)],
            [for (var i = 0; i <= s.rows; i++) i / s.rows],
            colP: round,
            rowP: [for (var i = 0; i <= s.rows; i++) i / s.rows],
          )
          ..uv = uv
          ..mid = mid;
    final base = sheet('plain', uv);
    if (parted) base.hole = (i, j) => j == gap;
    hairSheets.add(base);
    const b = PlainAtlas.base, inn = PlainAtlas.inner;
    hairSheets.add(
      sheet('plainInner', [
          for (final (u, v) in uv)
            (inn.x + inn.w * (u - b.x) / b.w, inn.y + inn.h * (v - b.y) / b.h),
        ])
        ..flip = true
        ..hole = (i, j) =>
            (parted && j == gap) ||
            [(i, j), (i + 1, j), (i, j + 1), (i + 1, j + 1)].every(
              (c) =>
                  _heightOf(corners[ids[c.$1 * cols + c.$2]].at) >
                  (s.thin > 0.5 ? 9 : 0.8),
            ) ||
            s.thin > 0.5,
    );
    // ---- the strips
    for (final t in s.strips) {
      for (final side in t.both ? const [1.0, -1.0] : const [1.0]) {
        _strip(s, t, side, mid, ids, round, uv);
      }
    }
  }

  void _strip(
    LowPlain s,
    LowStrip t,
    double side,
    int mid,
    List<int> base,
    List<double> round,
    List<(double, double)> baseUv,
  ) {
    const rows = 7;
    (double, double) point(double at) {
      final w = t.way, x = at * (w.length - 1);
      final i = math.min(x.floor(), w.length - 2);
      final u = x - i;
      (double, double) g(int n) => w[n.clamp(0, w.length - 1)];
      double cat(double a, double b, double c, double d) =>
          b +
          0.5 *
              u *
              (c -
                  a +
                  u * (2 * a - 5 * b + 4 * c - d + u * (3 * (b - c) + d - a)));
      final (p, q, r, v) = (g(i - 1), g(i), g(i + 1), g(i + 2));
      return (side * cat(p.$1, q.$1, r.$1, v.$1), cat(p.$2, q.$2, r.$2, v.$2));
    }

    // At [at] of its length and [x] metres to its side, lying on the base.
    V3 on(double at, double x) {
      final (az, h) = point(at);
      final more =
          _lerp(0.0018, t.off, rSmooth(0, 0.5, at)) +
          t.out * at * at -
          math.min(0.0012, 0.15 * t.off) * (x.abs() / t.wide * 2) +
          // (Clear of the base's own corners where the head turns down.)
          0.0035 * rBell(h - 0.68, 0.2);
      if (x == 0) return _alongPlain(s, az, h, more * _size);
      final p = _alongPlain(s, az, h);
      final z = p.$3 - _plainMid.$3;
      final r = math.max(0.035, math.sqrt(p.$1 * p.$1 + z * z));
      final deg = math.pi / 180 * r;
      final (a0, h0) = point(math.max(0, at - 0.05));
      final (a1, h1) = point(math.min(1, at + 0.05));
      final dx = (a1 - a0) * deg, dy = (h1 - h0) * f.headH;
      final l = math.max(1e-6, math.sqrt(dx * dx + dy * dy));
      final q = _alongPlain(
        s,
        az - dy / l * x * _size / deg,
        math.min(1, h + dx / l * x * _size / f.headH),
        more * _size,
      );
      if (!s.back || az.abs() > 85 || h > 0.3) return q;
      // (A long lock in front turns to lie flat on the chest.)
      final c = _alongPlain(s, az, h, more * _size);
      final wx = c.$1 + x * _size;
      final b = _bodyZ(wx, c.$2, front: true);
      final flat = (
        wx,
        c.$2,
        b == null || h > 0 ? c.$3 : math.max(c.$3, b + 0.01 * _size),
      );
      return _add(q, _mul(_sub(flat, q), rSmooth(0.3, -0.1, h)));
    }

    final ids = <int>[], uv = <(double, double)>[];
    final a = PlainAtlas.strip(t.slot);
    for (var i = 0; i <= rows; i++) {
      final u = i / rows;
      final w =
          t.wide /
          2 *
          _lerp(0.7, 1, rSmooth(0, 0.3, u)) *
          _lerp(1, t.tip, rSmooth(0.5, 1, u));
      for (final j in const [-1, 0, 1]) {
        final q = on(u, j * w);
        final c = _hairCorner(q);
        ids.add(c);
        uv.add((
          a.x + a.w * (0.06 + 0.88 * (j + 1) / 2),
          a.y + a.h * (0.01 + 0.97 * u),
        ));
        // Lit as the base under it is, never as a lump of its own.
        var near = base.first;
        var best = 1e9;
        for (final b in base) {
          final d = _sub(corners[b].at, q);
          final l = _dot(d, d);
          if (l < best) {
            best = l;
            near = b;
          }
        }
        _likeBase[c] = near;
      }
    }
    // Its back is dark, as the base's inner side is: that picture, down to
    // the end of the base beside it.
    final cols = round.length, end = side * t.way.last.$1;
    var col = 0;
    for (var j = 0; j < cols; j++) {
      if ((round[j] - end).abs() < (round[col] - end).abs()) col = j;
    }
    final (eu, ev) = baseUv[s.rows * cols + col];
    const b = PlainAtlas.base, inn = PlainAtlas.inner;
    final under = [
      for (var i = 0; i <= rows; i++)
        for (final j in const [-1, 0, 1])
          (
            inn.x + inn.w * (eu / b.w + 0.05 * j).clamp(0.02, 0.98),
            inn.y + inn.h * ev / b.h * i / rows,
          ),
    ];
    PSheet sheet() =>
        PSheet(
            'plainStrip${t.slot}',
            HAtlas.whole,
            rows + 1,
            3,
            ids,
            const [0, 0.5, 1],
            [for (var i = 0; i <= rows; i++) i / rows],
            colP: const [-1, 0, 1],
            rowP: [for (var i = 0; i <= rows; i++) i / rows],
          )
          ..uv = uv
          ..mid = mid;
    hairSheets
      ..add(sheet())
      ..add(
        sheet()
          ..uv = under
          ..flip = true
          // (Lying on the head it is never seen.)
          ..hole = (i, j) =>
              _heightOf(corners[ids[i * 3 + j]].at) > 0.72 &&
              _heightOf(corners[ids[i * 3 + 3 + j]].at) > 0.72,
      );
  }
}
