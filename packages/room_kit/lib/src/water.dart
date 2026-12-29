/// Water on an outdoor area's terrain: lakes and rivers, their beds dug
/// into the land and their shores (natural ground: it may curve).
///
/// A lake is a rounded pool (its middle a cell, its size across and
/// back to front in metres, its edge a little uneven so it never reads
/// as a drawn ellipse). A river runs through a line of cells (2-12, as a
/// street's), [RoomWater.width] wide, flowing from its first point to its
/// last. Their surfaces lie level across: a lake's is one height, a
/// river's steps down along its course, never up (each stretch at most
/// its banks' lowest, so water never stands over the land beside it).
///
/// The land is dug to a bed under the water (a shallow shelf at the
/// edge, deepest in the middle, [RoomWater.depth] down), and beside it
/// cut down to a bank that rises from the waterline ([waterBank] metres
/// wide; behind a [RoomWater.flat] beach, nearly level out to its width);
/// the terrain's grading (grade.dart) takes it in before streets
/// and buildings, so a street crossing it keeps its own grade. The
/// shore is painted in [RoomWater.shore] (pebbles, sand...) out to
/// [RoomWater.beach] metres from the water, and a beach's waterline in
/// wet sand out to [RoomWater.wet] metres; [RoomWater.foam] lays a band
/// of surf foam on the water along its edge. terrain_build.dart draws the
/// surface; [waterSurfaceAt] is the height of the water over a point.
library;

import 'dart:math' as math;

import 'design.dart';
import 'near_grid.dart';
import 'read.dart';

/// A lake or a river.
enum WaterKind {
  lake('Lake'),
  river('River');

  const WaterKind(this.label);
  final String label;
}

/// How wide (metres) the bank beside the water is cut back to the land.
const waterBank = 2.5;

/// How far (metres) under its banks' lowest point a water's surface
/// lies.
const waterDrop = 0.3;

/// A lake or a river: see the library comment.
class RoomWater {
  const RoomWater({
    required this.id,
    required this.points,
    this.kind = WaterKind.lake,
    this.width = 10,
    this.length = 8,
    this.depth = 1.2,
    this.colour = defaultColour,
    this.shore = 'phPebbles',
    this.beach = 1.5,
    this.wet = 0,
    this.foam = false,
    this.flat = false,
    this.frozen = false,
  });
  final String id;
  final WaterKind kind;

  /// A lake: its middle (one cell). A river: the cells its middle line
  /// runs through, from where it comes in to where it goes.
  final List<(int, int)> points;

  /// A lake's size across (x) and back to front (z); a river's width
  /// (metres; [length] unused).
  final double width, length;

  /// How deep its bed goes at the middle (metres).
  final double depth;

  /// The water's colour (its surface is tinted by it, darker where
  /// deep).
  final int colour;

  /// The shore's ground finish ('' : none, the land's own), and how far
  /// it reaches from the water (metres).
  final String shore;
  final double beach;

  /// How far from the water the shore is wet ([wetGround], metres; 0:
  /// none): the dark band a beach has at its waterline.
  final double wet;

  /// Whether surf foam lies on the water along its edge ([foamWidth]
  /// out from it: thick at the shore, breaking into lace).
  final bool foam;

  /// Whether the shore lies nearly flat from the waterline out to
  /// [beach] metres (a sand beach to set things on: [flatRise] a metre)
  /// before its bank rises behind it; otherwise the bank rises from the
  /// waterline.
  final bool flat;

  /// Whether it is frozen over: its surface glassy ice in its colour,
  /// cracked and scratched, snow blown across it in drifts
  /// (snow_ground.dart's [iceFinish]); a game can walk or skate on it.
  final bool frozen;

  /// How much a [flat] beach rises a metre from the water.
  static const flatRise = 0.05;

  /// The wet band's ground.
  static const wetGround = 'phSandWet';

  /// How far out over the water the foam reaches (metres).
  static const foamWidth = 1.1;

  static const defaultColour = 0xFF3E7C8C;
  static const maxPoints = 12;
  static const minWidth = 2.0, maxWidth = 60.0;
  static const minDepth = 0.3, maxDepth = 4.0, maxBeach = 5.0;
  static const maxWet = 2.0;

