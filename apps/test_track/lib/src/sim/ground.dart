/// What the driving asks of the world: the ground under a point and the
/// walls round a car. The physics only knows this interface; the
/// exported areas implement it (`world/world.dart`), and [FlatGround] is
/// a plain endless plane for tests and menus.
library;

import 'dart:math' as math;

/// How a kind of ground behaves under a tyre. The kinds are the exports'
/// own skid mark sets (EXPORTS.md, Skid marks), so every ground finish
/// the creators have falls into one; [hard] is their `rubber` set
/// (asphalt, concrete, paving, kerbs), [slick] ground that takes no
/// marks (ice, carpet).
enum SurfaceKind { hard, turf, mud, sand, wetSand, gravel, snow, slush, slick }

/// The kind for a skid mark [set] id from an export (null: [slick]).
SurfaceKind surfaceKindOfSkidSet(String? set) => switch (set) {
  'rubber' => SurfaceKind.hard,
  'turf' => SurfaceKind.turf,
  'mud' => SurfaceKind.mud,
  'sand' => SurfaceKind.sand,
  'wetSand' => SurfaceKind.wetSand,
  'gravel' => SurfaceKind.gravel,
  'snow' => SurfaceKind.snow,
  'slush' => SurfaceKind.slush,
  _ => SurfaceKind.slick,
};

/// One ground of an area: what a wheel is standing on.
class SurfaceInfo {
  const SurfaceInfo({
    required this.material,
    required this.finish,
    required this.skidSet,
    required this.kind,
    this.road = false,
    this.steep = false,
  });

  /// The .glb material's name (`ground:phAsphalt`, `floor`): the key of
  /// the export's `skidMarks.materials`.
  final String material;

  /// The ground finish id (`phAsphalt`, `phGrass`).
  final String finish;

  /// The export's skid mark set for it (`rubber`, `turf`; null: none).
  final String? skidSet;

  final SurfaceKind kind;

  /// A street's or a track's own surface (road, pavement, kerb, deck),
  /// not the land.
  final bool road;

  /// A bank's or a cliff's face, too steep to drive on: no wheel
  /// stands on it, but a car's body comes down on it and slides off
  /// (so nothing falls through the land where it is steep).
  final bool steep;

  static const plain = SurfaceInfo(
    material: 'ground:phAsphalt',
    finish: 'phAsphalt',
    skidSet: 'rubber',
    kind: SurfaceKind.hard,
    road: true,
  );

  @override
  String toString() => finish;
}

/// The answer to [DriveGround.surfaceBelow] (filled in, to save making
/// one a wheel a step).
class GroundHit {
  /// The surface's height at the point asked.
  double y = 0;

  /// Its normal there (one long, pointing up).
  double nx = 0, ny = 1, nz = 0;

  SurfaceInfo surface = SurfaceInfo.plain;
}

/// What kind of solid thing a wall is (for sound, sparks and damage
/// later).
enum WallKind { rail, barrier, bridge, building, fence, object, ground, gantry }

/// A length of wall a hard enough hit breaks.
abstract interface class BreakableWall {
  /// It still stops a car.
  bool get stops;

  /// Takes a hit of [strength] (m/s into it, for a car of the export's
  /// ordinary weight): it may bend or break. Null: it holds. Else a car
  /// goes through it: how strong a hit that takes.
  double? hit(double strength);
}

/// The answer to [DriveGround.deepestWall].
class WallHit {
  /// The way out of the wall (level, one long).
  double nx = 0, nz = 0;

  /// How far the circle is into it, metres.
  double depth = 0;

  WallKind kind = WallKind.barrier;

  /// What it belongs to: a street, track, building or object id.
  String source = '';

  /// It is a wall that can break (null: it never does).
  BreakableWall? breakable;

  /// The open end of a wall, beside a gap broken in it, that the circle
  /// has come against from the gap: never a wall that pushes (it would
  /// catch a car going through), only something more to break. Set
  /// whether or not a wall was found.
  BreakableWall? end;
}

abstract interface class DriveGround {
  /// The highest ground at ([x], [z]) that is not above [yMax]: so a
  /// wheel under a bridge finds the road and a wheel on it the deck.
  /// False: no ground there.
  bool surfaceBelow(double x, double z, double yMax, GroundHit out);

  /// The lowest underside over ([x], [z]) that is not below [yMin] (a
  /// bridge's deck seen from the road under it): its height and its
  /// normal, pointing down. False: nothing overhead.
  bool ceilingAbove(double x, double z, double yMin, GroundHit out);

