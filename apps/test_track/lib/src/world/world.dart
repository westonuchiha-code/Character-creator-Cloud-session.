/// The world the cars drive in: exported areas placed side by side.
/// Each area keeps its own space (so numbers stay exact however big the
/// world gets) and the world turns a question about a world point into
/// a question to the areas there. Today each area is loaded on its own;
/// joining areas at their roads' open ends (EXPORTS.md, Roads and
/// traffic: `ends`, `open`) is placing them here with the right
/// [PlacedArea.offset] and [PlacedArea.yaw].
library;

import 'dart:math' as math;

import '../sim/ground.dart';
import '../sim/vec.dart';
import 'area.dart';

class PlacedArea {
  PlacedArea(this.area, {this.offset = Vec3.zero, this.yaw = 0})
    : _cos = math.cos(yaw),
      _sin = math.sin(yaw);

  final Area area;

  /// Where the area's own origin is in the world.
  final Vec3 offset;

  /// How it is turned, radians round +Y (its +Z toward the world's +X).
  final double yaw;

  final double _cos, _sin;

  /// A world point in the area's own space.
  Vec3 toArea(Vec3 p) {
    final x = p.x - offset.x, z = p.z - offset.z;
    return Vec3(x * _cos - z * _sin, p.y - offset.y, x * _sin + z * _cos);
  }

  /// A point of the area in the world.
  Vec3 toWorld(Vec3 p) => Vec3(
    p.x * _cos + p.z * _sin + offset.x,
    p.y + offset.y,
    -p.x * _sin + p.z * _cos + offset.z,
  );

  /// A direction of the area in the world.
  Vec3 directionToWorld(Vec3 d) =>
      Vec3(d.x * _cos + d.z * _sin, d.y, -d.x * _sin + d.z * _cos);

  /// Whether the area's floor plan holds the world point ([x], [z]).
  bool holds(double x, double z) {
    final dx = x - offset.x, dz = z - offset.z;
    final lx = dx * _cos - dz * _sin, lz = dx * _sin + dz * _cos;
    final a = area;
    return lx >= a.boundsMin.x &&
        lx <= a.boundsMax.x &&
        lz >= a.boundsMin.z &&
        lz <= a.boundsMax.z;
  }
}

/// A [RoadSpot] in the world, with the area it is in.
class WorldSpot {
  const WorldSpot(this.placed, this.spot, this.position, this.forward);
  final PlacedArea placed;
  final RoadSpot spot;

  /// On the road's surface, world space.
  final Vec3 position;

  /// The way traffic drives there (level, one long).
  final Vec3 forward;

  /// The way to face, radians round +Y from +Z toward +X.
  double get yaw => math.atan2(forward.x, forward.z);
}

class World implements DriveGround {
  World(this.areas);

  /// One area on its own, where it is.
  World.single(Area area) : areas = [PlacedArea(area)];

  final List<PlacedArea> areas;

  final _hit = GroundHit();
  final _wall = WallHit();

  /// The areas whose floor plan holds the world point ([x], [z]).
  Iterable<PlacedArea> areasAt(double x, double z) =>
      areas.where((a) => a.holds(x, z));