  /// Water colours to choose from: (name, colour).
  static const colours = [
    ('Teal', 0xFF3E7C8C),
    ('Blue', 0xFF3A68A8),
    ('Green', 0xFF4A8A6A),
    ('Murky', 0xFF6A7454),
    ('Tropical', 0xFF2EA6B4),
    ('Night', 0xFF2A3E62),
  ];

  RoomWater copyWith({
    String? id,
    WaterKind? kind,
    List<(int, int)>? points,
    double? width,
    double? length,
    double? depth,
    int? colour,
    String? shore,
    double? beach,
    double? wet,
    bool? foam,
    bool? flat,
    bool? frozen,
  }) => RoomWater(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    points: points ?? this.points,
    width: width ?? this.width,
    length: length ?? this.length,
    depth: depth ?? this.depth,
    colour: colour ?? this.colour,
    shore: shore ?? this.shore,
    beach: beach ?? this.beach,
    wet: wet ?? this.wet,
    foam: foam ?? this.foam,
    flat: flat ?? this.flat,
    frozen: frozen ?? this.frozen,
  );

  /// Its sizes within their limits; a lake one point, a river 2 to
  /// [maxPoints] (null: none left).
  RoomWater? get fitted => fittedIn(AreaLimits.usual);

  /// As [fitted], in an area with [limits].
  RoomWater? fittedIn(AreaLimits limits) {
    final maxWidth = limits.waterWidth;
    final p = kind == WaterKind.lake
        ? points.take(1).toList()
        : points.take(limits.waterPoints).toList();
    if (p.isEmpty || (kind == WaterKind.river && p.length < 2)) return null;
    return copyWith(
      points: p,
      width: width.clamp(minWidth, maxWidth),
      length: length.clamp(minWidth, maxWidth),
      depth: depth.clamp(minDepth, maxDepth),
      beach: beach.clamp(0.0, maxBeach),
      wet: wet.clamp(0.0, maxWet),
      colour: colour | 0xFF000000,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'points': [
      for (final (x, z) in points) [x, z],
    ],
    'width': width,
    if (kind == WaterKind.lake) 'length': length,
    'depth': depth,
    'colour': colourHex(colour),
    'shore': shore,
    'beach': beach,
    if (wet > 0) 'wet': wet,
    if (foam) 'foam': true,
    if (flat) 'flat': true,
    if (frozen) 'frozen': true,
  };

  static RoomWater? fromJson(Object? j, [AreaLimits? limits]) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final kind =
        WaterKind.values.where((k) => k.name == j['kind']).firstOrNull ??
        WaterKind.lake;
    final pts = <(int, int)>[
      if (j['points'] is List)
        for (final p in j['points'] as List)
          if (p is List &&
              p.length == 2 &&
              numOf(p[0]) != null &&
              numOf(p[1]) != null)
            ((p[0] as num).round(), (p[1] as num).round()),
    ];
    double n(String k, double fallback) => numOf(j[k])?.toDouble() ?? fallback;
    final c = j['colour'];
    return RoomWater(
      id: id,
      kind: kind,
      points: pts,
      width: n('width', 10),
      length: n('length', 8),
      depth: n('depth', 1.2),
      colour: c is String && c.startsWith('#') && c.length == 7
          ? 0xFF000000 | (int.tryParse(c.substring(1), radix: 16) ?? 0)
          : defaultColour,
      shore: j['shore'] is String ? j['shore'] as String : 'phPebbles',
      beach: n('beach', 1.5),
      wet: n('wet', 0),
      foam: j['foam'] == true,
      flat: j['flat'] == true,
      frozen: j['frozen'] == true,
    ).fittedIn(limits ?? AreaLimits.usual);
  }

  @override
  bool operator ==(Object other) =>
      other is RoomWater &&
      other.id == id &&
      other.kind == kind &&
      _eq(other.points, points) &&
      other.width == width &&
      other.length == length &&
      other.depth == depth &&
      other.colour == colour &&
      other.shore == shore &&
      other.beach == beach &&
      other.wet == wet &&
      other.foam == foam &&
      other.flat == flat &&
      other.frozen == frozen;

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    Object.hashAll(points),
    width,
    length,
    depth,
    colour,
    shore,
    beach,
    wet,
    foam,
    flat,
    frozen,
  );
}

