/// The marks a paintbrush leaves: brush strokes (a thin line, a flat
/// band, a fan, a comb's three lines, a calligraphy stroke, a swoosh, a
/// wave, a cross, a circle, dabs and dots, dry-brush, torn-edge and thick
/// impasto bands), splatters (a blot, a spiky splat, a watercolour
/// bloom, a flick, specks) and drips that run down a wall.
///
/// The Creator only makes them: a game stamps them (on walls, on
/// enemies), decides how long they stay and how they fade. So each mark
/// is drawn here, by our own brush (bristles dragged along a path, each
/// with its own paint, running dry, splitting, ending raggedly), as a
/// mask that takes any paint's colour, with the data a game needs to
/// stamp it: where the stroke starts and ends (to line marks up along a
/// swing), how wide it is beside the brush's head, how far to step to
/// the next, a splatter's spread, and for drips which way is down and
/// where each run is, so a game can let them run down a wall.
///
/// A mark's pictures, each [PaintMark.width] x [PaintMark.height]:
/// * the mask ([PaintMark.alpha]: where there is paint, on or off, so it
///   works as an alpha test; [PaintMark.shade]: the paint's own light and
///   dark, bristle grooves and pooled edges, to multiply a colour by);
/// * the map ([PaintMark.across]: where across the stroke, which bristle;
///   [PaintMark.along]: how far along it; [PaintMark.thick]: how thick the
///   paint lies): a paint of several colours (a rainbow, gold's sheen, two
///   tones) is a ramp looked up by `across` ([PaintTint]).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// What a mark is: a stroke (laid along a swing), a dab (one touch), a
/// splatter (thrown paint) or a drip (paint running down).
enum PaintMarkKind { stroke, dab, splatter, drip }

/// One run of a drip mark: where it is across the picture (u), where it
/// starts and ends down it (v0, v1) and how wide it is (all 0 to 1 of
/// the picture).
typedef PaintRun = ({double u, double v0, double v1, double width});

/// One mark.
class PaintMark {
  PaintMark._(
    this.id,
    this.label,
    this.kind,
    this.width,
    this.height, {
    required this.alpha,
    required this.shade,
    required this.across,
    required this.along,
    required this.thick,
    required this.start,
    required this.end,
    required this.breadth,
    this.advance = 0.8,
    this.tiles = false,
    this.spread,
    this.runs = const [],
  });

  /// Saved in a brush's export: never change one.
  final String id;
  final String label;
  final PaintMarkKind kind;
  final int width, height;
  final Uint8List alpha, shade, across, along, thick;

  /// Where the stroke begins and ends on the picture (u, v; 0 to 1, v
  /// down): the brush moves from [start] to [end]. A splatter's are its
  /// middle; a drip's [start] is where it hangs from, [end] its lowest
  /// point.
  final (double, double) start, end;

  /// How much of the picture's height the stroke's own width takes (0
  /// to 1): a game scales the picture so that this much of it is as wide
  /// as the brush's head.
  final double breadth;

  /// How far along the stroke (0 to 1 of start to end) the next mark of
  /// a row begins.
  final double advance;

  /// Whether marks of this kind set end to start read as one long
  /// stroke.
  final bool tiles;

  /// A splatter's throw: how wide a cone (degrees) its marks scatter in,
  /// how many, how big (of the brush's head's width) and how far (in
  /// head widths); [directional]: the picture itself points along +u
  /// (turn it to the swing).
  final ({
    double cone,
    (int, int) count,
    (double, double) scale,
    (double, double) distance,
    bool directional,
  })?
  spread;

  /// A drip's runs: each can be drawn longer (the picture's part from
  /// v0 to v1 stretched down) as it runs.
  final List<PaintRun> runs;

  /// The painted part of the picture (u0, v0, u1, v1).
  late final (double, double, double, double) content = () {
    var x0 = width, y0 = height, x1 = -1, y1 = -1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (alpha[y * width + x] == 0) continue;
        x0 = math.min(x0, x);
        y0 = math.min(y0, y);
        x1 = math.max(x1, x);
        y1 = math.max(y1, y);
      }
    }
    if (x1 < 0) return (0.0, 0.0, 0.0, 0.0);
    return (x0 / width, y0 / height, (x1 + 1) / width, (y1 + 1) / height);
  }();

  /// How much of the picture is paint (0 to 1).
  double get coverage {
    var n = 0;
    for (final a in alpha) {
      if (a != 0) n++;
    }
    return n / alpha.length;
  }

  double _r(double v) => (v * 1e4).round() / 1e4;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'kind': kind.name,
    'mask': '$id.png',
    'map': '${id}_map.png',
    'size': [width, height],
    'start': [_r(start.$1), _r(start.$2)],
    'end': [_r(end.$1), _r(end.$2)],
    'content': [_r(content.$1), _r(content.$2), _r(content.$3), _r(content.$4)],
    'breadth': _r(breadth),
    'advance': _r(advance),
    'tiles': tiles,
    'alphaCutoff': 0.5,
    if (spread case final s?)
      'spread': {
        'coneDegrees': s.cone,
        'count': [s.count.$1, s.count.$2],
        'scale': [s.scale.$1, s.scale.$2],
        'distance': [s.distance.$1, s.distance.$2],
        'directional': s.directional,
      },
    if (kind == PaintMarkKind.drip)
      'gravity': {
        // (Down the picture: turn the mark so +v is the world's down.)
        'down': [0, 1],
        'anchor': [_r(start.$1), _r(start.$2)],
        'stretch': [1, 4],
        'runs': [
          for (final r in runs)
            {
              'u': _r(r.u),
              'v0': _r(r.v0),
              'v1': _r(r.v1),
              'width': _r(r.width),
            },
        ],
      },
  };
}

// ---- tints

