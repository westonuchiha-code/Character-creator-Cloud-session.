/// Outdoor terrain ([RoomTerrain]): the ground of an outdoor area as a
/// sculpted height field (a grid of heights about a metre apart over the
/// whole area) painted with grounds that blend into each other, in place
/// of the flat patches and steps of ground.dart.
///
/// * Heights: [RoomTerrain.heights], metres, kept to whole centimetres.
///   Between the points the ground is the two triangles of each square
///   (split corner (i, j) to (i + 1, j + 1)), exactly as it is drawn, so
///   what stands or walks on it is on the drawn ground.
/// * Paint: the area's own ground ([RoomDesign.floor]) everywhere, and up
///   to [RoomTerrain.maxGrounds] more ([RoomTerrain.grounds]), each with
///   a weight 0..255 at every point; the base ground has what is left
///   (255 minus the rest). The builder (terrain_build.dart) blends them.
/// * Brushes ([TerrainTool]): raise, lower, smooth and flatten the ground
///   and paint a ground, round a point with a soft edge; [eroded]
///   weathers the whole of it (the landscape package's erosion).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:landscape/landscape.dart' show HeightField, erode;

import 'design.dart';
import 'packed.dart';
import 'read.dart';

/// What a brush does to the terrain.
enum TerrainTool {
  raise('Raise'),
  lower('Lower'),
  smooth('Smooth'),
  flatten('Flatten'),
  paint('Paint');

  const TerrainTool(this.label);
  final String label;
}

/// A terrain: [nx] × [nz] points over the area (the first at its back
/// left corner, the last at its front right), their [heights] (row by
/// row, back to front) and the painted [grounds]' weights ([paint]: one
/// [nx] × [nz] layer per ground, in [grounds]' order). Not changed once
/// made: every brush gives a new one.
class RoomTerrain {
  RoomTerrain({
    required this.nx,
    required this.nz,
    required this.heights,
    this.grounds = const [],
    Uint8List? paint,
  }) : paint = paint ?? Uint8List(grounds.length * nx * nz) {
    assert(heights.length == nx * nz);
    assert(this.paint.length == grounds.length * nx * nz);
  }

  /// A flat terrain over [d] at height 0, nothing painted.
  factory RoomTerrain.flat(RoomDesign d) {
    final (nx, nz) = pointsFor(d.width, d.depth);
    return RoomTerrain(nx: nx, nz: nz, heights: Float32List(nx * nz));
  }

  final int nx, nz;
  final Float32List heights;
  final List<String> grounds;
  final Uint8List paint;

  /// About how far apart the points are (metres).
  static const spacing = 1.0;

  /// The lowest and highest the ground goes in an area up to 100 m a side
  /// (metres), and the most grounds painted over the base.
  static const minHeight = -10.0, maxHeight = 30.0, maxGrounds = 6;

  /// The lowest and highest it goes in a bigger area: a real mountain.
  static const minHeightBig = -50.0, maxHeightBig = 250.0;

  /// Whether it is a bigger area's than 100 m a side.
  static bool isBig(int nx, int nz) {
    const most = RoomDesign.areaSize * RoomDesign.cell / spacing + 1;
    return nx > most || nz > most;
  }

  /// The lowest and highest this one's ground goes (metres).
  double get lowest => isBig(nx, nz) ? minHeightBig : minHeight;
  double get highest => isBig(nx, nz) ? maxHeightBig : maxHeight;

  /// Brush sizes (radius, metres) and strengths (1..10).
  static const minBrush = 1.0, maxBrush = 16.0;
  static const minStrength = 1, maxStrength = 10;

  /// How far one dab of strength 10 raises or lowers the middle (m).
  static const fullLift = 1.0;

  /// The points across and deep for an area [width] × [depth] cells.
  static (int, int) pointsFor(int width, int depth) => (
    (width * RoomDesign.cell / spacing).ceil() + 1,
    (depth * RoomDesign.cell / spacing).ceil() + 1,
  );

  double at(int i, int j) =>
      heights[j.clamp(0, nz - 1) * nx + i.clamp(0, nx - 1)];

  /// Ground [g]'s weight at point ([i], [j]) (0..255; -1: the base
  /// ground, what the others leave).
  int weight(int g, int i, int j) {
    final p = j.clamp(0, nz - 1) * nx + i.clamp(0, nx - 1);
    if (g >= 0) return paint[g * nx * nz + p];
    var rest = 255;
    for (var k = 0; k < grounds.length; k++) {
      rest -= paint[k * nx * nz + p];
    }
    return math.max(0, rest);
  }