bool _eq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A point on a water's edge ([WaterShape.edgeRuns]).
typedef WaterEdgePoint = ({
  double x,
  double z,
  double nx,
  double nz,
  double along,
  double level,
});

/// One water body as laid on [d]: its outline and surface worked out.
class WaterShape {
  WaterShape._(this.water, this._d);
  final RoomWater water;
  final RoomDesign _d;

  // (A lake: its middle and half sizes (metres), its surface.)
  double _cx = 0, _cz = 0, _rx = 1, _rz = 1, _level = 0;

  // (A river: its middle line in metres, each point's surface.)
  final _line = <(double, double)>[];
  final _levels = <double>[];

  // (Where each of its points lies along [_line].)
  final _marks = <int>[];

  /// The box it and its bank reach over (room space metres).
  double x0 = 0, z0 = 0, x1 = 0, z1 = 0;

  static (double, double) _metres(RoomDesign d, (int, int) p) => (
    (p.$1 + 0.5) * RoomDesign.cell - d.widthM / 2,
    (p.$2 + 0.5) * RoomDesign.cell - d.depthM / 2,
  );

  factory WaterShape.of(RoomDesign d, RoomWater w) {
    final s = WaterShape._(w, d);
    final reach = waterBank + w.beach * (w.flat ? 2 : 1) + 1;
    if (w.kind == WaterKind.lake) {
      final (cx, cz) = _metres(d, w.points.first);
      s
        .._cx = cx
        .._cz = cz
        .._rx = w.width / 2
        .._rz = w.length / 2;
      // (Its surface: under the lowest of the land round its edge, a
      // little way out, every 0.4 m or so round it.)
      final n = math.max(48, (math.pi * (w.width + w.length) / 0.4).ceil());
      var lo = double.infinity;
      for (var k = 0; k < n; k++) {
        final a = k / n * 2 * math.pi;
        final size = math.sqrt(
          math.pow(math.cos(a) * s._rx, 2) + math.pow(math.sin(a) * s._rz, 2),
        );
        for (final o in const [0.2, 0.5, 0.9]) {
          final e = s._wobble(a) + o / size;
          lo = math.min(
            lo,
            _land(
              d,
              cx + math.cos(a) * s._rx * e,
              cz + math.sin(a) * s._rz * e,
            ),
          );
        }
      }
      s._level = lo - waterDrop;
      s
        ..x0 = cx - s._rx * 1.2 - reach
        ..x1 = cx + s._rx * 1.2 + reach
        ..z0 = cz - s._rz * 1.2 - reach
        ..z1 = cz + s._rz * 1.2 + reach;
      return s;
    }
    // (Its middle line, a point every half metre along its course.)
    final pts = [for (final p in w.points) _metres(d, p)];
    s._line.add(pts.first);
    s._marks.add(0);
    for (var i = 0; i + 1 < pts.length; i++) {
      final (qx, qz) = pts[i];
      final (px, pz) = pts[i + 1];
      final len = math.sqrt((px - qx) * (px - qx) + (pz - qz) * (pz - qz));
      final steps = math.max(1, (len / 0.5).ceil());
      for (var t = 1; t <= steps; t++) {
        s._line.add((qx + (px - qx) * t / steps, qz + (pz - qz) * t / steps));
      }
      s._marks.add(s._line.length - 1);
    }
    // (The surface along it: under the lowest of the land just beyond
    // its edges there (and round its ends), never higher than upstream.)
    final hw = w.width / 2;
    var prev = double.infinity;
    final last = s._line.length - 1;
    for (var i = 0; i <= last; i++) {
      final (px, pz) = s._line[i];
      final (nx, nz) = s._normal(i);
      var lo = double.infinity;
      void side(double dx, double dz) {
        for (final o in const [0.2, 0.5, 0.9]) {
          lo = math.min(lo, _land(d, px + dx * (hw + o), pz + dz * (hw + o)));
        }
      }

      side(nx, nz);
      side(-nx, -nz);
      if (i == 0 || i == last) {
        // (Round its end: the way it comes from or goes on.)
        final k = i == 0 ? -1.0 : 1.0;
        for (var m = 1; m < 6; m++) {
          final a = m / 6 * math.pi;
          final c = math.cos(a), sn = math.sin(a);
          side(nx * c + nz * sn * k, nz * c - nx * sn * k);
        }
      }
      final level = math.min(prev, lo - waterDrop);
      s._levels.add(level);
      prev = level;
    }
    var ax = double.infinity, az = double.infinity;
    var bx = -double.infinity, bz = -double.infinity;
    for (final (x, z) in s._line) {
      ax = math.min(ax, x);
      az = math.min(az, z);
      bx = math.max(bx, x);
      bz = math.max(bz, z);
    }
    s
      ..x0 = ax - hw - reach
      ..x1 = bx + hw + reach
      ..z0 = az - hw - reach
      ..z1 = bz + hw + reach;
    return s;
  }

