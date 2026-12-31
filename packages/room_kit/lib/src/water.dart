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
///
/// A sea comes in from chosen sides of the area ([RoomWater.sides], how
/// far from each): it digs a shelving bed there, and fills whatever land
/// joined to those sides lies under its [RoomWater.level], so a coast
/// sculpted in the terrain is its shore. Past the area's edge it goes on
/// to the horizon (sea_build.dart).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'design.dart';
import 'near_grid.dart';
import 'read.dart';

/// A lake, a river or the open sea.
enum WaterKind {
  lake('Lake'),
  river('River'),

  /// The open sea, from chosen sides of the area out to the horizon.
  sea('Sea');

  const WaterKind(this.label);
  final String label;
}

/// What may stand far off on a sea, against the sky.
enum SeaShape {
  /// Green islets on dark rock.
  islets('Islets'),

  /// A long headland running out to sea, a lighthouse on its end.
  headland('Headland and lighthouse'),

  /// Ships and sailing boats far out.
  ships('Ships');

  const SeaShape(this.label);
  final String label;
}

/// How wide (metres) the bank beside the water is cut back to the land.
const waterBank = 2.5;

/// How far (metres) under its banks' lowest point a water's surface
/// lies.
const waterDrop = 0.3;

/// A lake, a river or the sea: see the library comment.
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
    this.sides = const {},
    this.level,
    this.far = const {},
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

  /// A sea's sides of the area, and how far (metres) it comes in from
  /// each, digging its bed; 0: it only fills what already lies under its
  /// [level] there (a coast sculpted in the terrain, or a lake or a river
  /// that reaches the edge).
  final Map<RoomWall, double> sides;

  /// A sea's surface (metres; null: worked out, see [WaterShape.levels]).
  final double? level;

  /// What stands far off on a sea.
  final Set<SeaShape> far;

  /// The farthest a sea comes in from a side (metres).
  static const maxReach = 1000.0;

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
    Map<RoomWall, double>? sides,
    double? Function()? level,
    Set<SeaShape>? far,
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
    sides: sides ?? this.sides,
    level: level == null ? this.level : level(),
    far: far ?? this.far,
  );

  /// Its sizes within their limits; a lake one point, a river 2 to
  /// [maxPoints] ; a sea at least one side (null: none left).
  RoomWater? get fitted => fittedIn(AreaLimits.usual);

  /// As [fitted], in an area with [limits].
  RoomWater? fittedIn(AreaLimits limits) {
    if (kind == WaterKind.sea) {
      if (sides.isEmpty) return null;
      return RoomWater(
        id: id,
        kind: kind,
        points: const [],
        depth: depth.clamp(minDepth, maxDepth),
        beach: beach.clamp(0.0, maxBeach),
        wet: wet.clamp(0.0, maxWet),
        colour: colour | 0xFF000000,
        shore: shore,
        foam: foam,
        flat: flat,
        frozen: frozen,
        // (In one order, so the same sea is always written the same.)
        sides: {
          for (final w in RoomWall.values)
            if (sides[w] case final r?) w: r.clamp(0.0, maxReach),
        },
        level: level?.clamp(RoomTerrain.minHeight, RoomTerrain.maxHeight),
        far: {
          for (final f in SeaShape.values)
            if (far.contains(f)) f,
        },
      );
    }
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
    if (kind == WaterKind.sea) ...{
      'sides': {for (final e in sides.entries) e.key.name: e.value},
      'level': ?level,
      if (far.isNotEmpty) 'far': [for (final f in far) f.name],
    } else ...{
      'points': [
        for (final (x, z) in points) [x, z],
      ],
      'width': width,
    },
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
      sides: {
        if (kind == WaterKind.sea && j['sides'] is Map)
          for (final w in RoomWall.values)
            if (numOf((j['sides'] as Map)[w.name]) case final r?)
              w: r.toDouble(),
      },
      level: kind == WaterKind.sea ? numOf(j['level'])?.toDouble() : null,
      far: {
        if (kind == WaterKind.sea && j['far'] is List)
          for (final f in SeaShape.values)
            if ((j['far'] as List).contains(f.name)) f,
      },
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
      other.frozen == frozen &&
      other.level == level &&
      other.sides.length == sides.length &&
      sides.entries.every((e) => other.sides[e.key] == e.value) &&
      other.far.length == far.length &&
      other.far.containsAll(far);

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
    level,
    Object.hashAllUnordered([
      for (final e in sides.entries) Object.hash(e.key, e.value),
    ]),
    Object.hashAllUnordered(far),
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

  // (A sea: how far each point of the terrain is from its shoreline.)
  _SeaField? _sea;

  /// The box it and its bank reach over (room space metres).
  double x0 = 0, z0 = 0, x1 = 0, z1 = 0;

  static (double, double) _metres(RoomDesign d, (int, int) p) => (
    (p.$1 + 0.5) * RoomDesign.cell - d.widthM / 2,
    (p.$2 + 0.5) * RoomDesign.cell - d.depthM / 2,
  );

  /// [w] laid on [d]; [others]: the lakes and rivers laid before it (a
  /// sea takes the level of one that reaches its side).
  factory WaterShape.of(
    RoomDesign d,
    RoomWater w, [
    List<WaterShape> others = const [],
  ]) {
    final s = WaterShape._(w, d);
    if (w.kind == WaterKind.sea) {
      s
        .._layShore()
        .._level = w.level ?? s._seaLevel(others)
        ..x0 = -d.widthM / 2
        ..x1 = d.widthM / 2
        ..z0 = -d.depthM / 2
        ..z1 = d.depthM / 2;
      s._sea = _SeaField.of(s);
      return s;
    }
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
    if (_sea case final f?) return (f.at(x, z), _level);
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
    if (_sea case final f?) return f.runs(_level);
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
    // (A sea digs only where it comes in from its sides: land already
    // under its level is left as it was sculpted.)
    final sea = water.kind == WaterKind.sea;
    final (o, level) = sea ? (_seaBand(x, z), _level) : _at(x, z, bank);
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
    final half = sea
        ? _shelving
        : water.kind == WaterKind.lake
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

  /// A lake's surface or a sea's; a river's at each of its points.
  ///
  /// A sea's own [RoomWater.level]; without one, that of a lake or a
  /// river reaching one of its sides; else [waterDrop] under the lowest
  /// land along where it comes in to (as a lake's), or, where it does not
  /// come in, under the lowest of its sides.
  List<double> get levels => water.kind == WaterKind.river
      ? [for (final i in _marks) _levels[i]]
      : [_level];

  // ---- A sea.

  // (How far in it comes from each side, the least and the most of it.)
  late double _seed;
  void _layShore() {
    final seed = water.id.codeUnits.fold(11, (h, c) => (h * 31 + c) & 0xFFFF);
    _seed = seed / 0xFFFF * 2 * math.pi;
  }

  /// Over how much water (metres) a sea's bed goes down to its depth.
  double get _shelving {
    var least = double.infinity;
    for (final r in water.sides.values) {
      if (r > 0) least = math.min(least, r);
    }
    return math.max(2.0, math.min(least, water.depth * 5 + 4));
  }

  /// How far ([x], [z]) is outside the water a sea digs for itself: from
  /// each side as far in as it comes there, its shoreline wandering a
  /// little (the same each time for its id), rounded where two meet.
  double _seaBand(double x, double z) {
    final hw = _d.widthM / 2, hd = _d.depthM / 2;
    double? best;
    for (final MapEntry(key: side, value: r) in water.sides.entries) {
      if (r <= 0) continue;
      final (inland, s) = switch (side) {
        RoomWall.back => (z + hd, x),
        RoomWall.front => (hd - z, x),
        RoomWall.left => (x + hw, z),
        RoomWall.right => (hw - x, z),
      };
      final swing = math.min(r * 0.14, 3.5), p = _seed + side.index * 1.9;
      final o =
          inland -
          r -
          swing *
              (0.6 * math.sin(s / 19 + p) +
                  0.3 * math.sin(s / 8.3 + p * 2.3) +
                  0.1 * math.sin(s / 3.7 + p * 0.7));
      // (Where two sides' waters meet the land between them is rounded.)
      final k = math.min(8.0, r * 0.5);
      if (best == null) {
        best = o;
      } else {
        final h = math.max(0.0, k - (best - o).abs()) / k;
        best = math.min(best, o) - h * h * k / 4;
      }
    }
    return best ?? double.infinity;
  }

  double _seaLevel(List<WaterShape> others) {
    final hw = _d.widthM / 2, hd = _d.depthM / 2;
    // (Along each side: whether a lake or a river lies there, and the
    // lowest land.)
    var low = double.infinity;
    for (final side in water.sides.keys) {
      final along = side == RoomWall.back || side == RoomWall.front;
      final len = along ? _d.widthM : _d.depthM;
      for (var a = 0.5; a < len; a += 1) {
        final (x, z) = switch (side) {
          RoomWall.back => (a - hw, -hd),
          RoomWall.front => (a - hw, hd),
          RoomWall.left => (-hw, a - hd),
          RoomWall.right => (hw, a - hd),
        };
        for (final o in others) {
          if (o.surfaceAt(x, z) case final v?) return v;
        }
        low = math.min(low, _land(_d, x, z));
      }
    }
    // (Where it comes in: the land just beyond its shoreline.)
    var shore = double.infinity;
    if (water.sides.values.any((r) => r > 0)) {
      final t = _d.terrain!;
      for (var j = 0; j < t.nz; j++) {
        for (var i = 0; i < t.nx; i++) {
          final x = i / (t.nx - 1) * _d.widthM - hw;
          final z = j / (t.nz - 1) * _d.depthM - hd;
          final o = _seaBand(x, z);
          if (o >= 0 && o < 1.5) shore = math.min(shore, _land(_d, x, z));
        }
      }
    }
    final lo = shore.isFinite ? shore : low;
    return (lo.isFinite ? lo : 0.0) - waterDrop;
  }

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
List<WaterShape> waterShapesOf(RoomDesign d) => _shapes[d.land] ??= () {
  final out = <WaterShape>[];
  if (d.outdoor && d.terrain != null) {
    // (The sea last: it takes its level from what reaches its sides.)
    for (final sea in const [false, true]) {
      for (final w in d.waters) {
        if ((w.kind == WaterKind.sea) == sea) out.add(WaterShape.of(d, w, out));
      }
    }
  }
  return out;
}();

/// [d]'s sea as laid on its land (null: none).
WaterShape? seaOf(RoomDesign d) =>
    waterShapesOf(d).where((s) => s.water.kind == WaterKind.sea).firstOrNull;

/// A sea's shoreline over the area: at each of the terrain's points how
/// far it is from it (metres; below 0: in the water).
class _SeaField {
  _SeaField(this.nx, this.nz, this.sx, this.sz, this.hw, this.hd, this.far);
  final int nx, nz;
  final double sx, sz, hw, hd;
  final Float32List far;

  factory _SeaField.of(WaterShape s) {
    final d = s._d, t = d.terrain!;
    final nx = t.nx, nz = t.nz, n = nx * nz;
    final sx = d.widthM / math.max(1, nx - 1);
    final sz = d.depthM / math.max(1, nz - 1);
    final hw = d.widthM / 2, hd = d.depthM / 2;
    // (The land over the surface, its own bed dug.)
    final over = Float64List(n);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final x = i * sx - hw, z = j * sz - hd;
        over[j * nx + i] = s.dig(x, z, WaterShape._land(d, x, z)) - s._level;
      }
    }
    // (What of it lies under the surface and is joined to its sides.)
    final wet = Uint8List(n);
    final open = <int>[];
    void reach(int p) {
      if (wet[p] == 0 && over[p] < 0) {
        wet[p] = 1;
        open.add(p);
      }
    }

    for (final side in s.water.sides.keys) {
      switch (side) {
        case RoomWall.back:
          for (var i = 0; i < nx; i++) {
            reach(i);
          }
        case RoomWall.front:
          for (var i = 0; i < nx; i++) {
            reach((nz - 1) * nx + i);
          }
        case RoomWall.left:
          for (var j = 0; j < nz; j++) {
            reach(j * nx);
          }
        case RoomWall.right:
          for (var j = 0; j < nz; j++) {
            reach(j * nx + nx - 1);
          }
      }
    }
    while (open.isNotEmpty) {
      final p = open.removeLast(), i = p % nx, j = p ~/ nx;
      if (i > 0) reach(p - 1);
      if (i < nx - 1) reach(p + 1);
      if (j > 0) reach(p - nx);
      if (j < nz - 1) reach(p + nx);
    }
    // (Beside the shoreline: how far off it is, by where the land
    // crosses the surface toward each neighbour.)
    final f = Float32List(n)..fillRange(0, n, 1e6);
    for (var j = 0; j < nz; j++) {
      for (var i = 0; i < nx; i++) {
        final p = j * nx + i;
        double cross(int q, double step) {
          if (wet[q] == wet[p]) return double.infinity;
          final a = over[p].abs(), b = over[q].abs();
          return math.max(1e-4, step * (a + b < 1e-9 ? 0.5 : a / (a + b)));
        }

        final ax = math.min(
          i > 0 ? cross(p - 1, sx) : double.infinity,
          i < nx - 1 ? cross(p + 1, sx) : double.infinity,
        );
        final az = math.min(
          j > 0 ? cross(p - nx, sz) : double.infinity,
          j < nz - 1 ? cross(p + nx, sz) : double.infinity,
        );
        final k = 1 / (ax * ax) + 1 / (az * az);
        if (k > 0) f[p] = 1 / math.sqrt(k);
      }
    }
    // (And from there out over the rest: swept from each corner.)
    final set = [for (final v in f) v < 1e5];
    for (var pass = 0; pass < 2; pass++) {
      for (var way = 0; way < 4; way++) {
        for (var b = 0; b < nz; b++) {
          final j = way & 1 == 0 ? b : nz - 1 - b;
          for (var a = 0; a < nx; a++) {
            final i = way & 2 == 0 ? a : nx - 1 - a;
            final p = j * nx + i;
            if (set[p]) continue;
            final u = math.min(
              i > 0 ? f[p - 1] : 1e6,
              i < nx - 1 ? f[p + 1] : 1e6,
            );
            final v = math.min(
              j > 0 ? f[p - nx] : 1e6,
              j < nz - 1 ? f[p + nx] : 1e6,
            );
            var o = math.min(u + sx, v + sz);
            final kx = 1 / (sx * sx), kz = 1 / (sz * sz);
            final m = kx + kz, h = kx * u + kz * v;
            final q = h * h - m * (kx * u * u + kz * v * v - 1);
            if (q > 0) {
              final w = (h + math.sqrt(q)) / m;
              if (w > u && w > v) o = math.min(o, w);
            }
            if (o < f[p]) f[p] = o;
          }
        }
      }
    }
    for (var p = 0; p < n; p++) {
      if (wet[p] == 1) f[p] = -f[p];
    }
    return _SeaField(nx, nz, sx, sz, hw, hd, f);
  }

  double at(double x, double z) {
    final fx = ((x + hw) / sx).clamp(0.0, nx - 1.0);
    final fz = ((z + hd) / sz).clamp(0.0, nz - 1.0);
    final i = math.min(fx.floor(), nx - 2), j = math.min(fz.floor(), nz - 2);
    final tx = fx - i, tz = fz - j, p = j * nx + i;
    final a = far[p] + (far[p + 1] - far[p]) * tx;
    final b = far[p + nx] + (far[p + nx + 1] - far[p + nx]) * tx;
    return a + (b - a) * tz;
  }

  /// The shoreline in runs, a point where it crosses each line of the
  /// terrain's grid, the water's way out by how the distance rises.
  List<List<WaterEdgePoint>> runs(double level) {
    // (Each crossing: 2p on the line on from point p, 2p+1 on the one
    // toward the front.)
    final next = <int, List<int>>{};
    void join(int a, int b) {
      (next[a] ??= []).add(b);
      (next[b] ??= []).add(a);
    }

    for (var j = 0; j + 1 < nz; j++) {
      for (var i = 0; i + 1 < nx; i++) {
        final p = j * nx + i;
        final w = [
          far[p] < 0,
          far[p + 1] < 0,
          far[p + nx + 1] < 0,
          far[p + nx] < 0,
        ];
        final e = [p * 2, (p + 1) * 2 + 1, (p + nx) * 2, p * 2 + 1];
        final cut = [
          for (var k = 0; k < 4; k++)
            if (w[k] != w[(k + 1) % 4]) e[k],
        ];
        if (cut.length == 2) join(cut[0], cut[1]);
        if (cut.length == 4) {
          // (Two corners wet across from each other: kept apart.)
          final o = w[0] ? 3 : 0;
          join(cut[o], cut[(o + 1) % 4]);
          join(cut[(o + 2) % 4], cut[(o + 3) % 4]);
        }
      }
    }
    (double, double) place(int e) {
      final p = e >> 1, i = p % nx, j = p ~/ nx;
      final q = e.isEven ? p + 1 : p + nx;
      final t = far[p] / (far[p] - far[q]);
      return e.isEven
          ? ((i + t) * sx - hw, j * sz - hd)
          : (i * sx - hw, (j + t) * sz - hd);
    }

    final out = <List<WaterEdgePoint>>[];
    final done = <int>{};
    List<int> follow(int from) {
      final run = [from];
      done.add(from);
      for (;;) {
        final on = next[run.last]!.where((e) => !done.contains(e)).firstOrNull;
        if (on == null) break;
        done.add(on);
        run.add(on);
      }
      return run;
    }

    void add(List<int> run) {
      if (run.length < 2) return;
      final line = <WaterEdgePoint>[];
      var along = 0.0;
      double? px, pz;
      for (final e in run) {
        final (x, z) = place(e);
        final gx = at(x + 0.5, z) - at(x - 0.5, z);
        final gz = at(x, z + 0.5) - at(x, z - 0.5);
        final l = math.max(1e-9, math.sqrt(gx * gx + gz * gz));
        if (px != null) {
          along += math.sqrt((x - px) * (x - px) + (z - pz!) * (z - pz));
        }
        px = x;
        pz = z;
        line.add((
          x: x,
          z: z,
          nx: gx / l,
          nz: gz / l,
          along: along,
          level: level,
        ));
      }
      out.add(line);
    }

    // (Those that end at the area's edge first, then the loops.)
    for (final e in next.keys.toList()) {
      if (next[e]!.length == 1 && !done.contains(e)) add(follow(e));
    }
    for (final e in next.keys.toList()) {
      if (done.contains(e)) continue;
      final run = follow(e);
      add([...run, run.first]);
    }
    return out;
  }
}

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
