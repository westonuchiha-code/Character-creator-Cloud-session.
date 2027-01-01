/// Tall windows ([OpeningStyle.tall]): how big they may be, the outline
/// of each shape, and their glass drawn for the very window (its size
/// and shape) in our own abstract patterns, with its leads. Also what a
/// window's light is made of ([RoomOpening.light]). The builder puts them
/// in the wall and casts their light (window_build.dart).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'design.dart';
import 'skater_art.dart' show RoomTexture;

/// A flat outline (wall space: along the wall, up it) and the middle its
/// rays come from (every point of the outline is seen from there).
typedef WindowOutline = (List<(double, double)>, (double, double));

/// How far a tall window's hole keeps in from the ends of its cells (its
/// stone surround stands in that band).
const tallInset = 0.15;

/// The outline of a window of [shape] in the hole from [a], [l] wide,
/// [y0] to [y1]: round the way from its right, over the top; a flat foot
/// last. Its points include the ones on the way to the hole's corners.
WindowOutline tallOutline(
  TallShape shape,
  double a,
  double l,
  double y0,
  double y1,
) {
  final hh = y1 - y0, mid = a + l / 2;
  if (shape == TallShape.rect) {
    return ([(a + l, y0), (a + l, y1), (a, y1), (a, y0)], (mid, (y0 + y1) / 2));
  }
  // (The angles of its points: even steps and the corners' own, none so
  // near another as to make a sliver.)
  List<double> angles(double from, double to, int n, List<double> own) {
    final out = [...own];
    for (var i = 0; i <= n; i++) {
      final t = from + (to - from) * i / n;
      if (own.every((o) => (o - t).abs() > 0.06)) out.add(t);
    }
    return out..sort();
  }

  if (shape == TallShape.round) {
    final r = math.min(l, hh) / 2, c = (mid, (y0 + y1) / 2);
    final k = math.atan2(hh / 2, l / 2);
    return (
      [
        for (final t in angles(0, 2 * math.pi * 23 / 24, 23, [
          k,
          math.pi - k,
          math.pi + k,
          2 * math.pi - k,
        ]))
          (c.$1 + r * math.cos(t), c.$2 + r * math.sin(t)),
      ],
      c,
    );
  }
  // (A head on straight sides: round, or two arcs to a point; a wide low
  // window's flatter, so its sides are never lost.)
  final half = l / 2;
  var head = shape == TallShape.pointed ? l * 0.866 : half;
  head = math.min(head, hh * 0.6);
  final pointed = shape == TallShape.pointed && head > half * 1.1;
  final c = (mid, y1 - head);
  final corner = math.atan2(head, half);
  final big = (half * half + head * head) / l, off = half - big;
  double reach(double t) {
    final x = math.cos(t).abs(), y = math.sin(t);
    if (!pointed) {
      return 1 / math.sqrt(x * x / half / half + y * y / head / head);
    }
    final b = x * off;
    return b + math.sqrt(b * b - off * off + big * big);
  }

  return (
    [
      for (final t in angles(0, math.pi, 12, [
        corner,
        math.pi - corner,
        math.pi / 2,
      ]))
        (c.$1 + reach(t) * math.cos(t), c.$2 + reach(t) * math.sin(t)),
      (a, y0),
      (a + l, y0),
    ],
    c,
  );
}

/// How wide [outline] is at height [y] (from, to), or how high at [x]
/// with [up]; null: not there.
(double, double)? outlineSpan(
  List<(double, double)> outline,
  double at, {
  bool up = false,
}) {
  double? lo, hi;
  for (var i = 0; i < outline.length; i++) {
    var (p, q) = outline[i];
    var (r, s) = outline[(i + 1) % outline.length];
    if (!up) (p, q, r, s) = (q, p, s, r);
    if ((p - at) * (r - at) > 0 || (p - r).abs() < 1e-9) continue;
    final v = q + (s - q) * (at - p) / (r - p);
    if (lo == null || v < lo) lo = v;
    if (hi == null || v > hi) hi = v;
  }
  return lo == null || hi! - lo < 1e-6 ? null : (lo, hi);
}

