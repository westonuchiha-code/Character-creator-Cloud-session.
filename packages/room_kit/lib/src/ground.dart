/// Outdoor ground: patches of another ground ([GroundArea]: grass, dirt,
/// sand, gravel, asphalt... over a rectangle of cells, raised or sunk as
/// a height step, or tilted as a slope) and paths ([RoomPath]: a strip of
/// a ground [RoomPath.width] cells wide through a line of points, lying
/// on the ground whatever its height).
///
/// The ground's height: the last patch covering a cell sets it (its
/// plane: [GroundArea.heightAt]); cells no patch covers are at 0. Where
/// two cells meet at different heights there is a step (a bank or a
/// kerb: the builder stands a face there). A person steps up or down
/// `WalkMap.climb` at most, so a 0.25 m step is walked up; a higher one is
/// a ledge.
library;

import 'dart:math' as math;

import 'design.dart';
import 'read.dart';

/// A patch of ground: cells [x], [z] to [x] + [width], [z] + [depth] of
/// [ground] (a floor finish's id), its top [height] metres up (below 0:
/// sunk), and, if [slope] is set, rising [rise] metres more toward that
/// side (a slope: [height] at the opposite edge, [height] + [rise] at
/// that one).
class GroundArea {
  const GroundArea({
    required this.id,
    required this.x,
    required this.z,
    this.width = 8,
    this.depth = 8,
    this.ground = 'phDirt',
    this.height = 0,
    this.slope,
    this.rise = 1,
  });
  final String id;
  final int x, z, width, depth;
  final String ground;
  final double height;
  final RoomWall? slope;
  final double rise;

  /// Heights (metres, in steps of [step]), a slope's rise, the smallest
  /// patch (cells).
  static const minHeight = -2.0, maxHeight = 4.0, step = 0.25;
  static const minRise = 0.25, maxRise = 4.0, minSize = 1;

  bool covers(int cx, int cz) =>
      cx >= x && cz >= z && cx < x + width && cz < z + depth;

  /// Its top at grid point ([gx], [gz]) (cells, fractions too; any point
  /// on its plane, inside it or not).
  double heightAt(double gx, double gz) {
    final s = slope;
    if (s == null) return height;
    final t = switch (s) {
      RoomWall.back => (z + depth - gz) / depth,
      RoomWall.front => (gz - z) / depth,
      RoomWall.left => (x + width - gx) / width,
      RoomWall.right => (gx - x) / width,
    };
    return height + rise * t.clamp(0.0, 1.0);
  }

  GroundArea copyWith({
    String? id,
    int? x,
    int? z,
    int? width,
    int? depth,
    String? ground,
    double? height,
    RoomWall? Function()? slope,
    double? rise,
  }) => GroundArea(
    id: id ?? this.id,
    x: x ?? this.x,
    z: z ?? this.z,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    ground: ground ?? this.ground,
    height: height ?? this.height,
    slope: slope == null ? this.slope : slope(),
    rise: rise ?? this.rise,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'x': x,
    'z': z,
    'width': width,
    'depth': depth,
    'ground': ground,
    'height': height,
    if (slope != null) ...{'slope': slope!.name, 'rise': rise},
  };

  static GroundArea? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    final s = j['slope'];
    return GroundArea(
      id: id,
      x: numOf(j['x'])?.toInt() ?? 0,
      z: numOf(j['z'])?.toInt() ?? 0,
      width: numOf(j['width'])?.toInt() ?? 8,
      depth: numOf(j['depth'])?.toInt() ?? 8,
      ground: j['ground'] is String ? j['ground'] as String : 'phDirt',
      height: numOf(j['height'])?.toDouble() ?? 0,
      slope: s is String && RoomWall.values.any((w) => w.name == s)
          ? RoomWall.byName(s)
          : null,
      rise: numOf(j['rise'])?.toDouble() ?? 1,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GroundArea &&
      other.id == id &&
      other.x == x &&
      other.z == z &&
      other.width == width &&
      other.depth == depth &&
      other.ground == ground &&
      other.height == height &&
      other.slope == slope &&
      other.rise == rise;

  @override
  int get hashCode =>
      Object.hash(id, x, z, width, depth, ground, height, slope, rise);
}

/// A path: a strip of [ground] [width] cells wide through [points]
/// (cells: the strip runs through each one's middle, in order), lying on
/// the ground.
class RoomPath {
  const RoomPath({
    required this.id,
    required this.points,
    this.ground = 'phGravel',
    this.width = 3,
    this.shortcut = false,
  });
  final String id;
  final List<(int, int)> points;
  final String ground;
  final int width;