  /// The land as sculpted (and levelled where painted in a ground that
  /// may not bend), before water digs it.
  static double _land(RoomDesign d, double x, double z) => plainSoilAtGrid(
    d,
    (x + d.widthM / 2) / RoomDesign.cell,
    (z + d.depthM / 2) / RoomDesign.cell,
  );

  /// A lake's edge, as a share of its ellipse, at angle [a]: a little
  /// uneven, the same each time for its id.
  late final double _turn =
      water.id.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0xFFFF) /
      0xFFFF *
      2 *
      math.pi;

  double _wobble(double a) {
    final p = _turn;
    return 1 +
        0.07 * math.sin(3 * a + p) +
        0.05 * math.sin(5 * a + p * 2.3) +
        0.03 * math.sin(7 * a + p * 0.7);
  }

  /// A river's sideways unit at point [i] (between the stretches round
  /// it).
  (double, double) _normal(int i) {
    final (ax, az) = _line[math.max(0, i - 1)];
    final (bx, bz) = _line[math.min(_line.length - 1, i + 1)];
    final dx = bx - ax, dz = bz - az;
    final l = math.max(1e-9, math.sqrt(dx * dx + dz * dz));
    return (-dz / l, dx / l);
  }

  /// How far ([x], [z]) is outside the water's edge (metres; below 0:
  /// inside), and its surface there (a river's at the nearest point of
  /// its line).
  (double, double) at(double x, double z) => _at(x, z, double.infinity);

  /// [at]; past [past] metres from its edge as any distance past it.
  (double, double) _at(double x, double z, double past) {
    if (water.kind == WaterKind.lake) {
      final dx = (x - _cx) / _rx, dz = (z - _cz) / _rz;
      final e = math.sqrt(dx * dx + dz * dz);
      final a = math.atan2(dz, dx);
      final r = _wobble(a);
      // (In metres: along the ray, scaled by the size that way.)
      final size = math.sqrt(
        math.pow(math.cos(a) * _rx, 2) + math.pow(math.sin(a) * _rz, 2),
      );
      return ((e - r) * size, _level);
    }
    var best = double.infinity, level = _levels.first;
    void look(int i) {
      final (ax, az) = _line[i];
      final (bx, bz) = _line[i + 1];
      final dx = bx - ax, dz = bz - az;
      final l2 = dx * dx + dz * dz;
      final t = l2 == 0
          ? 0.0
          : (((x - ax) * dx + (z - az) * dz) / l2).clamp(0.0, 1.0);
      final px = ax + dx * t, pz = az + dz * t;
      final dd = math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
      if (dd < best) {
        best = dd;
        level = _levels[i] + (_levels[i + 1] - _levels[i]) * t;
      }
    }

    _stretches.at(x, z).forEach(look);
    if (best > _reach && best - water.width / 2 < past) {
      best = double.infinity;
      for (var i = 0; i + 1 < _line.length; i++) {
        look(i);
      }
    }
    return (best - water.width / 2, level);
  }

  /// A river's stretches filed by square: every one within [_reach] of a
  /// point.
  late final double _reach =
      water.width / 2 + math.max(bank, water.beach + water.wet) + 4;
  late final BoxGrid _stretches = BoxGrid([
    for (var i = 0; i + 1 < _line.length; i++)
      (
        math.min(_line[i].$1, _line[i + 1].$1) - _reach,
        math.min(_line[i].$2, _line[i + 1].$2) - _reach,
        math.max(_line[i].$1, _line[i + 1].$1) + _reach,
        math.max(_line[i].$2, _line[i + 1].$2) + _reach,
      ),
  ], cell: 4);

  /// Its edge in runs (a lake's one loop, its first point again at its
  /// end; a river's two banks, from where it comes in to where it goes),
  /// a point every [step] metres or so: each its place on the edge
  /// ([x], [z]), the way out of the water there ([nx], [nz], a unit), how
  /// far along its run it is ([along], metres) and the surface there.
  List<List<WaterEdgePoint>> edgeRuns([double step = 0.5]) {
    final runs = <List<WaterEdgePoint>>[];
    if (water.kind == WaterKind.lake) {
      (double, double) point(double a, double o) {
        final size = math.sqrt(
          math.pow(math.cos(a) * _rx, 2) + math.pow(math.sin(a) * _rz, 2),
        );
        final e = _wobble(a) + o / size;
        return (_cx + math.cos(a) * _rx * e, _cz + math.sin(a) * _rz * e);
      }

      final n = math.max(
        24,
        (math.pi * (water.width + water.length) / 2 / step).ceil(),
      );
      final run = <WaterEdgePoint>[];
      var along = 0.0;
      double? px, pz;
      for (var k = 0; k <= n; k++) {
        final a = (k % n) / n * 2 * math.pi;
        final (x, z) = point(a, 0);
        final (ox, oz) = point(a, 0.1);
        final l = math.max(
          1e-9,
          math.sqrt((ox - x) * (ox - x) + (oz - z) * (oz - z)),
        );
        if (px != null) {
          along += math.sqrt((x - px) * (x - px) + (z - pz!) * (z - pz));
        }
        px = x;
        pz = z;
        run.add((
          x: x,
          z: z,
          nx: (ox - x) / l,
          nz: (oz - z) / l,
          along: along,
          level: _level,
        ));
      }
      runs.add(run);
      return runs;
    }
    final hw = water.width / 2;
    for (final side in const [1.0, -1.0]) {
      final run = <WaterEdgePoint>[];
      var along = 0.0;
      for (var i = 0; i < _line.length; i++) {
        final (lx, lz) = _line[i];
        final (nx, nz) = _normal(i);
        if (i > 0) {
          final (qx, qz) = _line[i - 1];
          along += math.sqrt((lx - qx) * (lx - qx) + (lz - qz) * (lz - qz));
        }
        run.add((
          x: lx + nx * side * hw,
          z: lz + nz * side * hw,
          nx: nx * side,
          nz: nz * side,
          along: along,
          level: _levels[i],
        ));
      }
      runs.add(run);
    }
    return runs;
  }

  /// The land at ([x], [z]) dug for it: under the water its bed (a
  /// shelf at the edge, deepest in the middle), beside it cut down to a
  /// bank rising from the waterline; [soil] where it reaches no further.
  ///
  /// The land runs through the waterline without a step, straight down
  /// across it: [shoreLip] over the surface [shoreRamp] metres out, its
  /// shelf [shoreLip] + 0.07 under it as far in. (It stepped from over
  /// the surface to under it right at the edge, so the land drawn, a
  /// point a metre, crossed the surface wherever its squares fell: the
  /// shoreline in jogs.)
  double dig(double x, double z, double soil) {
    if (x < x0 || x > x1 || z < z0 || z > z1) return soil;
    final (o, level) = _at(x, z, bank);
    if (o >= bank) return soil;
    if (o >= 0) {
      final lip = shoreLip * (o / shoreRamp).clamp(0.0, 1.0);
      // (A flat beach: nearly level out to its width, then the bank.)
      final shelf = water.flat ? water.beach : 0.0;
      if (o < shelf) {
        return math.min(soil, level + lip + o * RoomWater.flatRise);
      }
      // (The bank: from a little over the waterline up to the land.)
      final t = (o - shelf) / waterBank;
      final cap =
          level + lip + shelf * RoomWater.flatRise + t * t * (waterBank * 1.2);
      return math.min(soil, cap);
    }
    // (The bed: how far in from the edge, as a share of the way to its
    // middle.)
    final half = water.kind == WaterKind.lake
        ? math.min(_rx, _rz)
        : water.width / 2;
    final u = (-o / math.max(0.5, half * 0.8)).clamp(0.0, 1.0);
    final s = u * u * (3 - 2 * u);
    final shelf = (shoreLip + 0.07) * (-o / shoreRamp).clamp(0.0, 1.0);
    final bed = level - shelf - (water.depth - 0.15) * s;
    return math.min(soil, bed);
  }

  /// How far the land stands over the surface just past the edge, and
  /// over how much ground (metres) it rises to it: wider than the
  /// terrain's squares, so the land drawn crosses the surface where the
  /// edge really is.
  static const shoreLip = 0.08, shoreRamp = RoomTerrain.spacing * 1.2;

  /// How far from the water the land is dug for it: its bank, behind a
  /// [RoomWater.flat] beach.
  double get bank => waterBank + (water.flat ? water.beach : 0);

  /// The surface over ([x], [z]) where it is in the water (null: not).
  double? surfaceAt(double x, double z) {
    if (x < x0 || x > x1 || z < z0 || z > z1) return null;
    final (o, level) = _at(x, z, 0);
    return o < 0 ? level : null;
  }

  /// The surface's height (a river's at ([x], [z]), however far out).
  double levelAt(double x, double z) => at(x, z).$2;

  /// A lake's surface; a river's at each of its points.
  List<double> get levels => water.kind == WaterKind.lake
      ? [_level]
      : [for (final i in _marks) _levels[i]];

  /// A lake's outline (metres, room space): [n] points round its edge.
  List<(double, double)> outline([int n = 48]) => [
    for (var k = 0; k < n; k++)
      () {
        final a = k / n * 2 * math.pi;
        final r = _wobble(a);
        return (_cx + math.cos(a) * _rx * r, _cz + math.sin(a) * _rz * r);
      }(),
  ];

  RoomDesign get design => _d;
}