  /// The height at ([fx], [fz]), in points (fractions inside a square),
  /// on the square's two triangles as drawn.
  double heightAtPoint(double fx, double fz) {
    final x = fx.clamp(0.0, nx - 1.0), z = fz.clamp(0.0, nz - 1.0);
    final i = math.min(x.floor(), nx - 2), j = math.min(z.floor(), nz - 2);
    if (nx < 2 || nz < 2) return heights.isEmpty ? 0 : heights[0];
    final tx = x - i, tz = z - j;
    final h00 = heights[j * nx + i], h10 = heights[j * nx + i + 1];
    final h01 = heights[(j + 1) * nx + i], h11 = heights[(j + 1) * nx + i + 1];
    return tx >= tz
        ? h00 + (h10 - h00) * tx + (h11 - h10) * tz
        : h00 + (h01 - h00) * tz + (h11 - h01) * tx;
  }

  /// The lowest and highest point.
  (double, double) get span {
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final h in heights) {
      lo = math.min(lo, h);
      hi = math.max(hi, h);
    }
    return lo.isFinite ? (lo, hi) : (0, 0);
  }

  /// Whether it is flat at 0 with nothing painted.
  bool get blank => heights.every((h) => h == 0) && paint.every((w) => w == 0);

  // ------------------------------------------------------------ brushes

  /// [tool] once round ([cx], [cz]) (points, fractions too), [radius]
  /// points out with a soft edge, at [strength] 1..10. Flatten levels
  /// toward [level] (metres; null: the height under the middle); Paint
  /// paints [ground] ([base]: the area's own ground, which takes the
  /// others away). Null: nothing changed (or, painting, no room for a
  /// new ground: [maxGrounds]).
  RoomTerrain? brush(
    TerrainTool tool,
    double cx,
    double cz,
    double radius,
    int strength, {
    double? level,
    String? ground,
    String? base,
  }) {
    final k = strength.clamp(minStrength, maxStrength) / maxStrength;
    final r = math.max(0.5, radius);
    final i0 = math.max(0, (cx - r).floor()),
        i1 = math.min(nx - 1, (cx + r).ceil());
    final j0 = math.max(0, (cz - r).floor()),
        j1 = math.min(nz - 1, (cz + r).ceil());
    if (i0 > i1 || j0 > j1) return null;
    double fall(int i, int j) {
      final d = math.sqrt((i - cx) * (i - cx) + (j - cz) * (j - cz)) / r;
      if (d >= 1) return 0;
      final t = 1 - d * d;
      return t * t;
    }

    if (tool == TerrainTool.paint) {
      return _paint(ground ?? '', base ?? '', i0, i1, j0, j1, fall, k);
    }
    final out = Float32List.fromList(heights);
    final flat = level ?? heightAtPoint(cx, cz);
    var changed = false;
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        final f = fall(i, j);
        if (f <= 0) continue;
        final h = heights[j * nx + i];
        final next = switch (tool) {
          TerrainTool.raise => h + fullLift * k * f,
          TerrainTool.lower => h - fullLift * k * f,
          TerrainTool.smooth =>
            h + (_around(i, j) - h) * math.min(1, k * f * 1.5),
          TerrainTool.flatten => h + (flat - h) * math.min(1, k * f * 1.5),
          TerrainTool.paint => h,
        };
        final v = _cm(next);
        if (v != h) {
          out[j * nx + i] = v;
          changed = true;
        }
      }
    }
    return changed ? _with(heights: out) : null;
  }

  /// The mean of the points round ([i], [j]) (itself too).
  double _around(int i, int j) {
    var s = 0.0, n = 0;
    for (var b = j - 1; b <= j + 1; b++) {
      for (var a = i - 1; a <= i + 1; a++) {
        if (a < 0 || b < 0 || a >= nx || b >= nz) continue;
        s += heights[b * nx + a];
        n++;
      }
    }
    return s / n;
  }

  RoomTerrain? _paint(
    String ground,
    String base,
    int i0,
    int i1,
    int j0,
    int j1,
    double Function(int, int) fall,
    double k,
  ) {
    var gs = grounds;
    var g = gs.indexOf(ground);
    final isBase = ground == base;
    var layers = paint;
    if (!isBase && g < 0) {
      // (A new ground: a layer of its own, if there is room. A layer
      // painted out everywhere makes room first.)
      final kept = [
        for (var l = 0; l < gs.length; l++)
          if (_layerUsed(l)) l,
      ];
      if (kept.length >= maxGrounds) return null;
      final n = nx * nz;
      layers = Uint8List((kept.length + 1) * n);
      for (final (to, from) in kept.indexed) {
        layers.setRange(to * n, to * n + n, paint, from * n);
      }
      gs = [for (final l in kept) gs[l], ground];
      g = gs.length - 1;
    } else {
      layers = Uint8List.fromList(paint);
    }
    final n = nx * nz;
    var changed = !identical(gs, grounds);
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        final f = fall(i, j);
        if (f <= 0) continue;
        final p = j * nx + i;
        // (Toward all of [ground]: the others scaled down to make room.)
        final a = math.min(1.0, k * f * 1.5);
        for (var l = 0; l < gs.length; l++) {
          final w = layers[l * n + p];
          final target = l == g ? 255 : 0;
          final next = (w + (target - w) * a).round();
          if (next != w) {
            layers[l * n + p] = next;
            changed = true;
          }
        }
        // (Never more than 255 together.)
        var sum = 0;
        for (var l = 0; l < gs.length; l++) {
          sum += layers[l * n + p];
        }
        if (sum > 255) {
          for (var l = 0; l < gs.length; l++) {
            if (l == g) continue;
            final over = sum - 255;
            final w = layers[l * n + p];
            final cut = math.min(w, over);
            layers[l * n + p] = w - cut;
            sum -= cut;
          }
          if (sum > 255 && g >= 0) layers[g * n + p] -= sum - 255;
        }
      }
    }
    return changed ? _with(grounds: gs, paint: layers) : null;
  }

  bool _layerUsed(int l) {
    final n = nx * nz;
    for (var p = l * n; p < l * n + n; p++) {
      if (paint[p] != 0) return true;
    }
    return false;
  }

  /// Weathered: rain run over it ([drops] raindrops, one for every
  /// two points), carving gullies down the slopes and laying silt in the
  /// hollows (the landscape package's erosion on a square copy).
  RoomTerrain eroded({int seed = 1, int? drops}) {
    final n = math.max(nx, nz);
    final f = HeightField(n, (n - 1) * spacing, Float32List(n * n));
    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        f.h[j * n + i] = at(i, j);
      }
    }
    erode(f, drops ?? nx * nz ~/ 2, seed);
    // (What the rain moved, spread over its neighbours twice: at a metre
    // a point the drops' single-point pits and piles would stand up as
    // spikes; spread, they read as gullies and fans of silt.)
    var change = Float64List(nx * nz);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        change[j * nx + i] = f.h[j * n + i] - heights[j * nx + i];
      }
    }
    for (var pass = 0; pass < 2; pass++) {
      final next = Float64List(nx * nz);
      for (var j = 0; j < nz; j++) {
        for (var i = 0; i < nx; i++) {
          var s = 0.0, k = 0;
          for (var b = math.max(0, j - 1); b <= math.min(nz - 1, j + 1); b++) {
            for (
              var a = math.max(0, i - 1);
              a <= math.min(nx - 1, i + 1);
              a++
            ) {
              s += change[b * nx + a];
              k++;
            }
          }
          next[j * nx + i] = s / k;
        }
      }
      change = next;
    }
    final out = Float32List(nx * nz);
    for (var p = 0; p < out.length; p++) {
      out[p] = _cm(heights[p] + change[p]);
    }
    return _with(heights: out);
  }

  /// Fitted to an area [width] × [depth] cells (a resized area: the
  /// ground stays where it was, the middle on the middle; new ground at
  /// the edges carries on from the old edge). [layerUsed] grounds that
  /// are painted nowhere are dropped.
  RoomTerrain fittedTo(int width, int depth) {
    final (mx, mz) = pointsFor(width, depth);
    final pruned = grounds.indexed.every((e) => _layerUsed(e.$1))
        ? this
        : _with(
            grounds: [
              for (final (l, g) in grounds.indexed)
                if (_layerUsed(l)) g,
            ],
            paint: () {
              final n = nx * nz;
              final kept = [
                for (var l = 0; l < grounds.length; l++)
                  if (_layerUsed(l)) l,
              ];
              final out = Uint8List(kept.length * n);
              for (final (to, from) in kept.indexed) {
                out.setRange(to * n, to * n + n, paint, from * n);
              }
              return out;
            }(),
          );
    if (mx == nx && mz == nz) return pruned;
    final ox = (nx - mx) / 2, oz = (nz - mz) / 2;
    // (Made small again: a mountain cut down to what an area holds.)
    final big = isBig(mx, mz);
    final lo = big ? minHeightBig : minHeight;
    final hi = big ? maxHeightBig : maxHeight;
    final h = Float32List(mx * mz);
    final g = pruned.grounds.length;
    final p = Uint8List(g * mx * mz);
    for (var j = 0; j < mz; j++) {
      for (var i = 0; i < mx; i++) {
        final si = (i + ox).round(), sj = (j + oz).round();
        h[j * mx + i] = pruned.at(si, sj).clamp(lo, hi);
        for (var l = 0; l < g; l++) {
          p[l * mx * mz + j * mx + i] = pruned.weight(l, si, sj);
        }
      }
    }
    final out = RoomTerrain(
      nx: mx,
      nz: mz,
      heights: h,
      grounds: pruned.grounds,
      paint: p,
    );
    // (A ground painted only where the area was cut off is gone with it,
    // now, not the next time the room is made whole.)
    return g == 0 ? out : out.fittedTo(width, depth);
  }

  RoomTerrain _with({
    Float32List? heights,
    List<String>? grounds,
    Uint8List? paint,
  }) => RoomTerrain(
    nx: nx,
    nz: nz,
    heights: heights ?? this.heights,
    grounds: grounds ?? this.grounds,
    paint: paint ?? this.paint,
  );

  double _cm(double h) => _cmIn(h, lowest, highest);

  static double _cmIn(double h, double lo, double hi) =>
      ((h.clamp(lo, hi) * 100).round() / 100).toDouble();

  // ------------------------------------------------------------ the file

  /// As JSON: `grid` [nx, nz]; `heights`: base64 of little-endian int16
  /// centimetres, row by row from the back left; `grounds`: the painted
  /// grounds' finish ids; `paint`: base64 of one byte (0..255) a point a
  /// ground, a whole grid for each ground in turn (the area's own ground
  /// has what is left of 255). An area's past 100 m a side is packed
  /// (`packed: zlib`): the same numbers, `heights` by packed.dart's
  /// packHeights and `paint` by its packBytes.
  /// (A big one's is worked out once: it is saved after every edit.)
  Map<String, Object?> toJson() =>
      isBig(nx, nz) ? _json[this] ??= _toJson() : _toJson();
  static final _json = Expando<Map<String, Object?>>('terrain json');

  Map<String, Object?> _toJson() {
    final cm = Int16List(nx * nz);
    for (var p = 0; p < cm.length; p++) {
      cm[p] = (heights[p] * 100).round();
    }
    if (isBig(nx, nz)) {
      return {
        'grid': [nx, nz],
        'spacing': spacing,
        'packed': 'zlib',
        'heights': packHeights(cm, nx),
        if (grounds.isNotEmpty) ...{
          'grounds': grounds,
          'paint': packBytes(paint),
        },
      };
    }
    final bytes = ByteData(cm.length * 2);
    for (var p = 0; p < cm.length; p++) {
      bytes.setInt16(p * 2, cm[p], Endian.little);
    }
    return {
      'grid': [nx, nz],
      'spacing': spacing,
      'heights': base64Encode(bytes.buffer.asUint8List()),
      if (grounds.isNotEmpty) ...{
        'grounds': grounds,
        'paint': base64Encode(paint),
      },
    };
  }

  /// Reads one back (null: not a terrain, or not whole).
  static RoomTerrain? fromJson(Object? j) {
    if (j is! Map) return null;
    final grid = j['grid'];
    if (grid is! List || grid.length != 2) return null;
    final nx = numOf(grid[0])?.toInt() ?? 0;
    final nz = numOf(grid[1])?.toInt() ?? 0;
    final (mx, mz) = pointsFor(
      RoomDesign.maxOutdoorSize,
      RoomDesign.maxOutdoorSize,
    );
    if (nx < 2 || nz < 2 || nx > mx || nz > mz) return null;
    final big = isBig(nx, nz);
    final lo = big ? minHeightBig : minHeight;
    final hi = big ? maxHeightBig : maxHeight;
    final packed = j['packed'] == 'zlib';
    try {
      final h = Float32List(nx * nz);
      if (packed) {
        final cm = unpackHeights(j['heights'] as String, nx, nz);
        if (cm == null) return null;
        for (var p = 0; p < h.length; p++) {
          h[p] = _cmIn(cm[p] / 100, lo, hi);
        }
      } else {
        final raw = base64Decode(j['heights'] as String);
        if (raw.length != nx * nz * 2) return null;
        final bd = ByteData.sublistView(raw);
        for (var p = 0; p < h.length; p++) {
          h[p] = _cmIn(bd.getInt16(p * 2, Endian.little) / 100, lo, hi);
        }
      }
      final grounds = [
        if (j['grounds'] is List)
          for (final g in j['grounds'] as List)
            if (g is String) g,
      ];
      var paint = Uint8List(grounds.length * nx * nz);
      if (grounds.isNotEmpty && j['paint'] is String) {
        final p = packed
            ? unpackBytes(j['paint'] as String, paint.length)
            : base64Decode(j['paint'] as String);
        if (p != null && p.length == paint.length) paint = p;
      }
      return RoomTerrain(
        nx: nx,
        nz: nz,
        heights: h,
        grounds: grounds.take(maxGrounds).toList(),
        paint: Uint8List.sublistView(
          paint,
          0,
          math.min(grounds.length, maxGrounds) * nx * nz,
        ),
      );
    } on Object {
      return null;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! RoomTerrain ||
        other.nx != nx ||
        other.nz != nz ||
        other.grounds.length != grounds.length) {
      return false;
    }
    for (var i = 0; i < grounds.length; i++) {
      if (other.grounds[i] != grounds[i]) return false;
    }
    for (var p = 0; p < heights.length; p++) {
      if (other.heights[p] != heights[p]) return false;
    }
    for (var p = 0; p < paint.length; p++) {
      if (other.paint[p] != paint[p]) return false;
    }
    return true;
  }

  @override
  late final int hashCode = Object.hash(
    nx,
    nz,
    Object.hashAll(grounds),
    Object.hashAll(heights),
    Object.hashAll(paint),
  );
}