/// A paint to colour a mark with: one colour, or a ramp across the
/// stroke (each bristle its own colour).
class PaintTint {
  const PaintTint(this.id, this.stops, {this.smooth = true});

  /// One colour (ARGB).
  PaintTint.solid(int colour) : this('solid', [colour]);

  /// Two tones side by side across the stroke.
  PaintTint.twoTone(int a, int b) : this('twoTone', [a, b], smooth: false);
  final String id;
  final List<int> stops;

  /// Whether one stop runs into the next (else: bands).
  final bool smooth;

  /// The rainbow load's (weapons_brush.dart's brushRainbow).
  static const rainbow = PaintTint('rainbow', [
    0xFFE8334A,
    0xFFFF8A1F,
    0xFFFFD92E,
    0xFF3CCB5A,
    0xFF2F7BF0,
    0xFF8E4BE8,
    0xFFFF5FB0,
  ]);

  /// Metallic gold: its sheen is the ramp's light and dark bands.
  static const gold = PaintTint('gold', [
    0xFF9A6A14,
    0xFFE8B730,
    0xFFFFF3B4,
    0xFFE8B730,
    0xFFB8801C,
    0xFFFFE27A,
    0xFFD09A24,
    0xFF8E5E10,
  ]);

  /// The colour at [t] (0 to 1) across the stroke.
  int at(double t) {
    if (stops.length == 1) return stops.first;
    final x = t.clamp(0.0, 1.0) * (smooth ? stops.length - 1 : stops.length);
    final i = x.floor().clamp(0, stops.length - 1);
    if (!smooth || i + 1 >= stops.length) return stops[i];
    final f = x - i;
    final a = stops[i], b = stops[i + 1];
    int ch(int s) =>
        (((a >> s) & 255) + (((b >> s) & 255) - ((a >> s) & 255)) * f).round();
    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// The ramp as a picture, [n] texels across (ARGB).
  Uint32List ramp([int n = 64]) => Uint32List.fromList([
    for (var i = 0; i < n; i++) at(n == 1 ? 0 : i / (n - 1)),
  ]);
}

/// [m] in paint [t]: ARGB, straight alpha (clear where there is none).
Uint32List tintPaintMark(PaintMark m, PaintTint t) {
  final out = Uint32List(m.width * m.height);
  for (var i = 0; i < out.length; i++) {
    if (m.alpha[i] == 0) continue;
    final c = t.at(m.across[i] / 255);
    final s = m.shade[i];
    int ch(int sh) => ((c >> sh) & 255) * s ~/ 255;
    out[i] = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }
  return out;
}

// ---- the files

Uint8List _rgbaPng(int w, int h, int Function(int i) rgba) {
  final im = img.Image(width: w, height: h, numChannels: 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final v = rgba(y * w + x);
      im.setPixelRgba(
        x,
        y,
        (v >> 24) & 255,
        (v >> 16) & 255,
        (v >> 8) & 255,
        v & 255,
      );
    }
  }
  return img.encodePng(im);
}

/// [m]'s mask as a PNG: grey (its shade), its alpha on or off.
Uint8List paintMarkMaskPng(PaintMark m) => _rgbaPng(m.width, m.height, (i) {
  final s = m.alpha[i] == 0 ? 255 : m.shade[i];
  return s << 24 | s << 16 | s << 8 | m.alpha[i];
});

/// [m]'s map as a PNG: red across the stroke, green along it, blue how
/// thick the paint lies; the mask's alpha.
Uint8List paintMarkMapPng(PaintMark m) => _rgbaPng(
  m.width,
  m.height,
  (i) => m.across[i] << 24 | m.along[i] << 16 | m.thick[i] << 8 | m.alpha[i],
);

/// [m] in paint [t] as a PNG.
Uint8List paintMarkTintedPng(PaintMark m, PaintTint t) {
  final px = tintPaintMark(m, t);
  return _rgbaPng(m.width, m.height, (i) {
    final v = px[i];
    return (v & 0xFFFFFF) << 8 | (v >> 24) & 255;
  });
}

/// The marks pack's version (in `paint_marks.json`).
const paintMarksVersion = 1;

/// Every mark as files, by name: `paint_marks.json` (each mark's data,
/// the ramps, which stroke each head leaves), `<id>.png` (mask) and
/// `<id>_map.png` (map) for each mark, `ramp_rainbow.png` and
/// `ramp_gold.png`, and with [baked] each mark ready-coloured in those
/// tints (`<id>_<tint>.png`), for a game that does not tint.
Map<String, Uint8List> exportPaintMarks({
  List<PaintTint> baked = const [PaintTint.rainbow, PaintTint.gold],
}) {
  final out = <String, Uint8List>{};
  const ramps = [PaintTint.rainbow, PaintTint.gold];
  for (final r in ramps) {
    final px = r.ramp();
    out['ramp_${r.id}.png'] = _rgbaPng(
      64,
      4,
      (i) => (px[i % 64] & 0xFFFFFF) << 8 | 255,
    );
  }
  for (final m in paintMarks) {
    out['${m.id}.png'] = paintMarkMaskPng(m);
    out['${m.id}_map.png'] = paintMarkMapPng(m);
    for (final t in baked) {
      out['${m.id}_${t.id}.png'] = paintMarkTintedPng(m, t);
    }
  }
  out['paint_marks.json'] = utf8.encode(
    const JsonEncoder.withIndent(' ').convert({
      'kind': 'paint_marks',
      'version': paintMarksVersion,
      'how':
          'mask: rgb = the paint\'s shade (multiply by a colour), a = paint '
          'or none. map: r = across the stroke, g = along it, b = thickness. '
          'A ramp tint: colour = ramp[map.r] * mask.rgb. Scale a mark so '
          'that `breadth` of its height is the brush\'s head width; lay '
          'strokes from `start` to `end` along the swing, the next one '
          '`advance` of the way on. Drips: turn +v to the world\'s down.',
      'ramps': {
        for (final r in ramps)
          r.id: {
            'file': 'ramp_${r.id}.png',
            'stops': [
              for (final c in r.stops)
                '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
            ],
          },
      },
      'baked': [for (final t in baked) t.id],
      'heads': {for (final e in brushStrokes.entries) e.key: e.value},
      'marks': [for (final m in paintMarks) m.toJson()],
    }),
  );
  return out;
}