final _shapes = Expando<List<WaterShape>>();

/// [d]'s waters laid on its land (made once per design).
List<WaterShape> waterShapesOf(RoomDesign d) => _shapes[d.land] ??= [
  if (d.outdoor && d.terrain != null)
    for (final w in d.waters) WaterShape.of(d, w),
];

final _grids = Expando<BoxGrid>();

/// The waters whose boxes ([WaterShape.x0]...) may hold ([x], [z]), in
/// order.
Iterable<WaterShape> watersNear(RoomDesign d, double x, double z) {
  final shapes = waterShapesOf(d);
  final grid = _grids[d.land] ??= BoxGrid([
    for (final s in shapes) (s.x0, s.z0, s.x1, s.z1),
  ]);
  return grid.at(x, z).map((i) => shapes[i]);
}

/// The land at room-space ([x], [z]) dug for [d]'s waters ([soil]: the
/// land before).
double digWater(RoomDesign d, double x, double z, double soil) {
  if (d.waters.isEmpty) return soil;
  var h = soil;
  for (final s in watersNear(d, x, z)) {
    h = s.dig(x, z, h);
  }
  return h;
}

/// The water's surface over room-space ([x], [z]) of [d] (null: no water
/// there).
double? waterSurfaceAt(RoomDesign d, double x, double z) {
  if (d.waters.isEmpty) return null;
  double? best;
  for (final s in watersNear(d, x, z)) {
    final v = s.surfaceAt(x, z);
    if (v != null && (best == null || v > best)) best = v;
  }
  return best;
}

/// How far ([x], [z]) is from [d]'s nearest water's edge (metres; below
/// 0: in it), and that water (null: none).
(double, WaterShape?) waterEdge(RoomDesign d, double x, double z) {
  var best = double.infinity;
  WaterShape? which;
  for (final s in watersNear(d, x, z)) {
    if (x < s.x0 || x > s.x1 || z < s.z0 || z > s.z1) continue;
    final o = s.at(x, z).$1;
    if (o < best) {
      best = o;
      which = s;
    }
  }
  return (best, which);
}