/// Where room-space ([x], [z]) (metres) falls on [t] over [d], in points.
(double, double) terrainPoint(
  RoomDesign d,
  RoomTerrain t,
  double x,
  double z,
) => (
  (x + d.widthM / 2) / d.widthM * (t.nx - 1),
  (z + d.depthM / 2) / d.depthM * (t.nz - 1),
);

/// Point ([i], [j]) of [t] in room space (metres: x, z).
(double, double) terrainAt(RoomDesign d, RoomTerrain t, num i, num j) => (
  i / (t.nx - 1) * d.widthM - d.widthM / 2,
  j / (t.nz - 1) * d.depthM - d.depthM / 2,
);

/// A terrain over [d] that keeps its ground as it is now: each point at
/// the height of the patch under it ([groundOf]: ground.dart's heights)
/// and painted with that patch's ground.
RoomTerrain terrainFrom(
  RoomDesign d,
  double Function(double x, double z) heightAt,
  String Function(double x, double z) groundAt,
) {
  final (nx, nz) = RoomTerrain.pointsFor(d.width, d.depth);
  var t = RoomTerrain(nx: nx, nz: nz, heights: Float32List(nx * nz));
  final h = Float32List(nx * nz);
  final grounds = <String>[];
  final marks = <int, String>{};
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final (x, z) = terrainAt(d, t, i, j);
      // (Just inside the edge: the point's own cell.)
      final xi = x.clamp(-d.widthM / 2 + 0.01, d.widthM / 2 - 0.01);
      final zi = z.clamp(-d.depthM / 2 + 0.01, d.depthM / 2 - 0.01);
      h[j * nx + i] = t._cm(heightAt(xi, zi));
      final g = groundAt(xi, zi);
      if (g != d.floor) {
        if (!grounds.contains(g)) {
          if (grounds.length >= RoomTerrain.maxGrounds) continue;
          grounds.add(g);
        }
        marks[j * nx + i] = g;
      }
    }
  }
  final paint = Uint8List(grounds.length * nx * nz);
  for (final e in marks.entries) {
    paint[grounds.indexOf(e.value) * nx * nz + e.key] = 255;
  }
  t = RoomTerrain(nx: nx, nz: nz, heights: h, grounds: grounds, paint: paint);
  return t;
}