/// What each kind of brush head leaves (a head's stroke id to the marks
/// a game picks from): its strokes first, then its dab, its splatters
/// and its drips.
const brushStrokes = <String, Map<String, List<String>>>{
  'line': {
    'stroke': ['line', 'swoosh', 'wave', 'circle'],
    'dab': ['dot'],
    'splatter': ['specks', 'flick'],
    'drip': ['dripThin'],
  },
  'calligraphy': {
    'stroke': ['calligraphy', 'swoosh', 'circle', 'cross'],
    'dab': ['dot'],
    'splatter': ['blot', 'flick'],
    'drip': ['dripThin'],
  },
  'band': {
    'stroke': ['band', 'bandDry', 'bandTorn', 'cross'],
    'dab': ['dab'],
    'splatter': ['splat', 'specks'],
    'drip': ['dripBand'],
  },
  'slant': {
    'stroke': ['band', 'swoosh', 'bandDry'],
    'dab': ['dab'],
    'splatter': ['splat', 'flick'],
    'drip': ['dripBand'],
  },
  'oval': {
    'stroke': ['band', 'swoosh', 'wave'],
    'dab': ['dab'],
    'splatter': ['splat', 'specks'],
    'drip': ['dripBand'],
  },
  'ribbon': {
    'stroke': ['calligraphy', 'swoosh', 'line'],
    'dab': ['dot'],
    'splatter': ['flick', 'specks'],
    'drip': ['dripThin'],
  },
  'fan': {
    'stroke': ['fan', 'bandDry'],
    'dab': ['fanDab'],
    'splatter': ['specks', 'flick'],
    'drip': ['dripThin'],
  },
  'comb': {
    'stroke': ['comb', 'bandDry'],
    'dab': ['dab'],
    'splatter': ['specks'],
    'drip': ['dripThin'],
  },
  'wash': {
    'stroke': ['impasto', 'band', 'wave'],
    'dab': ['dot', 'dab'],
    'splatter': ['bloom', 'splat', 'blot'],
    'drip': ['dripBand', 'dripSplat'],
  },
  'wide': {
    'stroke': ['wide', 'bandDouble', 'bandTorn', 'impasto'],
    'dab': ['dab'],
    'splatter': ['splat', 'blot'],
    'drip': ['dripBand', 'dripSplat'],
  },
};

// ---- drawing

double _h(int a, int b, [int c = 0]) {
  var x = a * 374761393 + b * 668265263 + c * 2147483647;
  x = (x ^ (x >> 13)) * 1274126177;
  x ^= x >> 16;
  return (x & 0xFFFFFF) / 0x1000000;
}

double _ease(double t) => t * t * (3 - 2 * t);

/// Smooth noise of one number (0 to 1).
double _n1(double x, int seed) {
  final i = x.floor();
  final f = _ease(x - i);
  return _h(i, seed) * (1 - f) + _h(i + 1, seed) * f;
}

/// Smooth noise of two numbers (0 to 1).
double _n2(double x, double y, int seed) {
  final i = x.floor(), j = y.floor();
  final fx = _ease(x - i), fy = _ease(y - j);
  final a = _h(i, j, seed), b = _h(i + 1, j, seed);
  final c = _h(i, j + 1, seed), d = _h(i + 1, j + 1, seed);
  return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
}

class _Canvas {
  _Canvas(this.w, this.h)
    : alpha = Uint8List(w * h),
      shade = Uint8List(w * h),
      across = Uint8List(w * h),
      along = Uint8List(w * h),
      thick = Uint8List(w * h);
  final int w, h;
  final Uint8List alpha, shade, across, along, thick;

  void put(int x, int y, double s, double a, double l, double t) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final i = y * w + x;
    alpha[i] = 255;
    shade[i] = (s.clamp(0.0, 1.0) * 255).round();
    across[i] = (a.clamp(0.0, 1.0) * 255).round();
    along[i] = (l.clamp(0.0, 1.0) * 255).round();
    thick[i] = (t.clamp(0.0, 1.0) * 255).round();
  }

  PaintMark mark(
    String id,
    String label,
    PaintMarkKind kind, {
    required (double, double) start,
    required (double, double) end,
    required double breadth,
    double advance = 0.8,
    bool tiles = false,
    ({
      double cone,
      (int, int) count,
      (double, double) scale,
      (double, double) distance,
      bool directional,
    })?
    spread,
    List<PaintRun> runs = const [],
  }) => PaintMark._(
    id,
    label,
    kind,
    w,
    h,
    alpha: alpha,
    shade: shade,
    across: across,
    along: along,
    thick: thick,
    start: start,
    end: end,
    breadth: breadth,
    advance: advance,
    tiles: tiles,
    spread: spread,
    runs: runs,
  );
}

/// How a brush lays a stroke.
class _Stroke {
  const _Stroke({
    this.bristles = 40,
    this.startRag = 0.05,
    this.endRag = 0.2,
    this.dry = 0.15,
    this.dryFrom = 0.35,
    this.split = 0,
    this.edge = 0.08,
    this.torn = 0,
    this.press = const [(0, 1), (1, 1)],
    this.impasto = false,
    this.gaps = const [],
    this.roundStart = false,
    this.fan = 0,
  });

  /// How many bristles across.
  final int bristles;

