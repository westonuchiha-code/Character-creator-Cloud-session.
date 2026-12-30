/// One exported area (a Room Creator outdoor room's .glb) as the
/// driving needs it: its ground to stand on, its walls to stop on, its
/// roads and tracks, and the safe spots to put a car back. Read from
/// the .glb's meshes and extras only (EXPORTS.md: Room .glb, Outdoor
/// terrain, Streets, Roads and traffic, Race tracks, Track kit,
/// Buildings); pure Dart. Everything is in the area's own space (the
/// room's: metres, +Y up, centred on x = z = 0); `world.dart` places
/// areas side by side.
///
/// What is ground and what is a wall:
///  * ground: the land (`floor`, `ground_*`, `terrain_*`), levels and
///    ramps (`landform_*`), streets and their pavements and kerbs
///    and painted lines (`street_ground_*`, `street_street_paint_*`:
///    the road is cut away under its lines), bridge decks
///    (`street_bridge_*`'s road, lines and walkways), track surfaces,
///    kerbs and lines, flat or raised (`track_*_surface_*`,
///    `track_*_paint_*`, `track_*_lines`), and the floor under each
///    building. Their faces steeper than
///    [AreaOptions.steepest] are not ground to drive on: lower than a
///    step they are climbed (kerbs), taller they are walls (a cutting's
///    side, a raised track's skirt, a level's retaining wall). Where
///    such a face leans back it is still there under a car that comes
///    down on it (`SurfaceInfo.steep`): no wheel stands on it, the body
///    slides off it.
///  * walls from the export's own collision lines: guardrails
///    (`roads[].rails`), bridge parapets (`roads[].bridges[].parapets`,
///    as many runs a side as there are) and track barriers
///    (`tracks[].barriers`).
///  * walls from the export's own simple shapes (`solids`, upright
///    blocks): buildings, and every object that does not break. One
///    without `solids` stops nothing.
///  * walls from the meshes, where the export gives neither: a bridge's
///    concrete (piers, the deck's faces), a track's gantry, fences and
///    walls. The undersides of a bridge's deck and a gantry's beam are
///    ceilings: solid from below.
///  * ramps to jump (`extras.ramps`) are ground, by their mesh.
///  * things that break (cones, crates, barrels: `extras.breakables`)
///    are listed in [Area.breakables] and are not solid: breaking them
///    is a later step.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../exports/glb.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';
import 'rails.dart';
import 'roads.dart';
import 'tracks.dart';

class AreaOptions {
  const AreaOptions({
    this.steepest = 0.5,
    this.stepHeight = 0.3,
    this.groundCell = 0.5,
    this.wallCell = 4.0,
    this.railHalfThickness = 0.1,
    this.spotClearance = 1.25,
  });

  /// A face is ground when its normal's Y is over this (0.5: slopes up
  /// to 60 degrees).
  final double steepest;

  /// Steep faces of the ground lower than this are steps a wheel
  /// climbs (kerbs), not walls. Keep it the same as the tuning's.
  final double stepHeight;

  /// The size of the lookup grids' squares, metres.
  final double groundCell, wallCell;

  /// Half a guardrail's thickness (the export gives its foot line).
  final double railHalfThickness;

  /// A spot to put a car back must be this far from every wall.
  final double spotClearance;
}

/// A safe place on a road or a track to put a car, in its area's space
/// (`World.resetSpot` gives it in the world's).
class RoadSpot {
  const RoadSpot({
    required this.position,
    required this.forward,
    required this.on,
    required this.lane,
    required this.s,
    required this.track,
  });

  /// On the road's surface.
  final Vec3 position;

  /// The way traffic drives there (level, one long).
  final Vec3 forward;

  /// The street's or track's id, and the lane's (a track has none).
  final String on;
  final String? lane;

  /// Metres along the street or track.
  final double s;

  /// On a race track (else a street).
  final bool track;

  /// The way to face, radians round +Y from +Z toward +X.
  double get yaw => math.atan2(forward.x, forward.z);
}

/// Something in the area that breaks when hit (not solid yet).
class Breakable {
  const Breakable(this.node, this.object, this.kind, this.speed, this.at);

  /// Its node in the .glb and its Room Creator object type.
  final String node, object;

  /// `knocks`, `smashes` or `explodes`, and the impact speed (m/s)
  /// that does it.
  final String kind;
  final double speed;
  final Vec3 at;
}

class Area {
  Area._({
    required this.id,
    required this.name,
    required this.extras,
    required this.boundsMin,
    required this.boundsMax,
    required this.surfaces,
    required this.roads,
    required this.tracks,
    required this.breakables,
    required this.rails,
    required this._ground,
    required this._ceilings,
    required this._walls,
  });

  /// Reads an area's .glb ([bytes]); [id] is the asset's id.
  factory Area.read(
    String id,
    Uint8List bytes, {
    AreaOptions options = const AreaOptions(),
  }) => Area.fromGlb(id, GlbFile.parse(bytes), options: options);

  factory Area.fromGlb(
    String id,
    GlbFile glb, {
    AreaOptions options = const AreaOptions(),
  }) => _AreaBuilder(id, glb, options).build();

  /// Reads one tile of a big world (WORLD_FORMAT.md): a file like an
  /// area's whose roads and skid marks are kept once for the world.
  /// [worldRoads] are the streets through it, in world metres, and
  /// ([atX], [atZ]) is where the tile's own zero stands in the world:
  /// their guardrails become its walls and their lanes its safe spots
  /// (in the tile's own space; [Area.roads] stays empty); the solid
  /// barriers of [worldTracks] (the world's race tracks, world metres)
  /// become walls the same way. [skidMarks] is the world's, and so is
  /// [worldRails] (its map's `railRuns`: what a hit does to each kind).
  factory Area.tile(
    String id,
    GlbFile glb, {
    required List<Road> worldRoads,
    List<Track> worldTracks = const [],
    required double atX,
    required double atZ,
    Json? skidMarks,
    Json? worldRails,
    AreaOptions options = const AreaOptions(),
  }) => _AreaBuilder(
    id,
    glb,
    options,
    worldRoads: worldRoads,
    worldTracks: worldTracks,
    atX: atX,
    atZ: atZ,
    worldSkid: skidMarks,
    worldRails: worldRails,
  ).build();

  final String id, name;

  /// The .glb's file extras, whole (`skidMarks`, `weather`, `design`
  /// and all the rest).
  final Json extras;

  /// The box round the area: its ground's sides, its lowest and
  /// highest point (a tile's: round everything in it).
  final Vec3 boundsMin, boundsMax;

