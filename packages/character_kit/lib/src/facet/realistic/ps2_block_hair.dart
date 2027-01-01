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
    this.edge = 0.008,
    this.close = const [0, 0],
    this.closeFrom = const [0, 0.2],
    this.rise = 0.55,
    this.deep = false,
    this.even = false,
    this.fine = 11,
  });

  /// Its columns round the head, from -180 to 180: degrees, the height
  /// each ends at (the points and the notches between them) and how much
  /// further out than the rest it stands there (metres). Two columns a
  /// degree or two apart, one further out than the other, are the edge of
  /// a big lock lying over the hair beside it.
  final List<(double, double, double)> round;

  /// How far along the parting (0 its front, 1 its back) the hair that
  /// ends each way round grows.
  final List<double> roots;

  /// The parting opens between the columns either side of this many
  /// degrees: the hair falls away from it both ways.
  final double? gap;

  /// How deep the parting is cut in (0-1 of how far the hair stands off).
  final double groove;

  /// How thick its edge is where it hangs clear of the head (metres).
  final double edge;

  /// How much its ends come in to the head, by degrees round (0-1; 1:
  /// its edge is in the head itself, with no underside), and where along
  /// it (0-1) that starts.
  final List<double> close, closeFrom;

  /// Where along it hair that ends on the hairline has risen from the
  /// skin to its full height (0-1 from its end: less is steeper).
  final double rise;

  /// Its edge goes on well into the head, also where it ends on the skin:
  /// the head is flatter between its corners than its own round shape, and
  /// an edge that hangs free beside one on the skin showed it.
  final bool deep;

  /// Its picture keeps its strands' width where the hair is spread out over
  /// the shoulders.
  final bool even;

  /// No two columns are further apart than this many degrees: more are
  /// put between them, for a round outline.
  final double fine;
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

  // How far along the path [w] (0-1, its length so far in [run]) the hat's
  // edge is; null where it has no hat over it or ends under it.
  double? _hatEdge(List<V3> w, List<double> run) {
    if (hat == null || hat!.band > 0) return null;
    // (Each place against the edge where it is: that climbs and falls round
    // the head, and a path that runs along it could slip by between two.)
    var above = false;
    for (var i = 0; i < w.length; i++) {
      final az = math.atan2(w[i].$1, w[i].$3 - f.headZ) * 180 / math.pi;
      final to = hatLine(az) - 0.03, h1 = _heightOf(w[i]);
      if (h1 >= to) above = true;
      if (!above || h1 >= to) continue;
      final h0 = _heightOf(w[i - 1]);
      final t = ((h0 - to) / math.max(1e-6, h0 - h1)).clamp(0.0, 1.0);
      return (run[i - 1] + (run[i] - run[i - 1]) * t) / run.last;
    }
    return null;
  }

  void _block(LowHair hair, LowPlain s, LowBlock b) {
    final mid = _c(_plainMid, const {FJ.head: 1}, head: 1);
    // (Shaved up past where the head stops under other hair.)
    if (b.round.any((c) => c.$2 > Ps2Model.headRows.last)) _scalp();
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
    // (More columns between those given, for a round outline.)
    final all = <(double, double, double)>[];
    for (final (n, c) in b.round.indexed) {
      all.add(c);
      if (n + 1 == b.round.length) break;
      final d = b.round[n + 1];
      final apart = d.$1 - c.$1;
      if (b.gap case final g? when c.$1 < g && d.$1 >= g) continue;
      final more = apart < 4 ? 0 : (apart / b.fine).ceil() - 1;
      for (var m = 1; m <= more; m++) {
        final t = m / (more + 1), e = t * t * (3 - 2 * t);
        all.add((
          _lerp(c.$1, d.$1, t),
          _lerp(c.$2, d.$2, t),
          _lerp(c.$3, d.$3, e),
        ));
      }
    }
    // How far in to the head each column's end comes, and from where.
    (double, double) closeOf((double, double, double) c) {
      final own = LowHair._tab(b.close, c.$1);
      final a = c.$1.abs();
      if (own < 1 && a < 112 && c.$2 >= capLine(a) - 0.035) {
        return (1, 1 - b.rise);
      }
      return (own, LowHair._tab(b.closeFrom, c.$1));
    }

    // (Under a hat in closer rows: it bends where the edge holds it.)
    final under = hat != null && hat!.band == 0 && !hat!.cups;
    final cols = all.length, rows = s.rows + (under ? 3 : 0);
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
    // (Under a hat one row all round is right at the hat's edge: from there
    // up it is pressed flat, and no long stretch bulges out through it. What
    // ends higher up ends on that row.)
    final edges = [for (final w in paths) _hatEdge(w, runs(w))];
    var edgeRow = 0;
    if (edges.nonNulls.isNotEmpty) {
      final mean =
          edges.nonNulls.reduce((a, b) => a + b) / edges.nonNulls.length;
      edgeRow = (mean * rows).round().clamp(2, rows - 2);
    }
    // (Where hair that ends under the hat is beside hair that hangs far out
    // of it, the two part: what joined them ran slantwise through the hat.)
    double over(int j) {
      final p = paths[j].last;
      final az = math.atan2(p.$1, p.$3 - f.headZ) * 180 / math.pi;
      return _heightOf(p) - hatLine(az);
    }

    bool parts(int j) {
      if (edgeRow == 0) return false;
      for (final (a, b) in [(j, j + 1), (j + 1, j)]) {
        if (edges[a] == null && edges[b] != null) {
          return over(a) > -0.03 && over(b) < -0.35;
        }
      }
      return false;
    }

    for (var j = 0; j < cols; j++) {
      final w = paths[j], run = runs(w);
      final (close, from) = closeOf(all[j]);
      final edgeAt = edges[j];
      for (var i = 0; i <= rows; i++) {
        final t = edgeRow == 0
            ? i / rows
            : edgeAt == null
            ? math.min(1.0, i / edgeRow)
            : i <= edgeRow
            ? edgeAt * i / edgeRow
            : edgeAt + (1 - edgeAt) * (i - edgeRow) / (rows - edgeRow);
        final l = run.last * t;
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
          final skin = _skinUnder(p, close >= 1 ? 0.001 : -0.0015);
          p = _add(p, _mul(_sub(skin, p), close * rSmooth(from, 1, t)));
        }
        if (s.wave > 0) {
          // (Out only: never in through the head. Both edges down the back
          // of the head swing together.)
          final c = j == cols - 1 ? 0 : j;
          // (Flat under a hat, and swinging again below it.)
          final h = _heightOf(p);
          final line = hatLine(
            math.atan2(p.$1, p.$3 - f.headZ) * 180 / math.pi,
          );
          final on =
              rSmooth(0.25, 0.5, t) *
              (1 - close) *
              rSmooth(line - 0.02, line - 0.3, h);
          final turn = 2 * math.pi * s.waves * l / longest + c * 2.1;
          final far = (p.$1, 0.0, p.$3 - f.headZ + 0.04 * f.headH);
          p = _add(
            p,
            _mul(_unit(far), on * s.wave * _size * (1 + math.sin(turn)) / 2),
          );
        }
        if (s.lump > 0) {
          final c = j == cols - 1 ? 0 : j;
          final own = math.Random(c * 31 + i * 7).nextDouble() - 0.5;
          final on = i == 0 || edgeRow > 0 && i <= edgeRow + 1
              ? 0.0
              : (1 - close) * 0.7 + 0.3 * (1 - t);
          p = _add(
            p,
            _mul(_unit(_sub(p, _plainMid)), own * 2 * s.lump * _size * on),
          );
        }
        if (s.level case final level?) {
          // (Its sides stand straight up.)
          final z = p.$3 - f.headZ, out = math.sqrt(p.$1 * p.$1 + z * z);
          final wall = _headAt(math.atan2(p.$1, z) * 180 / math.pi, 0.62);
          final wz = wall.$3 - f.headZ;
          final far = math.sqrt(wall.$1 * wall.$1 + wz * wz) + s.lean * _size;
          final k = out > far ? far / out : 1.0;
          p = (
            p.$1 * k,
            math.min(p.$2, f.chinY + level * f.headH),
            f.headZ + z * k,
          );
        }
        at[i * cols + j] = p;
        along[i * cols + j] = l;
      }
    }
    if (!crown) {
      // (Each side goes a little past the parting, under the other: their
      // corners there are not the same ones, and it showed between them.)
      for (var j = 0; j < cols; j++) {
        final p = at[j], back = _sub(p, at[cols + j]);
        if (_len(back) < 1e-6) continue;
        at[j] = _add(p, _mul(_unit(back), 0.002 * _size));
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
    // (How far round each row is at each column, shared out from the face to
    // the back on either side, so the middle and the back stay put.)
    final face = [for (var j = 0; j < cols; j++) (all[j].$1.abs(), j)]
        .reduce((a, b) => a.$1 <= b.$1 ? a : b)
        .$2;
    double roundAt(int i, int j) {
      final flat = wide[j] / wide.last;
      if (!b.even || i == 0) return flat;
      final (from, to) = j <= face ? (0, face) : (face, cols - 1);
      var own = 0.0, whole = 0.0;
      for (var c = from; c < to; c++) {
        final w = c == gap
            ? 0.004 * _size
            : _len(_sub(at[i * cols + c + 1], at[i * cols + c]));
        whole += w;
        if (c < j) own += w;
      }
      if (whole < 1e-6) return flat;
      final u0 = wide[from] / wide.last, u1 = wide[to] / wide.last;
      final on = rSmooth(0.3, -0.2, _heightOf(at[i * cols + j]));
      return _lerp(flat, u0 + (u1 - u0) * own / whole, 0.75 * on);
    }

    final ids = List.filled((rows + 1) * cols, 0);
    final uv = List<(double, double)>.filled(ids.length, (0, 0));
    const a = PlainAtlas.base;
    for (var j = 0; j < cols; j++) {
      for (var i = 0; i <= rows; i++) {
        final c = i * cols + j;
        ids[c] = j == cols - 1
            ? ids[i * cols]
            : i == 0 && crown && j > 0
            ? ids[0]
            : _hairCorner(at[c]);
        if (i == 0 && crown) _outward[ids[c]] = mid;
        uv[c] = (
          a.x + a.w * (0.004 + 0.992 * roundAt(i, j)),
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
    final parted = {
      for (var j = 0; j + 1 < cols; j++)
        if (j != gap && parts(j)) j,
    };
    if (gap != null || parted.isNotEmpty) {
      base.hole = (i, j) => j == gap || i >= edgeRow && parted.contains(j);
    }
    hairColumns
      ..clear()
      ..addAll([for (final c in all) (c.$1, closeOf(c).$1 >= 1)]);
    hairSheets.add(base);
    // ---- its edge, turned in to the head: all the way round its lower
    // edge, and up both sides of the parting where it opens.
    // (And where it parts under a hat, along the side of what hangs out.)
    Iterable<int> end(int j) => [
      if (parted.contains(j - 1) && edges[j] != null)
        for (var i = edgeRow; i < rows; i++) i * cols + j,
      rows * cols + j,
      if (parted.contains(j) && edges[j] != null)
        for (var i = rows - 1; i >= edgeRow; i--) i * cols + j,
    ];
    final rim = <int>[
      if (gap != null)
        for (var i = 0; i < rows; i++) i * cols + gap + 1,
      for (var j = (gap ?? -1) + 1; j < cols; j++) ...end(j),
      if (gap != null) ...[
        for (var j = 1; j <= gap; j++) ...end(j),
        for (var i = rows - 1; i >= 0; i--) i * cols + gap,
      ],
    ];
    const inn = PlainAtlas.inner;
    final k = f.headH;
    // (The corner of the base next in from each corner of its edge.)
    int inFrom(int c) {
      final i = c ~/ cols, j = c % cols;
      if (i == rows) return c - cols;
      return j == gap || parted.contains(j) ? c - 1 : c + 1;
    }

    final onSkin = <bool>[], buried = <bool>[];
    final rowsOf = [<V3>[], <V3>[], <V3>[]];
    for (final c in rim) {
      final p = at[c], h = _heightOf(p);
      final skin = _skinUnder(p, b.deep ? 0.012 : 0.003);
      final far = _len(_sub(skin, p));
      final on = far <= 2.2 * b.edge * _size + (b.deep ? 0.009 : 0) && h > 0.03;
      onSkin.add(on);
      buried.add(
        !b.deep && closeOf(all[c % cols]).$1 >= 1 && far < 0.006 * _size,
      );
      rowsOf[0].add(p);
      // (Over the round of the head, as beside a parting, it goes straight
      // in to the skin: there is nothing below for it to hang to.)
      if (on || h > 0.86) {
        rowsOf[1].add(skin);
        rowsOf[2].add(skin);
      } else {
        // (Hanging clear of the head: its thickness, then up inside it
        // to the head.)
        final axis = (0.0, p.$2 + 0.01 * k, f.headZ - 0.04 * k);
        final inAt = _add(p, _mul(_unit(_sub(axis, p)), b.edge * _size));
        final az = math.atan2(p.$1, p.$3 - f.headZ) * 180 / math.pi;
        rowsOf[1].add(inAt);
        var up = (math.max(h, 0) + 0.3).clamp(0.3, 0.6);
        // (Under a hat that comes down to the neck, no further than it.)
        final line = hatLine(az);
        if (line < 0.35) up = math.min(up, math.max(0.03, line - 0.05));
        rowsOf[2].add(
          // (Up from its edge, never down: from a fringe over the brow a
          // straight bar of it hung across the forehead.)
          h > 0.57
              ? _skinUnder(_add(p, (0, 0.03 * k, 0)), 0.014)
              // (Well in to the head beside the face: the head as drawn is
              // flatter than it is round, and the end of long hair showed on
              // the cheek.)
              : _headAt(
                  az,
                  up,
                  -_lerp(
                    0.006,
                    0.05,
                    rSmooth(110, 62, az.abs()) * rSmooth(-0.15, -0.35, h),
                  ),
                ),
        );
      }
    }
    // Which way round it faces out: away from the hair it is the edge of.
    var out = 0.0;
    for (var n = 0; n + 1 < rim.length; n++) {
      if (buried[n] && buried[n + 1]) continue;
      final a = rowsOf[0][n];
      final normal = _cross(_sub(rowsOf[1][n], a), _sub(rowsOf[1][n + 1], a));
      out += _dot(normal, _sub(a, at[inFrom(rim[n])]));
    }
    final order = [for (var n = 0; n < rim.length; n++) n];
    final turned = out < 0 ? order.reversed.toList() : order;
    final rimIds = <int>[], rimUv = <(double, double)>[];
    for (var r = 0; r < 3; r++) {
      for (final n in turned) {
        rimIds.add(_hairCorner(rowsOf[r][n]));
        final (u, v) = uv[rim[n]];
        rimUv.add((
          inn.x + inn.w * (u - a.x) / a.w,
          inn.y + inn.h * ((v - a.y) / a.h - 0.02 * r).clamp(0.0, 1.0),
        ));
      }
    }
    hairSheets.add(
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
        ..wound = true
        ..hole = (i, j) {
          final n = turned[j], m = turned[j + 1];
          return (i == 1 && onSkin[n] && onSkin[m]) || (buried[n] && buried[m]);
        },
    );
    _pieces(s);
  }
}