  /// How much of the stroke's length its bristles start and stop over,
  /// each at its own place (a ragged beginning, a feathered tail).
  final double startRag, endRag;

  /// How dry: how much of the paint has gone by the stroke's end (its
  /// bristles skipping), from [dryFrom] of the way along.
  final double dry, dryFrom;

  /// Clumps of bristles that lift off (a split-bristle stroke).
  final int split;

  /// How much the stroke's edges wander, and how torn they are.
  final double edge, torn;

  /// The brush pressed harder or lifted: the stroke's width along it.
  final List<(double, double)> press;

  /// Thick paint: deep grooves, a pooled edge, a heap where it lands.
  final bool impasto;

  /// Bristles that are not there at all (a comb's notches): from, to
  /// across (-1 to 1).
  final List<(double, double)> gaps;

  /// A round beginning (the brush set down), not a cut one.
  final bool roundStart;

  /// A fan: the bristles spread in tufts, with gaps between that widen.
  final int fan;
}

double _pressAt(List<(double, double)> p, double s) {
  if (s <= p.first.$1) return p.first.$2;
  for (var i = 0; i + 1 < p.length; i++) {
    if (s <= p[i + 1].$1) {
      final t = (s - p[i].$1) / (p[i + 1].$1 - p[i].$1);
      return p[i].$2 + (p[i + 1].$2 - p[i].$2) * _ease(t);
    }
  }
  return p.last.$2;
}

/// Drags a brush along [path] (picture points), [half] its half width,
/// as [k] says.
void _drag(
  _Canvas c,
  List<(double, double)> path,
  double half,
  _Stroke k,
  int seed,
) {
  // The path's lengths.
  final cum = <double>[0];
  for (var i = 0; i + 1 < path.length; i++) {
    final dx = path[i + 1].$1 - path[i].$1, dy = path[i + 1].$2 - path[i].$2;
    cum.add(cum.last + math.sqrt(dx * dx + dy * dy));
  }
  final total = cum.last;
  var x0 = double.infinity, y0 = double.infinity;
  var x1 = -double.infinity, y1 = -double.infinity;
  for (final (x, y) in path) {
    x0 = math.min(x0, x);
    y0 = math.min(y0, y);
    x1 = math.max(x1, x);
    y1 = math.max(y1, y);
  }
  final pad = half * 1.3 + 2;
  final n = k.bristles;
  // Each bristle: where it starts and stops, how much paint it has.
  final starts = List<double>.generate(
    n,
    // (A brush set down starts all at once, at its heel.)
    (i) =>
        (k.roundStart ? 0.0 : k.startRag) *
        (0.35 * _h(i, seed, 1) + 0.65 * _n1(i / 4.5, seed + 2)),
  );
  final ends = List<double>.generate(n, (i) {
    final e = (i + 0.5) / n * 2 - 1;
    return 1 -
        k.endRag *
            (0.3 * _h(i, seed, 3) +
                0.7 * _n1(i / 5.0, seed + 4) +
                // (The edges give out first.)
                0.25 * e * e);
  });
  final loads = List<double>.generate(
    n,
    (i) => 0.55 * _h(i, seed, 5) + 0.45 * _n1(i / 3.0, seed + 6),
  );
  final lifted = <int>{};
  for (var s = 0; s < k.split; s++) {
    final at = (_h(s, seed, 7) * n).floor(),
        wide = 1 + (_h(s, seed, 8) * 2).floor();
    for (var j = 0; j < wide; j++) {
      lifted.add((at + j) % n);
    }
  }
  for (var py = (y0 - pad).floor(); py <= (y1 + pad).ceil(); py++) {
    for (var px = (x0 - pad).floor(); px <= (x1 + pad).ceil(); px++) {
      final x = px + 0.5, y = py + 0.5;
      // The nearest point of the path.
      var best = double.infinity, s = 0.0, side = 1.0, off = 0.0;
      for (var i = 0; i + 1 < path.length; i++) {
        final (ax, ay) = path[i];
        final (bx, by) = path[i + 1];
        final dx = bx - ax, dy = by - ay;
        final l2 = dx * dx + dy * dy;
        if (l2 < 1e-9) continue;
        final raw = ((x - ax) * dx + (y - ay) * dy) / l2;
        final t = raw.clamp(0.0, 1.0);
        final qx = ax + dx * t - x, qy = ay + dy * t - y;
        final d = qx * qx + qy * qy;
        if (d < best) {
          best = d;
          s = (cum[i] + (cum[i + 1] - cum[i]) * t) / total;
          side = (dx * (y - ay) - dy * (x - ax)) >= 0 ? 1.0 : -1.0;
          // (Past an end of the whole path: how far.)
          off = (i == 0 && raw < 0)
              ? raw * math.sqrt(l2)
              : (i + 2 == path.length && raw > 1)
              ? (raw - 1) * math.sqrt(l2)
              : 0.0;
        }
      }
      final dist = math.sqrt(best);
      if (off > 0) continue;
      final press = _pressAt(k.press, s);
      // (Before the path's start: where the brush was set down, a short
      // ragged heel, each bristle reaching back its own way.)
      final perp = off < 0 ? math.sqrt(math.max(0.0, best - off * off)) : dist;
      if (off < 0) {
        if (!k.roundStart) continue;
        final e = perp / (half * press);
        final bh = ((side * e + 1) / 2 * k.bristles).floor();
        final reach =
            half *
            press *
            (0.3 + 0.25 * _h(bh, seed, 15)) *
            math.sqrt(math.max(0.0, 1 - e * e));
        if (e >= 1 || -off > reach) continue;
      }
      // The stroke's own width here: pressed, its edges wandering.
      final wob =
          1 -
          k.edge * _n1(s * 7 + side * 31, seed + 9) -
          k.torn * _n1(s * total / 2.2 + side * 57, seed + 10);
      final wide = half * press * wob;
      if (wide < 0.5 || perp > wide) continue;
      final tt = side * perp / (half * press);
      final bi = (((tt + 1) / 2) * n).floor().clamp(0, n - 1);
      if (off == 0) {
        if (s < starts[bi] || s > ends[bi]) continue;
        var gone = false;
        for (final (lo, hi) in k.gaps) {
          if (tt > lo && tt < hi) gone = true;
        }
        if (gone) continue;
        if (k.fan > 0) {
          // (Tufts: the gaps between them open as the stroke goes.)
          final tuft = ((tt + 1) / 2 * k.fan);
          final f = (tuft - tuft.floor() - 0.5).abs() * 2;
          if (f >
              1 - (0.18 + 0.5 * s) * (0.6 + 0.8 * _h(tuft.floor(), seed, 11))) {
            continue;
          }
        }
        if (lifted.contains(bi) && s > 0.08 + 0.2 * _h(bi, seed, 12)) continue;
        // Running dry: long thin skips, more of them toward the end and
        // on the bristles with the least paint.
        final dr =
            k.dry * _ease(((s - k.dryFrom) / (1 - k.dryFrom)).clamp(0.0, 1.0));
        final skip = _n2(bi * 0.9, s * total / 26, seed + 13);
        if (skip < dr * (0.55 + 0.9 * (1 - loads[bi]))) continue;
      }
      // Its light and dark: a groove between bristles, pooled paint at
      // the edges, a heap where thick paint lands.
      final hb = _h(bi, seed, 14);
      var shade = hb < 0.22
          ? 0.78
          : hb < 0.5
          ? 0.9
          : 1.0;
      if (k.impasto) {
        shade = hb < 0.3
            ? 0.66
            : hb < 0.55
            ? 0.84
            : 1.0;
        if (s < 0.08) shade = math.min(shade, 0.8 + 0.2 * (s / 0.08));
      }
      if (perp > wide - 1.6) shade = math.min(shade, 0.82);
      final thick =
          (1 - 0.65 * s) * (0.55 + 0.45 * loads[bi]) * (k.impasto ? 1 : 0.7);
      c.put(px, py, shade, (tt + 1) / 2, s, thick);
    }
  }
}