  /// Every ground a wheel can stand on here.
  final List<SurfaceInfo> surfaces;
  final List<Road> roads;
  final List<Track> tracks;
  final List<Breakable> breakables;

  /// The sections of its guardrails and the like that can break.
  final List<RailSection> rails;

  /// Which of them are broken ([RailBook]): one for the whole drive.
  set railBook(RailBook? book) {
    for (final r in rails) {
      r.book = book;
    }
  }

  /// Safe places to put a car back: along every lane where it is its
  /// full width and at every track respawn, each checked to be on the
  /// road's surface with ground under a whole car and clear of walls.
  late final List<RoadSpot> resetSpots;

  final _GroundMesh _ground;
  final _GroundMesh _ceilings;
  final _Walls _walls;

  /// How many ground triangles and wall pieces it holds.
  int get groundTriangles => _ground.count;
  int get wallPieces => _walls.count;

  Road? road(String id) {
    for (final r in roads) {
      if (r.id == id) return r;
    }
    return null;
  }

  Track? track(String id) {
    for (final t in tracks) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// The highest ground at ([x], [z]) not above [yMax] (see
  /// `DriveGround.surfaceBelow`).
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) {
    final t = _ground.find(x, z, yMax);
    if (t < 0) return false;
    final d = _ground.data;
    final a = d[t * 9 + 6], b = d[t * 9 + 7];
    final l = math.sqrt(a * a + 1 + b * b);
    out
      ..y = a * x + b * z + d[t * 9 + 8]
      ..nx = -a / l
      ..ny = 1 / l
      ..nz = -b / l
      ..surface = surfaces[_ground.surface[t]];
    return true;
  }

  /// The lowest underside over ([x], [z]) not below [yMin] (see
  /// `DriveGround.ceilingAbove`).
  bool ceilingAbove(double x, double z, double yMin, GroundHit out) {
    if (_ceilings.count == 0) return false;
    final t = _ceilings.findAbove(x, z, yMin);
    if (t < 0) return false;
    final d = _ceilings.data;
    final a = d[t * 9 + 6], b = d[t * 9 + 7];
    final l = math.sqrt(a * a + 1 + b * b);
    out
      ..y = a * x + b * z + d[t * 9 + 8]
      ..nx = a / l
      ..ny = -1 / l
      ..nz = b / l;
    return true;
  }

  /// Every ground height at ([x], [z]), lowest first (under a bridge:
  /// the road and the deck).
  List<double> heightsAt(double x, double z) => _ground.heights(x, z);

  /// Every wall piece: a level line from (ax, az) to (bx, bz), reaching
  /// from yMin to yMax, half thick each side (for a debug view, and for
  /// tests).
  void forEachWall(
    void Function(
      double ax,
      double az,
      double bx,
      double bz,
      double yMin,
      double yMax,
      double half,
      WallKind kind,
      String source,
    )
    visit,
  ) {
    final d = _walls.data;
    for (var i = 0; i < _walls.count; i++) {
      final t = i * 7;
      visit(
        d[t],
        d[t + 1],
        d[t + 2],
        d[t + 3],
        d[t + 4],
        d[t + 5],
        d[t + 6],
        WallKind.values[_walls.kind[i]],
        _walls.sources[_walls.source[i]],
      );
    }
  }

  /// The wall a circle is deepest into (see `DriveGround.deepestWall`).
  bool deepestWall(
    double fromX,
    double fromZ,
    double x,
    double z,
    double radius,
    double yLow,
    double yHigh,
    double leanX,
    double leanZ,
    WallHit out,
  ) => _walls.deepest(
    fromX,
    fromZ,
    x,
    z,
    radius,
    yLow,
    yHigh,
    leanX,
    leanZ,
    out,
  );
}

// ------------------------------------------------------------------ ground

/// The ground's triangles in a grid of squares. Each triangle: its
/// three corners' x and z, then a, b, c of its plane y = a x + b z + c.
class _GroundMesh {
  _GroundMesh(
    this.data,
    this.surface,
    this.minX,
    this.minZ,
    this.cell,
    this.nx,
    this.nz,
    this.start,
    this.items,
  );

  final Float32List data;
  final Uint16List surface;
  final double minX, minZ, cell;
  final int nx, nz;
  final Int32List start, items;

  int get count => surface.length;

  static const _edge = 1e-4;

  int find(double x, double z, double yMax) {
    final ix = ((x - minX) / cell).floor(), iz = ((z - minZ) / cell).floor();
    if (ix < 0 || iz < 0 || ix >= nx || iz >= nz) return -1;
    final c = iz * nx + ix;
    var best = -1;
    var bestY = double.negativeInfinity;
    final d = data;
    for (var k = start[c]; k < start[c + 1]; k++) {
      final t = items[k] * 9;
      final x0 = d[t], z0 = d[t + 1];
      final x1 = d[t + 2], z1 = d[t + 3];
      final x2 = d[t + 4], z2 = d[t + 5];
      final e0 = (x1 - x0) * (z - z0) - (z1 - z0) * (x - x0);
      final e1 = (x2 - x1) * (z - z1) - (z2 - z1) * (x - x1);
      final e2 = (x0 - x2) * (z - z2) - (z0 - z2) * (x - x2);
      if (!((e0 >= -_edge && e1 >= -_edge && e2 >= -_edge) ||
          (e0 <= _edge && e1 <= _edge && e2 <= _edge))) {
        continue;
      }
      final y = d[t + 6] * x + d[t + 7] * z + d[t + 8];
      if (y <= yMax && y > bestY) {
        bestY = y;
        best = items[k];
      }
    }
    return best;
  }

  /// The lowest triangle over (x, z) not below [yMin] (-1: none).
  int findAbove(double x, double z, double yMin) {
    final ix = ((x - minX) / cell).floor(), iz = ((z - minZ) / cell).floor();
    if (ix < 0 || iz < 0 || ix >= nx || iz >= nz) return -1;
    final c = iz * nx + ix;
    var best = -1;
    var bestY = double.infinity;
    final d = data;
    for (var k = start[c]; k < start[c + 1]; k++) {
      final t = items[k] * 9;
      final x0 = d[t], z0 = d[t + 1];
      final x1 = d[t + 2], z1 = d[t + 3];
      final x2 = d[t + 4], z2 = d[t + 5];
      final e0 = (x1 - x0) * (z - z0) - (z1 - z0) * (x - x0);
      final e1 = (x2 - x1) * (z - z1) - (z2 - z1) * (x - x1);
      final e2 = (x0 - x2) * (z - z2) - (z0 - z2) * (x - x2);
      if (!((e0 >= -_edge && e1 >= -_edge && e2 >= -_edge) ||
          (e0 <= _edge && e1 <= _edge && e2 <= _edge))) {
        continue;
      }
      final y = d[t + 6] * x + d[t + 7] * z + d[t + 8];
      if (y >= yMin && y < bestY) {
        bestY = y;
        best = items[k];
      }
    }
    return best;
  }

