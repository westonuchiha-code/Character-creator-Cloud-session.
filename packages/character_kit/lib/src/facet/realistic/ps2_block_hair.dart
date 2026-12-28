// Plain hair as one stiff block on the head: a single thick shape from
// its parting (or the crown) to a lower edge cut into a few big points,
// turned in under that edge to the head, so it is closed all round. On
// the same picture layout as the other plain cuts ([PlainAtlas]: the base
// alone, its underside in the dark piece; the upright pieces stay empty).
part of 'ps2_shape.dart';

/// The block a plain haircut is, in place of a base and strips.
class LowBlock {
  const LowBlock({
    required this.round,
    this.roots = const [0, 0, 140, 1],
    this.gap,
    this.groove = 0.75,
    this.edge = 0.014,
    this.close = const [0, 0],
    this.closeFrom = const [0, 0.2],
    this.creases = const [],
  });

  /// Its columns round the head, from -180 to 180: degrees, the height
  /// each ends at (the points and the notches between them) and how much
  /// further out than the rest it stands there (metres: the big planes).
  final List<(double, double, double)> round;

  /// How far along the parting (0 its front, 1 its back) the hair that
  /// ends each way round grows.
  final List<double> roots;

  /// The parting opens between the columns either side of this many
  /// degrees: the hair falls away from it both ways.
  final double? gap;

  /// How deep the parting is cut in (0-1 of how far the hair stands off).
  final double groove;

  /// How thick its edge is (metres).
  final double edge;

  /// How much its ends come in to the head, by degrees round (0-1).
  final List<double> close;

  /// Where along it (0-1) it starts to come in, by degrees round: late,
  /// it stands up from its edge.
  final List<double> closeFrom;

  /// The columns (their degrees) it has a hard edge down: the big planes
  /// meet there.
  final List<double> creases;
}

extension Ps2BlockHair on Ps2Model {
  // The skin under [p], [sink] inside it.
  V3 _skinUnder(V3 p, double sink) {
    final h = _heightOf(p);
    if (h >= 0.62) {
      final d = _unit(_sub(p, _plainMid));
      return _add(_plainMid, _mul(d, _skullOut(d) - sink));
    }
    final az = math.atan2(p.$1, p.$3 - f.headZ) * 180 / math.pi;
    return _headAt(az, math.max(h, 0.02), -sink);
  }

  void _block(LowHair hair, LowPlain s, LowBlock b) {
    final mid = _c(_plainMid, const {FJ.head: 1}, head: 1);
    final crown = s.rootFront == null;
    var first = s.rootBack;
    if (!crown) {
      var lo = 5.0, hi = 90.0;
      for (var i = 0; i < 14; i++) {
        final m = (lo + hi) / 2;
        final d = Ps2PlainHair._over3(s.part, m);
        final h = _heightOf(_add(_plainMid, _mul(d, _skullOut(d))));
        h < s.rootFront! ? lo = m : hi = m;
      }
      first = hi;
    }
    // (A column with a hard edge down it is there twice.)
    final all = <(double, double, double)>[];
    final split = <int>{};
    for (final c in b.round) {
      all.add(c);
      if (b.creases.contains(c.$1) && c.$1.abs() < 180) {
        split.add(all.length - 1);
        all.add(c);
      }
    }
    final seam = !b.creases.contains(180);
    final cols = all.length, rows = s.rows;
    final paths = <List<V3>>[];
    for (final (az, end, out) in all) {
      final at = crown ? 1.0 : LowHair._tab(b.roots, az).clamp(0.0, 1.0);
      final root = Ps2PlainHair._over3(s.part, _lerp(first, s.rootBack, at));
      final r = az * math.pi / 180;
      final to = (math.sin(r), 0.0, math.cos(r));
      final whole = math.acos(_dot(root, to).clamp(-1.0, 1.0));
      final way = <V3>[];
      const steps = 30;
      var cut = false;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps, ang = t * whole;
        final d = _unit(
          _add(
            _mul(root, math.sin((1 - t) * whole)),
            _mul(to, math.sin(t * whole)),
          ),
        );
        final more =
            out * _size * rSmooth(0.1, 0.6, ang) -
            (crown ? 0.0 : b.groove) * _off(s, d) * rSmooth(0.24, 0, ang);
        final p = _onTop(s, d, more);
        if (i > 0 && _heightOf(p) < end && d.$2 < root.$2) {
          // (Right to where it ends.)
          final h0 = _heightOf(way.last), h1 = _heightOf(p);
          final q = ((h0 - end) / math.max(1e-6, h0 - h1)).clamp(0.05, 1.0);
          way.add(_add(way.last, _mul(_sub(p, way.last), q)));
          cut = true;
          break;
        }
        way.add(p);
      }
      if (!cut) {
        final drop = math.max(1, ((0.62 - end) / 0.03).ceil());
        for (var i = 1; i <= drop; i++) {
          way.add(_hang(s, az, 0.62 + (end - 0.62) * i / drop, out * _size));
        }
      }
      paths.add(way);
    }
    List<double> runs(List<V3> w) {
      final o = [0.0];
      for (var i = 1; i < w.length; i++) {
        o.add(o.last + _len(_sub(w[i], w[i - 1])));
      }
      return o;
    }