/// A blot: paint thrown at one place, [r] its radius, its edge lobed
/// ([lobes]) with [spikes] thrown out of it, and [drops] flung beyond it
/// (out to [reach] radii). [fan]: thrown one way (+x), in a cone that
/// wide (radians), not all round.
void _blot(
  _Canvas c,
  double cx,
  double cy,
  double r,
  int seed, {
  double lobes = 0.16,
  int spikes = 6,
  int drops = 14,
  double reach = 2.6,
  double? fan,
  bool bloom = false,
  double tails = 0.5,
}) {
  final spikeAt = [
    for (var i = 0; i < spikes; i++)
      (
        fan == null
            ? _h(i, seed, 20) * 2 * math.pi
            : (_h(i, seed, 20) - 0.5) * fan,
        0.25 + 0.75 * _h(i, seed, 21),
        0.05 + 0.08 * _h(i, seed, 22),
      ),
  ];
  double edge(double a) {
    var e =
        r *
        (1 +
            lobes * (_n1(a / (2 * math.pi) * 5 + 40, seed + 23) * 2 - 1) +
            lobes *
                0.6 *
                (_n1(a / (2 * math.pi) * 13 + 80, seed + 24) * 2 - 1));
    for (final (at, len, wide) in spikeAt) {
      var d = (a - at) % (2 * math.pi);
      if (d > math.pi) d -= 2 * math.pi;
      final f = 1 - d.abs() / wide;
      if (f > 0) e += r * len * 0.9 * f * f;
    }
    return e;
  }

  final most = r * (reach + 0.6);
  // The drops: round near the blot, long and thin far out, some with a
  // tail back toward it.
  final list = [
    for (var i = 0; i < drops; i++)
      () {
        final a = fan == null
            ? _h(i, seed, 25) * 2 * math.pi
            : (_h(i, seed, 25) - 0.5) * fan;
        final far = _h(i, seed, 26);
        final d = r * (1.15 + (reach - 1.15) * far * far);
        final size = r * (0.26 - 0.16 * far) * (0.5 + _h(i, seed, 27));
        return (
          a,
          d,
          math.max(1.6, size),
          1 + 1.6 * far * _h(i, seed, 28),
          _h(i, seed, 29) < tails,
          _h(i, seed, 30),
        );
      }(),
  ];
  for (var py = (cy - most).floor(); py <= (cy + most).ceil(); py++) {
    for (var px = (cx - most).floor(); px <= (cx + most).ceil(); px++) {
      final x = px + 0.5 - cx, y = py + 0.5 - cy;
      final d = math.sqrt(x * x + y * y);
      final a = math.atan2(y, x);
      final e = edge(a < 0 ? a + 2 * math.pi : a);
      if (d < e) {
        var shade = d > e - 1.8 ? 0.8 : 1.0;
        if (bloom) {
          // (A watercolour bloom: pools of pigment, darker rings.)
          final n = _n2(px / (r * 0.5), py / (r * 0.5), seed + 31);
          final ring = d / e;
          shade = ring > 0.9
              ? 0.72
              : n < 0.35
              ? 0.8
              : n > 0.7
              ? 1.0
              : 0.9;
        }
        c.put(
          px,
          py,
          shade,
          // (Marbled: several paints thrown together swirl.)
          _n2(px / (r * 0.9) + 7, py / (r * 0.9) + 3, seed + 32) * 1.5 - 0.25,
          (d / most).clamp(0.0, 1.0),
          1 - d / e * 0.5,
        );
        continue;
      }
      for (final (da, dd, size, long, tail, hue) in list) {
        final ux = math.cos(da), uy = math.sin(da);
        // (Along the throw, and across it.)
        final al = x * ux + y * uy - dd, ac = -x * uy + y * ux;
        final inside =
            (al / (size * long)) * (al / (size * long)) +
                (ac / size) * (ac / size) <
            1;
        // (A tail: thinning back toward the blot.)
        final back = -al / (size * long * 3.2);
        final inTail =
            tail && back > 0 && back < 1 && ac.abs() < size * 0.75 * (1 - back);
        if (inside || inTail) {
          c.put(
            px,
            py,
            inside ? 1.0 : 0.88,
            hue,
            (d / most).clamp(0.0, 1.0),
            0.5,
          );
          break;
        }
      }
    }
  }
}