  @override
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) {
    var found = false;
    for (final p in areas) {
      final dx = x - p.offset.x, dz = z - p.offset.z;
      final lx = dx * p._cos - dz * p._sin, lz = dx * p._sin + dz * p._cos;
      final h = found ? _hit : out;
      if (!p.area.surfaceBelow(lx, lz, yMax - p.offset.y, h)) continue;
      h.y += p.offset.y;
      final nx = h.nx, nz = h.nz;
      h
        ..nx = nx * p._cos + nz * p._sin
        ..nz = -nx * p._sin + nz * p._cos;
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
    return found;
  }

  @override
  bool ceilingAbove(double x, double z, double yMin, GroundHit out) {
    var found = false;
    for (final p in areas) {
      final dx = x - p.offset.x, dz = z - p.offset.z;
      final lx = dx * p._cos - dz * p._sin, lz = dx * p._sin + dz * p._cos;
      final h = found ? _hit : out;
      if (!p.area.ceilingAbove(lx, lz, yMin - p.offset.y, h)) continue;
      h.y += p.offset.y;
      final nx = h.nx, nz = h.nz;
      h
        ..nx = nx * p._cos + nz * p._sin
        ..nz = -nx * p._sin + nz * p._cos;
      if (found && h.y < out.y) {
        out
          ..y = h.y
          ..nx = h.nx
          ..ny = h.ny
          ..nz = h.nz;
      }
      found = true;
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
    var found = false;
    var depth = 0.0;
    BreakableWall? end;
    out.breakable = null;
    for (final p in areas) {
      final ax = fromX - p.offset.x, az = fromZ - p.offset.z;
      final bx = x - p.offset.x, bz = z - p.offset.z;
      final h = found ? _wall : out;
      final met = p.area.deepestWall(
        ax * p._cos - az * p._sin,
        ax * p._sin + az * p._cos,
        bx * p._cos - bz * p._sin,
        bx * p._sin + bz * p._cos,
        radius,
        yLow - p.offset.y,
        yHigh - p.offset.y,
        leanX * p._cos - leanZ * p._sin,
        leanX * p._sin + leanZ * p._cos,
        h,
      );
      end ??= h.end;
      if (!met) continue;
      final nx = h.nx, nz = h.nz;
      h
        ..nx = nx * p._cos + nz * p._sin
        ..nz = -nx * p._sin + nz * p._cos;
      if (!found || h.depth > depth) {
        depth = h.depth;
        if (found) {
          out
            ..nx = h.nx
            ..nz = h.nz
            ..depth = h.depth
            ..kind = h.kind
            ..source = h.source
            ..breakable = h.breakable;
        }
      }
      found = true;
    }
    if (found) out.depth = depth;
    out.end = end;
    return found;
  }

  /// Every ground height at the world point ([x], [z]), lowest first.
  List<double> heightsAt(double x, double z) {
    final out = <double>[];
    for (final p in areas) {
      final l = p.toArea(Vec3(x, 0, z));
      for (final h in p.area.heightsAt(l.x, l.z)) {
        out.add(h + p.offset.y);
      }
    }
    return out..sort();
  }

  /// Every safe spot in the world.
  Iterable<WorldSpot> get resetSpots sync* {
    for (final p in areas) {
      for (final s in p.area.resetSpots) {
        yield WorldSpot(
          p,
          s,
          p.toWorld(s.position),
          p.directionToWorld(s.forward),
        );
      }
    }
  }

  /// The safe place on a road or track to put a car that is at [near]
  /// (anywhere: in a field, under a bridge, off the world's edge): the
  /// nearest spot, a height difference counting three times (so a car
  /// under a bridge goes back to the road under it, not the deck);
  /// among spots about as near, the one whose traffic drives most
  /// nearly the way [facing]. Null: the world has no road.
  WorldSpot? resetSpot(Vec3 near, {Vec3? facing}) {
    WorldSpot? best;
    var bestScore = double.infinity;
    final f = facing == null
        ? null
        : Vec3(facing.x, 0, facing.z).normalized(Vec3.unitZ);
    for (final p in areas) {
      final l = p.toArea(near);
      final lf = f == null
          ? null
          : Vec3(f.x * p._cos - f.z * p._sin, 0, f.x * p._sin + f.z * p._cos);
      for (final s in p.area.resetSpots) {
        final dx = s.position.x - l.x, dz = s.position.z - l.z;
        final dy = (s.position.y - l.y) * 3;
        var score = math.sqrt(dx * dx + dy * dy + dz * dz);
        // Facing the other way costs up to 5 m: the right side of the
        // road wins over the nearest point of the wrong one.
        if (lf != null) score += (1 - s.forward.dot(lf)) * 2.5;
        if (score < bestScore) {
          bestScore = score;
          best = WorldSpot(
            p,
            s,
            p.toWorld(s.position),
            p.directionToWorld(s.forward),
          );
        }
      }
    }
    return best;
  }
}