  /// The wall a level circle of [radius] is deepest into after moving
  /// from ([fromX], [fromZ]) to ([x], [z]). Only walls reaching into the
  /// heights [yLow]..[yHigh] where the circle meets them count; those
  /// heights are at the circle's middle and climb [leanX] and [leanZ] a
  /// metre along X and Z (a tilted car's floor and roof). A circle that
  /// crossed a wall on the way is put back on the side it came from, so
  /// nothing passes through at any speed. False: it touches none ([out]'s
  /// `end` is set all the same when it is at a broken wall's open end).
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
  );
}

/// An endless level plane at [height] of one [surface], with optional
/// straight walls (each `[ax, az, bx, bz]`, as tall as anything).
class FlatGround implements DriveGround {
  FlatGround({
    this.height = 0,
    this.surface = SurfaceInfo.plain,
    this.walls = const [],
    this.slopeX = 0,
    this.slopeZ = 0,
  });

  final double height;
  final SurfaceInfo surface;
  final List<List<double>> walls;

  /// Metres it climbs a metre along +X and +Z (a tilted plane).
  final double slopeX, slopeZ;

  @override
  bool surfaceBelow(double x, double z, double yMax, GroundHit out) {
    final l = math.sqrt(slopeX * slopeX + 1 + slopeZ * slopeZ);
    out
      ..y = height + slopeX * x + slopeZ * z
      ..nx = -slopeX / l
      ..ny = 1 / l
      ..nz = -slopeZ / l
      ..surface = surface;
    return true;
  }

  @override
  bool ceilingAbove(double x, double z, double yMin, GroundHit out) => false;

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
    out
      ..depth = 0
      ..breakable = null
      ..end = null;
    for (final w in walls) {
      found |= wallAgainstCircle(
        w[0],
        w[1],
        w[2],
        w[3],
        0,
        double.negativeInfinity,
        double.infinity,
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
      );
    }
    if (found) {
      out
        ..kind = WallKind.barrier
        ..source = 'wall';
    }
    return found;
  }
}

/// Tests the wall from (ax, az) to (bx, bz), [half] its thickness thick
/// each side and reaching from [wallLow] to [wallHigh], against a
/// circle moved from (px, pz) to (qx, qz) whose heights are [yLow] to
/// [yHigh] at its middle, climbing [leanX] and [leanZ] a metre. When
/// the circle is deeper into it than [out] already holds, fills [out]'s
/// normal and depth and answers true.
bool wallAgainstCircle(
  double ax,
  double az,
  double bx,
  double bz,
  double half,
  double wallLow,
  double wallHigh,
  double yLow,
  double yHigh,
  double leanX,
  double leanZ,
  double px,
  double pz,
  double qx,
  double qz,
  double radius,
  WallHit out,
) {
  final ex = bx - ax, ez = bz - az;
  final len2 = ex * ex + ez * ez;
  if (len2 < 1e-12) return false;
  final reach = radius + half;
  // The nearest point of the wall to where the circle is now, and
  // whether the wall reaches the car's heights there.
  var t = ((qx - ax) * ex + (qz - az) * ez) / len2;
  t = t < 0 ? 0 : (t > 1 ? 1 : t);
  final cx = ax + ex * t, cz = az + ez * t;
  final dx = qx - cx, dz = qz - cz;
  final lift = -leanX * dx - leanZ * dz;
  if (wallHigh <= yLow + lift || wallLow >= yHigh + lift) return false;
  // Did the centre cross the wall's line between its ends?
  final d1 = ex * (pz - az) - ez * (px - ax);
  final d2 = ex * (qz - az) - ez * (qx - ax);
  if ((d1 > 0) != (d2 > 0) && d1 != 0) {
    final mx = qx - px, mz = qz - pz;
    final c1 = mx * (az - pz) - mz * (ax - px);
    final c2 = mx * (bz - pz) - mz * (bx - px);
    if ((c1 > 0) != (c2 > 0)) {
      // Back out on the side it came from.
      final len = math.sqrt(len2);
      final side = d1 > 0 ? 1.0 : -1.0;
      final depth = reach + d2.abs() / len;
      if (depth > out.depth) {
        out
          ..nx = -ez / len * side
          ..nz = ex / len * side
          ..depth = depth;
        return true;
      }
      return false;
    }
  }
  final dist2 = dx * dx + dz * dz;
  if (dist2 >= reach * reach) return false;
  final dist = math.sqrt(dist2);
  final depth = reach - dist;
  if (depth <= out.depth) return false;
  if (dist > 1e-9) {
    out
      ..nx = dx / dist
      ..nz = dz / dist;
  } else {
    // On the line itself: out on the side it came from.
    final len = math.sqrt(len2);
    final side = d1 >= 0 ? 1.0 : -1.0;
    out
      ..nx = -ez / len * side
      ..nz = ex / len * side;
  }
  out.depth = depth;
  return true;
}