    final longest = paths.map((w) => runs(w).last).reduce(math.max);
    final at = List<V3>.filled((rows + 1) * cols, (0, 0, 0));
    final along = List<double>.filled((rows + 1) * cols, 0);
    for (var j = 0; j < cols; j++) {
      final w = paths[j], run = runs(w);
      final close = LowHair._tab(b.close, all[j].$1);
      final from = LowHair._tab(b.closeFrom, all[j].$1);
      for (var i = 0; i <= rows; i++) {
        final t = i / rows, l = run.last * t;
        var m = 0;
        while (m + 2 < w.length && run[m + 1] < l) {
          m++;
        }
        final q = ((l - run[m]) / math.max(1e-9, run[m + 1] - run[m])).clamp(
          0.0,
          1.0,
        );
        var p = _add(w[m], _mul(_sub(w[m + 1], w[m]), q));
        if (close > 0 && _heightOf(p) > -0.05) {
          // (All the way in, its edge is in the head itself: the hair on the
          // head grows into it, with no lip.)
          final skin = _skinUnder(p, close >= 1 ? 0.0015 : -0.0015);
          p = _add(p, _mul(_sub(skin, p), close * rSmooth(from, 1, t)));
        }
        at[i * cols + j] = p;
        along[i * cols + j] = l;
      }
    }
    // Across the picture by how wide it really is between its columns.
    int? gap;
    if (b.gap case final g?) {
      for (var j = 0; j + 1 < cols; j++) {
        if (all[j].$1 < g && all[j + 1].$1 >= g) gap = j;
      }
    }
    final wide = <double>[0];
    for (var j = 0; j + 1 < cols; j++) {
      var w = 0.0;
      for (var i = 1; i <= rows; i++) {
        w += _len(_sub(at[i * cols + j + 1], at[i * cols + j])) / rows;
      }
      wide.add(wide.last + (j == gap ? 0.004 * _size : w));
    }
    final ids = List.filled((rows + 1) * cols, 0);
    final uv = List<(double, double)>.filled(ids.length, (0, 0));
    const a = PlainAtlas.base;
    for (var j = 0; j < cols; j++) {
      for (var i = 0; i <= rows; i++) {
        final c = i * cols + j;
        ids[c] = j == cols - 1 && seam
            ? ids[i * cols]
            : i == 0 && crown && j > 0
            ? ids[0]
            : _hairCorner(at[c]);
        if (i == 0 && crown) _outward[ids[c]] = mid;
        uv[c] = (
          a.x + a.w * (0.004 + 0.992 * wide[j] / wide.last),
          a.y + a.h * (0.006 + 0.985 * along[c] / longest),
        );
      }
    }
    final round = [for (final c in all) c.$1];
    final base =
        PSheet(
            'plain',
            HAtlas.whole,
            rows + 1,
            cols,
            ids,
            [for (var j = 0; j < cols; j++) j / (cols - 1)],
            [for (var i = 0; i <= rows; i++) i / rows],
            colP: round,
            rowP: [for (var i = 0; i <= rows; i++) i / rows],
          )
          ..uv = uv
          ..mid = mid;
    base.hole = (i, j) => j == gap || split.contains(j);
    hairSheets.add(base);
    // ---- its edge, turned in to the head: all the way round its lower
    // edge, and up both sides of the parting where it opens.
    final rim = <int>[
      if (gap != null)
        for (var i = 0; i < rows; i++) i * cols + gap + 1,
      for (var j = (gap ?? -1) + 1; j < cols; j++) rows * cols + j,
      if (gap != null) ...[
        for (var j = 1; j <= gap; j++) rows * cols + j,
        for (var i = rows - 1; i >= 0; i--) i * cols + gap,
      ],
    ];
    const inn = PlainAtlas.inner;
    final k = f.headH;
    final rimIds = <int>[], rimUv = <(double, double)>[];
    final onSkin = <bool>[], buried = <bool>[];
    final rowsOf = [<V3>[], <V3>[], <V3>[]];
    for (final c in rim) {
      final p = at[c], h = _heightOf(p);
      final skin = _skinUnder(p, 0.003);
      final far = _len(_sub(skin, p));
      final on = far <= 2.2 * b.edge * _size && h > 0.03;
      onSkin.add(on);
      buried.add(
        c >= rows * cols && LowHair._tab(b.close, all[c % cols].$1) >= 1,
      );
      rowsOf[0].add(p);
      if (on) {
        rowsOf[1].add(skin);
        rowsOf[2].add(skin);
      } else {
        // (Hanging clear of the head: its thickness, then up inside it
        // to the head.)
        final axis = (0.0, p.$2 + 0.01 * k, f.headZ - 0.04 * k);
        final inAt = _add(p, _mul(_unit(_sub(axis, p)), b.edge * _size));
        final az = math.atan2(p.$1, p.$3 - f.headZ) * 180 / math.pi;
        rowsOf[1].add(inAt);
        rowsOf[2].add(
          _headAt(az, (math.max(h, 0) + 0.3).clamp(0.3, 0.6), -0.006),
        );
      }
    }
    for (var r = 0; r < 3; r++) {
      for (final (n, c) in rim.indexed) {
        final id = _hairCorner(rowsOf[r][n]);
        _outward[id] = mid;
        rimIds.add(id);
        final (u, v) = uv[c];
        rimUv.add((
          inn.x + inn.w * (u - a.x) / a.w,
          inn.y + inn.h * ((v - a.y) / a.h - 0.02 * r).clamp(0.0, 1.0),
        ));
      }
    }
    PSheet edge() =>
        PSheet(
            'plainInner',
            HAtlas.whole,
            3,
            rim.length,
            rimIds,
            [for (var j = 0; j < rim.length; j++) j / (rim.length - 1)],
            const [0, 0.5, 1],
            colP: [for (var j = 0; j < rim.length; j++) j.toDouble()],
            rowP: const [0, 0.5, 1],
          )
          ..uv = rimUv
          ..mid = mid
          ..hole = (i, j) =>
              (i == 1 && onSkin[j] && onSkin[j + 1]) ||
              (buried[j] && buried[j + 1]);
    // (Seen from under and from within alike.)
    hairSheets
      ..add(edge())
      ..add(edge()..flip = true);
  }
}