/// Paint running down from (x, top): a run [wide] across, [len] long,
/// its end a bead.
PaintRun _run(
  _Canvas c,
  double x,
  double top,
  double len,
  double wide,
  int seed,
) {
  final bead = wide * 0.72;
  for (var py = top.floor(); py <= (top + len + bead).ceil(); py++) {
    final t = ((py - top) / len).clamp(0.0, 1.0);
    // (It wanders a hair, and thins a little on the way down.)
    final mx = x + (_n1(py / 14, seed) - 0.5) * wide * 0.5;
    final half = wide / 2 * (1 - 0.3 * t) * (0.9 + 0.2 * _n1(py / 5, seed + 1));
    for (var px = (mx - bead - 1).floor(); px <= (mx + bead + 1).ceil(); px++) {
      final dx = px + 0.5 - mx;
      final by = py + 0.5 - (top + len);
      final inBead = dx * dx + by * by < bead * bead;
      if (!(py + 0.5 <= top + len && dx.abs() < half) && !inBead) continue;
      // (A light down its middle left: wet paint.)
      final shade = inBead && dx < -bead * 0.2 && by < 0
          ? 1.0
          : dx.abs() > half - 1.1 && !inBead
          ? 0.82
          : 0.94;
      c.put(px, py, shade, _h(seed, 3), t, 0.6 + 0.4 * t);
    }
  }
  return (
    u: x / c.w,
    v0: top / c.h,
    v1: (top + len + bead) / c.h,
    width: wide / c.w,
  );
}

List<(double, double)> _line(double x0, double y0, double x1, double y1) => [
  (x0, y0),
  (x1, y1),
];

/// A curve through [pts] in short pieces.
List<(double, double)> _smooth(List<(double, double)> pts, [int per = 10]) {
  final out = <(double, double)>[];
  (double, double) at(int i) => pts[i.clamp(0, pts.length - 1)];
  for (var i = 0; i + 1 < pts.length; i++) {
    final p0 = at(i - 1), p1 = at(i), p2 = at(i + 1), p3 = at(i + 2);
    for (var j = 0; j < per; j++) {
      final t = j / per, t2 = t * t, t3 = t2 * t;
      double f(double a, double b, double c, double d) =>
          0.5 *
          (2 * b +
              (-a + c) * t +
              (2 * a - 5 * b + 4 * c - d) * t2 +
              (-a + 3 * b - 3 * c + d) * t3);
      out.add((f(p0.$1, p1.$1, p2.$1, p3.$1), f(p0.$2, p1.$2, p2.$2, p3.$2)));
    }
  }
  out.add(pts.last);
  return out;
}

List<PaintMark>? _marks;

/// Every mark, strokes first.
List<PaintMark> get paintMarks => _marks ??= List.unmodifiable(_buildMarks());

/// The mark [id] (null: none such).
PaintMark? paintMark(String id) {
  for (final m in paintMarks) {
    if (m.id == id) return m;
  }
  return null;
}