/// What of the flat convex [poly] lies in the box [x0]..[x1], [y0]..[y1].
List<(double, double)> clipOutline(
  List<(double, double)> poly,
  double x0,
  double x1,
  double y0,
  double y1,
) {
  var out = poly;
  for (final (up, at, keepOver) in [
    (false, x0, true),
    (false, x1, false),
    (true, y0, true),
    (true, y1, false),
  ]) {
    final from = out;
    out = [];
    double v((double, double) p) =>
        ((up ? p.$2 : p.$1) - at) * (keepOver ? 1 : -1);
    for (var i = 0; i < from.length; i++) {
      final p = from[i], q = from[(i + 1) % from.length];
      final a = v(p), b = v(q);
      if (a >= -1e-9) out.add(p);
      if ((a > 1e-9 && b < -1e-9) || (a < -1e-9 && b > 1e-9)) {
        final t = a / (a - b);
        out.add((p.$1 + (q.$1 - p.$1) * t, p.$2 + (q.$2 - p.$2) * t));
      }
    }
    if (out.length < 3) return const [];
  }
  return out;
}

// ------------------------------------------------------------- the glass

/// The glass patterns: (id, name). All our own.
const windowGlass = <(String, String)>[
  ('leaded', 'Plain leaded'),
  ('sunrise', 'Sunrise'),
  ('shards', 'Shards'),
  ('waves', 'Sound waves'),
  ('grooves', 'Record grooves'),
  ('blocks', 'City blocks'),
  ('zigzag', 'Zigzag'),
];

/// The glass's colours: (id, name, the colours).
const windowTints = <(String, String, List<int>)>[
  (
    'honey',
    'Honey',
    [0xFFF0D890, 0xFFE8C470, 0xFFF6E8BC, 0xFFD8DCA8, 0xFFF0C080],
  ),
  (
    'frost',
    'Frost',
    [0xFFE8F4F0, 0xFFC4E0E8, 0xFFDCD0F0, 0xFFF0E8C8, 0xFFB0D0F0],
  ),
  (
    'candy',
    'Candy',
    [0xFFFF5AA8, 0xFFFFC23C, 0xFF3CC8E0, 0xFF8A5AE0, 0xFFFF7A3C],
  ),
  (
    'sunset',
    'Sunset',
    [0xFFFF6A3C, 0xFFFFB03C, 0xFFFFE08A, 0xFFD83C6E, 0xFF7A3CA0],
  ),
  (
    'lagoon',
    'Lagoon',
    [0xFF1FA8B8, 0xFF3CE0C0, 0xFF2A6AD0, 0xFFA8F0E0, 0xFFF0D86A],
  ),
  (
    'jewel',
    'Jewel',
    [0xFFD02A40, 0xFF2A4CD0, 0xFF1EA05C, 0xFFE8AE28, 0xFF8030B0],
  ),
  (
    'arcade',
    'Arcade',
    [0xFFC8F03C, 0xFF3CE07A, 0xFF3CC8F0, 0xFFF4F0FF, 0xFFF03CA0],
  ),
];

/// Tint [id]'s colours (unknown: the first's).
List<int> windowTintColours(String? id) =>
    windowTints.firstWhere((t) => t.$1 == id, orElse: () => windowTints[0]).$3;

/// The colours a window's light is offered in: (name, colour).
const windowLightColours = <(String, int)>[
  ('Daylight', 0xFFFFF4E0),
  ('Morning gold', 0xFFFFD890),
  ('Sunset', 0xFFFF9A5A),
  ('Moonlight', 0xFF9AB8FF),
  ('Neon pink', 0xFFFF7AC8),
  ('Neon teal', 0xFF6AF0E0),
  ('Violet', 0xFFB48CFF),
  ('Acid green', 0xFFC0F060),
];

/// Texels a metre of a window's glass, and its leads' colour.
const glassTexels = 40, _lead = 0xFF463C50;

/// The id of the picture of glass [pattern] in [tint] for a window of
/// [shape], [w] by [h] metres ([windowGlassTexture] draws it).
String windowGlassId(
  String pattern,
  String tint,
  TallShape shape,
  double w,
  double h,
) =>
    'wg_${pattern}_${tint}_${shape.name}_'
    '${(w * 100).round()}_${(h * 100).round()}';

/// The id of the picture an older window's light throws: [cols] by
/// [rows] plain panes, [shape] (its bars' shadows between them).
String windowPanesId(int cols, int rows, TallShape shape, double w, double h) =>
    'wg_panes_${cols}x${rows}_${shape.name}_'
    '${(w * 100).round()}_${(h * 100).round()}';

final _glass = <String, RoomTexture>{};