  /// A shortcut off the road network (road_stunts.dart): exported in
  /// `shortcuts` with where it leaves and rejoins the roads and what
  /// stands in its way, so a game's AI can take it.
  final bool shortcut;

  static const minWidth = 1, maxWidth = 8, maxPoints = 12;

  /// How far a path lies over the ground (metres).
  static const lift = 0.02;

  RoomPath copyWith({
    String? id,
    List<(int, int)>? points,
    String? ground,
    int? width,
    bool? shortcut,
  }) => RoomPath(
    id: id ?? this.id,
    points: points ?? this.points,
    ground: ground ?? this.ground,
    width: width ?? this.width,
    shortcut: shortcut ?? this.shortcut,
  );

  /// [p] in place of point [i].
  RoomPath withPoint(int i, (int, int) p) =>
      copyWith(points: [for (final (k, q) in points.indexed) k == i ? p : q]);

  Map<String, Object?> toJson() => {
    'id': id,
    'ground': ground,
    'width': width,
    if (shortcut) 'shortcut': true,
    'points': [
      for (final (x, z) in points) [x, z],
    ],
  };

  static RoomPath? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    return RoomPath(
      id: id,
      ground: j['ground'] is String ? j['ground'] as String : 'phGravel',
      width: numOf(j['width'])?.toInt() ?? 3,
      shortcut: j['shortcut'] == true,
      points: [
        if (j['points'] is List)
          for (final p in j['points'] as List)
            if (p is List &&
                p.length == 2 &&
                numOf(p[0]) != null &&
                numOf(p[1]) != null)
              ((p[0] as num).toInt(), (p[1] as num).toInt()),
      ],
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! RoomPath ||
        other.id != id ||
        other.ground != ground ||
        other.width != width ||
        other.shortcut != shortcut ||
        other.points.length != points.length) {
      return false;
    }
    for (var i = 0; i < points.length; i++) {
      if (other.points[i] != points[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(id, ground, width, shortcut, Object.hashAll(points));
}

/// The patch on top at cell ([x], [z]) of [d] (null: the base ground).
GroundArea? groundAreaAt(RoomDesign d, int x, int z) {
  for (var i = d.areas.length - 1; i >= 0; i--) {
    if (d.areas[i].covers(x, z)) return d.areas[i];
  }
  return null;
}

/// The ground's finish at cell ([x], [z]) (paths aside).
String groundFinishAt(RoomDesign d, int x, int z) =>
    groundAreaAt(d, x, z)?.ground ?? d.floor;

/// The ground's height at grid point ([gx], [gz]) (cells; a fraction is
/// inside a cell) of [d]: on its terrain (terrain.dart), else its cell's
/// patch's plane, or 0.
double groundAtGrid(RoomDesign d, double gx, double gz) {
  final land = landAtGrid(d, gx, gz);
  if (d.streets.isEmpty && d.tracks.isEmpty) return land;
  final x = gx * RoomDesign.cell - d.widthM / 2;
  final z = gz * RoomDesign.cell - d.depthM / 2;
  // (On a pavement: its kerb higher.)
  final h = d.streets.isEmpty ? land : land + streetRaise(d, x, z);
  // (On a race track: its surface, up its ramps and banks.)
  return d.tracks.isEmpty ? h : h + trackRaise(d, x, z, h);
}

/// The land's height at grid point ([gx], [gz]) of [d] (as
/// [groundAtGrid], streets' pavements left out: what they are laid on):
/// the highest of the terrain and its levels and ramps (landforms.dart).
double landAtGrid(RoomDesign d, double gx, double gz) {
  final soil = walkSoilAtGrid(d, gx, gz);
  if (d.landforms.isEmpty) return soil;
  return math.max(
    soil,
    landformHeight(
      d,
      gx * RoomDesign.cell - d.widthM / 2,
      gz * RoomDesign.cell - d.depthM / 2,
    ),
  );
}

/// The terrain's (or patches') own height at grid point ([gx], [gz]) of
/// [d] as sculpted, levels and ramps left out, before streets and paved
/// paths grade it ([soilAtGrid], grade.dart).
double naturalSoilAtGrid(RoomDesign d, double gx, double gz) {
  final t = d.terrain;
  if (t != null) {
    return t.heightAtPoint(
      gx / d.width * (t.nx - 1),
      gz / d.depth * (t.nz - 1),
    );
  }
  if (d.areas.isEmpty) return 0;
  final cx = gx.floor().clamp(0, d.width - 1);
  final cz = gz.floor().clamp(0, d.depth - 1);
  return groundAreaAt(d, cx, cz)?.heightAt(gx, gz) ?? 0;
}

/// The ground's height at room-space ([x], [z]) (metres).
double groundHeight(RoomDesign d, double x, double z) => groundAtGrid(
  d,
  (x + d.widthM / 2) / RoomDesign.cell,
  (z + d.depthM / 2) / RoomDesign.cell,
);

/// The ground's height in the middle of cell ([x], [z]).
double groundAtCell(RoomDesign d, int x, int z) =>
    groundAtGrid(d, x + 0.5, z + 0.5);

/// The lowest and highest the ground is over [cells] (their corners).
(double, double) groundSpan(RoomDesign d, Iterable<(int, int)> cells) {
  var lo = double.infinity, hi = double.negativeInfinity;
  if (d.terrain != null) {
    for (final (x, z) in cells) {
      for (final (u, v) in const [
        (0.0, 0.0),
        (1.0, 0.0),
        (0.0, 1.0),
        (1.0, 1.0),
        (0.5, 0.5),
      ]) {
        final h = groundAtGrid(d, x + u, z + v);
        lo = math.min(lo, h);
        hi = math.max(hi, h);
      }
    }
    return lo.isFinite ? (lo, hi) : (0, 0);
  }
  for (final (x, z) in cells) {
    final a = groundAreaAt(d, x, z);
    for (final (u, v) in const [
      (0.0, 0.0),
      (1.0, 0.0),
      (0.0, 1.0),
      (1.0, 1.0),
    ]) {
      final h = a?.heightAt(x + u, z + v) ?? 0;
      lo = math.min(lo, h);
      hi = math.max(hi, h);
    }
  }
  return lo.isFinite ? (lo, hi) : (0, 0);
}

/// How high a thing standing on [cells] stands: the ground in the middle
/// of its footprint (the mean of its cells' middles). On a terrain, the
/// lowest the ground is under it: it sits on the slope, settled into
/// the rise rather than standing off the fall.
double groundUnder(RoomDesign d, Iterable<(int, int)> cells) {
  if (d.terrain != null) return groundSpan(d, cells).$1;
  if (d.areas.isEmpty && d.streets.isEmpty) return 0;
  var sum = 0.0, n = 0;
  for (final (x, z) in cells) {
    sum += groundAtCell(d, x, z);
    n++;
  }
  return n == 0 ? 0 : sum / n;
}

final _roadLand = Expando<RoomDesign>();

/// [d] with land for its roads: a road that climbs, falls, leans, runs in
/// a hillside or in a tunnel needs a terrain round it. An area without one
/// gets its ground as it is made into one ([d] itself: nothing to do).
RoomDesign withRoadLand(RoomDesign d) {
  if (!d.outdoor ||
      d.terrain != null ||
      !d.streets.any(
        (s) => s.pieces.any(
          (p) =>
              p.rise != 0 ||
              p.bank != 0 ||
              p.tunnel ||
              p.hill != null ||
              p.crest != null,
        ),
      )) {
    return d;
  }
  return _roadLand[d] ??= () {
    final bare = d.copyWith(
      streets: const [],
      paths: const [],
      buildings: const [],
      tracks: const [],
    );
    final t = terrainFrom(
      bare,
      (x, z) => groundHeight(bare, x, z),
      (x, z) => groundFinishHere(bare, x, z),
    );
    return d.copyWith(terrain: () => t, areas: const []);
  }();
}

/// Whether [d]'s ground is anywhere but flat at 0.
bool hasTerrain(RoomDesign d) =>
    d.terrain?.heights.any((h) => h != 0) ??
    d.areas.any((a) => a.height != 0 || a.slope != null);

/// Whether [d]'s ground has any height to it to stand things on: patches
/// or a terrain.
bool hasGround(RoomDesign d) =>
    d.terrain != null ||
    d.landforms.isNotEmpty ||
    d.areas.isNotEmpty ||
    d.streets.any((s) => s.walk > 0 && s.kerb > 0);

/// The finish of [d]'s ground at room-space ([x], [z]) the most of:
/// the terrain's heaviest painted ground there, else the patch's.
String groundFinishHere(RoomDesign d, double x, double z) {
  final t = d.terrain;
  if (t == null) {
    final c = RoomDesign.cell;
    return groundFinishAt(
      d,
      ((x + d.widthM / 2) / c).floor().clamp(0, d.width - 1),
      ((z + d.depthM / 2) / c).floor().clamp(0, d.depth - 1),
    );
  }
  final (fx, fz) = terrainPoint(d, t, x, z);
  final i = fx.round(), j = fz.round();
  var best = d.floor, most = t.weight(-1, i, j);
  for (var g = 0; g < t.grounds.length; g++) {
    final w = t.weight(g, i, j);
    if (w > most) {
      most = w;
      best = t.grounds[g];
    }
  }
  return best;
}

/// The face a step stands in under ground [id] (a bank of earth under
/// grass, dirt and gravel, sand under sand, a concrete kerb under the
/// rest).
String groundBank(String id) => switch (id) {
  'grass' || 'phMeadow' || 'phDirt' || 'phGravel' => 'phDirt',
  'phGrass' || 'phEarth' || 'phLitter' || 'phStones' => 'phEarth',
  'phMud' || 'phPoolAqua' || 'phPoolCream' || 'phPoolCoral' => id,
  'phSand' ||
  'phSandWhite' ||
  'phSandCoral' ||
  'phSandWet' ||
  'phSandRipple' => id,
  // (Snow under snow; slush over dirt.)
  'snowFresh' || 'snowPacked' => 'snowFresh',
  'snowSlush' => 'phDirt',
  // (Dry country: each loose ground banks in itself.)
  'wlHardpan' || 'wlPebbleSand' || 'wlCracked' || 'wlDryRock' => id,
  _ => 'concrete',
};

/// The ground finishes offered for patches and paths first (the rest of
/// the floors follow them).
const groundFirst = [
  'grass',
  'phMeadow',
  'phDirt',
  'phSand',
  'phSandWhite',
  'phSandCoral',
  'phSandRipple',
  'phSandWet',
  'phGravel',
  'phGrass',
  'phEarth',
  'phMud',
  'phLitter',
  'phStones',
  'phSlabs',
  'phAsphalt',
  'phAsphaltGrey',
  'phPavement',
  'phConcrete',
  'phPoolAqua',
  'phPoolCream',
  'phPoolCoral',
  'asphalt',
  'paving',
  'concrete',
  'snowFresh',
  'snowPacked',
  'snowSlush',
  'snowIce',
  'snowIcyBrick',
  'snowCobbles',
  'wlHardpan',
  'wlPebbleSand',
  'wlCracked',
  'wlDryRock',
  'wlCobbles',
];