  List<double> heights(double x, double z) {
    final out = <double>[];
    var top = double.infinity;
    while (true) {
      final t = find(x, z, top);
      if (t < 0) break;
      final y = data[t * 9 + 6] * x + data[t * 9 + 7] * z + data[t * 9 + 8];
      out.add(y);
      top = y - 0.05;
    }
    return out.reversed.toList();
  }
}

// ------------------------------------------------------------------- walls

/// The walls as level pieces of line in a grid of squares: each from
/// (ax, az) to (bx, bz), reaching from yMin to yMax, half thick each
/// side.
class _Walls {
  _Walls(
    this.data,
    this.kind,
    this.source,
    this.sources,
    this.rail,
    this.ends,
    this.rails,
    this.minX,
    this.minZ,
    this.cell,
    this.nx,
    this.nz,
    this.start,
    this.items,
  );

  /// Seven a piece: ax, az, bx, bz, yMin, yMax, half.
  final Float32List data;
  final Uint8List kind;
  final Uint16List source;
  final List<String> sources;

  /// The section of [rails] a piece is of (-1: none), and which of its
  /// ends are the section's own (1: its start is `from`, 2: its end `to`).
  final Int32List rail;
  final Uint8List ends;
  final List<RailSection> rails;
  final _probe = WallHit();

  final double minX, minZ, cell;
  final int nx, nz;
  final Int32List start, items;

  /// In [ends]: it stops only what comes from the right of it, looking from
  /// its start to its end.
  static const oneSided = 4;

  /// How far round a piece it is listed in the squares: a circle (its
  /// radius, the wall's thickness, a step's move) must fit in this.
  static const reach = 2.0;

  int get count => kind.length;

  bool deepest(
    double fromX,
    double fromZ,
    double x,
    double z,
    double radius,
    double yLow,
    double yHigh,
    double leanX,
    double leanZ,
    WallHit out,
  ) {
    out
      ..breakable = null
      ..end = null;
    // (A circle just past the area's edge, in the next area, still
    // meets this area's walls along that edge.)
    if (x < minX - reach ||
        z < minZ - reach ||
        x > minX + nx * cell + reach ||
        z > minZ + nz * cell + reach) {
      return false;
    }
    var ix = ((x - minX) / cell).floor(), iz = ((z - minZ) / cell).floor();
    ix = ix < 0 ? 0 : (ix >= nx ? nx - 1 : ix);
    iz = iz < 0 ? 0 : (iz >= nz ? nz - 1 : iz);
    final c = iz * nx + ix;
    final d = data;
    var best = -1;
    out.depth = 0;
    for (var k = start[c]; k < start[c + 1]; k++) {
      final w = items[k];
      final t = w * 7;
      if (ends[w] & oneSided != 0) {
        // (What fell in behind a rock face is let out through it, not
        // pushed into the hill.)
        final ex = d[t + 2] - d[t], ez = d[t + 3] - d[t + 1];
        if (ex * (fromZ - d[t + 1]) - ez * (fromX - d[t]) <= 0) continue;
      }
      if (rail[w] >= 0) {
        final r = rails[rail[w]];
        if (!r.stops) continue;
        if ((r.openAtFrom || r.openAtTo)) {
          final overlap = _pastEnd(w, r, fromX, fromZ, x, z, radius);
          if (overlap != null) {
            // (Only when it is there at the car's heights too.)
            if (overlap > _clip &&
                wallAgainstCircle(
                  d[t],
                  d[t + 1],
                  d[t + 2],
                  d[t + 3],
                  d[t + 6],
                  d[t + 4],
                  d[t + 5],
                  yLow,
                  yHigh,
                  leanX,
                  leanZ,
                  x,
                  z,
                  x,
                  z,
                  radius,
                  _probe..depth = 0,
                )) {
              out.end = r;
            }
            continue;
          }
        }
      }
      if (wallAgainstCircle(
        d[t],
        d[t + 1],
        d[t + 2],
        d[t + 3],
        d[t + 6],
        d[t + 4],
        d[t + 5],
        yLow,
        yHigh,
        leanX,
        leanZ,
        fromX,
        fromZ,
        x,
        z,
        radius,
        out,
      )) {
        best = w;
      }
    }
    if (best < 0) return false;
    out
      ..kind = WallKind.values[kind[best]]
      ..source = sources[source[best]]
      ..breakable = rail[best] < 0 ? null : rails[rail[best]];
    return true;
  }

  /// A car's side may take this much of a rail's open end with it, metres,
  /// without tearing it.
  static const _clip = 0.35;

  /// Whether the circle is against piece [w] of section [r] by way of the
  /// gap beside it (past its open end, or already between its two faces
  /// a step ago: it cannot have got there through its face): how far along
  /// the section it reaches, metres. Null: it is against the face, or a
  /// closed end.
  double? _pastEnd(
    int w,
    RailSection r,
    double fromX,
    double fromZ,
    double x,
    double z,
    double radius,
  ) {
    final d = data, t = w * 7;
    final ax = d[t], az = d[t + 1];
    final ex = d[t + 2] - ax, ez = d[t + 3] - az;
    final len = math.sqrt(ex * ex + ez * ez);
    if (len < 1e-6) return null;
    final reach = radius + d[t + 6];
    double off(double px, double pz) =>
        ((ex * (pz - az) - ez * (px - ax)) / len).abs();
    final now = off(x, z);
    if (now >= reach) return null;
    final along = ((x - ax) * ex + (z - az) * ez) / len;
    final past = along < 0
        ? (ends[w] & 1 != 0 && r.openAtFrom ? -along : -1.0)
        : along > len
        ? (ends[w] & 2 != 0 && r.openAtTo ? along - len : -1.0)
        : 0.0;
    if (past > 0) return math.sqrt(reach * reach - now * now) - past;
    if (off(fromX, fromZ) >= reach - 0.05) return null;
    return past < 0 ? 0 : reach;
  }
}

// ----------------------------------------------------------------- reading