/// The picture of a window's glass by its id ([windowGlassId],
/// [windowPanesId]; null: not one).
RoomTexture? windowGlassTexture(String id) {
  if (!id.startsWith('wg_')) return null;
  if (_glass[id] case final had?) return had;
  final p = id.split('_');
  if (p.length != 6) return null;
  final shape = TallShape.values.where((s) => s.name == p[3]).firstOrNull;
  final w = int.tryParse(p[4]), h = int.tryParse(p[5]);
  if (shape == null || w == null || h == null || w < 10 || h < 10) return null;
  int px(int cm) => (cm * glassTexels / 100).round().clamp(8, 280);
  final tw = px(w), th = px(h);
  return _glass[id] = RoomTexture.made(
    id,
    tw,
    th,
    () => _drawGlass(p[1], p[2], shape, w / 100, h / 100, tw, th),
  );
}

/// A number 0 to 1 of its own for [a], [b], [c].
double _pick(int a, int b, [int c = 0]) {
  var h = (a * 374761393 + b * 668265263 + c * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// The piece of glass at ([x], [y]) metres from the window's foot's
/// middle, [h] high: a number of its own, and which of the tint's
/// colours it is.
(int, int) _piece(String pattern, double x, double y, double h, bool round) {
  switch (pattern) {
    case 'sunrise':
      // (Rays from a low sun, broken where rings cross them.)
      final cy = round ? h * 0.5 : h * 0.26;
      final dx = x, dy = y - cy, r = math.sqrt(dx * dx + dy * dy);
      if (r < 0.24) return (1, 1);
      final ring = r < 0.62 ? 1 : (r < 1.25 ? 2 : (r < 2.1 ? 3 : 4));
      final n = ring == 1 ? 10 : 20;
      final t =
          math.atan2(dy, dx) / (2 * math.pi) + 0.5 + (ring.isEven ? 0.025 : 0);
      final k = (t * n).floor() % n;
      return (ring * 100 + k, (k + ring * 2) % 5);
    case 'shards':
      // (The nearest of scattered points, measured so edges run slanted.)
      const s = 0.46;
      final gx = (x / s).floor(), gy = (y / s).floor();
      var best = double.infinity, at = (0, 0);
      for (var i = gx - 1; i <= gx + 1; i++) {
        for (var j = gy - 1; j <= gy + 1; j++) {
          final px = (i + 0.1 + 0.8 * _pick(i, j, 1)) * s;
          final py = (j + 0.1 + 0.8 * _pick(i, j, 2)) * s;
          final dx = (x - px).abs(), dy = (y - py).abs() * 0.72;
          final d = math.max(dx, dy) + 0.45 * math.min(dx, dy);
          if (d < best) (best, at) = (d, (i, j));
        }
      }
      return (
        at.$1 * 1009 + at.$2 + 500000,
        (_pick(at.$1, at.$2, 3) * 4.999).floor(),
      );
    case 'waves':
      // (Bands swinging like a sound on a screen.)
      final t =
          (y + 0.2 * math.sin(x * 2.7 + 0.8) + 0.07 * math.sin(x * 7.3)) / 0.3;
      final band = t.floor();
      final part = ((x + (band.isEven ? 0.33 : 0) + 50) / 0.66).floor();
      return (band * 1000 + part, ((band * 2 + part) % 5 + 5) % 5);
    case 'grooves':
      // (A record: rings, each cut in its own number of pieces.)
      final cy = round ? h * 0.5 : h * 0.6;
      final dy = y - cy, r = math.sqrt(x * x + dy * dy);
      final ring = ((r + 0.09) / 0.27).floor();
      if (ring == 0) return (1, 1);
      final n = 4 + 3 * ring;
      final k =
          ((math.atan2(dy, x) / (2 * math.pi) + 0.5 + ring * 0.13) * n)
              .floor() %
          n;
      return (ring * 200 + k, (ring + (k % 3 == 0 ? 2 : 0)) % 5);
    case 'blocks':
      // (Rows of blocks of every width, some cut across a corner.)
      final row = (y / 0.38).floor(), fy = y / 0.38 - row;
      final xx = x + _pick(row, 7) * 0.5 + 40;
      final pair = (xx / 0.84).floor();
      final cut = 0.3 + 0.4 * _pick(row, pair);
      final fx = xx / 0.84 - pair;
      final right = fx > cut;
      final u = right ? (fx - cut) / (1 - cut) : fx / cut;
      final id = row * 4096 + pair * 4 + (right ? 1 : 0);
      final over = _pick(id, 5) > 0.55 && u + fy > 1 ? 2 : 0;
      return (id + over, ((_pick(id, 9) * 4.999).floor() + over) % 5);
    case 'zigzag':
      final f = (x / 0.7) - (x / 0.7).floorToDouble();
      final t = (y + 0.36 * (f < 0.5 ? f * 2 : 2 - f * 2)) / 0.32;
      final band = t.floor();
      final part = ((x + 50) / 0.35).floor();
      return (band * 1000 + part, (band % 5 + 5) % 5);
    default:
      // (Leaded: diamonds, mostly the tint's palest.)
      final u = x / 0.3, v = y / 0.44;
      final a = (u + v).floor(), b = (u - v).floor();
      final k = _pick(a, b, 4);
      return (
        (a + 300) * 1009 + b,
        k < 0.42 ? 2 : (k < 0.66 ? 0 : (k < 0.84 ? 1 : (k < 0.93 ? 3 : 4))),
      );
  }
}

Uint32List _drawGlass(
  String pattern,
  String tint,
  TallShape shape,
  double w,
  double h,
  int tw,
  int th,
) {
  final (outline, _) = tallOutline(shape, 0, w, 0, h);
  // (How far inside the outline: it is convex.)
  double inside(double x, double y) {
    var d = double.infinity;
    for (var i = 0; i < outline.length; i++) {
      final (ax, ay) = outline[i];
      final (bx, by) = outline[(i + 1) % outline.length];
      final ex = bx - ax, ey = by - ay, l = math.sqrt(ex * ex + ey * ey);
      if (l < 1e-6) continue;
      d = math.min(d, (ex * (y - ay) - ey * (x - ax)) / l);
    }
    return d;
  }

  final colours = windowTintColours(tint);
  final panes = pattern == 'panes';
  final grid = panes ? tint.split('x').map(int.tryParse).toList() : const [];
  final cols = grid.length == 2 ? grid[0] ?? 1 : 1;
  final rows = grid.length == 2 ? grid[1] ?? 1 : 1;
  final ids = Int32List(tw * th), cs = Uint32List(tw * th);
  for (var j = 0; j < th; j++) {
    for (var i = 0; i < tw; i++) {
      final x = (i + 0.5) / tw * w, y = h - (j + 0.5) / th * h;
      final d = inside(x, y);
      var id = -1, c = _lead;
      if (d > 0.02) {
        final int k;
        final border = !panes && d < 0.085 && math.min(w, h) > 0.9;
        if (panes) {
          id = (x / w * cols).floor() * 64 + (y / h * rows).floor() + 1;
          k = 0;
        } else if (border) {
          // (A band of small panes round the edge.)
          final part = shape == TallShape.round
              ? ((math.atan2(y - h / 2, x - w / 2) / math.pi + 1) * w * 2.6)
                    .floor()
              : (y / 0.34).floor() * 2 + (x > w / 2 ? 1 : 0) + 40;
          id = -10 - part;
          k = (part * 3 + 1) % 5;
        } else {
          final (n, colour) = _piece(
            pattern,
            x - w / 2,
            y,
            h,
            shape == TallShape.round,
          );
          id = n.abs() + 2;
          k = colour;
        }
        final base = panes ? 0xFFF8F4EC : colours[k];
        // (Old glass: each piece its own thickness, a sheen across it.)
        var f = panes ? 1.0 : 0.86 + 0.2 * _pick(id, 11);
        final sheen = (x * 0.9 + y * 0.6) / 0.8;
        if (sheen - sheen.floorToDouble() < 0.14) f += 0.09;
        f += 0.05 * (_pick(i, j, 21) - 0.5);
        int ch(int s) => ((base >> s & 255) * f).round().clamp(0, 255);
        c = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
      }
      ids[j * tw + i] = id;
      cs[j * tw + i] = c;
    }
  }
  final out = Uint32List.fromList(cs);
  for (var j = 0; j < th; j++) {
    for (var i = 0; i < tw; i++) {
      final me = ids[j * tw + i];
      if ((i + 1 < tw && ids[j * tw + i + 1] != me) ||
          (j + 1 < th && ids[(j + 1) * tw + i] != me)) {
        out[j * tw + i] = _lead;
      }
    }
  }
  return out;
}

/// The colour window [o]'s light has once through its glass: its own,
/// and half of the glass's colours for coloured glass.
int windowLightThrough(RoomOpening o) {
  final light = o.light ?? 0xFFFFFFFF;
  if (o.styleInfo?.tall == null) return light;
  final cs = windowTintColours(o.glassTint);
  int ch(int s) {
    var sum = 0;
    for (final c in cs) {
      sum += c >> s & 255;
    }
    final glass = 0.5 + 0.5 * sum / cs.length / 255;
    return ((light >> s & 255) * glass).round();
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}
