/// A big world to drive in: its tiles' grounds and walls, each in its
/// own space (so numbers are as exact two kilometres out as at the
/// middle), found by the square a point is in. Only the tiles round the
/// car are here at any time; `scene/world/world_streamer.dart` puts
/// them in and takes them out. Nothing here looks at more than the few
/// tiles round the point asked about, however big the world is.
library;

import 'dart:collection';
import 'dart:math' as math;

import '../../exports/world_files.dart';
import '../../sim/ground.dart';
import '../../sim/vec.dart';
import '../area.dart';
import '../world.dart' show WorldSpot, PlacedArea;

/// A tile's ground in the world.
class PlacedTile extends PlacedArea {
  PlacedTile(this.entry, Area area)
    : super(area, offset: Vec3(entry.atX, entry.atY, entry.atZ));
  final TileEntry entry;
}

class TiledWorld implements DriveGround {
  TiledWorld(this.map);

  final WorldMap map;
  final _tiles = HashMap<int, PlacedTile>();
  final _hit = GroundHit();
  final _wall = WallHit();

  /// How near a tile's edge a point is also asked of the tile beyond
  /// (a wheel exactly on the seam), metres.
  static const _seam = 1e-3;

  /// How far over its edge a tile's walls are still asked (as an
  /// area's: a car's radius, a wall's thickness, a step's move).
  static const _wallReach = 2.0;

  int _key(int column, int row) => row * map.columns + column;

  /// How many tiles' grounds are here now.
  int get loaded => _tiles.length;
  Iterable<PlacedTile> get tiles => _tiles.values;

  /// Puts tile [entry]'s ground in.
  void add(TileEntry entry, Area area) =>
      _tiles[_key(entry.column, entry.row)] = PlacedTile(entry, area);

  /// Takes it out.
  void remove(TileEntry entry) => _tiles.remove(_key(entry.column, entry.row));

  PlacedTile? tileAt(int column, int row) =>
      column < 0 || column >= map.columns || row < 0 || row >= map.rows
      ? null
      : _tiles[_key(column, row)];

  /// Whether ([x], [z]) is on the map at all (in a square that has a
  /// tile).
  bool onMap(double x, double z) =>
      map.tileAt(map.columnOf(x), map.rowOf(z)) != null;

  /// Whether the ground at ([x], [z]) can be asked for: its tile is
  /// here, or there is none there to wait for.
  bool ready(double x, double z) {
    final c = map.columnOf(x), r = map.rowOf(z);
    return map.tileAt(c, r) == null || _tiles.containsKey(_key(c, r));
  }

  @override
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) {
    final c0 = map.columnOf(x - _seam), c1 = map.columnOf(x + _seam);
    final r0 = map.rowOf(z - _seam), r1 = map.rowOf(z + _seam);
    var found = false;
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final p = tileAt(c, r);
        if (p == null) continue;
        final h = found ? _hit : out;
        final o = p.offset;
        if (!p.area.surfaceBelow(x - o.x, z - o.z, yMax - o.y, h)) continue;
        h.y += o.y;
        if (found && h.y > out.y) {
          out
            ..y = h.y
            ..nx = h.nx
            ..ny = h.ny
            ..nz = h.nz
            ..surface = h.surface;
        }
        found = true;
      }
    }
    return found;
  }

  @override
  bool ceilingAbove(double x, double z, double yMin, GroundHit out) {
    final c0 = map.columnOf(x - _seam), c1 = map.columnOf(x + _seam);
    final r0 = map.rowOf(z - _seam), r1 = map.rowOf(z + _seam);
    var found = false;
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final p = tileAt(c, r);
        if (p == null) continue;
        final h = found ? _hit : out;
        final o = p.offset;
        if (!p.area.ceilingAbove(x - o.x, z - o.z, yMin - o.y, h)) continue;
        h.y += o.y;
        if (found && h.y < out.y) {
          out
            ..y = h.y
            ..nx = h.nx
            ..ny = h.ny
            ..nz = h.nz;
        }
        found = true;
      }
    }
    return found;
  }

  @override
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
  ) {
    final c0 = map.columnOf(x - _wallReach), c1 = map.columnOf(x + _wallReach);
    final r0 = map.rowOf(z - _wallReach), r1 = map.rowOf(z + _wallReach);
    var found = false;
    var depth = 0.0;
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final p = tileAt(c, r);
        if (p == null) continue;
        final h = found ? _wall : out;
        final o = p.offset;
        if (!p.area.deepestWall(
          fromX - o.x,
          fromZ - o.z,
          x - o.x,
          z - o.z,
          radius,
          yLow - o.y,
          yHigh - o.y,
          leanX,
          leanZ,
          h,
        )) {
          continue;
        }
        if (!found || h.depth > depth) {
          depth = h.depth;
          if (found) {
            out
              ..nx = h.nx
              ..nz = h.nz
              ..depth = h.depth
              ..kind = h.kind
              ..source = h.source;
          }
        }
        found = true;
      }
    }
    if (found) out.depth = depth;
    return found;
  }

  /// Every ground height at ([x], [z]), lowest first.
  List<double> heightsAt(double x, double z) {
    final p = tileAt(map.columnOf(x), map.rowOf(z));
    if (p == null) return const [];
    return [
      for (final h in p.area.heightsAt(x - p.offset.x, z - p.offset.z))
        h + p.offset.y,
    ];
  }

  /// The safe place on a road to put a car that is at [near]: as
  /// `World.resetSpot`, among the tiles that are here within [within]
  /// metres of it (the nearest ring of tiles that has a spot wins).
  /// Null: no road near on a tile that is here.
  WorldSpot? resetSpot(Vec3 near, {Vec3? facing, double within = 300}) {
    final reach = (within / map.tileSize).ceil();
    final c = map.columnOf(near.x).clamp(0, map.columns - 1);
    final r = map.rowOf(near.z).clamp(0, map.rows - 1);
    final f = facing == null
        ? null
        : Vec3(facing.x, 0, facing.z).normalized(Vec3.unitZ);
    WorldSpot? best;
    var bestScore = double.infinity;
    for (var ring = 0; ring <= reach; ring++) {
      // (A spot in a nearer ring can be no farther than this.)
      if (best != null && bestScore < (ring - 1) * map.tileSize) break;
      for (var dr = -ring; dr <= ring; dr++) {
        for (var dc = -ring; dc <= ring; dc++) {
          if (math.max(dr.abs(), dc.abs()) != ring) continue;
          final p = tileAt(c + dc, r + dr);
          if (p == null) continue;
          final l = p.toArea(near);
          for (final s in p.area.resetSpots) {
            final dx = s.position.x - l.x, dz = s.position.z - l.z;
            final dy = (s.position.y - l.y) * 3;
            var score = math.sqrt(dx * dx + dy * dy + dz * dz);
            if (f != null) score += (1 - s.forward.dot(f)) * 2.5;
            if (score < bestScore) {
              bestScore = score;
              best = WorldSpot(p, s, p.toWorld(s.position), s.forward);
            }
          }
        }
      }
    }
    return best;
  }
}