class _WallPiece {
  _WallPiece(
    this.ax,
    this.az,
    this.bx,
    this.bz,
    this.yMin,
    this.yMax,
    this.half,
    this.kind,
    this.source,
    this.rail,
    this.ends,
  );
  final double ax, az, bx, bz, half;
  double yMin, yMax;
  final WallKind kind;
  final int source, rail, ends;
}

class _AreaBuilder {
  _AreaBuilder(
    this.id,
    this.glb,
    this.options, {
    this.worldRoads,
    this.worldTracks,
    this.atX = 0,
    this.atZ = 0,
    this.worldSkid,
    this.worldRails,
  });

  /// A tile's: the world's streets through it and where it stands, and
  /// the world's skid marks (see [Area.tile]).
  final List<Road>? worldRoads;
  final List<Track>? worldTracks;
  final double atX, atZ;
  final Json? worldSkid;

  /// The world's `railRuns` (its kinds; its tiles have the sections).
  final Json? worldRails;

  late final List<RailSection> _rails = readRails(
    glb.extras['railRuns'] as Json?,
    world: worldRails,
  );

  /// Its guardrails, bridge walls and track barriers are said section by
  /// section: their lines are not walls a second time.
  late final bool _bySection =
      glb.extras['railRuns'] != null || worldRails != null;

  final String id;
  final GlbFile glb;
  final AreaOptions options;

  final _tris = <double>[];
  final _triSurface = <int>[];
  final _ceilingTris = <double>[];
  final _surfaces = <SurfaceInfo>[];
  final _surfaceIndex = <String, int>{};
  final _pieces = <String, List<_WallPiece>>{};
  final _pieceOrder = <String>[];
  final _sources = <String>[];
  final _sourceIndex = <String, int>{};
  final _breakables = <Breakable>[];

  late final Json _skid =
      worldSkid ?? (glb.extras['skidMarks'] as Json?) ?? const {};
  late final Json _skidMaterials = (_skid['materials'] as Json?) ?? const {};
  late final Json _skidGrounds = (_skid['grounds'] as Json?) ?? const {};
  late final Json? _skidTerrain =
      (_skid['terrain'] ?? glb.extras['skidTerrain']) as Json?;
  late final Json? _terrain = glb.extras['terrain'] as Json?;

  /// By bridge, the feet of the parapets whose lines are walls (in this
  /// area's space): their concrete is not a second wall.
  final _parapetFeet = <String, List<Vec3>>{};