List<PaintMark> _buildMarks() {
  final out = <PaintMark>[];
  // A straight stroke on a [w] x [h] picture, [half] its half width.
  PaintMark straight(
    String id,
    String label,
    int w,
    int h,
    double half,
    _Stroke k,
    int seed, {
    double advance = 0.8,
    bool tiles = false,
    PaintMarkKind kind = PaintMarkKind.stroke,
  }) {
    final c = _Canvas(w, h);
    final x0 = half * 0.6 + 6, x1 = w - 8.0;
    _drag(c, _line(x0, h / 2, x1, h / 2), half, k, seed);
    return c.mark(
      id,
      label,
      kind,
      start: (x0 / w, 0.5),
      end: (x1 / w, 0.5),
      breadth: half * 2 / h,
      advance: advance,
      tiles: tiles,
    );
  }

  out
    ..add(
      straight(
        'line',
        'Thin line',
        256,
        32,
        6,
        const _Stroke(
          bristles: 8,
          endRag: 0.16,
          dry: 0.12,
          press: [(0, 0.7), (0.12, 1), (0.8, 0.9), (1, 0.45)],
          roundStart: true,
        ),
        11,
        tiles: true,
      ),
    )
    ..add(
      straight(
        'band',
        'Flat band',
        256,
        96,
        36,
        const _Stroke(bristles: 44, endRag: 0.22, dry: 0.2),
        12,
        tiles: true,
      ),
    )
    ..add(
      straight(
        'bandDry',
        'Dry-brush band',
        256,
        96,
        36,
        const _Stroke(
          bristles: 48,
          startRag: 0.1,
          endRag: 0.5,
          dry: 0.72,
          dryFrom: 0.1,
          split: 5,
          edge: 0.14,
        ),
        13,
        advance: 0.6,
      ),
    )
    ..add(
      straight(
        'bandTorn',
        'Torn-edge band',
        256,
        96,
        34,
        const _Stroke(
          bristles: 30,
          startRag: 0.12,
          endRag: 0.14,
          dry: 0.1,
          edge: 0.1,
          torn: 0.3,
        ),
        14,
        tiles: true,
      ),
    )
    ..add(
      straight(
        'wide',
        'Wide block stroke',
        256,
        128,
        54,
        const _Stroke(bristles: 64, endRag: 0.3, dry: 0.32, split: 3),
        15,
        tiles: true,
      ),
    )
    ..add(
      straight(
        'impasto',
        'Thick smear',
        256,
        112,
        42,
        const _Stroke(
          bristles: 26,
          startRag: 0.02,
          endRag: 0.42,
          dry: 0.3,
          dryFrom: 0.55,
          edge: 0.16,
          press: [(0, 0.8), (0.1, 1.08), (0.6, 1), (1, 0.82)],
          impasto: true,
          roundStart: true,
        ),
        16,
        advance: 0.7,
      ),
    )
    ..add(
      straight(
        'fan',
        'Fan stroke',
        256,
        112,
        48,
        const _Stroke(
          bristles: 56,
          startRag: 0.08,
          endRag: 0.55,
          dry: 0.5,
          dryFrom: 0.15,
          press: [(0, 0.7), (0.4, 1), (1, 1.1)],
          fan: 9,
        ),
        17,
        advance: 0.55,
      ),
    )
    ..add(
      straight(
        'comb',
        'Comb lines',
        256,
        96,
        36,
        const _Stroke(
          bristles: 36,
          endRag: 0.3,
          dry: 0.3,
          gaps: [(-0.42, -0.24), (0.24, 0.42)],
        ),
        18,
        tiles: true,
      ),
    )
    ..add(
      straight(
        'calligraphy',
        'Calligraphy stroke',
        256,
        80,
        30,
        const _Stroke(
          bristles: 30,
          startRag: 0.02,
          endRag: 0.3,
          dry: 0.34,
          dryFrom: 0.5,
          press: [(0, 0.55), (0.14, 1.05), (0.5, 0.8), (0.8, 0.5), (1, 0.12)],
          roundStart: true,
        ),
        19,
        advance: 0.7,
      ),
    );

  // Two bands at once (a brush loaded on both corners).
  () {
    final c = _Canvas(256, 112);
    const k = _Stroke(bristles: 22, endRag: 0.28, dry: 0.26, torn: 0.16);
    _drag(c, _line(18, 32, 246, 30), 19, k, 21);
    _drag(c, _line(24, 80, 250, 82), 19, k, 22);
    out.add(
      c.mark(
        'bandDouble',
        'Double band',
        PaintMarkKind.stroke,
        start: (20 / 256, 0.5),
        end: (248 / 256, 0.5),
        breadth: 86 / 112,
        tiles: true,
      ),
    );
  }();

  // A swoosh: one curved sweep, pressed then lifted.
  () {
    final c = _Canvas(256, 144);
    final path = _smooth([(22, 116), (86, 62), (160, 40), (236, 54)]);
    _drag(
      c,
      path,
      30,
      const _Stroke(
        bristles: 34,
        startRag: 0.04,
        endRag: 0.4,
        dry: 0.42,
        dryFrom: 0.4,
        split: 2,
        press: [(0, 0.6), (0.2, 1), (0.7, 0.8), (1, 0.4)],
        roundStart: true,
      ),
      23,
    );
    out.add(
      c.mark(
        'swoosh',
        'Swoosh',
        PaintMarkKind.stroke,
        start: (22 / 256, 116 / 144),
        end: (236 / 256, 54 / 144),
        breadth: 60 / 144,
        advance: 0.75,
      ),
    );
  }();

  // A wave.
  () {
    final c = _Canvas(256, 112);
    final path = _smooth([
      (14, 62),
      (48, 34),
      (88, 76),
      (130, 38),
      (172, 78),
      (212, 40),
      (244, 60),
    ]);
    _drag(
      c,
      path,
      15,
      const _Stroke(bristles: 16, endRag: 0.18, dry: 0.3, dryFrom: 0.5),
      24,
    );
    out.add(
      c.mark(
        'wave',
        'Wave',
        PaintMarkKind.stroke,
        start: (14 / 256, 62 / 112),
        end: (244 / 256, 60 / 112),
        breadth: 30 / 112,
        tiles: true,
        advance: 0.92,
      ),
    );
  }();

  // A cross: two cuts.
  () {
    final c = _Canvas(128, 128);
    const k = _Stroke(
      bristles: 18,
      startRag: 0.06,
      endRag: 0.3,
      dry: 0.4,
      dryFrom: 0.4,
      press: [(0, 0.8), (0.3, 1), (1, 0.6)],
    );
    _drag(c, _line(22, 20, 108, 110), 13, k, 25);
    _drag(c, _line(108, 18, 20, 106), 13, k, 26);
    out.add(
      c.mark(
        'cross',
        'Cross',
        PaintMarkKind.stroke,
        start: (0.5, 0.5),
        end: (0.5, 0.5),
        breadth: 26 / 128,
        advance: 1,
      ),
    );
  }();

  // A circle: once round, its end over its beginning.
  () {
    final c = _Canvas(128, 128);
    final path = [
      for (var i = 0; i <= 40; i++)
        () {
          final a = -1.9 + i / 40 * 6.6;
          final r = 40 + 3 * math.sin(a * 2);
          return (64 + r * math.cos(a), 64 + r * math.sin(a));
        }(),
    ];
    _drag(
      c,
      path,
      12,
      const _Stroke(
        bristles: 14,
        endRag: 0.2,
        dry: 0.45,
        dryFrom: 0.5,
        press: [(0, 0.85), (0.3, 1), (1, 0.55)],
        roundStart: true,
      ),
      27,
    );
    out.add(
      c.mark(
        'circle',
        'Circle',
        PaintMarkKind.stroke,
        start: (0.5, 0.5),
        end: (0.5, 0.5),
        breadth: 24 / 128,
        advance: 1,
      ),
    );
  }();

  // Dabs: one touch of the brush.
  out
    ..add(
      straight(
        'dab',
        'Dab',
        96,
        96,
        30,
        const _Stroke(
          bristles: 26,
          startRag: 0.3,
          endRag: 0.4,
          dry: 0.25,
          dryFrom: 0.2,
          torn: 0.2,
        ),
        28,
        kind: PaintMarkKind.dab,
        advance: 1,
      ),
    )
    ..add(
      straight(
        'fanDab',
        'Fan dab',
        96,
        112,
        46,
        const _Stroke(
          bristles: 40,
          startRag: 0.2,
          endRag: 0.6,
          dry: 0.4,
          dryFrom: 0.1,
          fan: 8,
        ),
        29,
        kind: PaintMarkKind.dab,
        advance: 1,
      ),
    );
  () {
    final c = _Canvas(64, 64);
    _blot(c, 32, 32, 19, 30, lobes: 0.07, spikes: 0, drops: 0);
    out.add(
      c.mark(
        'dot',
        'Dot',
        PaintMarkKind.dab,
        start: (0.5, 0.5),
        end: (0.5, 0.5),
        breadth: 38 / 64,
        advance: 1,
      ),
    );
  }();

  // Splatters.
  PaintMark splat(
    String id,
    String label,
    int size,
    double r,
    int seed, {
    double lobes = 0.16,
    int spikes = 6,
    int drops = 14,
    double reach = 2.6,
    double? fan,
    bool bloom = false,
    double cx = 0.5,
    double cone = 360,
    (int, int) count = (1, 3),
    (double, double) scale = (0.8, 2.2),
    (double, double) distance = (0, 1.5),
  }) {
    final c = _Canvas(size, size);
    _blot(
      c,
      size * cx,
      size / 2,
      r,
      seed,
      lobes: lobes,
      spikes: spikes,
      drops: drops,
      reach: reach,
      fan: fan,
      bloom: bloom,
    );
    return c.mark(
      id,
      label,
      PaintMarkKind.splatter,
      start: (cx, 0.5),
      end: (cx, 0.5),
      breadth: r * 2 / size,
      advance: 1,
      spread: (
        cone: cone,
        count: count,
        scale: scale,
        distance: distance,
        directional: fan != null,
      ),
    );
  }

  out
    ..add(splat('splat', 'Splat', 160, 30, 31))
    ..add(
      splat(
        'blot',
        'Spiky blot',
        160,
        34,
        32,
        lobes: 0.1,
        spikes: 14,
        drops: 8,
        reach: 2.2,
      ),
    )
    ..add(
      splat(
        'bloom',
        'Watercolour bloom',
        160,
        44,
        33,
        lobes: 0.3,
        spikes: 4,
        drops: 9,
        reach: 1.7,
        bloom: true,
        scale: (1.2, 3),
      ),
    )
    ..add(
      splat(
        'flick',
        'Flick',
        192,
        20,
        34,
        spikes: 5,
        drops: 34,
        reach: 7.5,
        fan: 0.9,
        cx: 0.14,
        cone: 50,
        count: (1, 2),
        distance: (0.5, 2),
      ),
    )
    ..add(
      splat(
        'specks',
        'Specks',
        128,
        8,
        35,
        spikes: 0,
        drops: 44,
        reach: 7,
        cone: 120,
        count: (2, 5),
        scale: (0.5, 1.5),
        distance: (0.5, 4),
      ),
    );

  // Drips: paint that runs down a wall.
  () {
    final c = _Canvas(48, 192);
    _blot(c, 24, 16, 9, 40, lobes: 0.1, spikes: 0, drops: 0);
    final r = _run(c, 24, 16, 120, 7, 41);
    out.add(
      c.mark(
        'dripThin',
        'Thin drip',
        PaintMarkKind.drip,
        start: (0.5, 16 / 192),
        end: (0.5, r.v1),
        breadth: 18 / 192,
        advance: 1,
        runs: [r],
      ),
    );
  }();
  () {
    final c = _Canvas(192, 192);
    _drag(
      c,
      _line(12, 26, 182, 26),
      18,
      const _Stroke(bristles: 20, endRag: 0.12, dry: 0.08, torn: 0.14),
      42,
    );
    final runs = [
      for (final (i, (x, len, wide)) in const [
        (30.0, 70.0, 7.0),
        (62.0, 128.0, 9.0),
        (96.0, 44.0, 6.0),
        (128.0, 96.0, 8.0),
        (162.0, 58.0, 6.0),
      ].indexed)
        _run(c, x, 30, len, wide, 43 + i),
    ];
    out.add(
      c.mark(
        'dripBand',
        'Dripping band',
        PaintMarkKind.drip,
        start: (0.5, 26 / 192),
        end: (0.5, 172 / 192),
        breadth: 36 / 192,
        tiles: true,
        advance: 0.9,
        runs: runs,
      ),
    );
  }();
  () {
    final c = _Canvas(160, 224);
    _blot(c, 80, 56, 30, 50, spikes: 5, drops: 10, reach: 1.8);
    final runs = [
      for (final (i, (x, len, wide)) in const [
        (64.0, 96.0, 8.0),
        (84.0, 138.0, 10.0),
        (100.0, 62.0, 7.0),
      ].indexed)
        _run(c, x, 66, len, wide, 51 + i),
    ];
    out.add(
      c.mark(
        'dripSplat',
        'Splat with drips',
        PaintMarkKind.drip,
        start: (0.5, 56 / 224),
        end: (0.5, 212 / 224),
        breadth: 60 / 224,
        advance: 1,
        spread: (
          cone: 360,
          count: (1, 2),
          scale: (1.0, 2.4),
          distance: (0.0, 1.0),
          directional: false,
        ),
        runs: runs,
      ),
    );
  }();
  return out;
}