  /// Whether a face of [bridge]'s concrete reaching up to [top] at
  /// ([x], [z]) is its parapet's: over the deck's road there.
  bool _isParapet(String bridge, double x, double z, double top) {
    final feet = _parapetFeet[bridge];
    if (feet == null || feet.isEmpty) return false;
    var best = double.infinity, y = 0.0;
    for (final p in feet) {
      final d = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z);
      if (d < best) {
        best = d;
        y = p.y;
      }
    }
    return top > y + 0.1;
  }

  /// The nodes of the jump ramps (EXPORTS.md, `extras.ramps`).
  late final _ramps = {
    for (final r in (glb.extras['ramps'] as List?) ?? const [])
      if (r is Json) r['node'],
  };

  Area build() {
    final x = glb.extras;
    // (A world's tile says `worldTile`; a whole area `room`.)
    if (x['kind'] != 'room' && x['kind'] != 'worldTile') {
      throw FormatException('$id: not a room export (kind ${x['kind']})');
    }
    final bounds = x['bounds'];
    if (bounds is! Json) throw FormatException('$id: extras.bounds missing');
    var (minX, minY, minZ) = jsonXyz(bounds['min'], '$id: bounds.min');
    var (maxX, maxY, maxZ) = jsonXyz(bounds['max'], '$id: bounds.max');
    // (A whole area's `bounds` take in its far backdrop too: its ground
    // is `width` by `depth` round its middle.)
    if ((x['width'], x['depth']) case (final num w, final num d)) {
      (minX, maxX) = (-w / 2, w / 2);
      (minZ, maxZ) = (-d / 2, d / 2);
    }

    final roads = readRoads(x);
    final tracks = readTracks(x);
    for (final r in [...roads, ...?worldRoads]) {
      for (final b in r.bridges) {
        if (b.parapets.isEmpty) continue;
        _parapetFeet[b.id] = [
          for (final p in b.parapets)
            for (final q in p.points)
              if (q.x - atX >= minX - 4 &&
                  q.x - atX <= maxX + 4 &&
                  q.z - atZ >= minZ - 4 &&
                  q.z - atZ <= maxZ + 4)
                Vec3(q.x - atX, q.y, q.z - atZ),
        ];
      }
    }
    for (final r in glb.roots) {
      _visit(r, _Role.none, '');
    }
    // A tile: the world's guardrails and track barriers, the lengths
    // of them in this tile or just past its edge.
    void clipped(
      List<Vec3> points,
      List<double> lowest,
      WallKind kind,
      String source,
      double half,
      double height,
    ) {
      final here = <Vec3>[];
      final ground = <double>[];
      void flush() {
        if (here.length > 1) {
          _line(
            here,
            kind,
            source,
            half,
            height,
            lowest: ground.length == here.length ? ground : null,
          );
        }
        here.clear();
        ground.clear();
      }

      final n = points.length;
      bool near(Vec3 p) =>
          p.x >= minX - 4 &&
          p.x <= maxX + 4 &&
          p.z >= minZ - 4 &&
          p.z <= maxZ + 4;
      for (var i = 0; i < n; i++) {
        final w = points[i];
        final p = Vec3(w.x - atX, w.y, w.z - atZ);
        final before = i > 0 && here.isNotEmpty;
        if (near(p) || before) {
          here.add(p);
          if (lowest.length == n) ground.add(lowest[i]);
        }
        if (!near(p)) {
          flush();
          // (The piece leading in from outside starts at this point.)
          if (i + 1 < n) {
            final next = points[i + 1];
            if (near(Vec3(next.x - atX, next.y, next.z - atZ))) {
              here.add(p);
              if (lowest.length == n) ground.add(lowest[i]);
            }
          }
        }
      }
      flush();
    }

    for (final r
        in _bySection ? const <Road>[] : worldRoads ?? const <Road>[]) {
      for (final rail in r.rails) {
        clipped(
          rail.points,
          rail.ground,
          WallKind.rail,
          r.id,
          options.railHalfThickness,
          rail.height,
        );
      }
      for (final b in r.bridges) {
        for (final p in b.parapets) {
          clipped(
            p.middle,
            [for (final q in p.middle) q.y - b.deckDepth],
            WallKind.bridge,
            b.id,
            p.thickness / 2,
            p.height,
          );
        }
      }
    }
    // The rock and the walls a mountain road is cut into. (What stands
    // behind them is the land, 1.2 m further back.)
    for (final (r, x0, z0) in [
      for (final r in worldRoads ?? const <Road>[]) (r, atX, atZ),
      for (final r in roads) (r, 0.0, 0.0),
    ]) {
      for (final f in r.faces) {
        if (!f.solid || f.heights.length != f.line.length) continue;
        final src = _sourceOf(r.id);
        for (var i = 0; i + 1 < f.line.length; i++) {
          final a = f.line[i], b = f.line[i + 1];
          final ax = a.x - x0, az = a.z - z0, bx = b.x - x0, bz = b.z - z0;
          if (math.max(ax, bx) < minX - 4 ||
              math.min(ax, bx) > maxX + 4 ||
              math.max(az, bz) < minZ - 4 ||
              math.min(az, bz) > maxZ + 4) {
            continue;
          }
          final ha = f.heights[i], hb = f.heights[i + 1];
          // (Laid so that its open side is on the right of it: a rise's is
          // the road's, a drop's the other.)
          final turned = f.left == f.drop;
          _piece(
            turned ? bx : ax,
            turned ? bz : az,
            turned ? ax : bx,
            turned ? az : bz,
            f.drop ? math.min(a.y - ha, b.y - hb) : math.min(a.y, b.y) - 0.3,
            f.drop ? math.min(a.y, b.y) : math.max(a.y + ha, b.y + hb),
            0,
            WallKind.barrier,
            src,
            ends: _Walls.oneSided,
          );
        }
      }
    }
    for (final t in worldTracks ?? const <Track>[]) {
      for (final b in t.barriers) {
        if (!b.solid || _section(b.style)) continue;
        clipped(
          b.points,
          const [],
          b.style == 'guardrail' ? WallKind.rail : WallKind.barrier,
          t.id,
          b.thickness / 2,
          b.height,
        );
      }
    }
    for (final r in _bySection ? const <Road>[] : roads) {
      for (final rail in r.rails) {
        _line(
          rail.points,
          WallKind.rail,
          r.id,
          options.railHalfThickness,
          rail.height,
          lowest: rail.ground,
        );
      }
      for (final b in r.bridges) {
        for (final p in b.parapets) {
          _line(
            p.middle,
            WallKind.bridge,
            b.id,
            p.thickness / 2,
            p.height,
            lowest: [for (final q in p.middle) q.y - b.deckDepth],
          );
        }
      }
    }
    for (final t in tracks) {
      for (final b in t.barriers) {
        if (!b.solid || _section(b.style)) continue;
        final kind = b.style == 'guardrail' ? WallKind.rail : WallKind.barrier;
        _line(b.points, kind, t.id, b.thickness / 2, b.height);
      }
    }

    _rails.indexed.forEach(_railWall);

    final area = Area._(
      id: id,
      name: (x['room'] as String?) ?? id,
      extras: x,
      boundsMin: Vec3(minX, minY, minZ),
      boundsMax: Vec3(maxX, maxY, maxZ),
      surfaces: _surfaces,
      roads: roads,
      tracks: tracks,
      breakables: _breakables,
      rails: _rails,
      ground: _groundMesh(_tris, _triSurface, minX, minZ, maxX, maxZ),
      ceilings: _groundMesh(
        _ceilingTris,
        List.filled(_ceilingTris.length ~/ 9, 0),
        minX,
        minZ,
        maxX,
        maxZ,
      ),
      walls: _walls(minX, minZ, maxX, maxZ),
    );
    area.resetSpots = _spots(area);
    return area;
  }

  /// A track's barriers of [style] are in the sections.
  bool _section(String style) =>
      _bySection &&
      (style == 'guardrail' || style == 'concrete' || style == 'fence');

  /// The wall of section [r], the [i]th.
  void _railWall((int, RailSection) section) {
    final (i, r) = section;
    final wall = r.kind.name == 'parapet' || r.kind.name == 'viaduct';
    // (A bridge's wall stands out from its line, the rest along it.)
    final half = r.kind.name == 'guardrail'
        ? options.railHalfThickness
        : r.thickness / 2;
    final out = wall ? r.front * -half : Vec3.zero;
    var low = math.min(r.from.y, r.to.y) - (wall ? 0.6 : 0.2);
    for (final p in r.posts) {
      low = math.min(low, p.at.y);
    }
    final src = _sourceOf(r.owner);
    final kind = switch (r.kind.name) {
      'guardrail' => WallKind.rail,
      'parapet' || 'viaduct' => WallKind.bridge,
      _ => WallKind.barrier,
    };
    for (var k = 0; k + 1 < r.line.length; k++) {
      final a = r.line[k] + out, b = r.line[k + 1] + out;
      _piece(
        a.x,
        a.z,
        b.x,
        b.z,
        math.min(low, math.min(a.y, b.y) - 0.2),
        math.max(a.y, b.y) + r.height,
        half,
        kind,
        src,
        rail: i,
        ends: (k == 0 ? 1 : 0) | (k + 2 == r.line.length ? 2 : 0),
      );
    }
  }

  // ---- which node is what.

  void _visit(int node, _Role inherited, String owner) {
    if (glb.hidden(node)) return;
    final name = glb.nameOf(node);
    final e = glb.extrasOf(node);
    var role = inherited;
    var source = owner;
    if (e['object'] != null && _ramps.contains(name)) {
      role = _Role.ground; // driven on, by its mesh
    } else if (e['object'] != null) {
      // A Room Creator object: solid unless it breaks.
      final logic = e['logic'];
      final breaks = logic is Json ? logic['breaks'] : null;
      if (breaks is Json) {
        final (px, py, pz) = glb.positionOf(node);
        _breakables.add(
          Breakable(
            name,
            e['object'].toString(),
            (breaks['kind'] as String?) ?? '',
            ((breaks['speed'] as num?) ?? 0).toDouble(),
            Vec3(px, py, pz),
          ),
        );
        return;
      }
      role = _Role.object;
      source = (e['id'] as String?) ?? name;
    } else if (e['building'] is Json) {
      role = _Role.building;
      source = ((e['building']! as Json)['id'] as String?) ?? name;
    } else if (e['ground'] == true) {
      role = _Role.ground; // the floor under a building
    } else if (e['ground'] is String) {
      role = e['ground'] == 'edge' ? _Role.skip : _Role.ground;
    } else if (e['street'] is String) {
      // (Painted lines are part of the road: the asphalt is cut away
      // under them. Rails come from the road data.)
      role = switch (e['street']) {
        'surface' || 'paint' => _Role.road,
        'bridge' => _Role.bridge,
        _ => _Role.skip,
      };
      source = (e['bridge'] as String?) ?? (e['of'] as String?) ?? name;
    } else if (e['trackPart'] is String) {
      // (Kerbs and lines are part of the track; boost pads lie on it;
      // barriers come from the track data.)
      role = switch (e['trackPart']) {
        'surface' || 'paint' || 'lines' => _Role.road,
        'gantry' => _Role.gantry,
        'track' => _Role.none,
        _ => _Role.skip,
      };
      source = (e['track'] as String?) ?? name;
    } else if (e['landform'] is String) {
      role = _Role.ground;
    } else if (e['stub'] == true || e['water'] != null || e['deck'] != null) {
      role = _Role.skip;
    } else if (e['wall'] != null) {
      role = _Role.fence;
      source = name;
    } else if (inherited == _Role.none &&
        (name.startsWith('terrain_') || name.startsWith('ground_'))) {
      role = name == 'terrain_edge' ? _Role.skip : _Role.ground;
    } else if (name.startsWith('puddle_')) {
      role = _Role.skip;
    }
    if (role == _Role.object || role == _Role.building) {
      // (Their meshes may be joined with others' in a world's tile:
      // never asked.)
      _solids(node, e['solids'], role, source);
    } else if (role != _Role.none && role != _Role.skip) {
      _mesh(node, role, source);
    }
    if (role == _Role.skip) return;
    for (final c in glb.childrenOf(node)) {
      _visit(c, role, source);
    }
  }

  /// The simple shapes of a building's or an object's node (EXPORTS.md,
  /// Solids): each an outline seen from above, in the node's own space,
  /// from its bottom to its top.
  void _solids(int node, Object? solids, _Role role, String source) {
    if (solids is! List || solids.isEmpty) return;
    final src = _sourceOf(source);
    final kind = role == _Role.building ? WallKind.building : WallKind.object;
    final m = glb.worldMatrices[node];
    for (final s in solids) {
      if (s is! Json) continue;
      final outline = s['outline'];
      if (outline is! List) continue;
      final bottom = (s['bottom']! as num).toDouble();
      final top = (s['top']! as num).toDouble();
      // (A node stands upright: turned round +Y, moved, sized.)
      final y0 = m[5] * bottom + m[13], y1 = m[5] * top + m[13];
      final at = [
        for (final p in outline)
          (
            m[0] * ((p as List)[0] as num) + m[8] * (p[1] as num) + m[12],
            m[2] * (p[0] as num) + m[10] * (p[1] as num) + m[14],
          ),
      ];
      for (var i = 0; i < at.length; i++) {
        final (ax, az) = at[i];
        final (bx, bz) = at[(i + 1) % at.length];
        _piece(ax, az, bx, bz, y0, y1, 0, kind, src);
      }
    }
  }

  void _mesh(int node, _Role role, String source) {
    final road = role == _Role.road || role == _Role.bridge;
    final src = _sourceOf(source);
    glb.forEachTriangle(node, (material, ax, ay, az, bx, by, bz, cx, cy, cz) {
      final ux = bx - ax, uy = by - ay, uz = bz - az;
      final vx = cx - ax, vy = cy - ay, vz = cz - az;
      var nx = uy * vz - uz * vy;
      var ny = uz * vx - ux * vz;
      var nz = ux * vy - uy * vx;
      final l = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (l < 1e-9) return; // no area
      nx /= l;
      ny /= l;
      nz /= l;
      final ground = switch (role) {
        _Role.ground || _Role.road => true,
        // A bridge's road, lines, walkways and kerbs; not its concrete.
        _Role.bridge =>
          material.startsWith('ground:') || material.startsWith('street:'),
        _ => false,
      };
      if (ground) {
        if (ny < -options.steepest) return; // an underside
        if (ny > options.steepest) {
          final a = -nx / ny, b = -nz / ny;
          _tris.addAll([ax, az, bx, bz, cx, cz, a, b, ay - a * ax - b * az]);
          final cxm = (ax + bx + cx) / 3, czm = (az + bz + cz) / 3;
          _triSurface.add(_surfaceOf(material, road, cxm, czm));
        } else {
          _steep(ax, ay, az, bx, by, bz, cx, cy, cz, WallKind.ground, src);
          if (ny > 0.03) {
            // (A face that leans back, seen from above: the land goes
            // on under a falling car there, though no wheel stands on
            // it.)
            final a = -nx / ny, b = -nz / ny;
            _tris.addAll([ax, az, bx, bz, cx, cz, a, b, ay - a * ax - b * az]);
            final cxm = (ax + bx + cx) / 3, czm = (az + bz + cz) / 3;
            _triSurface.add(_surfaceOf(material, road, cxm, czm, steep: true));
          }
        }
        return;
      }
      if (role == _Role.bridge && !material.startsWith('tex:')) return;
      if (ny <= -0.75 && (role == _Role.bridge || role == _Role.gantry)) {
        // The underside of a deck or a beam: solid from below.
        final a = -nx / ny, b = -nz / ny;
        _ceilingTris.addAll([
          ax,
          az,
          bx,
          bz,
          cx,
          cz,
          a,
          b,
          ay - a * ax - b * az,
        ]);
        return;
      }
      if (ny.abs() >= 0.75) return; // a top
      if (role == _Role.bridge &&
          _isParapet(
            source,
            (ax + bx + cx) / 3,
            (az + bz + cz) / 3,
            math.max(ay, math.max(by, cy)),
          )) {
        return;
      }
      final kind = switch (role) {
        _Role.bridge => WallKind.bridge,
        _Role.gantry => WallKind.gantry,
        _ => WallKind.fence,
      };
      _steep(ax, ay, az, bx, by, bz, cx, cy, cz, kind, src);
    });
  }

  int _sourceOf(String s) => _sourceIndex.putIfAbsent(s, () {
    _sources.add(s);
    return _sources.length - 1;
  });

  /// The finish of its floor: a file's own extras say, or, in a world's
  /// tile, the floor's node does (`ground: phMeadow`).
  late final String? _floor =
      (glb.extras['floor'] as String?) ??
      [
        for (var i = 0; i < glb.nodes.length; i++)
          if (glb.nameOf(i) == 'floor')
            if (glb.extrasOf(i)['ground'] case final String g) g,
      ].firstOrNull;

  /// The ground a triangle of [material] is: by the material, or on
  /// blended terrain by the ground painted heaviest there.
  int _surfaceOf(
    String material,
    bool road,
    double x,
    double z, {
    bool steep = false,
  }) {
    var finish = material;
    var key = material;
    if (material.startsWith('ground:')) {
      finish = material.substring(7);
    } else if (material == 'floor') {
      finish = _floor ?? 'floor';
    } else if (material.startsWith('terrain:')) {
      finish = _terrainGroundAt(x, z) ?? _floor ?? '';
      key = 'terrain>$finish';
    }
    return _surfaceIndex.putIfAbsent('$key|$road|$steep', () {
      String? set;
      var kind = SurfaceKind.hard;
      // (A world's skid marks are for every tile: its `floor` entry,
      // if it has one, is no tile's own floor, whose finish decides.)
      final own = worldSkid == null || material != 'floor';
      if (own && _skidMaterials.containsKey(material) && key == material) {
        set = _skidMaterials[material] as String?;
        kind = surfaceKindOfSkidSet(set);
      } else if (_skidGrounds.containsKey(finish)) {
        set = _skidGrounds[finish] as String?;
        kind = surfaceKindOfSkidSet(set);
      }
      _surfaces.add(
        SurfaceInfo(
          material: material.startsWith('terrain:') ? 'terrain' : material,
          finish: finish,
          skidSet: set,
          kind: kind,
          road: road && !steep,
          steep: steep,
        ),
      );
      return _surfaces.length - 1;
    });
  }

  String? _terrainGroundAt(double x, double z) {
    final st = _skidTerrain, t = _terrain;
    if (st == null || t == null) return null;
    final grid = (st['grid'] as List?)?.cast<String>();
    final grounds = (st['grounds'] as List?)?.cast<String>();
    final origin = t['origin'], spacing = t['spacing'];
    if (grid == null ||
        grounds == null ||
        origin is! List ||
        spacing is! List) {
      return null;
    }
    final i = ((x - (origin[0] as num)) / (spacing[0] as num)).round();
    final j = ((z - (origin[1] as num)) / (spacing[1] as num)).round();
    if (j < 0 || j >= grid.length || i < 0 || i >= grid[j].length) return null;
    final g = int.tryParse(grid[j][i]);
    return g == null || g >= grounds.length ? null : grounds[g];
  }

  // ---- walls.

  /// A steep triangle as a wall piece: its most level edge, reaching
  /// over the triangle's heights.
  void _steep(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz,
    double cx,
    double cy,
    double cz,
    WallKind kind,
    int source,
  ) {
    final yMin = math.min(ay, math.min(by, cy));
    final yMax = math.max(ay, math.max(by, cy));
    if (yMax - yMin < 0.02) return;
    var best = double.infinity;
    var x0 = 0.0, z0 = 0.0, x1 = 0.0, z1 = 0.0;
    void edge(
      double px,
      double py,
      double pz,
      double qx,
      double qy,
      double qz,
    ) {
      final len = math.sqrt((qx - px) * (qx - px) + (qz - pz) * (qz - pz));
      if (len < 1e-3) return;
      final slope = (qy - py).abs() / len;
      if (slope < best) {
        best = slope;
        x0 = px;
        z0 = pz;
        x1 = qx;
        z1 = qz;
      }
    }

    edge(ax, ay, az, bx, by, bz);
    edge(bx, by, bz, cx, cy, cz);
    edge(cx, cy, cz, ax, ay, az);
    if (best.isInfinite) return;
    _piece(x0, z0, x1, z1, yMin, yMax, 0, kind, source);
  }

  /// A piece of wall; pieces on the same line stacked on each other
  /// become one.
  void _piece(
    double ax,
    double az,
    double bx,
    double bz,
    double yMin,
    double yMax,
    double half,
    WallKind kind,
    int source, {
    int rail = -1,
    int ends = 0,
  }) {
    var a = (ax * 100).round(), b = (az * 100).round();
    var c = (bx * 100).round(), d = (bz * 100).round();
    if (a > c || (a == c && b > d)) {
      (a, b, c, d) = (c, d, a, b);
    }
    final key = '$a,$b,$c,$d,${kind.index},$rail';
    final list = _pieces[key];
    final p = _WallPiece(
      ax,
      az,
      bx,
      bz,
      yMin,
      yMax,
      half,
      kind,
      source,
      rail,
      ends,
    );
    if (list == null) {
      _pieces[key] = [p];
      _pieceOrder.add(key);
    } else {
      list.add(p);
    }
  }

  /// A collision line of the export: a wall along [points], [height]
  /// over them.
  void _line(
    List<Vec3> points,
    WallKind kind,
    String source,
    double half,
    double height, {
    List<double>? lowest,
  }) {
    final src = _sourceOf(source);
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i], b = points[i + 1];
      var low = math.min(a.y, b.y) - 0.2;
      if (lowest != null && lowest.length == points.length) {
        low = math.min(low, math.min(lowest[i], lowest[i + 1]));
      }
      _piece(
        a.x,
        a.z,
        b.x,
        b.z,
        low,
        math.max(a.y, b.y) + height,
        half,
        kind,
        src,
      );
    }
  }

  _Walls _walls(double minX, double minZ, double maxX, double maxZ) {
    // Stack the pieces of each line; drop the ground's low steps.
    final all = <_WallPiece>[];
    for (final key in _pieceOrder) {
      final list = _pieces[key]!..sort((a, b) => a.yMin.compareTo(b.yMin));
      final merged = <_WallPiece>[];
      for (final p in list) {
        if (merged.isNotEmpty && p.yMin <= merged.last.yMax + 0.03) {
          merged.last.yMax = math.max(merged.last.yMax, p.yMax);
        } else {
          merged.add(p);
        }
      }
      for (final p in merged) {
        if (p.kind == WallKind.ground && p.yMax - p.yMin < options.stepHeight) {
          continue;
        }
        all.add(p);
      }
    }
    final cell = options.wallCell;
    // (A section is whole in one tile, over its edge where it runs so.)
    for (final p in all) {
      if (p.rail < 0) continue;
      minX = math.min(minX, math.min(p.ax, p.bx));
      maxX = math.max(maxX, math.max(p.ax, p.bx));
      minZ = math.min(minZ, math.min(p.az, p.bz));
      maxZ = math.max(maxZ, math.max(p.az, p.bz));
    }
    final nx = math.max(1, ((maxX - minX) / cell).ceil());
    final nz = math.max(1, ((maxZ - minZ) / cell).ceil());
    final data = Float32List(all.length * 7);
    final kind = Uint8List(all.length);
    final source = Uint16List(all.length);
    final rail = Int32List(all.length), ends = Uint8List(all.length);
    final lists = List.generate(nx * nz, (_) => <int>[]);
    for (final (i, p) in all.indexed) {
      data
        ..[i * 7] = p.ax
        ..[i * 7 + 1] = p.az
        ..[i * 7 + 2] = p.bx
        ..[i * 7 + 3] = p.bz
        ..[i * 7 + 4] = p.yMin
        ..[i * 7 + 5] = p.yMax
        ..[i * 7 + 6] = p.half;
      kind[i] = p.kind.index;
      source[i] = p.source;
      rail[i] = p.rail;
      ends[i] = p.ends;
      const r = _Walls.reach;
      final x0 = ((math.min(p.ax, p.bx) - r - minX) / cell).floor();
      final x1 = ((math.max(p.ax, p.bx) + r - minX) / cell).floor();
      final z0 = ((math.min(p.az, p.bz) - r - minZ) / cell).floor();
      final z1 = ((math.max(p.az, p.bz) + r - minZ) / cell).floor();
      for (var z = math.max(0, z0); z <= math.min(nz - 1, z1); z++) {
        for (var x = math.max(0, x0); x <= math.min(nx - 1, x1); x++) {
          lists[z * nx + x].add(i);
        }
      }
    }
    final (start, items) = _pack(lists);
    return _Walls(
      data,
      kind,
      source,
      _sources,
      rail,
      ends,
      _rails,
      minX,
      minZ,
      cell,
      nx,
      nz,
      start,
      items,
    );
  }

  _GroundMesh _groundMesh(
    List<double> tris,
    List<int> surface,
    double minX,
    double minZ,
    double maxX,
    double maxZ,
  ) {
    final cell = options.groundCell;
    final nx = math.max(1, ((maxX - minX) / cell).ceil());
    final nz = math.max(1, ((maxZ - minZ) / cell).ceil());
    final data = Float32List.fromList(tris);
    final lists = List.generate(nx * nz, (_) => <int>[]);
    final n = surface.length;
    for (var i = 0; i < n; i++) {
      final t = i * 9;
      final x0 = math.min(data[t], math.min(data[t + 2], data[t + 4]));
      final x1 = math.max(data[t], math.max(data[t + 2], data[t + 4]));
      final z0 = math.min(data[t + 1], math.min(data[t + 3], data[t + 5]));
      final z1 = math.max(data[t + 1], math.max(data[t + 3], data[t + 5]));
      final ix0 = math.max(0, ((x0 - minX) / cell - 1e-3).floor());
      final ix1 = math.min(nx - 1, ((x1 - minX) / cell + 1e-3).floor());
      final iz0 = math.max(0, ((z0 - minZ) / cell - 1e-3).floor());
      final iz1 = math.min(nz - 1, ((z1 - minZ) / cell + 1e-3).floor());
      for (var z = iz0; z <= iz1; z++) {
        for (var x = ix0; x <= ix1; x++) {
          lists[z * nx + x].add(i);
        }
      }
    }
    final (start, items) = _pack(lists);
    return _GroundMesh(
      data,
      Uint16List.fromList(surface),
      minX,
      minZ,
      cell,
      nx,
      nz,
      start,
      items,
    );
  }

  (Int32List, Int32List) _pack(List<List<int>> lists) {
    final start = Int32List(lists.length + 1);
    var total = 0;
    for (final (i, l) in lists.indexed) {
      start[i] = total;
      total += l.length;
    }
    start[lists.length] = total;
    final items = Int32List(total);
    var at = 0;
    for (final l in lists) {
      items.setRange(at, at + l.length, l);
      at += l.length;
    }
    return (start, items);
  }

  // ---- the spots to put a car back.

  List<RoadSpot> _spots(Area area) {
    final hit = GroundHit();
    final wall = WallHit();
    bool safe(Vec3 p, Vec3 forward) {
      if (!area.surfaceBelow(p.x, p.z, p.y + 0.4, hit)) return false;
      if ((hit.y - p.y).abs() > 0.25 || !hit.surface.road) return false;
      // Room for a whole car: ground under its four corners (not the
      // area's edge, not a jump's gap), and no wall near.
      for (final along in const [-2.0, 2.0]) {
        for (final across in const [-0.85, 0.85]) {
          final x = p.x + forward.x * along + forward.z * across;
          final z = p.z + forward.z * along - forward.x * across;
          if (!area.surfaceBelow(x, z, p.y + 1.0, hit)) return false;
          if ((hit.y - p.y).abs() > 0.8) return false;
        }
      }
      return !area.deepestWall(
        p.x,
        p.z,
        p.x,
        p.z,
        options.spotClearance,
        p.y + options.stepHeight,
        p.y + 1.6,
        0,
        0,
        wall,
      );
    }

    final out = <RoadSpot>[];
    // (A tile: the world's lanes where they run through it.)
    for (final r in worldRoads ?? const <Road>[]) {
      for (final l in r.lanes) {
        for (var i = 0; i < l.points.length; i++) {
          if (!l.fullAt(i)) continue;
          final w = l.points[i];
          final p = Vec3(w.x - atX, w.y, w.z - atZ);
          if (p.x < area.boundsMin.x ||
              p.x > area.boundsMax.x ||
              p.z < area.boundsMin.z ||
              p.z > area.boundsMax.z) {
            continue;
          }
          if (!safe(p, l.directionAt(i))) continue;
          out.add(
            RoadSpot(
              position: p,
              forward: l.directionAt(i),
              on: r.id,
              lane: l.id,
              s: l.s[i],
              track: false,
            ),
          );
        }
      }
    }
    for (final r in area.roads) {
      for (final l in r.lanes) {
        for (var i = 0; i < l.points.length; i++) {
          if (!l.fullAt(i) || !safe(l.points[i], l.directionAt(i))) continue;
          out.add(
            RoadSpot(
              position: l.points[i],
              forward: l.directionAt(i),
              on: r.id,
              lane: l.id,
              s: l.s[i],
              track: false,
            ),
          );
        }
      }
    }
    for (final t in area.tracks) {
      for (final s in t.respawns) {
        final forward = Vec3(
          s.forward.x,
          0,
          s.forward.z,
        ).normalized(Vec3.unitZ);
        if (!safe(s.position, forward)) continue;
        out.add(
          RoadSpot(
            position: s.position,
            forward: forward,
            on: t.id,
            lane: null,
            s: s.s,
            track: true,
          ),
        );
      }
    }
    return out;
  }
}

enum _Role { none, skip, ground, road, bridge, gantry, building, fence, object }
